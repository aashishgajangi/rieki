import 'num.dart';

/// docs/03-costing-rules.md R9 — GST on a sales invoice.

class SaleLine {
  final String name;
  final Rational qty;
  final Rational price;
  final Rational discount;

  /// Percent, e.g. 5.
  final Rational gstRate;
  final bool priceIncludesTax;

  SaleLine({
    required this.name,
    required this.qty,
    required this.price,
    required this.gstRate,
    Rational? discount,
    this.priceIncludesTax = false,
  }) : discount = discount ?? zero {
    if (qty <= zero) throw ArgumentError('qty must be positive ($name)');
  }
}

class InvoiceLine {
  final SaleLine line;
  final Rational taxable;
  final Rational cgst;
  final Rational sgst;
  final Rational igst;

  InvoiceLine(this.line, this.taxable, this.cgst, this.sgst, this.igst);

  Rational get tax => cgst + sgst + igst;
  Rational get total => taxable + tax;
}

class InvoiceTotals {
  final List<InvoiceLine> lines;
  final bool interState;

  InvoiceTotals(this.lines, this.interState);

  Rational get taxable => sumOf(lines.map((l) => l.taxable));
  Rational get cgst => sumOf(lines.map((l) => l.cgst));
  Rational get sgst => sumOf(lines.map((l) => l.sgst));
  Rational get igst => sumOf(lines.map((l) => l.igst));
  Rational get tax => cgst + sgst + igst;
  Rational get beforeRoundOff => taxable + tax;
  Rational get grandTotal => roundTo(beforeRoundOff, 0);
  Rational get roundOff => grandTotal - beforeRoundOff;

  /// GST summary by rate (for the invoice footer and returns).
  Map<Rational, (Rational taxable, Rational tax)> byRate() {
    final m = <Rational, (Rational, Rational)>{};
    for (final l in lines) {
      final prev = m[l.line.gstRate] ?? (zero, zero);
      m[l.line.gstRate] = (prev.$1 + l.taxable, prev.$2 + l.tax);
    }
    return m;
  }
}

InvoiceTotals computeInvoice(List<SaleLine> lines, {bool interState = false}) {
  final out = <InvoiceLine>[];
  for (final l in lines) {
    final rate = pct(l.gstRate);
    if (l.priceIncludesTax) {
      final gross = roundMoney(l.qty * l.price - l.discount);
      final taxable = roundMoney(gross / (one + rate));
      final tax = gross - taxable;
      if (interState) {
        out.add(InvoiceLine(l, taxable, zero, zero, tax));
      } else {
        final c = roundMoney(tax / di(2));
        out.add(InvoiceLine(l, taxable, c, tax - c, zero));
      }
    } else {
      final taxable = roundMoney(l.qty * l.price - l.discount);
      if (interState) {
        out.add(InvoiceLine(l, taxable, zero, zero, roundMoney(taxable * rate)));
      } else {
        final half = roundMoney(taxable * rate / di(2));
        out.add(InvoiceLine(l, taxable, half, half, zero));
      }
    }
  }
  return InvoiceTotals(out, interState);
}

/// Splits a total intra-state tax into (CGST, SGST): CGST rounded to paise,
/// SGST takes the rest so the two always add up exactly (docs R9).
(Rational, Rational) splitIntraState(Rational tax) {
  final c = roundMoney(tax / di(2));
  return (c, roundMoney(tax) - c);
}

/// docs R9a — bill discount. [value] is ₹ off the bill, or a percent of it
/// when [percent]. Returns the ₹ amount, rounded to paise. Throws when it is
/// negative or more than the bill.
Rational billDiscountAmount(Rational billAmount, Rational value, {required bool percent}) {
  if (value < zero) throw ArgumentError('Discount cannot be negative');
  if (percent && value > hundred) throw ArgumentError('Discount cannot be more than 100%');
  final amt = percent ? roundMoney(billAmount * value / hundred) : roundMoney(value);
  if (amt > billAmount) throw ArgumentError('Discount ${inr(amt)} is more than the bill ${inr(billAmount)}');
  return amt;
}

/// Shares a bill discount over the lines in proportion to each line's
/// amount, so GST is charged on the discounted price (GST Act s.15(3)).
/// Each share is rounded to paise; the largest line takes the remainder,
/// so the shares add up to [discount] exactly.
List<Rational> spreadBillDiscount(List<Rational> amounts, Rational discount) {
  final total = sumOf(amounts);
  if (discount == zero || total <= zero) return [for (final _ in amounts) zero];
  final shares = [for (final a in amounts) roundMoney(discount * a / total)];
  var big = 0;
  for (var i = 1; i < amounts.length; i++) {
    if (amounts[i] > amounts[big]) big = i;
  }
  shares[big] += discount - sumOf(shares);
  return shares;
}
