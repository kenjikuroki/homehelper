import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../providers/settings_provider.dart';
import '../../../agency/presentation/providers/agency_provider.dart';
import '../../../../shared/widgets/premium_bottom_sheet.dart';

/// 設定画面
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final agenciesAsync = ref.watch(agencyNotifierProvider);
    final theme = Theme.of(context);

    // 金額フォーマット用
    final currencyFormatter = NumberFormat('#,###');

    return Scaffold(
      appBar: AppBar(
        title: const Text('設定', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          // ─── 収入・税金関連設定 ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              '収入・目標額の設定',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          ListTile(
            title: const Text('扶養枠（目標年収）', style: TextStyle(fontSize: 16)),
            subtitle: const Text('年間収入の進捗バーの最大値になります'),
            trailing: DropdownButton<int>(
              value: settings.taxLineLimit,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 1030000, child: Text('103万円')),
                DropdownMenuItem(value: 1300000, child: Text('130万円')),
                DropdownMenuItem(value: 1500000, child: Text('150万円')),
                DropdownMenuItem(value: 2010000, child: Text('201万円')),
              ],
              onChanged: (val) {
                if (val != null) {
                  ref.read(settingsProvider.notifier).updateTaxLine(val);
                }
              },
            ),
          ),
          const Divider(height: 1),
          
          ListTile(
            title: const Text('年度の開始月', style: TextStyle(fontSize: 16)),
            subtitle: const Text('年収計算の区切り'),
            trailing: DropdownButton<int>(
              value: settings.fiscalYearStartMonth,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 1, child: Text('1月始まり')),
                DropdownMenuItem(value: 4, child: Text('4月始まり')),
              ],
              onChanged: (val) {
                if (val != null) {
                  ref.read(settingsProvider.notifier).updateFiscalMonth(val);
                }
              },
            ),
          ),
          
          const SizedBox(height: 24),

          // ─── サービス項目の設定 ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'サービス内容のカスタマイズ',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ListTile(
            title: const Text('訪問記録の提供サービス項目', style: TextStyle(fontSize: 16)),
            subtitle: const Text('身体介護・生活援助の選択項目を追加/削除'),
            trailing: const Icon(Icons.playlist_add_check),
            onTap: () {
              context.go('/settings/services');
            },
          ),
          const Divider(),

          // ─── 事業所ごとの時給設定 ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '事業所ごとの時給設定',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => context.go('/settings/agencies'),
                  icon: const Icon(Icons.manage_accounts),
                  label: const Text('事業所を管理'),
                ),
              ],
            ),
          ),
          
          agenciesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => const Padding(
              padding: EdgeInsets.all(16),
              child: Text('事業所の読み込みエラー'),
            ),
            data: (agencies) {
              if (agencies.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('事業所が登録されていません。\n右上の「事業所を管理」から事業所を追加してください。'),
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
                children: agencies.map((agency) {
                  final wage = settings.agencyHourlyWages[agency.id] ?? 0;
                  
                  return ListTile(
                    leading: Icon(Icons.business, color: _parseColor(agency.colorHex) ?? Colors.grey),
                    title: Text(agency.name, style: const TextStyle(fontSize: 16)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('¥${currencyFormatter.format(wage)} /時', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        const Icon(Icons.edit, size: 20, color: Colors.grey),
                      ],
                    ),
                    onTap: () => _showWageEditDialog(context, ref, agency.id!, agency.name, wage),
                  );
                }).toList(),
              );
            },
          ),
          
          const SizedBox(height: 32),
          const Divider(height: 1),

          // ─── その他 ───
          ListTile(
            leading: const Icon(Icons.card_membership_outlined, color: Colors.orange),
            title: const Text('プレミアムプラン案内', style: TextStyle(fontSize: 16)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              PremiumBottomSheet.show(context);
            },
          ),
        ],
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
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('キャンセル'),
          ),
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
      final clean = hex.replaceFirst('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return null;
    }
  }
}
