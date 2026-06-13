import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../providers/settings_provider.dart';
import '../../../agency/presentation/providers/agency_provider.dart';
import '../../../../shared/widgets/premium_bottom_sheet.dart';
import '../../../../shared/widgets/responsive_center.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final agenciesAsync = ref.watch(agencyNotifierProvider);
    final theme = Theme.of(context);
    final fmt = NumberFormat('#,###');

    return Scaffold(
      appBar: AppBar(
        title: const Text('設定', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ResponsiveCenter(
        maxWidth: 650,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          children: [
            // ─── 収入・目標額 ───
            _SectionLabel(label: '収入・目標額の設定', theme: theme),
            Card(
              child: Column(
                children: [
                  _DropdownTile(
                    icon: Icons.savings_outlined,
                    title: '扶養枠（目標年収）',
                    subtitle: '進捗バーの最大値',
                    value: settings.taxLineLimit,
                    items: const [
                      DropdownMenuItem(value: 1030000, child: Text('103万円')),
                      DropdownMenuItem(value: 1300000, child: Text('130万円')),
                      DropdownMenuItem(value: 1500000, child: Text('150万円')),
                      DropdownMenuItem(value: 1780000, child: Text('178万円')),
                      DropdownMenuItem(value: 2010000, child: Text('201万円')),
                    ],
                    onChanged: (val) {
                      if (val != null) ref.read(settingsProvider.notifier).updateTaxLine(val);
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  _DropdownTile(
                    icon: Icons.calendar_month_outlined,
                    title: '年度の開始月',
                    subtitle: '年収計算の区切り',
                    value: settings.fiscalYearStartMonth,
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('1月始まり')),
                      DropdownMenuItem(value: 4, child: Text('4月始まり')),
                    ],
                    onChanged: (val) {
                      if (val != null) ref.read(settingsProvider.notifier).updateFiscalMonth(val);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ─── サービス内容 ───
            _SectionLabel(label: 'サービス内容のカスタマイズ', theme: theme),
            Card(
              child: ListTile(
                leading: const Icon(Icons.playlist_add_check),
                title: const Text('提供サービス項目'),
                subtitle: const Text('身体介護・生活援助の項目を追加/削除'),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () => context.go('/settings/services'),
              ),
            ),

            const SizedBox(height: 24),

            // ─── 事業所 ───
            _SectionLabel(
              label: '事業所ごとの時給設定',
              theme: theme,
              action: TextButton.icon(
                onPressed: () => context.go('/settings/agencies'),
                icon: const Icon(Icons.manage_accounts, size: 18),
                label: const Text('事業所を管理'),
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              ),
            ),
            Card(
              child: agenciesAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('事業所の読み込みエラー'),
                ),
                data: (agencies) {
                  if (agencies.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info_outline, size: 18, color: Colors.grey.shade500),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  '事業所がまだ登録されていません',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          FilledButton.tonalIcon(
                            onPressed: () => context.go('/settings/agencies'),
                            icon: const Icon(Icons.add_business),
                            label: const Text('事業所を追加する'),
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: agencies.mapIndexed((i, agency) {
                      final wage = settings.agencyHourlyWages[agency.id] ?? 0;
                      return Column(
                        children: [
                          if (i > 0) const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: (_parseColor(agency.colorHex) ?? Colors.grey).withValues(alpha: 0.15),
                              child: Icon(Icons.business, size: 18, color: _parseColor(agency.colorHex) ?? Colors.grey),
                            ),
                            title: Text(agency.name),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '¥${fmt.format(wage)}/時',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.edit_outlined, size: 18, color: Colors.grey),
                              ],
                            ),
                            onTap: () => _showWageEditDialog(context, ref, agency.id!, agency.name, wage),
                          ),
                        ],
                      );
                    }).toList(),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // ─── プレミアム ───
            Card(
              color: Colors.orange.shade50,
              child: ListTile(
                leading: Icon(Icons.workspace_premium, color: Colors.orange.shade600),
                title: const Text('プレミアム版', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('買い切り · 490円で全機能を解放'),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () => PremiumBottomSheet.show(context),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Future<void> _showWageEditDialog(BuildContext context, WidgetRef ref, int agencyId, String agencyName, int currentWage) async {
    final controller = TextEditingController(text: currentWage > 0 ? currentWage.toString() : '');

    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$agencyName\nの時給を設定'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '1200',
            suffixText: '円 /時',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('キャンセル')),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(controller.text.trim()) ?? 0;
              Navigator.pop(ctx, val);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (result != null) {
      ref.read(settingsProvider.notifier).updateAgencyWage(agencyId, result);
    }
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.theme, this.action});
  final String label;
  final ThemeData theme;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class _DropdownTile<T> extends StatelessWidget {
  const _DropdownTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: DropdownButton<T>(
        value: value,
        underline: const SizedBox(),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}

extension<T> on List<T> {
  List<R> mapIndexed<R>(R Function(int i, T e) f) {
    return asMap().entries.map((e) => f(e.key, e.value)).toList();
  }
}
