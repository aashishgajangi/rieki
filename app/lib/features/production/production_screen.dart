import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../labels/label_screen.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/production_service.dart';
import '../../data/stock_service.dart' show PurchaseDraft;
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/capacity_note.dart';
import '../../widgets/common.dart';
import '../../widgets/help_texts.dart';
import '../../widgets/decimal_field.dart';
import '../recipes/recipe_costing_screen.dart' show explainError;
import '../purchase/purchase_screen.dart' show PurchaseEditor;
import '../stock/stock_screen.dart' show expiryText, expiryColor, StockDetail;
import '../../widgets/needs_first.dart';

Color _varColor(Rational v) => v > zero ? RiekiColors.loss : RiekiColors.profit;

/// Variances smaller than half a paisa are rounding leftovers, not real.
bool _real(Rational v) => roundMoney(v) != zero;
String _signed(Rational v) =>
    '${v > zero
        ? '+'
        : v < zero
        ? '−'
        : ''}${inr(v.abs())}';

class ProductionScreen extends StatelessWidget {
  const ProductionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final term = store.pack.runTerm;
    void openNew() =>
        Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const RunEditor()));
    final topRuns = store.runs.where((r) => r.parentRunId == null).toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          help: Help.production,
          title: 'Production',
          subtitle: 'Make a ${term.toLowerCase()}: ingredients leave stock, finished goods arrive at true cost',
          action: FilledButton.icon(
            onPressed: store.formulas.isEmpty ? null : openNew,
            icon: const Icon(Icons.add),
            label: Text('New ${term.toLowerCase()}'),
          ),
        ),
        const SizedBox(height: 18),
        if (topRuns.isEmpty)
          EmptyState(
            icon: Icons.precision_manufacturing_outlined,
            title: 'Nothing produced yet',
            message: store.formulas.isEmpty
                ? 'Create a ${store.pack.formulaTerm.toLowerCase()} first, then record each batch you make here.'
                : 'Record each batch you make — what you used and what came out.',
            action: store.formulas.isEmpty
                ? null
                : FilledButton(onPressed: openNew, child: Text('Record first ${term.toLowerCase()}')),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, r) in topRuns.indexed) ...[
                  if (i > 0) Divider(height: 1, color: t.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  Builder(
                    builder: (_) {
                      final item = store.item(r.outputItemId);
                      final unitCost = r.totalCost / r.outputStockQty;
                      final variance = unitCost - r.standardUnitCost;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        onTap: () => showEditor(context, RunDetail(runId: r.id)),
                        leading: CircleAvatar(
                          backgroundColor: t.colorScheme.primaryContainer,
                          child: Icon(Icons.precision_manufacturing, color: t.colorScheme.onPrimaryContainer, size: 20),
                        ),
                        title: Text(
                          '${item?.name ?? '?'} · ${qtyText(r.outputQty)} ${r.outputUnit}',
                          style: r.reversed ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Pill(fmtDate(r.runDate)),
                              Pill(store.lot(r.lotId)?.batchNo ?? '', color: t.colorScheme.tertiary),
                              if (r.reversed)
                                Pill('Reversed', color: t.colorScheme.error)
                              else if (_real(variance))
                                Pill('${_signed(variance)}/${item?.stockUnit} vs recipe', color: _varColor(variance)),
                            ],
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${inr(unitCost)}/${item?.stockUnit}', style: t.textTheme.titleSmall?.merge(tabular)),
                            Text(inr(r.totalCost), style: t.textTheme.bodySmall?.merge(tabular)),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Record a production batch: planned vs actual, live cost.
class RunEditor extends StatefulWidget {
  /// Opens with this recipe already chosen (e.g. from billing when stock ran out).
  final int? formulaId;
  const RunEditor({super.key, this.formulaId});
  @override
  State<RunEditor> createState() => _RunEditorState();
}

class _RunEditorState extends State<RunEditor> {
  late RunDraft? draft = widget.formulaId == null ? null : RunDraft(widget.formulaId!);
  String? error;
  bool posting = false;
  int fieldGen = 0; // resets input fields when the recipe or batches change

  void _select(int formulaId) => setState(() {
    draft = RunDraft(formulaId);
    error = null;
    fieldGen++;
  });

  Future<void> _post(RiekiStore store) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Record this batch?'),
        content: const Text(
          'Ingredients are taken out of stock and the finished goods are added. '
          'If something is wrong you can reverse it while the batch is unused.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Check again')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Record')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => posting = true);
    try {
      final d = draft!;
      await store.production.post(d);
      if (mounted) await _offerRecount(store, d);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() {
        posting = false;
        error = _explain(e, store);
      });
    }
  }

  /// Sold by the piece and this batch made a different count than the
  /// recipe says (normal the first time): offer to use the real count.
  Future<void> _offerRecount(RiekiStore store, RunDraft d) async {
    final f = store.formulas.where((x) => x.id == d.formulaId).firstOrNull;
    if (f == null || d.outputQty == null || d.batches <= zero) return;
    if (f.outputMode == OutputMode.fromIngredients) return _offerYield(store, d, f);
    if (f.outputUnit != 'pcs') return _offerWeighed(store, d, f);
    final made = d.outputQty! / d.batches;
    if (made == f.outputQty || made <= zero) return;
    final name = store.item(f.outputItemId)?.name ?? '';
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Update the recipe?'),
        content: Text(
          'The recipe for $name says one ${store.pack.runTerm.toLowerCase()} makes ${qtyText(f.outputQty)} pcs. '
          'This one made ${qtyText(made)} pcs.\n\n'
          'Use ${qtyText(made)} pcs from now on? The cost and profit per piece follow the real count; '
          'packing per piece is adjusted too.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep as it is')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text('Use ${qtyText(made)} pcs')),
        ],
      ),
    );
    if (yes == true) await store.db.setPiecesPerBatch(f.id, made);
  }

  /// Output worked out from the ingredients: learn the real yield %.
  Future<void> _offerYield(RiekiStore store, RunDraft d, FormulaRow f) async {
    final y = store.production.runYieldPct(d, f, d.outputQty!);
    if (y == null || y <= zero || y > hundred) return;
    final real = roundTo(y, 1);
    if (real == f.yieldPct) return;
    final name = store.item(f.outputItemId)?.name ?? '';
    final yes = await _ask(
      'The recipe for $name expects ${fixed(f.yieldPct, 1)}% yield. This batch gave ${fixed(real, 1)}%.\n\n'
          'Use ${fixed(real, 1)}% from now on? Cost per ${f.outputUnit} follows the real output.',
      'Use ${fixed(real, 1)}%',
    );
    if (yes) await store.db.updateFormula(f.id, FormulasCompanion(yieldPct: Value(real)));
  }

  /// Weighed output: learn what one batch really gives.
  Future<void> _offerWeighed(RiekiStore store, RunDraft d, FormulaRow f) async {
    final made = d.outputQty! / d.batches;
    if (made == f.outputQty || made <= zero) return;
    final name = store.item(f.outputItemId)?.name ?? '';
    final yes = await _ask(
      'The recipe for $name says one ${store.pack.runTerm.toLowerCase()} gives ${qtyText(f.outputQty)} ${f.outputUnit}. '
          'This one gave ${qtyText(made)} ${f.outputUnit}.\n\nUse ${qtyText(made)} ${f.outputUnit} from now on?',
      'Use ${qtyText(made)} ${f.outputUnit}',
    );
    if (yes) await store.db.updateFormula(f.id, FormulasCompanion(outputQty: Value(made)));
  }

  Future<bool> _ask(String text, String yesLabel) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Update the recipe?'),
          content: Text(text),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep as it is')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yesLabel)),
          ],
        ),
      ) ==
      true;

  String _explain(Object e, RiekiStore store) => switch (e) {
    InsufficientStock(:final itemId, :final requested, :final available) =>
      'Not enough ${store.nameOf(itemId)}: need ${qtyText(requested)} ${store.item(int.parse(itemId))?.stockUnit}, '
          'stock has ${qtyText(available)}. Enter a purchase first, or reduce the quantity.',
    _ => explainError(e, store),
  };

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final formulas = [...store.formulas]
      ..sort((a, b) => (store.item(a.outputItemId)?.name ?? '').compareTo(store.item(b.outputItemId)?.name ?? ''));
    final d = draft;

    RunExec? exec;
    String? previewError;
    if (d != null) {
      try {
        exec = store.production.preview(d);
      } catch (e) {
        previewError = _explain(e, store);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('New ${store.pack.runTerm.toLowerCase()}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: exec == null || posting ? null : () => _post(store),
              icon: const Icon(Icons.check),
              label: const Text('Record'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 40 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text('What did you make?', style: t.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in formulas)
                ChoiceChip(
                  label: Text(store.item(f.outputItemId)?.name ?? '?'),
                  selected: d?.formulaId == f.id,
                  onSelected: (_) => _select(f.id),
                ),
            ],
          ),
          if (d != null) ...[
            const SizedBox(height: 16),
            if (error != null) ...[Banner2(error!), const SizedBox(height: 12)],
            _header(store, d),
            const SizedBox(height: 12),
            CapacityNote(formula: store.formulas.firstWhere((x) => x.id == d.formulaId)),
            const SizedBox(height: 12),
            if (_needs(store, d) case final needs when !needs.ready) needs
            else if (previewError != null) Banner2(previewError),
            _ingredients(store, d, exec),
            const SizedBox(height: 12),
            _output(store, d, exec),
            const SizedBox(height: 12),
            if (exec != null) _summary(store, exec),
          ],
        ],
      ),
    );
  }

  /// Complete this first: every ingredient in stock (or made now from its
  /// own recipe), with a direct fix for each one that is short.
  NeedsFirst _needs(RiekiStore store, RunDraft d) {
    final f = store.formulas.firstWhere((x) => x.id == d.formulaId);
    final lines = store.linesOf(f.id);
    FormulaCost? planned;
    try {
      planned = store.production.plan(f, d.batches);
    } catch (_) {}
    void open(Widget w) => Navigator.of(context)
        .push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => w))
        .then((_) => mounted ? setState(() {}) : null);
    final needs = [Need('${store.pack.formulaTerm} has ${store.pack.inputTerm}', lines.isNotEmpty)];
    for (var i = 0; i < lines.length; i++) {
      final item = store.item(lines[i].itemId);
      if (item == null) continue;
      final conv = store.converter(item.id);
      final unit = Units.parse(lines[i].unit);
      final plannedQ = planned == null ? null : conv.fromStock(planned.lines[i].issuedStockQty, unit);
      final stockQ = conv.fromStock(store.inventory.onHand('${item.id}'), unit);
      final need = d.actual[i] ?? plannedQ ?? zero;
      final ok = need <= stockQ || (store.formulaForItem(item.id) != null && d.makeSubRecipes);
      needs.add(
        Need(
          ok ? '${item.name} in stock' : '${item.name}: need ${qtyText(need)} ${lines[i].unit}, stock ${qtyText(stockQ)}',
          ok,
          [
            ('Add purchase', () => open(PurchaseEditor(initial: PurchaseDraft()..lines.first.itemId = item.id..lines.first.unit = item.stockUnit))),
            ('Count stock', () => open(StockDetail(itemId: item.id))),
          ],
        ),
      );
    }
    return NeedsFirst(needs: needs);
  }

  Widget _header(RiekiStore store, RunDraft d) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 14,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Batches '),
                DecimalField(
                  key: ValueKey('b${d.formulaId}'),
                  value: d.batches,
                  allowZero: false,
                  width: 90,
                  onChanged: (v) => setState(() {
                    d.batches = v;
                    d.actual.clear();
                    d.outputQty = null;
                    fieldGen++;
                  }),
                ),
              ],
            ),
            DateButton(value: d.date, label: 'Date', onChanged: (v) => setState(() => d.date = v ?? d.date)),
            SizedBox(
              width: 160,
              child: TextFormField(
                key: ValueKey('bn${d.formulaId}'),
                initialValue: d.batchNo,
                decoration: InputDecoration(labelText: 'Batch no.', hintText: store.production.defaultBatchNo(d.date)),
                onChanged: (v) => d.batchNo = v,
              ),
            ),
            DateButton(
              value: d.expiryEdited
                  ? d.expiry
                  : store.production.defaultExpiry(
                      store.formulas.firstWhere((f) => f.id == d.formulaId).outputItemId,
                      d.date,
                    ),
              label: 'Expiry (optional)',
              clearable: true,
              onChanged: (v) => setState(() {
                d.expiry = v;
                d.expiryEdited = true;
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ingredients(RiekiStore store, RunDraft d, RunExec? exec) {
    final t = Theme.of(context);
    final f = store.formulas.firstWhere((x) => x.id == d.formulaId);
    final lines = store.linesOf(f.id);
    FormulaCost? planned;
    try {
      planned = store.production.plan(f, d.batches);
    } catch (_) {}
    final muted = t.textTheme.labelMedium?.copyWith(color: t.colorScheme.onSurfaceVariant);
    var anySub = false;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Ingredients used', style: t.textTheme.titleSmall)),
                if (d.actual.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      d.actual.clear();
                      fieldGen++;
                    }),
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text('Same as recipe'),
                  ),
              ],
            ),
            Text('Planned from the recipe — change any quantity to what you really used (spilled, extra added…).', style: muted),
            const SizedBox(height: 10),
            for (var i = 0; i < lines.length; i++)
              Builder(
                builder: (_) {
                  final l = lines[i];
                  final item = store.item(l.itemId)!;
                  final conv = store.converter(l.itemId);
                  final unit = Units.parse(l.unit);
                  final plannedQ = planned == null ? null : conv.fromStock(planned.lines[i].issuedStockQty, unit);
                  final stockQ = conv.fromStock(store.inventory.onHand('${l.itemId}'), unit);
                  final actualQ = d.actual[i] ?? plannedQ ?? zero;
                  final short = actualQ > stockQ;
                  final isSub = store.formulaForItem(l.itemId) != null;
                  if (isSub && short) anySub = true;
                  final rl = exec?.summary.lines[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 170,
                          child: Text(item.name, style: t.textTheme.bodyLarge, overflow: TextOverflow.ellipsis),
                        ),
                        SizedBox(
                          width: 130,
                          child: Text('plan ${plannedQ == null ? '—' : qtyText(plannedQ)} ${l.unit}', style: muted),
                        ),
                        DecimalField(
                          key: ValueKey('a${d.formulaId}-$i-$fieldGen'),
                          value: actualQ,
                          suffix: l.unit,
                          width: 130,
                          onChanged: (v) => setState(() => d.actual[i] = v),
                        ),
                        if (short && isSub && d.makeSubRecipes)
                          Pill('will make ${qtyText(actualQ - maxR(stockQ, zero))} ${l.unit} now', color: Colors.indigo)
                        else
                          Pill(
                            'stock ${qtyInUnit(stockQ, l.unit)}',
                            color: short ? RiekiColors.loss : t.colorScheme.outline,
                          ),
                        if (rl != null) ...[
                          Text(inr(rl.actualCost), style: tabular),
                          if (_real(rl.totalVariance))
                            Text(
                              _signed(rl.totalVariance),
                              style: tabular.copyWith(color: _varColor(rl.totalVariance), fontSize: 12),
                            ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            if (anySub)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Make missing sub-recipes now'),
                subtitle: const Text('e.g. prepare the dough in this same step from its own recipe'),
                value: d.makeSubRecipes,
                onChanged: (v) => setState(() => d.makeSubRecipes = v),
              ),
          ],
        ),
      ),
    );
  }

  Widget _output(RiekiStore store, RunDraft d, RunExec? exec) {
    final t = Theme.of(context);
    final f = store.formulas.firstWhere((x) => x.id == d.formulaId);
    Rational? def;
    try {
      def = store.production.defaultOutputQty(d, f);
    } catch (_) {}
    final counted = f.outputMode == OutputMode.counted;
    // Yield of this batch, by weight, in words.
    String? yieldText;
    final outQ = d.outputQty ?? def;
    if (outQ != null) {
      final y = store.production.runYieldPct(d, f, outQ);
      final inG = store.production.inputGrams(d, f);
      final outG = gramsOf(outQ, Units.parse(f.outputUnit), store.converter(f.outputItemId));
      if (y != null && outG != null) {
        yieldText = 'Yield ${fixed(y, 1)}% — ${qtyText(roundTo(outG / di(1000), 3))} kg out of '
            '${qtyText(roundTo(inG / di(1000), 3))} kg of ${store.pack.inputTerm}'
            '${y > hundred ? ' (more than went in — check the output or a missing ingredient)' : ''}.';
      }
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(counted ? 'Pieces made' : 'Actual output', style: t.textTheme.titleSmall),
            DecimalField(
              key: ValueKey('o${d.formulaId}-$fieldGen'),
              value: d.outputQty ?? def ?? one,
              allowZero: false,
              suffix: f.outputUnit,
              width: 140,
              onChanged: (v) => setState(() => d.outputQty = v),
            ),
            if (def != null) Text('expected ${qtyText(def)} ${f.outputUnit}', style: t.textTheme.bodySmall),
            if (exec != null && exec.summary.outputPct != hundred)
              Pill(
                '${fixed(exec.summary.outputPct, 1)}% of expected',
                color: exec.summary.outputPct < hundred ? Colors.deepOrange : t.colorScheme.tertiary,
              ),
            if (yieldText != null) SizedBox(width: double.infinity, child: Text(yieldText, style: t.textTheme.bodyMedium)),
            TextButton.icon(
              onPressed: () => _yieldHelp(store, f),
              icon: const Icon(Icons.help_outline, size: 18),
              label: const Text('What is yield?'),
            ),
          ],
        ),
      ),
    );
  }

  void _yieldHelp(RiekiStore store, FormulaRow f) => showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('What is yield?'),
      content: SingleChildScrollView(
        child: Text(
          'Yield is how much finished product you get from the ingredients, by weight.\n\n'
          'Example: 2.35 kg of besan, sugar and ghee become 2.28 kg of ladoo → yield 97%. '
          'The 3% is lost to roasting (water dries out), sticking to the pan and tasting.\n\n'
          '• 100% = nothing lost.\n'
          '• Sweets and snacks: usually 90–98%.\n'
          '• Fried items can gain oil; boiled or baked items can lose a lot of water.\n\n'
          'Why it matters: the same ingredient cost spread over less product makes each kg or piece costlier. '
          'Weigh (or count) what comes out of your first few batches and record it here — '
          'Rieki then offers to use the real figure in the ${store.pack.formulaTerm.toLowerCase()}.',
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
    ),
  );

  Widget _summary(RiekiStore store, RunExec e) {
    final t = Theme.of(context);
    final item = store.item(e.formula.outputItemId)!;
    final s = e.summary;
    final conv = store.converter(item.id);
    final alt = [
      for (final u in ['pcs', 'kg'])
        if (u != item.stockUnit && conv.canConvert(Units.parse(u))) u,
    ];
    Widget kv(String k, String v, {Color? color, bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(k, style: TextStyle(color: t.colorScheme.onPrimary)),
          ),
          Text(
            v,
            style: tabular.copyWith(
              color: color ?? t.colorScheme.onPrimary,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
    final variance = s.unitCostVariance;
    return Card(
      color: t.colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This batch costs per ${unitWord(item.stockUnit)}',
              style: TextStyle(color: t.colorScheme.onPrimary.withValues(alpha: 0.8)),
            ),
            Text(
              inr(s.unitCost),
              style: t.textTheme.displaySmall?.copyWith(
                color: t.colorScheme.onPrimary,
                fontWeight: FontWeight.w700,
                fontFeatures: tabular.fontFeatures,
              ),
            ),
            for (final u in alt)
              Text(
                '${inr(costPerUnit(s.unitCost, Units.parse(u), conv))} per ${unitWord(u)}',
                style: TextStyle(color: t.colorScheme.onPrimary),
              ),
            const SizedBox(height: 12),
            kv('Ingredients (actual stock cost)', inr(s.materialCost)),
            kv('Direct costs', inr(s.actualDirectCost)),
            kv('Batch total', inr(s.totalCost), bold: true),
            Divider(color: t.colorScheme.onPrimary.withValues(alpha: 0.3)),
            kv('Recipe says per ${unitWord(item.stockUnit)}', inr(s.standardUnitCost)),
            kv(
              variance > zero
                  ? 'Costlier than recipe'
                  : variance < zero
                  ? 'Cheaper than recipe'
                  : 'Same as recipe',
              variance == zero ? '—' : '${_signed(variance)}/${item.stockUnit}',
              color: variance == zero ? null : (variance > zero ? const Color(0xFFFFB4A9) : const Color(0xFFB8F5C9)),
              bold: true,
            ),
            if (e.children.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final c in e.children)
                Text(
                  'Also makes ${qtyText(c.outputQty)} ${c.outputUnit} ${store.item(c.formula.outputItemId)?.name} '
                  '(${inr(c.summary.unitCost)}/${store.item(c.formula.outputItemId)?.stockUnit})',
                  style: TextStyle(color: t.colorScheme.onPrimary.withValues(alpha: 0.85), fontSize: 13),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A recorded batch: what went in, what came out, variance, reverse.
class RunDetail extends StatelessWidget {
  final int runId;
  const RunDetail({super.key, required this.runId});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final r = store.runs.where((x) => x.id == runId).firstOrNull;
    if (r == null) return const Scaffold(body: Center(child: Text('Batch not found')));
    final item = store.item(r.outputItemId)!;
    final lines = store.runLines.where((l) => l.runId == runId).toList();
    final children = store.runs.where((c) => c.parentRunId == runId).toList();
    final lot = store.lot(r.lotId);
    final unitCost = r.totalCost / r.outputStockQty;
    final pis = store.labels.packInStock(item);
    final packs = pis == null || pis <= zero ? null : (r.outputStockQty / pis).floor().toInt();
    return Scaffold(
      appBar: AppBar(
        title: Text(item.name),
        actions: [
          if (store.uses(Module.labels) && !r.reversed)
            IconButton(
              tooltip: 'Print packing labels',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => LabelScreen(itemId: item.id, lotId: r.lotId, count: packs == null || packs < 1 ? 1 : packs)),
              ),
              icon: const Icon(Icons.label_outline),
            ),
          if (!r.reversed && r.parentRunId == null)
            TextButton.icon(
              icon: const Icon(Icons.undo),
              label: const Text('Reverse'),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Reverse this batch?'),
                    content: const Text(
                      'Ingredients go back to stock and the finished goods are removed. '
                      'Only possible while none of this batch has been used or sold.',
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Reverse')),
                    ],
                  ),
                );
                if (ok != true || !context.mounted) return;
                try {
                  await store.production.reverse(runId);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e is ArgumentError ? '${e.message}' : '$e')));
                  }
                }
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Pill(fmtDate(r.runDate)),
              if (store.madeText(r.madeBy, r.madeOn) case final m?) Pill(m, color: t.colorScheme.outline),
              if (lot != null && lot.batchNo.isNotEmpty) Pill('Batch ${lot.batchNo}', color: t.colorScheme.tertiary),
              if (lot?.expiry != null)
                Pill(expiryText(lot!.expiry!), color: expiryColor(lot.expiry) ?? t.colorScheme.outline),
              if (r.reversed) Pill('Reversed', color: t.colorScheme.error),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${qtyText(r.outputQty)} ${r.outputUnit} made · ${inr(unitCost)}/${item.stockUnit}',
            style: t.textTheme.titleLarge?.merge(tabular),
          ),
          Text(
            'Recipe standard ${inr(r.standardUnitCost)}/${item.stockUnit} · '
            'output ${fixed(r.outputStockQty / r.plannedStockQty * hundred, 1)}% of expected',
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Text('Ingredients', style: t.textTheme.titleSmall),
          for (final l in lines)
            Builder(
              builder: (_) {
                final it = store.item(l.itemId);
                final v = l.actualCost - l.plannedQty * l.plannedUnitCost;
                final dq = l.actualQty - l.plannedQty;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(it?.name ?? '?'),
                  subtitle: Text(
                    'used ${qtyText(l.actualQty)} ${it?.stockUnit} · planned ${qtyText(l.plannedQty)}'
                    '${dq != zero ? ' (${dq > zero ? '+' : ''}${qtyText(dq)})' : ''}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(inr(l.actualCost), style: tabular),
                      if (_real(v)) Text(_signed(v), style: tabular.copyWith(fontSize: 12, color: _varColor(v))),
                    ],
                  ),
                );
              },
            ),
          const Divider(),
          _kv(context, 'Ingredients', inr(r.materialCost)),
          _kv(context, 'Direct costs', inr(r.directCost)),
          _kv(context, 'Batch total', inr(r.totalCost), bold: true),
          if (children.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Made in the same step', style: t.textTheme.titleSmall),
            for (final c in children)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text('${store.item(c.outputItemId)?.name} · ${qtyText(c.outputQty)} ${c.outputUnit}'),
                trailing: Text(
                  '${inr(c.totalCost / c.outputStockQty)}/${store.item(c.outputItemId)?.stockUnit}',
                  style: tabular,
                ),
              ),
          ],
          if (r.notes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(r.notes)),
        ],
      ),
    );
  }

  Widget _kv(BuildContext context, String k, String v, {bool bold = false}) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(k, style: bold ? t.textTheme.titleMedium : null)),
          Text(v, style: (bold ? t.textTheme.titleMedium : t.textTheme.bodyLarge)?.merge(tabular)),
        ],
      ),
    );
  }
}
