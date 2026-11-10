import 'package:rieki_core/rieki_core.dart';

import 'package:drift/drift.dart' show Value;

import '../data/db.dart';
import '../data/stock_service.dart';
import '../data/store.dart';

/// Turns a bill read from a PDF or photo into a purchase draft for the
/// owner to review (docs R21). Nothing is posted here.
PurchaseDraft billToDraft(RiekiStore store, ReadBill b, {PurchaseDraft? into}) {
  final d = into ?? PurchaseDraft();
  d.readBill = b;
  final supplier = supplierForBill(store, b);
  if (supplier != null) d.supplierId = supplier.id;
  if (b.billNo.isNotEmpty) d.billNo = b.billNo;
  if (b.date != null) d.date = b.date!;

  final buyable = {
    for (final i in store.activeItems)
      if (i.kind != ItemKind.manufactured) i.id: i.name,
  };
  final remSupplier = {
    for (final a in store.itemAliases)
      if (supplier != null && a.supplierId == supplier.id) a.billText: a.itemId,
  };
  final remAny = {for (final a in store.itemAliases) a.billText: a.itemId};
  final synonyms = store.pack.nameSynonyms;

  d.lines.clear();
  for (final r in b.lines) {
    final l = PurchaseLineDraft()
      ..billText = r.description
      ..billUnit = r.unit
      ..billHsn = r.hsn
      ..qty = r.qty != null && r.qty! > zero ? r.qty! : one
      ..rate = r.rate ?? (r.amount != null && r.qty != null && r.qty! > zero ? r.amount! / r.qty! : null)
      ..discount = r.discount ?? zero
      ..gstFromBill = r.gstRate != null
      ..gstRate = r.gstRate ?? zero
      ..billQty = r.qty
      ..billRate = r.rate
      ..billAmount = r.amount;
    // A discount as big as the line is a misread, never a real discount.
    if (l.rate != null && l.discount >= l.qty * l.rate!) l.discount = zero;
    final found = findItem(r.description, buyable, rememberedForSupplier: remSupplier, rememberedAny: remAny, synonyms: synonyms);
    if (found != null) {
      applyItemToBillLine(store, l, store.item(found.$1)!, d.date);
      l.matchedBy = found.$2;
    }
    d.lines.add(l);
  }
  if (d.lines.isEmpty) d.lines.add(PurchaseLineDraft());
  // No GST on the bill → a No GST bill: 0% everywhere, no input credit —
  // never the items' own rates (owner, 2026-11-10).
  d.gstBill = true;
  if (b.chargesNoGst) noGstBill(d);
  return d;
}

/// The supplier of a read bill: by GSTIN; without one, by name (same name
/// ignoring case and punctuation, or a clear name match).
SupplierRow? supplierForBill(RiekiStore store, ReadBill b) {
  final active = store.suppliers.where((s) => !s.archived).toList();
  if (b.sellerGstin != null) {
    final byGstin = active.where((s) => s.gstin == b.sellerGstin).firstOrNull;
    if (byGstin != null) return byGstin;
  }
  // GSTIN unreadable but PAN printed: a GSTIN contains the PAN (characters
  // 3–12), so a known supplier is found by it.
  if (b.sellerGstin == null && b.sellerPan != null) {
    final byPan = active.where((s) => (s.gstin ?? '').length == 15 && s.gstin!.substring(2, 12) == b.sellerPan).toList();
    if (byPan.length == 1) return byPan.single;
  }
  final name = b.sellerName;
  if (name == null || name.trim().isEmpty) return null;
  final key = normalizeItemText(name);
  final exact = active.where((s) => normalizeItemText(s.name) == key).firstOrNull;
  if (exact != null) return exact;
  // A supplier with a different GSTIN is never matched by name.
  final candidates = {
    for (final s in active)
      if (b.sellerGstin == null || s.gstin == null || s.gstin!.isEmpty) s.id: s.name,
  };
  final id = matchItem(name, candidates);  // supplier names: no item synonyms
  return id == null ? null : active.firstWhere((s) => s.id == id);
}

/// Sets [item] on a line read from a bill: the bill's unit if the item
/// knows it (kg, or a packing unit like "Bag" set up as a conversion),
/// else the stock unit; the bill's GST rate if printed, else the item's —
/// on a No GST bill always 0.
void applyItemToBillLine(RiekiStore store, PurchaseLineDraft l, ItemRow item, DateTime billDate, {bool gstBill = true}) {
  l.itemId = item.id;
  final usable = store.converter(item.id).usableUnits().map((u) => u.code).toList();
  final printed = l.billUnit.trim();
  final std = Units.fromText(printed)?.code;
  l.unit = usable.firstWhere(
    (u) => u == std || u.toLowerCase() == printed.toLowerCase().replaceAll('.', ''),
    orElse: () => item.stockUnit,
  );
  if (!gstBill) {
    l.gstRate = zero;
  } else if (!l.gstFromBill) {
    l.gstRate = item.gstRate;
  }
  if (item.expiryTracked && item.shelfLifeDays != null && l.expiry == null) {
    l.expiry = billDate.add(Duration(days: item.shelfLifeDays!));
  }
}

/// Lines whose printed unit is not one the chosen item knows — the
/// quantity may then be in the wrong unit.
List<String> unitNotes(RiekiStore store, PurchaseDraft d) => [
  for (final l in d.lines)
    if (l.itemId != null && l.billUnit.isNotEmpty && !_unitKnown(store, l))
      '${store.item(l.itemId!)?.name}: the bill says "${l.billUnit}" but the item has no such unit — '
          'check the quantity (now in ${l.unit}), or add "1 ${l.billUnit} = … ${store.item(l.itemId!)?.stockUnit}" to the item.',
];

bool _unitKnown(RiekiStore store, PurchaseLineDraft l) {
  final usable = store.converter(l.itemId!).usableUnits().map((u) => u.code);
  final printed = l.billUnit.trim();
  final std = Units.fromText(printed)?.code;
  return usable.any((u) => u == std || u.toLowerCase() == printed.toLowerCase().replaceAll('.', ''));
}

/// After posting: remember how this supplier writes each item.
Future<void> learnAliases(RiekiStore store, PurchaseDraft d) async {
  if (d.readBill == null) return;
  final map = <String, int>{
    for (final l in d.lines)
      if (l.billText.trim().isNotEmpty && l.itemId != null) l.billText: l.itemId!,
  };
  if (map.isNotEmpty) await store.db.rememberAliases(d.supplierId, map);
}

/// Bill lines that have no item yet.
List<PurchaseLineDraft> unmatchedLines(PurchaseDraft d) =>
    [for (final l in d.lines) if (l.itemId == null && l.billText.trim().isNotEmpty) l];

/// What the bill suggests for a new item from [l].
/// The bill's GST is only used for the new item when the bill charges GST
/// (a cash memo's 0% says nothing about the item's own rate).
NewItemSuggestion suggestionFor(PurchaseLineDraft l, {bool billChargesGst = true}) => suggestNewItem(
  ReadLine(
    description: l.billText,
    unit: l.billUnit,
    hsn: l.billHsn,
    gstRate: l.gstFromBill && billChargesGst ? l.gstRate : null,
  ),
);

/// The owner's reviewed choice for one new item.
class NewItemChoice {
  final PurchaseLineDraft line;
  String name;
  String stockUnit;
  (String, Rational)? pack;
  Rational gstRate;
  final String hsn;

  /// Days until expiry (optional): fills the expiry on every purchase.
  int? shelfLifeDays;
  NewItemChoice(this.line, NewItemSuggestion s, {Rational? defaultGst})
    : name = s.name,
      stockUnit = s.stockUnit,
      pack = s.pack,
      gstRate = s.gstRate ?? defaultGst ?? zero, // never a silent 5%: each bill brings its rate
      hsn = s.hsn;
}

/// Creates the chosen items (all or none) and puts them on their bill
/// lines. A name that already exists (any case) uses that item instead.
Future<void> createItemsFromBill(RiekiStore store, PurchaseDraft d, List<NewItemChoice> choices) async {
  final ids = <PurchaseLineDraft, int>{};
  await store.db.transaction(() async {
    final made = <String, int>{};
    for (final c in choices) {
      final name = c.name.trim();
      if (name.isEmpty) continue;
      final key = name.toLowerCase();
      final existing = store.activeItems.where((i) => i.name.toLowerCase() == key).firstOrNull?.id ?? made[key];
      if (existing != null) {
        ids[c.line] = existing;
        continue;
      }
      final pack = c.pack;
      final id = await store.db.saveItem(
        ItemsCompanion.insert(
          name: name,
          kind: ItemKind.purchased,
          stockUnit: c.stockUnit,
          tracking: store.pack.defaultTracking,
          expiryTracked: Value(store.pack.expiry || c.shelfLifeDays != null),
          shelfLifeDays: Value(c.shelfLifeDays),
          gstRate: c.gstRate,
          hsn: Value(c.hsn),
        ),
        [
          if (pack != null && pack.$1 != c.stockUnit)
            ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: pack.$1, toQty: pack.$2, toUnit: c.stockUnit),
        ],
      );
      made[key] = id;
      ids[c.line] = id;
    }
  });
  // Wait until the store has the new items and their units.
  final withPack = {for (final c in choices) if (c.pack != null && ids[c.line] != null) ids[c.line]!};
  bool loaded() =>
      ids.values.every((id) => store.item(id) != null) &&
      withPack.every((id) => store.conversions.any((cv) => cv.itemId == id));
  for (var i = 0; i < 100 && !loaded(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  for (final e in ids.entries) {
    final it = store.item(e.value);
    if (it != null) applyItemToBillLine(store, e.key, it, d.date, gstBill: d.gstBill);
  }
}
