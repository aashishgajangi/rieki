import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:rieki_core/rieki_core.dart';
import 'package:xml/xml.dart';

/// A spreadsheet that could not be read, with a message for the owner.
class SheetReadError implements Exception {
  final String message;
  SheetReadError(this.message);
  @override
  String toString() => message;
}

/// Reads the first sheet of an .xlsx file or a .csv file into rows of
/// text. Number cells come back as exact decimal text: the float noise
/// Excel stores (12.300000000000001) is rounded to 6 decimals.
List<List<String>> readSheet(Uint8List bytes, String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.csv') || lower.endsWith('.txt')) return readCsv(_decodeText(bytes));
  if (lower.endsWith('.xls')) {
    throw SheetReadError('Old .xls files cannot be read. In Excel use File > Save As > Excel Workbook (.xlsx), or CSV.');
  }
  return readXlsx(bytes);
}

String _decodeText(Uint8List bytes) {
  var b = bytes;
  if (b.length >= 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF) b = b.sublist(3);
  try {
    return utf8.decode(b);
  } on FormatException {
    return latin1.decode(b); // Windows "ANSI" CSV
  }
}

/// RFC 4180 CSV: quoted fields, doubled quotes, newlines inside quotes.
/// Also accepts ';' or tab as the separator when the header uses them.
List<List<String>> readCsv(String text) {
  final firstLine = text.split('\n').first;
  final sep = [',', ';', '\t'].reduce((a, b) => firstLine.split(b).length > firstLine.split(a).length ? b : a);
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  var i = 0;
  void endField() {
    row.add(field.toString());
    field.clear();
  }

  void endRow() {
    endField();
    rows.add(row);
    row = <String>[];
  }

  while (i < text.length) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"' && field.isEmpty) {
      quoted = true;
    } else if (c == sep) {
      endField();
    } else if (c == '\r') {
      // ignore; '\n' ends the row
    } else if (c == '\n') {
      endRow();
    } else {
      field.write(c);
    }
    i++;
  }
  if (field.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

List<List<String>> readXlsx(Uint8List bytes) {
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw SheetReadError('This file is not an Excel workbook (.xlsx).');
  }
  XmlDocument? doc(String path) {
    final f = zip.findFile(path);
    if (f == null) return null;
    try {
      return XmlDocument.parse(utf8.decode(f.content));
    } catch (_) {
      throw SheetReadError('The Excel file is damaged ($path).');
    }
  }

  // First sheet in workbook order → its file via the relationships.
  var sheetPath = 'xl/worksheets/sheet1.xml';
  final wb = doc('xl/workbook.xml');
  final rels = doc('xl/_rels/workbook.xml.rels');
  final first = wb?.findAllElements('sheet').firstOrNull;
  final rid = first?.attributes.where((a) => a.name.local == 'id').firstOrNull?.value;
  if (rid != null && rels != null) {
    final target = rels.findAllElements('Relationship').where((r) => r.getAttribute('Id') == rid).firstOrNull;
    final tgt = target?.getAttribute('Target');
    if (tgt != null) sheetPath = tgt.startsWith('/') ? tgt.substring(1) : 'xl/$tgt';
  }
  final sheet = doc(sheetPath);
  if (sheet == null) throw SheetReadError('No sheet found in this Excel file.');

  final shared = <String>[
    for (final si in doc('xl/sharedStrings.xml')?.findAllElements('si') ?? const <XmlElement>[]) _text(si),
  ];

  final rows = <List<String>>[];
  for (final r in sheet.findAllElements('row')) {
    final rowNo = int.tryParse(r.getAttribute('r') ?? '');
    final index = rowNo != null ? rowNo - 1 : rows.length;
    while (rows.length < index) {
      rows.add(<String>[]);
    }
    final cells = <String>[];
    for (final c in r.findElements('c')) {
      final ref = c.getAttribute('r');
      final col = ref == null ? cells.length : _colIndex(ref);
      while (cells.length < col) {
        cells.add('');
      }
      final type = c.getAttribute('t') ?? 'n';
      final v = c.getElement('v')?.innerText ?? '';
      final String value = switch (type) {
        's' => (int.tryParse(v) ?? -1) >= 0 && int.parse(v) < shared.length ? shared[int.parse(v)] : '',
        'inlineStr' => c.getElement('is') == null ? '' : _text(c.getElement('is')!),
        'b' => v == '1' ? 'TRUE' : 'FALSE',
        'n' => cleanNumber(v),
        _ => v, // str (formula text), e (error)
      };
      if (cells.length == col) {
        cells.add(value);
      } else {
        cells[col] = value;
      }
    }
    if (rows.length == index) {
      rows.add(cells);
    } else {
      rows[index] = cells;
    }
  }
  return rows;
}

/// Text of a shared/inline string, skipping phonetic hints (rPh).
String _text(XmlElement e) {
  final b = StringBuffer();
  for (final t in e.findAllElements('t')) {
    if (t.ancestors.whereType<XmlElement>().any((a) => a.name.local == 'rPh')) continue;
    b.write(t.innerText);
  }
  return b.toString();
}

int _colIndex(String ref) {
  var n = 0;
  for (final ch in ref.codeUnits) {
    if (ch < 65 || ch > 90) break;
    n = n * 26 + (ch - 64);
  }
  return n - 1;
}

/// "12.300000000000001" → "12.3", "1.5E-3" → "0.0015". Non-numbers are
/// returned unchanged.
String cleanNumber(String v) {
  final s = v.trim();
  if (s.isEmpty) return s;
  final r = parseDecimal(s);
  if (r == null) return s;
  var out = fixed(roundTo(r, 6), 6);
  if (out.contains('.')) out = out.replaceFirst(RegExp(r'\.?0+$'), '');
  return out == '-0' ? '0' : out;
}

/// Exact decimal from text like "1,250.50", "₹ 40", "1.5E-3", "12%".
/// Returns null when it is not a number.
Rational? parseDecimal(String text) {
  var s = text.trim().replaceAll(',', '').replaceAll('₹', '').replaceAll(' ', '');
  if (s.toLowerCase().startsWith('rs.')) s = s.substring(3);
  if (s.toLowerCase().startsWith('rs')) s = s.substring(2);
  if (s.endsWith('%')) s = s.substring(0, s.length - 1);
  final m = RegExp(r'^([+-]?)(\d+\.?\d*|\.\d+)(?:[eE]([+-]?\d+))?$').firstMatch(s);
  if (m == null) return null;
  var r = d(m.group(2)!.endsWith('.') ? '${m.group(2)}0' : (m.group(2)!.startsWith('.') ? '0${m.group(2)}' : m.group(2)!));
  final e = int.tryParse(m.group(3) ?? '0') ?? 0;
  if (e.abs() > 30) return null;
  final p = Rational(BigInt.from(10).pow(e.abs()));
  r = e >= 0 ? r * p : r / p;
  return m.group(1) == '-' ? -r : r;
}
