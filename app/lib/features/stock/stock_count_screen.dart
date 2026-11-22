import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../theme.dart';

/// Stock audit, one class at a time (raw materials, finished goods…):
/// type what is on the shelf; only items you count are changed, and all
/// differences are saved together (docs R22).
class StockCountScreen extends StatefulWidget {
  final StockClass? initial;
  const StockCountScreen({super.key, this.initial});
  @override
  State<StockCountScreen> createState() => _StockCountScreenState();
}

class _StockCountScreenState extends State<StockCountScreen> {
  late StockClass? cls = widget.initial;
  bool blind = false;
  bool saving = false;
  final counted = <int, Rational>{};
  final bad = <int>{};
  final controllers = <int, TextEditingController>{};

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctl(int id) => controllers.putIfAbsent(id, TextEditingController.new);

  Future<void> _save(RiekiStore store, List<ItemRow> items) async {
    final inv = store.inventory;
    final changes = {
      for (final i in items)
        if (counted[i.id] != null && counted[i.id] != inv.onHand('${i.id}')) i.id: counted[i.id]!,
    };
    final same = items.where((i) => counted[i.id] != null).length - changes.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Save the count?'),
        content: Text(
          changes.isEmpty
              ? 'Everything you counted matches the book. Nothing to change.'
              : '${changes.length} item${changes.length == 1 ? '' : 's'} will be corrected to what you counted'
                    '${same > 0 ? ' ($same matched)' : ''}. Shortages are taken out at batch cost; '
                    'extra stock is added at the current cost. This stays in each item\'s history.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Check again')),
          if (changes.isNotEmpty) FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save count')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final before = sumOf(items.map((i) => inv.onHandValue('${i.id}')));
    setState(() => saving = true);
    try {
      await store.stock.recordCounts(changes, note: 'Stock count${cls == null ? '' : ' · ${stockClassLabel[cls]}'}');
    } on MissingCost catch (e) {
      if (mounted) {
        setState(() => saving = false);
        _snack('Nothing saved: ${store.nameOf(e.itemId)} has no cost yet — enter a purchase or a cost for it first.');
      }
      return;
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        _snack('Nothing saved: $e');
      }
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    final after = sumOf(items.map((i) => store.inventory.onHandValue('${i.id}')));
    final diff = after - before;
    _snack('Count saved: ${changes.length} item${changes.length == 1 ? '' : 's'} corrected · '
        'stock value ${diff >= zero ? '+' : '−'}${inr(diff.abs())}');
    Navigator.of(context).pop();
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final inv = store.inventory;
    final all = store.stockItems;
    final present = {for (final i in all) store.stockClassOfItem(i)};
    final items = all.where((i) => cls == null || store.stockClassOfItem(i) == cls).toList();
    final done = items.where((i) => counted[i.id] != null).length;
    final diffs = items.where((i) => counted[i.id] != null && counted[i.id] != inv.onHand('${i.id}')).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock count'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: saving || done == 0 ? null : () => _save(store, items),
              icon: const Icon(Icons.check),
              label: const Text('Save'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in StockClass.values)
                if (present.contains(c))
                  ChoiceChip(
                    label: Text(stockClassLabel[c]!),
                    selected: cls == c,
                    onSelected: (_) => setState(() => cls = c),
                  ),
              ChoiceChip(label: const Text('All items'), selected: cls == null, onSelected: (_) => setState(() => cls = null)),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: blind,
            onChanged: (v) => setState(() => blind = v),
            title: const Text('Hide book quantity while counting'),
            subtitle: const Text('Count first, then compare — the usual audit practice'),
          ),
          Text(
            'Type what is on the shelf. Leave blank what you did not count — it is not changed. '
            '$done of ${items.length} counted${diffs > 0 ? ' · $diffs differ' : ''}.',
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          if (items.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No items in this class')),
          for (final i in items)
            Builder(
              builder: (_) {
                final book = inv.onHand('${i.id}');
                final c = counted[i.id];
                final diff = c == null ? null : c - book;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.name, style: t.textTheme.titleSmall),
                              Text(
                                [
                                  if (!blind || c != null) 'Book ${qtyText(book)} ${i.stockUnit}',
                                  if (cls == null) stockClassLabel[store.stockClassOfItem(i)]!,
                                ].join(' · '),
                                style: t.textTheme.bodySmall,
                              ),
                              if (diff != null && diff != zero)
                                Text(
                                  '${diff > zero ? 'Extra' : 'Short'} ${qtyText(diff.abs())} ${i.stockUnit}',
                                  style: t.textTheme.bodySmall?.copyWith(
                                    color: diff > zero ? RiekiColors.profit : RiekiColors.loss,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              if (diff == zero)
                                Text('Matches', style: t.textTheme.bodySmall?.copyWith(color: RiekiColors.profit)),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 120,
                          child: TextField(
                            controller: _ctl(i.id),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textAlign: TextAlign.right,
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: 'counted',
                              suffixText: i.stockUnit,
                              errorText: bad.contains(i.id) ? 'number' : null,
                            ),
                            onChanged: (v) => setState(() {
                              final s = v.trim();
                              bad.remove(i.id);
                              if (s.isEmpty) {
                                counted.remove(i.id);
                                return;
                              }
                              final r = RegExp(r'^\d+(\.\d+)?$').hasMatch(s) ? d(s) : null;
                              if (r == null) {
                                bad.add(i.id);
                                counted.remove(i.id);
                              } else {
                                counted[i.id] = r;
                              }
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
