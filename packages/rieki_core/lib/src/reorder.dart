import 'ledger.dart';
import 'num.dart';

/// docs/03-costing-rules.md R10 — reorder guidance.

const int minHistoryDays = 14;

class ReorderAdvice {
  final Rational avgDailyUsage;
  final Rational reorderPoint;
  final Rational suggestedQty;
  ReorderAdvice(this.avgDailyUsage, this.reorderPoint, this.suggestedQty);
  bool get shouldReorder => suggestedQty > zero;
}

ReorderAdvice reorderAdvice({
  required Rational avgDailyUsage,
  required Rational onHand,
  required int leadDays,
  required int safetyDays,
  required int coverDays,
}) {
  final rop = avgDailyUsage * di(leadDays + safetyDays);
  final suggest = onHand <= rop
      ? maxR(zero, avgDailyUsage * di(leadDays + safetyDays + coverDays) - onHand)
      : zero;
  return ReorderAdvice(avgDailyUsage, rop, suggest);
}

/// Average daily outbound usage (consumption + sale + wastage, net of
/// reversals of those) over the [days] before [asOf]. Null when the item's
/// history is shorter than [minHistoryDays].
Rational? averageDailyUsage(Inventory inv, String itemId,
    {required DateTime asOf, int days = 30}) {
  final moves = inv.movements.where((m) => m.itemId == itemId).toList();
  if (moves.isEmpty) return null;
  final first = moves.map((m) => m.at).reduce((a, b) => a.isBefore(b) ? a : b);
  if (asOf.difference(first).inDays < minHistoryDays) return null;
  final from = asOf.subtract(Duration(days: days));
  const usage = {MovementType.consumption, MovementType.sale, MovementType.wastage};
  final usageSeqs = moves.where((m) => usage.contains(m.type)).map((m) => m.seq).toSet();
  var total = zero;
  for (final m in moves) {
    if (m.at.isBefore(from) || m.at.isAfter(asOf)) continue;
    if (usage.contains(m.type)) total -= m.qty;
    if (m.type == MovementType.reversal && usageSeqs.contains(m.reverses)) {
      total -= m.qty;
    }
  }
  final window = minR(di(days), di(asOf.difference(first).inDays));
  return total / window;
}
