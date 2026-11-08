import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/import/item_import.dart';
import 'package:rieki/import/sheet_reader.dart';
import 'package:rieki_core/rieki_core.dart';

/// An .xlsx laid out the way Excel saves it: shared strings, a rich-text
/// string, float noise in numbers, skipped cells and an empty row.
Uint8List excelLikeFile() {
  final a = Archive();
  void add(String p, String s) {
    final b = utf8.encode(s);
    a.addFile(ArchiveFile(p, b.length, b));
  }

  add('xl/workbook.xml', '''<?xml version="1.0"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
<sheets><sheet name="My items" sheetId="1" r:id="rId3"/><sheet name="Other" sheetId="2" r:id="rId1"/></sheets></workbook>''');
  add('xl/_rels/workbook.xml.rels', '''<?xml version="1.0"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="ws" Target="worksheets/sheet1.xml"/>
<Relationship Id="rId3" Type="ws" Target="worksheets/sheet2.xml"/></Relationships>''');
  add('xl/sharedStrings.xml', '''<?xml version="1.0"?>
<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<si><t>Item Name</t></si><si><t>UOM</t></si><si><t>GST Rate</t></si><si><t>Purchase Rate</t></si>
<si><r><t>Maida </t></r><r><rPr><b/></rPr><t>(fine)</t></r><rPh><t>X</t></rPh></si><si><t>Kgs</t></si>
<si><t>Sugar &amp; Co</t></si><si><t>HSN Code</t></si></sst>''');
  add('xl/worksheets/sheet1.xml', '<worksheet><sheetData><row r="1"><c r="A1" t="inlineStr"><is><t>Wrong sheet</t></is></c></row></sheetData></worksheet>');
  add('xl/worksheets/sheet2.xml', '''<?xml version="1.0"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>
<row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c><c r="C1" t="s"><v>2</v></c><c r="E1" t="s"><v>3</v></c><c r="F1" t="s"><v>7</v></c></row>
<row r="2"><c r="A2" t="s"><v>4</v></c><c r="B2" t="s"><v>5</v></c><c r="C2"><v>5</v></c><c r="E2"><v>42.300000000000004</v></c><c r="F2"><v>11010000</v></c></row>
<row r="4"><c r="A4" t="s"><v>6</v></c><c r="B4" t="inlineStr"><is><t>gms</t></is></c><c r="E4"><v>1.5E-2</v></c></row>
</sheetData></worksheet>''');
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('reading sheets', () {
    test('xlsx like Excel saves it: first sheet by order, shared + rich + inline strings, gaps', () {
      final rows = readSheet(excelLikeFile(), 'Items.XLSX');
      expect(rows[0], ['Item Name', 'UOM', 'GST Rate', '', 'Purchase Rate', 'HSN Code']);
      expect(rows[1], ['Maida (fine)', 'Kgs', '5', '', '42.3', '11010000']);
      expect(rows[2], isEmpty); // row 3 missing in the file
      expect(rows[3], ['Sugar & Co', 'gms', '', '', '0.015']);
    });

    test('numbers: float noise and exponents become exact decimals', () {
      expect(cleanNumber('12.300000000000001'), '12.3');
      expect(cleanNumber('0.1'), '0.1');
      expect(cleanNumber('1E3'), '1000');
      expect(cleanNumber('-0.0000001'), '0');
      expect(cleanNumber('abc'), 'abc');
      expect(parseDecimal('₹ 1,250.50'), d('1250.5'));
      expect(parseDecimal('Rs.40'), di(40));
      expect(parseDecimal('18%'), di(18));
      expect(parseDecimal('.5'), d('0.5'));
      expect(parseDecimal('5.'), di(5));
      expect(parseDecimal('1.2.3'), isNull);
      expect(parseDecimal(''), isNull);
    });

    test('csv: BOM, quotes, commas and newlines inside quotes, CRLF, semicolons', () {
      final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('Name,Unit\r\n"Ghee, pure",kg\r\n"Say ""hi""\nthere",pcs\r\n')]);
      expect(readSheet(bytes, 'a.csv'), [
        ['Name', 'Unit'],
        ['Ghee, pure', 'kg'],
        ['Say "hi"\nthere', 'pcs'],
      ]);
      expect(readCsv('Name;Unit;GST\nRava;kg;5,5'), [
        ['Name', 'Unit', 'GST'],
        ['Rava', 'kg', '5,5'],
      ]);
    });

    test('clear messages for files we cannot read', () {
      expect(() => readSheet(Uint8List.fromList([1, 2, 3]), 'x.xlsx'), throwsA(isA<SheetReadError>()));
      expect(
        () => readSheet(Uint8List(0), 'old.xls'),
        throwsA(predicate((e) => e is SheetReadError && e.message.contains('.xlsx'))),
      );
    });

    test('units people write', () {
      expect([for (final u in ['Kgs', 'KG', 'gms', 'Ltr', 'Nos', 'pc', 'dz', 'ML.', 'quintal']) parseUnit(u)], [
        'kg', 'kg', 'g', 'l', 'pcs', 'pcs', 'dozen', 'ml', 'quintal',
      ]);
      expect(parseUnit('bag'), isNull);
      expect(parseKind('Made here'), ItemKind.manufactured);
      expect(parseKind('made & bought'), ItemKind.both);
      expect(parseKind('Raw material'), ItemKind.purchased);
      expect(parseKind('xyz'), isNull);
    });
  });

  group('planning and importing', () {
    late AppDatabase db;
    final pack = packById('food');

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.saveItem(
        ItemsCompanion.insert(
          name: 'Sugar',
          kind: ItemKind.purchased,
          stockUnit: 'kg',
          tracking: Tracking.batch,
          gstRate: di(5),
          standardCost: Value(di(40)),
          category: const Value('Raw material'),
        ),
        [ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'bag', toQty: di(50), toUnit: 'kg')],
      );
      await db.saveItem(
        ItemsCompanion.insert(name: 'Ladoo', kind: ItemKind.manufactured, stockUnit: 'pcs', tracking: Tracking.batch, gstRate: di(5)),
        const [],
      );
    });
    tearDown(() => db.close());

    Future<List<ItemRow>> items() => db.select(db.items).get();

    test('Excel-style file: header aliases, new rows, defaults', () async {
      final plan = planItemImport(readSheet(excelLikeFile(), 'x.xlsx'), await items(), pack);
      expect(plan.problems, isEmpty);
      expect(plan.columns, {ItemCol.name, ItemCol.unit, ItemCol.gst, ItemCol.cost, ItemCol.hsn});
      expect([for (final r in plan.rows) (r.line, r.name, r.action)], [
        (2, 'Maida (fine)', RowAction.add),
        (4, 'Sugar & Co', RowAction.add),
      ]);
      final maida = plan.rows[0].item!;
      expect(maida.stockUnit.value, 'kg');
      expect(maida.standardCost.value, d('42.3'));
      expect(maida.hsn.value, '11010000');
      expect(maida.kind.value, ItemKind.purchased);
      expect(maida.tracking.value, pack.defaultTracking);
      expect(plan.rows[1].item!.gstRate.value, di(5)); // blank → 5
      expect(plan.rows[1].item!.stockUnit.value, 'g');
      expect(plan.canImport, isTrue);
    });

    test('every kind of mistake is caught per row with its row number', () async {
      final sheet = [
        ['Your items'], // title row above the header is fine
        ['Name', 'Unit', 'Type', 'GST %', 'Cost', 'Selling price', 'Min stock', 'Shelf life', 'HSN'],
        ['', 'kg'],
        ['Rava', 'bag'],
        ['Besan', ''],
        ['Ghee', 'kg', 'Bought', '5', 'abc'],
        ['Oil', 'l', '', '120'],
        ['Salt', 'kg', '', '5', '-1'],
        ['Jar', 'pcs', '', '', '', '', '', '1.5'],
        ['rava ', 'kg'],
        ['Cardamom', 'g', 'Purchased', '7', '', '', '', '', '09.08'],
        ['Cake', 'pcs', 'Made here', '18', '100', '450', '', '3'],
        ['Rava', 'kg'],
      ];
      final plan = planItemImport(sheet, await items(), pack);
      final byLine = {for (final r in plan.rows) r.line: r};
      expect(byLine[3]!.errors, ['Name is empty']);
      expect(byLine[4]!.errors.single, startsWith('Unit "bag" is not known'));
      expect(byLine[5]!.errors, ['Unit is empty']);
      expect(byLine[6]!.errors, ['Cost "abc" is not a number']);
      expect(byLine[7]!.errors, ['GST % cannot be more than 100']);
      expect(byLine[8]!.errors, ['Cost cannot be negative']);
      expect(byLine[9]!.errors.single, contains('whole days'));
      // "rava " repeats row 4 — flagged even though row 4 has its own problem.
      expect(byLine[10]!.errors.single, contains('Same name again (first on row 4)'));
      expect(byLine[11]!.action, RowAction.add);
      expect(byLine[11]!.warnings, ['GST 7% is unusual', 'HSN "09.08" should be 2–8 digits']);
      expect(byLine[12]!.action, RowAction.add);
      expect(byLine[12]!.warnings.single, contains('Cost ignored'));
      expect(byLine[12]!.item!.standardCost.value, isNull);
      expect(byLine[12]!.item!.shelfLifeDays.value, 3);
      expect(byLine[12]!.item!.expiryTracked.value, isTrue);
      expect(byLine[13]!.errors.single, contains('Same name again (first on row 4)'));
      expect(plan.canImport, isFalse);
    });

    test('existing items: blank keeps, values update, unit change refused, conversions kept', () async {
      final sheet = [
        ['NAME', 'UNIT', 'GST %', 'Cost per unit', 'Category', 'Min stock'],
        ['sugar', 'kg', '5', '42.50', '', '25'],
        ['Ladoo', 'kg'],
        ['LADOO ', 'pcs', '5'], // never reached: duplicate of row 3
      ];
      var plan = planItemImport(sheet, await items(), pack);
      expect(plan.rows[0].action, RowAction.update);
      expect(plan.rows[0].name, 'Sugar');
      expect(plan.rows[0].changes, ['Cost ₹40.00 → ₹42.50', 'Min stock auto → 25']);
      expect(plan.rows[1].errors.single, contains('Unit cannot change from pcs to kg'));
      expect(plan.rows[2].errors.single, contains('Same name again'));

      plan = planItemImport(sheet.take(2).toList(), await items(), pack);
      expect(plan.canImport, isTrue);
      await db.importItems([for (final r in plan.rows) r.item!]);
      final sugar = (await items()).firstWhere((i) => i.name == 'Sugar');
      expect(sugar.standardCost, d('42.5'));
      expect(sugar.minStock, di(25));
      expect(sugar.category, 'Raw material'); // blank cell kept it
      expect(sugar.gstRate, di(5));
      expect((await db.conversionsFor(sugar.id)).single.fromUnit, 'bag');

      // Same file again → nothing to do.
      plan = planItemImport(sheet.take(2).toList(), await items(), pack);
      expect(plan.rows.single.action, RowAction.same);
      expect(plan.canImport, isFalse);
    });

    test('downloaded item list imports back with no changes (round trip)', () async {
      await db.saveItem(
        ItemsCompanion.insert(
          name: 'Ghee "A1", 1 l',
          kind: ItemKind.both,
          stockUnit: 'l',
          tracking: Tracking.batch,
          gstRate: d('0.25'),
          hsn: const Value('0405'),
          standardCost: Value(d('612.345678')),
          salePrice: Value(d('700')),
          minStock: Value(d('2.5')),
          expiryTracked: const Value(true),
          shelfLifeDays: const Value(180),
        ),
        const [],
      );
      final file = itemsWorkbook(await items());
      final rows = readSheet(file, 'Rieki items.xlsx');
      expect(rows.first, [for (final c in ItemCol.values) itemColTitles[c]]);
      final plan = planItemImport(rows, await items(), pack);
      expect(plan.problems, isEmpty);
      expect([for (final r in plan.rows) (r.name, r.action, r.changes)], everyElement(isA<(String, RowAction, List<String>)>().having((x) => x.$2, 'action', RowAction.same)));
      expect(plan.rows.length, 3);
    });

    test('import is all or nothing', () async {
      final before = (await items()).length;
      await expectLater(
        db.importItems([
          ItemsCompanion.insert(name: 'Good', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)),
          ItemsCompanion.insert(name: '', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)),
        ]),
        throwsA(anything),
      );
      expect((await items()).length, before);
    });

    test('no header / no rows', () async {
      expect(planItemImport([['a', 'b'], ['c']], await items(), pack).problems.single, contains('"Name"'));
      expect(planItemImport([['Name', 'Unit']], await items(), pack).problems.single, contains('no item rows'));
    });
  });
}
