import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('inrCost: paise from ₹1 up, more decimals only below ₹1', () {
    expect(inrCost(di(90)), '₹90.00');
    expect(inrCost(d('541.5') / di(45)), '₹12.03');
    expect(inrCost(di(1234567)), '₹12,34,567.00');
    expect(inrCost(d('0.042')), '₹0.042');
    expect(inrCost(d('0.5')), '₹0.50');
    expect(inrCost(d('0.00045')), '₹0.0005');
  });

  test('qtyInUnit: big gram and ml stock reads in kg and litres', () {
    expect(qtyInUnit(di(20000), 'g'), '20 kg');
    expect(qtyInUnit(di(750), 'g'), '750 g');
    expect(qtyInUnit(di(1500), 'ml'), '1.5 l');
    expect(qtyInUnit(di(25), 'kg'), '25 kg');
    expect(qtyInUnit(di(90), 'pcs'), '90 pcs');
  });

  test('unitWord: pieces read as words', () {
    expect(unitWord('pcs'), 'piece');
    expect(unitWord('kg'), 'kg');
  });
}
