import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';

const moduleIcons = {
  Module.billing: Icons.point_of_sale_outlined,
  Module.stock: Icons.inventory_2_outlined,
  Module.making: Icons.precision_manufacturing_outlined,
  Module.costing: Icons.calculate_outlined,
  Module.labels: Icons.label_outline,
  Module.credit: Icons.account_balance_wallet_outlined,
};

/// Settings → Features (master plan §4.3): switch modules on and off.
/// Off only hides screens; nothing is ever deleted.
class FeaturesScreen extends StatelessWidget {
  const FeaturesScreen({super.key});

  static Future<void> save(RiekiStore store, Set<Module> on) =>
      (store.db.update(store.db.businesses)..where((b) => b.id.equals(1))).write(BusinessesCompanion(modules: Value(modulesToText(on))));

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final on = store.modules.where(store.canUse).toSet();
    String names(Iterable<Module> ms) => ms.map((m) => moduleInfo[m]!.name).join(', ');

    Future<void> toggle(Module m, bool value) async {
      if (value) {
        final added = switchOn(on, m).difference({...on, m});
        final stockBack = switchOn(on, m).contains(Module.stock) && !on.contains(Module.stock) && store.movements.isNotEmpty;
        if (added.isNotEmpty || stockBack) {
          final ok = await _confirm(
            context,
            'Switch on ${moduleInfo[m]!.name}?',
            [
              if (added.isNotEmpty) '${moduleInfo[m]!.name} needs ${names(added)}, so ${added.length == 1 ? 'it is' : 'they are'} switched on too.',
              if (stockBack) 'Bills made while Stock was off did not change stock — count your shelf (Stock → Stock count) so it is right again.',
            ].join('\n\n'),
            'Switch on',
          );
          if (ok != true) return;
        }
        await save(store, switchOn(on, m));
        return;
      }
      final next = switchOff(on, m);
      if (!next.contains(Module.billing) && !next.contains(Module.stock)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Keep Billing or Stock on — Rieki needs one of them.')));
        return;
      }
      final also = alsoOff(on, m);
      final ok = await _confirm(
        context,
        'Hide ${moduleInfo[m]!.name}?',
        '${also.isEmpty ? '' : '${names(also)} ${also.length == 1 ? 'needs' : 'need'} it, so ${also.length == 1 ? 'it is' : 'they are'} hidden too. '}'
            '${m == Module.stock ? 'Bills will no longer change stock. ' : ''}'
            'Nothing is deleted — switch it on again any time and everything is still there.',
        'Hide',
      );
      if (ok == true) await save(store, next);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Features')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Switch on only what your business uses — Rieki stays simple. Switching off only hides; nothing is deleted.',
            style: t.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          for (final m in Module.values)
            if (store.canUse(m))
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: SwitchListTile(
                  secondary: Icon(moduleIcons[m]),
                  title: Text(moduleInfo[m]!.name),
                  subtitle: Text(
                    [
                      moduleInfo[m]!.description,
                      if (moduleInfo[m]!.needs.isNotEmpty) 'Needs ${names(moduleInfo[m]!.needs)}',
                    ].join('\n'),
                  ),
                  isThreeLine: moduleInfo[m]!.needs.isNotEmpty,
                  value: on.contains(m),
                  onChanged: (v) => toggle(m, v),
                ),
              ),
          const SizedBox(height: 8),
          Text('Coming later: Team (staff PIN and permissions), Locations (branches and godowns).', style: t.textTheme.bodySmall),
        ],
      ),
    );
  }
}

Future<bool?> _confirm(BuildContext context, String title, String body, String yes) => showDialog<bool>(
  context: context,
  builder: (c) => AlertDialog(
    title: Text(title),
    content: Text(body),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
      FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
    ],
  ),
);
