import 'dart:math';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rieki_core/rieki_core.dart';

part 'db.g.dart';

/// Exact decimals are stored as TEXT (e.g. "30.468750"), never REAL.
class RationalConverter extends TypeConverter<Rational, String> {
  const RationalConverter();
  @override
  Rational fromSql(String fromDb) => d(fromDb);
  @override
  String toSql(Rational value) => fixed(value, 6);
}

const _r = RationalConverter();

final _rand = Random.secure();

/// A permanent id (docs/08): 24 random hex characters, made once, the same
/// on every device, never reused.
String newUid() => [for (var i = 0; i < 12; i++) _rand.nextInt(256).toRadixString(16).padLeft(2, '0')].join();

/// Every record that travels between devices (docs/08 A, schema v32).
mixin Uid on Table {
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

/// Documents: the device the entry was made on (docs/08 D, schema v32);
/// null for entries made before 1.4.
mixin MadeOn on Table {
  TextColumn get madeOn => text().nullable()();

  /// Who made it: the staff member's uid (docs/09, schema v33); null when
  /// the business has no team or before 1.5.
  TextColumn get madeBy => text().nullable()();
}

/// Single row (id = 1): the business profile chosen in the setup wizard.
@DataClassName('BusinessRow')
class Businesses extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get type => textEnum<BusinessType>()();
  TextColumn get gstScheme => textEnum<GstScheme>()();
  TextColumn get stateCode => text().withLength(min: 2, max: 2)();
  TextColumn get gstin => text().nullable()();
  TextColumn get packId => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Printed on invoices (schema v9).
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get email => text().withDefault(const Constant(''))();

  /// UPI ID for a "scan to pay" QR on invoices, e.g. shop@okicici.
  TextColumn get upiId => text().withDefault(const Constant(''))();
  TextColumn get invoiceNote => text().withDefault(const Constant(''))();

  /// Ledger names for the Tally export, as JSON (schema v13). Empty = defaults.
  TextColumn get tallyLedgers => text().withDefault(const Constant(''))();

  /// Legal name as on the GST registration, when the business trades under
  /// another name (schema v22). Printed under the name on bills. '' = same.
  TextColumn get legalName => text().withDefault(const Constant(''))();

  /// Food businesses (schema v25): pure veg, non-veg or both — the default
  /// veg mark of items. Null = not asked (non-food).
  TextColumn get diet => textEnum<Diet>().nullable()();

  /// FSSAI licence / registration number (14 digits), printed on bills.
  TextColumn get fssaiNo => text().withDefault(const Constant(''))();

  /// How products are usually sold; items can differ.
  TextColumn get soldAs => textEnum<SoldAs>().withDefault(Constant(SoldAs.packed.name))();

  /// Modules switched on, "billing,stock,…" (schema v27, master plan §4.3).
  /// Null = never chosen: the industry's defaults, so older books keep
  /// everything they had.
  TextColumn get modules => text().nullable()();

  /// Selling prices are typed including GST (schema v28, docs R26a). They
  /// are still stored before GST; only typing and showing change.
  BoolColumn get pricesInclGst => boolean().withDefault(const Constant(true))();

  /// Team (docs/09, schema v33): a discount above this % needs approval
  /// for staff without that right; minutes idle before "Who is using
  /// Rieki?" again (0 = never).
  TextColumn get teamDiscountLimit => text().map(_r).withDefault(const Constant('5'))();
  IntColumn get teamIdleMinutes => integer().withDefault(const Constant(5))();

  /// Business switches + chosen words, "food,expiry,words=recipe" (schema
  /// v29, docs/04). Null = never saved: worked out once from [packId], so
  /// older books keep exactly what they had.
  TextColumn get switches => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Stored by name — append only.
enum Diet { veg, nonVeg, mixed }

/// FSSAI symbol on a food item (egg counts as non-veg).
enum FoodMark { veg, nonVeg }

/// Sold in packs (labelled), loose by weight (from the counter), or both.
enum SoldAs { packed, loose, both }

@DataClassName('ItemRow')
class Items extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get kind => textEnum<ItemKind>()();
  TextColumn get category => text().withDefault(const Constant(''))();
  TextColumn get stockUnit => text()();
  TextColumn get tracking => textEnum<Tracking>()();
  BoolColumn get expiryTracked => boolean().withDefault(const Constant(false))();
  IntColumn get shelfLifeDays => integer().nullable()();
  BoolColumn get warrantyTracked => boolean().withDefault(const Constant(false))();
  IntColumn get warrantyMonths => integer().nullable()();
  TextColumn get gstRate => text().map(_r)();
  TextColumn get hsn => text().withDefault(const Constant(''))();

  /// Planning cost per stock unit until purchases exist (docs R4).
  TextColumn get standardCost => text().map(_r).nullable()();
  TextColumn get salePrice => text().map(_r).nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  /// Alert when stock falls to this level (stock unit). Null = automatic
  /// suggestion from usage once there is enough history (schema v9).
  TextColumn get minStock => text().map(_r).nullable()();

  /// Owner's stock class for audits and the books (schema v16); null =
  /// automatic (docs R22).
  TextColumn get stockClass => textEnum<StockClass>().nullable()();

  /// Food mark; null = the business default (pure veg → veg). Schema v25.
  TextColumn get foodMark => textEnum<FoodMark>().nullable()();

  /// Null = the business default.
  TextColumn get soldAs => textEnum<SoldAs>().nullable()();

  /// Barcode number (GTIN / EAN) printed on the pack; '' = none.
  TextColumn get gtin => text().withDefault(const Constant(''))();

  /// Bills take it out of stock (schema v27). Off for services and things
  /// not kept on a shelf: a bill line then moves no stock and costs the
  /// item's own cost (docs R11a). Also off for every item while the Stock
  /// module is off.
  BoolColumn get trackStock => boolean().withDefault(const Constant(true))();

  // ---- packing label (schema v26, docs R25) ----

  /// Allergen keys, comma separated ("milk,nuts"); '' = not set.
  TextColumn get allergens => text().withDefault(const Constant(''))();

  /// Net quantity of one pack, e.g. 250 g. Null = not a packed product.
  TextColumn get packQty => text().map(_r).nullable()();
  TextColumn get packUnit => text().withDefault(const Constant(''))();

  /// MRP of one pack, incl. all taxes. Null = from the selling price.
  TextColumn get mrp => text().map(_r).nullable()();

  /// "Store in a cool, dry place" etc.
  TextColumn get storage => text().withDefault(const Constant(''))();

  /// Owner's own ingredients wording; '' = from the recipe.
  TextColumn get ingredientsText => text().withDefault(const Constant(''))();
}

@DataClassName('ConversionRow')
class ItemConversions extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId => integer().references(Items, #id, onDelete: KeyAction.cascade)();
  TextColumn get fromQty => text().map(_r)();
  TextColumn get fromUnit => text()();
  TextColumn get toQty => text().map(_r)();
  TextColumn get toUnit => text()();
}

/// docs R1b — an item's own price for another selling unit ("1 box ₹130"
/// for kaju kept in kg), before GST like every price. Schema v30. A unit
/// without a row here sells at the stock price converted (R1).
@DataClassName('UnitPriceRow')
class ItemUnitPrices extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId => integer().references(Items, #id, onDelete: KeyAction.cascade)();
  TextColumn get unit => text()();
  TextColumn get price => text().map(_r)();
}

@DataClassName('SupplierRow')
class Suppliers extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get gstin => text().nullable()();
  TextColumn get stateCode => text().nullable()();
  TextColumn get address => text().withDefault(const Constant(''))();
  IntColumn get leadDays => integer().withDefault(const Constant(2))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  /// What the business owed this supplier before using Rieki (schema v12).
  TextColumn get openingDue => text().map(_r).withDefault(const Constant('0'))();
}

@DataClassName('FormulaRow')
class Formulas extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get outputItemId => integer().unique().references(Items, #id, onDelete: KeyAction.cascade)();
  TextColumn get outputQty => text().map(_r)();
  TextColumn get outputUnit => text()();
  TextColumn get overheadPerUnit => text().map(_r).withDefault(const Constant('0'))();

  /// How the batch output is decided (schema v2).
  TextColumn get outputMode => textEnum<OutputMode>().withDefault(Constant(OutputMode.weighed.name))();

  /// Used when outputMode = fromIngredients. 100 = no process loss.
  TextColumn get yieldPct => text().map(_r).withDefault(const Constant('100'))();
}

/// fromIngredients: output = ingredient weight × yield %.
/// weighed: output entered by the user (e.g. weighed after a real batch).
/// counted: output = pieces counted (hand-made items like ladoo); weight per
///          piece is estimated from ingredient weight × yield %.
/// Stored by name — append new values only, never rename.
enum OutputMode { fromIngredients, weighed, counted }

@DataClassName('FormulaLineRow')
class FormulaLines extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get formulaId => integer().references(Formulas, #id, onDelete: KeyAction.cascade)();
  IntColumn get sortOrder => integer()();
  IntColumn get itemId => integer().references(Items, #id)();
  TextColumn get qty => text().map(_r)();
  TextColumn get unit => text()();
  TextColumn get wastagePct => text().map(_r).withDefault(const Constant('0'))();
}

@DataClassName('DirectCostRow')
class FormulaDirectCosts extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get formulaId => integer().references(Formulas, #id, onDelete: KeyAction.cascade)();
  IntColumn get sortOrder => integer()();
  TextColumn get name => text()();
  TextColumn get amount => text().map(_r)();
  BoolColumn get perUnit => boolean().withDefault(const Constant(false))();
}

// ---------------- M2: purchases & stock (schema v3) ----------------

@DataClassName('PurchaseBillRow')
class PurchaseBills extends Table with Uid, MadeOn {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get supplierId => integer().nullable().references(Suppliers, #id)();
  TextColumn get billNo => text().withDefault(const Constant(''))();
  DateTimeColumn get billDate => dateTime()();

  /// Snapshot of the business GST scheme at posting time.
  TextColumn get gstScheme => textEnum<GstScheme>()();
  BoolColumn get interState => boolean().withDefault(const Constant(false))();
  TextColumn get billDiscount => text().map(_r).withDefault(const Constant('0'))();
  TextColumn get taxable => text().map(_r)();
  TextColumn get gst => text().map(_r)();
  TextColumn get charges => text().map(_r)();
  TextColumn get payable => text().map(_r)();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get reversed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// From a scanned e-invoice QR (schema v5).
  TextColumn get irn => text().nullable()();
  TextColumn get eInvoiceTotal => text().map(_r).nullable()();

  /// False: bought without a GST bill (schema v23) — no GST, no credit,
  /// the amount paid is the cost.
  BoolColumn get gstBill => boolean().withDefault(const Constant(true))();
}

@DataClassName('PurchaseLineRow')
class PurchaseBillLines extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get billId => integer().references(PurchaseBills, #id)();
  IntColumn get itemId => integer().references(Items, #id)();
  TextColumn get qty => text().map(_r)();
  TextColumn get unit => text()();
  TextColumn get rate => text().map(_r)();
  BoolColumn get rateIncludesTax => boolean().withDefault(const Constant(false))();
  TextColumn get lineDiscount => text().map(_r).withDefault(const Constant('0'))();
  TextColumn get gstRate => text().map(_r)();
  BoolColumn get itcEligible => boolean().withDefault(const Constant(true))();
  TextColumn get taxable => text().map(_r)();
  TextColumn get gst => text().map(_r)();
  TextColumn get landedValue => text().map(_r)();
  TextColumn get stockQty => text().map(_r)();
  TextColumn get lotId => text()();
}

@DataClassName('PurchaseChargeRow')
class PurchaseCharges extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get billId => integer().references(PurchaseBills, #id)();
  TextColumn get name => text()();
  TextColumn get amount => text().map(_r)();
}

/// A batch / lot of stock. Balances are never stored — they are derived
/// from [StockMovements] (append-only ledger, docs R3).
@DataClassName('LotRow')
class Lots extends Table with Uid {
  TextColumn get id => text()();
  IntColumn get itemId => integer().references(Items, #id)();
  DateTimeColumn get receivedAt => dateTime()();
  DateTimeColumn get expiry => dateTime().nullable()();
  TextColumn get batchNo => text().withDefault(const Constant(''))();
  DateTimeColumn get mfgDate => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Append-only. Never updated or deleted; corrections are reversal rows.
@DataClassName('MovementRow')
class StockMovements extends Table with Uid {
  /// Equals the engine sequence number (assigned by the engine, not SQLite).
  IntColumn get id => integer()();
  IntColumn get itemId => integer().references(Items, #id)();
  TextColumn get lotId => text().nullable()();
  TextColumn get type => textEnum<MovementType>()();
  TextColumn get qty => text().map(_r)();
  TextColumn get value => text().map(_r)();
  DateTimeColumn get at => dateTime()();
  TextColumn get ref => text().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  BoolColumn get estimated => boolean().withDefault(const Constant(false))();
  IntColumn get reverses => integer().nullable()();

  /// Wall-clock time it was posted, ms since epoch (schema v27). `at` is the
  /// document date (can be backdated); this is when it really happened — a
  /// helper's entries keep the helper's time. Null on older rows. Used to
  /// apply a synced count as of when it was counted (docs R22a).
  IntColumn get postedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Every physical count (schema v27), even one that matched the book. A
/// helper's entry that reaches main late but happened before a count here is
/// already in what was counted (docs R22a).
@DataClassName('StockCountRow')
class StockCounts extends Table with Uid, MadeOn {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId => integer().references(Items, #id)();

  /// When the shelf was counted, ms since epoch (the counting device's clock).
  IntColumn get countedAt => integer()();
  TextColumn get counted => text().map(_r)();
  TextColumn get note => text().withDefault(const Constant(''))();
}

// ---------------- M3: production (schema v4) ----------------

@DataClassName('RunRow')
class ProductionRuns extends Table with Uid, MadeOn {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get formulaId => integer().nullable()();
  IntColumn get outputItemId => integer().references(Items, #id)();
  DateTimeColumn get runDate => dateTime()();
  TextColumn get batches => text().map(_r)();

  /// As entered (e.g. 80 pcs or 2.3 kg) and in the item's stock unit.
  TextColumn get outputQty => text().map(_r)();
  TextColumn get outputUnit => text()();
  TextColumn get outputStockQty => text().map(_r)();
  TextColumn get plannedStockQty => text().map(_r)();
  TextColumn get materialCost => text().map(_r)();
  TextColumn get directCost => text().map(_r)();
  TextColumn get totalCost => text().map(_r)();
  TextColumn get standardUnitCost => text().map(_r)();
  TextColumn get lotId => text()();
  IntColumn get parentRunId => integer().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get reversed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('RunLineRow')
class ProductionRunLines extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get runId => integer().references(ProductionRuns, #id)();
  IntColumn get itemId => integer().references(Items, #id)();
  TextColumn get plannedQty => text().map(_r)();
  TextColumn get actualQty => text().map(_r)();
  TextColumn get plannedUnitCost => text().map(_r)();
  TextColumn get actualCost => text().map(_r)();
}

// ---------------- M4: sales & customers (schema v6) ----------------

enum CustomerType { retail, business }

enum PayMode { cash, upi, card, bank }

/// Sales channel, for reports (stored by name — append only).
enum SaleChannel { counter, dealer, swiggy, zomato, website, order }

@DataClassName('CustomerRow')
class Customers extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get gstin => text().nullable()();
  TextColumn get stateCode => text().nullable()();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get type => textEnum<CustomerType>()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  /// Amount the customer already owed before using Rieki (schema v11).
  TextColumn get openingDue => text().map(_r).withDefault(const Constant('0'))();
}

@DataClassName('SaleRow')
class Sales extends Table with Uid, MadeOn {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceNo => text().unique()();
  DateTimeColumn get date => dateTime()();
  IntColumn get customerId => integer().nullable().references(Customers, #id)();

  /// Snapshots printed on the invoice.
  TextColumn get customerName => text().withDefault(const Constant('Walk-in customer'))();
  TextColumn get customerGstin => text().nullable()();
  TextColumn get placeOfSupply => text()();
  BoolColumn get interState => boolean()();
  TextColumn get channel => textEnum<SaleChannel>()();
  TextColumn get taxable => text().map(_r)();
  TextColumn get cgst => text().map(_r)();
  TextColumn get sgst => text().map(_r)();
  TextColumn get igst => text().map(_r)();
  TextColumn get roundOff => text().map(_r)();
  TextColumn get total => text().map(_r)();
  TextColumn get costOfGoods => text().map(_r)();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get cancelled => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Owner-defined channel (schema v8). `channel` above is legacy.
  TextColumn get channelName => text().withDefault(const Constant('Counter'))();
  TextColumn get commission => text().map(_r).withDefault(const Constant('0'))();
}

@DataClassName('SaleLineRow')
class SaleLines extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get itemId => integer().references(Items, #id)();
  TextColumn get qty => text().map(_r)();
  TextColumn get unit => text()();
  TextColumn get price => text().map(_r)();
  BoolColumn get priceIncludesTax => boolean()();
  TextColumn get discount => text().map(_r).withDefault(const Constant('0'))();
  TextColumn get gstRate => text().map(_r)();
  TextColumn get hsn => text().withDefault(const Constant(''))();
  TextColumn get taxable => text().map(_r)();
  TextColumn get cgst => text().map(_r)();
  TextColumn get sgst => text().map(_r)();
  TextColumn get igst => text().map(_r)();
  TextColumn get stockQty => text().map(_r)();
  TextColumn get cost => text().map(_r)();

  /// This line took the goods out of stock (schema v27); a return puts them
  /// back only then.
  BoolColumn get stocked => boolean().withDefault(const Constant(true))();
}

/// Money received: at billing time (saleId set) or later against dues.
@DataClassName('PaymentRow')
class Payments extends Table with Uid, MadeOn {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get customerId => integer().nullable().references(Customers, #id)();
  IntColumn get saleId => integer().nullable().references(Sales, #id)();
  TextColumn get amount => text().map(_r)();
  TextColumn get mode => textEnum<PayMode>()();
  TextColumn get note => text().withDefault(const Constant(''))();
  BoolColumn get cancelled => boolean().withDefault(const Constant(false))();
}

// ---------------- M5: expenses & capital (schema v7) ----------------

enum ExpenseKind { expense, investment }

@DataClassName('ExpenseRow')
class Expenses extends Table with Uid, MadeOn {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  TextColumn get kind => textEnum<ExpenseKind>()();
  TextColumn get category => text()();
  TextColumn get amount => text().map(_r)();
  TextColumn get mode => textEnum<PayMode>()();
  TextColumn get note => text().withDefault(const Constant(''))();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
}

// ---------------- Configurable sales channels (schema v8) ----------------

@DataClassName('ChannelRow')
class SalesChannels extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();

  /// Commission % on the value before GST (marketplaces, agents…).
  TextColumn get commissionPct => text().map(_r).withDefault(const Constant('0'))();
  TextColumn get feePerBill => text().map(_r).withDefault(const Constant('0'))();

  /// Prices on this channel normally include GST (counter / MRP style).
  BoolColumn get pricesIncludeTax => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

// ---------------- Sales returns / credit notes (schema v10) ----------------

@DataClassName('CreditNoteRow')
class CreditNotes extends Table with Uid, MadeOn {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get noteNo => text().unique()();
  DateTimeColumn get date => dateTime()();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get customerId => integer().nullable().references(Customers, #id)();
  TextColumn get taxable => text().map(_r)();
  TextColumn get cgst => text().map(_r)();
  TextColumn get sgst => text().map(_r)();
  TextColumn get igst => text().map(_r)();
  TextColumn get roundOff => text().map(_r)();
  TextColumn get total => text().map(_r)();

  /// Cost of goods put back into stock (reduces cost of goods sold).
  TextColumn get restockedCost => text().map(_r)();

  /// How the money went back: null = reduced the customer's dues.
  TextColumn get refundMode => textEnum<PayMode>().nullable()();
  TextColumn get reason => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('CreditNoteLineRow')
class CreditNoteLines extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get noteId => integer().references(CreditNotes, #id)();
  IntColumn get saleLineId => integer().references(SaleLines, #id)();
  IntColumn get itemId => integer().references(Items, #id)();

  /// In the bill's unit, and in the item's stock unit.
  TextColumn get qty => text().map(_r)();
  TextColumn get stockQty => text().map(_r)();
  TextColumn get taxable => text().map(_r)();
  TextColumn get cgst => text().map(_r)();
  TextColumn get sgst => text().map(_r)();
  TextColumn get igst => text().map(_r)();

  /// Share of the line's cost of goods; restocked = went back to stock.
  TextColumn get cost => text().map(_r)();
  BoolColumn get restocked => boolean()();
}

// ---------------- Purchase returns / debit notes (schema v11) ----------------

@DataClassName('DebitNoteRow')
class DebitNotes extends Table with Uid, MadeOn {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get noteNo => text().unique()();
  DateTimeColumn get date => dateTime()();
  IntColumn get billId => integer().references(PurchaseBills, #id)();
  IntColumn get supplierId => integer().nullable().references(Suppliers, #id)();
  TextColumn get taxable => text().map(_r)();
  TextColumn get gst => text().map(_r)();

  /// Amount the supplier gives back (taxable + GST, rounded to paise).
  TextColumn get total => text().map(_r)();

  /// Stock value that left (landed cost, incl. freight share).
  TextColumn get stockValue => text().map(_r)();

  /// stockValue − cost recovered (usually the freight share): a loss.
  TextColumn get loss => text().map(_r)();
  TextColumn get settlement => text().withDefault(const Constant('refund'))();
  TextColumn get reason => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('DebitNoteLineRow')
class DebitNoteLines extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get noteId => integer().references(DebitNotes, #id)();
  IntColumn get billLineId => integer().references(PurchaseBillLines, #id)();
  IntColumn get itemId => integer().references(Items, #id)();
  TextColumn get qty => text().map(_r)();
  TextColumn get stockQty => text().map(_r)();
  TextColumn get taxable => text().map(_r)();
  TextColumn get gst => text().map(_r)();
  TextColumn get stockValue => text().map(_r)();
}

// ---------------- Supplier payables (schema v12) ----------------

/// Money paid to suppliers: at purchase time (billId set) or later.
@DataClassName('SupplierPaymentRow')
class SupplierPayments extends Table with Uid, MadeOn {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get supplierId => integer().nullable().references(Suppliers, #id)();
  IntColumn get billId => integer().nullable().references(PurchaseBills, #id)();
  TextColumn get amount => text().map(_r)();
  TextColumn get mode => textEnum<PayMode>()();
  TextColumn get note => text().withDefault(const Constant(''))();
  BoolColumn get cancelled => boolean().withDefault(const Constant(false))();
}

/// Edit history (schema v14): a snapshot of a bill before each edit. Bills
/// are edited in place (same number); the stock ledger gets reversals.
@DataClassName('RevisionRow')
class Revisions extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()(); // 'sale' | 'purchase'
  IntColumn get docId => integer()();
  DateTimeColumn get at => dateTime()();
  TextColumn get reason => text().withDefault(const Constant(''))();
  TextColumn get oldTotal => text().map(_r)();
  TextColumn get newTotal => text().map(_r)();

  /// JSON of the bill as it was before this edit (lines, payments).
  TextColumn get snapshot => text()();
}

/// How a supplier writes an item on their bills (schema v15), learned when
/// a bill read from a PDF or photo is posted (docs R21). supplierId null =
/// learned without a supplier.
@DataClassName('ItemAliasRow')
class ItemAliases extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get supplierId => integer().nullable()();

  /// normalizeItemText() of the bill text.
  TextColumn get billText => text()();
  IntColumn get itemId => integer().references(Items, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Wi-Fi sync role of this installation (schema v17, docs/07-sync-design.md).
enum DeviceRole { main, helper }

/// This installation's identity for Wi-Fi sync (schema v17). Always one
/// row, id 1. It belongs to the device, not the book: a helper keeps it when
/// it takes in the main device's book.
@DataClassName('DeviceRow')
class ThisDevice extends Table {
  IntColumn get id => integer()();
  TextColumn get deviceId => text()();
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get role => textEnum<DeviceRole>().withDefault(Constant(DeviceRole.main.name))();

  /// '' on the main device; one letter A–Z on a helper (INV-A/…).
  TextColumn get seriesCode => text().withDefault(const Constant(''))();

  /// Shared by all devices paired into one business; null until paired.
  TextColumn get pairingId => text().nullable()();

  /// Helper only: where the main device was last found, "192.168.1.5:47321"
  /// (schema v19). Always a local-network address.
  TextColumn get mainAddress => text().withDefault(const Constant(''))();

  /// Paper this device prints bills on (schema v24): A4, or an 80/58 mm
  /// thermal roll. Per device — the counter phone and the office PC differ.
  TextColumn get billPaper => textEnum<BillPaper>().withDefault(Constant(BillPaper.a4.name))();

  /// Desktop: the printer bills go to without asking ('' = ask each time).
  TextColumn get printerUrl => text().withDefault(const Constant(''))();

  /// Label paper this device prints packing labels on (schema v26).
  TextColumn get labelSize => textEnum<LabelSize>().withDefault(Constant(LabelSize.a4x21.name))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Bill paper (stored by name — append only).
enum BillPaper { a4, roll80, roll58 }

/// Packing label paper (stored by name — append only): one label per page
/// on a label printer, or a sheet of stickers on an A4 printer.
enum LabelSize { l50x25, l75x50, l100x50, l100x75, a4x12, a4x21, a4x65 }

/// What a helper recorded, waiting to be sent to the main device (v17).
/// `payload` is the original draft as JSON; `docNo` the number it got here.
@DataClassName('OutboxRow')
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Random, never repeats (schema v20): the main device's "already taken
  /// in" key. Row ids restart when a helper takes in a new book, so they
  /// can't be the key.
  TextColumn get uid => text().withDefault(const CustomExpression('(lower(hex(randomblob(12))))'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get kind => text()();
  TextColumn get payload => text()();
  TextColumn get docNo => text().withDefault(const Constant(''))();
}

/// On the main device: every helper record taken in, by key
/// "deviceId:outboxId" (schema v18). `error` set = could not be applied yet;
/// `payload` is kept so it can be retried after the cause is fixed.
@DataClassName('SyncLogRow')
class SyncLog extends Table {
  TextColumn get key => text()();
  TextColumn get kind => text()();
  TextColumn get docNo => text().withDefault(const Constant(''))();
  TextColumn get payload => text()();
  TextColumn get error => text().nullable()();
  DateTimeColumn get at => dateTime().withDefault(currentDateAndTime)();

  /// Ids this entry gave out, JSON {table: {helperId: mainId}} (schema v27).
  /// Loaded again when the helper resends after a lost reply, so its later
  /// entries still point at the right records.
  TextColumn get ids => text().nullable()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Every device of this business, the main one included (schema v19). Kept
/// in the book, so whichever device becomes main knows all the others.
/// `key` is the device's own secret (base64) for its encrypted messages.
/// A person who uses Rieki (docs/09, Rieki Pro). Synced, so anyone can log
/// in on any of the business's devices. The PIN is kept only as a salted,
/// slow hash.
@DataClassName('StaffRow')
class Staff extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get role => textEnum<Role>()();

  /// Rights as text ("bill,stock"); the owner always has all.
  TextColumn get rights => text()();
  TextColumn get pinHash => text()();
  TextColumn get pinSalt => text()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

/// "Ask the owner" allowed once (docs/09): who allowed what, for whom.
@DataClassName('ApprovalRow')
class Approvals extends Table with Uid {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get at => dateTime()();
  TextColumn get rightName => text()();

  /// Staff uids: who asked, who approved.
  TextColumn get forStaff => text()();
  TextColumn get byStaff => text()();
  TextColumn get detail => text().withDefault(const Constant(''))();
  TextColumn get madeOn => text().nullable()();
}

@DataClassName('PairedDeviceRow')
class PairedDevices extends Table {
  TextColumn get deviceId => text()();
  TextColumn get name => text()();
  TextColumn get seriesCode => text()();
  TextColumn get key => text()();
  DateTimeColumn get lastSync => dateTime().nullable()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {deviceId};
}

/// Rieki Pro for this business (schema v21): one row, id 1, kept in the book
/// so every synced device shares it. `raw` is the licence file as received
/// (empty for Play). `lastSeen` is the latest time Rieki ran on this book
/// (a clock set back can't revive an expired Pro).
@DataClassName('ProLicenceRow')
class ProLicence extends Table {
  IntColumn get id => integer()();
  TextColumn get source => text()();
  DateTimeColumn get proUntil => dateTime()();
  IntColumn get devices => integer()();
  TextColumn get business => text().withDefault(const Constant(''))();
  TextColumn get licenceId => text().withDefault(const Constant(''))();
  TextColumn get raw => text().withDefault(const Constant(''))();
  DateTimeColumn get lastSeen => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Small per-book counters, e.g. "billreads:2026-11" (schema v21).
@DataClassName('CounterRow')
class Counters extends Table {
  TextColumn get key => text()();
  IntColumn get value => integer()();

  @override
  Set<Column> get primaryKey => {key};
}

/// A bill parked at the counter ("Hold", 1.3): kept on this device only —
/// not synced, and kept when a helper takes in the main book. Schema v31.
@DataClassName('HeldBillRow')
class HeldBills extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get heldAt => dateTime()();
  TextColumn get label => text().withDefault(const Constant(''))();

  /// The bill as JSON (saleDraftToJson).
  TextColumn get draft => text()();
}

@DriftDatabase(
  tables: [
    ProLicence,
    Counters,
    HeldBills,
    Staff,
    Approvals,
    ThisDevice,
    Outbox,
    SyncLog,
    PairedDevices,
    Businesses,
    Items,
    ItemConversions,
    ItemUnitPrices,
    Suppliers,
    Formulas,
    FormulaLines,
    FormulaDirectCosts,
    PurchaseBills,
    PurchaseBillLines,
    PurchaseCharges,
    Lots,
    StockMovements,
    StockCounts,
    ProductionRuns,
    ProductionRunLines,
    Customers,
    Sales,
    SaleLines,
    Payments,
    Expenses,
    SalesChannels,
    CreditNotes,
    CreditNoteLines,
    DebitNotes,
    DebitNoteLines,
    SupplierPayments,
    Revisions,
    ItemAliases,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  static QueryExecutor _open() => driftDatabase(
    name: 'rieki',
    native: DriftNativeOptions(databasePath: databaseFilePath),
  );

  /// App-private data folder (e.g. ~/.local/share/com.gajangi.rieki on Linux,
  /// %APPDATA%\Gajangi Technologies\Rieki on Windows). Builds before the app
  /// ID became com.gajangi.rieki used another folder, and early builds stored
  /// the file in Documents; the data is moved here once.
  /// The open company's book file (docs/11-companies.md); the first company
  /// keeps the old name, so older installs and their backups are unchanged.
  static String bookFileName = 'rieki.sqlite';

  /// The open company's backup folder (in the data folder).
  static String backupFolderName = 'backups';

  static Future<String> databaseFilePath() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final target = File('${dir.path}/$bookFileName');
    // Old locations hold only the first company's book.
    if (bookFileName != 'rieki.sqlite') return target.path;
    if (!target.existsSync()) {
      for (final old in oldDataFolders(dir)) {
        if (moveOldDataFolder(old, dir)) break;
      }
    }
    if (!target.existsSync()) {
      try {
        final legacyDir = await getApplicationDocumentsDirectory();
        final legacy = File('${legacyDir.path}/rieki.sqlite');
        if (legacy.existsSync()) {
          for (final suffix in ['', '-wal', '-shm', '-journal']) {
            final f = File('${legacy.path}$suffix');
            if (!f.existsSync()) continue;
            final dest = '${target.path}$suffix';
            try {
              await f.rename(dest);
            } on FileSystemException {
              await f.copy(dest);
              await f.delete();
            }
          }
        }
      } on MissingPlatformDirectoryException {
        // No documents folder on this platform — nothing to migrate.
      }
    }
    return target.path;
  }

  @override
  int get schemaVersion => 33;

  /// Upgrade steps must be safe to re-run (e.g. after an interrupted update):
  /// add a column only if it is not there yet.
  Future<void> _addColumnIfMissing(Migrator m, TableInfo table, GeneratedColumn column) async {
    final cols = await customSelect('PRAGMA table_info(${table.actualTableName})').get();
    // No table yet (a much older book): a later step creates it whole.
    if (cols.isEmpty) return;
    if (cols.any((r) => r.read<String>('name') == column.name)) return;
    await m.addColumn(table, column);
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await _addColumnIfMissing(m, formulas, formulas.outputMode);
        await _addColumnIfMissing(m, formulas, formulas.yieldPct);
      }
      if (from < 3) {
        for (final TableInfo t in [purchaseBills, purchaseBillLines, purchaseCharges, lots, stockMovements]) {
          await m.createTable(t);
        }
      }
      if (from < 4) {
        await m.createTable(productionRuns);
        await m.createTable(productionRunLines);
      }
      if (from < 33) {
        for (final TableInfo t in [staff, approvals]) {
          final has = await customSelect("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?", variables: [Variable.withString(t.actualTableName)]).get();
          if (has.isEmpty) await m.createTable(t);
        }
        await _addColumnIfMissing(m, businesses, businesses.teamDiscountLimit);
        await _addColumnIfMissing(m, businesses, businesses.teamIdleMinutes);
        for (final t in allTables) {
          for (final c in t.$columns) {
            if (c.name == 'made_by') await _addColumnIfMissing(m, t, c);
          }
        }
      }
      if (from < 32) {
        // Permanent ids and "made on" (docs/08): ids are filled in beforeOpen.
        for (final t in allTables) {
          for (final c in t.$columns) {
            if (c.name == 'uid' || c.name == 'made_on') await _addColumnIfMissing(m, t, c);
          }
        }
      }
      if (from < 31) {
        final has = await customSelect("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'held_bills'").get();
        if (has.isEmpty) await m.createTable(heldBills);
      }
      if (from < 30) {
        final has = await customSelect("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'item_unit_prices'").get();
        if (has.isEmpty) await m.createTable(itemUnitPrices);
      }
      if (from < 29) {
        await _addColumnIfMissing(m, businesses, businesses.switches);
      }
      if (from < 28) {
        await _addColumnIfMissing(m, businesses, businesses.pricesInclGst);
      }
      if (from < 27) {
        await _addColumnIfMissing(m, stockMovements, stockMovements.postedAt);
        await _addColumnIfMissing(m, syncLog, syncLog.ids);
        await _addColumnIfMissing(m, businesses, businesses.modules);
        await _addColumnIfMissing(m, items, items.trackStock);
        await _addColumnIfMissing(m, saleLines, saleLines.stocked);
        final has = await customSelect("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'stock_counts'").get();
        if (has.isEmpty) await m.createTable(stockCounts);
      }
      if (from < 26) {
        for (final c in [items.allergens, items.packQty, items.packUnit, items.mrp, items.storage, items.ingredientsText]) {
          await _addColumnIfMissing(m, items, c);
        }
        await _addColumnIfMissing(m, thisDevice, thisDevice.labelSize);
      }
      if (from < 25) {
        await _addColumnIfMissing(m, businesses, businesses.diet);
        await _addColumnIfMissing(m, businesses, businesses.fssaiNo);
        await _addColumnIfMissing(m, businesses, businesses.soldAs);
        await _addColumnIfMissing(m, items, items.foodMark);
        await _addColumnIfMissing(m, items, items.soldAs);
        await _addColumnIfMissing(m, items, items.gtin);
      }
      if (from < 24) {
        await _addColumnIfMissing(m, thisDevice, thisDevice.billPaper);
        await _addColumnIfMissing(m, thisDevice, thisDevice.printerUrl);
      }
      if (from < 23) {
        await _addColumnIfMissing(m, purchaseBills, purchaseBills.gstBill);
      }
      if (from < 22) {
        await _addColumnIfMissing(m, businesses, businesses.legalName);
      }
      if (from < 21) {
        // The outbox gained a random uid (a column with a non-constant
        // default can't be added): rebuild it. Before v20 no helper existed.
        final cols = await customSelect("SELECT name FROM pragma_table_info('outbox')").get();
        if (cols.isNotEmpty && !cols.any((c) => c.read<String>('name') == 'uid')) {
          await customStatement('DROP TABLE outbox');
        }
        for (final TableInfo t in [thisDevice, outbox, syncLog, pairedDevices, proLicence, counters]) {
          final exists = await customSelect(
            "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
            variables: [Variable.withString(t.actualTableName)],
          ).get();
          if (exists.isEmpty) await m.createTable(t);
        }
        await _addColumnIfMissing(m, thisDevice, thisDevice.mainAddress);
      }
      if (from < 16) {
        await _addColumnIfMissing(m, items, items.stockClass);
      }
      if (from < 15) {
        await m.createTable(itemAliases);
      }
      if (from < 14) {
        await m.createTable(revisions);
      }
      if (from < 13) {
        await _addColumnIfMissing(m, businesses, businesses.tallyLedgers);
      }
      if (from < 12) {
        await m.createTable(supplierPayments);
        await _addColumnIfMissing(m, suppliers, suppliers.openingDue);
        if (from >= 3) {
          // Bills from before payments were tracked: assume paid in full, with a
          // clear note so the owner can cancel it if a bill is actually unpaid.
          await customStatement(
            "INSERT INTO supplier_payments (date, supplier_id, bill_id, amount, mode, note, cancelled) "
            "SELECT bill_date, supplier_id, id, payable, 'cash', 'Assumed paid (before payments were tracked)', 0 "
            "FROM purchase_bills WHERE reversed = 0 "
            "AND id NOT IN (SELECT bill_id FROM supplier_payments WHERE bill_id IS NOT NULL)",
          );
        }
      }
      if (from < 11) {
        await m.createTable(debitNotes);
        await m.createTable(debitNoteLines);
        if (from >= 6) await _addColumnIfMissing(m, customers, customers.openingDue);
      }
      if (from < 10) {
        await m.createTable(creditNotes);
        await m.createTable(creditNoteLines);
      }
      if (from < 9) {
        for (final c in [
          businesses.address,
          businesses.phone,
          businesses.email,
          businesses.upiId,
          businesses.invoiceNote,
        ]) {
          await _addColumnIfMissing(m, businesses, c);
        }
        await _addColumnIfMissing(m, items, items.minStock);
      }
      if (from < 8) {
        await m.createTable(salesChannels);
        if (from >= 6) {
          // Sales existed: add the new columns and carry the old channel names over.
          await _addColumnIfMissing(m, sales, sales.channelName);
          await _addColumnIfMissing(m, sales, sales.commission);
          for (final (old, label) in const [
            ('counter', 'Counter'),
            ('dealer', 'Dealer / wholesale'),
            ('swiggy', 'Online'),
            ('zomato', 'Online'),
            ('website', 'Online'),
            ('order', 'Orders'),
          ]) {
            await customStatement('UPDATE sales SET channel_name = ? WHERE channel = ?', [label, old]);
          }
        }
      }
      if (from < 7) {
        await m.createTable(expenses);
      }
      if (from < 6) {
        for (final TableInfo t in [customers, sales, saleLines, payments]) {
          await m.createTable(t);
        }
      }
      if (from >= 3 && from < 5) {
        // Bills table existed before v5: add the e-invoice columns.
        await _addColumnIfMissing(m, purchaseBills, purchaseBills.irn);
        await _addColumnIfMissing(m, purchaseBills, purchaseBills.eInvoiceTotal);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      final me = await ensureDevice();
      // Fill missing permanent ids with this device's change notes off, so a
      // helper's outbox does not take every filled row for an edit.
      await syncTriggers(helper: false);
      await _ensureUids();
      await syncTriggers(helper: me.role == DeviceRole.helper);
      // Default channels the owner can rename, change or switch off.
      if ((await select(salesChannels).get()).isEmpty) {
        for (final (i, (name, incl)) in const [
          ('Counter', true),
          ('Dealer / wholesale', false),
          ('Online', true),
          ('Orders', true),
        ].indexed) {
          await into(salesChannels)
              .insert(SalesChannelsCompanion.insert(name: name, pricesIncludeTax: Value(incl), sortOrder: Value(i)));
        }
      }
    },
  );

  /// Every row that travels has a permanent id, and no id is used twice
  /// (docs/08 A). Safe to run at every open: only empty ids are filled.
  Future<void> _ensureUids() async {
    for (final t in allTables) {
      if (!t.$columns.any((c) => c.name == 'uid')) continue;
      final name = t.actualTableName;
      if (name == 'outbox') continue; // has its own uid
      await customStatement("UPDATE $name SET uid = lower(hex(randomblob(12))) WHERE uid IS NULL OR uid = ''");
      await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS ux_${name}_uid ON $name (uid)');
    }
  }

  // ---------- this device (Wi-Fi sync) ----------
  /// Creates this installation's row on first open: a random id, main role.
  Future<DeviceRow> ensureDevice() async {
    final row = await (select(thisDevice)..where((d) => d.id.equals(1))).getSingleOrNull();
    if (row != null) return row;
    final r = Random.secure();
    final id = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    await into(thisDevice).insert(ThisDeviceCompanion.insert(id: const Value(1), deviceId: id));
    return (select(thisDevice)..where((d) => d.id.equals(1))).getSingle();
  }

  /// Tables whose rows a helper sends as they are (items, recipes, people,
  /// settings, expenses). Stock, bills and payments travel as the original
  /// entries instead (docs/07-sync-design.md), so they are not listed here.
  static const syncedTables = [
    'businesses',
    'items',
    'item_conversions',
    'item_unit_prices',
    'suppliers',
    'customers',
    'formulas',
    'formula_lines',
    'formula_direct_costs',
    'item_aliases',
    'sales_channels',
    'staff',
    'approvals',
    'expenses',
    'pro_licence',
  ];

  /// On a helper, every change to [syncedTables] is noted in the outbox by
  /// SQLite itself, so no screen can forget to. The main device has none.
  Future<void> syncTriggers({required bool helper}) async {
    for (final t in syncedTables) {
      for (final (op, event, ref) in const [('insert', 'INSERT', 'NEW'), ('update', 'UPDATE', 'NEW'), ('delete', 'DELETE', 'OLD')]) {
        final name = 'rk_sync_${t}_$op';
        if (!helper) {
          await customStatement('DROP TRIGGER IF EXISTS $name');
          continue;
        }
        await customStatement(
          'CREATE TRIGGER IF NOT EXISTS $name AFTER $event ON $t BEGIN '
          "INSERT INTO outbox (kind, payload) VALUES ('row', json_object('t', '$t', 'op', '$op', 'id', $ref.id)); END",
        );
      }
    }
  }

  Stream<DeviceRow?> watchDevice() => (select(thisDevice)..where((d) => d.id.equals(1))).watchSingleOrNull();

  // ---------- business ----------
  Stream<BusinessRow?> watchBusiness() => (select(businesses)..where((b) => b.id.equals(1))).watchSingleOrNull();

  Future<void> saveTallyLedgers(String json) =>
      (update(businesses)..where((b) => b.id.equals(1))).write(BusinessesCompanion(tallyLedgers: Value(json)));

  Future<void> saveBusiness(BusinessesCompanion b) =>
      into(businesses).insertOnConflictUpdate(b.copyWith(id: const Value(1)));

  // ---------- items ----------
  Stream<List<ItemRow>> watchItems({bool includeArchived = false}) {
    final q = select(items)..orderBy([(i) => OrderingTerm.asc(i.name)]);
    if (!includeArchived) q.where((i) => i.archived.equals(false));
    return q.watch();
  }

  Stream<List<ConversionRow>> watchConversions() => select(itemConversions).watch();
  Stream<List<UnitPriceRow>> watchUnitPrices() => select(itemUnitPrices).watch();
  Stream<List<HeldBillRow>> watchHeldBills() => (select(heldBills)..orderBy([(h) => OrderingTerm.asc(h.heldAt)])).watch();

  Future<List<ConversionRow>> conversionsFor(int itemId) =>
      (select(itemConversions)..where((c) => c.itemId.equals(itemId))).get();

  /// Inserts or updates an item and replaces its conversions atomically.
  /// [prices]: the item's own prices per selling unit (R1b); null keeps them.
  Future<int> saveItem(ItemsCompanion item, List<ItemConversionsCompanion> convs, {List<ItemUnitPricesCompanion>? prices}) =>
      transaction(() async {
    int id;
    if (item.id.present) {
      id = item.id.value;
      await (update(items)..where((i) => i.id.equals(id))).write(item);
    } else {
      id = await into(items).insert(item);
    }
    await (delete(itemConversions)..where((c) => c.itemId.equals(id))).go();
    for (final c in convs) {
      await into(itemConversions).insert(c.copyWith(itemId: Value(id)));
    }
    if (prices != null) {
      await (delete(itemUnitPrices)..where((c) => c.itemId.equals(id))).go();
      for (final p in prices) {
        await into(itemUnitPrices).insert(p.copyWith(itemId: Value(id)));
      }
    }
    return id;
  });

  /// Spreadsheet import: adds new items and updates existing ones (only the
  /// fields set) in one transaction — all rows or none. Conversions are kept.
  Future<void> importItems(List<ItemsCompanion> rows) => transaction(() async {
    for (final r in rows) {
      if (r.id.present) {
        await (update(items)..where((i) => i.id.equals(r.id.value))).write(r);
      } else {
        await into(items).insert(r);
      }
    }
  });

  /// Remembers that [supplierId] writes [itemId] as [billText] (replacing
  /// an older answer for the same text).
  Future<void> rememberAliases(int? supplierId, Map<String, int> textToItem) => transaction(() async {
    for (final e in textToItem.entries) {
      final key = normalizeItemText(e.key);
      if (key.isEmpty) continue;
      await (delete(itemAliases)..where(
            (a) => a.billText.equals(key) & (supplierId == null ? a.supplierId.isNull() : a.supplierId.equals(supplierId)),
          ))
          .go();
      await into(itemAliases).insert(
        ItemAliasesCompanion.insert(
          supplierId: Value(supplierId),
          billText: key,
          itemId: e.value,
          updatedAt: DateTime.now(),
        ),
      );
    }
  });

  Future<void> setStandardCost(int itemId, Rational? cost) =>
      (update(items)..where((i) => i.id.equals(itemId))).write(ItemsCompanion(standardCost: Value(cost)));

  Future<void> setGstRate(int itemId, Rational rate) =>
      (update(items)..where((i) => i.id.equals(itemId))).write(ItemsCompanion(gstRate: Value(rate)));

  /// Sets "1 pcs = [grams] g" on an item (replacing any previous piece
  /// weight). null removes it.
  Future<void> setPieceWeight(int itemId, Rational? grams) => transaction(() async {
    await (delete(
      itemConversions,
    )..where((c) => c.itemId.equals(itemId) & c.fromUnit.equals('pcs') & c.toUnit.equals('g'))).go();
    if (grams != null && grams > zero) {
      await into(itemConversions).insert(
        ItemConversionsCompanion.insert(itemId: itemId, fromQty: one, fromUnit: 'pcs', toQty: grams, toUnit: 'g'),
      );
    }
  });

  // ---------- suppliers ----------
  Stream<List<SupplierRow>> watchSuppliers() =>
      (select(suppliers)
            ..where((s) => s.archived.equals(false))
            ..orderBy([(s) => OrderingTerm.asc(s.name)]))
          .watch();

  Future<int> saveSupplier(SuppliersCompanion s) async {
    if (s.id.present) {
      await (update(suppliers)..where((x) => x.id.equals(s.id.value))).write(s);
      return s.id.value;
    }
    return into(suppliers).insert(s);
  }

  // ---------- formulas ----------
  Stream<List<FormulaRow>> watchFormulas() => select(formulas).watch();
  Stream<List<FormulaLineRow>> watchFormulaLines() =>
      (select(formulaLines)..orderBy([(l) => OrderingTerm.asc(l.sortOrder)])).watch();
  Stream<List<DirectCostRow>> watchDirectCosts() =>
      (select(formulaDirectCosts)..orderBy([(l) => OrderingTerm.asc(l.sortOrder)])).watch();

  Future<int> createFormula(int outputItemId, Rational outputQty, String outputUnit) =>
      into(formulas)
          .insert(FormulasCompanion.insert(outputItemId: outputItemId, outputQty: outputQty, outputUnit: outputUnit));

  Future<void> updateFormula(int id, FormulasCompanion f) => (update(formulas)..where((x) => x.id.equals(id))).write(f);

  Future<void> deleteFormula(int id) => (delete(formulas)..where((x) => x.id.equals(id))).go();

  /// The first batches teach the real count: one batch makes [pieces] from
  /// now on. Packing scales with it (a box per piece stays a box per piece).
  Future<void> setPiecesPerBatch(int formulaId, Rational pieces) => transaction(() async {
    final f = await (select(formulas)..where((x) => x.id.equals(formulaId))).getSingle();
    if (pieces <= zero || f.outputQty <= zero || pieces == f.outputQty) return;
    final ratio = pieces / f.outputQty;
    final packing = (await select(items).get()).where((i) => i.stockClass == StockClass.packing).map((i) => i.id).toSet();
    for (final l in await (select(formulaLines)..where((x) => x.formulaId.equals(formulaId))).get()) {
      if (packing.contains(l.itemId)) await updateFormulaLine(l.id, FormulaLinesCompanion(qty: Value(l.qty * ratio)));
    }
    await updateFormula(formulaId, FormulasCompanion(outputQty: Value(pieces)));
  });

  Future<int> _nextOrder(
    TableInfo t,
    GeneratedColumn<int> formulaCol,
    GeneratedColumn<int> orderCol,
    int formulaId,
  ) async {
    final maxExpr = orderCol.max();
    final row =
        await (selectOnly(t)
              ..addColumns([maxExpr])
              ..where(formulaCol.equals(formulaId)))
            .getSingle();
    return (row.read(maxExpr) ?? 0) + 1;
  }

  Future<int> addFormulaLine(int formulaId, int itemId, Rational qty, String unit) async {
    final order = await _nextOrder(formulaLines, formulaLines.formulaId, formulaLines.sortOrder, formulaId);
    return into(formulaLines).insert(
      FormulaLinesCompanion.insert(formulaId: formulaId, sortOrder: order, itemId: itemId, qty: qty, unit: unit),
    );
  }

  Future<void> updateFormulaLine(int id, FormulaLinesCompanion l) =>
      (update(formulaLines)..where((x) => x.id.equals(id))).write(l);

  Future<void> deleteFormulaLine(int id) => (delete(formulaLines)..where((x) => x.id.equals(id))).go();

  Future<int> addDirectCost(int formulaId, String name, Rational amount, bool perUnit) async {
    final order = await _nextOrder(
      formulaDirectCosts,
      formulaDirectCosts.formulaId,
      formulaDirectCosts.sortOrder,
      formulaId,
    );
    return into(formulaDirectCosts).insert(
      FormulaDirectCostsCompanion.insert(
        formulaId: formulaId,
        sortOrder: order,
        name: name,
        amount: amount,
        perUnit: Value(perUnit),
      ),
    );
  }

  Future<void> updateDirectCost(int id, FormulaDirectCostsCompanion c) =>
      (update(formulaDirectCosts)..where((x) => x.id.equals(id))).write(c);

  Future<void> deleteDirectCost(int id) => (delete(formulaDirectCosts)..where((x) => x.id.equals(id))).go();
}

/// Data folders of builds before the app ID became com.gajangi.rieki,
/// next to the current folder [dir]: Linux ~/.local/share/in.rieki.rieki,
/// Windows %APPDATA%\in.rieki\rieki. (Android keeps data per app, so a
/// phone's old data is moved by hand with adb.)
List<Directory> oldDataFolders(Directory dir) {
  final sep = Platform.pathSeparator;
  return [
    Directory('${dir.parent.path}${sep}in.rieki.rieki'),
    Directory('${dir.parent.parent.path}${sep}in.rieki${sep}rieki'),
  ].where((d) => d.absolute.path != dir.absolute.path).toList();
}

/// Moves everything (database, journal files, backups) from [from] into
/// [to] when [from] holds a database and [to] does not. Files already in
/// [to] are never overwritten. True if a database was moved.
bool moveOldDataFolder(Directory from, Directory to) {
  final sep = Platform.pathSeparator;
  if (!File('${from.path}${sep}rieki.sqlite').existsSync()) return false;
  if (File('${to.path}${sep}rieki.sqlite').existsSync()) return false;
  to.createSync(recursive: true);
  for (final e in from.listSync()) {
    final dest = '${to.path}$sep${e.uri.pathSegments.where((s) => s.isNotEmpty).last}';
    if (FileSystemEntity.typeSync(dest) != FileSystemEntityType.notFound) continue;
    try {
      e.renameSync(dest);
    } on FileSystemException {
      if (e is File) {
        e.copySync(dest);
        e.deleteSync();
      } else if (e is Directory) {
        _copyDir(e, Directory(dest));
        e.deleteSync(recursive: true);
      }
    }
  }
  return true;
}

void _copyDir(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final e in from.listSync()) {
    final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final dest = '${to.path}${Platform.pathSeparator}$name';
    if (e is File) e.copySync(dest);
    if (e is Directory) _copyDir(e, Directory(dest));
  }
}
