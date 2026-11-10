import 'num.dart';

/// docs/03-costing-rules.md R7, R8 — pricing, overheads, break-even.

Rational priceForMarkup(Rational cost, Rational markupPct) =>
    cost * (one + pct(markupPct));

Rational priceForMargin(Rational cost, Rational marginPct) {
  if (marginPct >= hundred) throw ArgumentError('margin must be below 100%');
  return cost / (one - pct(marginPct));
}

/// Margin % = (price − cost) / price × 100.
Rational marginPctOf(Rational price, Rational cost) {
  if (price == zero) throw ArgumentError('price is zero');
  return (price - cost) / price * hundred;
}

/// Markup % = (price − cost) / cost × 100.
Rational markupPctOf(Rational price, Rational cost) {
  if (cost == zero) throw ArgumentError('cost is zero');
  return (price - cost) / cost * hundred;
}

/// Price needed on a channel that keeps [commissionPct] and a fixed [fee]
/// so that [targetNet] reaches the business.
Rational channelPrice(Rational targetNet,
    {required Rational commissionPct, Rational? fee}) {
  if (commissionPct >= hundred) throw ArgumentError('commission must be < 100%');
  return (targetNet + (fee ?? zero)) / (one - pct(commissionPct));
}

/// What actually reaches the business from a channel sale.
Rational channelNet(Rational price,
        {required Rational commissionPct, Rational? fee}) =>
    price * (one - pct(commissionPct)) - (fee ?? zero);

enum RoundingMode { up, nearest }

class PriceRounding {
  final Rational step;
  final RoundingMode mode;
  PriceRounding(this.step, {this.mode = RoundingMode.up});

  Rational apply(Rational price) => mode == RoundingMode.up
      ? ceilToStep(price, step)
      : roundToStep(price, step);
}

class OverheadPool {
  final String name;
  final Rational monthlyAmount;
  OverheadPool(this.name, this.monthlyAmount);
}

/// Overhead per basis unit (e.g. per kg produced) — docs R7.
Rational overheadRate(List<OverheadPool> pools, Rational plannedMonthlyBasis) {
  if (plannedMonthlyBasis <= zero) {
    throw ArgumentError('planned monthly basis must be positive');
  }
  return sumOf(pools.map((p) => p.monthlyAmount)) / plannedMonthlyBasis;
}

/// Units needed per period to cover [fixedCosts]; null if contribution ≤ 0
/// (break-even impossible at this price).
BigInt? breakEvenUnits(
    Rational fixedCosts, Rational price, Rational variableCost) {
  final contribution = price - variableCost;
  if (contribution <= zero) return null;
  return (fixedCosts / contribution).ceil();
}

/// Return on investment % for a period.
Rational roiPct(Rational netProfit, Rational investment) {
  if (investment <= zero) throw ArgumentError('investment must be positive');
  return netProfit / investment * hundred;
}

/// Months to recover [investment] at [monthlyNetProfit]; null if never.
Rational? paybackMonths(Rational investment, Rational monthlyNetProfit) =>
    monthlyNetProfit <= zero ? null : investment / monthlyNetProfit;

/// Percentage change from [old] to [now]; null when [old] is zero.
Rational? changePct(Rational old, Rational now) => old == zero ? null : (now - old) / old * hundred;

/// Profit at a selling price (before GST) against the full cost of one unit
/// (product cost + overhead share). Margin is on price; null at price 0.
class UnitProfit {
  final Rational price;
  final Rational cost;
  const UnitProfit(this.price, this.cost);

  Rational get profit => price - cost;
  Rational? get marginPct => price == zero ? null : marginPctOf(price, cost);

  /// The same in another unit: [factor] = stock units per that unit
  /// (e.g. 0.05 kg per piece).
  UnitProfit per(Rational factor) => UnitProfit(price * factor, cost * factor);

  /// For a whole batch of [stockQty] stock units.
  UnitProfit times(Rational stockQty) => UnitProfit(price * stockQty, cost * stockQty);
}
