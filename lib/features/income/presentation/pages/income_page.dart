import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../shared/widgets/responsive_center.dart';
import '../providers/income_provider.dart';
import '../../../../core/utils/csv_exporter.dart';
import '../../../premium/presentation/providers/premium_provider.dart';
import '../../../../shared/widgets/premium_bottom_sheet.dart';
import '../../../visit_record/presentation/providers/visit_record_provider.dart';
import '../../../user/presentation/providers/user_provider.dart';

class IncomePage extends ConsumerWidget {
  const IncomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final summaryAsync = ref.watch(incomeSummaryProvider);
    final theme = Theme.of(context);
    final fmt = NumberFormat('#,###');

    return Scaffold(
      appBar: AppBar(
        title: const Text('収入サマリー', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download),
            tooltip: 'CSV出力',
            onPressed: () async {
              final isPremium = ref.read(isPremiumProvider);
              if (!isPremium) {
                PremiumBottomSheet.show(context);
                return;
              }
              final recordsAsync = ref.read(visitRecordsProvider);
              final usersAsync = ref.read(usersProvider);
              if (recordsAsync.hasValue && usersAsync.hasValue) {
                await CsvExporter.exportVisitRecords(
                  recordsAsync.value!, 
                  usersAsync.value!, 
                  selectedMonth
                );
              }
            },
          ),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 800,
        child: summaryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('エラー: $err')),
          data: (summary) {
            return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              // ─── 月切り替えタブ ───
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 32),
                    onPressed: () {
                      final prev = DateTime(selectedMonth.year, selectedMonth.month - 1, 1);
                      ref.read(selectedMonthProvider.notifier).state = prev;
                    },
                  ),
                  Text(
                    '${selectedMonth.year}年 ${selectedMonth.month}月',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 32),
                    onPressed: () {
                      final next = DateTime(selectedMonth.year, selectedMonth.month + 1, 1);
                      ref.read(selectedMonthProvider.notifier).state = next;
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ─── 今月の実績サマリーカード ───
              Card(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Column(
                    children: [
                      const Text('今月の概算収入', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '¥${fmt.format(summary.estimatedIncome)}',
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.primary,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Expanded(child: _StatItem(label: '訪問件数', value: '${summary.visitCount} 件')),
                            Container(width: 1, height: 40, color: theme.colorScheme.outlineVariant),
                            Expanded(child: _StatItem(label: '総労働時間', value: '${summary.totalHours.toStringAsFixed(1)} h')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // ─── 扶養枠管理 ───
              Text('扶養ライン管理 (${fmt.format(summary.annualTaxLine / 10000)}万円)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: summary.annualIncomeToDate / summary.annualTaxLine,
                minHeight: 12,
                borderRadius: BorderRadius.circular(6),
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: (summary.annualIncomeToDate >= summary.annualTaxLine) ? theme.colorScheme.error : theme.colorScheme.primary,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('現在: ¥${fmt.format(summary.annualIncomeToDate)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('上限: ¥${fmt.format(summary.annualTaxLine)}', style: const TextStyle(color: Colors.grey)),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Text('残り枠', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('¥${fmt.format(summary.remainingIncome)}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 40, color: theme.colorScheme.outlineVariant),
                    Expanded(
                      child: Column(
                        children: [
                          Text('残り時間目安', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('${summary.remainingHours.toStringAsFixed(0)} 時間', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 48),

              // ─── 過去6ヶ月推移グラフ (fl_chart) ───
              const Text('過去6ヶ月の推移', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: _getMaxY(summary.past6Months),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => Colors.blueGrey,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          return BarTooltipItem(
                            '¥${fmt.format(rod.toY.toInt())}',
                            const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            if (value.toInt() < 0 || value.toInt() >= summary.past6Months.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                summary.past6Months[value.toInt()].monthLabel,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            );
                          },
                        ),
                      ),
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 50000,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(color: Colors.grey.withValues(alpha: 0.2), strokeWidth: 1);
                      },
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: List.generate(
                      summary.past6Months.length,
                      (i) => BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: summary.past6Months[i].income.toDouble(),
                            color: i == 5 ? theme.colorScheme.primary : theme.colorScheme.secondaryContainer,
                            width: 24,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 48),
            ],
          );
        },
      ),
    ),
  );
}

  double _getMaxY(List<MonthlyChartData> past6) {
    double max = 0;
    for (var d in past6) {
      if (d.income > max) max = d.income.toDouble();
    }
    // 上限を少し余裕持たせる (例: 5万単位で切り上げ)
    if (max == 0) return 100000;
    return ((max / 50000).ceil() * 50000).toDouble();
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: Colors.grey)),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
