import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../data/db.dart';
import '../data/store.dart';
import '../theme.dart';
import 'common.dart';

/// ₹ per stock unit: 4 decimals below ₹1 (per g / ml), else 2.
String unitCostText(Rational v, String unit) => '${inr(v, scale: v.abs() < one ? 4 : 2)}/$unit';

String _money(Rational v, {bool symbol = true}) => inr(v, scale: v.abs() < one ? 4 : 2, symbol: symbol);

/// "+7.8%" / "−4.3%" / "same".
String changeText(Rational pct) =>
    pct == zero ? 'same' : '${pct > zero ? '+' : '−'}${fixed(pct.abs(), 1)}%';

/// Price up = costs more = red; down = green.
Color changeColor(Rational pct, ThemeData t) =>
    pct > zero ? RiekiColors.loss : (pct < zero ? RiekiColors.profit : t.colorScheme.onSurfaceVariant);

/// "Purchase prices" on an item page: last price, cheaper supplier hint,
/// per-supplier summary and each purchase with its change (docs R20).
class PriceHistorySection extends StatelessWidget {
  final ItemRow item;

  /// How many purchases to list before "Show all".
  final int? limit;
  const PriceHistorySection({super.key, required this.item, this.limit = 6});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final h = store.priceHistory(item.id);
    final u = item.stockUnit;
    if (h.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Purchase prices', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          const Text('No purchase bills for this item yet'),
        ],
      );
    }
    final latest = h.latest!;
    final cheaper = h.cheaperElsewhere;
    final overall = h.overallChangePct;
    final shown = limit == null ? h.entries : h.entries.take(limit!).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Purchase prices', style: t.textTheme.titleSmall)),
            if (overall != null)
              Pill(
                '${changeText(overall)} since ${fmtDate(h.entries.last.point.date)}',
                color: changeColor(overall, t),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Last bought at ${unitCostText(latest.unitCost, u)} on ${fmtDate(latest.date)} '
          'from ${store.supplierLabel(latest.supplier)}',
        ),
        Text('Landed cost: after discounts, with freight share and unclaimable GST.', style: t.textTheme.bodySmall),
        if (cheaper != null)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: RiekiColors.profit.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${store.supplierLabel(cheaper.summary.supplier)} was ${fixed(cheaper.savingPct, 1)}% cheaper: '
              '${unitCostText(cheaper.summary.lastCost, u)} on ${fmtDate(cheaper.summary.lastDate)}',
              style: const TextStyle(color: RiekiColors.profit),
            ),
          ),
        if (h.suppliers.length > 1 || h.suppliers.first.times > 1) ...[
          const SizedBox(height: 12),
          Text('By supplier', style: t.textTheme.labelLarge),
          for (final s in h.suppliers)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(store.supplierLabel(s.supplier)),
              subtitle: Text(
                '${s.times} bill${s.times == 1 ? '' : 's'} · ${qtyText(s.totalQty)} $u'
                '${s.times > 1 ? ' · ${_money(s.lowest)}–${_money(s.highest, symbol: false)} · avg ${_money(s.average)}' : ''}',
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(unitCostText(s.lastCost, u), style: tabular),
                  Text(fmtDate(s.lastDate), style: t.textTheme.bodySmall),
                ],
              ),
            ),
        ],
        const SizedBox(height: 8),
        Text('Each purchase', style: t.textTheme.labelLarge),
        for (final e in shown)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('${store.supplierLabel(e.point.supplier)} · Bill ${e.point.billRef}'),
            subtitle: Text('${fmtDate(e.point.date)} · ${qtyText(e.point.stockQty)} $u'),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(unitCostText(e.point.unitCost, u), style: tabular),
                if (e.changePct != null)
                  Text(
                    changeText(e.changePct!),
                    style: t.textTheme.bodySmall?.copyWith(color: changeColor(e.changePct!, t)),
                  ),
              ],
            ),
          ),
        if (shown.length < h.entries.length)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: Text('${item.name} · prices')),
                    body: ListView(
                      padding: const EdgeInsets.all(18),
                      children: [PriceHistorySection(item: item, limit: null)],
                    ),
                  ),
                ),
              ),
              child: Text('Show all ${h.entries.length} purchases'),
            ),
          ),
      ],
    );
  }
}

/// "Items bought" on a supplier page: last price from this supplier and
/// the change from their previous bill. Tap opens the item.
class SupplierItemsSection extends StatelessWidget {
  final int supplierId;
  final void Function(ItemRow item) onOpen;
  const SupplierItemsSection({super.key, required this.supplierId, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final list = store.itemsBoughtFrom(supplierId);
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Items bought', style: t.textTheme.titleSmall),
        for (final (item, h) in list)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(item.name),
            subtitle: Text(
              'Last ${fmtDate(h.latest!.date)} · ${h.entries.length} bill${h.entries.length == 1 ? '' : 's'}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(unitCostText(h.latest!.unitCost, item.stockUnit), style: tabular),
                    if (h.entries.first.changePct != null)
                      Text(
                        changeText(h.entries.first.changePct!),
                        style: t.textTheme.bodySmall?.copyWith(color: changeColor(h.entries.first.changePct!, t)),
                      ),
                  ],
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
            onTap: () => onOpen(item),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
