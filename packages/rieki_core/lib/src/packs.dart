/// docs/04-industry-packs.md — industry packs are configuration only.

enum BusinessType { manufacturer, reseller, hybrid }

enum ItemKind { purchased, manufactured, both }

enum Tracking { none, batch, serial }

/// What a packing label must carry in this industry (docs R25) — pack data,
/// never code: food gets the FSSAI rules; every other pack the basic
/// Legal Metrology label (name, net quantity, MRP, maker, date, barcode).
class LabelRules {
  /// The licence printed on bills and labels, e.g. "FSSAI"; '' = none.
  final String licence;

  /// Its full name in Settings, and how many digits it has (0 = none).
  final String licenceName;
  final int licenceDigits;

  /// Veg / non-veg mark, ingredients list, allergens ("Contains"), use-by date.
  final bool dietMark;
  final bool ingredients;
  final bool allergens;
  final bool useBy;

  const LabelRules({
    this.licence = '',
    this.licenceName = '',
    this.licenceDigits = 0,
    this.dietMark = false,
    this.ingredients = false,
    this.allergens = false,
    this.useBy = false,
  });
}

/// Packaged food in India (FSSAI Labelling & Display Regulations).
const foodLabelRules = LabelRules(
  licence: 'FSSAI',
  licenceName: 'FSSAI licence / registration no.',
  licenceDigits: 14,
  dietMark: true,
  ingredients: true,
  allergens: true,
  useBy: true,
);

/// Any other packed goods (Legal Metrology basics only).
const basicLabelRules = LabelRules();

class IndustryPack {
  final String id;
  final String name;
  final String description;

  /// What the app calls a formula and a production run.
  final String formulaTerm;
  final String runTerm;

  /// Words and examples the screens use, so each business sees its own:
  /// what goes into a formula ("ingredients"), sample product names, and a
  /// sample of what one run makes.
  final String inputTerm;
  final String productExamples;
  final String runExample;

  /// Capability switches.
  final bool production;
  final bool expiry;
  final bool warranty;
  final bool serials;

  final List<String> categories;
  final List<String> preferredUnits;
  final Tracking defaultTracking;

  /// Words that name the same thing on suppliers' bills ("kaju" = "cashew"),
  /// each mapped to one shared word. Used when matching bill lines to items.
  final Map<String, String> nameSynonyms;

  /// What packing labels (and bills) must carry — see [LabelRules].
  final LabelRules labelRules;

  /// Sells food: veg / non-veg mark, licence on bills, packed or loose.
  bool get foodLabels => labelRules.dietMark;

  /// Word in an ingredient name → allergen key (docs R25), to suggest
  /// "Contains: …" until the owner sets it.
  final Map<String, String> allergenHints;

  const IndustryPack({
    required this.id,
    required this.name,
    required this.description,
    required this.formulaTerm,
    required this.runTerm,
    required this.inputTerm,
    required this.productExamples,
    required this.runExample,
    required this.production,
    required this.expiry,
    required this.warranty,
    required this.serials,
    required this.categories,
    required this.preferredUnits,
    required this.defaultTracking,
    this.nameSynonyms = const {},
    this.labelRules = basicLabelRules,
    this.allergenHints = const {},
  });
}

/// Hindi / regional and English names of common food items, as suppliers
/// write them. Each word maps to one shared word.
const indianFoodSynonyms = {
  'kaju': 'cashew', 'cashews': 'cashew', 'cashewnut': 'cashew', 'cashewnuts': 'cashew',
  'badam': 'almond', 'almonds': 'almond', 'badaam': 'almond',
  'pista': 'pistachio', 'pistachios': 'pistachio', 'pistas': 'pistachio',
  'kishmish': 'raisin', 'kismis': 'raisin', 'raisins': 'raisin', 'manuka': 'raisin',
  'akhrot': 'walnut', 'walnuts': 'walnut',
  'khajur': 'dates', 'khajoor': 'dates', 'date': 'dates',
  'anjeer': 'fig', 'anjir': 'fig', 'figs': 'fig',
  'makhana': 'foxnut', 'makhane': 'foxnut',
  'elaichi': 'cardamom', 'ilaichi': 'cardamom', 'velchi': 'cardamom',
  'jeera': 'cumin', 'jira': 'cumin',
  'haldi': 'turmeric',
  'dalchini': 'cinnamon',
  'laung': 'clove', 'lavang': 'clove', 'cloves': 'clove',
  'saunf': 'fennel', 'badishep': 'fennel',
  'til': 'sesame', 'teel': 'sesame',
  'ajwain': 'carom', 'ova': 'carom',
  'methi': 'fenugreek',
  'hing': 'asafoetida',
  'kalonji': 'nigella',
  'kesar': 'saffron',
  'jaiphal': 'nutmeg',
  'dhania': 'coriander', 'dhaniya': 'coriander',
  'mirchi': 'chilli', 'mirch': 'chilli', 'chili': 'chilli', 'chillies': 'chilli',
  'gud': 'jaggery', 'gur': 'jaggery', 'gul': 'jaggery',
  'cheeni': 'sugar', 'chini': 'sugar', 'shakkar': 'sugar', 'sakhar': 'sugar',
  'namak': 'salt', 'mith': 'salt',
  'tel': 'oil',
  'tup': 'ghee',
  'sooji': 'semolina', 'suji': 'semolina', 'rava': 'semolina', 'rawa': 'semolina',
  'chawal': 'rice', 'tandul': 'rice',
  'doodh': 'milk', 'dudh': 'milk',
  'dahi': 'curd', 'yogurt': 'curd', 'yoghurt': 'curd',
  'mawa': 'khoa', 'khoya': 'khoa',
  'nariyal': 'coconut', 'naral': 'coconut', 'copra': 'coconut', 'khopra': 'coconut',
  'imli': 'tamarind', 'chinch': 'tamarind',
  'moongfali': 'peanut', 'mungfali': 'peanut', 'shengdana': 'peanut', 'groundnut': 'peanut', 'peanuts': 'peanut',
  'pyaz': 'onion', 'kanda': 'onion', 'onions': 'onion',
  'lehsun': 'garlic', 'lasun': 'garlic',
  'adrak': 'ginger', 'aale': 'ginger',
};

const foodPack = IndustryPack(
  id: 'food',
  name: 'Food manufacturing',
  description: 'Bakery, snacks, sweets, pickles, masala, dairy products',
  formulaTerm: 'Recipe',
  runTerm: 'Batch',
  inputTerm: 'ingredients',
  productExamples: 'Bread loaf 400 g, Kaju katli',
  runExample: 'one batch of dough → 40 loaves',
  production: true,
  expiry: true,
  warranty: false,
  serials: false,
  categories: [
    'Raw material',
    'Packing material',
    'Semi-finished',
    'Finished goods',
    'Consumables',
  ],
  preferredUnits: ['kg', 'g', 'l', 'ml', 'pcs'],
  defaultTracking: Tracking.batch,
  nameSynonyms: indianFoodSynonyms,
  labelRules: foodLabelRules,
  allergenHints: indianAllergenHints,
);

/// General trading: any ready goods bought and sold with margin. No food
/// questions; the basic packing label.
const shopPack = IndustryPack(
  id: 'shop',
  name: 'Shop / trading (any goods)',
  description: 'Buy ready goods and sell with margin: hardware, stationery, garments, gifts, electronics…',
  formulaTerm: 'Kit',
  runTerm: 'Assembly',
  inputTerm: 'items',
  productExamples: 'Gift set, Combo pack',
  runExample: 'one assembly → 10 gift sets',
  production: false,
  expiry: false,
  warranty: true,
  serials: false,
  categories: ['Goods for resale', 'Packing material', 'Consumables'],
  preferredUnits: ['pcs', 'kg', 'l', 'm', 'dozen'],
  defaultTracking: Tracking.none,
);

/// Reselling food (grocery, sweets, dry fruits): FSSAI number on bills.
const resellerPack = IndustryPack(
  id: 'retail',
  name: 'Food & grocery shop',
  description: 'Resell packed food, sweets, dry fruits, grocery — FSSAI number on bills',
  formulaTerm: 'Kit',
  runTerm: 'Assembly',
  inputTerm: 'items',
  productExamples: 'Gift hamper, Dry-fruit box 500 g',
  runExample: 'one assembly → 10 hampers',
  production: false,
  expiry: true,
  warranty: true,
  serials: false,
  categories: ['Goods for resale', 'Packing material', 'Consumables'],
  preferredUnits: ['pcs', 'kg', 'l', 'dozen'],
  defaultTracking: Tracking.none,
  nameSynonyms: indianFoodSynonyms,
  labelRules: foodLabelRules,
  allergenHints: indianAllergenHints,
);

const electronicsPack = IndustryPack(
  id: 'electronics',
  name: 'Electronics assembly',
  description: 'Chargers, lights, boards, assembled devices',
  formulaTerm: 'BOM',
  runTerm: 'Work order',
  inputTerm: 'components',
  productExamples: '12W LED bulb, 2A charger',
  runExample: 'one work order → 100 bulbs',
  production: true,
  expiry: false,
  warranty: true,
  serials: true,
  categories: ['Components', 'Sub-assembly', 'Finished goods', 'Packing material'],
  preferredUnits: ['pcs', 'm', 'g'],
  defaultTracking: Tracking.batch,
);

/// Packs available today. More arrive per docs/04 rollout order.
const industryPacks = [foodPack, shopPack, resellerPack, electronicsPack];

IndustryPack packById(String id) =>
    industryPacks.firstWhere((p) => p.id == id, orElse: () => foodPack);

/// Common Indian ingredient words → allergen (suggestions only).
const indianAllergenHints = {
  'maida': 'gluten', 'atta': 'gluten', 'wheat': 'gluten', 'gehu': 'gluten', 'sooji': 'gluten', 'suji': 'gluten',
  'rava': 'gluten', 'semolina': 'gluten', 'dalia': 'gluten', 'barley': 'gluten', 'jau': 'gluten', 'oats': 'gluten',
  'bread': 'gluten', 'flour': 'gluten',
  'milk': 'milk', 'doodh': 'milk', 'dudh': 'milk', 'ghee': 'milk', 'butter': 'milk', 'makhan': 'milk', 'khoa': 'milk',
  'khoya': 'milk', 'mawa': 'milk', 'paneer': 'milk', 'chhena': 'milk', 'curd': 'milk', 'dahi': 'milk', 'cream': 'milk',
  'malai': 'milk', 'cheese': 'milk', 'whey': 'milk', 'condensed': 'milk',
  'cashew': 'nuts', 'kaju': 'nuts', 'almond': 'nuts', 'almonds': 'nuts', 'badam': 'nuts', 'pista': 'nuts',
  'pistachio': 'nuts', 'walnut': 'nuts', 'akhrot': 'nuts', 'hazelnut': 'nuts', 'chironji': 'nuts',
  'peanut': 'peanut', 'peanuts': 'peanut', 'groundnut': 'peanut', 'moongphali': 'peanut', 'shengdana': 'peanut',
  'egg': 'egg', 'eggs': 'egg', 'anda': 'egg',
  'soya': 'soy', 'soy': 'soy', 'soybean': 'soy',
  'fish': 'fish', 'machli': 'fish', 'prawn': 'crustacean', 'prawns': 'crustacean', 'shrimp': 'crustacean',
};
