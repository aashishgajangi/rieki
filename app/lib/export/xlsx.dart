import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:rieki_core/rieki_core.dart';

/// Minimal Excel (.xlsx, Office Open XML) writer. Numbers are written from
/// exact decimal text — never through `double` — so ₹ values stay exact.
enum CellStyle { text, bold, money, moneyBold, date, qty, pct, title, note }

class Cell {
  final Object? value; // String, int, Rational, DateTime or null
  final CellStyle style;
  const Cell(this.value, [this.style = CellStyle.text]);
}

Cell t(String? s) => Cell(s ?? '');
Cell b(String s) => Cell(s, CellStyle.bold);
Cell money(Rational v, {bool bold = false}) => Cell(roundMoney(v), bold ? CellStyle.moneyBold : CellStyle.money);
Cell qtyCell(Rational v) => Cell(roundTo(v, qtyScale), CellStyle.qty);
Cell pctCell(Rational v) => Cell(v, CellStyle.pct);
Cell dateCell(DateTime d) => Cell(DateTime(d.year, d.month, d.day), CellStyle.date);
const blank = Cell(null);

class Sheet {
  final String name;
  final List<double> widths; // column widths in characters (layout only)
  final List<List<Cell>> rows = [];
  final Set<int> headerRows = {};
  Sheet(this.name, this.widths);

  void title(String s) => rows.add([Cell(s, CellStyle.title)]);
  void note(String s) => rows.add([Cell(s, CellStyle.note)]);
  void gap() => rows.add(const []);
  void header(List<String> cols) {
    headerRows.add(rows.length);
    rows.add([for (final c in cols) b(c)]);
  }

  void row(List<Cell> cells) => rows.add(cells);
}

/// Excel date serial (days since 1899-12-30), whole days only.
int excelSerial(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(1899, 12, 30)).inDays;

String _col(int i) {
  var n = i + 1;
  var s = '';
  while (n > 0) {
    final r = (n - 1) % 26;
    s = String.fromCharCode(65 + r) + s;
    n = (n - 1) ~/ 26;
  }
  return s;
}

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    // XML 1.0 forbids most control characters
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

/// Sheet names: ≤31 chars, none of []:*?/\ and unique.
List<String> safeSheetNames(List<String> names) {
  final out = <String>[];
  for (final n in names) {
    var s = n.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
    if (s.isEmpty) s = 'Sheet';
    if (s.length > 31) s = s.substring(0, 31);
    var u = s;
    var k = 2;
    while (out.any((o) => o.toLowerCase() == u.toLowerCase())) {
      final suf = ' ($k)';
      u = (s.length + suf.length > 31 ? s.substring(0, 31 - suf.length) : s) + suf;
      k++;
    }
    out.add(u);
  }
  return out;
}

String _cellXml(int r, int c, Cell cell) {
  final ref = '${_col(c)}${r + 1}';
  final s = cell.style.index;
  final v = cell.value;
  if (v == null) return cell.style == CellStyle.text ? '' : '<c r="$ref" s="$s"/>';
  if (v is Rational) {
    final scale = switch (cell.style) {
      CellStyle.qty => qtyScale,
      CellStyle.pct => 4,
      _ => moneyScale,
    };
    return '<c r="$ref" s="$s"><v>${fixed(roundTo(v, scale), scale)}</v></c>';
  }
  if (v is int) return '<c r="$ref" s="$s"><v>$v</v></c>';
  if (v is DateTime) return '<c r="$ref" s="$s"><v>${excelSerial(v)}</v></c>';
  return '<c r="$ref" s="$s" t="inlineStr"><is><t xml:space="preserve">${_esc('$v')}</t></is></c>';
}

String _sheetXml(Sheet sh) {
  final buf = StringBuffer(
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">',
  );
  final freeze = sh.headerRows.isEmpty ? null : sh.headerRows.reduce((a, b) => a < b ? a : b);
  // Freeze panes only when the sheet is one table (first header near the top).
  if (freeze != null && freeze <= 3 && sh.headerRows.length == 1) {
    buf.write(
      '<sheetViews><sheetView workbookViewId="0"><pane ySplit="${freeze + 1}" topLeftCell="A${freeze + 2}" '
      'activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>',
    );
  }
  if (sh.widths.isNotEmpty) {
    buf.write('<cols>');
    for (final (i, w) in sh.widths.indexed) {
      buf.write('<col min="${i + 1}" max="${i + 1}" width="$w" customWidth="1"/>');
    }
    buf.write('</cols>');
  }
  buf.write('<sheetData>');
  for (final (r, row) in sh.rows.indexed) {
    buf.write('<row r="${r + 1}">');
    for (final (c, cell) in row.indexed) {
      buf.write(_cellXml(r, c, cell));
    }
    buf.write('</row>');
  }
  buf.write('</sheetData></worksheet>');
  return buf.toString();
}

// Style indexes match CellStyle order.
const _styles =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
    '<numFmts count="4">'
    '<numFmt numFmtId="164" formatCode="#,##0.00"/>'
    '<numFmt numFmtId="165" formatCode="dd/mm/yyyy"/>'
    '<numFmt numFmtId="166" formatCode="#,##0.######"/>'
    '<numFmt numFmtId="167" formatCode="0.##"/>'
    '</numFmts>'
    '<fonts count="4">'
    '<font><sz val="11"/><name val="Calibri"/></font>'
    '<font><b/><sz val="11"/><name val="Calibri"/></font>'
    '<font><b/><sz val="14"/><name val="Calibri"/></font>'
    '<font><i/><sz val="10"/><color rgb="FF666666"/><name val="Calibri"/></font>'
    '</fonts>'
    '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
    '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
    '<cellXfs count="9">'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>' // text
    '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>' // bold
    '<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>' // money
    '<xf numFmtId="164" fontId="1" fillId="0" borderId="0" xfId="0" applyNumberFormat="1" applyFont="1"/>' // moneyBold
    '<xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>' // date
    '<xf numFmtId="166" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>' // qty
    '<xf numFmtId="167" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>' // pct
    '<xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/>' // title
    '<xf numFmtId="0" fontId="3" fillId="0" borderId="0" xfId="0" applyFont="1"/>' // note
    '</cellXfs>'
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
    '</styleSheet>';

Uint8List buildXlsx(List<Sheet> sheets, {String creator = 'Rieki'}) {
  final names = safeSheetNames([for (final s in sheets) s.name]);
  final a = Archive();
  void add(String path, String xml) {
    final bytes = utf8.encode(xml);
    a.addFile(ArchiveFile(path, bytes.length, bytes));
  }

  add(
    '[Content_Types].xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '${[for (var i = 1; i <= sheets.length; i++) '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'].join()}'
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
        '</Types>',
  );
  add(
    '_rels/.rels',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        '</Relationships>',
  );
  add(
    'docProps/core.xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:creator>${_esc(creator)}</dc:creator></cp:coreProperties>',
  );
  add(
    'xl/workbook.xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>'
        '${[for (final (i, n) in names.indexed) '<sheet name="${_esc(n)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'].join()}'
        '</sheets></workbook>',
  );
  add(
    'xl/_rels/workbook.xml.rels',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '${[for (var i = 1; i <= sheets.length; i++) '<Relationship Id="rId$i" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet$i.xml"/>'].join()}'
        '<Relationship Id="rId${sheets.length + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        '</Relationships>',
  );
  add('xl/styles.xml', _styles);
  for (final (i, s) in sheets.indexed) {
    add('xl/worksheets/sheet${i + 1}.xml', _sheetXml(s));
  }
  return Uint8List.fromList(ZipEncoder().encode(a));
}
