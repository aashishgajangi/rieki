import 'num.dart';
import 'units.dart';

/// docs/03-costing-rules.md R2 — purchase landed cost.
enum GstScheme { regular, composition, unregistered }

class PurchaseLine {
  final String itemId;
  final Rational qty;
  final Unit unit;
  final Rational rate;
  final bool rateIncludesTax;
  final Rational lineDiscount;

  /// Percent, e.g. 5 for 5%.
  final Rational gstRate;

  /// False when input tax credit can't be claimed for this item even under
  /// the regular scheme.
  final bool itcEligible;
  final UnitConverter converter;

  PurchaseLine({
    required this.itemId,
    required this.qty,
    required this.unit,
    required this.rate,
    required this.gstRate,
    required this.converter,
    this.rateIncludesTax = false,
    Rational? lineDiscount,
    this.itcEligible = true,
  }) : lineDiscount = lineDiscount ?? zero {
    if (qty <= zero) throw ArgumentError('qty must be positive ($itemId)');
    if (rate < zero) throw ArgumentError('rate cannot be negative ($itemId)');
  }
}

class PurchaseCharge {
  final String name;
  final Rational amount;
  PurchaseCharge(this.name, this.amount);
}

class PurchaseBill {
  final GstScheme scheme;
  final List<PurchaseLine> lines;
  final List<PurchaseCharge> charges;
  final Rational billDiscount;

  PurchaseBill({
    required this.scheme,
    required this.lines,
    this.charges = const [],
    Rational? billDiscount,
  }) : billDiscount = billDiscount ?? zero {
    if (lines.isEmpty) throw ArgumentError('bill has no lines');
  }
}

class LandedLine {
  final PurchaseLine line;
  final Rational stockQty;
  final Rational taxable;
  final Rational gst;
  final Rational chargeShare;
  final Rational billDiscountShare;
  final bool gstInCost;

  /// Value that enters inventory (6 dp).
  final Rational landedValue;

  LandedLine({
    required this.line,
    required this.stockQty,
    required this.taxable,
    required this.gst,
    required this.chargeShare,
    required this.billDiscountShare,
    required this.gstInCost,
    required this.landedValue,
  });

  /// Exact landed cost per stock unit.
  Rational get landedUnitCost => landedValue / stockQty;
}

class LandedCostResult {
  final List<LandedLine> lines;
  final Rational totalTaxable;
  final Rational totalGst;
  final Rational totalCharges;

  LandedCostResult(
      this.lines, this.totalTaxable, this.totalGst, this.totalCharges);

  /// Amount payable to the supplier (rounded to paise).
  Rational get payable => roundMoney(totalTaxable + totalGst + totalCharges);
}

/// Splits [amount] across [weights] proportionally, rounding each share to
/// 6 dp; the last non-zero share absorbs the rounding remainder.
List<Rational> allocate(Rational amount, List<Rational> weights) {
  final total = sumOf(weights);
  if (amount == zero) return List.filled(weights.length, zero);
  if (total <= zero) {
    throw ArgumentError('cannot allocate ${fixed(amount, 2)}: weights are zero');
  }
  final shares = <Rational>[];
  var allocated = zero;
  final lastIndex = weights.lastIndexWhere((w) => w != zero);
  for (var i = 0; i < weights.length; i++) {
    if (i == lastIndex) {
      shares.add(amount - allocated);
    } else {
      final s = roundTo(amount * weights[i] / total, unitCostScale);
      shares.add(s);
      allocated += s;
    }
  }
  return shares;
}

LandedCostResult computeLandedCost(PurchaseBill bill) {
  // Step 1: gross (ex-tax) less line discount.
  final afterLineDiscount = <Rational>[];
  for (final l in bill.lines) {
    var gross = l.qty * l.rate;
    if (l.rateIncludesTax) gross = gross / (one + pct(l.gstRate));
    final v = gross - l.lineDiscount;
    if (v < zero) throw ArgumentError('discount exceeds value (${l.itemId})');
    afterLineDiscount.add(v);
  }

  // Step 2: bill discount shared by value.
  final discountShares = allocate(bill.billDiscount, afterLineDiscount);
  final taxable = [
    for (var i = 0; i < bill.lines.length; i++)
      afterLineDiscount[i] - discountShares[i]
  ];

  // Step 4: charges shared by taxable value.
  final totalCharges = sumOf(bill.charges.map((c) => c.amount));
  final chargeShares = allocate(totalCharges, taxable);

  final out = <LandedLine>[];
  for (var i = 0; i < bill.lines.length; i++) {
    final l = bill.lines[i];
    final gst = taxable[i] * pct(l.gstRate);
    final gstInCost = bill.scheme != GstScheme.regular || !l.itcEligible;
    final value = roundTo(
        taxable[i] + chargeShares[i] + (gstInCost ? gst : zero),
        unitCostScale);
    out.add(LandedLine(
      line: l,
      stockQty: l.converter.toStock(l.qty, l.unit),
      taxable: taxable[i],
      gst: gst,
      chargeShare: chargeShares[i],
      billDiscountShare: discountShares[i],
      gstInCost: gstInCost,
      landedValue: value,
    ));
  }
  return LandedCostResult(
    out,
    sumOf(taxable),
    sumOf(out.map((e) => e.gst)),
    totalCharges,
  );
}
