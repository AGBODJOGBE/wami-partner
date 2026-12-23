import 'package:flutter/material.dart';

import 'wami_colors.dart';

/// Couleurs sémantiques qui changent entre thème clair et sombre (direction v2,
/// identique à l'app client). Accès : `context.wami.ink`, `context.wami.card`…
///
/// Noms hérités de la v1 (`surface`, `glass`…) conservés pour ne rien casser ;
/// alias v2 (`bg`, `bg2`, `muted`, `line`) ajoutés pour le code partagé avec l'app client.
@immutable
class WamiPalette extends ThemeExtension<WamiPalette> {
  const WamiPalette({
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.orangeStrong,
    required this.orangeSoft,
    required this.nuitSoft,
    required this.glass,
    required this.glassBorder,
    required this.success,
    required this.danger,
    required this.focus,
    required this.sheet,
    required this.card,
    required this.tint,
    required this.glassFill,
  });

  /// Fond des écrans.
  final Color surface;

  /// Fond des groupes, tuiles et champs (gris iOS en clair, gris foncé en sombre).
  final Color surfaceMuted;
  final Color border;
  final Color ink;
  final Color inkMuted;

  /// Orange lisible sur le fond (texte cliquable, montants mis en avant).
  final Color orangeStrong;
  final Color orangeSoft;
  final Color nuitSoft;

  /// Remplissage des cartes et tuiles.
  final Color glass;
  final Color glassBorder;
  final Color success;
  final Color danger;
  final Color focus;

  /// Fond des feuilles basses.
  final Color sheet;

  /// Fond des cartes posées sur un groupe.
  final Color card;

  /// Couleur du texte cliquable.
  final Color tint;

  /// Remplissage translucide (segments, puces inactives, pistes).
  final Color glassFill;

  // Alias v2.
  Color get bg => surface;
  Color get bg2 => surfaceMuted;
  Color get muted => inkMuted;
  Color get line => border;

  static const light = WamiPalette(
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF2F2F7),
    border: Color(0x293C3C43),
    ink: Color(0xFF000000),
    inkMuted: Color(0xFF6C6C70),
    orangeStrong: Color(0xFFB84300),
    orangeSoft: Color(0xFFFFF0E6),
    nuitSoft: Color(0xFFE8EBF2),
    glass: Color(0xFFF2F2F7),
    glassBorder: Color(0x1F3C3C43),
    success: Color(0xFF1F9D55),
    danger: Color(0xFFC0392B),
    focus: WamiColors.nuit,
    sheet: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    tint: Color(0xFFB84300),
    glassFill: Color(0x24787880),
  );

  static const dark = WamiPalette(
    surface: Color(0xFF000000),
    surfaceMuted: Color(0xFF1C1C1E),
    border: Color(0x8C545458),
    ink: Color(0xFFFFFFFF),
    inkMuted: Color(0xFFAEAEB2),
    orangeStrong: Color(0xFFFFA463),
    orangeSoft: Color(0x2EFF7A2E),
    nuitSoft: Color(0xFF1C2A4D),
    glass: Color(0xFF1C1C1E),
    glassBorder: Color(0x24FFFFFF),
    success: Color(0xFF34C759),
    danger: Color(0xFFFF8A80),
    focus: Color(0xFFFFA463),
    sheet: Color(0xFF1C1C1E),
    card: Color(0xFF1C1C1E),
    tint: Color(0xFFFFA463),
    glassFill: Color(0x24FFFFFF),
  );

  @override
  WamiPalette copyWith({
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? ink,
    Color? inkMuted,
    Color? orangeStrong,
    Color? orangeSoft,
    Color? nuitSoft,
    Color? glass,
    Color? glassBorder,
    Color? success,
    Color? danger,
    Color? focus,
    Color? sheet,
    Color? card,
    Color? tint,
    Color? glassFill,
  }) {
    return WamiPalette(
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      orangeStrong: orangeStrong ?? this.orangeStrong,
      orangeSoft: orangeSoft ?? this.orangeSoft,
      nuitSoft: nuitSoft ?? this.nuitSoft,
      glass: glass ?? this.glass,
      glassBorder: glassBorder ?? this.glassBorder,
      success: success ?? this.success,
      danger: danger ?? this.danger,
      focus: focus ?? this.focus,
      sheet: sheet ?? this.sheet,
      card: card ?? this.card,
      tint: tint ?? this.tint,
      glassFill: glassFill ?? this.glassFill,
    );
  }

  @override
  WamiPalette lerp(WamiPalette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return WamiPalette(
      surface: l(surface, other.surface),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      border: l(border, other.border),
      ink: l(ink, other.ink),
      inkMuted: l(inkMuted, other.inkMuted),
      orangeStrong: l(orangeStrong, other.orangeStrong),
      orangeSoft: l(orangeSoft, other.orangeSoft),
      nuitSoft: l(nuitSoft, other.nuitSoft),
      glass: l(glass, other.glass),
      glassBorder: l(glassBorder, other.glassBorder),
      success: l(success, other.success),
      danger: l(danger, other.danger),
      focus: l(focus, other.focus),
      sheet: l(sheet, other.sheet),
      card: l(card, other.card),
      tint: l(tint, other.tint),
      glassFill: l(glassFill, other.glassFill),
    );
  }
}

extension WamiPaletteX on BuildContext {
  WamiPalette get wami => Theme.of(this).extension<WamiPalette>() ?? WamiPalette.light;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// `true` pour le rendu iPhone. Suit la plateforme du thème, ce qui permet
  /// de forcer l'un ou l'autre rendu dans les tests.
  bool get isCupertino {
    final p = Theme.of(this).platform;
    return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
  }

  /// L'utilisateur a demandé de réduire les animations (réglage du téléphone).
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;
}
