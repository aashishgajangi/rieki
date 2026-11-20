import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/business_kind.dart';
import 'package:rieki_core/rieki_core.dart';

void main() {
  test('switching what the business does picks a fitting industry', () {
    // Reseller → Make: recipes and production come back (food).
    expect(packAfterTypeChange(BusinessType.manufacturer, 'retail').id, 'food');
    expect(packAfterTypeChange(BusinessType.hybrid, 'retail').production, isTrue);
    // A maker keeps its industry.
    expect(packAfterTypeChange(BusinessType.manufacturer, 'electronics').id, 'electronics');
    // Make → Resell: the reseller pack.
    expect(packAfterTypeChange(BusinessType.reseller, 'food').id, 'shop'); // any goods, no food questions
    expect(packsFor(BusinessType.reseller).map((p) => p.id), ['shop', 'retail']);
    expect(packsFor(BusinessType.manufacturer).every((p) => p.production), isTrue);
    // Food first: new makers are not offered electronics; a business using it keeps it.
    expect(packsFor(BusinessType.manufacturer).map((p) => p.id), ['food']);
    expect(packsFor(BusinessType.manufacturer, keep: 'electronics').map((p) => p.id), ['food', 'electronics']);
  });
}
