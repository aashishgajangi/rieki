import 'dart:convert';

import 'package:rieki_core/rieki_core.dart';

import '../data/db.dart';
import '../data/reports_service.dart';
import '../data/store.dart';

/// Ledger names used in the Tally files. Owner-editable so they match the
/// accountant's existing ledgers. "{rate}" = GST rate (e.g. "Sales {rate}%").
class TallyLedgers {
  final Map<String, String> names;
  TallyLedgers([Map<String, String>? names]) : names = {...defaults, ...?names};

  static const defaults = {
    'sales': 'Sales',
    'purchase': 'Purchase',
    'outCgst': 'Output CGST',
    'outSgst': 'Output SGST',
    'outIgst': 'Output IGST',
    'inCgst': 'Input CGST',
    'inSgst': 'Input SGST',
    'inIgst': 'Input IGST',
    'roundOff': 'Round Off',
    'cash': 'Cash',
    'upi': 'Bank',
    'card': 'Bank',
    'bank': 'Bank',
    'walkIn': 'Cash Sales',
    'cashPurchase': 'Cash Purchases',
    'charges': 'Freight Inward',
  };

  static const labels = {
    'sales': 'Sales',
    'purchase': 'Purchases',
    'outCgst': 'Output CGST',
    'outSgst': 'Output SGST',
    'outIgst': 'Output IGST',
    'inCgst': 'Input CGST',
    'inSgst': 'Input SGST',
    'inIgst': 'Input IGST',
    'roundOff': 'Round off',
    'cash': 'Cash',
    'upi': 'UPI money goes to',
    'card': 'Card money goes to',
    'bank': 'Bank',
    'walkIn': 'Walk-in customers (party)',
    'cashPurchase': 'Purchases without supplier (party)',
    'charges': 'Freight / other charges on purchases',
  };

  String operator [](String k) {
    final v = names[k]?.trim() ?? '';
    return v.isEmpty ? defaults[k]! : v;
  }

  static TallyLedgers parse(String json) {
    if (json.trim().isEmpty) return TallyLedgers();
    try {
      final m = (jsonDecode(json) as Map).map((k, v) => MapEntry('$k', '$v'));
      return TallyLedgers(m);
    } catch (_) {
      return TallyLedgers();
    }
  }

  String toJson() => jsonEncode({
    for (final e in names.entries)
      if (e.value.trim().isNotEmpty && e.value.trim() != defaults[e.key]) e.key: e.value.trim(),
  });

  String mode(PayMode m) => this[m.name];
}

class TallyLedgerMaster {
  final String name;
  final String parent;
  final bool billWise;
  final String? gstin;
  final String? state;
  final String? registration; // Regular / Unregistered / Consumer
  final String? dutyHead; // Central Tax / State Tax / Integrated Tax
  TallyLedgerMaster(
    this.name,
    this.parent, {
    this.billWise = false,
    this.gstin,
    this.state,
    this.registration,
    this.dutyHead,
  });
}

/// Builds Tally vouchers and ledger masters for a period (docs R18).
class TallyExport {
  final RiekiStore store;
  final Period period;
  final TallyLedgers l;
  TallyExport(this.store, this.period, [TallyLedgers? ledgers])
    : l = ledgers ?? TallyLedgers.parse(store.business?.tallyLedgers ?? '');

  bool get regular => store.business?.gstScheme == GstScheme.regular;
  final _masters = <String, TallyLedgerMaster>{};

  void _ledger(TallyLedgerMaster m) => _masters.putIfAbsent(m.name, () => m);

  // Party ledger names: unique across customers and suppliers (Tally needs one
  // ledger per name; a customer and supplier with the same name get a suffix).
  late final Map<int, String> _customerNames = () {
    final used = <String>{l['walkIn'].toLowerCase(), l['cashPurchase'].toLowerCase()};
    final out = <int, String>{};
    for (final c in [...store.customers]..sort((a, b) => a.id.compareTo(b.id))) {
      var n = c.name.trim();
      if (used.contains(n.toLowerCase())) n = '$n (${c.phone.isNotEmpty ? c.phone : 'C${c.id}'})';
      used.add(n.toLowerCase());
      out[c.id] = n;
    }
    _used = used;
    return out;
  }();
  Set<String> _used = {};
  late final Map<int, String> _supplierNames = () {
    _customerNames; // customers first
    final out = <int, String>{};
    for (final s in [...store.suppliers]..sort((a, b) => a.id.compareTo(b.id))) {
      var n = s.name.trim();
      if (_used.contains(n.toLowerCase())) n = '$n (supplier)';
      if (_used.contains(n.toLowerCase())) n = '${s.name.trim()} (S${s.id})';
      _used.add(n.toLowerCase());
      out[s.id] = n;
    }
    return out;
  }();

  String? _stateName(String? code) => code == null || code.isEmpty ? null : gstStateByCode(code)?.name;

  String customerLedger(int? id) {
    if (id == null) {
      _ledger(TallyLedgerMaster(l['walkIn'], 'Sundry Debtors', registration: 'Consumer'));
      return l['walkIn'];
    }
    final c = store.customers.firstWhere((x) => x.id == id);
    final name = _customerNames[id]!;
    final g = (c.gstin ?? '').trim();
    _ledger(
      TallyLedgerMaster(
        name,
        'Sundry Debtors',
        billWise: true,
        gstin: g.isEmpty ? null : g,
        state: _stateName(c.stateCode),
        registration: g.isNotEmpty ? 'Regular' : (c.type == CustomerType.business ? 'Unregistered' : 'Consumer'),
      ),
    );
    return name;
  }

  String supplierLedger(int? id) {
    if (id == null) {
      _ledger(TallyLedgerMaster(l['cashPurchase'], 'Sundry Creditors', registration: 'Unregistered'));
      return l['cashPurchase'];
    }
    final s = store.suppliers.firstWhere((x) => x.id == id);
    final name = _supplierNames[id]!;
    final g = (s.gstin ?? '').trim();
    _ledger(
      TallyLedgerMaster(
        name,
        'Sundry Creditors',
        billWise: true,
        gstin: g.isEmpty ? null : g,
        state: _stateName(s.stateCode),
        registration: g.isNotEmpty ? 'Regular' : 'Unregistered',
      ),
    );
    return name;
  }

  bool _billWise(String ledger) => _masters[ledger]?.billWise ?? false;

  String _ml(String key, String parent, {Rational? rate, String? duty}) {
    final n = rate == null ? l[key] : ledgerName(l[key], rate);
    _ledger(TallyLedgerMaster(n, parent, dutyHead: duty));
    return n;
  }

  String sales(Rational rate) => _ml('sales', 'Sales Accounts', rate: rate);
  String purchase(Rational rate) => _ml('purchase', 'Purchase Accounts', rate: rate);
  String outC(Rational rate) => _ml('outCgst', 'Duties & Taxes', rate: rate / di(2), duty: 'Central Tax');
  String outS(Rational rate) => _ml('outSgst', 'Duties & Taxes', rate: rate / di(2), duty: 'State Tax');
  String outI(Rational rate) => _ml('outIgst', 'Duties & Taxes', rate: rate, duty: 'Integrated Tax');
  String inC(Rational rate) => _ml('inCgst', 'Duties & Taxes', rate: rate / di(2), duty: 'Central Tax');
  String inS(Rational rate) => _ml('inSgst', 'Duties & Taxes', rate: rate / di(2), duty: 'State Tax');
  String inI(Rational rate) => _ml('inIgst', 'Duties & Taxes', rate: rate, duty: 'Integrated Tax');
  String get roundOff => _ml('roundOff', 'Indirect Expenses');
  String get charges => _ml('charges', 'Direct Expenses');
  String modeLedger(PayMode m) {
    final n = l.mode(m);
    _ledger(TallyLedgerMaster(n, m == PayMode.cash ? 'Cash-in-Hand' : 'Bank Accounts'));
    return n;
  }

  String expenseLedger(ExpenseRow e) {
    _ledger(TallyLedgerMaster(e.category, e.kind == ExpenseKind.expense ? 'Indirect Expenses' : 'Fixed Assets'));
    return e.category;
  }

  static String billNoOf(PurchaseBillRow b) => b.billNo.trim().isEmpty ? 'Bill ${b.id}' : b.billNo.trim();

  /// Party line with a bill reference only when the party ledger is bill-wise.
  void _party(AccountingVoucher v, Rational amount, String ref, BillRefType type) {
    if (_billWise(v.party)) {
      v.partyLine(amount, billRef: type == BillRefType.onAccount ? null : ref, billType: type);
    } else {
      v.partyLine(amount);
    }
  }

  List<AccountingVoucher>? _vouchers;

  /// All vouchers in the period, by date then kind. Every voucher is balanced.
  List<AccountingVoucher> vouchers() => _vouchers ??= _build();

  List<AccountingVoucher> _build() {
    final out = <AccountingVoucher>[];
    SaleRow? saleById(int id) => store.sales.where((s) => s.id == id).firstOrNull;

    // Sales (cancelled invoices are left out)
    for (final s in store.sales.where((s) => !s.cancelled && period.contains(s.date))) {
      final party = customerLedger(s.customerId);
      final v = AccountingVoucher(
        type: 'Sales',
        date: s.date,
        number: s.invoiceNo,
        id: 'sale-${s.id}',
        party: party,
        narration: 'Invoice ${s.invoiceNo}${s.channelName.isEmpty ? '' : ' · ${s.channelName}'}',
        extra: {
          if ((s.customerGstin ?? '').isNotEmpty) 'PARTYGSTIN': s.customerGstin!,
          if (_stateName(s.placeOfSupply) != null) 'PLACEOFSUPPLY': _stateName(s.placeOfSupply)!,
          if (_stateName(s.placeOfSupply) != null) 'STATENAME': _stateName(s.placeOfSupply)!,
        },
      );
      for (final ln in store.saleLines.where((x) => x.saleId == s.id)) {
        v.credit(sales(ln.gstRate), ln.taxable);
        if (ln.cgst != zero) v.credit(outC(ln.gstRate), ln.cgst);
        if (ln.sgst != zero) v.credit(outS(ln.gstRate), ln.sgst);
        if (ln.igst != zero) v.credit(outI(ln.gstRate), ln.igst);
      }
      _party(v, s.total, s.invoiceNo, BillRefType.newRef);
      v.finish(roundOff);
      out.add(v);
    }

    // Credit notes (sales returns): reverse sales and tax, credit the party.
    for (final c in store.creditNotes.where((c) => period.contains(c.date))) {
      final s = saleById(c.saleId);
      final party = customerLedger(s?.customerId);
      final v = AccountingVoucher(
        type: 'Credit Note',
        date: c.date,
        number: c.noteNo,
        id: 'cn-${c.id}',
        party: party,
        reference: s?.invoiceNo ?? '',
        narration: 'Return against ${s?.invoiceNo ?? '?'}${c.reason.isEmpty ? '' : ' · ${c.reason}'}',
        extra: {if ((s?.customerGstin ?? '').isNotEmpty) 'PARTYGSTIN': s!.customerGstin!},
      );
      for (final ln in store.creditNoteLines.where((x) => x.noteId == c.id)) {
        final rate = store.saleLines.where((x) => x.id == ln.saleLineId).firstOrNull?.gstRate ?? zero;
        v.debit(sales(rate), ln.taxable);
        if (ln.cgst != zero) v.debit(outC(rate), ln.cgst);
        if (ln.sgst != zero) v.debit(outS(rate), ln.sgst);
        if (ln.igst != zero) v.debit(outI(rate), ln.igst);
      }
      _party(v, -c.total, s?.invoiceNo ?? c.noteNo, BillRefType.against);
      v.finish(roundOff);
      out.add(v);
      // Money paid back: a payment against the same invoice.
      if (c.refundMode != null) {
        final p = AccountingVoucher(
          type: 'Payment',
          date: c.date,
          number: 'REF-${c.noteNo}',
          id: 'cnref-${c.id}',
          party: party,
          narration: 'Refund for ${c.noteNo}',
        );
        p.credit(modeLedger(c.refundMode!), c.total);
        _party(p, c.total, s?.invoiceNo ?? c.noteNo, BillRefType.against);
        p.finish(roundOff);
        out.add(p);
      }
    }

    // Purchases: claimable GST to input ledgers; anything else joins cost.
    for (final b in store.purchaseBills.where((b) => !b.reversed && period.contains(b.billDate))) {
      final party = supplierLedger(b.supplierId);
      final sup = b.supplierId == null ? null : store.suppliers.where((x) => x.id == b.supplierId).firstOrNull;
      final v = AccountingVoucher(
        type: 'Purchase',
        date: b.billDate,
        number: billNoOf(b),
        id: 'bill-${b.id}',
        party: party,
        reference: billNoOf(b),
        narration: 'Supplier bill ${billNoOf(b)}${b.irn == null ? '' : ' · IRN ${b.irn}'}',
        extra: {
          if ((sup?.gstin ?? '').isNotEmpty) 'PARTYGSTIN': sup!.gstin!,
          if (_stateName(sup?.stateCode) != null) 'STATENAME': _stateName(sup?.stateCode)!,
        },
      );
      _purchaseLines(v, b, store.purchaseLines.where((x) => x.billId == b.id).map((x) => (x, x.taxable, x.gst)));
      if (b.charges != zero) v.debit(charges, b.charges);
      _party(v, -b.payable, billNoOf(b), BillRefType.newRef);
      v.finish(roundOff);
      out.add(v);
    }

    // Debit notes (returns to suppliers)
    for (final n in store.debitNotes.where((n) => period.contains(n.date))) {
      final b = store.purchaseBills.where((x) => x.id == n.billId).firstOrNull;
      final party = supplierLedger(n.supplierId);
      final v = AccountingVoucher(
        type: 'Debit Note',
        date: n.date,
        number: n.noteNo,
        id: 'dn-${n.id}',
        party: party,
        reference: b == null ? '' : billNoOf(b),
        narration: 'Return against ${b == null ? '?' : billNoOf(b)}${n.reason.isEmpty ? '' : ' · ${n.reason}'}',
      );
      final lines = store.debitNoteLines.where((x) => x.noteId == n.id);
      _purchaseLines(v, b, [
        for (final x in lines)
          if (store.purchaseLines.where((p) => p.id == x.billLineId).firstOrNull case final p?) (p, x.taxable, x.gst),
      ], sign: -1);
      final total = roundMoney(n.total);
      _party(v, total, b == null ? n.noteNo : billNoOf(b), BillRefType.against);
      v.finish(roundOff);
      out.add(v);
      if (n.settlement != 'adjust') {
        final r = AccountingVoucher(
          type: 'Receipt',
          date: n.date,
          number: 'DNR-${n.noteNo}',
          id: 'dnref-${n.id}',
          party: party,
          narration: 'Refund from supplier for ${n.noteNo}',
        );
        r.debit(modeLedger(PayMode.cash), total);
        _party(r, -total, b == null ? n.noteNo : billNoOf(b), BillRefType.against);
        r.finish(roundOff);
        out.add(r);
      }
    }

    // Money received
    for (final p in store.payments.where((p) => !p.cancelled && period.contains(p.date))) {
      final s = p.saleId == null ? null : saleById(p.saleId!);
      final party = customerLedger(s != null ? s.customerId : p.customerId);
      final v = AccountingVoucher(
        type: 'Receipt',
        date: p.date,
        number: 'RCPT-${p.id}',
        id: 'pay-${p.id}',
        party: party,
        narration: [if (s != null) 'Against ${s.invoiceNo}', if (p.note.isNotEmpty) p.note].join(' · '),
      );
      v.debit(modeLedger(p.mode), p.amount);
      _party(v, -p.amount, s?.invoiceNo ?? '', s == null ? BillRefType.onAccount : BillRefType.against);
      v.finish(roundOff);
      out.add(v);
    }

    // Money paid to suppliers
    for (final p in store.supplierPayments.where((p) => !p.cancelled && period.contains(p.date))) {
      final b = p.billId == null ? null : store.purchaseBills.where((x) => x.id == p.billId).firstOrNull;
      final party = supplierLedger(p.supplierId);
      final v = AccountingVoucher(
        type: 'Payment',
        date: p.date,
        number: 'PAY-${p.id}',
        id: 'spay-${p.id}',
        party: party,
        narration: [if (b != null) 'Against ${billNoOf(b)}', if (p.note.isNotEmpty) p.note].join(' · '),
      );
      v.credit(modeLedger(p.mode), p.amount);
      _party(v, p.amount, b == null ? '' : billNoOf(b), b == null ? BillRefType.onAccount : BillRefType.against);
      v.finish(roundOff);
      out.add(v);
    }

    // Expenses and investments (no party)
    for (final e in store.expenses.where((e) => !e.removed && period.contains(e.date))) {
      final v = AccountingVoucher(
        type: 'Payment',
        date: e.date,
        number: 'EXP-${e.id}',
        id: 'exp-${e.id}',
        party: '',
        narration: [e.category, if (e.note.isNotEmpty) e.note].join(' · '),
      );
      v.debit(expenseLedger(e), e.amount);
      v.credit(modeLedger(e.mode), e.amount);
      v.finish(roundOff);
      out.add(v);
    }

    const order = ['Sales', 'Credit Note', 'Purchase', 'Debit Note', 'Receipt', 'Payment'];
    // Day, kind, time, number (Dart's sort is not stable).
    final pos = {for (final (k, v) in out.indexed) v: k};
    out.sort((a, b) {
      final d = DateTime(
        a.date.year,
        a.date.month,
        a.date.day,
      ).compareTo(DateTime(b.date.year, b.date.month, b.date.day));
      if (d != 0) return d;
      final t = order.indexOf(a.type).compareTo(order.indexOf(b.type));
      if (t != 0) return t;
      final c = a.date.compareTo(b.date);
      if (c != 0) return c;
      final n = a.number.compareTo(b.number);
      return n != 0 ? n : pos[a]!.compareTo(pos[b]!);
    });
    return out;
  }

  /// Purchase-side lines: claimable GST (regular scheme, ITC-eligible line)
  /// goes to input tax ledgers, split CGST/SGST per rate; other GST is cost.
  void _purchaseLines(
    AccountingVoucher v,
    PurchaseBillRow? b,
    Iterable<(PurchaseLineRow, Rational taxable, Rational gst)> lines, {
    int sign = 1,
  }) {
    final s = di(sign);
    final inter = b?.interState ?? false;
    final claimLines = <(Rational, Rational)>[];
    for (final (ln, taxable, gst) in lines) {
      final claimable = regular && ln.itcEligible;
      v.debit(purchase(ln.gstRate), (taxable + (claimable ? zero : gst)) * s);
      if (claimable && gst != zero) claimLines.add((ln.gstRate, gst));
    }
    for (final e in claimableByRate(claimLines).entries) {
      if (inter) {
        v.debit(inI(e.key), e.value * s);
      } else {
        final (c, sg) = splitCgstSgst(e.value);
        v.debit(inC(e.key), c * s);
        v.debit(inS(e.key), sg * s);
      }
    }
  }

  List<TallyLedgerMaster> masters() {
    vouchers();
    return _masters.values.toList();
  }

  // ---------- XML ----------

  static String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;')
      .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

  static String _date(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  static String _envelope(String report, String body) =>
      '<ENVELOPE>\n<HEADER>\n<TALLYREQUEST>Import Data</TALLYREQUEST>\n</HEADER>\n<BODY>\n<IMPORTDATA>\n'
      '<REQUESTDESC>\n<REPORTNAME>$report</REPORTNAME>\n</REQUESTDESC>\n<REQUESTDATA>\n$body</REQUESTDATA>\n'
      '</IMPORTDATA>\n</BODY>\n</ENVELOPE>\n';

  String mastersXml() {
    final b = StringBuffer();
    for (final m in masters()) {
      b.write('<TALLYMESSAGE xmlns:UDF="TallyUDF">\n<LEDGER NAME="${esc(m.name)}">\n');
      b.write('<NAME.LIST>\n<NAME>${esc(m.name)}</NAME>\n</NAME.LIST>\n');
      b.write('<PARENT>${esc(m.parent)}</PARENT>\n');
      b.write('<ISBILLWISEON>${m.billWise ? 'Yes' : 'No'}</ISBILLWISEON>\n');
      if (m.dutyHead != null) {
        b.write('<TAXTYPE>GST</TAXTYPE>\n<GSTDUTYHEAD>${m.dutyHead}</GSTDUTYHEAD>\n');
      }
      if (m.registration != null) {
        b.write('<COUNTRYNAME>India</COUNTRYNAME>\n');
        b.write('<GSTREGISTRATIONTYPE>${m.registration}</GSTREGISTRATIONTYPE>\n');
      }
      if (m.state != null) b.write('<LEDSTATENAME>${esc(m.state!)}</LEDSTATENAME>\n');
      if (m.gstin != null) b.write('<PARTYGSTIN>${esc(m.gstin!)}</PARTYGSTIN>\n');
      b.write('</LEDGER>\n</TALLYMESSAGE>\n');
    }
    return _envelope('All Masters', b.toString());
  }

  String vouchersXml() {
    final b = StringBuffer();
    final bizId = store.business?.gstin ?? store.business?.name ?? 'rieki';
    for (final v in vouchers()) {
      b.write('<TALLYMESSAGE xmlns:UDF="TallyUDF">\n');
      b.write(
        '<VOUCHER REMOTEID="${esc('rieki-$bizId-${v.id}')}" VCHTYPE="${esc(v.type)}" ACTION="Create" '
        'OBJVIEW="Accounting Voucher View">\n',
      );
      b.write('<DATE>${_date(v.date)}</DATE>\n');
      b.write('<VOUCHERTYPENAME>${esc(v.type)}</VOUCHERTYPENAME>\n');
      b.write('<VOUCHERNUMBER>${esc(v.number)}</VOUCHERNUMBER>\n');
      if (v.reference.isNotEmpty) {
        b.write('<REFERENCE>${esc(v.reference)}</REFERENCE>\n<REFERENCEDATE>${_date(v.date)}</REFERENCEDATE>\n');
      }
      if (v.party.isNotEmpty) b.write('<PARTYLEDGERNAME>${esc(v.party)}</PARTYLEDGERNAME>\n');
      for (final e in v.extra.entries) {
        b.write('<${e.key}>${esc(e.value)}</${e.key}>\n');
      }
      if (v.narration.isNotEmpty) b.write('<NARRATION>${esc(v.narration)}</NARRATION>\n');
      b.write('<PERSISTEDVIEW>Accounting Voucher View</PERSISTEDVIEW>\n<ISINVOICE>No</ISINVOICE>\n');
      for (final e in v.entries) {
        // Tally: debit = deemed positive with a negative amount; credit = positive.
        final amt = fixed(-e.amount, 2);
        b.write('<ALLLEDGERENTRIES.LIST>\n<LEDGERNAME>${esc(e.ledger)}</LEDGERNAME>\n');
        b.write('<ISDEEMEDPOSITIVE>${e.isDebit ? 'Yes' : 'No'}</ISDEEMEDPOSITIVE>\n');
        if (e.isParty) b.write('<ISPARTYLEDGER>Yes</ISPARTYLEDGER>\n');
        b.write('<AMOUNT>$amt</AMOUNT>\n');
        if (e.billType != null) {
          final type = switch (e.billType!) {
            BillRefType.newRef => 'New Ref',
            BillRefType.against => 'Agst Ref',
            BillRefType.onAccount => 'On Account',
          };
          b.write('<BILLALLOCATIONS.LIST>\n');
          if (e.billRef != null) b.write('<NAME>${esc(e.billRef!)}</NAME>\n');
          b.write('<BILLTYPE>$type</BILLTYPE>\n<AMOUNT>$amt</AMOUNT>\n</BILLALLOCATIONS.LIST>\n');
        }
        b.write('</ALLLEDGERENTRIES.LIST>\n');
      }
      b.write('</VOUCHER>\n</TALLYMESSAGE>\n');
    }
    return _envelope('Vouchers', b.toString());
  }
}
