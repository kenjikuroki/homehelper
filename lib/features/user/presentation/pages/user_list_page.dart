import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/user_model.dart';
import '../providers/user_provider.dart';
import '../../../agency/data/models/agency.dart';
import '../../../agency/presentation/providers/agency_provider.dart';
import '../../../../shared/widgets/premium_upsell_dialog.dart';

/// 利用者一覧画面
class UserListPage extends ConsumerWidget {
  const UserListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersProvider);
    final agenciesAsync = ref.watch(agencyNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '利用者',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: usersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorBody(error: e.toString()),
        data: (users) {
          if (users.isEmpty) {
            return _EmptyBody(onAdd: () => _navigateToForm(context, ref));
          }
          // 事業所マップを構築（色・名前の検索用）
          final agencyMap = agenciesAsync.valueOrNull != null
              ? {for (final a in agenciesAsync.valueOrNull!) a.id: a}
              : <int?, Agency>{};

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final agency = agencyMap[user.agencyId];
              return _UserCard(
                user: user,
                agency: agency,
                onTap: () => context.push('/users/${user.id}'),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_user_list',
        onPressed: () => _navigateToForm(context, ref),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text(
          '利用者を追加',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  /// 登録フォームへ遷移（無料プラン上限チェック付き）
  Future<void> _navigateToForm(BuildContext context, WidgetRef ref) async {
    final isLimitReached = ref.read(isUserLimitReachedProvider);
    if (isLimitReached) {
      if (context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (_) => const PremiumUpsellDialog(),
        );
      }
      return;
    }
    if (context.mounted) {
      context.push('/users/new');
    }
  }
}

// ─────────────────────────────────────────
// 利用者カード
// ─────────────────────────────────────────
class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.agency,
    required this.onTap,
  });

  final UserModel user;
  final Agency? agency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 事業所カラーを解析（フォールバック: プライマリカラー）
    final accentColor = _parseColor(agency?.colorHex) ??
        theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Card(
          elevation: 2,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 事業所カラーアクセント（左端）
                Container(
                  width: 6,
                  color: accentColor,
                ),
                // 利用者情報
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 氏名
                        Text(
                          user.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        if (user.nameKana != null &&
                            user.nameKana!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            user.nameKana!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        // 担当事業所
                        Row(
                          children: [
                            Icon(
                              Icons.business_outlined,
                              size: 16,
                              color: accentColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              agency?.name ?? '事業所未設定',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: agency != null
                                    ? accentColor
                                    : theme.colorScheme.onSurface
                                        .withValues(alpha: 0.4),
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // 右矢印アイコン
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Icon(
                    Icons.chevron_right,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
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

// ─────────────────────────────────────────
// 空状態UI
// ─────────────────────────────────────────
class _EmptyBody extends StatelessWidget {
  const _EmptyBody({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.people_outline,
            size: 80,
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 20),
          Text(
            '利用者が登録されていません',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '右下の＋ボタンから追加してください',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('最初の利用者を追加'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// エラー表示
// ─────────────────────────────────────────
class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(
              'データ読み込みエラー',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
