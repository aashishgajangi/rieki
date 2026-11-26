import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  group('old books: industry pack → switches, nothing changes (docs/04 §7)', () {
    // Every pack with the business types it was offered for.
    final cases = {
      foodPack: [BusinessType.manufacturer, BusinessType.hybrid],
      resellerPack: [BusinessType.reseller],
      shopPack: [BusinessType.reseller],
      electronicsPack: [BusinessType.manufacturer, BusinessType.hybrid],
    };
    for (final MapEntry(key: old, value: types) in cases.entries) {
      for (final t in types) {
        test('${old.id} as ${t.name}', () {
          final p = businessProfile(t, switchesFromPack(old.id));
          expect(p.expiry, old.expiry);
          expect(p.warranty, old.warranty);
          expect(p.serials, old.serials);
          expect(p.foodLabels, old.foodLabels);
          expect(p.labelRules.licence, old.labelRules.licence);
          expect(p.labelRules.allergens, old.labelRules.allergens);
          expect(p.nameSynonyms, old.nameSynonyms);
          expect(p.allergenHints, old.allergenHints);
          expect(p.defaultTracking, old.defaultTracking);
          expect(p.preferredUnits.first, old.preferredUnits.first);
          expect(defaultModules(p), defaultModules(old));
          if (old.production) {
            expect(p.formulaTerm, old.formulaTerm);
            expect(p.runTerm, old.runTerm);
            expect(p.inputTerm, old.inputTerm);
          }
          // Category suggestions are general now (free text; old items keep
          // theirs). Electronics' "Components" is the only one not kept.
          for (final c in old.categories.where((c) => !const {'Components', 'Sub-assembly'}.contains(c))) {
            expect(p.categories, contains(c));
          }
        });
      }
    }

    test('unknown or missing pack id → food, as packById always did', () {
      expect(switchesFromPack('???'), switchesFromPack('food'));
    });
  });

  test('switches are stored as text; null = never saved; unknown parts ignored', () {
    const s = BusinessSwitches(sellsFood: true, serials: true, words: Words.design);
    expect(s.toText(), 'food,serials,words=design');
    expect(BusinessSwitches.fromText(s.toText()), s);
    expect(BusinessSwitches.fromText(null), isNull);
    expect(BusinessSwitches.fromText('warranty, teleport, words=spell'), const BusinessSwitches(warranty: true));
    expect(BusinessSwitches.fromText(''), const BusinessSwitches());
  });

  test('words follow the choice; food recipes say ingredients', () {
    BusinessSwitches w(Words x, {bool food = false}) => BusinessSwitches(words: x, sellsFood: food);
    IndustryPack p(BusinessSwitches s) => businessProfile(BusinessType.manufacturer, s);
    expect([p(w(Words.recipe)).formulaTerm, p(w(Words.recipe)).runTerm], ['Recipe', 'Batch']);
    expect(p(w(Words.recipe)).inputTerm, 'materials');
    expect(p(w(Words.recipe, food: true)).inputTerm, 'ingredients');
    expect([p(w(Words.formula)).formulaTerm, p(w(Words.formula)).runTerm], ['Formula', 'Batch']);
    expect(
      [p(w(Words.bom)).formulaTerm, p(w(Words.bom)).runTerm, p(w(Words.bom)).inputTerm],
      ['BOM', 'Work order', 'components'],
    );
    expect([p(w(Words.design)).formulaTerm, p(w(Words.design)).runTerm], ['Design', 'Production run']);
    for (final x in Words.values) {
      for (final food in [false, true]) {
        final pr = p(w(x, food: food));
        expect(pr.productExamples, isNotEmpty);
        expect(pr.runExample, contains('→'));
      }
    }
  });

  test('how you work decides production and the first unit', () {
    const s = BusinessSwitches();
    expect(businessProfile(BusinessType.reseller, s).production, isFalse);
    expect(businessProfile(BusinessType.reseller, s).preferredUnits.first, 'pcs');
    expect(businessProfile(BusinessType.reseller, s).defaultTracking, Tracking.none);
    expect(businessProfile(BusinessType.reseller, const BusinessSwitches(expiry: true)).defaultTracking, Tracking.none);
    expect(businessProfile(BusinessType.manufacturer, s).production, isTrue);
    expect(businessProfile(BusinessType.manufacturer, s).preferredUnits.first, 'pcs');
    expect(
      businessProfile(BusinessType.manufacturer, const BusinessSwitches(sellsFood: true)).preferredUnits.first,
      'kg',
    );
    expect(businessProfile(BusinessType.hybrid, s).categories, contains('Goods for resale'));
    expect(businessProfile(BusinessType.hybrid, s).categories, contains('Raw material'));
    expect(businessProfile(BusinessType.reseller, s).categories, isNot(contains('Raw material')));
  });

  group('item types (docs/04 §4)', () {
    test('types offered follow Making and Stock', () {
      expect(itemTypesFor(making: true, stock: true), ItemType.values);
      expect(itemTypesFor(making: false, stock: true), [ItemType.resale, ItemType.packing, ItemType.service]);
      expect(itemTypesFor(making: false, stock: false), [ItemType.resale, ItemType.service]);
    });

    test('each type, saved and read back, is the same type', () {
      for (final t in ItemType.values) {
        final i = itemTypeInfo[t]!;
        for (final used in [false, true]) {
          for (final sold in [false, true]) {
            expect(
              itemTypeOf(
                kind: i.kind,
                trackStock: i.trackStock,
                usedInRecipe: used,
                sold: sold,
                override: i.stockClass,
              ),
              t,
              reason: '$t used=$used sold=$sold',
            );
          }
        }
      }
    });

    test('items saved before types: the automatic stock class decides', () {
      ItemType of(ItemKind k, {bool used = false, bool sold = false, String cat = '', bool stock = true}) =>
          itemTypeOf(kind: k, trackStock: stock, usedInRecipe: used, sold: sold, category: cat);
      expect(of(ItemKind.purchased, used: true), ItemType.rawMaterial); // maida
      expect(of(ItemKind.purchased, sold: true), ItemType.resale); // cold drink
      expect(of(ItemKind.purchased, cat: 'Packing material'), ItemType.packing);
      expect(of(ItemKind.manufactured), ItemType.made);
      expect(of(ItemKind.manufactured, used: true), ItemType.semiFinished); // sugar syrup
      expect(of(ItemKind.both, sold: true), ItemType.made);
      expect(of(ItemKind.purchased, stock: false), ItemType.service);
    });
  });

  test('closest old industry for devices on an older Rieki', () {
    const food = BusinessSwitches(sellsFood: true);
    expect(legacyPackId(BusinessType.manufacturer, food), 'food');
    expect(legacyPackId(BusinessType.hybrid, food), 'food');
    expect(legacyPackId(BusinessType.reseller, food), 'retail');
    expect(legacyPackId(BusinessType.reseller, const BusinessSwitches()), 'shop');
    expect(legacyPackId(BusinessType.manufacturer, const BusinessSwitches(serials: true)), 'electronics');
    expect(legacyPackId(BusinessType.manufacturer, const BusinessSwitches(words: Words.bom)), 'electronics');
    // Every old industry round-trips.
    for (final (id, t) in [
      ('food', BusinessType.manufacturer),
      ('retail', BusinessType.reseller),
      ('shop', BusinessType.reseller),
      ('electronics', BusinessType.manufacturer),
    ]) {
      expect(legacyPackId(t, switchesFromPack(id)), id);
    }
  });
}
