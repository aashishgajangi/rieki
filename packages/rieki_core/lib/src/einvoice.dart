import 'dart:convert';

import 'india.dart';
import 'num.dart';

/// GST e-invoice signed QR code (IRN QR), read fully offline.
///
/// The QR holds a signed token (JWT: header.payload.signature). Its payload
/// has a `data` field that is itself JSON with: SellerGstin, BuyerGstin,
/// DocNo, DocTyp (INV / CRN / DBN), DocDt (dd/MM/yyyy), TotInvVal, ItemCnt,
/// MainHsnCode, Irn, IrnDt.
///
/// NOTE: the government signature is NOT verified here (needs the NIC public
/// key). The data is cross-checked instead: GSTIN check digits, buyer GSTIN,
/// totals and item count against what the user enters.
class EInvoiceQr {
  final String sellerGstin;
  final String buyerGstin;
  final String docNo;
  final String docType;
  final DateTime? docDate;

  /// Exact invoice total, parsed from the original digits (never via double).
  final Rational? totalValue;
  final int? itemCount;
  final String mainHsn;
  final String irn;

  EInvoiceQr({
    required this.sellerGstin,
    required this.buyerGstin,
    required this.docNo,
    required this.docType,
    required this.docDate,
    required this.totalValue,
    required this.itemCount,
    required this.mainHsn,
    required this.irn,
  });

  bool get isCreditNote => docType.toUpperCase() == 'CRN';
  bool get isDebitNote => docType.toUpperCase() == 'DBN';

  /// Problems found in the QR data itself (empty = looks fine).
  List<String> get problems => [
    if (sellerGstin.isNotEmpty && validateGstin(sellerGstin) != null)
      'Seller GSTIN in the QR is not valid (${validateGstin(sellerGstin)})',
    if (buyerGstin.isNotEmpty && buyerGstin != 'URP' && validateGstin(buyerGstin) != null)
      'Buyer GSTIN in the QR is not valid',
    if (totalValue == null) 'Invoice total missing in the QR',
    if (docNo.isEmpty) 'Invoice number missing in the QR',
  ];
}

class EInvoiceQrError implements Exception {
  final String message;
  EInvoiceQrError(this.message);
  @override
  String toString() => message;
}

String _b64urlDecode(String s) {
  var t = s.replaceAll('-', '+').replaceAll('_', '/');
  while (t.length % 4 != 0) {
    t += '=';
  }
  return utf8.decode(base64.decode(t));
}

/// Reads a field's raw literal from JSON text, so numbers keep their exact
/// digits (e.g. "TotInvVal":12345.67 → "12345.67").
String? _rawField(String json, String key) {
  final m = RegExp('"$key"\\s*:\\s*("((?:[^"\\\\]|\\\\.)*)"|(-?[0-9]+(?:\\.[0-9]+)?(?:[eE][+-]?[0-9]+)?))').firstMatch(json);
  if (m == null) return null;
  return m.group(2) ?? m.group(3);
}

DateTime? _parseDate(String? s) {
  if (s == null) return null;
  final m = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(s.trim());
  if (m == null) return null;
  return DateTime(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
}

/// Parses the text inside an e-invoice QR. Accepts the signed token (JWT)
/// or plain JSON.
EInvoiceQr parseEInvoiceQr(String raw) {
  final text = raw.trim();
  String dataJson;
  if (text.startsWith('{')) {
    dataJson = text;
  } else {
    final parts = text.split('.');
    if (parts.length != 3) {
      throw EInvoiceQrError('This QR is not a GST e-invoice QR (it may be a UPI or product QR).');
    }
    String payload;
    try {
      payload = _b64urlDecode(parts[1]);
    } catch (_) {
      throw EInvoiceQrError('Could not read this QR. Try scanning again in better light.');
    }
    final dataStr = jsonDecode(payload) is Map ? (jsonDecode(payload) as Map)['data'] : null;
    dataJson = dataStr is String ? dataStr : payload;
  }
  if (!dataJson.contains('SellerGstin') && !dataJson.contains('DocNo')) {
    throw EInvoiceQrError('This QR is not a GST e-invoice QR.');
  }
  final total = _rawField(dataJson, 'TotInvVal');
  final count = _rawField(dataJson, 'ItemCnt');
  return EInvoiceQr(
    sellerGstin: (_rawField(dataJson, 'SellerGstin') ?? '').toUpperCase(),
    buyerGstin: (_rawField(dataJson, 'BuyerGstin') ?? '').toUpperCase(),
    docNo: _rawField(dataJson, 'DocNo') ?? '',
    docType: _rawField(dataJson, 'DocTyp') ?? 'INV',
    docDate: _parseDate(_rawField(dataJson, 'DocDt')),
    totalValue: total == null ? null : Rational.tryParse(total),
    itemCount: count == null ? null : int.tryParse(count),
    mainHsn: _rawField(dataJson, 'MainHsnCode') ?? '',
    irn: _rawField(dataJson, 'Irn') ?? '',
  );
}

/// Builds a QR text in the e-invoice format. Used for tests and the
/// in-app demo QR only — it has no real government signature.
String buildTestEInvoiceQr({
  required String sellerGstin,
  required String buyerGstin,
  required String docNo,
  required String docDate,
  required String totalValue,
  required int itemCount,
  String mainHsn = '1101',
  String docType = 'INV',
  String irn = 'TEST0000000000000000000000000000000000000000000000000000000000000',
}) {
  String enc(String s) => base64Url.encode(utf8.encode(s)).replaceAll('=', '');
  final data =
      '{"SellerGstin":"$sellerGstin","BuyerGstin":"$buyerGstin","DocNo":"$docNo","DocTyp":"$docType",'
      '"DocDt":"$docDate","TotInvVal":$totalValue,"ItemCnt":$itemCount,"MainHsnCode":"$mainHsn",'
      '"Irn":"$irn","IrnDt":"$docDate 10:00:00"}';
  final payload = jsonEncode({'data': data, 'iss': 'RIEKI TEST (not NIC)'});
  return '${enc('{"alg":"RS256","typ":"JWT"}')}.${enc(payload)}.${enc('test-signature')}';
}

/// Compares the bill entered by the user with the e-invoice total.
/// Differences under ₹1 are treated as round-off.
enum TotalMatch { exact, roundOff, mismatch }

TotalMatch compareTotals(Rational entered, Rational eInvoice) {
  final diff = (entered - eInvoice).abs();
  if (diff == zero) return TotalMatch.exact;
  if (diff < one) return TotalMatch.roundOff;
  return TotalMatch.mismatch;
}
