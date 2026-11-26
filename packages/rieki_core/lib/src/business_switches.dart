import 'packs.dart';
import 'stock_class.dart';

/// Business switches (docs/04, decided 2026-11-26): Rieki has no industry
/// list. What a business sees follows how it works (buy & sell / make /
/// both, [BusinessType]), its modules, these switches and its chosen words.
/// Nothing here names an industry.

/// What the owner calls a formula and one production run (Settings →
/// Features → "What do you call it?"). A fixed list, so screens and printouts
/// stay clean. Stored by name — append new values at the end.
enum Words { recipe, formula, bom, design }

class WordSet {
  final String label; // shown in the picker
  final String formula;
  final String run;

  /// What goes into it (food businesses say "ingredients" for a recipe).
  final String input;
  const WordSet(this.label, this.formula, this.run, this.input);
}

const wordSets = {
  Words.recipe: WordSet('Recipe and batch', 'Recipe', 'Batch', 'materials'),
  Words.formula: WordSet('Formula and batch', 'Formula', 'Batch', 'materials'),
  Words.bom: WordSet('Bill of materials and work order', 'BOM', 'Work order', 'components'),
  Words.design: WordSet('Design and production run', 'Design', 'Production run', 'materials'),
};

class BusinessSwitches {
  /// FSSAI rules: licence on bills and labels, veg / non-veg mark,
  /// ingredients, allergens, use-by; food names on supplier bills.
  final bool sellsFood;

  /// New items track batches with expiry dates.
  final bool expiry;

  /// Serial / IMEI number per piece can be tracked.
  final bool serials;

  /// Warranty months on items and bills.
  final bool warranty;

  final Words words;

  const BusinessSwitches({
    this.sellsFood = false,
    this.expiry = false,
    this.serials = false,
    this.warranty = false,
    this.words = Words.recipe,
  });

  BusinessSwitches copyWith({bool? sellsFood, bool? expiry, bool? serials, bool? warranty, Words? words}) =>
      BusinessSwitches(
        sellsFood: sellsFood ?? this.sellsFood,
        expiry: expiry ?? this.expiry,
        serials: serials ?? this.serials,
        warranty: warranty ?? this.warranty,
        words: words ?? this.words,
      );

  /// Stored as "food,expiry,serials,warranty,words=bom" (only what is on).
  String toText() => [
    if (sellsFood) 'food',
    if (expiry) 'expiry',
    if (serials) 'serials',
    if (warranty) 'warranty',
    'words=${words.name}',
  ].join(',');

  /// Null (never saved) → null: use [switchesFromPack]. Unknown parts are
  /// ignored, so a newer app's switches never break an older one.
  static BusinessSwitches? fromText(String? s) {
    if (s == null) return null;
    final parts = {for (final p in s.split(',')) p.trim()};
    final w = parts.where((p) => p.startsWith('words=')).map((p) => p.substring(6)).firstOrNull;
    return BusinessSwitches(
      sellsFood: parts.contains('food'),
      expiry: parts.contains('expiry'),
      serials: parts.contains('serials'),
      warranty: parts.contains('warranty'),
      words: Words.values.where((x) => x.name == w).firstOrNull ?? Words.recipe,
    );
  }

  @override
  bool operator ==(Object o) =>
      o is BusinessSwitches &&
      o.sellsFood == sellsFood &&
      o.expiry == expiry &&
      o.serials == serials &&
      o.warranty == warranty &&
      o.words == words;

  @override
  int get hashCode => Object.hash(sellsFood, expiry, serials, warranty, words);

  @override
  String toString() => toText();
}

/// A book saved before switches existed: its industry pack, turned once into
/// switches (docs/04 §7). Unknown ids get the food switches, like
/// [packById] always did.
BusinessSwitches switchesFromPack(String packId) => switch (packId) {
  'shop' => const BusinessSwitches(warranty: true),
  'retail' => const BusinessSwitches(sellsFood: true, expiry: true, warranty: true),
  'electronics' => const BusinessSwitches(serials: true, warranty: true, words: Words.bom),
  _ => const BusinessSwitches(sellsFood: true, expiry: true), // food
};

/// What the screens use: words, defaults and rules from how the business
/// works and its switches. Same shape as the old industry packs, so every
/// screen keeps reading `pack.formulaTerm`, `pack.expiry`, … unchanged.
IndustryPack businessProfile(BusinessType type, BusinessSwitches s) {
  final w = wordSets[s.words]!;
  final makes = type != BusinessType.reseller;
  final (examples, run) = switch (s.words) {
    Words.recipe when s.sellsFood => ('Bread loaf 400 g, Kaju katli', 'one batch of dough → 40 loaves'),
    Words.recipe => ('Candle 200 g, Gift box', 'one batch → 40 candles'),
    Words.formula => ('Soap bar 100 g, Floor cleaner 1 l', 'one batch → 200 bars'),
    Words.bom => ('12W LED bulb, 2A charger', 'one work order → 100 bulbs'),
    Words.design => ('Cotton kurta, Wooden shelf', 'one production run → 50 kurtas'),
  };
  return IndustryPack(
    id: 'business',
    name: 'Your business',
    description: '',
    formulaTerm: w.formula,
    runTerm: w.run,
    inputTerm: s.words == Words.recipe && s.sellsFood ? 'ingredients' : w.input,
    productExamples: examples,
    runExample: run,
    production: makes,
    expiry: s.expiry,
    warranty: s.warranty,
    serials: s.serials,
    categories: switch (type) {
      BusinessType.reseller => const ['Goods for resale', 'Packing material', 'Consumables'],
      BusinessType.manufacturer => const [
        'Raw material',
        'Packing material',
        'Semi-finished',
        'Finished goods',
        'Consumables',
      ],
      BusinessType.hybrid => const [
        'Raw material',
        'Packing material',
        'Semi-finished',
        'Finished goods',
        'Goods for resale',
        'Consumables',
      ],
    },
    // Common units first (a new item starts in the first); every other unit
    // is still offered after these. Food makers mostly weigh.
    preferredUnits: makes && s.sellsFood
        ? const ['kg', 'g', 'l', 'ml', 'pcs', 'm']
        : const ['pcs', 'kg', 'g', 'l', 'ml', 'm'],
    // Makers keep batches (what went into each). Expiry works without them.
    defaultTracking: makes ? Tracking.batch : Tracking.none,
    nameSynonyms: s.sellsFood ? indianFoodSynonyms : const {},
    labelRules: s.sellsFood ? foodLabelRules : basicLabelRules,
    allergenHints: s.sellsFood ? indianAllergenHints : const {},
  );
}

/// "What is this item?" (docs/04 §4): one plain question in the item form
/// instead of kind + stock class. Stored as kind + stock class override +
/// trackStock; append new values at the end.
enum ItemType { resale, rawMaterial, packing, made, semiFinished, service }

class ItemTypeInfo {
  final String label;
  final String hint;
  final ItemKind kind;

  /// The stock class the item gets (the owner's override, docs R22).
  final StockClass? stockClass;
  final bool trackStock;
  const ItemTypeInfo(this.label, this.hint, this.kind, this.stockClass, this.trackStock);
}

const itemTypeInfo = {
  ItemType.resale: ItemTypeInfo(
    'Goods I buy and sell',
    'Bought ready, sold as it is',
    ItemKind.purchased,
    StockClass.traded,
    true,
  ),
  ItemType.rawMaterial: ItemTypeInfo(
    'Raw material',
    'Bought, used to make products',
    ItemKind.purchased,
    StockClass.rawMaterial,
    true,
  ),
  ItemType.packing: ItemTypeInfo(
    'Packing material',
    'Boxes, bags, labels, wrappers',
    ItemKind.purchased,
    StockClass.packing,
    true,
  ),
  ItemType.made: ItemTypeInfo('Product I make', 'Made here and sold', ItemKind.manufactured, StockClass.finished, true),
  ItemType.semiFinished: ItemTypeInfo(
    'Semi-finished',
    'Made here, used in another product',
    ItemKind.manufactured,
    StockClass.semiFinished,
    true,
  ),
  ItemType.service: ItemTypeInfo(
    'Service / no stock',
    'Charged on bills, never counted (delivery, repair, fitting)',
    ItemKind.purchased,
    null,
    false,
  ),
};

/// The types to offer: making ones only with Making on; with Stock off every
/// item is a bill line, so only goods and services.
List<ItemType> itemTypesFor({required bool making, required bool stock}) => [
  ItemType.resale,
  if (stock && making) ItemType.rawMaterial,
  if (stock) ItemType.packing,
  if (stock && making) ItemType.made,
  if (stock && making) ItemType.semiFinished,
  ItemType.service,
];

/// The type an existing item shows as. Items saved before types existed have
/// no override: their automatic stock class (R22) decides.
ItemType itemTypeOf({
  required ItemKind kind,
  required bool trackStock,
  required bool usedInRecipe,
  required bool sold,
  String category = '',
  StockClass? override,
}) {
  if (!trackStock) return ItemType.service;
  final c = stockClassOf(kind: kind, usedInRecipe: usedInRecipe, sold: sold, category: category, override: override);
  if (kind == ItemKind.purchased) {
    return switch (c) {
      StockClass.packing => ItemType.packing,
      StockClass.rawMaterial || StockClass.semiFinished => ItemType.rawMaterial,
      StockClass.traded || StockClass.finished => ItemType.resale,
    };
  }
  return c == StockClass.semiFinished ? ItemType.semiFinished : ItemType.made;
}

/// The old industry id saved next to the switches, for devices still on an
/// older Rieki (they read only `packId`): the closest one, so their screens
/// stay sensible until they update.
String legacyPackId(BusinessType type, BusinessSwitches s) {
  final makes = type != BusinessType.reseller;
  if (s.sellsFood) return makes ? 'food' : 'retail';
  if (makes) return s.serials || s.words == Words.bom ? 'electronics' : 'food';
  return 'shop';
}
