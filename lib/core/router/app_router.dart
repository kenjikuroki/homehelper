import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/presentation/pages/home_page.dart';
import '../../features/user/presentation/pages/user_list_page.dart';
import '../../features/user/presentation/pages/user_detail_page.dart';
import '../../features/user/presentation/pages/user_form_page.dart';
import '../../features/schedule/presentation/pages/schedule_page.dart';
import '../../features/visit_record/presentation/pages/visit_record_list_page.dart';
import '../../features/visit_record/presentation/pages/visit_record_form_page.dart';
import '../../features/income/presentation/pages/income_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/service_customization_page.dart';
import '../../features/agency/presentation/pages/agency_list_page.dart';
import '../../features/agency/presentation/pages/agency_form_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../shared/widgets/scaffold_with_nav_bar.dart';
import '../../features/settings/presentation/providers/settings_provider.dart';

/// アプリ内ルートパス定数
class AppRoutes {
  static const home = '/';
  static const onboarding = '/onboarding';
  
  static const users = '/users';
  static const userDetail = '/users/:userId';
  static const schedule = '/schedule';
  static const visitRecords = '/visit-records';
  static const visitRecordNew = '/visit-records/new';
  static const visitRecordEdit = '/visit-records/:recordId/edit';
  static const income = '/income';
  static const settings = '/settings';
}

/// go_router の設定
final goRouterProvider = Provider<GoRouter>((ref) {
  // すでにmainで初期化された同期型のSharedPreferencesを使用
  final prefs = ref.watch(sharedPreferencesProvider);

  return GoRouter(
    initialLocation: AppRoutes.home,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
      if (!hasSeenOnboarding && state.uri.path != AppRoutes.onboarding) {
        return AppRoutes.onboarding;
      }
      return null;
    },
    routes: [
      // オンボーディング
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      // ボトムナビゲーション付きシェルルート
      StatefulShellRoute(
        builder: (context, state, navigationShell) {
          return ScaffoldWithNavBar(navigationShell: navigationShell);
        },
        navigatorContainerBuilder: (context, navigationShell, children) {
          return AnimatedBranchContainer(
            currentIndex: navigationShell.currentIndex,
            children: children,
          );
        },
        branches: [
          // ホーム
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: 'home',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          // 利用者
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.users,
                name: 'users',
                builder: (context, state) => const UserListPage(),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'userNew',
                    builder: (context, state) => const UserFormPage(),
                  ),
                  GoRoute(
                    path: ':userId',
                    name: 'userDetail',
                    builder: (context, state) {
                      final userId = int.tryParse(state.pathParameters['userId'] ?? '');
                      return UserDetailPage(userId: userId);
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        name: 'userEdit',
                        builder: (context, state) {
                          final userId = int.tryParse(state.pathParameters['userId'] ?? '');
                          return UserFormPage(userId: userId);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          // スケジュール
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.schedule,
                name: 'schedule',
                builder: (context, state) => const SchedulePage(),
              ),
            ],
          ),
          // 収入
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.income,
                name: 'income',
                builder: (context, state) => const IncomePage(),
              ),
            ],
          ),
          // 設定
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                name: 'settings',
                builder: (context, state) => const SettingsPage(),
                routes: [
                  GoRoute(
                    path: 'services',
                    name: 'services',
                    builder: (context, state) => const ServiceCustomizationPage(),
                  ),
                  GoRoute(
                    path: 'agencies',
                    name: 'agencies',
                    builder: (context, state) => const AgencyListPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        name: 'agencyNew',
                        builder: (context, state) => const AgencyFormPage(),
                      ),
                      GoRoute(
                        path: ':agencyId/edit',
                        name: 'agencyEdit',
                        builder: (context, state) {
                          final agencyId = int.tryParse(state.pathParameters['agencyId'] ?? '');
                          return AgencyFormPage(agencyId: agencyId);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // 訪問記録（モーダル等で表示するためシェル外）
      GoRoute(
        path: AppRoutes.visitRecords,
        name: 'visitRecords',
        builder: (context, state) => const VisitRecordListPage(),
        routes: [
          GoRoute(
            path: 'new',
            name: 'visitRecordNew',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>?;
              return VisitRecordFormPage(
                userId: extra?['userId'] as int?,
                agencyId: extra?['agencyId'] as int?,
                visitDate: extra?['visitDate'] as String?,
                startTime: extra?['startTime'] as String?,
                endTime: extra?['endTime'] as String?,
                scheduleId: extra?['scheduleId'] as int?,
              );
            },
          ),
          GoRoute(
            path: ':recordId/edit',
            name: 'visitRecordEdit',
            builder: (context, state) {
              final recordId = int.tryParse(state.pathParameters['recordId'] ?? '');
              return VisitRecordFormPage(recordId: recordId);
            },
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('エラー')),
      body: Center(child: Text('ページが見つかりません: ${state.error}')),
    ),
  );
});
