import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

// FIXME: 実際のAPIキーに置き換えてください
const _appleApiKey = 'appl_YOUR_APPLE_API_KEY';
const _googleApiKey = 'goog_YOUR_GOOGLE_API_KEY';

final isPremiumProvider = NotifierProvider<PremiumNotifier, bool>(PremiumNotifier.new);
final isPurchasingProvider = StateProvider<bool>((ref) => false);

class PremiumNotifier extends Notifier<bool> {
  @override
  bool build() {
    _initRevenueCat();
    return false; // 初期状態は無料プラン
  }

  Future<void> _initRevenueCat() async {
    try {
      await Purchases.setLogLevel(LogLevel.info);
      if (Platform.isIOS) {
        await Purchases.configure(PurchasesConfiguration(_appleApiKey));
      } else if (Platform.isAndroid) {
        await Purchases.configure(PurchasesConfiguration(_googleApiKey));
      }

      final customerInfo = await Purchases.getCustomerInfo();
      _checkEntitlement(customerInfo);
      
      // リスナー登録
      Purchases.addCustomerInfoUpdateListener((info) {
        _checkEntitlement(info);
      });
    } catch (_) {
      // 初期化エラーは無視して無料プランとして扱う
    }
  }

  void _checkEntitlement(CustomerInfo info) {
    // Entitlement ID が 'premium' であると仮定
    final isPro = info.entitlements.all['premium']?.isActive ?? false;
    state = isPro;
  }

  Future<bool> purchasePremium() async {
    // 開発用モック：APIキーが未変更の場合はダミーで成功扱いにする（クラッシュ回避）
    if (_appleApiKey.contains('YOUR_') || _googleApiKey.contains('YOUR_')) {
      ref.read(isPurchasingProvider.notifier).state = true;
      await Future.delayed(const Duration(seconds: 2));
      state = true;
      ref.read(isPurchasingProvider.notifier).state = false;
      return true;
    }

    ref.read(isPurchasingProvider.notifier).state = true;
    try {
      final offerings = await Purchases.getOfferings();
      if (offerings.current != null && offerings.current!.monthly != null) {
        final package = offerings.current!.monthly!;
        // ignore: deprecated_member_use
        final purchaseResult = await Purchases.purchasePackage(package);
        _checkEntitlement(purchaseResult.customerInfo);
        return state;
      }
      return false;
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode != PurchasesErrorCode.purchaseCancelledError) {
        return false;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      ref.read(isPurchasingProvider.notifier).state = false;
    }
  }

  Future<bool> restorePurchases() async {
    // 開発用モック：APIキーが未変更の場合はダミーで失敗または成功扱いにする
    if (_appleApiKey.contains('YOUR_') || _googleApiKey.contains('YOUR_')) {
      await Future.delayed(const Duration(seconds: 1));
      return false; // ダミーで復元失敗とする
    }

    try {
      final customerInfo = await Purchases.restorePurchases();
      _checkEntitlement(customerInfo);
      return state;
    } catch (_) {
      return false;
    }
  }
}
