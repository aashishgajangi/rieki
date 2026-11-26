import 'package:flutter/material.dart';
import 'package:rieki_core/rieki_core.dart';

import '../../data/db.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/help_texts.dart';
import 'import_items_screen.dart';
import 'item_editor.dart';

String kindLabel(ItemKind k) => switch (k) {
  ItemKind.purchased => 'Purchased',
  ItemKind.manufactured => 'Made here',
  ItemKind.both => 'Made & bought',
};

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});
  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  String query = '';
  String? category;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final all = store.activeItems;
    final categories = {...store.pack.categories, ...all.map((i) => i.category)}.where((c) => c.isNotEmpty).toList();
    final shown = all
        .where((i) => category == null || i.category == category)
        .where((i) => query.isEmpty || i.name.toLowerCase().contains(query.toLowerCase()))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          help: store.uses(Module.making) ? Help.items : Help.itemsShop,
          title: 'Items',
          subtitle: store.uses(Module.making)
              ? 'Raw materials, packing, semi-finished and finished goods'
              : 'Goods you buy and sell, packing and consumables',
          action: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ImportItemsScreen())),
                icon: const Icon(Icons.upload_file),
                label: const Text('Import'),
              ),
              FilledButton.icon(
                onPressed: () => showEditor(context, const ItemEditor()),
                icon: const Icon(Icons.add),
                label: const Text('New item'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search items'),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: category == null,
              onSelected: (_) => setState(() => category = null),
            ),
            for (final c in categories)
              ChoiceChip(label: Text(c), selected: category == c, onSelected: (_) => setState(() => category = c)),
          ],
        ),
        const SizedBox(height: 16),
        if (all.isEmpty)
          EmptyState(
            icon: Icons.category_outlined,
            title: 'No items yet',
            message: store.uses(Module.making)
                ? 'Add what you buy first — ${store.pack.inputTerm} and packing — then what you make.'
                : 'Add the goods you sell, with their cost and selling price.',
            action: FilledButton(
              onPressed: () => showEditor(context, const ItemEditor()),
              child: const Text('Add first item'),
            ),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, item) in shown.indexed) ...[
                  if (i > 0) Divider(height: 1, color: t.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  _ItemTile(item: item, store: store),
                ],
                if (shown.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('No items match')),
              ],
            ),
          ),
      ],
    );
  }
}

class _ItemTile extends StatelessWidget {
  final ItemRow item;
  final RiekiStore store;
  const _ItemTile({required this.item, required this.store});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final hasFormula = store.formulaForItem(item.id) != null;
    final sold =
        !store.uses(Module.making) || item.salePrice != null || store.saleLines.any((l) => l.itemId == item.id);
    final type = itemTypeOf(
      kind: item.kind,
      trackStock: item.trackStock,
      usedInRecipe: store.formulaLines.any((l) => l.itemId == item.id),
      sold: sold,
      category: item.category,
      override: item.stockClass,
    );
    final unit = unitWord(item.stockUnit);

    // What it costs: a made item from its recipe, a bought one from its cost.
    String? costText;
    if (item.kind == ItemKind.manufactured || (item.kind == ItemKind.both && hasFormula)) {
      try {
        costText = 'Cost ${inr(FormulaCoster(store).unitCostOf('${item.id}'))}';
      } catch (_) {
        costText = hasFormula ? 'check ${store.pack.formulaTerm.toLowerCase()}' : 'no ${store.pack.formulaTerm.toLowerCase()}';
      }
    } else if (item.standardCost != null) {
      costText = 'Buy ${inr(item.standardCost!)}';
    } else if (type != ItemType.service) {
      costText = 'no cost';
    }

    // What it sells for, as prices are typed (incl. GST when Settings says so,
    // R26a). Raw and packing material are not sold: no price asked.
    final forSale = type != ItemType.rawMaterial && type != ItemType.packing;
    final price = item.salePrice;
    final sellText = price == null
        ? (forSale ? 'Set price' : null)
        : 'Sell ${inr(store.pricesInclGst ? priceWithGst(price, item.gstRate) : price)}';

    final muted = t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant).merge(tabular);
    final strong = t.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600).merge(tabular);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      onTap: () => showEditor(context, ItemEditor(item: item)),
      leading: CircleAvatar(
        backgroundColor: t.colorScheme.primaryContainer,
        child: Text(
          item.name.characters.first.toUpperCase(),
          style: TextStyle(color: t.colorScheme.onPrimaryContainer, fontWeight: FontWeight.w600),
        ),
      ),
      title: Text(item.name),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (costText != null || sellText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (costText != null) Text(costText, style: muted),
                    if (costText != null && sellText != null) Text(' · ', style: muted),
                    if (sellText != null)
                      Text(
                        sellText,
                        style: price == null ? strong?.copyWith(color: t.colorScheme.error) : strong,
                      ),
                    Text(' per $unit', style: muted),
                    // Other selling units with their own price (docs R1b).
                    for (final u in store.unitPricesOf(item.id).keys)
                      Text(
                        ' · ${inr(store.salesSvc.defaultPrice(item, u, includeTax: store.pricesInclGst)!)} per ${unitWord(u)}',
                        style: muted,
                      ),
                  ],
                ),
              ),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Pill(itemTypeInfo[type]!.label),
                if (item.category.isNotEmpty) Pill(item.category, color: t.colorScheme.tertiary),
                if (item.expiryTracked) const Pill('Expiry', color: Colors.deepOrange),
                if (item.warrantyTracked) const Pill('Warranty', color: Colors.indigo),
                Pill('GST ${fixed(item.gstRate, item.gstRate.isInteger ? 0 : 2)}%', color: t.colorScheme.outline),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
