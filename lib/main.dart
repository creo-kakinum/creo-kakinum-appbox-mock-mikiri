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
    final surface = light ? Colors.white : const Color(0xFF18201D);
    final line = light ? const Color(0xFFE6EAE4) : const Color(0xFF29332F);
    final ink = light ? kInk : const Color(0xFFEFF3EE);
    final muted = light ? const Color(0xFF6B7871) : const Color(0xFF97A49E);
    final scheme = ColorScheme.fromSeed(seedColor: kGreen, brightness: b).copyWith(
      primary: kGreen,
      onPrimary: Colors.white,
      secondaryContainer: kGreen.withValues(alpha: .14),
      onSecondaryContainer: kGreen,
      surface: surface,
      onSurface: ink,
      surfaceTint: Colors.transparent,
      outlineVariant: line,
    );
    final r14 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final base = ThemeData(useMaterial3: true, brightness: b, fontFamily: kFont);
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: light ? const Color(0xFFF4F6F1) : const Color(0xFF0E1311),
      dividerColor: line,
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink, fontFamily: kFont),
      appBarTheme: AppBarTheme(
        backgroundColor: light ? const Color(0xFFF4F6F1) : const Color(0xFF0E1311),
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        foregroundColor: ink,
        titleTextStyle: TextStyle(fontFamily: kFont, fontSize: 17, fontWeight: FontWeight.w900, color: ink),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: line)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 54),
          shape: r14,
          textStyle: const TextStyle(fontFamily: kFont, fontSize: 15.5, fontWeight: FontWeight.w900),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 50),
          shape: r14,
          side: BorderSide(color: line, width: 1.5),
          foregroundColor: ink,
          backgroundColor: surface,
          textStyle: const TextStyle(fontFamily: kFont, fontSize: 14.5, fontWeight: FontWeight.w800),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: kGreen, textStyle: const TextStyle(fontFamily: kFont, fontWeight: FontWeight.w800)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        labelStyle: TextStyle(color: muted),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: line, width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kGreen, width: 2)),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide(color: line),
        backgroundColor: surface,
        selectedColor: kGreen.withValues(alpha: .14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: const TextStyle(fontFamily: kFont, fontSize: 13, fontWeight: FontWeight.w800),
      ),
      listTileTheme: ListTileThemeData(iconColor: muted, subtitleTextStyle: TextStyle(fontFamily: kFont, fontSize: 12, color: muted)),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kGreen : null),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kGreen : null),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: kGreen.withValues(alpha: .14),
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
        height: 66,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(fontFamily: kFont, fontSize: 11, fontWeight: s.contains(WidgetState.selected) ? FontWeight.w900 : FontWeight.w700, color: s.contains(WidgetState.selected) ? kGreen : muted),
        ),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? kGreen : muted)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: kInk,
        contentTextStyle: const TextStyle(fontFamily: kFont, color: Colors.white, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(backgroundColor: surface, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: surface, surfaceTintColor: Colors.transparent, showDragHandle: true),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: TextStyle(fontFamily: kFont, color: ink, fontWeight: FontWeight.w700, fontSize: 14),
      ),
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
