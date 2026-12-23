import 'package:flutter/painting.dart';
import 'package:wami_core/wami_core.dart';

/// Couleur d'univers de WAMI Pro. Depuis la v2, une seule identité : l'orange WAMI,
/// comme l'app client et WAMI Business (décision de décembre 2026).
abstract final class ProAccent {
  static const glow = WamiColors.accent;
  static const soft = Color(0xFFFFD0AE);
}
