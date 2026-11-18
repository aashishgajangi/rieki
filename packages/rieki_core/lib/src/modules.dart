import 'packs.dart';

/// Modules (master plan §4.3): what a business sees. "Modular inside,
/// focused outside" — each business switches on only what it needs.
/// Switching a module off only hides it; no data is ever deleted.
/// Stored by name — append new values at the end.
enum Module { billing, stock, making, costing, labels, credit }

class ModuleInfo {
  final Module module;
  final String name;

  /// One line in plain words: what the owner gets.
  final String description;

  /// Needs every one of these on.
  final Set<Module> needs;

  /// Needs at least one of these on (empty = no such need).
  final Set<Module> needsAnyOf;

  const ModuleInfo(this.module, this.name, this.description, {this.needs = const {}, this.needsAnyOf = const {}});
}

const moduleInfo = {
  Module.billing: ModuleInfo(
    Module.billing,
    'Billing',
    'GST bills, payments, returns, printing and discounts',
    // Until bills can sell items that are not stocked (Phase 1 step 6).
    needs: {Module.stock},
  ),
  Module.stock: ModuleInfo(Module.stock, 'Stock', 'Purchases, suppliers, batches, expiry, counts and stock reports'),
  Module.making: ModuleInfo(
    Module.making,
    'Making',
    'Recipes and production batches: materials used, output and wastage',
    needs: {Module.stock, Module.costing},
  ),
  Module.costing: ModuleInfo(Module.costing, 'Costing', 'Real cost per item, margins, profit and price suggestions'),
  Module.labels: ModuleInfo(Module.labels, 'Labels', 'Packing labels with barcode, price and dates'),
  Module.credit: ModuleInfo(
    Module.credit,
    'Credit',
    'Customer and supplier dues: sell or buy now, pay later',
    needsAnyOf: {Module.billing, Module.stock},
  ),
};

/// What a business of this industry starts with when it has not chosen.
Set<Module> defaultModules(IndustryPack pack) => {
      Module.billing,
      Module.stock,
      Module.costing,
      Module.credit,
      if (pack.production) Module.making,
      if (pack.foodLabels) Module.labels,
    };

bool _ok(Set<Module> on, Module m) {
  final i = moduleInfo[m]!;
  return on.containsAll(i.needs) && (i.needsAnyOf.isEmpty || i.needsAnyOf.any(on.contains));
}

/// Turns [m] on together with everything it needs.
Set<Module> switchOn(Set<Module> on, Module m) {
  final out = {...on, m};
  var changed = true;
  while (changed) {
    changed = false;
    for (final x in out.toList()) {
      final i = moduleInfo[x]!;
      for (final n in i.needs) {
        if (out.add(n)) changed = true;
      }
      if (i.needsAnyOf.isNotEmpty && !i.needsAnyOf.any(out.contains)) {
        out.add(i.needsAnyOf.first);
        changed = true;
      }
    }
  }
  return out;
}

/// Turns [m] off, and every module that cannot work without it.
Set<Module> switchOff(Set<Module> on, Module m) {
  final out = {...on}..remove(m);
  var changed = true;
  while (changed) {
    changed = false;
    for (final x in out.toList()) {
      if (!_ok(out, x)) {
        out.remove(x);
        changed = true;
      }
    }
  }
  return out;
}

/// Modules that would also go off with [m] (to tell the owner first).
Set<Module> alsoOff(Set<Module> on, Module m) => on.difference(switchOff(on, m))..remove(m);

/// Stored as "billing,stock,…"; null or unreadable → null (use defaults).
Set<Module>? modulesFromText(String? s) {
  if (s == null) return null;
  final byName = {for (final m in Module.values) m.name: m};
  return {
    for (final p in s.split(','))
      if (byName[p.trim()] != null) byName[p.trim()]!,
  };
}

String modulesToText(Set<Module> on) => [for (final m in Module.values) if (on.contains(m)) m.name].join(',');

/// Onboarding answers → modules (master plan §4.4). Billing and Stock are
/// always on for now (Billing needs Stock until non-stock items).
Set<Module> modulesFromAnswers({
  required IndustryPack pack,
  required bool makes,
  required bool profit,
  required bool labels,
  required bool credit,
}) {
  var on = {Module.billing, Module.stock};
  if (profit) on = switchOn(on, Module.costing);
  if (makes) on = switchOn(on, Module.making);
  if (labels && pack.foodLabels) on = switchOn(on, Module.labels);
  if (credit) on = switchOn(on, Module.credit);
  return on;
}
