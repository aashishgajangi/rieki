import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

void main() {
  group('R17 accountant export', () {
    test('CGST/SGST split adds up exactly; CGST takes the odd paisa', () {
      expect(splitCgstSgst(d('2.25')), (d('1.13'), d('1.12')));
      expect(splitCgstSgst(d('75')), (d('37.5'), d('37.5')));
      // exact purchase GST is rounded first: 2.255 → 2.26 → 1.13 + 1.13
      expect(splitCgstSgst(d('2.255')), (d('1.13'), d('1.13')));
      expect(splitCgstSgst(d('0.01')), (d('0.01'), zero));
      expect(splitCgstSgst(zero), (zero, zero));
      for (final g in ['0.03', '10.05', '99.99', '1234.567']) {
        final (c, s) = splitCgstSgst(d(g));
        expect(c + s, roundMoney(d(g)));
        expect((c - s).abs() <= d('0.01'), isTrue);
      }
    });

    test('B2B / B2CL / B2CS with the 2024 limit change', () {
      final aug24 = DateTime(2024, 8, 1);
      final jul24 = DateTime(2024, 7, 31);
      OutwardType t(bool g, bool inter, int total, DateTime d) =>
          outwardType(hasGstin: g, interState: inter, invoiceTotal: di(total), date: d);
      expect(t(true, true, 500000, aug24), OutwardType.b2b);
      expect(t(false, true, 100001, aug24), OutwardType.b2cl);
      expect(t(false, true, 100000, aug24), OutwardType.b2cs); // "exceeding" the limit
      expect(t(false, false, 900000, aug24), OutwardType.b2cs); // intra-state never B2CL
      expect(t(false, true, 200000, jul24), OutwardType.b2cs); // old ₹2.5 lakh limit
      expect(t(false, true, 250001, jul24), OutwardType.b2cl);
    });

    test('groups sum per key and net out returns', () {
      final g = TaxGroups<String>();
      g['5'].add(qty: di(10), taxable: di(100), cgst: d('2.5'), sgst: d('2.5'));
      g['18'].add(qty: di(1), taxable: di(200), igst: di(36));
      g['5'].add(qty: di(2), taxable: di(20), cgst: d('0.5'), sgst: d('0.5'), sign: -1);
      expect(g['5'].taxable, di(80));
      expect(g['5'].qty, di(8));
      expect(g['5'].tax, di(4));
      expect(g['5'].count, 0);
      expect([for (final (k, _) in g.sorted) k], ['18', '5']);
      expect(g.total.total, di(80 + 4 + 200 + 36));
    });

    test('net GST: output minus input; negative is credit carried forward', () {
      expect(netGstPayable(di(500), di(320)), di(180));
      expect(netGstPayable(di(100), di(320)), di(-220));
    });
  });

  group('R18 vouchers', () {
    test('merges ledgers, rounds to paise, balances with round off', () {
      final v = AccountingVoucher(type: 'Sales', date: DateTime(2026, 11, 7), number: 'INV/1', id: 'sale-1', party: 'Shree')
        ..partyLine(d('47'), billRef: 'INV/1', billType: BillRefType.newRef);
      v.credit('Sales', d('15'));
      v.credit('Sales', d('30'));
      v.credit('Output CGST', d('1.13'));
      v.credit('Output SGST', d('1.13'));
      v.credit('Output IGST', zero);
      v.finish('Round Off');
      expect([for (final e in v.entries) e.ledger], ['Shree', 'Sales', 'Output CGST', 'Output SGST', 'Round Off']);
      expect(v.entries.last.amount, d('0.26')); // debit: 47.26 rounded down to 47
      expect(v.roundOff, d('0.26'));
      expect(v.balanced, isTrue);
      expect(v.debits, d('47.26'));
    });

    test('exact purchase values round per ledger; difference goes to round off', () {
      final v = AccountingVoucher(type: 'Purchase', date: DateTime(2026, 11, 7), number: 'B1', id: 'bill-1', party: 'Mill')
        ..partyLine(-d('880.22'));
      v.debit('Purchase', d('333.3'));
      v.debit('Purchase', d('505') + d('25.25')); // GST not claimable joins cost
      v.debit('Input IGST', d('16.665'));
      v.finish('Round Off');
      expect(v.entries.firstWhere((e) => e.ledger == 'Purchase').amount, d('863.55'));
      expect(v.entries.firstWhere((e) => e.ledger == 'Input IGST').amount, d('16.67'));
      expect(v.entries.any((e) => e.ledger == 'Round Off'), isFalse); // 863.55 + 16.67 = 880.22
      expect(v.balanced, isTrue);
    });

    test('ledger name templates', () {
      expect(ledgerName('Sales', di(5)), 'Sales');
      expect(ledgerName('Sales {rate}%', di(5)), 'Sales 5%');
      expect(ledgerName('Output CGST {rate}%', d('2.5')), 'Output CGST 2.5%');
      expect(ledgerName('Output CGST {rate}%', d('0.125')), 'Output CGST 0.125%');
      expect(ledgerName('GST {rate}', zero), 'GST 0');
    });
  });
}
