import 'num.dart';
import 'sales.dart' show financialYear;

/// Human-error checks (master plan §4.4). Warnings only: the owner can
/// still save. Few and specific — stop only where records would be wrong
/// (those checks live where the record is made).

/// The usual quantity of an item on one bill: the median of past lines, or
/// null with fewer than 3 past lines.
Rational? usualQty(List<Rational> past) {
  if (past.length < 3) return null;
  final s = [...past]..sort();
  final m = s.length ~/ 2;
  return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / di(2);
}

/// Warnings for one bill line. Prices and costs per stock unit, before tax.
List<String> saleLineWarnings({
  required Rational unitPrice,
  Rational? unitCost,
  required Rational qty,
  List<Rational> pastQtys = const [],
  List<DateTime> expiries = const [],
  required DateTime date,
  String unit = '',
}) {
  final out = <String>[];
  if (unitCost != null && unitCost > zero && unitPrice < unitCost) {
    out.add('Below cost (cost ${fixed(unitCost, 2)}${unit.isEmpty ? '' : '/$unit'})');
  }
  final usual = usualQty(pastQtys);
  if (usual != null && usual > zero && qty >= usual * di(10)) {
    out.add('${fixed(qty / usual, 0)}× the usual quantity (usually ${fixed(usual, 3).replaceAll(RegExp(r'\.?0+$'), '')})');
  }
  final day = DateTime(date.year, date.month, date.day);
  final expired = expiries.where((e) => DateTime(e.year, e.month, e.day).isBefore(day)).toList()..sort();
  if (expired.isNotEmpty) {
    final e = expired.first;
    out.add('From an expired batch (${e.day}/${e.month}/${e.year})');
  }
  return out;
}

/// A purchase rate far from last time — often a g / kg or box / piece slip.
/// Costs per stock unit. Null when it looks normal or nothing to compare.
String? purchaseRateWarning({required Rational unitCost, Rational? lastUnitCost, String unit = ''}) {
  if (lastUnitCost == null || lastUnitCost <= zero || unitCost <= zero) return null;
  final ratio = unitCost / lastUnitCost;
  if (ratio < di(3) && ratio > Rational.fromInt(1, 3)) return null;
  final u = unit.isEmpty ? '' : '/$unit';
  return '${fixed(unitCost, 2)}$u now, ${fixed(lastUnitCost, 2)}$u last time — check the unit or quantity';
}

/// A bill dated after today is never right (stop).
bool isFutureDate(DateTime date, DateTime now) =>
    DateTime(date.year, date.month, date.day).isAfter(DateTime(now.year, now.month, now.day));

/// A discount above half of what it is taken from is rarely meant (a typed
/// ₹ amount meant as %, an extra zero). [before]: the amount before it.
String? discountWarning(Rational before, Rational discount) {
  if (before <= zero || discount <= zero || discount * di(2) <= before) return null;
  return 'Discount is ${fixed(discount / before * hundred, 0)}% of the bill';
}

/// A purchase dated after today, or in an earlier financial year (its GST
/// and books are already closed, usually).
String? purchaseDateWarning(DateTime date, DateTime now) {
  if (isFutureDate(date, now)) return 'The bill date is after today — check the date.';
  final fy = financialYear(date);
  if (fy != financialYear(now)) return 'The bill date is in financial year $fy, not this year (${financialYear(now)}).';
  return null;
}
