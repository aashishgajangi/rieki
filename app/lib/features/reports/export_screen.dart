import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../../pro/pro_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:rieki_core/rieki_core.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/reports_service.dart';
import '../../data/store.dart';
import '../../export/accounts_export.dart';
import '../../export/tally_export.dart';
import '../../export/xlsx.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../billing/invoice_pdf.dart';

/// "Export for accountant": pick a filing period, see the key numbers, then
/// share an Excel workbook (all registers + GST summary) or a PDF summary.
class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});
  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  int index = 1; // last month: what is usually filed
  Period? custom;
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final presets = Period.exportPresets(DateTime.now());
    final p = custom ?? presets[index];
    final x = AccountsExport(store, p);
    final out = x.outward;
    final inw = x.inward;
    final net = netGstPayable(out.tax, inw.itc);
    final pnl = x.pnl;
    final noHsn = x.byHsn.$1.sorted.where((e) => e.$1.startsWith('(no HSN)')).length;

    Widget line(String k, String v, {bool bold = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(k)),
          Text(
            v,
            style: tabular.copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: color),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Export for accountant')),
      body: ListView(
        padding: EdgeInsets.symmetric(
          vertical: 16,
          horizontal: ((MediaQuery.sizeOf(context).width - 760) / 2).clamp(16, double.infinity),
        ),
        children: [
          Text(
            'Send your accountant one file with everything for GST returns and accounts: '
            'sales, purchases, returns, GST summary, profit & loss, payments, closing stock, and where stock came from and went.',
            style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Text('Period', style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, x) in presets.indexed)
                ChoiceChip(
                  label: Text(x.label),
                  selected: custom == null && i == index,
                  onSelected: (_) => setState(() {
                    index = i;
                    custom = null;
                  }),
                ),
              ChoiceChip(
                avatar: const Icon(Icons.date_range, size: 18),
                label: Text(custom == null ? 'Choose dates' : x.periodText),
                selected: custom != null,
                onSelected: (_) => _pickDates(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(x.periodText, style: t.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  line('Sales, before GST', inr(out.taxable)),
                  if (x.regular) ...[
                    line('GST collected', inr(out.tax)),
                    line('Input tax credit', inr(inw.itc)),
                    line(
                      net >= zero ? 'GST to pay (estimate)' : 'GST credit carried forward',
                      inr(net.abs()),
                      bold: true,
                    ),
                  ],
                  line('Purchases, before GST', inr(inw.tax.taxable)),
                  line(
                    'Net profit',
                    inr(pnl.netProfit),
                    bold: true,
                    color: pnl.netProfit >= zero ? RiekiColors.profit : RiekiColors.loss,
                  ),
                  const Divider(height: 20),
                  Text(x.countsText, style: t.textTheme.bodySmall),
                ],
              ),
            ),
          ),
          if (noHsn > 0) ...[
            const SizedBox(height: 12),
            const Banner2(
              'Some items sold have no HSN code. Add it in Items so the HSN summary is complete — '
              'the export still works.',
              error: false,
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: busy ? null : () async {
              if (await needPro(context, 'The Excel file for your accountant (GST-ready) is part of Rieki Pro. The PDF summary is free.')) _send(xlsx: true);
            },
            icon: const Icon(Icons.table_view_outlined),
            label: const Text('Excel file for accountant (.xlsx)'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: busy ? null : () => _send(xlsx: false),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('PDF summary'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () async {
                    if (await needPro(context, 'Tally files are part of Rieki Pro. The PDF summary is free.')) _sendTally();
                  },
                  icon: const Icon(Icons.account_tree_outlined),
                  label: const Text('Tally files (.xml)'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Ledger names for Tally',
                onPressed: busy ? null : _editLedgers,
                icon: const Icon(Icons.tune),
              ),
              IconButton(
                tooltip: 'How to import into Tally',
                onPressed: () => showHelp(context, 'Import into Tally', tallyHelp),
                icon: const Icon(Icons.help_outline),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Opens in Excel, Google Sheets or LibreOffice. Amounts are in ₹, rounded to paise; '
            'totals add up across sheets. GST to pay is an estimate — your accountant files the returns.',
            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: custom == null
          ? null
          : DateTimeRange(start: custom!.start, end: custom!.end.subtract(const Duration(days: 1))),
    );
    if (r == null) return;
    final s = DateTime(r.start.year, r.start.month, r.start.day);
    final e = DateTime(r.end.year, r.end.month, r.end.day + 1);
    setState(() => custom = Period('Custom', s, e));
  }

  Future<void> _sendTally() async {
    final store = AppScope.read(context);
    final p = custom ?? Period.exportPresets(DateTime.now())[index];
    final x = TallyExport(store, p);
    setState(() => busy = true);
    try {
      final biz = store.business?.name ?? 'Rieki';
      final vs = x.vouchers();
      if (vs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nothing to export in this period')));
        return;
      }
      final saved = await deliverFiles(
        [
          (exportFileName(biz, p, 'xml', kind: 'tally_1_ledgers'), utf8Bytes(x.mastersXml()), 'application/xml'),
          (exportFileName(biz, p, 'xml', kind: 'tally_2_vouchers'), utf8Bytes(x.vouchersXml()), 'application/xml'),
        ],
        text:
            '$biz — Tally import for ${AccountsExport(store, p).periodText} (${vs.length} vouchers). '
            'Import the ledgers file first, then the vouchers.',
      );
      if (saved != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved 2 files in $saved')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _editLedgers() async {
    final store = AppScope.read(context);
    final cur = TallyLedgers.parse(store.business?.tallyLedgers ?? '');
    final ctl = {for (final k in TallyLedgers.defaults.keys) k: TextEditingController(text: cur[k])};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ledger names for Tally'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Use the same names as in your accountant\'s Tally. '
                  'Write {rate} for one ledger per GST rate, e.g. "Sales {rate}%" becomes "Sales 5%".',
                ),
                const SizedBox(height: 8),
                for (final k in TallyLedgers.defaults.keys)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: TextField(
                      key: ValueKey('ledger-$k'),
                      controller: ctl[k],
                      decoration: InputDecoration(
                        labelText: TallyLedgers.labels[k],
                        hintText: TallyLedgers.defaults[k],
                        isDense: true,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              for (final k in ctl.keys) {
                ctl[k]!.text = TallyLedgers.defaults[k]!;
              }
            },
            child: const Text('Reset'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      await store.db.saveTallyLedgers(TallyLedgers({for (final e in ctl.entries) e.key: e.value.text}).toJson());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ledger names saved')));
      }
    }
    for (final c in ctl.values) {
      c.dispose();
    }
  }

  Future<void> _send({required bool xlsx}) async {
    final store = AppScope.read(context);
    final p = custom ?? Period.exportPresets(DateTime.now())[index];
    final x = AccountsExport(store, p);
    setState(() => busy = true);
    try {
      final name = exportFileName(store.business?.name ?? 'Rieki', p, xlsx ? 'xlsx' : 'pdf');
      final bytes = xlsx ? buildXlsx(x.sheets()) : await buildSummaryPdf(x);
      final saved = await deliverFile(
        bytes,
        name,
        xlsx ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' : 'application/pdf',
        text: '${store.business?.name ?? ''} — accounts for ${x.periodText}',
      );
      if (saved != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved $saved')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

const tallyHelp = [
  ('Two files', 'Ledgers (masters) and vouchers. Import the ledgers file first, then the vouchers file.'),
  (
    'In TallyPrime',
    'Open the company > Import > Masters > choose the ledgers file. '
        'If asked what to do with ledgers that already exist, choose to ignore duplicates. '
        'Then Import > Transactions > choose the vouchers file.',
  ),
  (
    'Ledger names',
    'Use the ledger names button (next to Tally files) to match your accountant\'s ledger names (for example "Sales 5%" — '
        'write "Sales {rate}%" for one ledger per GST rate).',
  ),
  (
    'Import each period once',
    'Importing the same period twice can create duplicate entries. Try the first import in a '
        'test company if your accountant prefers.',
  ),
  (
    'What is included',
    'Sales, credit notes, purchases, debit notes, money received, payments to suppliers and '
        'expenses — each one balanced, with bill-wise references. Stock items and opening '
        'balances are not included.',
  ),
];

String exportFileName(String business, Period p, String ext, {String kind = 'accounts'}) {
  String d(DateTime x) => '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
  final safe = business.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return '${safe.isEmpty ? 'Rieki' : safe}_${kind}_${d(p.start)}_to_${d(p.end.subtract(const Duration(days: 1)))}.$ext';
}

/// Several files at once. Phones: one share sheet. Desktop: pick a folder.
/// Returns the folder on desktop, null otherwise.
Future<String?> deliverFiles(List<(String name, Uint8List bytes, String mime)> files, {String? text}) async {
  if (Platform.isAndroid || Platform.isIOS) {
    final dir = Directory('${(await getTemporaryDirectory()).path}/exports');
    await dir.create(recursive: true);
    final xs = <XFile>[];
    for (final (name, bytes, mime) in files) {
      final f = File('${dir.path}/$name');
      await f.writeAsBytes(bytes, flush: true);
      xs.add(XFile(f.path, mimeType: mime));
    }
    await SharePlus.instance.share(ShareParams(files: xs, text: text));
    return null;
  }
  final folder = await getDirectoryPath(confirmButtonText: 'Save here');
  if (folder == null) return null;
  for (final (name, bytes, _) in files) {
    await File('$folder${Platform.pathSeparator}$name').writeAsBytes(bytes, flush: true);
  }
  return folder;
}

/// Phones: share sheet (WhatsApp, email, Drive…). Desktop: "Save as" dialog.
/// Returns the saved path on desktop, null otherwise.
Future<String?> deliverFile(Uint8List bytes, String name, String mime, {String? text}) async {
  if (Platform.isAndroid || Platform.isIOS) {
    final dir = Directory('${(await getTemporaryDirectory()).path}/exports');
    await dir.create(recursive: true);
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(f.path, mimeType: mime)],
        text: text,
      ),
    );
    return null;
  }
  final ext = name.split('.').last;
  final loc = await getSaveLocation(
    suggestedName: name,
    acceptedTypeGroups: [
      XTypeGroup(label: ext.toUpperCase(), extensions: [ext]),
    ],
  );
  if (loc == null) return null;
  await File(loc.path).writeAsBytes(bytes, flush: true);
  return loc.path;
}

Uint8List utf8Bytes(String s) => Uint8List.fromList(utf8.encode(s));

/// One-page PDF: P&L and GST summary for the period.
Future<Uint8List> buildSummaryPdf(AccountsExport x, {pw.ThemeData? theme}) async {
  final b = x.biz;
  final green = PdfColor.fromHex('#1F5C4A');
  final out = x.outward;
  final inw = x.inward;
  final net = netGstPayable(out.tax, inw.itc);
  final p = x.pnl;
  String r(Rational v) => inr(v);

  pw.Widget cell(String s, {bool bold = false, bool right = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    child: pw.Text(
      s,
      textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
      style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : null),
    ),
  );
  pw.Widget kvTable(List<(String, Rational, bool)> rows) => pw.Table(
    columnWidths: {0: const pw.FlexColumnWidth(3), 1: const pw.FlexColumnWidth(1.3)},
    border: pw.TableBorder(horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
    children: [
      for (final (k, v, bold) in rows)
        pw.TableRow(
          children: [
            cell(k, bold: bold),
            cell(r(v), bold: bold, right: true),
          ],
        ),
    ],
  );
  pw.Widget taxTable(String first, List<(String, TaxTotals)> rows, {TaxTotals? total}) => pw.Table(
    border: pw.TableBorder(horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
    columnWidths: {0: const pw.FlexColumnWidth(2.2)},
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          cell(first, bold: true),
          for (final h in ['Taxable', 'CGST', 'SGST', 'IGST', 'Total tax']) cell(h, bold: true, right: true),
        ],
      ),
      for (final (k, v) in [...rows, if (total != null) ('Total', total)])
        pw.TableRow(
          children: [
            cell(k, bold: k == 'Total'),
            for (final a in [v.taxable, v.cgst, v.sgst, v.igst, v.tax]) cell(r(a), right: true, bold: k == 'Total'),
          ],
        ),
    ],
  );
  pw.Widget h(String s) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
    child: pw.Text(
      s,
      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: green),
    ),
  );

  final cats = p.expenses.keys.toList()..sort();
  final doc = pw.Document(title: 'Accounts ${x.periodText}', author: b.name, theme: theme ?? await pdfTheme());
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => [
        pw.Text(
          b.name,
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: green),
        ),
        pw.Text(
          'Accounts summary · ${x.periodText}'
          '${(b.gstin ?? '').isEmpty ? '' : ' · GSTIN ${b.gstin}'}',
          style: const pw.TextStyle(fontSize: 10),
        ),
        h('Profit & Loss'),
        kvTable([
          ('Sales (before GST, net of returns)', p.sales, false),
          ('Less: cost of goods sold', p.costOfGoods, false),
          ('Gross profit', p.grossProfit, true),
          ('Less: channel commissions', p.commissions, false),
          ('Less: stock losses', p.stockLosses, false),
          for (final c in cats) ('Less: $c', p.expenses[c]!, false),
          ('Net profit', p.netProfit, true),
        ]),
        if (x.regular) ...[
          h('GST on sales by rate (net of credit notes)'),
          taxTable('GST rate', [for (final (k, v) in x.byRate.sorted) ('${qtyText(k)}%', v)], total: x.byRate.total),
          h('By type of supply'),
          taxTable('Type', [for (final (k, v) in x.byType.sorted) (k, v)]),
          h('GST payable (estimate)'),
          kvTable([
            ('Output tax on sales', out.tax, false),
            ('Input tax credit on purchases (net of debit notes)', inw.itc, false),
            (net >= zero ? 'GST to pay' : 'Credit carried forward', net.abs(), true),
          ]),
        ] else
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 12),
            child: pw.Text(
              b.gstScheme == GstScheme.composition
                  ? 'Composition scheme: no GST charged on sales; composition tax is paid on turnover '
                        '(${r(out.taxable)} in this period).'
                  : 'Not registered for GST.',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
        h('Counts'),
        pw.Text(x.countsText, style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 18),
        pw.Text(
          'Prepared by Rieki. Full registers are in the Excel export. Check before filing returns.',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
        ),
      ],
    ),
  );
  return doc.save();
}
