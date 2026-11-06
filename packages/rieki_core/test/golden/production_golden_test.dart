// GOLDEN — owner's besan ladoo, production run (docs R6, case PR-L1).
// Expected values hand-calculated; please verify.
import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

import '../support.dart';

class LadooCat implements CostCatalog {
  final Inventory inv;
  LadooCat(this.inv);
  @override
  UnitConverter converterFor(String id) => UnitConverter(id == 'ladoo' ? Units.pcs : Units.kg);
  @override
  Formula? formulaFor(String id) => null;
  @override
  Rational? purchasedUnitCost(String id) => inv.averageCost(id) ?? inv.lastUnitCost(id);
}

void main() {
  test('PR-L1 ladoo: ghee over-used by 20 g, 80 pieces counted', () {
    final inv = Inventory();
    inv.receive(itemId: 'besan', qty: di(5), value: di(600), at: day(1)); // ₹120/kg
    inv.receive(itemId: 'sugar', qty: di(5), value: di(450), at: day(1)); // ₹90/kg
    inv.receive(itemId: 'ghee', qty: di(2), value: di(1998), at: day(1)); // ₹999/kg
    inv.receive(itemId: 'raisin', qty: d('0.1'), value: di(65), at: day(1)); // ₹650/kg

    final f = Formula(
      id: 'ladoo',
      outputItemId: 'ladoo',
      outputQty: di(80),
      outputUnit: Units.pcs,
      lines: [
        FormulaLine('besan', di(1), Units.kg),
        FormulaLine('sugar', di(750), Units.g),
        FormulaLine('ghee', di(600), Units.g),
        FormulaLine('raisin', di(1), Units.g),
      ],
    );
    final planned = FormulaCoster(LadooCat(inv)).cost(f);
    expect(fixed(planned.total, 2), '787.55');

    final actual = [di(1), d('0.75'), d('0.62'), d('0.001')];
    final costs = [
      for (var i = 0; i < actual.length; i++)
        inv.issue(itemId: planned.lines[i].line.itemId, qty: actual[i], at: day(2)).cost,
    ];
    final r = summarizeRun(planned: planned, actualQty: actual, actualCost: costs, actualOutputQty: di(80));

    expect(fixed(r.totalCost, 2), '807.53'); // 120 + 67.50 + 619.38 + 0.65
    expect(fixed(r.unitCost, 6), '10.094125'); // per ladoo
    expect(fixed(r.standardUnitCost, 6), '9.844375'); // recipe says 787.55 / 80
    expect(fixed(r.lines[2].qtyVariance, 2), '19.98'); // 20 g ghee × ₹999/kg
    expect(r.lines[2].priceVariance, zero);
    expect(fixed(r.unitCostVariance, 6), '0.249750');
    expect(fixed(r.outputPct, 0), '100');
    // stock left: ghee 2 − 0.62 = 1.38 kg
    expect(inv.onHand('ghee'), d('1.38'));
  });

  test('direct costs: per batch scales with batches, per unit with actual output', () {
    final inv = Inventory()..receive(itemId: 'besan', qty: di(10), value: di(1200), at: day(1));
    final f = Formula(
      id: 'x',
      outputItemId: 'ladoo',
      outputQty: di(80),
      outputUnit: Units.pcs,
      lines: [FormulaLine('besan', di(1), Units.kg)],
      directCosts: [DirectCost('Gas', di(50)), DirectCost('Box', d('0.5'), perOutputUnit: true)],
    );
    final planned = FormulaCoster(LadooCat(inv)).cost(f, batches: di(2));
    expect(fixed(planned.directCost, 2), '180.00'); // 2×50 + 160×0.5
    final cost = inv.issue(itemId: 'besan', qty: di(2), at: day(2)).cost;
    final r = summarizeRun(planned: planned, actualQty: [di(2)], actualCost: [cost], actualOutputQty: di(150));
    expect(fixed(r.actualDirectCost, 2), '175.00'); // 2×50 + 150×0.5
    expect(fixed(r.unitCost, 6), '2.766667'); // (240 + 175) / 150
    expect(fixed(r.outputPct, 2), '93.75');
  });
}
