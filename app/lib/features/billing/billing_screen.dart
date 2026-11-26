import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../../widgets/barcode_scan.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/sales_service.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/help_texts.dart';
import '../../widgets/decimal_field.dart';
import '../team/team_screens.dart' show allowOrAsk;
import '../items/set_price_dialog.dart';
import '../production/production_screen.dart' show RunEditor;
import '../purchase/purchase_screen.dart' show PurchaseEditor;
import '../../data/stock_service.dart' show PurchaseDraft;
import '../../data/sync_service.dart' show saleDraftToJson, saleDraftFromJson;
import 'customers_screen.dart' show CustomerEditor;
import 'invoice_pdf.dart';
import 'sales_list.dart';

String payLabel(PayMode m) => switch (m) {
  PayMode.cash => 'Cash',
  PayMode.upi => 'UPI',
  PayMode.card => 'Card',
  PayMode.bank => 'Bank',
};

/// Fast POS billing: tap products, then one tap for how it was paid.
/// Phone: products first, a bottom bar with the running total, then
/// "Review bill". Wide screens: products and bill side by side.
class BillingScreen extends StatefulWidget {
  /// When set, the screen edits this saved bill instead of making a new one.
  final int? editSaleId;
  const BillingScreen({super.key, this.editSaleId});
  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

/// One product on the billing grid (public so tests can find it).
class ProductTile extends StatelessWidget {
  final String name;
  final String price;
  final String stock;
  final bool noPrice;
  final bool outOfStock;
  final String? inBill;
  final VoidCallback onTap;

  /// One less of it in the bill (shown when it is in the bill).
  final VoidCallback? onRemove;
  const ProductTile({
    super.key,
    required this.name,
    required this.price,
    required this.stock,
    required this.noPrice,
    required this.outOfStock,
    required this.inBill,
    required this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final selected = inBill != null;
    // Out of stock: dimmed, so it is not tapped by mistake (still tappable —
    // the bill then offers the fixes).
    return Opacity(
      opacity: outOfStock && !selected ? (t.brightness == Brightness.dark ? 0.72 : 0.55) : 1,
      child: Material(
      color: selected ? cs.primaryContainer : cs.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The name takes what price and stock leave: a long name
                  // on a narrow phone shortens instead of pushing them out.
                  Expanded(
                    child: ClipRect(
                      child: Padding(
                        padding: EdgeInsets.only(right: selected ? 26 : 0),
                        child: Text(
                          name,
                          // Large text: one line, so price and stock still fit.
                          maxLines: MediaQuery.textScalerOf(context).scale(16) / 16 > 1.2 ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: selected ? cs.onPrimaryContainer : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    price,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.titleMedium?.merge(tabular).copyWith(
                      fontWeight: FontWeight.w700,
                      color: noPrice ? cs.error : (selected ? cs.onPrimaryContainer : cs.primary),
                    ),
                  ),
                  Text(
                    stock,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.bodySmall?.copyWith(
                      color: outOfStock ? RiekiColors.loss : (selected ? cs.onPrimaryContainer : cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 26),
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(13)),
                  child: Text(
                    inBill!,
                    style: t.textTheme.labelMedium?.copyWith(color: cs.onPrimary, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            if (selected && onRemove != null)
              Positioned(
                right: 2,
                bottom: 2,
                child: IconButton(
                  tooltip: 'One less',
                  onPressed: onRemove,
                  icon: Icon(Icons.remove_circle_outline, color: cs.primary),
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }
}

class _BillingScreenState extends State<BillingScreen> {
  SaleDraft draft = SaleDraft();

  /// One-tap payment: paid in full in [payMode], or all on credit when null.
  /// [split] switches to typing amounts per mode (draft.paid).
  PayMode? payMode = PayMode.cash;

  /// Phone: profit hidden until tapped — the customer often sees the screen.
  bool showProfit = false;
  bool split = false;

  /// Phone only: showing the bill (review + payment) instead of products.
  bool reviewing = false;

  bool _editLoaded = false;
  SaleRow? editing;

  void _loadEdit(RiekiStore store) {
    if (_editLoaded || widget.editSaleId == null) return;
    _editLoaded = true;
    editing = store.sales.firstWhere((s) => s.id == widget.editSaleId);
    draft = store.salesSvc.draftFrom(widget.editSaleId!);
    reviewing = true;
    final paid = sumOf(draft.paid.values);
    if (draft.paid.isEmpty) {
      payMode = null;
    } else if (draft.paid.length == 1 && paid == editing!.total) {
      // Paid in full: stay "paid in full" in the same mode as the total changes.
      payMode = draft.paid.keys.single;
      draft.paid.clear();
    } else {
      split = true;
    }
  }

  String query = '';
  String? error;
  bool posting = false;
  int gen = 0; // resets input fields after a bill is saved
  final _lineKeys = <SaleLineDraft, int>{};
  int _seed = 0;
  final _search = TextEditingController();

  /// Item that is short of stock in the current bill, if any.
  int? _short;

  /// Stock ran out while billing: add what is on the shelf now (a stock
  /// count at the item's cost), without leaving the bill.
  Future<void> _addStock(RiekiStore store, int itemId) async {
    final item = store.item(itemId)!;
    final have = store.inventory.onHand('$itemId');
    final need = draft.lines.where((l) => l.itemId == itemId).fold(zero, (a, l) => a + l.qty);
    var qty = need > have ? need : have;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Stock of ${item.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Rieki shows ${qtyText(have)} ${item.stockUnit}. How many do you have on the shelf now?'),
            const SizedBox(height: 12),
            DecimalField(value: qty, allowZero: false, width: 140, suffix: item.stockUnit, onChanged: (v) => qty = v),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save stock')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await store.stock.recordCount(itemId, qty, note: 'Stock count from billing');
      if (mounted) setState(() => error = null);
    } on MissingCost {
      if (mounted) {
        setState(() => error = '${item.name} has no cost yet. Open Items → ${item.name} and enter its cost${store.uses(Module.making) ? ' (or a recipe)' : ''}, then add stock.');
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  /// Short-stock message with the ways out, right where the problem is.
  Widget _shortStock(RiekiStore store, String message) {
    final id = _short;
    final f = id == null || !store.uses(Module.making) ? null : store.formulaForItem(id);
    final item = id == null ? null : store.item(id);
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
            if (id != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (f != null)
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(fullscreenDialog: true, builder: (_) => RunEditor(formulaId: f.id)),
                      ),
                      icon: const Icon(Icons.precision_manufacturing_outlined),
                      label: const Text('Record batch'),
                    ),
                  if (item != null && item.kind != ItemKind.manufactured)
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          fullscreenDialog: true,
                          builder: (_) => PurchaseEditor(
                            initial: PurchaseDraft()
                              ..lines.first.itemId = item.id
                              ..lines.first.unit = item.stockUnit,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Add purchase'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => _addStock(store, id),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Count stock'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  int _key(SaleLineDraft l) => _lineKeys.putIfAbsent(l, () => _seed++);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// What is paid, by mode, for a bill of [total].
  Map<PayMode, Rational> _paid(Rational total) =>
      split ? draft.paid : (payMode == null ? {} : {payMode!: total});

  /// Phone camera: scan pack after pack; each adds one to the bill.
  Future<void> _cameraScan(RiekiStore store, List<ItemRow> sellable) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => BarcodeScanPage(
        title: 'Scan to bill',
        onCode: (code) {
          final hit = store.itemByGtin(code);
          if (hit == null) return ScanResult(false, 'No product has barcode $code');
          if (!sellable.contains(hit)) return ScanResult(false, '${hit.name} has no selling price yet');
          _add(store, hit);
          final q = draft.lines.where((l) => l.itemId == hit.id).fold(zero, (a, l) => a + l.qty);
          return ScanResult(true, '${hit.name} added · ${qtyText(q)} on bill');
        },
      ),
    ),
  );

  /// A fresh bill, keeping the channel and the GST style.
  void _clearBill() {
    draft = SaleDraft()
      ..channelId = draft.channelId
      ..pricesIncludeTax = draft.pricesIncludeTax;
    payMode = PayMode.cash;
    split = false;
    reviewing = false;
    query = '';
    _search.clear();
    error = null;
    gen++;
  }

  /// "Hold": parks this bill on this device and starts a fresh one (1.3).
  Future<void> _hold(RiekiStore store, {bool quiet = false}) async {
    if (draft.lines.isEmpty) return;
    final now = DateTime.now();
    final label = store.salesSvc.customer(draft.customerId)?.name ??
        'Bill held at ${now.hour}:${now.minute.toString().padLeft(2, '0')}';
    await store.db.into(store.db.heldBills).insert(
      HeldBillsCompanion.insert(heldAt: now, label: Value(label), draft: jsonEncode(saleDraftToJson(draft))),
    );
    if (!mounted) return;
    setState(_clearBill);
    if (!quiet) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Held: $label. Resume it from “Held” at the top.')));
    }
  }

  /// Back to a held bill; the bill open now is held first, so none is lost.
  Future<void> _resume(RiekiStore store, HeldBillRow h) async {
    if (draft.lines.isNotEmpty) await _hold(store, quiet: true);
    final back = _heldDraft(store, h);
    await (store.db.delete(store.db.heldBills)..where((x) => x.id.equals(h.id))).go();
    if (!mounted) return;
    setState(() {
      _clearBill();
      draft = back;
    });
  }

  /// A held bill back, without lines of items deleted since; dated now.
  SaleDraft _heldDraft(RiekiStore store, HeldBillRow h) {
    final d = saleDraftFromJson(jsonDecode(h.draft) as Map<String, Object?>)
      ..date = DateTime.now()
      ..paid.clear();
    d.lines.removeWhere((l) => store.item(l.itemId!) == null);
    return d;
  }

  /// Total of a held bill for the list ('—' when it cannot be worked out now).
  String _heldTotal(RiekiStore store, HeldBillRow h) {
    try {
      final d = _heldDraft(store, h);
      return inr(store.salesSvc.preview(d).total);
    } catch (_) {
      return '—';
    }
  }

  Future<void> _showHeld(RiekiStore store) async {
    final pick = await showModalBottomSheet<(HeldBillRow, bool)>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text('Held bills', style: Theme.of(c).textTheme.titleMedium),
            ),
            if (draft.lines.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('The bill open now will be held when you resume another.', style: Theme.of(c).textTheme.bodySmall),
              ),
            for (final h in store.heldBills)
              ListTile(
                leading: const Icon(Icons.pause_circle_outline),
                title: Text(h.label),
                subtitle: Text(
                  '${(jsonDecode(h.draft)['lines'] as List).length} items · held ${h.heldAt.hour}:${h.heldAt.minute.toString().padLeft(2, '0')}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_heldTotal(store, h), style: Theme.of(c).textTheme.titleSmall),
                    IconButton(tooltip: 'Delete held bill', icon: const Icon(Icons.delete_outline), onPressed: () => Navigator.pop(c, (h, false))),
                  ],
                ),
                onTap: () => Navigator.pop(c, (h, true)),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (pick == null || !mounted) return;
    final (h, resume) = pick;
    if (resume) return _resume(store, h);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete “${h.label}”?'),
        content: const Text('The held bill is removed. Nothing was sold, so stock does not change.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await (store.db.delete(store.db.heldBills)..where((x) => x.id.equals(h.id))).go();
  }

  /// Adds one [unit] of [item] (default: its stock unit), or one more to its line.
  void _add(RiekiStore store, ItemRow item, {String? unit}) {
    final u = unit ?? item.stockUnit;
    setState(() {
      error = null;
      final existing = draft.lines.where((l) => l.itemId == item.id && l.unit == u).firstOrNull;
      if (existing != null) {
        existing.qty += one;
        gen++;
        return;
      }
      draft.lines.add(
        SaleLineDraft()
          ..itemId = item.id
          ..unit = u
          ..gstRate = item.gstRate
          ..price = store.salesSvc.defaultPrice(item, u, includeTax: draft.pricesIncludeTax),
      );
    });
  }

  /// Units an item is sold in with a price: its stock unit (when it has a
  /// price) and each unit with its own price (docs R1b).
  List<(String, Rational)> _sellingUnits(RiekiStore store, ItemRow item) => [
    if (item.salePrice != null) (item.stockUnit, store.salesSvc.defaultPrice(item, item.stockUnit, includeTax: draft.pricesIncludeTax)!),
    for (final u in store.unitPricesOf(item.id).keys)
      if (u != item.stockUnit) (u, store.salesSvc.defaultPrice(item, u, includeTax: draft.pricesIncludeTax)!),
  ];

  /// Tap on an item sold in more than one unit: which one?
  Future<void> _addChoosingUnit(RiekiStore store, ItemRow item) async {
    final units = _sellingUnits(store, item);
    if (units.length <= 1) return _add(store, item, unit: units.firstOrNull?.$1);
    final conv = store.converter(item.id);
    final u = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(item.name, style: Theme.of(c).textTheme.titleMedium),
            ),
            for (final (unit, price) in units)
              ListTile(
                leading: const Icon(Icons.add_shopping_cart),
                title: Text('1 $unit'),
                subtitle: unit == item.stockUnit ? null : Text('= ${qtyText(conv.toStock(one, Units.parse(unit)))} ${item.stockUnit}'),
                trailing: Text(inr(price), style: Theme.of(c).textTheme.titleMedium),
                onTap: () => Navigator.pop(c, unit),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (u != null && mounted) _add(store, item, unit: u);
  }

  void _setCustomer(RiekiStore store, int? id) {
    setState(() {
      draft.customerId = id;
      if (id == null && payMode == null && !split) payMode = PayMode.cash;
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

  Future<void> _pickCustomer(RiekiStore store) async {
    final picked = await showModalBottomSheet<int?>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => _CustomerPicker(store: store, selected: draft.customerId),
    );
    if (!mounted || picked == null) return;
    if (picked == _CustomerPicker.newCustomer) {
      final id = await showEditor<int>(context, const CustomerEditor());
      if (id != null) _setCustomer(store, id);
    } else {
      _setCustomer(store, picked == _CustomerPicker.walkIn ? null : picked);
    }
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
    final paid = Map.of(_paid(p.total));
    draft.paid
      ..clear()
      ..addAll(paid);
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
    // A discount above the business's limit needs that right, or the owner's
    // or a manager's PIN (docs/09). Team off: always allowed.
    final gross = sumOf(p.source.map((l) => l.qty * l.price!));
    final disc = sumOf(p.source.map((l) => l.discount)) + p.discount;
    if (discountAboveLimit(gross: gross, discount: disc, limitPct: store.business?.teamDiscountLimit ?? di(5)) &&
        !await allowOrAsk(context, store, Right.bigDiscount, what: 'give ${inr(disc)} discount on this bill')) {
      return;
    }
    if (!mounted) return;
    final warnings = store.salesSvc.warnings(p, draft.date, editingSaleId: editing?.id);
    if (warnings.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded, color: Colors.deepOrange),
          title: const Text('Check before saving'),
          content: Text(warnings.join('\n')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Check again')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save anyway')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    if (editing != null) return _saveEdit(store, p);
    final paid = Map.of(_paid(p.total));
    draft.paid
      ..clear()
      ..addAll(paid);
    setState(() => posting = true);
    try {
      final id = await store.salesSvc.post(draft);
      if (!mounted) return;
      // Read the saved bill from the database itself: the live list may not
      // have refreshed yet (found on a real phone: "Bill  saved" with no number).
      final sale = await (store.db.select(store.db.sales)..where((s) => s.id.equals(id))).getSingleOrNull();
      if (!mounted) return;
      setState(() {
        _clearBill();
        posting = false;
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
            TextButton.icon(
              onPressed: () => printInvoicePdf(store, id),
              icon: const Icon(Icons.print_outlined),
              label: const Text('Print'),
            ),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('New bill')),
          ],
        ),
      );
    } catch (e) {
      setState(() {
        posting = false;
        error = _message(store, e);
        // The bill stays as it was so nothing has to be entered again.
        if (!split) draft.paid.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    _loadEdit(store);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    SalePreview? p;
    String? previewError;
    _short = null;
    if (draft.lines.isNotEmpty) {
      try {
        p = store.salesSvc.preview(draft);
      } on InsufficientStock catch (e) {
        _short = int.tryParse(e.itemId);
        previewError =
            'Only ${qtyText(e.available)} ${store.item(int.parse(e.itemId))?.stockUnit} '
            '${store.nameOf(e.itemId)} in stock.';
      } catch (e) {
        previewError = e is ArgumentError ? '${e.message}' : '$e';
      }
    }
    final showBill = wide || reviewing;
    final title = editing != null ? 'Edit bill ${editing!.invoiceNo}' : (!wide && reviewing ? 'Review bill' : 'Billing');
    return PopScope(
      canPop: wide || !reviewing || editing != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => reviewing = false);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: !wide && reviewing && editing == null
              ? IconButton(
                  tooltip: 'Add more items',
                  onPressed: () => setState(() => reviewing = false),
                  icon: const Icon(Icons.arrow_back),
                )
              : null,
          title: Text(title),
          actions: [
            if (editing == null) ...[
              if (draft.lines.isNotEmpty)
                IconButton(
                  tooltip: 'Hold this bill (serve the next customer)',
                  onPressed: () => _hold(store),
                  icon: const Icon(Icons.pause_circle_outline),
                ),
              if (store.heldBills.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _showHeld(store),
                  icon: const Icon(Icons.playlist_play),
                  label: Text('Held (${store.heldBills.length})'),
                ),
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
                  Expanded(child: _products(store, wide: true)),
                  const VerticalDivider(width: 1),
                  SizedBox(width: 460, child: _bill(store, p, previewError)),
                ],
              )
            : (showBill ? _bill(store, p, previewError) : _products(store, wide: false)),
        bottomNavigationBar: wide || draft.lines.isEmpty
            ? null
            : !reviewing
            ? _bottomBar(store, p, previewError)
            : p == null
            ? null
            : SafeArea(
                child: Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 10), child: _saveButton(store, p)),
              ),
      ),
    );
  }

  /// Save, enabled only when the money adds up (and credit is allowed).
  Widget _saveButton(RiekiStore store, SalePreview p) {
    final paid = sumOf(_paid(p.total).values);
    final credit = p.total - paid;
    final noCredit = !store.uses(Module.credit) && editing == null && credit > zero;
    return FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
      onPressed: posting || credit < zero || noCredit ? null : () => _save(store, p),
      icon: const Icon(Icons.check),
      label: Text(
        editing == null ? 'Save bill ${inr(p.total)}' : 'Save changes ${inr(p.total)}',
        style: const TextStyle(fontSize: 17),
      ),
    );
  }

  /// Phone: running total and the way to the bill.
  Widget _bottomBar(RiekiStore store, SalePreview? p, String? previewError) {
    final t = Theme.of(context);
    final count = draft.lines.length;
    return SafeArea(
      child: Material(
        color: t.colorScheme.surfaceContainer,
        shape: Border(top: BorderSide(color: t.colorScheme.outlineVariant)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$count ${count == 1 ? 'item' : 'items'}', style: t.textTheme.bodySmall),
                    Text(
                      p == null ? '—' : inr(p.total),
                      style: t.textTheme.headlineSmall?.merge(tabular).copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (previewError != null)
                      Text(previewError, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.colorScheme.error)),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52), padding: const EdgeInsets.symmetric(horizontal: 22)),
                onPressed: () => setState(() => reviewing = true),
                icon: const Icon(Icons.arrow_forward),
                iconAlignment: IconAlignment.end,
                label: const Text('Review bill'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Customer and channel in one compact row.
  Widget _options(RiekiStore store) {
    final svc = store.salesSvc;
    final c = svc.customer(draft.customerId);
    final ch = svc.channel(draft.channelId);
    final owes = c == null ? zero : svc.outstanding(c.id);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ActionChip(
          avatar: Icon(c == null ? Icons.person_outline : Icons.person),
          label: Text(c?.name ?? 'Walk-in customer'),
          onPressed: () => _pickCustomer(store),
        ),
        if (store.activeChannels.length > 1)
          PopupMenuButton<int>(
            tooltip: 'Sales channel',
            onSelected: (id) => setState(() {
              draft.channelId = id;
              final sel = store.activeChannels.firstWhere((x) => x.id == id);
              _setIncl(store, sel.pricesIncludeTax);
            }),
            itemBuilder: (_) => [
              for (final x in store.activeChannels)
                CheckedPopupMenuItem(
                  value: x.id,
                  checked: x.id == ch?.id,
                  child: Text(x.commissionPct > zero ? '${x.name} · ${qtyText(x.commissionPct)}%' : x.name),
                ),
            ],
            child: Chip(
              avatar: const Icon(Icons.storefront_outlined),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [Text(ch?.name ?? 'Channel'), const Icon(Icons.arrow_drop_down, size: 20)],
              ),
            ),
          ),
        if (owes > zero) Pill('Already owes ${inr(owes)}', color: RiekiColors.loss),
      ],
    );
  }

  Widget _products(RiekiStore store, {required bool wide}) {
    // Bought items without a price: shown in a shop (without Making every
    // item is for sale; the tile says "Set price"), else only when searched
    // (a maker's raw materials stay out of the way). Semi-finished goods
    // (dough, batter — used inside other recipes) only with a price or when
    // searched.
    final making = store.uses(Module.making);
    final sellable = store.activeItems
        .where((i) => i.kind != ItemKind.purchased || i.salePrice != null || !making || query.isNotEmpty || store.unitPricesOf(i.id).isNotEmpty)
        .where((i) => i.salePrice != null || query.isNotEmpty || store.unitPricesOf(i.id).isNotEmpty || store.stockClassOfItem(i) != StockClass.semiFinished)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final q = query.toLowerCase();
    final shown = sellable.where((i) => q.isEmpty || i.name.toLowerCase().contains(q) || (i.gtin.isNotEmpty && i.gtin == q.trim())).toList();
    final qtyInBill = <int, Rational>{};
    for (final l in draft.lines) {
      qtyInBill[l.itemId!] = (qtyInBill[l.itemId!] ?? zero) + l.qty;
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          sliver: SliverList.list(
            children: [
              if (!wide) ...[_options(store), const SizedBox(height: 8)],
              TextField(
                controller: _search,
                onChanged: (v) => setState(() => query = v),
                // A barcode scanner types the code and presses Enter.
                onSubmitted: (v) {
                  final hit = store.itemByGtin(v.replaceAll(' ', ''));
                  if (hit == null) return;
                  _search.clear();
                  query = '';
                  if (sellable.contains(hit)) {
                    _add(store, hit);
                  } else {
                    setState(() => error = '${hit.name} has no selling price yet');
                  }
                },
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search product or scan barcode',
                  suffixIcon: query.isEmpty
                      ? (canScanWithCamera
                            ? IconButton(
                                tooltip: 'Scan barcode with camera',
                                onPressed: () => _cameraScan(store, sellable),
                                icon: const Icon(Icons.qr_code_scanner),
                              )
                            : null)
                      : IconButton(
                          tooltip: 'Clear',
                          onPressed: () => setState(() {
                            query = '';
                            _search.clear();
                          }),
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              if (error != null && !wide) ...[const SizedBox(height: 8), Banner2(error!)],
            ],
          ),
        ),
        if (sellable.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No products to sell yet. Add your items (Items → New item) and give them a selling price.'),
            ),
          )
        else if (shown.isEmpty)
          SliverToBoxAdapter(
            child: Padding(padding: const EdgeInsets.all(20), child: Text('No product matches "$query".')),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              // Grows with the phone's font size (large text never overflows).
              mainAxisExtent: 112 * ((MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1, 3)) + 8,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: shown.length,
            itemBuilder: (context, n) {
              final i = shown[n];
              final onHand = store.inventory.onHand('${i.id}');
              final inBill = qtyInBill[i.id];
              final units = _sellingUnits(store, i);
              return ProductTile(
                key: ValueKey('product-${i.id}'),
                name: i.name,
                price: units.isEmpty ? 'Set price' : units.map((x) => '${inr(x.$2)}/${x.$1}').join(' · '),
                noPrice: units.isEmpty,
                stock: !store.tracksStock(i.id)
                    ? ''
                    : (onHand <= zero ? 'Out of stock' : '${qtyText(onHand)} ${i.stockUnit} in stock'),
                outOfStock: store.tracksStock(i.id) && onHand <= zero,
                inBill: inBill == null ? null : qtyText(inBill),
                onRemove: () => setState(() {
                  final l = draft.lines.lastWhere((x) => x.itemId == i.id);
                  if (l.qty > one) {
                    l.qty -= one;
                  } else {
                    draft.lines.remove(l);
                  }
                  gen++;
                }),
                onTap: () async {
                  // No price yet → set it right here instead of sending the user away.
                  if (units.isEmpty) {
                    if (!store.may(Right.editItems)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${i.name} has no price yet — ask the owner or a manager to set it.')),
                      );
                      return;
                    }
                    final ok = await showSetPrice(context, store, i);
                    if (ok != true || !mounted) return;
                    await Future<void>.delayed(const Duration(milliseconds: 50));
                    final fresh = store.item(i.id);
                    if (fresh != null && mounted) _add(store, fresh);
                    return;
                  }
                  await _addChoosingUnit(store, i);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _bill(RiekiStore store, SalePreview? p, String? previewError) {
    final t = Theme.of(context);
    final svc = store.salesSvc;
    final total = p?.total;
    final paid = total == null ? zero : sumOf(_paid(total).values);
    final credit = total == null ? zero : total - paid;
    // Credit switched off (Settings → Features): new bills are paid in full.
    final noCredit = !store.uses(Module.credit) && editing == null && credit > zero;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    Widget kv(String k, String v, {bool big = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(k, style: big ? t.textTheme.titleMedium : t.textTheme.bodyMedium)),
          Text(
            v,
            style: (big ? t.textTheme.headlineSmall : t.textTheme.bodyMedium)
                ?.merge(tabular)
                .copyWith(color: color, fontWeight: big ? FontWeight.w700 : null),
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        if (error != null) ...[Banner2(error!), const SizedBox(height: 10)],
        _options(store),
        const SizedBox(height: 12),
        if (draft.lines.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              'Tap a product to add it to the bill',
              textAlign: TextAlign.center,
              style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ),
        for (final l in draft.lines) _lineRow(store, l, p),
        if (!wide && editing == null && draft.lines.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => reviewing = false),
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text('Add more items'),
            ),
          ),
        if (previewError != null) _shortStock(store, previewError),
        if (p != null)
          for (final w in svc.warnings(p, draft.date, editingSaleId: editing?.id))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 18, color: Colors.deepOrange),
                  const SizedBox(width: 6),
                  Expanded(child: Text(w, style: const TextStyle(color: Colors.deepOrange))),
                ],
              ),
            ),
        if (draft.lines.isNotEmpty) ...[
          const Divider(height: 24),
          InkWell(
            key: const ValueKey('discount'),
            onTap: () => _discountDialog(),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(Icons.local_offer_outlined, size: 18, color: t.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      draft.discount == zero
                          ? 'Add discount'
                          : 'Discount${draft.discountPercent ? ' ${qtyText(draft.discount)}%' : ''}',
                      style: TextStyle(color: t.colorScheme.primary),
                    ),
                  ),
                  if (p != null && p.discount > zero)
                    Text('− ${inr(p.discount)}', style: tabular.copyWith(color: RiekiColors.loss)),
                ],
              ),
            ),
          ),
        ],
        if (p != null) ...[
          const Divider(height: 24),
          if (svc.chargesGst) ...[
            kv('Taxable value', inr(p.invoice.taxable)),
            if (p.invoice.igst > zero) kv('IGST', inr(p.invoice.igst)),
            if (p.invoice.cgst > zero) kv('CGST + SGST', inr(p.invoice.cgst + p.invoice.sgst)),
          ],
          if (p.invoice.roundOff != zero) kv('Round off', inr(p.invoice.roundOff)),
          const SizedBox(height: 4),
          kv('Total', inr(p.total), big: true),
          if (store.showsProfit || p.commission > zero)
          InkWell(
            // Phone: hidden until tapped (the customer often sees the screen).
            onTap: wide ? null : () => setState(() => showProfit = !showProfit),
            child: Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 2),
              child: Text(
                '${p.commission > zero ? '${p.channelName} commission ${inr(p.commission)} · ' : ''}'
                '${!store.showsProfit ? '' : (wide || showProfit) ? 'Profit ${inr(p.profitAfterCommission)}'
                    '${p.profit.marginPct == null ? '' : ' (${fixed(p.profit.marginPct!, 1)}%)'}' : 'Profit ••••  (tap to see)'}',
                style: t.textTheme.bodySmall?.copyWith(
                  color: !(wide || showProfit)
                      ? t.colorScheme.onSurfaceVariant
                      : (p.profit.grossProfit >= zero ? RiekiColors.profit : RiekiColors.loss),
                ),
              ),
            ),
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
          const Divider(height: 20),
          Text('Paid by', style: t.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in [PayMode.cash, PayMode.upi, PayMode.card])
                ChoiceChip(
                  label: Text(payLabel(m)),
                  selected: !split && payMode == m,
                  onSelected: (_) => setState(() {
                    split = false;
                    payMode = m;
                  }),
                ),
              if (store.uses(Module.credit) || payMode == null)
              ChoiceChip(
                label: const Text('On credit'),
                selected: !split && payMode == null,
                onSelected: (_) async {
                  if (draft.customerId == null) {
                    await _pickCustomer(store);
                    if (draft.customerId == null) return;
                  }
                  setState(() {
                    split = false;
                    payMode = null;
                  });
                },
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() {
                if (split) {
                  split = false;
                  payMode ??= PayMode.cash;
                } else {
                  draft.paid
                    ..clear()
                    ..addAll(_paid(p.total));
                  split = true;
                }
                gen++;
              }),
              child: Text(split ? 'Paid in one go' : 'Split or part payment'),
            ),
          ),
          if (split)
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
                        value: draft.paid[m] ?? zero,
                        prefix: '₹',
                        width: 120,
                        onChanged: (v) => setState(() => draft.paid[m] = v),
                      ),
                    ],
                  ),
              ],
            ),
          const SizedBox(height: 8),
          if (noCredit)
            Pill('Unpaid ${inr(credit)} — take the full amount (Credit is off in Settings → Features)', color: RiekiColors.loss)
          else if (credit > zero)
            Pill(
              draft.customerId == null
                  ? 'Unpaid ${inr(credit)} — choose a customer to give credit'
                  : 'On credit: ${inr(credit)}',
              color: RiekiColors.loss,
            )
          else if (credit < zero)
            Pill('Change to return: ${inr(-credit)}', color: t.colorScheme.tertiary),
          const SizedBox(height: 16),
          // Phone: Save stays pinned at the bottom of the screen instead.
          if (wide) _saveButton(store, p),
          if (credit < zero)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Enter the bill amount as paid (not the cash handed over) to save.', style: t.textTheme.bodySmall),
            ),
        ],
      ],
    );
  }

  /// One bill line: name and price (tap to change), − qty +, line total.
  Widget _lineRow(RiekiStore store, SaleLineDraft l, SalePreview? p) {
    final t = Theme.of(context);
    final item = store.item(l.itemId!)!;
    final idx = p?.source.indexOf(l) ?? -1;
    final il = idx >= 0 ? p!.invoice.lines[idx] : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _editLine(store, l),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: t.textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.price == null ? 'Tap to set price' : '${inr(l.price!)} / ${l.unit}',
                          style: t.textTheme.bodySmall?.merge(tabular).copyWith(
                            color: l.price == null ? t.colorScheme.error : t.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.edit_outlined, size: 13, color: t.colorScheme.primary),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: l.qty > one ? 'One less' : 'Remove',
            onPressed: () => setState(() {
              if (l.qty > one) {
                l.qty -= one;
              } else {
                draft.lines.remove(l);
              }
              gen++;
            }),
            icon: Icon(l.qty > one ? Icons.remove : Icons.delete_outline, size: 18),
          ),
          InkWell(
            onTap: () => _editLine(store, l),
            child: SizedBox(
              key: ValueKey('q${_key(l)}-$gen'),
              width: 44,
              child: Text(qtyText(l.qty), textAlign: TextAlign.center, style: t.textTheme.titleMedium?.merge(tabular)),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'One more',
            onPressed: () => setState(() {
              l.qty += one;
              gen++;
            }),
            icon: const Icon(Icons.add, size: 18),
          ),
          SizedBox(
            width: 86,
            child: Text(
              il == null ? '' : inr(il.total),
              textAlign: TextAlign.right,
              style: t.textTheme.titleSmall?.merge(tabular),
            ),
          ),
        ],
      ),
    );
  }

  /// Change quantity, unit or price of a line, or remove it.
  /// Bill discount: ₹ flat or % of the bill (docs R9a).
  Future<void> _discountDialog() async {
    var percent = draft.discountPercent;
    var value = draft.discount;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Discount on this bill'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('₹ Flat')),
                  ButtonSegment(value: true, label: Text('% Percent')),
                ],
                selected: {percent},
                onSelectionChanged: (x) => set(() => percent = x.first),
              ),
              const SizedBox(height: 14),
              DecimalField(
                key: ValueKey('disc-$percent'),
                value: value,
                prefix: percent ? null : '₹',
                suffix: percent ? '%' : null,
                width: 160,
                onChanged: (v) => value = v,
              ),
              const SizedBox(height: 10),
              Text(
                percent ? 'Percent of the bill amount.' : 'Rupees off the bill amount.',
                style: Theme.of(c).textTheme.bodySmall,
              ),
              Text(
                'GST is charged on the price after discount.',
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            if (draft.discount != zero) TextButton(onPressed: () { value = zero; Navigator.pop(c, true); }, child: const Text('No discount')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Apply')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      draft.discount = value;
      draft.discountPercent = value == zero ? false : percent;
    });
  }

  Future<void> _editLine(RiekiStore store, SaleLineDraft l) async {
    final item = store.item(l.itemId!)!;
    final units = store.converter(item.id).usableUnits().map((u) => u.code).toList();
    var qty = l.qty;
    var unit = l.unit;
    Rational? price = l.price;
    final result = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(item.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SizedBox(width: 70, child: Text('Quantity')),
                  DecimalField(value: qty, allowZero: false, width: 110, onChanged: (v) => qty = v),
                  const SizedBox(width: 8),
                  if (units.length > 1)
                    DropdownButton<String>(
                      value: unit,
                      items: [for (final u in units) DropdownMenuItem(value: u, child: Text(u))],
                      onChanged: (u) => set(() {
                        if (u == null) return;
                        unit = u;
                        price = store.salesSvc.defaultPrice(item, u, includeTax: draft.pricesIncludeTax) ?? price;
                      }),
                    )
                  else
                    Text(unit),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const SizedBox(width: 70, child: Text('Price')),
                  DecimalField.optional(
                    key: ValueKey('edit-price-$unit'),
                    value: price,
                    prefix: '₹',
                    suffix: '/$unit',
                    width: 150,
                    onOptionalChanged: (v) => price = v,
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () => Navigator.pop(c, 'remove'),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove'),
            ),
            FilledButton(onPressed: () => Navigator.pop(c, 'ok'), child: const Text('Done')),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (result == 'remove') {
        draft.lines.remove(l);
      } else {
        l
          ..qty = qty
          ..unit = unit
          ..price = price;
      }
      gen++;
    });
  }
}

/// Bottom sheet: search customers, walk-in, or add a new one.
class _CustomerPicker extends StatefulWidget {
  static const walkIn = -1;
  static const newCustomer = -2;
  final RiekiStore store;
  final int? selected;
  const _CustomerPicker({required this.store, required this.selected});
  @override
  State<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends State<_CustomerPicker> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final svc = widget.store.salesSvc;
    final list = widget.store.customers
        .where((c) => !c.archived && (q.isEmpty || c.name.toLowerCase().contains(q.toLowerCase()) || (c.phone).contains(q)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: false,
                onChanged: (v) => setState(() => q = v),
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search customer or phone'),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person_add_alt),
              title: const Text('New customer'),
              onTap: () => Navigator.pop(context, _CustomerPicker.newCustomer),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Walk-in customer'),
              selected: widget.selected == null,
              onTap: () => Navigator.pop(context, _CustomerPicker.walkIn),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: [
                  for (final c in list)
                    ListTile(
                      leading: const Icon(Icons.person),
                      title: Text(c.name),
                      subtitle: svc.outstanding(c.id) > zero
                          ? Text('Owes ${inr(svc.outstanding(c.id))}', style: const TextStyle(color: RiekiColors.loss))
                          : (c.phone.isEmpty ? null : Text(c.phone)),
                      selected: widget.selected == c.id,
                      onTap: () => Navigator.pop(context, c.id),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
