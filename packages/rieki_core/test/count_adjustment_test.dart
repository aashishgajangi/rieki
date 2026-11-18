import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  final t0 = DateTime(2026, 11, 18, 10);
  final count = t0.add(const Duration(minutes: 30));

  test('a sale after the count stays on top (book 100, count 90, then sold 5 → 85)', () {
    final adj = countAdjustment(counted: di(90), countedAt: count, movements: [
      (di(100), null), // old row, no posted time
      (di(-5), count.add(const Duration(minutes: 5))),
    ]);
    expect(adj, di(-10));
    expect(di(100) - di(5) + adj, di(85));
  });

  test('a sale before the count is already in what was counted (→ 90)', () {
    final adj = countAdjustment(counted: di(90), countedAt: count, movements: [
      (di(100), t0),
      (di(-5), t0.add(const Duration(minutes: 10))),
    ]);
    expect(adj, di(-5));
    expect(di(100) - di(5) + adj, di(90));
  });

  test('same instant counts as before; no movements → counted', () {
    expect(countAdjustment(counted: di(7), countedAt: count, movements: [(di(3), count)]), di(4));
    expect(countAdjustment(counted: d('2.5'), countedAt: count, movements: const []), d('2.5'));
  });
}
