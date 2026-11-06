import 'formula.dart';
import 'num.dart';
import 'units.dart';

/// docs/03-costing-rules.md R5a — batch weight, yield and pieces.

/// Grams for [qty] [unit] of an item, or null if it has no weight
/// (e.g. pouches counted in pcs without a weight conversion).
Rational? gramsOf(Rational qty, Unit unit, UnitConverter conv) {
  try {
    return qty * conv.factor(unit, Units.g);
  } on UnitConversionError {
    return null;
  }
}

final Rational lowYieldWarningPct = di(60);

class YieldAnalysis {
  /// Sum of net (usable) ingredient weights, in grams.
  final Rational inputGrams;

  /// Items left out of the weight because they have no weight conversion.
  final List<String> excludedItemIds;

  /// Expected output weight in grams, or null if the output has no weight.
  final Rational? outputGrams;

  YieldAnalysis(this.inputGrams, this.excludedItemIds, this.outputGrams);

  /// output ÷ input × 100, or null when either side is unknown/zero.
  Rational? get impliedYieldPct =>
      outputGrams == null || inputGrams == zero ? null : outputGrams! / inputGrams * hundred;

  /// Output is heavier than the listed ingredients — usually water or an
  /// ingredient is missing from the formula.
  bool get outputExceedsInput => impliedYieldPct != null && impliedYieldPct! > hundred;

  /// Yield below [lowYieldWarningPct] — usually the output quantity was
  /// entered wrongly (e.g. 1 kg typed for a 2.35 kg batch).
  bool get unusuallyLow => impliedYieldPct != null && impliedYieldPct! < lowYieldWarningPct;
}

YieldAnalysis analyseYield(Formula f, CostCatalog catalog) {
  var input = zero;
  final excluded = <String>[];
  for (final l in f.lines) {
    final g = gramsOf(l.qty, l.unit, catalog.converterFor(l.itemId));
    if (g == null) {
      excluded.add(l.itemId);
    } else {
      input += g;
    }
  }
  final out = gramsOf(f.outputQty, f.outputUnit, catalog.converterFor(f.outputItemId));
  return YieldAnalysis(input, excluded, out);
}

/// Sum of net ingredient weight in grams for formula lines.
Rational inputGramsOf(List<FormulaLine> lines, CostCatalog catalog) {
  var input = zero;
  for (final l in lines) {
    input += gramsOf(l.qty, l.unit, catalog.converterFor(l.itemId)) ?? zero;
  }
  return input;
}

/// Output quantity in [outUnit] when output = input weight × yield %.
/// Throws [UnitConversionError] if [outUnit] has no weight for this item
/// (e.g. output in pcs without a piece weight).
Rational outputForYield(Rational inputGrams, Rational yieldPct, Unit outUnit, UnitConverter outConv) {
  if (yieldPct <= zero || yieldPct > hundred) {
    throw ArgumentError('yield must be above 0% and at most 100%');
  }
  return inputGrams * pct(yieldPct) * outConv.factor(Units.g, outUnit);
}

class PieceCount {
  final BigInt whole;

  /// Leftover after whole pieces, in grams.
  final Rational leftoverGrams;
  final Rational exact;
  PieceCount(this.whole, this.leftoverGrams, this.exact);
}

/// How many pieces of [pieceGrams] fit in [totalGrams].
PieceCount piecesFrom(Rational totalGrams, Rational pieceGrams) {
  if (pieceGrams <= zero) throw ArgumentError('piece weight must be positive');
  final exact = totalGrams / pieceGrams;
  final whole = exact.floor();
  return PieceCount(whole, totalGrams - Rational(whole) * pieceGrams, exact);
}

/// Cost per [unit] given cost per stock unit of the item.
Rational costPerUnit(Rational costPerStockUnit, Unit unit, UnitConverter conv) =>
    costPerStockUnit * conv.factor(unit, conv.stockUnit);
