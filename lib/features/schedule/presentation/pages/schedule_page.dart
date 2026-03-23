import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../providers/schedule_provider.dart';
import '../../data/models/schedule.dart';
import '../../../user/presentation/providers/user_provider.dart';
import '../../../agency/presentation/providers/agency_provider.dart';

/// スケジュール画面（週表示カレンダー + 日間タイムライン）
class SchedulePage extends ConsumerStatefulWidget {
  const SchedulePage({super.key});

  @override
  ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  late PageController _weekPageController;

  @override
  void initState() {
    super.initState();
    // 基準週をPageControllerの初期ページ(例えば1000)とする
    _weekPageController = PageController(initialPage: 1000);
  }

  @override
  void dispose() {
    _weekPageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedDate = ref.watch(selectedDateProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          DateFormat('yyyy年 M月').format(selectedDate),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: '今日に戻る',
            onPressed: () {
              final now = DateTime.now();
              ref.read(selectedDateProvider.notifier).state = DateTime(now.year, now.month, now.day);
              if (_weekPageController.hasClients) {
                _weekPageController.jumpToPage(1000);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── 週表示カレンダー ───
          Container(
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
              controller: _weekPageController,
              itemBuilder: (context, index) {
                // 1000を基準に何週目か
                final weekOffset = index - 1000;
                return _WeekRow(weekOffset: weekOffset);
              },
            ),
          ),
          
          // ─── タイムライン表示 ───
          Expanded(
            child: _DailyTimeline(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_schedule',
        onPressed: () => _showScheduleFormDialog(context, ref, selectedDate),
        child: const Icon(Icons.add),
      ),
    );
  }
  
  // スケジュール追加・編集ダイアログ
  Future<void> _showScheduleFormDialog(BuildContext context, WidgetRef ref, DateTime initialDate, [Schedule? editTarget]) async {
    // 実際は別画面に分けるかモーダルボトムシートが綺麗ですが、今回はシンプルなBottomSheetで入力
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ScheduleFormSheet(initialDate: initialDate, editTarget: editTarget),
    );
  }
}

// ─────────────────────────────────────────
// 週表示カレンダーの1週間単位ブロック
// ─────────────────────────────────────────
class _WeekRow extends ConsumerWidget {
  const _WeekRow({required this.weekOffset});
  final int weekOffset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 今日を基準にした今週の月曜日
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentWeekStart = today.subtract(Duration(days: today.weekday - 1));
    
    // このページの開始日（月曜日）
    final pageWeekStart = currentWeekStart.add(Duration(days: weekOffset * 7));
    
    final selectedDate = ref.watch(selectedDateProvider);
    final theme = Theme.of(context);

    // 曜日のラベル
    const weekdays = ['月', '火', '水', '木', '金', '土', '日'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(7, (index) {
        final date = pageWeekStart.add(Duration(days: index));
        final isSelected = date.isAtSameMomentAs(selectedDate);
        final isToday = date.isAtSameMomentAs(today);

        return GestureDetector(
          onTap: () {
            ref.read(selectedDateProvider.notifier).state = date;
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                weekdays[index],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: index == 5 ? Colors.blue : (index == 6 ? Colors.red : Colors.grey),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? theme.colorScheme.primary : (isToday ? theme.colorScheme.primaryContainer : Colors.transparent),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : (isToday ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface),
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
          return const Center(child: Text('この日の予定はありません', style: TextStyle(fontSize: 16)));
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
                  // 左側の時間軸表示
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
                  // ラインとドット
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
                            color: index == schedules.length - 1 ? Colors.transparent : Colors.grey.withValues(alpha: 0.3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // カード
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 16, bottom: 12, top: 4),
                      child: InkWell(
                        onTap: () {
                          // 詳細・編集ダイアログ等を開く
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
                              color: schedule.isCompleted ? Colors.transparent : color.withValues(alpha: 0.3),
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
                                        user?.name ?? '不明な利用者',
                                        style: TextStyle(
                                          fontSize: 16, 
                                          fontWeight: FontWeight.bold,
                                          decoration: schedule.isCompleted ? TextDecoration.lineThrough : null,
                                          color: schedule.isCompleted ? Colors.grey : theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      if (schedule.label != null && schedule.label!.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          schedule.label!,
                                          style: const TextStyle(fontSize: 14, color: Colors.grey),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(Icons.business, size: 14, color: color),
                                          const SizedBox(width: 4),
                                          Text(
                                            agency?.name ?? '事業所未設定',
                                            style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(width: 12),
                                          const Icon(Icons.schedule, size: 14, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${schedule.startTime ?? ''} 〜 ${schedule.endTime ?? ''}',
                                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                // 完了トグル
                                IconButton(
                                  icon: Icon(
                                    schedule.isCompleted ? Icons.check_circle : Icons.circle_outlined,
                                    color: schedule.isCompleted ? Colors.green : Colors.grey,
                                    size: 28,
                                  ),
                                  onPressed: () {
                                    ref.read(scheduleNotifierProvider.notifier).toggleCompleted(schedule.id!, !schedule.isCompleted);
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
      final clean = hex.replaceFirst('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return null;
    }
  }
}

// ─────────────────────────────────────────
// スケジュール入力フォーム (ボトムシート等用)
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
        top: 24, left: 24, right: 24,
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
                Text(isEditing ? '予定の編集' : '予定の追加', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                if (isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () async {
                      await ref.read(scheduleNotifierProvider.notifier).deleteSchedule(widget.editTarget!.id!);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 24),
            
            // 以下簡易フォーム
            DropdownButtonFormField<int>(
              initialValue: _userId,
              decoration: const InputDecoration(labelText: '利用者', border: OutlineInputBorder()),
              items: users.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name))).toList(),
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
                      final t = await showTimePicker(context: context, initialTime: _startTime ?? TimeOfDay.now());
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
                      final t = await showTimePicker(context: context, initialTime: _endTime ?? TimeOfDay.now());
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
              decoration: const InputDecoration(labelText: 'ラベル・メモ (任意)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 32),
            
            FilledButton(
              onPressed: () async {
                if (_userId == null) return;
                
                final schedule = Schedule(
                  id: widget.editTarget?.id,
                  userId: _userId!,
                  agencyId: _agencyId ?? 0,
                  date: DateFormat('yyyy-MM-dd').format(_selectedDate),
                  startTime: _startTime != null ? '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}' : null,
                  endTime: _endTime != null ? '${_endTime!.hour.toString().padLeft(2, '0')}:${_endTime!.minute.toString().padLeft(2, '0')}' : null,
                  label: _labelCtrl.text,
                  isCompleted: widget.editTarget?.isCompleted ?? false,
                );

                if (isEditing) {
                  await ref.read(scheduleNotifierProvider.notifier).updateSchedule(schedule);
                } else {
                  await ref.read(scheduleNotifierProvider.notifier).addSchedule(schedule);
                }
                
                if (context.mounted) Navigator.pop(context);
              },
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Text('保存', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),

            if (isEditing) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context); // モーダルを閉じる
                  context.pushNamed('visitRecordNew', extra: {
                    'userId': _userId,
                    'agencyId': _agencyId,
                    'visitDate': DateFormat('yyyy-MM-dd').format(_selectedDate),
                    'startTime': _startTime != null ? '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}' : null,
                    'endTime': _endTime != null ? '${_endTime!.hour.toString().padLeft(2, '0')}:${_endTime!.minute.toString().padLeft(2, '0')}' : null,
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
