import 'package:drift/drift.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'stock_service.dart';
import 'sales_service.dart';
import 'store.dart';
import 'sync_service.dart';

/// Sales returns → GST credit notes (docs R13).

class ReturnLineDraft {
  final int saleLineId;
  Rational qty = zero;

  /// True: goods are fine and go back to stock at their original cost.
  bool restock = true;
  ReturnLineDraft(this.saleLineId);
}

class ReturnDraft {
  final int saleId;
  DateTime date = DateTime.now();
  final Map<int, ReturnLineDraft> lines = {};

  /// Null = reduce the customer's dues instead of paying money back.
  PayMode? refundMode = PayMode.cash;
  String reason = '';
  ReturnDraft(this.saleId);
}

class ReturnLineCalc {
  final SaleLineRow line;
  final Rational qty;
  final Rational stockQty;
  final Rational taxable, cgst, sgst, igst, cost;
  final bool restock;
  ReturnLineCalc(
    this.line,
    this.qty,
    this.stockQty,
    this.taxable,
    this.cgst,
    this.sgst,
    this.igst,
    this.cost,
    this.restock,
  );
  Rational get total => taxable + cgst + sgst + igst;
}

class ReturnPreview {
  final SaleRow sale;
  final List<ReturnLineCalc> lines;
  final Rational roundOff;
  final Rational total;
  ReturnPreview(this.sale, this.lines, this.roundOff, this.total);

  Rational get taxable => sumOf(lines.map((l) => l.taxable));
  Rational get tax => sumOf(lines.map((l) => l.cgst + l.sgst + l.igst));
  Rational get restockedCost => sumOf(lines.where((l) => l.restock).map((l) => l.cost));
}

class ReturnsService {
  final AppDatabase db;
  final RiekiStore store;
  ReturnsService(this.db, this.store);

  /// This device's series: 'CN' on main, 'CN-A' on helper A.
  String get prefix => seriesPrefix('CN', store.seriesCode);

  List<CreditNoteLineRow> returnedLines(int saleLineId) =>
      store.creditNoteLines.where((l) => l.saleLineId == saleLineId).toList();

  /// Quantity (bill unit) still returnable on a bill line.
  Rational returnableQty(SaleLineRow l) => l.qty - sumOf(returnedLines(l.id).map((r) => r.qty));

  bool hasReturns(int saleId) => store.creditNotes.any((c) => c.saleId == saleId);

  /// Credit notes of a sale that reduced the customer's dues.
  Rational creditedToAccount(int saleId) =>
      sumOf(store.creditNotes.where((c) => c.saleId == saleId && c.refundMode == null).map((c) => c.total));

  ReturnPreview preview(ReturnDraft d) {
    final sale = store.sales.where((s) => s.id == d.saleId).firstOrNull ?? (throw ArgumentError('Bill not found'));
    if (sale.cancelled) throw ArgumentError('This bill is cancelled — nothing to return.');
    if (d.refundMode == null && sale.customerId == null) {
      throw ArgumentError('Walk-in bill: choose how the money is paid back (cash / UPI / card).');
    }
    final calcs = <ReturnLineCalc>[];
    for (final rd in d.lines.values.where((x) => x.qty > zero)) {
      final l = store.saleLines.firstWhere((x) => x.id == rd.saleLineId && x.saleId == sale.id);
      final prev = returnedLines(l.id);
      final prevQty = sumOf(prev.map((r) => r.qty));
      Rational share(Rational amount, Rational prevAmount, {int scale = moneyScale}) => returnShare(
        lineAmount: amount,
        soldQty: l.qty,
        alreadyReturnedQty: prevQty,
        alreadyReturnedAmount: prevAmount,
        qty: rd.qty,
        scale: scale,
      );
      calcs.add(
        ReturnLineCalc(
          l,
          rd.qty,
          share(l.stockQty, sumOf(prev.map((r) => r.stockQty)), scale: qtyScale),
          share(l.taxable, sumOf(prev.map((r) => r.taxable))),
          share(l.cgst, sumOf(prev.map((r) => r.cgst))),
          share(l.sgst, sumOf(prev.map((r) => r.sgst))),
          share(l.igst, sumOf(prev.map((r) => r.igst))),
          // cost share uses 6-dp lot values; the last return takes the rest
          prevQty + rd.qty == l.qty
              ? l.cost - sumOf(prev.map((r) => r.cost))
              : roundTo(l.cost * rd.qty / l.qty, unitCostScale),
          rd.restock && l.stocked,
        ),
      );
    }
    if (calcs.isEmpty) throw ArgumentError('Enter the quantity being returned');
    final exact = sumOf(calcs.map((c) => c.total));
    // Whole bill now fully returned → credit exactly what is left of the bill total.
    final linesOfSale = store.saleLines.where((l) => l.saleId == sale.id).toList();
    final completes = linesOfSale.every((l) {
      final now = calcs.where((c) => c.line.id == l.id).map((c) => c.qty).fold(zero, (a, b) => a + b);
      return returnableQty(l) - now == zero;
    });
    final total = completes
        ? sale.total - sumOf(store.creditNotes.where((c) => c.saleId == sale.id).map((c) => c.total))
        : roundTo(exact, 0);
    return ReturnPreview(sale, calcs, total - exact, total);
  }

  String nextNoteNo(DateTime date) =>
      invoiceNumber(prefix, date, nextInvoiceSeq(store.creditNotes.map((c) => c.noteNo), prefix, date));

  /// Saves the credit note, puts good items back into stock. Returns its id.
  /// [number]: the main device keeps the number a helper already issued.
  Future<int> post(ReturnDraft d, {String? number}) => db.transaction(() async {
    final id = await _post(d, number: number);
    final no = (await (db.select(db.creditNotes)..where((c) => c.id.equals(id))).getSingle()).noteNo;
    await store.sync.record('return', {'no': no, 'draft': returnDraftToJson(d)}, docNo: no);
    return id;
  });

  Future<int> _post(ReturnDraft d, {String? number}) => db.transaction(() async {
    final p = preview(d);
    final used = (await db.select(db.creditNotes).get()).map((c) => c.noteNo);
    final no = number ?? invoiceNumber(prefix, d.date, nextInvoiceSeq(used, prefix, d.date));
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    final inv = Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
    final noteId = await db
        .into(db.creditNotes)
        .insert(
          CreditNotesCompanion.insert(
            madeOn: Value(store.sync.madeOn()),
            madeBy: Value(store.sync.madeBy()),
            noteNo: no,
            date: d.date,
            saleId: p.sale.id,
            customerId: Value(p.sale.customerId),
            taxable: p.taxable,
            cgst: sumOf(p.lines.map((l) => l.cgst)),
            sgst: sumOf(p.lines.map((l) => l.sgst)),
            igst: sumOf(p.lines.map((l) => l.igst)),
            roundOff: p.roundOff,
            total: p.total,
            restockedCost: p.restockedCost,
            refundMode: Value(d.refundMode),
            reason: Value(d.reason.trim()),
          ),
        );
    for (final c in p.lines) {
      await db
          .into(db.creditNoteLines)
          .insert(
            CreditNoteLinesCompanion.insert(
              noteId: noteId,
              saleLineId: c.line.id,
              itemId: c.line.itemId,
              qty: c.qty,
              stockQty: c.stockQty,
              taxable: c.taxable,
              cgst: c.cgst,
              sgst: c.sgst,
              igst: c.igst,
              cost: c.cost,
              restocked: c.restock,
            ),
          );
      if (!c.restock || c.stockQty <= zero) continue;
      // Back into stock at original cost, keeping the earliest expiry of the
      // batches this bill took the item from.
      DateTime? expiry;
      for (final m in SalesService.activeSaleMoves(
        inv,
        p.sale.invoiceNo,
      ).where((m) => m.itemId == '${c.line.itemId}' && m.lotId != null)) {
        final e = inv.lotsOf(m.itemId).where((l) => l.id == m.lotId).firstOrNull?.expiry;
        if (e != null && (expiry == null || e.isBefore(expiry))) expiry = e;
      }
      final lotId = newLotId();
      await db
          .into(db.lots)
          .insert(LotsCompanion.insert(id: lotId, itemId: c.line.itemId, receivedAt: d.date, expiry: Value(expiry)));
      inv.receive(
        itemId: '${c.line.itemId}',
        qty: c.stockQty,
        value: c.cost,
        at: d.date,
        lotId: lotId,
        expiry: expiry,
        type: MovementType.returnIn,
        ref: 'CN:$no',
      );
      final m = inv.movements.last;
      await db
          .into(db.stockMovements)
          .insert(
            StockMovementsCompanion.insert(
              id: Value(m.seq),
              itemId: c.line.itemId,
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
