import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/responsive_center.dart';
import '../providers/schedule_provider.dart';
import '../../data/models/schedule.dart';
import '../../../user/presentation/providers/user_provider.dart';
import '../../../agency/presentation/providers/agency_provider.dart';

enum _ViewMode { week, month }

class SchedulePage extends ConsumerStatefulWidget {
  const SchedulePage({super.key});

  @override
  ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  late PageController _weekPageController;
  late PageController _monthPageController;
  _ViewMode _viewMode = _ViewMode.week;

  late DateTime _monthViewDate;
  late final DateTime _baseMonth;
  late final DateTime _baseWeekStart;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _baseMonth = DateTime(now.year, now.month, 1);
    _baseWeekStart = today.subtract(Duration(days: today.weekday - 1));
    _monthViewDate = _baseMonth;
    _weekPageController = PageController(initialPage: 1000);
    _monthPageController = PageController(initialPage: 1000);
  }

  @override
  void dispose() {
    _weekPageController.dispose();
    _monthPageController.dispose();
    super.dispose();
  }

  int _weekPageIndex(DateTime date) {
    final weekStart = date.subtract(Duration(days: date.weekday - 1));
    return 1000 + weekStart.difference(_baseWeekStart).inDays ~/ 7;
  }

  int _monthPageIndex(DateTime date) {
    return 1000 + (date.year - _baseMonth.year) * 12 + (date.month - _baseMonth.month);
  }

  DateTime _monthFromPageIndex(int index) {
    final offset = index - 1000;
    return DateTime(_baseMonth.year, _baseMonth.month + offset, 1);
  }

  void _goToToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    ref.read(selectedDateProvider.notifier).state = today;
    if (_viewMode == _ViewMode.week && _weekPageController.hasClients) {
      _weekPageController.jumpToPage(1000);
    } else if (_viewMode == _ViewMode.month && _monthPageController.hasClients) {
      setState(() => _monthViewDate = _baseMonth);
      _monthPageController.jumpToPage(1000);
    }
  }

  void _toggleView() {
    final selectedDate = ref.read(selectedDateProvider);
    setState(() {
      if (_viewMode == _ViewMode.week) {
        _viewMode = _ViewMode.month;
        _monthViewDate = DateTime(selectedDate.year, selectedDate.month, 1);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_monthPageController.hasClients) {
            _monthPageController.jumpToPage(_monthPageIndex(selectedDate));
          }
        });
      } else {
        _viewMode = _ViewMode.week;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_weekPageController.hasClients) {
            _weekPageController.jumpToPage(_weekPageIndex(selectedDate));
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);

    final appBarTitle = _viewMode == _ViewMode.month
        ? DateFormat('yyyy年 M月').format(_monthViewDate)
        : DateFormat('yyyy年 M月').format(selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: '今日に戻る',
            onPressed: _goToToday,
          ),
          IconButton(
            icon: Icon(_viewMode == _ViewMode.week
                ? Icons.calendar_month_outlined
                : Icons.calendar_view_week_outlined),
            tooltip: _viewMode == _ViewMode.week ? '月表示に切り替え' : '週表示に切り替え',
            onPressed: _toggleView,
          ),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 800,
        child: Column(
          children: [
            // ─── ヘッダー（週 or 月） ───
            if (_viewMode == _ViewMode.week)
              _WeekStrip(pageController: _weekPageController, baseWeekStart: _baseWeekStart)
            else
              _MonthGrid(
                pageController: _monthPageController,
                baseMonth: _baseMonth,
                onMonthChanged: (date) => setState(() => _monthViewDate = date),
                monthFromIndex: _monthFromPageIndex,
              ),

            // ─── タイムライン ───
            Expanded(child: _DailyTimeline()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_schedule',
        onPressed: () => _showScheduleFormDialog(context, ref, selectedDate),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _showScheduleFormDialog(BuildContext context, WidgetRef ref, DateTime initialDate,
      [Schedule? editTarget]) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ScheduleFormSheet(initialDate: initialDate, editTarget: editTarget),
    );
  }
}

// ─────────────────────────────────────────
// 週ストリップ
// ─────────────────────────────────────────
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.pageController, required this.baseWeekStart});
  final PageController pageController;
  final DateTime baseWeekStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 90,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: PageView.builder(
        controller: pageController,
        itemBuilder: (context, index) {
          final weekOffset = index - 1000;
          return _WeekRow(weekOffset: weekOffset, baseWeekStart: baseWeekStart);
        },
      ),
    );
  }
}

class _WeekRow extends ConsumerWidget {
  const _WeekRow({required this.weekOffset, required this.baseWeekStart});
  final int weekOffset;
  final DateTime baseWeekStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final pageWeekStart = baseWeekStart.add(Duration(days: weekOffset * 7));
    final selectedDate = ref.watch(selectedDateProvider);
    final theme = Theme.of(context);
    const weekdays = ['月', '火', '水', '木', '金', '土', '日'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(7, (index) {
        final date = pageWeekStart.add(Duration(days: index));
        final isSelected = date.isAtSameMomentAs(selectedDate);
        final isToday = date.isAtSameMomentAs(today);

        return GestureDetector(
          onTap: () => ref.read(selectedDateProvider.notifier).state = date,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                weekdays[index],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: index == 5
                      ? Colors.blue
                      : index == 6
                          ? Colors.red
                          : Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : isToday
                          ? theme.colorScheme.primaryContainer
                          : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : isToday
                            ? theme.colorScheme.onPrimaryContainer
                            : theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────
// 月グリッド
// ─────────────────────────────────────────
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.pageController,
    required this.baseMonth,
    required this.onMonthChanged,
    required this.monthFromIndex,
  });
  final PageController pageController;
  final DateTime baseMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final DateTime Function(int) monthFromIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Column(
        children: [
          // 曜日ヘッダー
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: const ['月', '火', '水', '木', '金', '土', '日']
                  .asMap()
                  .entries
                  .map((e) => Expanded(
                        child: Center(
                          child: Text(
                            e.value,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: e.key == 5
                                  ? Colors.blue
                                  : e.key == 6
                                      ? Colors.red
                                      : Colors.grey,
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
          // 日付グリッド（6行固定で高さ安定）
          SizedBox(
            height: 6 * 44.0,
            child: PageView.builder(
              controller: pageController,
              onPageChanged: (index) => onMonthChanged(monthFromIndex(index)),
              itemBuilder: (context, index) {
                return _MonthGridPage(monthDate: monthFromIndex(index));
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthGridPage extends ConsumerWidget {
  const _MonthGridPage({required this.monthDate});
  final DateTime monthDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final schedulesAsync = ref.watch(monthlySchedulesProvider(monthDate));
    final theme = Theme.of(context);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final firstDay = DateTime(monthDate.year, monthDate.month, 1);
    final lastDay = DateTime(monthDate.year, monthDate.month + 1, 0);
    // firstDay.weekday: 1=月 ~ 7=日 → オフセット (月曜始まり)
    final startOffset = firstDay.weekday - 1;
    final totalCells = 6 * 7; // 6行 × 7列

    // 予定のある日付セット
    final scheduledDates = schedulesAsync.valueOrNull
            ?.map((s) => s.date)
            .toSet() ??
        {};

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          childAspectRatio: 1,
        ),
        itemCount: totalCells,
        itemBuilder: (context, index) {
          final dayNum = index - startOffset + 1;
          if (dayNum < 1 || dayNum > lastDay.day) return const SizedBox();

          final date = DateTime(monthDate.year, monthDate.month, dayNum);
          final isSelected = date.isAtSameMomentAs(selectedDate);
          final isToday = date.isAtSameMomentAs(today);
          final hasSchedule = scheduledDates
              .contains(DateFormat('yyyy-MM-dd').format(date));
          final isWeekend = date.weekday == 6 || date.weekday == 7;
          final isSaturday = date.weekday == 6;

          return GestureDetector(
            onTap: () => ref.read(selectedDateProvider.notifier).state = date,
            child: Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.colorScheme.primary
                    : isToday
                        ? theme.colorScheme.primaryContainer
                        : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$dayNum',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                      color: isSelected
                          ? theme.colorScheme.onPrimary
                          : isToday
                              ? theme.colorScheme.onPrimaryContainer
                              : isWeekend
                                  ? isSaturday
                                      ? Colors.blue
                                      : Colors.red
                                  : theme.colorScheme.onSurface,
                    ),
                  ),
                  if (hasSchedule)
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? theme.colorScheme.onPrimary.withValues(alpha: 0.8)
                            : theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────
// 日間タイムライン
// ─────────────────────────────────────────
class _DailyTimeline extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedulesAsync = ref.watch(dailySchedulesProvider);
    final usersAsync = ref.watch(usersProvider);
    final agenciesAsync = ref.watch(agencyNotifierProvider);
    final theme = Theme.of(context);

    return schedulesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('エラー: $e')),
      data: (schedules) {
        if (schedules.isEmpty) {
          return const Center(
              child: Text('この日の予定はありません', style: TextStyle(fontSize: 16)));
        }

        final usersObj = usersAsync.valueOrNull ?? [];
        final agenciesObj = agenciesAsync.valueOrNull ?? [];

        return ListView.builder(
          padding: const EdgeInsets.only(top: 16, bottom: 96),
          itemCount: schedules.length,
          itemBuilder: (context, index) {
            final schedule = schedules[index];
            final user = usersObj.where((u) => u.id == schedule.userId).firstOrNull;
            final agency = agenciesObj.where((a) => a.id == schedule.agencyId).firstOrNull;
            final color = _parseColor(agency?.colorHex) ?? theme.colorScheme.primary;

            return IntrinsicHeight(
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16, left: 16),
                      child: Text(
                        schedule.startTime ?? '--:--',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 24,
                    child: Column(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          margin: const EdgeInsets.only(top: 20),
                          decoration: BoxDecoration(
                            color: schedule.isCompleted ? Colors.grey : color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            width: 2,
                            color: index == schedules.length - 1
                                ? Colors.transparent
                                : Colors.grey.withValues(alpha: 0.3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 16, bottom: 12, top: 4),
                      child: InkWell(
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => _ScheduleFormSheet(
                              initialDate: DateTime.parse(schedule.date),
                              editTarget: schedule,
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Card(
                          elevation: 1,
                          color: schedule.isCompleted
                              ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)
                              : theme.colorScheme.surface,
                          margin: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: schedule.isCompleted
                                  ? Colors.transparent
                                  : color.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user != null ? '${user.name} 様' : '不明な利用者',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: schedule.isCompleted
                                              ? Colors.grey
                                              : theme.colorScheme.onSurface,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (schedule.label != null &&
                                          schedule.label!.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          schedule.label!,
                                          style: const TextStyle(
                                              fontSize: 14, color: Colors.grey),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(Icons.business, size: 14, color: color),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              agency?.name ?? '事業所未設定',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: color,
                                                  fontWeight: FontWeight.bold),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          const Icon(Icons.schedule,
                                              size: 14, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${schedule.startTime ?? ''} 〜 ${schedule.endTime ?? ''}',
                                            style: const TextStyle(
                                                fontSize: 12, color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    schedule.isCompleted
                                        ? Icons.check_circle
                                        : Icons.circle_outlined,
                                    color: schedule.isCompleted ? Colors.green : Colors.grey,
                                    size: 28,
                                  ),
                                  onPressed: () {
                                    ref
                                        .read(scheduleNotifierProvider.notifier)
                                        .toggleCompleted(schedule.id!, !schedule.isCompleted);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Color? _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    try {
      return Color(int.parse('FF${hex.replaceFirst('#', '')}', radix: 16));
    } catch (_) {
      return null;
    }
  }
}

// ─────────────────────────────────────────
// スケジュール入力フォーム
// ─────────────────────────────────────────
class _ScheduleFormSheet extends ConsumerStatefulWidget {
  const _ScheduleFormSheet({required this.initialDate, this.editTarget});
  final DateTime initialDate;
  final Schedule? editTarget;

  @override
  ConsumerState<_ScheduleFormSheet> createState() => _ScheduleFormSheetState();
}

class _ScheduleFormSheetState extends ConsumerState<_ScheduleFormSheet> {
  late DateTime _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  int? _userId;
  int? _agencyId;
  final _labelCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    if (widget.editTarget != null) {
      final t = widget.editTarget!;
      _selectedDate = DateTime.parse(t.date);
      if (t.startTime != null && t.startTime!.contains(':')) {
        final p = t.startTime!.split(':');
        _startTime = TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
      }
      if (t.endTime != null && t.endTime!.contains(':')) {
        final p = t.endTime!.split(':');
        _endTime = TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
      }
      _userId = t.userId;
      _agencyId = t.agencyId;
      _labelCtrl.text = t.label ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.editTarget != null;
    final usersAsync = ref.watch(usersProvider);
    final users = usersAsync.valueOrNull ?? [];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(isEditing ? '予定の編集' : '予定の追加',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                if (isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () async {
                      await ref
                          .read(scheduleNotifierProvider.notifier)
                          .deleteSchedule(widget.editTarget!.id!);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<int>(
              initialValue: _userId,
              decoration: const InputDecoration(
                labelText: '利用者',
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
              items: users
                  .map((u) => DropdownMenuItem(value: u.id, child: Text(u.name)))
                  .toList(),
              onChanged: (v) {
                setState(() {
                  _userId = v;
                  _agencyId = users.firstWhere((x) => x.id == v).agencyId;
                });
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final t = await showTimePicker(
                          context: context,
                          initialTime: _startTime ?? TimeOfDay.now());
                      if (t != null) setState(() => _startTime = t);
                    },
                    icon: const Icon(Icons.access_time),
                    label: Text(_startTime?.format(context) ?? '開始時刻'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final t = await showTimePicker(
                          context: context,
                          initialTime: _endTime ?? TimeOfDay.now());
                      if (t != null) setState(() => _endTime = t);
                    },
                    icon: const Icon(Icons.access_time_filled),
                    label: Text(_endTime?.format(context) ?? '終了時刻'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _labelCtrl,
              decoration: const InputDecoration(
                labelText: 'ラベル・メモ (任意)',
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                if (_userId == null) return;
                final schedule = Schedule(
                  id: widget.editTarget?.id,
                  userId: _userId!,
                  agencyId: _agencyId ?? 0,
                  date: DateFormat('yyyy-MM-dd').format(_selectedDate),
                  startTime: _startTime != null
                      ? '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}'
                      : null,
                  endTime: _endTime != null
                      ? '${_endTime!.hour.toString().padLeft(2, '0')}:${_endTime!.minute.toString().padLeft(2, '0')}'
                      : null,
                  label: _labelCtrl.text,
                  isCompleted: widget.editTarget?.isCompleted ?? false,
                );
                if (isEditing) {
                  await ref
                      .read(scheduleNotifierProvider.notifier)
                      .updateSchedule(schedule);
                } else {
                  await ref
                      .read(scheduleNotifierProvider.notifier)
                      .addSchedule(schedule);
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Padding(
                padding: EdgeInsets.all(16),
                child:
                    Text('保存', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            if (isEditing) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  context.pushNamed('visitRecordNew', extra: {
                    'userId': _userId,
                    'agencyId': _agencyId,
                    'visitDate': DateFormat('yyyy-MM-dd').format(_selectedDate),
                    'startTime': _startTime != null
                        ? '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}'
                        : null,
                    'endTime': _endTime != null
                        ? '${_endTime!.hour.toString().padLeft(2, '0')}:${_endTime!.minute.toString().padLeft(2, '0')}'
                        : null,
                    'scheduleId': widget.editTarget?.id,
                  });
                },
                icon: const Icon(Icons.post_add),
                label: const Text('この予定から正式な訪問記録を作成'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  foregroundColor: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
