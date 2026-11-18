import 'package:flutter/material.dart';

import '../theme.dart';

/// One thing a task needs (master plan §4.4 "complete this first").
class Need {
  final String label;
  final bool ok;

  /// Fix buttons: (label, action). The screen stays as it was; when the
  /// owner comes back, the list is checked again.
  final List<(String, VoidCallback)> fixes;
  const Need(this.label, this.ok, [this.fixes = const []]);
}

/// "Complete this first": what is ready ✓ and what is missing ✗, each with
/// a direct fix. Shown only when something is missing.
class NeedsFirst extends StatelessWidget {
  final String title;
  final List<Need> needs;
  const NeedsFirst({super.key, this.title = 'Complete this first', required this.needs});

  bool get ready => needs.every((n) => n.ok);

  @override
  Widget build(BuildContext context) {
    if (ready) return const SizedBox.shrink();
    final t = Theme.of(context);
    return Card(
      color: t.colorScheme.errorContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.checklist, color: t.colorScheme.error),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: t.textTheme.titleSmall)),
              ],
            ),
            const SizedBox(height: 8),
            for (final n in needs)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      n.ok ? Icons.check_circle : Icons.cancel,
                      size: 20,
                      color: n.ok ? RiekiColors.profit : t.colorScheme.error,
                    ),
                    Text(n.label),
                    if (!n.ok)
                      for (final (label, onTap) in n.fixes)
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                          onPressed: onTap,
                          child: Text(label),
                        ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
