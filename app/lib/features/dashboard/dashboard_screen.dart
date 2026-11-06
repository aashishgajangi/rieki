import 'package:flutter/material.dart';

import 'package:rieki_core/rieki_core.dart';

import '../../data/store.dart';
import '../../widgets/common.dart';

/// Placeholder dashboard. Real figures arrive once the database lands (M1+).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final store = AppScope.of(context);
    // Two columns on phones, fixed-width tiles on larger screens.
    final screenW = MediaQuery.sizeOf(context).width;
    final tileWidth = screenW < 600 ? (screenW - 48 - 16) / 2 : 240.0;
    final tiles = [
      ('Items', '${store.activeItems.length}', Icons.category_outlined),
      ('${store.pack.formulaTerm}s', '${store.formulas.length}', Icons.science_outlined),
      ('Suppliers', '${store.suppliers.length}', Icons.local_shipping_outlined),
      ('Today\'s sales', '—', Icons.receipt_long_outlined),
      (
        'Stock value',
        inr(sumOf(store.activeItems.map((i) => store.inventory.onHandValue('${i.id}')))),
        Icons.inventory_2_outlined,
      ),
      (
        'Expiring in 7 days',
        '${store.activeItems.where((i) {
          final e = store.nearestExpiry(i.id);
          return e != null && daysFromToday(e) <= 7;
        }).length}',
        Icons.schedule_outlined,
      ),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Namaste, ${store.business?.name ?? ''}',
            style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Your business at a glance. Live numbers appear once purchases and sales are recorded.',
            style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final (label, value, icon) in tiles)
                SizedBox(
                  width: tileWidth,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, color: t.colorScheme.primary),
                          const SizedBox(height: 12),
                          Text(label, style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              value,
                              style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
