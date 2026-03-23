import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../visit_record/presentation/providers/visit_record_provider.dart';
import '../../../schedule/presentation/providers/schedule_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

class _WorkSession {
  final String date;
  final String? startTime;
  final String? endTime;
  final int agencyId;
  _WorkSession(this.date, this.startTime, this.endTime, this.agencyId);
}

/// 当月(表示対象月)の管理
final selectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

class MonthlyChartData {
  final String monthLabel;
  final int income;
  MonthlyChartData(this.monthLabel, this.income);
}

class IncomeSummary {
  final int visitCount;
  final double totalHours;
  final int estimatedIncome;

  final int annualIncomeToDate;
  final int annualTaxLine;
  final int remainingIncome;
  final double remainingHours; // 余剰額 / 平均時給

  final List<MonthlyChartData> past6Months;

  IncomeSummary({
    required this.visitCount,
    required this.totalHours,
    required this.estimatedIncome,
    required this.annualIncomeToDate,
    required this.annualTaxLine,
    required this.remainingIncome,
    required this.remainingHours,
    required this.past6Months,
  });
}

/// 収入サマリーを計算するプロバイダー
final incomeSummaryProvider = Provider<AsyncValue<IncomeSummary>>((ref) {
  final recordsAsync = ref.watch(visitRecordsProvider);
  final schedulesAsync = ref.watch(allSchedulesProvider);
  final settings = ref.watch(settingsProvider);
  final selectedMonth = ref.watch(selectedMonthProvider);

  if (recordsAsync.isLoading || schedulesAsync.isLoading) return const AsyncValue.loading();
  if (recordsAsync.hasError) return AsyncValue.error(recordsAsync.error!, recordsAsync.stackTrace!);
  if (schedulesAsync.hasError) return AsyncValue.error(schedulesAsync.error!, schedulesAsync.stackTrace!);

  final records = recordsAsync.value ?? [];
  final schedules = schedulesAsync.value ?? [];

  // VisitRecordをベースとした実績リスト
  final List<_WorkSession> sessions = records.map((r) => _WorkSession(r.visitDate, r.startTime, r.endTime, r.agencyId)).toList();

  // 完了フラグが付いたScheduleを実績リストにマージ（重複排除：同一日付・開始時間・事業所）
  for (final s in schedules.where((s) => s.isCompleted)) {
    final exists = sessions.any((session) => 
      session.date == s.date && 
      session.startTime == s.startTime && 
      session.agencyId == s.agencyId
    );
    if (!exists) {
      sessions.add(_WorkSession(s.date, s.startTime, s.endTime, s.agencyId));
    }
  }

  // --- Utility functions ---
  DateTime? _parseDate(String dateStr) => DateTime.tryParse(dateStr);
  
  double _calcHours(String? start, String? end) {
    if (start == null || end == null) return 0.0;
    try {
      final sParts = start.split(':');
      final eParts = end.split(':');
      final sMin = int.parse(sParts[0]) * 60 + int.parse(sParts[1]);
      final eMin = int.parse(eParts[0]) * 60 + int.parse(eParts[1]);
      final diff = eMin - sMin;
      if (diff <= 0) return 0.0;
      return diff / 60.0;
    } catch (_) {
      return 0.0;
    }
  }

  // 特定月の記録を抽出し、時間と収入を計算
  (int count, double hours, int income) _calcForMonth(DateTime monthStart, List<_WorkSession> allSessions) {
    int count = 0;
    double totalHours = 0.0;
    int income = 0;

    for (var r in allSessions) {
      final d = _parseDate(r.date);
      if (d != null && d.year == monthStart.year && d.month == monthStart.month) {
        count++;
        final h = _calcHours(r.startTime, r.endTime);
        totalHours += h;
        final wage = settings.agencyHourlyWages[r.agencyId] ?? 0;
        income += (h * wage).round();
      }
    }
    return (count, totalHours, income);
  }

  // --- 当月の計算 ---
  final thisMonthCalc = _calcForMonth(selectedMonth, sessions);

  // --- 年度ごとの累計計算 ---
  final now = DateTime.now();
  int currentFiscalYear = now.year;
  if (now.month < settings.fiscalYearStartMonth) {
    currentFiscalYear--;
  }
  
  int annualIncome = 0;
  for (var r in sessions) {
    final d = _parseDate(r.date);
    if (d != null) {
      // 該当年度内かどうか判定
      int rFy = d.year;
      if (d.month < settings.fiscalYearStartMonth) {
        rFy--;
      }
      if (rFy == currentFiscalYear) {
         final h = _calcHours(r.startTime, r.endTime);
         final wage = settings.agencyHourlyWages[r.agencyId] ?? 0;
         annualIncome += (h * wage).round();
      }
    }
  }

  final taxLine = settings.taxLineLimit;
  final remainingInc = taxLine - annualIncome;
  
  // 平均時給の算出（適当なベース値として全設定時給の平均、未設定なら1000）
  double avgWage = 1000.0;
  if (settings.agencyHourlyWages.isNotEmpty) {
    avgWage = settings.agencyHourlyWages.values.reduce((a, b) => a + b) / settings.agencyHourlyWages.length;
  }
  final remainHours = remainingInc > 0 ? (remainingInc / avgWage) : 0.0;

  // --- 過去6ヶ月（選択月から） ---
  final List<MonthlyChartData> past6 = [];
  for (int i = 5; i >= 0; i--) {
    int y = selectedMonth.year;
    int m = selectedMonth.month - i;
    if (m <= 0) {
      m += 12;
      y--;
    }
    final calc = _calcForMonth(DateTime(y, m, 1), sessions);
    past6.add(MonthlyChartData('$m月', calc.$3));
  }

  return AsyncValue.data(IncomeSummary(
    visitCount: thisMonthCalc.$1,
    totalHours: thisMonthCalc.$2,
    estimatedIncome: thisMonthCalc.$3,
    annualIncomeToDate: annualIncome,
    annualTaxLine: taxLine,
    remainingIncome: remainingInc > 0 ? remainingInc : 0,
    remainingHours: remainHours,
    past6Months: past6,
  ));
});
