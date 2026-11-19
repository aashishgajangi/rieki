import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  test('food maker starts with everything; a reseller without making', () {
    expect(defaultModules(foodPack), Module.values.toSet());
    expect(defaultModules(resellerPack).contains(Module.making), isFalse);
    expect(defaultModules(electronicsPack).contains(Module.labels), isFalse);
  });

  test('switching on brings what it needs', () {
    expect(switchOn({}, Module.making), {Module.making, Module.stock, Module.costing});
    expect(switchOn({}, Module.credit), {Module.credit, Module.billing});
    expect(switchOn({Module.stock}, Module.credit), {Module.credit, Module.stock});
  });

  test('switching off takes away what cannot work without it', () {
    final all = Module.values.toSet();
    expect(switchOff(all, Module.costing), all.difference({Module.costing, Module.making}));
    expect(alsoOff(all, Module.stock), {Module.making});
    expect(switchOff({Module.billing, Module.stock, Module.credit}, Module.billing), {Module.stock, Module.credit});
  });

  test('stored as text; unknown names ignored; null = not chosen', () {
    final s = {Module.billing, Module.stock, Module.labels};
    expect(modulesFromText(modulesToText(s)), s);
    expect(modulesToText(s), 'billing,stock,labels');
    expect(modulesFromText('billing, teleport'), {Module.billing});
    expect(modulesFromText(null), isNull);
  });

  test('onboarding answers → modules', () {
    expect(
      modulesFromAnswers(pack: resellerPack, makes: false, profit: false, labels: false, credit: false),
      {Module.billing, Module.stock},
    );
    // Only bills: a billing-only Rieki.
    expect(
      modulesFromAnswers(pack: resellerPack, makes: false, stock: false, profit: false, labels: false, credit: true),
      {Module.billing, Module.credit},
    );
    // Making needs stock, whatever was answered.
    expect(modulesFromAnswers(pack: foodPack, makes: true, stock: false, profit: true, labels: false, credit: false).contains(Module.stock), isTrue);
    // Making brings Costing even if the owner said no to profit.
    expect(
      modulesFromAnswers(pack: foodPack, makes: true, profit: false, labels: true, credit: true),
      Module.values.toSet(),
    );
    // Labels for any industry (basic label rules outside food).
    expect(
      modulesFromAnswers(pack: electronicsPack, makes: true, profit: true, labels: true, credit: false),
      {Module.billing, Module.stock, Module.making, Module.costing, Module.labels},
    );
  });
}
