import 'dart:async';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/widgets.dart';
import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'production_service.dart';
import 'label_service.dart';
import 'reports_service.dart';
import 'payables_service.dart';
import 'purchase_returns_service.dart';
import 'returns_service.dart';
import 'sales_service.dart';
import 'staff_service.dart';
import 'sync_service.dart';
import 'stock_service.dart';

/// Live, in-memory snapshot of the database. Every table is watched; any
/// change anywhere notifies listeners so all screens recalculate instantly.
/// Implements [CostCatalog] so the engine reads directly from it.
class RiekiStore extends ChangeNotifier implements CostCatalog {
  final AppDatabase db;
  final _subs = <StreamSubscription>[];

  BusinessRow? business;

  /// This installation (Wi-Fi sync); null only before the first load.
  DeviceRow? device;

  /// Small counters and flags (skipped steps, guides seen, bill reads).
  List<CounterRow> counters = [];

  /// Rieki Pro record of this book (null = Free).
  ProLicenceRow? proRecord;

  /// Free / Pro / grace right now (rieki_core pro.dart).
  ProStatus get pro => proStatus(
    now: DateTime.now(),
    record: proRecord == null ? null : ProRecord(proRecord!.source, proRecord!.proUntil, proRecord!.devices),
    lastSeen: proRecord?.lastSeen,
  );

  /// Main device: entries from helpers that could not be taken in yet.
  List<SyncLogRow> syncProblems = [];

  /// Every device of this business (main included), once paired.
  List<PairedDeviceRow> pairedDevices = [];

  /// '' on the main device, one letter on a helper (bills INV-A/…).
  String get seriesCode => device?.seriesCode ?? '';
  List<ItemRow> items = [];
  List<ConversionRow> conversions = [];

  /// The team (docs/09): people who log in, and approvals given.
  List<StaffRow> staff = [];
  List<ApprovalRow> approvals = [];

  /// Who is using Rieki on this device now (never synced). Null: nobody
  /// logged in — with a team on, the app asks "Who is using Rieki?".
  StaffRow? currentStaff;

  /// Staff logins are on: Rieki Pro and an owner plus at least one other
  /// active person. Off: the app works as the owner, as before 1.5.
  bool get teamOn => pro.isPro && staff.where((s) => s.active).length >= 2 && staff.any((s) => s.active && s.role == Role.owner);

  StaffRow? get owner => staff.where((s) => s.active && s.role == Role.owner).firstOrNull;

  Set<Right> rightsOf(StaffRow s) => s.role == Role.owner ? Right.values.toSet() : rightsFromText(s.rights);

  /// May the person using Rieki now do [right]? (Team off: yes.)
  Access can(Right right) {
    if (!teamOn) return Access.yes;
    final s = currentStaff;
    if (s == null) return Access.no;
    return access(s.role, rightsOf(s), right);
  }

  bool may(Right right) => can(right) == Access.yes;

  /// Cost, margin and profit are shown: Costing on, and the person using
  /// Rieki may see them (docs/09: cashiers do not, unless ticked).
  bool get showsProfit => uses(Module.costing) && may(Right.seeProfit);

  void logIn(StaffRow s) {
    currentStaff = s;
    notifyListeners();
  }

  void logOut() {
    currentStaff = null;
    notifyListeners();
  }

  /// Bills parked at this counter (1.3 "Hold"), oldest first.
  List<HeldBillRow> heldBills = [];

  /// Items' own prices per selling unit (docs R1b).
  List<UnitPriceRow> unitPrices = [];
  List<SupplierRow> suppliers = [];
  List<FormulaRow> formulas = [];
  List<FormulaLineRow> formulaLines = [];
  List<DirectCostRow> directCosts = [];
  List<LotRow> lots = [];
  List<MovementRow> movements = [];
  List<PurchaseBillRow> purchaseBills = [];
  List<PurchaseLineRow> purchaseLines = [];
  List<RunRow> runs = [];
  List<RunLineRow> runLines = [];
  List<CustomerRow> customers = [];
  List<SaleRow> sales = [];
  List<SaleLineRow> saleLines = [];
  List<PaymentRow> payments = [];
  List<ExpenseRow> expenses = [];
  List<ChannelRow> channels = [];
  List<CreditNoteRow> creditNotes = [];
  List<CreditNoteLineRow> creditNoteLines = [];
  List<DebitNoteRow> debitNotes = [];
  List<DebitNoteLineRow> debitNoteLines = [];
  List<SupplierPaymentRow> supplierPayments = [];
  List<RevisionRow> revisions = [];
  List<ItemAliasRow> itemAliases = [];

  final _loaded = <String>{};
  List<RevisionRow> revisionsOf(String kind, int docId) =>
      revisions.where((r) => r.kind == kind && r.docId == docId).toList();

  bool get ready => _loaded.length == _subs.length;

  /// Goes up on every refresh from the database (sync waits on it).
  int version = 0;

  late final stock = StockService(db, this);
  late final production = ProductionService(db, this);
  late final salesSvc = SalesService(db, this);
  late final sync = SyncService(db, this);
  late final team = StaffService(this);
  late final labels = LabelService(this);
  late final reports = ReportsService(this);
  late final returns = ReturnsService(db, this);
  late final purchaseReturns = PurchaseReturnsService(db, this);
  late final payables = PayablesService(db, this);

  Inventory? _inventory;

  /// Stock ledger rebuilt from the saved history (docs R3).
  Inventory get inventory => _inventory ??= Inventory.replay(lots.map(toLotInfo), movements.map(toMovement));

  Map<String, LotRow>? _lotById;
  LotRow? lot(String id) => (_lotById ??= {for (final l in lots) l.id: l})[id];

  RiekiStore(this.db) {
    void on<T>(String key, Stream<T> s, void Function(T) apply) {
      _subs.add(
        s.listen((v) {
          apply(v);
          version++;
          _loaded.add(key);
          _itemById = null;
          _inventory = null;
          _lotById = null;
          notifyListeners();
        }),
      );
    }

    on('b', db.watchBusiness(), (v) => business = v);
    on('dev', db.watchDevice(), (v) => device = v);
    on('counters', db.select(db.counters).watch(), (v) => counters = v);
    on('pro', (db.select(db.proLicence)..where((p) => p.id.equals(1))).watchSingleOrNull(), (v) => proRecord = v);
    on('syncp', (db.select(db.syncLog)..where((l) => l.error.isNotNull())).watch(), (v) => syncProblems = v);
    on('paired', db.select(db.pairedDevices).watch(), (v) => pairedDevices = v);
    on('i', db.watchItems(includeArchived: true), (v) => items = v);
    on('c', db.watchConversions(), (v) => conversions = v);
    on('up', db.watchUnitPrices(), (v) => unitPrices = v);
    on('held', db.watchHeldBills(), (v) => heldBills = v);
    on('staff', db.select(db.staff).watch(), (v) {
      staff = v;
      // A person removed or changed elsewhere: use the fresh row.
      final c = currentStaff;
      if (c != null) {
        final fresh = v.where((s) => s.id == c.id && s.active).firstOrNull;
        currentStaff = fresh;
      }
    });
    on('approvals', db.select(db.approvals).watch(), (v) => approvals = v);
    on('s', db.watchSuppliers(), (v) => suppliers = v);
    on('f', db.watchFormulas(), (v) => formulas = v);
    on('l', db.watchFormulaLines(), (v) => formulaLines = v);
    on('d', db.watchDirectCosts(), (v) => directCosts = v);
    on('lots', db.select(db.lots).watch(), (v) => lots = v);
    on('mv', (db.select(db.stockMovements)..orderBy([(m) => OrderingTerm.asc(m.id)])).watch(), (v) => movements = v);
    on(
      'pb',
      (db.select(
        db.purchaseBills,
      )..orderBy([(b) => OrderingTerm.desc(b.billDate), (b) => OrderingTerm.desc(b.id)])).watch(),
      (v) => purchaseBills = v,
    );
    on(
      'runs',
      (db.select(
        db.productionRuns,
      )..orderBy([(r) => OrderingTerm.desc(r.runDate), (r) => OrderingTerm.desc(r.id)])).watch(),
      (v) => runs = v,
    );
    on('rl', db.select(db.productionRunLines).watch(), (v) => runLines = v);
    on('cust', (db.select(db.customers)..orderBy([(c) => OrderingTerm.asc(c.name)])).watch(), (v) => customers = v);
    on(
      'sales',
      (db.select(db.sales)..orderBy([(x) => OrderingTerm.desc(x.date), (x) => OrderingTerm.desc(x.id)])).watch(),
      (v) => sales = v,
    );
    on('sl', db.select(db.saleLines).watch(), (v) => saleLines = v);
    on(
      'cn',
      (db.select(db.creditNotes)..orderBy([(c) => OrderingTerm.desc(c.date), (c) => OrderingTerm.desc(c.id)])).watch(),
      (v) => creditNotes = v,
    );
    on('cnl', db.select(db.creditNoteLines).watch(), (v) => creditNoteLines = v);
    on(
      'dn',
      (db.select(db.debitNotes)..orderBy([(c) => OrderingTerm.desc(c.date), (c) => OrderingTerm.desc(c.id)])).watch(),
      (v) => debitNotes = v,
    );
    on('dnl', db.select(db.debitNoteLines).watch(), (v) => debitNoteLines = v);
    on(
      'spay',
      (db.select(
        db.supplierPayments,
      )..orderBy([(p) => OrderingTerm.asc(p.date), (p) => OrderingTerm.asc(p.id)])).watch(),
      (v) => supplierPayments = v,
    );
    on('alias', db.select(db.itemAliases).watch(), (v) => itemAliases = v);
    on(
      'rev',
      (db.select(db.revisions)..orderBy([(r) => OrderingTerm.asc(r.at), (r) => OrderingTerm.asc(r.id)])).watch(),
      (v) => revisions = v,
    );
    on(
      'ch',
      (db.select(
        db.salesChannels,
      )..orderBy([(c) => OrderingTerm.asc(c.sortOrder), (c) => OrderingTerm.asc(c.id)])).watch(),
      (v) => channels = v,
    );
    on(
      'exp',
      (db.select(db.expenses)
            ..where((e) => e.removed.equals(false))
            ..orderBy([(e) => OrderingTerm.desc(e.date), (e) => OrderingTerm.desc(e.id)]))
          .watch(),
      (v) => expenses = v,
    );
    on('pay', (db.select(db.payments)..orderBy([(p) => OrderingTerm.asc(p.date)])).watch(), (v) => payments = v);
    on('pl', db.select(db.purchaseBillLines).watch(), (v) => purchaseLines = v);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  List<ChannelRow> get activeChannels => channels.where((c) => c.active).toList();

  /// Business switches and words (docs/04); old books: from their industry.
  BusinessSwitches get switches => business == null ? switchesFromPack('food') : switchesOf(business!);

  /// Words, defaults and rules the screens use, from how the business works
  /// and its switches (no industry list).
  IndustryPack get pack => business == null ? packById('food') : profileOf(business!);

  /// Modules this business uses (master plan §4.3).
  Set<Module> get modules => modulesFromText(business?.modules) ?? defaultModules(pack);
  bool uses(Module m) => modules.contains(m) && canUse(m);

  /// Modules this business can switch on (all of them today).
  bool canUse(Module m) => true;

  /// Bills take this item out of stock (docs R11a).
  /// Selling prices are typed and shown including GST (docs R26a).
  bool get pricesInclGst => salesSvc.chargesGst && (business?.pricesInclGst ?? true);

  bool tracksStock(int itemId) => uses(Module.stock) && (item(itemId)?.trackStock ?? true);

  Map<int, ItemRow>? _itemById;
  ItemRow? item(int id) => (_itemById ??= {for (final i in items) i.id: i})[id];

  /// "Made on Counter PC" for an entry (docs/08 D) — only when the business
  /// uses more than one device, and only when the device is known.
  String? madeOnText(String? deviceId) {
    if (deviceId == null || pairedDevices.length < 2) return null;
    final d = pairedDevices.where((x) => x.deviceId == deviceId).firstOrNull;
    return d == null ? null : 'Made on ${d.name}';
  }

  /// "Made by Ravi on Counter PC" (docs/09): the person when known, the
  /// device when the business uses more than one; null when neither.
  String? madeText(String? by, String? on) {
    final who = by == null ? null : staff.where((s) => s.uid == by).firstOrNull?.name;
    final where = madeOnText(on)?.substring('Made on '.length);
    if (who == null && where == null) return null;
    if (who == null) return 'Made on $where';
    return where == null ? 'Made by $who' : 'Made by $who on $where';
  }

  /// An item's own prices per selling unit, before GST (docs R1b).
  Map<String, Rational> unitPricesOf(int itemId) => {
    for (final p in unitPrices.where((p) => p.itemId == itemId)) p.unit: p.price,
  };

  List<ItemRow> get activeItems => items.where((i) => !i.archived).toList();

  /// Active items kept in stock — what stock screens, counts and alerts show.
  List<ItemRow> get stockItems => activeItems.where((i) => i.trackStock).toList();

  UnitConverter converter(int itemId) {
    final it = item(itemId);
    if (it == null) throw ArgumentError('unknown item $itemId');
    final convs = [
      for (final c in conversions.where((c) => c.itemId == itemId))
        ItemConversion(c.fromQty, Units.parse(c.fromUnit), c.toQty, Units.parse(c.toUnit)),
    ];
    // Counted-pieces recipes: derive "N pcs = batch weight" unless the user
    // set an explicit piece weight (which then wins). docs R5a.
    final hasPieceWeight = convs.any(
      (c) =>
          (c.fromUnit == Units.pcs && c.toUnit.dimension == Dimension.mass) ||
          (c.toUnit == Units.pcs && c.fromUnit.dimension == Dimension.mass),
    );
    if (!hasPieceWeight) {
      final derived = _countedConversion(itemId);
      if (derived != null) convs.add(derived);
    }
    return UnitConverter(Units.parse(it.stockUnit), convs);
  }

  final _deriving = <int>{};

  ItemConversion? _countedConversion(int itemId) {
    final f = formulaForItem(itemId);
    if (f == null || f.outputMode != OutputMode.counted || f.outputQty <= zero) return null;
    if (!_deriving.add(itemId)) return null; // guard against recipe loops
    try {
      final grams = inputGramsOf(_lines(f), this) * pct(f.yieldPct);
      return grams > zero ? ItemConversion(f.outputQty, Units.pcs, grams, Units.g) : null;
    } on Object {
      return null;
    } finally {
      _deriving.remove(itemId);
    }
  }

  /// Estimated weight per piece for a counted recipe, in grams.
  Rational? countedPieceGrams(FormulaRow f) {
    if (f.outputMode != OutputMode.counted || f.outputQty <= zero) return null;
    final grams = inputGramsOf(_lines(f), this) * pct(f.yieldPct);
    return grams > zero ? grams / f.outputQty : null;
  }

  FormulaRow? formulaForItem(int itemId) {
    for (final f in formulas) {
      if (f.outputItemId == itemId) return f;
    }
    return null;
  }

  List<FormulaLineRow> linesOf(int formulaId) => formulaLines.where((l) => l.formulaId == formulaId).toList();

  List<DirectCostRow> directCostsOf(int formulaId) => directCosts.where((c) => c.formulaId == formulaId).toList();

  List<FormulaLine> _lines(FormulaRow f) => [
    for (final l in linesOf(f.id)) FormulaLine('${l.itemId}', l.qty, Units.parse(l.unit), wastagePct: l.wastagePct),
  ];

  /// Batch output in the formula's output unit. In "from ingredients" mode
  /// it is ingredient weight × yield % (docs R5a); otherwise as entered.
  Rational outputQtyOf(FormulaRow f) {
    if (f.outputMode != OutputMode.fromIngredients) return f.outputQty;
    final grams = inputGramsOf(_lines(f), this);
    if (grams == zero) {
      throw ArgumentError('Add ingredients with a weight to calculate the batch output');
    }
    return outputForYield(grams, f.yieldPct, Units.parse(f.outputUnit), converter(f.outputItemId));
  }

  Formula buildFormula(FormulaRow f) => Formula(
    id: 'f${f.id}',
    outputItemId: '${f.outputItemId}',
    outputQty: outputQtyOf(f),
    outputUnit: Units.parse(f.outputUnit),
    lines: _lines(f),
    directCosts: [for (final c in directCostsOf(f.id)) DirectCost(c.name, c.amount, perOutputUnit: c.perUnit)],
  );

  /// Explicit piece weight in grams ("1 pcs = 30 g") set by the user.
  Rational? pieceGrams(int itemId) {
    for (final c in conversions.where((c) => c.itemId == itemId)) {
      if (c.fromUnit == 'pcs' && c.toUnit == 'g') return c.toQty / c.fromQty;
    }
    try {
      final explicit = UnitConverter(Units.parse(item(itemId)!.stockUnit), [
        for (final c in conversions.where((c) => c.itemId == itemId))
          ItemConversion(c.fromQty, Units.parse(c.fromUnit), c.toQty, Units.parse(c.toUnit)),
      ]);
      return explicit.factor(Units.pcs, Units.g);
    } on UnitConversionError {
      return null;
    }
  }

  // ---- CostCatalog ----
  @override
  UnitConverter converterFor(String itemId) => converter(int.parse(itemId));

  @override
  Formula? formulaFor(String itemId) {
    final f = formulaForItem(int.parse(itemId));
    return f == null ? null : buildFormula(f);
  }

  /// docs R4: on-hand average → last purchase → standard cost. Purchases
  /// arrive in M2; until then the user-entered standard cost is used.
  @override
  Rational? purchasedUnitCost(String itemId) =>
      inventory.averageCost(itemId) ?? inventory.lastUnitCost(itemId) ?? item(int.parse(itemId))?.standardCost;

  /// Where the planning cost comes from — shown to the user.
  String costSource(String itemId) {
    if (inventory.averageCost(itemId) != null) return 'stock average';
    if (inventory.lastUnitCost(itemId) != null) return 'last purchase';
    if (item(int.parse(itemId))?.standardCost != null) return 'typed cost';
    return 'missing';
  }

  /// Last purchase line for an item (latest bill date), for price alerts.
  PurchaseLineRow? lastPurchaseLine(int itemId, {int? excludingBill}) {
    final bills = {for (final b in purchaseBills) b.id: b};
    PurchaseLineRow? best;
    DateTime? bestDate;
    for (final l in purchaseLines) {
      if (l.itemId != itemId || l.billId == excludingBill) continue;
      final b = bills[l.billId];
      if (b == null || b.reversed) continue;
      if (bestDate == null || b.billDate.isAfter(bestDate) || (b.billDate == bestDate && l.id > best!.id)) {
        best = l;
        bestDate = b.billDate;
      }
    }
    return best;
  }

  /// FSSAI mark of an item: its own, else the business default (pure veg →
  /// veg, non-veg → non-veg). Null = not set / not a food business.
  FoodMark? foodMarkOf(ItemRow i) {
    if (!pack.foodLabels) return null;
    return i.foodMark ??
        switch (business?.diet) {
          Diet.veg => FoodMark.veg,
          Diet.nonVeg => FoodMark.nonVeg,
          _ => null,
        };
  }

  SoldAs soldAsOf(ItemRow i) => i.soldAs ?? business?.soldAs ?? SoldAs.packed;

  /// Item with this barcode number (GTIN), if any.
  ItemRow? itemByGtin(String code) {
    final c = code.trim();
    if (c.isEmpty) return null;
    // UPC-A (12 digits) is the same code as EAN-13 with a leading 0.
    final forms = {c, if (c.length == 12) '0$c', if (c.length == 13 && c.startsWith('0')) c.substring(1)};
    return items.where((i) => !i.archived && i.gtin.isNotEmpty && forms.contains(i.gtin)).firstOrNull;
  }

  /// Stock class of an item (docs R22): the owner's choice, else from how
  /// the item is used.
  StockClass stockClassOfItem(ItemRow i) => stockClassOf(
    kind: i.kind,
    usedInRecipe: formulaLines.any((l) => l.itemId == i.id),
    // Without Making nothing goes into a recipe: bought goods are for resale.
    sold: !uses(Module.making) || i.salePrice != null || saleLines.any((l) => l.itemId == i.id),
    category: i.category,
    override: i.stockClass,
  );

  /// Price points for one item from all current purchase bills (docs R20).
  /// Supplier key is the supplier id as text; [supplierLabel] names it.
  List<PricePoint> pricePoints(int itemId, {int? supplierId}) {
    final bills = {for (final b in purchaseBills) b.id: b};
    return [
      for (final l in purchaseLines)
        if (l.itemId == itemId)
          if (bills[l.billId] case final b? when !b.reversed && (supplierId == null || b.supplierId == supplierId))
            PricePoint(
              date: b.billDate,
              supplier: b.supplierId?.toString(),
              billRef: b.billNo.isEmpty ? '#${b.id}' : b.billNo,
              stockQty: l.stockQty,
              landedValue: l.landedValue,
              seq: l.id,
            ),
    ];
  }

  PriceHistory priceHistory(int itemId) => PriceHistory.of(pricePoints(itemId));

  /// Supplier name for a [PricePoint.supplier] key.
  String supplierLabel(String? key) {
    if (key == null) return 'No supplier';
    final id = int.tryParse(key);
    return suppliers.where((s) => s.id == id).firstOrNull?.name ?? 'Supplier #$key';
  }

  /// Items bought from a supplier, most recently bought first.
  List<(ItemRow, PriceHistory)> itemsBoughtFrom(int supplierId) {
    final ids = <int>{
      for (final b in purchaseBills.where((b) => b.supplierId == supplierId && !b.reversed))
        for (final l in purchaseLines.where((l) => l.billId == b.id)) l.itemId,
    };
    final out = [
      for (final id in ids)
        if (item(id) case final it?) (it, PriceHistory.of(pricePoints(id, supplierId: supplierId))),
    ]..removeWhere((x) => x.$2.isEmpty);
    out.sort((a, b) {
      final c = b.$2.latest!.date.compareTo(a.$2.latest!.date);
      return c != 0 ? c : a.$1.name.compareTo(b.$1.name);
    });
    return out;
  }

  /// Earliest expiry among lots that still have stock.
  DateTime? nearestExpiry(int itemId) {
    DateTime? e;
    for (final l in inventory.lotsOf('$itemId')) {
      if (l.remainingQty <= zero || l.expiry == null) continue;
      if (e == null || l.expiry!.isBefore(e)) e = l.expiry;
    }
    return e;
  }

  String nameOf(String itemId) => item(int.parse(itemId))?.name ?? '?';

  // ---------------- Low stock & reorder (docs R10) ----------------

  /// Delivery days of the supplier this item was last bought from (default 2).
  int leadDaysFor(int itemId) {
    final last = lastPurchaseLine(itemId);
    if (last == null) return 2;
    final bill = purchaseBills.where((b) => b.id == last.billId).firstOrNull;
    return suppliers.where((s) => s.id == bill?.supplierId).firstOrNull?.leadDays ?? 2;
  }

  /// Alert level for an item: the owner's minimum, else an automatic reorder
  /// point from the last 30 days of usage (needs ≥ 14 days of history).
  ReorderInfo? reorderInfo(int itemId) {
    final it = item(itemId);
    if (it == null || it.archived) return null;
    final onHand = inventory.onHand('$itemId');
    if (it.minStock != null) {
      final low = onHand <= it.minStock!;
      return ReorderInfo(it.minStock!, 'your minimum', low, low ? maxR(it.minStock! * di(2) - onHand, zero) : zero);
    }
    final avg = averageDailyUsage(inventory, '$itemId', asOf: DateTime.now());
    if (avg == null || avg <= zero) return null;
    final a = reorderAdvice(
      avgDailyUsage: avg,
      onHand: onHand,
      leadDays: leadDaysFor(itemId),
      safetyDays: 2,
      coverDays: 7,
    );
    return ReorderInfo(a.reorderPoint, 'based on usage', a.shouldReorder, a.suggestedQty);
  }

  List<ItemRow> get lowStockItems => stockItems.where((i) => reorderInfo(i.id)?.low ?? false).toList();

  // ---------------- Batches possible (docs R6a) ----------------

  /// Whole batches of [f] possible from current stock. Sub-recipe items count
  /// their stock plus what their own recipe could make.
  BatchCapacity? capacity(FormulaRow f, {int depth = 0}) {
    if (depth > 6) return null;
    try {
      final plan = FormulaCoster(this).cost(buildFormula(f));
      final need = [for (final l in plan.lines) l.issuedStockQty];
      final have = <Rational>[];
      for (final l in plan.lines) {
        final id = int.parse(l.line.itemId);
        var avail = maxR(inventory.onHand('$id'), zero);
        final sub = formulaForItem(id);
        if (sub != null) {
          final subCap = capacity(sub, depth: depth + 1);
          if (subCap != null) {
            avail += Rational(subCap.batches) * FormulaCoster(this).cost(buildFormula(sub)).outputStockQty;
          }
        }
        have.add(avail);
      }
      return batchCapacity(need, have);
    } catch (_) {
      return null;
    }
  }
}

/// Gives every widget access to the database and the live store.
class ReorderInfo {
  /// Stock level at which to reorder (stock unit).
  final Rational level;
  final String source;
  final bool low;

  /// Suggested quantity to buy now (stock unit).
  final Rational suggest;
  ReorderInfo(this.level, this.source, this.low, this.suggest);
}

class AppScope extends InheritedNotifier<RiekiStore> {
  const AppScope({super.key, required RiekiStore store, required super.child}) : super(notifier: store);

  static RiekiStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static RiekiStore read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

/// A business's switches: saved ones, else worked out from its old industry.
BusinessSwitches switchesOf(BusinessRow b) => BusinessSwitches.fromText(b.switches) ?? switchesFromPack(b.packId);

/// What screens and printouts use for this business (docs/04).
IndustryPack profileOf(BusinessRow b) => businessProfile(b.type, switchesOf(b));
