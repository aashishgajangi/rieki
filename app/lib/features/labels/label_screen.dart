import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../items/item_editor.dart';
import 'label_pdf.dart';

/// Print packing labels for one product and batch (docs R25).
class LabelScreen extends StatefulWidget {
  final int itemId;

  /// The batch (lot) the labels are for; null = pick one or type it.
  final String? lotId;

  /// Labels to print (e.g. packs made in the batch).
  final int? count;
  const LabelScreen({super.key, required this.itemId, this.lotId, this.count});

  @override
  State<LabelScreen> createState() => _LabelScreenState();
}

class _LabelScreenState extends State<LabelScreen> {
  late String? lotId = widget.lotId;
  late int count = widget.count ?? 1;
  int skip = 0;
  final batch = TextEditingController();
  DateTime madeOn = DateTime.now();

  @override
  void dispose() {
    batch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final item = store.item(widget.itemId)!;
    final size = store.device?.labelSize ?? LabelSize.a4x21;
    final paper = labelPapers[size]!;
    final lots = store.lots.where((l) => l.itemId == item.id).toList()..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    lotId ??= lots.firstOrNull?.id;
    final lot = lots.where((l) => l.id == lotId).firstOrNull;
    final data = store.labels.labelFor(
      item,
      batchNo: lot == null ? (batch.text.trim().isEmpty ? '-' : batch.text.trim()) : (lot.batchNo.isEmpty ? lot.id : lot.batchNo),
      madeOn: lot?.mfgDate ?? lot?.receivedAt ?? madeOn,
      expiry: lot?.expiry,
    );
    final missing = data.missing;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final form = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(item.name, style: t.textTheme.titleLarge),
        const SizedBox(height: 12),
        if (lots.isNotEmpty)
          DropdownButtonFormField<String?>(
            initialValue: lotId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Batch'),
            items: [
              for (final l in lots)
                DropdownMenuItem(
                  value: l.id,
                  child: Text('${l.batchNo.isEmpty ? l.id : l.batchNo} · ${fmtDate(l.mfgDate ?? l.receivedAt)}'),
                ),
            ],
            onChanged: (v) => setState(() => lotId = v),
          )
        else ...[
          TextField(
            controller: batch,
            decoration: const InputDecoration(labelText: 'Batch / lot no.'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          DateButton(label: 'Packed on', value: madeOn, onChanged: (d) => setState(() => madeOn = d ?? madeOn)),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<LabelSize>(
          initialValue: size,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Label paper (saved for this device)'),
          items: [for (final e in labelPapers.entries) DropdownMenuItem(value: e.key, child: Text(e.value.name))],
          onChanged: (v) {
            if (v != null) store.db.update(store.db.thisDevice).write(ThisDeviceCompanion(labelSize: Value(v)));
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: '$count',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'How many labels'),
                onChanged: (v) => setState(() => count = (int.tryParse(v) ?? 1).clamp(1, 2000)),
              ),
            ),
            if (paper.sheet) ...[
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  initialValue: '${skip + 1}',
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: 'Start at sticker no.', helperText: '1–${paper.perSheet}, for a used sheet'),
                  onChanged: (v) => setState(() => skip = ((int.tryParse(v) ?? 1) - 1).clamp(0, paper.perSheet - 1)),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        if (missing.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: RiekiColors.loss.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Still missing on the label:',
                  style: TextStyle(color: RiekiColors.loss, fontWeight: FontWeight.w600),
                ),
                for (final m in missing) Text('•  $m'),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ItemEditor(item: item))),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit product label details'),
                ),
              ],
            ),
          )
        else
          Text(
            '✓ All ${data.rules.licence.isEmpty ? '' : '${data.rules.licence} '}label details are filled in.',
            style: TextStyle(color: RiekiColors.profit, fontWeight: FontWeight.w600),
          ),
        const SizedBox(height: 8),
        Text(
          'Check the label before printing many.'
          '${data.rules.licence.isEmpty ? '' : ' The ${data.rules.licence} logo is shown as text — your printer shop can add the official logo if your packs need it.'}',
          style: t.textTheme.bodySmall,
        ),
      ],
    );

    final preview = PdfPreview(
      key: ValueKey('${size.name}-$count-$skip-${data.batchNo}-${data.madeOn}-${data.hashCode}'),
      build: (_) => buildLabelsPdf(data, size, count, skip: skip),
      initialPageFormat: labelPageFormat(size),
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      pdfFileName: 'labels-${item.name.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')}.pdf',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Packing labels')),
      body: wide
          ? Row(
              children: [
                SizedBox(width: 420, child: form),
                const VerticalDivider(width: 1),
                Expanded(child: preview),
              ],
            )
          : DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(text: 'Details'),
                      Tab(text: 'Preview & print'),
                    ],
                  ),
                  Expanded(child: TabBarView(children: [form, preview])),
                ],
              ),
            ),
    );
  }
}
