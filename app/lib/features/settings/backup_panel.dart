import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/backup_service.dart';
import '../../data/store.dart';
import '../../main.dart' show AppHost;
import '../../theme.dart';
import '../../widgets/common.dart';

/// Back up now (share), restore from a file or an automatic copy.
class BackupPanel extends StatefulWidget {
  const BackupPanel({super.key});
  @override
  State<BackupPanel> createState() => _BackupPanelState();
}

class _BackupPanelState extends State<BackupPanel> {
  DateTime? lastShared;
  List<File> autos = [];
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ls = await BackupService.lastShared();
    final dir = await BackupService.backupDir();
    if (!mounted) return;
    setState(() {
      lastShared = ls;
      autos = BackupService.localCopies(dir);
    });
  }

  Future<void> _share() async {
    final store = AppScope.read(context);
    setState(() => busy = true);
    try {
      final f = await BackupService(store.db).makeShareable(store.business?.name ?? 'backup');
      final res = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(f.path)],
          text: 'Rieki backup — ${store.business?.name ?? ''} (${fmtDate(DateTime.now())}). Keep this file safe.',
        ),
      );
      if (res.status != ShareResultStatus.dismissed) await BackupService.markShared();
    } catch (e) {
      _snack('Backup failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
      _load();
    }
  }

  Future<void> _restoreFile(File f) async {
    final store = AppScope.read(context);
    BackupInfo info;
    try {
      info = BackupService.inspect(f, currentSchema: store.db.schemaVersion);
    } on BackupError catch (e) {
      _snack(e.message);
      return;
    } catch (e) {
      _snack('Could not read this file: $e');
      return;
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.restore, size: 36),
        title: const Text('Replace all current data?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Backup of: ${info.business}', style: Theme.of(c).textTheme.titleSmall),
            Text(
              '${info.items} item${info.items == 1 ? '' : 's'} · ${info.purchases} purchase${info.purchases == 1 ? '' : 's'}'
              ' · ${info.sales} bill${info.sales == 1 ? '' : 's'}',
            ),
            if (info.lastActivity != null) Text('Last activity: ${fmtDate(info.lastActivity!)}'),
            const SizedBox(height: 12),
            const Banner2(
              'Everything currently in Rieki on this device will be replaced by this backup. '
              'A safety copy of the current data is saved first (listed under Copies on this device).',
              error: false,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Restore')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final host = AppHost.of(context);
    if (host == null) {
      _snack('Restore is not available here.');
      return;
    }
    await host.restoreFrom(f);
  }

  Future<void> _pickAndRestore() async {
    final x = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Rieki backup',
          extensions: ['rieki', 'sqlite', 'db'],
          mimeTypes: ['application/octet-stream', '*/*'],
        ),
      ],
    );
    if (x == null) return;
    // Copy to a private temp file first (pickers may hand out temporary URIs).
    final tmp = File('${Directory.systemTemp.path}/restore-${DateTime.now().millisecondsSinceEpoch}.rieki');
    await tmp.writeAsBytes(await x.readAsBytes());
    await _restoreFile(tmp);
  }

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final overdue = lastShared == null || DateTime.now().difference(lastShared!).inDays >= 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Your data lives on your own devices only. Share a backup to WhatsApp, Google Drive or email '
          'so a lost or reset phone never loses your business records.',
          style: t.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Pill(
          lastShared == null ? 'Backup never shared' : 'Last shared ${fmtDate(lastShared!)}',
          color: overdue ? RiekiColors.loss : RiekiColors.profit,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: busy ? null : _share,
              icon: busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.backup_outlined),
              label: const Text('Back up now (share)'),
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : _pickAndRestore,
              icon: const Icon(Icons.restore),
              label: const Text('Restore from file'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text('Copies on this device (${autos.length})', style: t.textTheme.bodyMedium),
          subtitle: const Text('Automatic: one a day, last 7 kept · plus a safety copy before each restore'),
          children: [
            for (final f in autos)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history, size: 20),
                title: Text(
                  f.uri.pathSegments.last.replaceAll('auto-', '').replaceAll('.rieki', '').replaceAll('_', ' · '),
                ),
                subtitle: Text('${(f.lengthSync() / 1024).ceil()} KB'),
                trailing: TextButton(onPressed: () => _restoreFile(f), child: const Text('Restore')),
              ),
            if (autos.isEmpty)
              const ListTile(dense: true, title: Text('First copy is made a few seconds after the app opens')),
          ],
        ),
      ],
    );
  }
}
