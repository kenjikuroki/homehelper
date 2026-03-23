import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/router/app_router.dart';
import 'features/settings/presentation/providers/settings_provider.dart';

void main() async {
  // Flutterエンジンの初期化を確実に行う
  WidgetsFlutterBinding.ensureInitialized();

  // プラットフォームエラーなどをハンドリングしてクラッシュを防ぐ
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    // TODO: ここでCrashlyticsなどにエラーを送信する
    debugPrint('🎉 捕捉されたエラー: ${details.exception}');
  };

  // SharedPreferencesの事前初期化
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (e) {
    debugPrint('SharedPreferencesの初期化に失敗しました: $e');
  }

  // アプリケーション実行。初期化済み prefs を ProviderScope に注入
  runApp(
    ProviderScope(
      overrides: [
        if (prefs != null)
          sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const HelperNoteApp(),
    ),
  );
}

class HelperNoteApp extends ConsumerWidget {
  const HelperNoteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);

    return MaterialApp.router(
      title: 'ヘルパーノート',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        fontFamily: 'NotoSansJP', // 視認性のためのフォント指定（必要に応じて追加）
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      routerConfig: router,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ja', 'JP'),
      ],
      debugShowCheckedModeBanner: false,
    );
  }
}
