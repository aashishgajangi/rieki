// GOLDEN — monthly P&L example (docs R12). Hand-calculated; please verify.
import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  // November: sold 2,000 ladoos at ₹15 (ex-GST) costing ₹10.094125 each,
  // wrote off 20 expired ladoos (₹201.88), rent 8,000, helper salary 12,000,
  // electricity 1,500. Capital invested ₹2,50,000.
  final pnl = ProfitAndLoss(
    sales: di(30000),
    costOfGoods: di(2000) * d('10.094125'), // 20,188.25
    stockLosses: d('201.88'),
    expenses: {'Rent': di(8000), 'Salaries': di(12000), 'Electricity': di(1500)},
  );

  test('R12-1 gross and net profit', () {
    expect(fixed(pnl.grossProfit, 2), '9811.75');
    expect(fixed(pnl.grossMarginPct!, 2), '32.71');
    expect(fixed(pnl.totalExpenses, 2), '21500.00');
    expect(fixed(pnl.netProfit, 2), '-11890.13'); // a loss this month
  });

  test('R12-2 break-even sales per month', () {
    // fixed 21,500 ÷ (9,811.75 / 30,000) = 645,000,000 ÷ 9,811.75 = 65,737.51
    expect(fixed(breakEvenSales(pnl.totalExpenses, pnl.grossProfit, pnl.sales)!, 2), '65737.51');
    // = 4,383 ladoos a month at ₹15
    expect((breakEvenSales(pnl.totalExpenses, pnl.grossProfit, pnl.sales)! / di(15)).ceil(), BigInt.from(4383));
  });

  test('R12-3 ROI and payback', () {
    final good = ProfitAndLoss(sales: di(100000), costOfGoods: di(67290), stockLosses: zero, expenses: {'Rent': di(8000)});
    expect(fixed(good.netProfit, 2), '24710.00');
    expect(fixed(roiPct(good.netProfit, di(250000)), 2), '9.88'); // per month
    expect(fixed(paybackMonths(di(250000), good.netProfit)!, 1), '10.1');
    expect(paybackMonths(di(250000), pnl.netProfit), isNull); // never, while losing
  });

  test('per-month scaling and breakdown', () {
    expect(fixed(perMonth(di(7000), 7), 2), '30437.50');
    final rows = breakdown([
      ('Ladoo', di(10), di(150), di(101)),
      ('Bread', di(5), di(150), di(113)),
      ('Ladoo', di(4), di(60), d('40.4')),
    ]);
    expect(rows.first.key, 'Ladoo');
    expect(fixed(rows.first.profit, 2), '68.60');
    expect(rows.first.count, 2);
    expect(fixed(rows.last.marginPct!, 2), '24.67');
  });

  test('R12-4 rent is a monthly bill: 7 days into the month it is NOT multiplied up', () {
    expect(monthsSpanned(DateTime(2026, 11, 1), DateTime(2026, 11, 8)), 1);
    expect(monthsSpanned(DateTime(2026, 4, 1), DateTime(2026, 11, 8)), 8);
    expect(monthsSpanned(DateTime(2026, 10, 1), DateTime(2026, 11, 1)), 1);
    final week = ProfitAndLoss(sales: di(900), costOfGoods: d('678.26'), stockLosses: zero, expenses: {'Rent': di(6000), 'Electricity': di(1200)});
    final m = MonthlyView.of(week, days: 7, months: 1);
    expect(fixed(m.expenses, 2), '7200.00'); // not 31,307.14
    expect(fixed(m.sales, 2), '3913.39'); // 900 × 30.4375 / 7
    // break-even 7,200 ÷ (221.74 / 900) = 6,480,000 ÷ 221.74 = 29,223.41
    expect(fixed(m.breakEven!, 2), '29223.41');
  });

  test('R12-5 channel commission reduces net profit', () {
    final p = ProfitAndLoss(
      sales: di(1200),
      costOfGoods: d('807.53'),
      stockLosses: zero,
      expenses: const {},
      commissions: di(232),
    );
    expect(fixed(p.grossProfit, 2), '392.47');
    expect(fixed(p.netProfit, 2), '160.47');
  });
}
