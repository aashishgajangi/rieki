import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('num', () {
    test('half away from zero', () {
      expect(fixed(d('0.005'), 2), '0.01');
      expect(fixed(d('-0.005'), 2), '-0.01');
      expect(fixed(d('2.344999'), 2), '2.34');
      expect(fixed(d('1') / di(3), 6), '0.333333');
    });
    test('Indian grouping', () {
      expect(inr(d('1234567.5')), '₹12,34,567.50');
      expect(inr(d('999')), '₹999.00');
      expect(inr(d('-100000')), '-₹1,00,000.00');
    });
    test('quantity display trims zeros but keeps decimals', () {
      expect(qtyText(d('2.351')), '2.351');
      expect(qtyText(di(16)), '16');
      expect(qtyText(d('0.4600')), '0.46');
      expect(qtyText(d('78.36666')), '78.367');
    });
    test('no float drift: 0.1 + 0.2 == 0.3', () {
      expect(d('0.1') + d('0.2'), d('0.3'));
    });
  });

  group('units', () {
    test('same dimension', () {
      final c = UnitConverter(Units.kg);
      expect(c.toStock(di(800), Units.g), d('0.8'));
    });
    test('density conversion applies to all volume units', () {
      final c = UnitConverter(
          Units.kg, [ItemConversion(one, Units.l, d('0.92'), Units.kg)]);
      expect(c.toStock(di(500), Units.ml), d('0.46'));
      expect(c.fromStock(d('0.92'), Units.l), one);
    });
    test('pack chained through standard unit', () {
      expect(bag50kg.toStock(di(2), bag), di(100));
      expect(bag50kg.fromStock(di(25), bag), d('0.5'));
      expect(bag50kg.toStock(di(1), bag), di(50));
    });
    test('missing conversion is an error, never a guess', () {
      expect(() => UnitConverter(Units.kg).toStock(one, Units.l),
          throwsA(isA<UnitConversionError>()));
      expect(() => UnitConverter(Units.kg).toStock(one, Unit.pack('box')),
          throwsA(isA<UnitConversionError>()));
    });
  });

  group('landed cost', () {
    test('tax-inclusive rate and bill discount', () {
      final r = computeLandedCost(PurchaseBill(
        scheme: GstScheme.regular,
        lines: [
          PurchaseLine(
              itemId: 'a',
              qty: di(10),
              unit: Units.kg,
              rate: d('105'),
              rateIncludesTax: true,
              gstRate: di(5),
              converter: UnitConverter(Units.kg)),
          PurchaseLine(
              itemId: 'b',
              qty: di(10),
              unit: Units.kg,
              rate: di(100),
              gstRate: di(5),
              converter: UnitConverter(Units.kg)),
        ],
        billDiscount: di(100),
      ));
      // each line taxable 1000 before discount, 950 after
      expect(fixed(r.lines[0].landedUnitCost, 2), '95.00');
      expect(fixed(r.lines[1].landedUnitCost, 2), '95.00');
      expect(fixed(r.payable, 2), '1995.00');
    });
    test('allocation shares always add up exactly', () {
      final shares = allocate(di(100), [di(1), di(1), di(1)]);
      expect(sumOf(shares), di(100));
    });
    test('non-ITC item includes GST under regular scheme', () {
      final r = computeLandedCost(PurchaseBill(scheme: GstScheme.regular, lines: [
        PurchaseLine(
            itemId: 'a',
            qty: di(1),
            unit: Units.pcs,
            rate: di(100),
            gstRate: di(18),
            itcEligible: false,
            converter: UnitConverter(Units.pcs)),
      ]));
      expect(fixed(r.lines[0].landedUnitCost, 2), '118.00');
    });
  });

  group('ledger', () {
    test('FEFO picks earliest expiry even if received later', () {
      final inv = Inventory();
      inv.receive(
          itemId: 'milk', qty: di(10), value: di(500), at: day(1), expiry: day(20));
      inv.receive(
          itemId: 'milk', qty: di(10), value: di(600), at: day(2), expiry: day(10));
      final r = inv.issue(itemId: 'milk', qty: di(5), at: day(3));
      expect(fixed(r.cost, 2), '300.00');
    });
    test('value is conserved to the paisa with awkward fractions', () {
      final inv = Inventory();
      inv.receive(itemId: 'x', qty: di(3), value: di(100), at: day(1));
      final a = inv.issue(itemId: 'x', qty: one, at: day(2)).cost;
      final b = inv.issue(itemId: 'x', qty: one, at: day(2)).cost;
      final c = inv.issue(itemId: 'x', qty: one, at: day(2)).cost;
      expect(a + b + c, di(100));
      expect(inv.onHandValue('x'), zero);
    });
    test('insufficient stock is blocked by default', () {
      final inv = Inventory();
      inv.receive(itemId: 'x', qty: di(5), value: di(50), at: day(1));
      expect(() => inv.issue(itemId: 'x', qty: di(6), at: day(2)),
          throwsA(isA<InsufficientStock>()));
      expect(inv.onHand('x'), di(5));
    });
    test('negative stock when allowed is flagged estimated and settled later', () {
      final inv = Inventory();
      inv.receive(itemId: 'x', qty: di(5), value: di(50), at: day(1));
      final r = inv.issue(itemId: 'x', qty: di(7), at: day(2), allowNegative: true);
      expect(r.estimated, isTrue);
      expect(fixed(r.cost, 2), '70.00');
      expect(inv.onHand('x'), di(-2));
      inv.receive(itemId: 'x', qty: di(10), value: di(120), at: day(3));
      expect(inv.onHand('x'), di(8));
    });
    test('reversal restores lots and keeps history', () {
      final inv = Inventory();
      inv.receive(itemId: 'x', qty: di(10), value: di(100), at: day(1));
      final r = inv.issue(itemId: 'x', qty: di(4), at: day(2));
      inv.reverse(r.movements.single.seq, at: day(3));
      expect(inv.onHand('x'), di(10));
      expect(inv.onHandValue('x'), di(100));
      expect(inv.movements.length, 3);
      expect(() => inv.reverse(r.movements.single.seq, at: day(3)),
          throwsArgumentError);
    });
    test('cannot reverse a receipt whose lot was already used', () {
      final inv = Inventory();
      inv.receive(itemId: 'x', qty: di(10), value: di(100), at: day(1));
      inv.issue(itemId: 'x', qty: di(1), at: day(2));
      expect(() => inv.reverse(inv.movements.first.seq, at: day(3)),
          throwsArgumentError);
    });
  });

  group('formula', () {
    test('wastage means share of issued quantity', () {
      final l = FormulaLine('onion', di(850), Units.g, wastagePct: di(15));
      expect(l.issuedQty(), di(1000));
    });
    test('scaling batches', () {
      final cat = bakeryCatalog();
      final one = FormulaCoster(cat).cost(cat.dough);
      final three = FormulaCoster(cat).cost(cat.dough, batches: di(3));
      expect(three.total, one.total * di(3));
      expect(three.unitCost, one.unitCost);
    });
    test('missing cost is an error, never zero', () {
      final cat = bakeryCatalog()..costs.remove('yeast');
      expect(() => FormulaCoster(cat).cost(cat.dough),
          throwsA(isA<MissingCost>()));
    });
    test('cycle detection', () {
      final cat = _CycleCatalog();
      expect(() => FormulaCoster(cat).unitCostOf('a'),
          throwsA(isA<FormulaCycle>()));
    });
  });

  group('pricing', () {
    test('markup vs margin are different', () {
      expect(priceForMarkup(di(100), di(30)), di(130));
      expect(fixed(priceForMargin(di(100), di(30)), 2), '142.86');
      expect(fixed(marginPctOf(di(130), di(100)), 2), '23.08');
    });
    test('channel net round-trips', () {
      final p = channelPrice(di(100), commissionPct: di(25), fee: di(5));
      expect(channelNet(p, commissionPct: di(25), fee: di(5)), di(100));
    });
    test('break-even impossible when price ≤ variable cost', () {
      expect(breakEvenUnits(di(1000), di(10), di(12)), isNull);
    });
  });

  test('price change % and CGST/SGST split', () {
    expect(fixed(changePct(di(30), d('31.5'))!, 2), '5.00');
    expect(changePct(zero, one), isNull);
    final (c, s) = splitIntraState(d('10.05'));
    expect([fixed(c, 2), fixed(s, 2)], ['5.03', '5.02']);
    expect(c + s, d('10.05'));
  });

  test('batch capacity: limiting ingredient decides', () {
    // ladoo per batch: besan 1 kg, sugar 0.75 kg, ghee 0.6 kg
    final c = batchCapacity([di(1), d('0.75'), d('0.6')], [d('5.5'), di(3), d('1.9')]);
    expect(c.batches, BigInt.from(3)); // ghee 1.9 / 0.6 = 3.17
    expect(c.limitingLine, 2);
    expect(fixed(c.perLine[0], 2), '5.50');
    final none = batchCapacity([di(1)], [d('-2')]);
    expect(none.batches, BigInt.zero);
  });

  test('GST inter-state uses IGST', () {
    final inv = computeInvoice(
        [SaleLine(name: 'x', qty: di(1), price: di(100), gstRate: di(18))],
        interState: true);
    expect(fixed(inv.igst, 2), '18.00');
    expect(inv.cgst, zero);
  });

  test('average daily usage needs 14 days of history', () {
    final inv = Inventory();
    inv.receive(itemId: 'x', qty: di(1000), value: di(1000), at: day(1));
    for (var i = 2; i <= 21; i++) {
      inv.issue(itemId: 'x', qty: di(10), at: day(i));
    }
    expect(averageDailyUsage(inv, 'x', asOf: day(10)), isNull);
    // 20 issues of 10 over a 20-day window
    expect(averageDailyUsage(inv, 'x', asOf: day(21)), di(10));
  });
}

class _CycleCatalog implements CostCatalog {
  @override
  UnitConverter converterFor(String itemId) => UnitConverter(Units.kg);
  @override
  Formula? formulaFor(String itemId) => Formula(
        id: itemId,
        outputItemId: itemId,
        outputQty: one,
        outputUnit: Units.kg,
        lines: [FormulaLine(itemId == 'a' ? 'b' : 'a', one, Units.kg)],
      );
  @override
  Rational? purchasedUnitCost(String itemId) => null;
}
