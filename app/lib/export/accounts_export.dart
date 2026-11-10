import 'package:rieki_core/rieki_core.dart';

import '../data/db.dart';
import '../data/reports_service.dart';
import '../data/stock_service.dart';
import '../data/store.dart';
import '../features/reports/stock_report_screen.dart' show flowLabel, movementSource;
import '../features/stock/stock_screen.dart' show movementLabel;
import 'xlsx.dart';

/// Builds the accountant pack for a period (docs R17): registers, GST summary
/// (GSTR-1 / GSTR-3B shaped), P&L, cash movements and closing stock.
///
/// Every money cell is rounded to paise per row; every total is the sum of the
/// rows shown, so all sheets tie out with each other.
class AccountsExport {
  final RiekiStore store;
  final Period period;
  AccountsExport(this.store, this.period);

  BusinessRow get biz => store.business!;
  bool get regular => biz.gstScheme == GstScheme.regular;

  String stateText(String? code) {
    if (code == null || code.isEmpty) return '';
    final s = gstStateByCode(code);
    return s == null ? code : '$code-${s.name}';
  }

  static String payModeText(PayMode m) => switch (m) {
    PayMode.cash => 'Cash',
    PayMode.upi => 'UPI',
    PayMode.card => 'Card',
    PayMode.bank => 'Bank',
  };

  // ---- data in the period ----

  List<SaleRow> get salesAll =>
      store.sales.where((s) => period.contains(s.date)).toList()..sort((a, b) => _byDateThen(a.date, b.date, a.id, b.id));
  List<SaleRow> get sales => salesAll.where((s) => !s.cancelled).toList();
  List<CreditNoteRow> get creditNotes =>
      store.creditNotes.where((c) => period.contains(c.date)).toList()..sort((a, b) => _byDateThen(a.date, b.date, a.id, b.id));
  List<PurchaseBillRow> get bills =>
      store.purchaseBills.where((b) => !b.reversed && period.contains(b.billDate)).toList()
        ..sort((a, b) => _byDateThen(a.billDate, b.billDate, a.id, b.id));
  List<DebitNoteRow> get debitNotes =>
      store.debitNotes.where((n) => period.contains(n.date)).toList()..sort((a, b) => _byDateThen(a.date, b.date, a.id, b.id));

  static int _byDateThen(DateTime a, DateTime b, int ia, int ib) {
    final c = a.compareTo(b);
    return c != 0 ? c : ia.compareTo(ib);
  }

  SaleRow? sale(int id) => store.sales.where((s) => s.id == id).firstOrNull;
  PurchaseBillRow? bill(int id) => store.purchaseBills.where((b) => b.id == id).firstOrNull;
  String supplierName(int? id) => id == null ? 'Cash purchase' : store.suppliers.where((s) => s.id == id).firstOrNull?.name ?? '?';
  SupplierRow? supplier(int? id) => id == null ? null : store.suppliers.where((s) => s.id == id).firstOrNull;
  String customerName(int? id) => id == null ? '' : store.customers.where((c) => c.id == id).firstOrNull?.name ?? '?';

  OutwardType typeOf(SaleRow s) =>
      outwardType(hasGstin: (s.customerGstin ?? '').isNotEmpty, interState: s.interState, invoiceTotal: s.total, date: s.date);

  /// Purchase GST for one bill, split CGST/SGST or IGST, rounded (R17).
  ({Rational taxable, Rational cgst, Rational sgst, Rational igst, Rational gst, Rational itc}) billTax(PurchaseBillRow b) {
    final gst = roundMoney(b.gst);
    final (c, s) = b.interState ? (zero, zero) : splitCgstSgst(gst);
    final eligible = regular
        ? sumOf(
            claimableByRate([for (final l in store.purchaseLines.where((l) => l.billId == b.id && l.itcEligible)) (l.gstRate, l.gst)])
                .values,
          )
        : zero;
    return (taxable: roundMoney(b.taxable), cgst: c, sgst: s, igst: b.interState ? gst : zero, gst: gst, itc: eligible);
  }

  ({Rational taxable, Rational cgst, Rational sgst, Rational igst, Rational gst, Rational itc}) debitTax(DebitNoteRow n) {
    final inter = bill(n.billId)?.interState ?? false;
    final gst = roundMoney(n.gst);
    final (c, s) = inter ? (zero, zero) : splitCgstSgst(gst);
    final eligible = regular
        ? sumOf(
            claimableByRate([
              for (final l in store.debitNoteLines.where((l) => l.noteId == n.id))
                if (store.purchaseLines.where((p) => p.id == l.billLineId).firstOrNull case final p?)
                  if (p.itcEligible) (p.gstRate, l.gst),
            ]).values,
          )
        : zero;
    return (taxable: roundMoney(n.taxable), cgst: c, sgst: s, igst: inter ? gst : zero, gst: gst, itc: eligible);
  }

  // ---- totals shared by Summary, PDF and tests ----

  /// Output tax net of credit notes (per sheet rows, already in paise).
  TaxTotals get outward {
    final t = TaxTotals();
    for (final s in sales) {
      t.add(taxable: s.taxable, cgst: s.cgst, sgst: s.sgst, igst: s.igst);
    }
    for (final c in creditNotes) {
      t.add(taxable: c.taxable, cgst: c.cgst, sgst: c.sgst, igst: c.igst, sign: -1);
    }
    return t;
  }

  /// Input tax on purchases net of debit notes; qty field unused.
  ({TaxTotals tax, Rational itc}) get inward {
    final t = TaxTotals();
    var itc = zero;
    for (final b in bills) {
      final x = billTax(b);
      t.add(taxable: x.taxable, cgst: x.cgst, sgst: x.sgst, igst: x.igst);
      itc += x.itc;
    }
    for (final n in debitNotes) {
      final x = debitTax(n);
      t.add(taxable: x.taxable, cgst: x.cgst, sgst: x.sgst, igst: x.igst, sign: -1);
      itc -= x.itc;
    }
    return (tax: t, itc: itc);
  }

  /// Rate-wise outward supplies from invoice lines, net of returns.
  TaxGroups<Rational> get byRate {
    final g = TaxGroups<Rational>();
    final ids = {for (final s in sales) s.id};
    for (final l in store.saleLines.where((l) => ids.contains(l.saleId))) {
      g[l.gstRate].add(taxable: l.taxable, cgst: l.cgst, sgst: l.sgst, igst: l.igst);
    }
    for (final c in creditNotes) {
      for (final l in store.creditNoteLines.where((l) => l.noteId == c.id)) {
        final rate = store.saleLines.where((s) => s.id == l.saleLineId).firstOrNull?.gstRate ?? zero;
        g[rate].add(taxable: l.taxable, cgst: l.cgst, sgst: l.sgst, igst: l.igst, sign: -1);
      }
    }
    return g;
  }

  TaxGroups<String> get byType {
    final g = TaxGroups<String>();
    for (final s in sales) {
      g[typeOf(s).label].add(taxable: s.taxable, cgst: s.cgst, sgst: s.sgst, igst: s.igst);
    }
    for (final c in creditNotes) {
      final s = sale(c.saleId);
      final k = s == null ? OutwardType.b2cs.label : typeOf(s).label;
      g[k].add(taxable: c.taxable, cgst: c.cgst, sgst: c.sgst, igst: c.igst, sign: -1);
    }
    return g;
  }

  /// GSTR-1 table 7: B2C (small) by place of supply and rate, net of returns.
  TaxGroups<String> get b2csByStateRate {
    final g = TaxGroups<String>();
    String key(String pos, Rational rate) => '${stateText(pos)}|${fixed(rate, 2).padLeft(6, '0')}';
    for (final s in sales.where((s) => typeOf(s) == OutwardType.b2cs)) {
      for (final l in store.saleLines.where((l) => l.saleId == s.id)) {
        g[key(s.placeOfSupply, l.gstRate)].add(taxable: l.taxable, cgst: l.cgst, sgst: l.sgst, igst: l.igst);
      }
    }
    for (final c in creditNotes) {
      final s = sale(c.saleId);
      if (s == null || typeOf(s) != OutwardType.b2cs) continue;
      for (final l in store.creditNoteLines.where((l) => l.noteId == c.id)) {
        final rate = store.saleLines.where((x) => x.id == l.saleLineId).firstOrNull?.gstRate ?? zero;
        g[key(s.placeOfSupply, rate)].add(taxable: l.taxable, cgst: l.cgst, sgst: l.sgst, igst: l.igst, sign: -1);
      }
    }
    return g;
  }

  /// HSN summary (GSTR-1 table 12): HSN + unit + rate, quantity in stock unit.
  (TaxGroups<String>, Map<String, String>) get byHsn {
    final g = TaxGroups<String>();
    final names = <String, Set<String>>{};
    String key(String hsn, ItemRow? it, Rational rate) =>
        '${hsn.isEmpty ? '(no HSN)' : hsn}|${it?.stockUnit ?? ''}|${fixed(rate, 2).padLeft(6, '0')}';
    final ids = {for (final s in sales) s.id};
    for (final l in store.saleLines.where((l) => ids.contains(l.saleId))) {
      final it = store.item(l.itemId);
      final k = key(l.hsn, it, l.gstRate);
      g[k].add(qty: l.stockQty, taxable: l.taxable, cgst: l.cgst, sgst: l.sgst, igst: l.igst);
      names.putIfAbsent(k, () => {}).add(it?.name ?? '?');
    }
    for (final c in creditNotes) {
      for (final l in store.creditNoteLines.where((l) => l.noteId == c.id)) {
        final sl = store.saleLines.where((s) => s.id == l.saleLineId).firstOrNull;
        final it = store.item(l.itemId);
        final k = key(sl?.hsn ?? '', it, sl?.gstRate ?? zero);
        g[k].add(qty: l.stockQty, taxable: l.taxable, cgst: l.cgst, sgst: l.sgst, igst: l.igst, sign: -1);
        names.putIfAbsent(k, () => {}).add(it?.name ?? '?');
      }
    }
    return (g, {for (final e in names.entries) e.key: (e.value.toList()..sort()).join(', ')});
  }

  /// Closing stock at cost at the end of the period (from the ledger).
  List<(ItemRow, Rational qty, Rational value)> get closingStock {
    final q = <int, Rational>{};
    final v = <int, Rational>{};
    for (final m in store.movements.where((m) => m.at.isBefore(period.end))) {
      q[m.itemId] = (q[m.itemId] ?? zero) + m.qty;
      v[m.itemId] = (v[m.itemId] ?? zero) + m.value;
    }
    final out = <(ItemRow, Rational, Rational)>[];
    for (final id in q.keys) {
      final it = store.item(id);
      if (it == null) continue;
      if (q[id] == zero && roundMoney(v[id]!) == zero) continue;
      out.add((it, q[id]!, v[id]!));
    }
    out.sort((a, b) => a.$1.name.toLowerCase().compareTo(b.$1.name.toLowerCase()));
    return out;
  }

  /// Closing stock value per stock class (each item rounded, as in the sheet).
  List<(StockClass, Rational)> get closingByClass => [
    for (final c in StockClass.values)
      if (closingStock.where((e) => store.stockClassOfItem(e.$1) == c).toList() case final rows when rows.isNotEmpty)
        (c, sumOf(rows.map((e) => roundMoney(e.$3)))),
  ];

  List<ExpenseRow> get expenses =>
      store.expenses.where((e) => !e.removed && period.contains(e.date)).toList()..sort((a, b) => _byDateThen(a.date, b.date, a.id, b.id));
  List<PaymentRow> get received =>
      store.payments.where((p) => !p.cancelled && period.contains(p.date)).toList()
        ..sort((a, b) => _byDateThen(a.date, b.date, a.id, b.id));
  List<SupplierPaymentRow> get paid =>
      store.supplierPayments.where((p) => !p.cancelled && period.contains(p.date)).toList()
        ..sort((a, b) => _byDateThen(a.date, b.date, a.id, b.id));

  ProfitAndLoss get pnl => store.reports.pnl(period);

  static String plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : (many ?? '${one}s')}';

  String get countsText {
    final cancelled = salesAll.length - sales.length;
    return [
      plural(salesAll.length, 'invoice') + (cancelled > 0 ? ' ($cancelled cancelled)' : ''),
      plural(creditNotes.length, 'credit note'),
      plural(bills.length, 'purchase bill'),
      plural(debitNotes.length, 'debit note'),
      plural(expenses.length, 'expense'),
    ].join(' · ');
  }

  // ---- sheets ----

  List<Sheet> sheets() => [
    _summary(),
    _pnl(),
    _sales(),
    _saleItems(),
    _creditNotes(),
    _purchases(),
    _debitNotes(),
    _gst(),
    _expenses(),
    _received(),
    _paid(),
    _stock(),
    _days(),
    _stockFlow(),
    _stockMoves(),
  ];

  String get periodText => '${_d(period.start)} to ${_d(period.end.subtract(const Duration(days: 1)))}';
  static String _d(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  void _head(Sheet s, String title) {
    s.title('${biz.name} — $title');
    s.note(
      '${(biz.gstin ?? '').isEmpty ? 'No GSTIN' : 'GSTIN ${biz.gstin}'} · ${stateText(biz.stateCode)} · '
      'Period $periodText · Amounts in ₹',
    );
    s.gap();
  }

  Sheet _summary() {
    final s = Sheet('Summary', [34, 18]);
    _head(s, 'Summary for the accountant');
    final p = pnl;
    final out = outward;
    final inw = inward;
    final net = netGstPayable(out.tax, inw.itc);
    s.header(['', 'Amount']);
    s.row([t('Sales, before GST (net of returns)'), money(out.taxable)]);
    s.row([t('GST collected on sales (net)'), money(out.tax)]);
    s.row([t('Purchases, before GST (net of supplier returns)'), money(inw.tax.taxable)]);
    s.row([t('GST paid on purchases (net)'), money(inw.tax.tax)]);
    s.row([t('Input tax credit claimable'), money(inw.itc)]);
    s.row([t(net >= zero ? 'GST to pay (estimate)' : 'GST credit carried forward (estimate)'), money(net.abs(), bold: true)]);
    s.gap();
    s.row([t('Gross profit'), money(p.grossProfit)]);
    s.row([t('Expenses'), money(p.totalExpenses)]);
    s.row([b('Net profit'), money(p.netProfit, bold: true)]);
    s.row([t('Closing stock at cost'), money(sumOf(closingStock.map((e) => roundMoney(e.$3))))]);
    for (final (c, v) in closingByClass) {
      s.row([t('   ${stockClassLabel[c]}'), money(v)]);
    }
    s.gap();
    s.row([t('Sales invoices'), Cell(salesAll.length)]);
    s.row([t('Cancelled invoices'), Cell(salesAll.length - sales.length)]);
    s.row([t('Credit notes (sales returns)'), Cell(creditNotes.length)]);
    s.row([t('Purchase bills'), Cell(bills.length)]);
    s.row([t('Debit notes (purchase returns)'), Cell(debitNotes.length)]);
    s.gap();
    if (!regular) {
      s.note(
        biz.gstScheme == GstScheme.composition
            ? 'Composition scheme: no GST charged on sales and no input credit. Composition tax is paid on turnover.'
            : 'Not registered for GST: no GST charged and no input credit.',
      );
    }
    s.note('Prepared by Rieki on ${_d(DateTime.now())}. Check before filing returns.');
    return s;
  }

  Sheet _pnl() {
    final s = Sheet('Profit & Loss', [36, 18]);
    _head(s, 'Profit & Loss');
    final p = pnl;
    s.header(['', 'Amount']);
    s.row([t('Sales (before GST, net of returns)'), money(p.sales)]);
    s.row([t('Less: cost of goods sold'), money(p.costOfGoods)]);
    s.row([b('Gross profit'), money(p.grossProfit, bold: true)]);
    s.gap();
    s.row([t('Less: channel commissions'), money(p.commissions)]);
    s.row([t('Less: stock losses (write-offs, shortages, return losses)'), money(p.stockLosses)]);
    final cats = p.expenses.keys.toList()..sort();
    for (final c in cats) {
      s.row([t('Less: $c'), money(p.expenses[c]!)]);
    }
    s.row([b('Net profit'), money(p.netProfit, bold: true)]);
    s.gap();
    s.row([t('Capital invested (to end of period)'), money(store.reports.capitalUpTo(period.end))]);
    s.note('Cost of goods sold is from the actual batches used (FIFO / first-expiry-first-out).');
    return s;
  }

  Sheet _sales() {
    final s = Sheet('Sales', [12, 16, 26, 18, 20, 7, 14, 14, 12, 12, 12, 9, 14, 11]);
    _head(s, 'Sales register');
    s.header([
      'Date',
      'Invoice no',
      'Customer',
      'GSTIN',
      'Place of supply',
      'Type',
      'Channel',
      'Taxable',
      'CGST',
      'SGST',
      'IGST',
      'Round off',
      'Total',
      'Status',
    ]);
    final tot = TaxTotals();
    var ro = zero, total = zero;
    for (final x in salesAll) {
      final ok = !x.cancelled;
      Rational v(Rational r) => ok ? r : zero;
      if (ok) {
        tot.add(taxable: x.taxable, cgst: x.cgst, sgst: x.sgst, igst: x.igst);
        ro += x.roundOff;
        total += x.total;
      }
      s.row([
        dateCell(x.date),
        t(x.invoiceNo),
        t(x.customerName),
        t(x.customerGstin),
        t(stateText(x.placeOfSupply)),
        t(typeOf(x).label),
        t(x.channelName),
        money(v(x.taxable)),
        money(v(x.cgst)),
        money(v(x.sgst)),
        money(v(x.igst)),
        money(v(x.roundOff)),
        money(v(x.total)),
        t(ok ? '' : 'Cancelled'),
      ]);
    }
    s.row([
      b('Total'),
      blank,
      blank,
      blank,
      blank,
      blank,
      blank,
      money(tot.taxable, bold: true),
      money(tot.cgst, bold: true),
      money(tot.sgst, bold: true),
      money(tot.igst, bold: true),
      money(ro, bold: true),
      money(total, bold: true),
    ]);
    return s;
  }

  Sheet _saleItems() {
    final s = Sheet('Sale items', [12, 16, 26, 11, 12, 8, 8, 14, 12, 12, 12]);
    _head(s, 'Sales — item lines');
    s.header(['Date', 'Invoice no', 'Item', 'HSN', 'Qty', 'Unit', 'GST %', 'Taxable', 'CGST', 'SGST', 'IGST']);
    final tot = TaxTotals();
    for (final x in sales) {
      for (final l in store.saleLines.where((l) => l.saleId == x.id)) {
        final it = store.item(l.itemId);
        tot.add(taxable: l.taxable, cgst: l.cgst, sgst: l.sgst, igst: l.igst);
        s.row([
          dateCell(x.date),
          t(x.invoiceNo),
          t(it?.name ?? '?'),
          t(l.hsn),
          qtyCell(l.stockQty),
          t(it?.stockUnit ?? ''),
          pctCell(l.gstRate),
          money(l.taxable),
          money(l.cgst),
          money(l.sgst),
          money(l.igst),
        ]);
      }
    }
    s.row([
      b('Total'),
      blank,
      blank,
      blank,
      blank,
      blank,
      blank,
      money(tot.taxable, bold: true),
      money(tot.cgst, bold: true),
      money(tot.sgst, bold: true),
      money(tot.igst, bold: true),
    ]);
    return s;
  }

  Sheet _creditNotes() {
    final s = Sheet('Credit notes', [12, 16, 16, 12, 24, 18, 7, 14, 12, 12, 12, 9, 14, 20]);
    _head(s, 'Credit notes (sales returns)');
    s.header([
      'Date',
      'Note no',
      'Against invoice',
      'Invoice date',
      'Customer',
      'GSTIN',
      'Type',
      'Taxable',
      'CGST',
      'SGST',
      'IGST',
      'Round off',
      'Total',
      'Settled by',
    ]);
    final tot = TaxTotals();
    var ro = zero, total = zero;
    for (final c in creditNotes) {
      final x = sale(c.saleId);
      tot.add(taxable: c.taxable, cgst: c.cgst, sgst: c.sgst, igst: c.igst);
      ro += c.roundOff;
      total += c.total;
      s.row([
        dateCell(c.date),
        t(c.noteNo),
        t(x?.invoiceNo ?? '?'),
        x == null ? blank : dateCell(x.date),
        t(x?.customerName ?? ''),
        t(x?.customerGstin),
        t(x == null ? '' : typeOf(x).label),
        money(c.taxable),
        money(c.cgst),
        money(c.sgst),
        money(c.igst),
        money(c.roundOff),
        money(c.total),
        t(c.refundMode == null ? 'Adjusted in customer account' : 'Refund — ${payModeText(c.refundMode!)}'),
      ]);
    }
    s.row([
      b('Total'),
      blank,
      blank,
      blank,
      blank,
      blank,
      blank,
      money(tot.taxable, bold: true),
      money(tot.cgst, bold: true),
      money(tot.sgst, bold: true),
      money(tot.igst, bold: true),
      money(ro, bold: true),
      money(total, bold: true),
    ]);
    return s;
  }

  Sheet _purchases() {
    final s = Sheet('Purchases', [12, 16, 26, 18, 18, 14, 12, 12, 12, 12, 12, 12, 14, 18]);
    _head(s, 'Purchase register');
    s.header([
      'Bill date',
      'Bill no',
      'Supplier',
      'GSTIN',
      'Supplier state',
      'Taxable',
      'CGST',
      'SGST',
      'IGST',
      'Total GST',
      'ITC claimable',
      'Other charges',
      'Bill total',
      'IRN (e-invoice)',
    ]);
    final tot = TaxTotals();
    var itc = zero, charges = zero, total = zero, gst = zero;
    for (final x in bills) {
      final sup = supplier(x.supplierId);
      final tax = billTax(x);
      tot.add(taxable: tax.taxable, cgst: tax.cgst, sgst: tax.sgst, igst: tax.igst);
      itc += tax.itc;
      gst += tax.gst;
      charges += roundMoney(x.charges);
      total += x.payable;
      s.row([
        dateCell(x.billDate),
        t(x.billNo),
        t(supplierName(x.supplierId)),
        t(sup?.gstin),
        t(stateText(sup?.stateCode)),
        money(tax.taxable),
        money(tax.cgst),
        money(tax.sgst),
        money(tax.igst),
        money(tax.gst),
        money(tax.itc),
        money(x.charges),
        money(x.payable),
        t(x.irn),
      ]);
    }
    s.row([
      b('Total'),
      blank,
      blank,
      blank,
      blank,
      money(tot.taxable, bold: true),
      money(tot.cgst, bold: true),
      money(tot.sgst, bold: true),
      money(tot.igst, bold: true),
      money(gst, bold: true),
      money(itc, bold: true),
      money(charges, bold: true),
      money(total, bold: true),
    ]);
    s.gap();
    s.note('Bill total = taxable + GST + other charges, rounded to paise as on the bill. Reversed bills are left out.');
    if (!regular) s.note('Your business is not on the regular GST scheme, so no input tax credit is claimable.');
    return s;
  }

  Sheet _debitNotes() {
    final s = Sheet('Debit notes', [12, 16, 16, 12, 26, 18, 14, 12, 12, 12, 12, 12, 14, 22]);
    _head(s, 'Debit notes (returns to suppliers)');
    s.header([
      'Date',
      'Note no',
      'Against bill',
      'Bill date',
      'Supplier',
      'GSTIN',
      'Taxable',
      'CGST',
      'SGST',
      'IGST',
      'Total GST',
      'ITC reversed',
      'Total',
      'Settled by',
    ]);
    final tot = TaxTotals();
    var itc = zero, gst = zero, total = zero;
    for (final n in debitNotes) {
      final bl = bill(n.billId);
      final tax = debitTax(n);
      tot.add(taxable: tax.taxable, cgst: tax.cgst, sgst: tax.sgst, igst: tax.igst);
      itc += tax.itc;
      gst += tax.gst;
      total += roundMoney(n.total);
      s.row([
        dateCell(n.date),
        t(n.noteNo),
        t(bl?.billNo ?? '?'),
        bl == null ? blank : dateCell(bl.billDate),
        t(supplierName(n.supplierId)),
        t(supplier(n.supplierId)?.gstin),
        money(tax.taxable),
        money(tax.cgst),
        money(tax.sgst),
        money(tax.igst),
        money(tax.gst),
        money(tax.itc),
        money(n.total),
        t(n.settlement == 'adjust' ? 'Adjusted against dues' : 'Refund from supplier'),
      ]);
    }
    s.row([
      b('Total'),
      blank,
      blank,
      blank,
      blank,
      blank,
      money(tot.taxable, bold: true),
      money(tot.cgst, bold: true),
      money(tot.sgst, bold: true),
      money(tot.igst, bold: true),
      money(gst, bold: true),
      money(itc, bold: true),
      money(total, bold: true),
    ]);
    return s;
  }

  void _taxRow(Sheet s, List<Cell> lead, TaxTotals x, {bool bold = false, bool qty = false}) => s.row([
    ...lead,
    if (qty) qtyCell(x.qty),
    money(x.taxable, bold: bold),
    money(x.cgst, bold: bold),
    money(x.sgst, bold: bold),
    money(x.igst, bold: bold),
    money(x.tax, bold: bold),
  ]);

  Sheet _gst() {
    final s = Sheet('GST summary', [26, 28, 10, 14, 14, 12, 12, 12, 12, 12]);
    _head(s, 'GST summary');
    s.note('Outward supplies are net of credit notes; inward net of debit notes. A guide for GSTR-1 and GSTR-3B.');
    s.gap();

    s.title('1. Outward supplies by GST rate');
    s.header(['GST rate %', 'Taxable', 'CGST', 'SGST', 'IGST', 'Total tax']);
    final rates = byRate;
    for (final (k, v) in rates.sorted) {
      s.row([pctCell(k), money(v.taxable), money(v.cgst), money(v.sgst), money(v.igst), money(v.tax)]);
    }
    final rt = rates.total;
    s.row([
      b('Total'),
      money(rt.taxable, bold: true),
      money(rt.cgst, bold: true),
      money(rt.sgst, bold: true),
      money(rt.igst, bold: true),
      money(rt.tax, bold: true),
    ]);
    s.gap();

    s.title('2. By type of supply (GSTR-1 tables)');
    s.header(['Type', 'Taxable', 'CGST', 'SGST', 'IGST', 'Total tax']);
    const typeNames = {
      'B2B': 'B2B — to registered buyers (table 4)',
      'B2CL': 'B2CL — large inter-state, unregistered (table 5)',
      'B2CS': 'B2CS — other unregistered buyers (table 7)',
    };
    final types = byType;
    for (final (k, v) in types.sorted) {
      s.row([t(typeNames[k] ?? k), money(v.taxable), money(v.cgst), money(v.sgst), money(v.igst), money(v.tax)]);
    }
    s.gap();

    s.title('3. B2CS by place of supply and rate (table 7)');
    s.header(['Place of supply', 'GST rate %', 'Taxable', 'CGST', 'SGST', 'IGST', 'Total tax']);
    for (final (k, v) in b2csByStateRate.sorted) {
      final parts = k.split('|');
      _taxRow(s, [t(parts[0]), pctCell(d(parts[1]))], v);
    }
    s.gap();

    s.title('4. HSN summary (table 12)');
    s.header(['HSN', 'Items', 'Unit', 'GST rate %', 'Quantity', 'Taxable', 'CGST', 'SGST', 'IGST', 'Total tax']);
    final (hsn, names) = byHsn;
    for (final (k, v) in hsn.sorted) {
      final parts = k.split('|');
      _taxRow(s, [t(parts[0]), t(names[k] ?? ''), t(parts[1]), pctCell(d(parts[2]))], v, qty: true);
    }
    if (hsn.sorted.any((e) => e.$1.startsWith('(no HSN)'))) {
      s.note('Some items have no HSN code — add it in the item settings so your returns are complete.');
    }
    s.gap();

    s.title('5. Documents issued (table 13)');
    s.header(['Document', 'From', 'To', 'Total', 'Cancelled', 'Net issued']);
    if (salesAll.isNotEmpty) {
      final nos = [for (final x in salesAll) x.invoiceNo]..sort();
      final cancelled = salesAll.where((x) => x.cancelled).length;
      s.row([t('Invoices'), t(nos.first), t(nos.last), Cell(nos.length), Cell(cancelled), Cell(nos.length - cancelled)]);
    }
    if (creditNotes.isNotEmpty) {
      final nos = [for (final c in creditNotes) c.noteNo]..sort();
      s.row([t('Credit notes'), t(nos.first), t(nos.last), Cell(nos.length), const Cell(0), Cell(nos.length)]);
    }
    s.gap();

    s.title('6. Tax payable (GSTR-3B estimate)');
    s.header(['', 'Taxable', 'CGST', 'SGST', 'IGST', 'Total tax']);
    final out = outward;
    final inw = inward;
    _taxRow(s, [t('Output tax on sales (3.1)')], out);
    _taxRow(s, [t('Tax on purchases')], inw.tax);
    s.row([t('Input tax credit claimable (4)'), blank, blank, blank, blank, money(inw.itc)]);
    final net = netGstPayable(out.tax, inw.itc);
    s.row([
      b(net >= zero ? 'GST to pay (before set-off rules)' : 'Credit carried forward'),
      blank,
      blank,
      blank,
      blank,
      money(net.abs(), bold: true),
    ]);
    s.note('CGST/SGST/IGST set-off order is applied by your accountant on the GST portal.');
    return s;
  }

  Sheet _expenses() {
    final s = Sheet('Expenses', [12, 12, 24, 14, 10, 34]);
    _head(s, 'Expenses and investment');
    s.header(['Date', 'Type', 'Category', 'Amount', 'Paid by', 'Note']);
    var e = zero, inv = zero;
    for (final x in expenses) {
      if (x.kind == ExpenseKind.expense) {
        e += x.amount;
      } else {
        inv += x.amount;
      }
      s.row([
        dateCell(x.date),
        t(x.kind == ExpenseKind.expense ? 'Expense' : 'Investment'),
        t(x.category),
        money(x.amount),
        t(payModeText(x.mode)),
        t(x.note),
      ]);
    }
    s.row([b('Total expenses'), blank, blank, money(e, bold: true)]);
    s.row([b('Total investment'), blank, blank, money(inv, bold: true)]);
    return s;
  }

  Sheet _received() {
    final s = Sheet('Money received', [12, 26, 16, 10, 14, 34]);
    _head(s, 'Money received from customers');
    s.header(['Date', 'Customer', 'Against invoice', 'Mode', 'Amount', 'Note']);
    final byMode = <PayMode, Rational>{};
    for (final p in received) {
      final x = p.saleId == null ? null : sale(p.saleId!);
      byMode[p.mode] = (byMode[p.mode] ?? zero) + p.amount;
      s.row([
        dateCell(p.date),
        t(p.customerId != null ? customerName(p.customerId) : (x?.customerName ?? '')),
        t(x?.invoiceNo),
        t(payModeText(p.mode)),
        money(p.amount),
        t(p.note),
      ]);
    }
    s.row([b('Total'), blank, blank, blank, money(sumOf(byMode.values), bold: true)]);
    for (final m in PayMode.values.where(byMode.containsKey)) {
      s.row([t('  ${payModeText(m)}'), blank, blank, blank, money(byMode[m]!)]);
    }
    return s;
  }

  Sheet _paid() {
    final s = Sheet('Paid to suppliers', [12, 26, 16, 10, 14, 40]);
    _head(s, 'Money paid to suppliers');
    s.header(['Date', 'Supplier', 'Against bill', 'Mode', 'Amount', 'Note']);
    final byMode = <PayMode, Rational>{};
    for (final p in paid) {
      final bl = p.billId == null ? null : bill(p.billId!);
      byMode[p.mode] = (byMode[p.mode] ?? zero) + p.amount;
      s.row([dateCell(p.date), t(supplierName(p.supplierId)), t(bl?.billNo), t(payModeText(p.mode)), money(p.amount), t(p.note)]);
    }
    s.row([b('Total'), blank, blank, blank, money(sumOf(byMode.values), bold: true)]);
    for (final m in PayMode.values.where(byMode.containsKey)) {
      s.row([t('  ${payModeText(m)}'), blank, blank, blank, money(byMode[m]!)]);
    }
    return s;
  }

  Sheet _stock() {
    final s = Sheet('Closing stock', [30, 14, 8, 14]);
    _head(s, 'Closing stock at cost');
    s.header(['Item', 'Quantity', 'Unit', 'Value at cost']);
    var total = zero;
    // Grouped by stock class, as in the balance sheet (docs R22).
    for (final c in StockClass.values) {
      final rows = closingStock.where((e) => store.stockClassOfItem(e.$1) == c).toList();
      if (rows.isEmpty) continue;
      s.row([b(stockClassLabel[c]!)]);
      var sub = zero;
      for (final (it, q, v) in rows) {
        sub += roundMoney(v);
        s.row([t('   ${it.name}'), qtyCell(q), t(it.stockUnit), money(v)]);
      }
      s.row([t('   Total ${stockClassLabel[c]!.toLowerCase()}'), blank, blank, money(sub, bold: true)]);
      total += sub;
    }
    s.row([b('Total closing stock'), blank, blank, money(total, bold: true)]);
    s.note('As at the end of ${_d(period.end.subtract(const Duration(days: 1)))}, valued at actual batch cost.');
    return s;
  }

  /// Where stock came from and went in the period (docs R23).
  Sheet _stockFlow() {
    final flows = StockFlow.values;
    final s = Sheet('Stock summary', [28, 7, 11, for (final _ in flows) 11, 11, 14, 14, 12]);
    _head(s, 'Stock summary (quantities in each item\'s unit, values at cost)');
    s.header(['Item', 'Unit', 'At start', for (final f in flows) flowLabel[f]!, 'At end', 'Value at start', 'Value at end', 'Lost (₹)']);
    final sum = stockSummary(store.movements.map(toMovement), from: period.start, to: period.end);
    var open = zero, close = zero, lost = zero;
    for (final c in StockClass.values) {
      final rows = [
        for (final r in sum.rows)
          if (store.item(int.parse(r.itemId)) case final it? when store.stockClassOfItem(it) == c) (it, r),
      ]..sort((a, b) => a.$1.name.toLowerCase().compareTo(b.$1.name.toLowerCase()));
      if (rows.isEmpty) continue;
      s.row([b(stockClassLabel[c]!)]);
      for (final (it, r) in rows) {
        open += roundMoney(r.opening.value);
        close += roundMoney(r.closing.value);
        lost += roundMoney(r.lossValue);
        s.row([
          t('   ${it.name}'),
          t(it.stockUnit),
          qtyCell(r.opening.qty),
          for (final f in flows) qtyCell(r.flow(f).qty),
          qtyCell(r.closing.qty),
          money(r.opening.value),
          money(r.closing.value),
          money(r.lossValue),
        ]);
      }
    }
    s.row([
      b('Total'),
      blank,
      blank,
      for (final _ in flows) blank,
      blank,
      money(open, bold: true),
      money(close, bold: true),
      money(lost, bold: true),
    ]);
    s.note('At start + what came in − what went out = at end. Lost = written off + count shortages.');
    return s;
  }

  /// Every stock movement in the period, oldest first.
  Sheet _stockMoves() {
    final s = Sheet('Stock movements', [12, 28, 24, 36, 12, 7, 14, 30]);
    _head(s, 'Stock movements');
    s.header(['Date', 'Item', 'What happened', 'From', 'Quantity', 'Unit', 'Value at cost', 'Note']);
    final bySeq = {for (final m in store.movements) m.id: toMovement(m)};
    final list = store.movements.where((m) => period.contains(m.at)).toList()..sort((a, b) => _byDateThen(a.at, b.at, a.id, b.id));
    for (final m in list) {
      final it = store.item(m.itemId);
      final what = m.type == MovementType.reversal
          ? 'Undo: ${flowLabel[movementFlow(bySeq[m.id]!, bySeq)]!.toLowerCase()}'
          : movementLabel(m.type);
      s.row([
        dateCell(m.at),
        t(it?.name ?? '?'),
        t(what),
        t(movementSource(store, m.ref).$1),
        qtyCell(m.qty),
        t(it?.stockUnit ?? ''),
        money(m.value),
        t([m.note, if (m.estimated) 'estimated cost'].where((x) => x.isNotEmpty).join(' · ')),
      ]);
    }
    if (list.isEmpty) s.note('No stock movements in this period.');
    return s;
  }

  /// One row per day with activity.
  Sheet _days() {
    final s = Sheet('Day-wise', [12, 7, 14, 14, 12, 14, 14, 12, 12, 14, 12, 12, 12, 12, 14, 14]);
    _head(s, 'Day-wise summary');
    s.header([
      'Date',
      'Bills',
      'Billed (incl. GST)',
      'Sales before GST',
      'GST',
      'Cost of goods',
      'Gross profit',
      'Commission',
      'Stock lost',
      'Expenses',
      'Net profit',
      'Cash in',
      'UPI in',
      'Card / bank in',
      'Paid out',
      'Purchases',
    ]);
    final days = store.reports.dayWise(period).reversed.toList();
    for (final d in days) {
      final p = d.pnl;
      s.row([
        dateCell(d.day),
        Cell(d.bills),
        money(d.billed),
        money(p.sales),
        money(d.gst),
        money(p.costOfGoods),
        money(p.grossProfit),
        money(p.commissions),
        money(p.stockLosses),
        money(p.totalExpenses),
        money(p.netProfit),
        money(d.received[PayMode.cash] ?? zero),
        money(d.received[PayMode.upi] ?? zero),
        money((d.received[PayMode.card] ?? zero) + (d.received[PayMode.bank] ?? zero)),
        money(d.totalPaidOut),
        money(d.purchases),
      ]);
    }
    if (days.isEmpty) s.note('No activity in this period.');
    return s;
  }
}
