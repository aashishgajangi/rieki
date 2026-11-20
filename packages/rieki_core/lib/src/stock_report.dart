import 'ledger.dart';
import 'num.dart';

/// docs/03-costing-rules.md R23 — stock summary: where stock came from and
/// where it went in a period, per item, in quantity and value. Built only
/// from the append-only ledger, so opening + in − out = closing exactly.

/// What a movement did to stock, as an owner reads it.
enum StockFlow {
  /// Bought on a purchase bill.
  bought,

  /// Made in production.
  made,

  /// Came back from a customer (sales return / credit note).
  returnedIn,

  /// Stock already on the shelf, entered when starting with Rieki.
  startingStock,

  /// Sold on a bill.
  sold,

  /// Used in production.
  used,

  /// Sent back to a supplier (debit note).
  returnedOut,

  /// Written off: spoiled, expired, damaged.
  wasted,

  /// Stock count found more (+) or less (−) than the books.
  countDifference,

  /// The stock unit changed (docs R26): same value, quantity in the new unit.
  unitChange,
}

/// Movement type → flow. A reversal counts against the flow it undoes,
/// so a cancelled bill nets out of "Bought" instead of showing twice.
StockFlow flowOf(MovementType t) => switch (t) {
      MovementType.purchase => StockFlow.bought,
      MovementType.productionIn => StockFlow.made,
      MovementType.returnIn => StockFlow.returnedIn,
      MovementType.opening => StockFlow.startingStock,
      MovementType.sale => StockFlow.sold,
      MovementType.consumption => StockFlow.used,
      MovementType.returnOut => StockFlow.returnedOut,
      MovementType.wastage => StockFlow.wasted,
      MovementType.adjustmentIn || MovementType.adjustmentOut => StockFlow.countDifference,
      MovementType.unitChangeOut || MovementType.unitChangeIn => StockFlow.unitChange,
      MovementType.reversal => throw ArgumentError('a reversal takes the flow of what it reverses'),
    };

/// A quantity and its value (both signed: + in, − out).
class QtyValue {
  final Rational qty;
  final Rational value;
  const QtyValue(this.qty, this.value);
  QtyValue operator +(QtyValue o) => QtyValue(qty + o.qty, value + o.value);
  bool get isZero => qty == zero && value == zero;
}

final _none = QtyValue(zero, zero);

/// One item's stock story for the period.
class StockSummaryRow {
  final String itemId;
  QtyValue opening = _none;
  final Map<StockFlow, QtyValue> flows = {};

  /// Last movement on or before the period end (for slow / dead stock).
  DateTime? lastMovement;
  StockSummaryRow(this.itemId);

  QtyValue flow(StockFlow f) => flows[f] ?? _none;

  QtyValue get closing => flows.values.fold(opening, (a, b) => a + b);

  /// Value lost to write-offs and count shortages (positive = loss).
  /// Count excesses do not cancel out wastage.
  Rational get lossValue {
    final c = flow(StockFlow.countDifference).value;
    return -flow(StockFlow.wasted).value - (c < zero ? c : zero);
  }

  bool get quiet => opening.isZero && flows.values.every((f) => f.isZero);
}

class StockSummary {
  final DateTime from;
  final DateTime to;
  final List<StockSummaryRow> rows;
  StockSummary(this.from, this.to, this.rows);

  QtyValue _sum(QtyValue Function(StockSummaryRow) f) => rows.map(f).fold(_none, (a, b) => a + b);
  Rational get openingValue => _sum((r) => r.opening).value;
  Rational get closingValue => _sum((r) => r.closing).value;
  Rational flowValue(StockFlow f) => _sum((r) => r.flow(f)).value;
  Rational get lossValue => sumOf(rows.map((r) => r.lossValue));

  StockSummaryRow? row(String itemId) {
    for (final r in rows) {
      if (r.itemId == itemId) return r;
    }
    return null;
  }
}

/// The flow a movement belongs to (a reversal: the flow it undoes).
StockFlow movementFlow(StockMovement m, Map<int, StockMovement> bySeq) {
  if (m.type != MovementType.reversal) return flowOf(m.type);
  final orig = bySeq[m.reverses];
  return orig == null ? StockFlow.countDifference : movementFlow(orig, bySeq);
}

/// Stock summary for [from] ≤ at < [to]. [all] is the whole ledger (the
/// opening balance needs everything before [from]). Items with no stock
/// and no movement in the period are left out.
StockSummary stockSummary(Iterable<StockMovement> all, {required DateTime from, required DateTime to}) {
  final list = all.toList()..sort((a, b) => a.seq.compareTo(b.seq));
  final bySeq = {for (final m in list) m.seq: m};
  final rows = <String, StockSummaryRow>{};
  for (final m in list) {
    if (!m.at.isBefore(to)) continue;
    final r = rows.putIfAbsent(m.itemId, () => StockSummaryRow(m.itemId));
    if (r.lastMovement == null || m.at.isAfter(r.lastMovement!)) r.lastMovement = m.at;
    final qv = QtyValue(m.qty, m.value);
    if (m.at.isBefore(from)) {
      r.opening = r.opening + qv;
    } else {
      final f = movementFlow(m, bySeq);
      r.flows[f] = r.flow(f) + qv;
    }
  }
  return StockSummary(from, to, rows.values.where((r) => !r.quiet).toList());
}

/// Items with stock on hand at the period end that have not moved for
/// [days] days or more — money stuck on the shelf. Most value first.
List<StockSummaryRow> slowStock(StockSummary s, {int days = 30}) {
  final cutoff = s.to.subtract(Duration(days: days));
  return s.rows.where((r) => r.closing.qty > zero && r.lastMovement != null && !r.lastMovement!.isAfter(cutoff)).toList()
    ..sort((a, b) => b.closing.value.compareTo(a.closing.value));
}

/// One raw material: what the recipes said vs what production really used.
class UsageVariance {
  final String itemId;
  Rational planned = zero;
  Rational actual = zero;
  Rational actualCost = zero;
  int runs = 0;
  UsageVariance(this.itemId);

  /// More used than the recipe (+) or less (−), in the stock unit.
  Rational get extra => actual - planned;

  /// [extra] at the cost actually paid for this material.
  Rational get extraValue => actual == zero ? zero : extra * actualCost / actual;

  Rational? get extraPct => planned == zero ? null : extra / planned * hundred;
}

/// Adds up production lines (itemId, planned qty, actual qty, actual cost)
/// per material. Biggest overuse (₹) first.
List<UsageVariance> usageVariance(Iterable<(String, Rational, Rational, Rational)> lines) {
  final m = <String, UsageVariance>{};
  for (final (id, planned, actual, cost) in lines) {
    final v = m.putIfAbsent(id, () => UsageVariance(id));
    v.planned += planned;
    v.actual += actual;
    v.actualCost += cost;
    v.runs++;
  }
  return m.values.toList()..sort((a, b) => b.extraValue.compareTo(a.extraValue));
}
