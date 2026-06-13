import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/user_model.dart';
import '../../../../core/database/database_helper.dart';

import '../../../schedule/presentation/providers/schedule_provider.dart';

// ─────────────────────────────────────────
// 無料プラン制限定数
// ─────────────────────────────────────────

/// 無料プランで登録できる利用者の上限数
const int kFreeUserLimit = 3;

// ─────────────────────────────────────────
// Provider定義
// ─────────────────────────────────────────

/// 利用者リストプロバイダー（全件取得）
final usersProvider =
    AsyncNotifierProvider<UserNotifier, List<UserModel>>(UserNotifier.new);

/// 利用者数が無料プラン上限に達しているか
final isUserLimitReachedProvider = Provider<bool>((ref) {
  final usersAsync = ref.watch(usersProvider);
  return usersAsync.when(
    data: (users) => users.length >= kFreeUserLimit,
    loading: () => false,
    error: (_, __) => false,
  );
});

/// 現在の利用者登録数
final userCountProvider = Provider<int>((ref) {
  final usersAsync = ref.watch(usersProvider);
  return usersAsync.when(
    data: (users) => users.length,
    loading: () => 0,
    error: (_, __) => 0,
  );
});

// ─────────────────────────────────────────
// AsyncNotifier
// ─────────────────────────────────────────

/// 利用者の非同期ノーティファイア（CRUD操作）
class UserNotifier extends AsyncNotifier<List<UserModel>> {
  @override
  Future<List<UserModel>> build() async {
    return DatabaseHelper.instance.getAllUsers();
  }

  /// 利用者を追加
  /// 無料プラン上限チェック付き
  /// [onLimitReached]: 上限到達時のコールバック
  Future<bool> addUser(
    UserModel user, {
    bool isPremium = false,
    void Function()? onLimitReached,
  }) async {
    final current = state.valueOrNull ?? [];

    // 無料プランの場合は上限チェック
    if (!isPremium && current.length >= kFreeUserLimit) {
      onLimitReached?.call();
      return false;
    }

    final now = DateTime.now().toIso8601String();
    final newUser = user.copyWith(createdAt: now);
    await DatabaseHelper.instance.insertUser(newUser);
    ref.invalidateSelf();
    return true;
  }

  /// 利用者情報を更新
  Future<void> updateUser(UserModel user) async {
    final oldUser = state.valueOrNull?.where((u) => u.id == user.id).firstOrNull;
    await DatabaseHelper.instance.updateUser(user);
    
    if (oldUser != null && oldUser.agencyId != user.agencyId && user.id != null) {
      // 事業所が変更された場合、未完了スケジュールの事業所も同期する
      await DatabaseHelper.instance.updateSchedulesAgency(user.id!, user.agencyId ?? 0);
      ref.read(scheduleNotifierProvider.notifier).invalidateSchedules();
    }
    
    ref.invalidateSelf();
  }

  /// 利用者を削除（関連する訪問記録・スケジュールもCASCADE削除）
  Future<void> deleteUser(int id) async {
    await DatabaseHelper.instance.deleteUser(id);
    ref.invalidateSelf();
  }

  /// 申し送りメモだけを更新（詳細画面のクイック編集用）
  Future<void> updateNote(int id, String note) async {
    final users = state.valueOrNull ?? [];
    final user = users.firstWhere(
      (u) => u.id == id,
      orElse: () => throw Exception('User not found: $id'),
    );
    await DatabaseHelper.instance.updateUser(user.copyWith(note: note));
    ref.invalidateSelf();
  }
}
