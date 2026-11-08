// STRESS TEST — hundreds of random operations; after EVERY one, the rules
// that must never break are checked. Failed operations must change nothing.
import 'dart:math';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rieki/data/db.dart';
import 'package:rieki/data/production_service.dart';
import 'package:rieki/data/purchase_returns_service.dart';
import 'package:rieki/data/reports_service.dart';
import 'package:rieki/data/returns_service.dart';
import 'package:rieki/data/sales_service.dart';
import 'package:rieki/data/sample_data.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/export/accounts_export.dart';
import 'package:rieki/export/tally_export.dart';
import 'package:rieki/export/xlsx.dart';
import 'package:rieki_core/rieki_core.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 15));

Future<void> runStress(int seed, int ops) async {
  final rnd = Random(seed);
  final db = AppDatabase(NativeDatabase.memory());
  await loadSampleBakery(db);
  await db.saveBusiness(
    BusinessesCompanion.insert(
      name: 'Stress',
      type: BusinessType.manufacturer,
      gstScheme: GstScheme.regular,
      stateCode: '27',
      packId: 'food',
    ),
  );
  final customers = [
    await db
        .into(db.customers)
        .insert(CustomersCompanion.insert(name: 'Local', type: CustomerType.business, stateCode: const Value('27'))),
    await db
        .into(db.customers)
        .insert(CustomersCompanion.insert(name: 'Goa', type: CustomerType.business, stateCode: const Value('30'))),
  ];
  final supplierId = await db.saveSupplier(SuppliersCompanion.insert(name: 'Mill', openingDue: Value(di(1000))));
  final store = RiekiStore(db);
  while (!store.ready) {
    await settle();
  }
  await db
      .into(db.salesChannels)
      .insert(SalesChannelsCompanion.insert(name: 'Web', commissionPct: Value(d('12.5')), feePerBill: Value(di(3))));
  int id(String n) => store.items.firstWhere((i) => i.name == n).id;
  final bread = id('Bread loaf 400 g');
  await (db.update(db.items)..where((i) => i.id.equals(bread))).write(ItemsCompanion(salePrice: Value(di(30))));
  await settle();

  final raw = ['Maida', 'Sugar', 'Yeast', 'Salt', 'Refined oil', 'Water', 'Bread pouch'];
  var day = DateTime(2026, 6, 1);
  final counts = <String, int>{};
  void count(String k) => counts[k] = (counts[k] ?? 0) + 1;

  Future<void> checkInvariants(String after) async {
    final why = 'after $after (seed $seed)';
    final inv = store.inventory;
    for (final it in store.items) {
      final k = '${it.id}';
      // 1. no negative stock
      expect(inv.onHand(k) >= zero, isTrue, reason: 'negative stock ${it.name} $why');
      // 2. value & qty conservation: lots == sum of movements
      final mv = store.movements.where((m) => m.itemId == it.id);
      expect(
        sumOf(inv.lotsOf(k).map((l) => l.remainingQty)),
        sumOf(mv.map((m) => m.qty)),
        reason: 'qty ${it.name} $why',
      );
      expect(
        sumOf(inv.lotsOf(k).map((l) => l.remainingValue)),
        sumOf(mv.map((m) => m.value)),
        reason: 'value ${it.name} $why',
      );
      for (final l in inv.lotsOf(k)) {
        expect(l.remainingQty >= zero && l.remainingValue >= zero, isTrue, reason: 'lot ${l.id} $why');
        if (l.remainingQty == zero) expect(l.remainingValue, zero, reason: 'empty lot keeps value $why');
      }
    }
    // 3. bills add up; round-off within half a rupee; numbers gap-free
    for (final s in store.sales) {
      expect(s.total, s.taxable + s.cgst + s.sgst + s.igst + s.roundOff, reason: 'bill ${s.invoiceNo} $why');
      expect(s.roundOff.abs() <= d('0.5'), isTrue, reason: 'round-off ${s.invoiceNo} $why');
      expect(s.interState ? s.cgst + s.sgst == zero : s.igst == zero, isTrue, reason: 'GST type ${s.invoiceNo} $why');
      final lines = store.saleLines.where((l) => l.saleId == s.id);
      expect(sumOf(lines.map((l) => l.taxable)), s.taxable, reason: 'lines ${s.invoiceNo} $why');
      // 4. returns never exceed the bill
      final cns = store.creditNotes.where((c) => c.saleId == s.id);
      expect(sumOf(cns.map((c) => c.total)) <= s.total, isTrue, reason: 'returns > bill ${s.invoiceNo} $why');
      for (final l in lines) {
        final r = store.creditNoteLines.where((x) => x.saleLineId == l.id);
        expect(sumOf(r.map((x) => x.qty)) <= l.qty, isTrue, reason: 'returned qty $why');
        expect(sumOf(r.map((x) => x.taxable)) <= l.taxable, isTrue, reason: 'returned value $why');
        expect(sumOf(r.map((x) => x.cost)) <= l.cost, isTrue, reason: 'returned cost $why');
      }
      if (s.cancelled) expect(cns, isEmpty, reason: 'cancelled bill with returns $why');
    }
    for (final prefix in ['INV', 'CN']) {
      final nos = prefix == 'INV' ? store.sales.map((s) => s.invoiceNo) : store.creditNotes.map((c) => c.noteNo);
      final seqs = nos.map((n) => int.parse(n.split('/').last)).toList()..sort();
      expect(seqs, List.generate(seqs.length, (i) => i + 1), reason: '$prefix numbers have gaps $why');
    }
    // 4b. supplier returns never exceed what the bill brought in; loss ≥ 0
    for (final l in store.purchaseLines) {
      final r = store.debitNoteLines.where((x) => x.billLineId == l.id);
      expect(sumOf(r.map((x) => x.qty)) <= l.qty, isTrue, reason: 'supplier return qty $why');
      expect(sumOf(r.map((x) => x.stockQty)) <= l.stockQty, isTrue, reason: 'supplier return stock $why');
      expect(sumOf(r.map((x) => x.taxable)) <= l.taxable, isTrue, reason: 'supplier return value $why');
    }
    for (final n in store.debitNotes) {
      expect(n.loss >= zero, isTrue, reason: 'negative loss ${n.noteNo} $why');
      expect(n.total, roundMoney(n.taxable + n.gst), reason: 'debit note total $why');
    }
    {
      final seqs = store.debitNotes.map((n) => int.parse(n.noteNo.split('/').last)).toList()..sort();
      expect(seqs, List.generate(seqs.length, (i) => i + 1), reason: 'DN numbers have gaps $why');
    }
    // 5. production: batch value = its cost
    for (final r in store.runs) {
      expect(r.totalCost, r.materialCost + r.directCost, reason: 'run ${r.id} $why');
    }
    // 6b. supplier dues match a direct recount; payments never exceed bills+opening
    {
      final bills = sumOf(
        store.purchaseBills.where((b) => b.supplierId == supplierId && !b.reversed).map((b) => b.payable),
      );
      final paid = sumOf(
        store.supplierPayments.where((p) => p.supplierId == supplierId && !p.cancelled).map((p) => p.amount),
      );
      final adj = sumOf(
        store.debitNotes.where((n) => n.supplierId == supplierId && n.settlement == 'adjust').map((n) => n.total),
      );
      expect(store.payables.outstanding(supplierId), di(1000) + bills - paid - adj, reason: 'supplier dues $why');
      for (final b in store.purchaseBills.where((b) => b.reversed)) {
        expect(store.payables.paidOnBill(b.id), zero, reason: 'reversed bill still paid $why');
      }
    }
    // 6. customer dues match a direct recount
    for (final c in customers) {
      final billed = sumOf(store.sales.where((s) => s.customerId == c && !s.cancelled).map((s) => s.total));
      final paid = sumOf(store.payments.where((p) => p.customerId == c && !p.cancelled).map((p) => p.amount));
      final credited = sumOf(
        store.creditNotes.where((n) => n.customerId == c && n.refundMode == null).map((n) => n.total),
      );
      expect(store.salesSvc.outstanding(c), billed - paid - credited, reason: 'dues $why');
    }
  }

  /// Runs [op]; if it throws, nothing may have been written.
  Future<void> attempt(String name, Future<void> Function() op) async {
    final before = (
      store.movements.length,
      store.sales.length,
      store.creditNotes.length,
      store.runs.length,
      store.purchaseBills.length,
      store.debitNotes.length,
      store.supplierPayments.length,
      store.revisions.length,
      store.saleLines.length,
      store.payments.length,
    );
    try {
      await op();
      count('$name ok');
    } on Object catch (e) {
      await settle();
      final after = (
        store.movements.length,
        store.sales.length,
        store.creditNotes.length,
        store.runs.length,
        store.purchaseBills.length,
        store.debitNotes.length,
        store.supplierPayments.length,
        store.revisions.length,
        store.saleLines.length,
        store.payments.length,
      );
      expect(after, before, reason: '$name failed ($e) but changed data (seed $seed)');
      count('$name refused');
    }
    await settle();
    await checkInvariants(name);
  }

  for (var i = 0; i < ops; i++) {
    day = day.add(Duration(hours: 3 + rnd.nextInt(20)));
    final roll = rnd.nextInt(100);
    if (roll < 18) {
      await attempt('purchase', () async {
        final p = PurchaseDraft()
          ..date = day
          ..billDiscount = rnd.nextBool() ? zero : di(rnd.nextInt(50));
        p.lines.clear();
        for (final n in (raw.toList()..shuffle(rnd)).take(1 + rnd.nextInt(4))) {
          final it = store.item(id(n))!;
          p.lines.add(
            PurchaseLineDraft()
              ..itemId = it.id
              ..qty = d('${1 + rnd.nextInt(40)}.${rnd.nextInt(1000)}')
              ..unit = it.stockUnit
              ..rate = d('${rnd.nextInt(300)}.${rnd.nextInt(100)}')
              ..rateIncludesTax = rnd.nextBool()
              ..gstRate = [zero, di(5), di(18)][rnd.nextInt(3)]
              ..expiry = day.add(Duration(days: 10 + rnd.nextInt(200))),
          );
        }
        if (rnd.nextBool()) p.charges.add(('Freight', di(rnd.nextInt(400))));
        if (rnd.nextBool()) {
          p.supplierId = supplierId;
          final payable = store.stock.preview(p)!.payable;
          p.paid = rnd.nextBool() ? {} : {PayMode.upi: roundTo(payable * d('0.3'), 0)};
        } else if (rnd.nextInt(6) == 0) {
          p.paid = {}; // no supplier + credit → must be refused
        }
        await store.stock.postPurchase(p);
      });
    } else if (roll < 32) {
      await attempt('production', () async {
        final f = store.formulaForItem(rnd.nextBool() ? bread : id('Bread dough'))!;
        final dr = RunDraft(f.id)
          ..date = day
          ..batches = [one, d('0.5'), di(2)][rnd.nextInt(3)];
        if (rnd.nextBool()) dr.outputQty = d('${10 + rnd.nextInt(40)}');
        await store.production.post(dr);
      });
    } else if (roll < 56) {
      await attempt('sale', () async {
        final dr = SaleDraft()
          ..date = day
          ..customerId = rnd.nextInt(3) == 0 ? null : customers[rnd.nextInt(2)]
          ..pricesIncludeTax = rnd.nextBool()
          ..channelId = store.activeChannels[rnd.nextInt(store.activeChannels.length)].id;
        dr.lines.add(
          SaleLineDraft()
            ..itemId = bread
            ..qty = di(1 + rnd.nextInt(12))
            ..unit = 'pcs'
            ..price = d('${20 + rnd.nextInt(30)}.${rnd.nextInt(100)}')
            ..gstRate = di(5),
        );
        final total = store.salesSvc.preview(dr).total;
        if (dr.customerId == null || rnd.nextBool()) {
          dr.paid[PayMode.values[rnd.nextInt(3)]] = total;
        } else if (rnd.nextBool()) {
          dr.paid[PayMode.cash] = roundTo(total * d('0.4'), 0);
        }
        await store.salesSvc.post(dr);
      });
    } else if (roll < 70) {
      await attempt('return', () async {
        final live = store.sales.where((s) => !s.cancelled).toList();
        if (live.isEmpty) throw ArgumentError('no bills');
        final s = live[rnd.nextInt(live.length)];
        final l = store.saleLines.firstWhere((x) => x.saleId == s.id);
        final left = store.returns.returnableQty(l);
        final dr = ReturnDraft(s.id)
          ..date = day
          ..refundMode = s.customerId != null && rnd.nextBool() ? null : PayMode.cash
          ..lines[l.id] = (ReturnLineDraft(l.id)
            ..qty = rnd.nextInt(4) == 0 ? left + one : (left <= one ? left : di(1 + rnd.nextInt(left.floor().toInt())))
            ..restock = rnd.nextBool());
        await store.returns.post(dr);
      });
    } else if (roll < 73) {
      await attempt('edit sale', () async {
        // Mostly bills without returns (those are refused, tested sometimes).
        final live = store.sales
            .where((s) => !s.cancelled && (rnd.nextInt(5) == 0 || !store.creditNotes.any((c) => c.saleId == s.id)))
            .toList();
        if (live.isEmpty) throw ArgumentError('no bills');
        final s = live[rnd.nextInt(live.length)];
        final dr = store.salesSvc.draftFrom(s.id)
          ..date = s.date.add(Duration(minutes: rnd.nextInt(90)))
          ..notes = 'edited';
        for (final l in dr.lines) {
          l.qty = di(1 + rnd.nextInt(14));
          if (rnd.nextBool()) l.price = d('${20 + rnd.nextInt(30)}.${rnd.nextInt(100)}');
        }
        if (rnd.nextInt(4) == 0) dr.customerId = rnd.nextBool() ? null : customers[rnd.nextInt(2)];
        final total = store.salesSvc.preview(dr).total;
        dr.paid.clear();
        if (dr.customerId == null || rnd.nextBool()) {
          dr.paid[PayMode.values[rnd.nextInt(3)]] = total;
        } else if (rnd.nextBool()) {
          dr.paid[PayMode.cash] = roundTo(total * d('0.5'), 0);
        }
        if (rnd.nextInt(8) == 0) dr.paid[PayMode.cash] = total + di(100); // must be refused
        await store.salesSvc.edit(s.id, dr, reason: 'stress');
      });
    } else if (roll < 76) {
      await attempt('cancel sale', () async {
        final live = store.sales.where((s) => !s.cancelled).toList();
        if (live.isEmpty) throw ArgumentError('no bills');
        await store.salesSvc.cancel(live[rnd.nextInt(live.length)].id);
      });
    } else if (roll < 78) {
      await attempt('edit purchase', () async {
        // Recent bills mostly (older stock is usually used, which is refused).
        final live = store.purchaseBills.where((b) => !b.reversed).take(3).toList();
        if (live.isEmpty) throw ArgumentError('no bills');
        final b = live[rnd.nextInt(live.length)];
        final dr = await store.stock.draftFrom(b.id);
        for (final l in dr.lines) {
          l.qty = roundTo(l.qty * d('0.${5 + rnd.nextInt(10)}') + one, 3);
          if (rnd.nextBool()) l.rate = d('${rnd.nextInt(300)}.${rnd.nextInt(100)}');
        }
        final payable = store.stock.preview(dr)!.payable;
        dr.paid = dr.supplierId == null || rnd.nextBool()
            ? {PayMode.cash: payable}
            : (rnd.nextBool() ? {} : {PayMode.upi: roundTo(payable * d('0.3'), 0)});
        await store.stock.editPurchase(b.id, dr, reason: 'stress');
      });
    } else if (roll < 81) {
      await attempt('reverse purchase', () async {
        final live = store.purchaseBills.where((b) => !b.reversed).toList();
        if (live.isEmpty) throw ArgumentError('no bills');
        await store.stock.reversePurchase(live[rnd.nextInt(live.length)].id);
      });
    } else if (roll < 86) {
      await attempt('reverse batch', () async {
        final live = store.runs.where((r) => !r.reversed && r.parentRunId == null).toList();
        if (live.isEmpty) throw ArgumentError('no batches');
        await store.production.reverse(live[rnd.nextInt(live.length)].id);
      });
    } else if (roll < 89) {
      await attempt('write-off', () async {
        final it = store.item(id(raw[rnd.nextInt(raw.length)]))!;
        await store.stock.writeOff(it.id, d('0.${1 + rnd.nextInt(999)}'));
      });
    } else if (roll < 93) {
      await attempt('count', () async {
        final it = store.item(id(raw[rnd.nextInt(raw.length)]))!;
        final now = store.inventory.onHand('${it.id}');
        await store.stock.recordCount(it.id, maxR(zero, now + d('${rnd.nextInt(5) - 2}.5')));
      });
    } else if (roll < 98) {
      await attempt('supplier return', () async {
        final live = store.purchaseBills.where((b) => !b.reversed).toList();
        if (live.isEmpty) throw ArgumentError('no bills');
        final b = live[rnd.nextInt(live.length)];
        final ls = store.purchaseLines.where((l) => l.billId == b.id).toList();
        final l = ls[rnd.nextInt(ls.length)];
        final left = store.purchaseReturns.returnableQty(l);
        final q = rnd.nextInt(5) == 0
            ? left +
                  one // must be refused
            : (left <= zero ? one : roundTo(left * d('0.${1 + rnd.nextInt(9)}'), 3));
        await store.purchaseReturns.post(
          PurchaseReturnDraft(b.id)
            ..date = day
            ..lines[l.id] = (PurchaseReturnLineDraft(l.id)..qty = q),
        );
      });
    } else if (roll < 99) {
      await attempt('opening stock', () async {
        final it = store.item(id(raw[rnd.nextInt(raw.length)]))!;
        await store.stock.postOpeningStock([
          OpeningLine(it.id)
            ..qty = d('${rnd.nextInt(20)}.${rnd.nextInt(1000)}')
            ..unitCost = d('${1 + rnd.nextInt(200)}.${rnd.nextInt(100)}')
            ..expiry = day.add(Duration(days: 30 + rnd.nextInt(100))),
        ], date: day);
      });
    } else {
      if (rnd.nextBool()) {
        await attempt('supplier payment', () async {
          final owe = store.payables.outstanding(supplierId);
          if (owe <= zero) throw ArgumentError('nothing owed');
          final id = await store.payables.pay(supplierId, minR(owe, di(1 + rnd.nextInt(2000))), PayMode.bank);
          if (rnd.nextInt(4) == 0) await store.payables.cancelPayment(id);
        });
        continue;
      }
      await attempt('payment', () async {
        final c = customers[rnd.nextInt(2)];
        final due = store.salesSvc.outstanding(c);
        if (due <= zero) throw ArgumentError('nothing due');
        await store.salesSvc.receivePayment(c, minR(due, di(1 + rnd.nextInt(500))), PayMode.upi);
      });
    }

    // 7. every 40 operations: a fresh app on the same database sees identical stock
    if (i % 40 == 39) {
      final fresh = RiekiStore(db);
      while (!fresh.ready) {
        await settle();
      }
      for (final it in store.items) {
        expect(fresh.inventory.onHand('${it.id}'), store.inventory.onHand('${it.id}'), reason: 'replay qty seed $seed');
        expect(
          fresh.inventory.onHandValue('${it.id}'),
          store.inventory.onHandValue('${it.id}'),
          reason: 'replay value seed $seed',
        );
      }
      fresh.dispose();
    }
  }
  // ignore: avoid_print
  print('seed $seed: ${counts.entries.map((e) => '${e.key} ${e.value}').join(', ')}');
  // each kind of operation must actually have happened
  for (final k in [
    'purchase ok',
    'production ok',
    'sale ok',
    'return ok',
    'supplier return ok',
    'edit sale ok',
    'edit purchase ok',
  ]) {
    expect(counts[k] ?? 0, greaterThan(0), reason: '$k never happened (seed $seed)');
  }
  // 8. Accountant exports over all time: Tally vouchers balance and agree
  //    with the Excel GST summary (docs R17, R18).
  final all = Period('all', DateTime(2000), DateTime(2100));
  final ex = AccountsExport(store, all);
  final tx = TallyExport(store, all);
  final vs = tx.vouchers();
  Rational ledgerTotal(bool Function(String) f) => sumOf([
    for (final v in vs)
      for (final e in v.entries.where((e) => !e.isParty && f(e.ledger))) e.amount,
  ]);
  for (final v in vs) {
    expect(v.balanced, isTrue, reason: 'tally ${v.number} unbalanced (seed $seed)');
    // Invoices and credit notes carry their own round-off; other vouchers only
    // differ by paise from rounding each ledger line.
    final expected = switch (v.type) {
      'Sales' => -store.sales.firstWhere((x) => 'sale-${x.id}' == v.id).roundOff,
      'Credit Note' => store.creditNotes.firstWhere((x) => 'cn-${x.id}' == v.id).roundOff,
      _ => null,
    };
    if (expected != null) {
      expect(v.roundOff, expected, reason: 'tally ${v.number} round off (seed $seed)');
    } else {
      expect(v.roundOff.abs() <= d('0.1'), isTrue, reason: 'tally ${v.number} round off ${v.roundOff} (seed $seed)');
    }
  }
  expect(-ledgerTotal((l) => l.startsWith('Output')), ex.outward.tax, reason: 'tally output tax (seed $seed)');
  expect(-ledgerTotal((l) => l == 'Sales'), ex.outward.taxable, reason: 'tally sales (seed $seed)');
  expect(ledgerTotal((l) => l.startsWith('Input')), ex.inward.itc, reason: 'tally ITC (seed $seed)');
  expect(ex.byRate.total.tax, ex.outward.tax, reason: 'GST by rate (seed $seed)');
  expect(ex.byHsn.$1.total.taxable, ex.outward.taxable, reason: 'HSN summary (seed $seed)');
  expect(ex.byType.total.tax, ex.outward.tax, reason: 'B2B/B2C (seed $seed)');
  expect(buildXlsx(ex.sheets()).isNotEmpty, isTrue);
  expect(tx.vouchersXml(), contains('<ENVELOPE>'));

  store.dispose();
  await db.close();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  for (final seed in [1, 7, 42, 2026, 99991, 3, 11, 123, 777, 31415]) {
    test(
      'stress: 300 random operations, invariants after each (seed $seed)',
      () => runStress(seed, 300),
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
