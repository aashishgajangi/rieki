import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/pro/pro_service.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('Free: 10 bill reads a month; Play confirmation turns Pro on; clock-back guard', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    final pro = ProService(store);
    expect(store.pro.isPro, isFalse);
    expect(await pro.billReadsLeft(), 10);
    for (var i = 0; i < 10; i++) {
      await pro.countBillRead();
    }
    expect(await pro.billReadsLeft(), 0);

    await pro.confirmPlay();
    await settle();
    expect(store.pro.plan, ProPlan.pro);
    expect(store.pro.source, 'play');
    expect(store.pro.devices, 3);
    expect(await pro.billReadsLeft(), isNull); // unlimited
    final until = store.proRecord!.proUntil;
    expect(until.difference(DateTime.now()).inDays, inInclusiveRange(34, 35));

    // Rieki has seen a later date: setting the clock back can't help.
    await pro.touch(now: until.add(const Duration(days: 60)));
    await settle();
    expect(store.pro.plan, ProPlan.free);

    store.dispose();
    await db.close();
  });
}
