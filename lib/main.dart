import 'package:flutter/material.dart';

import 'controller.dart';
import 'env.dart';
import 'repository.dart';
import 'ui/common.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // モックは端末内に保存する（実際のサーバー・位置情報・プッシュ通知には接続しない）
  final c = AppController(LocalRepository());
  await c.init();
  runApp(MikiriApp(c: c));
}

class MikiriApp extends StatelessWidget {
  const MikiriApp({super.key, required this.c});
  final AppController c;

  ThemeData _theme(Brightness b) {
    final light = b == Brightness.light;
    final surface = light ? Colors.white : const Color(0xFF161B19);
    final line = light ? const Color(0xFFE3E8E5) : const Color(0xFF2A322F);
    final scheme = ColorScheme.fromSeed(seedColor: kGreen, brightness: b).copyWith(
      primary: kGreen,
      onPrimary: Colors.white,
      surface: surface,
      surfaceTint: Colors.transparent,
      outlineVariant: line,
    );
    final r12 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: b,
      scaffoldBackgroundColor: light ? const Color(0xFFF3F6F4) : const Color(0xFF0C100E),
      dividerColor: line,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: light ? kInk : Colors.white),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: line)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(44, 50), shape: r12, textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 46),
          shape: r12,
          side: BorderSide(color: line),
          foregroundColor: light ? kInk : Colors.white,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kGreen, width: 2)),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: kGreen.withValues(alpha: .14),
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(fontSize: 11, fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500, color: s.contains(WidgetState.selected) ? kGreen : Colors.grey),
        ),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? kGreen : Colors.grey)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: kInk,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(backgroundColor: surface, surfaceTintColor: Colors.transparent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Env.isMock ? '$kAppName（モック）' : kAppName,
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: SplashGate(c: c),
    );
  }
}
