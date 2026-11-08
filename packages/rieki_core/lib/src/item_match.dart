import 'bill_reader.dart' show ReadLine;
import 'num.dart';
import 'units.dart';

/// Matching the item name printed on a supplier's bill to one of the
/// business's items (docs R21). Exact remembered names win; otherwise a
/// word-overlap score, and only a clear winner is suggested.

/// "MAIDA (50 KG) BAG." → "maida 50 kg bag"
String normalizeItemText(String s) => s
    .toLowerCase()
    .replaceAllMapped(RegExp(r'(\d)([a-z])'), (m) => '${m[1]} ${m[2]}')
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
    .trim();

const _noise = {
  'kg', 'kgs', 'g', 'gm', 'gms', 'gram', 'grams', 'ltr', 'l', 'ml', 'pcs', 'pc', 'nos', 'no', 'bag', 'bags', 'box',
  'pkt', 'pack', 'packet', 'of', 'the', 'and', 'x', 'per', 'qty', 'new', 'brand', 'quality', 'premium', 'best',
};

Set<String> _tokens(String s) => {
  for (final t in normalizeItemText(s).split(' '))
    if (t.isNotEmpty && !_noise.contains(t) && !RegExp(r'^\d+$').hasMatch(t)) t,
};

/// Similarity 0–100 between a bill text and an item name: the share of
/// the item name's words found on the bill (a word also matches its
/// abbreviation, e.g. "ref" ↔ "refined"; misspellings are not guessed),
/// less 5 for each extra word on the bill.
int nameScore(String billText, String itemName) {
  final a = _tokens(billText), b = _tokens(itemName);
  if (a.isEmpty || b.isEmpty) return 0;
  var hit = 0;
  for (final w in b) {
    if (a.any((x) => x == w || (x.length >= 3 && w.length >= 3 && (x.startsWith(w) || w.startsWith(x))))) hit++;
  }
  // Every item word found → strong; extra bill words lower it a little.
  final cover = hit * 100 ~/ b.length;
  final extra = a.length - hit;
  return (cover - extra * 5).clamp(0, 100);
}

/// Best item for [billText]: a remembered name (same supplier first, then
/// any supplier), else the best name score ≥ 60 that beats the runner-up
/// by at least 15 (or is a perfect 100 against a partial match). Null
/// when unsure — the owner picks.
K? matchItem<K>(
  String billText,
  Map<K, String> itemNames, {
  Map<String, K> rememberedForSupplier = const {},
  Map<String, K> rememberedAny = const {},
}) {
  final key = normalizeItemText(billText);
  final r = rememberedForSupplier[key] ?? rememberedAny[key];
  if (r != null && itemNames.containsKey(r)) return r;
  K? best;
  var bestScore = 0, second = 0;
  for (final e in itemNames.entries) {
    final s = nameScore(billText, e.value);
    if (s > bestScore) {
      second = bestScore;
      bestScore = s;
      best = e.key;
    } else if (s > second) {
      second = s;
    }
  }
  // A perfect match (every word, nothing extra) beats any partial one.
  final clear = bestScore - second >= 15 || (bestScore == 100 && second < 100);
  return bestScore >= 60 && clear ? best : null;
}

/// A new item suggested from a bill line the business does not have yet
/// (docs R21). The owner reviews it before it is saved.
class NewItemSuggestion {
  final String name;
  final String stockUnit;

  /// "1 Bag = 50 kg" when the bill's unit is a pack and the pack size is
  /// printed in the name; null otherwise.
  final (String packUnit, Rational qty)? pack;
  final Rational? gstRate;
  final String hsn;
  const NewItemSuggestion({required this.name, required this.stockUnit, this.pack, this.gstRate, this.hsn = ''});
}

/// Stock unit and pack conversion from what the bill prints:
/// - a standard unit ("Kgs", "Ltr", "Nos") is the stock unit;
/// - a pack unit ("Bag", "Box", "Pkt") with a size in the name
///   ("Maida 50kg Bag", "Oil 15L") → stock in that size's unit, with
///   "1 Bag = 50 kg";
/// - otherwise pieces.
NewItemSuggestion suggestNewItem(ReadLine l) {
  final name = l.description.replaceAll(RegExp(r'\s+'), ' ').trim();
  final printed = l.unit.trim();
  final std = Units.fromText(printed);
  final size = RegExp(r'(\d+(?:\.\d+)?)\s*(kg|kgs|g|gm|gms|gram|grams|ltr|litre|liter|l|ml)\b', caseSensitive: false)
      .allMatches(name)
      .lastOrNull;
  if (std != null) {
    return NewItemSuggestion(name: name, stockUnit: std.code, gstRate: l.gstRate, hsn: l.hsn);
  }
  if (size != null) {
    final u = Units.fromText(size.group(2)!)!;
    final qty = d(size.group(1)!);
    return NewItemSuggestion(
      name: name,
      stockUnit: u.code,
      pack: printed.isEmpty || qty <= zero ? null : (printed.toLowerCase().replaceAll('.', ''), qty),
      gstRate: l.gstRate,
      hsn: l.hsn,
    );
  }
  return NewItemSuggestion(name: name, stockUnit: 'pcs', gstRate: l.gstRate, hsn: l.hsn);
}
