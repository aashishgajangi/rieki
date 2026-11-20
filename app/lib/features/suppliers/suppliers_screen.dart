import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/price_history.dart';
import '../stock/stock_screen.dart' show StockDetail;
import '../../widgets/decimal_field.dart';
import '../../widgets/help_texts.dart';
import '../billing/billing_screen.dart' show payLabel;

class SuppliersScreen extends StatelessWidget {
  const SuppliersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final home = store.business?.stateCode;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          help: Help.suppliers,
          title: 'Suppliers',
          subtitle: 'Who you buy from, their GST state and delivery time',
          action: FilledButton.icon(
            onPressed: () => showEditor(context, const SupplierEditor()),
            icon: const Icon(Icons.add),
            label: const Text('New supplier'),
          ),
        ),
        const SizedBox(height: 18),
        if (store.suppliers.isEmpty)
          EmptyState(
            icon: Icons.local_shipping_outlined,
            title: 'No suppliers yet',
            message: store.uses(Module.making) ? 'Add the people you buy raw material from.' : 'Add the people you buy goods from.',
            action: FilledButton(
              onPressed: () => showEditor(context, const SupplierEditor()),
              child: const Text('Add supplier'),
            ),
          )
        else
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final s in store.suppliers)
                SizedBox(
                  width: 340,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => showEditor(context, SupplierLedger(supplierId: s.id)),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name, style: t.textTheme.titleMedium),
                            const SizedBox(height: 6),
                            if (s.phone.isNotEmpty)
                              Row(
                                children: [
                                  Icon(Icons.phone_outlined, size: 16, color: t.colorScheme.onSurfaceVariant),
                                  const SizedBox(width: 6),
                                  Text(s.phone),
                                ],
                              ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (store.payables.outstanding(s.id) > zero)
                                  Pill('You owe ${inr(store.payables.outstanding(s.id))}', color: RiekiColors.loss),
                                Pill('Delivers in ${s.leadDays} day${s.leadDays == 1 ? '' : 's'}'),
                                if (s.gstin != null) Pill('GST ${s.gstin}', color: t.colorScheme.tertiary),
                                if (s.stateCode != null && home != null)
                                  isInterState(home, s.stateCode!)
                                      ? const Pill('Inter-state · IGST', color: Colors.indigo)
                                      : const Pill('Same state · CGST+SGST', color: Colors.teal),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class SupplierEditor extends StatefulWidget {
  final SupplierRow? supplier;
  const SupplierEditor({super.key, this.supplier});
  @override
  State<SupplierEditor> createState() => _SupplierEditorState();
}

class _SupplierEditorState extends State<SupplierEditor> {
  late final s = widget.supplier;
  late final name = TextEditingController(text: s?.name ?? '');
  late final phone = TextEditingController(text: s?.phone ?? '');
  late final gstin = TextEditingController(text: s?.gstin ?? '');
  late final address = TextEditingController(text: s?.address ?? '');
  late final notes = TextEditingController(text: s?.notes ?? '');
  late int leadDays = s?.leadDays ?? 2;
  late Rational openingDue = s?.openingDue ?? zero;
  late String? stateCode = s?.stateCode ?? AppScope.read(context).business?.stateCode;
  String? gstinError;
  String? error;

  @override
  void dispose() {
    for (final c in [name, phone, gstin, address, notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onGstin(String v) {
    final g = v.trim().toUpperCase();
    setState(() {
      gstinError = g.isEmpty ? null : validateGstin(g);
      if (gstinError == null && g.length == 15) stateCode = g.substring(0, 2);
    });
  }

  Future<void> _save() async {
    if (name.text.trim().isEmpty) return setState(() => error = 'Name is required');
    if (gstinError != null) return setState(() => error = 'Fix the GSTIN or leave it empty');
    final g = gstin.text.trim().toUpperCase();
    await AppScope.read(context).db.saveSupplier(
      SuppliersCompanion(
        id: s == null ? const Value.absent() : Value(s!.id),
        name: Value(name.text.trim()),
        phone: Value(phone.text.trim()),
        gstin: Value(g.isEmpty ? null : g),
        stateCode: Value(stateCode),
        address: Value(address.text.trim()),
        leadDays: Value(leadDays),
        openingDue: Value(openingDue),
        notes: Value(notes.text.trim()),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s == null ? 'New supplier' : 'Edit supplier'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(onPressed: _save, child: const Text('Save')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(error!, style: TextStyle(color: t.colorScheme.error)),
            ),
          TextField(
            controller: name,
            autofocus: s == null,
            decoration: const InputDecoration(labelText: 'Supplier name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: gstin,
            onChanged: _onGstin,
            maxLength: 15,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(labelText: 'GSTIN (optional)', errorText: gstinError),
          ),
          DropdownButtonFormField<String?>(
            initialValue: stateCode,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'State'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Not set')),
              for (final st in gstStates) DropdownMenuItem(value: st.code, child: Text(st.toString())),
            ],
            onChanged: (v) => setState(() => stateCode = v),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(child: Text('Usual delivery time')),
              IconButton.outlined(
                onPressed: leadDays > 0 ? () => setState(() => leadDays--) : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(width: 70, child: Text('$leadDays day${leadDays == 1 ? '' : 's'}', textAlign: TextAlign.center)),
              IconButton.outlined(onPressed: () => setState(() => leadDays++), icon: const Icon(Icons.add)),
            ],
          ),
          Text('Used for reorder suggestions', style: t.textTheme.bodySmall),
          const SizedBox(height: 16),
          TextField(
            controller: address,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Address'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Notes'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(child: Text('You already owed them (before Rieki)')),
              DecimalField(value: openingDue, prefix: '₹', width: 150, onChanged: (v) => openingDue = v),
            ],
          ),
        ],
      ),
    );
  }
}

/// What you owe one supplier: bills, payments, returns, running balance.
class SupplierLedger extends StatelessWidget {
  final int supplierId;
  const SupplierLedger({super.key, required this.supplierId});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final sup = store.suppliers.where((x) => x.id == supplierId).firstOrNull;
    if (sup == null) return const Scaffold(body: Center(child: Text('Supplier not found')));
    final owe = store.payables.outstanding(supplierId);
    // (date, label, +owed, −paid, paymentId for cancelling)
    final rows = <(DateTime, String, Rational, Rational, int?, bool)>[
      if (sup.openingDue != zero) (DateTime(2000), 'Opening balance (before Rieki)', sup.openingDue, zero, null, false),
      for (final b in store.purchaseBills.where((b) => b.supplierId == supplierId && !b.reversed))
        (b.billDate, 'Bill ${b.billNo.isEmpty ? '#${b.id}' : b.billNo}', b.payable, zero, null, false),
      for (final p in store.supplierPayments.where((p) => p.supplierId == supplierId))
        (
          p.date,
          'Paid · ${payLabel(p.mode)}${p.note.isNotEmpty ? ' · ${p.note}' : ''}',
          zero,
          p.cancelled ? zero : p.amount,
          p.cancelled ? null : p.id,
          p.cancelled,
        ),
      for (final n in store.debitNotes.where((n) => n.supplierId == supplierId && n.settlement == 'adjust'))
        (n.date, 'Return ${n.noteNo} (adjusted)', zero, n.total, null, false),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    var bal = zero;
    final tiles = <Widget>[];
    for (final r in rows) {
      bal += r.$3 - r.$4;
      final running = bal;
      tiles.add(
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(r.$2, style: r.$6 ? const TextStyle(decoration: TextDecoration.lineThrough) : null),
          subtitle: Text(r.$1.year == 2000 ? 'before Rieki' : fmtDate(r.$1)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    r.$6 ? 'cancelled' : (r.$3 > zero ? '+${inr(r.$3)}' : '−${inr(r.$4)}'),
                    style: tabular.copyWith(color: r.$3 > zero ? RiekiColors.loss : RiekiColors.profit),
                  ),
                  Text('owe ${inr(running)}', style: t.textTheme.bodySmall?.merge(tabular)),
                ],
              ),
              if (r.$5 != null)
                IconButton(
                  tooltip: 'Cancel this payment',
                  icon: const Icon(Icons.block, size: 18),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Cancel this payment?'),
                        content: const Text(
                          'Use this if the payment was entered by mistake or never made. It stays in history as cancelled.',
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel payment')),
                        ],
                      ),
                    );
                    if (ok == true) await store.payables.cancelPayment(r.$5!);
                  },
                ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(sup.name),
        actions: [
          IconButton(
            tooltip: 'Edit supplier',
            onPressed: () => showEditor(context, SupplierEditor(supplier: sup)),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            owe > zero
                ? 'You owe'
                : owe < zero
                ? 'They owe you (advance)'
                : 'Nothing owed',
            style: t.textTheme.labelLarge,
          ),
          Text(
            inr(owe.abs()),
            style: t.textTheme.headlineMedium
                ?.merge(tabular)
                .copyWith(color: owe > zero ? RiekiColors.loss : RiekiColors.profit, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => showDialog(
              context: context,
              builder: (_) => _PaySupplierDialog(store: store, supplierId: supplierId, suggested: maxR(owe, zero)),
            ),
            icon: const Icon(Icons.payments_outlined),
            label: const Text('Pay supplier'),
          ),
          const SizedBox(height: 18),
          SupplierItemsSection(
            supplierId: supplierId,
            onOpen: (item) => showEditor(context, StockDetail(itemId: item.id)),
          ),
          Text('Ledger', style: t.textTheme.titleSmall),
          if (tiles.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('No bills yet')),
          ...tiles.reversed,
        ],
      ),
    );
  }
}

class _PaySupplierDialog extends StatefulWidget {
  final RiekiStore store;
  final int supplierId;
  final Rational suggested;
  const _PaySupplierDialog({required this.store, required this.supplierId, required this.suggested});
  @override
  State<_PaySupplierDialog> createState() => _PaySupplierDialogState();
}

class _PaySupplierDialogState extends State<_PaySupplierDialog> {
  late Rational amount = widget.suggested;
  PayMode mode = PayMode.bank;
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pay supplier'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(child: Text('Amount')),
                DecimalField(value: amount, allowZero: false, prefix: '₹', width: 150, onChanged: (v) => amount = v),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<PayMode>(
              segments: [for (final m in PayMode.values) ButtonSegment(value: m, label: Text(payLabel(m)))],
              selected: {mode},
              onSelectionChanged: (s) => setState(() => mode = s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note (e.g. cheque no.)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            if (amount <= zero) return;
            await widget.store.payables.pay(widget.supplierId, amount, mode, note: note.text.trim());
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Save payment'),
        ),
      ],
    );
  }
}
