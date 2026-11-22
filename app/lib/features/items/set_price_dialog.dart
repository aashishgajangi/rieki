import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/decimal_field.dart';

/// Current full cost per stock unit (recipe cost + overhead, or purchase cost).
Rational? fullCostOf(RiekiStore store, ItemRow item) {
  try {
    final f = store.formulaForItem(item.id);
    if (f != null) return FormulaCoster(store).unitCostOf('${item.id}') + f.overheadPerUnit;
    return store.purchasedUnitCost('${item.id}');
  } catch (_) {
    return null;
  }
}

/// Quick "what should I charge?" box. Returns true when a price was saved.
Future<bool?> showSetPrice(BuildContext context, RiekiStore store, ItemRow item) => showDialog<bool>(
  context: context,
  builder: (_) => _SetPriceDialog(store: store, item: item),
);

class _SetPriceDialog extends StatefulWidget {
  final RiekiStore store;
  final ItemRow item;
  const _SetPriceDialog({required this.store, required this.item});
  @override
  State<_SetPriceDialog> createState() => _SetPriceDialogState();
}

class _SetPriceDialogState extends State<_SetPriceDialog> {
  /// What is typed: including GST when Settings says so (docs R26a).
  late final bool incl = widget.store.pricesInclGst;
  late Rational? price = widget.item.salePrice == null
      ? null
      : (incl ? priceWithGst(widget.item.salePrice!, widget.item.gstRate) : widget.item.salePrice);
  int gen = 0;

  /// Before GST (how prices are stored and profit is worked out).
  Rational? get _before => price == null ? null : (incl ? priceBeforeGst(price!, widget.item.gstRate) : price);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final item = widget.item;
    final cost = fullCostOf(widget.store, item);
    final gst = widget.store.salesSvc.chargesGst;
    final u = unitWord(item.stockUnit);
    return AlertDialog(
      title: Text('Selling price · ${item.name}'),
      // Scrolls on a small phone with the keyboard open (6a, 2026-11-22).
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              cost == null
                  ? 'Cost not known yet (${widget.store.uses(Module.making) ? 'add a recipe or purchase' : 'enter a purchase or the item\'s cost'}).' : 'Your cost: ${inr(cost)} per $u',
              style: t.textTheme.titleSmall,
            ),
            if (cost != null) ...[
              const SizedBox(height: 10),
              const Text('Pick a profit margin:'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in [20, 30, 40, 50])
                    Builder(
                      builder: (_) {
                        final ex = priceForMargin(cost, di(m));
                        final p = ceilToStep(incl ? priceWithGst(ex, item.gstRate) : ex, one);
                        return ActionChip(
                          label: Text('${inr(p)} · ${fixed(marginPctOf(incl ? priceBeforeGst(p, item.gstRate) : p, cost), 0)}% margin'),
                          onPressed: () => setState(() {
                            price = p;
                            gen++;
                          }),
                        );
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: Text(gst ? 'Price per $u (${incl ? 'incl.' : 'before'} GST)' : 'Price per $u')),
                DecimalField.optional(
                  key: ValueKey(gen),
                  value: price,
                  prefix: '₹',
                  width: 140,
                  onOptionalChanged: (v) => setState(() => price = v),
                ),
              ],
            ),
            if (price != null && price! > zero) ...[
              const SizedBox(height: 8),
              if (gst && incl)
                Text('${inr(_before!)} + ${qtyText(item.gstRate)}% GST · customer pays ${inr(price!)}'),
              if (gst && !incl)
                Text('Customer pays ${inr(priceWithGst(price!, item.gstRate))} incl. ${qtyText(item.gstRate)}% GST'),
              if (cost != null)
                Text(
                  'Profit ${inr(_before! - cost)} per $u (${fixed(marginPctOf(_before!, cost), 1)}% margin)',
                  style: TextStyle(color: _before! >= cost ? RiekiColors.profit : RiekiColors.loss),
                ),
            ],
          ],
        ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: price == null || price! <= zero
              ? null
              : () async {
                  await (widget.store.db.update(
                    widget.store.db.items,
                  )..where((i) => i.id.equals(item.id))).write(ItemsCompanion(salePrice: Value(_before)));
                  if (context.mounted) Navigator.pop(context, true);
                },
          child: const Text('Save price'),
        ),
      ],
    );
  }
}
