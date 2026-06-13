import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/visit_record.dart';
import '../../../../core/database/database_helper.dart';
import '../../../premium/presentation/providers/premium_provider.dart';

/// 訪問記録の全件リストとCRUD操作
final visitRecordsProvider =
    AsyncNotifierProvider<VisitRecordsNotifier, List<VisitRecord>>(
        VisitRecordsNotifier.new);

class VisitRecordsNotifier extends AsyncNotifier<List<VisitRecord>> {
  @override
  Future<List<VisitRecord>> build() async {
    final records = await DatabaseHelper.instance.getAllVisitRecords();
    final isPremium = ref.watch(isPremiumProvider);
    
    if (isPremium) return records;
    
    // 無料版：直近1ヶ月間（31日）の記録のみ表示
    final now = DateTime.now();
    final limit = now.subtract(const Duration(days: 31));
    
    return records.where((r) {
      final date = DateTime.tryParse(r.visitDate);
      if (date == null) return true;
      return date.isAfter(limit);
    }).toList();
  }

  /// サブミット（新規または更新）
  Future<void> saveRecord(VisitRecord record) async {
    if (record.id == null) {
      await DatabaseHelper.instance.insertVisitRecord(record);
    } else {
      await DatabaseHelper.instance.updateVisitRecord(record);
    }
    ref.invalidateSelf();
    // ユーザー別のリストも無効化
    ref.invalidate(visitRecordsByUserProvider(record.userId));
  }

  Future<void> deleteRecord(int id, int userId) async {
    await DatabaseHelper.instance.deleteVisitRecord(id);
    ref.invalidateSelf();
    ref.invalidate(visitRecordsByUserProvider(userId));
  }
}

/// 特定の利用者の訪問記録を日付降順で取得するプロバイダー
final visitRecordsByUserProvider =
    FutureProvider.family<List<VisitRecord>, int>((ref, userId) async {
  return DatabaseHelper.instance.getVisitRecordsByUser(userId);
});

// ─────────────────────────────────────────
// 入力フォームの下書き（自動保存）状態管理
// ─────────────────────────────────────────

/// 編集中・下書きの訪問記録状態
final visitRecordDraftProvider =
    NotifierProvider<VisitRecordDraftNotifier, VisitRecord?>(
        VisitRecordDraftNotifier.new);

class VisitRecordDraftNotifier extends Notifier<VisitRecord?> {
  @override
  VisitRecord? build() {
    // 画面が閉じられても破棄しない（グローバルで1つの入力状態を一時保持）
    return null;
  }

  /// 初期データ（新規または編集・再開）
  void initialize(VisitRecord? initial) {
    if (state != null && initial == null) return; // 既に下書き中なら上書きしない
    state = initial;
  }

  /// フィールド更新（自動保存・下書き更新として機能）
  void updateDraft(VisitRecord Function(VisitRecord current) updater) {
    if (state == null) {
      final now = DateTime.now();
      state = VisitRecord(
        userId: 0,
        agencyId: 0,
        visitDate: '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      );
    }
    state = updater(state!);
  }

  /// クリア（保存完了時や明示的破棄時）
  void clear() {
    state = null;
  }
}
