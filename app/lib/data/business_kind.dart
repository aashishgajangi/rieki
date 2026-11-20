import 'package:rieki_core/rieki_core.dart';


/// Industries that fit what the business does: resellers get the trading
/// packs (any goods first, then food & grocery; no recipes/production); makers and "both" get the packs with
/// production. Used by the setup wizard and Settings.
/// Rieki is for food businesses first: packs in [hiddenPacks] are not offered
/// to new businesses, but a business already using one ([keep]) keeps it.
List<IndustryPack> packsFor(BusinessType t, {String? keep}) => t == BusinessType.reseller
    ? [shopPack, resellerPack]
    : industryPacks.where((p) => p.production && (!hiddenPacks.contains(p.id) || p.id == keep)).toList();

const hiddenPacks = {'electronics'};

/// The industry to use after switching to [t]: keep the current one if it
/// still fits, otherwise the first that does (food for makers).
IndustryPack packAfterTypeChange(BusinessType t, String currentPackId) {
  final fits = packsFor(t, keep: currentPackId);
  return fits.where((p) => p.id == currentPackId).firstOrNull ?? fits.first;
}
