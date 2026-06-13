import 'package:flutter/material.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('利用規約'),
        centerTitle: true,
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: _TermsContent(),
      ),
    );
  }
}

class _TermsContent extends StatelessWidget {
  const _TermsContent();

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
          'HelperNote 利用規約',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          '本利用規約（以下「本規約」）は、Kenji Kuroki（以下「開発者」）が提供するアプリケーション「HelperNote」（以下「本アプリ」）の利用条件を定めるものです。本アプリをご利用になる前に、本規約をよくお読みください。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('第1条（適用）', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本規約は、利用者と開発者との間の本アプリの利用に関する一切の関係に適用されます。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('第2条（データの取り扱い）', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本アプリに入力された訪問記録・利用者情報・バイタルデータ等はすべてお客様のデバイス内にのみ保存されます。開発者のサーバーには一切送信・保存されません。\n\nデータの管理・バックアップ・紛失については利用者自身の責任において行ってください。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('第3条（プレミアム機能の購入）', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          'プレミアム版は買い切り型のアプリ内課金です。一度ご購入いただくと追加料金なしで機能をご利用いただけます。\n\n購入はApp Store経由で処理され、決済・返金に関するお問い合わせはAppleのサポートにご連絡ください。\n\n購入済みの場合は「復元する」機能を使って機種変更後も引き継ぐことができます。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('第4条（禁止事項）', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '利用者は以下の行為を行ってはなりません。\n\n・本アプリを法令または公序良俗に違反する目的で利用すること\n・本アプリのリバースエンジニアリング、改ざん、再配布を行うこと\n・本アプリを通じて第三者の個人情報を無断で取得・利用すること',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('第5条（免責事項）', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本アプリは現状有姿で提供されます。開発者は本アプリの完全性・正確性・有用性について保証しません。\n\nデータの消失・端末の不具合・本アプリの利用によって生じた損害について、開発者は一切の責任を負いません。\n\n本アプリは医療行為の補助・代替を目的とするものではありません。記録された健康情報の判断・活用はご自身の責任において行ってください。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('第6条（規約の変更）', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '開発者は必要に応じて本規約を変更することがあります。変更後の規約はアプリ内に掲示した時点から効力を生じるものとします。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('第7条（準拠法）', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本規約の解釈にあたっては日本法を準拠法とします。',
          style: bodyStyle,
        ),
        const SizedBox(height: 24),
        const Text('お問い合わせ', style: titleStyle),
        const SizedBox(height: 8),
        const Text(
          '本規約に関するお問い合わせは、App Store のレビュー欄またはアプリ内のお問い合わせ先までご連絡ください。\n\n開発者：Kenji Kuroki',
          style: bodyStyle,
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}
