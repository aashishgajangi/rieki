import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

// Deep check of every unit conversion (docs R1), 2026-11-26. Exact fractions
// throughout: no rounding inside a conversion.
void main() {
  final byDim = <Dimension, List<Unit>>{};
  for (final u in Units.all) {
    byDim.putIfAbsent(u.dimension, () => []).add(u);
  }

  test('every pair of standard units, both ways, and chained through a third', () {
    for (final units in byDim.values) {
      for (final a in units) {
        final c = UnitConverter(a);
        for (final b in units) {
          expect(c.factor(a, b) * c.factor(b, a), one, reason: '$a ↔ $b');
          for (final x in units) {
            expect(c.factor(a, x), c.factor(a, b) * c.factor(b, x), reason: '$a → $b → $x');
          }
          // Round trip of an awkward quantity is exact.
          final q = d('123.456789');
          expect(UnitConverter(b).fromStock(UnitConverter(b).toStock(q, a), a), q, reason: '$a via $b');
        }
      }
    }
  });

  test('the real-world values', () {
    Rational f(Unit a, Unit b) => UnitConverter(b).factor(a, b);
    expect(f(Units.kg, Units.g), di(1000));
    expect(f(Units.g, Units.mg), di(1000));
    expect(f(Units.quintal, Units.kg), di(100));
    expect(f(Units.tonne, Units.kg), di(1000));
    expect(f(Units.tonne, Units.quintal), di(10));
    expect(f(Units.l, Units.ml), di(1000));
    expect(f(Units.dozen, Units.pcs), di(12));
    expect(f(Units.m, Units.cm), di(100));
    expect(f(Units.cm, Units.mm), di(10));
    expect(f(Units.inch, Units.cm), d('2.54'));
    expect(f(Units.ft, Units.inch), di(12));
    expect(f(Units.m, Units.ft), di(1000) / d('304.8')); // 3.2808…
    expect(f(Units.sqm, Units.sqft), di(1000000) / d('92903.04')); // 10.7639…
    expect(f(Units.sqft, Units.sqm), d('0.09290304'));
    expect(f(Units.g, Units.kg), d('0.001'));
    expect(f(Units.ml, Units.l), d('0.001'));
  });

  test('different kinds of unit never convert on their own (the engine never guesses)', () {
    final c = UnitConverter(Units.kg);
    for (final u in [Units.l, Units.ml, Units.pcs, Units.dozen, Units.m, Units.sqft, Unit.pack('bag')]) {
      expect(() => c.factor(u, Units.kg), throwsA(isA<UnitConversionError>()), reason: '$u');
      expect(c.canConvert(u), isFalse, reason: '$u');
    }
  });

  test('density: 1 l = 0.92 kg works for every volume and mass unit, both ways', () {
    final c = UnitConverter(Units.kg, [ItemConversion(one, Units.l, d('0.92'), Units.kg)]);
    expect(c.toStock(di(500), Units.ml), d('0.46'));
    expect(c.toStock(one, Units.l), d('0.92'));
    expect(c.fromStock(d('0.92'), Units.l), one);
    expect(c.fromStock(one, Units.ml), di(1000) / d('0.92'));
    expect(UnitConverter(Units.g, c.conversions).toStock(di(250), Units.ml), di(230));
    expect(UnitConverter(Units.l, c.conversions).toStock(d('9.2'), Units.kg), di(10));
  });

  test('packs: a bag of 50 kg, a box of 12 that is also a dozen, case does not matter', () {
    final sugar = UnitConverter(Units.kg, [ItemConversion(one, Unit.pack('Bag'), di(50), Units.kg)]);
    expect(sugar.toStock(di(2), Units.parse('bag')), di(100));
    expect(sugar.toStock(di(2), Units.parse('BAG ')), di(100));
    expect(sugar.toStock(di(500), Units.g), d('0.5'));
    expect(UnitConverter(Units.g, sugar.conversions).toStock(one, Units.parse('bag')), di(50000));
    expect(sugar.fromStock(di(25), Units.parse('bag')), d('0.5'));

    final pens = UnitConverter(Units.pcs, [
      ItemConversion(one, Unit.pack('box'), di(12), Units.pcs),
      ItemConversion(one, Unit.pack('carton'), di(20), Unit.pack('box')),
    ]);
    expect(pens.toStock(one, Units.parse('carton')), di(240)); // carton → box → pcs
    expect(pens.toStock(di(3), Units.dozen), di(36));
    expect(UnitConverter(Units.dozen, pens.conversions).toStock(one, Units.parse('Box')), one);
    expect(pens.fromStock(di(240), Units.parse('Carton')), one);
    expect(pens.usableUnits().map((u) => u.code), containsAll(['pcs', 'dozen', 'box', 'carton']));
  });

  test('a conversion given the other way round works the same', () {
    // "50 kg = 1 bag" instead of "1 bag = 50 kg".
    final c = UnitConverter(Units.kg, [ItemConversion(di(50), Units.kg, one, Unit.pack('bag'))]);
    expect(c.toStock(di(3), Units.parse('bag')), di(150));
    expect(c.fromStock(di(75), Units.parse('bag')), d('1.5'));
  });

  test('units as written on bills and sheets', () {
    final cases = {
      'kg': 'kg', 'Kgs': 'kg', 'KG.': 'kg', 'kilo': 'kg', 'gm': 'g', 'Gms.': 'g', 'grams': 'g', 'mg': 'mg',
      'Ltr': 'l', 'ltrs': 'l', 'Litre': 'l', 'ML': 'ml', 'mls': 'ml',
      'Nos': 'pcs', 'pc': 'pcs', 'Pcs.': 'pcs', 'pieces': 'pcs', 'dz': 'dozen', 'Dozens': 'dozen',
      'Qtl': 'quintal', 'quintals': 'quintal', 'MT': 'tonne', 'tonnes': 'tonne',
      'mtr': 'm', 'Mtrs': 'm', 'meters': 'm', 'cms': 'cm', 'mm': 'mm', 'inches': 'inch', 'ft': 'ft', 'feet': 'ft',
      'sq ft': 'sqft', 'Sq. Ft.': 'sqft', 'sqft': 'sqft', 'sq m': 'sqm', 'sq mtr': 'sqm', 'm2': 'sqm',
    };
    cases.forEach((text, code) => expect(Units.fromText(text)?.code, code, reason: text));
    for (final notStandard in ['bag', 'box', 'pkt', 'roll', '']) {
      expect(Units.fromText(notStandard), isNull, reason: notStandard);
    }
  });
}
