/// docs/04-industry-packs.md — industry packs are configuration only.

enum BusinessType { manufacturer, reseller, hybrid }

enum ItemKind { purchased, manufactured, both }

enum Tracking { none, batch, serial }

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
  });
}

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
);

const resellerPack = IndustryPack(
  id: 'retail',
  name: 'Reseller / retail',
  description: 'Buy finished products and resell with margin',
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
const industryPacks = [foodPack, resellerPack, electronicsPack];

IndustryPack packById(String id) =>
    industryPacks.firstWhere((p) => p.id == id, orElse: () => foodPack);
