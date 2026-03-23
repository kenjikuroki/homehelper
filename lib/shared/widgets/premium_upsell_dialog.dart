import 'package:flutter/material.dart';
import '../../shared/widgets/premium_bottom_sheet.dart';

/// プレミアムプラン案内ダイアログ
class PremiumUpsellDialog extends StatelessWidget {
  const PremiumUpsellDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.workspace_premium, color: Colors.orange),
          SizedBox(width: 8),
          Text('無料プランの上限です'),
        ],
      ),
      content: const Text(
        '無料プランでは利用者を3名までしか登録できません。\n'
        'プレミアムプラン（サブスクリプション）に登録すると、無制限に利用者を追加できるようになります。',
        style: TextStyle(fontSize: 16),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('あとで', style: TextStyle(fontSize: 16)),
        ),
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(context);
            PremiumBottomSheet.show(context);
          },
          icon: const Icon(Icons.star),
          label: const Text('プランを見る', style: TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
}
