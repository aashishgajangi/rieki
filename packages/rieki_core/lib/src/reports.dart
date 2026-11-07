import 'num.dart';

/// docs/03-costing-rules.md R12 — profit & loss, break-even, ROI.

/// Profit and loss for a period. All inputs exclude cancelled documents.
class ProfitAndLoss {
  /// Sales before GST (GST collected is not income).
  final Rational sales;

  /// Cost of goods sold, from the batches actually sold (docs R3).
  final Rational costOfGoods;

  /// Stock written off + count shortages (count excesses are not profit).
  final Rational stockLosses;

  /// Operating expenses by category (rent, salaries, power…).
  final Map<String, Rational> expenses;

  /// Commission paid to sales channels / third parties (marketplaces,
  /// agents…), computed per bill.
  final Rational commissions;

  ProfitAndLoss({
    required this.sales,
    required this.costOfGoods,
    required this.stockLosses,
    required this.expenses,
    Rational? commissions,
  }) : commissions = commissions ?? zero;

  Rational get grossProfit => sales - costOfGoods;
  Rational get totalExpenses => sumOf(expenses.values);
  Rational get netProfit => grossProfit - commissions - stockLosses - totalExpenses;

  Rational? get grossMarginPct => sales == zero ? null : grossProfit / sales * hundred;
  Rational? get netMarginPct => sales == zero ? null : netProfit / sales * hundred;
}

/// Sales needed per period to cover [fixedCosts], given the gross margin
/// ratio (gross profit ÷ sales). Null when the margin is zero or negative.
Rational? breakEvenSales(Rational fixedCosts, Rational grossProfit, Rational sales) {
  if (sales <= zero || grossProfit <= zero) return null;
  return fixedCosts / (grossProfit / sales);
}

/// Scales a period's value to one month (30.4375-day average month).
Rational perMonth(Rational value, int days) {
  if (days <= 0) throw ArgumentError('days must be positive');
  return value * d('30.4375') / di(days);
}

/// One row of a breakdown (by product, channel, customer…).
class BreakdownRow {
  final String key;
  Rational qty = zero;
  Rational sales = zero;
  Rational cost = zero;
  int count = 0;
  BreakdownRow(this.key);
  Rational get profit => sales - cost;
  Rational? get marginPct => sales == zero ? null : profit / sales * hundred;
}

/// Groups (key, qty, sales, cost) records; sorted by profit, highest first.
List<BreakdownRow> breakdown(Iterable<(String, Rational, Rational, Rational)> records) {
  final m = <String, BreakdownRow>{};
  for (final (k, q, s, c) in records) {
    final r = m.putIfAbsent(k, () => BreakdownRow(k));
    r.qty += q;
    r.sales += s;
    r.cost += c;
    if (s > zero) r.count++; // returns (negative sales) are not counted as bills
  }
  return m.values.toList()..sort((a, b) => b.profit.compareTo(a.profit));
}

/// Number of calendar months that [start, end) touches (at least 1).
/// Monthly bills like rent are averaged over these, not scaled by days.
int monthsSpanned(DateTime start, DateTime end) {
  final last = end.subtract(const Duration(milliseconds: 1));
  final m = (last.year - start.year) * 12 + last.month - start.month + 1;
  return m < 1 ? 1 : m;
}

/// Monthly projection: sales and gross profit at the current daily pace,
/// expenses averaged per calendar month (docs R12).
class MonthlyView {
  final Rational sales;
  final Rational grossProfit;
  final Rational losses;
  final Rational expenses;
  MonthlyView({required this.sales, required this.grossProfit, required this.losses, required this.expenses});

  factory MonthlyView.of(ProfitAndLoss p, {required int days, required int months}) => MonthlyView(
    sales: perMonth(p.sales, days),
    // Commission is a per-sale cost, so it reduces the profit that pays the bills.
    grossProfit: perMonth(p.grossProfit - p.commissions, days),
    losses: perMonth(p.stockLosses, days),
    expenses: p.totalExpenses / di(months),
  );

  Rational get netProfit => grossProfit - losses - expenses;
  Rational? get breakEven => breakEvenSales(expenses, grossProfit, sales);
}
