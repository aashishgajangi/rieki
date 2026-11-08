/// Accountant export helpers (docs R17). Pure maths: grouping, splitting and
/// classifying — the app only lays the results out in sheets.
library;

import 'num.dart';

/// Splits a GST amount into equal CGST and SGST halves that add up exactly to
/// the rounded amount. CGST takes the odd paisa (₹2.25 → 1.13 + 1.12).
(Rational cgst, Rational sgst) splitCgstSgst(Rational gst) {
  final total = roundMoney(gst);
  final c = roundMoney(total / di(2));
  return (c, total - c);
}

/// GSTR-1 table an outward supply belongs to.
enum OutwardType { b2b, b2cl, b2cs }

extension OutwardTypeLabel on OutwardType {
  String get label => switch (this) {
    OutwardType.b2b => 'B2B',
    OutwardType.b2cl => 'B2CL',
    OutwardType.b2cs => 'B2CS',
  };
}

/// B2CL limit: inter-state sale to an unregistered buyer above this invoice
/// value. ₹2,50,000 before 1 Aug 2024, ₹1,00,000 from then (Notification
/// 12/2024-CT).
Rational b2clLimit(DateTime date) => date.isBefore(DateTime(2024, 8)) ? di(250000) : di(100000);

OutwardType outwardType({
  required bool hasGstin,
  required bool interState,
  required Rational invoiceTotal,
  required DateTime date,
}) {
  if (hasGstin) return OutwardType.b2b;
  if (interState && invoiceTotal > b2clLimit(date)) return OutwardType.b2cl;
  return OutwardType.b2cs;
}

/// Running totals for one group (a rate, an HSN, a state…).
class TaxTotals {
  Rational qty = zero;
  Rational taxable = zero;
  Rational cgst = zero;
  Rational sgst = zero;
  Rational igst = zero;
  int count = 0;

  Rational get tax => cgst + sgst + igst;
  Rational get total => taxable + tax;

  /// Adds one row; pass negative values (or [sign] = −1) for returns.
  void add({Rational? qty, Rational? taxable, Rational? cgst, Rational? sgst, Rational? igst, int sign = 1}) {
    final s = di(sign);
    this.qty += (qty ?? zero) * s;
    this.taxable += (taxable ?? zero) * s;
    this.cgst += (cgst ?? zero) * s;
    this.sgst += (sgst ?? zero) * s;
    this.igst += (igst ?? zero) * s;
    count += sign;
  }

  void addAll(TaxTotals o) {
    qty += o.qty;
    taxable += o.taxable;
    cgst += o.cgst;
    sgst += o.sgst;
    igst += o.igst;
    count += o.count;
  }
}

/// Groups rows into [TaxTotals] by key, keeping keys in sorted order.
class TaxGroups<K extends Comparable<dynamic>> {
  final _m = <K, TaxTotals>{};
  TaxTotals operator [](K key) => _m.putIfAbsent(key, TaxTotals.new);
  List<(K, TaxTotals)> get sorted {
    final keys = _m.keys.toList()..sort();
    return [for (final k in keys) (k, _m[k]!)];
  }

  TaxTotals get total {
    final t = TaxTotals();
    for (final v in _m.values) {
      t.addAll(v);
    }
    return t;
  }

  bool get isEmpty => _m.isEmpty;
}

/// GST to pay for a period: output tax minus input credit, head by head is the
/// accountant's job (set-off order); this is the simple net estimate.
/// Negative = credit carried forward.
Rational netGstPayable(Rational outputTax, Rational inputCredit) => outputTax - inputCredit;
