import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/router/app_router.dart';
import 'features/settings/presentation/providers/settings_provider.dart';

void main() async {
  print('🚀 [APP START] main() is starting...');
  
  // GoogleFonts の起動時ブロックを防止
  GoogleFonts.config.allowRuntimeFetching = true;
  
  // Flutterエンジンの初期化を確実に行う
  WidgetsFlutterBinding.ensureInitialized();
  print('✅ Flutter Binding initialized');

  // プラットフォームエラーなどをハンドリングしてクラッシュを防ぐ
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    print('🚨 CRASH DETECTED: ${details.exception}');
  };

  // SharedPreferencesの事前初期化
  SharedPreferences? prefs;
  try {
    print('📍 Initializing SharedPreferences...');
    prefs = await SharedPreferences.getInstance();
    print('✅ SharedPreferences initialized');
  } catch (e) {
    print('❌ SharedPreferences failed: $e');
  }

  print('📦 Running ProviderScope...');
  // エンジンの描画準備を待つため微小な遅延を入れる（実機フリーズ対策）
  await Future.delayed(const Duration(milliseconds: 100));
  
  // アプリケーション実行
  runApp(
    ProviderScope(
      overrides: [
        if (prefs != null)
          sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const HelperNoteApp(),
    ),
  );
  print('🏁 runApp() execution finished');
}

class HelperNoteApp extends ConsumerWidget {
  const HelperNoteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);

    return MaterialApp.router(
      title: 'ヘルパーノート',
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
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

  ThemeData _buildTheme(Brightness brightness) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0288D1), // 元の信頼感のあるライトブルーに戻す
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: baseScheme.surface,
      textTheme: GoogleFonts.notoSansJpTextTheme(),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: baseScheme.surface,
        surfaceTintColor: baseScheme.primary.withValues(alpha: 0.1),
        titleTextStyle: GoogleFonts.notoSansJp(
          color: baseScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: baseScheme.surfaceContainerLow, // カードに階層感のある色を付与
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: baseScheme.outlineVariant.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(color: baseScheme.outline),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        filled: true,
        fillColor: baseScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: baseScheme.surface,
        indicatorColor: baseScheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: baseScheme.primary);
          }
          return TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: baseScheme.onSurfaceVariant);
        }),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}