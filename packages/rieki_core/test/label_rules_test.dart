import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

// Rule 5: label rules are pack data, not code.
void main() {
  test('food packs carry the FSSAI label rules; others the basic label', () {
    expect(foodPack.labelRules.licence, 'FSSAI');
    expect(foodPack.foodLabels, isTrue);
    expect(resellerPack.labelRules.licenceDigits, 14);
    expect(shopPack.foodLabels, isFalse);
    expect(shopPack.labelRules.licence, '');
    expect(electronicsPack.labelRules.licence, '');
    expect(electronicsPack.foodLabels, isFalse);
    expect(electronicsPack.labelRules.ingredients, isFalse);
  });
}
