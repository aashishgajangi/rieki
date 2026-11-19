import 'package:rieki_core/rieki_core.dart';

import 'db.dart';
import 'store.dart';

/// Everything printed on one packing label (docs R25).
class LabelData {
  final String name;
  final FoodMark? mark;
  final String ingredients;
  final List<String> allergens; // label texts
  final String netQty; // "250 g", '' if not set
  final Rational? mrp;
  final String unitPrice; // "₹0.48 per g", '' when not needed
  final String batchNo;
  final DateTime madeOn;
  final DateTime? useBy;
  final String maker;
  final String address;
  /// Licence / registration number and what it is (pack's [LabelRules]).
  final String licenceNo;
  final LabelRules rules;
  final String care; // phone / email
  final String storage;
  final String gtin;
  final bool vegOnly;

  LabelData({
    required this.name,
    required this.mark,
    required this.ingredients,
    required this.allergens,
    required this.netQty,
    required this.mrp,
    required this.unitPrice,
    required this.batchNo,
    required this.madeOn,
    required this.useBy,
    required this.maker,
    required this.address,
    required this.licenceNo,
    this.rules = foodLabelRules,
    required this.care,
    required this.storage,
    required this.gtin,
    this.vegOnly = false,
  });

  /// What still has to be filled in before the label is complete.
  /// Only what this industry's label rules ask for (docs R25).
  List<String> get missing => [
    if (rules.ingredients && ingredients.isEmpty) 'ingredients (add a recipe, or type them in the product)',
    if (netQty.isEmpty) 'net quantity of one pack',
    if (mrp == null) 'MRP (set a selling price or the MRP)',
    if (rules.useBy && useBy == null) 'use-by date (set shelf life days)',
    if (rules.licence.isNotEmpty && licenceNo.isEmpty) '${rules.licence} licence number (Settings)',
    if (address.isEmpty) 'business address (Settings)',
    if (rules.dietMark && mark == null) 'veg / non-veg mark',
  ];
}

class LabelService {
  final RiekiStore store;
  LabelService(this.store);

  FormulaRow? _formula(int itemId) => store.formulas.where((f) => f.outputItemId == itemId).firstOrNull;

  /// (name, grams) of the recipe's ingredients — packing left out.
  List<(ItemRow, Rational?)> _lines(int itemId) {
    final f = _formula(itemId);
    if (f == null) return const [];
    return [
      for (final l in store.formulaLines.where((l) => l.formulaId == f.id))
        if (store.item(l.itemId) case final it? when store.stockClassOfItem(it) != StockClass.packing)
          (it, gramsOf(l.qty, Units.parse(l.unit), store.converter(l.itemId))),
    ];
  }

  /// Ingredients heaviest first; a sub-recipe lists its own in brackets.
  String ingredientsOf(ItemRow item, {int depth = 0}) {
    if (item.ingredientsText.trim().isNotEmpty) return item.ingredientsText.trim();
    final lines = _lines(item.id);
    final byName = {for (final (it, _) in lines) it.name.toLowerCase(): it};
    return ingredientOrder([for (final (it, g) in lines) (it.name, g)])
        .map((n) {
          final it = byName[n.toLowerCase()]!;
          final inner = depth < 2 && _formula(it.id) != null ? ingredientsOf(it, depth: depth + 1) : '';
          return inner.isEmpty ? n : '$n ($inner)';
        })
        .join(', ');
  }

  /// Allergens: the product's own setting, else gathered from its recipe
  /// (each ingredient's setting, or a guess from its name).
  Set<String> allergensOf(ItemRow item, {int depth = 0}) {
    if (item.allergens.trim() == 'none') return {}; // owner: contains none
    final own = allergenKeys(item.allergens);
    if (own.isNotEmpty) return own.toSet();
    final lines = _lines(item.id);
    if (lines.isEmpty) return allergenHints(item.name, store.pack.allergenHints);
    return {for (final (it, _) in lines) ...(depth < 3 ? allergensOf(it, depth: depth + 1) : const <String>{})};
  }

  /// Pack quantity in the item's stock unit (null when it can't convert).
  Rational? packInStock(ItemRow item) {
    final q = item.packQty;
    if (q == null || item.packUnit.isEmpty) return null;
    final c = store.converter(item.id);
    final u = Units.parse(item.packUnit);
    return c.canConvert(u) ? c.toStock(q, u) : null;
  }

  Rational? mrpOf(ItemRow item) =>
      item.mrp ?? packMrp(item.salePrice, packInStock(item), gstRate: store.salesSvc.chargesGst ? item.gstRate : zero);

  LabelData labelFor(ItemRow item, {required String batchNo, required DateTime madeOn, DateTime? expiry}) {
    final b = store.business!;
    final mrp = mrpOf(item);
    final q = item.packQty;
    final usp = mrp == null || q == null || item.packUnit.isEmpty ? null : unitSalePrice(mrp, q, Units.parse(item.packUnit));
    final rules = store.pack.labelRules;
    return LabelData(
      name: item.name,
      mark: rules.dietMark ? store.foodMarkOf(item) : null,
      ingredients: rules.ingredients ? ingredientsOf(item) : '',
      allergens: [
        if (rules.allergens)
        for (final k in allergenLabels.keys)
          if (allergensOf(item).contains(k)) allergenLabels[k]!,
      ],
      netQty: q == null || item.packUnit.isEmpty ? '' : '${qtyText(q)} ${item.packUnit}',
      mrp: mrp,
      unitPrice: usp == null ? '' : '${inr(usp.$1)} per ${usp.$2}',
      batchNo: batchNo,
      madeOn: madeOn,
      useBy: useByDate(expiry: expiry, madeOn: madeOn, shelfLifeDays: item.shelfLifeDays),
      maker: b.legalName.isNotEmpty ? b.legalName : b.name,
      address: b.address,
      licenceNo: rules.licence.isEmpty ? '' : b.fssaiNo,
      rules: rules,
      care: [if (b.phone.isNotEmpty) b.phone, if (b.email.isNotEmpty) b.email].join(' · '),
      storage: item.storage,
      gtin: item.gtin,
      vegOnly: b.diet == Diet.veg,
    );
  }
}
