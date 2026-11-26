import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

/// "How you'll use Rieki": the everyday flow for this kind of business,
/// as numbered steps. Shown at the end of setup so a new owner knows the
/// order before the first screen (the Home checklist then walks it).
class HowItWorks extends StatelessWidget {
  final IndustryPack pack;
  /// Makes products (recipes and batches), not only resells.
  final bool makes;
  /// Also resells ready goods.
  final bool resells;
  /// Records purchases and keeps stock.
  final bool stock;
  final bool profit;
  final bool credit;

  const HowItWorks({
    super.key,
    required this.pack,
    required this.makes,
    this.resells = false,
    this.stock = true,
    this.profit = true,
    this.credit = false,
  });

  static List<(IconData, String, String)> stepsFor({
    required IndustryPack pack,
    required bool makes,
    bool resells = false,
    bool stock = true,
    bool profit = true,
    bool credit = false,
  }) {
    final formula = pack.formulaTerm.toLowerCase(), run = pack.runTerm.toLowerCase();
    return [
      if (makes)
        (
          Icons.inventory_2_outlined,
          'Add your raw materials',
          'Your ${pack.inputTerm} and packing${resells ? ', and the goods you resell' : ''}, with the unit you buy in.',
        )
      else
        (Icons.inventory_2_outlined, 'Add your items', 'Each product you sell, with its selling price.'),
      if (makes)
        (Icons.menu_book_outlined, 'Write the $formula', 'What goes into one $run and how many it makes. Rieki works out the cost of one.'),
      if (makes || stock)
        (Icons.receipt_long_outlined, 'Enter your purchase bills', 'Stock goes up and Rieki learns what each item really costs you.'),
      if (makes)
        (Icons.precision_manufacturing_outlined, 'Make a $run', 'What you used goes down, finished products go up — no counting by hand.'),
      (
        Icons.point_of_sale_outlined,
        'Sell with a bill',
        'A bill in seconds. ${stock || makes ? 'Stock goes down by itself.' : 'Share or print it.'}${credit ? ' Unpaid amount goes on credit.' : ''}',
      ),
      if (profit) (Icons.trending_up, 'See your profit', 'Cost, selling price and margin for every product, every day.'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final steps = stepsFor(pack: pack, makes: makes, resells: resells, stock: stock, profit: profit, credit: credit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('How you will use Rieki', style: t.textTheme.titleSmall),
        const SizedBox(height: 10),
        for (final (i, (icon, title, detail)) in steps.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: t.colorScheme.primary,
                      child: Text('${i + 1}', style: TextStyle(fontSize: 13, color: t.colorScheme.onPrimary, fontWeight: FontWeight.w700)),
                    ),
                    if (i < steps.length - 1)
                      Expanded(child: Container(width: 2, color: t.colorScheme.primary.withValues(alpha: .35))),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14, top: 3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(icon, size: 18, color: t.colorScheme.primary),
                            const SizedBox(width: 6),
                            Expanded(child: Text(title, style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600))),
                          ],
                        ),
                        Text(detail, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        Text(
          'Home then walks you through it, one step at a time.',
          style: t.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
        ),
      ],
    );
  }
}
