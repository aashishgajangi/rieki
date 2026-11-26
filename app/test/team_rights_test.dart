import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/team/team_screens.dart';
import 'package:rieki_core/rieki_core.dart';

// docs/09 step 4: rights inside screens — profit hidden from a cashier,
// "Ask the owner" with the owner's PIN, approvals noted.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('a cashier asks; the owner types the PIN; it is allowed once and noted', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(BusinessesCompanion.insert(name: 'S', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'));
    db.into(db.proLicence).insert(ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3));
    final store = RiekiStore(db);
    Future<void> flush([int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await flush();
    store.team.add(name: 'Aashish', role: Role.owner, pin: '7305').then((_) => store.team.add(name: 'Ravi', role: Role.cashier, pin: '4821'));
    await flush(12);
    final ravi = store.staff.firstWhere((s) => s.name == 'Ravi');
    store.logIn(ravi);

    // Profit: hidden for a cashier, shown for the owner or when ticked.
    expect(store.showsProfit, isFalse);
    store.logIn(store.owner!);
    expect(store.showsProfit, isTrue);
    store.logIn(ravi);

    bool? result;
    await tester.pumpWidget(AppScope(
      store: store,
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) => Column(
              children: [
                TextButton(
                  onPressed: () async => result = await allowOrAsk(c, store, Right.bigDiscount, what: 'give ₹100 discount on this bill'),
                  child: const Text('discount'),
                ),
                TextButton(
                  onPressed: () async => result = await allowOrAsk(c, store, Right.settings, what: 'open settings'),
                  child: const Text('settings'),
                ),
              ],
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('discount'));
    await tester.pumpAndSettle();
    expect(find.text('Aashish: allow?'), findsOneWidget);
    expect(find.text('Ravi wants to give ₹100 discount on this bill.'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('pin')), '1111');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong PIN'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('pin')), '7305');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await flush(4);
    expect(result, isTrue);
    final a = store.approvals.single;
    expect(a.rightName, 'bigDiscount');
    expect(a.forStaff, ravi.uid);
    expect(a.byStaff, store.owner!.uid);
    expect(a.detail, 'give ₹100 discount on this bill');

    // Something a cashier may not do at all is refused, not asked.
    await tester.tap(find.text('settings'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    expect(find.text('Ravi may not open settings.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });

  testWidgets('Activity: what each person did today; "Made by Ravi" on the bill', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    db.saveBusiness(BusinessesCompanion.insert(name: 'S', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'shop'));
    db.into(db.proLicence).insert(ProLicenceCompanion.insert(id: const Value(1), source: 'licence', proUntil: DateTime(2099), devices: 3));
    db.saveItem(
      ItemsCompanion.insert(name: 'Pen', kind: ItemKind.purchased, stockUnit: 'pcs', tracking: Tracking.none, gstRate: zero,
          trackStock: const Value(false), salePrice: Value(di(10))),
      const [],
    );
    final store = RiekiStore(db);
    Future<void> flush([int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await flush();
    store.team.add(name: 'Aashish', role: Role.owner, pin: '7305').then((_) => store.team.add(name: 'Ravi', role: Role.cashier, pin: '4821'));
    await flush(12);
    final ravi = store.staff.firstWhere((s) => s.name == 'Ravi');
    store.logIn(ravi);
    final pen = store.items.single.id;
    SaleDraft bill(int qty, {Rational? discount}) {
      final d = SaleDraft()
        ..lines.add(SaleLineDraft()
          ..itemId = pen
          ..qty = di(qty)
          ..unit = 'pcs'
          ..price = di(10)
          ..gstRate = zero);
      if (discount != null) d.discount = discount;
      d.paid[PayMode.cash] = store.salesSvc.preview(d).total;
      return d;
    }

    store.salesSvc.post(bill(10, discount: di(20)));
    await flush();
    store.salesSvc.post(bill(3));
    await flush();
    store.team.approve(Right.bigDiscount, store.owner!, detail: 'give ₹20.00 discount on this bill');
    await flush();
    expect(store.madeText(store.sales.first.madeBy, store.sales.first.madeOn), 'Made by Ravi');

    await tester.pumpWidget(AppScope(store: store, child: const MaterialApp(home: ActivityScreen())));
    await flush(2);
    expect(find.text('Ravi'), findsOneWidget);
    expect(find.text('2 bills · ₹110.00'), findsOneWidget); // 100 − 20 + 30
    expect(find.text('Discounts given ₹20.00'), findsOneWidget);
    expect(find.text('Allowed with a PIN'), findsOneWidget);
    expect(find.text('Ravi: give ₹20.00 discount on this bill'), findsOneWidget);
    expect(find.textContaining('Allowed by Aashish'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    store.dispose();
    await tester.pump(Duration.zero);
  });
}
