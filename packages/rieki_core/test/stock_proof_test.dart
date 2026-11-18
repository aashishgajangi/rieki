import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('in − out = closing, with the balance after each movement', () {
    final p = stockProof([di(100), di(-7), di(-3), di(5), d('-0.5')]);
    expect(p.inQty, di(105));
    expect(p.outQty, d('10.5'));
    expect(p.closing, d('94.5'));
    expect(p.after, [di(100), di(93), di(90), di(95), d('94.5')]);
  });

  test('no movements → zero', () {
    final p = stockProof(const []);
    expect(p.closing, zero);
    expect(p.after, isEmpty);
  });
}
