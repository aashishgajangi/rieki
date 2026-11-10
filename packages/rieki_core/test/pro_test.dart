import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  final until = DateTime(2027, 11, 9);
  final rec = ProRecord('licence', until, 3);

  test('free without a record', () {
    final s = proStatus(now: DateTime(2026, 11, 10));
    expect(s.plan, ProPlan.free);
    expect(s.devices, 1);
    expect(billReadsLeft(s, 4), 6);
    expect(billReadsLeft(s, 25), 0);
  });

  test('pro until the end date, then 15 days of grace, then free', () {
    expect(proStatus(now: DateTime(2027, 6, 1), record: rec).plan, ProPlan.pro);
    expect(proStatus(now: until, record: rec).plan, ProPlan.pro);
    final g = proStatus(now: DateTime(2027, 11, 20), record: rec);
    expect(g.plan, ProPlan.grace);
    expect(g.until, DateTime(2027, 11, 24));
    expect(g.isPro, isTrue);
    expect(proStatus(now: DateTime(2027, 11, 25), record: rec).plan, ProPlan.free);
    expect(billReadsLeft(proStatus(now: DateTime(2027, 6, 1), record: rec), 500), isNull);
  });

  test('reminder in the last 30 days and during grace', () {
    expect(proStatus(now: DateTime(2027, 9, 1), record: rec).remind(DateTime(2027, 9, 1)), isFalse);
    final s = proStatus(now: DateTime(2027, 10, 20), record: rec);
    expect(s.remind(DateTime(2027, 10, 20)), isTrue);
  });

  test('setting the clock back does not bring Pro back', () {
    final s = proStatus(now: DateTime(2027, 6, 1), record: rec, lastSeen: DateTime(2028, 1, 1));
    expect(s.plan, ProPlan.free);
  });

  test('device count comes from the record, at least one', () {
    expect(proStatus(now: DateTime(2027, 1, 1), record: ProRecord('play', until, 0)).devices, 1);
    expect(proStatus(now: DateTime(2027, 1, 1), record: rec).devices, 3);
  });

  test('month key', () => expect(monthKey(DateTime(2026, 3, 31)), '2026-03'));
}
