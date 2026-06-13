import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/responsive_center.dart';
import '../providers/user_provider.dart';
import '../../../agency/data/models/agency.dart';
import '../../../agency/presentation/providers/agency_provider.dart';
import '../../../visit_record/presentation/providers/visit_record_provider.dart';

/// 利用者詳細画面
class UserDetailPage extends ConsumerWidget {
  const UserDetailPage({super.key, required this.userId});

  final int? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('エラー')),
        body: const Center(child: Text('無効なユーザーIDです')),
      );
    }

    // 利用者データを取得
    final usersAsync = ref.watch(usersProvider);

    return usersAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('エラー: $e'))),
      data: (users) {
        final user = users.cast<dynamic>().firstWhere(
              (u) => u.id == userId,
              orElse: () => null,
            );

        if (user == null) {
          return const Scaffold(body: Center(child: Text('利用者がみつかりません')));
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(
              '${user.name} 様',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: '編集',
                onPressed: () => context.push('/users/${user.id}/edit'),
              ),
            ],
          ),
          body: ResponsiveCenter(
            maxWidth: 650,
            child: ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              // 基本情報カード
              _UserInfoCard(user: user),

              // 申し送りメモ
              _UserNoteSection(user: user),

              // 過去の訪問記録リスト
              _VisitRecordHistorySection(userId: user.id!),
            ],
          ),
        ),
          // 記録を追加ボタン（大きめのタップ領域 48dp以上）
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'fab_user_detail',
            onPressed: () {
              // 訪問記録入力画面へ遷移 (extraで初期値を渡す想定)
              context.push('/visit-records/new', extra: {
                'userId': user.id,
                'agencyId': user.agencyId,
              });
            },
            icon: const Icon(Icons.add),
            label: const Text(
              '記録を追加',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────
// 基本情報カード
// ─────────────────────────────────────────
class _UserInfoCard extends ConsumerWidget {
  const _UserInfoCard({required this.user});
  final dynamic user; // UserModel

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final agenciesAsync = ref.watch(agencyNotifierProvider);

    // 担当事業所名と色を取得
    String agencyName = '未設定';
    Color? accentColor;
    if (user.agencyId != null && agenciesAsync.valueOrNull != null) {
      Agency? agency;
      for (final a in agenciesAsync.valueOrNull!) {
        if (a.id == user.agencyId) {
          agency = a;
          break;
        }
      }
      if (agency != null) {
        agencyName = agency.name;
        accentColor = _parseColor(agency.colorHex);
      }
    }

    // 生年月日＆年齢をフォーマット
    String ageText = '';
    if (user.birthDate != null) {
      final bDate = DateTime.tryParse(user.birthDate!);
      if (bDate != null) {
        final now = DateTime.now();
        int age = now.year - bDate.year;
        if (now.month < bDate.month ||
            (now.month == bDate.month && now.day < bDate.day)) {
          age--;
        }
        ageText =
            ' (${bDate.year}年${bDate.month}月${bDate.day}日生 • $age歳)';
      }
    }

    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 事業所カラー
            Container(
              width: 8,
              decoration: BoxDecoration(
                color: accentColor ?? theme.colorScheme.primary,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 氏名 ＋ 年齢
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            '${user.name} 様',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 22,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (ageText.isNotEmpty)
                          Expanded(
                            flex: 0, // 必要以上の幅を取らせない
                            child: Text(
                              ageText,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.7),
                                fontSize: 15,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // 担当事業所
                    Row(
                      children: [
                        Icon(Icons.business_outlined,
                            size: 20,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            agencyName,
                            style: const TextStyle(fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // 住所
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.location_on_outlined,
                            size: 20,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            (user.address == null || user.address!.isEmpty)
                                ? '未登録'
                                : user.address!,
                            style: const TextStyle(fontSize: 16, height: 1.4),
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
// 申し送りメモ セクション
// ─────────────────────────────────────────
class _UserNoteSection extends ConsumerWidget {
  const _UserNoteSection({required this.user});
  final dynamic user; // UserModel

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final hasNote = user.note != null && user.note!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '申し送りメモ',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_note),
                tooltip: 'メモを編集',
                onPressed: () => _editNote(context, ref),
              ),
            ],
          ),
          InkWell(
            onTap: () => _editNote(context, ref),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 80),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              child: Text(
                hasNote ? user.note! : 'タップしてメモを追加...',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: hasNote
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editNote(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: user.note);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '申し送りメモの編集',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                maxLines: 5,
                autofocus: true,
                style: const TextStyle(fontSize: 16),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'アレルギー・注意事項など...',
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () {
                    ref
                        .read(usersProvider.notifier)
                        .updateNote(user.id!, controller.text.trim());
                    Navigator.pop(ctx, true);
                  },
                  child: const Text('保存',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
    if (saved == true) {
      // 保存完了
    }
  }
}

// ─────────────────────────────────────────
// 過去の訪問記録リスト セクション
// ─────────────────────────────────────────
class _VisitRecordHistorySection extends ConsumerWidget {
  const _VisitRecordHistorySection({required this.userId});
  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordsAsync = ref.watch(visitRecordsByUserProvider(userId));
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '最近の訪問記録',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          recordsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text('記録の読み込みエラー: $e'),
            data: (records) {
              if (records.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'まだ訪問記録はありません。',
                    style: TextStyle(
                      fontSize: 15,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                );
              }

              // 直近3件程度を表示するか、ListViewで全て表示するか。今回はリストで表示
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: records.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final r = records[index];
                  // サービス内容の要約
                  final svcStr = r.services.isEmpty
                      ? 'サービス未登録'
                      : r.services.join(' / ');

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${r.visitDate} ${r.startTime ?? ''}〜${r.endTime ?? ''}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      svcStr,
                      style: const TextStyle(fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      context.push('/visit-records/${r.id}/edit');
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
