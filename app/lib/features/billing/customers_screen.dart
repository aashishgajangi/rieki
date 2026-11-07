import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/help_texts.dart';
import '../../widgets/decimal_field.dart';
import 'billing_screen.dart' show payLabel;
import 'sales_list.dart' show SaleDetail;

class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final list = store.customers.where((c) => !c.archived).toList();
    final totalDue = sumOf(list.map((c) => maxR(store.salesSvc.outstanding(c.id), zero)));
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          help: Help.customers,
          title: 'Customers',
          subtitle: 'Dealers, shops and regulars — with credit (udhaar) dues',
          action: FilledButton.icon(
            onPressed: () => showEditor(context, const CustomerEditor()),
            icon: const Icon(Icons.person_add_alt),
            label: const Text('New customer'),
          ),
        ),
        const SizedBox(height: 14),
        if (totalDue > zero)
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined, color: RiekiColors.loss),
              title: const Text('Total to collect'),
              trailing: Text(
                inr(totalDue),
                style: t.textTheme.titleLarge?.merge(tabular).copyWith(color: RiekiColors.loss),
              ),
            ),
          ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          const EmptyState(
            icon: Icons.people_outline,
            title: 'No customers yet',
            message: 'Walk-in sales need no customer. Add dealers and regulars to give credit and track dues.',
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, c) in list.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  Builder(
                    builder: (_) {
                      final due = store.salesSvc.outstanding(c.id);
                      return ListTile(
                        onTap: () => showEditor(context, CustomerLedger(customerId: c.id)),
                        leading: CircleAvatar(child: Text(c.name.characters.first.toUpperCase())),
                        title: Text(c.name),
                        subtitle: Text(
                          [
                            if (c.type == CustomerType.business) 'Business' else 'Retail',
                            if (c.phone.isNotEmpty) c.phone,
                            if (c.gstin != null) c.gstin!,
                          ].join(' · '),
                        ),
                        trailing: due == zero
                            ? const Text('No dues')
                            : Text(
                                due > zero ? 'Owes ${inr(due)}' : 'Advance ${inr(-due)}',
                                style: tabular.copyWith(
                                  color: due > zero ? RiekiColors.loss : RiekiColors.profit,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Add / edit a customer. Pops with the customer id.
class CustomerEditor extends StatefulWidget {
  final CustomerRow? customer;
  const CustomerEditor({super.key, this.customer});
  @override
  State<CustomerEditor> createState() => _CustomerEditorState();
}

class _CustomerEditorState extends State<CustomerEditor> {
  late final c = widget.customer;
  late final name = TextEditingController(text: c?.name ?? '');
  late final phone = TextEditingController(text: c?.phone ?? '');
  late final gstin = TextEditingController(text: c?.gstin ?? '');
  late final address = TextEditingController(text: c?.address ?? '');
  late CustomerType type = c?.type ?? CustomerType.retail;
  late Rational openingDue = c?.openingDue ?? zero;
  late String? stateCode = c?.stateCode ?? AppScope.read(context).business?.stateCode;
  String? gstinError, error;

  @override
  void dispose() {
    for (final x in [name, phone, gstin, address]) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (name.text.trim().isEmpty) return setState(() => error = 'Name is required');
    if (gstinError != null) return setState(() => error = 'Fix the GSTIN or leave it empty');
    final db = AppScope.read(context).db;
    final g = gstin.text.trim().toUpperCase();
    final comp = CustomersCompanion(
      name: Value(name.text.trim()),
      phone: Value(phone.text.trim()),
      gstin: Value(g.isEmpty ? null : g),
      stateCode: Value(stateCode),
      address: Value(address.text.trim()),
      type: Value(g.isNotEmpty ? CustomerType.business : type),
      openingDue: Value(openingDue),
    );
    int id;
    if (c == null) {
      id = await db.into(db.customers).insert(comp);
    } else {
      id = c!.id;
      await (db.update(db.customers)..where((x) => x.id.equals(id))).write(comp);
    }
    if (mounted) Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(c == null ? 'New customer' : 'Edit customer'),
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
          if (error != null) ...[Banner2(error!), const SizedBox(height: 10)],
          TextField(
            controller: name,
            autofocus: c == null,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          SegmentedButton<CustomerType>(
            segments: const [
              ButtonSegment(value: CustomerType.retail, label: Text('Retail / regular')),
              ButtonSegment(value: CustomerType.business, label: Text('Business / dealer')),
            ],
            selected: {type},
            onSelectionChanged: (s) => setState(() => type = s.first),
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
            maxLength: 15,
            textCapitalization: TextCapitalization.characters,
            onChanged: (v) {
              final g = v.trim().toUpperCase();
              setState(() {
                gstinError = g.isEmpty ? null : validateGstin(g);
                if (gstinError == null && g.length == 15) {
                  stateCode = g.substring(0, 2);
                  type = CustomerType.business;
                }
              });
            },
            decoration: InputDecoration(labelText: 'GSTIN (for B2B tax invoice)', errorText: gstinError),
          ),
          DropdownButtonFormField<String?>(
            key: ValueKey(stateCode),
            initialValue: stateCode,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'State (place of supply → CGST+SGST or IGST)'),
            items: [for (final s in gstStates) DropdownMenuItem(value: s.code, child: Text(s.toString()))],
            onChanged: (v) => setState(() => stateCode = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: address,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Address'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(child: Text('Already owes you (before Rieki)')),
              DecimalField(value: openingDue, prefix: '₹', width: 150, onChanged: (v) => openingDue = v),
            ],
          ),
        ],
      ),
    );
  }
}

/// Customer ledger: bills and payments with running balance.
class CustomerLedger extends StatelessWidget {
  final int customerId;
  const CustomerLedger({super.key, required this.customerId});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final c = store.customers.where((x) => x.id == customerId).firstOrNull;
    if (c == null) return const Scaffold(body: Center(child: Text('Customer not found')));
    final due = store.salesSvc.outstanding(customerId);

    // Chronological entries: (date, label, debit, credit, saleId?)
    final entries = <(DateTime, String, Rational, Rational, int?)>[
      for (final s in store.sales.where((s) => s.customerId == customerId && !s.cancelled))
        (s.date, 'Bill ${s.invoiceNo}', s.total, zero, s.id),
      for (final c in store.creditNotes.where((c) => c.customerId == customerId && c.refundMode == null))
        (c.date, 'Return ${c.noteNo}', zero, c.total, null),
      for (final p in store.payments.where((p) => p.customerId == customerId && !p.cancelled))
        (p.date, 'Paid · ${payLabel(p.mode)}${p.note.isNotEmpty ? ' · ${p.note}' : ''}', zero, p.amount, null),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    if (c.openingDue != zero) {
      entries.insert(0, (DateTime(2000), 'Opening balance (before Rieki)', c.openingDue, zero, null));
    }
    var bal = zero;
    final rows = <Widget>[];
    for (final e in entries) {
      bal += e.$3 - e.$4;
      final running = bal;
      rows.add(
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          onTap: e.$5 == null ? null : () => showEditor(context, SaleDetail(saleId: e.$5!)),
          title: Text(e.$2),
          subtitle: Text(e.$1.year == 2000 ? 'before Rieki' : fmtDate(e.$1)),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                e.$3 > zero ? '+${inr(e.$3)}' : '−${inr(e.$4)}',
                style: tabular.copyWith(color: e.$3 > zero ? RiekiColors.loss : RiekiColors.profit),
              ),
              Text('bal ${inr(running)}', style: t.textTheme.bodySmall?.merge(tabular)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(c.name),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: () => showEditor(context, CustomerEditor(customer: c)),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            due > zero
                ? 'Owes you'
                : due < zero
                ? 'Advance with you'
                : 'No dues',
            style: t.textTheme.labelLarge,
          ),
          Text(
            inr(due.abs()),
            style: t.textTheme.headlineMedium
                ?.merge(tabular)
                .copyWith(color: due > zero ? RiekiColors.loss : RiekiColors.profit, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => showDialog(
              context: context,
              builder: (_) => _ReceiveDialog(store: store, customer: c, suggested: maxR(due, zero)),
            ),
            icon: const Icon(Icons.payments_outlined),
            label: const Text('Receive payment'),
          ),
          const SizedBox(height: 18),
          Text('Ledger', style: t.textTheme.titleSmall),
          if (rows.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('No bills yet')),
          ...rows.reversed,
        ],
      ),
    );
  }
}

class _ReceiveDialog extends StatefulWidget {
  final RiekiStore store;
  final CustomerRow customer;
  final Rational suggested;
  const _ReceiveDialog({required this.store, required this.customer, required this.suggested});
  @override
  State<_ReceiveDialog> createState() => _ReceiveDialogState();
}

class _ReceiveDialogState extends State<_ReceiveDialog> {
  late Rational amount = widget.suggested;
  PayMode mode = PayMode.cash;
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Payment from ${widget.customer.name}'),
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
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            if (amount <= zero) return;
            await widget.store.salesSvc.receivePayment(widget.customer.id, amount, mode, note: note.text.trim());
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Save payment'),
        ),
      ],
    );
  }
}
