import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../billing/receipt_pdf.dart';

/// Bill paper size and (desktop) the printer bills go to. Saved per device.
class PrintSettings extends StatefulWidget {
  const PrintSettings({super.key});
  @override
  State<PrintSettings> createState() => _PrintSettingsState();
}

class _PrintSettingsState extends State<PrintSettings> {
  bool? direct; // can this platform print without a dialog (desktop)?

  @override
  void initState() {
    super.initState();
    Printing.info().then((i) {
      if (mounted) setState(() => direct = i.directPrint && i.canListPrinters);
    }).catchError((_) {});
  }

  Future<void> _save(RiekiStore store, ThisDeviceCompanion c) => store.db.update(store.db.thisDevice).write(c);

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final dev = store.device;
    if (dev == null) return const SizedBox.shrink();
    final url = dev.printerUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bill paper', style: t.textTheme.bodyMedium),
        const SizedBox(height: 6),
        SegmentedButton<BillPaper>(
          showSelectedIcon: false,
          segments: [
            for (final p in BillPaper.values) ButtonSegment(value: p, label: Text(paperLabel[p]!)),
          ],
          selected: {dev.billPaper},
          onSelectionChanged: (x) => _save(store, ThisDeviceCompanion(billPaper: Value(x.first))),
        ),
        const SizedBox(height: 4),
        Text(
          dev.billPaper == BillPaper.a4
              ? 'Full GST invoice on an A4 page — for dealers and office printers.'
              : 'Shop receipt for a thermal printer. Share and Print use this size; A4 is still in the ⋮ menu of a bill.',
          style: t.textTheme.bodySmall,
        ),
        if (direct == true) ...[
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.print_outlined),
            title: Text(url.isEmpty ? 'Ask which printer each time' : 'Prints straight to: ${_name(url)}'),
            subtitle: const Text('Pick your printer once and bills print without a dialog'),
            trailing: Wrap(
              spacing: 4,
              children: [
                TextButton(
                  onPressed: () async {
                    final p = await Printing.pickPrinter(context: context, title: 'Printer for bills');
                    if (p != null) await _save(store, ThisDeviceCompanion(printerUrl: Value(p.url)));
                  },
                  child: const Text('Choose'),
                ),
                if (url.isNotEmpty)
                  TextButton(
                    onPressed: () => _save(store, const ThisDeviceCompanion(printerUrl: Value(''))),
                    child: const Text('Ask each time'),
                  ),
              ],
            ),
          ),
        ] else if (direct == false)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'On a phone, Print opens Android printing: install your thermal printer\'s print app '
              '(or one like RawBT) once, then choose it there.',
              style: t.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  String _name(String url) {
    final i = url.lastIndexOf('/');
    return Uri.decodeComponent(i >= 0 ? url.substring(i + 1) : url);
  }
}
