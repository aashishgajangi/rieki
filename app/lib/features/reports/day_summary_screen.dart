import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/reports_service.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

const _modeLabel = {PayMode.cash: 'Cash', PayMode.upi: 'UPI', PayMode.card: 'Card', PayMode.bank: 'Bank'};
const _weekday = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Day-wise summary: each day's bills, profit, money in and out.
class DaySummaryScreen extends StatefulWidget {
  const DaySummaryScreen({super.key});
  @override
  State<DaySummaryScreen> createState() => _DaySummaryScreenState();
}

class _DaySummaryScreenState extends State<DaySummaryScreen> {
  int periodIndex = 2; // This month

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final periods = Period.presets(DateTime.now());
    final p = periods[periodIndex];
    final days = store.reports.dayWise(p);
    Rational sum(Rational Function(DaySummary) f) => sumOf(days.map(f));
    final bills = days.fold(0, (a, d) => a + d.bills);

    return Scaffold(
      appBar: AppBar(title: const Text('Day-wise summary')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, x) in periods.indexed)
                ChoiceChip(label: Text(x.label), selected: i == periodIndex, onSelected: (_) => setState(() => periodIndex = i)),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            color: t.colorScheme.primaryContainer.withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 28,
                runSpacing: 10,
                children: [
                  _Stat('Days', '${days.length}'),
                  _Stat('Bills', '$bills'),
                  _Stat('Billed', inr(sum((d) => d.billed))),
                  if (store.uses(Module.costing))
                    _Stat('Net profit', inr(sum((d) => d.pnl.netProfit)), color: _pl(sum((d) => d.pnl.netProfit))),
                  _Stat('Received', inr(sum((d) => d.totalReceived))),
                  _Stat('Paid out', inr(sum((d) => d.totalPaidOut))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (days.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Nothing happened in this period')),
          for (final d in days) _DayCard(d: d),
        ],
      ),
    );
  }
}

Color _pl(Rational v) => v >= zero ? RiekiColors.profit : RiekiColors.loss;

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const _Stat(this.label, this.value, {this.color});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.textTheme.bodySmall),
        Text(
          value,
          style: t.textTheme.titleMedium?.merge(tabular).copyWith(fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  final DaySummary d;
  const _DayCard({required this.d});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final p = d.pnl;
    final costing = AppScope.of(context).uses(Module.costing);
    Widget kv(String k, Rational v, {bool bold = false, bool minus = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(k, style: bold ? const TextStyle(fontWeight: FontWeight.w600) : null),
          ),
          Text(
            '${minus && v != zero ? '− ' : ''}${inr(v)}',
            style: tabular.copyWith(fontWeight: bold ? FontWeight.w600 : null, color: color),
          ),
        ],
      ),
    );
    Widget head(String s) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 2),
      child: Text(s, style: t.textTheme.titleSmall?.copyWith(color: t.colorScheme.primary)),
    );
    return Card(
      child: ExpansionTile(
        title: Text('${_weekday[d.day.weekday - 1]}, ${fmtDate(d.day)}'),
        subtitle: Text(
          [
            '${d.bills} bill${d.bills == 1 ? '' : 's'} · ${inr(d.billed)}',
            if (d.totalReceived > zero) 'received ${inr(d.totalReceived)}',
          ].join(' · '),
        ),
        trailing: !costing ? null : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              inr(p.netProfit),
              style: tabular.copyWith(fontWeight: FontWeight.w700, color: _pl(p.netProfit)),
            ),
            Text('net profit', style: t.textTheme.bodySmall),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head(costing ? 'Sales & profit' : 'Sales'),
          kv('Sales, before GST (net of returns)', p.sales),
          if (d.gst != zero) kv('GST collected', d.gst),
          if (costing) ...[
            kv('Cost of what was sold', p.costOfGoods, minus: true),
            kv('Gross profit', p.grossProfit, bold: true),
            if (p.commissions > zero) kv('Channel commission', p.commissions, minus: true),
            if (p.stockLosses > zero) kv('Stock lost', p.stockLosses, minus: true, color: RiekiColors.loss),
            if (p.totalExpenses > zero) kv('Expenses', p.totalExpenses, minus: true),
            kv('Net profit', p.netProfit, bold: true, color: _pl(p.netProfit)),
          ],
          if (d.totalReceived > zero) ...[
            head('Money received'),
            for (final m in PayMode.values)
              if ((d.received[m] ?? zero) != zero) kv(_modeLabel[m]!, d.received[m]!),
            kv('Total received', d.totalReceived, bold: true),
          ],
          if (d.totalPaidOut > zero || d.purchases > zero) ...[
            head('Money out & purchases'),
            for (final m in PayMode.values)
              if ((d.paidOut[m] ?? zero) != zero) kv('Paid by ${_modeLabel[m]!.toLowerCase()}', d.paidOut[m]!),
            if (d.purchases > zero) kv('Purchase bills entered', d.purchases),
          ],
          if (d.cashChange != zero) ...[
            const Divider(height: 18),
            kv('Cash drawer change (cash in − cash out)', d.cashChange, bold: true, color: _pl(d.cashChange)),
          ],
        ],
      ),
    );
  }
}
