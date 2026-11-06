import 'num.dart';
import 'pricing.dart';

/// docs/03-costing-rules.md R11 — sales numbering and profit.

/// Indian financial year (April–March) label, e.g. 2026-11-06 → "26-27",
/// 2027-02-10 → "26-27", 2027-04-01 → "27-28".
String financialYear(DateTime d) {
  final start = d.month >= 4 ? d.year : d.year - 1;
  String two(int y) => (y % 100).toString().padLeft(2, '0');
  return '${two(start)}-${two(start + 1)}';
}

/// INV/26-27/0001 — sequential per prefix and financial year, no gaps.
String invoiceNumber(String prefix, DateTime date, int seq) =>
    '$prefix/${financialYear(date)}/${seq.toString().padLeft(4, '0')}';

/// Next sequence number given numbers already used in the same series
/// (cancelled invoices keep their number, so they still count).
int nextInvoiceSeq(Iterable<String> usedNumbers, String prefix, DateTime date) {
  final head = '$prefix/${financialYear(date)}/';
  var max = 0;
  for (final n in usedNumbers) {
    if (!n.startsWith(head)) continue;
    final v = int.tryParse(n.substring(head.length));
    if (v != null && v > max) max = v;
  }
  return max + 1;
}

/// Profit on a sale: taxable value (GST is not income) minus cost of goods.
class SaleProfit {
  final Rational taxable;
  final Rational costOfGoods;
  SaleProfit(this.taxable, this.costOfGoods);

  Rational get grossProfit => taxable - costOfGoods;

  /// Gross margin % of taxable value; null when taxable is zero.
  Rational? get marginPct => taxable == zero ? null : marginPctOf(taxable, costOfGoods);
}

/// Splits [total] paid across modes; returns the unpaid (credit) part.
/// Throws if more than the total is paid.
Rational creditPart(Rational total, Iterable<Rational> paid) {
  final p = sumOf(paid);
  if (p > total) throw ArgumentError('Paid ${fixed(p, 2)} is more than the bill ${fixed(total, 2)}');
  return total - p;
}
