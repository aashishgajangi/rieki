import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/store.dart';
import '../../data/reports_service.dart' show Period;
import '../../export/accounts_export.dart';
import '../../data/db.dart' show CountersCompanion, DeviceRole;
import '../../shell.dart' show ShellNav;
import '../../theme.dart';
import '../settings/companies_screen.dart' show CompanySwitcher;
import '../../main.dart' show companies;
import '../team/team_screens.dart' show PersonButton;
import '../../widgets/common.dart';
import '../../widgets/help_texts.dart';
import '../../data/backup_service.dart';
import '../items/item_editor.dart';
import '../stock/opening_stock_screen.dart';
import '../items/set_price_dialog.dart';
import '../production/production_screen.dart' show RunEditor;
import '../purchase/purchase_screen.dart' show PurchaseEditor;
import '../settings/devices_screen.dart' show DevicesScreen;
import '../recipes/recipe_wizard.dart' show showRecipeWizard;

/// One step of the getting-started checklist.
class _Step {
  final String title;
  final String why;
  final bool done;
  final String action;
  final VoidCallback onTap;

  /// Skipped by the owner ("not for me / later") — counts as done.
  final bool skipped;
  final VoidCallback? onSkip;

  /// Button kept once the step is done, for steps you keep adding to
  /// ("Add more" raw materials) — done is the minimum, not the end.
  final String? more;
  const _Step(this.title, this.why, this.done, this.action, this.onTap, {this.skipped = false, this.onSkip, this.more});
}

/// Home: what to do next, quick actions, and today's numbers.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final pack = store.pack;
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => w));
    void go(String label) => ShellNav.go(context, label);

    // What is sold: made products, or in a shop (no Making) every item.
    final products = store.activeItems.where((i) => !store.uses(Module.making) || i.kind != ItemKind.purchased).toList();
    final bought = store.activeItems.where((i) => i.kind != ItemKind.manufactured).toList();
    final billing = store.uses(Module.billing), stock = store.uses(Module.stock), making = store.uses(Module.making);
    final costing = store.showsProfit, credit = store.uses(Module.credit);
    final steps = <_Step>[
      if (stock)
        _Step(
        // Words from the industry pack: "ingredients", "components", "items".
        // (Makers keep the old title: skipped steps are remembered by title.)
        '${making ? 'Add your raw materials' : 'Add your items'}${bought.isEmpty ? '' : ' (${bought.length} added)'}',
        making
            ? 'Everything you buy: ${pack.inputTerm} and packing, with cost per kg or piece. Add at least 3 to continue.'
            : 'Each product you sell, with its selling price (and what it costs you, if you know). Add at least 3 to continue.',
        bought.length >= 3,
        'Add item',
        () => showEditor(context, const ItemEditor()),
        more: 'Add more',
      ),
      if (stock)
        _Step(
        'Enter opening stock',
        'What is on your shelf today, with its cost. Skip if you are starting with no stock.',
        store.movements.any((m) => m.type == MovementType.opening) || store.purchaseBills.isNotEmpty,
        'Enter stock',
        () => push(const OpeningStockScreen()),
      ),
      if (making)
        _Step(
          'Create a ${pack.formulaTerm.toLowerCase()}',
          'List every ${pack.inputTerm.replaceAll('ingredients', 'ingredient').replaceAll('components', 'component')} for one '
              '${pack.runTerm.toLowerCase()}, plus packing, power and labour — Rieki shows the real cost per piece and per kg.',
          store.formulas.any((f) => store.linesOf(f.id).length >= 2),
          'Make a ${pack.formulaTerm.toLowerCase()}',
          () => showRecipeWizard(context),
          more: 'Make another',
        ),
      if (stock)
        _Step(
        'Enter a purchase bill',
        'Your stock and true costs come from real bills (freight included).',
        store.purchaseBills.any((b) => !b.reversed),
        'New purchase',
        () => push(const PurchaseEditor()),
      ),
      if (making)
        _Step(
          'Record a production ${pack.runTerm.toLowerCase()}',
          'What you used and what came out — finished goods go into stock.',
          store.runs.any((r) => !r.reversed),
          'Record ${pack.runTerm.toLowerCase()}',
          store.formulas.isEmpty ? () => go('${pack.formulaTerm}s') : () => push(const RunEditor()),
        ),
      if (billing)
        _Step(
        'Set selling prices',
        'Pick a margin — Rieki suggests the price from your cost.',
        products.isNotEmpty && products.every((i) => i.salePrice != null),
        'Set price',
        () async {
          final next = products.where((i) => i.salePrice == null).firstOrNull;
          if (next != null) {
            await showSetPrice(context, store, next);
          } else {
            go('Items');
          }
        },
      ),
      if (billing)
        _Step(
        'Make your first bill',
        costing ? 'Sell, share the bill on WhatsApp, and see your profit.' : 'Sell and share the bill on WhatsApp.',
        store.sales.isNotEmpty,
        'Open billing',
        () => go('Billing'),
      ),
    ];
    // Any step can be skipped — real life isn't always 100% (owner, 2026-11-10).
    String key(_Step s) => 'skip:${s.title.replaceAll(RegExp(r' \(.*\)$'), '')}';
    bool isSkipped(_Step s) => store.counters.any((c) => c.key == key(s));
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      final sk = !s.done && isSkipped(s);
      steps[i] = _Step(
        s.title,
        s.why,
        s.done || sk,
        s.action,
        s.onTap,
        skipped: sk,
        more: s.more,
        onSkip: s.done ? null : () => store.db.into(store.db.counters).insertOnConflictUpdate(CountersCompanion.insert(key: key(s), value: 1)),
      );
    }
    final doneCount = steps.where((s) => s.done).length;
    final allDone = doneCount == steps.length;

    // Today
    final now = DateTime.now();
    bool isToday(DateTime d) => d.year == now.year && d.month == now.month && d.day == now.day;
    final todays = store.sales.where((s) => !s.cancelled && isToday(s.date)).toList();
    final todayReturns = store.creditNotes.where((c) => isToday(c.date)).toList();
    final todaySales = sumOf(todays.map((s) => s.total)) - sumOf(todayReturns.map((c) => c.total));
    final todayProfit =
        sumOf(todays.map((s) => s.taxable - s.costOfGoods - s.commission)) -
        sumOf(todayReturns.map((c) => c.taxable - c.restockedCost));
    final toCollect = sumOf(store.customers.map((c) => maxR(store.salesSvc.outstanding(c.id), zero)));
    final expiring = store.activeItems.where((i) {
      final e = store.nearestExpiry(i.id);
      return e != null && daysFromToday(e) <= 7;
    }).length;
    final low = store.lowStockItems.length;

    final wide = MediaQuery.sizeOf(context).width >= 900;
    final quick = _QuickActions(
      highlightFirst: !billing || store.sales.isNotEmpty || products.any((i) => i.salePrice != null),
      actions: [
        if (billing) ('New bill', Icons.point_of_sale, () => go('Billing')),
        if (making)
          (
            'Record ${pack.runTerm.toLowerCase()}',
            Icons.precision_manufacturing,
            store.formulas.isEmpty ? () => go('${pack.formulaTerm}s') : () => push(const RunEditor()),
          ),
        if (stock) ('New purchase', Icons.receipt_long, () => push(const PurchaseEditor())),
        if (credit) ('Money received', Icons.payments, () => go('Customers')),
      ],
    );
    final today = _TodayPanel(
      tiles: [
        if (billing)
        (
          'Today\'s sales',
          inr(todaySales),
          '${todays.length} bill${todays.length == 1 ? '' : 's'}',
          null,
          () => go('Billing'),
        ),
        if (billing && costing) ('Today\'s profit', inr(todayProfit), 'after cost of goods', RiekiColors.profit, null),
        if (credit && billing)
        (
          'To collect',
          inr(toCollect),
          'credit given',
          toCollect > zero ? RiekiColors.loss : null,
          () => go('Customers'),
        ),
        if (credit && stock)
        (
          'To pay suppliers',
          inr(store.payables.totalOwed),
          'you owe',
          store.payables.totalOwed > zero ? RiekiColors.loss : null,
          () => go('Suppliers'),
        ),
        if (stock)
        (
          'Stock alerts',
          '${expiring + low}',
          '$low low · $expiring expiring',
          expiring + low > 0 ? Colors.deepOrange : null,
          () => go('Stock'),
        ),
      ],
    );

    // Not on India time: "today" and dates here would be off (2026-11-26).
    final clockNote = store.business == null ? null : clockWarning(DateTime.now().timeZoneOffset);
    return SingleChildScrollView(
      padding: EdgeInsets.all(wide ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Welcome, ${store.business?.name ?? ''}',
            subtitle: allDone ? 'Here is your business today.' : 'Let\'s set up Rieki together — one step at a time.',
            help: store.uses(Module.making) ? Help.home : Help.homeShop,
          ),
          // Several companies (docs/11): switch here.
          if (companies.list.length > 1) ...[const SizedBox(height: 8), const Align(alignment: Alignment.centerLeft, child: CompanySwitcher())],
          // Who is logged in, with Log out (docs/09): one tap away on Home.
          if (store.teamOn && store.currentStaff != null) ...[const SizedBox(height: 10), const PersonButton()],
          if (clockNote != null) ...[
            const SizedBox(height: 12),
            Banner2(clockNote),
          ],
          if (store.syncProblems.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.sync_problem),
                title: Text(
                  store.device?.role == DeviceRole.helper
                      ? '${store.syncProblems.length} ${store.syncProblems.length == 1 ? 'entry was' : 'entries were'} not taken in by the main device'
                      : '${store.syncProblems.length} ${store.syncProblems.length == 1 ? 'entry' : 'entries'} from other devices need attention',
                ),
                subtitle: Text(
                  store.device?.role == DeviceRole.helper
                      ? 'Fix it on the main device — tap to see why'
                      : 'Not in the book yet — tap to see why',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DevicesScreen())),
              ),
            ),
          ],
          const SizedBox(height: 18),
          quick,
          const SizedBox(height: 18),
          if (!allDone) ...[_Checklist(steps: steps, done: doneCount), const SizedBox(height: 18)],
          today,
          if (store.business?.gstScheme == GstScheme.regular) _GstMoneyCard(store: store),
          if (store.purchaseBills.isNotEmpty || store.sales.isNotEmpty) ...[
            const SizedBox(height: 18),
            _BackupReminder(onTap: () => go('Settings')),
          ],
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final List<(String, IconData, VoidCallback)> actions;
  /// The first action (New bill) stands out only once there is something
  /// to sell; before that, the Getting started step leads.
  final bool highlightFirst;
  const _QuickActions({required this.actions, this.highlightFirst = true});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        final perRow = c.maxWidth < 600 ? 2 : actions.length;
        final w = (c.maxWidth - 12 * (perRow - 1)) / perRow;
        // Grows with the phone's font size (large text never overflows).
        final k = MediaQuery.textScalerOf(context).scale(16) / 16;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (i, (label, icon, onTap)) in actions.indexed)
              SizedBox(
                width: w,
                height: 92 * (k < 1 ? 1 : k) + 4,
                child: Material(
                  color: i == 0 && highlightFirst ? t.colorScheme.primary : t.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(icon, color: i == 0 && highlightFirst ? t.colorScheme.onPrimary : t.colorScheme.onPrimaryContainer),
                          Text(
                            label,
                            style: t.textTheme.titleSmall?.copyWith(
                              color: i == 0 && highlightFirst ? t.colorScheme.onPrimary : t.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Getting started: the next step and the steps you keep adding to are
/// shown; the rest fold away ("Show all steps"), so today's numbers stay in
/// view while setup is still going.
class _Checklist extends StatefulWidget {
  final List<_Step> steps;
  final int done;
  const _Checklist({required this.steps, required this.done});

  @override
  State<_Checklist> createState() => _ChecklistState();
}

class _ChecklistState extends State<_Checklist> {
  bool showAll = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final steps = widget.steps, done = widget.done;
    final next = steps.indexWhere((s) => !s.done);
    bool shown(int i) => showAll || i == next || (steps[i].done && !steps[i].skipped && steps[i].more != null);
    final hidden = [for (var i = 0; i < steps.length; i++) if (!shown(i)) i].length;
    // Narrow phone or large text: the step's button goes under its text.
    final k = MediaQuery.textScalerOf(context).scale(16) / 16;
    final stacked = MediaQuery.sizeOf(context).width / k < 420;
    Widget? action(int i, _Step s) => s.done && !s.skipped && s.more != null
        ? OutlinedButton.icon(onPressed: s.onTap, icon: const Icon(Icons.add, size: 18), label: Text(s.more!))
        : !s.done
        ? (i == next ? FilledButton(onPressed: s.onTap, child: Text(s.action)) : TextButton(onPressed: s.onTap, child: Text(s.action)))
        : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.flag_outlined, color: t.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text('Getting started', style: t.textTheme.titleMedium)),
                Text('$done of ${steps.length} done', style: t.textTheme.labelLarge),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: done / steps.length, minHeight: 6),
            ),
            const SizedBox(height: 8),
            for (final (i, s) in steps.indexed)
              if (shown(i))
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: i == next ? t.colorScheme.primaryContainer.withValues(alpha: 0.45) : null,
                  border: Border.all(
                    color: i == next ? t.colorScheme.primary : t.colorScheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    s.done
                        ? const Icon(Icons.check_circle, color: RiekiColors.profit)
                        : CircleAvatar(
                            radius: 12,
                            backgroundColor: i == next ? t.colorScheme.primary : t.colorScheme.outlineVariant,
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(fontSize: 12, color: i == next ? t.colorScheme.onPrimary : null),
                            ),
                          ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.title,
                            style: t.textTheme.titleSmall?.copyWith(
                              decoration: s.done && (s.skipped || s.more == null) ? TextDecoration.lineThrough : null,
                              color: s.done ? t.colorScheme.onSurfaceVariant : null,
                            ),
                          ),
                          if (!s.done) Text(s.why, style: t.textTheme.bodySmall),
                          if (s.skipped) Text('Skipped — you can still do it any time', style: t.textTheme.bodySmall),
                          if (stacked && action(i, s) != null)
                            Padding(padding: const EdgeInsets.only(top: 6), child: action(i, s)),
                          if (!s.done && s.onSkip != null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                                onPressed: s.onSkip,
                                child: const Text('Skip for now'),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!stacked) ?action(i, s),
                  ],
                ),
              ),
            if (hidden > 0 || showAll)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => showAll = !showAll),
                  icon: Icon(showAll ? Icons.expand_less : Icons.expand_more),
                  label: Text(showAll ? 'Show less' : 'Show all ${steps.length} steps'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TodayPanel extends StatelessWidget {
  final List<(String, String, String, Color?, VoidCallback?)> tiles;
  const _TodayPanel({required this.tiles});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        // As many as fit at ~200 px each (no tile left alone on a row).
        final most = tiles.isEmpty ? 1 : tiles.length;
        final perRow = c.maxWidth < 600 ? (most < 2 ? most : 2) : (c.maxWidth ~/ 220).clamp(1, most);
        final w = (c.maxWidth - 12 * (perRow - 1)) / perRow;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Today', style: t.textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (label, value, sub, color, onTap) in tiles)
                  SizedBox(
                    width: w,
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onTap,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.onSurfaceVariant),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  value,
                                  style: t.textTheme.headlineSmall
                                      ?.merge(tabular)
                                      .copyWith(fontWeight: FontWeight.w700, color: color),
                                ),
                              ),
                              Text(sub, style: t.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Reminds the owner to share a backup at least once a week.
class _BackupReminder extends StatelessWidget {
  final VoidCallback onTap;
  const _BackupReminder({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return FutureBuilder<DateTime?>(
      future: BackupService.lastShared(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return const SizedBox.shrink();
        final last = snap.data;
        if (last != null && DateTime.now().difference(last).inDays < 7) return const SizedBox.shrink();
        return Card(
          color: t.colorScheme.tertiaryContainer,
          child: ListTile(
            leading: Icon(Icons.backup_outlined, color: t.colorScheme.onTertiaryContainer),
            title: Text('Back up your data', style: TextStyle(color: t.colorScheme.onTertiaryContainer)),
            subtitle: Text(
              last == null
                  ? 'Never backed up. If this device is lost or breaks, your records go with it.'
                  : 'Last backup shared ${fmtDate(last)}. Share a fresh one.',
              style: TextStyle(color: t.colorScheme.onTertiaryContainer),
            ),
            trailing: FilledButton.tonal(onPressed: onTap, child: const Text('Back up')),
          ),
        );
      },
    );
  }
}

/// Regular GST: how much GST money is with the government this month, and
/// what is left to pay — so purchase GST doesn't feel like money lost.
class _GstMoneyCard extends StatelessWidget {
  final RiekiStore store;
  const _GstMoneyCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final now = DateTime.now();
    final period = Period.exportPresets(now).first; // this month
    final x = AccountsExport(store, period);
    final g = GstPosition(x.outward.tax, x.inward.itc);
    if (g.output == zero && g.credit == zero) return const SizedBox.shrink();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final due = DateTime(now.year, now.month + 1, 20);
    final dueText = '20 ${months[due.month - 1]}';
    Widget row(String k, String v, {bool bold = false, Color? c}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(k, style: bold ? t.textTheme.titleSmall : t.textTheme.bodyMedium)),
          Text(v, style: tabular.copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: c)),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('GST money · ${period.label}', style: t.textTheme.titleMedium),
              const SizedBox(height: 8),
              row('GST collected on your sales', inr(g.output)),
              row('GST credit from purchase bills', '− ${inr(g.credit)}', c: RiekiColors.profit),
              const Divider(height: 18),
              if (g.carryForward > zero)
                row('Nothing to pay — credit carries forward', inr(g.carryForward), bold: true, c: RiekiColors.profit)
              else
                row('About to pay by $dueText', inr(g.payable), bold: true),
              const SizedBox(height: 6),
              Text(
                'The GST on your purchase bills is not lost: it comes back by reducing the GST you pay on sales '
                '(by $dueText for monthly filers). Purchases without a GST bill give no credit. '
                'Your CA files the actual return.',
                style: t.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
