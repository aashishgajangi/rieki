import 'num.dart';
import 'pricing.dart' show changePct;

/// One purchase of an item (one bill line). Cost is compared as landed
/// cost per stock unit — what the item really cost after discounts,
/// freight share and GST that cannot be claimed (docs R20).
class PricePoint {
  final DateTime date;

  /// Supplier this was bought from; null when the bill has no supplier.
  final String? supplier;
  final String billRef;
  final Rational stockQty;
  final Rational landedValue;

  /// Order of entry, to keep same-day purchases in the order they were made.
  final int seq;
  const PricePoint({
    required this.date,
    required this.supplier,
    required this.billRef,
    required this.stockQty,
    required this.landedValue,
    this.seq = 0,
  });

  Rational get unitCost => landedValue / stockQty;
}

/// A purchase in the history with its change from the purchase before it
/// (from any supplier). Null for the first purchase.
class PriceEntry {
  final PricePoint point;
  final Rational? changePct;
  const PriceEntry(this.point, this.changePct);
}

class SupplierPriceSummary {
  final String? supplier;
  final Rational lastCost;
  final DateTime lastDate;
  final Rational lowest;
  final Rational highest;

  /// Quantity-weighted: total landed value ÷ total stock quantity.
  final Rational average;
  final Rational totalQty;
  final int times;
  const SupplierPriceSummary({
    required this.supplier,
    required this.lastCost,
    required this.lastDate,
    required this.lowest,
    required this.highest,
    required this.average,
    required this.totalQty,
    required this.times,
  });
}

class PriceHistory {
  /// Newest first.
  final List<PriceEntry> entries;

  /// Cheapest last price first; ties → most recent first.
  final List<SupplierPriceSummary> suppliers;
  const PriceHistory._(this.entries, this.suppliers);

  factory PriceHistory.of(Iterable<PricePoint> points) {
    final pts = points.where((p) => p.stockQty > zero).toList()
      ..sort((a, b) {
        final c = a.date.compareTo(b.date);
        return c != 0 ? c : a.seq.compareTo(b.seq);
      });
    final entries = <PriceEntry>[
      for (var i = 0; i < pts.length; i++)
        PriceEntry(pts[i], i == 0 ? null : changePct(pts[i - 1].unitCost, pts[i].unitCost)),
    ];
    final groups = <String?, List<PricePoint>>{};
    for (final p in pts) {
      groups.putIfAbsent(p.supplier, () => []).add(p);
    }
    final sums = <SupplierPriceSummary>[
      for (final e in groups.entries)
        () {
          final list = e.value; // oldest → newest
          var lo = list.first.unitCost, hi = lo, qty = zero, value = zero;
          for (final p in list) {
            final c = p.unitCost;
            if (c < lo) lo = c;
            if (c > hi) hi = c;
            qty += p.stockQty;
            value += p.landedValue;
          }
          return SupplierPriceSummary(
            supplier: e.key,
            lastCost: list.last.unitCost,
            lastDate: list.last.date,
            lowest: lo,
            highest: hi,
            average: value / qty,
            totalQty: qty,
            times: list.length,
          );
        }(),
    ]..sort((a, b) {
        final c = a.lastCost.compareTo(b.lastCost);
        return c != 0 ? c : b.lastDate.compareTo(a.lastDate);
      });
    return PriceHistory._(entries.reversed.toList(), sums);
  }

  bool get isEmpty => entries.isEmpty;
  PricePoint? get latest => entries.isEmpty ? null : entries.first.point;

  /// Change from the oldest to the newest purchase in the history.
  Rational? get overallChangePct =>
      entries.length < 2 ? null : changePct(entries.last.point.unitCost, entries.first.point.unitCost);

  /// Another supplier whose last price is below the latest purchase, and
  /// how much cheaper (as a positive %). Null when the latest purchase was
  /// already the cheapest, or there is only one supplier.
  ({SupplierPriceSummary summary, Rational savingPct})? get cheaperElsewhere {
    final l = latest;
    if (l == null || suppliers.length < 2) return null;
    final best = suppliers.first;
    if (best.supplier == l.supplier || best.lastCost >= l.unitCost) return null;
    return (summary: best, savingPct: -changePct(l.unitCost, best.lastCost)!);
  }
}
