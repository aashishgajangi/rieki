import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

// docs R1b: an item sold in more than one unit, each with its own price.
void main() {
  // Kaju kept in kg: ₹475/kg incl. 5% GST; a 250 g box has its own price ₹130.
  final perKg = priceBeforeGst(di(475), di(5));
  final boxPrice = priceBeforeGst(di(130), di(5));
  Rational? price(String unit, {bool withGst = true, Map<String, Rational>? own, Rational? stock}) => unitSellingPrice(
        unit: unit,
        stockUnit: 'kg',
        stockPrice: stock ?? perKg,
        gstRate: di(5),
        withGst: withGst,
        unitPrices: own ?? {'box': boxPrice},
        perStockUnit: () => UnitConverter(Units.kg, [ItemConversion(one, Unit.pack('box'), d('0.25'), Units.kg)])
            .factor(Units.parse(unit), Units.kg),
      );

  test('a unit with its own price uses it, not the converted price', () {
    expect(price('box'), di(130)); // not 475 × 0.25 = 118.75
    expect(price('Box'), di(130)); // capitals do not matter
    expect(price('box', withGst: false), d('123.81'));
  });

  test('other units still follow the stock price exactly', () {
    expect(price('kg'), di(475));
    expect(price('g'), d('0.475'));
    expect(price('box', own: const {}), d('118.75')); // no own price: converted
  });

  test('own price works even when the stock unit has none', () {
    expect(price('box', stock: null, own: {'box': boxPrice}), di(130));
    expect(unitSellingPrice(
      unit: 'kg', stockUnit: 'kg', stockPrice: null, gstRate: di(5), withGst: true, perStockUnit: () => one), isNull);
  });

  test('the conversion is asked only when needed', () {
    var asked = 0;
    unitSellingPrice(unit: 'box', stockUnit: 'kg', stockPrice: perKg, gstRate: di(5), withGst: true,
        unitPrices: {'box': boxPrice}, perStockUnit: () => di(asked++));
    unitSellingPrice(unit: 'kg', stockUnit: 'kg', stockPrice: perKg, gstRate: di(5), withGst: true, perStockUnit: () => di(asked++));
    expect(asked, 0);
  });
}
