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

  group('new item from a bill line', () {
    NewItemSuggestion sug(String desc, String unit, {String hsn = '', String? gst}) =>
        suggestNewItem(ReadLine(description: desc, unit: unit, hsn: hsn, gstRate: gst == null ? null : d(gst)));

    test('standard unit on the bill is the stock unit', () {
      final s = sug('Sugar M-30', 'kg', hsn: '17019910', gst: '5');
      expect((s.name, s.stockUnit, s.pack, s.gstRate, s.hsn), ('Sugar M-30', 'kg', null, di(5), '17019910'));
    });

    test('pack unit + size in the name → stock in kg with "1 Bag = 50 kg"', () {
      final s = sug('Maida 50kg Bag', 'Bag');
      expect((s.stockUnit, s.pack), ('kg', ('bag', di(50))));
      expect(sug('Refined Oil 15L', 'Tin').pack, ('tin', di(15)));
      expect(sug('Refined Oil 15L', 'Tin').stockUnit, 'l');
      expect(sug('Salt 1kg', 'Pkt.').pack, ('pkt', di(1)));
      expect(sug('Cocoa 500 g', 'Box').pack, ('box', di(500)));
      expect(sug('Cocoa 500 g', 'Box').stockUnit, 'g');
    });

    test('size but no unit printed → stock in that unit, no pack', () {
      final s = sug('Ghee 1 ltr', '');
      expect((s.stockUnit, s.pack), ('l', null));
    });

    test('nothing to go on → pieces', () {
      final s = sug('Cake box', 'Box');
      expect((s.stockUnit, s.pack), ('pcs', null));
    });
  });
}
