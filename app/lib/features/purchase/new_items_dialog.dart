import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/stock_service.dart';
import '../../data/store.dart';
import '../../import/bill_to_draft.dart';
import '../../widgets/decimal_field.dart';

/// Review new items before they are created from bill lines (docs R21):
/// name, stock unit, pack size ("1 Bag = 50 kg") and GST, prefilled from
/// the bill. Returns the ticked choices, or null if cancelled.
Future<List<NewItemChoice>?> showNewItemsDialog(
  BuildContext context,
  RiekiStore store,
  List<PurchaseLineDraft> lines, {
  bool billChargesGst = true,
}) {
  final choices = [for (final l in lines) NewItemChoice(l, suggestionFor(l, billChargesGst: billChargesGst))];
  final picked = {for (final c in choices) c: true};
  final units = <String>{...store.pack.preferredUnits, ...Units.all.map((u) => u.code)}.toList();
  return showDialog<List<NewItemChoice>>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) {
        final t = Theme.of(c);
        final names = [for (final ch in choices) if (picked[ch]!) ch.name.trim().toLowerCase()];
        final emptyName = choices.any((ch) => picked[ch]! && ch.name.trim().isEmpty);
        final n = picked.values.where((v) => v).length;
        return AlertDialog(
          title: Text(lines.length == 1 ? 'New item from the bill' : 'New items from the bill'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Check the name and unit. Stock and recipes use the stock unit.', style: t.textTheme.bodySmall),
                  for (final ch in choices) ...[
                    const Divider(height: 24),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (choices.length > 1)
                          Checkbox(value: picked[ch], onChanged: (v) => setState(() => picked[ch] = v ?? false)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('On bill: ${ch.line.billText}${ch.line.billUnit.isEmpty ? '' : ' (${ch.line.billUnit})'}',
                                  style: t.textTheme.bodySmall),
                              const SizedBox(height: 6),
                              TextFormField(
                                initialValue: ch.name,
                                enabled: picked[ch],
                                decoration: const InputDecoration(labelText: 'Item name', isDense: true),
                                onChanged: (v) => setState(() => ch.name = v),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  DropdownMenu<String>(
                                    initialSelection: ch.stockUnit,
                                    enabled: picked[ch]!,
                                    width: 130,
                                    label: const Text('Stock unit'),
                                    dropdownMenuEntries: [for (final u in units) DropdownMenuEntry(value: u, label: u)],
                                    onSelected: (u) => setState(() {
                                      if (u == null) return;
                                      // Pack size is in the old unit; drop it if the unit kind changes.
                                      final old = Units.byCode(ch.stockUnit), now = Units.byCode(u);
                                      if (ch.pack != null && old != null && now != null && old.dimension == now.dimension) {
                                        ch.pack = (ch.pack!.$1, ch.pack!.$2 * old.factor / now.factor);
                                      } else if (old?.dimension != now?.dimension) {
                                        ch.pack = null;
                                      }
                                      ch.stockUnit = u;
                                    }),
                                  ),
                                  SizedBox(
                                    width: 150,
                                    child: TextFormField(
                                      initialValue: ch.shelfLifeDays?.toString() ?? '',
                                      enabled: picked[ch],
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'Shelf life (days)',
                                        hintText: 'optional',
                                        isDense: true,
                                      ),
                                      onChanged: (v) => setState(() {
                                        final n = int.tryParse(v.trim());
                                        ch.shelfLifeDays = n != null && n > 0 ? n : null;
                                      }),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text('GST '),
                                      DecimalField(
                                        value: ch.gstRate,
                                        suffix: '%',
                                        width: 80,
                                        onChanged: (v) => setState(() => ch.gstRate = v),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (ch.pack != null)
                                CheckboxListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  controlAffinity: ListTileControlAffinity.leading,
                                  value: true,
                                  onChanged: (_) => setState(() => ch.pack = null),
                                  title: Text('1 ${ch.pack!.$1} = ${qtyText(ch.pack!.$2)} ${ch.stockUnit}'),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (names.toSet().length < names.length)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text('Two new items have the same name — they will be one item.',
                          style: TextStyle(color: t.colorScheme.error)),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
            FilledButton(
              onPressed: n == 0 || emptyName ? null : () => Navigator.pop(c, [for (final ch in choices) if (picked[ch]!) ch]),
              child: Text(n <= 1 ? 'Create item' : 'Create $n items'),
            ),
          ],
        );
      },
    ),
  );
}
