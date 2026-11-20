import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../theme.dart';

/// Picture of where GST sits in a price (docs R26a): inside it (inclusive)
/// or added on top (exclusive). [price] is what is typed.
class GstSplit extends StatelessWidget {
  final Rational price;
  final Rational rate;
  final bool inclusive;

  /// Settings shows a sample price, not a real one.
  final bool example;
  const GstSplit({super.key, required this.price, required this.rate, required this.inclusive, this.example = false});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final before = inclusive ? priceBeforeGst(price, rate) : price;
    final pays = inclusive ? price : priceWithGst(price, rate);
    final gst = roundMoney(pays - roundMoney(before));
    final goods = t.colorScheme.primary;
    const tax = RiekiColors.accent;
    // Bar lengths: the GST part is small at 5%, so give it a readable minimum.
    final gstFlex = (gst / pays * hundred).toDouble().clamp(24, 60).round();
    Widget part(Color c, int flex, String text, {bool dashed = false}) => Expanded(
      flex: flex,
      child: Container(
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.withValues(alpha: dashed ? .18 : .85),
          border: dashed ? Border.all(color: c, width: 1.5) : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.fade,
          softWrap: false,
          style: t.textTheme.labelMedium?.copyWith(
            color: dashed ? t.colorScheme.onSurface : (c == tax ? Colors.black : t.colorScheme.onPrimary),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.colorScheme.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            inclusive
                ? 'Price ${inr(price)}: customer pays ${inr(pays)}. GST is inside the price.'
                : 'Price ${inr(price)}: customer pays ${inr(pays)}. GST is added on top.',
            style: t.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          if (inclusive)
            // One box = the price; GST is a slice of it.
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                border: Border.all(color: t.colorScheme.onSurface.withValues(alpha: .6), width: 1.5),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  part(goods, 100 - gstFlex, inr(roundMoney(before))),
                  const SizedBox(width: 3),
                  part(tax, gstFlex, inr(gst)),
                ],
              ),
            )
          else
            // The price box, then GST outside it.
            Row(
              children: [
                Expanded(
                  flex: 100 - gstFlex,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      border: Border.all(color: t.colorScheme.onSurface.withValues(alpha: .6), width: 1.5),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(children: [part(goods, 1, inr(price))]),
                  ),
                ),
                const SizedBox(width: 4),
                Text('+', style: t.textTheme.titleMedium),
                const SizedBox(width: 4),
                Expanded(flex: gstFlex, child: Row(children: [part(tax, 1, inr(gst), dashed: true)])),
              ],
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _legend(context, goods, 'Your price (you keep)'),
              _legend(context, tax, 'GST ${qtyText(rate)}% (goes to government)'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${example ? 'Example. ' : ''}Profit is always worked out on ${inr(roundMoney(before))}, without GST.',
            style: t.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _legend(BuildContext context, Color c, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 6),
      Flexible(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
    ],
  );
}
