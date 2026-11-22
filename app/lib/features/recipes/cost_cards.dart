import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../theme.dart';
import '../../widgets/decimal_field.dart';

enum PriceMode { margin, markup }

class CostSummaryCard extends StatelessWidget {
  final String unit;
  final FormulaCost cost;

  /// Extra "cost per …" lines, e.g. ('pcs', 10.05).
  final List<(String, Rational)> perUnit;

  /// Unit shown as the big headline number (defaults to [unit]).
  final (String, Rational)? headline;
  const CostSummaryCard({super.key, required this.unit, required this.cost, this.perUnit = const [], this.headline});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      color: t.colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: t.colorScheme.onPrimary),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cost per ${headline?.$1 ?? unit}', style: TextStyle(color: t.colorScheme.onPrimary.withValues(alpha: 0.8))),
              const SizedBox(height: 4),
              Text(
                inr(headline?.$2 ?? cost.unitCost, scale: 2),
                style: t.textTheme.displaySmall?.copyWith(
                  color: t.colorScheme.onPrimary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: tabular.fontFeatures,
                ),
              ),
              Text(
                'exact: ₹${fixed(headline?.$2 ?? cost.unitCost, 6)}',
                style: TextStyle(fontSize: 12, color: t.colorScheme.onPrimary.withValues(alpha: 0.7)),
              ),
              for (final (u, c) in perUnit)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${inr(c)} per ${unitWord(u)}',
                    style: t.textTheme.titleMedium?.copyWith(
                      color: t.colorScheme.onPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: tabular.fontFeatures,
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              _kv('Materials', inr(cost.materialCost)),
              _kv('  of which wastage', inr(cost.wastageCost)),
              _kv('Direct costs', inr(cost.directCost)),
              Divider(color: t.colorScheme.onPrimary.withValues(alpha: 0.25)),
              _kv('Batch total (${qtyText(cost.outputStockQty)} $unit)', inr(cost.total), bold: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kv(String k, String v, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(k)),
        Text(v, style: tabular.copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
      ],
    ),
  );
}

class PricingCard extends StatelessWidget {
  final Rational unitCost, overhead, target, gstRate;
  final Rational? roundStep;
  final String unitLabel;
  final PriceMode mode;
  final ValueChanged<PriceMode> onMode;
  final ValueChanged<Rational> onTarget, onGst;
  final ValueChanged<Rational?> onRound;

  /// Units the product can be priced in (e.g. kg, pcs) and the chosen one.
  final List<String> sellUnits;
  final ValueChanged<String>? onSellUnit;

  /// The product's saved selling price per [unitLabel] (before GST), if any,
  /// and how to save the suggested one — billing uses the saved price.
  final Rational? currentPrice;
  final ValueChanged<Rational>? onUsePrice;

  const PricingCard({
    super.key,
    required this.unitCost,
    required this.overhead,
    required this.unitLabel,
    required this.mode,
    required this.target,
    required this.roundStep,
    required this.gstRate,
    required this.onMode,
    required this.onTarget,
    required this.onRound,
    required this.onGst,
    this.sellUnits = const [],
    this.onSellUnit,
    this.currentPrice,
    this.onUsePrice,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final fullCost = unitCost + overhead;
    Rational? raw;
    if (mode == PriceMode.markup) {
      raw = priceForMarkup(fullCost, target);
    } else if (target < hundred) {
      raw = priceForMargin(fullCost, target);
    }
    final price = raw == null ? null : (roundStep == null ? raw : PriceRounding(roundStep!).apply(raw));

    Widget kv(String k, String v, {Color? color, bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(k)),
          Text(
            v,
            style: tabular.copyWith(color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w500),
          ),
        ],
      ),
    );

    final contribution = price == null ? null : price - unitCost;
    final profit = price == null ? null : price - fullCost;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Price suggestion', style: t.textTheme.titleMedium)),
                if (sellUnits.length > 1)
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: [for (final u in sellUnits) ButtonSegment(value: u, label: Text('per $u'))],
                    selected: {unitLabel},
                    onSelectionChanged: (s) => onSellUnit?.call(s.first),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<PriceMode>(
                  segments: const [
                    ButtonSegment(value: PriceMode.margin, label: Text('Margin')),
                    ButtonSegment(value: PriceMode.markup, label: Text('Markup')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) => onMode(s.first),
                ),
                DecimalField(value: target, suffix: '%', width: 90, onChanged: onTarget),
                DropdownButton<Rational?>(
                  value: roundStep,
                  underline: const SizedBox(),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('No rounding')),
                    for (final s in [1, 5, 10]) DropdownMenuItem(value: di(s), child: Text('Round up to ₹$s')),
                  ],
                  onChanged: onRound,
                ),
              ],
            ),
            const SizedBox(height: 16),
            kv('Product cost', inrCost(unitCost)),
            kv('Overhead share (rent, salaries…)', inr(overhead)),
            kv('Full cost', inrCost(fullCost), bold: true),
            const Divider(height: 24),
            if (price == null)
              Text('Margin must be below 100%', style: TextStyle(color: t.colorScheme.error))
            else ...[
              Row(
                children: [
                  Expanded(child: Text('Selling price (ex-GST) per $unitLabel', style: t.textTheme.titleSmall)),
                  Text(
                    inr(price),
                    style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, fontFeatures: tabular.fontFeatures),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (onUsePrice != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: t.colorScheme.primaryContainer.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          currentPrice == null
                              ? 'No selling price saved yet — billing needs one.'
                              : currentPrice == price
                              ? 'This is your selling price in billing.'
                              : 'Billing uses ${inr(currentPrice!)} per $unitLabel now.',
                          style: t.textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (currentPrice != price)
                        FilledButton(
                          onPressed: () => onUsePrice!(price),
                          child: Text(currentPrice == null ? 'Use ${inr(price)}' : 'Change to ${inr(price)}'),
                        )
                      else
                        const Icon(Icons.check_circle, color: RiekiColors.profit),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              kv('Achieved margin', '${fixed(marginPctOf(price, fullCost), 2)}%'),
              kv('Achieved markup', '${fixed(markupPctOf(price, fullCost), 2)}%'),
              kv(
                'Contribution (price − product cost)',
                inr(contribution!),
                color: contribution >= zero ? RiekiColors.profit : RiekiColors.loss,
              ),
              kv('Profit after overhead', inr(profit!), color: profit >= zero ? RiekiColors.profit : RiekiColors.loss, bold: true),
              const Divider(height: 24),
              Row(
                children: [
                  const Expanded(child: Text('GST rate')),
                  DecimalField(value: gstRate, suffix: '%', width: 80, onChanged: onGst),
                ],
              ),
              kv('Price incl. GST', inr(roundMoney(price * (one + pct(gstRate)))), bold: true),
            ],
          ],
        ),
      ),
    );
  }
}

/// The product's own selling price (used by billing) and the profit it gives
/// per piece, per kg and per batch. Price is before GST; cost is the full
/// cost (product + overhead share).
class ProfitCard extends StatelessWidget {
  final String productName;
  final String stockUnit;
  final Rational? salePrice; // per stock unit, before GST

  /// GST charged on the price (null = no GST): shows what the customer pays.
  final Rational? gstRate;
  final Rational fullCostPerStockUnit;
  final Rational batchStockQty;
  final String batchLabel;

  /// (unit, stock units per that unit), stock unit first.
  final List<(String, Rational)> units;
  final ValueChanged<Rational?> onPrice;

  /// Prices are typed and shown including GST (Settings → GST, R26a);
  /// [salePrice] and [onPrice] stay before GST.
  final bool inclusive;

  const ProfitCard({
    this.inclusive = false,
    super.key,
    required this.productName,
    required this.stockUnit,
    required this.salePrice,
    this.gstRate,
    required this.fullCostPerStockUnit,
    required this.batchStockQty,
    required this.batchLabel,
    required this.units,
    required this.onPrice,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final p = salePrice;
    final base = p == null ? null : UnitProfit(p, fullCostPerStockUnit);
    final incl = inclusive && gstRate != null;
    final word = unitWord(stockUnit);
    // What the owner sees and types (with GST when inclusive).
    Rational shown(Rational before) => incl ? priceWithGst(before, gstRate!) : before;
    Rational stored(Rational typed) => incl ? priceBeforeGst(typed, gstRate!) : typed;
    final typed = p == null ? null : shown(p);
    Text num(String s, {Color? c, bool bold = false}) => Text(
      s,
      textAlign: TextAlign.right,
      style: tabular.copyWith(color: c, fontWeight: bold ? FontWeight.w700 : null, fontSize: 13),
    );
    Color pc(Rational v) => v >= zero ? RiekiColors.profit : RiekiColors.loss;
    TableRow row(String label, UnitProfit u, {bool bold = false}) => TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w600 : null, fontSize: 13)),
        ),
        num(inr(u.price)),
        num(inr(u.cost)),
        num(inr(u.profit), c: pc(u.profit), bold: true),
      ],
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Selling price & profit', style: t.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Cost ${inrCost(fullCostPerStockUnit)} per $word. Pick a margin, or type your own price — billing uses it.'
              '${gstRate == null ? '' : incl ? ' Prices here include ${qtyText(gstRate!)}% GST${p == null ? '' : ' (${inr(p)} + GST)'}; profit is worked out before GST.' : ' Prices here are before GST${p == null ? '' : ' (customer pays ${inr(priceWithGst(p, gstRate!))} with ${qtyText(gstRate!)}% GST)'}.'}',
              style: t.textTheme.bodySmall,
            ),
            if (base != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: base.profit >= zero ? t.colorScheme.primaryContainer : t.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      base.profit >= zero
                          ? 'You earn ${inr(base.profit)} on every $word'
                          : 'You lose ${inr(-base.profit)} on every $word',
                      style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (base.marginPct != null && base.profit >= zero)
                      Text('At ${inr(typed!)} — that is ${fixed(base.marginPct!, 1)}% of the price before GST (your margin).'),
                    if (base.profit < zero) const Text('This price is below the full cost. Pick a margin below.'),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in [20, 30, 40, 50])
                  if (fullCostPerStockUnit > zero)
                    Builder(
                      builder: (_) {
                        // Rounded up to a whole rupee as the customer sees it;
                        // the chip shows the margin that price really gives.
                        final mp = ceilToStep(shown(priceForMargin(fullCostPerStockUnit, di(m))), one);
                        return ChoiceChip(
                          label: Text('${inr(mp)} · ${fixed(marginPctOf(stored(mp), fullCostPerStockUnit), 0)}% margin'),
                          selected: typed == mp,
                          onSelected: (_) => onPrice(stored(mp)),
                        );
                      },
                    ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text('Or type your price per $word\n(${incl ? 'including' : 'before'} GST)')),
                DecimalField.optional(
                  key: ValueKey('sp-$productName-$stockUnit-$p'),
                  value: typed,
                  prefix: '₹',
                  hint: 'not set',
                  width: 130,
                  onOptionalChanged: (v) => onPrice(v == null ? null : stored(v)),
                ),
              ],
            ),
            if (base == null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('Pick a margin above or type your price — then you see your profit here.', style: t.textTheme.bodySmall),
              )
            else ...[
              const SizedBox(height: 14),
              Table(
                columnWidths: const {0: FlexColumnWidth(1.6), 1: FlexColumnWidth(1.1), 2: FlexColumnWidth(1.1), 3: FlexColumnWidth(1.1)},
                children: [
                  TableRow(
                    children: [
                      const SizedBox(),
                      for (final h in ['Price', 'Cost', 'Profit']) Text(h, textAlign: TextAlign.right, style: t.textTheme.labelMedium),
                    ],
                  ),
                  for (final (u, f) in units) row('per $u', base.per(f)),
                  row(batchLabel, base.times(batchStockQty), bold: true),
                ],
              ),
              const SizedBox(height: 6),
              Text('Profit is after the product cost and overhead share, before GST.', style: t.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
