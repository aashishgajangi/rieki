import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/db.dart';
import '../../sync/cloud.dart';
import '../../sync/cloud_login.dart';
import '../../sync/sync_controller.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

String _ago(DateTime? t) {
  if (t == null) return 'not yet';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${t.day}/${t.month} ${t.hour}:${t.minute.toString().padLeft(2, '0')}';
}

/// Cloud backup and sync (docs/10-cloud.md) in Settings → Devices & sync.
/// Shown when this build has the owner login, or the cloud is already on.
class CloudCard extends StatelessWidget {
  final SyncController sync;
  final DeviceRow me;
  const CloudCard({super.key, required this.sync, required this.me});

  static bool shown(SyncController sync) => OwnerLogin.instance != null || sync.cloud.on;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final on = sync.cloud.on;
    final helper = me.role == DeviceRole.helper;
    final messenger = ScaffoldMessenger.of(context);
    Future<void> run(Future<void> Function() f) async {
      try {
        await f();
      } catch (e) {
        messenger.showSnackBar(SnackBar(content: Text('$e')));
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
                Icon(on ? Icons.cloud_done : Icons.cloud_off, color: on && sync.cloudError == null ? RiekiColors.profit : null),
                const SizedBox(width: 10),
                Expanded(child: Text('Cloud backup & sync', style: t.textTheme.titleMedium)),
                Text(on ? 'On' : 'Off', style: t.textTheme.labelLarge),
              ],
            ),
            const SizedBox(height: 6),
            if (!on)
              Text(
                'Keeps a locked copy of this book online, and lets your devices sync when they are away from the shop '
                'Wi-Fi. It is locked with a key that stays on your devices — nobody else can open it, not even Rieki. '
                'Turning it on asks you to sign in with your mobile number or Google account (through Google Firebase); '
                'the cloud keeps that login and the locked copy, nothing else. Details: rieki.app/privacy.',
                style: t.textTheme.bodySmall,
              )
            else if (helper)
              Text(
                sync.cloudWaiting
                    ? 'Sent through the cloud. The main device takes it in as soon as Rieki is open there.'
                    : 'Syncs through the cloud when the main device is not on this Wi-Fi · last ${_ago(sync.cloud.state?.lastCopy)}',
                style: t.textTheme.bodySmall,
              )
            else
              Text(
                'Locked copy of this book in the cloud · last copy ${_ago(sync.cloud.state?.lastCopy)}. '
                'Your devices sync through it when they are away from the shop Wi-Fi.',
                style: t.textTheme.bodySmall,
              ),
            if (sync.cloudError != null) ...[const SizedBox(height: 8), Banner2(sync.cloudError!)],
            if (!helper) ...[
              const SizedBox(height: 10),
              if (!on) ...[
                FilledButton.icon(
                  onPressed: OwnerLogin.instance == null ? null : () => run(() => _turnOn(context)),
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Turn on cloud'),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: OwnerLogin.instance == null ? null : () => run(() => _restore(context)),
                  icon: const Icon(Icons.cloud_download_outlined),
                  label: const Text('Restore a book from the cloud'),
                ),
              ] else
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => showRecoveryCode(context, recoveryCode(sync.cloud.state!.key)),
                      icon: const Icon(Icons.key_outlined),
                      label: const Text('Recovery code'),
                    ),
                    TextButton(
                      onPressed: () => run(() => _turnOff(context)),
                      child: const Text('Turn off cloud'),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _turnOn(BuildContext context) async {
    final token = await OwnerLogin.instance!.idToken(context);
    if (token == null || !context.mounted) return;
    final code = await sync.turnOnCloud(token);
    if (context.mounted) await showRecoveryCode(context, code, first: true);
  }

  Future<void> _turnOff(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Turn off cloud on this device?'),
        content: const Text(
          'This device stops sending copies to the cloud, and your other devices stop syncing through it. '
          'Wi-Fi sync keeps working. The locked copies already in the cloud stay unreadable without your recovery code.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Turn off')),
        ],
      ),
    );
    if (ok == true) await sync.turnOffCloud();
  }

  Future<void> _restore(BuildContext context) async {
    final token = await OwnerLogin.instance!.idToken(context);
    if (token == null || !context.mounted) return;
    final list = await CloudLink.businesses(token, client: sync.cloud.client);
    if (!context.mounted) return;
    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This login has no business in the cloud yet.')));
      return;
    }
    final picked = await showDialog<_Restore>(context: context, builder: (_) => _RestoreDialog(list: list));
    if (picked == null) return;
    await sync.restoreFromCloud(token, picked.business, picked.code);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Book restored. This device is now the main device.')));
    }
  }
}

/// Shows the recovery code (the business key). [first]: just made — the
/// owner must confirm they kept it.
Future<void> showRecoveryCode(BuildContext context, String code, {bool first = false}) => showDialog<void>(
  context: context,
  barrierDismissible: !first,
  builder: (c) => AlertDialog(
    title: const Text('Your recovery code'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'If every device is lost, this code and your login bring the book back on a new phone. '
          'Write it down or print it and keep it safe. Without it, nobody can open the cloud copy — not even Rieki.',
        ),
        const SizedBox(height: 14),
        SelectableText(
          code.split('-').join(' '),
          style: Theme.of(c).textTheme.titleMedium?.copyWith(fontFamily: 'monospace', letterSpacing: 1.5, height: 1.6),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Clipboard.setData(ClipboardData(text: code)),
        child: const Text('Copy'),
      ),
      FilledButton(onPressed: () => Navigator.pop(c), child: Text(first ? 'I have kept it safe' : 'Close')),
    ],
  ),
);

class _Restore {
  final String business;
  final String code;
  _Restore(this.business, this.code);
}

class _RestoreDialog extends StatefulWidget {
  final List<Map<String, Object?>> list;
  const _RestoreDialog({required this.list});
  @override
  State<_RestoreDialog> createState() => _RestoreDialogState();
}

class _RestoreDialogState extends State<_RestoreDialog> {
  late String business = widget.list.first['id'] as String;
  final code = TextEditingController();
  String? error;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  String _label(Map<String, Object?> b) {
    final devices = [for (final d in (b['devices'] as List? ?? const [])) (d as Map)['name'] as String? ?? ''].where((n) => n.isNotEmpty);
    final v = b['book'] as int?;
    final at = v == null ? 'no copy yet' : 'copy of ${_ago(DateTime.fromMillisecondsSinceEpoch(v))}';
    return '${devices.isEmpty ? 'Business' : devices.join(', ')} · $at';
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Restore from the cloud'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('This device\'s own book is replaced by the cloud copy (a safety copy is kept first).'),
        const SizedBox(height: 12),
        if (widget.list.length > 1)
          DropdownButton<String>(
            isExpanded: true,
            value: business,
            items: [for (final b in widget.list) DropdownMenuItem(value: b['id'] as String, child: Text(_label(b), overflow: TextOverflow.ellipsis))],
            onChanged: (v) => setState(() => business = v!),
          )
        else
          Text(_label(widget.list.first)),
        const SizedBox(height: 12),
        TextField(
          controller: code,
          minLines: 2,
          maxLines: 3,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: 'Recovery code', errorText: error),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(
        onPressed: () {
          if (keyFromRecoveryCode(code.text) == null) {
            setState(() => error = 'That code is not right. Check each group of letters.');
            return;
          }
          Navigator.pop(context, _Restore(business, code.text));
        },
        child: const Text('Restore'),
      ),
    ],
  );
}
