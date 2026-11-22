import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/widgets/how_it_works.dart';
import 'package:rieki_core/rieki_core.dart';

List<String> titles({required IndustryPack pack, required bool makes, bool stock = true, bool profit = true}) =>
    [for (final s in HowItWorks.stepsFor(pack: pack, makes: makes, stock: stock, profit: profit)) s.$2];

void main() {
  test('a maker: add, recipe, purchase, make, sell, profit', () {
    expect(titles(pack: foodPack, makes: true), [
      'Add your raw materials',
      'Write the recipe',
      'Enter your purchase bills',
      'Make a batch',
      'Sell with a bill',
      'See your profit',
    ]);
  });

  test('a shop: no recipe or production words', () {
    expect(titles(pack: shopPack, makes: false), ['Add your items', 'Enter your purchase bills', 'Sell with a bill', 'See your profit']);
  });

  test('billing only: add items and sell', () {
    expect(titles(pack: shopPack, makes: false, stock: false, profit: false), ['Add your items', 'Sell with a bill']);
  });
}
