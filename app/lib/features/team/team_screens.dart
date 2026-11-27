import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../pro/pro_screen.dart' show needPro;
import '../../widgets/common.dart';
import '../../widgets/decimal_field.dart';

/// docs/09-team.md. With the team on (Pro, owner + someone), nobody uses
/// Rieki without saying who they are; after [BusinessRow.teamIdleMinutes]
/// without a touch, it asks again.
class TeamGate extends StatefulWidget {
  final Widget child;
  const TeamGate({super.key, required this.child});
  @override
  State<TeamGate> createState() => _TeamGateState();
}

class _TeamGateState extends State<TeamGate> with WidgetsBindingObserver {
  Timer? _idle;
  DateTime _last = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idle?.cancel();
    super.dispose();
  }

  Duration? _limit(RiekiStore store) {
    final m = store.business?.teamIdleMinutes ?? 5;
    return m <= 0 ? null : Duration(minutes: m);
  }

  void _touch(RiekiStore store) {
    _last = DateTime.now();
    _idle?.cancel();
    final limit = _limit(store);
    if (!store.teamOn || store.currentStaff == null || limit == null) return;
    _idle = Timer(limit, store.logOut);
  }

  /// Back from the background after the idle time: ask again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final store = AppScope.read(context);
    final limit = _limit(store);
    if (store.teamOn && limit != null && DateTime.now().difference(_last) >= limit) store.logOut();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    if (store.teamOn && store.currentStaff == null) {
      return WhoScreen(onIn: () => _touch(store));
    }
    if (_idle == null && store.teamOn) _touch(store);
    return Listener(behavior: HitTestBehavior.translucent, onPointerDown: (_) => _touch(store), child: widget.child);
  }
}

/// "Who is using Rieki?": tap your name, type your PIN.
class WhoScreen extends StatelessWidget {
  final VoidCallback? onIn;
  const WhoScreen({super.key, this.onIn});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final people = store.staff.where((s) => s.active).toList()
      ..sort((a, b) => a.role == Role.owner ? -1 : (b.role == Role.owner ? 1 : a.name.compareTo(b.name)));
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Text(store.business?.name ?? 'Rieki', style: t.textTheme.titleMedium, textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('Who is using Rieki?', style: t.textTheme.headlineSmall, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    for (final s in people)
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          final ok = await askPin(context, store, s, title: 'Hello, ${s.name}');
                          if (ok) {
                            store.logIn(s);
                            onIn?.call();
                          }
                        },
                        child: SizedBox(
                          width: 112,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 30,
                                  backgroundColor: t.colorScheme.primaryContainer,
                                  child: Text(
                                    s.name.characters.first.toUpperCase(),
                                    style: TextStyle(fontSize: 24, color: t.colorScheme.onPrimaryContainer),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.textTheme.titleSmall,
                                ),
                                Text(roleLabel[s.role]!, style: t.textTheme.bodySmall),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks [s] for their PIN; true when right.
Future<bool> askPin(BuildContext context, RiekiStore store, StaffRow s, {required String title, String? why}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _PinDialog(store: store, person: s, title: title, why: why),
  );
  return ok == true;
}

class _PinDialog extends StatefulWidget {
  final RiekiStore store;
  final StaffRow person;
  final String title;
  final String? why;
  const _PinDialog({required this.store, required this.person, required this.title, this.why});
  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final pin = TextEditingController();
  String? error;

  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  void _check() {
    final e = widget.store.team.checkPin(widget.person, pin.text.trim());
    if (e == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      error = e;
      pin.clear();
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 300,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.why != null) ...[Text(widget.why!), const SizedBox(height: 12)],
          TextField(
            key: const ValueKey('pin'),
            controller: pin,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, letterSpacing: 12),
            decoration: InputDecoration(labelText: 'PIN', errorText: error, counterText: ''),
            onSubmitted: (_) => _check(),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: _check, child: const Text('OK')),
    ],
  );
}

/// "Ask the owner" (docs/09): when the person in may not do [right] alone,
/// an owner or manager types their PIN here; allowed once and noted.
/// True when the action may go ahead.
Future<bool> allowOrAsk(BuildContext context, RiekiStore store, Right right, {required String what}) async {
  switch (store.can(right)) {
    case Access.yes:
      return true;
    case Access.no:
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${store.currentStaff?.name ?? 'You'} may not $what.')));
      return false;
    case Access.ask:
      final approvers = store.staff
          .where((s) => s.active && canApprove(s.role) && s.id != store.currentStaff?.id)
          .toList();
      if (approvers.isEmpty) return false;
      final who = approvers.length == 1
          ? approvers.single
          : await showDialog<StaffRow>(
              context: context,
              builder: (c) => SimpleDialog(
                title: Text('Ask to $what'),
                children: [
                  for (final a in approvers)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(c, a),
                      child: Text('${a.name} (${roleLabel[a.role]})'),
                    ),
                ],
              ),
            );
      if (who == null || !context.mounted) return false;
      final ok = await askPin(
        context,
        store,
        who,
        title: '${who.name}: allow?',
        why: '${store.currentStaff?.name ?? 'Someone'} wants to $what.',
      );
      if (ok) await store.team.approve(right, who, detail: what);
      return ok;
  }
}

/// The person logged in, with Log out / switch person. Nothing when the
/// team is off. [compact]: a round initial (side bar); otherwise a full row
/// with a button (More menu, Home).
class PersonButton extends StatelessWidget {
  final bool compact;
  const PersonButton({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final s = store.currentStaff;
    if (!store.teamOn || s == null) return const SizedBox.shrink();
    final t = Theme.of(context);
    void out() {
      final nav = Navigator.of(context);
      if (nav.canPop()) nav.pop(); // close the More menu first
      store.logOut();
    }

    if (compact) {
      return Tooltip(
        message: '${s.name} · tap to log out / switch person',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: out,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: CircleAvatar(radius: 16, child: Text(s.name.characters.first.toUpperCase())),
          ),
        ),
      );
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(child: Text(s.name.characters.first.toUpperCase())),
        title: Text(s.name),
        subtitle: Text(roleLabel[s.role]!),
        trailing: TextButton.icon(
          onPressed: out,
          icon: const Icon(Icons.logout, size: 18),
          label: Text('Log out', style: t.textTheme.labelLarge),
        ),
      ),
    );
  }
}

/// Settings → Team (Rieki Pro).
class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final people = store.staff.where((s) => s.active).toList()
      ..sort((a, b) => a.role == Role.owner ? -1 : (b.role == Role.owner ? 1 : a.name.compareTo(b.name)));
    final owner = store.owner;
    final b = store.business;
    return Scaffold(
      appBar: AppBar(title: const Text('Team')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            'Each person logs in with their own PIN. Every bill and entry then says who made it. '
            'Staff logins are part of Rieki Pro.',
            style: t.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          if (owner == null)
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () async {
                if (!await needPro(context, 'Staff logins are part of Rieki Pro.')) return;
                if (context.mounted) await _personDialog(context, store, null, ownerFirst: true);
              },
              icon: const Icon(Icons.lock_person_outlined),
              label: const Text('Start: set your own PIN (owner)'),
            )
          else ...[
            for (final s in people)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(child: Text(s.name.characters.first.toUpperCase())),
                  title: Text(s.name),
                  subtitle: Text(
                    s.role == Role.owner
                        ? 'Owner · everything'
                        : '${roleLabel[s.role]} · ${store.rightsOf(s).length} of ${Right.values.length} rights',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _personDialog(context, store, s),
                ),
              ),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () async {
                if (!await needPro(context, 'Staff logins are part of Rieki Pro.')) return;
                if (context.mounted) await _personDialog(context, store, null);
              },
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Add a person'),
            ),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ActivityScreen())),
              icon: const Icon(Icons.history),
              label: const Text('Activity: who did what'),
            ),
            const SizedBox(height: 24),
            Text('Rules', style: t.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(child: Text('Discount above this needs the owner or a manager')),
                DecimalField(
                  key: ValueKey('limit-${b?.teamDiscountLimit}'),
                  value: b?.teamDiscountLimit ?? di(5),
                  suffix: '%',
                  width: 110,
                  onChanged: (v) => (store.db.update(
                    store.db.businesses,
                  )..where((x) => x.id.equals(1))).write(BusinessesCompanion(teamDiscountLimit: Value(v))),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Ask "Who is using Rieki?" again after no one touches it for'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final (m, label) in const [
                  (2, '2 min'),
                  (5, '5 min'),
                  (10, '10 min'),
                  (30, '30 min'),
                  (0, 'Never'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: (b?.teamIdleMinutes ?? 5) == m,
                    onSelected: (_) => (store.db.update(
                      store.db.businesses,
                    )..where((x) => x.id.equals(1))).write(BusinessesCompanion(teamIdleMinutes: Value(m))),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Add (s == null) or change a person.
Future<void> _personDialog(BuildContext context, RiekiStore store, StaffRow? s, {bool ownerFirst = false}) =>
    showDialog<void>(context: context, builder: (_) => _PersonDialog(store: store, person: s, ownerFirst: ownerFirst));

class _PersonDialog extends StatefulWidget {
  final RiekiStore store;
  final StaffRow? person;
  final bool ownerFirst;
  const _PersonDialog({required this.store, required this.person, required this.ownerFirst});
  @override
  State<_PersonDialog> createState() => _PersonDialogState();
}

class _PersonDialogState extends State<_PersonDialog> {
  late final name = TextEditingController(text: widget.person?.name ?? '');
  final pin1 = TextEditingController(), pin2 = TextEditingController();
  late Role role = widget.person?.role ?? (widget.ownerFirst ? Role.owner : Role.cashier);
  late Set<Right> rights = widget.person == null ? roleRights(role) : widget.store.rightsOf(widget.person!);
  String? error;

  // Freed only when the dialog is gone, not while it is still closing.
  @override
  void dispose() {
    name.dispose();
    pin1.dispose();
    pin2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = widget.person, store = widget.store;
    final p = pin1.text.trim();
    if (name.text.trim().isEmpty) return setState(() => error = 'Enter a name');
    if ((s == null || p.isNotEmpty) && p != pin2.text.trim()) return setState(() => error = 'The two PINs differ');
    try {
      if (s == null) {
        await store.team.add(name: name.text, role: role, pin: p, rights: rights);
      } else {
        await store.team.update(
          s,
          name: name.text,
          role: s.role == Role.owner ? null : role,
          rights: s.role == Role.owner ? null : rights,
          pin: p.isEmpty ? null : p,
        );
      }
      if (mounted) Navigator.pop(context);
    } on ArgumentError catch (e) {
      setState(() => error = '${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.person;
    return AlertDialog(
      title: Text(s == null ? (widget.ownerFirst ? 'Your own PIN (owner)' : 'Add a person') : s.name),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null) ...[Banner2(error!), const SizedBox(height: 10)],
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
              const SizedBox(height: 10),
              if (!widget.ownerFirst && s?.role != Role.owner) ...[
                DropdownButtonFormField<Role>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: [
                    for (final r in Role.values)
                      if (r != Role.owner) DropdownMenuItem(value: r, child: Text(roleLabel[r]!)),
                  ],
                  onChanged: (v) => setState(() {
                    role = v!;
                    rights = roleRights(role);
                  }),
                ),
                const SizedBox(height: 6),
                for (final r in Right.values)
                  if (r != Right.settings)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: rights.contains(r),
                      title: Text(rightLabel[r]!),
                      subtitle: !rights.contains(r) && askableRights.contains(r) && rights.contains(Right.bill)
                          ? const Text('Without it: asks the owner or a manager')
                          : null,
                      onChanged: (v) => setState(() => rights = v == true ? {...rights, r} : ({...rights}..remove(r))),
                    ),
              ],
              TextField(
                controller: pin1,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(labelText: s == null ? 'PIN (4 to 6 digits)' : 'New PIN (leave empty to keep)', counterText: ''),
              ),
              TextField(
                controller: pin2,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(labelText: 'PIN again', counterText: ''),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (s != null && s.role != Role.owner)
          TextButton(
            onPressed: () async {
              await widget.store.team.update(s, active: false);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Remove from team'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}


/// Settings → Team → Activity (docs/09): what each person did on a day.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  DateTime day = DateTime.now();

  static bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final disc = <int, Rational>{};
    for (final l in store.saleLines) {
      disc[l.saleId] = (disc[l.saleId] ?? zero) + l.discount;
    }
    final byPerson = activityByPerson([
      for (final s in store.sales.where((s) => _same(s.date, day)))
        ActivityEntry(s.madeBy, ActivityKind.bill, s.total, discount: disc[s.id], cancelled: s.cancelled),
      for (final c in store.creditNotes.where((c) => _same(c.date, day))) ActivityEntry(c.madeBy, ActivityKind.returnNote, c.total),
      for (final b in store.purchaseBills.where((b) => _same(b.billDate, day)))
        ActivityEntry(b.madeBy, ActivityKind.purchase, b.payable, cancelled: b.reversed),
      for (final p in store.payments.where((p) => p.saleId == null && _same(p.date, day)))
        ActivityEntry(p.madeBy, ActivityKind.payment, p.amount, cancelled: p.cancelled),
    ]);
    final asked = store.approvals.where((a) => _same(a.at, day)).toList();
    String nameOf(String? uid) => uid == null ? 'Owner / no login' : (store.staff.where((s) => s.uid == uid).firstOrNull?.name ?? 'Someone removed');
    final people = byPerson.values.where((p) => !p.isEmpty).toList()..sort((a, b) => nameOf(a.by).compareTo(nameOf(b.by)));
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(label: const Text('Today'), selected: _same(day, today), onSelected: (_) => setState(() => day = today)),
              ChoiceChip(label: const Text('Yesterday'), selected: _same(day, yesterday), onSelected: (_) => setState(() => day = yesterday)),
              ActionChip(
                avatar: const Icon(Icons.calendar_today, size: 16),
                label: Text(_same(day, today) || _same(day, yesterday) ? 'Pick a day' : fmtDate(day)),
                onPressed: () async {
                  final d = await showDatePicker(context: context, initialDate: day, firstDate: DateTime(2020), lastDate: today);
                  if (d != null) setState(() => day = d);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (people.isEmpty && asked.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Nothing recorded on this day')),
          for (final p in people)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nameOf(p.by), style: t.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    if (p.bills > 0) Text('${p.bills} ${p.bills == 1 ? 'bill' : 'bills'} · ${inr(p.billTotal)}'),
                    if (p.discount > zero) Text('Discounts given ${inr(p.discount)}'),
                    if (p.cancelledBills > 0) Text('${p.cancelledBills} cancelled ${p.cancelledBills == 1 ? 'bill' : 'bills'}', style: TextStyle(color: t.colorScheme.error)),
                    if (p.returns > 0) Text('${p.returns} ${p.returns == 1 ? 'return' : 'returns'} · ${inr(p.returnTotal)}'),
                    if (p.purchases > 0) Text('${p.purchases} ${p.purchases == 1 ? 'purchase' : 'purchases'} · ${inr(p.purchaseTotal)}'),
                    if (p.payments > 0) Text('Money received ${inr(p.paymentTotal)} (${p.payments})'),
                  ],
                ),
              ),
            ),
          if (asked.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Allowed with a PIN', style: t.textTheme.titleMedium),
            for (final a in asked)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.verified_user_outlined),
                title: Text('${nameOf(a.forStaff.isEmpty ? null : a.forStaff)}: ${a.detail}'),
                subtitle: Text('Allowed by ${nameOf(a.byStaff)} at ${a.at.hour}:${a.at.minute.toString().padLeft(2, '0')}'),
              ),
          ],
        ],
      ),
    );
  }
}
