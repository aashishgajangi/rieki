import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../items/set_price_dialog.dart' show fullCostOf;

/// docs R8a — what each priced item costs now, to compare after a purchase.
/// Covers items made from what was bought too (their recipe cost moves).
Map<int, Rational> costsOfPricedItems(RiekiStore store) => {
  for (final i in store.activeItems)
    if (i.salePrice != null) i.id: ?fullCostOf(store, i),
};

/// Items whose cost went up since [before] with the price that keeps their
/// margin (most margin lost first).
List<(ItemRow, PriceSuggestion)> priceSuggestions(RiekiStore store, Map<int, Rational> before) {
  final out = <(ItemRow, PriceSuggestion)>[];
  for (final MapEntry(key: id, value: old) in before.entries) {
    final item = store.item(id);
    if (item == null || item.salePrice == null) continue;
    final now = fullCostOf(store, item);
    if (now == null) continue;
    final s = suggestPriceForCost(
      price: item.salePrice!,
      oldCost: old,
      newCost: now,
      gstRate: item.gstRate,
      inclGst: store.pricesInclGst,
    );
    if (s != null) out.add((item, s));
  }
  out.sort((a, b) => (b.$2.marginBefore - b.$2.marginNow).compareTo(a.$2.marginBefore - a.$2.marginNow));
  return out;
}

/// "Costs went up — check your prices": tick the prices to update.
Future<void> showPriceCheck(BuildContext context, RiekiStore store, List<(ItemRow, PriceSuggestion)> list) async {
  if (list.isEmpty) return;
  final chosen = {for (final (i, _) in list) i.id};
  final apply = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final t = Theme.of(c);
        String pctText(Rational p) => '${fixed(p, 1)}%';
        return AlertDialog(
          title: const Text('Costs went up — check your prices'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'These items cost more after this bill. The suggested price keeps the margin you had'
                    '${store.pricesInclGst ? ' (prices including GST, rounded up to the rupee)' : ', rounded up to the rupee'}.',
                    style: t.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final (item, s) in list)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: chosen.contains(item.id),
                      onChanged: (v) => set(() => v == true ? chosen.add(item.id) : chosen.remove(item.id)),
                      title: Text(item.name),
                      subtitle: Text(
                        'Cost ${inr(s.oldCost)} → ${inr(s.newCost)} per ${unitWord(item.stockUnit)} · '
                        'margin ${pctText(s.marginBefore)} → ${pctText(s.marginNow)}',
                      ),
                      secondary: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(inr(s.shownNow), style: t.textTheme.bodySmall?.copyWith(decoration: TextDecoration.lineThrough)),
                          Text(inr(s.shownSuggested), style: t.textTheme.titleMedium),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep prices')),
            FilledButton(
              onPressed: chosen.isEmpty ? null : () => Navigator.pop(c, true),
              child: Text('Update ${chosen.length} ${chosen.length == 1 ? 'price' : 'prices'}'),
            ),
          ],
        );
      },
    ),
  );
  if (apply != true) return;
  await applyPriceSuggestions(store, [for (final x in list) if (chosen.contains(x.$1.id)) x]);
}

Future<void> applyPriceSuggestions(RiekiStore store, List<(ItemRow, PriceSuggestion)> list) async {
  for (final (item, s) in list) {
    await (store.db.update(store.db.items)..where((i) => i.id.equals(item.id))).write(ItemsCompanion(salePrice: Value(s.suggested)));
  }
}
