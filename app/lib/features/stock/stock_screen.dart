import 'package:flutter/material.dart';

import '../labels/label_screen.dart';
import '../reports/stock_report_screen.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/price_history.dart';
import '../../widgets/help_texts.dart';
import 'opening_stock_screen.dart';
import 'stock_count_screen.dart';
import '../../widgets/decimal_field.dart';

/// Expiry warning window (days).
const expirySoonDays = 7;

Color? expiryColor(DateTime? e) {
  if (e == null) return null;
  final d = daysFromToday(e);
  if (d < 0) return RiekiColors.loss;
  if (d <= expirySoonDays) return Colors.deepOrange;
  return null;
}

String expiryText(DateTime e) {
  final d = daysFromToday(e);
  if (d < 0) return 'Expired ${fmtDate(e)}';
  if (d == 0) return 'Expires today';
  if (d <= expirySoonDays) return 'Expires in $d day${d == 1 ? '' : 's'}';
  return 'Exp ${fmtDate(e)}';
}

class StockScreen extends StatefulWidget {
  const StockScreen({super.key});
  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  String query = '';
  bool alertsOnly = false;
  StockClass? cls;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final inv = store.inventory;
    final items = store.stockItems;
    var totalValue = zero;
    var expired = 0, soon = 0;
    for (final i in items) {
      totalValue += inv.onHandValue('${i.id}');
      final e = store.nearestExpiry(i.id);
      if (e != null) {
        final d = daysFromToday(e);
        if (d < 0) {
          expired++;
        } else if (d <= expirySoonDays) {
          soon++;
        }
      }
    }
    // Value per stock class (docs R22).
    final classOf = {for (final i in items) i.id: store.stockClassOfItem(i)};
    final classValue = <StockClass, Rational>{};
    for (final i in items) {
      final c = classOf[i.id]!;
      classValue[c] = (classValue[c] ?? zero) + inv.onHandValue('${i.id}');
    }
    final shown = items.where((i) {
      if (cls != null && classOf[i.id] != cls) return false;
      if (query.isNotEmpty && !i.name.toLowerCase().contains(query.toLowerCase())) return false;
      if (alertsOnly) {
        final e = store.nearestExpiry(i.id);
        final neg = inv.onHand('${i.id}') < zero;
        return neg || (e != null && daysFromToday(e) <= expirySoonDays) || (store.reorderInfo(i.id)?.low ?? false);
      }
      return true;
    }).toList();

    Widget tile(String label, String value, IconData icon, {Color? color}) => SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: color ?? t.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: t.textTheme.labelMedium),
                    Text(value, style: t.textTheme.titleLarge?.merge(tabular).copyWith(color: color)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          help: store.uses(Module.making) ? Help.stock : Help.stockShop,
          title: 'Stock',
          subtitle: 'Live quantity, value and expiry — from every purchase and use',
          action: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StockReportScreen())),
                icon: const Icon(Icons.summarize_outlined),
                label: const Text('Stock report'),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const OpeningStockScreen())),
                icon: const Icon(Icons.playlist_add),
                label: const Text('Opening stock'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(fullscreenDialog: true, builder: (_) => StockCountScreen(initial: cls)),
                ),
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Stock count'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            tile('Stock value', inr(totalValue), Icons.account_balance_wallet_outlined),
            tile('Expired', '$expired', Icons.dangerous_outlined, color: expired > 0 ? RiekiColors.loss : null),
            tile(
              'Low stock',
              '${store.lowStockItems.length}',
              Icons.trending_down,
              color: store.lowStockItems.isNotEmpty ? Colors.deepOrange : null,
            ),
            tile(
              'Expiring in $expirySoonDays days',
              '$soon',
              Icons.schedule_outlined,
              color: soon > 0 ? Colors.deepOrange : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(label: const Text('All'), selected: cls == null, onSelected: (_) => setState(() => cls = null)),
            for (final c in StockClass.values)
              if (classValue.containsKey(c))
                ChoiceChip(
                  label: Text('${stockClassLabel[c]} · ${inr(classValue[c]!)}'),
                  selected: cls == c,
                  onSelected: (_) => setState(() => cls = cls == c ? null : c),
                ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search stock'),
              ),
            ),
            const SizedBox(width: 12),
            FilterChip(
              label: const Text('Needs attention'),
              selected: alertsOnly,
              onSelected: (v) => setState(() => alertsOnly = v),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (n, i) in shown.indexed) ...[
                if (n > 0) Divider(height: 1, color: t.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                Builder(
                  builder: (_) {
                    final id = '${i.id}';
                    final qty = inv.onHand(id);
                    final e = store.nearestExpiry(i.id);
                    final avg = inv.averageCost(id);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      onTap: () => showEditor(context, StockDetail(itemId: i.id)),
                      title: Text(i.name),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (avg != null) Pill('avg ${inr(avg)}/${i.stockUnit}', color: t.colorScheme.outline),
                            if (e != null) Pill(expiryText(e), color: expiryColor(e) ?? t.colorScheme.tertiary),
                            if (qty < zero) const Pill('Negative stock', color: RiekiColors.loss),
                            if (qty == zero && !(store.reorderInfo(i.id)?.low ?? false))
                              Pill('Out of stock', color: t.colorScheme.error),
                            if (store.reorderInfo(i.id) case final r? when r.low)
                              Pill(
                                'Low · buy ~${qtyText(r.suggest, maxScale: 1)} ${i.stockUnit}',
                                color: Colors.deepOrange,
                              ),
                          ],
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${qtyText(qty)} ${i.stockUnit}',
                            style: t.textTheme.titleSmall
                                ?.merge(tabular)
                                .copyWith(
                                  color: qty < zero
                                      ? RiekiColors.loss
                                      : (qty == zero ? t.colorScheme.onSurfaceVariant : null),
                                ),
                          ),
                          Text(inr(inv.onHandValue(id)), style: t.textTheme.bodySmall?.merge(tabular)),
                        ],
                      ),
                    );
                  },
                ),
              ],
              if (shown.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Nothing to show')),
            ],
          ),
        ),
      ],
    );
  }
}

String movementLabel(MovementType t) => switch (t) {
  MovementType.purchase => 'Purchase',
  MovementType.productionIn => 'Produced',
  MovementType.consumption => 'Used in production',
  MovementType.sale => 'Sold',
  MovementType.wastage => 'Written off',
  MovementType.adjustmentIn => 'Count: found extra',
  MovementType.adjustmentOut => 'Count: shortage',
  MovementType.returnIn => 'Returned in',
  MovementType.returnOut => 'Returned to supplier',
  MovementType.reversal => 'Reversal',
  MovementType.opening => 'Opening stock',
  MovementType.unitChangeOut => 'Unit changed (old unit out)',
  MovementType.unitChangeIn => 'Unit changed (new unit in)',
};

/// The document a movement came from, in words ('' when none).
String movementDoc(RiekiStore store, String? ref) {
  if (ref == null || ref.isEmpty) return '';
  var r = ref;
  var tail = '';
  for (final (suffix, words) in [('-R', ' (reversed)'), ('-E', ' (edited)'), ('-X', ' (changed)')]) {
    if (r.endsWith(suffix)) {
      r = r.substring(0, r.length - suffix.length);
      tail = words;
      break;
    }
  }
  final String doc;
  if (r.startsWith('SL:')) {
    doc = 'Bill ${r.substring(3)}';
  } else if (r.startsWith('CN:')) {
    doc = 'Return ${r.substring(3)}';
  } else if (r.startsWith('DN:')) {
    doc = 'Return to supplier ${r.substring(3)}';
  } else if (r.startsWith('PB')) {
    final b = store.purchaseBills.where((b) => '${b.id}' == r.substring(2)).firstOrNull;
    doc = b == null || b.billNo.isEmpty ? 'Purchase' : 'Purchase bill ${b.billNo}';
  } else if (r.startsWith('PR:')) {
    final no = store.lot(r.substring(3))?.batchNo ?? '';
    doc = no.isEmpty ? 'Batch' : 'Batch $no';
  } else {
    doc = switch (r) { 'COUNT' => 'Stock count', 'WASTE' => 'Write-off', 'OPEN' => 'Opening stock', _ => '' };
  }
  return doc.isEmpty ? '' : '$doc$tail';
}

/// One item: batches, history, count, write-off.
class StockDetail extends StatelessWidget {
  final int itemId;
  const StockDetail({super.key, required this.itemId});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final item = store.item(itemId)!;
    final id = '$itemId';
    final inv = store.inventory;
    final lots = inv.lotsOf(id).where((l) => l.remainingQty > zero).toList()
      ..sort((a, b) => (a.expiry ?? DateTime(9999)).compareTo(b.expiry ?? DateTime(9999)));
    final ordered = store.movements.where((m) => m.itemId == itemId).toList()..sort((a, b) => a.id.compareTo(b.id));
    final proof = stockProof(ordered.map((m) => m.qty));
    final balance = {for (var i = 0; i < ordered.length; i++) ordered[i].id: proof.after[i]};
    final history = ordered.reversed.toList();
    final proven = proof.closing == inv.onHand(id);
    final planning = store.purchasedUnitCost(id);

    return Scaffold(
      appBar: AppBar(
        title: Text(item.name),
        actions: [
          if (store.uses(Module.labels) && store.soldAsOf(item) != SoldAs.loose && (item.salePrice != null || item.mrp != null))
            IconButton(
              tooltip: 'Print packing labels',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LabelScreen(itemId: item.id))),
              icon: const Icon(Icons.label_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('In stock', style: t.textTheme.labelMedium),
                    Text(
                      '${qtyText(inv.onHand(id))} ${item.stockUnit}',
                      style: t.textTheme.headlineSmall?.merge(tabular),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Value', style: t.textTheme.labelMedium),
                  Text(inr(inv.onHandValue(id)), style: t.textTheme.headlineSmall?.merge(tabular)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            planning == null
                ? 'No cost known yet'
                : '${store.uses(Module.making) ? 'Cost used in recipes' : 'Current cost'}: ${inr(planning, scale: 4)}/${item.stockUnit} (${store.costSource(id)})',
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => _CountDialog(store: store, item: item),
                ),
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Physical count'),
              ),
              OutlinedButton.icon(
                onPressed: inv.onHand(id) > zero
                    ? () => showDialog(
                        context: context,
                        builder: (_) => _WriteOffDialog(store: store, item: item),
                      )
                    : null,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('Write off'),
              ),
            ],
          ),
          if (item.kind != ItemKind.manufactured) ...[
            const SizedBox(height: 20),
            PriceHistorySection(item: item),
          ],
          const SizedBox(height: 20),
          Text('Batches in stock (used first at top)', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          if (lots.isEmpty) const Text('No stock'),
          for (final l in lots)
            Builder(
              builder: (_) {
                final row = store.lot(l.id);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    '${qtyText(l.remainingQty)} ${item.stockUnit} @ ${inr(l.unitCost, scale: 4)}'
                    '${row != null && row.batchNo.isNotEmpty ? ' · batch ${row.batchNo}' : ''}',
                    style: tabular,
                  ),
                  subtitle: Text('Received ${fmtDate(l.receivedAt)}'),
                  trailing: l.expiry == null
                      ? null
                      : Pill(expiryText(l.expiry!), color: expiryColor(l.expiry) ?? t.colorScheme.tertiary),
                );
              },
            ),
          const SizedBox(height: 16),
          Text('Stock proof', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'In +${qtyText(proof.inQty)}  −  Out ${qtyText(proof.outQty)}  =  ${qtyText(proof.closing)} ${item.stockUnit}',
                    style: t.textTheme.titleMedium?.merge(tabular),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        proven ? Icons.verified_outlined : Icons.error_outline,
                        size: 18,
                        color: proven ? RiekiColors.profit : t.colorScheme.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          proven
                              ? 'Matches the stock shown above. Every entry is listed below.'
                              : 'Does not match the stock shown above (${qtyText(inv.onHand(id))}). Please report this.',
                          style: t.textTheme.bodySmall?.copyWith(color: proven ? null : t.colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Every entry (newest first)', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          for (final m in history)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                m.qty >= zero ? Icons.south_west : Icons.north_east,
                color: m.qty >= zero ? RiekiColors.profit : t.colorScheme.onSurfaceVariant,
                size: 20,
              ),
              title: Text(
                '${movementLabel(m.type)}${m.note.isNotEmpty ? ' — ${m.note}' : ''}'
                '${m.estimated ? ' (estimated cost)' : ''}',
              ),
              subtitle: Text([fmtDate(m.at), movementDoc(store, m.ref)].where((x) => x.isNotEmpty).join(' · ')),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${m.qty > zero ? '+' : ''}${qtyText(m.qty)} ${item.stockUnit}', style: tabular),
                  Text(
                    'stock ${qtyText(balance[m.id]!)}',
                    style: t.textTheme.bodySmall?.merge(tabular).copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          if (history.isEmpty) const Text('No movements yet'),
        ],
      ),
    );
  }
}

class _CountDialog extends StatefulWidget {
  final RiekiStore store;
  final ItemRow item;
  const _CountDialog({required this.store, required this.item});
  @override
  State<_CountDialog> createState() => _CountDialogState();
}

class _CountDialogState extends State<_CountDialog> {
  late Rational counted = widget.store.inventory.onHand('${widget.item.id}');
  final note = TextEditingController();
  String? error;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final system = widget.store.inventory.onHand('${it.id}');
    final diff = counted - system;
    return AlertDialog(
      title: Text('Count ${it.name}'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('System says ${qtyText(system)} ${it.stockUnit}'),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(child: Text('Actually counted')),
                DecimalField(
                  value: counted,
                  suffix: it.stockUnit,
                  width: 150,
                  onChanged: (v) => setState(() => counted = v),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              diff == zero
                  ? 'Matches — nothing to record'
                  : diff > zero
                  ? 'Extra ${qtyText(diff)} ${it.stockUnit} will be added at current cost'
                  : 'Shortage ${qtyText(-diff)} ${it.stockUnit} will be recorded as a loss',
              style: TextStyle(color: diff < zero ? RiekiColors.loss : null),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Banner2(error!)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: diff == zero
              ? null
              : () async {
                  try {
                    await widget.store.stock.recordCount(it.id, counted, note: note.text.trim());
                    if (context.mounted) Navigator.pop(context);
                  } on MissingCost {
                    setState(() => error = 'No cost known for ${it.name}. Enter a purchase or a typed cost first.');
                  }
                },
          child: const Text('Record count'),
        ),
      ],
    );
  }
}

class _WriteOffDialog extends StatefulWidget {
  final RiekiStore store;
  final ItemRow item;
  const _WriteOffDialog({required this.store, required this.item});
  @override
  State<_WriteOffDialog> createState() => _WriteOffDialogState();
}

class _WriteOffDialogState extends State<_WriteOffDialog> {
  Rational qty = one;
  String? lotId;
  String reason = 'Expired';
  String? error;

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final lots = widget.store.inventory.lotsOf('${it.id}').where((l) => l.remainingQty > zero).toList();
    return AlertDialog(
      title: Text('Write off ${it.name}'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final r in ['Expired', 'Damaged', 'Spilled', 'Other'])
                  ChoiceChip(label: Text(r), selected: reason == r, onSelected: (_) => setState(() => reason = r)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(child: Text('Quantity')),
                DecimalField(value: qty, allowZero: false, suffix: it.stockUnit, width: 150, onChanged: (v) => qty = v),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: lotId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'From batch'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Automatic (oldest expiry first)')),
                for (final l in lots)
                  DropdownMenuItem(
                    value: l.id,
                    child: Text(
                      '${qtyText(l.remainingQty)} ${it.stockUnit}'
                      '${l.expiry != null ? ' · ${expiryText(l.expiry!)}' : ' · received ${fmtDate(l.receivedAt)}'}',
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => lotId = v),
            ),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Banner2(error!)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            try {
              await widget.store.stock.writeOff(it.id, qty, lotId: lotId, note: reason);
              if (context.mounted) Navigator.pop(context);
            } on InsufficientStock catch (e) {
              setState(
                () => error =
                    'Only ${qtyText(e.available)} ${it.stockUnit} available'
                    '${lotId != null ? ' in this batch' : ''}.',
              );
            }
          },
          child: const Text('Write off'),
        ),
      ],
    );
  }
}
