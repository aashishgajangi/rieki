import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../data/store.dart';
import '../main.dart' show AppHost;
import '../theme.dart';
import '../widgets/common.dart';
import 'licence.dart';
import 'play_billing.dart';
import 'pro_service.dart';

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

/// Opens the Rieki Pro screen; [reason] says what needed Pro.
Future<void> showPro(BuildContext context, {String? reason}) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProScreen(reason: reason)));

/// True if Pro is active; otherwise explains and opens the Pro screen.
Future<bool> needPro(BuildContext context, String reason) async {
  if (AppScope.read(context).pro.isPro) return true;
  await showPro(context, reason: reason);
  return context.mounted && AppScope.read(context).pro.isPro;
}

const _rows = [
  ('Costing, recipes, production, stock', true, true),
  ('Purchases and GST billing', true, true),
  ('Profit & loss, backup, PDF exports', true, true),
  ('Devices', '1', 'Up to 3, synced over Wi-Fi'),
  ('Read supplier bills from photo / PDF', '$freeBillReadsPerMonth a month', 'Unlimited'),
  ('Accountant exports (Excel GST, Tally)', false, true),
];

class ProScreen extends StatefulWidget {
  final String? reason;
  const ProScreen({super.key, this.reason});
  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  int? readsLeft;
  String? message;
  bool messageIsError = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ProService(AppScope.read(context)).billReadsLeft().then((v) => mounted ? setState(() => readsLeft = v) : null);
  }

  Future<void> _openLicence() async {
    final store = AppScope.read(context);
    // Android filters by file type, and ".rieki-licence" has none: the file
    // showed greyed out (2026-11-26). Accept any file there; the signature
    // check below refuses anything that is not a licence.
    final f = await openFile(
      acceptedTypeGroups: [
        Platform.isAndroid
            ? const XTypeGroup(label: 'Rieki licence')
            : const XTypeGroup(label: 'Rieki licence', extensions: ['rieki-licence', 'json', 'txt']),
      ],
    );
    if (f == null) return;
    try {
      final l = await ProService(store).applyLicence(await f.readAsString());
      setState(() {
        message = 'Rieki Pro is on: ${l.business.isEmpty ? '' : '${l.business}, '}${l.devices} devices, until ${_date(l.until)}.';
        messageIsError = false;
      });
    } on LicenceError catch (e) {
      setState(() {
        message = e.message;
        messageIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final play = AppHost.of(context)?.play;
    final t = Theme.of(context);
    final s = store.pro;
    final now = DateTime.now();

    Widget cell(Object v, {bool pro = false}) => switch (v) {
      true => Icon(Icons.check_circle, color: pro ? RiekiColors.profit : t.colorScheme.onSurfaceVariant, size: 20),
      false => Icon(Icons.remove, color: t.colorScheme.outline, size: 20),
      _ => Text('$v', textAlign: TextAlign.center, style: t.textTheme.bodySmall?.copyWith(fontWeight: pro ? FontWeight.w600 : null)),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Rieki Pro')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.reason != null && !s.isPro) ...[Banner2(widget.reason!, error: false), const SizedBox(height: 12)],
          Card(
            color: s.isPro ? t.colorScheme.primaryContainer : null,
            child: ListTile(
              leading: Icon(s.isPro ? Icons.workspace_premium : Icons.person_outline, size: 34),
              title: Text(switch (s.plan) {
                ProPlan.pro => 'Rieki Pro',
                ProPlan.grace => 'Rieki Pro has ended',
                ProPlan.free => 'Free',
              }, style: t.textTheme.titleLarge),
              subtitle: Text(switch (s.plan) {
                ProPlan.pro =>
                  '${s.source == 'play' ? 'Google Play subscription' : 'Licence ${store.proRecord?.licenceId ?? ''}'} · '
                      '${s.devices} devices · ${s.source == 'play' ? 'renews through Google Play' : 'until ${_date(s.until!)}'}',
                ProPlan.grace => 'Pro features keep working until ${_date(s.until!)}. Renew to keep them.',
                ProPlan.free => readsLeft == null ? 'One device' : 'One device · $readsLeft bill reads left this month',
              }),
            ),
          ),
          if (s.remind(now) && s.plan == ProPlan.pro)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Banner2('Pro ends on ${_date(s.until!)}. Renew so your devices keep syncing.', error: false),
            ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Table(
                columnWidths: const {0: FlexColumnWidth(2.2), 1: FlexColumnWidth(1), 2: FlexColumnWidth(1.3)},
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    children: [
                      const SizedBox(),
                      Text('Free', textAlign: TextAlign.center, style: t.textTheme.titleSmall),
                      Text('Pro', textAlign: TextAlign.center, style: t.textTheme.titleSmall?.copyWith(color: RiekiColors.profit)),
                    ],
                  ),
                  for (final (name, free, pro) in _rows)
                    TableRow(
                      children: [
                        Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Text(name)),
                        cell(free),
                        cell(pro, pro: true),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your data is never locked: if Pro ends, everything stays readable and exportable on every device.',
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          if (PlayBilling.supported && play != null)
            ListenableBuilder(
              listenable: play,
              builder: (context, _) {
                final playActive = s.isPro && s.source == 'play';
                Widget plan(String id, String per, String? note) {
                  final p = play.plans[id];
                  if (p == null) return const SizedBox.shrink();
                  final yearly = id == 'yearly';
                  final trial = PlayBilling.hasTrial(p) ? ' · 14 days free' : '';
                  final label = '${p.price} $per$trial';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: yearly
                        ? FilledButton(
                            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
                            onPressed: playActive || play.busy ? null : () => play.buy(id),
                            child: Column(
                              children: [
                                Text(label, style: const TextStyle(fontSize: 16)),
                                if (note != null) Text(note, style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                          )
                        : OutlinedButton(
                            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                            onPressed: playActive || play.busy ? null : () => play.buy(id),
                            child: Text(label),
                          ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (playActive)
                      const Banner2('Subscribed through Google Play.', error: false)
                    else ...[
                      plan('yearly', 'a year', play.plans.containsKey('monthly') ? 'Best value — about 33% less than monthly' : null),
                      plan('monthly', 'a month', null),
                    ],
                    Text(
                      'Paid and managed by Google Play. Cancel any time in Play Store → Payments & subscriptions.',
                      style: t.textTheme.bodySmall,
                    ),
                    if (play.error != null) ...[const SizedBox(height: 8), Banner2(play.error!)],
                  ],
                );
              },
            )
          else
            Text(
              'Buy Rieki Pro at rieki.app/pricing — you get a licence file by email. Open it here.',
              style: t.textTheme.bodyMedium,
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _openLicence,
            icon: const Icon(Icons.key_outlined),
            label: const Text('I have a licence file'),
          ),
          if (message != null) ...[const SizedBox(height: 10), Banner2(message!, error: messageIsError)],
        ],
      ),
    );
  }
}
