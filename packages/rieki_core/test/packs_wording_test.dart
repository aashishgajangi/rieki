import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('every pack has its own words and examples for the screens', () {
    for (final p in industryPacks) {
      expect(p.inputTerm, isNotEmpty, reason: p.id);
      expect(p.productExamples, isNotEmpty, reason: p.id);
      expect(p.runExample, contains('→'), reason: p.id);
    }
    expect(foodPack.inputTerm, 'ingredients');
    expect(electronicsPack.inputTerm, 'components');
  });
}
