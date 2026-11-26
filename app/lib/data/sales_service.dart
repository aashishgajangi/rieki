import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'stock_service.dart';
import 'store.dart';
import 'sync_service.dart';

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

  /// Bill discount (docs R9a): ₹ off, or a percent when [discountPercent].
  /// Shared over the lines when the bill is made.
  Rational discount = zero;
  bool discountPercent = false;
}

class SalePreview {
  final InvoiceTotals invoice;
  final List<SaleLineDraft> lines;
  final List<Rational> lineCosts;
  final List<Rational> stockQty;

  /// Per line: took stock (false for items not kept in stock, docs R11a).
  final List<bool> stocked;
  final bool interState;
  final String placeOfSupply;
  final bool billOfSupply;
  final List<StockMovement> movements;

  /// Channel name and its commission on this bill (docs R11).
  final String channelName;
  final Rational commission;

  /// ₹ off the whole bill (already inside the line amounts).
  final Rational discount;

  /// The draft lines [lines] were made from (same order), for the screen.
  final List<SaleLineDraft> source;

  SalePreview({
    Rational? discount,
    List<SaleLineDraft>? source,
    required this.channelName,
    required this.commission,
    required this.invoice,
    required this.lines,
    required this.lineCosts,
    required this.stockQty,
    required this.stocked,
    required this.interState,
    required this.placeOfSupply,
    required this.billOfSupply,
    required this.movements,
  }) : discount = discount ?? zero,
       source = source ?? lines;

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

  /// This device's series: 'INV' on main, 'INV-A' on helper A.
  String get prefix => seriesPrefix('INV', store.seriesCode);

  /// Only regular GST businesses charge GST; others issue a Bill of Supply.
  bool get chargesGst => store.business?.gstScheme == GstScheme.regular;

  CustomerRow? customer(int? id) => store.customers.where((c) => c.id == id).firstOrNull;

  ChannelRow? channel(int? id) =>
      store.channels.where((c) => c.id == id).firstOrNull ?? store.activeChannels.firstOrNull;

  /// Default price for an item in [unit] (ex-GST salePrice per stock unit,
  /// converted; GST added when the sale shows tax-inclusive prices).
  /// Another unit: the shelf price per stock unit (in paise, as the owner set
  /// it) converted exactly and kept at 6 decimals — ₹475/kg sells 250 g for
  /// ₹118.75. Rounding a per-gram price to paise first (₹0.48) would charge
  /// ₹120 (bug found 2026-11-26); R9 rounds only the line amount.
  /// A unit with its own price ("1 box ₹130", docs R1b) uses that instead.
  Rational? defaultPrice(ItemRow item, String unit, {required bool includeTax}) => unitSellingPrice(
    unit: unit,
    stockUnit: item.stockUnit,
    stockPrice: item.salePrice,
    gstRate: item.gstRate,
    withGst: includeTax && chargesGst,
    unitPrices: store.unitPricesOf(item.id),
    perStockUnit: () => store.converter(item.id).factor(Units.parse(unit), Units.parse(item.stockUnit)),
  );

  Inventory _memoryInventory() => Inventory.replay(store.lots.map(toLotInfo), store.movements.map(toMovement));

  /// Live preview (no writes). Throws InsufficientStock if stock is short.
  SalePreview preview(SaleDraft d) => _simulate(_memoryInventory(), d, ref: 'preview');

  SalePreview _simulate(Inventory inv, SaleDraft d, {required String ref}) {
    final picked = d.lines.where((l) => l.itemId != null && l.price != null && l.qty > zero).toList();
    if (picked.isEmpty) throw ArgumentError('Add at least one item with a price');
    // Bill discount → shared over the lines (docs R9a).
    final amounts = [for (final l in picked) roundMoney(l.qty * l.price! - l.discount)];
    final off = d.discount == zero ? zero : billDiscountAmount(sumOf(amounts), d.discount, percent: d.discountPercent);
    final shares = spreadBillDiscount(amounts, off);
    final lines = [
      for (final (i, l) in picked.indexed)
        SaleLineDraft()
          ..itemId = l.itemId
          ..qty = l.qty
          ..unit = l.unit
          ..price = l.price
          ..discount = l.discount + shares[i]
          ..gstRate = l.gstRate,
    ];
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
    final stocked = <bool>[];
    final moves = <StockMovement>[];
    for (final l in lines) {
      final q = store.converter(l.itemId!).toStock(l.qty, Units.parse(l.unit));
      stockQty.add(q);
      stocked.add(store.tracksStock(l.itemId!));
      if (!stocked.last) {
        // Not kept in stock (docs R11a): no movement; cost = its own cost.
        costs.add(nonStockCost(q, store.item(l.itemId!)!.standardCost));
        continue;
      }
      final r = inv.issue(itemId: '${l.itemId}', qty: q, at: d.date, type: MovementType.sale, ref: ref);
      moves.addAll(r.movements);
      costs.add(r.cost);
    }
    final ch = channel(d.channelId);
    return SalePreview(
      discount: off,
      source: picked,
      channelName: ch?.name ?? 'Counter',
      commission: ch == null
          ? zero
          : channelCommission(invoice.taxable, pct: ch.commissionPct, feePerBill: ch.feePerBill),
      invoice: invoice,
      lines: lines,
      lineCosts: costs,
      stockQty: stockQty,
      stocked: stocked,
      interState: inter,
      placeOfSupply: pos,
      billOfSupply: !gst,
      movements: moves,
    );
  }

  /// Things to check before saving (master plan §4.4), "Item: what" — price
  /// below cost, 10× the usual quantity, goods from an expired batch.
  /// [editingSaleId]: the bill being changed is not its own history.
  List<String> warnings(SalePreview p, DateTime date, {int? editingSaleId}) {
    final out = <String>[];
    for (var i = 0; i < p.lines.length; i++) {
      final l = p.lines[i];
      final q = p.stockQty[i];
      final item = store.item(l.itemId!);
      if (item == null || q <= zero) continue;
      final lots = {for (final m in p.movements) if (m.itemId == '${item.id}' && m.lotId != null) m.lotId!};
      for (final w in saleLineWarnings(
        unitPrice: p.invoice.lines[i].taxable / q,
        unitCost: store.uses(Module.costing) ? (p.stocked[i] ? p.lineCosts[i] / q : item.standardCost) : null,
        qty: q,
        pastQtys: [
          for (final x in store.saleLines)
            if (x.itemId == item.id && x.saleId != editingSaleId) x.stockQty,
        ],
        expiries: [for (final id in lots) ?store.lot(id)?.expiry],
        date: date,
        unit: item.stockUnit,
      )) {
        out.add('${item.name}: $w');
      }
    }
    // Line + bill discounts together, against the bill before any discount.
    final gross = sumOf(p.source.map((l) => l.qty * l.price!));
    final disc = sumOf(p.source.map((l) => l.discount)) + p.discount;
    final dw = discountWarning(gross, disc);
    if (dw != null) out.add(dw);
    return out;
  }

  String nextInvoiceNo(DateTime date) =>
      invoiceNumber(prefix, date, nextInvoiceSeq(store.sales.map((s) => s.invoiceNo), prefix, date));

  /// Posts the bill: invoice number, stock out at FEFO cost, payments.
  /// Returns the sale id.
  /// [number] is used when the main device takes in a helper's bill: it keeps
  /// the number the helper already gave the customer.
  Future<int> post(SaleDraft d, {String? number}) => db.transaction(() async {
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    final inv = Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
    final used = (await db.select(db.sales).get()).map((s) => s.invoiceNo);
    final no = number ?? invoiceNumber(prefix, d.date, nextInvoiceSeq(used, prefix, d.date));
    if (number != null && used.contains(number)) throw ArgumentError('Bill $number is already in the book');
    // A bill after today is never right (a helper's bill keeps its date).
    if (number == null && isFutureDate(d.date, DateTime.now())) {
      throw ArgumentError('The bill date ${d.date.day}/${d.date.month}/${d.date.year} is after today — check the date.');
    }
    final p = _simulate(inv, d, ref: 'SL:$no');
    final paidModes = _paidModes(d, p);
    final c = customer(d.customerId);
    final saleId = await db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            madeOn: Value(store.sync.madeOn()),
            madeBy: Value(store.sync.madeBy()),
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
    await _insertLines(saleId, d, p);
    for (final m in p.movements) {
      await _insertMovement(m);
    }
    await _insertPayments(saleId, d, paidModes);
    await store.sync.record('sale', {'no': no, 'saleId': saleId, 'draft': saleDraftToJson(d)}, docNo: no, lines: ('sale_lines', 'sale_id', saleId));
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
          postedAt: Value(store.sync.postedAt()),
          ref: Value(m.ref),
          estimated: Value(m.estimated),
          reverses: Value(m.reverses),
        ),
      );

  Map<PayMode, Rational> _paidModes(SaleDraft d, SalePreview p) {
    final paidModes = {
      for (final e in d.paid.entries)
        if (e.value > zero) e.key: e.value,
    };
    final credit = creditPart(p.total, paidModes.values);
    if (credit > zero && d.customerId == null) {
      throw ArgumentError('Unpaid ${inr(credit)}: choose a customer to put it on credit (udhaar).');
    }
    if (sumOf(paidModes.values) > p.total) {
      throw ArgumentError('Paid ${inr(sumOf(paidModes.values))} is more than the bill ${inr(p.total)}');
    }
    return paidModes;
  }

  Future<void> _insertLines(int saleId, SaleDraft d, SalePreview p) async {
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
              stocked: Value(p.stocked[i]),
            ),
          );
    }
  }

  Future<void> _insertPayments(int saleId, SaleDraft d, Map<PayMode, Rational> paidModes) async {
    for (final e in paidModes.entries) {
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
            madeOn: Value(store.sync.madeOn()),
            madeBy: Value(store.sync.madeBy()),
              date: d.date,
              customerId: Value(d.customerId),
              saleId: Value(saleId),
              amount: e.value,
              mode: e.key,
            ),
          );
    }
  }

  /// Movements of a bill still in effect (not reversed by a cancel or edit).
  static List<StockMovement> activeSaleMoves(Inventory inv, String invoiceNo) {
    final reversed = {for (final m in inv.movements) ?m.reverses};
    final ref = 'SL:$invoiceNo';
    return inv.movements
        .where((m) => m.ref == ref && m.type == MovementType.sale && !reversed.contains(m.seq))
        .toList();
  }

  /// Edits a saved bill in place (docs R19): same id and invoice number.
  /// Stock taken by the old bill is reversed back into its batches, then the
  /// new lines take stock again; the bill's own payments are replaced by
  /// [d.paid]; a snapshot of the old bill goes to the edit history.
  Future<void> edit(int saleId, SaleDraft d, {String reason = ''}) => db.transaction(() async {
    final sale = await (db.select(db.sales)..where((s) => s.id.equals(saleId))).getSingle();
    if (sale.cancelled) throw ArgumentError('This bill is cancelled, so it cannot be edited.');
    if ((await (db.select(db.creditNotes)..where((c) => c.saleId.equals(saleId))).get()).isNotEmpty) {
      throw ArgumentError('This bill has returns, so it cannot be edited. Record another return instead.');
    }
    if (financialYear(d.date) != financialYear(sale.date)) {
      throw ArgumentError(
        'Keep the date in financial year ${financialYear(sale.date)}: bill ${sale.invoiceNo} belongs to that year.',
      );
    }
    final oldLines = await (db.select(db.saleLines)..where((l) => l.saleId.equals(saleId))).get();
    final oldPays = await (db.select(
      db.payments,
    )..where((x) => x.saleId.equals(saleId) & x.cancelled.equals(false))).get();
    final lots = await db.select(db.lots).get();
    final moves = await db.select(db.stockMovements).get();
    final inv = Inventory.replay(lots.map(toLotInfo), moves.map(toMovement));
    final ref = 'SL:${sale.invoiceNo}';
    final reversals = [
      for (final m in activeSaleMoves(inv, sale.invoiceNo)) inv.reverse(m.seq, at: sale.date, ref: '$ref-E'),
    ];
    final p = _simulate(inv, d, ref: ref); // throws InsufficientStock → nothing written
    final paidModes = _paidModes(d, p);
    final c = customer(d.customerId);
    await db
        .into(db.revisions)
        .insert(
          RevisionsCompanion.insert(
            kind: 'sale',
            docId: saleId,
            at: DateTime.now(),
            reason: Value(reason.trim()),
            oldTotal: sale.total,
            newTotal: p.total,
            snapshot: jsonEncode({
              'invoiceNo': sale.invoiceNo,
              'date': sale.date.toIso8601String(),
              'customer': sale.customerName,
              'channel': sale.channelName,
              'taxable': fixed(sale.taxable, 2),
              'tax': fixed(sale.cgst + sale.sgst + sale.igst, 2),
              'total': fixed(sale.total, 2),
              'notes': sale.notes,
              'lines': [
                for (final l in oldLines)
                  {
                    'item': store.item(l.itemId)?.name ?? '${l.itemId}',
                    'qty': qtyText(l.qty),
                    'unit': l.unit,
                    'price': fixed(l.price, 2),
                    'gst': qtyText(l.gstRate),
                    'taxable': fixed(l.taxable, 2),
                  },
              ],
              'payments': [
                for (final x in oldPays) {'mode': x.mode.name, 'amount': fixed(x.amount, 2)},
              ],
            }),
          ),
        );
    for (final r in reversals) {
      await _insertMovement(r);
    }
    await (db.update(db.sales)..where((s) => s.id.equals(saleId))).write(
      SalesCompanion(
        date: Value(d.date),
        customerId: Value(d.customerId),
        customerName: Value(c?.name ?? 'Walk-in customer'),
        customerGstin: Value(c?.gstin),
        placeOfSupply: Value(p.placeOfSupply),
        interState: Value(p.interState),
        channelName: Value(p.channelName),
        commission: Value(p.commission),
        taxable: Value(p.invoice.taxable),
        cgst: Value(p.invoice.cgst),
        sgst: Value(p.invoice.sgst),
        igst: Value(p.invoice.igst),
        roundOff: Value(p.invoice.roundOff),
        total: Value(p.total),
        costOfGoods: Value(p.costOfGoods),
        notes: Value(d.notes),
      ),
    );
    await (db.delete(db.saleLines)..where((l) => l.saleId.equals(saleId))).go();
    await _insertLines(saleId, d, p);
    for (final m in p.movements) {
      await _insertMovement(m);
    }
    await (db.update(
      db.payments,
    )..where((x) => x.saleId.equals(saleId))).write(const PaymentsCompanion(cancelled: Value(true)));
    await _insertPayments(saleId, d, paidModes);
    await store.sync.record(
      'sale_edit',
      {'no': sale.invoiceNo, 'saleId': saleId, 'draft': saleDraftToJson(d), 'reason': reason},
      docNo: sale.invoiceNo,
      lines: ('sale_lines', 'sale_id', saleId),
    );
  });

  /// A draft filled from a saved bill, for the edit screen.
  SaleDraft draftFrom(int saleId) {
    final s = store.sales.firstWhere((x) => x.id == saleId);
    final d = SaleDraft()
      ..customerId = s.customerId
      ..date = s.date
      ..notes = s.notes
      ..channelId = store.channels.where((c) => c.name == s.channelName).firstOrNull?.id;
    final lines = store.saleLines.where((l) => l.saleId == saleId).toList()..sort((a, b) => a.id.compareTo(b.id));
    d.pricesIncludeTax = lines.isEmpty ? true : lines.first.priceIncludesTax || !chargesGst;
    for (final l in lines) {
      d.lines.add(
        SaleLineDraft()
          ..itemId = l.itemId
          ..qty = l.qty
          ..unit = l.unit
          ..price = l.price
          ..gstRate = chargesGst ? l.gstRate : (store.item(l.itemId)?.gstRate ?? zero),
      );
    }
    // Discounts come back as one ₹ bill discount.
    d.discount = sumOf(lines.map((l) => l.discount));
    for (final x in store.payments.where((x) => x.saleId == saleId && !x.cancelled)) {
      d.paid[x.mode] = (d.paid[x.mode] ?? zero) + x.amount;
    }
    return d;
  }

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
    for (final m in activeSaleMoves(inv, sale.invoiceNo)) {
      await _insertMovement(inv.reverse(m.seq, at: DateTime.now(), ref: '$ref-X'));
    }
    await (db.update(db.sales)..where((s) => s.id.equals(saleId))).write(
      SalesCompanion(cancelled: const Value(true), notes: Value(reason.isEmpty ? sale.notes : 'Cancelled: $reason')),
    );
    await (db.update(
      db.payments,
    )..where((p) => p.saleId.equals(saleId))).write(const PaymentsCompanion(cancelled: Value(true)));
    await store.sync.record('sale_cancel', {'no': sale.invoiceNo, 'reason': reason}, docNo: sale.invoiceNo);
  });

  /// Money received from a customer against dues.
  Future<void> receivePayment(int customerId, Rational amount, PayMode mode, {String note = '', DateTime? date}) {
    if (amount <= zero) throw ArgumentError('Amount must be above zero');
    final at = date ?? DateTime.now();
    return db.transaction(() async {
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
            madeOn: Value(store.sync.madeOn()),
            madeBy: Value(store.sync.madeBy()),
              date: at,
              customerId: Value(customerId),
              amount: amount,
              mode: mode,
              note: Value(note),
            ),
          );
      await store.sync.record('payment', {
        'customerId': customerId,
        'amount': rs(amount),
        'mode': mode.name,
        'note': note,
        'date': at.toIso8601String(),
      });
    });
  }

  /// Adds or updates a customer (on a helper, the database notes the change
  /// for the main device by itself — see AppDatabase.syncTriggers).
  Future<int> saveCustomer(CustomersCompanion c, {int? id}) => db.transaction(() async {
    final saved = id ?? await db.into(db.customers).insert(c);
    if (id != null) await (db.update(db.customers)..where((x) => x.id.equals(id))).write(c);
    return saved;
  });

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
