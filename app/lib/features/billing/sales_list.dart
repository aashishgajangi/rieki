import 'package:flutter/material.dart';
import '../team/team_screens.dart' show allowOrAsk;
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/edit_history.dart';
import 'billing_screen.dart' show BillingScreen, payLabel;
import 'invoice_pdf.dart';
import 'receipt_pdf.dart';
import 'return_editor.dart';

/// All bills, newest first.
class SalesListScreen extends StatelessWidget {
  const SalesListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final svc = store.salesSvc;
    final today = DateTime.now();
    final todays = store.sales.where(
      (s) => !s.cancelled && s.date.year == today.year && s.date.month == today.month && s.date.day == today.day,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Bills')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Pill(
                'Today: ${todays.length} bills · ${inr(sumOf(todays.map((s) => s.total)) - sumOf(store.creditNotes.where((c) => _isToday(c.date)).map((c) => c.total)))}',
              ),
              Pill(
                'Today\'s profit ${inr(sumOf(todays.map((s) => s.taxable - s.costOfGoods - s.commission)))}',
                color: RiekiColors.profit,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (store.sales.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No bills yet',
              message: 'Saved bills appear here.',
            ),
          for (final s in store.sales)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => showEditor(context, SaleDetail(saleId: s.id)),
                title: Text(
                  '${s.invoiceNo} · ${s.customerName}',
                  style: s.cancelled ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Pill(fmtDate(s.date)),
                      Pill(s.channelName, color: t.colorScheme.tertiary),
                      if (s.cancelled)
                        Pill('Cancelled', color: t.colorScheme.error)
                      else if (svc.paidOnSale(s.id) + store.returns.creditedToAccount(s.id) < s.total &&
                          s.customerId != null)
                        Pill(
                          'Due ${inr(s.total - svc.paidOnSale(s.id) - store.returns.creditedToAccount(s.id))}',
                          color: RiekiColors.loss,
                        )
                      else
                        const Pill('Paid', color: RiekiColors.profit),
                      if (store.returns.hasReturns(s.id))
                        Pill(
                          'Returned ${inr(sumOf(store.creditNotes.where((c) => c.saleId == s.id).map((c) => c.total)))}',
                          color: Colors.deepOrange,
                        ),
                    ],
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(inr(s.total), style: t.textTheme.titleSmall?.merge(tabular)),
                    if (!s.cancelled && store.showsProfit)
                      Text(
                        'profit ${inr(s.taxable - s.costOfGoods - s.commission)}',
                        style: t.textTheme.bodySmall?.copyWith(color: RiekiColors.profit),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One bill: lines, GST, profit, payments; share PDF or cancel.
class SaleDetail extends StatelessWidget {
  final int saleId;
  const SaleDetail({super.key, required this.saleId});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final s = store.sales.where((x) => x.id == saleId).firstOrNull;
    if (s == null) return const Scaffold(body: Center(child: Text('Bill not found')));
    final lines = store.saleLines.where((l) => l.saleId == saleId).toList();
    final pays = store.payments.where((p) => p.saleId == saleId).toList();
    final profit = SaleProfit(s.taxable, s.costOfGoods + s.commission);
    Widget kv(String k, String v, {bool bold = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(s.invoiceNo),
        actions: [
          IconButton(
            tooltip: 'Share PDF',
            onPressed: () => shareInvoicePdf(store, saleId),
            icon: const Icon(Icons.share_outlined),
          ),
          IconButton(
            tooltip: 'Print',
            onPressed: () => printInvoicePdf(store, saleId),
            icon: const Icon(Icons.print_outlined),
          ),
          PopupMenuButton<(bool, BillPaper)>(
            tooltip: 'Other paper size',
            onSelected: (x) => x.$1 ? printInvoicePdf(store, saleId, paper: x.$2) : shareInvoicePdf(store, saleId, paper: x.$2),
            itemBuilder: (_) => [
              for (final p in BillPaper.values) PopupMenuItem(value: (true, p), child: Text('Print on ${paperLabel[p]}')),
              const PopupMenuDivider(),
              for (final p in BillPaper.values) PopupMenuItem(value: (false, p), child: Text('Share ${paperLabel[p]} PDF')),
            ],
          ),
          // Changing a bill needs that right, or the owner's PIN (docs/09).
          if (!s.cancelled &&
              store.can(Right.changeBills) != Access.no &&
              store.saleLines.where((l) => l.saleId == s.id).any((l) => store.returns.returnableQty(l) > zero))
            IconButton(
              tooltip: 'Return items',
              onPressed: () async {
                if (!await allowOrAsk(context, store, Right.changeBills, what: 'take a return on ${s.invoiceNo}')) return;
                if (context.mounted) {
                  await Navigator.of(context)
                      .push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => ReturnEditor(saleId: s.id)));
                }
              },
              icon: const Icon(Icons.assignment_return_outlined),
            ),
          if (!s.cancelled && !store.returns.hasReturns(s.id) && store.can(Right.changeBills) != Access.no)
            IconButton(
              tooltip: 'Edit bill',
              onPressed: () async {
                if (!await allowOrAsk(context, store, Right.changeBills, what: 'change bill ${s.invoiceNo}')) return;
                if (context.mounted) {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => BillingScreen(editSaleId: s.id)));
                }
              },
              icon: const Icon(Icons.edit_outlined),
            ),
          if (!s.cancelled && !store.returns.hasReturns(s.id) && store.can(Right.changeBills) != Access.no)
            IconButton(
              tooltip: 'Cancel bill',
              onPressed: () async {
                if (!await allowOrAsk(context, store, Right.changeBills, what: 'cancel bill ${s.invoiceNo}')) return;
                if (!context.mounted) return;
                final reason = TextEditingController();
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Cancel this bill?'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Stock goes back and payments on this bill are cancelled. '
                          'The bill number stays in your records marked "Cancelled" (GST rule: no gaps).',
                        ),
                        TextField(
                          controller: reason,
                          decoration: const InputDecoration(labelText: 'Reason'),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel bill')),
                    ],
                  ),
                );
                if (ok == true) await store.salesSvc.cancel(saleId, reason: reason.text.trim());
              },
              icon: const Icon(Icons.block),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Pill(fmtDate(s.date)),
              Pill(s.channelName, color: t.colorScheme.tertiary),
              if (store.madeText(s.madeBy, s.madeOn) case final m?) Pill(m, color: t.colorScheme.outline),
              Pill(
                s.interState ? 'IGST · place of supply ${s.placeOfSupply}' : 'CGST+SGST',
                color: t.colorScheme.outline,
              ),
              if (s.cancelled) Pill('Cancelled', color: t.colorScheme.error),
            ],
          ),
          const SizedBox(height: 10),
          Text(s.customerName, style: t.textTheme.titleMedium),
          if (s.customerGstin != null) Text('GSTIN ${s.customerGstin}'),
          const Divider(height: 24),
          for (final l in lines)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(store.item(l.itemId)?.name ?? '?'),
              subtitle: Text(
                '${qtyText(l.qty)} ${l.unit} × ${inr(l.price)}${l.priceIncludesTax ? ' incl. GST' : ''}'
                ' · GST ${qtyText(l.gstRate)}% · cost ${inr(l.cost)}',
              ),
              trailing: Text(inr(l.taxable + l.cgst + l.sgst + l.igst), style: tabular),
            ),
          const Divider(height: 24),
          if (sumOf(lines.map((l) => l.discount)) > zero) kv('Discount given', '− ${inr(sumOf(lines.map((l) => l.discount)))}'),
          kv('Taxable value', inr(s.taxable)),
          if (s.igst > zero) kv('IGST', inr(s.igst)),
          if (s.cgst > zero) ...[kv('CGST', inr(s.cgst)), kv('SGST', inr(s.sgst))],
          if (s.roundOff != zero) kv('Round off', inr(s.roundOff)),
          kv('Total', inr(s.total), bold: true),
          const SizedBox(height: 6),
          if (store.showsProfit) kv('Cost of goods', inr(s.costOfGoods)),
          if (s.commission > zero) kv('${s.channelName} commission', inr(s.commission)),
          if (store.showsProfit)
          kv(
            'Profit${profit.marginPct == null ? '' : ' (${fixed(profit.marginPct!, 1)}%)'}',
            inr(profit.grossProfit),
            color: profit.grossProfit >= zero ? RiekiColors.profit : RiekiColors.loss,
          ),
          const Divider(height: 24),
          Text('Payments', style: t.textTheme.titleSmall),
          for (final p in pays) kv('${payLabel(p.mode)}${p.cancelled ? ' (cancelled)' : ''}', inr(p.amount)),
          if (pays.isEmpty) const Text('None at billing — on credit'),
          if (store.returns.hasReturns(s.id)) ...[
            const Divider(height: 24),
            Text('Returns (credit notes)', style: t.textTheme.titleSmall),
            for (final c in store.creditNotes.where((c) => c.saleId == s.id))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${c.noteNo} · ${fmtDate(c.date)}${c.reason.isNotEmpty ? ' · ${c.reason}' : ''}'),
                subtitle: Text(c.refundMode == null ? 'Taken off dues' : 'Refunded by ${payLabel(c.refundMode!)}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('−${inr(c.total)}', style: tabular),
                    IconButton(
                      tooltip: 'Share credit note',
                      onPressed: () => shareCreditNotePdf(store, c.id),
                      icon: const Icon(Icons.share_outlined, size: 18),
                    ),
                  ],
                ),
              ),
          ],
          if (s.notes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(s.notes)),
          EditHistory(kind: 'sale', docId: s.id),
        ],
      ),
    );
  }
}

bool _isToday(DateTime d) {
  final n = DateTime.now();
  return d.year == n.year && d.month == n.month && d.day == n.day;
}
