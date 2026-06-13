import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/responsive_center.dart';

import 'package:homehelper/features/schedule/presentation/providers/schedule_provider.dart';
import 'package:homehelper/features/user/presentation/providers/user_provider.dart';
import 'package:homehelper/features/agency/presentation/providers/agency_provider.dart';

/// ホーム画面（ダッシュボード）
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final dateStr = DateFormat('MM月dd日 (E)', 'ja_JP').format(now);

    final todaySchedulesAsync = ref.watch(todaySchedulesProvider);
    final usersAsync = ref.watch(usersProvider);
    final agenciesAsync = ref.watch(agencyNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'ヘルパーノート',
          style: GoogleFonts.mPlusRounded1c(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: theme.colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: ResponsiveCenter(
        maxWidth: 800,
        child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(todaySchedulesProvider);
          return ref.read(todaySchedulesProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          children: [
            // ─── 今日の日付ヘッダー ───
            Text(
              '今日は $dateStr',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            // ─── サマリーセクション ───
            todaySchedulesAsync.when(
              loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator())),
              error: (e, _) => Text('エラー: $e'),
              data: (schedules) {
                final total = schedules.length;
                final completed = schedules.where((s) => s.isCompleted).length;

                return Row(
                  children: [
                    _SummaryCard(
                      label: '本日の予定',
                      value: '$total',
                      unit: '件',
                      icon: Icons.calendar_today,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    _SummaryCard(
                      label: '完了済み',
                      value: '$completed',
                      unit: '件',
                      icon: Icons.check_circle_outline,
                      color: Colors.green,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),

            // ─── 今日のスケジュールリスト ───
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '本日のスケジュール',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () => context.go('/schedule'),
                  child: const Text('すべて見る'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            todaySchedulesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (schedules) {
                if (schedules.isEmpty) {
                  return _EmptyScheduleView(onTap: () => context.go('/schedule'));
                }

                final users = usersAsync.valueOrNull ?? [];
                final agencies = agenciesAsync.valueOrNull ?? [];

                return Column(
                  children: schedules.map((s) {
                    final user = users.where((u) => u.id == s.userId).firstOrNull;
                    final agency = agencies.where((a) => a.id == s.agencyId).firstOrNull;
                    return _VisitListItem(schedule: s, userName: user?.name, agencyColorHex: agency?.colorHex);
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 24),
            
            // ─── クイックアクション ───
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('クイックアクション', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionButton(
                            label: '記録を追加',
                            icon: Icons.post_add,
                            color: theme.colorScheme.primary,
                            onTap: () => context.push('/visit-records/new'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ActionButton(
                            label: '利用者一覧',
                            icon: Icons.people_outline,
                            color: theme.colorScheme.secondary,
                            onTap: () => context.go('/users'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}


class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(value, style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold, color: color)),
                  const SizedBox(width: 4),
                  Text(unit, style: theme.textTheme.titleMedium?.copyWith(color: color)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _VisitListItem extends StatelessWidget {
  const _VisitListItem({required this.schedule, this.userName, this.agencyColorHex});
  final dynamic schedule;
  final String? userName;
  final String? agencyColorHex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _parseColor(agencyColorHex) ?? theme.colorScheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: () => context.go('/schedule'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 48,
                decoration: BoxDecoration(
                  color: schedule.isCompleted ? Colors.grey : color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName != null ? '$userName 様' : '不明な利用者',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: schedule.isCompleted ? Colors.grey : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${schedule.startTime ?? '--:--'} 〜 ${schedule.endTime ?? '--:--'}',
                      style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (schedule.isCompleted)
                const Icon(Icons.check_circle, color: Colors.green)
              else
                Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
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

class _EmptyScheduleView extends StatelessWidget {
  const _EmptyScheduleView({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outlineVariant, style: BorderStyle.none),
        ),
        child: Column(
          children: [
            Icon(Icons.event_busy_outlined, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text('本日の予定はありません', style: TextStyle(color: theme.colorScheme.outline)),
            const SizedBox(height: 8),
            Text('スケジュールを確認する', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.label, required this.icon, required this.color, required this.onTap});
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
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
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
