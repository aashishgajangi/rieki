import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  final today = DateTime(2026, 11, 18, 15);

  test('usual quantity = median of at least 3 past lines', () {
    expect(usualQty([di(1), di(2)]), isNull);
    expect(usualQty([di(5), di(1), di(2)]), di(2));
    expect(usualQty([di(1), di(2), di(3), di(4)]), d('2.5'));
  });

  test('sale line: below cost, 10× usual, expired batch', () {
    expect(saleLineWarnings(unitPrice: di(15), unitCost: di(10), qty: di(2), date: today), isEmpty);
    expect(saleLineWarnings(unitPrice: di(8), unitCost: di(10), qty: di(2), date: today, unit: 'pcs'), ['Below cost (cost 10.00/pcs)']);
    expect(
      saleLineWarnings(unitPrice: di(15), qty: di(20), pastQtys: [di(2), di(2), di(1)], date: today),
      ['10× the usual quantity (usually 2)'],
    );
    expect(saleLineWarnings(unitPrice: di(15), qty: di(19), pastQtys: [di(2), di(2), di(2)], date: today), isEmpty);
    expect(
      saleLineWarnings(unitPrice: di(15), qty: one, expiries: [DateTime(2026, 11, 20), DateTime(2026, 11, 17)], date: today),
      ['From an expired batch (17/11/2026)'],
    );
    // Expiring today is still fine.
    expect(saleLineWarnings(unitPrice: di(15), qty: one, expiries: [DateTime(2026, 11, 18)], date: today), isEmpty);
  });

  test('purchase rate far from last time (kg vs g slip)', () {
    expect(purchaseRateWarning(unitCost: di(95), lastUnitCost: di(90)), isNull);
    expect(purchaseRateWarning(unitCost: di(95)), isNull);
    expect(
      purchaseRateWarning(unitCost: di(95000), lastUnitCost: di(90), unit: 'kg'),
      '95000.00/kg now, 90.00/kg last time — check the unit or quantity',
    );
    expect(purchaseRateWarning(unitCost: d('0.09'), lastUnitCost: di(90)), isNotNull);
  });

  test('future date', () {
    expect(isFutureDate(DateTime(2026, 11, 18, 23), today), isFalse);
    expect(isFutureDate(DateTime(2026, 11, 19), today), isTrue);
  });

  test('discount above half the bill', () {
    expect(discountWarning(di(1000), di(500)), isNull);
    expect(discountWarning(di(1000), di(600)), 'Discount is 60% of the bill');
    expect(discountWarning(zero, di(10)), isNull);
  });

  test('purchase date: future or another financial year', () {
    expect(purchaseDateWarning(DateTime(2026, 11, 10), today), isNull);
    expect(purchaseDateWarning(DateTime(2026, 11, 20), today), contains('after today'));
    expect(purchaseDateWarning(DateTime(2026, 3, 31), today), 'The bill date is in financial year 25-26, not this year (26-27).');
    expect(purchaseDateWarning(DateTime(2026, 4, 1), today), isNull);
  });
}
