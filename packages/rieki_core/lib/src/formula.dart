import 'num.dart';
import 'units.dart';

/// docs/03-costing-rules.md R4, R5 — formula (recipe / BOM) costing.

class FormulaLine {
  final String itemId;

  /// Net (usable) quantity.
  final Rational qty;
  final Unit unit;

  /// Percent of the *issued* quantity that is lost. issued = net / (1 − w).
  final Rational wastagePct;

  FormulaLine(this.itemId, this.qty, this.unit, {Rational? wastagePct})
      : wastagePct = wastagePct ?? zero {
    if (qty <= zero) throw ArgumentError('qty must be positive ($itemId)');
    if (this.wastagePct < zero || this.wastagePct >= hundred) {
      throw ArgumentError('wastage must be 0–99.99% ($itemId)');
    }
  }

  Rational issuedQty() => qty / (one - pct(wastagePct));
}

class DirectCost {
  final String name;
  final Rational amount;

  /// True: amount per output unit (stock unit of the output). False: per batch.
  final bool perOutputUnit;

  DirectCost(this.name, this.amount, {this.perOutputUnit = false});
}

class Formula {
  final String id;
  final String outputItemId;
  final Rational outputQty;
  final Unit outputUnit;
  final List<FormulaLine> lines;
  final List<DirectCost> directCosts;

  Formula({
    required this.id,
    required this.outputItemId,
    required this.outputQty,
    required this.outputUnit,
    required this.lines,
    this.directCosts = const [],
  }) {
    if (outputQty <= zero) throw ArgumentError('output must be positive');
  }
}

/// What the costing engine needs to know about items. The app implements
/// this on top of the database; tests implement it with maps.
abstract class CostCatalog {
  UnitConverter converterFor(String itemId);

  /// Formula used to cost a manufactured item, or null to use purchase cost.
  Formula? formulaFor(String itemId);

  /// Planning unit cost per stock unit for a purchased item (docs R4),
  /// or null when unknown.
  Rational? purchasedUnitCost(String itemId);
}

class MissingCost implements Exception {
  final String itemId;
  MissingCost(this.itemId);
  @override
  String toString() => 'MissingCost: no cost known for $itemId';
}

class FormulaCycle implements Exception {
  final List<String> path;
  FormulaCycle(this.path);
  @override
  String toString() => 'FormulaCycle: ${path.join(' → ')}';
}

class FormulaCostLine {
  final FormulaLine line;
  final Rational netStockQty;
  final Rational issuedStockQty;
  final Rational unitCost;
  final bool viaFormula;

  FormulaCostLine(this.line, this.netStockQty, this.issuedStockQty,
      this.unitCost, this.viaFormula);

  Rational get cost => issuedStockQty * unitCost;
  Rational get wastageCost => (issuedStockQty - netStockQty) * unitCost;
}

class FormulaCost {
  final Formula formula;
  final Rational batches;
  final List<FormulaCostLine> lines;
  final List<(DirectCost, Rational)> directCosts;
  final Rational outputStockQty;

  FormulaCost(this.formula, this.batches, this.lines, this.directCosts,
      this.outputStockQty);

  Rational get materialCost => sumOf(lines.map((l) => l.cost));
  Rational get wastageCost => sumOf(lines.map((l) => l.wastageCost));
  Rational get directCost => sumOf(directCosts.map((e) => e.$2));
  Rational get total => materialCost + directCost;

  /// Exact cost per output stock unit.
  Rational get unitCost => total / outputStockQty;
}

class FormulaCoster {
  final CostCatalog catalog;
  final Map<String, Rational> _unitCostCache = {};

  FormulaCoster(this.catalog);

  FormulaCost cost(Formula f, {Rational? batches}) =>
      _cost(f, batches ?? one, [f.outputItemId]);

  /// Planning unit cost per stock unit for any item (recursive).
  Rational unitCostOf(String itemId) => _unitCost(itemId, []);

  Rational _unitCost(String itemId, List<String> path) {
    final cached = _unitCostCache[itemId];
    if (cached != null) return cached;
    final f = catalog.formulaFor(itemId);
    Rational result;
    if (f != null) {
      if (path.contains(itemId)) throw FormulaCycle([...path, itemId]);
      result = _cost(f, one, [...path, itemId]).unitCost;
    } else {
      result = catalog.purchasedUnitCost(itemId) ?? (throw MissingCost(itemId));
    }
    _unitCostCache[itemId] = result;
    return result;
  }

  FormulaCost _cost(Formula f, Rational batches, List<String> path) {
    final lines = <FormulaCostLine>[];
    for (final l in f.lines) {
      if (path.contains(l.itemId)) throw FormulaCycle([...path, l.itemId]);
      final conv = catalog.converterFor(l.itemId);
      final net = conv.toStock(l.qty, l.unit) * batches;
      final issued = conv.toStock(l.issuedQty(), l.unit) * batches;
      final uc = _unitCost(l.itemId, path);
      lines.add(FormulaCostLine(
          l, net, issued, uc, catalog.formulaFor(l.itemId) != null));
    }
    final outConv = catalog.converterFor(f.outputItemId);
    final outQty = outConv.toStock(f.outputQty, f.outputUnit) * batches;
    final direct = [
      for (final dc in f.directCosts)
        (dc, dc.perOutputUnit ? dc.amount * outQty : dc.amount * batches)
    ];
    return FormulaCost(f, batches, lines, direct, outQty);
  }
}
