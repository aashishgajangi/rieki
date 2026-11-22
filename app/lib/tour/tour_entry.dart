import 'package:flutter/material.dart';

import '../main.dart' show AppHost;
import 'tour.dart';

/// "See how Rieki works" — starts the guided example in a practice book.
class TourEntry extends StatelessWidget {
  /// Compact: one line with two buttons (Home checklist).
  final bool compact;
  const TourEntry({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    void go(TourKind k) => AppHost.of(context)?.startPractice(k);
    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () => go(TourKind.maker),
          icon: const Icon(Icons.bakery_dining_outlined),
          label: const Text('I make products (sweet shop)'),
        ),
        OutlinedButton.icon(
          onPressed: () => go(TourKind.shop),
          icon: const Icon(Icons.storefront_outlined),
          label: const Text('I buy and sell (stationery shop)'),
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.colorScheme.secondaryContainer.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.school_outlined, color: t.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text('New to Rieki? See how it works first', style: t.textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            compact
                ? 'A 5-minute guided example with practice data — nothing touches your real data.'
                : 'Follow an example business through one day — buy, make, sell, profit — step by step with '
                      'practice data. Takes 5 minutes; nothing touches your real data.',
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          buttons,
        ],
      ),
    );
  }
}
