import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/premium/presentation/providers/premium_provider.dart';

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
            'プレミアムプランで\n制限を解除しましょう！',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 32),
          
          _FeatureRow(icon: Icons.group, title: '利用者数無制限', desc: '無料プランの3名上限を解除します'),
          _FeatureRow(icon: Icons.history, title: '記録をずっと保存', desc: '無料プランの直近1ヶ月制限を解除し全て閲覧可能'),
          _FeatureRow(icon: Icons.download, title: 'CSV出力機能', desc: '日々の訪問記録をCSV出力でき、事業所報告が楽に'),
          _FeatureRow(icon: Icons.security, title: 'データは端末内のみ・完全プライベート', desc: '外部サーバーにデータを送信しません'),
          
          const SizedBox(height: 48),
          
          FilledButton(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.orange.shade600,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            onPressed: isPurchasing ? null : () async {
              // 購入処理呼び出し
              final success = await ref.read(isPremiumProvider.notifier).purchasePremium();
              if (success && context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('プレミアムプランに登録しました！')));
              }
            },
            child: isPurchasing 
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('7日間無料トライアルをはじめる', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 16),
          const Text(
            '月額 480円 / いつでも解約可能',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13),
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
            child: const Text('購入済みの場合はこちらから復元', style: TextStyle(color: Colors.grey)),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.orange.shade400, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(desc, style: const TextStyle(color: Colors.grey, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
