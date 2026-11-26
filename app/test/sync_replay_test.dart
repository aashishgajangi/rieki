import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/backup_service.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/production_service.dart';
import 'package:rieki/data/purchase_returns_service.dart';
import 'package:rieki/data/returns_service.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/data/sync_service.dart';
import 'package:rieki_core/rieki_core.dart';

// Wi-Fi sync step 2 (docs/07-sync-design.md): a helper's day, replayed on the
// main device, gives the same bills, numbers, totals, costs and dues.
Future<void> settle([int ms = 60]) => Future<void>.delayed(Duration(milliseconds: ms));

Future<RiekiStore> open(AppDatabase db) async {
  final s = RiekiStore(db);
  while (!s.ready || s.device == null) {
    await settle(20);
  }
  return s;
}

SaleDraft bill(int item, int qty, {int? customer, bool credit = false}) {
  final d = SaleDraft()
    ..date = DateTime(2026, 11, 9, 11)
    ..customerId = customer
    ..lines.add(SaleLineDraft()
      ..itemId = item
      ..qty = di(qty)
      ..unit = 'pcs'
      ..price = di(15)
      ..gstRate = di(5));
  return d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  late AppDatabase mainDb, helperDb;
  late RiekiStore main, helper;
  late int ladoo, shree;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('rieki_sync');
    mainDb = AppDatabase(NativeDatabase(File('${dir.path}/main.sqlite')));
    await mainDb.saveBusiness(
      BusinessesCompanion.insert(
        name: 'N',
        type: BusinessType.manufacturer,
        gstScheme: GstScheme.regular,
        stateCode: '27',
        packId: 'food',
      ),
    );
    ladoo = await mainDb.saveItem(
      ItemsCompanion.insert(
        name: 'Ladoo',
        kind: ItemKind.purchased,
        stockUnit: 'pcs',
        tracking: Tracking.batch,
        gstRate: di(5),
        standardCost: Value(di(10)),
        salePrice: Value(di(15)),
      ),
      const [],
    );
    shree = await mainDb.into(mainDb.customers).insert(
      CustomersCompanion.insert(name: 'Shree Sweets', type: CustomerType.business, stateCode: const Value('27')),
    );
    main = await open(mainDb);
    await main.stock.recordCount(ladoo, di(100));

    // The helper starts from a copy of the main book, with its own identity.
    final book = await BackupService(mainDb).snapshotTo(File('${dir.path}/book.sqlite'));
    final probe = AppDatabase(NativeDatabase.memory());
    final me = (await probe.ensureDevice()).copyWith(role: DeviceRole.helper, seriesCode: 'A');
    await probe.close();
    await SyncService.stampDevice(book, me);
    helperDb = AppDatabase(NativeDatabase(book));
    helper = await open(helperDb);
    await settle();
  });

  tearDown(() async {
    main.dispose();
    helper.dispose();
    await mainDb.close();
    await helperDb.close();
    dir.deleteSync(recursive: true);
  });

  test('a helper\'s day replayed on main gives the same book', () async {
    expect(helper.sync.isHelper, isTrue);
    expect(main.sync.isHelper, isFalse);

    // Meanwhile the main device bills too (its own series).
    await main.salesSvc.post(bill(ladoo, 2)..paid[PayMode.cash] = di(30));

    // Helper's day: cash bill, new customer on credit, money received, an
    // edit, and a cancelled bill.
    final h = helper.salesSvc;
    final s1 = await h.post(bill(ladoo, 3)..paid[PayMode.upi] = di(45));
    final ravi = await h.saveCustomer(
      CustomersCompanion.insert(name: 'Ravi', type: CustomerType.retail, phone: const Value('98200 00000')),
    );
    await settle();
    await h.post(bill(ladoo, 4, customer: ravi));
    await h.receivePayment(ravi, di(20), PayMode.cash, date: DateTime(2026, 11, 9, 12));
    await h.post(bill(ladoo, 1, customer: shree));
    await settle();
    final edited = bill(ladoo, 5)..paid[PayMode.upi] = di(75);
    await h.edit(s1, edited, reason: 'one more box');
    final s4 = await h.post(bill(ladoo, 2)..paid[PayMode.cash] = di(30));
    await settle();
    await h.cancel(s4, reason: 'customer left');
    await settle();

    final outbox = await helper.sync.prepare();
    expect(outbox.map((o) => o.kind), ['sale', 'row', 'sale', 'payment', 'sale', 'sale_edit', 'sale', 'sale_cancel']);
    expect(outbox.first.docNo, 'INV-A/26-27/0001');

    final res = await main.sync.replay(helper.device!.deviceId, outbox);
    expect(res.problems, isEmpty);
    expect(res.applied, 8);
    await settle(150);

    // Same bills, same numbers and amounts as on the helper.
    String sig(RiekiStore s, SaleRow x) =>
        '${x.invoiceNo} ${x.total} ${x.costOfGoods} ${x.cancelled} ${x.customerName}';
    final helperBills = {for (final x in helper.sales) x.invoiceNo: sig(helper, x)};
    final mainBills = {for (final x in main.sales.where((x) => x.invoiceNo.startsWith('INV-A'))) x.invoiceNo: sig(main, x)};
    expect(mainBills, helperBills);
    expect(main.sales.where((x) => x.invoiceNo == 'INV/26-27/0001'), hasLength(1));

    // Ravi exists on main and owes the same.
    final raviMain = main.customers.firstWhere((c) => c.name == 'Ravi');
    expect(raviMain.phone, '98200 00000');
    expect(main.salesSvc.outstanding(raviMain.id), helper.salesSvc.outstanding(ravi));
    expect(main.salesSvc.outstanding(shree), helper.salesSvc.outstanding(shree));

    // Stock on main: 100 − 2 (main) − 5 − 4 − 1 (helper; the cancelled 2 came back).
    expect(main.inventory.onHand('$ladoo'), di(88));

    // Sending the same outbox again changes nothing.
    final again = await main.sync.replay(helper.device!.deviceId, outbox);
    expect(again.applied, 0);
    expect(again.skipped, 8);
    await settle(100);
    expect(main.sales.length, 5); // 1 from main + 4 from the helper
  });

  test('permanent ids (docs/08): new records keep the helper\'s uid on main; a resend never duplicates', () async {
    // Main makes a customer first, so helper and main numbers differ.
    await main.salesSvc.saveCustomer(CustomersCompanion.insert(name: 'Mehta', type: CustomerType.retail));
    final h = helper.salesSvc;
    final ravi = await h.saveCustomer(CustomersCompanion.insert(name: 'Ravi', type: CustomerType.retail));
    await settle();
    final saleId = await h.post(bill(ladoo, 3, customer: ravi));
    await settle();
    final raviUid = helper.customers.firstWhere((c) => c.id == ravi).uid!;
    final saleRow = await (helperDb.select(helperDb.sales)..where((x) => x.id.equals(saleId))).getSingle();
    final lineUids = [for (final l in await (helperDb.select(helperDb.saleLines)..where((x) => x.saleId.equals(saleId))).get()) l.uid];
    final ladooUid = helper.items.firstWhere((i) => i.id == ladoo).uid!;
    expect(ladooUid, main.items.firstWhere((i) => i.id == ladoo).uid); // the same book

    final outbox = await helper.sync.prepare();
    final res = await main.sync.replay(helper.device!.deviceId, outbox);
    expect(res.problems, isEmpty);
    await settle(150);

    // Ravi, the bill and its lines have the helper's permanent ids on main.
    final raviMain = main.customers.firstWhere((c) => c.name == 'Ravi');
    expect(raviMain.uid, raviUid);
    expect(raviMain.id, isNot(ravi)); // a different number, the same record
    final mainSale = await (mainDb.select(mainDb.sales)..where((x) => x.invoiceNo.equals(saleRow.invoiceNo))).getSingle();
    expect(mainSale.uid, saleRow.uid);
    expect(mainSale.customerId, raviMain.id);
    final mainLines = await (mainDb.select(mainDb.saleLines)..where((x) => x.saleId.equals(mainSale.id))).get();
    expect([for (final l in mainLines) l.uid], lineUids);

    // Main lost its notes of what it took in (as after a restore): the same
    // entries again find Ravi and the bill by uid — no second Ravi, no second bill.
    await mainDb.delete(mainDb.syncLog).go();
    final again = await main.sync.replay(helper.device!.deviceId, outbox);
    expect(again.problems, isEmpty);
    await settle(150);
    expect(main.customers.where((c) => c.name == 'Ravi'), hasLength(1));
    expect(main.sales.where((x) => x.invoiceNo == saleRow.invoiceNo), hasLength(1));
  });

  test('what main cannot take in is kept with the reason, and can be retried', () async {
    // Main sells most of the stock before the helper syncs.
    await main.salesSvc.post(bill(ladoo, 90)..paid[PayMode.cash] = di(1350));
    await helper.salesSvc.post(bill(ladoo, 20)..paid[PayMode.cash] = di(300));
    await settle();
    final res = await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    expect(res.applied, 0);
    expect(res.problems.single, contains('INV-A/26-27/0001'));
    expect((await main.sync.problems()).single.error, contains('not enough Ladoo in stock'));

    // Owner counts the shelf on main, then retries.
    await main.stock.recordCount(ladoo, di(30));
    await settle();
    final retry = await main.sync.retryProblems();
    expect(retry.problems, isEmpty);
    expect(retry.applied, 1);
    expect(await main.sync.problems(), isEmpty);
    await settle(100);
    expect(main.sales.any((x) => x.invoiceNo == 'INV-A/26-27/0001'), isTrue);
  });

  // docs R22a: a helper's count applies as of when it was counted.
  test('count on helper, then a sale on main: the sale stays on top (85)', () async {
    await helper.stock.recordCount(ladoo, di(90));
    await settle(20);
    await main.salesSvc.post(bill(ladoo, 5)..paid[PayMode.cash] = di(75));
    await settle();
    final res = await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    expect(res.problems, isEmpty);
    await settle(100);
    expect(main.inventory.onHand('$ladoo'), di(85));
  });

  test('a sale on main, then a count on helper: the count is what is on the shelf (90)', () async {
    await main.salesSvc.post(bill(ladoo, 5)..paid[PayMode.cash] = di(75));
    await settle(20);
    await helper.stock.recordCount(ladoo, di(90));
    await settle();
    final res = await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    expect(res.problems, isEmpty);
    await settle(100);
    expect(main.inventory.onHand('$ladoo'), di(90));
  });

  test('helper sells, counts, sells again; main sold after the count', () async {
    await helper.salesSvc.post(bill(ladoo, 3)..paid[PayMode.cash] = di(45)); // 97 on helper
    await settle(20);
    await helper.stock.recordCount(ladoo, di(95)); // 2 missing
    await settle(20);
    await main.salesSvc.post(bill(ladoo, 4)..paid[PayMode.cash] = di(60));
    await settle(20);
    await helper.salesSvc.post(bill(ladoo, 1)..paid[PayMode.cash] = di(15));
    await settle();
    final res = await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    expect(res.problems, isEmpty);
    await settle(100);
    // 95 on the shelf at the count, then main sold 4 and the helper 1.
    expect(main.inventory.onHand('$ladoo'), di(90));
  });

  test('helper sells, owner counts on main, then the helper syncs: not taken off twice', () async {
    await helper.salesSvc.post(bill(ladoo, 3)..paid[PayMode.cash] = di(45));
    await settle(20);
    await main.stock.recordCount(ladoo, di(95)); // shelf: 100 − 3 sold − 2 lost
    await settle(20);
    await helper.salesSvc.post(bill(ladoo, 1)..paid[PayMode.cash] = di(15)); // after the count
    await settle();
    final res = await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    expect(res.problems, isEmpty);
    await settle(100);
    expect(main.inventory.onHand('$ladoo'), di(94));
    // The bills are all there; only the stock was balanced.
    expect(main.sales.where((s) => s.invoiceNo.startsWith('INV-A')), hasLength(2));
  });

  test('a helper count that matches its own book still tells main what is on the shelf', () async {
    await main.salesSvc.post(bill(ladoo, 5)..paid[PayMode.cash] = di(75));
    await settle(20);
    // The helper does not know about main's sale; someone put 5 back.
    await helper.stock.recordCount(ladoo, di(100));
    await settle();
    final res = await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    expect(res.problems, isEmpty);
    await settle(100);
    expect(main.inventory.onHand('$ladoo'), di(100));
  });

  // A lost reply: main took the outbox in, the helper never heard back, kept
  // working on its old book and sent everything again.
  test('lost reply: a later bill for an item made on the helper hits the right item', () async {
    final barfi = await helperDb.saveItem(
      ItemsCompanion.insert(name: 'Barfi', kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.batch, gstRate: di(5), standardCost: Value(di(8))),
      const [],
    );
    await settle();
    await helper.stock.recordCount(barfi, di(10));
    await settle();
    // Main makes Peda meanwhile, so Peda takes the id Barfi has on the helper.
    final peda = await mainDb.saveItem(
      ItemsCompanion.insert(name: 'Peda', kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.batch, gstRate: di(5), standardCost: Value(di(8))),
      const [],
    );
    expect(peda, barfi);
    await main.stock.recordCount(peda, di(10));
    await settle();
    expect((await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare())).problems, isEmpty);
    await settle(100);

    // Reply lost: the helper bills 1 Barfi and sends everything again.
    await helper.salesSvc.post(bill(barfi, 1)..paid[PayMode.cash] = di(15));
    await settle();
    final res = await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    expect(res.problems, isEmpty);
    expect(res.applied, 1);
    await settle(100);
    int mainId(String name) => main.items.firstWhere((i) => i.name == name).id;
    expect(main.items.where((i) => i.name == 'Barfi'), hasLength(1));
    expect(main.inventory.onHand('${mainId('Barfi')}'), di(9));
    expect(main.inventory.onHand('${mainId('Peda')}'), di(10));
  });

  test('lost reply: a second price change is not skipped, and no item is doubled', () async {
    Future<void> price(int id, int p) async {
      await (helperDb.update(helperDb.items)..where((i) => i.id.equals(id))).write(ItemsCompanion(salePrice: Value(di(p))));
      await settle();
    }

    // An item made on main, changed on the helper twice with a lost reply between.
    await price(ladoo, 20);
    await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    await settle(100);
    await price(ladoo, 25);
    expect((await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare())).problems, isEmpty);
    await settle(100);
    expect(main.items.firstWhere((i) => i.id == ladoo).salePrice, di(25));

    // An item made on the helper, then changed after a lost reply.
    final jalebi = await helperDb.saveItem(
      ItemsCompanion.insert(name: 'Jalebi', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.batch, gstRate: di(5), salePrice: Value(di(300))),
      const [],
    );
    await settle();
    await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    await settle(100);
    await price(jalebi, 320);
    expect((await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare())).problems, isEmpty);
    await settle(100);
    expect(main.items.where((i) => i.name == 'Jalebi').map((i) => i.salePrice), [di(320)]);

    // And the same outbox once more changes nothing.
    final again = await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    expect(again.applied, 0);
  });

  test('the main device keeps nothing in an outbox', () async {
    await main.salesSvc.post(bill(ladoo, 1)..paid[PayMode.cash] = di(15));
    expect(await main.sync.pending(), isEmpty);
  });

  test('everything else: items, supplier, purchase, recipe, batch, return, counts, expenses', () async {
    final hdb = helperDb;
    // New things made on the helper.
    final kaju = await hdb.saveItem(
      ItemsCompanion.insert(name: 'Kaju', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.batch, gstRate: di(5)),
      const [],
    );
    final katli = await hdb.saveItem(
      ItemsCompanion.insert(
        name: 'Kaju katli',
        kind: ItemKind.manufactured,
        stockUnit: 'pcs',
        tracking: Tracking.batch,
        gstRate: di(5),
        salePrice: Value(di(30)),
      ),
      const [],
    );
    final arihant = await hdb.saveSupplier(SuppliersCompanion.insert(name: 'Arihant Dryfruits'));
    final f = await hdb.createFormula(katli, di(20), 'pcs');
    await hdb.addFormulaLine(f, kaju, d('0.5'), 'kg');
    await settle(150);

    final h = helper;
    final pd = PurchaseDraft()
      ..supplierId = arihant
      ..billNo = 'AR/77'
      ..date = DateTime(2026, 11, 9, 9)
      ..paid = {};
    pd.lines.first
      ..itemId = kaju
      ..qty = di(2)
      ..unit = 'kg'
      ..rate = di(800)
      ..gstRate = di(5);
    final bill = await h.stock.postPurchase(pd);
    await settle();
    await h.payables.pay(arihant, di(500), PayMode.upi, date: DateTime(2026, 11, 9, 10), billId: bill);
    await h.production.post(RunDraft(f)..date = DateTime(2026, 11, 9, 10));
    await settle();
    final sale = await h.salesSvc.post(
      SaleDraft()
        ..date = DateTime(2026, 11, 9, 12)
        ..lines.add(SaleLineDraft()
          ..itemId = katli
          ..qty = di(3)
          ..unit = 'pcs'
          ..price = di(30)
          ..gstRate = di(5))
        ..paid[PayMode.cash] = di(90),
    );
    await settle();
    final saleLine = h.saleLines.firstWhere((l) => l.saleId == sale);
    await h.returns.post(ReturnDraft(sale)
      ..date = DateTime(2026, 11, 9, 13)
      ..lines[saleLine.id] = (ReturnLineDraft(saleLine.id)..qty = one));
    final billLine = h.purchaseLines.firstWhere((l) => l.billId == bill);
    await h.purchaseReturns.post(PurchaseReturnDraft(bill)
      ..date = DateTime(2026, 11, 9, 14)
      ..lines[billLine.id] = (PurchaseReturnLineDraft(billLine.id)..qty = d('0.5')));
    await h.stock.recordCount(ladoo, di(95), note: 'evening count');
    await h.stock.writeOff(ladoo, one, note: 'broken');
    await hdb.into(hdb.expenses).insert(
      ExpensesCompanion.insert(date: DateTime(2026, 11, 9), kind: ExpenseKind.expense, category: 'Gas', amount: di(900), mode: PayMode.cash),
    );
    await (hdb.update(hdb.customers)..where((c) => c.id.equals(shree))).write(const CustomersCompanion(phone: Value('022 555')));
    await settle(150);

    // Meanwhile main adds its own item, so ids differ between the devices.
    await mainDb.saveItem(
      ItemsCompanion.insert(name: 'Pista', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.batch, gstRate: di(5)),
      const [],
    );
    await settle();

    final res = await main.sync.replay(helper.device!.deviceId, await helper.sync.prepare());
    expect(res.problems, isEmpty);
    await settle(200);

    int mainId(String name) => main.items.firstWhere((i) => i.name == name).id;
    // Every item's stock is the same on both devices.
    for (final name in ['Ladoo', 'Kaju', 'Kaju katli']) {
      final hi = h.items.firstWhere((i) => i.name == name).id;
      expect(main.inventory.onHand('${mainId(name)}'), h.inventory.onHand('$hi'), reason: name);
      expect(main.inventory.onHandValue('${mainId(name)}'), h.inventory.onHandValue('$hi'), reason: '$name value');
    }
    expect(main.items.any((i) => i.name == 'Pista'), isTrue);
    // Recipe arrived pointing at main's items.
    final mf = main.formulaForItem(mainId('Kaju katli'))!;
    expect(main.formulaLines.where((l) => l.formulaId == mf.id).single.itemId, mainId('Kaju'));
    // Same documents and numbers.
    expect(main.sales.map((x) => '${x.invoiceNo} ${x.total}').toSet(), h.sales.map((x) => '${x.invoiceNo} ${x.total}').toSet());
    expect(main.creditNotes.map((x) => '${x.noteNo} ${x.total}'), h.creditNotes.map((x) => '${x.noteNo} ${x.total}'));
    expect(main.creditNotes.single.noteNo, 'CN-A/26-27/0001');
    expect(main.debitNotes.map((x) => '${x.noteNo} ${x.total}'), h.debitNotes.map((x) => '${x.noteNo} ${x.total}'));
    // Supplier dues, expenses and the customer change.
    final mainArihant = main.suppliers.firstWhere((x) => x.name == 'Arihant Dryfruits').id;
    expect(main.payables.outstanding(mainArihant), h.payables.outstanding(arihant));
    expect(main.expenses.single.amount, di(900));
    expect(main.customers.firstWhere((c) => c.id == shree).phone, '022 555');
  });
}
