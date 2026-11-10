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

/// Bill-wise reference on a party line (Tally "bill allocations").
enum BillRefType { newRef, against, onAccount }

/// One ledger line of an accounting voucher. Positive = debit, negative = credit.
class VoucherEntry {
  final String ledger;
  Rational amount;
  final bool isParty;
  final String? billRef;
  final BillRefType? billType;
  VoucherEntry(this.ledger, this.amount, {this.isParty = false, this.billRef, this.billType});
  bool get isDebit => amount > zero;
}

/// A double-entry voucher for export to accounting software (docs R18).
class AccountingVoucher {
  /// Sales, Purchase, Credit Note, Debit Note, Receipt or Payment.
  final String type;
  final DateTime date;
  final String number;
  final String id; // stable id, e.g. "sale-12"
  final String party;
  final String reference;
  final String narration;
  final Map<String, String> extra; // e.g. party GSTIN, place of supply
  final List<VoucherEntry> entries = [];
  Rational roundOff = zero;

  AccountingVoucher({
    required this.type,
    required this.date,
    required this.number,
    required this.id,
    required this.party,
    this.reference = '',
    this.narration = '',
    this.extra = const {},
  });

  void debit(String ledger, Rational amount) => entries.add(VoucherEntry(ledger, amount));
  void credit(String ledger, Rational amount) => entries.add(VoucherEntry(ledger, -amount));

  /// Party line (always first). [amount] positive = party is debited.
  void partyLine(Rational amount, {String? billRef, BillRefType? billType}) =>
      entries.insert(0, VoucherEntry(party, amount, isParty: true, billRef: billRef, billType: billType));

  /// Merges lines of the same ledger (first-seen order), rounds each to paise,
  /// drops zero lines and posts the remaining difference to [roundOffLedger].
  /// Party lines are kept as given (already in paise).
  void finish(String roundOffLedger) {
    final merged = <String, VoucherEntry>{};
    final out = <VoucherEntry>[];
    for (final e in entries) {
      if (e.isParty) {
        out.add(VoucherEntry(e.ledger, roundMoney(e.amount), isParty: true, billRef: e.billRef, billType: e.billType));
        continue;
      }
      final m = merged[e.ledger];
      if (m == null) {
        final c = VoucherEntry(e.ledger, e.amount);
        merged[e.ledger] = c;
        out.add(c);
      } else {
        m.amount += e.amount;
      }
    }
    for (final e in out) {
      e.amount = roundMoney(e.amount);
    }
    out.removeWhere((e) => !e.isParty && e.amount == zero);
    final diff = -sumOf(out.map((e) => e.amount));
    roundOff = diff;
    if (diff != zero) {
      final r = out.where((e) => !e.isParty && e.ledger == roundOffLedger).firstOrNull;
      if (r != null) {
        r.amount += diff;
        if (r.amount == zero) out.remove(r);
      } else {
        out.add(VoucherEntry(roundOffLedger, diff));
      }
    }
    entries
      ..clear()
      ..addAll(out);
  }

  Rational get debits => sumOf(entries.where((e) => e.amount > zero).map((e) => e.amount));
  Rational get credits => -sumOf(entries.where((e) => e.amount < zero).map((e) => e.amount));
  bool get balanced => debits == credits;
}

/// Fills a ledger-name template: "{rate}" becomes the rate without trailing
/// zeros ("Sales {rate}%" → "Sales 5%", "Output CGST {rate}%" → "… 2.5%").
String ledgerName(String template, Rational rate) {
  if (!template.contains('{rate}')) return template;
  final s = fixed(roundTo(rate, 3), 3).replaceFirst(RegExp(r'\.?0+$'), '');
  return template.replaceAll('{rate}', s);
}

/// Input tax credit on one bill or note: claimable GST grouped by rate, each
/// group rounded to paise (docs R17). Same figure in Excel and Tally.
Map<Rational, Rational> claimableByRate(Iterable<(Rational rate, Rational gst)> lines) {
  final m = <Rational, Rational>{};
  for (final (r, g) in lines) {
    m[r] = (m[r] ?? zero) + g;
  }
  return {for (final e in m.entries) e.key: roundMoney(e.value)};
}

/// A regular GST business's position for a period: GST collected on sales
/// ([output]) less the input tax credit from purchases ([credit]). What is
/// left is paid with the return; extra credit is not lost — it carries
/// forward to the next return.
class GstPosition {
  final Rational output;
  final Rational credit;
  const GstPosition(this.output, this.credit);

  Rational get payable => output > credit ? output - credit : zero;
  Rational get carryForward => credit > output ? credit - output : zero;
}
