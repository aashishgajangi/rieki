import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/data/sync_service.dart';
import 'package:rieki/export/accounts_export.dart';
import 'package:rieki/data/reports_service.dart' show Period;
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('no GST bill: no GST, no credit, the amount paid is the cost; GST bill: credit', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(name: 'N', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    final ghee = await db.saveItem(
      ItemsCompanion.insert(name: 'Ghee', kind: ItemKind.purchased, stockUnit: 'kg', tracking: Tracking.batch, gstRate: di(5)),
      const [],
    );
    final store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    PurchaseDraft bill({required bool gst}) {
      final d = PurchaseDraft()..date = DateTime.now();
      d.lines.first
        ..itemId = ghee
        ..qty = di(2)
        ..unit = 'kg'
        ..rate = di(500)
        ..gstRate = di(5);
      if (!gst) noGstBill(d);
      return d;
    }

    // Without a GST bill: ₹1,000 paid, ₹1,000 cost, no GST, no credit.
    final cash = bill(gst: false);
    expect(cash.lines.first.gstRate, zero);
    final id = await store.stock.postPurchase(cash);
    await settle();
    final b = store.purchaseBills.firstWhere((x) => x.id == id);
    expect(b.gstBill, isFalse);
    expect(b.gst, zero);
    expect(b.payable, di(1000));
    expect(store.inventory.onHandValue('$ghee'), di(1000));
    expect((await store.stock.draftFrom(id)).gstBill, isFalse); // stays when editing

    // With a GST bill: ₹1,050 paid, cost still ₹1,000, ₹50 comes back as credit.
    await store.stock.postPurchase(bill(gst: true));
    await settle();
    expect(store.inventory.onHandValue('$ghee'), di(2000));
    final month = Period.exportPresets(DateTime.now()).first;
    final x = AccountsExport(store, month);
    expect(x.inward.itc, di(50));
    expect(GstPosition(x.outward.tax, x.inward.itc).carryForward, di(50));

    // Sync carries the choice.
    expect(purchaseDraftFromJson(purchaseDraftToJson(cash)).gstBill, isFalse);
    store.dispose();
    await db.close();
  });
}
