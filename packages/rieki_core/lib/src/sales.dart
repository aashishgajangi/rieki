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

/// Series for a document type on one device (Wi-Fi sync, schema v17).
/// The main device uses the base (`INV`); each helper adds its letter
/// (`INV-A`), so devices never issue the same number while offline.
/// One letter keeps `INV-A/26-27/0001` within GST's 16-character limit.
String seriesPrefix(String base, String deviceCode) {
  if (deviceCode.isEmpty) return base;
  if (!isDeviceCode(deviceCode)) throw ArgumentError('Device code must be one letter A–Z: $deviceCode');
  return '$base-$deviceCode';
}

/// A helper device's series letter: exactly one of A–Z.
bool isDeviceCode(String code) => RegExp(r'^[A-Z]$').hasMatch(code);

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

const _ones = [
  '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine', 'Ten', 'Eleven', 'Twelve',
  'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen',
];
const _tens = ['', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'];

String _below100(int n) => n < 20 ? _ones[n] : '${_tens[n ~/ 10]}${n % 10 > 0 ? ' ${_ones[n % 10]}' : ''}';

String _below1000(int n) {
  final h = n ~/ 100, r = n % 100;
  return [if (h > 0) '${_ones[h]} Hundred', if (r > 0) _below100(r)].join(' ');
}

String _indianWords(BigInt n) {
  if (n == BigInt.zero) return 'Zero';
  final parts = <String>[];
  final crore = n ~/ BigInt.from(10000000);
  var rest = (n % BigInt.from(10000000)).toInt();
  if (crore > BigInt.zero) parts.add('${_indianWords(crore)} Crore');
  final lakh = rest ~/ 100000;
  rest %= 100000;
  final thousand = rest ~/ 1000;
  rest %= 1000;
  if (lakh > 0) parts.add('${_below100(lakh)} Lakh');
  if (thousand > 0) parts.add('${_below100(thousand)} Thousand');
  if (rest > 0) parts.add(_below1000(rest));
  return parts.join(' ');
}

/// "Rupees One Thousand Two Hundred Sixty Only", with paise when present.
String amountInWords(Rational amount) {
  final r = roundMoney(amount.abs());
  final rupees = r.floor();
  final paise = ((r - Rational(rupees)) * hundred).round().toInt();
  final words = 'Rupees ${_indianWords(rupees)}${paise > 0 ? ' and ${_below100(paise)} Paise' : ''} Only';
  return amount < zero ? 'Minus $words' : words;
}


/// Commission charged by a sales channel on one bill: percent of the value
/// before GST plus a fixed fee per bill, rounded to paise (docs R11).
Rational channelCommission(Rational taxable, {Rational? pct, Rational? feePerBill}) {
  final c = taxable * (pct == null ? zero : pct / hundred) + (feePerBill ?? zero);
  return roundMoney(c);
}

/// Share of a bill-line amount for returning [qty] out of [soldQty]
/// (docs R13). Rounded to paise; the return that completes the line takes
/// exactly what is left, so all returns of a line add up to the original.
Rational returnShare({
  required Rational lineAmount,
  required Rational soldQty,
  required Rational alreadyReturnedQty,
  required Rational alreadyReturnedAmount,
  required Rational qty,
  int scale = moneyScale,
}) {
  if (qty <= zero) throw ArgumentError('Return quantity must be above zero');
  if (alreadyReturnedQty + qty > soldQty) {
    throw ArgumentError('Cannot return more than sold (${fixed(soldQty - alreadyReturnedQty, 3)} left)');
  }
  if (alreadyReturnedQty + qty == soldQty) return lineAmount - alreadyReturnedAmount;
  return roundTo(lineAmount * qty / soldQty, scale);
}

/// docs R11a — cost of goods for a bill line of an item not kept in stock:
/// its own cost per stock unit × quantity, or zero when no cost is set.
Rational nonStockCost(Rational stockQty, Rational? unitCost) =>
    unitCost == null ? zero : roundTo(stockQty * unitCost, unitCostScale);

/// docs R26a — a selling price typed including GST, kept before GST (the
/// way every price is stored), exact enough that adding the GST back and
/// rounding to paise gives the typed price again.
Rational priceBeforeGst(Rational inclusive, Rational gstRate) =>
    roundTo(inclusive / (one + pct(gstRate)), unitCostScale);

/// The price the customer pays: [beforeGst] plus GST, rounded to paise.
Rational priceWithGst(Rational beforeGst, Rational gstRate) =>
    roundMoney(beforeGst * (one + pct(gstRate)));

/// docs R1b — the shelf price of one [unit] of an item on a bill.
/// [unitPrices]: the owner's own prices per selling unit ("1 box ₹130"),
/// stored before GST like every price, keyed by unit (packaging units match
/// whatever their capitals). A unit without its own price gets the stock
/// unit's price converted exactly ([perStockUnit] = how many stock units one
/// [unit] is, asked only then) and kept at 6 decimals (R1). Null: no price.
Rational? unitSellingPrice({
  required String unit,
  required String stockUnit,
  required Rational? stockPrice,
  required Rational gstRate,
  required bool withGst,
  Map<String, Rational> unitPrices = const {},
  required Rational Function() perStockUnit,
}) {
  Rational shelf(Rational before) => withGst ? priceWithGst(before, gstRate) : roundMoney(before);
  final key = unit.trim().toLowerCase();
  final own = unitPrices.entries.where((e) => e.key.trim().toLowerCase() == key).map((e) => e.value).firstOrNull;
  if (own != null) return shelf(own);
  if (stockPrice == null) return null;
  if (unit == stockUnit) return shelf(stockPrice);
  return roundTo(shelf(stockPrice) * perStockUnit(), unitCostScale);
}
