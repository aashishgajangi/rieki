import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/reports_service.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/decimal_field.dart';
import '../../widgets/help_texts.dart';
import '../billing/billing_screen.dart' show payLabel;

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final month = Period.presets(DateTime.now())[2];
    final monthTotal = sumOf(
      store.expenses.where((e) => e.kind == ExpenseKind.expense && month.contains(e.date)).map((e) => e.amount),
    );
    final capital = store.reports.capitalUpTo(DateTime.now().add(const Duration(days: 1)));
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          help: AppScope.of(context).uses(Module.making) ? Help.expenses : Help.expensesShop,
          title: 'Expenses',
          subtitle: 'Running costs and money invested — for net profit and ROI',
          action: FilledButton.icon(
            onPressed: () => showDialog(context: context, builder: (_) => const ExpenseDialog()),
            icon: const Icon(Icons.add),
            label: const Text('Add'),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Pill('This month: ${inr(monthTotal)} expenses', color: RiekiColors.loss),
            Pill('Total invested: ${inr(capital)}', color: t.colorScheme.tertiary),
          ],
        ),
        const SizedBox(height: 12),
        if (store.expenses.isEmpty)
          const EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No expenses yet',
            message: 'Add rent, salaries, electricity… and your investment (machines, setup).',
          ),
        for (final e in store.expenses)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(
                e.kind == ExpenseKind.investment ? Icons.trending_up : Icons.payments_outlined,
                color: e.kind == ExpenseKind.investment ? t.colorScheme.tertiary : RiekiColors.loss,
              ),
              title: Text(e.category),
              subtitle: Text(
                '${fmtDate(e.date)} · ${payLabel(e.mode)}'
                '${e.kind == ExpenseKind.investment ? ' · investment' : ''}${e.note.isNotEmpty ? ' · ${e.note}' : ''}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(inr(e.amount), style: tabular.copyWith(fontWeight: FontWeight.w600)),
                  IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Remove this entry?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remove')),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await (store.db.update(
                          store.db.expenses,
                        )..where((x) => x.id.equals(e.id))).write(const ExpensesCompanion(removed: Value(true)));
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class ExpenseDialog extends StatefulWidget {
  final ExpenseKind kind;
  const ExpenseDialog({super.key, this.kind = ExpenseKind.expense});
  @override
  State<ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<ExpenseDialog> {
  late ExpenseKind kind = widget.kind;
  String? category;
  Rational? amount;
  DateTime date = DateTime.now();
  PayMode mode = PayMode.cash;
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cats = kind == ExpenseKind.expense ? expenseCategories : investmentCategories;
    return AlertDialog(
      title: const Text('Add'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<ExpenseKind>(
                segments: const [
                  ButtonSegment(value: ExpenseKind.expense, label: Text('Expense')),
                  ButtonSegment(value: ExpenseKind.investment, label: Text('Investment')),
                ],
                selected: {kind},
                onSelectionChanged: (s) => setState(() {
                  kind = s.first;
                  category = null;
                }),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in cats)
                    ChoiceChip(
                      label: Text(c),
                      selected: category == c,
                      onSelected: (_) => setState(() => category = c),
                    ),
                ],
              ),
              if (kind == ExpenseKind.expense &&
                  AppScope.of(context).uses(Module.making) &&
                  (category == 'Salaries & wages' || category == 'Gas & fuel'))
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Banner2(
                    'If your recipes already include ${category == 'Gas & fuel' ? 'gas' : 'labour'} as a direct cost, '
                    'enter only the part that is NOT in recipes — otherwise it is counted twice.',
                    error: false,
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(child: Text('Amount')),
                  DecimalField.optional(
                    value: amount,
                    prefix: '₹',
                    width: 160,
                    onOptionalChanged: (v) => setState(() => amount = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  DateButton(value: date, label: 'Date', onChanged: (v) => setState(() => date = v ?? date)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButton<PayMode>(
                      value: mode,
                      isExpanded: true,
                      items: [for (final m in PayMode.values) DropdownMenuItem(value: m, child: Text(payLabel(m)))],
                      onChanged: (v) => setState(() => mode = v!),
                    ),
                  ),
                ],
              ),
              TextField(
                controller: note,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              if (category == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Choose a category', style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: category == null || amount == null || amount! <= zero
              ? null
              : () async {
                  final db = AppScope.read(context).db;
                  await db
                      .into(db.expenses)
                      .insert(
                        ExpensesCompanion.insert(
                          madeOn: Value(AppScope.read(context).sync.madeOn()),
                          madeBy: Value(AppScope.read(context).sync.madeBy()),
                          date: date,
                          kind: kind,
                          category: category!,
                          amount: amount!,
                          mode: mode,
                          note: Value(note.text.trim()),
                        ),
                      );
                  if (context.mounted) Navigator.pop(context);
                },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
