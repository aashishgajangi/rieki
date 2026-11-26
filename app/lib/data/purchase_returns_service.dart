import 'package:drift/drift.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'stock_service.dart';
import 'store.dart';
import 'sync_service.dart';

/// Purchase returns → debit notes to the supplier (docs R15).

class PurchaseReturnLineDraft {
  final int billLineId;
  Rational qty = zero; // in the bill line's unit
  PurchaseReturnLineDraft(this.billLineId);
}

class PurchaseReturnDraft {
  final int billId;
  DateTime date = DateTime.now();
  final Map<int, PurchaseReturnLineDraft> lines = {};

  /// 'refund' = supplier pays back, 'adjust' = adjusted in a future bill.
  String settlement = 'refund';
  String reason = '';
  PurchaseReturnDraft(this.billId);
}

class PurchaseReturnLineCalc {
  final PurchaseLineRow line;
  final Rational qty, stockQty, taxable, gst, stockValue;
  PurchaseReturnLineCalc(this.line, this.qty, this.stockQty, this.taxable, this.gst, this.stockValue);
}

class PurchaseReturnPreview {
  final PurchaseBillRow bill;
  final List<PurchaseReturnLineCalc> lines;
  final List<StockMovement> movements;
  PurchaseReturnPreview(this.bill, this.lines, this.movements);

  Rational get taxable => sumOf(lines.map((l) => l.taxable));
  Rational get gst => sumOf(lines.map((l) => l.gst));
  Rational get total => roundMoney(taxable + gst);
  Rational get stockValue => sumOf(lines.map((l) => l.stockValue));

  /// What the business gets back as cost: price (+ GST when GST was part of cost).
  Rational recovered(bool Function(PurchaseLineRow) gstInCost) =>
      sumOf(lines.map((l) => l.taxable + (gstInCost(l.line) ? l.gst : zero)));
}

class PurchaseReturnsService {
  final AppDatabase db;
  final RiekiStore store;
  PurchaseReturnsService(this.db, this.store);

  /// This device's series: 'DN' on main, 'DN-A' on helper A.
  String get prefix => seriesPrefix('DN', store.seriesCode);

  List<DebitNoteLineRow> returnedLines(int billLineId) =>
      store.debitNoteLines.where((l) => l.billLineId == billLineId).toList();

  bool hasReturns(int billId) => store.debitNotes.any((n) => n.billId == billId);

  bool _gstInCost(PurchaseBillRow b, PurchaseLineRow l) => b.gstScheme != GstScheme.regular || !l.itcEligible;

  /// Returnable now, in the bill line's unit: not more than bought minus
  /// returned, and not more than is still left in that bill's own batch.
  Rational returnableQty(PurchaseLineRow l) {
    final bought = l.qty - sumOf(returnedLines(l.id).map((r) => r.qty));
    final lot = store.inventory.lotsOf('${l.itemId}').where((x) => x.id == l.lotId).firstOrNull;
    final leftInBatch = lot == null ? zero : store.converter(l.itemId).fromStock(lot.remainingQty, Units.parse(l.unit));
    return minR(bought, leftInBatch);
  }

  PurchaseReturnPreview preview(PurchaseReturnDraft d) =>
      _simulate(Inventory.replay(store.lots.map(toLotInfo), store.movements.map(toMovement)), d, ref: 'preview');

  PurchaseReturnPreview _simulate(Inventory inv, PurchaseReturnDraft d, {required String ref}) {
    final bill =
        store.purchaseBills.where((b) => b.id == d.billId).firstOrNull ?? (throw ArgumentError('Bill not found'));
    if (bill.reversed) throw ArgumentError('This bill is reversed — nothing to return.');
    final calcs = <PurchaseReturnLineCalc>[];
    final moves = <StockMovement>[];
    for (final rd in d.lines.values.where((x) => x.qty > zero)) {
      final l = store.purchaseLines.firstWhere((x) => x.id == rd.billLineId && x.billId == bill.id);
      final prev = returnedLines(l.id);
      final prevQty = sumOf(prev.map((r) => r.qty));
      if (rd.qty > returnableQty(l)) {
        throw ArgumentError(
          'Only ${qtyText(returnableQty(l))} ${l.unit} of ${store.item(l.itemId)?.name} from this bill is still in stock.',
        );
      }
      Rational share(Rational amount, Rational prevAmount, {int scale = moneyScale}) => returnShare(
        lineAmount: amount,
        soldQty: l.qty,
        alreadyReturnedQty: prevQty,
        alreadyReturnedAmount: prevAmount,
        qty: rd.qty,
        scale: scale,
      );
      final stockQty = share(l.stockQty, sumOf(prev.map((r) => r.stockQty)), scale: qtyScale);
      // Goods leave from this bill's own batch, at that batch's cost.
      final r = inv.issue(
        itemId: '${l.itemId}',
        qty: stockQty,
        at: d.date,
        type: MovementType.returnOut,
        lotId: l.lotId,
        ref: ref,
      );
      moves.addAll(r.movements);
      calcs.add(
        PurchaseReturnLineCalc(
          l,
          rd.qty,
          stockQty,
          share(l.taxable, sumOf(prev.map((r) => r.taxable))),
          share(l.gst, sumOf(prev.map((r) => r.gst))),
          r.cost,
        ),
      );
    }
    if (calcs.isEmpty) throw ArgumentError('Enter the quantity being returned');
    return PurchaseReturnPreview(bill, calcs, moves);
  }

  Rational lossOf(PurchaseReturnPreview p) => maxR(zero, p.stockValue - p.recovered((l) => _gstInCost(p.bill, l)));

  /// Saves the debit note and takes the goods out of stock. Returns its id.
  /// [number]: the main device keeps the number a helper already issued.
  Future<int> post(PurchaseReturnDraft d, {String? number}) => db.transaction(() async {
    final id = await _post(d, number: number);
    final no = (await (db.select(db.debitNotes)..where((n) => n.id.equals(id))).getSingle()).noteNo;
    await store.sync.record('purchase_return', {'no': no, 'draft': purchaseReturnDraftToJson(d)}, docNo: no);
    return id;
  });

  Future<int> _post(PurchaseReturnDraft d, {String? number}) => db.transaction(() async {
    final used = (await db.select(db.debitNotes).get()).map((n) => n.noteNo);
    final no = number ?? invoiceNumber(prefix, d.date, nextInvoiceSeq(used, prefix, d.date));
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    final inv = Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
    final p = _simulate(inv, d, ref: 'DN:$no');
    final noteId = await db
        .into(db.debitNotes)
        .insert(
          DebitNotesCompanion.insert(
            madeOn: Value(store.sync.madeOn()),
            madeBy: Value(store.sync.madeBy()),
            noteNo: no,
            date: d.date,
            billId: p.bill.id,
            supplierId: Value(p.bill.supplierId),
            taxable: p.taxable,
            gst: p.gst,
            total: p.total,
            stockValue: p.stockValue,
            loss: lossOf(p),
            settlement: Value(d.settlement),
            reason: Value(d.reason.trim()),
          ),
        );
    for (final c in p.lines) {
      await db
          .into(db.debitNoteLines)
          .insert(
            DebitNoteLinesCompanion.insert(
              noteId: noteId,
              billLineId: c.line.id,
              itemId: c.line.itemId,
              qty: c.qty,
              stockQty: c.stockQty,
              taxable: c.taxable,
              gst: c.gst,
              stockValue: c.stockValue,
            ),
          );
    }
    for (final m in p.movements) {
      await db
          .into(db.stockMovements)
          .insert(
            StockMovementsCompanion.insert(
              id: Value(m.seq),
              itemId: int.parse(m.itemId),
              lotId: Value(m.lotId),
              type: m.type,
              qty: m.qty,
              value: m.value,
              at: m.at,
              postedAt: Value(store.sync.postedAt()),
              ref: Value(m.ref),
              note: Value(d.reason.trim()),
            ),
          );
    }
    return noteId;
  });
}
