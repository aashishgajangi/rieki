import 'package:rieki_core/rieki_core.dart';


/// Industries that fit what the business does: resellers get the reseller
/// pack (no recipes/production); makers and "both" get the packs with
/// production. Used by the setup wizard and Settings.
List<IndustryPack> packsFor(BusinessType t) =>
    t == BusinessType.reseller ? [resellerPack] : industryPacks.where((p) => p.production).toList();

/// The industry to use after switching to [t]: keep the current one if it
/// still fits, otherwise the first that does (food for makers).
IndustryPack packAfterTypeChange(BusinessType t, String currentPackId) {
  final fits = packsFor(t);
  return fits.where((p) => p.id == currentPackId).firstOrNull ?? fits.first;
}
