import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('GSTIN check digit: computed digit validates, a changed digit fails', () {
    // Build a structurally valid GSTIN and compute its check char.
    const body = '27AAPFU0939F1Z';
    final good = '$body${gstinCheckChar(body)}';
    expect(validateGstin(good), isNull);
    // Widely published sample GSTINs
    expect(validateGstin('27AAPFU0939F1ZV'), isNull);
    expect(validateGstin('29AAGCB7383J1Z4'), isNull);
    final wrongChar = gstinCheckChar(body) == 'A' ? 'B' : 'A';
    expect(validateGstin('$body$wrongChar'), contains('check digit'));
  });
  test('GSTIN format and state errors', () {
    expect(validateGstin('27AAPFU0939F1Z'), contains('15'));
    expect(validateGstin('27aapfu0939f1zv'.toUpperCase().replaceFirst('Z', 'X')),
        contains('format'));
    expect(validateGstin('98AAPFU0939F1ZV'), contains('state'));
  });
  test('inter-state', () {
    expect(isInterState('27', '27'), isFalse);
    expect(isInterState('27', '29'), isTrue);
  });
  test('usable units include packs and density-linked units', () {
    final c = UnitConverter(Units.kg, [
      ItemConversion(one, Unit.pack('bag'), di(50), Units.kg),
      ItemConversion(one, Units.l, d('0.92'), Units.kg),
    ]);
    final codes = c.usableUnits().map((u) => u.code).toSet();
    expect(codes, containsAll(['kg', 'g', 'bag', 'l', 'ml']));
    expect(codes, isNot(contains('pcs')));
  });
}
