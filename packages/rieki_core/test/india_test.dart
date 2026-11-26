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

  test('GTIN check digit (EAN-13, EAN-8, UPC-A, GTIN-14) and FSSAI number', () {
    expect(validGtin('8901063010031'), isTrue); // EAN-13 with the GS1 India prefix 890
    expect(validGtin('8901063010032'), isFalse); // one digit wrong
    expect(validGtin('96385074'), isTrue); // EAN-8
    expect(validGtin('036000291452'), isTrue); // UPC-A
    expect(validGtin('10012345678902'), isTrue); // GTIN-14
    expect(validGtin('12345'), isFalse);
    expect(validGtin('890106301003A'), isFalse);
    expect(gtinCheckDigit('890106301003'), 1);
    // Licence numbers by the pack's rules (FSSAI: 14 digits).
    final n = foodLabelRules.licenceDigits;
    expect(cleanLicenceNo('1152 1999 0001 23', n), '11521999000123');
    expect(cleanLicenceNo('1152199900012', n), isNull); // 13 digits
    expect(cleanLicenceNo('1152-1999-0001-23', n), '11521999000123');
    expect(cleanLicenceNo('11521999000123', basicLabelRules.licenceDigits), isNull); // no licence
  });

  test('clock warning: only when the device is not on India time', () {
    expect(clockWarning(const Duration(hours: 5, minutes: 30)), isNull);
    expect(clockWarning(const Duration(hours: -5)), contains('UTC−05:00, not India time (UTC+05:30)'));
    expect(clockWarning(Duration.zero), contains('UTC+00:00'));
    expect(clockWarning(const Duration(hours: 5, minutes: 45)), contains('UTC+05:45')); // Nepal
    expect(clockWarning(const Duration(hours: -5)), contains('Asia/Kolkata'));
  });
}
