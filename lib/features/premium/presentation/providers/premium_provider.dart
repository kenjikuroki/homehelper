import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _productId = 'unlock_helper1';
const _premiumKey = 'is_premium';

final isPremiumProvider =
    NotifierProvider<PremiumNotifier, bool>(PremiumNotifier.new);
final isPurchasingProvider = StateProvider<bool>((ref) => false);

class PremiumNotifier extends Notifier<bool> {
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Completer<String?>? _purchaseCompleter;
  Completer<bool>? _restoreCompleter;

  @override
  bool build() {
    _init();
    ref.onDispose(() => _subscription?.cancel());
    return false;
  }

  Future<void> _init() async {
    // キャッシュ済みのプレミアム状態を即時反映
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_premiumKey) ?? false) {
      state = true;
      return;
    }

    // 購入ストリームを監視
    _subscription = InAppPurchase.instance.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (e) => debugPrint('❌ [IAP] Stream error: $e'),
    );

    // 起動時に既存購入を復元（サイレント）
    try {
      await InAppPurchase.instance.restorePurchases();
    } catch (e) {
      debugPrint('❌ [IAP] Restore on launch error: $e');
    }
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID != _productId) continue;

      debugPrint('💳 [IAP] status=${purchase.status} id=${purchase.productID}');

      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        // トランザクション完了をAppleに通知
        if (purchase.pendingCompletePurchase) {
          await InAppPurchase.instance.completePurchase(purchase);
        }
        // プレミアム状態を永続化
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_premiumKey, true);
        state = true;

        if (purchase.status == PurchaseStatus.purchased) {
          _purchaseCompleter?.complete('success');
          _purchaseCompleter = null;
        } else {
          _restoreCompleter?.complete(true);
          _restoreCompleter = null;
        }
      } else if (purchase.status == PurchaseStatus.error) {
        debugPrint('❌ [IAP] Error: ${purchase.error}');
        _purchaseCompleter?.complete('ERR_${purchase.error?.code ?? 'unknown'}');
        _purchaseCompleter = null;
        _restoreCompleter?.complete(false);
        _restoreCompleter = null;
      } else if (purchase.status == PurchaseStatus.canceled) {
        _purchaseCompleter?.complete('cancelled');
        _purchaseCompleter = null;
      }
    }
    ref.read(isPurchasingProvider.notifier).state = false;
  }

  Future<String?> purchasePremiumWithResult() async {
    ref.read(isPurchasingProvider.notifier).state = true;
    try {
      final available = await InAppPurchase.instance.isAvailable();
      if (!available) {
        ref.read(isPurchasingProvider.notifier).state = false;
        return 'ERR_STORE_UNAVAILABLE';
      }

      final response =
          await InAppPurchase.instance.queryProductDetails({_productId});
      if (response.productDetails.isEmpty) {
        debugPrint('❌ [IAP] Product not found. notFoundIDs=${response.notFoundIDs}');
        ref.read(isPurchasingProvider.notifier).state = false;
        return 'ERR_PRODUCT_NOT_FOUND';
      }

      _purchaseCompleter = Completer<String?>();
      final param = PurchaseParam(productDetails: response.productDetails.first);
      await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);

      // ストリーム経由で結果が来るまで待つ（最大60秒）
      return await _purchaseCompleter!.future
          .timeout(const Duration(seconds: 60), onTimeout: () {
        ref.read(isPurchasingProvider.notifier).state = false;
        return 'ERR_TIMEOUT';
      });
    } catch (e) {
      debugPrint('❌ [IAP] Unexpected error: $e');
      ref.read(isPurchasingProvider.notifier).state = false;
      _purchaseCompleter = null;
      return 'ERR_$e';
    }
  }

  Future<bool> restorePurchases() async {
    try {
      _restoreCompleter = Completer<bool>();
      await InAppPurchase.instance.restorePurchases();

      // 復元結果をストリーム経由で受け取る（最大15秒）
      return await _restoreCompleter!.future
          .timeout(const Duration(seconds: 15), onTimeout: () {
        _restoreCompleter = null;
        return state; // タイムアウト時は現在の状態を返す
      });
    } catch (e) {
      debugPrint('❌ [IAP] Restore error: $e');
      _restoreCompleter = null;
      return false;
    }
  }
}
