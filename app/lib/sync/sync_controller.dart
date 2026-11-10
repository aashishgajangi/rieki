import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../data/backup_service.dart';
import '../data/db.dart';
import '../data/store.dart';
import 'link.dart';

/// Swaps the open book for another file (the app host does this).
typedef BookSwap = Future<void> Function(File book, DeviceRow me);

/// Keeps a business's devices in step over Wi-Fi (docs/07-sync-design.md).
/// Main device: serves the link while Rieki is open. Helper: syncs on start,
/// every two minutes, and when asked.
class SyncController extends ChangeNotifier {
  final RiekiStore Function() store;
  final BookSwap swapBook;
  /// Off in tests: no timer, no sync on its own.
  final bool auto;
  SyncController({required this.store, required this.swapBook, this.auto = true});

  late final SyncServer server = SyncServer(store: store, onBecameHelper: (_) => _becameHelper());
  Timer? _timer;
  bool busy = false;
  DateTime? lastSync;
  String? lastError;
  List<String> lastProblems = const [];

  static const every = Duration(minutes: 2);

  DeviceRow? get me => store().device;
  bool get isHelper => me?.role == DeviceRole.helper;
  bool get paired => me?.pairingId != null;

  /// Call when the app starts and after the book was swapped. [syncFirst]:
  /// a helper syncs right away — not after a swap, which *was* a sync
  /// (doing so looped: sync → swap → attach → sync…, the screen kept reloading).
  Future<void> attach({bool syncFirst = true}) async {
    final s = store();
    while (!s.ready || s.device == null) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!identical(s, store())) return; // swapped again meanwhile
    }
    _timer?.cancel();
    if (isHelper) {
      await server.stop();
      if (auto) {
        _timer = Timer.periodic(every, (_) => syncNow(quiet: true));
        if (syncFirst) unawaited(syncNow(quiet: true));
      }
    } else if (paired) {
      await server.start();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    server.stop();
    super.dispose();
  }

  Future<String?> _myKey(RiekiStore s) async =>
      (await (s.db.select(s.db.pairedDevices)..where((d) => d.deviceId.equals(s.device!.deviceId))).getSingleOrNull())?.key;

  /// Helper: send the outbox, take in the main book. Errors are kept in
  /// [lastError] (quiet runs don't throw).
  Future<void> syncNow({bool quiet = false}) => _exchange(handover: false, quiet: quiet);

  /// Helper: become the main device. The current main must be on the same
  /// Wi-Fi with Rieki open; it takes in this device's records first, hands
  /// over its book, and becomes a helper only once this device confirms.
  Future<void> makeThisMain() => _exchange(handover: true, quiet: false);

  Future<void> _exchange({required bool handover, required bool quiet}) async {
    if (busy || !isHelper) return;
    busy = true;
    lastError = null;
    notifyListeners();
    final s = store();
    final me = s.device!;
    s.sync.paused = true;
    var swapped = false;
    try {
      final key = await _myKey(s);
      if (key == null) throw SyncLinkError('This device is not paired. Pair it again from the main device.');
      final outbox = await s.sync.prepare();
      final lastId = outbox.isEmpty ? 0 : outbox.map((o) => o.id).reduce((a, b) => a > b ? a : b);
      var address = me.mainAddress;
      Future<SyncReply> send() =>
          SyncClient.sync(address, deviceId: me.deviceId, key: key, outbox: outbox, handover: handover);
      SyncReply reply;
      try {
        reply = await send();
      } on NotMain catch (e) {
        address = e.address.isNotEmpty ? e.address : (await SyncClient.discover(me.pairingId ?? '') ?? address);
        reply = await send();
      } on SyncLinkError {
        final found = me.pairingId == null ? null : await SyncClient.discover(me.pairingId!);
        if (found == null || found == address) rethrow;
        address = found;
        reply = await send();
      }
      // Row changes (items, recipes…) made during the exchange would be lost
      // with the old book: if any, keep this book and sync again shortly.
      final now = await s.sync.pending();
      if (now.any((o) => o.id > lastId)) throw SyncLinkError('Something changed while syncing — syncing again shortly.');

      final file = File('${Directory.systemTemp.path}/rieki-sync-${DateTime.now().microsecondsSinceEpoch}.sqlite');
      await file.writeAsBytes(reply.book, flush: true);
      var next = me.copyWith(mainAddress: address);
      if (handover) {
        await server.start();
        Future<Map<String, Object?>> confirm() =>
            SyncClient.call(address, '/handover/confirm', deviceId: me.deviceId, key: key, body: {'port': server.port});
        Map<String, Object?> ok;
        try {
          ok = await confirm();
        } on SyncLinkError {
          ok = await confirm(); // once more: the answer may have been lost
        }
        if (ok['ok'] != true) {
          await server.stop();
          throw SyncLinkError('The main device did not hand over. Nothing changed — try again.');
        }
        next = me.copyWith(role: DeviceRole.main, mainAddress: '');
      }
      // A normal sync loads the main's book into the open one (screens stay
      // put); a hand-over, or another app version, swaps the file.
      if (!handover && await s.sync.takeInPlace(file, address)) {
        await file.delete();
      } else {
        await swapBook(file, next);
        swapped = true;
      }
      lastSync = DateTime.now();
      lastProblems = reply.problems;
    } catch (e) {
      lastError = '$e';
      if (!quiet) rethrow;
    } finally {
      if (!swapped) s.sync.paused = false;
      busy = false;
      notifyListeners();
      if (swapped) unawaited(attach(syncFirst: false));
    }
  }

  /// Joins the business whose main device shows [offer]. This device's own
  /// book is replaced by the main book (a safety copy is kept first).
  Future<void> join(PairingOffer offer, {required String name, bool safetyCopy = true}) async {
    final s = store();
    final me = s.device!;
    if (safetyCopy) await BackupService(s.db).safetyCopy();
    final reply = await SyncClient.pair(offer, deviceId: me.deviceId, name: name);
    await s.db.into(s.db.pairedDevices).insertOnConflictUpdate(
      PairedDevicesCompanion.insert(deviceId: me.deviceId, name: name, seriesCode: reply.series, key: reply.key),
    );
    await s.db.update(s.db.thisDevice).write(
      ThisDeviceCompanion(
        name: Value(name),
        role: const Value(DeviceRole.helper),
        seriesCode: Value(reply.series),
        pairingId: Value(reply.pairingId),
        mainAddress: Value(offer.address),
      ),
    );
    await s.db.syncTriggers(helper: true);
    while (store().device?.role != DeviceRole.helper) {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
    await syncNow();
  }

  /// Main device: show a QR code for a new device.
  Future<PairingOffer> newOffer() => server.newOffer();

  /// Main device: a device stops syncing (it is told when it next tries).
  Future<void> unpair(String deviceId) async {
    final s = store();
    await (s.db.delete(s.db.pairedDevices)..where((d) => d.deviceId.equals(deviceId))).go();
    notifyListeners();
  }

  /// Helper: stop syncing and use this device on its own (it keeps its
  /// copy of the book and its bill series).
  Future<void> leave() async {
    final s = store();
    _timer?.cancel();
    await s.db.update(s.db.thisDevice).write(
      const ThisDeviceCompanion(role: Value(DeviceRole.main), pairingId: Value(null), mainAddress: Value('')),
    );
    await s.db.syncTriggers(helper: false);
    await s.db.delete(s.db.outbox).go();
    // On its own now: forget the other devices (they were the old main's).
    await (s.db.delete(s.db.pairedDevices)..where((d) => d.deviceId.isNotValue(s.device!.deviceId))).go();
    lastError = null;
    notifyListeners();
  }

  /// Another device took over as main: record from now on, and catch up.
  Future<void> _becameHelper() async {
    await server.stop();
    await store().db.syncTriggers(helper: true);
    await attach();
  }
}
