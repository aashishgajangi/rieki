import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/returns_service.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/decimal_field.dart';
import 'billing_screen.dart' show payLabel;
import 'invoice_pdf.dart';

/// Return items from a bill → GST credit note.
class ReturnEditor extends StatefulWidget {
  final int saleId;
  const ReturnEditor({super.key, required this.saleId});
  @override
  State<ReturnEditor> createState() => _ReturnEditorState();
}

class _ReturnEditorState extends State<ReturnEditor> {
  late final draft = ReturnDraft(widget.saleId);
  String? error;
  bool posting = false;
  bool _init = false;

  static const reasons = ['Damaged', 'Expired', 'Wrong item', 'Quality issue', 'Customer changed mind', 'Other'];

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final sale = store.sales.where((s) => s.id == widget.saleId).firstOrNull;
    if (sale == null) return const Scaffold(body: Center(child: Text('Bill not found')));
    final lines = store.saleLines.where((l) => l.saleId == sale.id).toList();
    if (!_init) {
      _init = true;
      for (final l in lines) {
        draft.lines[l.id] = ReturnLineDraft(l.id);
      }
      if (sale.customerId != null) draft.refundMode = null; // credit customers: reduce dues by default
    }
    ReturnPreview? p;
    String? previewError;
    if (draft.lines.values.any((l) => l.qty > zero)) {
      try {
        p = store.returns.preview(draft);
      } catch (e) {
        previewError = e is ArgumentError ? '${e.message}' : '$e';
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Return from ${sale.invoiceNo}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: p == null || posting ? null : () => _save(store, p!),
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
          Text('${sale.customerName} · ${fmtDate(sale.date)} · bill ${inr(sale.total)}', style: t.textTheme.titleSmall),
          const SizedBox(height: 12),
          for (final l in lines)
            Builder(
              builder: (_) {
                final item = store.item(l.itemId);
                final left = store.returns.returnableQty(l);
                final rd = draft.lines[l.id]!;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(item?.name ?? '?', style: t.textTheme.titleSmall),
                        Text(
                          'Sold ${qtyText(l.qty)} ${l.unit}'
                          '${left != l.qty ? ' · already returned ${qtyText(l.qty - left)}' : ''}'
                          ' · can return ${qtyText(left)}',
                          style: t.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        if (left <= zero)
                          const Pill('Fully returned')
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
                                width: 120,
                                onChanged: (v) => setState(() => rd.qty = v > left ? left : v),
                              ),
                              TextButton(
                                onPressed: () => setState(() => rd.qty = left),
                                child: Text('All ${qtyText(left)}'),
                              ),
                              FilterChip(
                                label: const Text('Put back in stock'),
                                selected: rd.restock,
                                onSelected: (v) => setState(() => rd.restock = v),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 4),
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
                  onSelected: (_) => setState(() {
                    draft.reason = r;
                    // damaged / expired goods usually do not go back to stock
                    if (r == 'Damaged' || r == 'Expired') {
                      for (final x in draft.lines.values) {
                        x.restock = false;
                      }
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Money back', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (sale.customerId != null)
                ChoiceChip(
                  label: const Text('Reduce customer\'s dues'),
                  selected: draft.refundMode == null,
                  onSelected: (_) => setState(() => draft.refundMode = null),
                ),
              for (final m in [PayMode.cash, PayMode.upi, PayMode.card])
                ChoiceChip(
                  label: Text('Refund by ${payLabel(m)}'),
                  selected: draft.refundMode == m,
                  onSelected: (_) => setState(() => draft.refundMode = m),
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
                    _kv(context, 'Value returned (before GST)', inr(p.taxable)),
                    _kv(context, 'GST reversed', inr(p.tax)),
                    if (p.roundOff != zero) _kv(context, 'Round off', inr(p.roundOff)),
                    const Divider(),
                    _kv(context, 'Credit note total', inr(p.total), bold: true),
                    _kv(
                      context,
                      draft.refundMode == null ? 'Dues reduced by' : 'Pay back by ${payLabel(draft.refundMode!)}',
                      inr(p.total),
                    ),
                    if (p.restockedCost > zero) _kv(context, 'Back to stock at cost', inr(p.restockedCost)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kv(BuildContext context, String k, String v, {bool bold = false}) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(k, style: bold ? t.textTheme.titleMedium : null)),
          Text(v, style: (bold ? t.textTheme.titleMedium : t.textTheme.bodyLarge)?.merge(tabular)),
        ],
      ),
    );
  }

  Future<void> _save(RiekiStore store, ReturnPreview p) async {
    setState(() => posting = true);
    try {
      final id = await store.returns.post(draft);
      final cn = await (store.db.select(store.db.creditNotes)..where((c) => c.id.equals(id))).getSingle();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.assignment_return, color: RiekiColors.profit, size: 40),
          title: Text('Credit note ${cn.noteNo} saved'),
          content: Text(
            '${inr(cn.total)} ${cn.refundMode == null ? 'taken off the customer\'s dues' : 'to pay back by ${payLabel(cn.refundMode!)}'}.',
          ),
          actions: [
            TextButton.icon(
              onPressed: () => shareCreditNotePdf(store, id),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share PDF'),
            ),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Done')),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop(); // close the return screen after the message
    } catch (e) {
      setState(() {
        posting = false;
        error = e is ArgumentError ? '${e.message}' : '$e';
      });
    }
  }
}
