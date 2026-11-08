import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/sales_service.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/help_texts.dart';
import '../../widgets/decimal_field.dart';
import '../items/set_price_dialog.dart';
import 'customers_screen.dart' show CustomerEditor;
import 'invoice_pdf.dart';
import 'sales_list.dart';

String payLabel(PayMode m) => switch (m) {
  PayMode.cash => 'Cash',
  PayMode.upi => 'UPI',
  PayMode.card => 'Card',
  PayMode.bank => 'Bank',
};

/// Fast POS billing.
class BillingScreen extends StatefulWidget {
  /// When set, the screen edits this saved bill instead of making a new one.
  final int? editSaleId;
  const BillingScreen({super.key, this.editSaleId});
  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  SaleDraft draft = SaleDraft();
  bool paymentTouched = false;

  /// "Paid in full" default: cash for new bills; an edited bill keeps its mode.
  PayMode defaultMode = PayMode.cash;
  bool _editLoaded = false;
  SaleRow? editing;

  void _loadEdit(RiekiStore store) {
    if (_editLoaded || widget.editSaleId == null) return;
    _editLoaded = true;
    editing = store.sales.firstWhere((s) => s.id == widget.editSaleId);
    draft = store.salesSvc.draftFrom(widget.editSaleId!);
    final paid = sumOf(draft.paid.values);
    if (draft.paid.length == 1 && paid == editing!.total) {
      // Paid in full: stay "paid in full" in the same mode as the total changes.
      defaultMode = draft.paid.keys.single;
      draft.paid.clear();
    } else {
      paymentTouched = true;
    }
  }

  String query = '';
  String? error;
  bool posting = false;
  int gen = 0; // resets input fields after a bill is saved
  final _lineKeys = <SaleLineDraft, int>{};
  int _seed = 0;

  int _key(SaleLineDraft l) => _lineKeys.putIfAbsent(l, () => _seed++);

  void _add(RiekiStore store, ItemRow item) {
    setState(() {
      error = null;
      final existing = draft.lines.where((l) => l.itemId == item.id && l.unit == item.stockUnit).firstOrNull;
      if (existing != null) {
        existing.qty += one;
        return;
      }
      draft.lines.add(
        SaleLineDraft()
          ..itemId = item.id
          ..unit = item.stockUnit
          ..gstRate = item.gstRate
          ..price = store.salesSvc.defaultPrice(item, item.stockUnit, includeTax: draft.pricesIncludeTax),
      );
    });
  }

  void _setCustomer(RiekiStore store, int? id) {
    setState(() {
      draft.customerId = id;
      final c = store.salesSvc.customer(id);
      if (c?.type == CustomerType.business) {
        // Business customers: pick a channel whose prices exclude GST (dealer).
        final dealer = store.activeChannels.where((ch) => !ch.pricesIncludeTax).firstOrNull;
        if (dealer != null) draft.channelId = dealer.id;
        _setIncl(store, false);
      }
    });
  }

  /// Switching incl/excl GST re-derives default prices (typed prices are converted).
  void _setIncl(RiekiStore store, bool incl) {
    if (incl == draft.pricesIncludeTax) return;
    for (final l in draft.lines) {
      if (l.price == null || !store.salesSvc.chargesGst) continue;
      final f = one + pct(l.gstRate);
      l.price = roundMoney(incl ? l.price! * f : l.price! / f);
    }
    draft.pricesIncludeTax = incl;
    gen++;
  }

  Future<void> _saveEdit(RiekiStore store, SalePreview p) async {
    final old = editing!;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Save changes to ${old.invoiceNo}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total ${inr(old.total)} → ${inr(p.total)}'),
            const SizedBox(height: 6),
            const Text(
              'The bill keeps its number. Stock and payments are updated, and the old version is kept in the bill\'s '
              'edit history.',
            ),
            TextField(
              controller: reason,
              decoration: const InputDecoration(labelText: 'What changed? (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Back')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save changes')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (!paymentTouched) {
      draft.paid
        ..clear()
        ..[defaultMode] = p.total;
    }
    setState(() => posting = true);
    try {
      await store.salesSvc.edit(old.id, draft, reason: reason.text.trim());
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(SnackBar(content: Text('Bill ${old.invoiceNo} updated')));
    } catch (e) {
      setState(() {
        posting = false;
        error = _message(store, e);
      });
    }
  }

  String _message(RiekiStore store, Object e) => switch (e) {
    InsufficientStock(:final itemId, :final available) =>
      'Not enough ${store.nameOf(itemId)} in stock (have ${qtyText(available)}). '
          'Record production or a purchase first.',
    ArgumentError(:final message) => '$message',
    _ => '$e',
  };

  Future<void> _save(RiekiStore store, SalePreview p) async {
    if (editing != null) return _saveEdit(store, p);
    if (!paymentTouched) draft.paid[PayMode.cash] = p.total;
    setState(() => posting = true);
    try {
      final id = await store.salesSvc.post(draft);
      if (!mounted) return;
      // Read the saved bill from the database itself: the live list may not
      // have refreshed yet (found on a real phone: "Bill  saved" with no number).
      final sale = await (store.db.select(store.db.sales)..where((s) => s.id.equals(id))).getSingleOrNull();
      if (!mounted) return;
      setState(() {
        draft = SaleDraft()
          ..channelId = draft.channelId
          ..pricesIncludeTax = draft.pricesIncludeTax;
        paymentTouched = false;
        posting = false;
        gen++;
      });
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: RiekiColors.profit, size: 40),
          title: Text('Bill ${sale?.invoiceNo ?? ''} saved'),
          content: Text(sale == null ? '' : 'Total ${inr(sale.total)}'),
          actions: [
            TextButton.icon(
              onPressed: () => shareInvoicePdf(store, id),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share PDF'),
            ),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('New bill')),
          ],
        ),
      );
    } catch (e) {
      setState(() {
        posting = false;
        error = _message(store, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    _loadEdit(store);
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    SalePreview? p;
    String? previewError;
    if (draft.lines.isNotEmpty) {
      try {
        p = store.salesSvc.preview(draft);
      } on InsufficientStock catch (e) {
        previewError =
            'Only ${qtyText(e.available)} ${store.item(int.parse(e.itemId))?.stockUnit} '
            '${store.nameOf(e.itemId)} in stock.';
      } catch (e) {
        previewError = e is ArgumentError ? '${e.message}' : '$e';
      }
    }
    final items = _itemsPanel(store, wide);
    final cart = _cart(store, p, previewError);
    return Scaffold(
      appBar: AppBar(
        title: Text(editing == null ? 'Billing' : 'Edit bill ${editing!.invoiceNo}'),
        actions: [
          if (editing == null) ...[
            IconButton(
              tooltip: 'How does this work?',
              onPressed: () => showHelp(context, 'Billing', Help.billing),
              icon: const Icon(Icons.help_outline),
            ),
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalesListScreen())),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Bills'),
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      body: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 380, child: items),
                const VerticalDivider(width: 1),
                Expanded(child: cart),
              ],
            )
          : ListView(padding: const EdgeInsets.only(bottom: 40), children: [items, cart]),
    );
  }

  Widget _itemsPanel(RiekiStore store, bool wide) {
    final t = Theme.of(context);
    // Bought items only once they have a price; semi-finished goods (dough,
    // batter — used inside other recipes) only with a price or when searched.
    final sellable = store.activeItems
        .where((i) => i.kind != ItemKind.purchased || i.salePrice != null)
        .where((i) => i.salePrice != null || query.isNotEmpty || store.stockClassOfItem(i) != StockClass.semiFinished)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final shown = sellable.where((i) => query.isEmpty || i.name.toLowerCase().contains(query.toLowerCase())).toList();
    final list = [
      for (final i in (wide ? shown : shown.take(query.isEmpty ? 6 : 12)))
        ListTile(
          dense: true,
          onTap: () async {
            // No price yet → set it right here instead of sending the user away.
            if (i.salePrice == null) {
              final ok = await showSetPrice(context, store, i);
              if (ok != true || !mounted) return;
              await Future<void>.delayed(const Duration(milliseconds: 50));
              final fresh = store.item(i.id);
              if (fresh != null && mounted) _add(store, fresh);
              return;
            }
            _add(store, i);
          },
          title: Text(i.name),
          subtitle: Text(
            'stock ${qtyText(store.inventory.onHand('${i.id}'))} ${i.stockUnit}',
            style: TextStyle(color: store.inventory.onHand('${i.id}') <= zero ? RiekiColors.loss : null),
          ),
          trailing: Text(
            i.salePrice == null
                ? 'set price'
                : '${inr(store.salesSvc.defaultPrice(i, i.stockUnit, includeTax: draft.pricesIncludeTax)!)}/${i.stockUnit}',
            style: tabular.copyWith(color: i.salePrice == null ? t.colorScheme.error : null),
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: ValueKey('q$gen'),
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search product to add'),
          ),
          const SizedBox(height: 6),
          if (wide) Expanded(child: ListView(children: list)) else ...list,
          if (sellable.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('No products to sell yet. Set a selling price on items (Items → edit).'),
            ),
        ],
      ),
    );
  }

  Widget _cart(RiekiStore store, SalePreview? p, String? previewError) {
    final t = Theme.of(context);
    final svc = store.salesSvc;
    final total = p?.total;
    final paid = paymentTouched ? sumOf(draft.paid.values) : (total ?? zero);
    final credit = total == null ? zero : total - paid;
    final c = svc.customer(draft.customerId);

    Widget kv(String k, String v, {bool big = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(k, style: big ? t.textTheme.titleMedium : null)),
          Text(
            v,
            style: (big ? t.textTheme.headlineSmall : t.textTheme.bodyLarge)?.merge(tabular).copyWith(color: color),
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[Banner2(error!), const SizedBox(height: 10)],
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: DropdownButtonFormField<int?>(
                  key: ValueKey('c$gen-${store.customers.length}'),
                  initialValue: draft.customerId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Customer'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Walk-in customer')),
                    for (final cu in store.customers.where((x) => !x.archived))
                      DropdownMenuItem(value: cu.id, child: Text(cu.name)),
                  ],
                  onChanged: (v) => _setCustomer(store, v),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final id = await showEditor<int>(context, const CustomerEditor());
                  if (id != null) _setCustomer(store, id);
                },
                icon: const Icon(Icons.person_add_alt),
                label: const Text('New customer'),
              ),
              if (c != null && svc.outstanding(c.id) > zero)
                Pill('Already owes ${inr(svc.outstanding(c.id))}', color: RiekiColors.loss),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final ch in store.activeChannels)
                ChoiceChip(
                  label: Text(ch.commissionPct > zero ? '${ch.name} · ${qtyText(ch.commissionPct)}%' : ch.name),
                  selected: svc.channel(draft.channelId)?.id == ch.id,
                  onSelected: (_) => setState(() {
                    draft.channelId = ch.id;
                    _setIncl(store, ch.pricesIncludeTax);
                  }),
                ),
            ],
          ),
          if (svc.chargesGst)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Prices include GST (MRP style)'),
              value: draft.pricesIncludeTax,
              onChanged: (v) => setState(() => _setIncl(store, v)),
            )
          else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Pill('Bill of Supply — no GST (composition / unregistered business)'),
            ),
          const Divider(),
          if (draft.lines.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Tap a product to add it to the bill',
                textAlign: TextAlign.center,
                style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
              ),
            ),
          for (final (i, l) in draft.lines.indexed) _lineRow(store, l, p, i),
          if (previewError != null) Padding(padding: const EdgeInsets.only(top: 8), child: Banner2(previewError)),
          if (p != null) ...[
            const Divider(height: 24),
            kv('Taxable value', inr(p.invoice.taxable)),
            if (p.invoice.igst > zero) kv('IGST', inr(p.invoice.igst)),
            if (p.invoice.cgst > zero) ...[kv('CGST', inr(p.invoice.cgst)), kv('SGST', inr(p.invoice.sgst))],
            if (p.invoice.roundOff != zero) kv('Round off', inr(p.invoice.roundOff)),
            kv('Total', inr(p.total), big: true),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${p.commission > zero ? '${p.channelName} commission ${inr(p.commission)} · ' : ''}'
                'Profit ${inr(p.profitAfterCommission)}'
                '${p.profit.marginPct == null ? '' : ' (${fixed(p.profit.marginPct!, 1)}% margin)'} · cost of goods ${inr(p.costOfGoods)}',
                style: t.textTheme.bodySmall?.copyWith(
                  color: p.profit.grossProfit >= zero ? RiekiColors.profit : RiekiColors.loss,
                ),
              ),
            ),
            const Divider(height: 24),
            Text('Payment', style: t.textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in [PayMode.cash, PayMode.upi, PayMode.card])
                  ActionChip(
                    label: Text('${payLabel(m)} full'),
                    onPressed: () => setState(() {
                      paymentTouched = true;
                      draft.paid
                        ..clear()
                        ..[m] = p.total;
                      gen++;
                    }),
                  ),
                if (draft.customerId != null)
                  ActionChip(
                    label: const Text('All on credit'),
                    onPressed: () => setState(() {
                      paymentTouched = true;
                      draft.paid.clear();
                      gen++;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                for (final m in [PayMode.cash, PayMode.upi, PayMode.card])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: 44, child: Text(payLabel(m))),
                      DecimalField(
                        key: ValueKey('pay$m$gen'),
                        value: paymentTouched ? (draft.paid[m] ?? zero) : (m == defaultMode ? p.total : zero),
                        prefix: '₹',
                        width: 120,
                        onChanged: (v) => setState(() {
                          if (!paymentTouched) {
                            paymentTouched = true;
                            draft.paid
                              ..clear()
                              ..[defaultMode] = p.total;
                          }
                          draft.paid[m] = v;
                        }),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (credit > zero)
              Pill(
                draft.customerId == null
                    ? 'Unpaid ${inr(credit)} — choose a customer to give credit'
                    : 'On credit (udhaar): ${inr(credit)}',
                color: RiekiColors.loss,
              )
            else if (credit < zero)
              Pill('Change to return: ${inr(-credit)}', color: t.colorScheme.tertiary),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: posting || credit < zero ? null : () => _save(store, p),
              icon: const Icon(Icons.check),
              label: Text(editing == null ? 'Save bill ${inr(p.total)}' : 'Save changes ${inr(p.total)}'),
            ),
            if (credit < zero)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Enter the bill amount as paid (not the cash handed over) to save.',
                  style: t.textTheme.bodySmall,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _lineRow(RiekiStore store, SaleLineDraft l, SalePreview? p, int index) {
    final t = Theme.of(context);
    final item = store.item(l.itemId!)!;
    final units = store.converter(item.id).usableUnits().map((u) => u.code).toList();
    final idx = p?.lines.indexOf(l) ?? -1;
    final il = idx >= 0 ? p!.invoice.lines[idx] : null;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(width: 150, child: Text(item.name, style: t.textTheme.titleSmall)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() {
                    if (l.qty > one) {
                      l.qty -= one;
                    } else {
                      draft.lines.remove(l);
                    }
                    gen++;
                  }),
                  icon: const Icon(Icons.remove, size: 16),
                ),
                DecimalField(
                  key: ValueKey('q${_key(l)}-$gen'),
                  value: l.qty,
                  allowZero: false,
                  width: 80,
                  onChanged: (v) => setState(() => l.qty = v),
                ),
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() {
                    l.qty += one;
                    gen++;
                  }),
                  icon: const Icon(Icons.add, size: 16),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Unit',
                  onSelected: (u) => setState(() {
                    l.unit = u;
                    l.price = store.salesSvc.defaultPrice(item, u, includeTax: draft.pricesIncludeTax) ?? l.price;
                    gen++;
                  }),
                  itemBuilder: (_) => [for (final u in units) PopupMenuItem(value: u, child: Text(u))],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: Text(
                      l.unit,
                      style: TextStyle(color: t.colorScheme.primary, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
            DecimalField.optional(
              key: ValueKey('p${_key(l)}-$gen'),
              value: l.price,
              prefix: '₹',
              suffix: '/${l.unit}',
              hint: 'price',
              width: 130,
              onOptionalChanged: (v) => setState(() => l.price = v),
            ),
            if (il != null) Text(inr(il.total), style: t.textTheme.titleSmall?.merge(tabular)),
            IconButton(
              tooltip: 'Remove',
              onPressed: () => setState(() {
                draft.lines.remove(l);
                gen++;
              }),
              icon: const Icon(Icons.close, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
