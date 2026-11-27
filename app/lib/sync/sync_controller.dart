import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show TableUpdateQuery, UpdateKind, Value;
import 'package:flutter/foundation.dart';

import '../data/backup_service.dart';
import '../data/db.dart';
import '../data/store.dart';
import '../data/sync_service.dart' show SyncChanged;
import 'keep_alive.dart';
import 'link.dart';

/// Swaps the open book for another file (the app host does this).
typedef BookSwap = Future<void> Function(File book, DeviceRow me);

/// Keeps a business's devices in step over Wi-Fi (docs/07-sync-design.md).
/// Main device: serves the link while Rieki is open. Helper: syncs on start,
/// a moment after each entry made here, as soon as the main book changes
/// (it keeps one `/wait` call open to the main), every two minutes as a
/// fallback, and when asked.
class SyncController extends ChangeNotifier {
  final RiekiStore Function() store;
  final BookSwap swapBook;
  /// Off in tests: no timer, no sync on its own.
  final bool auto;
  SyncController({required this.store, required this.swapBook, this.auto = true});

  late final SyncServer server = SyncServer(store: store, onBecameHelper: (_) => _becameHelper());
  Timer? _timer;
  Timer? _soon;
  StreamSubscription<Object?>? _outboxSub;
  int _watchGen = 0;

  /// The main book's change token this device last took in.
  String? _mainVersion;

  /// After an entry here, wait this long for more before syncing.
  static const afterEntry = Duration(seconds: 2);
  bool busy = false;
  DateTime? lastSync;

  /// The main device's name, from its last answer ('' until then).
  String mainName = '';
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
    _stopAuto();
    if (isHelper) {
      await server.stop();
      if (auto) {
        _timer = Timer.periodic(every, (_) => syncNow(quiet: true));
        if (syncFirst) unawaited(syncNow(quiet: true));
        // An entry made here goes to the main a moment later.
        _outboxSub = s.db
            .tableUpdates(TableUpdateQuery.onTable(s.db.outbox, limitUpdateKind: UpdateKind.insert))
            .listen((_) => _syncSoon());
        unawaited(_watch(++_watchGen));
      }
    } else if (paired) {
      await server.start();
      // The main itself: a generic name ("Phone", "Main device") becomes its model.
      final m = SyncKeepAlive.model;
      final mine = s.pairedDevices.where((d) => d.deviceId == s.device?.deviceId).firstOrNull;
      if (m != null && m.isNotEmpty && mine != null && isGenericDeviceName(mine.name)) {
        await (s.db.update(s.db.pairedDevices)..where((d) => d.deviceId.equals(mine.deviceId)))
            .write(PairedDevicesCompanion(name: Value(m)));
      }
    }
    // The main phone keeps answering with the screen off (docs/07).
    if (auto) {
      await SyncKeepAlive.set(
        !isHelper && paired && s.pairedDevices.length > 1,
        business: s.business?.name ?? '',
        devices: [for (final d in s.pairedDevices) if (d.deviceId != s.device?.deviceId) d.name],
      );
    }
    notifyListeners();
  }

  void _stopAuto() {
    _timer?.cancel();
    _soon?.cancel();
    _outboxSub?.cancel();
    _outboxSub = null;
    _watchGen++; // ends a running _watch
  }

  void _syncSoon() {
    _soon?.cancel();
    _soon = Timer(afterEntry, () async {
      if (busy) return _syncSoon(); // a sync is running: right after it
      if ((await store().sync.pending()).isNotEmpty) await syncNow(quiet: true);
    });
  }

  /// Keeps one `/wait` call open to the main device; when the main book has
  /// changed, syncs. Stops when [gen] is no longer current.
  Future<void> _watch(int gen) async {
    while (gen == _watchGen && isHelper) {
      try {
        final s = store();
        final me = s.device!;
        final key = await _myKey(s);
        if (key == null) return;
        final v = await SyncClient.wait(me.mainAddress, deviceId: me.deviceId, key: key, version: _mainVersion);
        if (gen != _watchGen) return;
        if (v == null) return; // an older main without `/wait`: the timer syncs
        if (v != _mainVersion) {
          await syncNow(quiet: true);
          // Could not sync (main busy, away…): don't ask again at once.
          if (lastError != null) await Future<void>.delayed(const Duration(seconds: 10));
        }
      } catch (_) {
        // Main not reachable now (closed, other Wi-Fi, older Rieki): the
        // 2-minute sync finds it again; try waiting again a little later.
        await Future<void>.delayed(const Duration(seconds: 15));
      }
    }
  }

  @override
  void dispose() {
    _stopAuto();
    if (auto) SyncKeepAlive.set(false);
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
    // Only a hand-over stops saving here; a normal sync checks for entries
    // saved meanwhile when it takes in the book (takeInPlace).
    if (handover) s.sync.paused = true;
    var swapped = false;
    try {
      final key = await _myKey(s);
      if (key == null) throw SyncLinkError('This device is not paired. Pair it again from the main device.');
      final outbox = await s.sync.prepare();
      final lastId = outbox.isEmpty ? 0 : outbox.map((o) => o.id).reduce((a, b) => a > b ? a : b);
      var address = me.mainAddress;
      Future<SyncReply> send() =>
          SyncClient.sync(
            address,
            deviceId: me.deviceId,
            key: key,
            outbox: outbox,
            handover: handover,
            have: handover ? null : _mainVersion,
          );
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
      // Entries saved here during the exchange would be lost with the old
      // book: keep this book and sync again in a moment (nothing lost; the
      // main skips what it already took in). Checked again inside the
      // take-in itself.
      final now = await s.sync.pending();
      if (now.any((o) => o.id > lastId)) {
        if (handover) throw SyncLinkError('Something changed while handing over. Nothing changed — try again.');
        throw SyncChanged();
      }
      // Per-entry confirmation (docs/08 C): every entry sent must be taken in
      // or held by the main; otherwise keep everything here and try again.
      if (reply.taken != null) {
        final accounted = {...reply.taken!, for (final h in reply.held) h['uid']};
        if (outbox.any((o) => !accounted.contains(o.uid))) {
          throw SyncLinkError('The main device did not confirm every entry. Nothing changed here — syncing again.');
        }
      }
      if (reply.same && !handover) {
        // Nothing new either way: no book to take in.
        lastSync = DateTime.now();
        lastProblems = reply.problems;
        _mainVersion = reply.version;
        if (reply.mainName.isNotEmpty) mainName = reply.mainName;
        if (reply.taken != null) await s.sync.setHeld(reply.held);
        return;
      }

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
      if (!handover && await s.sync.takeInPlace(file, address, sentUpTo: lastId)) {
        await file.delete();
        if (reply.taken != null) await s.sync.setHeld(reply.held);
      } else {
        await swapBook(file, next);
        swapped = true;
      }
      lastSync = DateTime.now();
      lastProblems = reply.problems;
      _mainVersion = reply.version;
      if (reply.mainName.isNotEmpty) mainName = reply.mainName;
    } on SyncChanged {
      // Not a failure: what was saved goes with the next sync, right away.
      lastError = null;
      if (auto) _syncSoon();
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
  Future<PairingOffer> newOffer() async {
    // A device is about to join: keep answering it with the screen off.
    if (auto) await SyncKeepAlive.set(true, business: store().business?.name ?? '');
    return server.newOffer();
  }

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
    _stopAuto();
    if (auto) await SyncKeepAlive.set(false);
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
