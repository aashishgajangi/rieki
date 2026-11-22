import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import '../../widgets/decimal_field.dart';
import '../../widgets/gst_choice.dart';
import '../items/set_price_dialog.dart' show fullCostOf;

/// Opens the step-by-step recipe guide. Returns the new formula id.
Future<int?> showRecipeWizard(BuildContext context) => Navigator.of(context).push<int>(
  MaterialPageRoute(fullscreenDialog: true, builder: (_) => const RecipeWizard()),
);

/// One line in the guide: an existing item, or a new one with its cost.
class _Line {
  ItemRow? item;
  String newName = '';
  String newUnit = 'kg';
  Rational? newCost; // per newUnit
  Rational qty = one;
  String unit = 'kg';

  String get name => item?.name ?? newName;
  bool get ready => (item != null || (newName.trim().isNotEmpty && newCost != null)) && qty > zero;
}

/// "Make a recipe", one question per screen: product → ingredients →
/// packing → gas/labour → (saved) → price and profit. Creates new items as
/// it goes, so nothing has to be set up in Items first. Nothing is written
/// until the cost step.
class RecipeWizard extends StatefulWidget {
  const RecipeWizard({super.key});
  @override
  State<RecipeWizard> createState() => _RecipeWizardState();
}

class _RecipeWizardState extends State<RecipeWizard> {
  int step = 0;
  final name = TextEditingController();
  String sellUnit = 'pcs';
  Rational perBatch = di(20);
  Rational? pieceGrams;

  /// First time making it: the count isn't known yet. Rieki estimates it
  /// from the ingredients' weight ÷ one piece, and the first recorded batch
  /// corrects it (Production offers that).
  bool countKnown = true;
  Rational? productGst;
  final ingredients = <_Line>[_Line()];
  final packing = <_Line>[];
  Rational? gas, power, labour;
  String? error;
  bool saving = false;
  int? formulaId;
  int? productId;
  Rational? price;
  int gen = 0;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  bool get pieces => sellUnit == 'pcs';
  RiekiStore get store => AppScope.read(context);
  String get term => store.pack.formulaTerm.toLowerCase();
  String get run => store.pack.runTerm.toLowerCase();

  static const _titles = ['Product', 'Ingredients', 'Packing', 'Gas & labour', 'Price & profit'];

  void _next() {
    setState(() => error = null);
    switch (step) {
      case 0:
        final n = name.text.trim();
        if (n.isEmpty) return setState(() => error = 'Type the product name');
        if (store.activeItems.any((i) => i.name.toLowerCase() == n.toLowerCase())) {
          return setState(() => error = '"$n" already exists. Use another name, or open it in ${store.pack.formulaTerm}s.');
        }
        if (pieces && countKnown && perBatch <= zero) return setState(() => error = 'How many pieces does one $run make?');
        if (pieces && !countKnown && (pieceGrams == null || pieceGrams! <= zero)) {
          return setState(() => error = 'Roughly how much does one piece weigh? A guess is fine.');
        }
        if (productGst == null) return setState(() => error = 'Choose the GST you charge customers on it');
      case 1:
        final ok = ingredients.where((l) => l.ready).toList();
        if (ok.isEmpty) return setState(() => error = 'Add at least one ${store.pack.inputTerm.replaceAll(RegExp(r's$'), '')}');
        if (ingredients.any((l) => !l.ready && l.name.isNotEmpty)) {
          return setState(() => error = 'Finish or remove the line "${ingredients.firstWhere((l) => !l.ready && l.name.isNotEmpty).name}"');
        }
        if (pieces && !countKnown) {
          final e = _estimate();
          if (e == null) {
            return setState(() {
              countKnown = true;
              error = 'Rieki can\'t weigh these ${store.pack.inputTerm}. Go back one step and type your best guess of pieces.';
            });
          }
          perBatch = e.$2;
        }
      case 2:
        if (packing.any((l) => !l.ready && l.name.isNotEmpty)) {
          return setState(() => error = 'Finish or remove the packing line "${packing.firstWhere((l) => !l.ready && l.name.isNotEmpty).name}"');
        }
      case 3:
        _save();
        return;
    }
    setState(() => step++);
  }

  /// (batch grams, estimated whole pieces) from the ready ingredient lines,
  /// or null when none of them has a weight.
  (Rational, Rational)? _estimate() {
    if (pieceGrams == null || pieceGrams! <= zero) return null;
    var grams = zero;
    for (final l in ingredients.where((l) => l.ready)) {
      final conv = l.item != null ? store.converter(l.item!.id) : UnitConverter(Units.parse(l.newUnit));
      grams += gramsOf(l.qty, Units.parse(l.unit), conv) ?? zero;
    }
    if (grams <= zero) return null;
    final n = Rational(piecesFrom(grams, pieceGrams!).whole);
    return (grams, n < one ? one : n);
  }

  Future<int> _itemFor(_Line l, {required bool isPacking}) async {
    if (l.item != null) return l.item!.id;
    return store.db.saveItem(
      ItemsCompanion.insert(
        name: l.newName.trim(),
        kind: ItemKind.purchased,
        stockUnit: l.newUnit,
        category: Value(isPacking ? 'Packing material' : 'Raw material'),
        tracking: store.pack.defaultTracking,
        gstRate: zero, // not asked here: each purchase takes the rate from its bill
        standardCost: Value(l.newCost),
        stockClass: Value(isPacking ? StockClass.packing : null),
      ),
      const [],
    );
  }

  /// Writes everything in one go: new items, the product, the recipe.
  Future<void> _save() async {
    setState(() => saving = true);
    try {
      final db = store.db;
      final ids = await db.transaction(() async {
        final product = await db.saveItem(
          ItemsCompanion.insert(
            name: name.text.trim(),
            kind: ItemKind.manufactured,
            stockUnit: sellUnit,
            category: Value(store.pack.categories.contains('Finished goods') ? 'Finished goods' : ''),
            tracking: Tracking.none,
            gstRate: productGst!,
          ),
          const [],
        );
        if (pieces && pieceGrams != null && pieceGrams! > zero) await db.setPieceWeight(product, pieceGrams);
        final f = await db.createFormula(product, pieces ? perBatch : one, sellUnit);
        if (!pieces) {
          await db.updateFormula(f, const FormulasCompanion(outputMode: Value(OutputMode.fromIngredients)));
        }
        for (final l in ingredients.where((l) => l.ready)) {
          await db.addFormulaLine(f, await _itemFor(l, isPacking: false), l.qty, l.unit);
        }
        for (final l in packing.where((l) => l.ready)) {
          // Packing is asked per piece; the recipe holds one batch.
          await db.addFormulaLine(f, await _itemFor(l, isPacking: true), pieces ? l.qty * perBatch : l.qty, l.unit);
        }
        for (final (n, v) in [('Gas', gas), ('Electricity', power), ('Labour', labour)]) {
          if (v != null && v > zero) await db.addDirectCost(f, n, v, false);
        }
        return (f, product);
      });
      // Let the live store pick up the new recipe before showing its cost.
      for (var i = 0; i < 50 && store.formulas.every((x) => x.id != ids.$1); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
      setState(() {
        formulaId = ids.$1;
        productId = ids.$2;
        saving = false;
        step = 4;
      });
    } catch (e) {
      setState(() {
        saving = false;
        error = '$e';
      });
    }
  }

  Future<void> _finish() async {
    final before = _before(store);
    if (productId != null && before != null) {
      await (store.db.update(store.db.items)..where((i) => i.id.equals(productId!))).write(ItemsCompanion(salePrice: Value(before)));
    }
    if (mounted) Navigator.of(context).pop(formulaId);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = AppScope.of(context);
    return PopScope(
      canPop: step == 0 || step == 4,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && step > 0 && step < 4) setState(() => step--);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Make a $term'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(36),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  for (var i = 0; i < _titles.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: i <= step ? t.colorScheme.primary : t.colorScheme.outlineVariant,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _titles[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.textTheme.labelSmall?.copyWith(color: i == step ? t.colorScheme.primary : t.colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        body: ListView(
          key: ValueKey('step$step'), // each step starts at the top
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: switch (step) {
                0 => _productStep(t, s),
                1 => _linesStep(t, s, ingredients, packingStep: false),
                2 => _linesStep(t, s, packing, packingStep: true),
                3 => _costsStep(t),
                _ => _resultStep(t, s),
              },
            ),
            if (error != null) ...[const SizedBox(height: 12), Banner2(error!)],
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                if (step > 0 && step < 4) TextButton(onPressed: () => setState(() => step--), child: const Text('Back')),
                const Spacer(),
                if ((step == 2 && packing.isEmpty) || (step == 3 && gas == null && power == null && labour == null))
                  Flexible(
                    child: TextButton(
                      onPressed: _next,
                      child: Text(step == 2 ? 'No packing' : 'Skip', overflow: TextOverflow.ellipsis),
                    ),
                  ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(110, 50)),
                  onPressed: saving ? null : (step == 4 ? _finish : _next),
                  child: Text(switch (step) {
                    3 => 'See the cost',
                    4 => 'Done',
                    _ => 'Next',
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _q(ThemeData t, String q, String help) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(q, style: t.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(help, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
      const SizedBox(height: 16),
    ],
  );

  Widget _productStep(ThemeData t, RiekiStore s) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _q(t, 'What do you make?', 'One product per $term. You can make more afterwards.'),
      TextField(
        controller: name,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: 'Product name', hintText: 'e.g. ${s.pack.productExamples}'),
      ),
      const SizedBox(height: 20),
      Text('How do you sell it?', style: t.textTheme.titleSmall),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (u, l) in const [('pcs', 'By piece / packet'), ('kg', 'By weight (kg)'), ('l', 'By volume (litre)')])
            ChoiceChip(label: Text(l), selected: sellUnit == u, onSelected: (_) => setState(() => sellUnit = u)),
        ],
      ),
      const SizedBox(height: 20),
      if (pieces) ...[
        Text('Do you know how many pieces one $run makes?', style: t.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(label: const Text('Yes, I know'), selected: countKnown, onSelected: (_) => setState(() => countKnown = true)),
            ChoiceChip(label: const Text('Not sure yet'), selected: !countKnown, onSelected: (_) => setState(() => countKnown = false)),
          ],
        ),
        const SizedBox(height: 12),
        if (countKnown) ...[
          Row(
            children: [
              Expanded(child: Text('Pieces in one $run', style: t.textTheme.bodyMedium)),
              DecimalField(value: perBatch, allowZero: false, width: 100, onChanged: (v) => perBatch = v),
            ],
          ),
          const SizedBox(height: 4),
          Text('For example ${s.pack.runExample}.', style: t.textTheme.bodySmall),
        ] else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: t.colorScheme.secondaryContainer.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(10)),
            child: Text(
              'No problem — that is normal the first time.\n'
              '1. Tell Rieki roughly what one piece weighs (below).\n'
              '2. Rieki works out the pieces from the weight of your ${s.pack.inputTerm}.\n'
              '3. After your first $run, count the pieces when you record it in Production — Rieki corrects the $term for you.',
              style: t.textTheme.bodyMedium,
            ),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                countKnown
                    ? 'Weight of one piece (optional)\nThen Rieki also shows cost and profit per kg'
                    : 'About how much does one piece weigh?\nA guess is fine — e.g. a ladoo ≈ 30 g',
                style: t.textTheme.bodyMedium,
              ),
            ),
            DecimalField.optional(
              value: pieceGrams,
              suffix: 'g',
              hint: 'e.g. 50',
              width: 110,
              onOptionalChanged: (v) => setState(() => pieceGrams = v),
            ),
          ],
        ),
      ] else
        Text(
          'Rieki works out how much one $run makes from the weight of the ${s.pack.inputTerm}. '
          'You can enter the weighed output later in the $term.',
          style: t.textTheme.bodyMedium,
        ),
      const SizedBox(height: 20),
      GstChoice(value: productGst, forSale: true, onChanged: (v) => setState(() => productGst = v)),
    ],
  );

  Widget _linesStep(ThemeData t, RiekiStore s, List<_Line> lines, {required bool packingStep}) {
    final used = {for (final l in [...ingredients, ...packing]) l.item?.id};
    final options = s.activeItems.where((i) => i.kind != ItemKind.manufactured || s.formulaForItem(i.id) != null).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        packingStep
            ? _q(t, pieces ? 'Packing for one piece' : 'Packing for one $run',
                pieces ? 'Pouch, box, label, sticker… and how many of each go on one piece.' : 'Bags, boxes, labels for the whole $run.')
            : _q(t, 'What goes into one $run?',
                'Every ${s.pack.inputTerm.replaceAll(RegExp(r's$'), '')} and how much. Pick from your items, or type a new name — Rieki adds it.'),
        for (final (i, l) in lines.indexed)
          _LineEditor(
            key: ValueKey('${packingStep ? 'p' : 'i'}$i-$gen'),
            line: l,
            options: options.where((o) => o.id == l.item?.id || !used.contains(o.id)).toList(),
            store: s,
            packing: packingStep,
            onChanged: () => setState(() {}),
            onRemove: () => setState(() {
              lines.removeAt(i);
              gen++;
            }),
          ),
        if (!packingStep && pieces && !countKnown)
          Builder(builder: (_) {
            final e = _estimate();
            return Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(
                e == null
                    ? 'Rieki will estimate the pieces once these have a weight (kg or g).'
                    : 'About ${qtyText(e.$2)} pieces of ${qtyText(pieceGrams!)} g from ${qtyText(e.$1 / di(1000))} kg of ${s.pack.inputTerm} '
                        '(some weight is lost in cooking — count after your first $run).',
                style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.primary),
              ),
            );
          }),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => lines.add(_Line()
              ..unit = packingStep ? 'pcs' : 'kg'
              ..newUnit = packingStep ? 'pcs' : 'kg')),
            icon: const Icon(Icons.add),
            label: Text(packingStep ? 'Add packing' : 'Add another'),
          ),
        ),
      ],
    );
  }

  Widget _costsStep(ThemeData t) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _q(t, 'Gas, electricity and labour for one $run', 'Roughly is fine — you can change it later. Leave empty what you don\'t count.'),
      for (final (label, value, set) in [
        ('Gas / fuel', gas, (Rational? v) => gas = v),
        ('Electricity', power, (Rational? v) => power = v),
        ('Labour (wages for this $run)', labour, (Rational? v) => labour = v),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(child: Text(label, style: t.textTheme.titleSmall)),
              DecimalField.optional(value: value, prefix: '₹', hint: '0', width: 130, onOptionalChanged: (v) => setState(() => set(v))),
            ],
          ),
        ),
    ],
  );

  /// Typed prices include GST when Settings says so (docs R26a), like
  /// every other price box; stored before GST.
  bool _incl(RiekiStore s) => s.pricesInclGst && s.salesSvc.chargesGst;
  Rational? _before(RiekiStore s) {
    final p = price, item = productId == null ? null : s.item(productId!);
    if (p == null || item == null) return p;
    return _incl(s) ? priceBeforeGst(p, item.gstRate) : p;
  }

  Widget _resultStep(ThemeData t, RiekiStore s) {
    final item = productId == null ? null : s.item(productId!);
    final cost = item == null ? null : fullCostOf(s, item);
    if (item == null || cost == null) {
      return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
    }
    final u = unitWord(item.stockUnit);
    final incl = _incl(s), gst = s.salesSvc.chargesGst;
    final p = price, before = _before(s);
    final profit = before == null ? null : UnitProfit(before, cost);
    // A margin chip rounds the customer's price up to a whole rupee and
    // shows the margin that price really gives.
    Rational chipPrice(int m) {
      final ex = priceForMargin(cost, di(m));
      return ceilToStep(incl ? priceWithGst(ex, item.gstRate) : ex, one);
    }
    Rational chipBefore(Rational typed) => incl ? priceBeforeGst(typed, item.gstRate) : typed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _q(t, '${item.name} costs ${inr(cost)} per $u', 'Ingredients, packing, gas and labour for one $run, divided by what it makes.'),
        Text(
          'What will you sell it for? (per $u${gst ? ', ${incl ? 'including' : 'before'} GST' : ''})',
          style: t.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in [20, 30, 40, 50])
              ChoiceChip(
                label: Text('${inr(chipPrice(m))} · ${fixed(marginPctOf(chipBefore(chipPrice(m)), cost), 0)}% margin'),
                selected: p != null && p == chipPrice(m),
                onSelected: (_) => setState(() {
                  price = chipPrice(m);
                  gen++;
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(child: Text('Or type your price')),
            DecimalField.optional(
              key: ValueKey('wizprice$gen'),
              value: p,
              prefix: '₹',
              hint: 'price',
              width: 130,
              onOptionalChanged: (v) => setState(() => price = v),
            ),
          ],
        ),
        if (profit != null) ...[
          const SizedBox(height: 16),
          Card(
            color: profit.profit >= zero ? t.colorScheme.primaryContainer : t.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profit.profit >= zero ? 'You earn ${inr(profit.profit)} on every $u' : 'You lose ${inr(-profit.profit)} on every $u',
                    style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (profit.marginPct != null)
                    Text('That is ${fixed(profit.marginPct!, 1)}% of the price before GST (your margin).'),
                  if (gst && p != null)
                    Text(incl
                        ? '${inr(before!)} + ${qtyText(item.gstRate)}% GST · customer pays ${inr(p)}'
                        : 'Customer pays ${inr(priceWithGst(p, item.gstRate))} incl. ${qtyText(item.gstRate)}% GST'),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'Tap Done to save. Billing uses this price, and the $term shows profit per piece, per kg and per $run.',
          style: t.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// One ingredient/packing line: pick an item or type a new one (+ its cost),
/// then how much.
class _LineEditor extends StatelessWidget {
  final _Line line;
  final List<ItemRow> options;
  final RiekiStore store;
  final bool packing;
  final VoidCallback onChanged, onRemove;
  const _LineEditor({
    super.key,
    required this.line,
    required this.options,
    required this.store,
    required this.packing,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final l = line;
    final isNew = l.item == null && l.newName.trim().isNotEmpty;
    final units = l.item != null ? store.converter(l.item!.id).usableUnits().map((u) => u.code).toList() : _unitsFor(l.newUnit);
    if (!units.contains(l.unit)) l.unit = units.first;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Autocomplete<ItemRow>(
                    initialValue: TextEditingValue(text: l.name),
                    displayStringForOption: (i) => i.name,
                    optionsBuilder: (v) => options.where((i) => i.name.toLowerCase().contains(v.text.toLowerCase())),
                    onSelected: (i) {
                      l
                        ..item = i
                        ..newName = ''
                        ..unit = i.stockUnit;
                      onChanged();
                    },
                    fieldViewBuilder: (c, ctrl, focus, _) => TextField(
                      controller: ctrl,
                      focusNode: focus,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: packing ? 'Packing item' : 'Item',
                        hintText: packing ? 'e.g. Pouch, Box, Label' : 'Pick or type a new one',
                      ),
                      onChanged: (v) {
                        if (l.item != null && v != l.item!.name) l.item = null;
                        l.newName = v;
                        onChanged();
                      },
                    ),
                  ),
                ),
                IconButton(tooltip: 'Remove', onPressed: onRemove, icon: const Icon(Icons.close)),
              ],
            ),
            if (isNew) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text('New item — what do you pay?', style: t.textTheme.bodyMedium)),
                  DecimalField.optional(value: l.newCost, prefix: '₹', hint: 'price', width: 100, onOptionalChanged: (v) {
                    l.newCost = v;
                    onChanged();
                  }),
                  const SizedBox(width: 6),
                  DropdownButton<String>(
                    value: l.newUnit,
                    items: [for (final u in packing ? const ['pcs'] : const ['kg', 'l', 'pcs']) DropdownMenuItem(value: u, child: Text('per $u'))],
                    onChanged: (u) {
                      l.newUnit = u!;
                      l.unit = u == 'kg' ? 'g' : (u == 'l' ? 'ml' : u);
                      onChanged();
                    },
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Text(packing ? 'How many' : 'How much', style: t.textTheme.bodyMedium),
                const Spacer(),
                DecimalField(value: l.qty, allowZero: false, width: 90, onChanged: (v) {
                  l.qty = v;
                  onChanged();
                }),
                const SizedBox(width: 6),
                DropdownButton<String>(
                  value: l.unit,
                  items: [
                    for (final u in units) DropdownMenuItem(value: u, child: Text(u)),
                  ],
                  onChanged: (u) {
                    l.unit = u!;
                    onChanged();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static List<String> _unitsFor(String stock) => switch (stock) {
    'kg' => const ['g', 'kg'],
    'l' => const ['ml', 'l'],
    _ => const ['pcs'],
  };
}
