import 'companies_screen.dart';
import '../team/team_screens.dart' show TeamScreen;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../widgets/food_mark.dart';
import '../../widgets/gst_split.dart';
import '../../widgets/common.dart';
import 'backup_panel.dart';
import '../../data/sample_data.dart';
import 'devices_screen.dart';
import 'features_screen.dart';
import 'print_settings.dart';
import 'about_screen.dart';
import '../../version.dart';
import '../../pro/pro_screen.dart';
import '../../widgets/decimal_field.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final store = AppScope.read(context);
  late final BusinessRow b = store.business!;
  late final name = TextEditingController(text: b.name);
  late final legal = TextEditingController(text: b.legalName);
  late final gstin = TextEditingController(text: b.gstin ?? '');
  late final address = TextEditingController(text: b.address);
  late final phone = TextEditingController(text: b.phone);
  late final email = TextEditingController(text: b.email);
  late final upi = TextEditingController(text: b.upiId);
  late final note = TextEditingController(text: b.invoiceNote);
  late final fssai = TextEditingController(text: b.fssaiNo);
  late Diet? diet = b.diet;
  late SoldAs soldAs = b.soldAs;
  String? fssaiError;
  late BusinessType type = b.type;
  late GstScheme scheme = b.gstScheme;
  late bool inclGst = b.pricesInclGst;
  late String stateCode = b.stateCode;
  String? gstinError;
  String? dbPath;
  bool saved = false;

  @override
  void initState() {
    super.initState();
    AppDatabase.databaseFilePath()
        .then((p) {
          if (mounted) setState(() => dbPath = p);
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    for (final c in [name, legal, gstin, address, phone, email, upi, note, fssai]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final g = gstin.text.trim().toUpperCase();
    final err = g.isEmpty ? null : validateGstin(g);
    final f = fssai.text.trim();
    final rules = store.pack.labelRules;
    final fErr = f.isEmpty || cleanLicenceNo(f, rules.licenceDigits) != null ? null : 'Should be ${rules.licenceDigits} digits';
    if (name.text.trim().isEmpty || err != null || fErr != null) {
      setState(() {
        gstinError = err;
        fssaiError = fErr;
      });
      return;
    }
    await store.db.saveBusiness(
      BusinessesCompanion(
        name: Value(name.text.trim()),
        legalName: Value(legal.text.trim() == name.text.trim() ? '' : legal.text.trim()),
        address: Value(address.text.trim()),
        phone: Value(phone.text.trim()),
        email: Value(email.text.trim()),
        upiId: Value(upi.text.trim()),
        invoiceNote: Value(note.text.trim()),
        type: Value(type),
        gstScheme: Value(scheme),
        pricesInclGst: Value(inclGst),
        stateCode: Value(stateCode),
        gstin: Value(scheme == GstScheme.unregistered || g.isEmpty ? null : g),
        // Switches are changed in Features; saved here as they are now, so an
        // old book's are kept when how it works changes.
        switches: Value(store.switches.toText()),
        packId: Value(legacyPackId(type, store.switches)),
        fssaiNo: Value(cleanLicenceNo(f, rules.licenceDigits) ?? ''),
        diet: Value(diet),
        soldAs: Value(soldAs),
      ),
    );
    setState(() {
      saved = true;
      fssaiError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context); // rebuild when channels change
    final t = Theme.of(context);
    Widget section(String s) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Text(s, style: t.textTheme.titleSmall?.copyWith(color: t.colorScheme.primary)),
    );
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Settings',
          subtitle: 'Business profile, GST and data',
          action: FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: const Text('Save')),
        ),
        if (saved)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('Saved', style: TextStyle(color: t.colorScheme.primary)),
          ),
        // A list stretches its children: Align lets the form keep a readable width.
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              section('Business'),
              TextField(
                controller: name,
                onChanged: (_) => setState(() => saved = false),
                decoration: const InputDecoration(
                  labelText: 'Business name (shown on your bills)',
                  helperText: 'The name customers know — your shop or brand name',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: legal,
                onChanged: (_) => setState(() => saved = false),
                decoration: const InputDecoration(
                  labelText: 'Legal name (optional)',
                  helperText: 'As on your GST registration, if different — printed under the name on bills',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: address,
                maxLines: 2,
                onChanged: (_) => setState(() => saved = false),
                decoration: const InputDecoration(labelText: 'Address (printed on bills)'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 260,
                    child: TextField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => setState(() => saved = false),
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                  ),
                  SizedBox(
                    width: 300,
                    child: TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => setState(() => saved = false),
                      decoration: const InputDecoration(labelText: 'Email (optional)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (store.switches.sellsFood) ...[
                TextField(
                  controller: fssai,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() => saved = false),
                  decoration: InputDecoration(
                    labelText: store.pack.labelRules.licenceName,
                    helperText: 'Printed on your bills and labels',
                    errorText: fssaiError,
                  ),
                ),
                const SizedBox(height: 12),
                Text('Your food is', style: t.textTheme.bodyMedium),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (d, label) in const [(Diet.veg, 'Pure veg'), (Diet.nonVeg, 'Non-veg'), (Diet.mixed, 'Both')])
                      MarkChip(
                        mark: d == Diet.mixed ? null : (d == Diet.veg ? FoodMark.veg : FoodMark.nonVeg),
                        label: label,
                        selected: diet == d,
                        onSelected: () => setState(() {
                          diet = d;
                          saved = false;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('You usually sell', style: t.textTheme.bodyMedium),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (v, label) in const [(SoldAs.packed, 'Packed'), (SoldAs.loose, 'Loose, by weight'), (SoldAs.both, 'Both')])
                      ChoiceChip(
                        label: Text(label),
                        selected: soldAs == v,
                        onSelected: (_) => setState(() {
                          soldAs = v;
                          saved = false;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Each product can be set differently in its own settings.', style: t.textTheme.bodySmall),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: upi,
                onChanged: (_) => setState(() => saved = false),
                decoration: const InputDecoration(
                  labelText: 'UPI ID (optional)',
                  hintText: 'yourshop@okicici',
                  helperText: 'Bills show a "scan to pay" QR with the exact amount',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: note,
                maxLines: 2,
                onChanged: (_) => setState(() => saved = false),
                decoration: const InputDecoration(
                  labelText: 'Note at the bottom of bills (optional)',
                  hintText: 'e.g. Goods once sold will not be taken back. Best before 15 days.',
                ),
              ),
              section('What you do'),
              Text(
                'Make: you produce goods from raw materials (recipes, batches). Resell: you buy and sell ready goods. '
                'Both: some of each. Switch any time — your data stays.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              SegmentedButton<BusinessType>(
                segments: const [
                  ButtonSegment(value: BusinessType.manufacturer, label: Text('Make'), icon: Icon(Icons.precision_manufacturing_outlined)),
                  ButtonSegment(value: BusinessType.reseller, label: Text('Resell'), icon: Icon(Icons.storefront_outlined)),
                  ButtonSegment(value: BusinessType.hybrid, label: Text('Both'), icon: Icon(Icons.sync_alt)),
                ],
                selected: {type},
                onSelectionChanged: (s) => setState(() {
                  type = s.first;
                  saved = false;
                }),
              ),
              const SizedBox(height: 8),
              Text(
                'Food rules, expiry, serial numbers, warranty and the words for what you make: Settings → Features.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              section('GST'),
              SegmentedButton<GstScheme>(
                segments: const [
                  ButtonSegment(value: GstScheme.regular, label: Text('Regular')),
                  ButtonSegment(value: GstScheme.composition, label: Text('Composition')),
                  ButtonSegment(value: GstScheme.unregistered, label: Text('Not registered')),
                ],
                selected: {scheme},
                onSelectionChanged: (s) => setState(() {
                  scheme = s.first;
                  saved = false;
                }),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Changing the scheme affects new purchases only. Posted bills keep the scheme they were posted with.',
                  style: t.textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              if (scheme != GstScheme.unregistered)
                TextField(
                  controller: gstin,
                  maxLength: 15,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (v) {
                    final g = v.trim().toUpperCase();
                    setState(() {
                      saved = false;
                      gstinError = g.isEmpty ? null : validateGstin(g);
                      if (gstinError == null && g.length == 15) stateCode = g.substring(0, 2);
                    });
                  },
                  decoration: InputDecoration(labelText: 'GSTIN', errorText: gstinError),
                ),
              if (scheme == GstScheme.regular) ...[
                const SizedBox(height: 8),
                Text('Product prices are', style: t.textTheme.bodyMedium),
                const SizedBox(height: 6),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Inclusive of GST'), icon: Icon(Icons.inventory_2_outlined)),
                    ButtonSegment(value: false, label: Text('Exclusive of GST'), icon: Icon(Icons.add_box_outlined)),
                  ],
                  selected: {inclGst},
                  onSelectionChanged: (v) => setState(() {
                    inclGst = v.first;
                    saved = false;
                  }),
                ),
                const SizedBox(height: 8),
                GstSplit(price: di(100), rate: di(5), inclusive: inclGst, example: true),
                const SizedBox(height: 12),
              ],
              DropdownButtonFormField<String>(
                key: ValueKey(stateCode),
                initialValue: stateCode,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'State'),
                items: [for (final s in gstStates) DropdownMenuItem(value: s.code, child: Text(s.toString()))],
                onChanged: (v) => setState(() {
                  stateCode = v!;
                  saved = false;
                }),
              ),
              section('Sales channels'),
              Text(
                'Where you sell: counter, dealers, your website, any app or agent. '
                'Add commission if the channel takes a cut — profit is shown after it.',
                style: t.textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              for (final ch in store.channels)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(ch.active ? Icons.storefront_outlined : Icons.visibility_off_outlined),
                  title: Text(ch.name, style: ch.active ? null : TextStyle(color: t.colorScheme.outline)),
                  subtitle: Text(
                    [
                      if (ch.commissionPct > zero) '${qtyText(ch.commissionPct)}% commission',
                      if (ch.feePerBill > zero) '${inr(ch.feePerBill)} per bill',
                      ch.pricesIncludeTax ? 'prices incl. GST' : 'prices before GST',
                      if (!ch.active) 'hidden',
                    ].join(' · '),
                  ),
                  trailing: const Icon(Icons.edit_outlined, size: 20),
                  onTap: () => showDialog(
                    context: context,
                    builder: (_) => ChannelDialog(channel: ch),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => showDialog(context: context, builder: (_) => const ChannelDialog()),
                  icon: const Icon(Icons.add),
                  label: const Text('Add channel'),
                ),
              ),
              section('Features'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune),
                title: const Text('What this business uses'),
                subtitle: Text(
                  [for (final m in Module.values) if (store.uses(m)) moduleInfo[m]!.name].join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FeaturesScreen())),
              ),
              section('Companies'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.business_outlined),
                title: const Text('Companies on this device'),
                subtitle: const Text('Each company has its own book; switch or add one'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CompaniesScreen())),
              ),
              section('Team'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Staff logins and rights'),
                subtitle: Text(store.teamOn
                    ? '${store.staff.where((s) => s.active).length} people · each logs in with a PIN'
                    : 'Each person logs in with a PIN; every bill says who made it (Rieki Pro)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TeamScreen())),
              ),
              section('Rieki Pro'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(store.pro.isPro ? Icons.workspace_premium : Icons.workspace_premium_outlined),
                title: Text(store.pro.isPro ? 'Rieki Pro is on' : 'Free plan'),
                subtitle: const Text('More devices, unlimited bill reading, accountant exports'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showPro(context),
              ),
              section('Printing (this device)'),
              const PrintSettings(),
              section('Devices & sync'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.devices_outlined),
                title: const Text('Phones and computers of this business'),
                subtitle: Text(
                  store.device?.role == DeviceRole.helper
                      ? 'This device is a helper — syncs with the main device over Wi-Fi'
                      : (store.pairedDevices.length > 1 ? '${store.pairedDevices.length} devices · this one is main' : 'Use Rieki on more than one device'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DevicesScreen())),
              ),
              if (hasSampleData(store.items)) ...[
                section('Sample data'),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.cleaning_services_outlined),
                  title: const Text('Remove sample data'),
                  subtitle: const Text('Hides the sample bakery (maida, bread…). Anything you used in your own recipes, stock or bills stays.'),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Remove the sample bakery?'),
                        content: const Text('Sample items, recipes and the sample supplier are removed. Your own data is not touched.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remove')),
                        ],
                      ),
                    );
                    if (ok != true) return;
                    final n = await removeSampleData(store.db);
                    messenger.showSnackBar(SnackBar(content: Text('Sample data removed ($n items)')));
                  },
                ),
              ],
              section('Backup & restore'),
              const BackupPanel(),
              section('About'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.info_outline),
                title: const Text('About Rieki'),
                subtitle: const Text('Version $appVersion · rieki.app · gajangi.com'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutScreen())),
              ),
              section('Data'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.storage_outlined),
                title: const Text('Stored on this device, works offline'),
                subtitle: SelectableText(dbPath ?? '…'),
              ),
            ],
          ),
        ),
        ),
      ],
    );
  }
}

/// Add / edit a sales channel.
class ChannelDialog extends StatefulWidget {
  final ChannelRow? channel;
  const ChannelDialog({super.key, this.channel});
  @override
  State<ChannelDialog> createState() => _ChannelDialogState();
}

class _ChannelDialogState extends State<ChannelDialog> {
  late final ch = widget.channel;
  late final name = TextEditingController(text: ch?.name ?? '');
  late Rational pctV = ch?.commissionPct ?? zero;
  late Rational fee = ch?.feePerBill ?? zero;
  late bool incl = ch?.pricesIncludeTax ?? true;
  late bool active = ch?.active ?? true;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.read(context);
    return AlertDialog(
      title: Text(ch == null ? 'New sales channel' : 'Edit channel'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: name,
              autofocus: ch == null,
              decoration: const InputDecoration(labelText: 'Name', hintText: 'e.g. Website, Delivery app, Agent'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(child: Text('Commission (on value before GST)')),
                DecimalField(value: pctV, suffix: '%', width: 100, onChanged: (v) => pctV = v),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(child: Text('Fixed fee per bill')),
                DecimalField(value: fee, prefix: '₹', width: 100, onChanged: (v) => fee = v),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Prices include GST'),
              subtitle: const Text('On for counter/MRP style, off for dealer rates'),
              value: incl,
              onChanged: (v) => setState(() => incl = v),
            ),
            if (ch != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show in billing'),
                subtitle: const Text('Old bills keep their channel even when hidden'),
                value: active,
                onChanged: (v) => setState(() => active = v),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final n = name.text.trim();
            if (n.isEmpty || pctV >= hundred) return;
            final comp = SalesChannelsCompanion(
              name: Value(n),
              commissionPct: Value(pctV),
              feePerBill: Value(fee),
              pricesIncludeTax: Value(incl),
              active: Value(active),
            );
            final db = store.db;
            if (ch == null) {
              await db.into(db.salesChannels).insert(comp.copyWith(sortOrder: Value(store.channels.length)));
            } else {
              await (db.update(db.salesChannels)..where((c) => c.id.equals(ch!.id))).write(comp);
            }
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
