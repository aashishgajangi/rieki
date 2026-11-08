import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  final items = {1: 'Maida', 2: 'Sugar', 3: 'Refined Oil', 4: 'Sunflower Oil', 5: 'Rava Fine', 6: 'Rava'};

  test('normalising bill text', () {
    expect(normalizeItemText('MAIDA (50KG) BAG.'), 'maida 50 kg bag');
  });

  test('clear winners are matched; packing words and sizes ignored', () {
    expect(matchItem('Maida 50kg Bag', items), 1);
    expect(matchItem('SUGAR M-30', items), 2);
    expect(matchItem('Ref. Oil 15 Ltr Tin', items), 3);
    expect(matchItem('Rava Fine 1 kg', items), 5);
  });

  test('unsure → null (owner picks)', () {
    expect(matchItem('Oil 15L', items), isNull); // refined or sunflower?
    expect(matchItem('Suger', items), isNull); // spelling not guessed
    expect(matchItem('Cashew W240', items), isNull);
  });

  test('remembered names win, same supplier first', () {
    expect(matchItem('Oil 15L', items, rememberedAny: {'oil 15 l': 4}), 4);
    expect(matchItem('Oil 15L', items, rememberedForSupplier: {'oil 15 l': 3}, rememberedAny: {'oil 15 l': 4}), 3);
    expect(matchItem('Oil 15L', items, rememberedAny: {'oil 15 l': 99}), isNull); // item gone
  });
}
