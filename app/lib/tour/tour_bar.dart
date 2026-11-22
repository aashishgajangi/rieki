import 'package:flutter/material.dart';

import '../data/store.dart';
import '../features/items/item_editor.dart';
import '../main.dart' show AppHost;
import '../shell.dart' show ShellNav;
import '../widgets/common.dart' show showEditor;
import 'tour.dart';

/// The guide at the bottom of every screen while the example tour runs:
/// what this step is, a button that does it, then what changed and Next.
class TourBar extends StatefulWidget {
  const TourBar({super.key});
  @override
  State<TourBar> createState() => _TourBarState();
}

class _TourBarState extends State<TourBar> {
  bool small = false;

  @override
  Widget build(BuildContext context) {
    final tour = TourScope.of(context);
    if (tour == null || !tour.active) return const SizedBox.shrink();
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final step = tour.step;
    final n = tour.steps.length;
    final lookOnly = step.action.isEmpty;
    final done = tour.shown || lookOnly;

    Future<void> act() async {
      await tour.doStep(store);
      if (context.mounted && tour.error == null) ShellNav.go(context, step.section);
    }

    void next() {
      tour.next();
      final s = tour.step;
      // A step with nothing to do shows its screen at once.
      if (s.action.isEmpty) ShellNav.go(context, s.section);
    }

    return Material(
      elevation: 0,
      color: t.colorScheme.primaryContainer,
      shape: Border(top: BorderSide(color: t.colorScheme.primary, width: 2)),
      child: SafeArea(
        top: false,
        child: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: t.colorScheme.primary, borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        'PRACTICE · ${tour.index + 1}/$n',
                        style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onPrimary, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        step.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: small ? 'Show the guide' : 'Make the guide small',
                      icon: Icon(small ? Icons.expand_less : Icons.expand_more),
                      onPressed: () => setState(() => small = !small),
                    ),
                    IconButton(
                      tooltip: 'End practice',
                      icon: const Icon(Icons.close),
                      onPressed: () => _end(context),
                    ),
                  ],
                ),
                if (!small) ...[
                  LinearProgressIndicator(value: (tour.index + (done ? 1 : 0)) / n, borderRadius: BorderRadius.circular(4)),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .3),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(step.intro, style: t.textTheme.bodyMedium),
                          if (done && step.result(store).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: t.colorScheme.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: t.colorScheme.primary.withValues(alpha: .5)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.check_circle, size: 20, color: t.colorScheme.primary),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(step.result(store), style: t.textTheme.bodyMedium)),
                                ],
                              ),
                            ),
                          ],
                          if (tour.error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(tour.error!, style: TextStyle(color: t.colorScheme.error)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (done && step.peekLabel != null)
                        TextButton(
                          onPressed: () {
                            final it = store.activeItems.firstOrNull;
                            if (it != null) showEditor(context, ItemEditor(item: it));
                          },
                          child: Text(step.peekLabel!),
                        ),
                      if (!done)
                        FilledButton.icon(
                          onPressed: tour.busy ? null : act,
                          icon: tour.busy
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.play_arrow),
                          label: Text(step.action),
                        )
                      else if (!tour.last)
                        FilledButton.icon(onPressed: next, icon: const Icon(Icons.arrow_forward), label: const Text('Next')),
                      if (tour.last) ...[
                        OutlinedButton(onPressed: () => _end(context, again: true), child: const Text('Practice again')),
                        FilledButton(onPressed: () => _end(context), child: const Text('Start my real business')),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _end(BuildContext context, {bool again = false}) async {
    final host = AppHost.of(context);
    final kind = TourScope.of(context)?.kind;
    // Mid-tour: ask first. After the last step it simply ends.
    if (!again && !(TourScope.of(context)?.last ?? false)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('End practice?'),
          content: const Text('The example data is deleted. Your real business is not touched.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep practising')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('End practice')),
          ],
        ),
      );
      if (ok != true) return;
    }
    await host?.endPractice();
    if (again && kind != null) await host?.startPractice(kind);
  }
}
