import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/premium/presentation/providers/premium_provider.dart';
import '../../features/legal/presentation/pages/terms_page.dart';
import '../../features/legal/presentation/pages/privacy_page.dart';

/// プレミアムプランのプラン名
const _premiumPlanTitle = 'プレミアム版';

/// 制限に引っかかった際に表示するプレミアム案内ボトムシート
class PremiumBottomSheet extends ConsumerWidget {
  const PremiumBottomSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const PremiumBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPurchasing = ref.watch(isPurchasingProvider);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 32,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 48,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    iconSize: 32,
                    icon: const Icon(Icons.arrow_back_ios_new), // 「＞」に近い「＜」を使用（戻る意味合い）
                    onPressed: isPurchasing ? null : () {
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ),
                Icon(Icons.workspace_premium, size: 64, color: Colors.orange.shade400),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
            '$_premiumPlanTitleで\n制限を解除しましょう！',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            '買い切り · 月額なし',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.orange),
          ),
          const SizedBox(height: 24),
          
          _FeatureRow(icon: Icons.group, title: '利用者数無制限', desc: '無料プランの3名上限を解除します'),
          _FeatureRow(icon: Icons.history, title: '記録をずっと保存', desc: '無料プランの直近1ヶ月制限を解除し全て閲覧可能'),
          _FeatureRow(icon: Icons.download, title: 'CSV出力機能', desc: '日々の訪問記録をCSV出力でき、事業所報告が楽に'),
          
          const SizedBox(height: 48),
          
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.orange.shade600,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            onPressed: isPurchasing ? null : () async {
              final result = await ref.read(isPremiumProvider.notifier).purchasePremiumWithResult();
              if (result == 'success' && context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('プレミアム版にアップグレードしました！')));
              } else if (result != null && result != 'cancelled' && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('購入エラー: $result\nストアの設定を確認してください。')),
                );
              }
            },
            child: isPurchasing
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('490円で購入する（買い切り）', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
          const SizedBox(height: 12),
          const Text(
            '一度購入すれば追加料金なし · 機種変更後も復元可能',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: isPurchasing ? null : () async {
              final success = await ref.read(isPremiumProvider.notifier).restorePurchases();
              if (success && context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('購入を復元しました')));
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('復元できる購入情報がありません')));
              }
            },
            child: const Text('以前購入済みの方はこちら（復元する）', style: TextStyle(color: Colors.grey)),
          ),
          
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TermsPage())),
                  child: const Text('利用規約', style: TextStyle(fontSize: 12, color: Colors.blue)),
                ),
                const Text('|', style: TextStyle(color: Colors.grey)),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPage())),
                  child: const Text('プライバシーポリシー', style: TextStyle(fontSize: 12, color: Colors.blue)),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.title, required this.desc});
  final IconData icon;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.orange.shade700, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 2),
                Text(desc, style: TextStyle(color: Colors.grey.shade700, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
