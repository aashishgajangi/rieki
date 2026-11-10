import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'store.dart';

/// Period for reports: [start, end).
class Period {
  final String label;
  final DateTime start;
  final DateTime end;
  const Period(this.label, this.start, this.end);

  int get days => end.difference(start).inDays.clamp(1, 100000);
  bool contains(DateTime d) => !d.isBefore(start) && d.isBefore(end);

  static List<Period> presets(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final monthStart = DateTime(now.year, now.month);
    final fyStartYear = now.month >= 4 ? now.year : now.year - 1;
    return [
      Period('Today', today, today.add(const Duration(days: 1))),
      Period('This week', weekStart, today.add(const Duration(days: 1))),
      Period('This month', monthStart, today.add(const Duration(days: 1))),
      Period('Last month', DateTime(now.year, now.month - 1), monthStart),
      Period('This year (FY ${financialYear(now)})', DateTime(fyStartYear, 4), today.add(const Duration(days: 1))),
    ];
  }

  /// Whole filing periods for the accountant: months, GST quarters
  /// (Apr–Jun, Jul–Sep, Oct–Dec, Jan–Mar) and financial years.
  static List<Period> exportPresets(DateTime now) {
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    Period month(int y, int mo) {
      final s = DateTime(y, mo);
      return Period('${m[s.month - 1]} ${s.year}', s, DateTime(s.year, s.month + 1));
    }

    Period quarter(DateTime start) {
      final e = DateTime(start.year, start.month + 3);
      final last = DateTime(e.year, e.month - 1);
      return Period('${m[start.month - 1]}–${m[last.month - 1]} ${last.year}', start, e);
    }

    final qStartMonth = ((now.month - 4) % 12) ~/ 3 * 3 + 4; // 4, 7, 10 or 13 (= Jan)
    final thisQ = DateTime(now.month >= 4 ? now.year : now.year - 1, qStartMonth);
    final fy = now.month >= 4 ? now.year : now.year - 1;
    return [
      month(now.year, now.month),
      month(now.year, now.month - 1),
      quarter(thisQ),
      quarter(DateTime(thisQ.year, thisQ.month - 3)),
      Period('FY ${financialYear(DateTime(fy, 4))}', DateTime(fy, 4), DateTime(fy + 1, 4)),
      Period('FY ${financialYear(DateTime(fy - 1, 4))}', DateTime(fy - 1, 4), DateTime(fy, 4)),
    ];
  }
}

const expenseCategories = [
  'Rent',
  'Salaries & wages',
  'Electricity',
  'Gas & fuel',
  'Transport & delivery',
  'Packing',
  'Marketing',
  'Repairs & maintenance',
  'Phone & internet',
  'Platform commission',
  'Other',
];

const investmentCategories = ['Machines & equipment', 'Shop / kitchen setup', 'Deposit', 'Starting stock', 'Other'];

/// Builds report figures for a period from live data (docs R12).
class ReportsService {
  final RiekiStore store;
  ReportsService(this.store);

  Iterable<SaleRow> salesIn(Period p) => store.sales.where((s) => !s.cancelled && p.contains(s.date));

  Iterable<CreditNoteRow> returnsIn(Period p) => store.creditNotes.where((c) => p.contains(c.date));

  ProfitAndLoss pnl(Period p) {
    final sales = salesIn(p).toList();
    var losses = zero;
    for (final m in store.movements) {
      if (!p.contains(m.at)) continue;
      // Conservative: write-offs and count shortages reduce profit; stock found
      // in a count (often opening stock) is never treated as profit (docs R12).
      if (m.type == MovementType.wastage || m.type == MovementType.adjustmentOut) {
        losses -= m.value; // outflows are negative values → positive loss
      }
    }
    final exp = <String, Rational>{};
    for (final e in store.expenses.where((e) => e.kind == ExpenseKind.expense && p.contains(e.date))) {
      exp[e.category] = (exp[e.category] ?? zero) + e.amount;
    }
    final cns = returnsIn(p).toList();
    // Purchase returns: freight share etc. not recovered from the supplier.
    losses += sumOf(store.debitNotes.where((n) => p.contains(n.date)).map((n) => n.loss));
    return ProfitAndLoss(
      // Net of returns (credit notes dated in the period).
      sales: sumOf(sales.map((s) => s.taxable)) - sumOf(cns.map((c) => c.taxable)),
      costOfGoods: sumOf(sales.map((s) => s.costOfGoods)) - sumOf(cns.map((c) => c.restockedCost)),
      stockLosses: losses,
      expenses: exp,
      commissions: sumOf(sales.map((s) => s.commission)),
    );
  }

  /// Capital invested up to the end of the period.
  Rational capitalUpTo(DateTime end) =>
      sumOf(store.expenses.where((e) => e.kind == ExpenseKind.investment && e.date.isBefore(end)).map((e) => e.amount));

  /// GST collected on sales and paid on purchases in the period.
  (Rational, Rational) gst(Period p) {
    final out =
        sumOf(salesIn(p).map((s) => s.cgst + s.sgst + s.igst)) -
        sumOf(returnsIn(p).map((c) => c.cgst + c.sgst + c.igst));
    final inp =
        sumOf(store.purchaseBills.where((b) => !b.reversed && p.contains(b.billDate)).map((b) => b.gst)) -
        sumOf(store.debitNotes.where((n) => p.contains(n.date)).map((n) => n.gst));
    return (out, inp);
  }

  List<BreakdownRow> byProduct(Period p) {
    final ids = {for (final s in salesIn(p)) s.id};
    return breakdown([
      for (final l in store.saleLines.where((l) => ids.contains(l.saleId)))
        (store.item(l.itemId)?.name ?? '?', l.stockQty, l.taxable, l.cost),
      // returns: negative quantity and sales; only restocked cost comes back
      for (final c in returnsIn(p))
        for (final l in store.creditNoteLines.where((l) => l.noteId == c.id))
          (store.item(l.itemId)?.name ?? '?', -l.stockQty, -l.taxable, l.restocked ? -l.cost : zero),
    ]);
  }

  /// By channel; cost includes the channel's commission so profit is net of it.
  List<BreakdownRow> byChannel(Period p) => breakdown([
    for (final s in salesIn(p)) (s.channelName, one, s.taxable, s.costOfGoods + s.commission),
    for (final c in returnsIn(p)) (_sale(c.saleId)?.channelName ?? '?', zero, -c.taxable, -c.restockedCost),
  ]);

  List<BreakdownRow> byCustomer(Period p) => breakdown([
    for (final s in salesIn(p)) (s.customerName, one, s.taxable, s.costOfGoods),
    for (final c in returnsIn(p)) (_sale(c.saleId)?.customerName ?? '?', zero, -c.taxable, -c.restockedCost),
  ]);

  SaleRow? _sale(int id) => store.sales.where((s) => s.id == id).firstOrNull;

  /// Per-day (sales ex-GST, gross profit) for charts.
  List<(DateTime, Rational, Rational)> daily(Period p) {
    final days = <DateTime, (Rational, Rational)>{};
    for (var d = p.start; d.isBefore(p.end); d = DateTime(d.year, d.month, d.day + 1)) {
      days[d] = (zero, zero);
    }
    for (final s in salesIn(p)) {
      final k = DateTime(s.date.year, s.date.month, s.date.day);
      final v = days[k] ?? (zero, zero);
      days[k] = (v.$1 + s.taxable, v.$2 + s.taxable - s.costOfGoods);
    }
    return [for (final e in days.entries) (e.key, e.value.$1, e.value.$2)]..sort((a, b) => a.$1.compareTo(b.$1));
  }
}

/// One day of business (the day-wise summary).
class DaySummary {
  final DateTime day;
  final int bills;

  /// What customers were billed, incl. GST (cancelled bills left out).
  final Rational billed;
  final Rational gst;
  final ProfitAndLoss pnl;

  /// Money received from customers, by mode (at billing and dues paid later).
  final Map<PayMode, Rational> received;

  /// Purchase bills entered (amount payable).
  final Rational purchases;

  /// Paid to suppliers and for expenses, by mode.
  final Map<PayMode, Rational> paidOut;

  DaySummary({
    required this.day,
    required this.bills,
    required this.billed,
    required this.gst,
    required this.pnl,
    required this.received,
    required this.purchases,
    required this.paidOut,
  });

  Rational get totalReceived => sumOf(received.values);
  Rational get totalPaidOut => sumOf(paidOut.values);

  /// Change in the cash drawer: cash in − cash out.
  Rational get cashChange => (received[PayMode.cash] ?? zero) - (paidOut[PayMode.cash] ?? zero);

  bool get quiet =>
      bills == 0 &&
      pnl.sales == zero &&
      pnl.stockLosses == zero &&
      pnl.totalExpenses == zero &&
      totalReceived == zero &&
      purchases == zero &&
      totalPaidOut == zero;
}

extension DayWise on ReportsService {
  /// Every day in [p] that had any activity, newest first.
  List<DaySummary> dayWise(Period p) {
    final out = <DaySummary>[];
    for (var d = p.start; d.isBefore(p.end); d = DateTime(d.year, d.month, d.day + 1)) {
      final day = Period('', d, DateTime(d.year, d.month, d.day + 1));
      final sales = salesIn(day).toList();
      final received = <PayMode, Rational>{};
      for (final x in store.payments.where((x) => !x.cancelled && day.contains(x.date))) {
        received[x.mode] = (received[x.mode] ?? zero) + x.amount;
      }
      final paid = <PayMode, Rational>{};
      for (final x in store.supplierPayments.where((x) => !x.cancelled && day.contains(x.date))) {
        paid[x.mode] = (paid[x.mode] ?? zero) + x.amount;
      }
      for (final e in store.expenses.where((e) => !e.removed && day.contains(e.date))) {
        paid[e.mode] = (paid[e.mode] ?? zero) + e.amount;
      }
      final s = DaySummary(
        day: d,
        bills: sales.length,
        billed: sumOf(sales.map((s) => s.total)),
        gst: gst(day).$1,
        pnl: pnl(day),
        received: received,
        purchases: sumOf(store.purchaseBills.where((b) => !b.reversed && day.contains(b.billDate)).map((b) => b.payable)),
        paidOut: paid,
      );
      if (!s.quiet) out.add(s);
    }
    return out.reversed.toList();
  }
}
