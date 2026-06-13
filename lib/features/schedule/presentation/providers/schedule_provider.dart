import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/schedule.dart';
import '../../../../core/database/database_helper.dart';

/// ---------------------------------------------------------
/// 選択日・表示週の管理
/// ---------------------------------------------------------
final selectedDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

// 現在選択されている週の初日（月曜日とする）を計算
final currentWeekStartProvider = Provider<DateTime>((ref) {
  final selected = ref.watch(selectedDateProvider);
  // Dartのweekday: 1=月曜, 7=日曜
  final offset = selected.weekday - 1;
  return selected.subtract(Duration(days: offset));
});

/// ---------------------------------------------------------
/// CRUD・データフェッチ用プロバイダー
/// ---------------------------------------------------------

/// 選択日のスケジュールを取得
final dailySchedulesProvider = FutureProvider<List<Schedule>>((ref) async {
  final date = ref.watch(selectedDateProvider);
  final dateString = DateFormat('yyyy-MM-dd').format(date);
  return DatabaseHelper.instance.getSchedulesByDate(dateString);
});

/// 今日のスケジュールを取得（ホーム画面用）
final todaySchedulesProvider = FutureProvider<List<Schedule>>((ref) async {
  final now = DateTime.now();
  final dateString = DateFormat('yyyy-MM-dd').format(now);
  return DatabaseHelper.instance.getSchedulesByDate(dateString);
});

/// 特定の週の全スケジュールを取得（カレンダー右上のドットや完了バッジ表示用など）
final weeklySchedulesProvider = FutureProvider.family<List<Schedule>, DateTime>((ref, weekStart) async {
  final weekEnd = weekStart.add(const Duration(days: 6));
  return DatabaseHelper.instance.getSchedulesByDateRange(
    DateFormat('yyyy-MM-dd').format(weekStart),
    DateFormat('yyyy-MM-dd').format(weekEnd),
  );
});

/// 月単位のスケジュールを取得（月グリッドのドット表示用）
final monthlySchedulesProvider = FutureProvider.family<List<Schedule>, DateTime>((ref, monthStart) async {
  final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 0);
  return DatabaseHelper.instance.getSchedulesByDateRange(
    DateFormat('yyyy-MM-dd').format(monthStart),
    DateFormat('yyyy-MM-dd').format(monthEnd),
  );
});

/// 全てのスケジュールを取得（収入計算用）
final allSchedulesProvider = FutureProvider<List<Schedule>>((ref) async {
  return DatabaseHelper.instance.getAllSchedules();
});

/// スケジュールの更新操作
final scheduleNotifierProvider = NotifierProvider<ScheduleNotifier, void>(ScheduleNotifier.new);

class ScheduleNotifier extends Notifier<void> {
  @override
  void build() {}

  Future<void> addSchedule(Schedule schedule) async {
    await DatabaseHelper.instance.insertSchedule(schedule);
    invalidateSchedules();
  }

  Future<void> updateSchedule(Schedule schedule) async {
    await DatabaseHelper.instance.updateSchedule(schedule);
    invalidateSchedules();
  }

  Future<void> toggleCompleted(int id, bool isCompleted) async {
    await DatabaseHelper.instance.toggleScheduleCompleted(id, isCompleted);
    invalidateSchedules();
  }

  /// 訪問記録の内容（日付・利用者・時間）に一致するスケジュールを探して完了にする
  Future<void> completeMatchingSchedule({
    required String date,
    required int userId,
    String? startTime,
  }) async {
    final schedules = await DatabaseHelper.instance.getSchedulesByDate(date);
    final candidates = schedules.where((s) => s.userId == userId && !s.isCompleted).toList();
    
    if (candidates.isEmpty) return;

    int? targetId;
    if (startTime != null && startTime.isNotEmpty) {
      // 開始時間が一致するものを優先、なければ一番近いものを探す（簡易的に最初の一件）
      final exactMatch = candidates.where((s) => s.startTime == startTime).firstOrNull;
      targetId = exactMatch?.id ?? candidates.first.id;
    } else {
      targetId = candidates.first.id;
    }

    if (targetId != null) {
      await toggleCompleted(targetId, true);
    }
  }

  /// 訪問記録の内容をスケジュールに同期する（なければ作成、あれば完了にする）
  Future<void> syncVisitRecordToSchedule({
    required int userId,
    required int agencyId,
    required String date,
    String? startTime,
    String? endTime,
    String? label,
  }) async {
    final schedules = await DatabaseHelper.instance.getSchedulesByDate(date);
    final match = schedules.where((s) => s.userId == userId && s.startTime == startTime).firstOrNull;

    if (match != null) {
      // 既存の予定があれば完了にする（未完了の場合のみ更新）
      if (!match.isCompleted) {
        await toggleCompleted(match.id!, true);
      }
    } else {
      // 既存の予定がなければ新規作成（完了状態で作成）
      final newSchedule = Schedule(
        userId: userId,
        agencyId: agencyId,
        date: date,
        startTime: startTime,
        endTime: endTime,
        label: label ?? '訪問記録から自動生成',
        isCompleted: true,
      );
      await addSchedule(newSchedule);
    }
  }

  Future<void> deleteSchedule(int id) async {
    await DatabaseHelper.instance.deleteSchedule(id);
    invalidateSchedules();
  }

  void invalidateSchedules() {
    ref.invalidate(dailySchedulesProvider);
    ref.invalidate(todaySchedulesProvider);
    ref.invalidate(weeklySchedulesProvider);
    ref.invalidate(monthlySchedulesProvider);
    ref.invalidate(allSchedulesProvider);
  }
}
