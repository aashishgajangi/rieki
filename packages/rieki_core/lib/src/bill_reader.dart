import 'india.dart' show gstinCheckChar;
import 'num.dart';
import 'units.dart';

/// Reads a purchase bill from words with their positions on the page —
/// from a PDF's text layer or from on-device OCR of a photo (docs R21).
///
/// Everything it finds is a *suggestion*: the owner reviews every field
/// before the bill is posted. It never guesses silently: each line carries
/// its arithmetic check and the bill carries total cross-checks.

/// A word on a page. Coordinates are integers in any unit (the caller
/// scales, e.g. 1/10 pt for PDF, pixels for photos); y grows downwards.
class BillWord {
  final String text;
  final int page;
  final int left, top, right, bottom;
  const BillWord(this.text, {this.page = 0, required this.left, required this.top, required this.right, required this.bottom});
  int get cx => (left + right) ~/ 2;
  int get cy => (top + bottom) ~/ 2;
  int get height => bottom - top;
  @override
  String toString() => text;
}

class BillLine {
  final int page;
  final List<BillWord> words; // left → right
  BillLine(this.page, this.words);
  int get top => words.map((w) => w.top).reduce((a, b) => a < b ? a : b);
  int get bottom => words.map((w) => w.bottom).reduce((a, b) => a > b ? a : b);
  int get cy => (top + bottom) ~/ 2;
  String get text => words.map((w) => w.text).join(' ');
  @override
  String toString() => text;
}

class ReadLine {
  final String description;
  final String hsn;
  final Rational? qty;
  final String unit; // as printed ("Kgs", "Bag"); empty if none
  final Rational? rate;
  final Rational? discount; // ₹ off the line, when printed
  final Rational? gstRate;
  final Rational? amount; // value before GST
  /// qty × rate − discount = amount (within ₹1)
  final bool arithmeticOk;
  const ReadLine({
    required this.description,
    this.hsn = '',
    this.qty,
    this.unit = '',
    this.rate,
    this.discount,
    this.gstRate,
    this.amount,
    this.arithmeticOk = false,
  });
  @override
  String toString() => '$description | $hsn | $qty $unit × $rate − $discount = $amount @ $gstRate% ${arithmeticOk ? 'ok' : '??'}';
}

enum CheckState { ok, warn, fail }

class BillCheck {
  final String label;
  final CheckState state;
  const BillCheck(this.label, this.state);
  @override
  String toString() => '${state.name}: $label';
}

class ReadBill {
  final String? sellerGstin;
  final String? buyerGstin;
  final String? sellerName;

  /// Seller's phone (from the seller's block, above "Bill to"/buyer).
  final String? sellerPhone;

  /// Seller's PAN (printed as "PAN" / "Company's PAN"). A GSTIN contains
  /// the PAN, so a known supplier can be found by it when the GSTIN itself
  /// is unreadable.
  final String? sellerPan;
  final String billNo;
  final DateTime? date;
  final Rational? taxable;
  final Rational? cgst, sgst, igst;
  final Rational? roundOff;
  final Rational? total;
  final List<ReadLine> lines;
  final List<BillCheck> checks;
  const ReadBill({
    this.sellerGstin,
    this.buyerGstin,
    this.sellerName,
    this.sellerPhone,
    this.sellerPan,
    this.billNo = '',
    this.date,
    this.taxable,
    this.cgst,
    this.sgst,
    this.igst,
    this.roundOff,
    this.total,
    this.lines = const [],
    this.checks = const [],
  });
  /// True when the bill charges GST (some CGST/SGST/IGST amount).
  bool get chargesGst => [cgst, sgst, igst].any((v) => v != null && v != zero);

  /// No GST at all on this bill (cash memo, unregistered or composition
  /// seller): no tax amount and no line rate read, and the line amounts
  /// add up to the total by themselves (within ₹1 rounding) — or, with no
  /// seller GSTIN, nothing to compare. A GST bill whose tax could not be
  /// read is not taken as tax-free.
  bool get chargesNoGst {
    if (chargesGst || lines.any((l) => l.gstRate != null && l.gstRate! > zero)) return false;
    final amounts = [for (final l in lines) l.amount];
    final comparable = total != null && amounts.isNotEmpty && amounts.every((a) => a != null);
    if (!comparable) return sellerGstin == null && lines.isNotEmpty;
    final sum = amounts.fold<Rational>(zero, (a, b) => a + b!) + (roundOff ?? zero);
    return (sum - total!).abs() <= one;
  }
  /// The same reading with notes added first (e.g. about photo quality).
  ReadBill withNotes(List<BillCheck> notes) => ReadBill(
    sellerGstin: sellerGstin,
    buyerGstin: buyerGstin,
    sellerName: sellerName,
    sellerPhone: sellerPhone,
    sellerPan: sellerPan,
    billNo: billNo,
    date: date,
    taxable: taxable,
    cgst: cgst,
    sgst: sgst,
    igst: igst,
    roundOff: roundOff,
    total: total,
    lines: lines,
    checks: [...notes, ...checks],
  );

  /// Fully checked: item lines found, every line adds up, a total found
  /// and every cross-check passed.
  bool get isComplete =>
      lines.isNotEmpty &&
      lines.every((l) => l.arithmeticOk) &&
      total != null &&
      checks.every((c) => c.state != CheckState.fail);

  /// How much of the bill was read and verified — to pick the best of
  /// several readings of the same photo (docs R21).
  int get score =>
      lines.where((l) => l.arithmeticOk).length * 10 -
      lines.where((l) => !l.arithmeticOk).length * 4 +
      checks.where((c) => c.state == CheckState.ok).length * 6 -
      checks.where((c) => c.state == CheckState.fail).length * 8 +
      (sellerGstin != null ? 4 : 0) +
      (billNo.isNotEmpty ? 2 : 0) +
      (date != null ? 2 : 0) +
      (total != null ? 3 : 0);

  bool get isEmpty => sellerGstin == null && billNo.isEmpty && total == null && lines.isEmpty;
}

// ---------------------------------------------------------------- lines

/// Groups words into text lines. Works left to right: a word joins the
/// line whose last word sits at about the same height (within half the
/// page's typical text height), so slightly tilted or keystoned photos still
/// give whole rows; boxes much taller than usual (OCR merging two rows) only
/// count by their centre. Sorted top → bottom, left → right.
List<BillLine> groupLines(List<BillWord> words) {
  final all = [
    for (final w0 in words)
      for (final w in splitGlued(w0))
        if (_clean(w.text) case final t when t.isNotEmpty)
          t == w.text ? w : BillWord(t, page: w.page, left: w.left, top: w.top, right: w.right, bottom: w.bottom),
  ];
  final lines = <BillLine>[];
  for (final page in {for (final w in all) w.page}.toList()..sort()) {
    final ws = all.where((w) => w.page == page).toList();
    final heights = [for (final w in ws) w.height]..sort();
    final h = heights.isEmpty ? 1 : (heights[heights.length ~/ 2] > 0 ? heights[heights.length ~/ 2] : 1);
    ws.sort((a, b) => a.left != b.left ? a.left.compareTo(b.left) : a.cy.compareTo(b.cy));
    final pageLines = <BillLine>[];
    final lastCy = <BillLine, int>{};
    for (final w in ws) {
      BillLine? best;
      var bestD = 1 << 30;
      for (final l in pageLines) {
        final dist = (lastCy[l]! - w.cy).abs();
        // Within a line each word lies to the right of the one before.
        if (dist * 2 <= h && dist < bestD && l.words.last.cx < w.cx) {
          best = l;
          bestD = dist;
        }
      }
      if (best == null) {
        best = BillLine(page, [w]);
        pageLines.add(best);
      } else {
        best.words.add(w);
      }
      lastCy[best] = w.cy;
    }
    int midY(BillLine l) {
      final ys = [for (final w in l.words) w.cy]..sort();
      return ys[ys.length ~/ 2];
    }

    pageLines.sort((a, b) => midY(a).compareTo(midY(b)));
    lines.addAll(pageLines);
  }
  return lines;
}

/// Splits a printed line into blocks of words separated by wide gaps
/// (more than twice the text height), e.g. a name on the left and
/// "Invoice No." on the right.
List<List<BillWord>> segments(BillLine l) {
  final out = <List<BillWord>>[[l.words.first]];
  for (var i = 1; i < l.words.length; i++) {
    final gap = l.words[i].left - l.words[i - 1].right;
    final h = l.words[i].height > 0 ? l.words[i].height : 1;
    if (gap > h * 2) {
      out.add([l.words[i]]);
    } else {
      out.last.add(l.words[i]);
    }
  }
  return out;
}

final _headerWords = [
  'description', 'particulars', 'item', 'product', 'hsn/sac', 'hsn', 'sac', 'quantity', 'qty', 'unit', 'uom', 'per',
  'rate', 'price', 'disc%', 'disc', 'gst%', 'gst', 'amount', 'value', 'batch', 'exp', 'mrp', 'name',
];

/// OCR glues neighbouring table cells into one word when they are close:
/// "Nos2,100.00", "5%8,232.00", "380.003,800.00", "kg600.00", "5\\520.00",
/// "2x", "HSNQty". Splits them; each part gets its share of the box.
List<BillWord> splitGlued(BillWord w) {
  var t = w.text.replaceAll('.,', ',').replaceAll(',.', ',');
  final cuts = <int>{};
  void cutAll(RegExp re, {int offset = 0}) {
    for (final m in re.allMatches(t)) {
      final at = m.start + offset;
      if (at > 0 && at < t.length) cuts.add(at);
    }
  }

  cutAll(RegExp(r'[|\\¦]')); // borders inside a word (removed below)
  cutAll(RegExp(r'%(?=[\d(])'), offset: 1); // "5%8,232.00"
  // "380.003,800.00": both pieces must look like amounts with paise, so a
  // date such as "12.10.2026" is never cut.
  final two = RegExp(r'^([A-Za-z]*)([\d,]*\d\.\d{2})(\d[\d,]*\.\d{2})$').firstMatch(t);
  // Not when the whole word is already one amount ("19.200.00" = 19,200).
  if (two != null && parseAmount(t.substring(two.group(1)!.length)) == null) {
    if (two.group(1)!.isNotEmpty) cuts.add(two.group(1)!.length);
    cuts.add(two.group(1)!.length + two.group(2)!.length);
  }
  cutAll(RegExp(r'(?<=^[A-Za-z]{2,})(?=\d[\d,]*\.\d{2}$)')); // "Nos2,100.00", "kg600.00"
  cutAll(RegExp(r'(?<=^\d+)(?=[xX×]$)')); // "2x"
  cutAll(RegExp(r'(?<=^\d+)(?=[xX×]\d)')); // "2x380.00"
  cutAll(RegExp(r'(?<=^[xX×])(?=\d)')); // "x54.00"
  // Two heading words run together: "HSNQty".
  final lower = t.toLowerCase();
  if (!_headerWords.contains(lower)) {
    for (final a in _headerWords) {
      if (lower.startsWith(a) && lower.length > a.length && _headerWords.contains(lower.substring(a.length))) {
        cuts.add(a.length);
        break;
      }
    }
  }
  if (cuts.isEmpty && t == w.text) return [w];
  final points = [0, ...(cuts.toList()..sort()), t.length];
  final out = <BillWord>[];
  final per = t.isEmpty ? 0 : (w.right - w.left) / t.length;
  for (var i = 0; i + 1 < points.length; i++) {
    final part = t.substring(points[i], points[i + 1]).replaceAll(RegExp(r'[|\\¦]'), '');
    if (part.isEmpty) continue;
    out.add(
      BillWord(
        part,
        page: w.page,
        left: w.left + (points[i] * per).round(),
        right: w.left + (points[i + 1] * per).round(),
        top: w.top,
        bottom: w.bottom,
      ),
    );
  }
  // A piece may itself be glued ("kg600.00" from "kg600.001,200.00").
  return out.length > 1 ? [for (final o in out) ...splitGlued(o)] : out;
}

/// Table borders read by OCR as "|", "[" or "]" at the ends of words.
String _clean(String s) => s.trim().replaceAll(RegExp(r'^[|\[\]¦]+|[|\[\]¦]+$'), '');

// -------------------------------------------------------------- numbers

/// An amount as printed on Indian bills: "1,23,456.50", "₹40", "Rs. 40/-",
/// "(-)0.40", "-0.40", "12.50 Cr" (not negative). Null if not a number.
Rational? parseAmount(String text) {
  var s = text.trim();
  if (s.isEmpty) return null;
  var neg = false;
  if (s.startsWith('(-)')) {
    neg = true;
    s = s.substring(3);
  } else if (s.startsWith('(') && s.endsWith(')')) {
    neg = true;
    s = s.substring(1, s.length - 1);
  }
  s = s.replaceAll(RegExp(r'^(₹|rs\.?|inr)', caseSensitive: false), '').replaceAll('/-', '').trim();
  // OCR reads commas as dots: "19.200.00" → 19200.00 (several dots, the
  // last one followed by exactly two digits).
  // The group before the decimals must have 3 digits, so dates such as
  // "05.10.26" are never read as numbers.
  if (RegExp(r'^\d{1,2}(\.\d{2})*\.\d{3}\.\d{2}$|^\d{1,3}(\.\d{3})+\.\d{2}$').hasMatch(s)) {
    final last = s.lastIndexOf('.');
    s = '${s.substring(0, last).replaceAll('.', '')}${s.substring(last)}';
  }
  if (s.startsWith('-')) {
    neg = !neg;
    s = s.substring(1);
  } else if (s.startsWith('+')) {
    s = s.substring(1);
  }
  // Plain, Indian (1,23,456) or Western (123,456) grouping.
  if (!RegExp(r'^\d+(\.\d+)?$|^\.\d+$|^\d{1,2}(,\d{2})*,\d{3}(\.\d+)?$|^\d{1,3}(,\d{3})+(\.\d+)?$').hasMatch(s)) return null;
  s = s.replaceAll(',', '');
  if (s.startsWith('.')) s = '0$s';
  final v = d(s);
  return neg ? -v : v;
}

const _ocrDigit = {'o': '0', 'O': '0', 'D': '0', 'Q': '0', 'l': '1', 'I': '1', 'i': '1', '|': '1', 'T': '7', 'S': '5', 'B': '8', 'Z': '2'};

/// Readings of a number OCR may have garbled, best first: as printed;
/// letters that look like digits ("864.0o", "T79.50"); a comma for the
/// decimal point ("2,800,66"); a lost decimal point ("2,70000" →
/// 2,700.00). Only for arithmetic checks — a guess is never used unless
/// qty × rate = amount confirms it (docs R21).
List<Rational> numberCandidates(String token) {
  var t = token.trim().replaceAll(RegExp(r'[:;]+$'), '');
  if (t.endsWith('.')) t = t.substring(0, t.length - 1);
  final out = <Rational>[];
  void add(String s) {
    final v = parseAmount(s);
    if (v != null && !out.contains(v)) out.add(v);
  }

  add(t);
  final digits = t.replaceAll(RegExp(r'[^0-9]'), '').length;
  final letters = t.replaceAll(RegExp(r'[0-9.,]'), '').length;
  var fixedT = t;
  if (digits >= 2 && letters > 0 && letters * 2 <= digits) {
    fixedT = t.split('').map((c) => _ocrDigit[c] ?? c).join();
    add(fixedT);
  }
  // "2,800,66" → 2,800.66
  final commaDec = RegExp(r'^(\d{1,3}(?:,\d{2,3})*),(\d{2})$').firstMatch(fixedT);
  if (commaDec != null) add('${commaDec.group(1)}.${commaDec.group(2)}');
  // "2,70000" / "270000" with the decimal point lost → 2,700.00
  final lost = RegExp(r'^(\d{1,3}(?:,\d{2,3})*,\d{3})(\d{2})$|^(\d{1,3},\d{3})(\d{2})$').firstMatch(fixedT);
  if (lost != null) add('${lost.group(1) ?? lost.group(3)}.${lost.group(2) ?? lost.group(4)}');
  return out;
}

/// "18%", "18.00 %", "@18%" → 18.
Rational? parsePercent(String text) {
  final m = RegExp(r'^@?\s*(\d{1,2}(?:\.\d+)?)\s*%$').firstMatch(text.trim());
  return m == null ? null : d(m.group(1)!);
}

const _months = {
  'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
  'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
};

/// Indian bill dates are day first: 05/10/2026, 5-10-26, 05.10.2026,
/// 5-Oct-2026, 5 Oct 26, 2026-10-05.
DateTime? parseBillDate(String text) {
  final s = text.trim();
  DateTime? make(int y, int m, int d) {
    if (y < 100) y += 2000;
    if (m < 1 || m > 12 || d < 1 || d > 31 || y < 2000 || y > 2100) return null;
    final dt = DateTime(y, m, d);
    return dt.month == m ? dt : null;
  }

  for (final m in RegExp(r'(?<!\d)(\d{4})-(\d{1,2})-(\d{1,2})(?!\d)').allMatches(s)) {
    final r = make(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
    if (r != null) return r;
  }
  for (final m in RegExp(r'(?<![\d/\-.])(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{4}|\d{2})(?![\d/\-.])').allMatches(s)) {
    final r = make(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
    if (r != null) return r;
  }
  for (final m in RegExp(r'(?<![\dA-Za-z])(\d{1,2})(?:st|nd|rd|th)?[\s\-/.,]*([A-Za-z0][A-Za-z0][A-Za-z])[A-Za-z]*[\s\-/.,]*(\d{4}|\d{2})(?!\d)')
      .allMatches(s)) {
    // OCR reads the O of "Oct"/"Nov" as a zero.
    final mo = _months[m.group(2)!.toLowerCase().replaceAll('0', 'o')];
    if (mo == null) continue;
    final r = make(int.parse(m.group(3)!), mo, int.parse(m.group(1)!));
    if (r != null) return r;
  }
  // OCR look-alikes in the day: "G-NOV-26" (6), "S-Oct-26" (5), "l1-Nov" (11).
  for (final m in RegExp(r'(?<![\dA-Za-z])([\dGSOIlBZ]{1,2})[-/.]([A-Za-z0][A-Za-z0][A-Za-z])[A-Za-z]*[-/.](\d{4}|\d{2})(?!\d)')
      .allMatches(s)) {
    final day = m.group(1)!.split('').map((c) => const {'G': '6', 'S': '5', 'O': '0', 'I': '1', 'l': '1', 'B': '8', 'Z': '2'}[c] ?? c).join();
    final mo = _months[m.group(2)!.toLowerCase().replaceAll('0', 'o')];
    if (mo == null) continue;
    final r = make(int.parse(m.group(3)!), mo, int.parse(day));
    if (r != null) return r;
  }
  return null;
}

// -------------------------------------------------------- amount in words

const _wordNum = {
  'zero': 0, 'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9,
  'ten': 10, 'eleven': 11, 'twelve': 12, 'thirteen': 13, 'fourteen': 14, 'fifteen': 15, 'sixteen': 16,
  'seventeen': 17, 'eighteen': 18, 'nineteen': 19, 'twenty': 20, 'thirty': 30, 'forty': 40, 'fourty': 40,
  'fifty': 50, 'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
};
const _wordScale = {'hundred': 100, 'thousand': 1000, 'lakh': 100000, 'lakhs': 100000, 'lac': 100000, 'lacs': 100000, 'crore': 10000000, 'crores': 10000000};
const _wordOther = {'and', 'only', 'paise', 'paisa', 'rupees', 'rupee', 'inr', 'rs'};

int _edits(String a, String b) {
  if ((a.length - b.length).abs() > 1) return 2;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = [i, ...List<int>.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// The word a token stands for, allowing one OCR slip in words of 4+ letters
/// ("Elght" → eight, "Rupeos" → rupees). Null if unknown or ambiguous.
String? _numberWord(String token) {
  final t = token.toLowerCase();
  final vocab = [..._wordNum.keys, ..._wordScale.keys, ..._wordOther];
  if (vocab.contains(t)) return t;
  if (t.length < 4) return null;
  final near = vocab.where((v) => v.length >= 4 && _edits(t, v) <= 1).toSet();
  return near.length == 1 ? near.single : null;
}

int _wordsValue(List<String> ws) {
  var total = 0, current = 0;
  for (final w in ws) {
    final n = _wordNum[w];
    if (n != null) {
      current += n;
      continue;
    }
    final sc = _wordScale[w];
    if (sc == 100) {
      current = (current == 0 ? 1 : current) * 100;
    } else if (sc != null) {
      total += (current == 0 ? 1 : current) * sc;
      current = 0;
    }
  }
  return total + current;
}

/// An amount written in words on Indian bills: "Rupees Sixty One Thousand
/// Seven Hundred Seventy Two and Fifty Paise Only" → 61772.50. Lakh and crore
/// understood. Needs number words ending with "Only"; null otherwise.
Rational? parseAmountInWords(String text) {
  final raw = text.split(RegExp(r'[^A-Za-z]+')).where((t) => t.isNotEmpty).toList();
  final ws = [for (final t in raw) _numberWord(t)];
  final first = ws.indexWhere((w) => w != null && (_wordNum.containsKey(w) || _wordScale.containsKey(w)));
  final only = ws.lastIndexOf('only');
  if (first < 0 || only <= first) return null;
  final body = <String>[];
  for (var i = first; i < only; i++) {
    final w = ws[i];
    if (w == null) return null; // a word that is not part of an amount
    body.add(w);
  }
  final p = body.indexWhere((w) => w == 'paise' || w == 'paisa');
  var rupees = body, paise = <String>[];
  if (p >= 0) {
    final and = body.sublist(0, p).lastIndexOf('and');
    rupees = and < 0 ? <String>[] : body.sublist(0, and);
    paise = body.sublist(and < 0 ? 0 : and + 1, p);
  }
  final r = _wordsValue(rupees), ps = _wordsValue(paise);
  if (ps >= 100 || (r == 0 && ps == 0)) return null;
  return di(r) + di(ps) / hundred;
}

// ------------------------------------------------------------------ PAN

/// A PAN in [token] (5 letters, 4 digits, 1 letter; 4th letter the holder
/// type), fixing OCR look-alikes where the layout says digit or letter.
String? _pan(String token) {
  final t = token.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');
  if (t.length != 10) return null;
  final b = StringBuffer();
  for (var i = 0; i < 10; i++) {
    final c = t[i];
    final wantDigit = i >= 5 && i <= 8;
    if (wantDigit && !_isDigit(c)) {
      final f = _toDigit[c];
      if (f == null) return null;
      b.write(f);
    } else if (!wantDigit && _isDigit(c)) {
      final f = _toLetter[c];
      if (f == null) return null;
      b.write(f);
    } else {
      b.write(c);
    }
  }
  final p = b.toString();
  return 'PCHFATBLJG'.contains(p[3]) ? p : null;
}

// --------------------------------------------------------------- GSTIN

const _toDigit = {'O': '0', 'Q': '0', 'D': '0', 'I': '1', 'L': '1', 'S': '5', 'B': '8', 'Z': '2', 'G': '6', 'T': '7'};
const _toLetter = {'0': 'O', '1': 'I', '5': 'S', '8': 'B', '2': 'Z', '6': 'G', '7': 'T'};

/// Valid GSTINs in [text], fixing common OCR mix-ups (O↔0, I↔1, S↔5, B↔8)
/// only where the GSTIN layout says a digit or a letter must be, and only
/// when the check character then matches.
List<String> findGstins(String text) {
  final out = <String>[];
  final compact = text.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');
  for (final m in RegExp(r'[0-9A-Z]{15,}').allMatches(compact)) {
    for (var start = m.start; start + 15 <= m.end; start++) {
      final fixed = _fixGstin(compact.substring(start, start + 15));
      if (fixed != null && !out.contains(fixed)) {
        out.add(fixed);
        break;
      }
    }
  }
  return out;
}

String? _fixGstin(String raw) {
  // 2 digits (state), 5 letters, 4 digits, 1 letter (PAN), 1 alnum, 'Z', check.
  final b = StringBuffer();
  for (var i = 0; i < 15; i++) {
    final c = raw[i];
    final wantDigit = i < 2 || (i >= 7 && i <= 10);
    final wantLetter = (i >= 2 && i <= 6) || i == 11;
    if (wantDigit && !_isDigit(c)) {
      final f = _toDigit[c];
      if (f == null) return null;
      b.write(f);
    } else if (wantLetter && _isDigit(c)) {
      final f = _toLetter[c];
      if (f == null) return null;
      b.write(f);
    } else if (i == 13 && c != 'Z') {
      if (c != '2') return null;
      b.write('Z');
    } else {
      b.write(c);
    }
  }
  final g = b.toString();
  final state = int.parse(g.substring(0, 2));
  if (state < 1 || state > 38) return null;
  if (gstinCheckChar(g.substring(0, 14)) == g[14]) return g;
  // Positions 13 and 15 may be a letter or a digit: try the one OCR
  // look-alike swap there, accepted only if the check digit then matches.
  for (final i in [14, 12]) {
    final alt = _swap[g[i]];
    if (alt == null) continue;
    final t = g.replaceRange(i, i + 1, alt);
    if (gstinCheckChar(t.substring(0, 14)) == t[14]) return t;
  }
  return null;
}

const _swap = {'O': '0', '0': 'O', 'I': '1', '1': 'I', 'S': '5', '5': 'S', 'B': '8', '8': 'B', 'Z': '2', '2': 'Z'};

bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;

// ------------------------------------------------------------- reading

enum _Col { desc, hsn, qty, unit, rate, gross, disc, gst, amount, other }

String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z%]'), '');

_Col? _headerCol(String word) {
  final w = _norm(word);
  if (w.isEmpty) return null;
  if (const ['description', 'particulars', 'item', 'items', 'product', 'goods', 'itemname', 'descriptionofgoods', 'name']
      .contains(w)) {
    return _Col.desc;
  }
  if (w.startsWith('hsn') || w == 'sac') return _Col.hsn;
  if (const ['qty', 'quantity', 'qnty', 'qty.', 'quan'].contains(w)) return _Col.qty;
  if (const ['uom', 'unit', 'per', 'units'].contains(w)) return _Col.unit;
  if (const ['rate', 'price', 'unitprice', 'mrp', 'rateper'].contains(w)) return _Col.rate;
  if (w.startsWith('disc')) return _Col.disc;
  if (w == 'gross' || w == 'grossamt' || w == 'grossamount') return _Col.gross;
  if (w == 'gst' || w == 'gst%' || w == 'tax%' || w == 'taxrate' || w == 'gstrate' || w == '%') return _Col.gst;
  if (const ['amount', 'value', 'taxablevalue', 'taxable', 'amt', 'total'].contains(w)) return _Col.amount;
  // OCR slips in "Amount": "Arnount", "Amounl", "Arnt".
  if (RegExp(r'^a(m|rn)[a-z]{1,4}t$').hasMatch(w) || w == 'amounl') return _Col.amount;
  if (const ['sl', 'sr', 'sno', 'srno', 'slno', 'no', '#', 'batch', 'exp', 'expiry', 'mfg'].contains(w)) return _Col.other;
  return null;
}

class _Header {
  final int lineIndex;
  final Map<_Col, int> x; // column centre (first heading of each kind)

  /// Every heading's centre, including a second "Rate" (incl. / excl. tax).
  final List<(_Col, int)> all;

  /// Left edge of the first heading right of the description: text that
  /// ends before it belongs to the description.
  final int? descLimit;
  _Header(this.lineIndex, this.x, this.all, this.descLimit);
}

/// A header row needs a description column and at least two of qty, rate,
/// amount (HSN counts too).
_Header? _findHeader(List<BillLine> lines, int from) {
  for (var i = from; i < lines.length; i++) {
    // Join this line with the next when headings wrap onto two lines.
    final words = [...lines[i].words];
    final cols = <_Col, int>{};
    final lefts = <_Col, int>{};
    final otherLefts = <int>[];
    final all = <(_Col, int)>[];
    for (final w in words) {
      final c = _headerCol(w.text);
      if (c != null && c != _Col.other) {
        cols.putIfAbsent(c, () => w.cx);
        lefts.putIfAbsent(c, () => w.left);
        all.add((c, w.cx));
      }
      // Batch / Exp / Sl headings also bound the description.
      if (c == _Col.other) otherLefts.add(w.left);
    }
    final strong = [_Col.qty, _Col.rate, _Col.amount, _Col.hsn].where(cols.containsKey).length;
    if (cols.containsKey(_Col.desc) && strong >= 2) {
      final descX = cols[_Col.desc]!;
      final right = [
        for (final e in lefts.entries)
          if (e.key != _Col.desc && cols[e.key]! > descX) e.value,
        for (final x in otherLefts)
          if (x > descX) x,
      ];
      return _Header(i, cols, all, right.isEmpty ? null : right.reduce((a, b) => a < b ? a : b));
    }
  }
  return null;
}

final _stopRow = RegExp(
  r'^(sub\s*total|total|grand\s*total|taxable|cgst|sgst|igst|round|amount\s*(chargeable|in\s*words)|less|add|net\s*amount|e\s*&\s*o)',
  caseSensitive: false,
);

/// Reads the bill. [ownGstin] is the business's own GSTIN (so the seller is
/// told apart from the buyer).
ReadBill readBill(List<BillWord> words, {String? ownGstin}) {
  final lines = groupLines(words);
  if (lines.isEmpty) return const ReadBill(checks: [BillCheck('No text found on the bill', CheckState.fail)]);
  final allText = lines.map((l) => l.text).join('\n');

  // GSTINs: the seller is the first one that is not ours and not printed in
  // the buyer's box ("Bill to", "Buyer", "Consignee", "Ship to") — when the
  // seller's own GSTIN is unreadable, the buyer's must not take its place.
  final gstins = findGstins(allText);
  final own = ownGstin?.toUpperCase();
  final inBuyerBox = _buyerBoxGstins(lines);
  final seller = gstins.where((g) => g != own && !inBuyerBox.contains(g)).firstOrNull;
  final buyer = own != null && gstins.contains(own)
      ? own
      : inBuyerBox.firstOrNull ?? gstins.where((g) => g != seller).firstOrNull;

  // Seller's PAN, labelled "PAN" (or "AN" with the P cut off); never the
  // buyer's (inside the buyer's GSTIN).
  String? sellerPan;
  for (final l in lines) {
    if (!l.words.any((w) => RegExp(r'^p?an[:.]?$|^panno[:.]?$', caseSensitive: false).hasMatch(w.text))) continue;
    for (final w in l.words) {
      final p = _pan(w.text);
      if (p != null && (buyer == null || buyer.substring(2, 12) != p)) {
        sellerPan = p;
        break;
      }
    }
    if (sellerPan != null) break;
  }
  if (seller != null) sellerPan ??= seller.substring(2, 12);

  // Seller name: first line on page 1 above the seller GSTIN that is not a
  // heading like "Tax Invoice".
  String? sellerName;
  final firstPage = lines.where((l) => l.page == lines.first.page).toList();
  final sellerLineIdx = seller == null
      ? -1
      : firstPage.indexWhere((l) => findGstins(l.text).contains(seller));
  for (final l in firstPage.take(sellerLineIdx > 0 ? sellerLineIdx : 4)) {
    final t = segments(l).first.map((w) => w.text).join(' ').trim();
    if (t.length < 3) continue;
    if (RegExp(r'invoice|original|duplicate|triplicate|recipient|bill\b|cash\s*memo|^gst|^page|copy', caseSensitive: false)
        .hasMatch(t)) {
      continue;
    }
    if (parseAmount(t) != null || RegExp(r'^\d').hasMatch(t) || parseBillDate(t) != null) continue;
    if (RegExp(r'^(name|m/?s\.?|to)$', caseSensitive: false).hasMatch(t)) continue;
    sellerName = t;
    break;
  }

  // Seller's phone: in the seller block (before "Bill to"/buyer lines).
  String? sellerPhone;
  for (final l in firstPage) {
    if (RegExp(r'bill\s*to|buyer|consignee|customer|ship\s*to|recipient', caseSensitive: false).hasMatch(l.text)) break;
    final m = RegExp(r'(?<!\d)(?:\+?91[\s-]?)?([6-9]\d{4}[\s-]?\d{5})(?!\d)').firstMatch(l.text);
    if (m != null) {
      sellerPhone = m.group(1)!.replaceAll(RegExp(r'[\s-]'), '');
      break;
    }
  }

  // Bill number and date: value after the label on the same line, or the
  // first suitable word below the label.
  final billNo = _labelled(
        lines,
        RegExp(r'\b(invoice|inv|bill|voucher|memo)\s*(no|number|#)\b\.?|\binvoice\s*#', caseSensitive: false),
        (s) => RegExp(r'\d').hasMatch(s) && parseBillDate(s) == null && s.length <= 30 ? s : null,
      ) ??
      _fyNumber(firstPage) ??
      '';
  final date = _labelledDate(lines) ?? _firstDate(firstPage);

  // Item table.
  final items = <ReadLine>[];
  final header = _findHeader(lines, 0);
  var tableEnd = -1;
  if (header != null) {
    var i = header.lineIndex + 1;
    var page = lines[header.lineIndex].page;
    var cols = header.x;
    var all = header.all;
    var descLimit = header.descLimit;
    while (i < lines.length) {
      final l = lines[i];
      if (l.page != page) {
        // Table continues on the next page under a repeated header.
        final h2 = _findHeader(lines, i);
        if (h2 == null || lines[h2.lineIndex].page != l.page) break;
        page = l.page;
        cols = h2.x;
        all = h2.all;
        descLimit = h2.descLimit;
        i = h2.lineIndex + 1;
        continue;
      }
      final t = l.text.trim();
      if (_stopRow.hasMatch(t) || _stopRow.hasMatch(t.replaceFirst(RegExp(r'^[^A-Za-z]*'), ''))) {
        tableEnd = i;
        // "Total" rows that only repeat the qty column end the table too.
        break;
      }
      final row = _readRow(l, cols, descLimit, all);
      if (row != null) {
        items.add(row);
      } else if (items.isNotEmpty && (_isTextOnly(l) || _isItemNote(l, descLimit))) {
        // Wrapped description → append to the item above.
        final last = items.removeLast();
        items.add(_withDescription(last, '${last.description} $t'));
      }
      i++;
    }
  }
  if (items.isEmpty) {
    // No recognisable header: any line whose numbers multiply out.
    BillLine? textAbove;
    for (final l in lines) {
      var r = _readRowByArithmetic(l);
      // Receipts: the name on one line, "10 x 54.00  540.00" on the next.
      r ??= textAbove == null ? null : _readRowByArithmetic(l, description: textAbove.text);
      if (r != null) {
        items.add(r);
        textAbove = null;
      } else {
        textAbove = _isTextOnly(l) && !_stopRow.hasMatch(l.text.trim()) ? l : null;
      }
    }
  }

  // Totals (search below the table when we found one).
  final after = tableEnd >= 0 ? lines.sublist(tableEnd) : lines;
  Rational? amountAfter(RegExp label, {bool last = false}) {
    Rational? found;
    for (final l in after) {
      if (!label.hasMatch(l.text)) continue;
      final v = _rightmostAmount(l);
      if (v != null) {
        found = v;
        if (!last) break;
      }
    }
    return found;
  }

  final taxable = amountAfter(RegExp(r'taxable\s*(value|amount|amt)?|sub\s*-?\s*total', caseSensitive: false));
  var cgst = amountAfter(RegExp(r'\bc\.?\s*gst\b|central\s*tax', caseSensitive: false));
  var sgst = amountAfter(RegExp(r'\b(s|u)\.?\s*gst\b|state\s*tax|ut\s*tax', caseSensitive: false));
  var igst = amountAfter(RegExp(r'\bi\.?\s*gst\b|integrated\s*tax', caseSensitive: false));
  var roundOff = amountAfter(RegExp(r'round(ed|ing)?\s*(off|-?\s*off)?|r\/off', caseSensitive: false));
  var total = amountAfter(
    RegExp(r'grand\s*total|invoice\s*(total|value|amount)|total\s*(invoice\s*)?(amount|value)|net\s*(amount|payable|total)|amount\s*payable|bill\s*amount',
        caseSensitive: false),
  );
  total ??= amountAfter(RegExp(r'^\s*total\b', caseSensitive: false), last: true);

  // Amounts written in words ("Amount Chargeable (in words)", "Tax Amount
  // (in words)") — OCR rarely garbles a whole word, so these are the
  // strongest evidence on a photo. Used only when they agree with the bill.
  final itemsSum = items.fold<Rational?>(zero, (s, l) => s == null || l.amount == null ? null : s + l.amount!);
  final printed = {for (final l in lines) for (final w in l.words) ?parseAmount(w.text)};
  final inWords = <(Rational, bool)>[]; // value, labelled as tax
  for (var i = 0; i < lines.length; i++) {
    final v = parseAmountInWords(lines[i].text);
    if (v == null) continue;
    final ctx = '${i > 0 ? lines[i - 1].text : ''} ${lines[i].text}'.toLowerCase();
    inWords.add((v, RegExp(r'\btax\b').hasMatch(ctx) && !RegExp(r'chargeable|invoice\s*(total|value)').hasMatch(ctx)));
  }
  Rational? totalWords, taxWords;
  final untaxed = inWords.where((e) => !e.$2).map((e) => e.$1).toList();
  if (untaxed.isNotEmpty) totalWords = untaxed.reduce((a, b) => a > b ? a : b);
  taxWords = inWords.where((e) => e.$2).map((e) => e.$1).firstOrNull ??
      untaxed.where((v) => totalWords != null && v * di(2) < totalWords).firstOrNull;
  final baseGuess = taxable ?? (itemsSum != null && itemsSum > zero ? itemsSum : null);
  var usedWords = false;
  if (totalWords != null && totalWords != total) {
    // Trust the words when the same figure is printed, or the bill adds up to it.
    final readTax = (cgst ?? zero) + (sgst ?? zero) + (igst ?? zero);
    final addsUp = baseGuess != null && (_close(baseGuess + (taxWords ?? readTax), totalWords, one));
    if (printed.contains(totalWords) || addsUp) {
      total = totalWords;
      usedWords = true;
    }
  }
  if (taxWords != null && total != null && baseGuess != null && _close(baseGuess + taxWords, total, one)) {
    final readTax = (cgst ?? zero) + (sgst ?? zero) + (igst ?? zero);
    if (!_close(readTax, taxWords, d('0.05'))) {
      final igstBill = RegExp(r'\bi\.?\s*gst\b|integrated', caseSensitive: false).hasMatch(allText) &&
          !RegExp(r'\bc\.?\s*gst\b|central', caseSensitive: false).hasMatch(allText);
      if (igstBill) {
        igst = taxWords;
        cgst = sgst = null;
      } else {
        cgst = sgst = roundTo(taxWords / di(2), 2);
        igst = null;
      }
      usedWords = true;
    }
  }
  // Round-off printed without its figure: what is left, if under ₹1.
  if (roundOff == null && total != null && baseGuess != null) {
    final rest = total - baseGuess - ((cgst ?? zero) + (sgst ?? zero) + (igst ?? zero));
    if (rest != zero && rest.abs() < one) roundOff = rest;
  }

  // GST rate per line when the table has no GST column: from the totals.
  final linesSum = items.fold<Rational?>(zero, (s, l) => s == null || l.amount == null ? null : s + l.amount!);
  final tax = (cgst ?? zero) + (sgst ?? zero) + (igst ?? zero);
  final base = taxable ?? (linesSum != null && linesSum > zero ? linesSum : null);
  Rational? billRate;
  if (base != null && base > zero && tax > zero) {
    final r = tax / base * hundred;
    billRate = _nearestSlab(r);
  }
  // A bill that adds up with no GST at all (cash memo, unregistered
  // seller): every line is 0% — the bill decides, not the item.
  final noGst = tax == zero && total != null && base != null && _close(base + (roundOff ?? zero), total, one);
  if (noGst) billRate = zero;
  final finalLines = [
    for (final l in items)
      l.gstRate != null || billRate == null || !_allSameRateLikely(items) ? l : _withGst(l, billRate),
  ];

  // Cross-checks.
  final checks = <BillCheck>[];
  if (seller == null) {
    checks.add(const BillCheck('Supplier GSTIN not found', CheckState.warn));
  } else {
    checks.add(BillCheck('Supplier GSTIN $seller (check digit ok)', CheckState.ok));
  }
  if (billNo.isEmpty) checks.add(const BillCheck('Bill number not found', CheckState.warn));
  if (date == null) checks.add(const BillCheck('Bill date not found', CheckState.warn));
  if (finalLines.isEmpty) {
    checks.add(const BillCheck('No item lines found — add them by hand', CheckState.fail));
  } else {
    final bad = finalLines.where((l) => !l.arithmeticOk).length;
    checks.add(
      bad == 0
          ? BillCheck('${finalLines.length} item line${finalLines.length == 1 ? '' : 's'}: qty × rate = amount on every line', CheckState.ok)
          : BillCheck('$bad of ${finalLines.length} lines: qty × rate does not match the amount — check them', CheckState.fail),
    );
  }
  final sum = finalLines.fold<Rational?>(zero, (s, l) => s == null || l.amount == null ? null : s + l.amount!);
  if (taxable != null && sum != null && finalLines.isNotEmpty) {
    checks.add(
      _close(sum, taxable, one)
          ? BillCheck('Lines add up to the taxable value ${fixed(taxable, 2)}', CheckState.ok)
          : BillCheck('Lines add up to ${fixed(sum, 2)} but the bill says taxable ${fixed(taxable, 2)}', CheckState.fail),
    );
  }
  if (total != null) {
    final b = taxable ?? (finalLines.isEmpty ? null : sum);
    if (b != null) {
      final expect = b + tax + (roundOff ?? zero);
      final ok = _close(expect, total, roundOff == null ? one : d('0.05'));
      checks.add(
        ok
            ? BillCheck('Taxable + GST${roundOff == null ? '' : ' + round-off'} = total ${fixed(total, 2)}', CheckState.ok)
            : BillCheck('Taxable + GST = ${fixed(expect, 2)} but the bill total is ${fixed(total, 2)}', CheckState.fail),
      );
    }
  } else {
    checks.add(const BillCheck('Bill total not found', CheckState.warn));
  }
  if (cgst != null && sgst != null && cgst != sgst) {
    checks.add(BillCheck('CGST ${fixed(cgst, 2)} and SGST ${fixed(sgst, 2)} differ', CheckState.warn));
  }
  if (usedWords) checks.add(BillCheck('Total confirmed by the amount in words (${fixed(total!, 2)})', CheckState.ok));

  return ReadBill(
    sellerGstin: seller,
    buyerGstin: buyer,
    sellerName: sellerName,
    sellerPhone: sellerPhone,
    sellerPan: sellerPan,
    billNo: billNo,
    date: date,
    taxable: taxable,
    cgst: cgst,
    sgst: sgst,
    igst: igst,
    roundOff: roundOff,
    total: total,
    lines: finalLines,
    checks: checks,
  );
}

/// GSTINs printed in the buyer's box: below (or right of) a "Bill to",
/// "Buyer", "Consignee", "Ship to" label, in that label's column, above the
/// item table. "Buyer's Order No" is not a buyer box.
Set<String> _buyerBoxGstins(List<BillLine> lines) {
  final out = <String>{};
  final label = RegExp(r"consignee|buyer(?!'?s?\s*order)|bill(ed)?\s*to|ship(ped)?\s*to|\bcustomer\b|\bparty\b", caseSensitive: false);
  final header = _findHeader(lines, 0)?.lineIndex ?? lines.length;
  final pageLeft = lines.expand((l) => l.words).map((w) => w.left).fold<int>(1 << 30, (a, b) => a < b ? a : b);
  final pageRight = lines.expand((l) => l.words).map((w) => w.right).fold<int>(0, (a, b) => a > b ? a : b);
  final half = (pageRight - pageLeft) ~/ 2;
  for (var i = 0; i < header && i < lines.length; i++) {
    final m = label.firstMatch(lines[i].text);
    if (m == null) continue;
    final lw = lines[i].words.firstWhere(
      (w) => label.hasMatch(w.text) || m.group(0)!.toLowerCase().startsWith(w.text.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '')),
      orElse: () => lines[i].words.first,
    );
    for (var j = i; j < header && j < lines.length; j++) {
      for (final seg in segments(lines[j])) {
        final left = seg.first.left;
        if (left < lw.left - 2 * lw.height || left > lw.left + half) continue;
        if (j == i && seg.last.right < lw.left) continue;
        out.addAll(findGstins(seg.map((w) => w.text).join(' ')));
      }
    }
  }
  return out;
}

/// A bill number in financial-year form when its label was not read:
/// "26-27/11786", "AD/26-27/7121" (second year = first + 1).
String? _fyNumber(List<BillLine> lines) {
  for (final l in lines.take(25)) {
    for (final w in l.words) {
      final m = RegExp(r'^(?:[A-Za-z]{1,6}/)?(\d{2})-(\d{2})/[A-Za-z0-9-]*\d$').firstMatch(w.text);
      if (m != null && int.parse(m.group(2)!) == int.parse(m.group(1)!) + 1) return w.text;
    }
  }
  return null;
}

bool _close(Rational a, Rational b, Rational tol) => (a - b).abs() <= tol;

/// qty × rate (− discount) against a printed line amount: up to ₹1 for
/// rounding on big lines, but only paise on small ones (1 × 10 is not 9).
bool _lineClose(Rational value, Rational amount) {
  final pct = amount.abs() * d('0.002');
  final tol = pct < d('0.05') ? d('0.05') : (pct > one ? one : pct);
  return (value - amount).abs() <= tol;
}

final _slabs = [for (final s in ['0', '0.25', '3', '5', '12', '18', '28', '40']) d(s)];

/// Nearest GST slab if within 0.3 points (tax is rounded per bill).
Rational? _nearestSlab(Rational r) {
  for (final s in _slabs) {
    if ((r - s).abs() <= d('0.3')) return s;
  }
  return null;
}

bool _allSameRateLikely(List<ReadLine> items) => items.every((l) => l.gstRate == null);

ReadLine _withDescription(ReadLine l, String desc) => ReadLine(
      description: desc,
      hsn: l.hsn,
      qty: l.qty,
      unit: l.unit,
      rate: l.rate,
      discount: l.discount,
      gstRate: l.gstRate,
      amount: l.amount,
      arithmeticOk: l.arithmeticOk,
    );

ReadLine _withGst(ReadLine l, Rational g) => ReadLine(
      description: l.description,
      hsn: l.hsn,
      qty: l.qty,
      unit: l.unit,
      rate: l.rate,
      discount: l.discount,
      gstRate: g,
      amount: l.amount,
      arithmeticOk: l.arithmeticOk,
    );

/// A short note under an item in the description column ("1 BAG TOUCH"):
/// words with at most one small whole number, no amounts.
bool _isItemNote(BillLine l, int? descLimit) {
  if (descLimit == null || l.words.length > 5 || l.words.any((w) => w.left > descLimit)) return false;
  final nums = l.words.map((w) => parseAmount(w.text)).whereType<Rational>().toList();
  return nums.length <= 1 && nums.every((n) => n.isInteger && n < di(1000)) && l.words.any((w) => RegExp(r'[A-Za-z]{2,}').hasMatch(w.text));
}

bool _isTextOnly(BillLine l) => l.words.every((w) => parseAmount(w.text) == null && parsePercent(w.text) == null);

Rational? _rightmostAmount(BillLine l) {
  for (final w in l.words.reversed) {
    if (parsePercent(w.text) != null) continue;
    // OCR slips ("T79.50") are corrected here; the bill's cross-checks
    // then confirm or flag the totals.
    final v = parseAmount(w.text) ?? numberCandidates(w.text).firstOrNull;
    if (v != null) return v;
  }
  return null;
}

String? _labelled(List<BillLine> lines, RegExp label, String? Function(String) accept) {
  for (var i = 0; i < lines.length; i++) {
    final l = lines[i];
    final m = label.firstMatch(l.text);
    if (m == null) continue;
    // Same line, after the label.
    final rest = l.text.substring(m.end).replaceFirst(RegExp(r'^[\s:.\-#]+'), '');
    final firstToken = rest.split(RegExp(r'\s+')).firstOrNull ?? '';
    final same = accept(firstToken);
    if (same != null) return same;
    // Below the label (boxed layouts): a word under the label's x position.
    final labelWord = l.words.firstWhere(
      (w) => m.group(0)!.toLowerCase().contains(w.text.toLowerCase().replaceAll(RegExp(r'[:.]'), '')),
      orElse: () => l.words.first,
    );
    for (var j = i + 1; j < lines.length && j <= i + 2; j++) {
      for (final w in lines[j].words) {
        if ((w.left - labelWord.left).abs() <= (labelWord.right - labelWord.left) * 2) {
          final v = accept(w.text);
          if (v != null) return v;
        }
      }
    }
  }
  return null;
}

DateTime? _labelledDate(List<BillLine> lines) {
  final label = RegExp(r'\b(invoice|inv|bill)?\s*dated?\b', caseSensitive: false);
  for (var i = 0; i < lines.length; i++) {
    final l = lines[i];
    final m = label.firstMatch(l.text);
    if (m == null) continue;
    final d = parseBillDate(l.text.substring(m.end));
    if (d != null) return d;
    if (i + 1 < lines.length) {
      final below = parseBillDate(lines[i + 1].text);
      if (below != null) return below;
    }
  }
  return null;
}

DateTime? _firstDate(List<BillLine> lines) {
  for (final l in lines.take(25)) {
    final d = parseBillDate(l.text);
    if (d != null) return d;
  }
  return null;
}

/// A table row read by column positions, then checked by arithmetic.
ReadLine? _readRow(BillLine l, Map<_Col, int> cols, [int? descLimit, List<(_Col, int)>? allCols]) {
  final byCol = <_Col, List<String>>{};
  final colList = [...(allCols ?? [for (final e in cols.entries) (e.key, e.value)])]..sort((a, b) => a.$2.compareTo(b.$2));
  final inDesc = <BillWord>{};
  for (final w in l.words) {
    // Text that ends before the next heading starts is description — sizes
    // in the name ("10 Kg") included.
    if (descLimit != null && w.right <= descLimit + w.height ~/ 2 && cols.containsKey(_Col.desc) &&
        (parseAmount(w.text) == null || (w != l.words.first && w.right < descLimit))) {
      byCol.putIfAbsent(_Col.desc, () => []).add(w.text);
      inDesc.add(w);
      continue;
    }
    // Otherwise the nearest column centre.
    var best = colList.first.$1;
    var bestD = 1 << 30;
    for (final c in colList) {
      final dist = (w.cx - c.$2).abs();
      if (dist < bestD) {
        bestD = dist;
        best = c.$1;
      }
    }
    byCol.putIfAbsent(best, () => []).add(w.text);
  }
  // Description words; only a leading serial number ("1", "2.") is dropped —
  // sizes in the name ("Butter 500 g") stay.
  final descWords = [...(byCol[_Col.desc] ?? const <String>[])];
  if (descWords.isNotEmpty && descWords.first == l.words.first.text && RegExp(r'^\d{1,3}\.?$').hasMatch(descWords.first)) {
    descWords.removeAt(0);
  }
  final desc = descWords.join(' ').trim();
  final hsnWords = byCol[_Col.hsn] ?? const <String>[];
  // The row's number words: not the serial number, not the item name, not
  // the HSN code, not GST %.
  final serial = l.words.first.text == (byCol[_Col.desc]?.firstOrNull) && RegExp(r'^\d{1,3}\.?$').hasMatch(l.words.first.text)
      ? l.words.first
      : null;
  final numWords = [
    for (final w in l.words)
      if (w != serial && !inDesc.contains(w) && !hsnWords.contains(w.text) && parsePercent(w.text) == null) w,
  ];
  // Tally prints whole quantities as "30- 0 KG": the "0" belongs to the 30.
  final skip = <BillWord>{};
  for (var i = 0; i + 1 < numWords.length; i++) {
    if (RegExp(r'^\d+-$').hasMatch(numWords[i].text) && RegExp(r'^\d{1,3}$').hasMatch(numWords[i + 1].text)) skip.add(numWords[i + 1]);
  }
  final numbers = <Rational>[
    for (final w in numWords)
      if (!skip.contains(w))
        ?parseAmount(w.text.replaceAll(RegExp(r'[A-Za-z.]+$'), '').replaceAll(RegExp(r'/[A-Za-z.]*$'), '').replaceAll(RegExp(r'-$'), '')),
  ];
  if (desc.isEmpty || numbers.length < 2) return null;

  String col(_Col c) => (byCol[c] ?? const []).join(' ');
  final qtyText = col(_Col.qty);
  final qm = RegExp(r'^([\d,]*\.?\d+)\s*([A-Za-z.]*)').firstMatch(qtyText);
  var qty = qm == null ? null : parseAmount(qm.group(1)!);
  var unit = qm?.group(2) ?? '';
  if (unit.isEmpty) unit = col(_Col.unit).replaceAll(RegExp(r'[^A-Za-z.]'), '');
  if (unit.isEmpty && cols.containsKey(_Col.rate)) {
    // "45.00/kg" or "45.00 Kg" in the rate column.
    final rm = RegExp(r'[/\s]([A-Za-z]+)\.?$').firstMatch(col(_Col.rate));
    unit = rm?.group(1) ?? '';
  }
  var rate = parseAmount((byCol[_Col.rate] ?? const []).firstOrNull?.replaceAll(RegExp(r'/[A-Za-z.]*$'), '') ?? '');
  var amount = parseAmount((byCol[_Col.amount] ?? const []).lastOrNull ?? '');
  final gross = parseAmount((byCol[_Col.gross] ?? const []).lastOrNull ?? '');
  final discText = col(_Col.disc);
  final discPct = parsePercent(discText);
  var discount = discPct == null ? parseAmount(discText) : null;
  // "Gross Amt" − discount = amount: the difference is the discount.
  if (gross != null && amount != null && gross > amount && (discount == null || discount == zero)) discount = gross - amount;
  // A discount as big as the amount itself is a misread column.
  if (discount != null && amount != null && discount >= amount) discount = null;
  final gstWords = byCol[_Col.gst] ?? const [];
  Rational? gst;
  for (final g in gstWords) {
    gst ??= parsePercent(g) ?? (parseAmount(g) != null && parseAmount(g)! <= di(40) ? parseAmount(g) : null);
  }
  gst ??= l.words.map((w) => parsePercent(w.text)).whereType<Rational>().where((p) => _slabs.contains(p)).firstOrNull;
  final hsnRaw = col(_Col.hsn).replaceAll(RegExp(r'\s'), '');
  final hsn = RegExp(r'^\d{4,8}$').hasMatch(hsnRaw) ? hsnRaw : '';

  if (discPct != null && qty != null && rate != null) discount = roundTo(qty * rate * discPct / hundred, 2);
  bool check(Rational? q, Rational? r, Rational? a) =>
      q != null && r != null && a != null && _lineClose(q * r - (discount ?? zero), a);
  var ok = check(qty, rate, amount);
  if (!ok) {
    // Columns may be shifted (merged cells, OCR): try the row's numbers.
    final alt = _arithmeticTriple(numbers, discPct == null ? discount : null, discPct: discPct);
    if (alt != null) {
      qty = alt.$1;
      rate = alt.$2;
      amount = alt.$3;
      if (discPct != null) discount = roundTo(qty * rate * discPct / hundred, 2);
      ok = true;
    }
  }
  if (!ok && numbers.isNotEmpty) {
    // OCR may run qty and rate together with no gap: "10380.00" next to
    // 3,800.00. Try every split of the digits; accept only if exactly one
    // gives qty × rate = amount.
    final amt = amount ?? numbers.last;
    final found = <(Rational, Rational)>[];
    for (final w in l.words) {
      final m = RegExp(r'^(\d{2,})(\.\d{2})$').firstMatch(w.text);
      if (m == null) continue;
      final digits = m.group(1)!;
      for (var k = 1; k < digits.length; k++) {
        final rs = digits.substring(k);
        if (rs.startsWith('0')) continue;
        final q = d(digits.substring(0, k)), r = d('$rs${m.group(2)}');
        if (q > zero && _lineClose(q * r - (discount ?? zero), amt)) found.add((q, r));
      }
    }
    if (found.length == 1) {
      qty = found.single.$1;
      rate = found.single.$2;
      amount = amt;
      ok = true;
    }
  }
  if (!ok) {
    // OCR-garbled numbers ("1.275 09" for 1,275.09): every reading of every
    // number word, accepted only if exactly one qty × rate = amount fits.
    final cands = <List<Rational>>[];
    for (var i = 0; i < numWords.length; i++) {
      final w = numWords[i];
      if (skip.contains(w)) continue;
      var c = numberCandidates(w.text.replaceAll(RegExp(r'[A-Za-z]+$'), '').replaceAll(RegExp(r'-$'), ''));
      final next = i + 1 < numWords.length ? numWords[i + 1].text : '';
      if (c.isNotEmpty && RegExp(r'^\d{2}$').hasMatch(next)) {
        // "1.275 09" / "1,275 09" / "650 00": the decimals after a gap.
        final whole = w.text.replaceAll(RegExp(r'[.,]'), '');
        if (RegExp(r'^\d{1,3}([.,]\d{3})*$').hasMatch(w.text)) c = [...c, d('$whole.$next')];
      }
      if (c.isNotEmpty) cands.add(c);
    }
    if (amount != null && (cands.isEmpty || !cands.last.contains(amount))) cands.add([amount]);
    final t = cands.length >= 3 ? _candidateTriple(cands) : null;
    if (t != null && (discount == null || discount == zero)) {
      qty = t.$1;
      rate = t.$2;
      amount = t.$3;
      ok = true;
    }
  }
  // Never hand out a discount bigger than the line itself.
  if (discount != null && qty != null && rate != null && discount >= qty * rate) {
    discount = null;
    ok = false;
  }
  if (qty == null && rate == null && amount == null) return null;
  return ReadLine(
    description: desc,
    hsn: hsn,
    qty: qty,
    unit: Units.fromText(unit)?.code ?? unit,
    rate: rate,
    discount: discount == null || discount == zero ? null : discount,
    gstRate: gst,
    amount: amount,
    arithmeticOk: ok,
  );
}

/// qty, rate, amount among the numbers with qty × rate − discount ≈ amount.
/// Prefers the rightmost amount and a qty left of the rate.
(Rational, Rational, Rational)? _arithmeticTriple(
  List<Rational> n,
  Rational? discount, {
  Rational? discPct,
  bool lastIsAmount = false,
}) {
  for (var k = n.length - 1; k >= (lastIsAmount ? n.length - 1 : 0); k--) {
    for (var i = 0; i < k; i++) {
      for (var j = i + 1; j < k; j++) {
        if (n[i] <= zero || n[j] <= zero || n[k] <= zero) continue;
        final gross = n[i] * n[j];
        final off = discPct != null ? roundTo(gross * discPct / hundred, 2) : (discount ?? zero);
        if (_lineClose(gross - off, n[k])) {
          return (n[i], n[j], n[k]);
        }
      }
    }
  }
  return null;
}

ReadLine? _readRowByArithmetic(BillLine l, {String? description}) {
  final texts = <String>[];
  // Number tokens in order, each with its possible readings.
  final nums = <List<Rational>>[];
  final unitAfter = <int, String>{}; // number index → unit word right after it
  var unit = '';
  final ws = l.words;
  for (var i = 0; i < ws.length; i++) {
    final w = ws[i].text;
    if (parsePercent(w) != null) continue;
    var c = numberCandidates(w);
    // "650 00": a number followed by exactly two digits → also 650.00.
    if (c.isNotEmpty && i + 1 < ws.length && RegExp(r'^\d{2}$').hasMatch(ws[i + 1].text) && !w.contains('.')) {
      final joined = parseAmount('${w.replaceAll(',', '')}.${ws[i + 1].text}');
      if (joined != null) c = [...c, joined];
    }
    final isWordy = RegExp(r'[A-Za-z]{2,}').hasMatch(w) && c.isEmpty;
    if (c.isNotEmpty && !RegExp(r'^\d{6,}$').hasMatch(w.replaceAll(RegExp(r'[oOlI]'), '0'))) {
      nums.add(c);
    } else if (nums.isEmpty && (isWordy || c.isEmpty)) {
      texts.add(w);
    } else if (isWordy && nums.isNotEmpty) {
      unitAfter.putIfAbsent(nums.length - 1, () => w);
      if (unit.isEmpty && (Units.fromText(w) != null || _packWord(w))) unit = w;
    }
  }
  if (description != null) {
    if (texts.isNotEmpty) return null; // only a numbers line takes the name above
    texts.add(description);
  }
  if (texts.isEmpty || nums.length < 2) return null;
  if (_stopRow.hasMatch(texts.join(' '))) return null;
  // Strict readings first (as printed), then OCR-corrected ones.
  // The amount is the last number on the row: matching must end there, so
  // a "1" in "Milk 1 LTR" can't make 1 × 12 = 12 pass by chance.
  final strict = [for (final c in nums) c.first];
  var t = nums.length >= 3 ? _arithmeticTriple(strict, null, lastIsAmount: true) : null;
  t ??= nums.length >= 3 ? _candidateTriple(nums) : null;
  final gst = l.words.map((w) => parsePercent(w.text)).whereType<Rational>().where((p) => _slabs.contains(p)).firstOrNull;
  final hsn = l.words.map((w) => w.text).where((s) => RegExp(r'^\d{4,8}$').hasMatch(s)).firstOrNull ?? '';
  if (t != null) {
    return ReadLine(
      description: texts.join(' '),
      hsn: hsn,
      qty: t.$1,
      unit: Units.fromText(unit)?.code ?? unit,
      rate: t.$2,
      gstRate: gst,
      amount: t.$3,
      arithmeticOk: true,
    );
  }
  // Not confirmed: keep what is fairly sure — the quantity (a number with a
  // unit right after it) and the amount (last number) — flagged for review.
  // Quantity and rate are both followed by a unit ("12 PAC 72.00 PAC"); a
  // size in the name may be too ("Milk 1 LTR"). With several, the quantity
  // is the second-to-last; with one, that one.
  final withUnit = (unitAfter.keys.where((i) => i < nums.length - 1).toList()..sort());
  final qi = withUnit.isEmpty ? null : (withUnit.length >= 2 ? withUnit[withUnit.length - 2] : withUnit.first);
  if (qi == null) return null;
  final qty = nums[qi].first, amount = nums.last.first;
  unit = unitAfter[qi] ?? unit;
  if (qty <= zero || amount <= qty) return null;
  return ReadLine(
    description: texts.join(' '),
    hsn: hsn,
    qty: qty,
    unit: Units.fromText(unit)?.code ?? unit,
    rate: amount / qty,
    gstRate: gst,
    amount: amount,
  );
}

bool _packWord(String w) => const {'nos', 'no', 'pac', 'pack', 'pkt', 'box', 'bag', 'tin', 'jar', 'btl', 'pcs', 'kgs', 'ctn', 'case'}
    .contains(w.toLowerCase().replaceAll(RegExp(r'[^a-z]'), ''));

/// qty × rate = amount using OCR-corrected readings; prefers the last number
/// as the amount. Accepted only if exactly one combination works.
(Rational, Rational, Rational)? _candidateTriple(List<List<Rational>> n) {
  final found = <(Rational, Rational, Rational)>{};
  {
    final k = n.length - 1; // the amount is the last number
    for (var i = 0; i < k; i++) {
      for (var j = i + 1; j < k; j++) {
        for (final a in n[k]) {
          for (final q in n[i]) {
            for (final r in n[j]) {
              if (q > zero && r > zero && a > zero && _lineClose(q * r, a)) found.add((q, r, a));
            }
          }
        }
      }
    }
  }
  return found.length == 1 ? found.single : null;
}
