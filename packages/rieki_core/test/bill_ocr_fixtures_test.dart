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
  // Anonymised from two real WhatsApp photos (2026-11-09): names, GSTINs,
  // PAN and bank details replaced; word positions exactly as the phone read
  // them. Tally layout with "30- 0 KG" quantities, two rate columns (incl.
  // and excl. tax), a Gross Amt column, the seller's GSTIN unreadable and the
  // buyer's GSTIN in the "Consignee"/"Buyer" box.
  final buyer = '27AABCD1234E1Z${gstinCheckChar('27AABCD1234E1Z')}';
  test('Tally photo: "30- 0 KG", two rate columns, gross amount, total in words', () {
    final b = readBill(ocr('''
Tax@389 Invoice@419 (ORIGINAL@601 FOR@664 RECIPIENT)@691
Tax@404 Invoice@424
SHREE@96 Dated@621
64,@114 APMCROTS@130 Invoice@477 No@516 Way@553 Bil@583 No@599
ASE1.@119 sECTOR@166 10,@229 ADI26-277121@476 5-Nov-26@622
FSSAL@95 N@165 1151701700o020@186 Delivery@477 Note@521
Reference@477 No,@532 &@553 Date@565 Broker@619 Name@662
GSTININ@96 ABEmait@192 Com@293 RAMESH@624 KUMAR@667 SHAH@731
State@104 Name@138 Matharashtra,@183 Cdo@265 27@308 Buyer's@478 Order@517 No@551 Dated@624
Consignee@97 (Ship@161 to)@193
DEMO@97 FOODS@141 PVT@193 LTD@223 Dispatch@478 Doc@526 No.@550 Delivery@625 Note@669 Date@698
PLOT@98 NO@138 1@171 AB@181 INDUSTRIAL@247 ESTATE,@330
HINDUSTAN@99 NAKA@169 CHARKOP,@204 KANDIVALI@267 (E),@327 MUMBAI@347 Dispatched@479 through@539 Destination@621
FSSAI@106 NO@147 11512008002212@176
GSTINuIN@103 27AABCD1Z34E12Z@210
Maharashtra@218 Code@292 :@327 27@334
DEMO@101 FOODS@144 PVT@195 LTp@224
PLOT@107 NO@145 ADO@188
INDUSTRIAL@249 ESTATE,@330
HINDUSTAN@100 NAKA@170 CHARKOP.@206 KANDIVALLIEL@268 MUMBAI@349
FSSAI@105 NO:@149 11512008002212@175
GSTINUIN@100 :@204 $buyer@210
State@100 Name@136 Maharashtra,@207 Code:27@293
SI@107 Description@124 of@177 Goods@195 HSN@233 SAC@257 LOT@288 No@315 Quantity@344 Rate@416 Rate@468 per@517 Gross@556 Disc@606 Disc@647 Amount@715
No@97 (nc@398 of@420 Tax)@430 Amt@556 Amt@651
1@103 ALMOND@116 08021200@218 30-@340 0@364 KG@374 997.50@414 950.00@472 KG@515 28,500.00@541 28,500.00@719
BADAM@117
1@129 BAG@138 TOUCH@169
2@99 ALMOND@113 O8021200@218 30-@340 0@363 KG@376 1,061.55@409 1,011.00@464 KG@518 30,330.00@544 0.00@670 30,330.00@722
BADAM@115
1@131 BAG@136 INDE@167
58,830@725 00@766
1.470.75@733
2.5%@250 @cGST@288
1,470.75@733
2.5%@245 sGST@299 0.50@761
ROUNDING@229 OFF@308
61,772.00@739
Total@177 60-@343 0@368 KG@379 E.@763 &0.E@778
Amount@80 Chargeable@124 (in@185 words)@205
INR@77 Sixty@112 One@152 Thousand@184 Seven@259 Hundred@305 Seventy@367 Two@424 Only@455
HSN/SAC@236 Taxable@461 CGST@557 sGST/UTGST@649 Total@769
Value@468 Rate@533 Amount@573 Rate@645 Amount@690 Tax@750 Amount@775
58,830.002.50%@465 1,470.75@584 2.50%@642 1,470.75@700 2,941.50@772
Total@419 58,830.00@460 1,470.75@581
ords)@162 INR@211 TWo@239 Thousand@273 Nine@347 Hundred@382 Forty@444 One@481 and@513 Fifty@542 paise@576 Only@618
AN@162 ABCFS1234K@237
Outstanding@203 Details@283
:5,74,875.00@227 Dr@317 Company's@458 Bank@524 Details@557
61,772.00@251 Dr@313 Bank@458 Name@489 DEMO@575 BANK@615
'''));
    expect(rows(b), [(di(30), di(950), di(28500)), (di(30), di(1011), di(30330))], reason: '${b.lines}');
    expect(b.lines.every((l) => l.arithmeticOk && l.discount == null && l.unit == 'kg'), isTrue, reason: '${b.lines}');
    expect(b.lines.map((l) => l.description), ['ALMOND BADAM 1 BAG TOUCH', 'ALMOND BADAM 1 BAG INDE']);
    // The only readable GSTIN is the buyer's (in the Consignee/Buyer box):
    // it must never become the supplier's.
    expect(b.sellerGstin, isNull);
    expect(b.sellerPan, 'ABCFS1234K');
    expect(b.date, DateTime(2026, 11, 5));
    expect(b.total, di(61772));
    expect((b.cgst, b.sgst, b.roundOff), (d('1470.75'), d('1470.75'), d('0.50')));
    expect(fails(b), isEmpty, reason: '${b.checks}');
  });

  test('photo: rate "1.275 09" (comma and point misread), size in the name, total from words', () {
    final b = readBill(ocr('''
NAME@356
TAX@383 INVOICE@420 Dafed@642
G-NOV-26@643
26-27/11786@446 ModefTerms@642 of@724 Psymert@740
SALES@108 Dellverg@446 Note@497
MUMBAL@74 400074@133 Reference@445 io@511 &@536 Date@549
GSTINLUIN@77 27ABCode27@153
Buyer@66 (B@101 o@134 Destination@646
Demo@64 Foods@98 Pvt@144 Ltd.@170 Dispatched@446 through@518
Mumba@64 27AABCD1Z34E@195 1@307 2ZZ@314
Description@186 of@256 Goods@272 HSN/SAC@459 Quantity@549 Rate@638 Arnount@771
S@53
1@68 Chocolate@73 Coated@146 Cashew@201 CDF@263 CA@304 10@336 Kg@357 18062000@450 7.00@552 Kg@588 1.275@640 09@679 Kg@715 8,925.63@795
CGST@399 223.14@811
SGST@400 223.14@811
ROUND@348 OFF@410 0.09@830
Total@412 7.00@564 Kg@602 9,372.00@805
hount@27 Chargeable@69 (in@148 words)@168 E&OE@825
upees@20 Nine@76 Thousand@118 Three@202 Hundred@253 Seventy@327 Two@396 Only@435
Taxable@391 CGST@528 SGSTUTGST@663 Total@824
Value@400 Rate@483 Amount@553 Rate@645 Amount@715 Tax@801 Amount@830
8,9256@404 563250%@442 223.14@586 250%@643 223.@741 14@772 44628@841
Total:@323 8,925.63@405 223.14@579 223.14@741 446@848 28@874
Tax@5 Amount@36 (in@91 words)@110 Rupeos@183 Four@249 Hundred@292 Forty@368 Six@414 and@444 Twenty@478 Elght@542 paise@590 Only@638
Companys@11 PAN@89 AAKFRO980Q@220
'''));
    expect(rows(b), [(di(7), d('1275.09'), d('8925.63'))], reason: '${b.lines}');
    expect(b.lines.single.description, 'Chocolate Coated Cashew CDF CA 10 Kg');
    expect(b.lines.single.unit, 'kg');
    expect(b.lines.single.arithmeticOk, isTrue);
    expect(b.sellerGstin, isNull);
    expect(b.sellerPan, 'AAKFR0980Q');
    expect(b.billNo, '26-27/11786');
    expect(b.date, DateTime(2026, 11, 6));
    expect(b.total, di(9372));
    expect((b.cgst, b.sgst), (d('223.14'), d('223.14')));
    expect(fails(b), isEmpty, reason: '${b.checks}');
  });

  test('amounts in words (Indian), with OCR slips', () {
    expect(parseAmountInWords('INR Sixty One Thousand Seven Hundred Seventy Two Only'), di(61772));
    expect(parseAmountInWords('Rupeos Four Hundred Forty Six and Twenty Elght paise Only'), d('446.28'));
    expect(parseAmountInWords('upees Nine Thousand Three Hundred Seventy Two Only'), di(9372));
    expect(parseAmountInWords('Rupees Two Lakh Five Thousand and Fifty Paise Only'), d('205000.50'));
    expect(parseAmountInWords('One Crore Twenty Lakhs Only'), di(12000000));
    expect(parseAmountInWords('Rupees One Hundred and Five Only'), di(105));
    expect(parseAmountInWords('We hereby certify that the goods are as described'), isNull);
    expect(parseAmountInWords('Total 58,830.00 Only'), isNull);
  });

  test('a tiny line amount needs a close match (1 × 10 is not 9)', () {
    final b = readBill(ocr('''
Item@100 Qty@500 Rate@600 Amount@700
Pins@100 1@500 10.00@600 9.00@700
'''));
    expect(b.lines.single.arithmeticOk, isFalse, reason: '${b.lines}');
  });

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
