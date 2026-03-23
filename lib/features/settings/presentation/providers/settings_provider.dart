import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// グローバルな同期SharedPreferencesプロバイダー
// ※注: 古い shared_preferences では ProviderScope overrides で注入していましたが、
// shared_preferences 2.5 系では `SharedPreferencesAsync` や `SharedPreferencesWithCache` 等が推奨されます。
// ここでは使い勝手の良い SharedPreferencesAsync のラッパーを使います。
// または従来のグローバルキャッシュを利用します。

import 'package:shared_preferences/shared_preferences.dart';

// main で `prefs = await SharedPreferences.getInstance();` したものを保持するプロバイダー
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

/// 設定データモデル
class AppSettings {
  final int taxLineLimit; // 1030000, 1300000, 1500000
  final int fiscalYearStartMonth; // 1 or 4
  final Map<int, int> agencyHourlyWages; // agencyId -> wage

  // カスタマイズ可能なサービス一覧
  final List<String> bodyCareServices;
  final List<String> lifeAssistanceServices;

  const AppSettings({
    this.taxLineLimit = 1030000,
    this.fiscalYearStartMonth = 1,
    this.agencyHourlyWages = const {},
    this.bodyCareServices = const [
      '入浴介助', '清拭', '排泄介助', '食事介助', '移乗介助', '更衣介助', '口腔ケア',
    ],
    this.lifeAssistanceServices = const [
      '掃除', '洗濯', '調理', '買い物代行', 'ゴミ出し',
    ],
  });

  AppSettings copyWith({
    int? taxLineLimit,
    int? fiscalYearStartMonth,
    Map<int, int>? agencyHourlyWages,
    List<String>? bodyCareServices,
    List<String>? lifeAssistanceServices,
  }) {
    return AppSettings(
      taxLineLimit: taxLineLimit ?? this.taxLineLimit,
      fiscalYearStartMonth: fiscalYearStartMonth ?? this.fiscalYearStartMonth,
      agencyHourlyWages: agencyHourlyWages ?? this.agencyHourlyWages,
      bodyCareServices: bodyCareServices ?? this.bodyCareServices,
      lifeAssistanceServices: lifeAssistanceServices ?? this.lifeAssistanceServices,
    );
  }
}

/// 設定管理Notifier
final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  static const _keyTaxLine = 'settings_tax_line';
  static const _keyFiscalMonth = 'settings_fiscal_month';
  static const _keyWages = 'settings_agency_wages';
  static const _keyBodyCare = 'settings_body_care';
  static const _keyLifeAssist = 'settings_life_assist';

  late SharedPreferences _prefs;

  @override
  AppSettings build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    
    final taxLine = _prefs.getInt(_keyTaxLine) ?? 1030000;
    final fiscalMonth = _prefs.getInt(_keyFiscalMonth) ?? 1;
    final wagesString = _prefs.getString(_keyWages);
    final bodyCare = _prefs.getStringList(_keyBodyCare);
    final lifeAssist = _prefs.getStringList(_keyLifeAssist);
    
    Map<int, int> wagesMap = {};
    if (wagesString != null && wagesString.isNotEmpty) {
      try {
        final decoded = jsonDecode(wagesString) as Map<String, dynamic>;
        wagesMap = decoded.map((k, v) => MapEntry(int.parse(k), v as int));
      } catch (_) {}
    }

    return AppSettings(
      taxLineLimit: taxLine,
      fiscalYearStartMonth: fiscalMonth,
      agencyHourlyWages: wagesMap,
      bodyCareServices: bodyCare ?? const ['入浴介助', '清拭', '排泄介助', '食事介助', '移乗介助', '更衣介助', '口腔ケア'],
      lifeAssistanceServices: lifeAssist ?? const ['掃除', '洗濯', '調理', '買い物代行', 'ゴミ出し'],
    );
  }

  /// 扶養枠を更新
  Future<void> updateTaxLine(int limit) async {
    await _prefs.setInt(_keyTaxLine, limit);
    state = state.copyWith(taxLineLimit: limit);
  }

  /// 年度開始月を更新
  Future<void> updateFiscalMonth(int month) async {
    await _prefs.setInt(_keyFiscalMonth, month);
    state = state.copyWith(fiscalYearStartMonth: month);
  }

  /// 事業所の時給を更新
  Future<void> updateAgencyWage(int agencyId, int wage) async {
    final newWages = Map<int, int>.from(state.agencyHourlyWages);
    newWages[agencyId] = wage;
    
    final encoded = jsonEncode(newWages.map((k, v) => MapEntry(k.toString(), v)));
    await _prefs.setString(_keyWages, encoded);
    
    state = state.copyWith(agencyHourlyWages: newWages);
  }

  Future<void> updateBodyCareServices(List<String> services) async {
    await _prefs.setStringList(_keyBodyCare, services);
    state = state.copyWith(bodyCareServices: services);
  }

  Future<void> updateLifeAssistanceServices(List<String> services) async {
    await _prefs.setStringList(_keyLifeAssist, services);
    state = state.copyWith(lifeAssistanceServices: services);
  }
}
