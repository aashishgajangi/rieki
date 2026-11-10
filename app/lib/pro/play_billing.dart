import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../data/store.dart';
import 'pro_service.dart';

/// Rieki Pro through Google Play (Android only). Rieki talks only to the Play
/// Store app on the phone; the Play Store does the payment and its own
/// internet. Active subscriptions are re-confirmed every time Rieki starts.
class PlayBilling extends ChangeNotifier {
  /// Subscription id in Play Console → Monetize → Subscriptions.
  static const productId = 'rieki_pro';

  final RiekiStore Function() store;
  PlayBilling(this.store);

  StreamSubscription<List<PurchaseDetails>>? _sub;
  bool available = false;
  bool busy = false;
  String? error;

  /// What to show per plan ('yearly', 'monthly'): the free-trial offer if
  /// Play has one for that plan, else the plan itself. Unknown plans are
  /// ignored, so a plan added in Play Console never confuses older screens.
  final Map<String, ProductDetails> plans = {};

  static const planOrder = ['yearly', 'monthly'];

  /// The plan shown first (yearly), for older code paths.
  ProductDetails? get product => plans['yearly'] ?? plans.values.firstOrNull;

  static bool get supported => Platform.isAndroid;

  Future<void> start() async {
    if (!supported || _sub != null) return;
    final iap = InAppPurchase.instance;
    try {
      available = await iap.isAvailable();
      if (!available) return;
      _sub = iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
        error = '$e';
        notifyListeners();
      });
      final r = await iap.queryProductDetails({productId});
      plans.clear();
      for (final d in r.productDetails) {
        final plan = basePlanOf(d);
        if (plan == null || !planOrder.contains(plan)) continue;
        // Prefer the trial offer for each plan.
        if (!plans.containsKey(plan) || (_isOffer(d) && !_isOffer(plans[plan]!))) plans[plan] = d;
      }
      if (plans.isEmpty) error = 'Rieki Pro can only be bought in Rieki installed from Google Play.';
      await iap.restorePurchases();
    } catch (e) {
      error = '$e';
    }
    notifyListeners();
  }

  static String? basePlanOf(ProductDetails d) {
    if (d is! GooglePlayProductDetails) return null;
    final i = d.subscriptionIndex;
    final offers = d.productDetails.subscriptionOfferDetails;
    return i == null || offers == null ? null : offers[i].basePlanId;
  }

  static bool _isOffer(ProductDetails d) {
    if (d is! GooglePlayProductDetails) return false;
    final i = d.subscriptionIndex;
    final offers = d.productDetails.subscriptionOfferDetails;
    return i != null && offers != null && offers[i].offerId != null;
  }

  /// True if this plan's offer starts with free days.
  static bool hasTrial(ProductDetails d) => _isOffer(d);

  Future<void> buy([String plan = 'yearly']) async {
    final p = plans[plan];
    if (p == null) {
      error ??= 'Rieki Pro can only be bought in Rieki installed from Google Play.';
      notifyListeners();
      return;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await InAppPurchase.instance.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
    } catch (e) {
      busy = false;
      error = '$e';
      notifyListeners();
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID != productId) continue;
      switch (p.status) {
        case PurchaseStatus.purchased || PurchaseStatus.restored:
          await ProService(store()).confirmPlay();
          busy = false;
        case PurchaseStatus.error:
          error = p.error?.message ?? 'The purchase did not go through.';
          busy = false;
        case PurchaseStatus.canceled:
          busy = false;
        case PurchaseStatus.pending:
          break;
      }
      if (p.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(p);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
