import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../widgets/barcode_scan.dart';
import '../../widgets/food_mark.dart';
import '../../widgets/gst_split.dart';
import '../../data/store.dart';
import '../../widgets/decimal_field.dart';
import '../../widgets/gst_choice.dart';
import '../../theme.dart' show RiekiColors;
import 'set_price_dialog.dart' show fullCostOf;

/// GST rate quick picks (current slabs after the Sept 2025 rationalisation,
/// plus special rates). Any other rate can be typed.

class _ConvDraft {
  Rational fromQty;
  String fromUnit;
  Rational toQty;
  String toUnit;
  _ConvDraft(this.fromQty, this.fromUnit, this.toQty, this.toUnit);
}

/// Another selling unit with its own price (docs R1b), as typed.
class _UnitPriceDraft {
  String unit;
  Rational? typed;
  final Rational? typed0, stored0;
  _UnitPriceDraft(this.unit, this.typed, {this.typed0, this.stored0});
}

class ItemEditor extends StatefulWidget {
  final ItemRow? item;
  const ItemEditor({super.key, this.item});
  @override
  State<ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<ItemEditor> {
  late final store = AppScope.read(context);
  late final name = TextEditingController(text: widget.item?.name ?? '');
  late final category = TextEditingController(text: widget.item?.category ?? '');
  late final hsn = TextEditingController(text: widget.item?.hsn ?? '');
  late ItemKind kind = widget.item?.kind ?? ItemKind.purchased;
  late String stockUnit = widget.item?.stockUnit ?? store.pack.preferredUnits.first;
  late Tracking tracking = widget.item?.tracking ?? store.pack.defaultTracking;
  late bool expiry = widget.item?.expiryTracked ?? store.pack.expiry;
  late int? shelfLife = widget.item?.shelfLifeDays;
  late bool warranty = widget.item?.warrantyTracked ?? false;

  /// Bills take it out of stock (docs R11a). New items follow the Stock module.
  late bool trackStock = widget.item?.trackStock ?? store.uses(Module.stock);
  bool get _tracks => kind != ItemKind.purchased || trackStock;
  late int? warrantyMonths = widget.item?.warrantyMonths;
  /// Null until chosen for a new item — never silently 5%.
  late Rational? gst = widget.item?.gstRate;
  String? gstError;
  late Rational? stdCost = widget.item?.standardCost;
  late Rational? salePrice = widget.item?.salePrice;

  /// Prices typed including GST (Settings → GST, docs R26a); stored before.
  late final bool inclGst = store.pricesInclGst;
  late final Rational? _typed0 = salePrice == null ? null : (inclGst ? priceWithGst(salePrice!, widget.item!.gstRate) : salePrice);
  late Rational? priceTyped = _typed0;
  bool showSellPrice = false;
  late Rational? minStock = widget.item?.minStock;
  late StockClass? stockClass = widget.item?.stockClass;

  /// "What is this item?" (docs/04 §4): one plain choice that sets kind,
  /// stock class and stock tracking. Existing items show what they are now.
  late ItemType type = widget.item == null ? _defaultType : _typeNow();
  ItemType get _defaultType =>
      store.uses(Module.making) && store.uses(Module.stock) ? ItemType.rawMaterial : ItemType.resale;
  bool get _usedInRecipe => widget.item != null && store.formulaLines.any((l) => l.itemId == widget.item!.id);
  bool get _soldAuto =>
      !store.uses(Module.making) ||
      priceTyped != null ||
      (widget.item != null && store.saleLines.any((l) => l.itemId == widget.item!.id));
  ItemType _typeNow() => itemTypeOf(
    kind: kind,
    trackStock: _tracks,
    usedInRecipe: _usedInRecipe,
    sold: _soldAuto,
    category: category.text,
    override: stockClass,
  );

  /// The owner's choice wins: it is saved as the stock class (R22 override).
  void _setType(ItemType t) => setState(() {
    final i = itemTypeInfo[t]!;
    type = t;
    // "Made and also bought" (More options) survives a switch between made types.
    kind = i.kind == ItemKind.manufactured && kind == ItemKind.both ? ItemKind.both : i.kind;
    trackStock = i.trackStock;
    stockClass = i.stockClass;
  });
  late FoodMark? foodMark = widget.item?.foodMark;
  late SoldAs? soldAs = widget.item?.soldAs;
  late final gtin = TextEditingController(text: widget.item?.gtin ?? '');
  late Rational? packQty = widget.item?.packQty;
  late String packUnit = (widget.item?.packUnit ?? '').isEmpty ? 'g' : widget.item!.packUnit;
  late Rational? mrp = widget.item?.mrp;
  late String allergens = widget.item?.allergens ?? '';
  late final storage = TextEditingController(text: widget.item?.storage ?? '');
  late final ingredientsText = TextEditingController(text: widget.item?.ingredientsText ?? '');

  /// Other selling units with their own price (docs R1b).
  late final List<_UnitPriceDraft> unitPriceDrafts = [
    for (final p in store.unitPrices.where((p) => p.itemId == widget.item?.id))
      () {
        final shown = inclGst ? priceWithGst(p.price, widget.item!.gstRate) : p.price;
        return _UnitPriceDraft(p.unit, shown, typed0: shown, stored0: p.price);
      }(),
  ];

  /// The item's units as the form stands (stock unit + conversions typed here).
  UnitConverter _draftConverter() => UnitConverter(Units.parse(stockUnit), [
    for (final c in convs)
      if (c.fromUnit.trim().isNotEmpty && c.fromQty > zero && c.toQty > zero)
        ItemConversion(c.fromQty, Units.parse(c.fromUnit.trim()), c.toQty, Units.parse(c.toUnit)),
  ]);

  Rational _storedUnitPrice(_UnitPriceDraft d) {
    final p = d.typed!;
    if (!inclGst) return p;
    if (d.stored0 != null && p == d.typed0 && gst == widget.item?.gstRate) return d.stored0!; // untouched
    return priceBeforeGst(p, gst ?? zero);
  }

  /// "Add a selling unit": the unit, what 1 of it holds when that is not
  /// standard (a box, a pack), and its own price.
  Future<void> _addSellingUnit() async {
    final unitCtl = TextEditingController();
    Rational? holds;
    var holdsUnit = stockUnit;
    Rational? price;
    final stock = Units.parse(stockUnit);
    final sameKind = [
      for (final u in Units.all)
        if (u.dimension == stock.dimension && stock.dimension != Dimension.pack) u.code,
    ];
    if (!sameKind.contains(stockUnit)) sameKind.insert(0, stockUnit);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          final u = unitCtl.text.trim();
          final needs = u.isNotEmpty && u != stockUnit && !_draftConverter().canConvert(Units.parse(u));
          final ready = u.isNotEmpty && u != stockUnit && price != null && price! > zero && (!needs || (holds != null && holds! > zero));
          return AlertDialog(
            title: const Text('Add a selling unit'),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: unitCtl,
                    autofocus: true,
                    decoration: InputDecoration(labelText: 'Unit', hintText: 'box, pack, piece, dozen…', helperText: 'Stock stays in $stockUnit'),
                    onChanged: (_) => set(() {}),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final s in const ['box', 'pack', 'pcs', 'dozen', 'kg', 'g', 'l', 'ml'])
                        if (s != stockUnit)
                          ActionChip(label: Text(s), onPressed: () => set(() => unitCtl.text = s)),
                    ],
                  ),
                  if (needs) ...[
                    const SizedBox(height: 14),
                    Text('How much is in 1 $u?', style: Theme.of(c).textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        DecimalField.optional(value: holds, width: 110, hint: '250', onOptionalChanged: (v) => set(() => holds = v)),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: holdsUnit,
                          items: [for (final x in sameKind) DropdownMenuItem(value: x, child: Text(x))],
                          onChanged: (v) => set(() => holdsUnit = v!),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Price per ${u.isEmpty ? 'unit' : unitWord(u)} (${inclGst ? 'inclusive of GST' : (store.salesSvc.chargesGst ? 'exclusive of GST' : 'no GST')})',
                        ),
                      ),
                      DecimalField.optional(value: price, prefix: '₹', width: 120, onOptionalChanged: (v) => set(() => price = v)),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
              FilledButton(onPressed: ready ? () => Navigator.pop(c, true) : null, child: const Text('Add')),
            ],
          );
        },
      ),
    );
    final u = unitCtl.text.trim();
    unitCtl.dispose();
    if (ok != true) return;
    setState(() {
      if (!_draftConverter().canConvert(Units.parse(u))) convs.add(_ConvDraft(one, u, holds!, holdsUnit));
      unitPriceDrafts.removeWhere((d) => d.unit.toLowerCase() == u.toLowerCase());
      unitPriceDrafts.add(_UnitPriceDraft(u, price));
    });
  }

  /// New bought items: what is on the shelf today (recorded as opening stock).
  Rational? stockNow;
  late final List<_ConvDraft> convs = [
    for (final c in store.conversions.where((c) => c.itemId == widget.item?.id))
      _ConvDraft(c.fromQty, c.fromUnit, c.toQty, c.toUnit),
  ];
  String? error;

  @override
  void dispose() {
    name.dispose();
    category.dispose();
    hsn.dispose();
    gtin.dispose();
    storage.dispose();
    ingredientsText.dispose();
    super.dispose();
  }

  bool get _buys => kind != ItemKind.manufactured;

  /// Items you sell must have the GST you charge chosen; bought-only items
  /// may skip it (0 %, each purchase takes the rate from its bill).
  /// In a shop (no Making) every item is for sale.
  bool get _sells =>
      kind != ItemKind.purchased ||
      priceTyped != null ||
      !store.uses(Module.making) ||
      type == ItemType.resale ||
      type == ItemType.service;

  /// "Profit ₹2.47 a piece (29% margin)" once cost and price are both known.
  List<Widget> _profitLine(ThemeData t) {
    final typed = priceTyped;
    if (typed == null || typed <= zero || !store.uses(Module.costing)) return const [];
    final it = widget.item;
    final known = it == null ? null : fullCostOf(store, it);
    final cost = known ?? stdCost;
    if (cost == null || cost <= zero) return const [];
    final before = inclGst && gst != null ? priceBeforeGst(typed, gst!) : typed;
    final profit = before - cost;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          profit >= zero
              ? 'Profit ${inr(profit)} a ${unitWord(stockUnit)} (${fixed(marginPctOf(before, cost), 0)}% margin) at cost ${inrCost(cost)}'
              : 'Loss ${inr(-profit)} a ${unitWord(stockUnit)}: the price is below the cost ${inrCost(cost)}',
          style: t.textTheme.bodyMedium?.copyWith(
            color: profit >= zero ? RiekiColors.profit : RiekiColors.loss,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ];
  }

  /// The price as stored (before GST) from what was typed.
  Rational? _storedPrice() {
    final p = priceTyped;
    if (p == null) return null;
    if (!inclGst) return p;
    final old = widget.item;
    if (old != null && p == _typed0 && gst == old.gstRate) return old.salePrice; // untouched
    return priceBeforeGst(p, gst ?? zero);
  }

  Future<void> _save() async {
    salePrice = _storedPrice();
    if (gst == null && _sells) {
      setState(() {
        gstError = 'Choose the GST you charge customers';
        error = 'Choose the GST rate before saving';
      });
      return;
    }
    if (name.text.trim().isEmpty) {
      setState(() => error = 'Name is required');
      return;
    }
    final draftConv = _draftConverter();
    final lost = unitPriceDrafts.where((d) => d.typed != null && !draftConv.canConvert(Units.parse(d.unit.trim()))).map((d) => d.unit);
    if (lost.isNotEmpty) {
      setState(() => error = 'Say how much is in 1 ${lost.first} (More options → Add conversion), or remove its price');
      return;
    }
    final dupe = store.activeItems.any(
      (i) => i.id != widget.item?.id && i.name.toLowerCase() == name.text.trim().toLowerCase(),
    );
    if (dupe) {
      setState(() => error = 'An item with this name already exists');
      return;
    }
    for (final c in convs) {
      if (c.fromUnit.trim().isEmpty || c.fromQty <= zero || c.toQty <= zero) {
        setState(() => error = 'Every conversion needs a unit name and quantities above zero');
        return;
      }
    }
    // Check that each conversion can reach the stock unit.
    final conv = UnitConverter(Units.parse(stockUnit), [
      for (final c in convs) ItemConversion(c.fromQty, Units.parse(c.fromUnit.trim()), c.toQty, Units.parse(c.toUnit)),
    ]);
    for (final c in convs) {
      if (!conv.canConvert(Units.parse(c.fromUnit.trim()))) {
        setState(() => error = '“${c.fromUnit}” cannot be converted to $stockUnit — check the conversion');
        return;
      }
    }
    final code = gtin.text.replaceAll(' ', '');
    if (code.isNotEmpty && !validGtin(code)) {
      setState(() => error = 'Barcode number $code is not right — check the digits (the last one is a check digit)');
      return;
    }
    final clash = code.isEmpty ? null : store.items.where((i) => i.gtin == code && i.id != widget.item?.id).firstOrNull;
    if (clash != null) {
      setState(() => error = 'Barcode $code is already on “${clash.name}”');
      return;
    }
    final opening = widget.item == null && _buys && _tracks && stockNow != null && stockNow! > zero ? stockNow : null;
    if (opening != null && stdCost == null) {
      setState(() => error = 'Enter the cost per ${unitWord(stockUnit)} so the stock you have now has a value');
      return;
    }
    final old = widget.item;
    UnitChange? change;
    var convertStock = false;
    if (old != null && old.stockUnit != stockUnit) {
      final r = await _unitChange(old, conv);
      if (r == null) return;
      (change, convertStock) = r;
      if (change != null) {
        if (stdCost != null && stdCost == old.standardCost) stdCost = change.perUnit(stdCost!);
        if (salePrice != null && priceTyped == _typed0) salePrice = change.perUnit(salePrice!);
        if (minStock != null && minStock == old.minStock) minStock = change.qty(minStock!);
      }
    }
    final ch = change;
    final id = await store.db.transaction(() async {
      final id = await _write(code);
      if (old != null && ch != null) {
        final f = store.formulaForItem(old.id);
        if (f != null && f.overheadPerUnit != zero) {
          await (store.db.update(store.db.formulas)..where((x) => x.id.equals(f.id))).write(
            FormulasCompanion(overheadPerUnit: Value(ch.perUnit(f.overheadPerUnit))),
          );
        }
        if (convertStock) await store.stock.changeUnit(old.id, old.stockUnit, stockUnit, ch.factor);
      }
      return id;
    });
    if (opening != null) {
      // Wait until the live store has the new item, then count its stock.
      for (var i = 0; i < 50 && store.item(id) == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
      await store.stock.recordCount(id, opening, note: 'Opening stock');
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// docs R26 — the stock unit was changed on an item that may have stock.
  /// Returns null to stop (error shown or cancelled), else the change (null
  /// when the units can't be converted and there is no stock) and whether
  /// stock is converted.
  Future<(UnitChange?, bool)?> _unitChange(ItemRow old, UnitConverter conv) async {
    final from = old.stockUnit, to = stockUnit;
    final inv = store.inventory;
    final onHand = inv.onHand('${old.id}');
    final history = store.movements.any((m) => m.itemId == old.id);
    if (history && store.sync.isHelper) {
      setState(() => error = 'Change the unit on the main device — it keeps this item\'s stock');
      return null;
    }
    if (onHand < zero) {
      setState(() => error = 'Stock of ${old.name} is below zero. Count it first, then change the unit.');
      return null;
    }
    UnitChange? change;
    try {
      change = UnitChange(conv.factor(Units.parse(from), Units.parse(to)));
    } on UnitConversionError {
      change = null;
    }
    if (change == null && onHand > zero) {
      setState(
        () => error = 'You have ${qtyText(onHand)} $from. Add a conversion below (for example 1 $to = 50 g) so it '
            'can be converted to $to — or count it to 0 first.',
      );
      return null;
    }
    // Recipes that use or make this item must still work in the new unit.
    final f = store.formulaForItem(old.id);
    final recipes = [
      if (f != null && !conv.canConvert(Units.parse(f.outputUnit))) 'its recipe makes it in ${f.outputUnit}',
      for (final l in store.formulaLines.where((l) => l.itemId == old.id))
        if (!conv.canConvert(Units.parse(l.unit)))
          'the recipe for ${store.item(store.formulas.firstWhere((x) => x.id == l.formulaId).outputItemId)?.name ?? '?'} uses it in ${l.unit}',
    ];
    if (recipes.isNotEmpty) {
      setState(() => error = 'Can\'t change to $to: ${recipes.join('; ')}. Add a conversion below first.');
      return null;
    }
    final value = inv.onHandValue('${old.id}');
    String per(Rational? p) => p == null ? '' : inr(p);
    final lines = <String>[
      if (onHand > zero && change != null) ...[
        'Stock: ${qtyText(onHand)} $from → ${qtyText(change.qty(onHand))} $to',
        'Value stays ${inr(value)} (cost ${per(value / onHand)}/$from → ${per(change.perUnit(value / onHand))}/$to)',
      ],
      if (change != null && old.salePrice != null && priceTyped == _typed0)
        'Selling price: ${per(_typed0)}/$from → ${per(inclGst ? priceWithGst(change.perUnit(old.salePrice!), gst ?? zero) : change.perUnit(old.salePrice!))}/$to',
      if (priceTyped != null && priceTyped != _typed0) 'Selling price: ${per(priceTyped)}/$to (as you typed)',
      if (change == null) 'No stock to convert. Check the cost and selling price — they are now per $to.',
      'Old bills keep their units. Sync your other devices before changing.',
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Change unit from $from to $to?'),
        content: Text(lines.join('\n\n')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Change unit')),
        ],
      ),
    );
    if (ok != true) return null;
    return (change, onHand > zero && change != null);
  }

  Future<int> _write(String code) async {
    return store.db.saveItem(
      ItemsCompanion(
        id: widget.item == null ? const Value.absent() : Value(widget.item!.id),
        name: Value(name.text.trim()),
        kind: Value(kind),
        category: Value(category.text.trim()),
        stockUnit: Value(stockUnit),
        tracking: Value(tracking),
        trackStock: Value(_tracks),
        expiryTracked: Value(expiry),
        shelfLifeDays: Value(expiry ? shelfLife : null),
        warrantyTracked: Value(warranty),
        warrantyMonths: Value(warranty ? warrantyMonths : null),
        gstRate: Value(gst ?? zero),
        hsn: Value(hsn.text.trim()),
        standardCost: Value(_buys ? stdCost : null),
        salePrice: Value(salePrice),
        minStock: Value(minStock),
        stockClass: Value(stockClass),
        foodMark: Value(foodMark),
        soldAs: Value(soldAs),
        gtin: Value(code),
        packQty: Value(packQty),
        packUnit: Value(packQty == null ? '' : packUnit),
        mrp: Value(mrp),
        allergens: Value(allergens),
        storage: Value(storage.text.trim()),
        ingredientsText: Value(ingredientsText.text.trim()),
      ),
      [
        for (final c in convs)
          ItemConversionsCompanion.insert(
            itemId: 0,
            fromQty: c.fromQty,
            fromUnit: c.fromUnit.trim(),
            toQty: c.toQty,
            toUnit: c.toUnit,
          ),
      ],
      prices: [
        for (final d in unitPriceDrafts)
          if (d.typed != null && d.typed! > zero && d.unit.trim().isNotEmpty)
            ItemUnitPricesCompanion.insert(itemId: 0, unit: d.unit.trim(), price: _storedUnitPrice(d)),
      ],
    );
  }

  Future<void> _archive() async {
    final used = store.formulaLines.any((l) => l.itemId == widget.item!.id);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Archive item?'),
        content: Text(
          used
              ? 'This item is used in a recipe. Archived items keep their history but are hidden from lists. Recipes using it will keep working.'
              : 'Archived items keep their history but are hidden from lists.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Archive')),
        ],
      ),
    );
    if (ok == true) {
      await (store.db.update(
        store.db.items,
      )..where((i) => i.id.equals(widget.item!.id))).write(const ItemsCompanion(archived: Value(true)));
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final pack = store.pack;
    final unitCodes = <String>{...pack.preferredUnits, ...Units.all.map((u) => u.code), stockUnit}.toList();
    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(title, style: t.textTheme.titleSmall?.copyWith(color: t.colorScheme.primary)),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item == null ? 'New item' : 'Edit item'),
        actions: [
          if (widget.item != null)
            IconButton(tooltip: 'Archive', onPressed: _archive, icon: const Icon(Icons.archive_outlined)),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(onPressed: _save, child: const Text('Save')),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          // Always one slot: inserting the message would shift the form and
          // close "More options" (where the field to fix may be).
          if (error != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: t.colorScheme.errorContainer, borderRadius: BorderRadius.circular(10)),
              child: Text(error!, style: TextStyle(color: t.colorScheme.onErrorContainer)),
            )
          else
            const SizedBox.shrink(),
          const SizedBox(height: 8),
          TextField(
            controller: name,
            autofocus: widget.item == null,
            decoration: const InputDecoration(labelText: 'Item name'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<ItemType>(
            key: ValueKey(type),
            initialValue: type,
            decoration: InputDecoration(labelText: 'What is this item?', helperText: itemTypeInfo[type]!.hint),
            items: [
              for (final x in {...itemTypesFor(making: store.uses(Module.making), stock: store.uses(Module.stock)), type})
                DropdownMenuItem(value: x, child: Text(itemTypeInfo[x]!.label)),
            ],
            onChanged: (v) => _setType(v!),
          ),
          const SizedBox(height: 14),
          Autocomplete<String>(
            initialValue: TextEditingValue(text: category.text),
            optionsBuilder: (v) => {
              ...pack.categories,
              ...store.items.map((i) => i.category),
            }.where((c) => c.isNotEmpty && c.toLowerCase().contains(v.text.toLowerCase())),
            onSelected: (v) => category.text = v,
            fieldViewBuilder: (context, c, focus, _) => TextField(
              controller: c,
              focusNode: focus,
              onChanged: (v) => category.text = v,
              decoration: const InputDecoration(labelText: 'Category'),
            ),
          ),
          section('Unit & price'),
          DropdownButtonFormField<String>(
            initialValue: stockUnit,
            decoration: const InputDecoration(
              labelText: 'Stock unit',
              helperText: 'Stock and cost are kept in this unit',
            ),
            items: [for (final u in unitCodes) DropdownMenuItem(value: u, child: Text(u))],
            onChanged: (v) => setState(() => stockUnit = v!),
          ),
          const SizedBox(height: 12),
          if (_buys)
            Row(
              children: [
                Expanded(
                  child: Text('Cost per ${unitWord(stockUnit)}\n(until you enter a purchase bill)', style: t.textTheme.bodyMedium),
                ),
                DecimalField.optional(value: stdCost, prefix: '₹', width: 130, onOptionalChanged: (v) => setState(() => stdCost = v)),
              ],
            ),
          if (widget.item == null && _buys && _tracks) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text('Stock you have now (optional)', style: t.textTheme.bodyMedium),
                ),
                DecimalField.optional(
                  value: stockNow,
                  suffix: stockUnit,
                  hint: '0',
                  width: 130,
                  onOptionalChanged: (v) => stockNow = v,
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          // A maker's raw material is bought, not sold: the price box waits
          // behind a link so the form stays short (owner testing 2026-11-22).
          if ((type == ItemType.rawMaterial || type == ItemType.packing) &&
              store.uses(Module.making) &&
              priceTyped == null &&
              !showSellPrice)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => showSellPrice = true),
                icon: const Icon(Icons.sell_outlined, size: 18),
                label: const Text('I also sell this as it is (set a selling price)'),
              ),
            )
          else
          Row(
            children: [
              Expanded(
                child: Text(
                  'Selling price per ${unitWord(stockUnit)} (${inclGst ? 'inclusive of GST' : (store.salesSvc.chargesGst ? 'exclusive of GST' : 'no GST')}'
                  '${!_buys ? ') — or let Recipe costing work it out' : (store.uses(Module.making) ? ', optional)' : ') — needed to sell it')}',
                  style: t.textTheme.bodyMedium,
                ),
              ),
              DecimalField.optional(
                value: priceTyped,
                prefix: '₹',
                width: 130,
                onOptionalChanged: (v) => setState(() => priceTyped = v),
              ),
            ],
          ),
          if (store.salesSvc.chargesGst && priceTyped != null && priceTyped! > zero && gst != null && gst! > zero)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GstSplit(price: priceTyped!, rate: gst!, inclusive: inclGst),
            ),
          ..._profitLine(t),
          if (_sells && store.uses(Module.billing)) ...[
            const SizedBox(height: 14),
            Text('Also sold by', style: t.textTheme.titleSmall),
            const SizedBox(height: 4),
            for (final d in unitPriceDrafts)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          final c = _draftConverter();
                          final u = Units.parse(d.unit);
                          final holds = c.canConvert(u) ? ' = ${qtyText(c.toStock(one, u))} $stockUnit' : ' (say how much is in it)';
                          return Text('1 ${d.unit}$holds', style: t.textTheme.bodyMedium);
                        },
                      ),
                    ),
                    DecimalField.optional(
                      key: ValueKey('unit-price-${d.unit}'),
                      value: d.typed,
                      prefix: '₹',
                      width: 120,
                      onOptionalChanged: (v) => setState(() => d.typed = v),
                    ),
                    IconButton(
                      tooltip: 'Remove ${d.unit} price',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() => unitPriceDrafts.remove(d)),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addSellingUnit,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add a selling unit (box, pack, dozen…) with its own price'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Alert me when stock falls to\n(empty = automatic, from your usage)',
                  style: t.textTheme.bodyMedium,
                ),
              ),
              DecimalField.optional(
                value: minStock,
                suffix: stockUnit,
                hint: 'auto',
                width: 130,
                onOptionalChanged: (v) => minStock = v,
              ),
            ],
          ),
          const SizedBox(height: 12),
          GstChoice(
            value: gst,
            forSale: _sells,
            error: gstError,
            onChanged: (v) => setState(() {
              gst = v;
              gstError = null;
            }),
          ),
          const SizedBox(height: 8),
          if (pack.expiry)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Track expiry'),
              subtitle: const Text('Older expiry is used first; alerts before it expires'),
              value: expiry,
              onChanged: (v) => setState(() => expiry = v),
            ),
          if (pack.expiry && expiry)
            _IntField(label: 'Shelf life (days)', value: shelfLife, onChanged: (v) => shelfLife = v),
          if (pack.warranty)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Track warranty'),
              value: warranty,
              onChanged: (v) => setState(() => warranty = v),
            ),
          if (pack.warranty && warranty)
            _IntField(label: 'Warranty (months)', value: warrantyMonths, onChanged: (v) => warrantyMonths = v),
          const SizedBox(height: 8),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              initiallyExpanded: convs.isNotEmpty || hsn.text.isNotEmpty || tracking == Tracking.serial,
              title: Text('More options', style: t.textTheme.titleSmall?.copyWith(color: t.colorScheme.primary)),
              subtitle: const Text('Bag/box conversions, batch tracking, HSN code, stock class'),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                if (kind != ItemKind.purchased)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Also bought ready sometimes'),
                    subtitle: const Text('Made here, and some days bought from a supplier too'),
                    value: kind == ItemKind.both,
                    onChanged: (v) => setState(() => kind = v ? ItemKind.both : ItemKind.manufactured),
                  ),
                if (_tracks)
                  Builder(
                    builder: (_) {
                      // What "automatic" gives for this item as it is now (docs R22).
                      final auto = stockClassOf(
                        kind: kind,
                        usedInRecipe: _usedInRecipe,
                        sold: _soldAuto,
                        category: category.text,
                      );
                      return DropdownButtonFormField<StockClass?>(
                        key: ValueKey(('class', stockClass)),
                        initialValue: stockClass,
                        decoration: const InputDecoration(
                          labelText: 'Stock class',
                          helperText: 'How this item is grouped in stock counts and the books',
                        ),
                        items: [
                          DropdownMenuItem(value: null, child: Text('Automatic — ${stockClassLabel[auto]}')),
                          for (final c in StockClass.values) DropdownMenuItem(value: c, child: Text(stockClassLabel[c]!)),
                        ],
                        onChanged: (v) => setState(() {
                          stockClass = v;
                          type = _typeNow();
                        }),
                      );
                    },
                  ),
                const SizedBox(height: 12),
                for (final (i, c) in convs.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        DecimalField(value: c.fromQty, allowZero: false, width: 64, onChanged: (v) => c.fromQty = v),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 90,
                          child: TextFormField(
                            initialValue: c.fromUnit,
                            decoration: const InputDecoration(hintText: 'bag / l'),
                            onChanged: (v) => c.fromUnit = v,
                          ),
                        ),
                        const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('=')),
                        DecimalField(value: c.toQty, allowZero: false, width: 80, onChanged: (v) => c.toQty = v),
                        const SizedBox(width: 6),
                        DropdownButton<String>(
                          value: c.toUnit,
                          underline: const SizedBox(),
                          items: [for (final u in Units.all) DropdownMenuItem(value: u.code, child: Text(u.code))],
                          onChanged: (v) => setState(() => c.toUnit = v!),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => setState(() => convs.removeAt(i)),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ],
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => convs.add(_ConvDraft(one, '', one, stockUnit))),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add conversion (1 bag = 50 kg, 1 l = 0.92 kg…)'),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Tracking'),
                const SizedBox(height: 6),
                SegmentedButton<Tracking>(
                  segments: [
                    const ButtonSegment(value: Tracking.none, label: Text('Simple')),
                    const ButtonSegment(value: Tracking.batch, label: Text('Batch / lot')),
                    if (pack.serials) const ButtonSegment(value: Tracking.serial, label: Text('Serial no.')),
                  ],
                  selected: {tracking},
                  onSelectionChanged: (s) => setState(() => tracking = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hsn,
                  decoration: const InputDecoration(labelText: 'HSN code (optional)'),
                ),
                if (pack.foodLabels || store.uses(Module.labels)) ..._labelOptions(store, t),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Diet mark (food packs), packed / loose, barcode number (GTIN).
  List<Widget> _labelOptions(RiekiStore store, ThemeData t) {
    final rules = store.pack.labelRules;
    final diet = store.business?.diet;
    final defaultSold = store.business?.soldAs ?? SoldAs.packed;
    const soldLabel = {SoldAs.packed: 'Packed', SoldAs.loose: 'Loose', SoldAs.both: 'Both'};
    return [
      const SizedBox(height: 16),
      Text(rules.dietMark ? 'Food label & barcode' : 'Label & barcode', style: t.textTheme.titleSmall),
      const SizedBox(height: 8),
      if (!rules.dietMark)
        const SizedBox.shrink()
      else if (diet == Diet.veg)
        const Row(children: [FoodMarkIcon(FoodMark.veg), SizedBox(width: 8), Text('Veg (your business is pure veg)')])
      else
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final m in FoodMark.values)
              MarkChip(
                mark: m,
                label: m == FoodMark.veg ? 'Veg' : 'Non-veg (incl. egg)',
                selected: (foodMark ?? (diet == Diet.nonVeg ? FoodMark.nonVeg : null)) == m,
                onSelected: () => setState(() => foodMark = m),
              ),
          ],
        ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Sold'),
          for (final v in SoldAs.values)
            ChoiceChip(
              label: Text(soldLabel[v]! + (soldAs == null && v == defaultSold ? ' (usual)' : '')),
              selected: (soldAs ?? defaultSold) == v,
              onSelected: (_) => setState(() => soldAs = v == defaultSold ? null : v),
            ),
        ],
      ),
      const SizedBox(height: 12),
      TextField(
        controller: gtin,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: 'Barcode number — GTIN / EAN (optional)',
          helperText: 'From GS1 India if you supply shops; or make a free code for your own shop',
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canScanWithCamera)
                IconButton(
                  tooltip: 'Scan the barcode on the pack',
                  onPressed: () async {
                    final c = await scanBarcodeOnce(context);
                    if (c != null && mounted) setState(() => gtin.text = c);
                  },
                  icon: const Icon(Icons.qr_code_scanner),
                ),
              TextButton(
                onPressed: () => setState(() => gtin.text = _shopCode(store)),
                child: const Text('Make shop code'),
              ),
            ],
          ),
        ),
      ),
      ..._packLabel(store, t),
    ];
  }

  /// Packing label: net quantity, MRP, allergens, storage, ingredients.
  List<Widget> _packLabel(RiekiStore store, ThemeData t) {
    final rules = store.pack.labelRules;
    if (!_sells && !rules.allergens) return const [];
    final it = widget.item;
    final auto = it == null ? <String>{} : store.labels.allergensOf(it.copyWith(allergens: ''));
    final none = allergens.trim() == 'none';
    final own = allergenKeys(allergens).toSet();
    final shown = none ? <String>{} : (own.isNotEmpty ? own : auto);
    final autoIngredients = it == null ? '' : store.labels.ingredientsOf(it.copyWith(ingredientsText: ''));
    final autoMrp = it == null ? null : store.labels.mrpOf(it.copyWith(mrp: const Value(null), packQty: Value(packQty), packUnit: packUnit));
    void setAllergens(Set<String> keys, {bool noneChosen = false}) => setState(() {
      allergens = noneChosen ? 'none' : [for (final k in allergenLabels.keys) if (keys.contains(k)) k].join(',');
    });
    return [
      const SizedBox(height: 16),
      Text(_sells ? 'Packing label' : 'Allergens', style: t.textTheme.titleSmall),
      const SizedBox(height: 8),
      if (_sells) ...[
      Row(
        children: [
          const Text('One pack holds'),
          const SizedBox(width: 10),
          DecimalField.optional(value: packQty, width: 90, onOptionalChanged: (v) => setState(() => packQty = v)),
          const SizedBox(width: 6),
          DropdownButton<String>(
            value: packUnit,
            underline: const SizedBox(),
            items: [for (final u in const ['g', 'kg', 'ml', 'l', 'pcs']) DropdownMenuItem(value: u, child: Text(u))],
            onChanged: (v) => setState(() => packUnit = v!),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          const Text('MRP of one pack'),
          const SizedBox(width: 10),
          DecimalField.optional(
            key: ValueKey('mrp-$packQty-$packUnit'),
            value: mrp,
            prefix: '₹',
            width: 120,
            hint: autoMrp == null ? 'not set' : fixed(autoMrp, 2),
            onOptionalChanged: (v) => setState(() => mrp = v),
          ),
        ],
      ),
      Text(
        mrp == null && autoMrp != null
            ? 'Empty = ${inr(autoMrp)} from your selling price incl. GST. Type to fix your own MRP.'
            : 'Incl. all taxes. Printed with the unit price the law asks for.',
        style: t.textTheme.bodySmall,
      ),
      const SizedBox(height: 12),
      ],
      if (rules.allergens) ...[
      Text('Contains (allergens)', style: t.textTheme.bodyMedium),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final e in allergenLabels.entries)
            FilterChip(
              label: Text(e.value),
              selected: shown.contains(e.key),
              onSelected: (on) => setAllergens(on ? {...shown, e.key} : ({...shown}..remove(e.key))),
            ),
          FilterChip(label: const Text('None'), selected: none, onSelected: (on) => setAllergens({}, noneChosen: on)),
        ],
      ),
      Text(
        own.isEmpty && !none && auto.isNotEmpty
            ? 'Found from the recipe — tap to change.'
            : 'Set this on ingredients too: products pick it up from their recipes.',
        style: t.textTheme.bodySmall,
      ),
      ],
      if (_sells) ...[
      const SizedBox(height: 12),
      TextField(
        controller: storage,
        decoration: const InputDecoration(labelText: 'Storage (optional)', hintText: 'Store in a cool, dry place'),
      ),
      if (rules.ingredients) ...[
      const SizedBox(height: 12),
      TextField(
        controller: ingredientsText,
        maxLines: 3,
        minLines: 1,
        decoration: InputDecoration(
          labelText: 'Ingredients on the label',
          hintText: autoIngredients.isEmpty ? 'e.g. Cashew, Sugar, Ghee' : autoIngredients,
          helperText: autoIngredients.isEmpty ? 'Or add a recipe — Rieki lists them heaviest first' : 'Empty = from the recipe (shown above), heaviest first',
          helperMaxLines: 2,
        ),
      ),
      ],
      ],
    ];
  }

  /// Free in-store EAN-13 (prefix 200, for use in this shop only — not GS1).
  String _shopCode(RiekiStore store) {
    final used = {for (final i in store.items) i.gtin};
    var n = (widget.item?.id ?? (store.items.fold(0, (a, i) => i.id > a ? i.id : a) + 1));
    while (true) {
      final body = '200${n.toString().padLeft(9, '0')}';
      final code = '$body${gtinCheckDigit(body)}';
      if (!used.contains(code)) return code;
      n++;
    }
  }
}

class _IntField extends StatelessWidget {
  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;
  const _IntField({required this.label, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextFormField(
      initialValue: value?.toString() ?? '',
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
      onChanged: (v) => onChanged(int.tryParse(v.trim())),
    ),
  );
}
