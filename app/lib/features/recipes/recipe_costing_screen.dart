import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/capacity_note.dart';
import '../../widgets/common.dart';
import '../../widgets/help_texts.dart';
import '../../widgets/decimal_field.dart';
import 'cost_cards.dart';
import 'recipe_wizard.dart';
import '../../widgets/gst_choice.dart';

/// Turns engine errors into messages a business owner understands.
String explainError(Object e, RiekiStore store) => switch (e) {
  MissingCost(:final itemId) => 'No cost for “${store.nameOf(itemId)}”. Enter its cost per unit in the ingredient row or in Items.',
  FormulaCycle(:final path) => 'Recipe loop: ${path.map(store.nameOf).join(' > ')}. A recipe cannot use itself.',
  UnitConversionError() when e.message.contains('to pcs') || e.message.contains('pcs to') =>
    'Set the piece weight (1 piece = … g) in Batch output so pieces and weight can be converted.',
  UnitConversionError(:final message) => 'Unit problem: $message.',
  ArgumentError(:final message) => '$message',
  _ => e.toString(),
};

class RecipeCostingScreen extends StatefulWidget {
  const RecipeCostingScreen({super.key});
  @override
  State<RecipeCostingScreen> createState() => _RecipeCostingScreenState();
}

class _RecipeCostingScreenState extends State<RecipeCostingScreen> {
  int? selectedId;
  PriceMode mode = PriceMode.margin;
  Rational target = di(30);
  Rational? roundStep = di(1);
  Rational gstRate = di(5);
  String? sellUnit;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final term = store.pack.formulaTerm;
    final formulas = [...store.formulas]
      ..sort((a, b) => (store.item(a.outputItemId)?.name ?? '').compareTo(store.item(b.outputItemId)?.name ?? ''));
    final f = formulas.where((x) => x.id == selectedId).firstOrNull ?? formulas.firstOrNull;

    final header = PageHeader(
      help: Help.recipes,
      title: '$term costing',
      subtitle: 'Change any quantity, wastage or cost — every number updates instantly.',
      action: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: () async {
              final id = await showRecipeWizard(context);
              if (id != null) setState(() => selectedId = id);
            },
            icon: const Icon(Icons.add),
            label: Text('New ${term.toLowerCase()}'),
          ),
          if (store.activeItems.any((i) => i.kind != ItemKind.purchased && store.formulaForItem(i.id) == null))
            TextButton(
              onPressed: () async {
                final id = await showDialog<int>(
                  context: context,
                  builder: (_) => NewFormulaDialog(store: store),
                );
                if (id != null) setState(() => selectedId = id);
              },
              child: const Text('For a product already in Items'),
            ),
        ],
      ),
    );

    if (f == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          header,
          EmptyState(
            icon: Icons.science_outlined,
            title: 'No ${term.toLowerCase()}s yet',
            message: 'Create one for each product you make. Sub-${term.toLowerCase()}s (like dough) work too.',
          ),
        ],
      );
    }

    FormulaCost? cost;
    String? error;
    try {
      cost = FormulaCoster(store).cost(store.buildFormula(f));
    } catch (e) {
      error = explainError(e, store);
    }
    final output = store.item(f.outputItemId)!;
    final ingredients = _IngredientsCard(store: store, formula: f, cost: cost);
    final summary = cost == null
        ? Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(padding: const EdgeInsets.all(20), child: Text(error!)),
          )
        : _summary(store, f, output, cost);

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 1100;
        return SingleChildScrollView(
          padding: EdgeInsets.all(wide ? 28 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final x in formulas)
                    ChoiceChip(
                      label: Text(store.item(x.outputItemId)?.name ?? '?'),
                      selected: x.id == f.id,
                      onSelected: (_) => setState(() => selectedId = x.id),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              CapacityNote(formula: f),
              RecipeCheck(store: store, formula: f),
              const SizedBox(height: 14),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: ingredients),
                    const SizedBox(width: 20),
                    Expanded(flex: 2, child: summary),
                  ],
                )
              else ...[
                ingredients,
                const SizedBox(height: 16),
                summary,
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _summary(RiekiStore store, FormulaRow f, ItemRow output, FormulaCost cost) {
    final conv = store.converter(output.id);
    // Other units the product can be costed/priced in (pieces ↔ weight).
    final extras = <String>[
      for (final u in ['pcs', 'kg'])
        if (u != output.stockUnit && conv.canConvert(Units.parse(u))) u,
    ];
    final units = [output.stockUnit, ...extras];
    // Counted recipes are sold per piece, so pieces lead.
    final counted = f.outputMode == OutputMode.counted && units.contains('pcs');
    final defaultUnit = counted ? 'pcs' : output.stockUnit;
    final su = units.contains(sellUnit) ? sellUnit! : defaultUnit;
    final factor = conv.factor(Units.parse(su), conv.stockUnit);
    return Column(
      children: [
        CostSummaryCard(
          unit: output.stockUnit,
          cost: cost,
          headline: counted && output.stockUnit != 'pcs' ? ('pcs', costPerUnit(cost.unitCost, Units.pcs, conv)) : null,
          perUnit: [
            for (final u in [output.stockUnit, ...extras])
              if (u != (counted ? 'pcs' : output.stockUnit)) (u, costPerUnit(cost.unitCost, Units.parse(u), conv)),
          ],
        ),
        const SizedBox(height: 16),
        ProfitCard(
          productName: output.name,
          stockUnit: output.stockUnit,
          salePrice: output.salePrice,
          gstRate: store.salesSvc.chargesGst ? output.gstRate : null,
          inclusive: store.pricesInclGst,
          fullCostPerStockUnit: cost.unitCost + f.overheadPerUnit,
          batchStockQty: cost.outputStockQty,
          batchLabel:
              'One ${store.pack.runTerm.toLowerCase()} (${qtyText(counted && output.stockUnit != 'pcs' ? cost.outputStockQty * conv.factor(conv.stockUnit, Units.pcs) : cost.outputStockQty)} ${counted ? 'pcs' : output.stockUnit})',
          units: [(output.stockUnit, one), for (final u in extras) (u, conv.factor(Units.parse(u), conv.stockUnit))],
          onPrice: (v) =>
              (store.db.update(store.db.items)..where((i) => i.id.equals(output.id))).write(ItemsCompanion(salePrice: Value(v))),
        ),
        const SizedBox(height: 8),
        // The detailed calculator (markup, rounding, per kg, GST) — folded
        // away: the profit card above covers the everyday choice.
        ExpansionTile(
          title: const Text('More pricing options'),
          subtitle: const Text('Markup, rounding, price per kg, GST rate'),
          tilePadding: const EdgeInsets.symmetric(horizontal: 4),
          shape: const Border(),
          collapsedShape: const Border(),
          children: [
            PricingCard(
              unitCost: cost.unitCost * factor,
              overhead: f.overheadPerUnit * factor,
              unitLabel: su,
              sellUnits: units,
              onSellUnit: (u) => setState(() => sellUnit = u),
              mode: mode,
              target: target,
              roundStep: roundStep,
              gstRate: output.gstRate,
              onMode: (m) => setState(() => mode = m),
              onTarget: (v) => setState(() => target = v),
              onRound: (v) => setState(() => roundStep = v),
              onGst: (v) => store.db.setGstRate(output.id, v),
              // The saved price is per stock unit; offer saving only in that unit.
              currentPrice: su == output.stockUnit ? output.salePrice : null,
              onUsePrice: su == output.stockUnit
                  ? (p) async {
                      final messenger = ScaffoldMessenger.of(context);
                      await (store.db.update(
                        store.db.items,
                      )..where((i) => i.id.equals(output.id))).write(ItemsCompanion(salePrice: Value(p)));
                      messenger.showSnackBar(
                        SnackBar(content: Text('${output.name}: selling price ${inr(p)} per ${unitWord(output.stockUnit)} saved — billing uses it')),
                      );
                    }
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _IngredientsCard extends StatelessWidget {
  final RiekiStore store;
  final FormulaRow formula;
  final FormulaCost? cost;
  const _IngredientsCard({required this.store, required this.formula, required this.cost});

  AppDatabase get db => store.db;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final muted = t.textTheme.labelMedium?.copyWith(color: t.colorScheme.onSurfaceVariant);
    final lines = store.linesOf(formula.id);
    final directs = store.directCostsOf(formula.id);
    final output = store.item(formula.outputItemId)!;
    final costByLine = <int, FormulaCostLine>{};
    if (cost != null) {
      for (var i = 0; i < lines.length; i++) {
        costByLine[lines[i].id] = cost!.lines[i];
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                Text(output.name, style: t.textTheme.titleMedium),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PopupMenuButton<String>(
                      onSelected: (v) async {
                        if (v == 'delete' && await _confirm(context, 'Delete this ${store.pack.formulaTerm.toLowerCase()}?')) {
                          await db.deleteFormula(formula.id);
                        }
                      },
                      itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete'))],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Row(
              name: Text('ITEM', style: muted),
              qty: Text('NET QTY', style: muted, textAlign: TextAlign.right),
              wastage: Text('WASTAGE', style: muted, textAlign: TextAlign.right),
              rate: Text('COST RATE', style: muted, textAlign: TextAlign.right),
              cost: Text('AMOUNT', style: muted, textAlign: TextAlign.right),
            ),
            const Divider(height: 20),
            for (final l in lines) ...[_lineRow(context, l, costByLine[l.id]), const SizedBox(height: 8)],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => AddLineDialog(store: store, formula: formula),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add ingredient'),
              ),
            ),
            const Divider(height: 24),
            OutputPanel(store: store, formula: formula),
            const Divider(height: 24),
            Text('Direct costs', style: t.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final (i, dc) in directs.indexed) ...[
              _Row(
                name: Row(
                  children: [
                    Flexible(child: Text(dc.name, overflow: TextOverflow.ellipsis)),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      iconSize: 16,
                      onPressed: () => db.deleteDirectCost(dc.id),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                qty: TextButton(
                  onPressed: () => db.updateDirectCost(dc.id, FormulaDirectCostsCompanion(perUnit: Value(!dc.perUnit))),
                  child: Text(dc.perUnit ? 'per ${output.stockUnit}' : 'per batch'),
                ),
                wastage: const SizedBox(),
                rate: DecimalField(
                  key: ValueKey('dc${dc.id}'),
                  value: dc.amount,
                  prefix: '₹',
                  width: 120,
                  onChanged: (v) => db.updateDirectCost(dc.id, FormulaDirectCostsCompanion(amount: Value(v))),
                ),
                cost: Text(
                  cost == null || i >= cost!.directCosts.length ? '—' : inr(cost!.directCosts[i].$2),
                  style: tabular.copyWith(fontWeight: FontWeight.w600),
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () async {
                  final name = await _askText(context, 'Direct cost name', 'e.g. Labour, Gas, Electricity');
                  if (name != null) await db.addDirectCost(formula.id, name, zero, false);
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add direct cost'),
              ),
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Overhead share per ${unitWord(output.stockUnit)}\n(rent, salaries… — full overhead module in M5)',
                    style: t.textTheme.bodyMedium,
                  ),
                ),
                DecimalField(
                  key: ValueKey('oh${formula.id}'),
                  value: formula.overheadPerUnit,
                  prefix: '₹',
                  width: 120,
                  onChanged: (v) => db.updateFormula(formula.id, FormulasCompanion(overheadPerUnit: Value(v))),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Wastage = share of the issued quantity that is lost. 10 kg at 2% wastage means 10.204 kg is issued.',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lineRow(BuildContext context, FormulaLineRow l, FormulaCostLine? cl) {
    final t = Theme.of(context);
    final item = store.item(l.itemId)!;
    final isSub = store.formulaForItem(l.itemId) != null;
    List<String> units;
    try {
      units = store.converter(l.itemId).usableUnits().map((u) => u.code).toList();
    } catch (_) {
      units = [item.stockUnit];
    }
    if (!units.contains(l.unit)) units = [l.unit, ...units];

    return _Row(
      name: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            tooltip: 'Remove',
            onPressed: () => db.deleteFormulaLine(l.id),
            icon: const Icon(Icons.close),
          ),
          Flexible(child: Text(item.name, overflow: TextOverflow.ellipsis)),
          if (isSub) ...[const SizedBox(width: 6), Pill('sub-${store.pack.formulaTerm.toLowerCase()}')],
        ],
      ),
      qty: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecimalField(
            key: ValueKey('q${l.id}-${l.unit}'),
            value: l.qty,
            allowZero: false,
            width: 72,
            onChanged: (v) => db.updateFormulaLine(l.id, FormulaLinesCompanion(qty: Value(v))),
          ),
          PopupMenuButton<String>(
            tooltip: 'Change unit',
            initialValue: l.unit,
            onSelected: (v) => changeLineUnit(store, l, v),
            itemBuilder: (_) => [for (final u in units) PopupMenuItem(value: u, child: Text(u))],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l.unit,
                    style: TextStyle(color: t.colorScheme.primary, fontWeight: FontWeight.w600),
                  ),
                  Icon(Icons.arrow_drop_down, size: 18, color: t.colorScheme.primary),
                ],
              ),
            ),
          ),
        ],
      ),
      wastage: DecimalField(
        key: ValueKey('w${l.id}'),
        value: l.wastagePct,
        suffix: '%',
        width: 76,
        onChanged: (v) {
          if (v < hundred) db.updateFormulaLine(l.id, FormulaLinesCompanion(wastagePct: Value(v)));
        },
      ),
      rate: isSub
          ? Text(cl == null ? '—' : '${inr(cl.unitCost)}/${item.stockUnit}', style: tabular, textAlign: TextAlign.right)
          : switch (store.costSource('${item.id}')) {
              // Cost from real purchases: shown, not typed (docs R4).
              'stock average' || 'last purchase' => Tooltip(
                message: 'From ${store.costSource('${item.id}')} — updates with every purchase',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${inr(store.purchasedUnitCost('${item.id}')!)}/${item.stockUnit}', style: tabular),
                    Text(store.costSource('${item.id}'), style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.primary)),
                  ],
                ),
              ),
              _ => DecimalField.optional(
                key: ValueKey('c${l.id}'),
                value: item.standardCost,
                prefix: '₹',
                suffix: '/${item.stockUnit}',
                width: 130,
                onOptionalChanged: (v) => db.setStandardCost(item.id, v),
              ),
            },
      cost: Text(
        cl == null ? '—' : inr(cl.cost),
        style: tabular.copyWith(fontWeight: FontWeight.w600, color: cl == null ? t.colorScheme.error : null),
        textAlign: TextAlign.right,
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final Widget name, qty, wastage, rate, cost;
  const _Row({required this.name, required this.qty, required this.wastage, required this.rate, required this.cost});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth < 720) {
        // Phones: name and amount on top, inputs underneath.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: name),
                cost,
              ],
            ),
            const SizedBox(height: 4),
            Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [qty, wastage, rate]),
          ],
        );
      }
      return Row(
        children: [
          Expanded(flex: 4, child: name),
          Expanded(
            flex: 4,
            child: Align(alignment: Alignment.centerRight, child: qty),
          ),
          Expanded(
            flex: 2,
            child: Align(alignment: Alignment.centerRight, child: wastage),
          ),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerRight, child: rate),
          ),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerRight, child: cost),
          ),
        ],
      );
    },
  );
}

Future<bool> _confirm(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    ) ??
    false;

Future<String?> _askText(BuildContext context, String title, String hint) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim().isEmpty ? null : c.text.trim()), child: const Text('Add')),
      ],
    ),
  );
}

/// Picks an item (excluding the output itself) plus quantity and unit.
class AddLineDialog extends StatefulWidget {
  final RiekiStore store;
  final FormulaRow formula;
  const AddLineDialog({super.key, required this.store, required this.formula});
  @override
  State<AddLineDialog> createState() => _AddLineDialogState();
}

class _AddLineDialogState extends State<AddLineDialog> {
  ItemRow? item;
  String? unit;
  Rational qty = one;
  int gen = 0;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final used = store.linesOf(widget.formula.id).map((l) => l.itemId).toSet();
    final options = store.activeItems.where((i) => i.id != widget.formula.outputItemId && !used.contains(i.id)).toList();
    final units = item == null ? <String>[] : store.converter(item!.id).usableUnits().map((u) => u.code).toList();
    return AlertDialog(
      title: const Text('Add ingredient'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownMenu<ItemRow>(
              expandedInsets: EdgeInsets.zero,
              enableFilter: true,
              requestFocusOnTap: true,
              label: const Text('Item'),
              dropdownMenuEntries: [for (final i in options) DropdownMenuEntry(value: i, label: i.name)],
              onSelected: (i) => setState(() {
                item = i;
                unit = i?.stockUnit;
              }),
            ),
            if (options.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('All items are already used. Add new items in the Items screen.'),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Quantity'),
                const Spacer(),
                DecimalField(key: ValueKey('addq$gen'), value: qty, allowZero: false, width: 100, onChanged: (v) => qty = v),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: unit,
                  hint: const Text('unit'),
                  items: [for (final u in units) DropdownMenuItem(value: u, child: Text(u))],
                  onChanged: (v) => setState(() {
                    // Keep the same amount in the new unit (1 kg → 1000 g).
                    if (v != null && unit != null && item != null) {
                      try {
                        qty = qty * store.converter(item!.id).factor(Units.parse(unit!), Units.parse(v));
                        gen++;
                      } catch (_) {}
                    }
                    unit = v;
                  }),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: item == null || unit == null
              ? null
              : () async {
                  await store.db.addFormulaLine(widget.formula.id, item!.id, qty, unit!);
                  if (context.mounted) Navigator.pop(context);
                },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

/// Creates a formula for an existing made-here item, or a new item.
class NewFormulaDialog extends StatefulWidget {
  final RiekiStore store;
  const NewFormulaDialog({super.key, required this.store});
  @override
  State<NewFormulaDialog> createState() => _NewFormulaDialogState();
}

class _NewFormulaDialogState extends State<NewFormulaDialog> {
  ItemRow? existing;
  final name = TextEditingController();
  String unit = 'pcs';
  Rational qty = one;
  Rational? price;
  Rational? gst;
  String? error;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  static const _simple = [('pcs', 'Pieces / packets'), ('kg', 'By weight (kg)'), ('l', 'By volume (litre)')];

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final t = Theme.of(context);
    final candidates = store.activeItems.where((i) => i.kind != ItemKind.purchased && store.formulaForItem(i.id) == null).toList();
    final byWeight = {Dimension.mass, Dimension.volume}.contains(Units.parse(unit).dimension);
    final other = !_simple.any((u) => u.$1 == unit);
    return AlertDialog(
      title: Text('New ${store.pack.formulaTerm.toLowerCase()}'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (candidates.isNotEmpty) ...[
                DropdownMenu<ItemRow?>(
                  expandedInsets: EdgeInsets.zero,
                  label: const Text('For which product?'),
                  initialSelection: null,
                  dropdownMenuEntries: [
                    const DropdownMenuEntry(value: null, label: '+ A new product'),
                    for (final i in candidates) DropdownMenuEntry(value: i, label: i.name),
                  ],
                  onSelected: (i) => setState(() {
                    existing = i;
                    if (i != null) unit = i.stockUnit;
                  }),
                ),
                const SizedBox(height: 14),
              ],
              if (existing == null) ...[
                TextField(
                  controller: name,
                  autofocus: candidates.isEmpty,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => error == null ? null : setState(() => error = null),
                  decoration: InputDecoration(labelText: 'Product name', hintText: 'e.g. ${store.pack.productExamples}', errorText: error),
                ),
                const SizedBox(height: 16),
                Text('How do you count and sell it?', style: t.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (code, label) in _simple)
                      ChoiceChip(label: Text(label), selected: unit == code, onSelected: (_) => setState(() => unit = code)),
                    PopupMenuButton<String>(
                      tooltip: 'Other unit',
                      onSelected: (u) => setState(() => unit = u),
                      itemBuilder: (_) => [
                        for (final u in Units.all)
                          if (!_simple.any((s) => s.$1 == u.code)) PopupMenuItem(value: u.code, child: Text(u.code)),
                      ],
                      child: Chip(
                        label: Text(other ? 'Other: $unit' : 'Other…'),
                        backgroundColor: other ? t.colorScheme.secondaryContainer : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              if (byWeight)
                Text(
                  'Rieki works out how much one ${store.pack.runTerm.toLowerCase()} makes from the weight of the ${store.pack.inputTerm}. '
                  'You can enter the weighed output (after baking or drying) on the next screen.',
                  style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: Text('How many $unit does one ${store.pack.runTerm.toLowerCase()} make?', style: t.textTheme.titleSmall),
                    ),
                    DecimalField(value: qty, allowZero: false, width: 90, onChanged: (v) => qty = v),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'For example ${store.pack.runExample}. Not sure? Put your best guess — when you record your first batch in Production, Rieki offers to correct it.',
                  style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Selling price per ${unitWord(unit)} (${store.pricesInclGst ? 'incl.' : 'before'} GST)\nOptional — if you already know it',
                      style: t.textTheme.bodyMedium,
                    ),
                  ),
                  DecimalField.optional(
                    key: ValueKey('newprice-$unit'),
                    value: price,
                    prefix: '₹',
                    hint: 'later',
                    width: 110,
                    onOptionalChanged: (v) => price = v,
                  ),
                ],
              ),
              if (existing == null) ...[
                const SizedBox(height: 16),
                GstChoice(value: gst, forSale: true, onChanged: (v) => setState(() => gst = v)),
              ],
              const SizedBox(height: 12),
              Text(
                'Next you add the ${store.pack.inputTerm}; Rieki shows the cost, your profit, and a selling price for your margin.',
                style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            var itemId = existing?.id;
            // Typed including GST (docs R26a) → stored before GST.
            final rate = existing?.gstRate ?? gst;
            final price = this.price == null || !store.pricesInclGst || rate == null
                ? this.price
                : priceBeforeGst(this.price!, rate);
            if (itemId == null) {
              final n = name.text.trim();
              if (n.isEmpty) return setState(() => error = 'Type the product name');
              if (store.activeItems.any((i) => i.name.toLowerCase() == n.toLowerCase())) {
                return setState(() => error = 'An item with this name already exists — pick it above');
              }
              if (gst == null) return setState(() => error = 'Choose the GST you charge customers below');
              itemId = await store.db.saveItem(
                ItemsCompanion.insert(
                  name: n,
                  kind: ItemKind.manufactured,
                  stockUnit: unit,
                  category: Value(store.pack.categories.contains('Finished goods') ? 'Finished goods' : ''),
                  tracking: Tracking.none,
                  gstRate: gst!,
                  salePrice: Value(price),
                ),
                const [],
              );
            } else if (price != null) {
              await (store.db.update(store.db.items)..where((i) => i.id.equals(itemId!))).write(ItemsCompanion(salePrice: Value(price)));
            }
            final id = await store.db.createFormula(itemId, byWeight ? one : qty, unit);
            // Weight-based outputs are calculated from ingredients by default.
            if (byWeight) {
              await store.db.updateFormula(id, const FormulasCompanion(outputMode: Value(OutputMode.fromIngredients)));
            }
            if (context.mounted) Navigator.pop(context, id);
          },
          child: Text('Next: add ${store.pack.inputTerm}'),
        ),
      ],
    );
  }
}

/// Batch output: from ingredient weight × yield %, or weighed; plus piece
/// weight. docs/03-costing-rules.md R5a.
class OutputPanel extends StatelessWidget {
  final RiekiStore store;
  final FormulaRow formula;
  const OutputPanel({super.key, required this.store, required this.formula});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final db = store.db;
    final f = formula;
    final output = store.item(f.outputItemId)!;
    final muted = t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant);

    Rational? outQty;
    try {
      outQty = store.outputQtyOf(f);
    } catch (_) {}
    YieldAnalysis? ya;
    try {
      ya = analyseYield(store.buildFormula(f), store);
    } catch (_) {
      final g = inputGramsOf([for (final l in store.linesOf(f.id)) FormulaLine('${l.itemId}', l.qty, Units.parse(l.unit))], store);
      ya = YieldAnalysis(g, const [], null);
    }
    final pieceG = store.pieceGrams(output.id);
    final outConv = store.converter(output.id);
    final outUnits = outConv.usableUnits().map((u) => u.code).toList();
    if (!outUnits.contains(f.outputUnit)) outUnits.insert(0, f.outputUnit);
    final outGrams = outQty == null ? null : gramsOf(outQty, Units.parse(f.outputUnit), outConv);

    Widget unitPicker() => PopupMenuButton<String>(
      tooltip: 'Output unit',
      onSelected: (v) => db.updateFormula(f.id, FormulasCompanion(outputUnit: Value(v))),
      itemBuilder: (_) => [for (final u in outUnits) PopupMenuItem(value: u, child: Text(u))],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              f.outputUnit,
              style: TextStyle(color: t.colorScheme.primary, fontWeight: FontWeight.w600),
            ),
            Icon(Icons.arrow_drop_down, size: 18, color: t.colorScheme.primary),
          ],
        ),
      ),
    );

    final excludedNames = ya.excludedItemIds.map(store.nameOf).toList();
    final warnings = <String>[
      if (f.outputMode == OutputMode.weighed && ya.outputExceedsInput)
        'Output is heavier than the ingredients (${fixed(ya.impliedYieldPct!, 1)}%). '
            'Is water or an ingredient missing from the list?',
      if (f.outputMode == OutputMode.weighed && ya.unusuallyLow)
        'Only ${fixed(ya.impliedYieldPct!, 1)}% of the ingredient weight comes out. '
            'Check the batch output — or switch to “From ingredients”.',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          children: [
            Text('Batch output', style: t.textTheme.titleSmall),
            SegmentedButton<OutputMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: OutputMode.fromIngredients, label: Text('From ingredients')),
                ButtonSegment(value: OutputMode.weighed, label: Text('Weighed')),
                ButtonSegment(value: OutputMode.counted, label: Text('Counted pieces')),
              ],
              selected: {f.outputMode},
              onSelectionChanged: (sel) => _switchMode(sel.first, outQty, outGrams, pieceG),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Ingredients weigh ${qtyText(ya.inputGrams / di(1000))} kg'
          '${excludedNames.isEmpty ? '' : '  ·  not counted (no weight): ${excludedNames.join(', ')}'}',
          style: t.textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        if (f.outputMode == OutputMode.counted) ...[
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Pieces made in this batch'),
              DecimalField(
                key: ValueKey('cnt${f.id}'),
                value: f.outputQty,
                allowZero: false,
                suffix: 'pcs',
                width: 120,
                onChanged: (v) => db.updateFormula(f.id, FormulasCompanion(outputQty: Value(v))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Yield (for weight only)'),
              DecimalField(
                key: ValueKey('yc${f.id}'),
                value: f.yieldPct,
                allowZero: false,
                suffix: '%',
                width: 90,
                onChanged: (v) {
                  if (v <= hundred) db.updateFormula(f.id, FormulasCompanion(yieldPct: Value(v)));
                },
              ),
              if (store.countedPieceGrams(f) != null)
                Text('≈ ${qtyText(store.countedPieceGrams(f)!, maxScale: 1)} g per piece', style: t.textTheme.titleSmall),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Cost per piece = batch cost ÷ pieces counted — exact. '
              'Yield only affects the estimated weight per piece and the per-kg price.',
              style: muted,
            ),
          ),
        ] else if (f.outputMode == OutputMode.fromIngredients)
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Yield'),
              DecimalField(
                key: ValueKey('y${f.id}'),
                value: f.yieldPct,
                allowZero: false,
                suffix: '%',
                width: 90,
                onChanged: (v) {
                  if (v <= hundred) db.updateFormula(f.id, FormulasCompanion(yieldPct: Value(v)));
                },
              ),
              const Text('=  batch gives'),
              Text(outQty == null ? '—' : qtyText(outQty), style: t.textTheme.titleMedium?.merge(tabular)),
              unitPicker(),
            ],
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Batch gives'),
              DecimalField(
                key: ValueKey('out${f.id}'),
                value: f.outputQty,
                allowZero: false,
                width: 110,
                onChanged: (v) => db.updateFormula(f.id, FormulasCompanion(outputQty: Value(v))),
              ),
              unitPicker(),
              if (ya.impliedYieldPct != null) Text('= ${fixed(ya.impliedYieldPct!, 1)}% yield', style: muted),
            ],
          ),
        if (f.outputMode == OutputMode.fromIngredients)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('100% = nothing lost. Use less if roasting, frying or drying loses weight (e.g. 95%).', style: muted),
          ),
        for (final w in warnings)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.amber),
                const SizedBox(width: 8),
                Expanded(child: Text(w)),
              ],
            ),
          ),
        if (f.outputMode != OutputMode.counted) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('1 piece ='),
              DecimalField.optional(
                key: ValueKey('pw${output.id}'),
                value: pieceG,
                suffix: 'g',
                hint: 'optional',
                width: 110,
                onOptionalChanged: (v) => db.setPieceWeight(output.id, v),
              ),
              if (pieceG != null && pieceG > zero && outGrams != null)
                Builder(
                  builder: (_) {
                    final p = piecesFrom(outGrams, pieceG);
                    return Text(
                      '≈ ${p.whole} pieces per batch'
                      '${p.leftoverGrams > zero ? ' (+${qtyText(p.leftoverGrams, maxScale: 1)} g left)' : ''}',
                      style: t.textTheme.titleSmall,
                    );
                  },
                )
              else
                Text('Set to see pieces per batch and cost per piece', style: muted),
            ],
          ),
        ],
      ],
    );
  }

  /// Switches output mode keeping the numbers sensible.
  void _switchMode(OutputMode mode, Rational? outQty, Rational? outGrams, Rational? pieceG) {
    final f = formula;
    final output = store.item(f.outputItemId)!;
    final stockDim = Units.parse(output.stockUnit).dimension;
    final massUnit = stockDim == Dimension.mass || stockDim == Dimension.volume ? output.stockUnit : 'kg';
    var companion = FormulasCompanion(outputMode: Value(mode));
    if (mode == OutputMode.counted) {
      final estimate = pieceG != null && outGrams != null ? piecesFrom(outGrams, pieceG).whole : BigInt.zero;
      companion = companion.copyWith(
        outputUnit: const Value('pcs'),
        outputQty: Value(
          estimate > BigInt.zero
              ? Rational(estimate)
              : f.outputUnit == 'pcs'
              ? f.outputQty
              : one,
        ),
      );
    } else if (f.outputMode == OutputMode.counted) {
      companion = companion.copyWith(outputUnit: Value(massUnit));
      if (mode == OutputMode.weighed && outGrams != null) {
        try {
          final q = outGrams * store.converter(output.id).factor(Units.g, Units.parse(massUnit));
          companion = companion.copyWith(outputQty: Value(q));
        } on UnitConversionError {
          // keep the previous quantity; the user can type the weighed amount
        }
      }
    } else if (mode == OutputMode.weighed && outQty != null) {
      companion = companion.copyWith(outputQty: Value(outQty));
    }
    store.db.updateFormula(f.id, companion);
  }
}

/// Changes a recipe line's unit keeping the same amount (1 kg → 1000 g),
/// using the item's conversions (docs R2).
Future<void> changeLineUnit(RiekiStore store, FormulaLineRow l, String to) async {
  if (to == l.unit) return;
  var qty = l.qty;
  try {
    qty = l.qty * store.converter(l.itemId).factor(Units.parse(l.unit), Units.parse(to));
  } catch (_) {
    // No conversion known: keep the number, the unit list only offers convertible units.
  }
  await store.db.updateFormulaLine(l.id, FormulaLinesCompanion(qty: Value(qty), unit: Value(to)));
}

/// "Is this recipe complete?" — the cost is only right when everything that
/// goes into one batch is listed. Hidden once every point is covered.
class RecipeCheck extends StatelessWidget {
  final RiekiStore store;
  final FormulaRow formula;
  const RecipeCheck({super.key, required this.store, required this.formula});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final lines = store.linesOf(formula.id);
    final directs = store.directCostsOf(formula.id);
    final out = store.item(formula.outputItemId);
    final semi = out != null && store.stockClassOfItem(out) == StockClass.semiFinished;
    final packing = lines.any((l) {
      final i = store.item(l.itemId);
      return i != null && store.stockClassOfItem(i) == StockClass.packing;
    });
    final input = store.pack.inputTerm;
    final checks = [
      ('Every $input for one ${store.pack.runTerm.toLowerCase()} (${lines.length} added)', lines.length >= 2),
      if (!semi) ('Packing — pouch, box, label (add them like $input)', packing),
      ('Gas, electricity and labour — under "Direct costs"', directs.isNotEmpty),
    ];
    if (checks.every((c) => c.$2)) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(top: 12),
      color: t.colorScheme.secondaryContainer.withValues(alpha: .6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Make this ${store.pack.formulaTerm.toLowerCase()} complete', style: t.textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(
              'The cost is right only when everything that goes into one ${store.pack.runTerm.toLowerCase()} is here.',
              style: t.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            for (final (text, done) in checks)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      done ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 18,
                      color: done ? RiekiColors.profit : t.colorScheme.outline,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        text,
                        style: done ? t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant) : t.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
