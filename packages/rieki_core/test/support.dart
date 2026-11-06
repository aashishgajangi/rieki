import 'package:rieki_core/rieki_core.dart';

final bag = Unit.pack('bag');
final bag50kg = UnitConverter(Units.kg, [ItemConversion(one, bag, di(50), Units.kg)]);

DateTime day(int n) => DateTime(2026, 1, n);

/// Bakery sample data used by golden cases F1/F2 (docs R5).
class BakeryCatalog implements CostCatalog {
  final converters = <String, UnitConverter>{
    'maida': UnitConverter(Units.kg),
    'sugar': UnitConverter(Units.kg),
    'yeast': UnitConverter(Units.kg),
    'salt': UnitConverter(Units.kg),
    'oil': UnitConverter(Units.l, [ItemConversion(one, Units.l, d('0.92'), Units.kg)]),
    'pouch': UnitConverter(Units.pcs),
    'dough': UnitConverter(Units.kg),
    'bread': UnitConverter(Units.pcs),
  };

  final costs = <String, Rational>{
    'maida': di(30),
    'sugar': di(42),
    'yeast': di(200),
    'salt': di(20),
    'oil': di(150),
    'pouch': d('1.50'),
  };

  late final Formula dough = Formula(
    id: 'f-dough',
    outputItemId: 'dough',
    outputQty: di(16),
    outputUnit: Units.kg,
    lines: [
      FormulaLine('maida', di(10), Units.kg, wastagePct: di(2)),
      FormulaLine('sugar', di(800), Units.g),
      FormulaLine('yeast', di(200), Units.g),
      FormulaLine('salt', di(150), Units.g),
      FormulaLine('oil', di(500), Units.ml),
    ],
    directCosts: [DirectCost('Mixer power', di(10))],
  );

  late final Formula bread = Formula(
    id: 'f-bread',
    outputItemId: 'bread',
    outputQty: di(40),
    outputUnit: Units.pcs,
    lines: [
      FormulaLine('dough', di(16), Units.kg),
      FormulaLine('pouch', di(40), Units.pcs),
    ],
    directCosts: [
      DirectCost('Label', d('0.50'), perOutputUnit: true),
      DirectCost('Baking gas', di(80)),
      DirectCost('Labour', di(200)),
    ],
  );

  @override
  UnitConverter converterFor(String itemId) =>
      converters[itemId] ?? (throw ArgumentError('unknown item $itemId'));

  @override
  Formula? formulaFor(String itemId) => switch (itemId) {
        'dough' => dough,
        'bread' => bread,
        _ => null,
      };

  @override
  Rational? purchasedUnitCost(String itemId) => costs[itemId];
}

BakeryCatalog bakeryCatalog() => BakeryCatalog();
