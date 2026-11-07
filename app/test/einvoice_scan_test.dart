import 'dart:typed_data';
import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rieki/data/db.dart';
import 'package:rieki/data/stock_service.dart';
import 'package:rieki/data/store.dart';
import 'package:rieki/features/purchase/qr_scan.dart';
import 'package:rieki_core/rieki_core.dart';
import 'package:zxing2/qrcode.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

/// Renders [text] as a QR PNG (scale px per module, white quiet zone).
Uint8List qrPng(String text, {int scale = 6}) {
  final m = Encoder.encode(text, ErrorCorrectionLevel.m).matrix!;
  const quiet = 4;
  final size = (m.width + quiet * 2) * scale;
  final image = img.Image(width: size, height: size);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  for (var y = 0; y < m.height; y++) {
    for (var x = 0; x < m.width; x++) {
      if (m.get(x, y) == 1) {
        img.fillRect(
          image,
          x1: (x + quiet) * scale,
          y1: (y + quiet) * scale,
          x2: (x + quiet + 1) * scale - 1,
          y2: (y + quiet + 1) * scale - 1,
          color: img.ColorRgb8(0, 0, 0),
        );
      }
    }
  }
  return img.encodePng(image);
}

/// Owner's demo bill: Besan 25 kg × ₹110 + 5% GST = ₹2,887.50.
final demoQr = buildTestEInvoiceQr(
  sellerGstin: '27AAPFU0939F1ZV',
  buyerGstin: 'URP',
  docNo: 'DEMO/26-27/0001',
  docDate: '06/11/2026',
  totalValue: '2887.50',
  itemCount: 1,
  mainHsn: '1106',
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('QR image → decode → parse round trip (offline), and demo images for the owner', () {
    final png = qrPng(demoQr);
    final text = decodeQrFromBytes(png);
    expect(text, demoQr);
    final e = parseEInvoiceQr(text!);
    expect(e.totalValue, d('2887.50'));
    expect(e.docNo, 'DEMO/26-27/0001');

    // Save demo QR images for manual testing on the phone.
    Directory('test/screens').createSync(recursive: true);
    File('test/screens/demo_einvoice_qr.png').writeAsBytesSync(qrPng(demoQr, scale: 10));
    final credit = buildTestEInvoiceQr(
      sellerGstin: '27AAPFU0939F1ZV',
      buyerGstin: 'URP',
      docNo: 'CN/0007',
      docDate: '06/11/2026',
      totalValue: '525.00',
      itemCount: 1,
      docType: 'CRN',
    );
    File('test/screens/demo_credit_note_qr.png').writeAsBytesSync(qrPng(credit, scale: 10));
  });

  test('photo-like image: scaled, slightly blurred QR still decodes', () {
    final big = img.decodePng(qrPng(demoQr, scale: 12))!;
    final blurred = img.gaussianBlur(img.copyResize(big, width: 2400), radius: 2);
    expect(decodeQrFromBytes(img.encodeJpg(blurred, quality: 70)), demoQr);
  });

  group('purchase with e-invoice', () {
    late AppDatabase db;
    late RiekiStore store;
    late int besan, supplier;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.saveBusiness(
        BusinessesCompanion.insert(
          name: 'T',
          type: BusinessType.manufacturer,
          gstScheme: GstScheme.regular,
          stateCode: '27',
          packId: 'food',
        ),
      );
      besan = await db.saveItem(
        ItemsCompanion.insert(
          name: 'Besan',
          kind: ItemKind.purchased,
          stockUnit: 'kg',
          tracking: Tracking.batch,
          gstRate: di(5),
        ),
        const [],
      );
      supplier = await db.saveSupplier(
        SuppliersCompanion.insert(
          name: 'Demo Mill',
          gstin: const Value('27AAPFU0939F1ZV'),
          stateCode: const Value('27'),
        ),
      );
      store = RiekiStore(db);
      while (!store.ready) {
        await settle();
      }
    });

    tearDown(() async {
      store.dispose();
      await db.close();
    });

    PurchaseDraft demoDraft() {
      final dr = PurchaseDraft()
        ..supplierId = supplier
        ..billNo = 'DEMO/26-27/0001'
        ..date = DateTime(2026, 11, 6)
        ..eInvoice = parseEInvoiceQr(demoQr);
      dr.lines
        ..clear()
        ..add(
          PurchaseLineDraft()
            ..itemId = besan
            ..qty = di(25)
            ..unit = 'kg'
            ..rate = di(110)
            ..gstRate = di(5),
        );
      return dr;
    }

    test('entered bill matches the QR total; IRN is saved', () async {
      final dr = demoDraft();
      expect(compareTotals(store.stock.preview(dr)!.payable, dr.eInvoice!.totalValue!), TotalMatch.exact);
      await store.stock.postPurchase(dr);
      await settle();
      expect(store.purchaseBills.single.irn, dr.eInvoice!.irn);
      expect(store.purchaseBills.single.eInvoiceTotal, d('2887.50'));
    });

    test('wrong rate → mismatch is detected', () {
      final dr = demoDraft()..lines.single.rate = di(100);
      expect(compareTotals(store.stock.preview(dr)!.payable, dr.eInvoice!.totalValue!), TotalMatch.mismatch);
    });

    test('duplicate: same IRN, or same supplier + bill no.', () async {
      await store.stock.postPurchase(demoDraft());
      await settle();
      expect(store.stock.findDuplicate(demoDraft()), isNotNull);
      final byNo = PurchaseDraft()
        ..supplierId = supplier
        ..billNo = ' demo/26-27/0001 ';
      expect(store.stock.findDuplicate(byNo), isNotNull);
      final other = PurchaseDraft()
        ..supplierId = supplier
        ..billNo = 'OTHER-1';
      expect(store.stock.findDuplicate(other), isNull);
    });

    test('repeat last bill copies items and last rates', () async {
      await store.stock.postPurchase(demoDraft());
      await settle();
      final lines = store.stock.repeatLastBill(supplier, DateTime(2026, 11, 20));
      expect(lines.single.itemId, besan);
      expect(lines.single.rate, di(110));
      expect(lines.single.qty, di(25));
    });
  });
}
