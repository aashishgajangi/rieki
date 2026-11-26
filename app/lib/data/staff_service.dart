import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:pointycastle/export.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'store.dart';

/// PINs are never kept, only PBKDF2-SHA256 of the PIN with a random salt per
/// person (docs/09). Slow on purpose: guessing 4 digits takes real time.
const _pinRounds = 20000;

String newPinSalt() {
  final r = Random.secure();
  return base64.encode([for (var i = 0; i < 16; i++) r.nextInt(256)]);
}

String hashPin(String pin, String salt) {
  final k = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))..init(Pbkdf2Parameters(base64.decode(salt), _pinRounds, 32));
  return base64.encode(k.process(Uint8List.fromList(utf8.encode(pin))));
}

/// Settings → Team (docs/09, Rieki Pro): people, PINs, approvals.
class StaffService {
  final RiekiStore store;
  StaffService(this.store);
  AppDatabase get db => store.db;

  final _guards = <int, PinGuard>{};
  PinGuard guardFor(int staffId) => _guards[staffId] ??= PinGuard();

  /// Adds a person. The first one added must be the owner.
  Future<int> add({required String name, required Role role, required String pin, Set<Right>? rights}) async {
    final problem = pinProblem(pin);
    if (problem != null) throw ArgumentError(problem);
    // From the database itself: the live list refreshes a moment later.
    final active = await (db.select(db.staff)..where((s) => s.active.equals(true))).get();
    if (active.isEmpty && role != Role.owner) throw ArgumentError('Set the owner\'s PIN first');
    if (role == Role.owner && active.any((s) => s.role == Role.owner)) throw ArgumentError('There is already an owner');
    if (active.any((s) => s.name.toLowerCase() == name.trim().toLowerCase())) throw ArgumentError('${name.trim()} is already on the team');
    final salt = newPinSalt();
    return db.into(db.staff).insert(
      StaffCompanion.insert(
        name: name.trim(),
        role: role,
        rights: rightsToText(rights ?? roleRights(role)),
        pinHash: hashPin(pin, salt),
        pinSalt: salt,
      ),
    );
  }

  Future<void> update(StaffRow s, {String? name, Role? role, Set<Right>? rights, bool? active, String? pin}) async {
    if (s.role == Role.owner && (active == false || (role != null && role != Role.owner))) {
      throw ArgumentError('The owner stays the owner');
    }
    String? salt;
    if (pin != null) {
      final problem = pinProblem(pin);
      if (problem != null) throw ArgumentError(problem);
      salt = newPinSalt();
    }
    await (db.update(db.staff)..where((x) => x.id.equals(s.id))).write(
      StaffCompanion(
        name: name == null ? const Value.absent() : Value(name.trim()),
        role: role == null ? const Value.absent() : Value(role),
        rights: rights == null ? const Value.absent() : Value(rightsToText(rights)),
        active: active == null ? const Value.absent() : Value(active),
        pinSalt: salt == null ? const Value.absent() : Value(salt),
        pinHash: salt == null ? const Value.absent() : Value(hashPin(pin!, salt)),
      ),
    );
  }

  /// Checks [pin] for [s]. Null when right; otherwise what to tell them
  /// (wrong, or how long to wait after 5 wrong tries).
  String? checkPin(StaffRow s, String pin, {DateTime? now}) {
    final t = now ?? DateTime.now();
    final g = guardFor(s.id);
    final wait = g.waitLeft(t);
    if (wait > Duration.zero) return 'Too many wrong PINs — wait ${wait.inSeconds + 1} seconds';
    if (hashPin(pin, s.pinSalt) == s.pinHash) {
      g.right();
      return null;
    }
    g.wrong(t);
    final w2 = g.waitLeft(t);
    return w2 > Duration.zero ? 'Wrong PIN — wait a minute before trying again' : 'Wrong PIN';
  }

  /// "Ask the owner": [by] allowed [right] once for the person logged in.
  Future<void> approve(Right right, StaffRow by, {String detail = ''}) => db.into(db.approvals).insert(
    ApprovalsCompanion.insert(
      at: DateTime.now(),
      rightName: right.name,
      forStaff: store.currentStaff?.uid ?? '',
      byStaff: by.uid ?? '',
      detail: Value(detail),
      madeOn: Value(store.device?.deviceId),
    ),
  );
}
