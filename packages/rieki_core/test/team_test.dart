import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

// docs/09-team.md: roles, rights, approvals, discount limit, PINs.
void main() {
  test('the roles start with the rights in the table', () {
    expect(roleRights(Role.owner), Right.values.toSet());
    expect(roleRights(Role.manager).contains(Right.settings), isFalse);
    expect(roleRights(Role.manager).contains(Right.seeProfit), isTrue);
    expect(roleRights(Role.cashier), {Right.bill});
    expect(roleRights(Role.store), {Right.purchases, Right.stock});
    expect(roleRights(Role.delivery), {Right.bill});
  });

  test('a cashier asks the owner for big discounts and bill changes; never sees profit', () {
    final c = roleRights(Role.cashier);
    expect(access(Role.cashier, c, Right.bill), Access.yes);
    expect(access(Role.cashier, c, Right.bigDiscount), Access.ask);
    expect(access(Role.cashier, c, Right.changeBills), Access.ask);
    expect(access(Role.cashier, c, Right.seeProfit), Access.no);
    expect(access(Role.cashier, c, Right.settings), Access.no);
    // Store staff do not bill, so there is nothing to ask for.
    expect(access(Role.store, roleRights(Role.store), Right.changeBills), Access.no);
    // The owner ticks "see profit" for one cashier.
    expect(access(Role.cashier, {...c, Right.seeProfit}, Right.seeProfit), Access.yes);
    // The owner always may, whatever is stored.
    expect(access(Role.owner, const {}, Right.settings), Access.yes);
    expect(canApprove(Role.manager), isTrue);
    expect(canApprove(Role.cashier), isFalse);
  });

  test('discount limit is the business\'s own (configurable)', () {
    expect(discountAboveLimit(gross: di(1000), discount: di(50), limitPct: di(5)), isFalse); // exactly 5%
    expect(discountAboveLimit(gross: di(1000), discount: d('50.01'), limitPct: di(5)), isTrue);
    expect(discountAboveLimit(gross: di(1000), discount: di(80), limitPct: di(10)), isFalse);
    expect(discountAboveLimit(gross: di(1000), discount: di(1), limitPct: zero), isTrue); // any discount
    expect(discountAboveLimit(gross: di(1000), discount: zero, limitPct: zero), isFalse);
  });

  test('rights stored as text; unknown names ignored', () {
    final r = {Right.bill, Right.stock};
    expect(rightsToText(r), 'bill,stock');
    expect(rightsFromText(rightsToText(r)), r);
    expect(rightsFromText('bill, teleport'), {Right.bill});
  });

  test('PINs: 4–6 digits, not one digit repeated, not a simple run', () {
    for (final ok in ['4821', '730519', '1290']) {
      expect(pinProblem(ok), isNull, reason: ok);
    }
    for (final bad in ['123', '1234567', '12a4', '0000', '1111', '1234', '4321', '23456']) {
      expect(pinProblem(bad), isNotNull, reason: bad);
    }
  });

  test('five wrong PINs → wait a minute', () {
    final g = PinGuard();
    final t0 = DateTime(2026, 11, 26, 10);
    for (var i = 0; i < 4; i++) {
      g.wrong(t0);
    }
    expect(g.waitLeft(t0), Duration.zero);
    g.wrong(t0);
    expect(g.waitLeft(t0.add(const Duration(seconds: 10))), const Duration(seconds: 50));
    expect(g.waitLeft(t0.add(const Duration(minutes: 1))), Duration.zero);
    g.wrong(t0.add(const Duration(minutes: 2)));
    g.right();
    expect(g.waitLeft(t0.add(const Duration(minutes: 2))), Duration.zero);
  });

  test('activity by person: bills, discounts, cancels, returns, purchases, money received', () {
    const ravi = 'r', mohan = 'm';
    final a = activityByPerson([
      ActivityEntry(ravi, ActivityKind.bill, di(240), discount: di(10)),
      ActivityEntry(ravi, ActivityKind.bill, di(60)),
      ActivityEntry(ravi, ActivityKind.bill, di(99), discount: di(5), cancelled: true),
      ActivityEntry(ravi, ActivityKind.returnNote, di(30)),
      ActivityEntry(ravi, ActivityKind.payment, di(500)),
      ActivityEntry(mohan, ActivityKind.purchase, di(4500)),
      ActivityEntry(mohan, ActivityKind.purchase, di(100), cancelled: true),
      ActivityEntry(null, ActivityKind.bill, di(15)),
    ]);
    final r = a[ravi]!;
    expect([r.bills, r.cancelledBills, r.returns, r.payments], [2, 1, 1, 1]);
    expect([r.billTotal, r.discount, r.returnTotal, r.paymentTotal], [di(300), di(10), di(30), di(500)]);
    expect([a[mohan]!.purchases, a[mohan]!.purchaseTotal], [1, di(4500)]);
    expect(a[null]!.billTotal, di(15));
    expect(a[mohan]!.bills, 0);
  });
}
