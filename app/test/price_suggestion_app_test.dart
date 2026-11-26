import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/items/set_price_dialog.dart' show fullCostOf;
import 'package:rieki/features/purchase/price_check_dialog.dart';
import 'package:rieki_core/rieki_core.dart';

// docs R8a in the app: dearer maida raises the bread's cost through its
// recipe; after the purchase Rieki suggests a bread price that keeps its margin.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('maida costs more → bread price suggested, margin kept; applied on request', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await loadSampleBakery(db);
    await db.saveBusiness(
      BusinessesCompanion.insert(name: 'Nisargalahari Foods', type: BusinessType.manufacturer, gstScheme: GstScheme.regular, stateCode: '27', packId: 'food'),
    );
    final store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    final bread = store.items.firstWhere((i) => i.name == 'Bread loaf 400 g');
    final maida = store.items.firstWhere((i) => i.name == 'Maida');
    // Bread sells at ₹45 incl. 5%; maida in stock: 50 kg at the sample cost.
    await (db.update(db.items)..where((i) => i.id.equals(bread.id))).write(ItemsCompanion(salePrice: Value(priceBeforeGst(di(45), di(5)))));
    await store.stock.recordCount(maida.id, di(50));
    await settle();
    final breadCost0 = fullCostOf(store, store.item(bread.id)!)!;

    final before = costsOfPricedItems(store);
    expect(before.keys, contains(bread.id));
    // Nothing changed yet: nothing to suggest.
    expect(priceSuggestions(store, before), isEmpty);

    // A bill: 50 kg maida at four times its cost per kg.
    final pd = PurchaseDraft()
      ..billNo = 'M-77'
      ..date = DateTime.now();
    pd.lines.first
      ..itemId = maida.id
      ..qty = di(50)
      ..unit = 'kg'
      ..rate = store.purchasedUnitCost('${maida.id}')! * di(4)
      ..gstRate = zero;
    await store.stock.postPurchase(pd);
    for (var i = 0; i < 5; i++) {
      await settle();
    }
    final breadCost1 = fullCostOf(store, store.item(bread.id)!)!;
    expect(breadCost1 > breadCost0, isTrue);

    final list = priceSuggestions(store, before);
    final (item, s) = list.firstWhere((x) => x.$1.id == bread.id);
    expect(item.name, 'Bread loaf 400 g');
    expect(s.oldCost, breadCost0);
    expect(s.newCost, breadCost1);
    expect(s.shownNow, di(45));
    expect(s.shownSuggested > di(45), isTrue);
    expect(s.shownSuggested.isInteger, isTrue); // a round rupee, incl. GST
    expect(s.marginAfter >= s.marginBefore, isTrue);

    await applyPriceSuggestions(store, [(item, s)]);
    await settle();
    expect(priceWithGst(store.item(bread.id)!.salePrice!, di(5)), s.shownSuggested);
    expect(priceSuggestions(store, costsOfPricedItems(store)), isEmpty);

    store.dispose();
    await db.close();
  });
}
