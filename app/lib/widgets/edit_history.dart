import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../data/store.dart';
import '../theme.dart';
import 'common.dart';

/// "Edited" section on a bill: each edit with its time, totals and reason;
/// tap to see the bill as it was before that edit (docs R19).
class EditHistory extends StatelessWidget {
  final String kind; // 'sale' | 'purchase'
  final int docId;
  const EditHistory({super.key, required this.kind, required this.docId});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final revs = store.revisionsOf(kind, docId);
    if (revs.isEmpty) return const SizedBox.shrink();
    String time(DateTime d) =>
        '${fmtDate(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        Text('Edited ${revs.length == 1 ? 'once' : '${revs.length} times'}', style: t.textTheme.titleSmall),
        for (final r in revs.reversed)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history, size: 20),
            title: Text('${time(r.at)} · ${inr(r.oldTotal)} → ${inr(r.newTotal)}'),
            subtitle: r.reason.isEmpty ? null : Text(r.reason),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showBefore(context, r.snapshot, time(r.at)),
          ),
      ],
    );
  }

  void _showBefore(BuildContext context, String snapshot, String when) {
    Map<String, dynamic> m;
    try {
      m = jsonDecode(snapshot) as Map<String, dynamic>;
    } catch (_) {
      m = {};
    }
    final lines = (m['lines'] as List?) ?? const [];
    final pays = (m['payments'] as List?) ?? const [];
    final charges = (m['otherCharges'] as List?) ?? const [];
    String money(Object? v) => v == null ? '' : inr(d('$v'));
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) {
        final t = Theme.of(c);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Before the edit on $when', style: t.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  [
                    if ((m['customer'] ?? m['supplier'] ?? '').toString().isNotEmpty)
                      '${m['customer'] ?? m['supplier']}',
                    if (m['date'] != null) fmtDate(DateTime.parse('${m['date']}')),
                    if ((m['billNo'] ?? '').toString().isNotEmpty) 'Bill ${m['billNo']}',
                  ].join(' · '),
                ),
                const Divider(height: 20),
                for (final l in lines.cast<Map>())
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${l['item']} · ${l['qty']} ${l['unit']} × ${money(l['price'] ?? l['rate'])}'
                            ' · GST ${l['gst']}%',
                          ),
                        ),
                        Text(money(l['taxable']), style: tabular),
                      ],
                    ),
                  ),
                for (final ch in charges.cast<Map>())
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Expanded(child: Text('${ch['name']}')),
                        Text(money(ch['amount']), style: tabular),
                      ],
                    ),
                  ),
                const Divider(height: 20),
                Row(
                  children: [
                    Expanded(child: Text('Total', style: t.textTheme.titleSmall)),
                    Text(money(m['total']), style: t.textTheme.titleSmall?.merge(tabular)),
                  ],
                ),
                if (pays.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Paid: ${[for (final p in pays.cast<Map>()) '${_mode('${p['mode']}')} ${money(p['amount'])}'].join(', ')}',
                    ),
                  )
                else
                  const Padding(padding: EdgeInsets.only(top: 6), child: Text('Nothing paid at billing')),
                if ((m['notes'] ?? '').toString().isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top: 6), child: Text('${m['notes']}')),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _mode(String m) => switch (m) {
    'cash' => 'Cash',
    'upi' => 'UPI',
    'card' => 'Card',
    'bank' => 'Bank',
    _ => m,
  };
}
