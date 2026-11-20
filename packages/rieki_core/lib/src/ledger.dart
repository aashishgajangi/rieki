import 'num.dart';

/// docs/03-costing-rules.md R3 — append-only stock ledger with batch actual
/// cost (FEFO for expiry-tracked lots, FIFO otherwise).
enum MovementType {
  purchase,
  productionIn,
  consumption,
  sale,
  wastage,
  adjustmentIn,
  adjustmentOut,
  returnIn,
  returnOut,
  reversal,

  /// Stock already on the shelf when the business starts using Rieki.
  /// A known cost (like a purchase) but never income or loss. Stored by
  /// name — always append new values at the end.
  opening,

  /// The item's stock unit changed (docs R26): each open lot leaves in the
  /// old unit and comes back in the new one, at the same value.
  unitChangeOut,
  unitChangeIn,
}

bool _isInbound(MovementType t) => const {
      MovementType.purchase,
      MovementType.productionIn,
      MovementType.adjustmentIn,
      MovementType.returnIn,
      MovementType.opening,
      MovementType.unitChangeIn,
    }.contains(t);

class Lot {
  final String id;
  final String itemId;
  final DateTime receivedAt;
  final DateTime? expiry;
  final Rational qty;
  final Rational value;
  Rational remainingQty;
  Rational remainingValue;

  Lot({
    required this.id,
    required this.itemId,
    required this.receivedAt,
    required this.qty,
    required this.value,
    this.expiry,
  })  : remainingQty = qty,
        remainingValue = value;

  Rational get unitCost => value / qty;
}

class StockMovement {
  final int seq;
  final String itemId;
  final String? lotId;
  final MovementType type;

  /// Signed quantity in stock unit (+in, −out).
  final Rational qty;

  /// Signed value (+in, −out), 6 dp.
  final Rational value;
  final DateTime at;
  final String? ref;

  /// True when costed at last known cost because stock went negative.
  final bool estimated;

  /// For reversals: the movement being reversed.
  final int? reverses;

  StockMovement({
    required this.seq,
    required this.itemId,
    required this.lotId,
    required this.type,
    required this.qty,
    required this.value,
    required this.at,
    this.ref,
    this.estimated = false,
    this.reverses,
  });
}

class InsufficientStock implements Exception {
  final String itemId;
  final Rational requested;
  final Rational available;
  InsufficientStock(this.itemId, this.requested, this.available);
  @override
  String toString() =>
      'InsufficientStock: $itemId requested ${fixed(requested, 3)}, '
      'available ${fixed(available, 3)}';
}

class IssueResult {
  final List<StockMovement> movements;
  IssueResult(this.movements);

  /// Positive cost of the issued quantity.
  Rational get cost => -sumOf(movements.map((m) => m.value));
  bool get estimated => movements.any((m) => m.estimated);
}

/// Static facts about a lot that are not in its movements.
class LotInfo {
  final String id;
  final String itemId;
  final DateTime receivedAt;
  final DateTime? expiry;
  const LotInfo({required this.id, required this.itemId, required this.receivedAt, this.expiry});
}

/// In-memory ledger. The database layer persists movements and lots and
/// rebuilds this by replaying movements in order ([Inventory.replay]).
class Inventory {
  Inventory();

  /// Rebuilds balances from saved history. Movements are applied in [seq]
  /// order exactly as recorded (no re-picking of lots), so the result is
  /// identical to the state when they were first posted.
  factory Inventory.replay(Iterable<LotInfo> lots, Iterable<StockMovement> movements) {
    final inv = Inventory();
    final info = {for (final l in lots) l.id: l};
    final sorted = movements.toList()..sort((a, b) => a.seq.compareTo(b.seq));
    for (final m in sorted) {
      inv._apply(m, info);
    }
    return inv;
  }

  void _apply(StockMovement m, Map<String, LotInfo> info) {
    if (m.seq > _seq) _seq = m.seq;
    _movements.add(m);
    if (m.type != MovementType.reversal && _isInbound(m.type)) {
      final li = info[m.lotId] ?? (throw StateError('lot ${m.lotId} missing for movement #${m.seq}'));
      final lot = Lot(
          id: li.id, itemId: m.itemId, receivedAt: li.receivedAt, expiry: li.expiry, qty: m.qty, value: m.value);
      _lots.putIfAbsent(m.itemId, () => []).add(lot);
      _settleNegative(m.itemId, lot);
      return;
    }
    if (m.lotId == null) {
      // estimated (negative stock) issue, or its reversal
      _negativeQty[m.itemId] = _negative(m.itemId) - m.qty;
      return;
    }
    final lot = _lots[m.itemId]!.firstWhere((l) => l.id == m.lotId);
    lot.remainingQty += m.qty;
    lot.remainingValue += m.value;
  }

  final Map<String, List<Lot>> _lots = {};
  final List<StockMovement> _movements = [];
  int _seq = 0;
  int _lotSeq = 0;

  List<StockMovement> get movements => List.unmodifiable(_movements);

  /// Highest sequence number used so far.
  int get lastSeq => _seq;

  List<Lot> lotsOf(String itemId) =>
      List.unmodifiable(_lots[itemId] ?? const <Lot>[]);

  Rational onHand(String itemId) =>
      sumOf((_lots[itemId] ?? const <Lot>[]).map((l) => l.remainingQty)) -
      _negative(itemId);

  Rational onHandValue(String itemId) =>
      sumOf((_lots[itemId] ?? const <Lot>[]).map((l) => l.remainingValue));

  final Map<String, Rational> _negativeQty = {};
  Rational _negative(String itemId) => _negativeQty[itemId] ?? zero;

  /// Weighted average of on-hand lots, or null when nothing is on hand.
  Rational? averageCost(String itemId) {
    final q = sumOf((_lots[itemId] ?? const <Lot>[]).map((l) => l.remainingQty));
    if (q <= zero) return null;
    return onHandValue(itemId) / q;
  }

  /// Unit cost of the latest purchase or production receipt that has not
  /// been reversed (docs R4). Derived from history, so a reversed (wrong)
  /// bill never leaves its price behind.
  Rational? lastUnitCost(String itemId) {
    final reversed = {for (final m in _movements) if (m.reverses != null) m.reverses};
    for (var i = _movements.length - 1; i >= 0; i--) {
      final m = _movements[i];
      if (m.itemId != itemId || reversed.contains(m.seq)) continue;
      // Earlier receipts are in the old unit (docs R26).
      if (m.type == MovementType.unitChangeIn) return m.value / m.qty;
      if (m.type == MovementType.purchase || m.type == MovementType.productionIn || m.type == MovementType.opening) {
        return m.value / m.qty;
      }
    }
    return null;
  }

  /// Records an inbound movement and creates a lot.
  Lot receive({
    required String itemId,
    required Rational qty,
    required Rational value,
    required DateTime at,
    MovementType type = MovementType.purchase,
    String? lotId,
    DateTime? expiry,
    String? ref,
  }) {
    if (!_isInbound(type)) throw ArgumentError('$type is not inbound');
    // Quantities enter the ledger at the stored scale, so what is calculated
    // here is exactly what the database keeps (found by the stress test).
    qty = roundTo(qty, qtyScale);
    if (qty <= zero) throw ArgumentError('qty must be positive');
    if (value < zero) throw ArgumentError('value cannot be negative');
    final v = roundTo(value, unitCostScale);
    final lot = Lot(
      id: lotId ?? 'L${++_lotSeq}',
      itemId: itemId,
      receivedAt: at,
      expiry: expiry,
      qty: qty,
      value: v,
    );
    _lots.putIfAbsent(itemId, () => []).add(lot);
    _movements.add(StockMovement(
      seq: ++_seq,
      itemId: itemId,
      lotId: lot.id,
      type: type,
      qty: qty,
      value: v,
      at: at,
      ref: ref,
    ));
    _settleNegative(itemId, lot);
    return lot;
  }

  void _settleNegative(String itemId, Lot lot) {
    // Settle stock that went negative earlier (only possible when the
    // business enabled negative stock). The quantity is taken from this lot.
    // TODO(M2): post the difference between the estimated cost used then and
    // this lot's actual cost as a cost-correction entry (docs R3).
    final neg = _negative(itemId);
    if (neg > zero) {
      final settle = minR(neg, lot.remainingQty);
      final settleValue = settle == lot.remainingQty
          ? lot.remainingValue
          : roundTo(lot.remainingValue * settle / lot.remainingQty, unitCostScale);
      lot.remainingQty -= settle;
      lot.remainingValue -= settleValue;
      _negativeQty[itemId] = neg - settle;
    }
  }

  /// Lots in picking order: FEFO when any open lot has expiry, else FIFO.
  List<Lot> _pickOrder(String itemId) {
    final open =
        (_lots[itemId] ?? const <Lot>[]).where((l) => l.remainingQty > zero).toList();
    open.sort((a, b) {
      if (a.expiry != null || b.expiry != null) {
        if (a.expiry == null) return 1;
        if (b.expiry == null) return -1;
        final c = a.expiry!.compareTo(b.expiry!);
        if (c != 0) return c;
      }
      return a.receivedAt.compareTo(b.receivedAt);
    });
    return open;
  }

  /// Records an outbound movement, consuming lots.
  IssueResult issue({
    required String itemId,
    required Rational qty,
    required DateTime at,
    MovementType type = MovementType.consumption,
    String? lotId,
    String? ref,
    bool allowNegative = false,
  }) {
    if (_isInbound(type) || type == MovementType.reversal) {
      throw ArgumentError('$type is not outbound');
    }
    qty = roundTo(qty, qtyScale); // see receive()
    if (qty <= zero) throw ArgumentError('qty must be positive');

    final lots = lotId == null
        ? _pickOrder(itemId)
        : _pickOrder(itemId).where((l) => l.id == lotId).toList();
    final available = sumOf(lots.map((l) => l.remainingQty));
    if (available < qty && !allowNegative) {
      throw InsufficientStock(itemId, qty, available);
    }

    final out = <StockMovement>[];
    var left = qty;
    for (final lot in lots) {
      if (left <= zero) break;
      final take = minR(left, lot.remainingQty);
      final Rational cost = take == lot.remainingQty
          ? lot.remainingValue
          : roundTo(lot.remainingValue * take / lot.remainingQty, unitCostScale);
      lot.remainingQty -= take;
      lot.remainingValue -= cost;
      left -= take;
      out.add(StockMovement(
        seq: ++_seq,
        itemId: itemId,
        lotId: lot.id,
        type: type,
        qty: -take,
        value: -cost,
        at: at,
        ref: ref,
      ));
    }
    if (left > zero) {
      final last = lastUnitCost(itemId);
      if (last == null) {
        throw InsufficientStock(itemId, qty, available);
      }
      _negativeQty[itemId] = _negative(itemId) + left;
      out.add(StockMovement(
        seq: ++_seq,
        itemId: itemId,
        lotId: null,
        type: type,
        qty: -left,
        value: -roundTo(left * last, unitCostScale),
        at: at,
        ref: ref,
        estimated: true,
      ));
    }
    _movements.addAll(out);
    return IssueResult(out);
  }

  /// docs R26 — the item's stock unit changed: 1 old unit = [factor] new
  /// units. Each open lot is emptied (unitChangeOut) and received again in
  /// the new unit (unitChangeIn) at the same value and expiry, under the id
  /// [newLotId] gives. Returns the (old lot, new lot) pairs. Stock below
  /// zero cannot be converted (count it first).
  List<(Lot, Lot)> changeUnit(String itemId, Rational factor,
      {required DateTime at, required String Function() newLotId, String? ref}) {
    if (factor <= zero) throw ArgumentError('factor must be positive');
    if (_negative(itemId) > zero) {
      throw StateError('stock of $itemId is below zero — count it first');
    }
    final pairs = <(Lot, Lot)>[];
    for (final lot in _pickOrder(itemId)) {
      final q = lot.remainingQty;
      final v = lot.remainingValue;
      lot.remainingQty = zero;
      lot.remainingValue = zero;
      _movements.add(StockMovement(
          seq: ++_seq, itemId: itemId, lotId: lot.id, type: MovementType.unitChangeOut,
          qty: -q, value: -v, at: at, ref: ref));
      final fresh = receive(
          itemId: itemId, qty: q * factor, value: v, at: at,
          type: MovementType.unitChangeIn, lotId: newLotId(), expiry: lot.expiry, ref: ref);
      pairs.add((lot, fresh));
    }
    return pairs;
  }

  /// Reverses a movement with an opposite entry. The original stays.
  StockMovement reverse(int seq, {required DateTime at, String? ref}) {
    final m = _movements.firstWhere((x) => x.seq == seq,
        orElse: () => throw ArgumentError('no movement #$seq'));
    if (m.type == MovementType.reversal) {
      throw ArgumentError('cannot reverse a reversal');
    }
    if (_movements.any((x) => x.reverses == seq)) {
      throw ArgumentError('movement #$seq already reversed');
    }
    if (m.estimated || m.lotId == null) {
      _negativeQty[m.itemId] = _negative(m.itemId) + m.qty; // m.qty < 0
    } else {
      final lot = _lots[m.itemId]!.firstWhere((l) => l.id == m.lotId);
      if (m.qty > zero) {
        if (lot.remainingQty != m.qty) {
          throw ArgumentError(
              'lot ${lot.id} already used; reverse those issues first');
        }
        lot.remainingQty = zero;
        lot.remainingValue = zero;
      } else {
        lot.remainingQty -= m.qty;
        lot.remainingValue -= m.value;
      }
    }
    final r = StockMovement(
      seq: ++_seq,
      itemId: m.itemId,
      lotId: m.lotId,
      type: MovementType.reversal,
      qty: -m.qty,
      value: -m.value,
      at: at,
      ref: ref,
      reverses: seq,
    );
    _movements.add(r);
    return r;
  }
}

/// docs R22a — a count taken at [countedAt] and taken in later (Wi-Fi sync):
/// the adjustment is counted − stock *as of the count*, so movements posted
/// after the count (e.g. a sale on another device) stay on top of it.
/// [movements]: the item's signed quantities with the wall-clock time each
/// was posted; null time (rows from before schema v27) = before any count.
Rational countAdjustment({
  required Rational counted,
  required DateTime countedAt,
  required Iterable<(Rational qty, DateTime? postedAt)> movements,
}) =>
    counted -
    sumOf([
      for (final (q, t) in movements)
        if (t == null || !t.isAfter(countedAt)) q,
    ]);

/// Stock proof for one item (docs R23a): everything in, everything out, and
/// the balance after each movement. [qtys]: signed quantities in posting
/// (seq) order. [closing] = [inQty] − [outQty] and must equal on-hand.
class StockProof {
  final Rational inQty, outQty;
  final List<Rational> after;
  StockProof(this.inQty, this.outQty, this.after);
  Rational get closing => inQty - outQty;
}

StockProof stockProof(Iterable<Rational> qtys) {
  var inQ = zero, outQ = zero, bal = zero;
  final after = <Rational>[];
  for (final q in qtys) {
    if (q >= zero) {
      inQ += q;
    } else {
      outQ -= q;
    }
    bal += q;
    after.add(bal);
  }
  return StockProof(inQ, outQ, after);
}
