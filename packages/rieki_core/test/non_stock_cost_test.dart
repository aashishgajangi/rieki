import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('R11a: non-stock line costs its own cost × qty, or zero', () {
    expect(nonStockCost(di(3), d('12.5')), d('37.5'));
    expect(nonStockCost(di(3), null), zero);
    expect(nonStockCost(d('0.25'), d('400')), di(100));
  });
}
