import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki_core/rieki_core.dart';

// docs/04: saved switches win; without them the old industry decides.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<BusinessRow> book({required String pack, required BusinessType type, String? switches}) async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.into(db.businesses).insert(
          BusinessesCompanion.insert(
            id: const Value(1),
            name: 'Test',
            type: type,
            gstScheme: GstScheme.regular,
            stateCode: '27',
            packId: pack,
            switches: Value(switches),
          ),
        );
    final b = await db.select(db.businesses).getSingle();
    await db.close();
    return b;
  }

  test('old books: the industry decides', () async {
    final shop = await book(pack: 'shop', type: BusinessType.reseller);
    expect(switchesOf(shop), const BusinessSwitches(warranty: true));
    expect(profileOf(shop).foodLabels, isFalse);
    expect(profileOf(shop).labelRules.licence, '');

    final elec = await book(pack: 'electronics', type: BusinessType.manufacturer);
    expect(profileOf(elec).formulaTerm, 'BOM');
    expect(profileOf(elec).serials, isTrue);
  });

  test('saved switches win over the old industry', () async {
    // A food book that switched food rules off and calls recipes formulas.
    final b = await book(pack: 'food', type: BusinessType.manufacturer, switches: 'expiry,words=formula');
    expect(switchesOf(b), const BusinessSwitches(expiry: true, words: Words.formula));
    final p = profileOf(b);
    expect(p.foodLabels, isFalse);
    expect(p.labelRules.licence, '');
    expect(p.formulaTerm, 'Formula');
    expect(p.inputTerm, 'materials');
    expect(p.expiry, isTrue);

    // A shop that sells food: FSSAI on bills.
    final g = await book(pack: 'shop', type: BusinessType.reseller, switches: 'food');
    expect(profileOf(g).labelRules.licence, 'FSSAI');
    expect(profileOf(g).production, isFalse);
  });
}
