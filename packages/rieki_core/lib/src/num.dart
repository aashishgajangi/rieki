import 'package:rational/rational.dart';

export 'package:rational/rational.dart' show Rational;

/// Exact number helpers. See docs/03-costing-rules.md R0.
///
/// Rieki never uses `double` for money or quantities. Every value is a
/// [Rational] (exact fraction). Rounding happens only at the places the rules
/// define, using [roundTo] (half away from zero, i.e. commercial half-up).

/// Parses a decimal string such as "30.46875" or "-2" into an exact value.
Rational d(String source) => Rational.parse(source);

/// Integer to exact value.
Rational di(int value) => Rational.fromInt(value);

final Rational zero = Rational.zero;
final Rational one = Rational.one;
final Rational hundred = Rational.fromInt(100);

/// Scales used when values are stored. docs R0.
const int moneyScale = 2;
const int unitCostScale = 6;
const int qtyScale = 6;

Rational _pow10(int scale) => Rational(BigInt.from(10).pow(scale));

/// Rounds half away from zero to [scale] decimal places.
/// 0.005 -> 0.01, -0.005 -> -0.01, 2.345 (scale 2) -> 2.35.
Rational roundTo(Rational value, int scale) {
  final factor = _pow10(scale);
  final scaled = value.abs() * factor;
  final half = Rational(BigInt.one, BigInt.two);
  final rounded = Rational((scaled + half).floor()) / factor;
  return value.signum < 0 ? -rounded : rounded;
}

/// Money rounding to paise.
Rational roundMoney(Rational value) => roundTo(value, moneyScale);

/// Rounds up (towards +infinity) to a multiple of [step]. step must be > 0.
Rational ceilToStep(Rational value, Rational step) {
  if (step <= zero) throw ArgumentError('step must be positive');
  return Rational((value / step).ceil()) * step;
}

/// Rounds to the nearest multiple of [step], half away from zero.
Rational roundToStep(Rational value, Rational step) {
  if (step <= zero) throw ArgumentError('step must be positive');
  return roundTo(value / step, 0) * step;
}

/// "30" (percent) -> 0.30
Rational pct(Rational percent) => percent / hundred;

/// Fixed-point string with exactly [scale] decimals, after rounding.
String fixed(Rational value, int scale) {
  final r = roundTo(value, scale);
  final factor = BigInt.from(10).pow(scale);
  final scaled = (r * Rational(factor)).numerator; // exact integer after rounding
  final negative = scaled.isNegative;
  final digits = scaled.abs().toString().padLeft(scale + 1, '0');
  final intPart = digits.substring(0, digits.length - scale);
  final frac = scale == 0 ? '' : '.${digits.substring(digits.length - scale)}';
  return '${negative ? '-' : ''}$intPart$frac';
}

/// Indian grouping: 1234567.5 -> "12,34,567.50" (2 decimals by default).
String inr(Rational value, {int scale = 2, bool symbol = true}) {
  final s = fixed(value, scale);
  final negative = s.startsWith('-');
  final body = negative ? s.substring(1) : s;
  final dot = body.indexOf('.');
  final intPart = dot < 0 ? body : body.substring(0, dot);
  final frac = dot < 0 ? '' : body.substring(dot);
  String grouped;
  if (intPart.length <= 3) {
    grouped = intPart;
  } else {
    final last3 = intPart.substring(intPart.length - 3);
    var rest = intPart.substring(0, intPart.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    grouped = '${parts.join(',')},$last3';
  }
  return '${negative ? '-' : ''}${symbol ? '₹' : ''}$grouped$frac';
}

/// A cost per unit for display: paise (2 decimals) from ₹1 up; below ₹1
/// (a cost per gram, per ml…) up to 4 decimals so it doesn't read ₹0.00.
/// 90 -> "₹90.00", 12.03333 -> "₹12.03", 0.042 -> "₹0.042", 0.00045 -> "₹0.0005".
String inrCost(Rational value) {
  if (value.abs() >= one) return inr(value);
  var s = inr(value, scale: 4);
  while (s.endsWith('0') && s.length - s.indexOf('.') > 3) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}

Rational sumOf(Iterable<Rational> values) =>
    values.fold(zero, (a, b) => a + b);

Rational minR(Rational a, Rational b) => a <= b ? a : b;
Rational maxR(Rational a, Rational b) => a >= b ? a : b;

/// Quantity for display: up to [maxScale] decimals, trailing zeros removed.
/// 2.351 -> "2.351", 16 -> "16", 0.4600 -> "0.46".
String qtyText(Rational value, {int maxScale = 3}) {
  var s = fixed(value, maxScale);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}
