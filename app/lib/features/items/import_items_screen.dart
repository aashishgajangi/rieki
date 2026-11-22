import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../import/item_import.dart';
import '../../import/sheet_reader.dart';
import '../reports/export_screen.dart' show deliverFile;

/// Add or update many items at once from an Excel (.xlsx) or CSV file.
/// Shows every row first; nothing is saved until the owner taps Import.
class ImportItemsScreen extends StatefulWidget {
  /// Tests only: a file to show as if it had been chosen.
  @visibleForTesting
  final (Uint8List, String)? preload;
  const ImportItemsScreen({super.key, this.preload});
  @override
  State<ImportItemsScreen> createState() => _ImportItemsScreenState();
}

class _ImportItemsScreenState extends State<ImportItemsScreen> {
  String? fileName;
  ImportPlan? plan;
  String? readError;
  bool skipProblems = false;
  bool busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = widget.preload;
    if (p != null && fileName == null) _load(p.$1, p.$2);
  }

  Future<void> _download() async {
    final store = AppScope.of(context);
    final saved = await deliverFile(
      itemsWorkbook(store.activeItems),
      'Rieki items.xlsx',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
    if (saved != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved $saved')));
    }
  }

  Future<void> _choose() async {
    final f = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Excel or CSV',
          extensions: ['xlsx', 'csv', 'xls'],
          mimeTypes: [
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            'text/csv',
            'text/comma-separated-values',
            'application/vnd.ms-excel',
            'application/octet-stream',
          ],
          uniformTypeIdentifiers: ['org.openxmlformats.spreadsheetml.sheet', 'public.comma-separated-values-text'],
        ),
      ],
    );
    if (f == null) return;
    final bytes = await f.readAsBytes();
    if (mounted) setState(() => _load(bytes, f.name));
  }

  void _load(Uint8List bytes, String name) {
    final store = AppScope.of(context);
    fileName = name;
    skipProblems = false;
    try {
      plan = planItemImport(readSheet(bytes, name), store.items, store.pack);
      readError = null;
    } on SheetReadError catch (e) {
      plan = null;
      readError = e.message;
    }
  }

  Future<void> _import() async {
    final store = AppScope.of(context);
    final p = plan!;
    final rows = [
      for (final r in p.rows)
        if ((r.action == RowAction.add || r.action == RowAction.update) && r.item != null) r.item!,
    ];
    setState(() => busy = true);
    try {
      await store.db.importItems(rows);
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nothing was imported: $e')));
      }
      return;
    }
    if (!mounted) return;
    final added = p.count(RowAction.add), updated = p.count(RowAction.update);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          [if (added > 0) 'Added $added item${added == 1 ? '' : 's'}', if (updated > 0) 'updated $updated'].join(', '),
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final p = plan;
    final errors = p?.count(RowAction.error) ?? 0;
    final toSave = p == null ? 0 : p.count(RowAction.add) + p.count(RowAction.update);
    final canImport = p != null && p.problems.isEmpty && toSave > 0 && (errors == 0 || skipProblems) && !busy;

    return Scaffold(
      appBar: AppBar(title: const Text('Import items')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text(
            'Add or update many items from an Excel (.xlsx) or CSV file.',
            style: t.textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          _Step(
            n: '1',
            text: 'Download your item list. It has the right columns and a "How to fill" sheet.',
            child: OutlinedButton.icon(
              onPressed: _download,
              icon: const Icon(Icons.download),
              label: const Text('Download item list'),
            ),
          ),
          const _Step(
            n: '2',
            text: 'Add rows or change prices in Excel or Google Sheets. Items with the same name are updated; '
                'blank cells keep what is saved.',
          ),
          _Step(
            n: '3',
            text: 'Choose the file. You will see every row before anything is saved.',
            child: FilledButton.icon(
              onPressed: _choose,
              icon: const Icon(Icons.upload_file),
              label: Text(fileName == null ? 'Choose file' : 'Choose another file'),
            ),
          ),
          if (readError != null) ...[
            const SizedBox(height: 12),
            _Banner(color: t.colorScheme.error, text: readError!),
          ],
          if (p != null) ...[
            const Divider(height: 32),
            Text(fileName ?? '', style: t.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final m in p.problems) _Banner(color: t.colorScheme.error, text: m),
            if (p.problems.isEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Count('New', p.count(RowAction.add), Icons.add_circle_outline),
                  _Count('Update', p.count(RowAction.update), Icons.edit_outlined),
                  if (p.count(RowAction.same) > 0) _Count('No change', p.count(RowAction.same), Icons.check),
                  if (errors > 0) _Count('Problems', errors, Icons.error_outline, color: t.colorScheme.error),
                ],
              ),
            if (errors > 0) ...[
              const SizedBox(height: 8),
              Text('Fix the rows marked in red in your file and choose it again, or skip them.'),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: skipProblems,
                onChanged: (v) => setState(() => skipProblems = v ?? false),
                title: Text('Skip the $errors row${errors == 1 ? '' : 's'} with problems'),
              ),
            ],
            const SizedBox(height: 8),
            FilledButton(
              onPressed: canImport ? _import : null,
              child: Text(toSave == 0 ? 'Nothing to import' : 'Import $toSave item${toSave == 1 ? '' : 's'}'),
            ),
            const SizedBox(height: 12),
            for (final r in [
              ...p.rows.where((r) => r.action == RowAction.error),
              ...p.rows.where((r) => r.action != RowAction.error),
            ])
              _RowTile(r),
          ],
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String n;
  final String text;
  final Widget? child;
  const _Step({required this.n, required this.text, this.child});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: t.colorScheme.primaryContainer,
            child: Text(n, style: TextStyle(color: t.colorScheme.onPrimaryContainer, fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text),
                if (child != null) ...[const SizedBox(height: 8), child!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final Color color;
  final String text;
  const _Banner({required this.color, required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    margin: const EdgeInsets.only(bottom: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(text, style: TextStyle(color: color)),
  );
}

class _Count extends StatelessWidget {
  final String label;
  final int n;
  final IconData icon;
  final Color? color;
  const _Count(this.label, this.n, this.icon, {this.color});
  @override
  Widget build(BuildContext context) =>
      Chip(avatar: Icon(icon, size: 18, color: color), label: Text('$label: $n', style: TextStyle(color: color)));
}

class _RowTile extends StatelessWidget {
  final ImportRow r;
  const _RowTile(this.r);
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final err = r.action == RowAction.error;
    final (icon, tag) = switch (r.action) {
      RowAction.add => (Icons.add_circle_outline, 'New'),
      RowAction.update => (Icons.edit_outlined, 'Update'),
      RowAction.same => (Icons.check, 'No change'),
      RowAction.error => (Icons.error_outline, 'Problem'),
    };
    final details = [
      ...r.errors,
      ...r.changes,
      ...r.warnings.map((w) => 'Note: $w'),
    ];
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: err ? t.colorScheme.error : null),
      title: Text(
        'Row ${r.line} · ${r.name.isEmpty ? '(no name)' : r.name}',
        style: err ? TextStyle(color: t.colorScheme.error) : null,
      ),
      subtitle: details.isEmpty ? Text(tag) : Text('$tag — ${details.join('; ')}'),
    );
  }
}
