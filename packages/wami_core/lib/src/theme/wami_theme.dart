import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'wami_colors.dart';
import 'wami_palette.dart';
import 'wami_tokens.dart';
import 'wami_typography.dart';

/// Thèmes Material 3 de WAMI v2 : une seule identité (orange WAMI), clair et sombre.
/// Les comportements propres à chaque système (transitions, composants) sont
/// réglés ici et dans `src/adaptive`.
abstract final class WamiTheme {
  static ThemeData light({TargetPlatform? platform}) => _build(Brightness.light, WamiPalette.light, platform);
  static ThemeData dark({TargetPlatform? platform}) => _build(Brightness.dark, WamiPalette.dark, platform);

  static ThemeData _build(Brightness brightness, WamiPalette p, TargetPlatform? platform) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: WamiColors.orange, brightness: brightness).copyWith(
      primary: WamiColors.orange,
      onPrimary: WamiColors.onPrimary,
      secondary: WamiColors.accent,
      onSecondary: WamiColors.nuit,
      error: p.danger,
      onError: WamiColors.white,
      surface: p.surface,
      onSurface: p.ink,
      onSurfaceVariant: p.inkMuted,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.surfaceMuted,
      surfaceContainer: p.surfaceMuted,
      surfaceContainerHigh: p.card,
      surfaceContainerHighest: p.surfaceMuted,
      outline: p.border,
      outlineVariant: p.border,
    );
    final text = WamiTypography.textTheme(p.ink, p.inkMuted);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      platform: platform,
      scaffoldBackgroundColor: p.surface,
      textTheme: text,
      extensions: [p],
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: p.ink,
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: WamiColors.orange,
        scaffoldBackgroundColor: p.surface,
        barBackgroundColor: p.sheet,
      ),
      dividerTheme: DividerThemeData(color: p.border, thickness: 0.5, space: 0.5),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceMuted,
        hintStyle: text.bodyMedium?.copyWith(color: p.inkMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: WamiColors.orange, width: 1.5),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: WamiColors.orange,
        selectionColor: WamiColors.accent.withValues(alpha: 0.3),
        selectionHandleColor: WamiColors.orange,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.sheet,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(WamiRadius.sheet))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(color: p.surface, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: p.border, width: 2),
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? WamiColors.orange : Colors.transparent),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? WamiColors.success : null),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: WamiColors.orange),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          // Android 14+ : geste retour prédictif ; versions antérieures : zoom Material.
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          // iPhone : glissement latéral et retour par balayage depuis le bord.
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
