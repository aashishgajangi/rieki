import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('profit per piece, per kg and per batch from a price per piece', () {
    // Besan ladoo: full cost ₹21.50 a piece, sold at ₹35 (before GST); 1 pc = 50 g.
    final pc = UnitProfit(di(35), d('21.5'));
    expect(pc.profit, d('13.5'));
    expect(pc.marginPct, d('13.5') / di(35) * hundred); // 38.57…%
    final kg = pc.per(di(20)); // 20 pieces in a kg
    expect(kg.price, di(700));
    expect(kg.cost, di(430));
    expect(kg.profit, di(270));
    expect(kg.marginPct, pc.marginPct); // margin doesn't change with the unit
    final batch = pc.times(di(43));
    expect(batch.profit, d('580.5'));
  });

  test('loss and zero price', () {
    expect(UnitProfit(di(20), di(25)).profit, di(-5));
    expect(UnitProfit(zero, di(25)).marginPct, isNull);
  });
}
