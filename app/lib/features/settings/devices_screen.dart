import 'dart:async';
import 'dart:io';

import 'package:barcode/barcode.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../main.dart' show AppHost;
import '../../sync/keep_alive.dart';
import '../../sync/link.dart';
import '../../sync/sync_controller.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../purchase/qr_scan.dart';
import 'cloud_card.dart';
import '../../pro/pro_screen.dart';

String _series(String code) => code.isEmpty ? 'INV/…' : 'INV-$code/…';

String _ago(DateTime? t) {
  if (t == null) return 'never';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${t.day}/${t.month} ${t.hour}:${t.minute.toString().padLeft(2, '0')}';
}

/// A paired device that has not synced for this long gets a warning on the
/// main device (it syncs within seconds while Rieki is open on both).
const staleAfter = Duration(minutes: 10);

bool isStale(DateTime? lastSync, DateTime now) => lastSync == null || now.difference(lastSync) > staleAfter;

String defaultDeviceName() {
  // A phone by its model ("Pixel 6a"), so the device list says which is which.
  if (SyncKeepAlive.model case final m? when m.isNotEmpty) return m;
  final host = Platform.localHostname;
  final kind = Platform.isAndroid || Platform.isIOS ? 'Phone' : 'Computer';
  return host.isEmpty || host == 'localhost' ? kind : '$kind ($host)';
}

/// Join a business from its main device's QR code (setup wizard or Devices).
/// This device's own book is replaced by the main book.
Future<void> joinBusiness(BuildContext context, {bool hasData = false}) async {
  final host = AppHost.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  if (hasData) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Use this device as a helper?'),
        content: const Text(
          'This device will show the main device\'s book. What is on this device now is replaced '
          '(a safety copy is kept in Backups).',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Continue')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
  }
  PairingOffer? offer;
  if (hasCamera) {
    final text = await scanQr(context);
    if (text == null || !context.mounted) return;
    offer = PairingOffer.decode(text);
  } else {
    // No camera (a computer): show this device's code; the main phone scans
    // it and sends its offer here (2026-11-26).
    offer = await showDialog<PairingOffer>(context: context, builder: (_) => const _ShowJoinCodeDialog());
    if (!context.mounted) return;
    if (offer == null) return;
  }
  if (offer == null) {
    messenger.showSnackBar(const SnackBar(content: Text('That is not a Rieki pairing code. On the main device: Settings → Devices → Add a device.')));
    return;
  }
  final o = offer;
  final done = showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      content: Row(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(width: 20),
          Expanded(child: Text('Joining ${o.business}…')),
        ],
      ),
    ),
  );
  final nav = Navigator.of(context, rootNavigator: true);
  try {
    await host.sync.join(o, name: defaultDeviceName());
    nav.pop();
    await done;
    messenger.showSnackBar(SnackBar(content: Text('Joined ${o.business}. This device syncs over Wi-Fi.')));
  } catch (e) {
    nav.pop();
    await done;
    messenger.showSnackBar(SnackBar(content: Text('Could not join: $e')));
  }
}

/// Settings → Devices: pair devices, see sync, change the main device.
class DevicesScreen extends StatelessWidget {
  /// Given only by tests (screenshots); the app uses the host's.
  final SyncController? sync;
  const DevicesScreen({super.key, this.sync});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final sync = this.sync ?? AppHost.of(context)!.sync;
    return Scaffold(
      appBar: AppBar(title: const Text('Devices & sync')),
      body: ListenableBuilder(
        listenable: sync,
        builder: (context, _) {
          final me = store.device;
          if (me == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _ThisDevice(store: store, me: me),
              const SizedBox(height: 16),
              if (me.role == DeviceRole.helper) _HelperPanel(sync: sync, me: me) else _MainPanel(store: store, sync: sync, me: me),
              if (CloudCard.shown(sync)) ...[const SizedBox(height: 16), CloudCard(sync: sync, me: me)],
              const SizedBox(height: 24),
              Text(
                sync.cloud.on
                    ? 'Devices talk to each other on your own Wi-Fi, and through the Rieki cloud when away. Everything is '
                          'locked on the device before it leaves; the cloud cannot read it. The main device keeps the book; '
                          'the others send it what they record.'
                    : 'Devices talk only to each other on your own Wi-Fi — never the internet. Everything they send is '
                          'encrypted. The main device keeps the book; the others send it what they record.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ThisDevice extends StatelessWidget {
  final RiekiStore store;
  final DeviceRow me;
  const _ThisDevice({required this.store, required this.me});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final main = me.role == DeviceRole.main;
    return Card(
      child: ListTile(
        leading: Icon(main ? Icons.star_rounded : Icons.smartphone, color: main ? RiekiColors.profit : null, size: 32),
        title: Text(me.name.isEmpty ? defaultDeviceName() : me.name),
        subtitle: Text(
          '${main ? 'Main device — keeps the book' : 'Helper device'} · bills ${_series(me.seriesCode)}',
          style: t.textTheme.bodyMedium,
        ),
        trailing: IconButton(
          tooltip: 'Rename',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () async {
            final c = TextEditingController(text: me.name.isEmpty ? defaultDeviceName() : me.name);
            final name = await showDialog<String>(
              context: context,
              builder: (d) => AlertDialog(
                title: const Text('Name of this device'),
                content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'e.g. Counter PC')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Save')),
                ],
              ),
            );
            if (name == null || name.isEmpty) return;
            await store.db.update(store.db.thisDevice).write(ThisDeviceCompanion(name: Value(name)));
            await (store.db.update(store.db.pairedDevices)..where((p) => p.deviceId.equals(me.deviceId))).write(
              PairedDevicesCompanion(name: Value(name)),
            );
          },
        ),
      ),
    );
  }
}

/// Main device: renames a device in the list (the names travel to the
/// others with the book).
Future<void> renameDevice(BuildContext context, RiekiStore store, SyncController sync, String deviceId, String current) async {
  final c = TextEditingController(text: current);
  final name = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('Device name'),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLength: 40,
        decoration: const InputDecoration(hintText: 'e.g. Counter PC, Owner phone'),
        onSubmitted: (v) => Navigator.pop(d, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Save')),
      ],
    ),
  );
  final n = name?.trim() ?? '';
  if (n.isEmpty || n == current) return;
  final db = store.db;
  await (db.update(db.pairedDevices)..where((x) => x.deviceId.equals(deviceId))).write(PairedDevicesCompanion(name: Value(n)));
  if (deviceId == store.device?.deviceId) await db.update(db.thisDevice).write(ThisDeviceCompanion(name: Value(n)));
  sync.server.changed();
}

class _MainPanel extends StatelessWidget {
  final RiekiStore store;
  final SyncController sync;
  final DeviceRow me;
  const _MainPanel({required this.store, required this.sync, required this.me});

  /// One paired device: its bill series and when it last synced, in red
  /// with what to do when that was a while ago.
  Widget _deviceTile(BuildContext context, PairedDeviceRow d, DateTime now) {
    final t = Theme.of(context);
    final stale = isStale(d.lastSync, now);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.smartphone, color: stale ? t.colorScheme.error : null),
      title: Row(
        children: [
          Flexible(child: Text(d.name)),
          const SizedBox(width: 6),
          Icon(Icons.edit_outlined, size: 16, color: t.colorScheme.onSurfaceVariant),
        ],
      ),
      onTap: () => renameDevice(context, store, sync, d.deviceId, d.name),
      subtitle: Text(
        'Bills ${_series(d.seriesCode)} · last synced ${_ago(d.lastSync)}'
        '${stale ? '\nNot synced for a while: open Rieki on it, on the same Wi-Fi as this device.' : ''}',
        style: stale ? TextStyle(color: t.colorScheme.error) : null,
      ),
      trailing: IconButton(
        tooltip: 'Remove device',
        icon: const Icon(Icons.link_off),
        onPressed: () async {
          final ok = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: Text('Remove ${d.name}?'),
              content: const Text('It stops syncing. What it already sent stays in the book.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remove')),
              ],
            ),
          );
          if (ok == true) await sync.unpair(d.deviceId);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final others = store.pairedDevices.where((d) => d.deviceId != me.deviceId).toList()..sort((a, b) => a.seriesCode.compareTo(b.seriesCode));
    final problems = store.syncProblems;
    final mine = store.pairedDevices.where((d) => d.deviceId == me.deviceId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mine != null) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.star),
            title: Row(
              children: [
                Flexible(child: Text('This device: ${mine.name}')),
                const SizedBox(width: 6),
                Icon(Icons.edit_outlined, size: 16, color: t.colorScheme.onSurfaceVariant),
              ],
            ),
            subtitle: Text('Main device · bills ${_series(mine.seriesCode)}'),
            onTap: () => renameDevice(context, store, sync, mine.deviceId, mine.name),
          ),
          const SizedBox(height: 8),
        ],
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: () async {
            if (!await needPro(context, 'Using Rieki on more than one device needs Rieki Pro.')) return;
            if (context.mounted) await showDialog(context: context, builder: (_) => _OfferDialog(sync: sync));
          },
          icon: const Icon(Icons.qr_code_2),
          label: const Text('Add a device'),
        ),
        const SizedBox(height: 6),
        Text(
          'On the other phone or computer open Rieki and choose "Join a business". A phone scans this '
          'device\'s code; a computer without a camera shows its own code for this phone to scan. '
          'Both must be on the same Wi-Fi.',
          style: t.textTheme.bodySmall,
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Other devices', style: t.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'They sync on their own: a moment after each entry, and as soon as this book changes. '
            'Nothing to press here — keep Rieki open on this main device'
            '${Platform.isAndroid || Platform.isIOS ? ' (a phone in your pocket stops sharing; a computer at the counter makes a steadier main device)' : ''}.',
            style: t.textTheme.bodySmall,
          ),
          // Redrawn every 30 s so "last synced" stays true.
          StreamBuilder<void>(
            stream: Stream<void>.periodic(const Duration(seconds: 30)),
            builder: (context, _) {
              final now = DateTime.now();
              return Column(
                children: [
                  for (final d in others) _deviceTile(context, d, now),
                ],
              );
            },
          ),
        ],
        if (problems.isNotEmpty) ...[
          const SizedBox(height: 20),
          _ProblemsCard(store: store, problems: problems),
        ],
        if (others.isEmpty) ...[
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: () => joinBusiness(context, hasData: true),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Join another device\'s business instead'),
          ),
        ],
      ],
    );
  }
}

class _ProblemsCard extends StatelessWidget {
  final RiekiStore store;
  final List<SyncLogRow> problems;
  const _ProblemsCard({required this.store, required this.problems});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final messenger = ScaffoldMessenger.of(context);
    return Card(
      color: t.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Needs attention', style: t.textTheme.titleMedium?.copyWith(color: t.colorScheme.onErrorContainer)),
            const SizedBox(height: 4),
            Text(
              'These came from other devices but could not be added to the book yet. Fix the reason (for example '
              'count the stock), then tap Try again. Bill numbers stay the same.',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onErrorContainer),
            ),
            for (final p in problems)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(p.docNo.isEmpty ? p.kind : p.docNo, style: TextStyle(color: t.colorScheme.onErrorContainer)),
                subtitle: Text(p.error ?? '', style: TextStyle(color: t.colorScheme.onErrorContainer)),
                trailing: IconButton(
                  tooltip: 'Leave it out',
                  icon: const Icon(Icons.close),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Leave this out of the book?'),
                        content: Text('${p.docNo.isEmpty ? p.kind : p.docNo} will not be added. This cannot be undone.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Leave out')),
                        ],
                      ),
                    );
                    if (ok == true) await store.sync.dismissProblem(p.key);
                  },
                ),
              ),
            FilledButton.icon(
              onPressed: () async {
                final r = await store.sync.retryProblems();
                messenger.showSnackBar(
                  SnackBar(content: Text(r.problems.isEmpty ? 'All added to the book' : '${r.applied} added, ${r.problems.length} still need attention')),
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HelperPanel extends StatelessWidget {
  final SyncController sync;
  final DeviceRow me;
  const _HelperPanel({required this.sync, required this.me});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final messenger = ScaffoldMessenger.of(context);
    Future<void> run(Future<void> Function() f, String ok) async {
      try {
        await f();
        messenger.showSnackBar(SnackBar(content: Text(ok)));
      } catch (e) {
        messenger.showSnackBar(SnackBar(content: Text('$e')));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      sync.busy ? Icons.sync : (sync.lastError == null ? Icons.check_circle : Icons.wifi_off),
                      color: sync.lastError == null ? RiekiColors.profit : t.colorScheme.error,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        sync.busy
                            ? 'Syncing with ${sync.mainName.isEmpty ? 'the main device' : sync.mainName}…'
                            : (sync.lastError != null
                                  ? 'Not synced — ${sync.mainName.isEmpty ? 'the main device' : sync.mainName} is not answering'
                                  : 'Synced with ${sync.mainName.isEmpty ? 'the main device' : sync.mainName} · ${_ago(sync.lastSync)}'),
                        style: t.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Main device: ${sync.mainName.isEmpty ? '' : '${sync.mainName} '}(${me.mainAddress.isEmpty ? '—' : me.mainAddress}). '
                    'Syncs on its own within seconds — a phone as main keeps sharing with its screen off.',
                    style: t.textTheme.bodySmall),
                if (sync.lastError != null) ...[const SizedBox(height: 8), Banner2(sync.lastError!)],
                // What the main holds back from this device (docs/08 C): kept
                // here too until it is fixed on the main.
                if (AppScope.of(context).syncProblems.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Not taken in by the main device', style: t.textTheme.titleSmall?.copyWith(color: t.colorScheme.error)),
                  for (final p in AppScope.of(context).syncProblems)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('• ${p.docNo.isEmpty ? p.kind : p.docNo}: ${p.error}', style: t.textTheme.bodySmall),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    'They wait on the main device under "Needs attention": fix the cause there (for example count the stock) and tap Try again. Bill numbers stay the same.',
                    style: t.textTheme.bodySmall,
                  ),
                ] else if (sync.lastProblems.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Banner2('The main device could not add: ${sync.lastProblems.join('; ')}. It keeps them under "Needs attention".'),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: sync.busy ? null : () => run(sync.syncNow, 'Synced'),
          icon: const Icon(Icons.sync),
          label: const Text('Sync now'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: sync.busy
              ? null
              : () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Make this device the main one?'),
                      content: const Text(
                        'The current main device must be on the same Wi-Fi with Rieki open. It sends this device the '
                        'whole book and becomes a helper. Bill series stay as they are.',
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Make main')),
                      ],
                    ),
                  );
                  if (ok == true) await run(sync.makeThisMain, 'This device is now the main device');
                },
          icon: const Icon(Icons.star_outline),
          label: const Text('Make this device main'),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () async {
            // Entries not yet on the main device never reach it after this.
            final waiting = (await sync.store().sync.pending()).length;
            if (!context.mounted) return;
            final choice = await showDialog<String>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Stop syncing?'),
                content: Text(
                  waiting == 0
                      ? 'Everything here has reached the main device. This device keeps its copy of the book and '
                            'works on its own. You can pair it again later.'
                      : '$waiting ${waiting == 1 ? 'entry has' : 'entries have'} not reached the main device yet '
                            '(bills, counts or changes made here). If you stop now, they will never reach the main '
                            'book. Sync first, then stop.',
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
                  if (waiting > 0) ...[
                    TextButton(
                      onPressed: () => Navigator.pop(c, 'leave'),
                      child: Text('Stop anyway', style: TextStyle(color: Theme.of(c).colorScheme.error)),
                    ),
                    FilledButton(onPressed: () => Navigator.pop(c, 'sync'), child: const Text('Sync first')),
                  ] else
                    FilledButton(onPressed: () => Navigator.pop(c, 'leave'), child: const Text('Stop syncing')),
                ],
              ),
            );
            if (choice == 'sync') await run(sync.syncNow, 'Synced. Now you can stop syncing safely.');
            if (choice == 'leave') await sync.leave();
          },
          icon: const Icon(Icons.link_off),
          label: const Text('Stop syncing on this device'),
        ),
      ],
    );
  }
}

/// The QR code a new device scans. Valid for 10 minutes, one use.
class _OfferDialog extends StatefulWidget {
  final SyncController sync;
  const _OfferDialog({required this.sync});
  @override
  State<_OfferDialog> createState() => _OfferDialogState();
}

class _OfferDialogState extends State<_OfferDialog> {
  PairingOffer? offer;
  String? error;
  bool sending = false;
  String? sent;

  /// The other device shows a [JoinRequest] QR: send it this offer.
  Future<void> _scanComputer() async {
    final text = await scanQr(context);
    if (text == null || !mounted) return;
    final r = JoinRequest.decode(text);
    if (r == null) {
      setState(() => sent = 'That is not a Rieki join code. On the computer: Join a business.');
      return;
    }
    setState(() {
      sending = true;
      sent = 'Sending to ${r.name.isEmpty ? 'the computer' : r.name}…';
    });
    try {
      await SyncClient.sendOffer(r, offer!);
      if (mounted) setState(() => sent = '${r.name.isEmpty ? 'The computer' : r.name} is joining…');
    } catch (e) {
      if (mounted) setState(() => sent = '$e');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }
  late final int before = AppScope.read(context).pairedDevices.length;

  @override
  void initState() {
    super.initState();
    widget.sync.newOffer().then((o) => mounted ? setState(() => offer = o) : null, onError: (Object e) {
      if (mounted) setState(() => error = '$e');
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final joined = offer != null && store.pairedDevices.length > before && store.pairedDevices.length > 1;
    final code = offer?.encode();
    return AlertDialog(
      title: Text(joined ? 'Device added' : 'Scan with the new device'),
      content: SizedBox(
        width: 300,
        child: error != null
            ? Banner2(error!)
            : code == null
            ? const SizedBox(height: 260, child: Center(child: CircularProgressIndicator()))
            : joined
            ? const Text('It is getting the book now. You can close this.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(width: 240, height: 240, child: CustomPaint(painter: _QrPainter(code))),
                  ),
                  const SizedBox(height: 10),
                  Text('Main device at ${offer!.address}', style: Theme.of(context).textTheme.bodySmall),
                  if (hasCamera) ...[
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      onPressed: sending ? null : _scanComputer,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Computer without camera? Scan its code'),
                    ),
                    if (sent != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(sent!)),
                  ],
                  TextButton.icon(
                    onPressed: () => Clipboard.setData(ClipboardData(text: code)),
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy code (for a computer without camera)'),
                  ),
                ],
              ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(joined ? 'Done' : 'Close'))],
    );
  }
}

class _QrPainter extends CustomPainter {
  final String data;
  _QrPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    for (final e in Barcode.qrCode().make(data, width: size.width, height: size.height)) {
      if (e is BarcodeBar && e.black) {
        canvas.drawRect(Rect.fromLTWH(e.left, e.top, e.width, e.height), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}

/// On a computer without a camera: shows this device's join code and waits
/// for the main phone to scan it and send its offer. Pops with the offer.
class _ShowJoinCodeDialog extends StatefulWidget {
  const _ShowJoinCodeDialog();
  @override
  State<_ShowJoinCodeDialog> createState() => _ShowJoinCodeDialogState();
}

class _ShowJoinCodeDialogState extends State<_ShowJoinCodeDialog> {
  final listener = JoinListener();
  JoinRequest? request;
  String? error;

  @override
  void initState() {
    super.initState();
    listener.start(defaultDeviceName()).then(
      (r) {
        if (mounted) setState(() => request = r);
        listener.offer.then((o) {
          if (mounted) Navigator.pop(context, o);
        });
      },
      onError: (Object e) {
        if (mounted) setState(() => error = '$e');
      },
    );
  }

  @override
  void dispose() {
    listener.stop();
    super.dispose();
  }

  /// The old way: a picture or the pasted code of the main device's QR.
  Future<void> _readMainCode() async {
    final text = await scanQr(context);
    if (text == null || !mounted) return;
    final o = PairingOffer.decode(text);
    if (o == null) {
      setState(() => error = 'That is not a Rieki pairing code. On the main device: Settings → Devices → Add a device.');
      return;
    }
    Navigator.pop(context, o);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final code = request?.encode();
    return AlertDialog(
      title: const Text('Join a business'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null) ...[Banner2(error!), const SizedBox(height: 12)],
            if (code == null && error == null)
              const SizedBox(height: 260, child: Center(child: CircularProgressIndicator()))
            else if (code != null) ...[
              Text('On the main phone: Settings → Devices → Add a device → "Computer without camera? Scan its code".',
                  style: t.textTheme.bodyMedium),
              const SizedBox(height: 12),
              Center(
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(width: 240, height: 240, child: CustomPaint(painter: _QrPainter(code))),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Waiting for the main phone… Both must be on the same Wi-Fi.', style: t.textTheme.bodySmall)),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _readMainCode, child: const Text('Use the main device\'s code instead')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      ],
    );
  }
}
