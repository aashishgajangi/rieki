import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:rieki/data/db.dart';
import 'package:rieki/data/purchase_returns_service.dart';
import 'package:rieki/data/reports_service.dart';
import 'package:rieki/data/returns_service.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/export/accounts_export.dart';
import 'package:rieki/export/xlsx.dart';
import 'package:rieki/features/reports/export_screen.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

Rational v(Cell c) => c.value as Rational;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('export periods', () {
    test('months, GST quarters (Apr–Jun…) and financial years', () {
      final p = Period.exportPresets(DateTime(2026, 11, 7));
      expect(
        [for (final x in p) x.label],
        ['Nov 2026', 'Oct 2026', 'Oct–Dec 2026', 'Jul–Sep 2026', 'FY 26-27', 'FY 25-26'],
      );
      expect(p[2].start, DateTime(2026, 10));
      expect(p[2].end, DateTime(2027, 1));
      expect(p[4].start, DateTime(2026, 4));
      expect(p[4].end, DateTime(2027, 4));
      final q = Period.exportPresets(DateTime(2027, 2, 10));
      expect(q[1].label, 'Jan 2027');
      expect(q[2].label, 'Jan–Mar 2027');
      expect(q[2].start, DateTime(2027, 1));
      expect(q[2].end, DateTime(2027, 4));
      expect(q[3].label, 'Oct–Dec 2026');
      expect(q[4].label, 'FY 26-27');
      final jan = Period.exportPresets(DateTime(2027, 1, 3));
      expect(jan[1].label, 'Dec 2026');
      final apr = Period.exportPresets(DateTime(2026, 4, 1));
      expect(apr[2].label, 'Apr–Jun 2026');
      expect(apr[3].label, 'Jan–Mar 2026');
      expect(apr[5].label, 'FY 25-26');
    });

    test('file name is safe for any business name', () {
      final p = Period('x', DateTime(2026, 10), DateTime(2026, 11));
      expect(
        exportFileName('Nisarga Lahari / Foods!', p, 'xlsx'),
        'Nisarga-Lahari-Foods_accounts_2026-10-01_to_2026-10-31.xlsx',
      );
      expect(exportFileName('利益', p, 'pdf'), 'Rieki_accounts_2026-10-01_to_2026-10-31.pdf');
    });

    test('sheet names follow Excel limits', () {
      expect(safeSheetNames(['A/B', 'a/b', 'x' * 40]), ['A B', 'a b (2)', 'x' * 31]);
    });

    test('Excel dates', () {
      expect(excelSerial(DateTime(1900, 3, 1)), 61);
      expect(excelSerial(DateTime(2026, 11, 7)), 46333);
    });
  });

  group('R17 accountant export', () {
    late AppDatabase db;
    late RiekiStore store;
    late int ladoo, chakli, maida, oil, dealer, delhi, mill, surat;
    final today = DateTime.now();
    final day0 = DateTime(today.year, today.month, today.day);
    final period = Period('test', day0.subtract(const Duration(days: 30)), day0.add(const Duration(days: 1)));

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.saveBusiness(
        BusinessesCompanion.insert(
          name: 'Nisarga Foods',
          type: BusinessType.manufacturer,
          gstScheme: GstScheme.regular,
          stateCode: '27',
          gstin: Value('27ABCDE1234F1Z${gstinCheckChar('27ABCDE1234F1Z')}'),
          packId: 'food',
        ),
      );
      Future<int> item(String n, String unit, int gst, {String hsn = '', ItemKind kind = ItemKind.manufactured}) =>
          db.saveItem(
            ItemsCompanion.insert(
              name: n,
              kind: kind,
              stockUnit: unit,
              tracking: Tracking.none,
              gstRate: di(gst),
              hsn: Value(hsn),
              standardCost: Value(di(5)),
            ),
            const [],
          );
      ladoo = await item('Besan Ladoo', 'pcs', 5, hsn: '2106');
      chakli = await item('Chakli', 'pcs', 12);
      maida = await item('Maida', 'kg', 5, hsn: '1101', kind: ItemKind.purchased);
      oil = await item('Oil', 'kg', 5, hsn: '1508', kind: ItemKind.purchased);
      final gstin = '27AAAAA0000A1Z${gstinCheckChar('27AAAAA0000A1Z')}';
      dealer = await db
          .into(db.customers)
          .insert(
            CustomersCompanion.insert(
              name: 'Shree Sweets',
              type: CustomerType.business,
              stateCode: const Value('27'),
              gstin: Value(gstin),
            ),
          );
      delhi = await db
          .into(db.customers)
          .insert(
            CustomersCompanion.insert(name: 'Delhi Caterer', type: CustomerType.retail, stateCode: const Value('07')),
          );
      mill = await db.saveSupplier(
        SuppliersCompanion.insert(name: 'Mill', stateCode: const Value('27'), gstin: Value(gstin)),
      );
      surat = await db.saveSupplier(SuppliersCompanion.insert(name: 'Surat Oils', stateCode: const Value('24')));
      store = RiekiStore(db);
      while (!store.ready) {
        await settle();
      }
      await store.stock.recordCount(ladoo, di(1000));
      await store.stock.recordCount(chakli, di(200));
      await settle();
    });

    tearDown(() async {
      store.dispose();
      await db.close();
    });

    Future<SaleRow> sell(int item, int qty, int price, int gst, {int? customer, DateTime? date}) async {
      final dr = SaleDraft()
        ..customerId = customer
        ..pricesIncludeTax = false
        ..date = date ?? DateTime.now();
      dr.lines.add(
        SaleLineDraft()
          ..itemId = item
          ..qty = di(qty)
          ..unit = 'pcs'
          ..price = di(price)
          ..gstRate = di(gst),
      );
      dr.paid[PayMode.cash] = store.salesSvc.preview(dr).total;
      final id = await store.salesSvc.post(dr);
      await settle();
      return store.sales.firstWhere((s) => s.id == id);
    }

    Future<int> buy(int? supplier, List<(int, int, String, int, bool)> lines, {int freight = 0}) async {
      final p = PurchaseDraft()
        ..supplierId = supplier
        ..billNo = 'B${store.purchaseBills.length + 1}'
        ..date = DateTime.now();
      p.lines.clear();
      for (final (it, q, rate, gst, itc) in lines) {
        p.lines.add(
          PurchaseLineDraft()
            ..itemId = it
            ..qty = di(q)
            ..unit = 'kg'
            ..rate = d(rate)
            ..gstRate = di(gst)
            ..itcEligible = itc,
        );
      }
      if (freight > 0) p.charges.add(('Freight', di(freight)));
      final id = await store.stock.postPurchase(p);
      await settle();
      return id;
    }

    test('registers, GST summary and P&L tie out (hand-checked numbers)', () async {
      // Before the period: left out.
      await sell(ladoo, 1, 15, 5, date: period.start.subtract(const Duration(days: 15)));
      // S1 B2B: 100 × 15 @5% → 1,500 + 37.50 + 37.50 = 1,575
      final s1 = await sell(ladoo, 100, 15, 5, customer: dealer);
      // S2 walk-in, no HSN: 10 × 20 @12% → 200 + 12 + 12 = 224
      await sell(chakli, 10, 20, 12);
      // S3 inter-state unregistered over ₹1 lakh → B2CL: 800 × 150 @5% → 1,20,000 + IGST 6,000
      final s3 = await sell(ladoo, 800, 150, 5, customer: delhi);
      expect(s3.interState, isTrue);
      // S4 cancelled: stays in the register with zero amounts
      final s4 = await sell(ladoo, 10, 15, 5);
      await store.salesSvc.cancel(s4.id, reason: 'wrong');
      await settle();
      // Credit note: 20 ladoo back from S1 into the dealer's account → 300 + 7.50 + 7.50
      final l1 = store.saleLines.firstWhere((l) => l.saleId == s1.id);
      await store.returns.post(
        ReturnDraft(s1.id)
          ..refundMode = null
          ..lines[l1.id] = (ReturnLineDraft(l1.id)..qty = di(20)),
      );
      await settle();

      // P1 intra-state: 100 kg × 30 @5% → 3,000 + 150 (75 + 75), all ITC
      final p1 = await buy(mill, [(maida, 100, '30', 5, true)]);
      // P2 inter-state: maida 10 × 33.33 = 333.30 (GST 16.665, ITC) + oil 5 × 101 = 505 (GST 25.25, no ITC)
      await buy(surat, [(maida, 10, '33.33', 5, true), (oil, 5, '101', 5, false)], freight: 50);
      // P3 odd paisa: 1 × 45 @5% → GST 2.25 → CGST 1.13 + SGST 1.12
      await buy(mill, [(maida, 1, '45', 5, true)]);
      // P4 reversed: left out
      final p4 = await buy(mill, [(maida, 7, '30', 5, true)]);
      await store.stock.reversePurchase(p4);
      await settle();
      // Debit note: 10 kg back to the mill, adjusted → 300 + 15 (7.50 + 7.50)
      final pl = store.purchaseLines.firstWhere((l) => l.billId == p1);
      await store.purchaseReturns.post(
        PurchaseReturnDraft(p1)
          ..settlement = 'adjust'
          ..lines[pl.id] = (PurchaseReturnLineDraft(pl.id)..qty = di(10)),
      );
      await db
          .into(db.expenses)
          .insert(
            ExpensesCompanion.insert(
              date: DateTime.now(),
              kind: ExpenseKind.expense,
              category: 'Rent',
              amount: di(5000),
              mode: PayMode.bank,
            ),
          );
      await db
          .into(db.expenses)
          .insert(
            ExpensesCompanion.insert(
              date: DateTime.now(),
              kind: ExpenseKind.investment,
              category: 'Machines & equipment',
              amount: di(20000),
              mode: PayMode.bank,
            ),
          );
      await settle();

      final x = AccountsExport(store, period);
      expect(x.salesAll.length, 4);
      expect(x.sales.length, 3);
      expect(x.bills.length, 3);

      // ---- outward ----
      final rate = {for (final (k, t) in x.byRate.sorted) qtyText(k): t};
      expect(rate['5']!.taxable, di(121200)); // 1,500 + 1,20,000 − 300
      expect(rate['5']!.cgst, di(30));
      expect(rate['5']!.sgst, di(30));
      expect(rate['5']!.igst, di(6000));
      expect(rate['12']!.taxable, di(200));
      expect(rate['12']!.tax, di(24));
      expect(x.outward.tax, di(6084));
      expect(x.outward.taxable, di(121400));

      final type = {for (final (k, t) in x.byType.sorted) k: t};
      expect(type['B2B']!.taxable, di(1200));
      expect(type['B2B']!.tax, di(60));
      expect(type['B2CL']!.taxable, di(120000));
      expect(type['B2CL']!.igst, di(6000));
      expect(type['B2CS']!.taxable, di(200));
      expect(x.byType.total.tax, x.outward.tax);

      final b2cs = x.b2csByStateRate.sorted;
      expect(b2cs.length, 1);
      expect(b2cs.single.$1, '27-Maharashtra|012.00');

      final (hsn, names) = x.byHsn;
      final h = {for (final (k, t) in hsn.sorted) k: t};
      expect(h['2106|pcs|005.00']!.qty, di(880)); // 100 + 800 − 20
      expect(h['2106|pcs|005.00']!.taxable, di(121200));
      expect(h['(no HSN)|pcs|012.00']!.qty, di(10));
      expect(names['2106|pcs|005.00'], 'Besan Ladoo');
      expect(hsn.total.taxable, x.outward.taxable);
      expect(hsn.total.tax, x.outward.tax);

      // ---- inward ----
      final t1 = x.billTax(store.purchaseBills.firstWhere((b) => b.id == p1));
      expect((t1.cgst, t1.sgst, t1.igst, t1.itc), (di(75), di(75), zero, di(150)));
      final t2 = x.billTax(x.bills[1]);
      expect(t2.igst, d('41.92')); // 16.665 + 25.25 = 41.915 → 41.92
      expect(t2.itc, d('16.67')); // only the maida line
      expect(t2.taxable, d('838.3'));
      final t3 = x.billTax(x.bills[2]);
      expect((t3.cgst, t3.sgst), (d('1.13'), d('1.12')));
      final inw = x.inward;
      expect(inw.tax.taxable, d('3583.3')); // 3,000 + 838.30 + 45 − 300
      expect(inw.tax.cgst, d('68.63')); // 75 + 1.13 − 7.50
      expect(inw.tax.sgst, d('68.62'));
      expect(inw.tax.igst, d('41.92'));
      expect(inw.itc, d('153.92')); // 150 + 16.67 + 2.25 − 15
      expect(netGstPayable(x.outward.tax, inw.itc), d('5930.08'));

      // ---- the sheets tie out ----
      final sheets = {for (final s in x.sheets()) s.name: s};
      expect(sheets.length, 12);
      List<Cell> totalRow(String name) => sheets[name]!.rows.lastWhere((r) => r.isNotEmpty && r.first.value == 'Total');
      final sr = totalRow('Sales');
      final cr = totalRow('Credit notes');
      expect(v(sr[7]) - v(cr[7]), x.outward.taxable);
      expect(v(sr[8]) + v(sr[9]) + v(sr[10]) - v(cr[8]) - v(cr[9]) - v(cr[10]), x.outward.tax);
      final cancelledRow = sheets['Sales']!.rows.firstWhere((r) => r.length > 13 && r[13].value == 'Cancelled');
      expect(v(cancelledRow[7]), zero);
      expect(v(cancelledRow[12]), zero);
      final ir = totalRow('Sale items');
      expect(v(ir[7]), v(sr[7]));
      final pr = totalRow('Purchases');
      final dr = totalRow('Debit notes');
      expect(v(pr[5]) - v(dr[6]), inw.tax.taxable);
      expect(v(pr[10]) - v(dr[11]), inw.itc);
      expect(v(pr[11]), di(50)); // freight
      expect(v(pr[12]), d('3150') + d('930.22') + d('47.25')); // bill totals
      expect(sheets['Sales']!.rows.where((r) => r.length > 1 && r[1].value == s4.invoiceNo).length, 1);

      // P&L sheet = the Reports screen's P&L
      final pnl = store.reports.pnl(period);
      final net = sheets['Profit & Loss']!.rows.firstWhere((r) => r.isNotEmpty && r.first.value == 'Net profit');
      expect(v(net[1]), roundMoney(pnl.netProfit));
      expect(pnl.expenses['Rent'], di(5000));
      final exp = sheets['Expenses']!.rows.firstWhere((r) => r.isNotEmpty && r.first.value == 'Total investment');
      expect(v(exp[3]), di(20000));

      // Closing stock from the ledger: 1,000 − 1 − 100 − 800 + 20 (cancel restores 10)
      final cs = {for (final (it, q, _) in x.closingStock) it.id: q};
      expect(cs[ladoo], di(119));
      expect(cs[maida], di(101)); // 100 + 10 + 1 − 10 (P4 reversed)
      expect(cs[oil], di(5));

      // ---- the workbook ----
      final bytes = buildXlsx(x.sheets());
      final zip = ZipDecoder().decodeBytes(bytes);
      String part(String n) => utf8.decode(zip.findFile(n)!.content as List<int>);
      final wb = part('xl/workbook.xml');
      expect('<sheet '.allMatches(wb).length, 12);
      expect(wb, contains('name="Profit &amp; Loss"'));
      final salesXml = part('xl/worksheets/sheet3.xml');
      expect(salesXml, contains('<v>120000.00</v>'));
      expect(salesXml, contains(s3.invoiceNo));
      final dump = Platform.environment['RIEKI_EXPORT_DUMP'];
      if (dump != null) File(dump).writeAsBytesSync(bytes);
      final font = pw.Font.ttf(File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync().buffer.asByteData());
      final pdf = await buildSummaryPdf(
        x,
        theme: pw.ThemeData.withFont(base: font, bold: font),
      );
      expect(ascii.decode(pdf.sublist(0, 4)), '%PDF');
      if (dump != null) File(dump.replaceAll('.xlsx', '.pdf')).writeAsBytesSync(pdf);
      for (final f in zip.files.where((f) => f.name.endsWith('.xml'))) {
        final s = utf8.decode(f.content as List<int>);
        expect(RegExp(r'<v>[^<]*[eE][^<]*</v>').hasMatch(s), isFalse, reason: f.name); // no float notation
        expect(s, isNot(contains('NaN')));
      }
    });

    test('composition / unregistered: no input tax credit', () async {
      await buy(mill, [(maida, 100, '30', 5, true)]);
      await db.saveBusiness(
        BusinessesCompanion.insert(
          name: 'Nisarga Foods',
          type: BusinessType.manufacturer,
          gstScheme: GstScheme.composition,
          stateCode: '27',
          packId: 'food',
        ),
      );
      await settle();
      final x = AccountsExport(store, period);
      expect(x.regular, isFalse);
      expect(x.inward.itc, zero);
      expect(x.inward.tax.cgst, di(75)); // still shown as paid on the bill
      expect(buildXlsx(x.sheets()).length, greaterThan(1000));
    });

    test('empty period still builds every sheet', () async {
      final x = AccountsExport(store, Period('old', DateTime(2020), DateTime(2020, 2)));
      expect(x.sheets().length, 12);
      expect(x.outward.tax, zero);
      expect(buildXlsx(x.sheets()).isNotEmpty, isTrue);
    });
  });
}
