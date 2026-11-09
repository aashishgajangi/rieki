import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/backup_service.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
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

    final outbox = await helper.sync.pending();
    expect(outbox.map((o) => o.kind), ['sale', 'customer', 'sale', 'payment', 'sale', 'sale_edit', 'sale', 'sale_cancel']);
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

  test('what main cannot take in is kept with the reason, and can be retried', () async {
    // Main sells most of the stock before the helper syncs.
    await main.salesSvc.post(bill(ladoo, 90)..paid[PayMode.cash] = di(1350));
    await helper.salesSvc.post(bill(ladoo, 20)..paid[PayMode.cash] = di(300));
    await settle();
    final res = await main.sync.replay(helper.device!.deviceId, await helper.sync.pending());
    expect(res.applied, 0);
    expect(res.problems.single, contains('INV-A/26-27/0001'));
    expect((await main.sync.problems()).single.error, contains('not enough stock'));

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

  test('the main device keeps nothing in an outbox', () async {
    await main.salesSvc.post(bill(ladoo, 1)..paid[PayMode.cash] = di(15));
    expect(await main.sync.pending(), isEmpty);
  });
}
