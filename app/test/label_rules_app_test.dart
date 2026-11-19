import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/label_service.dart';
import 'package:rieki_core/rieki_core.dart';

// Phase 1 step 1: what a label must carry comes from the pack's LabelRules.
void main() {
  LabelData label(LabelRules rules) => LabelData(
    name: 'LED bulb 9W',
    mark: null,
    ingredients: '',
    allergens: const [],
    netQty: '1 pcs',
    mrp: di(120),
    unitPrice: '',
    batchNo: 'B1',
    madeOn: DateTime(2026, 11, 18),
    useBy: null,
    maker: 'N',
    address: 'Pune',
    licenceNo: '',
    care: '',
    storage: '',
    gtin: '',
    rules: rules,
  );

  test('a non-food label asks only for the basics', () {
    expect(label(basicLabelRules).missing, isEmpty);
  });

  test('a food label asks for FSSAI number, ingredients, use-by and the veg mark', () {
    expect(label(foodLabelRules).missing, [
      'ingredients (add a recipe, or type them in the product)',
      'use-by date (set shelf life days)',
      'FSSAI licence number (Settings)',
      'veg / non-veg mark',
    ]);
  });
}
