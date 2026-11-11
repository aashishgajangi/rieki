import 'num.dart';
import 'units.dart';

/// docs/03-costing-rules.md R25 — packing label figures (FSSAI Labelling &
/// Display Regulations 2020; Legal Metrology (Packaged Commodities) Rules).

/// Allergens FSSAI asks to declare ("Contains: …"), with their label text.
const allergenLabels = {
  'gluten': 'Gluten (wheat)',
  'milk': 'Milk',
  'nuts': 'Tree nuts',
  'peanut': 'Peanut',
  'egg': 'Egg',
  'soy': 'Soy',
  'fish': 'Fish',
  'crustacean': 'Crustacean',
  'sulphite': 'Sulphite',
};

/// Allergen keys from a stored list ("milk,nuts"), unknown ones dropped,
/// in the order of [allergenLabels].
List<String> allergenKeys(String stored) {
  final s = stored.split(',').map((x) => x.trim()).toSet();
  return [for (final k in allergenLabels.keys) if (s.contains(k)) k];
}

/// Allergens an ingredient probably has, from its name (words of the
/// industry pack's [hints]: word → allergen key). Used only when the owner
/// has not set the ingredient's allergens.
Set<String> allergenHints(String name, Map<String, String> hints) {
  final words = name.toLowerCase().split(RegExp(r'[^a-z]+')).where((w) => w.isNotEmpty);
  return {for (final w in words) if (hints[w] != null) hints[w]!};
}

/// Ingredient names for the label: heaviest first (by weight going into the
/// recipe); those whose weight is not known go last, in recipe order.
List<String> ingredientOrder(List<(String, Rational?)> lines) {
  final indexed = lines.indexed.toList();
  indexed.sort((a, b) {
    final ga = a.$2.$2, gb = b.$2.$2;
    if (ga == null && gb == null) return a.$1.compareTo(b.$1);
    if (ga == null) return 1;
    if (gb == null) return -1;
    final c = gb.compareTo(ga);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  final seen = <String>{};
  return [for (final (_, (n, _)) in indexed) if (seen.add(n.toLowerCase())) n];
}

/// Unit sale price (Legal Metrology 2022): under 1 kg / 1 l → per g / ml;
/// over → per kg / l; by number → per piece when more than one. Null when
/// not needed (exactly 1 kg / 1 l / 1 piece: the MRP is the unit price) or
/// not a measured unit. Rounded to paise.
(Rational, String)? unitSalePrice(Rational mrp, Rational qty, Unit unit) {
  if (qty <= zero) return null;
  final base = qty * unit.factor;
  switch (unit.dimension) {
    case Dimension.mass || Dimension.volume:
      final small = unit.dimension == Dimension.mass ? 'g' : 'ml';
      final big = unit.dimension == Dimension.mass ? 'kg' : 'l';
      if (base == di(1000)) return null;
      return base < di(1000) ? (roundMoney(mrp / base), small) : (roundMoney(mrp / (base / di(1000))), big);
    case Dimension.count:
      if (base <= one) return null;
      return (roundMoney(mrp / base), 'piece');
    default:
      return null;
  }
}

/// MRP of one pack (incl. all taxes) from the selling price per stock unit
/// before GST: price × stock units in the pack × (1 + GST). [packInStock]
/// is the pack's net quantity in the stock unit (null: can't convert).
Rational? packMrp(Rational? pricePerStockUnit, Rational? packInStock, {Rational? gstRate}) =>
    pricePerStockUnit == null || packInStock == null
        ? null
        : roundMoney(pricePerStockUnit * packInStock * (one + pct(gstRate ?? zero)));

/// "Use by" date: expiry if known, else made on + shelf life (days).
DateTime? useByDate({DateTime? expiry, required DateTime madeOn, int? shelfLifeDays}) =>
    expiry ?? (shelfLifeDays == null ? null : DateTime(madeOn.year, madeOn.month, madeOn.day + shelfLifeDays));
