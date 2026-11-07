import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../data/db.dart';
import '../data/store.dart';
import '../theme.dart';

/// "With current stock you can make N batches — X runs out first."
class CapacityNote extends StatelessWidget {
  final FormulaRow formula;
  const CapacityNote({super.key, required this.formula});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final cap = store.capacity(formula);
    if (cap == null || cap.limitingLine == null) return const SizedBox.shrink();
    final lines = store.linesOf(formula.id);
    final limiting = cap.limitingLine! < lines.length ? store.item(lines[cap.limitingLine!].itemId)?.name : null;
    final n = cap.batches;
    final ok = n > BigInt.zero;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: ok ? t.colorScheme.primaryContainer : t.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            ok ? Icons.inventory_2_outlined : Icons.warning_amber_rounded,
            color: ok ? t.colorScheme.onPrimaryContainer : t.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ok
                  ? 'With current stock you can make $n batch${n == BigInt.one ? '' : 'es'}'
                        '${limiting == null ? '' : ' — $limiting runs out first'}.'
                  : 'Not enough stock for one batch${limiting == null ? '' : ' — short of $limiting'}. '
                        'Enter a purchase first.',
              style: TextStyle(color: ok ? t.colorScheme.onPrimaryContainer : t.colorScheme.onErrorContainer),
            ),
          ),
          if (ok && cap.perLine.isNotEmpty)
            Text(
              '${qtyText(cap.perLine[cap.limitingLine!], maxScale: 1)}×',
              style: tabular.copyWith(color: RiekiColors.profit, fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }
}
