import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:rieki_core/rieki_core.dart';

import '../data/business_kind.dart';
import '../data/db.dart';
import '../data/production_service.dart';
import '../data/sales_service.dart';
import '../data/stock_service.dart';
import '../data/store.dart';
import '../features/items/set_price_dialog.dart' show fullCostOf;

/// Guided example (owner 2026-11-22: "show how the whole software works,
/// with a demo"). Runs in a separate practice book: each step says what we
/// do and why, does it with example data, opens the screen where the
/// result shows, and explains what changed. The real book is never touched.
enum TourKind { maker, shop }

class TourStep {
  final String title;

  /// What this step is and why it matters, before doing it.
  final String intro;

  /// Button that does the step ('' = nothing to do, just look).
  final String action;

  /// Main section to show afterwards (menu label).
  final String section;
  final Future<void> Function(RiekiStore s) run;

  /// True once the store shows the step's result (DB watchers are async).
  final bool Function(RiekiStore s) ready;

  /// What changed, in the owner's words, read from the practice book.
  final String Function(RiekiStore s) result;

  /// Optional: open a form to see how it is filled.
  final String? peekLabel;
  final Widget Function(RiekiStore s)? peek;

  const TourStep({
    required this.title,
    required this.intro,
    required this.section,
    required this.run,
    required this.ready,
    required this.result,
    this.action = '',
    this.peekLabel,
    this.peek,
  });
}

Future<void> _none(RiekiStore s) async {}
bool _always(RiekiStore s) => true;

ItemRow? _item(RiekiStore s, String name) => s.activeItems.where((i) => i.name == name).firstOrNull;
Rational _onHand(RiekiStore s, String name) => s.inventory.onHand('${_item(s, name)?.id}');
String _q(Rational q, String unit) => '${qtyText(q)} $unit';

/// The example business for [kind], written into an empty practice book.
Future<void> seedBusiness(RiekiStore s, TourKind kind) => s.db.saveBusiness(
  kind == TourKind.maker
      ? BusinessesCompanion.insert(
          name: 'Laxmi Sweets (example)',
          type: BusinessType.manufacturer,
          gstScheme: GstScheme.regular,
          stateCode: '27',
          packId: 'food',
          diet: const Value(Diet.veg),
        )
      : BusinessesCompanion.insert(
          name: 'Gupta Stationers (example)',
          type: BusinessType.reseller,
          gstScheme: GstScheme.regular,
          stateCode: '27',
          packId: packAfterTypeChange(BusinessType.reseller, '').id,
          modules: Value(modulesToText(modulesFromAnswers(pack: shopPack, makes: false, profit: true, labels: false, credit: true))),
        ),
);

Future<int> _addItem(RiekiStore s, String name, ItemKind kind, String unit, String gst, {Rational? price, String category = ''}) =>
    s.db.saveItem(
      ItemsCompanion.insert(
        name: name,
        kind: kind,
        stockUnit: unit,
        tracking: Tracking.none,
        gstRate: d(gst),
        category: Value(category),
        // Typed including GST, kept before GST (docs R26a).
        salePrice: Value(price == null ? null : priceBeforeGst(price, d(gst))),
      ),
      const [],
    );

Future<void> _purchase(RiekiStore s, String supplier, List<(String, int, String, String)> lines, int freight) async {
  final sup = await s.db.saveSupplier(SuppliersCompanion.insert(name: supplier));
  final pd = PurchaseDraft()
    ..supplierId = sup
    ..billNo = 'B-101'
    ..date = DateTime.now();
  pd.lines.clear();
  for (final (name, qty, unit, rate) in lines) {
    final it = _item(s, name)!;
    pd.lines.add(
      PurchaseLineDraft()
        ..itemId = it.id
        ..qty = di(qty)
        ..unit = unit
        ..rate = d(rate)
        ..gstRate = it.gstRate,
    );
  }
  pd.charges.add(('Freight', di(freight)));
  await s.stock.postPurchase(pd);
}

/// A bill for [lines] (item, qty); [paidPart] null = paid in full by cash.
Future<void> _bill(RiekiStore s, List<(String, int)> lines, {int? customerId, Rational? paidPart}) async {
  final d0 = SaleDraft()
    ..customerId = customerId
    ..pricesIncludeTax = true;
  for (final (name, qty) in lines) {
    final it = _item(s, name)!;
    d0.lines.add(
      SaleLineDraft()
        ..itemId = it.id
        ..qty = di(qty)
        ..unit = it.stockUnit
        ..price = s.salesSvc.defaultPrice(it, it.stockUnit, includeTax: true)
        ..gstRate = it.gstRate,
    );
  }
  final total = s.salesSvc.preview(d0).total;
  d0.paid[PayMode.cash] = paidPart ?? total;
  await s.salesSvc.post(d0);
}

String _todayProfit(RiekiStore s) {
  final sales = s.sales.where((x) => !x.cancelled);
  final taxable = sumOf(sales.map((x) => x.taxable));
  final cost = sumOf(sales.map((x) => x.costOfGoods));
  return 'Sales today ${inr(sumOf(sales.map((x) => x.total)))} (${inr(taxable)} without GST). '
      'What those goods cost you: ${inr(cost)}. Profit: ${inr(taxable - cost)}. '
      'Reports and Home show this every day — from real bills, not guesses.';
}

List<TourStep> tourSteps(TourKind kind) => kind == TourKind.maker ? _maker : _shop;

const _ladoo = 'Besan Ladoo';

final _maker = <TourStep>[
  TourStep(
    title: 'Welcome to Laxmi Sweets',
    intro:
        'An example sweet shop that makes Besan Ladoo. We will follow one day: buy raw material → make ladoos → '
        'sell → see the profit. This is a practice book: nothing touches your real data.',
    section: 'Home',
    run: _none,
    ready: _always,
    result: (s) => 'This is Home. The menu below has every part of Rieki. Tap Next to add raw materials.',
  ),
  TourStep(
    title: '1. Raw materials',
    intro:
        'Everything you buy is an item: name, unit (kg, litre, pieces) and GST. You do not type a cost here — '
        'the purchase bill brings the real cost.',
    action: 'Add besan, sugar and ghee',
    section: 'Items',
    run: (s) async {
      await _addItem(s, 'Besan', ItemKind.purchased, 'kg', '5', category: 'Raw material');
      await _addItem(s, 'Sugar', ItemKind.purchased, 'kg', '5', category: 'Raw material');
      await _addItem(s, 'Ghee', ItemKind.purchased, 'kg', '5', category: 'Raw material');
    },
    ready: (s) => _item(s, 'Ghee') != null,
    result: (s) => '3 raw materials are in Items, each in kg with 5% GST. Open one to see the form you fill.',
    peekLabel: 'See the Besan form',
  ),
  TourStep(
    title: '2. Purchase bill',
    intro:
        'Enter the supplier\'s bill as it is: quantity and rate per line, plus freight. Rieki adds the stock and '
        'spreads the freight into each item\'s cost, so your cost is the real one. (You can also read a bill from '
        'a photo or PDF.)',
    action: 'Enter a bill from Shree Traders',
    section: 'Purchase',
    run: (s) => _purchase(s, 'Shree Traders', [
      ('Besan', 25, 'kg', '90'),
      ('Sugar', 20, 'kg', '42'),
      ('Ghee', 10, 'kg', '600'),
    ], 250),
    ready: (s) => s.purchaseBills.isNotEmpty && _onHand(s, 'Ghee') > zero,
    result: (s) {
      final besan = _item(s, 'Besan')!;
      final cost = s.purchasedUnitCost('${besan.id}');
      return 'Bill saved: 25 kg besan, 20 kg sugar, 10 kg ghee + ₹250 freight. '
          'Besan now costs ${cost == null ? '?' : inr(cost)}/kg — the bill said ₹90, the rest is its share of freight.';
    },
  ),
  TourStep(
    title: '3. Stock',
    intro: 'Stock is never typed by hand: purchases add, production uses, bills take out. Here is what you have now.',
    action: 'Show my stock',
    section: 'Stock',
    run: _none,
    ready: _always,
    result: (s) {
      final value = sumOf(s.activeItems.map((i) => s.inventory.onHandValue('${i.id}')));
      return 'Besan ${_q(_onHand(s, 'Besan'), 'kg')}, sugar ${_q(_onHand(s, 'Sugar'), 'kg')}, '
          'ghee ${_q(_onHand(s, 'Ghee'), 'kg')} — worth ${inr(value)} at cost. Tap an item to see every entry.';
    },
  ),
  TourStep(
    title: '4. Recipe',
    intro:
        'A recipe says what one batch uses and how much it makes. Rieki works out the real cost per piece from '
        'your purchase costs — change a quantity and the cost updates.',
    action: 'Create the Besan Ladoo recipe',
    section: 'Recipes',
    run: (s) async {
      final ladoo = await _addItem(s, _ladoo, ItemKind.manufactured, 'pcs', '5', category: 'Finished goods');
      final f = await s.db.createFormula(ladoo, di(45), 'pcs');
      await s.db.updateFormula(f, const FormulasCompanion(outputMode: Value(OutputMode.counted)));
      await s.db.addFormulaLine(f, _item(s, 'Besan')!.id, one, 'kg');
      await s.db.addFormulaLine(f, _item(s, 'Sugar')!.id, di(750), 'g');
      await s.db.addFormulaLine(f, _item(s, 'Ghee')!.id, di(600), 'g');
      await s.db.addDirectCost(f, 'Gas & labour', di(60), false);
    },
    ready: (s) {
      final it = _item(s, _ladoo);
      final f = it == null ? null : s.formulaForItem(it.id);
      return f != null && s.linesOf(f.id).length >= 3;
    },
    result: (s) {
      final cost = fullCostOf(s, _item(s, _ladoo)!);
      return '1 batch = 1 kg besan + 750 g sugar + 600 g ghee + ₹60 gas & labour → 45 ladoos. '
          'Cost per ladoo: ${cost == null ? '?' : inr(cost)}.';
    },
  ),
  TourStep(
    title: '5. Selling price',
    intro:
        'Pick the margin you want; Rieki suggests the price from the real cost. Prices you type include GST '
        '(Settings → GST), so the customer pays exactly that.',
    action: 'Price it at 40% margin',
    section: 'Items',
    run: (s) async {
      final it = _item(s, _ladoo)!;
      final cost = fullCostOf(s, it)!;
      final incl = ceilToStep(priceWithGst(priceForMargin(cost, di(40)), it.gstRate), one);
      await (s.db.update(s.db.items)..where((i) => i.id.equals(it.id))).write(
        ItemsCompanion(salePrice: Value(priceBeforeGst(incl, it.gstRate))),
      );
    },
    ready: (s) => _item(s, _ladoo)?.salePrice != null,
    result: (s) {
      final it = _item(s, _ladoo)!;
      final cost = fullCostOf(s, it)!;
      return 'Besan Ladoo: ${inr(priceWithGst(it.salePrice!, it.gstRate))} each incl. 5% GST '
          '(${inr(roundMoney(it.salePrice!))} without GST). Profit per ladoo: ${inr(roundMoney(it.salePrice! - cost))}.';
    },
  ),
  TourStep(
    title: '6. Production',
    intro:
        'When you make a batch, record it: the raw material leaves stock and the ladoos come in, at today\'s real '
        'cost. If a batch used more ghee than the recipe, you would enter what was really used.',
    action: 'Make 2 batches',
    section: 'Production',
    run: (s) async {
      final f = s.formulaForItem(_item(s, _ladoo)!.id)!;
      await s.production.post(RunDraft(f.id)..batches = di(2));
    },
    ready: (s) => s.runs.isNotEmpty && _onHand(s, _ladoo) > zero,
    result: (s) =>
        '2 batches made ${_q(_onHand(s, _ladoo), 'ladoos')}. Besan went from 25 to ${_q(_onHand(s, 'Besan'), 'kg')}, '
        'ghee from 10 to ${_q(_onHand(s, 'Ghee'), 'kg')} — by themselves.',
  ),
  TourStep(
    title: '7. A bill',
    intro:
        'Billing: tap products, Rieki fills the price and GST, and you share the bill on WhatsApp or print it. '
        'Stock goes down and the profit of the bill is known at once.',
    action: 'Sell 12 ladoos',
    section: 'Billing',
    run: (s) => _bill(s, [(_ladoo, 12)]),
    ready: (s) => s.sales.isNotEmpty,
    result: (s) {
      final b = s.sales.last;
      return 'Bill ${b.invoiceNo} saved: ${inr(b.total)} paid in cash. Ladoos left: ${qtyText(_onHand(s, _ladoo))}. '
          'Old bills are under "Bills" on this screen.';
    },
  ),
  TourStep(
    title: '8. Your profit',
    intro: 'Every bill knows what its goods really cost, so profit is exact — per bill, per day and per month.',
    action: 'Show today\'s profit',
    section: 'Reports',
    run: _none,
    ready: _always,
    result: _todayProfit,
  ),
  TourStep(
    title: 'That is the whole flow',
    intro:
        'Buy → Make → Sell → Profit. Your real day works the same way. When you start your real business, the '
        'practice book is deleted. You can take this tour again from Settings → Learn Rieki.',
    section: 'Home',
    run: _none,
    ready: _always,
    result: (s) => '',
  ),
];

final _shop = <TourStep>[
  TourStep(
    title: 'Welcome to Gupta Stationers',
    intro:
        'An example shop that buys and sells: no recipes, no production. We will follow one day: add items → buy '
        '→ sell → udhaar → profit. This is a practice book: nothing touches your real data.',
    section: 'Home',
    run: _none,
    ready: _always,
    result: (s) => 'This is Home. The menu below has every part of Rieki. Tap Next to add items.',
  ),
  TourStep(
    title: '1. Items with prices',
    intro:
        'Each thing you sell is an item: name, unit and GST, and the selling price the customer pays (GST '
        'included). The cost comes from your purchase bills.',
    action: 'Add pen, notebook, geometry box',
    section: 'Items',
    run: (s) async {
      await _addItem(s, 'Ball pen', ItemKind.purchased, 'pcs', '18', price: di(10));
      await _addItem(s, 'Notebook', ItemKind.purchased, 'pcs', '18', price: di(50));
      await _addItem(s, 'Geometry box', ItemKind.purchased, 'pcs', '18', price: di(120));
    },
    ready: (s) => _item(s, 'Geometry box') != null,
    result: (s) => '3 items in Items with prices ₹10, ₹50 and ₹120 (18% GST inside). Open one to see the form.',
    peekLabel: 'See the Ball pen form',
  ),
  TourStep(
    title: '2. Purchase bill',
    intro:
        'Enter the supplier\'s bill: quantity and rate per line, plus freight. Stock goes up and each item\'s real '
        'cost is known, freight included. (You can also read a bill from a photo or PDF.)',
    action: 'Enter a bill from Om Distributors',
    section: 'Purchase',
    run: (s) => _purchase(s, 'Om Distributors', [
      ('Ball pen', 100, 'pcs', '6'),
      ('Notebook', 50, 'pcs', '32'),
      ('Geometry box', 20, 'pcs', '80'),
    ], 100),
    ready: (s) => s.purchaseBills.isNotEmpty && _onHand(s, 'Geometry box') > zero,
    result: (s) {
      final pen = _item(s, 'Ball pen')!;
      final cost = s.purchasedUnitCost('${pen.id}');
      return 'Bill saved: 100 pens, 50 notebooks, 20 geometry boxes + ₹100 freight. '
          'A pen now costs ${cost == null ? '?' : inr(cost)} — ₹6 on the bill plus its share of freight.';
    },
  ),
  TourStep(
    title: '3. Stock',
    intro: 'Stock is never typed by hand: purchases add, bills take out. Here is what is on your shelf.',
    action: 'Show my stock',
    section: 'Stock',
    run: _none,
    ready: _always,
    result: (s) {
      final value = sumOf(s.activeItems.map((i) => s.inventory.onHandValue('${i.id}')));
      return '${qtyText(_onHand(s, 'Ball pen'))} pens, ${qtyText(_onHand(s, 'Notebook'))} notebooks, '
          '${qtyText(_onHand(s, 'Geometry box'))} geometry boxes — worth ${inr(value)} at cost.';
    },
  ),
  TourStep(
    title: '4. A bill',
    intro: 'Billing: tap products, Rieki fills price and GST. Share the bill on WhatsApp or print it. Stock goes down.',
    action: 'Sell 5 pens, 2 notebooks, 1 box',
    section: 'Billing',
    run: (s) => _bill(s, [('Ball pen', 5), ('Notebook', 2), ('Geometry box', 1)]),
    ready: (s) => s.sales.isNotEmpty,
    result: (s) {
      final b = s.sales.last;
      return 'Bill ${b.invoiceNo} saved: ${inr(b.total)} in cash. Pens left: ${qtyText(_onHand(s, 'Ball pen'))}. '
          'Old bills are under "Bills" on this screen.';
    },
  ),
  TourStep(
    title: '5. Udhaar (credit)',
    intro:
        'A regular customer takes goods now and pays later. Choose the customer on the bill and leave part '
        'unpaid — Rieki keeps their running balance.',
    action: 'Bill Sharma School, ₹200 paid now',
    section: 'Customers',
    run: (s) async {
      final c = await s.db.into(s.db.customers).insert(CustomersCompanion.insert(name: 'Sharma School', type: CustomerType.business));
      await _bill(s, [('Notebook', 10)], customerId: c, paidPart: di(200));
    },
    ready: (s) => s.sales.length >= 2,
    result: (s) {
      final b = s.sales.last;
      return 'Sharma School: bill ${inr(b.total)}, paid ₹200 — they owe ${inr(b.total - di(200))}. '
          'When they pay, open the customer and tap Receive payment.';
    },
  ),
  TourStep(
    title: '6. Your profit',
    intro: 'Every bill knows what its goods really cost, so the margin is exact — per bill, per day and per month.',
    action: 'Show today\'s profit',
    section: 'Reports',
    run: _none,
    ready: _always,
    result: _todayProfit,
  ),
  TourStep(
    title: 'That is the whole flow',
    intro:
        'Items → Buy → Sell → Profit. Your real day works the same way. When you start your real business, the '
        'practice book is deleted. You can take this tour again from Settings → Learn Rieki.',
    section: 'Home',
    run: _none,
    ready: _always,
    result: (s) => '',
  ),
];

/// Where the tour is. Lives above the app so it survives the book swap.
class TourController extends ChangeNotifier {
  TourKind? kind;
  int index = 0;

  /// The current step was done (its result is showing).
  bool shown = false;
  bool busy = false;
  String? error;

  bool get active => kind != null;
  List<TourStep> get steps => kind == null ? const [] : tourSteps(kind!);
  TourStep get step => steps[index];
  bool get last => index == steps.length - 1;

  void begin(TourKind k) {
    kind = k;
    index = 0;
    shown = false;
    error = null;
    notifyListeners();
  }

  void end() {
    kind = null;
    notifyListeners();
  }

  /// Does the current step on [s]; waits until the store shows the result.
  Future<void> doStep(RiekiStore s) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await step.run(s);
      for (var i = 0; i < 100 && !step.ready(s); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
      shown = true;
    } catch (e) {
      error = '$e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void next() {
    if (last) return;
    index++;
    shown = false;
    error = null;
    notifyListeners();
  }
}

class TourScope extends InheritedNotifier<TourController> {
  const TourScope({super.key, required TourController tour, required super.child}) : super(notifier: tour);
  static TourController? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TourScope>()?.notifier;
}
