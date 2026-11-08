import 'package:rieki_core/rieki_core.dart';
import 'package:test/test.dart';

/// Real ML Kit output captured on the owner's phone (Pixel, 2026-11-08) from
/// the sample bills — "text@left" per word, one printed line per row. The
/// glued cells ("Nos2,100.00", "380.003,800.00") are exactly as OCR gave them.
List<BillWord> ocr(String dump) {
  final out = <BillWord>[];
  final rows = dump.trim().split('\n');
  for (var r = 0; r < rows.length; r++) {
    for (final tok in rows[r].trim().split(' ')) {
      final at = tok.lastIndexOf('@');
      final text = tok.substring(0, at);
      final left = int.parse(tok.substring(at + 1));
      out.add(BillWord(text, left: left, right: left + text.length * 13, top: r * 34, bottom: r * 34 + 24));
    }
  }
  return out;
}

typedef Row = (Rational, Rational, Rational);
List<Row> rows(ReadBill b) => [for (final l in b.lines) (l.qty ?? di(-1), l.rate ?? di(-1), l.amount ?? di(-1))];
List<BillCheck> fails(ReadBill b) => b.checks.where((c) => c.state == CheckState.fail).toList();

void main() {
  test('splitting glued cells', () {
    List<String> split(String s) => splitGlued(BillWord(s, left: 0, right: s.length * 10, top: 0, bottom: 10)).map((w) => w.text).toList();
    expect(split('Nos2,100.00'), ['Nos', '2,100.00']);
    expect(split('5%8,232.00'), ['5%', '8,232.00']);
    expect(split('5%|1,000.00'), ['5%', '1,000.00']);
    expect(split('380.003,800.00'), ['380.00', '3,800.00']);
    expect(split('kg600.001.,200.00'), ['kg', '600.00', '1,200.00']);
    expect(split('5\\520.002,600.00'), ['5', '520.00', '2,600.00']);
    expect(split('2x'), ['2', 'x']);
    expect(split('HSNQty'), ['HSN', 'Qty']);
    // Not split: codes, dates, plain amounts, words, an amount with dots for commas.
    for (final s in ['19.200.00', '1.23.456.50', 'C2291', '05/2027', '1,470.00', '15L', 'KT-240', 'SFM/1042/26-27', 'Paneer', '27AACFD4321K1ZM']) {
      expect(split(s), [s]);
    }
  });

  test('distributor bill (IGST, discount, glued cells)', () {
    final b = readBill(ocr('''
KUMAR@90 TRADERS@282
Wholesale@86 Grocery,@268 Surat@419
GSTIN:@108 24AAAPK5678B1ZZ@247
Invoice@89 No@214 :@272 KT-240@292 Date:@1464 06/11/2026@1550
Bill@106 To:@153 Nisarga@210 Foods,@347 Pune@469 GSTIN:@574 27ABCDE1234F1ZO@706
Sr@96 Item@163 Name@228 HSNQty@1087 Unit@1232 Rate@1341 Disc%@1419 GST%@1531 Amount@1621
Refined@164 Oil@265 15L@308 1512@1079 4@1200 Nos2,100.00@1234 2%@1458 5%8,232.00@1560
2@95 Salt@163 1kg@219 2501@1077 50@1172 Pkt@1222 20.00@1330 5%|1,000.00@1560
3@96 Tea@163 Dust@218 1kg@283 0902@1077 6@1187 Kgs@1222 245.00@1315 18%1,470.00@1549
Taxable@1070 Value@1174 10,702.00@1604
IGST@1073 726.20@1641
Round@1072 Off@1159 (-)0.20@1645
Grand@1071 Total@1154 11,428.00@1604
'''));
    expect(rows(b), [(di(4), di(2100), di(8232)), (di(50), di(20), di(1000)), (di(6), di(245), di(1470))], reason: '${b.lines}');
    expect([for (final l in b.lines) l.gstRate], [di(5), di(5), di(18)]);
    expect(b.lines.map((l) => l.hsn), ['1512', '2501', '0902']);
    expect((b.billNo, b.date, b.total), ('KT-240', DateTime(2026, 11, 6), di(11428)));
    expect(fails(b), isEmpty, reason: '${b.checks}');
  });

  test('kirana cash memo ("kg600.001.,200.00")', () {
    final b = readBill(ocr('''
Ganesh@419 Kirana@590 Stores@733
CASH@530 MEMO@642
Bill@88 No.@147 77@213 Date:@918 12.10.2026@1016
Particulars@96 Qty@914 Rate@1018 Amount@1084
Besan@95 5@908 kg@932 90.00@994 450.00@1103
Ghee@95 2@908 kg600.001.,200.00@931
Jaggery@84 3@907 kg@930 60.00@994 180.00@1106
Total@533 1,830.00@1083
'''));
    expect(rows(b), [(di(5), di(90), di(450)), (di(2), di(600), di(1200)), (di(3), di(60), di(180))], reason: '${b.lines}');
    expect(b.lines.map((l) => l.description), ['Besan', 'Ghee', 'Jaggery']);
    expect((b.billNo, b.date, b.total), ('77', DateTime(2026, 10, 12), di(1830)));
    expect(fails(b), isEmpty, reason: '${b.checks}');
  });

  test('batch + expiry columns ("380.003,800.00", "5\\520.00")', () {
    final b = readBill(ocr(r'''
DELIGHT@89 DISTRIBUTORS@303
GSTIN/UIN:@87 27AACFD4321K1ZM@292
Tax@86 Invoice@160 Inv@307 No.@365 DD/889@433 Dated@588 21-Oct-2026@694
SI@96 Product@163 Batch@1230 Exp@1322 Qty@1452 Rate@1554 Amount@1621
1@97 Cocoa@163 Powder@251 1kg@352 C2291@1230 05/2027@1323 10@1468 380.003,800.00@1505
2@95 Choco@162 Chips@249 1kg@328 CH118@1242 03/2027@1341 5\520.002,600.00@1482
Sub@1071 Total@1126 6,400.00@1618
CGST@1070 9%@1154 576.00@1641
SGST@1072 9%@1154 576.00@1640
Total@1070 Amount@1139 7,552.00@1618
'''));
    expect(rows(b), [(di(10), di(380), di(3800)), (di(5), di(520), di(2600))], reason: '${b.lines}');
    expect(b.lines.map((l) => l.description), ['Cocoa Powder 1kg', 'Choco Chips 1kg']);
    expect((b.billNo, b.date, b.total), ('DD/889', DateTime(2026, 10, 21), di(7552)));
    expect(b.lines.first.gstRate, di(18));
    expect(fails(b), isEmpty, reason: '${b.checks}');
  });

  test('thermal receipt ("2x")', () {
    final b = readBill(ocr('''
SAI@172 DAIRY@232
Bill@19 No:@58 3021@102
Date:@20 07/11/2026@84
Milk@19 1L@70
10@20 x@52 54.00@72 540.00@409
Paneer@19 1kg@105
2x@19 380.00@59 760.00@409
TOTAL@17 1,300.00@379
'''));
    expect(rows(b), [(di(10), di(54), di(540)), (di(2), di(380), di(760))], reason: '${b.lines}');
    expect(fails(b), isEmpty, reason: '${b.checks}');
  });

  test('photo: qty and rate run together ("10380.00") — split by arithmetic', () {
    final b = readBill(ocr(r'''
DELIGHT@137 DISTRIBUTORS@350
GSTIN/UIN:@136 27AACFD4321K1ZM@340
Tax@135 Invoice@208 Inv@354 No.@413 DD/889@480 Dated@636 21-Oct-2026@743
SI@147 Product@214 Batch@1280 Exp@1374 Qty@1501 Rate@1603 Amount@1671
1@149 Cocoa@213 Powder@301 1kg@402 C2291@1291 05/2027@1397 10380.00@1517 3,800.00@1643
2@147 Choco@214 Chips@301 1kg@381 CH11803/2027@1280 5@1545 520.00@1574 2,600.00@1660
Sub@1124 Total@1179 6,400.00@1669
CGST@1124 9%@1208 576.00@1694
SGST@1125 9%@1207 576.00@1694
Total@1124 Amount@1193 7,552.00@1671
'''));
    expect(rows(b), [(di(10), di(380), di(3800)), (di(5), di(520), di(2600))], reason: '${b.lines}');
    expect(fails(b), isEmpty, reason: '${b.checks}');
  });

  test('run-together digits with more than one possible split stay flagged', () {
    // 1 × 1100 = 11 × 100 = 1100: two answers → not guessed.
    final b = readBill(ocr('''
Description@10 Qty@300 Rate@400 Amount@600
Sugar@10 11100.00@300 1,100.00@600
'''));
    expect(b.lines.single.arithmeticOk, isFalse);
  });

  test('OCR-garbled numbers: candidates, used only when arithmetic confirms', () {
    expect(numberCandidates('864.0o'), [d('864.00')]);
    expect(numberCandidates('T79.50'), [d('779.50')]);
    expect(numberCandidates('2,800,66'), contains(d('2800.66')));
    expect(numberCandidates('2,70000'), contains(d('2700.00')));
    expect(numberCandidates('1,500.00'), [di(1500)]);
    expect(numberCandidates('Maida'), isEmpty);
    expect(numberCandidates('NOS'), isEmpty);
  });

  test('small WhatsApp-style photo: rows found by arithmetic with garbled digits; unsure rows flagged', () {
    // Same shape as a real 900-px photo of a Tally invoice (names made up):
    // headings unreadable, digits garbled, one rate misread (12.00 for 72.00).
    final b = readBill(ocr('''
TAX@395 INVOICE@425
Sutar@60 Traders@120
THSNISA@440 TGSTLGdaiiy@520 Riato@626 AmoT@763
Toned@40 Milk@100 1@150 LTR@165 12@562 PAC@579 12.00@640 PAC@680 864.0o@789
Fresh@40 Cream@100 12@562 NOS@579 225.00@630 NOS@680 2,70000@780
Paneer@40 Block@100 1kg@150 16@562 KGS@579 630.00@630 KGS@680 10,080.00@774
Dark@40 Choc@100 10@562 NOS@579 650@633 00@659 NOS@676 6,500.00@781
SGST@397 T79.50@795
CGST@397 779.50@796
Total@400 36,303.00@774
'''));
    final byName = {for (final l in b.lines) l.description.split(' ').first: l};
    expect((byName['Fresh']!.qty, byName['Fresh']!.rate, byName['Fresh']!.amount, byName['Fresh']!.arithmeticOk), (di(12), di(225), di(2700), true));
    expect((byName['Paneer']!.qty, byName['Paneer']!.rate, byName['Paneer']!.amount, byName['Paneer']!.arithmeticOk), (di(16), di(630), di(10080), true));
    expect((byName['Dark']!.qty, byName['Dark']!.rate, byName['Dark']!.amount, byName['Dark']!.arithmeticOk), (di(10), di(650), di(6500), true));
    // 12 × 12.00 ≠ 864: kept with amount ÷ qty and flagged, never passed as checked.
    final milk = byName['Toned']!;
    expect((milk.qty, milk.rate, milk.amount, milk.arithmeticOk), (di(12), di(72), di(864), false));
    expect((b.sgst, b.cgst, b.total), (d('779.5'), d('779.5'), di(36303)));
    expect(b.isComplete, isFalse); // a flagged line and lines missing vs the total
    expect(fails(b), isNotEmpty);
  });
}
