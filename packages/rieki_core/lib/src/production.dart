import 'formula.dart';
import 'num.dart';

/// docs/03-costing-rules.md R6 — production run actuals and variance.

class RunLine {
  final String itemId;

  /// Planned issued quantity (incl. wastage) in stock units.
  final Rational plannedQty;

  /// Actually used, in stock units.
  final Rational actualQty;

  /// Planning cost per stock unit at the time of the run (docs R4).
  final Rational plannedUnitCost;

  /// Cost of the lots actually consumed (docs R3).
  final Rational actualCost;

  RunLine({
    required this.itemId,
    required this.plannedQty,
    required this.actualQty,
    required this.plannedUnitCost,
    required this.actualCost,
  });

  Rational get standardCost => plannedQty * plannedUnitCost;

  /// Extra/less quantity used, valued at planning cost.
  Rational get qtyVariance => (actualQty - plannedQty) * plannedUnitCost;

  /// Paid more/less per unit than the planning cost.
  Rational get priceVariance => actualCost - actualQty * plannedUnitCost;

  Rational get totalVariance => actualCost - standardCost;
}

class RunSummary {
  final List<RunLine> lines;
  final Rational plannedDirectCost;
  final Rational actualDirectCost;
  final Rational plannedOutputQty;
  final Rational actualOutputQty;

  RunSummary({
    required this.lines,
    required this.plannedDirectCost,
    required this.actualDirectCost,
    required this.plannedOutputQty,
    required this.actualOutputQty,
  }) {
    if (actualOutputQty <= zero) throw ArgumentError('Actual output must be above zero');
  }

  Rational get materialCost => sumOf(lines.map((l) => l.actualCost));
  Rational get totalCost => materialCost + actualDirectCost;

  /// Actual cost per output stock unit — this becomes the batch's cost.
  Rational get unitCost => totalCost / actualOutputQty;

  Rational get standardTotal => sumOf(lines.map((l) => l.standardCost)) + plannedDirectCost;
  Rational get standardUnitCost => standardTotal / plannedOutputQty;

  /// actual ÷ planned output × 100.
  Rational get outputPct => actualOutputQty / plannedOutputQty * hundred;

  /// Positive = this batch cost more per unit than the recipe says.
  Rational get unitCostVariance => unitCost - standardUnitCost;
}

/// Combines the planned formula cost with what really happened.
/// [actualQty] and [actualCost] are per formula line (same order).
RunSummary summarizeRun({
  required FormulaCost planned,
  required List<Rational> actualQty,
  required List<Rational> actualCost,
  required Rational actualOutputQty,
}) {
  if (actualQty.length != planned.lines.length || actualCost.length != planned.lines.length) {
    throw ArgumentError('one actual value per recipe line is required');
  }
  final f = planned.formula;
  final batches = planned.batches;
  var direct = zero;
  for (final dc in f.directCosts) {
    direct += dc.perOutputUnit ? dc.amount * actualOutputQty : dc.amount * batches;
  }
  return RunSummary(
    lines: [
      for (var i = 0; i < planned.lines.length; i++)
        RunLine(
          itemId: planned.lines[i].line.itemId,
          plannedQty: planned.lines[i].issuedStockQty,
          actualQty: actualQty[i],
          plannedUnitCost: planned.lines[i].unitCost,
          actualCost: actualCost[i],
        ),
    ],
    plannedDirectCost: planned.directCost,
    actualDirectCost: direct,
    plannedOutputQty: planned.outputStockQty,
    actualOutputQty: actualOutputQty,
  );
}

/// How many whole batches current stock allows (docs R6a).
class BatchCapacity {
  /// Whole batches possible (0 if any ingredient is short).
  final BigInt batches;

  /// Index of the ingredient that runs out first (null if no ingredients).
  final int? limitingLine;

  /// Per line: batches that ingredient alone would allow.
  final List<Rational> perLine;
  BatchCapacity(this.batches, this.limitingLine, this.perLine);
}

/// [needPerBatch] and [available] are per recipe line in the same unit
/// (stock units). Lines that need nothing are ignored.
BatchCapacity batchCapacity(List<Rational> needPerBatch, List<Rational> available) {
  if (needPerBatch.length != available.length) throw ArgumentError('one available value per line');
  BigInt? best;
  int? limiting;
  final per = <Rational>[];
  for (var i = 0; i < needPerBatch.length; i++) {
    final need = needPerBatch[i];
    if (need <= zero) {
      per.add(zero);
      continue;
    }
    final have = maxR(available[i], zero);
    final r = have / need;
    per.add(r);
    final whole = r.floor();
    if (best == null || whole < best) {
      best = whole;
      limiting = i;
    }
  }
  return BatchCapacity(best ?? BigInt.zero, limiting, per);
}
