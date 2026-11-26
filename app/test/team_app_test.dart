import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

// docs/09: people, PINs, rights, Pro gating and "made by" in the book.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late RiekiStore store;
  late int pen;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(BusinessesCompanion.insert(name: 'S', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'));
    pen = await db.saveItem(
      ItemsCompanion.insert(name: 'Pen', kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.none, gstRate: di(18),
          trackStock: const Value(false), salePrice: Value(di(10))),
      const [],
    );
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  Future<void> pro() async {
    await db.into(db.proLicence).insert(ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3));
    await settle();
  }

  test('owner first, then staff; the team is on only with Pro and a second person', () async {
    await expectLater(store.team.add(name: 'Ravi', role: Role.cashier, pin: '4821'), throwsA(isA<ArgumentError>()));
    await store.team.add(name: 'Aashish', role: Role.owner, pin: '7305');
    await settle();
    expect(store.teamOn, isFalse); // owner alone
    expect(store.can(Right.settings), Access.yes); // works as before
    await store.team.add(name: 'Ravi', role: Role.cashier, pin: '4821');
    await settle();
    expect(store.teamOn, isFalse); // no Pro yet
    await pro();
    expect(store.teamOn, isTrue);
    expect(store.can(Right.bill), Access.no); // nobody logged in
    await expectLater(store.team.add(name: 'ravi', role: Role.cashier, pin: '4822'), throwsA(isA<ArgumentError>())); // same name
    await expectLater(store.team.add(name: 'Second owner', role: Role.owner, pin: '4822'), throwsA(isA<ArgumentError>()));
    await expectLater(store.team.add(name: 'Mohan', role: Role.cashier, pin: '1234'), throwsA(isA<ArgumentError>())); // simple PIN
  });

  test('PIN check, five wrong → wait; the PIN itself is never stored', () async {
    await pro();
    await store.team.add(name: 'Aashish', role: Role.owner, pin: '7305');
    await store.team.add(name: 'Ravi', role: Role.cashier, pin: '4821');
    await settle();
    final ravi = store.staff.firstWhere((s) => s.name == 'Ravi');
    expect(ravi.pinHash.contains('4821'), isFalse);
    expect(store.team.checkPin(ravi, '4821'), isNull);
    final t0 = DateTime(2026, 11, 26, 10);
    for (var i = 0; i < 4; i++) {
      expect(store.team.checkPin(ravi, '0000', now: t0), 'Wrong PIN');
    }
    expect(store.team.checkPin(ravi, '0000', now: t0), contains('wait a minute'));
    expect(store.team.checkPin(ravi, '4821', now: t0.add(const Duration(seconds: 5))), contains('Too many wrong PINs'));
    expect(store.team.checkPin(ravi, '4821', now: t0.add(const Duration(minutes: 1))), isNull);
  });

  test('a cashier bills, asks for bigger things, never sees profit; the bill says who made it', () async {
    await pro();
    await store.team.add(name: 'Aashish', role: Role.owner, pin: '7305');
    await store.team.add(name: 'Ravi', role: Role.cashier, pin: '4821');
    await settle();
    final ravi = store.staff.firstWhere((s) => s.name == 'Ravi');
    store.logIn(ravi);
    expect(store.can(Right.bill), Access.yes);
    expect(store.can(Right.bigDiscount), Access.ask);
    expect(store.can(Right.changeBills), Access.ask);
    expect(store.may(Right.seeProfit), isFalse);
    expect(store.may(Right.settings), isFalse);
    final sale = SaleDraft()
      ..lines.add(SaleLineDraft()
        ..itemId = pen
        ..qty = di(3)
        ..unit = 'pcs'
        ..price = di(10)
        ..gstRate = di(18));
    sale.paid[PayMode.cash] = store.salesSvc.preview(sale).total;
    final id = await store.salesSvc.post(sale);
    final row = await (db.select(db.sales)..where((s) => s.id.equals(id))).getSingle();
    expect(row.madeBy, ravi.uid);
    expect(row.madeOn, store.device!.deviceId);

    // The owner ticks "see profit" for Ravi; the owner cannot be demoted.
    await store.team.update(ravi, rights: {...store.rightsOf(ravi), Right.seeProfit});
    await settle();
    expect(store.may(Right.seeProfit), isTrue); // the fresh row is used
    final owner = store.owner!;
    await expectLater(store.team.update(owner, role: Role.cashier), throwsA(isA<ArgumentError>()));
    await expectLater(store.team.update(owner, active: false), throwsA(isA<ArgumentError>()));

    // Ravi leaves: no longer logged in, team off (owner alone again).
    await store.team.update(store.staff.firstWhere((s) => s.name == 'Ravi'), active: false);
    await settle();
    expect(store.currentStaff, isNull);
    expect(store.teamOn, isFalse);
  });
}
