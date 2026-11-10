import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('credit from purchases reduces the GST to pay; extra carries forward', () {
    // Bulk order: ₹5,000 GST paid on raw material, ₹10,000 collected on the sale.
    final m = GstPosition(di(10000), di(5000));
    expect(m.payable, di(5000));
    expect(m.carryForward, zero);
    // Raw material bought this month, sale billed next month.
    final early = GstPosition(zero, di(5000));
    expect(early.payable, zero);
    expect(early.carryForward, di(5000));
  });
}
