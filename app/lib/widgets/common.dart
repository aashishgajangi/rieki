import 'package:flutter/material.dart';

/// Page header with title, subtitle and optional action.
class PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? action;

  /// Plain-language help shown from a "?" button next to the title.
  final List<(String, String)>? help;
  const PageHeader({super.key, required this.title, required this.subtitle, this.action, this.help});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 12,
      spacing: 16,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(title, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
                if (help != null)
                  IconButton(
                    tooltip: 'How does this work?',
                    onPressed: () => showHelp(context, title, help!),
                    icon: Icon(Icons.help_outline, color: t.colorScheme.primary),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
          ],
        ),
        ?action,
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 44, color: t.colorScheme.outline),
          const SizedBox(height: 12),
          Text(title, style: t.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color? color;
  const Pill(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = color ?? t.colorScheme.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, color: c, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Opens [child] as a right-side panel on wide screens, full screen on phones.
Future<T?> showEditor<T>(BuildContext context, Widget child) {
  final wide = MediaQuery.sizeOf(context).width >= 840;
  if (!wide) {
    return Navigator.of(context).push<T>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => child));
  }
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black26,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => Align(
      alignment: Alignment.centerRight,
      child: Material(
        elevation: 8,
        child: SizedBox(width: 560, height: double.infinity, child: child),
      ),
    ),
    transitionBuilder: (_, a, _, w) => SlideTransition(
      position: Tween(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
      child: w,
    ),
  );
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// 05 Nov 2026
String fmtDate(DateTime d) => '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Days from today to [d] (negative = past).
int daysFromToday(DateTime d) => dateOnly(d).difference(dateOnly(DateTime.now())).inDays;

/// Small tappable date field.
class DateButton extends StatelessWidget {
  final DateTime? value;
  final String label;
  final ValueChanged<DateTime?> onChanged;
  final bool clearable;
  const DateButton({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
    this.clearable = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.event_outlined, size: 18),
          label: Text(value == null ? label : fmtDate(value!)),
          onPressed: () async {
            final now = DateTime.now();
            final d = await showDatePicker(
              context: context,
              initialDate: value ?? now,
              firstDate: DateTime(now.year - 5),
              lastDate: DateTime(now.year + 10),
            );
            if (d != null) onChanged(d);
          },
        ),
        if (clearable && value != null)
          IconButton(onPressed: () => onChanged(null), icon: const Icon(Icons.close, size: 16), tooltip: 'Clear'),
      ],
    );
  }
}

/// Inline error / info banner.
class Banner2 extends StatelessWidget {
  final String text;
  final bool error;
  const Banner2(this.text, {super.key, this.error = true});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: error ? t.colorScheme.errorContainer : Colors.amber.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: TextStyle(color: error ? t.colorScheme.onErrorContainer : null)),
    );
  }
}

/// Bottom sheet with simple step-by-step help.
Future<void> showHelp(BuildContext context, String title, List<(String, String)> points) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (c) {
    final t = Theme.of(c);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.8),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: t.colorScheme.tertiary),
                const SizedBox(width: 8),
                Text(title, style: t.textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 12),
            for (final (i, (head, body)) in points.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: t.colorScheme.primaryContainer,
                      child: Text('${i + 1}', style: TextStyle(fontSize: 12, color: t.colorScheme.onPrimaryContainer)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(head, style: t.textTheme.titleSmall),
                          const SizedBox(height: 2),
                          Text(body, style: t.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Got it')),
          ],
        ),
      ),
    );
  },
);
