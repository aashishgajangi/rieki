import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('unit sale price: per g under 1 kg, per kg over, none at exactly 1 kg', () {
    expect(unitSalePrice(d('120'), d('250'), Units.g), (d('0.48'), 'g'));
    expect(unitSalePrice(d('900'), d('2'), Units.kg), (d('450'), 'kg'));
    expect(unitSalePrice(d('500'), d('1'), Units.kg), isNull);
    expect(unitSalePrice(d('500'), d('1000'), Units.g), isNull);
    expect(unitSalePrice(d('90'), d('500'), Units.ml), (d('0.18'), 'ml'));
    expect(unitSalePrice(d('60'), d('12'), Units.pcs), (d('5'), 'piece'));
    expect(unitSalePrice(d('60'), d('1'), Units.pcs), isNull);
    expect(unitSalePrice(d('100'), d('333'), Units.g), (d('0.30'), 'g')); // 0.3003 → 0.30
  });

  test('ingredients heaviest first; unknown weights last; no repeats', () {
    expect(
      ingredientOrder([('Sugar', d('300')), ('Cashew', d('500')), ('Cardamom', null), ('Ghee', d('50')), ('sugar', d('10'))]),
      ['Cashew', 'Sugar', 'Ghee', 'Cardamom'],
    );
  });

  test('allergens: stored list, name hints, pack MRP, use-by', () {
    expect(allergenKeys('nuts, milk ,bogus'), ['milk', 'nuts']);
    expect(allergenHints('Kaju W-320 (Cashew)', {'kaju': 'nuts', 'cashew': 'nuts', 'maida': 'gluten'}), {'nuts'});
    expect(packMrp(d('480'), d('0.25')), d('120'));
    expect(packMrp(null, d('1')), isNull);
    expect(packMrp(d('400'), d('0.25'), gstRate: d('5')), d('105'));
    expect(useByDate(madeOn: DateTime(2026, 11, 25, 15), shelfLifeDays: 10), DateTime(2026, 12, 5));
    expect(useByDate(expiry: DateTime(2027, 1, 1), madeOn: DateTime(2026, 11, 1), shelfLifeDays: 10), DateTime(2027, 1, 1));
  });
}
