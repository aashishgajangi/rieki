import 'packs.dart';

/// Inventory classes as reported in the books (AS-2 / Schedule III) and
/// counted separately in a stock audit (docs R22).
enum StockClass { rawMaterial, packing, semiFinished, finished, traded }

const stockClassLabel = {
  StockClass.rawMaterial: 'Raw materials',
  StockClass.packing: 'Packing materials',
  StockClass.semiFinished: 'Semi-finished (WIP)',
  StockClass.finished: 'Finished goods',
  StockClass.traded: 'Traded goods',
};

/// The class of an item. [override] is the owner's choice (wins). Otherwise:
/// - made here (or made & bought): used in another recipe → semi-finished,
///   else finished goods;
/// - bought: a packing category → packing materials; used in a recipe →
///   raw materials; sold as it is (has a selling price or sales) → traded
///   goods; else raw materials.
StockClass stockClassOf({
  required ItemKind kind,
  required bool usedInRecipe,
  required bool sold,
  String category = '',
  StockClass? override,
}) {
  if (override != null) return override;
  if (kind != ItemKind.purchased) return usedInRecipe ? StockClass.semiFinished : StockClass.finished;
  if (category.toLowerCase().contains('pack')) return StockClass.packing;
  if (usedInRecipe) return StockClass.rawMaterial;
  return sold ? StockClass.traded : StockClass.rawMaterial;
}
