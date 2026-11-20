import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/reports_service.dart';
import '../../data/stock_service.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../billing/sales_list.dart';
import '../production/production_screen.dart';
import '../purchase/purchase_screen.dart';
import '../stock/stock_screen.dart';

/// How owners read each flow (docs R23).
const flowLabel = {
  StockFlow.bought: 'Bought',
  StockFlow.made: 'Made',
  StockFlow.returnedIn: 'Returned by customers',
  StockFlow.startingStock: 'Starting stock entered',
  StockFlow.sold: 'Sold',
  StockFlow.used: 'Used in production',
  StockFlow.returnedOut: 'Returned to supplier',
  StockFlow.wasted: 'Written off (wasted)',
  StockFlow.countDifference: 'Stock count difference',
  StockFlow.unitChange: 'Unit changed',
};

/// Where a movement came from, and the screen that shows it.
(String, Widget?) movementSource(RiekiStore store, String? ref) {
  if (ref == null || ref.isEmpty) return ('', null);
  final base = ref.replaceFirst(RegExp(r'-[ERr]$'), '');
  final note = ref.endsWith('-E') ? ' (edited)' : (ref.endsWith('-R') ? ' (cancelled)' : '');
  if (base.startsWith('PB')) {
    final id = int.tryParse(base.substring(2));
    final b = id == null ? null : store.purchaseBills.where((x) => x.id == id).firstOrNull;
    if (b == null) return ('Purchase bill$note', null);
    final sup = b.supplierId == null ? null : store.suppliers.where((s) => s.id == b.supplierId).firstOrNull;
    final no = b.billNo.isEmpty ? '' : ' ${b.billNo}';
    return ('Purchase bill$no${sup == null ? '' : ' · ${sup.name}'}$note', BillDetail(billId: b.id));
  }
  if (base.startsWith('PR:')) {
    final r = store.runs.where((x) => x.lotId == base.substring(3)).firstOrNull;
    if (r == null) return ('Production batch$note', null);
    return ('Batch of ${store.item(r.outputItemId)?.name ?? ''} · ${fmtDate(r.runDate)}$note', RunDetail(runId: r.id));
  }
  if (base.startsWith('SL:')) {
    final no = base.substring(3);
    final s = store.sales.where((x) => x.invoiceNo == no).firstOrNull;
    return ('Sale bill $no$note', s == null ? null : SaleDetail(saleId: s.id));
  }
  if (base.startsWith('CN:')) return ('Credit note ${base.substring(3)}$note', null);
  if (base.startsWith('DN:')) return ('Debit note ${base.substring(3)}$note', null);
  return (
    switch (base) {
      'COUNT' => 'Stock count',
      'WASTE' => 'Write-off',
      'OPEN' => 'Starting stock',
      _ => base,
    },
    null,
  );
}

/// Stock summary (where stock came from and went) and the movement
/// register, for a period (docs R23).
class StockReportScreen extends StatefulWidget {
  const StockReportScreen({super.key});
  @override
  State<StockReportScreen> createState() => _StockReportScreenState();
}

class _StockReportScreenState extends State<StockReportScreen> {
  int periodIndex = 2; // This month
  StockClass? cls;
  int? itemFilter;
  StockFlow? flowFilter;
  int shown = 200;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final periods = Period.presets(DateTime.now());
    final p = periods[periodIndex];
    final moves = store.movements.map(toMovement).toList();
    final summary = stockSummary(moves, from: p.start, to: p.end);
    bool inClass(int itemId) {
      final i = store.item(itemId);
      return i != null && (cls == null || store.stockClassOfItem(i) == cls);
    }

    final rows = summary.rows.where((r) => inClass(int.parse(r.itemId))).toList()
      ..sort((a, b) => store.item(int.parse(a.itemId))!.name.toLowerCase().compareTo(store.item(int.parse(b.itemId))!.name.toLowerCase()));
    final shownSummary = StockSummary(p.start, p.end, rows);

    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (i, x) in periods.indexed)
          ChoiceChip(label: Text(x.label), selected: i == periodIndex, onSelected: (_) => setState(() => periodIndex = i)),
      ],
    );
    final classes = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(label: const Text('All stock'), selected: cls == null, onSelected: (_) => setState(() => cls = null)),
        for (final c in StockClass.values)
          if (summary.rows.any((r) => store.stockClassOfItem(store.item(int.parse(r.itemId))!) == c))
            ChoiceChip(label: Text(stockClassLabel[c]!), selected: cls == c, onSelected: (_) => setState(() => cls = c)),
      ],
    );

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Stock report'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Summary'),
              Tab(text: 'All movements'),
              Tab(text: 'Leakage'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                chips,
                const SizedBox(height: 10),
                classes,
                const SizedBox(height: 14),
                _Totals(s: shownSummary),
                const SizedBox(height: 14),
                if (rows.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('No stock and no movements in this period')),
                for (final r in rows) _ItemFlow(row: r, item: store.item(int.parse(r.itemId))!),
              ],
            ),
            _register(context, store, p, chips, inClass),
            _Leakage(store: store, period: p, summary: shownSummary, chips: chips),
          ],
        ),
      ),
    );
  }

  Widget _register(BuildContext context, RiekiStore store, Period p, Widget chips, bool Function(int) inClass) {
    final t = Theme.of(context);
    final bySeq = {for (final m in store.movements) m.id: toMovement(m)};
    final list = [
      for (final m in store.movements.reversed)
        if (p.contains(m.at) &&
            inClass(m.itemId) &&
            (itemFilter == null || m.itemId == itemFilter) &&
            (flowFilter == null || movementFlow(bySeq[m.id]!, bySeq) == flowFilter))
          m,
    ]..sort((a, b) => b.at.compareTo(a.at) != 0 ? b.at.compareTo(a.at) : b.id.compareTo(a.id));
    final itemIds = {
      for (final m in store.movements)
        if (p.contains(m.at)) m.itemId,
    }.toList()..sort((a, b) => store.item(a)!.name.toLowerCase().compareTo(store.item(b)!.name.toLowerCase()));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        chips,
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<int?>(
                key: ValueKey('item$itemFilter'),
                initialValue: itemFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Item'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All items')),
                  for (final id in itemIds) DropdownMenuItem(value: id, child: Text(store.item(id)!.name)),
                ],
                onChanged: (v) => setState(() => itemFilter = v),
              ),
            ),
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<StockFlow?>(
                key: ValueKey('flow$flowFilter'),
                initialValue: flowFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'What happened'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Everything')),
                  for (final f in StockFlow.values) DropdownMenuItem(value: f, child: Text(flowLabel[f]!)),
                ],
                onChanged: (v) => setState(() => flowFilter = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text('${list.length} movements, newest first', style: t.textTheme.bodySmall),
        if (list.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Nothing in this period')),
        for (final m in list.take(shown)) _MoveTile(m: m, store: store, flow: movementFlow(bySeq[m.id]!, bySeq)),
        if (list.length > shown) TextButton(onPressed: () => setState(() => shown += 200), child: const Text('Show more')),
      ],
    );
  }
}

/// Where stock leaks: losses, overuse in production, money stuck on the shelf.
class _Leakage extends StatelessWidget {
  final RiekiStore store;
  final Period period;
  final StockSummary summary;
  final Widget chips;
  const _Leakage({required this.store, required this.period, required this.summary, required this.chips});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    ItemRow item(String id) => store.item(int.parse(id))!;
    final losses = summary.rows.where((r) => r.lossValue > zero).toList()..sort((a, b) => b.lossValue.compareTo(a.lossValue));
    final runs = {for (final r in store.runs) if (!r.reversed && period.contains(r.runDate)) r.id};
    final usage = usageVariance([
      for (final l in store.runLines)
        if (runs.contains(l.runId)) ('${l.itemId}', l.plannedQty, l.actualQty, l.actualCost),
    ]).where((v) => v.extra != zero).toList();
    final slow = slowStock(summary);
    Widget section(String title, String help, List<Widget> rows, String empty) => Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: t.textTheme.titleMedium),
            Text(help, style: t.textTheme.bodySmall),
            const SizedBox(height: 6),
            if (rows.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(empty)),
            ...rows,
          ],
        ),
      ),
    );
    Widget row(String title, String sub, String amount, {Color? color, int? itemId}) => ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(sub),
      trailing: Text(amount, style: tabular.copyWith(fontWeight: FontWeight.w600, color: color)),
      onTap: itemId == null ? null : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StockDetail(itemId: itemId))),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        chips,
        const SizedBox(height: 14),
        section('Stock lost', 'Written off, and found short when you counted.', [
          for (final r in losses)
            row(
              item(r.itemId).name,
              [
                if (r.flow(StockFlow.wasted).qty != zero) 'written off ${qtyText(-r.flow(StockFlow.wasted).qty)} ${item(r.itemId).stockUnit}',
                if (r.flow(StockFlow.countDifference).qty != zero)
                  'count ${r.flow(StockFlow.countDifference).qty > zero ? '+' : ''}${qtyText(r.flow(StockFlow.countDifference).qty)} ${item(r.itemId).stockUnit}',
              ].join(' · '),
              inr(r.lossValue),
              color: RiekiColors.loss,
              itemId: int.parse(r.itemId),
            ),
        ], 'No stock lost in this period'),
        const SizedBox(height: 14),
        section('Production used more than the recipe', 'What batches really used compared with the recipe, added up.', [
          for (final v in usage)
            row(
              item(v.itemId).name,
              '${v.extra > zero ? 'used' : 'saved'} ${qtyText(v.extra.abs())} ${item(v.itemId).stockUnit}'
                  '${v.extraPct == null ? '' : ' (${fixed(v.extraPct!.abs(), 1)}%)'} over ${v.runs} batch${v.runs == 1 ? '' : 'es'}',
              '${v.extraValue > zero ? '+' : ''}${inr(v.extraValue)}',
              color: v.extraValue > zero ? RiekiColors.loss : RiekiColors.profit,
              itemId: int.parse(v.itemId),
            ),
        ], 'Batches used exactly what the recipes say'),
        const SizedBox(height: 14),
        section('Not moving (30+ days)', 'Stock on the shelf with no purchase, use or sale for a month — money stuck.', [
          for (final r in slow)
            row(
              item(r.itemId).name,
              '${qtyText(r.closing.qty)} ${item(r.itemId).stockUnit} · last moved ${fmtDate(r.lastMovement!)}',
              inr(r.closing.value),
              itemId: int.parse(r.itemId),
            ),
        ], 'All stock is moving'),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  final StockSummary s;
  const _Totals({required this.s});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    Widget line(String label, Rational v, {bool bold = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: bold ? const TextStyle(fontWeight: FontWeight.w600) : null),
          ),
          Text(
            '${v > zero && !bold ? '+' : ''}${inr(v)}',
            style: tabular.copyWith(fontWeight: bold ? FontWeight.w600 : null, color: color),
          ),
        ],
      ),
    );
    final loss = s.lossValue;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Stock value', style: t.textTheme.titleMedium),
            const SizedBox(height: 8),
            line('At the start', s.openingValue, bold: true),
            for (final f in StockFlow.values)
              if (s.flowValue(f) != zero) line(flowLabel[f]!, s.flowValue(f)),
            const Divider(),
            line('At the end', s.closingValue, bold: true),
            if (loss > zero) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: RiekiColors.loss.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                child: Text(
                  'Lost ${inr(loss)} of stock (written off + count shortages)',
                  style: TextStyle(color: RiekiColors.loss, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text('Values are at what the stock cost you.', style: t.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// One item: start → each flow → end, quantity and value.
class _ItemFlow extends StatelessWidget {
  final StockSummaryRow row;
  final ItemRow item;
  const _ItemFlow({required this.row, required this.item});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final u = item.stockUnit;
    String q(Rational v, {bool sign = false}) => '${sign && v > zero ? '+' : ''}${qtyText(v)} $u';
    final moving = [
      for (final f in StockFlow.values)
        if (!row.flow(f).isZero) f,
    ];
    final short = moving.map((f) => '${q(row.flow(f).qty, sign: true)} ${flowLabel[f]!.toLowerCase()}').join(', ');
    Widget line(String label, QtyValue v, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: bold ? const TextStyle(fontWeight: FontWeight.w600) : null),
          ),
          SizedBox(
            width: 110,
            child: Text(
              q(v.qty, sign: !bold),
              textAlign: TextAlign.right,
              style: tabular,
            ),
          ),
          SizedBox(
            width: 110,
            child: Text(inr(v.value), textAlign: TextAlign.right, style: t.textTheme.bodySmall?.merge(tabular)),
          ),
        ],
      ),
    );
    return Card(
      child: ExpansionTile(
        title: Text(item.name),
        subtitle: Text(
          '${q(row.opening.qty)} → ${q(row.closing.qty)}${short.isEmpty ? ' · no movement' : ''}',
          style: t.textTheme.bodySmall,
        ),
        trailing: Text(inr(row.closing.value), style: tabular.copyWith(fontWeight: FontWeight.w600)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          line('At the start', row.opening, bold: true),
          for (final f in moving) line(flowLabel[f]!, row.flow(f)),
          const Divider(),
          line('At the end', row.closing, bold: true),
          if (row.lastMovement != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Last movement ${fmtDate(row.lastMovement!)}', style: t.textTheme.bodySmall),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StockDetail(itemId: item.id))),
              child: const Text('Open item'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoveTile extends StatelessWidget {
  final MovementRow m;
  final RiekiStore store;
  final StockFlow flow;
  const _MoveTile({required this.m, required this.store, required this.flow});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final item = store.item(m.itemId)!;
    final (src, screen) = movementSource(store, m.ref);
    final label = m.type == MovementType.reversal ? 'Undo: ${flowLabel[flow]!.toLowerCase()}' : movementLabel(m.type);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        m.qty >= zero ? Icons.south_west : Icons.north_east,
        color: m.qty >= zero ? RiekiColors.profit : t.colorScheme.onSurfaceVariant,
        size: 20,
      ),
      title: Text('${item.name} · $label'),
      subtitle: Text(
        [fmtDate(m.at), if (src.isNotEmpty) src, if (m.note.isNotEmpty) m.note, if (m.estimated) 'estimated cost'].join(' · '),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('${m.qty > zero ? '+' : ''}${qtyText(m.qty)} ${item.stockUnit}', style: tabular),
          Text(inr(m.value), style: t.textTheme.bodySmall?.merge(tabular)),
        ],
      ),
      onTap: screen == null ? null : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)),
    );
  }
}
