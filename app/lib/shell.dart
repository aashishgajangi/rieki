import 'features/team/team_screens.dart' show PersonButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemNavigator;

import 'package:rieki_core/rieki_core.dart' show Module, Right;

import 'data/store.dart';
import 'features/billing/billing_screen.dart';
import 'features/billing/customers_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/items/items_screen.dart';
import 'features/production/production_screen.dart';
import 'features/recipes/recipe_costing_screen.dart';
import 'features/purchase/purchase_screen.dart';
import 'features/reports/expenses_screen.dart';
import 'features/reports/reports_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/stock/stock_screen.dart';
import 'features/suppliers/suppliers_screen.dart';

class _Destination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder builder;

  /// Menu group: 0 Home · 1 daily work · 2 records · 3 reports & settings.
  /// The desktop menu leaves a gap between groups.
  final int group;
  const _Destination(this.label, this.icon, this.selectedIcon, this.builder, {this.group = 1});
}

List<_Destination> _destinations(RiekiStore store) => [
  _Destination('Home', Icons.space_dashboard_outlined, Icons.space_dashboard, (_) => const DashboardScreen(), group: 0),
  // Each section shows only for people with the right to use it (docs/09).
  if (store.uses(Module.billing) && store.may(Right.bill))
    _Destination('Billing', Icons.point_of_sale_outlined, Icons.point_of_sale, (_) => const BillingScreen()),
  if (store.uses(Module.making) && store.may(Right.stock))
    _Destination(
      'Production',
      Icons.precision_manufacturing_outlined,
      Icons.precision_manufacturing,
      (_) => const ProductionScreen(),
    ),
  if (store.uses(Module.stock) && store.may(Right.purchases))
    _Destination('Purchase', Icons.receipt_long_outlined, Icons.receipt_long, (_) => const PurchaseScreen()),
  if (store.uses(Module.stock) && store.may(Right.stock))
    _Destination('Stock', Icons.inventory_2_outlined, Icons.inventory_2, (_) => const StockScreen()),
  if (store.uses(Module.making) && store.may(Right.editItems))
    _Destination(
      '${store.pack.formulaTerm}s',
      Icons.science_outlined,
      Icons.science,
      (_) => const RecipeCostingScreen(),
    ),
  if ((store.uses(Module.billing) || store.uses(Module.credit)) && store.may(Right.bill))
    _Destination('Customers', Icons.people_outline, Icons.people, (_) => const CustomersScreen(), group: 2),
  if (store.may(Right.editItems))
    _Destination('Items', Icons.category_outlined, Icons.category, (_) => const ItemsScreen(), group: 2),
  if (store.uses(Module.stock) && store.may(Right.purchases))
    _Destination('Suppliers', Icons.local_shipping_outlined, Icons.local_shipping, (_) => const SuppliersScreen(), group: 2),
  if (store.may(Right.reports))
    _Destination('Reports', Icons.insights_outlined, Icons.insights, (_) => const ReportsScreen(), group: 3),
  if (store.may(Right.reports))
    _Destination(
    'Expenses',
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet,
    (_) => const ExpensesScreen(),
    group: 3,
  ),
  if (store.may(Right.settings))
    _Destination('Settings', Icons.settings_outlined, Icons.settings, (_) => const SettingsScreen(), group: 3),
];

/// Lets any screen switch the main section, e.g. ShellNav.go(context, 'Billing').
class ShellNav extends InheritedWidget {
  final void Function(String label) go_;
  const ShellNav({super.key, required this.go_, required super.child});

  static void go(BuildContext context, String label) => context.getInheritedWidgetOfExactType<ShellNav>()?.go_(label);

  @override
  bool updateShouldNotify(ShellNav old) => false;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  /// The open section, by name: switching a module on or off changes the
  /// menu, and a position number would then point at another section.
  String _current = 'Home';
  int _index = 0;
  List<_Destination> _dests = const [];

  /// Sections visited (kept short; Back goes to Home, see _onBack).
  final List<int> _history = [];
  DateTime? _lastBackOnHome;

  void _select(int i) {
    if (i == _index) return;
    setState(() {
      _history.add(_index);
      if (_history.length > 20) _history.removeAt(0);
      _index = i;
      _current = _dests[i].label;
    });
  }

  void _onBack() {
    // Android standard for bottom navigation: Back from any section → Home.
    if (_index != 0) {
      setState(() {
        _history.clear();
        _index = 0;
        _current = _dests.first.label;
      });
      return;
    }
    // On Home: ask for a second Back within 2 seconds to exit.
    final now = DateTime.now();
    if (_lastBackOnHome != null && now.difference(_lastBackOnHome!) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBackOnHome = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Press back again to exit'), duration: Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final dests = _dests = _destinations(store);
    _index = dests.indexWhere((d) => d.label == _current);
    if (_index < 0) {
      _index = 0; // its module was switched off
      _current = dests.first.label;
    }
    final wide = MediaQuery.sizeOf(context).width >= 840;
    void go(String label) {
      final i = dests.indexWhere((d) => d.label == label);
      if (i >= 0) _select(i);
    }

    final body = ShellNav(
      go_: go,
      child: Column(
        children: [
          Expanded(
            child: KeyedSubtree(
              key: ValueKey(_index),
              child: Builder(builder: dests[_index].builder),
            ),
          ),
        ],
      ),
    );
    final scheme = Theme.of(context).colorScheme;

    Widget guard(Widget child) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: child,
    );

    if (!wide) {
      // Phones: first four in the bar, the rest under "More".
      // Fewer than four sections (a cashier: Home, Billing, Customers): "More"
      // comes right after them, never in an empty section's place.
      final barCount = dests.length < 4 ? dests.length : 4;
      final inBar = _index < barCount ? _index : barCount;
      return guard(
        Scaffold(
          body: SafeArea(child: body),
          bottomNavigationBar: NavigationBar(
            selectedIndex: inBar,
            // Labels always: icons alone (batch, purchase) are easy to mix up.
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (i) async {
              if (i < barCount) return _select(i);
              final picked = await showModalBottomSheet<int>(
                context: context,
                showDragHandle: true,
                isScrollControlled: true,
                builder: (c) => SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    // Who is using Rieki (docs/09): switch person / lock.
                    const PersonButton(),
                    GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.95,
                      children: [
                        for (var j = barCount; j < dests.length; j++)
                          InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => Navigator.pop(c, j),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: scheme.primaryContainer,
                                  child: Icon(dests[j].icon, color: scheme.onPrimaryContainer),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  dests[j].label,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                      ],
                    ),
                  ),
                ),
              );
              if (picked != null) _select(picked);
            },
            destinations: [
              for (final d in dests.take(barCount))
                NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: d.label),
              const NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
            ],
          ),
        ),
      );
    }

    return guard(
      Scaffold(
        body: Row(
          // Pages fill the height and start at the top (a short page in a
          // SingleChildScrollView was centred vertically).
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A short window: the rail scrolls instead of overflowing.
            LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: IntrinsicHeight(
                    child: NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 12),
                child: Column(
                  children: [
                    Tooltip(
                      message: store.business?.name ?? 'Rieki',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset('assets/icon.png', width: 46, height: 46, semanticLabel: 'Rieki'),
                      ),
                    ),
                    // Who is using Rieki (docs/09): switch person / lock.
                    const PersonButton(compact: true),
                  ],
                ),
              ),
              destinations: [
                for (final (i, d) in dests.indexed)
                  NavigationRailDestination(
                    // A gap where a new group starts (work · records · reports).
                    padding: EdgeInsets.only(top: i > 0 && dests[i - 1].group != d.group ? 14 : 0),
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: Text(d.label),
                  ),
              ],
                    ),
                  ),
                ),
              ),
            ),
            VerticalDivider(width: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
