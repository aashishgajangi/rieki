import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/stock_service.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import '../../widgets/decimal_field.dart';

/// Stock already on the shelf when starting with Rieki (docs R14).
class OpeningStockScreen extends StatefulWidget {
  const OpeningStockScreen({super.key});
  @override
  State<OpeningStockScreen> createState() => _OpeningStockScreenState();
}

class _OpeningStockScreenState extends State<OpeningStockScreen> {
  final lines = <int, OpeningLine>{};
  String query = '';
  String? error;
  bool saving = false;

  Rational? _knownCost(RiekiStore store, int itemId) {
    try {
      if (store.formulaForItem(itemId) != null) return FormulaCoster(store).unitCostOf('$itemId');
      return store.purchasedUnitCost('$itemId');
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final items = store.activeItems
        .where((i) => query.isEmpty || i.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    for (final i in store.activeItems) {
      lines.putIfAbsent(i.id, () => OpeningLine(i.id)..unitCost = _knownCost(store, i.id));
    }
    final entered = lines.values.where((l) => l.qty > zero).toList();
    final value = sumOf(entered.where((l) => l.unitCost != null).map((l) => l.qty * l.unitCost!));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Opening stock'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: entered.isEmpty || saving ? null : () => _save(store, entered),
              icon: const Icon(Icons.check),
              label: Text('Save ${entered.length}'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Banner2(
            'Enter what is on your shelf TODAY, before using Rieki for purchases. '
            'Cost = what you paid per unit (from your last bill). This is not a purchase and not profit.',
            error: false,
          ),
          const SizedBox(height: 10),
          if (error != null) ...[Banner2(error!), const SizedBox(height: 10)],
          TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search items'),
          ),
          const SizedBox(height: 10),
          for (final i in items)
            Builder(
              builder: (_) {
                final l = lines[i.id]!;
                final now = store.inventory.onHand('${i.id}');
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 170,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.name, style: t.textTheme.titleSmall),
                              if (now != zero)
                                Text('already in Rieki: ${qtyText(now)} ${i.stockUnit}', style: t.textTheme.bodySmall),
                            ],
                          ),
                        ),
                        DecimalField(
                          value: l.qty,
                          suffix: i.stockUnit,
                          width: 120,
                          onChanged: (v) => setState(() => l.qty = v),
                        ),
                        DecimalField.optional(
                          value: l.unitCost,
                          prefix: '₹',
                          suffix: '/${i.stockUnit}',
                          hint: 'cost',
                          width: 140,
                          onOptionalChanged: (v) => setState(() => l.unitCost = v),
                        ),
                        if (i.expiryTracked)
                          DateButton(
                            value: l.expiry,
                            label: 'Expiry',
                            clearable: true,
                            onChanged: (d) => setState(() => l.expiry = d),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          if (entered.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('${entered.length} items · opening stock value ${inr(value)}', style: t.textTheme.titleSmall),
            ),
        ],
      ),
    );
  }

  Future<void> _save(RiekiStore store, List<OpeningLine> entered) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Save opening stock?'),
        content: Text('${entered.length} items will be added to stock as "Opening stock".'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Check again')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => saving = true);
    try {
      await store.stock.postOpeningStock(entered);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() {
        saving = false;
        error = e is ArgumentError ? '${e.message}' : '$e';
      });
    }
  }
}
