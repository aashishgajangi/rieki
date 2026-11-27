import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../widgets/food_mark.dart';
import '../../widgets/how_it_works.dart';
import '../../data/sample_data.dart';
import '../../main.dart' show AppHost;
import '../settings/devices_screen.dart' show joinBusiness;
import '../../data/store.dart';

/// First-launch wizard: business + how you work → what applies → GST →
/// start. No industry list (docs/04): "what applies" sets the business
/// switches and picks the modules (master plan §4.4).
class SetupWizard extends StatefulWidget {
  const SetupWizard({super.key});
  @override
  State<SetupWizard> createState() => _SetupWizardState();
}

class _SetupWizardState extends State<SetupWizard> {
  int step = 0;
  final name = TextEditingController();
  BusinessType type = BusinessType.manufacturer;
  BusinessSwitches sw = const BusinessSwitches();
  IndustryPack get pack => businessProfile(type, sw);
  GstScheme scheme = GstScheme.regular;

  /// Asked, never assumed: it decides CGST+SGST or IGST on every bill.
  String? stateCode;
  final gstin = TextEditingController();
  String? gstinError;
  bool sample = false;
  bool saving = false;
  Diet? diet;
  SoldAs soldAs = SoldAs.packed;
  final fssai = TextEditingController();

  // What you need (plain questions → modules).
  bool wantStock = true, wantProfit = true, wantLabels = true, wantCredit = true;
  bool get _makes => type != BusinessType.reseller;
  Set<Module> get _modules => modulesFromAnswers(
    pack: pack,
    makes: _makes,
    stock: wantStock,
    profit: wantProfit,
    labels: wantLabels,
    credit: wantCredit,
  );

  @override
  void dispose() {
    name.dispose();
    gstin.dispose();
    fssai.dispose();
    super.dispose();
  }

  /// Shown under a grey Continue: what is still missing on this step.
  String? get _missing => _canNext
      ? null
      : switch (step) {
          0 => 'Enter your business name to continue',
          1 => diet == null ? 'Choose veg, non-veg or both to continue' : 'Check the ${pack.labelRules.licenceName}',
          2 => stateCode == null ? 'Choose your state to continue' : 'Check the GSTIN',
          _ => null,
        };

  bool get _canNext => switch (step) {
    0 => name.text.trim().isNotEmpty,
    1 =>
      !pack.foodLabels ||
          (diet != null &&
              (fssai.text.trim().isEmpty || cleanLicenceNo(fssai.text, pack.labelRules.licenceDigits) != null)),
    2 => stateCode != null && (scheme == GstScheme.unregistered || gstin.text.trim().isEmpty || gstinError == null),
    _ => true,
  };

  void _onGstin(String v) {
    final g = v.trim().toUpperCase();
    setState(() {
      gstinError = g.isEmpty ? null : validateGstin(g);
      if (gstinError == null && g.length == 15) stateCode = g.substring(0, 2);
    });
  }

  Future<void> _finish() async {
    setState(() => saving = true);
    final db = AppScope.read(context).db;
    final g = gstin.text.trim().toUpperCase();
    if (sample && _offerSample) await loadSampleBakery(db);
    await db.saveBusiness(
      BusinessesCompanion.insert(
        id: const Value(1),
        name: name.text.trim(),
        type: type,
        gstScheme: scheme,
        stateCode: stateCode!,
        gstin: Value(scheme == GstScheme.unregistered || g.isEmpty ? null : g),
        packId: legacyPackId(type, sw),
        switches: Value(sw.toText()),
        diet: Value(pack.foodLabels ? diet : null),
        soldAs: Value(soldAs),
        fssaiNo: Value(cleanLicenceNo(fssai.text, pack.labelRules.licenceDigits) ?? ''),
        modules: Value(modulesToText(_modules)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final steps = [_businessStep, _appliesStep, _gstStep, _startStep];
    final titles = ['Your business', 'What applies', 'GST', 'Start'];
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset('assets/icon.png', width: 42, height: 42, semanticLabel: 'Rieki'),
                      ),
                      const SizedBox(width: 12),
                      Text('Welcome to Rieki', style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'A few quick questions so Rieki shows only what you use. You can change these later.',
                    style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
                  ),
                  // A new company (docs/11): back to the one that was open.
                  if (step == 0 && (AppHost.of(context)?.canLeaveSetup ?? false))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => AppHost.of(context)?.leaveSetup(),
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Back to my other company'),
                      ),
                    ),
                  if (step == 0)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => joinBusiness(context),
                        icon: const Icon(Icons.qr_code_scanner, size: 18),
                        label: const Text('Already use Rieki on another device? Join that business'),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      for (var i = 0; i < titles.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: i <= step ? t.colorScheme.primary : t.colorScheme.outlineVariant,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  titles[i],
                                  style: t.textTheme.labelMedium?.copyWith(
                                    color: i == step ? t.colorScheme.primary : t.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: KeyedSubtree(key: ValueKey(step), child: steps[step]()),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (step > 0) TextButton(onPressed: () => setState(() => step--), child: const Text('Back')),
                      const Spacer(),
                      FilledButton(
                        onPressed: !_canNext || saving
                            ? null
                            : step == steps.length - 1
                            ? _finish
                            : () => setState(() => step++),
                        child: Text(step == steps.length - 1 ? 'Start using Rieki' : 'Continue'),
                      ),
                    ],
                  ),
                  if (_missing != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _missing!,
                        textAlign: TextAlign.end,
                        style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _choice<T>(T value, T group, String title, String subtitle, IconData icon, ValueChanged<T> on) {
    final t = Theme.of(context);
    final selected = value == group;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => on(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected ? t.colorScheme.primaryContainer.withValues(alpha: 0.5) : null,
            border: Border.all(
              color: selected ? t.colorScheme.primary : t.colorScheme.outlineVariant,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: selected ? t.colorScheme.primary : t.colorScheme.onSurfaceVariant),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.textTheme.titleSmall),
                    Text(subtitle, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check_circle, color: t.colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _businessStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: name,
        autofocus: true,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Business name',
          hintText: 'Your shop, brand or company name',
          helperText: 'Shown on your bills. You can add the legal name later in Settings.',
        ),
      ),
      const SizedBox(height: 18),
      Text('How do you work?', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 10),
      _choice(
        BusinessType.manufacturer,
        type,
        'I make products',
        'Buy raw material, produce, sell',
        Icons.precision_manufacturing_outlined,
        _setType,
      ),
      _choice(
        BusinessType.reseller,
        type,
        'I buy and sell goods',
        'Shop or trader: buy ready goods, sell with margin',
        Icons.storefront_outlined,
        _setType,
      ),
      _choice(BusinessType.hybrid, type, 'Both', 'Make some products, resell others', Icons.sync_alt, _setType),
    ],
  );

  void _setType(BusinessType v) => setState(() => type = v);

  /// The sample bakery fits only a food maker.
  bool get _offerSample => _makes && sw.sellsFood;

  Widget _appliesStep() {
    final t = Theme.of(context);
    Widget ask(String q, String detail, bool value, ValueChanged<bool> on) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(q, style: t.textTheme.titleSmall),
      subtitle: Text(detail),
      value: value,
      onChanged: (v) => setState(() => on(v)),
    );
    final rules = pack.labelRules;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tick what applies. Rieki shows only what you need; billing is always there.',
          style: t.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        ask(
          'I sell food',
          'FSSAI number on bills, veg / non-veg mark, ingredients and allergens on labels',
          sw.sellsFood,
          // Food usually has a use-by date: expiry follows, and can be changed.
          (v) => sw = sw.copyWith(sellsFood: v, expiry: v),
        ),
        if (sw.sellsFood) ...[
          Text('Your food is…', style: t.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (d, label) in const [
                (Diet.veg, 'Pure veg'),
                (Diet.nonVeg, 'Non-veg'),
                (Diet.mixed, 'Both veg & non-veg'),
              ])
                MarkChip(
                  mark: d == Diet.mixed ? null : (d == Diet.veg ? FoodMark.veg : FoodMark.nonVeg),
                  label: label,
                  selected: diet == d,
                  onSelected: () => setState(() => diet = d),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Sets the green / brown FSSAI mark on your products. With both, you choose per product.',
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Text('You sell…', style: t.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (v, label) in const [
                (SoldAs.packed, 'Packed (with label)'),
                (SoldAs.loose, 'Loose, by weight'),
                (SoldAs.both, 'Both'),
              ])
                ChoiceChip(label: Text(label), selected: soldAs == v, onSelected: (_) => setState(() => soldAs = v)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: fssai,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: rules.licenceName,
              helperText: 'Optional. Printed on your bills and labels. You can add it later in Settings.',
              errorText: fssai.text.trim().isEmpty || cleanLicenceNo(fssai.text, rules.licenceDigits) != null
                  ? null
                  : 'Should be ${rules.licenceDigits} digits',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
        ],
        if (!_makes)
          ask(
            'Do you keep stock?',
            'Buy goods, see what is on the shelf and low-stock alerts. Off: only bills',
            wantStock,
            (v) => wantStock = v,
          ),
        ask(
          'Expiry dates',
          'Batches with expiry: alerts before goods expire',
          sw.expiry,
          (v) => sw = sw.copyWith(expiry: v),
        ),
        ask(
          'Serial / IMEI numbers',
          'A number for each piece: mobiles, appliances, machines',
          sw.serials,
          (v) => sw = sw.copyWith(serials: v),
        ),
        ask('Warranty', 'Warranty months on items and bills', sw.warranty, (v) => sw = sw.copyWith(warranty: v)),
        ask(
          'Do you want to know your real profit?',
          'Cost of every item from your purchase bills, margins and price suggestions',
          wantProfit,
          (v) => wantProfit = v,
        ),
        ask(
          'Do you print packing labels?',
          '${rules.licence.isEmpty ? 'Labels' : '${rules.licence} labels'} with price, dates and barcode',
          wantLabels,
          (v) => wantLabels = v,
        ),
        ask(
          'Do customers or suppliers pay later (on credit)?',
          'Track who owes you and whom you owe',
          wantCredit,
          (v) => wantCredit = v,
        ),
        if (_makes) ...[
          const SizedBox(height: 12),
          Text('What do you call it?', style: t.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in Words.values)
                ChoiceChip(
                  label: Text(wordSets[w]!.label),
                  selected: sw.words == w,
                  onSelected: (_) => setState(() => sw = sw.copyWith(words: w)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'You make products, so stock, ${pack.formulaTerm.toLowerCase()}s and production are on'
            '${wantProfit ? '' : ' (they need costing, so that stays on too)'}. Change any of this later: Settings → Features.',
            style: t.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Widget _gstStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('GST registration', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 10),
      _choice(
        GstScheme.regular,
        scheme,
        'Regular GST',
        'GST paid on purchases is claimed back, so it is not part of cost',
        Icons.verified_outlined,
        (v) => setState(() => scheme = v),
      ),
      _choice(
        GstScheme.composition,
        scheme,
        'Composition scheme',
        'GST on purchases cannot be claimed, so it is added to cost',
        Icons.percent,
        (v) => setState(() => scheme = v),
      ),
      _choice(
        GstScheme.unregistered,
        scheme,
        'Not registered',
        'Purchase GST is added to cost; bills show no GST',
        Icons.block_outlined,
        (v) => setState(() => scheme = v),
      ),
      const SizedBox(height: 8),
      if (scheme != GstScheme.unregistered) ...[
        TextField(
          controller: gstin,
          onChanged: _onGstin,
          textCapitalization: TextCapitalization.characters,
          maxLength: 15,
          decoration: InputDecoration(
            labelText: 'GSTIN (optional)',
            hintText: '27ABCDE1234F1Z5',
            errorText: gstinError,
            helperText: 'Checked for format and check digit',
          ),
        ),
        const SizedBox(height: 8),
      ],
      // Type to find it: 38 states and UTs are a long list to scroll.
      DropdownMenu<String>(
        key: ValueKey(stateCode), // a GSTIN fills it in
        initialSelection: stateCode,
        expandedInsets: EdgeInsets.zero,
        enableFilter: true,
        requestFocusOnTap: true,
        menuHeight: 300,
        label: const Text('Your state'),
        hintText: 'Type to search, e.g. Maha',
        helperText: 'Decides CGST+SGST or IGST on your bills',
        dropdownMenuEntries: [for (final s in gstStates) DropdownMenuEntry(value: s.code, label: s.toString())],
        onSelected: (v) {
          if (v != null) setState(() => stateCode = v);
        },
      ),
    ],
  );

  Widget _startStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Your Rieki is ready', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 4),
      Text(
        '${[for (final m in Module.values)
          if (_modules.contains(m)) moduleInfo[m]!.name].join(' · ')}\n'
        'Add more any time: Settings → Features.',
      ),
      const SizedBox(height: 16),
      HowItWorks(
        pack: pack,
        makes: _makes,
        resells: type == BusinessType.hybrid,
        stock: _modules.contains(Module.stock),
        profit: _modules.contains(Module.costing),
        credit: _modules.contains(Module.credit),
      ),
      const SizedBox(height: 16),
      if (_offerSample) ...[
        _choice(
          false,
          sample,
          'Start empty (recommended)',
          'Rieki guides you step by step: your raw materials, a recipe, stock and your first bill',
          Icons.inventory_2_outlined,
          (v) => setState(() => sample = v),
        ),
        _choice(
          true,
          sample,
          'Explore with a sample bakery first',
          'Adds example items and recipes (maida, sugar, bread…). Remove them any time: Settings → Remove sample data',
          Icons.auto_awesome_outlined,
          (v) => setState(() => sample = v),
        ),
      ],
    ],
  );
}
