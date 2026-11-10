import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

/// Turns a text picture of a page into positioned words, like a PDF text
/// layer or OCR gives: each run of non-spaces is a word; a character is
/// 10 units wide and a row 20 units high.
List<BillWord> page(String text, {int pageNo = 0}) {
  final out = <BillWord>[];
  final rows = text.split('\n');
  for (var r = 0; r < rows.length; r++) {
    for (final m in RegExp(r'\S+').allMatches(rows[r])) {
      out.add(BillWord(m.group(0)!, page: pageNo, left: m.start * 10, right: m.end * 10, top: r * 20, bottom: r * 20 + 14));
    }
  }
  return out;
}

String gstin(String first14) => first14 + gstinCheckChar(first14);

void main() {
  final mill = gstin('27AAACS1234A1Z');
  final own = gstin('27ABCDE1234F1Z');
  final kumar = gstin('24AAAPK5678B1Z');

  group('pieces', () {
    test('amounts as printed on Indian bills', () {
      expect(parseAmount('1,23,456.50'), d('123456.5'));
      expect(parseAmount('15,000.00'), di(15000));
      expect(parseAmount('₹40'), di(40));
      expect(parseAmount('Rs.40/-'), di(40));
      expect(parseAmount('(-)0.40'), d('-0.4'));
      expect(parseAmount('-0.40'), d('-0.4'));
      expect(parseAmount('.5'), d('0.5'));
      expect(parseAmount('12,34'), isNull);
      expect(parseAmount('SFM/1042'), isNull);
      expect(parseAmount('18%'), isNull);
      expect(parseAmount('19.200.00'), di(19200)); // OCR: commas read as dots
      expect(parseAmount('1.23.456.50'), d('123456.5'));
      expect(parseAmount('19.20'), d('19.2'));
      expect(parseAmount('05.10.26'), isNull); // a date, not 51,026
      expect(parseAmount('1.2.3'), isNull);
      expect(parsePercent('18%'), di(18));
      expect(parsePercent('@2.5 %'), d('2.5'));
    });

    test('dates are day first; month names; bad dates rejected', () {
      expect(parseBillDate('05-Oct-2026'), DateTime(2026, 10, 5));
      expect(parseBillDate('Dated: 5 October 26'), DateTime(2026, 10, 5));
      expect(parseBillDate('06/11/2026'), DateTime(2026, 11, 6));
      expect(parseBillDate('12.10.26'), DateTime(2026, 10, 12));
      expect(parseBillDate('2026-10-05'), DateTime(2026, 10, 5));
      expect(parseBillDate('5-0ct-2026'), DateTime(2026, 10, 5)); // OCR: O read as zero
      expect(parseBillDate('3 N0v 2026'), DateTime(2026, 11, 3));
      expect(parseBillDate('31/02/2026'), isNull);
      expect(parseBillDate('SFM/1042/26-27'), isNull);
      expect(parseBillDate('$mill 05-Oct-2026'), DateTime(2026, 10, 5)); // GSTIN letters don't hide it
    });

    test('GSTIN: check digit, and OCR mix-ups fixed only where the layout allows', () {
      expect(findGstins('GSTIN/UIN: $mill'), [mill]);
      final noisy = mill.replaceRange(0, 1, 'Z').replaceRange(7, 8, 'I'); // "2"→Z, "1"→I
      expect(findGstins('GSTIN $noisy'), [mill]);
      final spaced = '${mill.substring(0, 5)} ${mill.substring(5)}';
      expect(findGstins(spaced), [mill]);
      // Check character read as a look-alike (0 ↔ O) is fixed when it then matches.
      final g0 = gstin('27ABCDE1234F1Z');
      final looks = {'0': 'O', 'O': '0', '1': 'I', 'I': '1', '5': 'S', 'S': '5', '8': 'B', 'B': '8', '2': 'Z', 'Z': '2'};
      if (looks.containsKey(g0[14])) {
        expect(findGstins(g0.replaceRange(14, 15, looks[g0[14]]!)), [g0]);
      }
      final wrongCheck = mill.substring(0, 14) + (mill[14] == 'A' ? 'B' : 'A');
      expect(findGstins(wrongCheck), isEmpty);
    });

    test('units as printed', () {
      expect(Units.fromText('Kgs')?.code, 'kg');
      expect(Units.fromText('Nos.')?.code, 'pcs');
      expect(Units.fromText('Bag'), isNull); // packing unit: matched via item conversions
    });
  });

  test('Tally-style tax invoice: boxed bill no/date, wrapped description, totals', () {
    final words = page('''
                         TAX INVOICE
Shree Flour Mills                         Invoice No.      Dated
GSTIN/UIN: $mill                SFM/1042/26-27   05-Oct-2026
Buyer: Nisarga Foods
GSTIN/UIN: $own
Sl  Description of Goods   HSN/SAC    Quantity   Rate      per   Amount
1   Maida 50kg Bag         11010000   10 Bag     1,500.00  Bag   15,000.00
2   Sugar M-30             17019910   100 Kgs    42.00     Kgs    4,200.00
    (fine grain)
                                                 CGST @ 2.5%        480.00
                                                 SGST @ 2.5%        480.00
                                      Total      110               20,160.00
''');
    final b = readBill(words, ownGstin: own);
    expect(b.sellerGstin, mill);
    expect(b.buyerGstin, own);
    expect(b.sellerName, 'Shree Flour Mills');
    expect(b.billNo, 'SFM/1042/26-27');
    expect(b.date, DateTime(2026, 10, 5));
    expect(b.lines.length, 2);
    final maida = b.lines[0];
    expect(maida.description, 'Maida 50kg Bag');
    expect(maida.hsn, '11010000');
    expect((maida.qty, maida.unit, maida.rate, maida.amount), (di(10), 'Bag', di(1500), di(15000)));
    expect(maida.gstRate, di(5)); // from the tax totals: 960 / 19,200
    expect(maida.arithmeticOk, isTrue);
    final sugar = b.lines[1];
    expect(sugar.description, 'Sugar M-30 (fine grain)');
    expect((sugar.qty, sugar.unit, sugar.rate, sugar.amount), (di(100), 'kg', di(42), di(4200)));
    expect((b.cgst, b.sgst, b.total), (di(480), di(480), di(20160)));
    expect(b.checks.where((c) => c.state != CheckState.ok), isEmpty, reason: '${b.checks}');
  });

  test('discount %, GST % column, IGST, round-off after the total', () {
    final words = page('''
KUMAR TRADERS
GSTIN : $kumar
Invoice No : KT-240              Date : 06/11/2026
Item Name          HSN     Qty   Unit  Rate      Disc%  GST%   Amount
Refined Oil 15L    1512    4     Nos   2100.00   2%     5%     8,232.00
Salt 1kg           2501    50    Pkt   20.00            5%     1,000.00
Taxable Value                                                  9,232.00
IGST                                                             461.60
Round Off                                                          0.40
Grand Total                                                    9,694.00
''');
    final b = readBill(words, ownGstin: own);
    expect(b.sellerGstin, kumar);
    expect(b.buyerGstin, isNull);
    expect(b.billNo, 'KT-240');
    expect(b.date, DateTime(2026, 11, 6));
    final oil = b.lines[0];
    expect((oil.qty, oil.unit, oil.rate, oil.discount, oil.amount, oil.gstRate), (di(4), 'pcs', di(2100), di(168), di(8232), di(5)));
    expect(oil.arithmeticOk, isTrue);
    expect((b.lines[1].unit, b.lines[1].amount), ('Pkt', di(1000)));
    expect((b.taxable, b.igst, b.roundOff, b.total), (di(9232), d('461.6'), d('0.4'), di(9694)));
    expect(b.checks.where((c) => c.state != CheckState.ok), isEmpty, reason: '${b.checks}');
  });

  test('kirana-style bill with no table header: rows found by arithmetic', () {
    final b = readBill(page('''
Ganesh Kirana
Bill No 77      12.10.2026
Besan    5 kg   x 90   = 450
Ghee     2 kg   x 600  = 1200
Total                    1650
'''));
    expect(b.billNo, '77');
    expect(b.date, DateTime(2026, 10, 12));
    expect([for (final l in b.lines) (l.description, l.qty, l.unit, l.rate, l.amount)], [
      ('Besan', di(5), 'kg', di(90), di(450)),
      ('Ghee', di(2), 'kg', di(600), di(1200)),
    ]);
    expect(b.total, di(1650));
    final states = {for (final c in b.checks) c.label: c.state};
    expect(states.entries.where((e) => e.value == CheckState.fail), isEmpty);
    expect(states['Supplier GSTIN not found'], CheckState.warn);
  });

  test('wrong numbers are flagged, never silently fixed', () {
    final b = readBill(page('''
Shree Flour Mills
GSTIN: $mill
Invoice No: 9      Date: 01/10/2026
Description      Qty    Rate     Amount
Maida            10     1500     14,000.00
Total                            14,700.00
CGST 2.5%                           350.00
'''));
    expect(b.lines.single.arithmeticOk, isFalse);
    expect(b.checks.map((c) => c.label), contains('1 of 1 lines: qty × rate does not match the amount — check them'));
  });

  test('table continues on page 2 under a repeated header', () {
    final words = [
      ...page('''
Shree Flour Mills   GSTIN $mill
Invoice No: A-1   Date: 01/10/2026
Description      Qty    Rate     Amount
Maida            10     1500     15,000.00
''', pageNo: 0),
      ...page('''
Description      Qty    Rate     Amount
Rava             20     40       800.00
Total                            15,800.00
''', pageNo: 1),
    ];
    final b = readBill(words);
    expect(b.lines.map((l) => l.description), ['Maida', 'Rava']);
    expect(b.total, di(15800));
  });

  test('OCR table borders ("|Maida") are not part of the text', () {
    final b = readBill(page('''
Description      Qty    Rate     Amount
|Maida|          10     1500     |15,000.00|
Total                            15,000.00
'''));
    expect(b.lines.single.description, 'Maida');
    expect(b.lines.single.amount, di(15000));
  });

  test('receipt: name on one line, "qty x rate  amount" on the next', () {
    final b = readBill(page('''
SAI DAIRY
Bill No: 3021
Date: 07/11/2026
Milk 1L
10 x 54.00          540.00
Paneer 1kg
2 x 380.00          760.00
TOTAL             1,300.00
'''));
    expect([for (final l in b.lines) (l.description, l.qty, l.rate, l.amount)], [
      ('Milk 1L', di(10), di(54), di(540)),
      ('Paneer 1kg', di(2), di(380), di(760)),
    ]);
    expect(b.total, di(1300));
    expect(b.checks.where((c) => c.state == CheckState.fail), isEmpty, reason: '${b.checks}');
  });

  test('numbers that are part of the name stay; the serial number goes', () {
    final b = readBill(page('''
Sl  Description        Qty   Unit   Rate     Amount
1   Butter 500 g       4     Box    260.00   1,040.00
2.  Cashew W240 1kg    2     Kgs    780.00   1,560.00
    Butter 100 g       1     Box    60.00    60.00
Total                                        2,660.00
'''));
    expect(b.lines.map((l) => l.description), ['Butter 500 g', 'Cashew W240 1kg', 'Butter 100 g']);
  });

  test('cash memo without GSTIN: seller name and phone; no GST → lines at 0%', () {
    // Layout of a real cash memo (names and numbers made up).
    final b = readBill(page('''
Sharda Dry Fruits Co
Address: Shop No.4, Ganga Complex
Malad West
Mumbai, Ph. no.: 9800012345
Cash Memo
Bill To                                Invoice Details
Nisarga Foods                          Invoice No.: 5521
Room no.2, Ram Nagar                   Date: 01-11-2026
Contact No.: 9123400000
1  Product               Quantity  Unit  Price/ unit    Amount
1  Almond ND             10        KGS   ₹ 1,100.00     ₹ 11,000.00
2  Cashew Premium (W240) 10        KGS   ₹ 1,050.00     ₹ 10,500.00
Total                    20                             ₹ 21,500.00
Invoice Amount In Words                  Sub Total      ₹ 21,500.00
                                         Total          ₹ 21,500.00
'''));
    expect(b.sellerGstin, isNull);
    expect(b.sellerName, 'Sharda Dry Fruits Co');
    expect(b.sellerPhone, '9800012345'); // not the buyer's contact number
    expect((b.billNo, b.date, b.total), ('5521', DateTime(2026, 11, 1), di(21500)));
    expect(b.chargesGst, isFalse);
    expect([for (final l in b.lines) (l.description, l.qty, l.unit, l.rate, l.amount, l.gstRate)], [
      ('Almond ND', di(10), 'kg', di(1100), di(11000), zero),
      ('Cashew Premium (W240)', di(10), 'kg', di(1050), di(10500), zero),
    ]);
    expect(b.checks.where((c) => c.state == CheckState.fail), isEmpty, reason: '${b.checks}');
  });

  test('complete and score: a fully checked reading beats a partial one', () {
    final good = readBill(page('''
Description      Qty    Rate     Amount
Maida            10     1500     15,000.00
Total                            15,000.00
'''));
    final partial = readBill(page('''
Description      Qty    Rate     Amount
Maida            10     1500     14,000.00
Total                            15,000.00
'''));
    expect(good.isComplete, isTrue);
    expect(partial.isComplete, isFalse);
    expect(good.score, greaterThan(partial.score));
    expect(readBill(const []).isComplete, isFalse);
  });

  test('blank page', () {
    final b = readBill(const []);
    expect(b.isEmpty, isTrue);
    expect(b.checks.single.state, CheckState.fail);
  });

  test('a bill with no GST is recognised; unreadable tax on a GST bill is not', () {
    ReadLine line(String amt, {String? gst}) =>
        ReadLine(description: 'Kaju', unit: 'kg', amount: d(amt), gstRate: gst == null ? null : d(gst));
    // Cash memo, no GSTIN: tax-free.
    expect(ReadBill(lines: [line('800'), line('200')], total: di(1000)).chargesNoGst, isTrue);
    // GSTIN printed, lines add up to the total: tax-free (composition / bill of supply).
    expect(ReadBill(sellerGstin: '27AAAAA0000A1Z5', lines: [line('800'), line('200')], total: di(1000)).chargesNoGst, isTrue);
    // GSTIN printed, total is more than the lines: tax there but unread → not tax-free.
    expect(ReadBill(sellerGstin: '27AAAAA0000A1Z5', lines: [line('800'), line('200')], total: di(1050)).chargesNoGst, isFalse);
    // GSTIN printed, no total read: unsure → not tax-free.
    expect(ReadBill(sellerGstin: '27AAAAA0000A1Z5', lines: [line('800')]).chargesNoGst, isFalse);
    // Any rate or tax amount → GST bill.
    expect(ReadBill(lines: [line('800', gst: '5')], total: di(840)).chargesNoGst, isFalse);
    expect(ReadBill(lines: [line('800')], cgst: di(20), sgst: di(20), total: di(840)).chargesNoGst, isFalse);
  });
}
