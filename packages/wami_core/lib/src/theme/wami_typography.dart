import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

/// Typographie v2 : police du système (San Francisco sur iPhone, Roboto sur
/// Android), comme l'app client. Chiffres en graisse forte, chasse fixe.
///
/// `display` et `sans` restent déclarés pour le code v1 qui les cite ; ils
/// désignent les polices du paquet (Unbounded, DM Sans), toujours embarquées.
abstract final class WamiTypography {
  static const display = 'packages/wami_core/Unbounded';
  static const sans = 'packages/wami_core/DMSans';

  static TextTheme textTheme(Color ink, Color inkMuted) {
    return TextTheme(
      // Grand titre iOS (34) / titres d'écran.
      displayLarge: TextStyle(fontSize: 44, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -0.9, color: ink),
      displayMedium: TextStyle(fontSize: 34, height: 41 / 34, fontWeight: FontWeight.w700, letterSpacing: 0.3, color: ink),
      displaySmall: TextStyle(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: ink),
      headlineSmall: TextStyle(fontSize: 22, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: ink),
      titleLarge: TextStyle(fontSize: 20, height: 26 / 20, fontWeight: FontWeight.w700, color: ink),
      titleMedium: TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w600, color: ink),
      titleSmall: TextStyle(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w600, color: ink),
      bodyLarge: TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w400, color: ink),
      bodyMedium: TextStyle(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w400, color: ink),
      bodySmall: TextStyle(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w400, color: inkMuted),
      labelLarge: TextStyle(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w600, color: ink),
      labelMedium: TextStyle(fontSize: 12.5, height: 16 / 12.5, fontWeight: FontWeight.w600, color: ink),
      // En-tête de section (13 px, gris, sans capitales : règle v2).
      labelSmall: TextStyle(fontSize: 13, height: 1.3, fontWeight: FontWeight.w600, color: inkMuted),
    );
  }

  /// Chiffres (prix, compteurs, heures) : chasse fixe pour éviter que le texte bouge.
  static TextStyle number(double size, {Color? color, FontWeight weight = FontWeight.w800}) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: -0.02 * size,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
