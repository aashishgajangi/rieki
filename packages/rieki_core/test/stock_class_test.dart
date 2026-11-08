import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  StockClass c(ItemKind k, {bool used = false, bool sold = false, String cat = '', StockClass? o}) =>
      stockClassOf(kind: k, usedInRecipe: used, sold: sold, category: cat, override: o);

  test('R22 automatic classes', () {
    expect(c(ItemKind.purchased, used: true), StockClass.rawMaterial); // maida
    expect(c(ItemKind.purchased), StockClass.rawMaterial); // new, not used yet
    expect(c(ItemKind.purchased, used: true, cat: 'Packing material'), StockClass.packing); // bread pouch
    expect(c(ItemKind.purchased, sold: true), StockClass.traded); // bought biscuits resold
    expect(c(ItemKind.manufactured, sold: true), StockClass.finished); // bread
    expect(c(ItemKind.manufactured), StockClass.finished);
    expect(c(ItemKind.manufactured, used: true), StockClass.semiFinished); // dough
    expect(c(ItemKind.both, sold: true), StockClass.finished);
  });

  test('owner override wins', () {
    expect(c(ItemKind.purchased, used: true, o: StockClass.traded), StockClass.traded);
  });
}
