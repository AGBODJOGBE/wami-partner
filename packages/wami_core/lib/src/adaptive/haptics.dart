import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/wami_palette.dart';

/// Retours tactiles. iPhone : impacts fins (Taptic Engine) ; Android : clic
/// de sélection, plus discret, car la qualité des vibreurs varie beaucoup.
abstract final class WamiHaptics {
  /// J'aime, case cochée, place choisie.
  static void tap(BuildContext context) {
    context.isCupertino ? HapticFeedback.lightImpact() : HapticFeedback.selectionClick();
  }

  /// Course confirmée, code accepté.
  static void confirm(BuildContext context) {
    context.isCupertino ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
  }

  /// Arrivée, paiement réussi.
  static void success(BuildContext context) {
    context.isCupertino ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact();
  }

  /// Erreur (code faux).
  static void error(BuildContext context) => HapticFeedback.vibrate();
}
