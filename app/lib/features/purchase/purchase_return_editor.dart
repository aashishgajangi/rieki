import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/purchase_returns_service.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/decimal_field.dart';

/// Return goods from a purchase bill → debit note to the supplier.
class PurchaseReturnEditor extends StatefulWidget {
  final int billId;
  const PurchaseReturnEditor({super.key, required this.billId});
  @override
  State<PurchaseReturnEditor> createState() => _PurchaseReturnEditorState();
}

class _PurchaseReturnEditorState extends State<PurchaseReturnEditor> {
  late final draft = PurchaseReturnDraft(widget.billId);
  String? error;
  bool posting = false;
  static const reasons = ['Damaged', 'Expired', 'Wrong item', 'Poor quality', 'Excess quantity', 'Other'];

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final bill = store.purchaseBills.where((b) => b.id == widget.billId).firstOrNull;
    if (bill == null) return const Scaffold(body: Center(child: Text('Bill not found')));
    final lines = store.purchaseLines.where((l) => l.billId == bill.id).toList();
    for (final l in lines) {
      draft.lines.putIfAbsent(l.id, () => PurchaseReturnLineDraft(l.id));
    }
    PurchaseReturnPreview? p;
    String? previewError;
    if (draft.lines.values.any((x) => x.qty > zero)) {
      try {
        p = store.purchaseReturns.preview(draft);
      } catch (e) {
        previewError = e is ArgumentError ? '${e.message}' : '$e';
      }
    }
    final supplier = store.suppliers.where((s) => s.id == bill.supplierId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Return to supplier'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: p == null || posting ? null : () => _save(store),
              icon: const Icon(Icons.check),
              label: const Text('Save return'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) ...[Banner2(error!), const SizedBox(height: 10)],
          Text(
            '${supplier?.name ?? 'Cash purchase'} · bill ${bill.billNo.isEmpty ? '-' : bill.billNo} · ${fmtDate(bill.billDate)}',
            style: t.textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          for (final l in lines)
            Builder(
              builder: (_) {
                final left = store.purchaseReturns.returnableQty(l);
                final rd = draft.lines[l.id]!;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(store.item(l.itemId)?.name ?? '?', style: t.textTheme.titleSmall),
                        Text(
                          'Bought ${qtyText(l.qty)} ${l.unit} · can return ${qtyText(left)} ${l.unit} '
                          '(still in stock from this bill)',
                          style: t.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        if (left <= zero)
                          const Pill('Nothing left from this bill')
                        else
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('Return'),
                              DecimalField(
                                value: rd.qty,
                                suffix: l.unit,
                                width: 130,
                                onChanged: (v) => setState(() => rd.qty = v > left ? left : v),
                              ),
                              TextButton(
                                onPressed: () => setState(() => rd.qty = left),
                                child: Text('All ${qtyText(left)}'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          Text('Reason', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final r in reasons)
                ChoiceChip(
                  label: Text(r),
                  selected: draft.reason == r,
                  onSelected: (_) => setState(() => draft.reason = r),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Money', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Supplier refunds money'),
                selected: draft.settlement == 'refund',
                onSelected: (_) => setState(() => draft.settlement = 'refund'),
              ),
              ChoiceChip(
                label: const Text('Adjust in next bill'),
                selected: draft.settlement == 'adjust',
                onSelected: (_) => setState(() => draft.settlement = 'adjust'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (previewError != null) Banner2(previewError),
          if (p != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _kv(context, 'Value (before GST)', inr(p.taxable)),
                    _kv(context, 'GST', inr(p.gst)),
                    const Divider(),
                    _kv(context, 'Supplier owes you back', inr(p.total), bold: true),
                    _kv(context, 'Stock value going out', inr(p.stockValue)),
                    if (store.purchaseReturns.lossOf(p) > zero)
                      _kv(
                        context,
                        'Not recovered (freight etc.) — shown as a loss',
                        inr(store.purchaseReturns.lossOf(p)),
                        color: RiekiColors.loss,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kv(BuildContext context, String k, String v, {bool bold = false, Color? color}) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(k, style: bold ? t.textTheme.titleMedium : null)),
          Text(
            v,
            style: (bold ? t.textTheme.titleMedium : t.textTheme.bodyLarge)?.merge(tabular).copyWith(color: color),
          ),
        ],
      ),
    );
  }

  Future<void> _save(RiekiStore store) async {
    setState(() => posting = true);
    try {
      final id = await store.purchaseReturns.post(draft);
      final dn = await (store.db.select(store.db.debitNotes)..where((n) => n.id.equals(id))).getSingle();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.local_shipping_outlined, color: RiekiColors.profit, size: 40),
          title: Text('Debit note ${dn.noteNo} saved'),
          content: Text(
            'Supplier owes you back ${inr(dn.total)}'
            '${dn.settlement == 'adjust' ? ' (to adjust in the next bill)' : ''}.',
          ),
          actions: [
            TextButton.icon(
              onPressed: () => shareDebitNotePdf(store, id),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share PDF'),
            ),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Done')),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() {
        posting = false;
        error = e is ArgumentError ? '${e.message}' : '$e';
      });
    }
  }
}

/// Debit note PDF for the supplier.
Future<void> shareDebitNotePdf(RiekiStore store, int noteId) async {
  final n = store.debitNotes.firstWhere((x) => x.id == noteId);
  final bill = store.purchaseBills.firstWhere((b) => b.id == n.billId);
  final supplier = store.suppliers.where((s) => s.id == n.supplierId).firstOrNull;
  final lines = store.debitNoteLines.where((l) => l.noteId == noteId).toList();
  final b = store.business!;
  final theme = pw.ThemeData.withFont(
    base: pw.Font.ttf(await _font('assets/fonts/Roboto-Regular.ttf')),
    bold: pw.Font.ttf(await _font('assets/fonts/Roboto-Bold.ttf')),
  );
  String dt(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  final doc = pw.Document(title: n.noteNo, theme: theme);
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(b.name, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                  if (b.address.isNotEmpty) pw.Text(b.address, style: const pw.TextStyle(fontSize: 10)),
                  if (b.gstin != null) pw.Text('GSTIN ${b.gstin}', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('DEBIT NOTE', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                  pw.Text('No. ${n.noteNo}', style: const pw.TextStyle(fontSize: 10)),
                  pw.Text('Date ${dt(n.date)}', style: const pw.TextStyle(fontSize: 10)),
                  pw.Text(
                    'Against your bill ${bill.billNo.isEmpty ? '-' : bill.billNo} of ${dt(bill.billDate)}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Text('To: ${supplier?.name ?? '-'}${supplier?.gstin != null ? ' · GSTIN ${supplier!.gstin}' : ''}'),
          if (n.reason.isNotEmpty) pw.Text('Reason: ${n.reason}', style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: ['Item', 'Qty', 'Value', 'GST', 'Amount'],
            data: [
              for (final l in lines)
                [
                  store.item(l.itemId)?.name ?? '?',
                  qtyText(l.qty),
                  fixed(l.taxable, 2),
                  fixed(l.gst, 2),
                  fixed(l.taxable + l.gst, 2),
                ],
            ],
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Total ${inr(n.total)}', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          ),
          pw.Text('Amount in words: ${amountInWords(n.total)}', style: const pw.TextStyle(fontSize: 9)),
          pw.SizedBox(height: 30),
          pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text('For ${b.name}')),
        ],
      ),
    ),
  );
  await Printing.sharePdf(bytes: await doc.save(), filename: '${n.noteNo.replaceAll('/', '-')}.pdf');
}

Future<ByteData> _font(String path) => rootBundle.load(path);
