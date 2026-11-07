import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import '../../widgets/help_texts.dart';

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
            message: 'Add the people you buy raw material from.',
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
                      onTap: () => showEditor(context, SupplierEditor(supplier: s)),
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
        ],
      ),
    );
  }
}
