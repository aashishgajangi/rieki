import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

/// Owner's Besan Ladoo recipe (screenshot 2026-11-05).
class LadooCatalog implements CostCatalog {
  final conv = <String, UnitConverter>{
    'besan': UnitConverter(Units.kg),
    'sugar': UnitConverter(Units.kg),
    'ghee': UnitConverter(Units.kg),
    'raisin': UnitConverter(Units.kg),
    'box': UnitConverter(Units.pcs),
    // Ladoo stocked in kg; 1 piece = 30 g.
    'ladoo': UnitConverter(Units.kg, [ItemConversion(one, Units.pcs, di(30), Units.g)]),
  };
  final cost = {'besan': di(120), 'sugar': di(90), 'ghee': di(999), 'raisin': di(650), 'box': di(5)};
  @override
  UnitConverter converterFor(String id) => conv[id]!;
  @override
  Formula? formulaFor(String id) => null;
  @override
  Rational? purchasedUnitCost(String id) => cost[id];
}

final lines = [
  FormulaLine('besan', di(1), Units.kg),
  FormulaLine('sugar', di(750), Units.g),
  FormulaLine('ghee', di(600), Units.g),
  FormulaLine('raisin', di(1), Units.g),
];

void main() {
  final cat = LadooCatalog();

  test('F3 ingredient weight adds up across units', () {
    expect(inputGramsOf(lines, cat), di(2351));
  });

  test('F3 output = ingredients × 100% yield → cost ≈ ₹334.99/kg, not ₹787.55', () {
    final out = outputForYield(inputGramsOf(lines, cat), hundred, Units.kg, cat.conv['ladoo']!);
    expect(out, d('2.351'));
    final f = Formula(id: 'f', outputItemId: 'ladoo', outputQty: out, outputUnit: Units.kg, lines: lines);
    final c = FormulaCoster(cat).cost(f);
    expect(fixed(c.total, 2), '787.55');
    expect(fixed(c.unitCost, 4), '334.9851');
    // per piece (30 g)
    expect(fixed(costPerUnit(c.unitCost, Units.pcs, cat.conv['ladoo']!), 4), '10.0496');
    final p = piecesFrom(di(2351), di(30));
    expect(p.whole, BigInt.from(78));
    expect(p.leftoverGrams, di(11));
    final ok = analyseYield(f, cat);
    expect(ok.impliedYieldPct, hundred);
    expect(ok.unusuallyLow, isFalse);
  });

  test('yield 95% (roasting loss)', () {
    final out = outputForYield(di(2351), di(95), Units.kg, cat.conv['ladoo']!);
    expect(fixed(out, 6), '2.233450');
  });

  test('output directly in pieces when the item has a piece weight', () {
    final out = outputForYield(di(2351), hundred, Units.pcs, cat.conv['ladoo']!);
    expect(fixed(out, 4), '78.3667');
  });

  test('weighed 1 kg from 2.351 kg ingredients → implied yield 42.53% flagged low', () {
    final f = Formula(id: 'f', outputItemId: 'ladoo', outputQty: one, outputUnit: Units.kg, lines: lines);
    final a = analyseYield(f, cat);
    expect(fixed(a.impliedYieldPct!, 2), '42.54'); // 1000 / 2351 = 42.535…%
    expect(a.outputExceedsInput, isFalse);
    expect(a.unusuallyLow, isTrue);
  });

  test('items without weight are excluded and listed', () {
    final f = Formula(
        id: 'f',
        outputItemId: 'ladoo',
        outputQty: di(3),
        outputUnit: Units.kg,
        lines: [...lines, FormulaLine('box', di(4), Units.pcs)]);
    final a = analyseYield(f, cat);
    expect(a.inputGrams, di(2351));
    expect(a.excludedItemIds, ['box']);
    expect(a.outputExceedsInput, isTrue);
  });

  test('output in pcs without piece weight is an error, never a guess', () {
    expect(() => outputForYield(di(1000), hundred, Units.pcs, UnitConverter(Units.kg)),
        throwsA(isA<UnitConversionError>()));
  });
}
