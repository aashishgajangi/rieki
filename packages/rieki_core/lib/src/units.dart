import 'num.dart';

/// docs/02-core-model.md "Unit", docs/03-costing-rules.md R1.
enum Dimension { mass, volume, count, length, area, pack }

class Unit {
  /// Short code shown to users, e.g. "kg", "ml", "bag".
  final String code;
  final Dimension dimension;

  /// Factor to the dimension base (g, ml, pcs, mm, sq mm). Ignored for packs.
  final Rational factor;

  Unit(this.code, this.dimension, this.factor);

  /// A packaging unit (bag, box, crate…) that only converts through an
  /// item conversion.
  factory Unit.pack(String code) => Unit(code, Dimension.pack, one);

  /// Packaging units match whatever their capitals: "Box" on the item and
  /// "box" on a supplier's bill are the same box (2026-11-26).
  String get _key => dimension == Dimension.pack ? code.trim().toLowerCase() : code;

  @override
  bool operator ==(Object other) =>
      other is Unit && other._key == _key && other.dimension == dimension;

  @override
  int get hashCode => Object.hash(_key, dimension);

  @override
  String toString() => code;
}

/// Built-in standard units.
class Units {
  static final g = Unit('g', Dimension.mass, one);
  static final kg = Unit('kg', Dimension.mass, di(1000));
  static final quintal = Unit('quintal', Dimension.mass, di(100000));
  static final tonne = Unit('tonne', Dimension.mass, di(1000000));
  static final mg = Unit('mg', Dimension.mass, d('0.001'));

  static final ml = Unit('ml', Dimension.volume, one);
  static final l = Unit('l', Dimension.volume, di(1000));

  static final pcs = Unit('pcs', Dimension.count, one);
  static final dozen = Unit('dozen', Dimension.count, di(12));

  static final mm = Unit('mm', Dimension.length, one);
  static final cm = Unit('cm', Dimension.length, di(10));
  static final m = Unit('m', Dimension.length, di(1000));
  static final inch = Unit('inch', Dimension.length, d('25.4'));
  static final ft = Unit('ft', Dimension.length, d('304.8'));

  static final sqm = Unit('sqm', Dimension.area, di(1000000));
  static final sqft = Unit('sqft', Dimension.area, d('92903.04'));

  static final List<Unit> all = [
    mg, g, kg, quintal, tonne, ml, l, pcs, dozen, mm, cm, m, inch, ft, sqm, sqft
  ];

  static Unit? byCode(String code) {
    for (final u in all) {
      if (u.code == code) return u;
    }
    return null;
  }

  /// A standard unit from the way people write it on bills and sheets
  /// ("Kgs", "Ltr.", "Nos", "dz"); null if it is not a standard unit.
  static Unit? fromText(String text) {
    final k = text.trim().toLowerCase().replaceAll('.', '').replaceAll(' ', '');
    return byCode(_unitAliases[k] ?? k);
  }

  /// Standard unit for [code], or a packaging unit (bag, box…) otherwise.
  static Unit parse(String code) => byCode(code) ?? Unit.pack(code);
}

/// "1 bag = 50 kg", "1 l = 0.92 kg", "1 box = 12 pcs".
class ItemConversion {
  final Rational fromQty;
  final Unit fromUnit;
  final Rational toQty;
  final Unit toUnit;

  ItemConversion(this.fromQty, this.fromUnit, this.toQty, this.toUnit) {
    if (fromQty <= zero || toQty <= zero) {
      throw ArgumentError('conversion quantities must be positive');
    }
  }

  @override
  String toString() => '$fromQty $fromUnit = $toQty $toUnit';
}

class UnitConversionError implements Exception {
  final String message;
  UnitConversionError(this.message);
  @override
  String toString() => 'UnitConversionError: $message';
}

/// Converts quantities for one item into its stock unit.
class UnitConverter {
  final Unit stockUnit;
  final List<ItemConversion> conversions;

  UnitConverter(this.stockUnit, [this.conversions = const []]);

  static bool _sameDimension(Unit a, Unit b) =>
      a == b || (a.dimension == b.dimension && a.dimension != Dimension.pack);

  /// Multiplier m such that `qty [from]` = `qty * m [to]`.
  Rational factor(Unit from, Unit to) {
    // Breadth-first search over standard same-dimension links and the
    // item's conversions (usable in both directions).
    final visited = <Unit>{};
    final queue = <(Unit, Rational)>[(from, one)];
    while (queue.isNotEmpty) {
      final (unit, f) = queue.removeAt(0);
      if (_sameDimension(unit, to)) {
        return unit == to ? f : f * unit.factor / to.factor;
      }
      if (!visited.add(unit)) continue;
      for (final c in conversions) {
        if (_sameDimension(unit, c.fromUnit)) {
          final std = unit == c.fromUnit ? one : unit.factor / c.fromUnit.factor;
          queue.add((c.toUnit, f * std * c.toQty / c.fromQty));
        }
        if (_sameDimension(unit, c.toUnit)) {
          final std = unit == c.toUnit ? one : unit.factor / c.toUnit.factor;
          queue.add((c.fromUnit, f * std * c.fromQty / c.toQty));
        }
      }
    }
    throw UnitConversionError(
        'no conversion from $from to $to (add an item conversion)');
  }

  /// True when [unit] can be converted to the stock unit.
  bool canConvert(Unit unit) {
    try {
      factor(unit, stockUnit);
      return true;
    } on UnitConversionError {
      return false;
    }
  }

  /// Every unit this item can be entered in: standard units reachable from
  /// the stock unit plus packaging units from its conversions.
  List<Unit> usableUnits() {
    final candidates = <Unit>{
      stockUnit,
      ...Units.all,
      for (final c in conversions) ...[c.fromUnit, c.toUnit],
    };
    return candidates.where(canConvert).toList();
  }

  Rational toStock(Rational qty, Unit unit) => qty * factor(unit, stockUnit);

  Rational fromStock(Rational stockQty, Unit unit) =>
      stockQty * factor(stockUnit, unit);
}

/// Common ways people write units → unit codes.
const _unitAliases = {
  'kgs': 'kg', 'kilo': 'kg', 'kilogram': 'kg', 'kilograms': 'kg', 'kilos': 'kg',
  'gm': 'g', 'gms': 'g', 'gram': 'g', 'grams': 'g', 'grm': 'g', 'gr': 'g',
  'ltr': 'l', 'ltrs': 'l', 'lt': 'l', 'litre': 'l', 'litres': 'l', 'liter': 'l', 'liters': 'l',
  'mls': 'ml', 'millilitre': 'ml', 'milliliter': 'ml',
  'pc': 'pcs', 'piece': 'pcs', 'pieces': 'pcs', 'nos': 'pcs', 'no': 'pcs', 'unit': 'pcs', 'units': 'pcs',
  'dz': 'dozen', 'doz': 'dozen', 'dzn': 'dozen',
  'qtl': 'quintal', 'ton': 'tonne', 'tons': 'tonne', 'mt': 'tonne',
  'mtr': 'm', 'meter': 'm', 'metre': 'm', 'feet': 'ft', 'foot': 'ft',
  // Plurals and the way they are printed (2026-11-26).
  'mtrs': 'm', 'meters': 'm', 'metres': 'm', 'cms': 'cm', 'mms': 'mm', 'mgs': 'mg',
  'inches': 'inch', 'ins': 'inch', 'ft2': 'sqft', 'sqfeet': 'sqft', 'sqmt': 'sqm', 'sqmtr': 'sqm', 'sqmeter': 'sqm',
  'sqmetre': 'sqm', 'm2': 'sqm', 'tonnes': 'tonne', 'quintals': 'quintal', 'dozens': 'dozen',
};

/// docs R26 — an item's stock unit changes: 1 old unit = [factor] new units.
class UnitChange {
  final Rational factor;
  const UnitChange(this.factor);

  /// A quantity in the old unit, in the new unit.
  Rational qty(Rational oldQty) => roundTo(oldQty * factor, qtyScale);

  /// A price or cost per old unit, per new unit.
  Rational perUnit(Rational perOld) => roundTo(perOld / factor, unitCostScale);
}

/// Quantity with its unit for display; 1000 g or more reads in kg (ml → l,
/// mg → g), so stock shows "20 kg", not "20000 g".
String qtyInUnit(Rational qty, String unit) {
  const bigger = {'g': 'kg', 'ml': 'l', 'mg': 'g'};
  final to = bigger[unit];
  if (to != null && qty.abs() >= di(1000)) return '${qtyText(qty / di(1000))} $to';
  return '${qtyText(qty)} $unit';
}

/// The unit as a word after "per" / "every": pcs → piece, so text reads
/// "₹12.03 per piece". Other units stay as they are (kg, l, box…).
String unitWord(String unit) => const {'pcs': 'piece', 'pc': 'piece', 'nos': 'piece', 'pkt': 'packet'}[unit] ?? unit;
