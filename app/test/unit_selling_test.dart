import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

// Buying and selling in another unit than the stock unit (docs R1, R9):
// grams of a kg item, ml of an item kept in kg (1 l = 0.92 kg), dozens,
// boxes and bags. Amounts must be what the shelf price says, to the paisa.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late RiekiStore store;
  late int kaju, oil, pen, sugar;

  ItemsCompanion item(String name, String unit, {Rational? price, Rational? cost}) => ItemsCompanion.insert(
    name: name,
    kind: ItemKind.purchased,
    stockUnit: unit,
    tracking: Tracking.none,
    gstRate: di(5),
    salePrice: Value(price),
    standardCost: Value(cost),
  );

  ItemConversionsCompanion conv(String fromQty, String from, String toQty, String to) =>
      ItemConversionsCompanion.insert(itemId: 0, fromQty: d(fromQty), fromUnit: from, toQty: d(toQty), toUnit: to);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.saveBusiness(
      BusinessesCompanion.insert(name: 'Om Stores', type: BusinessType.reseller, gstScheme: GstScheme.regular, stateCode: '27', packId: 'retail'),
    );
    // ₹475 a kg including 5% GST, stored before GST at 6 decimals (R26a).
    kaju = await db.saveItem(item('Kaju', 'kg', price: roundTo(di(475) / d('1.05'), unitCostScale), cost: di(400)), const []);
    // Oil kept in kg, sold by volume: 1 l = 0.92 kg. ₹200 a kg before GST.
    oil = await db.saveItem(item('Groundnut oil', 'kg', price: di(200), cost: di(150)), [conv('1', 'l', '0.92', 'kg')]);
    // Pens by the piece, also as a box of 10 (typed "Box").
    pen = await db.saveItem(item('Pen', 'pcs', price: di(10), cost: di(6)), [conv('1', 'Box', '10', 'pcs')]);
    // Sugar kept in kg, bought in bags of 50 kg.
    sugar = await db.saveItem(item('Sugar', 'kg', price: di(48)), [conv('1', 'bag', '50', 'kg')]);
    store = RiekiStore(db);
    while (!store.ready) {
      await settle();
    }
    for (final (id, q) in [(kaju, di(10)), (oil, di(20)), (pen, di(100))]) {
      await store.stock.recordCount(id, q);
      await settle();
    }
  });

  tearDown(() async {
    store.dispose();
    await db.close();
  });

  SaleDraft bill(int itemId, Object qty, String unit, {bool inclusive = true}) {
    final i = store.item(itemId)!;
    return SaleDraft()
      ..pricesIncludeTax = inclusive
      ..date = DateTime(2026, 11, 26)
      ..lines.add(
        SaleLineDraft()
          ..itemId = itemId
          ..qty = qty is Rational ? qty : d(qty as String)
          ..unit = unit
          ..price = store.salesSvc.defaultPrice(i, unit, includeTax: inclusive)
          ..gstRate = di(5),
      );
  }

  test('₹475/kg: 250 g is ₹118.75, not ₹120 (per-gram price is not rounded to paise)', () async {
    final k = store.item(kaju)!;
    expect(store.salesSvc.defaultPrice(k, 'kg', includeTax: true), di(475));
    expect(store.salesSvc.defaultPrice(k, 'g', includeTax: true), d('0.475'));
    final p = store.salesSvc.preview(bill(kaju, '250', 'g'));
    expect(p.invoice.beforeRoundOff, d('118.75'));
    expect(p.stockQty.single, d('0.25')); // 250 g out of a kg stock, exactly
    // Cost of goods: a quarter of the ₹400/kg count.
    expect(p.lineCosts.single, di(100));
    // Same weight typed in kg gives the same money.
    expect(store.salesSvc.preview(bill(kaju, '0.25', 'kg')).invoice.beforeRoundOff, d('118.75'));
    // Many odd weights: grams and kg always agree to the paisa.
    for (final grams in [1, 7, 33, 125, 499, 750, 999, 1250, 2345]) {
      final inG = store.salesSvc.preview(bill(kaju, '$grams', 'g')).invoice.beforeRoundOff;
      final inKg = store.salesSvc.preview(bill(kaju, di(grams) / di(1000), 'kg')).invoice.beforeRoundOff;
      expect(inG, inKg, reason: '$grams g');
      expect(inG, roundMoney(di(475) * di(grams) / di(1000)), reason: '$grams g at ₹475/kg');
    }
  });

  test('prices typed before GST: per gram follows the kg price exactly', () async {
    final k = store.item(kaju)!;
    final perKg = store.salesSvc.defaultPrice(k, 'kg', includeTax: false)!;
    expect(perKg, d('452.38'));
    expect(store.salesSvc.defaultPrice(k, 'g', includeTax: false), d('0.45238'));
    final p = store.salesSvc.preview(bill(kaju, '500', 'g', inclusive: false));
    expect(p.invoice.taxable, d('226.19')); // 500 × 0.45238 = 226.19
  });

  test('oil kept in kg, sold by the litre and ml (1 l = 0.92 kg)', () async {
    final o = store.item(oil)!;
    // ₹200/kg before GST → ₹210/kg with GST → ₹193.20 a litre.
    expect(store.salesSvc.defaultPrice(o, 'l', includeTax: true), d('193.2'));
    expect(store.salesSvc.defaultPrice(o, 'ml', includeTax: true), d('0.1932'));
    final p = store.salesSvc.preview(bill(oil, '500', 'ml'));
    expect(p.stockQty.single, d('0.46')); // 500 ml = 0.46 kg
    expect(p.invoice.beforeRoundOff, d('96.6'));
    expect(store.salesSvc.preview(bill(oil, '0.5', 'l')).invoice.beforeRoundOff, d('96.6'));
  });

  test('dozen and a box of 10 ("Box" or "box"): exact pieces and money', () async {
    final p = store.item(pen)!;
    expect(store.salesSvc.defaultPrice(p, 'pcs', includeTax: true), d('10.5'));
    expect(store.salesSvc.defaultPrice(p, 'dozen', includeTax: true), di(126));
    expect(store.salesSvc.defaultPrice(p, 'Box', includeTax: true), di(105));
    expect(store.salesSvc.defaultPrice(p, 'box', includeTax: true), di(105)); // as a supplier bill writes it
    final two = store.salesSvc.preview(bill(pen, '2', 'dozen'));
    expect(two.stockQty.single, di(24));
    expect(two.invoice.beforeRoundOff, di(252));
    final box = store.salesSvc.preview(bill(pen, '3', 'box'));
    expect(box.stockQty.single, di(30));
    expect(box.lineCosts.single, di(180));
  });

  test('bought in bags of 50 kg: stock in kg, cost per kg from the bag rate', () async {
    final pd = PurchaseDraft()
      ..billNo = 'S-1'
      ..date = DateTime(2026, 11, 20); // paid in cash
    pd.lines.first
      ..itemId = sugar
      ..qty = di(2)
      ..unit = 'bag'
      ..rate = di(2250) // per bag, before GST
      ..gstRate = di(5);
    await store.stock.postPurchase(pd);
    await settle();
    expect(store.inventory.onHand('$sugar'), di(100));
    expect(store.inventory.onHandValue('$sugar'), di(4500)); // regular GST: claimed back, not cost
    expect(store.inventory.onHandValue('$sugar') / store.inventory.onHand('$sugar'), di(45));

    // Then sold by the kg and by the gram.
    final p = store.salesSvc.preview(bill(sugar, '1500', 'g'));
    expect(p.stockQty.single, d('1.5'));
    expect(p.lineCosts.single, d('67.5'));
    expect(p.invoice.beforeRoundOff, d('75.6')); // ₹48 + 5% = ₹50.40/kg × 1.5
  });

  test('R1b: a second selling unit with its own price — kaju by the kg and as a 250 g box at ₹130', () async {
    final k = store.item(kaju)!;
    await db.saveItem(
      ItemsCompanion(id: Value(kaju), name: Value(k.name)),
      [conv('1', 'box', '250', 'g')],
      prices: [ItemUnitPricesCompanion.insert(itemId: 0, unit: 'box', price: priceBeforeGst(di(130), di(5)))],
    );
    await settle();
    expect(store.unitPricesOf(kaju).keys, ['box']);
    expect(store.salesSvc.defaultPrice(store.item(kaju)!, 'box', includeTax: true), di(130)); // not ₹118.75
    expect(store.salesSvc.defaultPrice(store.item(kaju)!, 'kg', includeTax: true), di(475)); // kg unchanged
    final p = store.salesSvc.preview(bill(kaju, '2', 'box'));
    expect(p.invoice.beforeRoundOff, di(260));
    expect(p.stockQty.single, d('0.5')); // two boxes = 500 g out of the kg stock
    expect(p.lineCosts.single, di(200)); // at ₹400/kg

    // Saving the item again without prices keeps them; an empty list removes them.
    await db.saveItem(ItemsCompanion(id: Value(kaju), name: Value(k.name)), [conv('1', 'box', '250', 'g')]);
    await settle();
    expect(store.unitPricesOf(kaju).keys, ['box']);
    await db.saveItem(ItemsCompanion(id: Value(kaju), name: Value(k.name)), [conv('1', 'box', '250', 'g')], prices: const []);
    await settle();
    expect(store.unitPricesOf(kaju), isEmpty);
    expect(store.salesSvc.defaultPrice(store.item(kaju)!, 'box', includeTax: true), d('118.75'));
  });
}
