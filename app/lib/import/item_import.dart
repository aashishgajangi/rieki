import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:rieki_core/rieki_core.dart';

import '../data/db.dart';
import '../export/xlsx.dart';
import 'sheet_reader.dart';

/// Columns of the item sheet, in template order.
enum ItemCol { name, category, kind, unit, gst, hsn, cost, price, minStock, shelfLife }

const itemColTitles = {
  ItemCol.name: 'Name',
  ItemCol.category: 'Category',
  ItemCol.kind: 'Type',
  ItemCol.unit: 'Unit',
  ItemCol.gst: 'GST %',
  ItemCol.hsn: 'HSN',
  ItemCol.cost: 'Cost per unit',
  ItemCol.price: 'Selling price',
  ItemCol.minStock: 'Min stock',
  ItemCol.shelfLife: 'Shelf life (days)',
};

/// Header spellings we accept (lower case, letters and digits only).
const _aliases = {
  ItemCol.name: ['name', 'item', 'itemname', 'product', 'productname', 'particulars'],
  ItemCol.category: ['category', 'group', 'itemgroup', 'stockgroup'],
  ItemCol.kind: ['type', 'kind', 'itemtype'],
  ItemCol.unit: ['unit', 'units', 'uom', 'stockunit'],
  ItemCol.gst: ['gst', 'gstrate', 'gstpercent', 'tax', 'taxrate', 'taxpercent', 'gstrateinpercent'],
  ItemCol.hsn: ['hsn', 'hsncode', 'hsnsac', 'sac', 'hsnsaccode'],
  ItemCol.cost: ['costperunit', 'cost', 'purchaseprice', 'purchaserate', 'buyingprice', 'costprice'],
  ItemCol.price: ['sellingprice', 'saleprice', 'salerate', 'sellingrate', 'price'],
  ItemCol.minStock: ['minstock', 'minimumstock', 'reorderlevel', 'reorder', 'minqty'],
  ItemCol.shelfLife: ['shelflifedays', 'shelflife', 'expirydays', 'lifedays'],
};

String _key(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// Common ways people write units → the app's unit codes.
const _unitAliases = {
  'kgs': 'kg', 'kilo': 'kg', 'kilogram': 'kg', 'kilograms': 'kg', 'kilos': 'kg',
  'gm': 'g', 'gms': 'g', 'gram': 'g', 'grams': 'g', 'grm': 'g', 'gr': 'g',
  'ltr': 'l', 'ltrs': 'l', 'lt': 'l', 'litre': 'l', 'litres': 'l', 'liter': 'l', 'liters': 'l',
  'mls': 'ml', 'millilitre': 'ml', 'milliliter': 'ml',
  'pc': 'pcs', 'piece': 'pcs', 'pieces': 'pcs', 'nos': 'pcs', 'no': 'pcs', 'unit': 'pcs', 'units': 'pcs',
  'dz': 'dozen', 'doz': 'dozen', 'dzn': 'dozen',
  'qtl': 'quintal', 'ton': 'tonne', 'tons': 'tonne', 'mt': 'tonne',
  'mtr': 'm', 'meter': 'm', 'metre': 'm', 'feet': 'ft', 'foot': 'ft',
};

/// Unit code for [text], or null if it is not a unit the app knows.
String? parseUnit(String text) {
  final k = text.trim().toLowerCase().replaceAll('.', '');
  final code = _unitAliases[k] ?? k;
  return Units.byCode(code)?.code;
}

ItemKind? parseKind(String text) {
  final k = _key(text);
  if (k.isEmpty) return null;
  if (k.contains('both') || (k.contains('made') && k.contains('bought'))) return ItemKind.both;
  if (k.startsWith('made') || k.startsWith('manufactur') || k.startsWith('produced') || k == 'finished') {
    return ItemKind.manufactured;
  }
  if (k.startsWith('purchase') || k.startsWith('bought') || k.startsWith('buy') || k == 'raw' || k == 'rawmaterial') {
    return ItemKind.purchased;
  }
  return null;
}

String kindText(ItemKind k) => switch (k) {
  ItemKind.purchased => 'Purchased',
  ItemKind.manufactured => 'Made here',
  ItemKind.both => 'Made & bought',
};

/// GST rates in use (after the Sept 2025 change, plus older slabs still
/// seen on stock). Anything else is allowed but flagged.
final _usualGst = {for (final s in ['0', '0.1', '0.25', '1.5', '3', '5', '12', '18', '28', '40']) d(s)};

enum RowAction { add, update, same, error }

class ImportRow {
  final int line; // 1-based row number in the sheet
  final String name;
  final RowAction action;
  final List<String> errors;
  final List<String> warnings;
  final List<String> changes; // for updates: "GST 5% → 18%"
  final ItemsCompanion? item;
  const ImportRow({
    required this.line,
    required this.name,
    required this.action,
    this.errors = const [],
    this.warnings = const [],
    this.changes = const [],
    this.item,
  });
}

class ImportPlan {
  final List<ImportRow> rows;
  final List<String> problems; // whole-file problems (no header, etc.)
  final Set<ItemCol> columns;
  const ImportPlan(this.rows, {this.problems = const [], this.columns = const {}});
  int count(RowAction a) => rows.where((r) => r.action == a).length;
  bool get canImport => problems.isEmpty && count(RowAction.error) == 0 && (count(RowAction.add) + count(RowAction.update)) > 0;
}

/// Checks every row against the existing items. Nothing is written.
/// New items get the pack's defaults for tracking/expiry (like the item
/// editor). Existing items (same name, any case) are updated only in the
/// columns that have a value; blank cells keep what is saved.
ImportPlan planItemImport(List<List<String>> sheet, List<ItemRow> existing, IndustryPack pack) {
  // Header = first of the first 10 rows that has a Name column.
  int? headerAt;
  Map<ItemCol, int> cols = {};
  for (var r = 0; r < sheet.length && r < 10; r++) {
    final found = <ItemCol, int>{};
    for (var c = 0; c < sheet[r].length; c++) {
      final k = _key(sheet[r][c]);
      if (k.isEmpty) continue;
      for (final e in _aliases.entries) {
        if (!found.containsKey(e.key) && e.value.contains(k)) {
          found[e.key] = c;
          break;
        }
      }
    }
    if (found.containsKey(ItemCol.name)) {
      headerAt = r;
      cols = found;
      break;
    }
  }
  if (headerAt == null) {
    return const ImportPlan([], problems: ['No header row with a "Name" column was found in the first 10 rows.']);
  }
  final isNewFile = !cols.containsKey(ItemCol.unit);
  final byName = {for (final i in existing.where((i) => !i.archived)) i.name.trim().toLowerCase(): i};
  final seen = <String, int>{};
  final out = <ImportRow>[];

  for (var r = headerAt + 1; r < sheet.length; r++) {
    final row = sheet[r];
    String cell(ItemCol c) {
      final i = cols[c];
      return i == null || i >= row.length ? '' : row[i].trim();
    }

    if (row.every((v) => v.trim().isEmpty)) continue;
    final line = r + 1;
    final name = cell(ItemCol.name).replaceAll(RegExp(r'\s+'), ' ');
    final errors = <String>[];
    final warnings = <String>[];
    if (name.isEmpty) {
      out.add(ImportRow(line: line, name: '', action: RowAction.error, errors: ['Name is empty']));
      continue;
    }
    if (name.length > 120) errors.add('Name is longer than 120 letters');
    final key = name.toLowerCase();
    if (seen.containsKey(key)) {
      out.add(
        ImportRow(line: line, name: name, action: RowAction.error, errors: ['Same name again (first on row ${seen[key]})']),
      );
      continue;
    }
    seen[key] = line;
    final old = byName[key];

    Rational? number(ItemCol c, String label, {bool allowZero = true}) {
      final s = cell(c);
      if (s.isEmpty) return null;
      final v = parseDecimal(s);
      if (v == null) {
        errors.add('$label "$s" is not a number');
        return null;
      }
      if (v < zero || (!allowZero && v == zero)) {
        errors.add('$label cannot be ${v < zero ? 'negative' : 'zero'}');
        return null;
      }
      return v;
    }

    // Unit
    String? unit;
    final unitText = cell(ItemCol.unit);
    if (unitText.isNotEmpty) {
      unit = parseUnit(unitText);
      if (unit == null) {
        errors.add('Unit "$unitText" is not known (use ${{...pack.preferredUnits, 'dozen'}.join(', ')}…)');
      }
    } else if (old == null) {
      errors.add(isNewFile ? 'There is no Unit column' : 'Unit is empty');
    }
    if (old != null && unit != null && unit != old.stockUnit) {
      errors.add('Unit cannot change from ${old.stockUnit} to $unit by import (stock is kept in ${old.stockUnit})');
      unit = null;
    }

    // Type
    ItemKind? kind;
    final kindCell = cell(ItemCol.kind);
    if (kindCell.isNotEmpty) {
      kind = parseKind(kindCell);
      if (kind == null) errors.add('Type "$kindCell" should be Purchased, Made here or Made & bought');
    }

    final gst = number(ItemCol.gst, 'GST %');
    if (gst != null && gst > di(100)) errors.add('GST % cannot be more than 100');
    if (gst != null && gst <= di(100) && !_usualGst.contains(gst)) warnings.add('GST ${qtyText(gst)}% is unusual');
    var cost = number(ItemCol.cost, 'Cost');
    final price = number(ItemCol.price, 'Selling price');
    final minStock = number(ItemCol.minStock, 'Min stock');
    int? shelf;
    final shelfText = cell(ItemCol.shelfLife);
    if (shelfText.isNotEmpty) {
      final v = parseDecimal(shelfText);
      if (v == null || !v.isInteger || v <= zero || v > di(36500)) {
        errors.add('Shelf life "$shelfText" should be whole days (1 or more)');
      } else {
        shelf = v.toBigInt().toInt();
      }
    }
    var hsn = cell(ItemCol.hsn).replaceAll(' ', '');
    if (hsn.endsWith('.0')) hsn = hsn.substring(0, hsn.length - 2);
    if (hsn.isNotEmpty && !RegExp(r'^\d{2,8}$').hasMatch(hsn)) warnings.add('HSN "$hsn" should be 2–8 digits');

    final finalKind = kind ?? old?.kind ?? ItemKind.purchased;
    if (cost != null && finalKind == ItemKind.manufactured) {
      warnings.add('Cost ignored: items made here are costed from their recipe');
      cost = null;
    }
    if (errors.isNotEmpty) {
      out.add(ImportRow(line: line, name: name, action: RowAction.error, errors: errors, warnings: warnings));
      continue;
    }

    if (old == null) {
      out.add(
        ImportRow(
          line: line,
          name: name,
          action: RowAction.add,
          warnings: warnings,
          item: ItemsCompanion.insert(
            name: name,
            kind: finalKind,
            category: Value(cell(ItemCol.category)),
            stockUnit: unit!,
            tracking: pack.defaultTracking,
            expiryTracked: Value(shelf != null || pack.expiry),
            shelfLifeDays: Value(shelf),
            gstRate: gst ?? di(5),
            hsn: Value(hsn),
            standardCost: Value(cost),
            salePrice: Value(price),
            minStock: Value(minStock),
          ),
        ),
      );
      continue;
    }

    // Update: only cells with a value, only if different.
    final changes = <String>[];
    var c = ItemsCompanion(id: Value(old.id));
    String m(Rational? v) => v == null ? '—' : inr(v);
    final cat = cell(ItemCol.category);
    if (cat.isNotEmpty && cat != old.category) {
      c = c.copyWith(category: Value(cat));
      changes.add('Category ${old.category.isEmpty ? '—' : old.category} → $cat');
    }
    if (kind != null && kind != old.kind) {
      c = c.copyWith(kind: Value(kind));
      changes.add('Type ${kindText(old.kind)} → ${kindText(kind)}');
      if (kind == ItemKind.manufactured && old.standardCost != null) {
        c = c.copyWith(standardCost: const Value(null));
      }
    }
    if (gst != null && gst != old.gstRate) {
      c = c.copyWith(gstRate: Value(gst));
      changes.add('GST ${qtyText(old.gstRate)}% → ${qtyText(gst)}%');
    }
    if (hsn.isNotEmpty && hsn != old.hsn) {
      c = c.copyWith(hsn: Value(hsn));
      changes.add('HSN ${old.hsn.isEmpty ? '—' : old.hsn} → $hsn');
    }
    if (cost != null && cost != old.standardCost) {
      c = c.copyWith(standardCost: Value(cost));
      changes.add('Cost ${m(old.standardCost)} → ${m(cost)}');
    }
    if (price != null && price != old.salePrice) {
      c = c.copyWith(salePrice: Value(price));
      changes.add('Selling price ${m(old.salePrice)} → ${m(price)}');
    }
    if (minStock != null && minStock != old.minStock) {
      c = c.copyWith(minStock: Value(minStock));
      changes.add('Min stock ${old.minStock == null ? 'auto' : qtyText(old.minStock!)} → ${qtyText(minStock)}');
    }
    if (shelf != null && (shelf != old.shelfLifeDays || !old.expiryTracked)) {
      c = c.copyWith(shelfLifeDays: Value(shelf), expiryTracked: const Value(true));
      changes.add('Shelf life ${old.shelfLifeDays ?? '—'} → $shelf days');
    }
    out.add(
      ImportRow(
        line: line,
        name: old.name,
        action: changes.isEmpty ? RowAction.same : RowAction.update,
        warnings: warnings,
        changes: changes,
        item: changes.isEmpty ? null : c,
      ),
    );
  }
  if (out.isEmpty) return ImportPlan(out, problems: const ['The sheet has a header but no item rows.'], columns: cols.keys.toSet());
  return ImportPlan(out, columns: cols.keys.toSet());
}

/// The owner's items as a sheet in the import layout — use it as the
/// template, edit in Excel, and import it back to update prices etc.
Uint8List itemsWorkbook(List<ItemRow> items) {
  // 6 decimals, as stored — so the file imports back unchanged.
  Cell exact(Rational v) => Cell(v, CellStyle.qty);
  final s = Sheet('Items', [28, 18, 14, 8, 8, 10, 14, 14, 11, 16]);
  s.header([for (final c in ItemCol.values) itemColTitles[c]!]);
  for (final i in items.where((i) => !i.archived)) {
    s.row([
      t(i.name),
      t(i.category),
      t(kindText(i.kind)),
      t(i.stockUnit),
      exact(i.gstRate),
      t(i.hsn),
      i.standardCost == null ? blank : exact(i.standardCost!),
      i.salePrice == null ? blank : exact(i.salePrice!),
      i.minStock == null ? blank : exact(i.minStock!),
      i.shelfLifeDays == null ? blank : Cell(i.shelfLifeDays),
    ]);
  }
  final h = Sheet('How to fill', [22, 70]);
  h.title('Filling the Items sheet');
  h.note('Keep the first row (the headings). One item per row. Only Name and Unit are needed for a new item.');
  h.gap();
  h.header(['Column', 'What to write']);
  for (final r in const [
    ['Name', 'Item name. If an item with this name exists it is updated; otherwise a new item is added.'],
    ['Category', 'Any group name, e.g. Raw material, Packing.'],
    ['Type', 'Purchased, Made here, or Made & bought. Blank = Purchased.'],
    ['Unit', 'Stock unit: kg, g, l, ml, pcs, dozen, quintal, m … (cannot be changed later by import).'],
    ['GST %', 'GST rate, e.g. 0, 5, 18. Blank = 5 for new items.'],
    ['HSN', 'HSN code (digits).'],
    ['Cost per unit', 'Cost per stock unit before GST, used until you enter a purchase bill.'],
    ['Selling price', 'Price per stock unit before GST (optional).'],
    ['Min stock', 'Alert when stock falls to this quantity (stock unit). Blank = automatic.'],
    ['Shelf life (days)', 'Days until expiry; turns on expiry tracking for the item.'],
    ['Blank cells', 'For existing items, blank cells keep what is saved in the app.'],
  ]) {
    h.row([b(r[0]), t(r[1])]);
  }
  return buildXlsx([s, h]);
}
