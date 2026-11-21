import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../data/store.dart';
import 'decimal_field.dart';

/// GST slabs in use (0, 5, 18, 40 %, plus 3 % and 0.25 % for a few goods).
const gstSlabs = ['0', '5', '18', '40', '3', '0.25'];

/// Choosing an item's GST rate — never silently pre-set.
/// [forSale]: the GST charged to customers (must be chosen); otherwise the
/// GST usually on the supplier's bill (only pre-fills purchases, can be
/// skipped: each purchase then takes the rate from its bill).
class GstChoice extends StatelessWidget {
  final Rational? value;
  final ValueChanged<Rational?> onChanged;
  final bool forSale;
  final String? error;
  const GstChoice({super.key, required this.value, required this.onChanged, required this.forSale, this.error});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final other = value != null && !gstSlabs.any((g) => d(g) == value);
    final food = context.getInheritedWidgetOfExactType<AppScope>()?.notifier?.pack.foodLabels ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(forSale ? 'GST you charge customers' : "GST on the supplier's bill", style: t.textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(
          forSale
              ? 'Printed on your bills. ${food ? 'Most packed food is 5% — c' : 'C'}heck the rate for your product (HSN) with your CA.'
              : 'Only fills in purchases for you; each purchase can use the rate on its bill. Not sure? Skip.',
          style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final g in gstSlabs)
              ChoiceChip(label: Text('$g%'), selected: value == d(g), onSelected: (_) => onChanged(d(g))),
            if (!forSale) ChoiceChip(label: const Text('Not sure — skip'), selected: value == null, onSelected: (_) => onChanged(null)),
            DecimalField.optional(
              key: ValueKey('gst-other-${other ? 'y' : 'n'}'),
              value: other ? value : null,
              suffix: '%',
              hint: 'other',
              width: 90,
              onOptionalChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(error!, style: TextStyle(color: t.colorScheme.error)),
          ),
      ],
    );
  }
}
