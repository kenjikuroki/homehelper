import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/agency.dart';
import '../../../../core/database/database_helper.dart';

/// 事業所リストプロバイダー（全件取得）
final agenciesProvider = FutureProvider<List<Agency>>((ref) async {
  return DatabaseHelper.instance.getAllAgencies();
});

/// 事業所 CRUD 操作プロバイダー
final agencyNotifierProvider =
    AsyncNotifierProvider<AgencyNotifier, List<Agency>>(AgencyNotifier.new);

/// 事業所の非同期ノーティファイア
class AgencyNotifier extends AsyncNotifier<List<Agency>> {
  @override
  Future<List<Agency>> build() async {
    return DatabaseHelper.instance.getAllAgencies();
  }

  /// 事業所を追加
  Future<int> addAgency(Agency agency) async {
    final id = await DatabaseHelper.instance.insertAgency(agency);
    ref.invalidateSelf(); // リストを再取得
    return id;
  }

  /// 事業所を更新
  Future<void> updateAgency(Agency agency) async {
    await DatabaseHelper.instance.updateAgency(agency);
    ref.invalidateSelf();
  }

  /// 事業所を削除
  Future<void> deleteAgency(int id) async {
    await DatabaseHelper.instance.deleteAgency(id);
    ref.invalidateSelf();
  }
}
