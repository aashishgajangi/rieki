import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/reports_service.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/help_texts.dart';
import 'expenses_screen.dart';
import 'day_summary_screen.dart';
import 'export_screen.dart';
import 'stock_report_screen.dart';

Color _pl(Rational v) => v >= zero ? RiekiColors.profit : RiekiColors.loss;

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int periodIndex = 2; // This month
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final periods = Period.presets(DateTime.now());
    final p = periods[periodIndex];
    final r = store.reports;
    final pnl = r.pnl(p);
    // Break-even / ROI need whole monthly bills: short periods use this month.
    final basis = periodIndex <= 1 ? periods[2] : p;
    final basisPnl = identical(basis, p) ? pnl : r.pnl(basis);
    final monthly = MonthlyView.of(basisPnl, days: basis.days, months: monthsSpanned(basis.start, basis.end));
    final basisNote = identical(basis, p) ? null : 'Based on this month';
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    // Costing off (Settings → Features): no profit figures — costs aren't kept.
    final costing = store.uses(Module.costing);

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (costing) ...[_PnlCard(pnl: pnl), const SizedBox(height: 14)],
        _DailyChart(data: r.daily(p)),
      ],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (costing) ...[
          _BreakEvenCard(m: monthly, note: basisNote),
          const SizedBox(height: 14),
          _RoiCard(m: monthly, capital: r.capitalUpTo(basis.end), note: basisNote),
          const SizedBox(height: 14),
        ],
        if (store.salesSvc.chargesGst) _GstCard(gst: r.gst(p)),
      ],
    );
    final rows = switch (tab) {
      0 => r.byProduct(p),
      1 => r.byChannel(p),
      _ => r.byCustomer(p),
    };

    return ListView(
      padding: EdgeInsets.all(wide ? 28 : 16),
      children: [
        PageHeader(
          help: Help.reports,
          title: 'Reports',
          subtitle: costing ? 'Real profit, break-even and return on investment' : 'Sales and GST',
          action: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(appBar: AppBar(), body: const ExpensesScreen()),
                  ),
                ),
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('Expenses & investment'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DaySummaryScreen())),
                icon: const Icon(Icons.calendar_view_day_outlined),
                label: const Text('Day-wise summary'),
              ),
              if (store.uses(Module.stock))
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StockReportScreen())),
                icon: const Icon(Icons.inventory_2_outlined),
                label: const Text('Stock report'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExportScreen())),
                icon: const Icon(Icons.ios_share),
                label: const Text('Export for accountant'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, x) in periods.indexed)
              ChoiceChip(
                label: Text(x.label),
                selected: i == periodIndex,
                onSelected: (_) => setState(() => periodIndex = i),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: left),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: right),
            ],
          )
        else ...[
          left,
          const SizedBox(height: 14),
          right,
        ],
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [Expanded(child: Text('Where the profit comes from', style: t.textTheme.titleMedium))],
                ),
                const SizedBox(height: 10),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Products')),
                    ButtonSegment(value: 1, label: Text('Channels')),
                    ButtonSegment(value: 2, label: Text('Customers')),
                  ],
                  selected: {tab},
                  onSelectionChanged: (s) => setState(() => tab = s.first),
                ),
                const SizedBox(height: 10),
                if (rows.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('No sales in this period')),
                for (final row in rows)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(row.key),
                    subtitle: Text(
                      tab == 0
                          ? 'sold ${qtyText(row.qty)} · sales ${inr(row.sales)}'
                          : '${row.count} bills · sales ${inr(row.sales)}',
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          inr(row.profit),
                          style: tabular.copyWith(fontWeight: FontWeight.w600, color: _pl(row.profit)),
                        ),
                        if (costing && row.marginPct != null)
                          Text('${fixed(row.marginPct!, 1)}% margin', style: t.textTheme.bodySmall),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PnlCard extends StatelessWidget {
  final ProfitAndLoss pnl;
  const _PnlCard({required this.pnl});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    Widget row(String k, Rational v, {bool minus = false, bool bold = false, Color? color, String? note}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: k,
                style: bold ? t.textTheme.titleSmall : null,
                children: [if (note != null) TextSpan(text: '  $note', style: t.textTheme.bodySmall)],
              ),
            ),
          ),
          Text(
            '${minus && v != zero ? '− ' : ''}${inr(v)}',
            style: (bold ? t.textTheme.titleMedium : t.textTheme.bodyLarge)?.merge(tabular).copyWith(color: color),
          ),
        ],
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Profit & loss', style: t.textTheme.titleMedium),
            const SizedBox(height: 8),
            row('Sales', pnl.sales, note: 'without GST'),
            row('Cost of goods sold', pnl.costOfGoods, minus: true),
            const Divider(),
            row(
              'Gross profit',
              pnl.grossProfit,
              bold: true,
              color: _pl(pnl.grossProfit),
              note: pnl.grossMarginPct == null ? null : '${fixed(pnl.grossMarginPct!, 1)}%',
            ),
            if (pnl.commissions != zero) row('Channel commissions', pnl.commissions, minus: true),
            if (pnl.stockLosses != zero) row('Stock losses', pnl.stockLosses, minus: true, note: 'write-offs & count'),
            for (final e in pnl.expenses.entries) row(e.key, e.value, minus: true),
            if (pnl.expenses.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text('No expenses entered for this period', style: t.textTheme.bodySmall),
              ),
            const Divider(),
            Row(
              children: [
                Expanded(child: Text(pnl.netProfit >= zero ? 'Net profit' : 'Net loss', style: t.textTheme.titleLarge)),
                Text(
                  inr(pnl.netProfit),
                  style: t.textTheme.headlineSmall
                      ?.merge(tabular)
                      .copyWith(color: _pl(pnl.netProfit), fontWeight: FontWeight.w700),
                ),
              ],
            ),
            if (pnl.netMarginPct != null)
              Align(
                alignment: Alignment.centerRight,
                child: Text('${fixed(pnl.netMarginPct!, 1)}% of sales', style: t.textTheme.bodySmall),
              ),
          ],
        ),
      ),
    );
  }
}

class _BreakEvenCard extends StatelessWidget {
  final MonthlyView m;
  final String? note;
  const _BreakEvenCard({required this.m, this.note});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final be = m.breakEven;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Break-even (per month)', style: t.textTheme.titleMedium)),
                if (note != null) Text(note!, style: t.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            if (m.expenses == zero)
              const Text('Add your monthly expenses to see the sales you need to cover them.')
            else if (be == null)
              const Text('No gross profit yet — every sale must earn more than it costs first.')
            else ...[
              Text('Sell ${inr(be)} a month to cover ${inr(m.expenses)} of monthly expenses.'),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (m.sales / be).toDouble().clamp(0, 1),
                  minHeight: 10,
                  color: m.sales >= be ? RiekiColors.profit : Colors.deepOrange,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'At your current pace: ${inr(m.sales)} a month (${fixed(m.sales / be * hundred, 0)}% of break-even)',
                style: t.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RoiCard extends StatelessWidget {
  final MonthlyView m;
  final Rational capital;
  final String? note;
  const _RoiCard({required this.m, required this.capital, this.note});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final monthly = m.netProfit;
    final payback = paybackMonths(capital, monthly);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Return on investment', style: t.textTheme.titleMedium)),
                if (note != null) Text(note!, style: t.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            if (capital == zero) ...[
              const Text('Add what you invested (machines, setup, deposit) to see ROI and payback.'),
              TextButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => const ExpenseDialog(kind: ExpenseKind.investment),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Add investment'),
              ),
            ] else ...[
              Text('Invested ${inr(capital)} · net profit ${inr(monthly)} a month at current pace'),
              const SizedBox(height: 6),
              Text(
                '${fixed(roiPct(monthly, capital), 1)}% per month · ${fixed(roiPct(monthly * di(12), capital), 0)}% per year',
                style: t.textTheme.titleMedium?.copyWith(color: _pl(monthly)),
              ),
              Text(
                payback == null
                    ? 'Payback: not yet — the business must make a net profit first.'
                    : 'Payback in about ${fixed(payback, 1)} months',
                style: t.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GstCard extends StatelessWidget {
  final (Rational, Rational) gst;
  const _GstCard({required this.gst});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final (out, inp) = gst;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('GST (for your accountant)', style: t.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text('Collected on sales ${inr(out)}'),
            Text('Paid on purchases ${inr(inp)}'),
            Text('Estimated payable ${inr(maxR(out - inp, zero))}', style: t.textTheme.titleSmall),
            Text('Estimate only — your accountant / GST return is final.', style: t.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Simple daily bars: sales (light) with gross profit (dark) inside.
class _DailyChart extends StatelessWidget {
  final List<(DateTime, Rational, Rational)> data;
  const _DailyChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    if (data.length < 2) return const SizedBox.shrink();
    final maxSales = data.map((e) => e.$2).fold(zero, maxR);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daily sales and profit', style: t.textTheme.titleMedium),
            const SizedBox(height: 4),
            Row(
              children: [
                _legend(t.colorScheme.primaryContainer, 'Sales'),
                const SizedBox(width: 12),
                _legend(t.colorScheme.primary, 'Gross profit'),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 140,
              child: maxSales == zero
                  ? const Center(child: Text('No sales yet'))
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final (day, sales, profit) in data)
                          Expanded(
                            child: Tooltip(
                              message: '${fmtDate(day)}\nSales ${inr(sales)}\nProfit ${inr(profit)}',
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 1),
                                child: Stack(
                                  alignment: Alignment.bottomCenter,
                                  children: [
                                    FractionallySizedBox(
                                      heightFactor: (sales / maxSales).toDouble().clamp(0.0, 1.0),
                                      child: Container(color: t.colorScheme.primaryContainer),
                                    ),
                                    FractionallySizedBox(
                                      heightFactor: (maxR(profit, zero) / maxSales).toDouble().clamp(0.0, 1.0),
                                      child: Container(color: t.colorScheme.primary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(Color c, String s) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 10, height: 10, color: c),
      const SizedBox(width: 4),
      Text(s, style: const TextStyle(fontSize: 12)),
    ],
  );
}
