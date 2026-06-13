import 'package:flutter/material.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('プライバシーポリシー'),
        centerTitle: true,
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: _PrivacyContent(),
      ),
    );
  }
}

class _PrivacyContent extends StatelessWidget {
  const _PrivacyContent();

  @override
  Widget build(BuildContext context) {
    const titleStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.bold);
    const bodyStyle = TextStyle(fontSize: 14, height: 1.8);
    const lastUpdated = '最終更新日：2026年5月19日';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(lastUpdated, style: TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 24),
        const Text(
          'プライバシーポリシー',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Kenji Kuroki（以下「開発者」）は、アプリケーション「HelperNote」（以下「本アプリ」）におけるプライバシーの取り扱いについて、以下のとおり定めます。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('1. 収集する情報', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本アプリは、利用者が入力した以下の情報をデバイス内に保存します。\n\n・訪問先利用者の氏名・連絡先等の基本情報\n・訪問記録（日時・サービス内容・バイタルデータ・メモ等）\n・収入情報\n・事業所情報\n\nこれらのデータは端末内にのみ保存され、開発者のサーバーには送信されません。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('2. 情報の利用目的', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本アプリが収集するデータは、アプリの機能（記録の閲覧・編集・CSV出力等）を提供するためのみに使用されます。マーケティング・広告・第三者への提供等の目的には一切使用しません。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('3. 第三者への情報提供', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '開発者は利用者の個人情報を第三者に提供・販売・開示しません。\n\nただし、以下のサービスをアプリ内課金の処理に利用しています。\n\n・Apple App Store（RevenueCat経由）\n　購入・復元処理に際して、AppleおよびRevenueCatのプライバシーポリシーが適用されます。これらのサービスが収集する情報（購入履歴等）については各社のポリシーをご確認ください。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('4. データの保管と削除', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          'すべてのデータはお客様のデバイス内にのみ保存されています。アプリをアンインストールすることで、すべてのデータが削除されます。\n\nデータのバックアップはiCloudバックアップ等、OSの標準機能に依存します。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('5. アクセス許可', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本アプリは以下の権限を使用することがあります。\n\n・ストレージ：CSV出力時のファイル書き出しおよび共有のため',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('6. お子様のプライバシー', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本アプリは訪問介護従事者を対象としており、13歳未満のお子様の利用を想定していません。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('7. ポリシーの変更', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本ポリシーは必要に応じて更新されることがあります。重要な変更がある場合はアプリ内でお知らせします。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('8. お問い合わせ', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          'プライバシーに関するご質問・ご要望は、App Store のレビュー欄またはアプリ内のお問い合わせ先までご連絡ください。\n\n開発者：Kenji Kuroki',
          style: bodyStyle,
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}
