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

/// Settings → Features (master plan §4.3, docs/04): modules, business
/// switches and the words for making. Off only hides; nothing is deleted.
class FeaturesScreen extends StatelessWidget {
  const FeaturesScreen({super.key});

  static Future<void> save(RiekiStore store, Set<Module> on) =>
      (store.db.update(store.db.businesses)..where((b) => b.id.equals(1))).write(BusinessesCompanion(modules: Value(modulesToText(on))));

  /// Saves the switches, and the closest old industry for devices still on
  /// an older Rieki (they read only `packId`).
  static Future<void> saveSwitches(RiekiStore store, BusinessSwitches s) =>
      (store.db.update(store.db.businesses)..where((b) => b.id.equals(1))).write(
        BusinessesCompanion(switches: Value(s.toText()), packId: Value(legacyPackId(store.business!.type, s))),
      );

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final sw = store.switches;
    final makes = store.business?.type != BusinessType.reseller || store.uses(Module.making);
    Widget flag(IconData icon, String title, String detail, bool value, BusinessSwitches Function(bool) next) => Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(detail),
        value: value,
        onChanged: (v) => saveSwitches(store, next(v)),
      ),
    );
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
          const SizedBox(height: 16),
          Text('Your business', style: t.textTheme.titleSmall),
          const SizedBox(height: 8),
          flag(
            Icons.restaurant_outlined,
            'I sell food',
            'FSSAI number on bills, veg / non-veg mark, ingredients and allergens on labels',
            sw.sellsFood,
            (v) => sw.copyWith(sellsFood: v),
          ),
          flag(
            Icons.event_outlined,
            'Expiry dates',
            'New items track batches with expiry; alerts before goods expire',
            sw.expiry,
            (v) => sw.copyWith(expiry: v),
          ),
          flag(
            Icons.qr_code_2_outlined,
            'Serial / IMEI numbers',
            'A number for each piece: mobiles, appliances, machines',
            sw.serials,
            (v) => sw.copyWith(serials: v),
          ),
          flag(Icons.verified_user_outlined, 'Warranty', 'Warranty months on items and bills', sw.warranty,
              (v) => sw.copyWith(warranty: v)),
          if (makes) ...[
            const SizedBox(height: 16),
            Text('What do you call it?', style: t.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text('The words every screen, bill and report uses for what you make.', style: t.textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in Words.values)
                  ChoiceChip(
                    label: Text(wordSets[w]!.label),
                    selected: sw.words == w,
                    onSelected: (_) => saveSwitches(store, sw.copyWith(words: w)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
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
