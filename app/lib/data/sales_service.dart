import 'package:drift/drift.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'stock_service.dart';
import 'store.dart';

/// Sales / billing (docs R9, R11). Preview and posting share one simulation.

class SaleLineDraft {
  int? itemId;
  Rational qty = one;
  String unit = '';

  /// Price per [unit]; incl. GST when the sale's prices include tax.
  Rational? price;
  Rational discount = zero;
  Rational gstRate = zero;
}

class SaleDraft {
  int? customerId;
  DateTime date = DateTime.now();

  /// Owner-defined sales channel (Settings → Sales channels). Null = first active.
  int? channelId;

  /// Counter (B2C) prices usually include GST (MRP style); dealer prices don't.
  bool pricesIncludeTax = true;
  final List<SaleLineDraft> lines = [];
  final Map<PayMode, Rational> paid = {};
  String notes = '';
}

class SalePreview {
  final InvoiceTotals invoice;
  final List<SaleLineDraft> lines;
  final List<Rational> lineCosts;
  final List<Rational> stockQty;
  final bool interState;
  final String placeOfSupply;
  final bool billOfSupply;
  final List<StockMovement> movements;

  /// Channel name and its commission on this bill (docs R11).
  final String channelName;
  final Rational commission;

  SalePreview({
    required this.channelName,
    required this.commission,
    required this.invoice,
    required this.lines,
    required this.lineCosts,
    required this.stockQty,
    required this.interState,
    required this.placeOfSupply,
    required this.billOfSupply,
    required this.movements,
  });

  Rational get costOfGoods => sumOf(lineCosts);
  SaleProfit get profit => SaleProfit(invoice.taxable, costOfGoods);

  /// Profit left after the channel's commission.
  Rational get profitAfterCommission => profit.grossProfit - commission;
  Rational get total => invoice.grandTotal;
}

class SalesService {
  final AppDatabase db;
  final RiekiStore store;
  SalesService(this.db, this.store);

  static const prefix = 'INV';

  /// Only regular GST businesses charge GST; others issue a Bill of Supply.
  bool get chargesGst => store.business?.gstScheme == GstScheme.regular;

  CustomerRow? customer(int? id) => store.customers.where((c) => c.id == id).firstOrNull;

  ChannelRow? channel(int? id) =>
      store.channels.where((c) => c.id == id).firstOrNull ?? store.activeChannels.firstOrNull;

  /// Default price for an item in [unit] (ex-GST salePrice per stock unit,
  /// converted; GST added when the sale shows tax-inclusive prices).
  Rational? defaultPrice(ItemRow item, String unit, {required bool includeTax}) {
    final p = item.salePrice;
    if (p == null) return null;
    final perUnit = p * store.converter(item.id).factor(Units.parse(unit), Units.parse(item.stockUnit));
    final withTax = includeTax && chargesGst ? perUnit * (one + pct(item.gstRate)) : perUnit;
    return roundMoney(withTax);
  }

  Inventory _memoryInventory() => Inventory.replay(store.lots.map(toLotInfo), store.movements.map(toMovement));

  /// Live preview (no writes). Throws InsufficientStock if stock is short.
  SalePreview preview(SaleDraft d) => _simulate(_memoryInventory(), d, ref: 'preview');

  SalePreview _simulate(Inventory inv, SaleDraft d, {required String ref}) {
    final lines = d.lines.where((l) => l.itemId != null && l.price != null && l.qty > zero).toList();
    if (lines.isEmpty) throw ArgumentError('Add at least one item with a price');
    final home = store.business?.stateCode ?? '27';
    final pos = customer(d.customerId)?.stateCode ?? home;
    final inter = isInterState(home, pos);
    final gst = chargesGst;
    final invoice = computeInvoice([
      for (final l in lines)
        SaleLine(
          name: store.item(l.itemId!)!.name,
          qty: l.qty,
          price: l.price!,
          discount: l.discount,
          gstRate: gst ? l.gstRate : zero,
          priceIncludesTax: d.pricesIncludeTax && gst,
        ),
    ], interState: inter);
    final costs = <Rational>[];
    final stockQty = <Rational>[];
    final moves = <StockMovement>[];
    for (final l in lines) {
      final q = store.converter(l.itemId!).toStock(l.qty, Units.parse(l.unit));
      stockQty.add(q);
      final r = inv.issue(itemId: '${l.itemId}', qty: q, at: d.date, type: MovementType.sale, ref: ref);
      moves.addAll(r.movements);
      costs.add(r.cost);
    }
    final ch = channel(d.channelId);
    return SalePreview(
      channelName: ch?.name ?? 'Counter',
      commission: ch == null
          ? zero
          : channelCommission(invoice.taxable, pct: ch.commissionPct, feePerBill: ch.feePerBill),
      invoice: invoice,
      lines: lines,
      lineCosts: costs,
      stockQty: stockQty,
      interState: inter,
      placeOfSupply: pos,
      billOfSupply: !gst,
      movements: moves,
    );
  }

  String nextInvoiceNo(DateTime date) =>
      invoiceNumber(prefix, date, nextInvoiceSeq(store.sales.map((s) => s.invoiceNo), prefix, date));

  /// Posts the bill: invoice number, stock out at FEFO cost, payments.
  /// Returns the sale id.
  Future<int> post(SaleDraft d) => db.transaction(() async {
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    final inv = Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
    final used = (await db.select(db.sales).get()).map((s) => s.invoiceNo);
    final no = invoiceNumber(prefix, d.date, nextInvoiceSeq(used, prefix, d.date));
    final p = _simulate(inv, d, ref: 'SL:$no');
    final paidModes = {
      for (final e in d.paid.entries)
        if (e.value > zero) e.key: e.value,
    };
    final credit = creditPart(p.total, paidModes.values);
    if (credit > zero && d.customerId == null) {
      throw ArgumentError('Unpaid ${inr(credit)}: choose a customer to put it on credit (udhaar).');
    }
    final c = customer(d.customerId);
    final saleId = await db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            invoiceNo: no,
            date: d.date,
            customerId: Value(d.customerId),
            customerName: Value(c?.name ?? 'Walk-in customer'),
            customerGstin: Value(c?.gstin),
            placeOfSupply: p.placeOfSupply,
            interState: p.interState,
            channel: SaleChannel.counter, // legacy column; see channelName
            channelName: Value(p.channelName),
            commission: Value(p.commission),
            taxable: p.invoice.taxable,
            cgst: p.invoice.cgst,
            sgst: p.invoice.sgst,
            igst: p.invoice.igst,
            roundOff: p.invoice.roundOff,
            total: p.total,
            costOfGoods: p.costOfGoods,
            notes: Value(d.notes),
          ),
        );
    for (var i = 0; i < p.lines.length; i++) {
      final l = p.lines[i];
      final il = p.invoice.lines[i];
      final item = store.item(l.itemId!)!;
      await db
          .into(db.saleLines)
          .insert(
            SaleLinesCompanion.insert(
              saleId: saleId,
              itemId: l.itemId!,
              qty: l.qty,
              unit: l.unit,
              price: l.price!,
              priceIncludesTax: d.pricesIncludeTax && !p.billOfSupply,
              discount: Value(l.discount),
              gstRate: p.billOfSupply ? zero : l.gstRate,
              hsn: Value(item.hsn),
              taxable: il.taxable,
              cgst: il.cgst,
              sgst: il.sgst,
              igst: il.igst,
              stockQty: p.stockQty[i],
              cost: p.lineCosts[i],
            ),
          );
    }
    for (final m in p.movements) {
      await _insertMovement(m);
    }
    for (final e in paidModes.entries) {
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              date: d.date,
              customerId: Value(d.customerId),
              saleId: Value(saleId),
              amount: e.value,
              mode: e.key,
            ),
          );
    }
    return saleId;
  });

  Future<void> _insertMovement(StockMovement m) => db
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
          ref: Value(m.ref),
          estimated: Value(m.estimated),
          reverses: Value(m.reverses),
        ),
      );

  /// Cancels a bill: stock returns to its batches, payments are cancelled,
  /// the invoice number stays used (GST rule: no gaps).
  Future<void> cancel(int saleId, {String reason = ''}) => db.transaction(() async {
    final sale = await (db.select(db.sales)..where((s) => s.id.equals(saleId))).getSingle();
    if (sale.cancelled) throw ArgumentError('This bill is already cancelled');
    if ((await (db.select(db.creditNotes)..where((c) => c.saleId.equals(saleId))).get()).isNotEmpty) {
      throw ArgumentError('This bill has returns, so it cannot be cancelled. Return the remaining items instead.');
    }
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    final inv = Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
    final ref = 'SL:${sale.invoiceNo}';
    for (final m in inv.movements.where((m) => m.ref == ref && m.type == MovementType.sale).toList()) {
      await _insertMovement(inv.reverse(m.seq, at: DateTime.now(), ref: '$ref-X'));
    }
    await (db.update(db.sales)..where((s) => s.id.equals(saleId))).write(
      SalesCompanion(cancelled: const Value(true), notes: Value(reason.isEmpty ? sale.notes : 'Cancelled: $reason')),
    );
    await (db.update(
      db.payments,
    )..where((p) => p.saleId.equals(saleId))).write(const PaymentsCompanion(cancelled: Value(true)));
  });

  /// Money received from a customer against dues.
  Future<void> receivePayment(int customerId, Rational amount, PayMode mode, {String note = '', DateTime? date}) {
    if (amount <= zero) throw ArgumentError('Amount must be above zero');
    return db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            date: date ?? DateTime.now(),
            customerId: Value(customerId),
            amount: amount,
            mode: mode,
            note: Value(note),
          ),
        );
  }

  /// Total billed − total received (positive = customer owes you).
  Rational outstanding(int customerId) {
    final billed = sumOf(store.sales.where((s) => s.customerId == customerId && !s.cancelled).map((s) => s.total));
    final paid = sumOf(store.payments.where((p) => p.customerId == customerId && !p.cancelled).map((p) => p.amount));
    // Returns credited to the account (not refunded in money) reduce dues.
    final credited = sumOf(
      store.creditNotes.where((c) => c.customerId == customerId && c.refundMode == null).map((c) => c.total),
    );
    final opening = store.customers.where((c) => c.id == customerId).firstOrNull?.openingDue ?? zero;
    return opening + billed - paid - credited;
  }

  Rational paidOnSale(int saleId) =>
      sumOf(store.payments.where((p) => p.saleId == saleId && !p.cancelled).map((p) => p.amount));
}
