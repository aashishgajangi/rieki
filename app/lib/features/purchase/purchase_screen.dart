import 'price_check_dialog.dart';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import '../../pro/pro_screen.dart';
import '../../pro/pro_service.dart';
import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/stock_service.dart';
import '../../data/store.dart';
import '../../import/bill_source.dart';
import '../../import/bill_to_draft.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/edit_history.dart';
import '../../widgets/help_texts.dart';
import '../../widgets/decimal_field.dart';
import 'new_items_dialog.dart';
import 'purchase_return_editor.dart';
import 'qr_scan.dart';

class PurchaseScreen extends StatelessWidget {
  const PurchaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    void openNew() =>
        Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const PurchaseEditor()));
    final suppliers = {for (final s in store.suppliers) s.id: s.name};
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          help: Help.purchase,
          title: 'Purchases',
          subtitle: 'Every bill adds stock at its true landed cost',
          action: FilledButton.icon(onPressed: openNew, icon: const Icon(Icons.add), label: const Text('New purchase')),
        ),
        const SizedBox(height: 18),
        if (store.purchaseBills.isEmpty)
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No purchases yet',
            message: 'Enter a supplier bill — freight and GST are spread into each item\'s cost automatically.',
            action: FilledButton(onPressed: openNew, child: const Text('Enter first bill')),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, b) in store.purchaseBills.indexed) ...[
                  if (i > 0) Divider(height: 1, color: t.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    onTap: () => showEditor(context, BillDetail(billId: b.id)),
                    leading: CircleAvatar(
                      backgroundColor: t.colorScheme.secondaryContainer,
                      child: Icon(Icons.receipt_long, color: t.colorScheme.onSecondaryContainer, size: 20),
                    ),
                    title: Text(
                      suppliers[b.supplierId] ?? 'Cash purchase',
                      style: b.reversed ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Pill(fmtDate(b.billDate)),
                          if (b.billNo.isNotEmpty) Pill('Bill ${b.billNo}', color: t.colorScheme.tertiary),
                          Pill(
                            '${store.purchaseLines.where((l) => l.billId == b.id).length} items',
                            color: t.colorScheme.outline,
                          ),
                          if (b.reversed) Pill('Reversed', color: t.colorScheme.error),
                          if (store.purchaseReturns.hasReturns(b.id))
                            Pill(
                              'Returned ${inr(sumOf(store.debitNotes.where((n) => n.billId == b.id).map((n) => n.total)))}',
                              color: Colors.deepOrange,
                            ),
                        ],
                      ),
                    ),
                    trailing: Text(inr(b.payable), style: t.textTheme.titleSmall?.merge(tabular)),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// New purchase bill with live landed-cost preview.
class PurchaseEditor extends StatefulWidget {
  /// Edit a saved bill (with its draft from StockService.draftFrom).
  final int? editBillId;
  final PurchaseDraft? initial;
  const PurchaseEditor({super.key, this.editBillId, this.initial});

  /// Opens the editor for a saved bill, or explains why it cannot be edited.
  static Future<void> openEdit(BuildContext context, RiekiStore store, int billId) async {
    final why = store.stock.editBlocker(billId);
    if (why != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(why)));
      return;
    }
    final d = await store.stock.draftFrom(billId);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PurchaseEditor(editBillId: billId, initial: d),
      ),
    );
  }

  @override
  State<PurchaseEditor> createState() => _PurchaseEditorState();
}

class _PurchaseEditorState extends State<PurchaseEditor> {
  /// GST bill ↔ no GST bill. The first time "No GST bill" is chosen, a short
  /// guide explains what it means (can be skipped for good).
  Future<void> _setGstBill(RiekiStore store, bool gstBill) async {
    if (!gstBill) {
      final seen = await (store.db.select(store.db.counters)..where((c) => c.key.equals('tip:nogstbill'))).getSingleOrNull();
      if (seen == null && mounted) {
        final go = await showNoGstBillGuide(context, store);
        if (go != true || !mounted) return;
      }
    }
    setState(() {
      if (gstBill) {
        draft.gstBill = true;
        for (final l in draft.lines) {
          final it = l.itemId == null ? null : store.item(l.itemId!);
          if (it != null) l.gstRate = it.gstRate;
          l.itcEligible = true;
        }
      } else {
        noGstBill(draft);
      }
    });
  }

  late final PurchaseDraft draft = widget.initial ?? PurchaseDraft();
  late final billNo = TextEditingController(text: draft.billNo);

  /// "Paid in full" in this mode, following the total as lines change.
  PayMode? _fullMode;
  bool get editing => widget.editBillId != null;

  @override
  void initState() {
    super.initState();
    final p = draft.paid;
    if (editing && p != null && p.length == 1) {
      final b = widget.initial;
      // Paid in full before the edit → stay paid in full in the same mode.
      final old = AppScope.read(context).purchaseBills.where((x) => x.id == widget.editBillId).firstOrNull;
      if (b != null && old != null && p.values.single == old.payable) _fullMode = p.keys.single;
    }
  }

  String? error;
  bool posting = false;
  bool reading = false;
  int _keySeed = 0;
  final _lineKeys = <PurchaseLineDraft, int>{};

  int _key(PurchaseLineDraft l) => _lineKeys.putIfAbsent(l, () => _keySeed++);

  /// Something typed that Back would lose.
  bool get _dirty =>
      editing ||
      billNo.text.trim().isNotEmpty ||
      draft.readBill != null ||
      draft.eInvoice != null ||
      draft.lines.any((l) => l.itemId != null || l.billText.isNotEmpty) ||
      draft.charges.isNotEmpty;

  Future<bool> _confirmDiscard() async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(editing ? 'Leave without saving?' : 'Discard this bill?'),
          content: Text(editing ? 'Your changes to this bill are not saved.' : 'What you entered on this purchase bill is not saved.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep editing')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(editing ? 'Leave' : 'Discard')),
          ],
        ),
      ) ==
      true;

  @override
  void dispose() {
    billNo.dispose();
    super.dispose();
  }

  Future<void> _post(RiekiStore store) async {
    draft.billNo = billNo.text;
    final lines = draft.lines.where((l) => l.itemId != null).toList();
    if (lines.isEmpty) return setState(() => error = 'Add at least one item');
    for (final l in lines) {
      final name = store.item(l.itemId!)!.name;
      if (l.rate == null) return setState(() => error = 'Enter the rate for $name');
    }
    // Before blank lines are dropped: bill lines with no item are named.
    final warnings = _warnings(store);
    draft.lines.removeWhere((l) => l.itemId == null);
    if (editing) return _saveEdit(store, warnings);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(warnings.isEmpty ? 'Post this bill?' : 'Please check before posting'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final w in warnings) Padding(padding: const EdgeInsets.only(bottom: 8), child: Banner2(w)),
              const Text(
                'Stock is added at the landed cost shown. You can edit the bill later, as long as none of its stock has been used.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Check again')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Post bill')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => posting = true);
    // What priced items cost before this bill (docs R8a: suggest prices after).
    final costsBefore = costsOfPricedItems(store);
    final billsBefore = store.purchaseBills.length;
    try {
      await store.stock.postPurchase(draft);
      await learnAliases(store, draft);
      // The store reloads from the database a moment later.
      for (var i = 0; i < 40 && store.purchaseBills.length == billsBefore; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      final suggestions = priceSuggestions(store, costsBefore);
      if (suggestions.isNotEmpty && mounted) await showPriceCheck(context, store, suggestions);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() {
        posting = false;
        error = purchaseErrorText(store, draft, e);
      });
    }
  }

  /// Problems worth a second look before posting.
  Future<void> _saveEdit(RiekiStore store, List<String> warnings) async {
    final old = store.purchaseBills.firstWhere((b) => b.id == widget.editBillId);
    final r = store.stock.preview(draft);
    if (r != null && _fullMode != null) draft.paid = {_fullMode!: r.payable};
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Save changes to this bill?'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final w in warnings) Padding(padding: const EdgeInsets.only(bottom: 8), child: Banner2(w)),
              if (r != null) Text('Total ${inr(old.payable)} → ${inr(r.payable)}'),
              const SizedBox(height: 6),
              const Text(
                'Its stock is replaced at the new landed cost and payments on this bill are updated. '
                'The old version is kept in the bill\'s edit history.',
              ),
              TextField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'What changed? (optional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Check again')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save changes')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => posting = true);
    try {
      await store.stock.editPurchase(old.id, draft, reason: reason.text.trim());
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('Bill updated')));
    } catch (e) {
      setState(() {
        posting = false;
        error = purchaseErrorText(store, draft, e);
      });
    }
  }

  List<String> _warnings(RiekiStore store) {
    draft.billNo = billNo.text;
    final out = <String>[];
    // Bill lines without an item are left out of the posted bill.
    // Found by name only: say where the stock goes, once, before posting.
    final byName = [
      for (final l in draft.lines)
        if (l.itemId != null && l.matchedBy == MatchedBy.name) '"${l.billText}" → ${store.item(l.itemId!)?.name}',
    ];
    if (byName.isNotEmpty) {
      out.add('Matched by name — check the stock goes to the right item: ${byName.join('; ')}.');
    }
    final skipped = [for (final l in draft.lines) if (l.itemId == null && l.billText.isNotEmpty) l.billText];
    if (skipped.isNotEmpty) {
      out.add(
        '${skipped.length} line${skipped.length == 1 ? '' : 's'} from the bill ha${skipped.length == 1 ? 's' : 've'} '
        'no item and will be left out: ${skipped.join(', ')}. Choose an item or "Add as new item" to include '
        '${skipped.length == 1 ? 'it' : 'them'}.',
      );
    }
    // Expiry is a reminder, not a stop: many bills don't print it.
    final noExpiry = [
      for (final l in draft.lines)
        if (l.itemId != null && l.expiry == null && (store.item(l.itemId!)?.expiryTracked ?? false)) store.item(l.itemId!)!.name,
    ];
    if (noExpiry.isNotEmpty) {
      out.add(
        'No expiry date for ${noExpiry.join(', ')} — no expiry alerts for this stock. '
        'Add it on the line if the pack shows one, or set a shelf life on the item so it fills in by itself.',
      );
    }
    final dateWarning = purchaseDateWarning(draft.date, DateTime.now());
    if (dateWarning != null) out.add(dateWarning);
    // A rate far from last time: often a g / kg or box / piece slip.
    LandedCostResult? landed;
    try {
      landed = store.stock.preview(draft);
    } catch (_) {}
    for (final l in landed?.lines ?? const <LandedLine>[]) {
      final item = store.item(int.parse(l.line.itemId));
      if (item == null || l.stockQty <= zero) continue;
      final w = purchaseRateWarning(
        unitCost: l.landedUnitCost,
        lastUnitCost: store.inventory.lastUnitCost(l.line.itemId),
        unit: item.stockUnit,
      );
      if (w != null) out.add('${item.name}: $w.');
    }
    final dup = store.stock.findDuplicate(draft);
    if (dup != null && dup.id != widget.editBillId) {
      out.add('This looks already entered: bill ${dup.billNo} on ${fmtDate(dup.billDate)} (${inr(dup.payable)}).');
    }
    final e = draft.eInvoice;
    if (e != null) {
      LandedCostResult? r;
      try {
        r = store.stock.preview(draft);
      } catch (_) {}
      if (r != null && e.totalValue != null) {
        final m = compareTotals(r.payable, e.totalValue!);
        if (m == TotalMatch.mismatch) {
          out.add(
            'Bill total ${inr(r.payable)} does not match the e-invoice total ${inr(e.totalValue!)} '
            '(difference ${inr((r.payable - e.totalValue!).abs())}). Check rates, quantities, GST and charges.',
          );
        }
      }
      final n = draft.lines.where((l) => l.itemId != null).length;
      if (e.itemCount != null && e.itemCount != n) {
        out.add('The e-invoice has ${e.itemCount} item line(s); you entered $n.');
      }
      out.addAll(_qrNotes(store, e));
    }
    return out;
  }

  List<String> _qrNotes(RiekiStore store, EInvoiceQr e) {
    final mine = store.business?.gstin;
    return [
      ...e.problems,
      if (e.isCreditNote) 'This QR is a CREDIT NOTE, not a purchase bill.',
      if (mine != null && e.buyerGstin.isNotEmpty && e.buyerGstin != 'URP' && e.buyerGstin != mine)
        'This bill is addressed to GSTIN ${e.buyerGstin}, not yours ($mine).',
    ];
  }

  Future<void> _scan(RiekiStore store) async {
    final raw = await scanQr(context);
    if (raw == null || !mounted) return;
    EInvoiceQr e;
    try {
      e = parseEInvoiceQr(raw);
    } on EInvoiceQrError catch (err) {
      setState(() => error = err.message);
      return;
    }
    // Supplier by GSTIN — offer to create if new (the QR has no name).
    var supplier = store.suppliers.where((s) => s.gstin == e.sellerGstin).firstOrNull;
    if (supplier == null && e.sellerGstin.isNotEmpty && validateGstin(e.sellerGstin) == null) {
      final name = await _askSupplierName(e.sellerGstin);
      if (name != null) {
        final id = await store.db.saveSupplier(
          SuppliersCompanion.insert(
            name: name,
            gstin: Value(e.sellerGstin),
            stateCode: Value(e.sellerGstin.substring(0, 2)),
          ),
        );
        supplier = SupplierRow(
          id: id,
          name: name,
          phone: '',
          gstin: e.sellerGstin,
          stateCode: e.sellerGstin.substring(0, 2),
          address: '',
          leadDays: 2,
          notes: '',
          archived: false,
          openingDue: zero,
        );
      }
    }
    setState(() {
      draft.eInvoice = e;
      if (supplier != null) draft.supplierId = supplier.id;
      billNo.text = e.docNo;
      if (e.docDate != null) draft.date = e.docDate!;
      error = null;
    });
  }

  /// Read a PDF or photo of the bill and fill the form (docs R21).
  Future<void> _readFile(RiekiStore store) async {
    final left = await ProService(store).billReadsLeft();
    if (left == 0 && mounted) {
      await showPro(
        context,
        reason: 'You have used this month\'s $freeBillReadsPerMonth free bill reads. Type the bill in, or get Rieki Pro for unlimited reading.',
      );
      if (!mounted || !AppScope.read(context).pro.isPro) return;
    }
    if (!mounted) return;
    XFile? f;
    if (Platform.isAndroid || Platform.isIOS) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take a photo of the bill'),
                subtitle: const Text('Flat, in good light, the whole bill in the frame'),
                onTap: () => Navigator.pop(c, 'camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_outlined),
                title: const Text('Choose a photo'),
                onTap: () => Navigator.pop(c, 'gallery'),
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('Choose a PDF'),
                onTap: () => Navigator.pop(c, 'pdf'),
              ),
            ],
          ),
        ),
      );
      if (choice == null || !mounted) return;
      if (choice != 'pdf') {
        f = await ImagePicker().pickImage(
          source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
          maxWidth: 3200,
          maxHeight: 3200,
          imageQuality: 95,
        );
        if (f == null || !mounted) return;
        return _readBytes(store, await f.readAsBytes(), f.name);
      }
    }
    f = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Bill (PDF or photo)',
          extensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
          mimeTypes: ['application/pdf', 'image/*'],
          uniformTypeIdentifiers: ['com.adobe.pdf', 'public.image'],
        ),
      ],
    );
    if (f == null || !mounted) return;
    await _readBytes(store, await f.readAsBytes(), f.name);
  }

  Future<void> _readBytes(RiekiStore store, Uint8List bytes, String name) async {
    setState(() => reading = true);
    ReadBill b;
    try {
      b = await readBillFile(bytes, name, ownGstin: store.business?.gstin);
      if (!store.pro.isPro) await ProService(store).countBillRead();
    } on BillReadError catch (e) {
      if (mounted) {
        setState(() {
          reading = false;
          error = e.message;
        });
      }
      return;
    } catch (e) {
      if (mounted) {
        setState(() {
          reading = false;
          error = 'Could not read this file: $e';
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() => reading = false);
    await _applyRead(store, b);
  }

  Future<void> _applyRead(RiekiStore store, ReadBill b) async {
    final g = b.sellerGstin;
    // New supplier (not found by GSTIN or name): offer it with the name and
    // phone printed on the bill.
    if (supplierForBill(store, b) == null && (g != null || (b.sellerName ?? '').isNotEmpty)) {
      final name = await _askSupplierName(g, suggested: b.sellerName, fromQr: false, phone: b.sellerPhone);
      if (name != null) {
        final id = await store.db.saveSupplier(
          SuppliersCompanion.insert(
            name: name,
            gstin: Value(g),
            stateCode: Value(g?.substring(0, 2) ?? store.business?.stateCode),
            phone: Value(b.sellerPhone ?? ''),
          ),
        );
        // Wait for the store to see the new supplier.
        for (var i = 0; i < 50 && !store.suppliers.any((s) => s.id == id); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      }
    }
    if (!mounted) return;
    setState(() {
      billToDraft(store, b, into: draft);
      billNo.text = draft.billNo;
      error = null;
    });
  }

  /// Create items for bill lines that have none (docs R21).
  Future<void> _newItems(RiekiStore store, List<PurchaseLineDraft> lines) async {
    final choices = await showNewItemsDialog(
      context,
      store,
      lines,
      billChargesGst: draft.readBill?.chargesGst ?? true,
    );
    if (choices == null || !mounted) return;
    try {
      await createItemsFromBill(store, draft, choices);
    } catch (e) {
      if (mounted) setState(() => error = 'Items not created: $e');
      return;
    }
    if (mounted) setState(() => error = null);
  }

  Future<String?> _askSupplierName(String? gstin, {String? suggested, bool fromQr = true, String? phone}) {
    final c = TextEditingController(text: suggested ?? '');
    final state = gstin == null ? null : gstStateByCode(gstin.substring(0, 2));
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New supplier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                gstin == null ? 'No GSTIN on the bill' : 'GSTIN $gstin${state == null ? '' : ' · ${state.name}'}',
                if (phone != null) 'Phone $phone',
              ].join(' · '),
            ),
            const SizedBox(height: 4),
            Text(
              fromQr
                  ? 'The QR does not contain the supplier name — type it once, Rieki remembers it.'
                  : 'New supplier on this bill. Check the name — Rieki remembers it.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: c,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Supplier name'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Skip')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim().isEmpty ? null : c.text.trim()),
            child: const Text('Save supplier'),
          ),
        ],
      ),
    );
  }

  /// How much of this bill is paid now; the rest stays owed to the supplier.
  Widget _paidNow(RiekiStore store, LandedCostResult r) {
    final t = Theme.of(context);
    if (_fullMode != null) draft.paid = {_fullMode!: r.payable};
    final paid = draft.paid == null ? r.payable : sumOf(draft.paid!.values);
    final credit = r.payable - paid;
    void setFull(PayMode m) => setState(() {
      _fullMode = m;
      draft.paid = {m: r.payable};
      _payGen++;
    });
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Paid now', style: t.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in [PayMode.cash, PayMode.upi, PayMode.bank])
                  ChoiceChip(
                    label: Text('${_payName(m)} — full'),
                    selected:
                        (draft.paid == null && m == PayMode.cash) ||
                        (draft.paid != null && draft.paid!.length == 1 && draft.paid![m] == r.payable),
                    onSelected: (_) => setFull(m),
                  ),
                ChoiceChip(
                  label: const Text('Pay later (credit)'),
                  selected: draft.paid != null && paid == zero,
                  onSelected: (_) => setState(() {
                    _fullMode = null;
                    draft.paid = {};
                    _payGen++;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Expanded(child: Text('Or part payment')),
                DecimalField(
                  key: ValueKey('part$_payGen'),
                  value: paid,
                  prefix: '₹',
                  width: 150,
                  onChanged: (v) => setState(() {
                    _fullMode = null;
                    draft.paid = {PayMode.cash: v > r.payable ? r.payable : v};
                  }),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (credit > zero)
              Pill(
                draft.supplierId == null
                    ? 'Unpaid ${inr(credit)} — choose the supplier to keep it on credit'
                    : 'You will owe the supplier ${inr(credit)}',
                color: RiekiColors.loss,
              ),
          ],
        ),
      ),
    );
  }

  int _payGen = 0;
  static String _payName(PayMode m) => switch (m) {
    PayMode.cash => 'Cash',
    PayMode.upi => 'UPI',
    PayMode.card => 'Card',
    PayMode.bank => 'Bank',
  };

  bool get _linesEmpty => draft.lines.every((l) => l.itemId == null);

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final scheme = store.business?.gstScheme ?? GstScheme.regular;
    final inter = store.stock.isInterStateSupplier(draft.supplierId);
    LandedCostResult? preview;
    String? previewError;
    try {
      preview = store.stock.preview(draft);
    } catch (e) {
      previewError = e is UnitConversionError ? 'Unit problem: ${e.message}' : purchaseErrorText(store, draft, e);
    }
    final previewByLine = <PurchaseLineDraft, LandedLine>{};
    if (preview != null) {
      final complete = draft.lines
          .where((l) => l.itemId != null && l.rate != null && l.qty > zero && l.unit.isNotEmpty)
          .toList();
      for (var i = 0; i < complete.length; i++) {
        previewByLine[complete[i]] = preview.lines[i];
      }
    }
    final buyable = store.activeItems.where((i) => i.kind != ItemKind.manufactured).toList();
    // The big Read / Scan buttons show on an empty bill; after that (or on
    // a wide screen) they live in the app bar — once, never twice.
    final bigButtons = draft.eInvoice == null && draft.readBill == null && _linesEmpty;
    final wide = MediaQuery.sizeOf(context).width >= 600;

    return PopScope(
      canPop: posting || !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !await _confirmDiscard()) return;
        if (context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit purchase bill' : 'New purchase'),
        actions: [
          if (!bigButtons && wide) ...[
            IconButton(
              tooltip: 'Read bill PDF or photo',
              onPressed: posting || reading ? null : () => _readFile(store),
              icon: const Icon(Icons.document_scanner_outlined),
            ),
            IconButton(
              tooltip: 'Scan e-invoice QR',
              onPressed: posting ? null : () => _scan(store),
              icon: const Icon(Icons.qr_code_scanner),
            ),
          ] else if (!bigButtons)
            PopupMenuButton<String>(
              tooltip: 'More',
              enabled: !posting && !reading,
              onSelected: (v) => v == 'read' ? _readFile(store) : _scan(store),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'read', child: Text('Read bill PDF or photo')),
                PopupMenuItem(value: 'scan', child: Text('Scan e-invoice QR')),
              ],
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: posting ? null : () => _post(store),
              icon: const Icon(Icons.check),
              label: Text(editing ? 'Save changes' : 'Post bill'),
            ),
          ),
        ],
      ),
      body: ListView(
        // Clear of the phone's back/home bar.
        padding: EdgeInsets.fromLTRB(16, 8, 16, 40 + MediaQuery.paddingOf(context).bottom),
        children: [
          if (error != null) ...[Banner2(error!), const SizedBox(height: 12)],
          if (draft.eInvoice != null) ...[
            _EInvoiceCard(e: draft.eInvoice!, notes: _qrNotes(store, draft.eInvoice!)),
            const SizedBox(height: 12),
          ],
          if (reading) const Padding(padding: EdgeInsets.only(bottom: 12), child: LinearProgressIndicator()),
          if (draft.readBill != null) ...[
            _ReadBillCard(
              b: draft.readBill!,
              notes: unitNotes(store, draft),
              unmatched: unmatchedLines(draft).length,
              onAddNew: () => _newItems(store, unmatchedLines(draft)),
            ),
            const SizedBox(height: 12),
          ],
          if (bigButtons)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: reading ? null : () => _readFile(store),
                    icon: const Icon(Icons.document_scanner_outlined),
                    label: const Text('Read the bill from a PDF or photo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _scan(store),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan e-invoice QR'),
                  ),
                ],
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    child: DropdownButtonFormField<int?>(
                      initialValue: draft.supplierId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Supplier'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Cash / no supplier')),
                        for (final s in store.suppliers) DropdownMenuItem(value: s.id, child: Text(s.name)),
                      ],
                      onChanged: (v) => setState(() => draft.supplierId = v),
                    ),
                  ),
                  SizedBox(
                    width: 240,
                    child: TextField(
                      controller: billNo,
                      decoration: const InputDecoration(labelText: 'Bill no.'),
                    ),
                  ),
                  DateButton(
                    value: draft.date,
                    label: 'Bill date',
                    onChanged: (d) => setState(() => draft.date = d ?? draft.date),
                  ),
                  Pill(
                    inter ? 'Inter-state · IGST' : 'Same state · CGST+SGST',
                    color: inter ? Colors.indigo : Colors.teal,
                  ),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('GST bill'), icon: Icon(Icons.receipt_long_outlined)),
                      ButtonSegment(value: false, label: Text('No GST bill'), icon: Icon(Icons.money_off_outlined)),
                    ],
                    selected: {draft.gstBill},
                    onSelectionChanged: (v) => _setGstBill(store, v.first),
                  ),
                  if (draft.gstBill)
                    Pill(switch (scheme) {
                      GstScheme.regular => 'Regular GST: purchase GST comes back as credit, not in cost',
                      GstScheme.composition => 'Composition: purchase GST is added to cost',
                      GstScheme.unregistered => 'Unregistered: purchase GST is added to cost',
                    }, color: t.colorScheme.outline)
                  else
                    Pill('No GST bill: what you pay is the cost — no GST credit', color: t.colorScheme.outline),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (draft.supplierId != null &&
              _linesEmpty &&
              store.purchaseBills.any((b) => b.supplierId == draft.supplierId && !b.reversed))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FilledButton.tonalIcon(
                onPressed: () => setState(() {
                  draft.lines
                    ..clear()
                    ..addAll(store.stock.repeatLastBill(draft.supplierId!, draft.date));
                  if (draft.lines.isEmpty) draft.lines.add(PurchaseLineDraft());
                }),
                icon: const Icon(Icons.replay),
                label: const Text('Repeat last bill from this supplier'),
              ),
            ),
          for (final l in draft.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _LineCard(
                gstBill: draft.gstBill,
                key: ValueKey(_key(l)),
                line: l,
                store: store,
                items: buyable,
                billDate: draft.date,
                landed: previewByLine[l],
                onChanged: () => setState(() => error = null),
                onRemove: draft.lines.length > 1 ? () => setState(() => draft.lines.remove(l)) : null,
                onNewItem: () => _newItems(store, [l]),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => draft.lines.add(PurchaseLineDraft())),
              icon: const Icon(Icons.add),
              label: const Text('Add item'),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Freight, loading & other charges', style: t.textTheme.titleSmall),
                  Text('Shared across items by value — part of their cost.', style: t.textTheme.bodySmall),
                  const SizedBox(height: 10),
                  for (final (i, c) in draft.charges.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(child: Text(c.$1)),
                          DecimalField(
                            value: c.$2,
                            prefix: '₹',
                            width: 130,
                            onChanged: (v) => setState(() => draft.charges[i] = (c.$1, v)),
                          ),
                          IconButton(
                            onPressed: () => setState(() => draft.charges.removeAt(i)),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                        ],
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final n in ['Freight', 'Loading / unloading', 'Other'])
                        ActionChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: Text(n),
                          onPressed: () => setState(() => draft.charges.add((n, zero))),
                        ),
                    ],
                  ),
                  const Divider(height: 28),
                  Row(
                    children: [
                      const Expanded(child: Text('Bill discount (before GST)')),
                      DecimalField(
                        value: draft.billDiscount,
                        prefix: '₹',
                        width: 130,
                        onChanged: (v) => setState(() => draft.billDiscount = v),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (previewError != null) Banner2(previewError),
          if (preview != null)
            _Totals(
              result: preview,
              interState: inter,
              eInvoiceTotal: draft.eInvoice?.totalValue ?? draft.readBill?.total,
              source: draft.eInvoice?.totalValue != null ? 'e-invoice' : 'bill',
            ),
          if (preview != null) ...[const SizedBox(height: 12), _paidNow(store, preview)],
        ],
      ),
    ),
    );
  }
}

class _LineCard extends StatelessWidget {
  final PurchaseLineDraft line;

  /// False: no GST bill — GST fields are hidden.
  final bool gstBill;
  final RiekiStore store;
  final List<ItemRow> items;
  final DateTime billDate;
  final LandedLine? landed;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  const _LineCard({
    super.key,
    this.gstBill = true,
    required this.line,
    required this.store,
    required this.items,
    required this.billDate,
    required this.landed,
    required this.onChanged,
    required this.onRemove,
    this.onNewItem,
  });
  final VoidCallback? onNewItem;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final l = line;
    final item = l.itemId == null ? null : store.item(l.itemId!);
    final units = item == null ? <String>[] : store.converter(item.id).usableUnits().map((u) => u.code).toList();

    // Price alert vs last purchase (landed cost per stock unit).
    Widget? alert;
    if (landed != null && item != null) {
      final last = store.lastPurchaseLine(item.id);
      if (last != null) {
        final lastCost = last.landedValue / last.stockQty;
        final ch = changePct(lastCost, landed!.landedUnitCost);
        if (ch != null && ch != zero) {
          final up = ch > zero;
          alert = Pill(
            '${up ? '+' : '−'}${fixed(ch.abs(), 1)}% vs last (${inr(lastCost)}/${item.stockUnit})',
            color: up ? RiekiColors.loss : RiekiColors.profit,
          );
        }
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Focus(
                    // Typing a name: lift the line to the top so the matches
                    // open below it, above the keyboard.
                    onFocusChange: (f) {
                      if (!f) return;
                      Future<void>.delayed(const Duration(milliseconds: 350), () {
                        if (context.mounted) {
                          Scrollable.ensureVisible(context, alignment: 0.05, duration: const Duration(milliseconds: 200));
                        }
                      });
                    },
                    child: DropdownMenu<int>(
                    key: ValueKey('item-${l.itemId}'),
                    initialSelection: l.itemId,
                    expandedInsets: EdgeInsets.zero,
                    enableFilter: true,
                    requestFocusOnTap: true,
                    label: Text(l.billText.isNotEmpty ? 'Adds stock to' : 'Item'),
                    dropdownMenuEntries: [for (final i in items) DropdownMenuEntry(value: i.id, label: i.name)],
                    onSelected: (id) {
                      if (id == null) return;
                      // The picker is rebuilt for the new item; without this the
                      // cursor lands in another line's field.
                      FocusManager.instance.primaryFocus?.unfocus();
                      final it = store.item(id)!;
                      if (l.billText.isNotEmpty) {
                        applyItemToBillLine(store, l, it, billDate, gstBill: gstBill);
                        l.matchedBy = null; // chosen by the owner
                        onChanged();
                        return;
                      }
                      l.itemId = id;
                      l.unit = it.stockUnit;
                      l.gstRate = gstBill ? it.gstRate : zero;
                      // Start from what was paid last time (or the item's cost);
                      // the owner changes it if the bill says otherwise.
                      final last = store.lastPurchaseLine(id);
                      if (last != null) {
                        l.unit = last.unit;
                        l.rate = last.rate;
                        l.rateIncludesTax = last.rateIncludesTax;
                      } else {
                        l.rate = it.standardCost;
                      }
                      if (it.expiryTracked && it.shelfLifeDays != null && l.expiry == null) {
                        l.expiry = billDate.add(Duration(days: it.shelfLifeDays!));
                      }
                      onChanged();
                    },
                  ),
                ),
                ),
                if (onRemove != null)
                  IconButton(onPressed: onRemove, icon: const Icon(Icons.close), tooltip: 'Remove line'),
              ],
            ),
            if (l.billText.isNotEmpty) _MatchNote(line: l, item: item),
            if (l.billAmount != null) _BillFigures(l),
            if (l.billText.isNotEmpty && l.itemId == null && onNewItem != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onNewItem,
                  icon: const Icon(Icons.add_box_outlined, size: 18),
                  label: const Text('Add as new item'),
                ),
              ),
            if (item != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DecimalField(
                        value: l.qty,
                        allowZero: false,
                        width: 90,
                        onChanged: (v) {
                          l.qty = v;
                          onChanged();
                        },
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Unit',
                        onSelected: (u) {
                          l.unit = u;
                          onChanged();
                        },
                        itemBuilder: (_) => [for (final u in units) PopupMenuItem(value: u, child: Text(u))],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l.unit,
                                style: TextStyle(color: t.colorScheme.primary, fontWeight: FontWeight.w600),
                              ),
                              Icon(Icons.arrow_drop_down, size: 18, color: t.colorScheme.primary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Rate '),
                      DecimalField.optional(
                        value: l.rate,
                        prefix: '₹',
                        suffix: '/${l.unit}',
                        hint: 'rate',
                        width: 140,
                        onOptionalChanged: (v) {
                          l.rate = v;
                          onChanged();
                        },
                      ),
                    ],
                  ),
                  if (gstBill) FilterChip(
                    label: const Text('Rate incl. GST'),
                    selected: l.rateIncludesTax,
                    onSelected: (v) {
                      l.rateIncludesTax = v;
                      onChanged();
                    },
                  ),
                  if (gstBill) Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('GST '),
                      DecimalField(
                        value: l.gstRate,
                        suffix: '%',
                        width: 80,
                        onChanged: (v) {
                          l.gstRate = v;
                          onChanged();
                        },
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Discount '),
                      DecimalField(
                        value: l.discount,
                        prefix: '₹',
                        width: 110,
                        onChanged: (v) {
                          l.discount = v;
                          onChanged();
                        },
                      ),
                    ],
                  ),
                  SizedBox(
                    width: 150,
                    child: TextFormField(
                      initialValue: l.batchNo,
                      decoration: const InputDecoration(labelText: 'Batch no. (optional)'),
                      onChanged: (v) => l.batchNo = v,
                    ),
                  ),
                  if (item.expiryTracked)
                    DateButton(
                      value: l.expiry,
                      label: 'Expiry date',
                      onChanged: (d) {
                        l.expiry = d;
                        onChanged();
                      },
                    ),
                ],
              ),
              if (landed != null) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Landed cost ', style: t.textTheme.bodyMedium),
                    Text(
                      '${inrCost(landed!.landedUnitCost)}/${item.stockUnit}',
                      style: t.textTheme.titleSmall?.merge(tabular).copyWith(color: t.colorScheme.primary),
                    ),
                    Text(
                      '· ${qtyText(landed!.stockQty)} ${item.stockUnit} · taxable ${inr(landed!.taxable)}'
                      '${landed!.chargeShare > zero ? ' · charges ${inr(landed!.chargeShare)}' : ''}'
                      '${landed!.gstInCost ? ' · GST in cost ${inr(landed!.gst)}' : ''}',
                      style: t.textTheme.bodySmall,
                    ),
                    ?alert,
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  final LandedCostResult result;
  final bool interState;
  final Rational? eInvoiceTotal;
  final String source; // 'e-invoice' | 'bill'
  const _Totals({required this.result, required this.interState, this.eInvoiceTotal, this.source = 'e-invoice'});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    Widget kv(String k, String v, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(k, style: bold ? t.textTheme.titleMedium : null)),
          Text(v, style: (bold ? t.textTheme.titleLarge : t.textTheme.bodyLarge)?.merge(tabular)),
        ],
      ),
    );
    final (c, s) = splitIntraState(result.totalGst);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            kv('Taxable value', inr(result.totalTaxable)),
            if (interState)
              kv('IGST', inr(roundMoney(result.totalGst)))
            else ...[
              kv('CGST', inr(c)),
              kv('SGST', inr(s)),
            ],
            if (result.totalCharges > zero) kv('Charges', inr(result.totalCharges)),
            const Divider(height: 20),
            kv('Bill total', inr(result.payable), bold: true),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: eInvoiceTotal == null
                  ? Text('Match this with the supplier\'s bill before posting.', style: t.textTheme.bodySmall)
                  : switch (compareTotals(result.payable, eInvoiceTotal!)) {
                      TotalMatch.exact => Pill(
                        'Matches $source total ${inr(eInvoiceTotal!)}',
                        color: RiekiColors.profit,
                      ),
                      TotalMatch.roundOff => Pill(
                        'Matches $source ${inr(eInvoiceTotal!)} (round-off ${inr((eInvoiceTotal! - result.payable))})',
                        color: RiekiColors.profit,
                      ),
                      TotalMatch.mismatch => Pill(
                        '${source == 'bill' ? 'The bill' : 'e-invoice'} says ${inr(eInvoiceTotal!)} — differs by ${inr((result.payable - eInvoiceTotal!).abs())}',
                        color: RiekiColors.loss,
                      ),
                    },
            ),
          ],
        ),
      ),
    );
  }
}

/// Posted bill: lines, landed costs, reverse.
class BillDetail extends StatelessWidget {
  final int billId;
  const BillDetail({super.key, required this.billId});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final b = store.purchaseBills.where((x) => x.id == billId).firstOrNull;
    if (b == null) return const Scaffold(body: Center(child: Text('Bill not found')));
    final lines = store.purchaseLines.where((l) => l.billId == billId).toList();
    final supplier = store.suppliers.where((s) => s.id == b.supplierId).firstOrNull;
    final (c, s) = splitIntraState(b.gst);
    return Scaffold(
      appBar: AppBar(
        title: Text(supplier?.name ?? 'Cash purchase'),
        actions: [
          if (!b.reversed &&
              store.purchaseLines
                  .where((l) => l.billId == billId)
                  .any((l) => store.purchaseReturns.returnableQty(l) > zero))
            IconButton(
              tooltip: 'Return to supplier',
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => PurchaseReturnEditor(billId: billId))),
              icon: const Icon(Icons.assignment_return_outlined),
            ),
          if (!b.reversed && !store.purchaseReturns.hasReturns(billId))
            IconButton(
              tooltip: 'Edit bill',
              onPressed: () => PurchaseEditor.openEdit(context, store, billId),
              icon: const Icon(Icons.edit_outlined),
            ),
          if (!b.reversed && !store.purchaseReturns.hasReturns(billId))
            TextButton.icon(
              icon: const Icon(Icons.undo),
              label: const Text('Reverse'),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Reverse this bill?'),
                    content: const Text(
                      'Its stock is removed again. The bill stays in history marked “Reversed”. Only possible if none of its stock has been used yet.',
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reverse')),
                    ],
                  ),
                );
                if (ok != true || !context.mounted) return;
                try {
                  await store.stock.reversePurchase(billId);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e is ArgumentError ? '${e.message}' : '$e')));
                  }
                }
              },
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
              Pill(fmtDate(b.billDate)),
              if (b.billNo.isNotEmpty) Pill('Bill ${b.billNo}', color: t.colorScheme.tertiary),
              if (store.madeText(b.madeBy, b.madeOn) case final m?) Pill(m, color: t.colorScheme.outline),
              if (b.gstBill)
                Pill(b.interState ? 'IGST' : 'CGST+SGST', color: t.colorScheme.outline)
              else
                Pill('No GST bill', color: t.colorScheme.outline),
              if (b.reversed) Pill('Reversed', color: t.colorScheme.error),
            ],
          ),
          const SizedBox(height: 16),
          for (final l in lines) ...[
            Builder(
              builder: (_) {
                final it = store.item(l.itemId);
                final lot = store.lot(l.lotId);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(it?.name ?? '?'),
                  subtitle: Text(
                    '${qtyText(l.qty)} ${l.unit} × ${inr(l.rate)}${l.rateIncludesTax ? ' incl. GST' : ''} · GST ${qtyText(l.gstRate)}%'
                    '${lot != null && lot.batchNo.isNotEmpty ? ' · batch ${lot.batchNo}' : ''}'
                    '${lot?.expiry != null ? ' · exp ${fmtDate(lot!.expiry!)}' : ''}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(inr(l.landedValue), style: tabular),
                      Text(
                        '${inrCost(l.landedValue / l.stockQty)}/${it?.stockUnit ?? ''}',
                        style: t.textTheme.bodySmall,
                      ),
                    ],
                  ),
                );
              },
            ),
            const Divider(height: 1),
          ],
          const SizedBox(height: 12),
          _kv(context, 'Taxable value', inr(b.taxable)),
          if (b.interState)
            _kv(context, 'IGST', inr(roundMoney(b.gst)))
          else ...[
            _kv(context, 'CGST', inr(c)),
            _kv(context, 'SGST', inr(s)),
          ],
          if (b.charges > zero) _kv(context, 'Charges', inr(b.charges)),
          _kv(context, 'Bill total', inr(b.payable), bold: true),
          const Divider(height: 24),
          Text('Paid', style: t.textTheme.titleSmall),
          for (final p in store.supplierPayments.where((p) => p.billId == billId))
            _kv(
              context,
              '${fmtDate(p.date)} · ${_PurchaseEditorState._payName(p.mode)}'
              '${p.note.isNotEmpty ? ' · ${p.note}' : ''}${p.cancelled ? ' (cancelled)' : ''}',
              inr(p.amount),
            ),
          if (b.supplierId != null && !b.reversed && store.payables.paidOnBill(billId) < b.payable)
            _kv(context, 'Not yet paid on this bill', inr(b.payable - store.payables.paidOnBill(billId))),
          EditHistory(kind: 'purchase', docId: billId),
          if (store.purchaseReturns.hasReturns(billId)) ...[
            const Divider(height: 24),
            Text('Returned to supplier (debit notes)', style: t.textTheme.titleSmall),
            for (final n in store.debitNotes.where((n) => n.billId == billId))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${n.noteNo} · ${fmtDate(n.date)}${n.reason.isNotEmpty ? ' · ${n.reason}' : ''}'),
                subtitle: Text(
                  '${n.settlement == 'adjust' ? 'Adjust in next bill' : 'Refund'}'
                  '${n.loss > zero ? ' · loss ${inr(n.loss)}' : ''}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('−${inr(n.total)}', style: tabular),
                    IconButton(
                      tooltip: 'Share debit note',
                      onPressed: () => shareDebitNotePdf(store, n.id),
                      icon: const Icon(Icons.share_outlined, size: 18),
                    ),
                  ],
                ),
              ),
          ],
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
}

/// What the scanned e-invoice QR says.
/// What the bill says and how sure Rieki is that it goes into [item]'s
/// stock: remembered (confirmed on an earlier bill), found by name (check
/// it), picked by you, or not found.
class _MatchNote extends StatelessWidget {
  final PurchaseLineDraft line;
  final ItemRow? item;
  const _MatchNote({required this.line, required this.item});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final l = line;
    final (IconData icon, Color color, String note) = switch ((item, l.matchedBy)) {
      (null, _) => (Icons.help_outline, RiekiColors.loss, 'Not found in your items — pick the item above, or add it as new.'),
      (_, MatchedBy.remembered) => (Icons.verified_outlined, RiekiColors.profit, 'Same as on an earlier bill.'),
      (_, MatchedBy.name) => (
        Icons.warning_amber_rounded,
        Colors.deepOrange,
        'Matched by name — check this is ${item!.name}. Rieki remembers it once you save.',
      ),
      _ => (Icons.check, t.colorScheme.onSurfaceVariant, 'Picked by you — Rieki remembers it once you save.'),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bill says: ${l.billText}${l.billUnit.isEmpty ? '' : ' (${l.billUnit})'}',
            style: t.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Expanded(child: Text(note, style: t.textTheme.bodySmall?.copyWith(color: color))),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReadBillCard extends StatelessWidget {
  final ReadBill b;
  final List<String> notes;
  final int unmatched;
  final VoidCallback onAddNew;
  const _ReadBillCard({required this.b, required this.notes, required this.unmatched, required this.onAddNew});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.document_scanner_outlined, color: RiekiColors.profit),
                const SizedBox(width: 8),
                Expanded(child: Text('Read from the bill — check every line', style: t.textTheme.titleSmall)),
              ],
            ),
            const SizedBox(height: 8),
            for (final c in b.checks)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      switch (c.state) {
                        CheckState.ok => Icons.check_circle,
                        CheckState.warn => Icons.info_outline,
                        CheckState.fail => Icons.error_outline,
                      },
                      size: 18,
                      color: switch (c.state) {
                        CheckState.ok => RiekiColors.profit,
                        CheckState.warn => t.colorScheme.tertiary,
                        CheckState.fail => RiekiColors.loss,
                      },
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(c.label)),
                  ],
                ),
              ),
            for (final n in notes) Padding(padding: const EdgeInsets.only(top: 8), child: Banner2(n)),
            if (unmatched > 0)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('$unmatched line${unmatched == 1 ? ' is' : 's are'} not one of your items yet.'),
                    FilledButton.tonalIcon(
                      onPressed: onAddNew,
                      icon: const Icon(Icons.add_box_outlined),
                      label: Text(unmatched == 1 ? 'Add as new item' : 'Add $unmatched new items'),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Freight and other charges on the bill are not read yet — add them below. '
                'Rieki remembers which item each bill name is, for next time.',
                style: t.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EInvoiceCard extends StatelessWidget {
  final EInvoiceQr e;
  final List<String> notes;
  const _EInvoiceCard({required this.e, required this.notes});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.qr_code_2, color: RiekiColors.profit),
                const SizedBox(width: 8),
                Expanded(child: Text('From e-invoice QR', style: t.textTheme.titleSmall)),
                if (e.irn.isNotEmpty)
                  Text(
                    'IRN …${e.irn.substring(e.irn.length > 8 ? e.irn.length - 8 : 0)}',
                    style: t.textTheme.bodySmall,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Pill('Seller ${e.sellerGstin}'),
                Pill('Bill ${e.docNo}', color: t.colorScheme.tertiary),
                if (e.docDate != null) Pill(fmtDate(e.docDate!)),
                if (e.totalValue != null) Pill('Total ${inr(e.totalValue!)}', color: RiekiColors.profit),
                if (e.itemCount != null) Pill('${e.itemCount} item line(s)', color: t.colorScheme.outline),
                if (e.mainHsn.isNotEmpty) Pill('Main HSN ${e.mainHsn}', color: t.colorScheme.outline),
              ],
            ),
            for (final n in notes) Padding(padding: const EdgeInsets.only(top: 8), child: Banner2(n)),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'The QR has no item details — add the items below. Rieki checks your total against the QR.',
                style: t.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// A purchase problem in the owner's words, naming the line.
String purchaseErrorText(RiekiStore store, PurchaseDraft d, Object e) {
  final msg = e is ArgumentError ? '${e.message}' : '$e';
  if (msg.startsWith('discount exceeds value')) {
    for (final l in d.lines) {
      final v = l.enteredValue;
      if (v != null && v < zero) {
        final name = l.itemId == null ? (l.billText.isEmpty ? 'A line' : l.billText) : store.item(l.itemId!)?.name ?? 'A line';
        return '$name: the discount ${inr(l.discount)} is more than the line value ${inr(v + l.discount)}. '
            'Check the quantity, rate and discount against the bill.';
      }
    }
    return 'A line\'s discount is more than its value. Check the quantity, rate and discount against the bill.';
  }
  return msg;
}

/// The bill's own figures for a line read from a photo/PDF, and whether the
/// line as entered still matches them.
class _BillFigures extends StatelessWidget {
  final PurchaseLineDraft l;
  const _BillFigures(this.l);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final unit = l.billUnit.isEmpty ? '' : ' ${l.billUnit}';
    final figures = l.billQty != null && l.billRate != null
        ? '${qtyText(l.billQty!)}$unit × ${inr(l.billRate!)} = ${inr(l.billAmount!)}'
        : 'amount ${inr(l.billAmount!)}';
    final now = l.enteredValue;
    final differs = now != null && (now - l.billAmount!).abs() > one;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        'Bill says: $figures${differs ? ' — you entered ${inr(now)}, check it' : ''}',
        style: t.textTheme.bodySmall?.copyWith(color: differs ? RiekiColors.loss : t.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// Plain-language guide: buying without a GST bill. Returns true to go on.
Future<bool?> showNoGstBillGuide(BuildContext context, RiekiStore store) {
  final regular = store.business?.gstScheme == GstScheme.regular;
  var dontShow = false;
  return showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: const Text('Buying without a GST bill'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Rieki records it as it happened: no GST on the lines, and what you paid is the cost.'),
              const SizedBox(height: 12),
              if (regular) ...[
                const Text('You are a regular GST business:', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                const Text(
                  '• With a GST bill, the GST you pay comes back as credit when you file your return (by the 20th of next '
                  'month for monthly filers). Example: ghee ₹500 + ₹25 GST — the ₹25 is subtracted from the GST you pay on '
                  'your sales, so your real cost is still ₹500.\n'
                  '• Without a bill you get no credit and have no proof of the purchase for your accounts.\n'
                  '• Big order and short of cash? The credit is only held for a few weeks — Home shows how much GST '
                  'money is waiting to come back.',
                ),
              ] else
                const Text(
                  'You are not claiming GST credit (composition / not registered), so GST on a bill is a real cost for you. '
                  'Keeping bills still gives you proof of purchase for your accounts.',
                ),
              const SizedBox(height: 12),
              const Text(
                'When a supplier sells without a bill, their GST is their responsibility. Not sure what suits your '
                'business? Ask your CA.',
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: dontShow,
                onChanged: (v) => set(() => dontShow = v ?? false),
                title: const Text("Don't show this again"),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep GST bill')),
          FilledButton(
            onPressed: () async {
              if (dontShow) {
                await store.db.into(store.db.counters).insertOnConflictUpdate(
                  CountersCompanion.insert(key: 'tip:nogstbill', value: 1),
                );
              }
              if (c.mounted) Navigator.pop(c, true);
            },
            child: const Text('No GST bill'),
          ),
        ],
      ),
    ),
  );
}
