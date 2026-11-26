/// Indian GST state codes and GSTIN validation.

class GstState {
  final String code;
  final String name;
  const GstState(this.code, this.name);
  @override
  String toString() => '$code · $name';
}

/// GST state/UT codes (first two digits of a GSTIN).
const gstStates = <GstState>[
  GstState('01', 'Jammu & Kashmir'),
  GstState('02', 'Himachal Pradesh'),
  GstState('03', 'Punjab'),
  GstState('04', 'Chandigarh'),
  GstState('05', 'Uttarakhand'),
  GstState('06', 'Haryana'),
  GstState('07', 'Delhi'),
  GstState('08', 'Rajasthan'),
  GstState('09', 'Uttar Pradesh'),
  GstState('10', 'Bihar'),
  GstState('11', 'Sikkim'),
  GstState('12', 'Arunachal Pradesh'),
  GstState('13', 'Nagaland'),
  GstState('14', 'Manipur'),
  GstState('15', 'Mizoram'),
  GstState('16', 'Tripura'),
  GstState('17', 'Meghalaya'),
  GstState('18', 'Assam'),
  GstState('19', 'West Bengal'),
  GstState('20', 'Jharkhand'),
  GstState('21', 'Odisha'),
  GstState('22', 'Chhattisgarh'),
  GstState('23', 'Madhya Pradesh'),
  GstState('24', 'Gujarat'),
  GstState('26', 'Dadra & Nagar Haveli and Daman & Diu'),
  GstState('27', 'Maharashtra'),
  GstState('29', 'Karnataka'),
  GstState('30', 'Goa'),
  GstState('31', 'Lakshadweep'),
  GstState('32', 'Kerala'),
  GstState('33', 'Tamil Nadu'),
  GstState('34', 'Puducherry'),
  GstState('35', 'Andaman & Nicobar Islands'),
  GstState('36', 'Telangana'),
  GstState('37', 'Andhra Pradesh'),
  GstState('38', 'Ladakh'),
  GstState('97', 'Other Territory'),
];

GstState? gstStateByCode(String code) {
  for (final s in gstStates) {
    if (s.code == code) return s;
  }
  return null;
}

const _gstinChars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
final _gstinPattern = RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$');

/// Check character for the first 14 characters of a GSTIN (mod-36 scheme).
String gstinCheckChar(String first14) {
  var sum = 0;
  for (var i = 0; i < 14; i++) {
    final v = _gstinChars.indexOf(first14[i]);
    final product = v * (i.isEven ? 1 : 2);
    sum += product ~/ 36 + product % 36;
  }
  return _gstinChars[(36 - sum % 36) % 36];
}

/// Returns null when valid, otherwise a user-facing reason.
String? validateGstin(String input) {
  final g = input.trim().toUpperCase();
  if (g.length != 15) return 'GSTIN must be 15 characters';
  if (!_gstinPattern.hasMatch(g)) return 'GSTIN format is not valid';
  if (gstStateByCode(g.substring(0, 2)) == null) {
    return 'Unknown state code ${g.substring(0, 2)}';
  }
  if (gstinCheckChar(g.substring(0, 14)) != g[14]) {
    return 'GSTIN check digit does not match — please re-check';
  }
  return null;
}

/// Supply is inter-state when the two state codes differ (IGST applies).
bool isInterState(String fromStateCode, String toStateCode) =>
    fromStateCode != toStateCode;

/// A licence / registration number of [digits] digits (e.g. FSSAI: 14, from
/// the pack's [LabelRules]); spaces and dashes ignored. Returns the clean
/// number, or null when it is not that long.
String? cleanLicenceNo(String s, int digits) {
  final d = s.replaceAll(RegExp(r'[\s-]'), '');
  return digits > 0 && RegExp('^\\d{$digits}\$').hasMatch(d) ? d : null;
}

/// GTIN (barcode number: EAN-8, UPC-A 12, EAN-13, GTIN-14): right length and
/// the last digit is the GS1 check digit. Spaces ignored.
bool validGtin(String s) {
  final d = s.replaceAll(' ', '');
  if (!RegExp(r'^(\d{8}|\d{12}|\d{13}|\d{14})$').hasMatch(d)) return false;
  return gtinCheckDigit(d.substring(0, d.length - 1)) == int.parse(d[d.length - 1]);
}

/// GS1 check digit for the digits before it: from the right, ×3, ×1, ×3…
int gtinCheckDigit(String body) {
  var sum = 0;
  for (var i = 0; i < body.length; i++) {
    final digit = int.parse(body[body.length - 1 - i]);
    sum += i.isEven ? digit * 3 : digit;
  }
  return (10 - sum % 10) % 10;
}

/// India Standard Time: UTC+05:30, the business day of every Indian book.
const indiaOffset = Duration(hours: 5, minutes: 30);

/// A plain warning when this device's clock is not on India time (null when
/// it is). Bills keep the exact moment, but "today", reports and printed
/// dates follow the device: a PC left on US time put a 7:36 am bill on the
/// day before (2026-11-26).
String? clockWarning(Duration deviceOffset) {
  if (deviceOffset == indiaOffset) return null;
  String utc(Duration d) {
    final m = d.inMinutes.abs();
    return 'UTC${d.isNegative ? '−' : '+'}${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }

  return 'This device\'s clock is on ${utc(deviceOffset)}, not India time (${utc(indiaOffset)}). '
      'Bills made early or late in the day can show under the wrong date here. '
      'Set the time zone to India (Asia/Kolkata) in this device\'s date and time settings, then restart Rieki.';
}
