import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show TableUpdateQuery, UpdateKind, Value;
import 'package:flutter/foundation.dart';

import '../data/backup_service.dart';
import '../data/db.dart';
import '../data/store.dart';
import '../data/sync_service.dart' show SyncChanged;
import 'cloud.dart';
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

  /// Where this company's cloud settings are kept (null: no cloud, as in
  /// most tests). See docs/10-cloud.md.
  final Future<File> Function()? cloudFile;
  SyncController({required this.store, required this.swapBook, this.auto = true, this.cloudFile, CloudClient? cloudClient})
    : cloud = CloudLink(store: store, file: cloudFile ?? (() async => File('')), client: cloudClient);

  late final SyncServer server = SyncServer(store: store, onBecameHelper: (_) => _becameHelper())
    ..cloudFor = (id, has) async {
      if (cloudFile == null) return null;
      try {
        return await cloud.forDevice(id, has);
      } catch (e) {
        cloudError = 'Could not give a device its cloud key: $e';
        notifyListeners();
        rethrow;
      }
    };

  /// The cloud path (docs/10-cloud.md); [CloudLink.on] once turned on.
  final CloudLink cloud;
  StreamSubscription<Object?>? _bookSub;
  Timer? _publishTimer;
  bool _cloudBusy = false;

  /// The cloud's last problem (null: fine).
  String? cloudError;

  /// Helper: entries are in the cloud, waiting for the main device.
  bool cloudWaiting = false;

  /// Helper: when the last sync went through the cloud (the main was not on
  /// this Wi-Fi). For a while after, syncs go straight to the cloud.
  DateTime? viaCloudAt;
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
    if (cloudFile != null) await cloud.load();
    cloud.stamp = server.nextStamp;
    final st0 = cloud.state;
    if (st0 != null && st0.book > server.lastStamp) server.lastStamp = st0.book;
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
    if (auto && cloud.on) {
      if (!isHelper) {
        // The book goes to the cloud a moment after each change.
        _bookSub = s.db.tableUpdates(TableUpdateQuery.any()).listen((u) {
          if (u.any((t) => !const {'paired_devices', 'this_device'}.contains(t.table))) _publishSoon();
        });
        if (cloud.state!.dirty || cloud.state!.book == 0) _publishSoon(const Duration(seconds: 1));
      }
      unawaited(_cloudWatch(_watchGen));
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
    _bookSub?.cancel();
    _bookSub = null;
    _publishTimer?.cancel();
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

  /// Keeps one `/v1/wait` call open to the cloud. Main: takes in what
  /// helpers left there. Helper: syncs (through the cloud when the main is
  /// not on this Wi-Fi). Stops when [gen] is no longer current.
  Future<void> _cloudWatch(int gen) async {
    if (_cloudGen == gen) return; // already waiting
    _cloudGen = gen;
    try {
      await _cloudWait(gen);
    } finally {
      if (_cloudGen == gen) _cloudGen = -1;
    }
  }

  int _cloudGen = -1;

  Future<void> _cloudWait(int gen) async {
    var first = true;
    while (gen == _watchGen && cloud.on) {
      try {
        final changed = await cloud.wait();
        if (gen != _watchGen) return;
        if (changed || first) {
          first = false;
          if (isHelper) {
            if (!busy) await syncNow(quiet: true);
          } else {
            await cloudTakeIn();
          }
        }
        if (cloudError != null) {
          cloudError = null;
          notifyListeners();
        }
      } catch (e) {
        if (gen != _watchGen) return;
        cloudError = '$e';
        notifyListeners();
        await Future<void>.delayed(const Duration(seconds: 20));
      }
    }
  }

  /// Main: takes in the entries helpers left in the cloud.
  Future<int> cloudTakeIn() async {
    if (!cloud.on || isHelper) return 0;
    final n = await server.serial(cloud.takeIn);
    lastSync = DateTime.now();
    notifyListeners();
    return n;
  }

  void _publishSoon([Duration after = const Duration(seconds: 5)]) {
    final st = cloud.state;
    if (st == null) return;
    if (!st.dirty) {
      st.dirty = true;
      unawaited(cloud.save());
    }
    // A busy shop changes the book every few seconds: the first change sets
    // the time, later ones don't push it back (a copy at most [after] old).
    if (_publishTimer?.isActive ?? false) return;
    _publishTimer = Timer(after, cloudPublish);
  }

  /// Main: sends a sealed copy of the book to the cloud now.
  Future<void> cloudPublish() async {
    if (!cloud.on || isHelper) return;
    if (_cloudBusy) return _publishSoon();
    _cloudBusy = true;
    try {
      // In turn with Wi-Fi requests and taking in (one stamp order).
      await server.serial(cloud.publish);
      cloudError = null;
    } catch (e) {
      cloudError = '$e';
      _publishTimer = Timer(const Duration(minutes: 1), cloudPublish);
    } finally {
      _cloudBusy = false;
      notifyListeners();
    }
  }

  /// Main: turns the cloud on with the owner's login. Returns the recovery
  /// code, to show once.
  Future<String> turnOnCloud(String idToken) async {
    final s = store();
    final code = await cloud.turnOn(idToken, name: s.pairedDevices.where((d) => d.deviceId == s.device?.deviceId).firstOrNull?.name ?? s.device?.name ?? '');
    await cloud.publish();
    await attach(syncFirst: false);
    return code;
  }

  /// This device stops using the cloud (helpers are told at their next
  /// Wi-Fi sync).
  Future<void> turnOffCloud() async {
    await cloud.forget();
    await attach(syncFirst: false);
  }

  /// New phone: opens the cloud copy of [business] with the recovery code
  /// and makes this device its main.
  Future<void> restoreFromCloud(String idToken, String business, String code, {bool safetyCopy = true}) async {
    final s = store();
    final f = await cloud.restore(idToken, business, code);
    // Opened with the code: keep this device's own book before replacing it.
    if (safetyCopy) await BackupService(s.db).safetyCopy();
    final pairing = _pairingIdIn(f);
    await swapBook(f, s.device!.copyWith(role: DeviceRole.main, mainAddress: '', seriesCode: '', pairingId: Value(pairing)));
    await attach(syncFirst: false);
  }

  static String? _pairingIdIn(File book) {
    try {
      return CloudLink.readOne(book, 'SELECT pairing_id FROM this_device WHERE id = 1') as String?;
    } catch (_) {
      return null;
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
      // Away from the shop Wi-Fi a moment ago: straight to the cloud (the
      // 2-minute sync tries Wi-Fi again).
      if (!handover && cloud.on && viaCloudAt != null && DateTime.now().difference(viaCloudAt!) < const Duration(seconds: 90)) {
        swapped = await _cloudRound();
        return;
      }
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
            cloud: cloud.state?.business,
          );
      SyncReply reply;
      try {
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
      } on SyncLinkError {
        // The main is not on this Wi-Fi: through the cloud, if it is on.
        if (handover || !cloud.on) rethrow;
        swapped = await _cloudRound();
        return;
      }
      viaCloudAt = null;
      if (cloudFile != null && await cloud.adopt(reply.cloud) && auto) {
        unawaited(_cloudWatch(_watchGen));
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
      // The cloud must not hand this device an older copy than this one.
      if (!handover) await cloud.tookOverWifi(reply.at);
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

  /// Helper: one sync through the cloud. True when the book file was swapped.
  Future<bool> _cloudRound() async {
    final r = await cloud.helperRound(swapBook);
    viaCloudAt = DateTime.now();
    cloudWaiting = r == CloudRound.waiting;
    if (r != CloudRound.waiting) lastSync = DateTime.now();
    return r == CloudRound.swapped;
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
    try {
      await cloud.removeDevice(deviceId);
    } catch (e) {
      cloudError = '$e';
    }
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
    if (cloud.on) await cloud.forget();
    lastError = null;
    notifyListeners();
  }

  /// Another device took over as main: record from now on, and catch up.
  Future<void> _becameHelper() async {
    final to = server.handedTo;
    if (to != null && cloud.on) {
      try {
        await cloud.handOver(to);
      } catch (e) {
        cloudError = '$e';
      }
    }
    await server.stop();
    await store().db.syncTriggers(helper: true);
    await attach();
  }
}
