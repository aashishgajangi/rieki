import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/import/bill_source.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/features/purchase/purchase_screen.dart';
import 'package:rieki/import/bill_to_draft.dart';
import 'package:rieki_core/rieki_core.dart';

import 'support/invoice_pdf.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

/// R21 in the app: PDF bill → draft → posted bill, with item-name memory.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  usePdfiumForTests();
  final seller = gstin('27AAACS1234A1Z');
  final own = gstin('27ABCDE1234F1Z');
  late AppDatabase db;
  late RiekiStore store;
  late int maida, sugar, mill;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(
        name: 'Nisarga Foods',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        gstin: Value(own),
        packId: 'food',
      ),
    );
    // "Flour Maida" does not match "Maida 50kg Bag" by name (only half
    // the words) — the owner picks it once, then it is remembered.
    maida = await db.saveItem(
      ItemsCompanion.insert(name: 'Flour Maida', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)),
      [ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'bag', toQty: di(50), toUnit: 'kg')],
    );
    sugar = await db.saveItem(
      ItemsCompanion.insert(name: 'Sugar', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(18)),
      const [],
    );
    mill = await db.saveSupplier(SuppliersCompanion.insert(name: 'Shree Flour Mills', gstin: Value(seller), stateCode: const Value('27')));
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  test('read → review → post: totals match the bill; names remembered for next time', () async {
    final pdf = await invoicePdf(seller, own);
    final b = await readBillFile(pdf, 'bill.pdf', ownGstin: own);
    var d = billToDraft(store, b);
    expect(d.supplierId, mill);
    expect(d.billNo, 'SFM/1042/26-27');
    expect(d.date, DateTime(2026, 10, 5));
    expect(d.lines.length, 2);
    final m = d.lines[0], s = d.lines[1];
    expect(m.billText, 'Maida 50kg Bag');
    expect(m.itemId, isNull); // owner must choose
    expect((s.billText, s.itemId, s.unit, s.qty, s.rate), ('Sugar M-30', sugar, 'kg', di(100), di(42)));
    expect(s.gstRate, di(5)); // the bill's 5%, not the item's 18%
    expect(unitNotes(store, d), isEmpty);

    // Owner picks the item: the bill's "Bag" is a unit the item knows.
    applyItemToBillLine(store, m, store.item(maida)!, d.date);
    expect((m.unit, m.qty, m.rate, m.gstRate), ('bag', di(10), di(1500), di(5)));

    final r = store.stock.preview(d)!;
    expect(r.payable, b.total); // 20,160.00 — the same as the bill
    await store.stock.postPurchase(d);
    await learnAliases(store, d);
    await settle();
    expect(store.inventory.onHand('$maida'), di(500)); // 10 bags × 50 kg
    expect(store.itemAliases.map((a) => (a.supplierId, a.billText, a.itemId)), containsAll([
      (mill, 'maida 50 kg bag', maida),
      (mill, 'sugar m 30', sugar),
    ]));

    // Next bill from the same supplier: matched by memory.
    d = billToDraft(store, b);
    expect(d.lines.map((l) => (l.itemId, l.unit)), [(maida, 'bag'), (sugar, 'kg')]);
    // The duplicate guard still sees it as already entered.
    expect(store.stock.findDuplicate(d), isNotNull);
  });

  test('new items from the bill: "Maida 50kg Bag" → kg item with 1 bag = 50 kg; posts correctly', () async {
    final b = await readBillFile(await invoicePdf(seller, own), 'bill.pdf', ownGstin: own);
    // Pretend Flour Maida does not exist: archive it.
    await db.saveItem(ItemsCompanion(id: Value(maida), archived: const Value(true)), [
      ItemConversionsCompanion.insert(itemId: 0, fromQty: one, fromUnit: 'bag', toQty: di(50), toUnit: 'kg'),
    ]);
    await settle();
    final d = billToDraft(store, b);
    final un = unmatchedLines(d);
    expect(un.map((l) => l.billText), ['Maida 50kg Bag']);
    final c = NewItemChoice(un.single, suggestionFor(un.single));
    expect((c.name, c.stockUnit, c.pack, c.gstRate, c.hsn), ('Maida 50kg Bag', 'kg', ('bag', di(50)), di(5), '11010000'));
    c.name = 'Maida';
    await createItemsFromBill(store, d, [c]);
    final made = store.activeItems.firstWhere((i) => i.name == 'Maida');
    expect((made.stockUnit, made.gstRate, made.hsn, made.kind), ('kg', di(5), '11010000', ItemKind.purchased));
    final line = d.lines.first;
    expect((line.itemId, line.unit, line.qty, line.rate), (made.id, 'bag', di(10), di(1500)));
    expect(unmatchedLines(d), isEmpty);
    expect(store.stock.preview(d)!.payable, b.total);
    await store.stock.postPurchase(d);
    await learnAliases(store, d);
    await settle();
    expect(store.inventory.onHand('${made.id}'), di(500)); // 10 bags × 50 kg
    expect(store.inventory.averageCost('${made.id}'), di(30)); // ₹1,500 a bag = ₹30/kg
    // Next bill: matched to the new item by memory.
    expect(billToDraft(store, b).lines.first.itemId, made.id);
  });

  test('new item with a name that exists is not duplicated', () async {
    final b = await readBillFile(await invoicePdf(seller, own), 'bill.pdf', ownGstin: own);
    final d = billToDraft(store, b);
    final c = NewItemChoice(unmatchedLines(d).single, suggestionFor(unmatchedLines(d).single))..name = 'flour maida';
    final before = store.items.length;
    await createItemsFromBill(store, d, [c]);
    await settle();
    expect(store.items.length, before);
    expect((d.lines.first.itemId, d.lines.first.unit), (maida, 'bag'));
  });

  List<BillWord> words(List<String> lines) => [
    for (final (i, line) in lines.indexed)
      for (final m in RegExp(r'\S+').allMatches(line))
        BillWord(m[0]!, left: m.start * 10, right: m.end * 10, top: i * 20, bottom: i * 20 + 14),
  ];
  final memo = [
    'SHARDA DRY FRUITS CO.',
    'Mumbai, Ph. no.: 9800012345',
    'Cash Memo',
    'Bill To                     Invoice No.: 5521',
    'Nisarga Foods               Date: 01-11-2026',
    'Contact No.: 9123400000',
    'Product          Quantity  Unit  Price/ unit   Amount',
    'Almond ND        10        KGS   1,100.00      11,000.00',
    'Total                                          11,000.00',
  ];

  test('Kaju on the bill finds the item Cashew; an existing item on a memo stays at 0%', () async {
    final cashew = await db.saveItem(
      ItemsCompanion.insert(name: 'Cashew W320', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.none, gstRate: di(5)),
      const [],
    );
    await settle();
    final b = readBill(words([...memo.take(7), 'KAJU W-320       5         KGS   800.00        4,000.00', 'Total                                          4,000.00']), ownGstin: own);
    final d = billToDraft(store, b);
    expect(d.lines.single.itemId, cashew);
    expect(d.lines.single.matchedBy, MatchedBy.name); // shown for checking
    expect(d.gstBill, isFalse);
    expect(d.lines.single.gstRate, zero); // not the item's 5%
  });

  test('cash memo without GSTIN: supplier found by name; lines at 0% GST; total matches', () async {
    final sharda = await db.saveSupplier(SuppliersCompanion.insert(name: 'Sharda Dry Fruits Co', phone: const Value('9800012345')));
    await settle();
    final b = readBill(words(memo), ownGstin: own);
    final d = billToDraft(store, b);
    expect(d.supplierId, sharda);
    expect(d.lines.single.gstRate, zero);
    expect(d.lines.single.gstFromBill, isTrue);
    expect(d.gstBill, isFalse); // no GST on the memo → a No GST bill, never the items' 5%
    // New item from a cash memo: no rate guessed (0%, the owner may set it).
    final c = NewItemChoice(d.lines.single, suggestionFor(d.lines.single, billChargesGst: b.chargesGst));
    expect(c.gstRate, zero);
    await createItemsFromBill(store, d, [c]);
    expect(d.lines.single.gstRate, zero); // the bill line stays at the bill's 0%
    expect(store.stock.preview(d)!.payable, di(11000));
  });

  test('new supplier from a cash memo: name and phone offered; other GSTIN never matched by name', () async {
    final b = readBill(words(memo), ownGstin: own);
    expect(supplierForBill(store, b), isNull);
    expect((b.sellerName, b.sellerPhone), ('SHARDA DRY FRUITS CO.', '9800012345'));
    // A supplier with this name but a different GSTIN on the bill is not used.
    await db.saveSupplier(SuppliersCompanion.insert(name: 'Shree Flour Mills Pune', gstin: Value(gstin('27AAACX9999A1Z'))));
    await settle();
    final other = readBill(words(['Shree Flour Mills Pune', 'GSTIN $seller', ...memo.skip(2)]), ownGstin: own);
    expect(supplierForBill(store, other)?.id, mill); // by GSTIN, not by the similar name
  });

  test('GSTIN unreadable: supplier found by PAN; a misread discount never reaches the bill', () async {
    // The supplier's GSTIN holds the PAN AAACS1234A; the bill shows only the PAN.
    final b = ReadBill(
      sellerPan: 'AAACS1234A',
      billNo: 'X-1',
      lines: [
        ReadLine(description: 'Sugar', qty: di(30), unit: 'kg', rate: di(101), discount: di(30330), amount: di(30330), gstRate: di(5)),
      ],
    );
    expect(supplierForBill(store, b)?.id, mill);
    final d = billToDraft(store, b);
    expect(d.supplierId, mill);
    final l = d.lines.single;
    expect(l.discount, zero); // ₹30,330 off a ₹3,030 line is a misread, dropped
    expect((l.billQty, l.billRate, l.billAmount), (di(30), di(101), di(30330)));
    expect(l.enteredValue, di(3030)); // shown against the bill's ₹30,330 for the owner to fix
  });

  test('a discount bigger than the line: a clear message naming the line', () async {
    final d = PurchaseDraft()..supplierId = mill;
    d.lines.single
      ..itemId = sugar
      ..unit = 'kg'
      ..qty = di(30)
      ..rate = di(101)
      ..discount = di(30330);
    Object? err;
    try {
      store.stock.preview(d);
    } catch (e) {
      err = e;
    }
    expect(err, isNotNull);
    expect(purchaseErrorText(store, d, err!), startsWith('Sugar: the discount ₹30,330.00 is more than the line value ₹3,030.00'));
  });

  test('unknown unit on the bill is pointed out', () async {
    final b = readBill([
      for (final (i, line) in [
        'Shree Flour Mills',
        'GSTIN $seller',
        'Invoice No: 7   Date: 01/10/2026',
        'Description   Qty   Unit   Rate   Amount',
        'Sugar         2     Box    500    1000.00',
        'Total                              1000.00',
      ].indexed)
        for (final m in RegExp(r'\S+').allMatches(line))
          BillWord(m[0]!, left: m.start * 10, right: m.end * 10, top: i * 20, bottom: i * 20 + 14),
    ], ownGstin: own);
    final d = billToDraft(store, b);
    expect((d.lines.single.itemId, d.lines.single.unit), (sugar, 'kg'));
    expect(unitNotes(store, d).single, contains('the bill says "Box"'));
  });

  test('scanned PDF on a computer → clear message', () async {
    ocrPdf = null;
    final blank = await blankPdf();
    await expectLater(
      readBillFile(blank, 'scan.pdf'),
      throwsA(predicate((e) => e is BillReadError && e.message.contains('scanned picture'))),
    );
    ocrImage = null;
    await expectLater(
      readBillFile(blank, 'photo.jpg'),
      throwsA(predicate((e) => e is BillReadError && e.message.contains('on the phone'))),
    );
  });

  test('v14 → v15: item-name memory table added', () async {
    final dir = Directory.systemTemp.createTempSync('rieki_v15');
    final f = File('${dir.path}/r.sqlite');
    var d1 = AppDatabase(NativeDatabase(f));
    await d1.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    await d1.customStatement('DROP TABLE item_aliases');
    await d1.customStatement('PRAGMA user_version = 14');
    await d1.close();
    d1 = AppDatabase(NativeDatabase(f));
    final s2 = RiekiStore(d1);
    while (!s2.ready) {
      await settle();
    }
    expect(s2.itemAliases, isEmpty);
    expect(s2.business!.name, 'N');
    s2.dispose();
    await d1.close();
    dir.deleteSync(recursive: true);
  });
}
