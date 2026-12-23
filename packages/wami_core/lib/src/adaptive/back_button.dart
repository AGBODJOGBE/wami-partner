import 'package:flutter/material.dart';

import '../theme/wami_palette.dart';
import 'bar_action.dart';

/// Retour : chevron dans un bouton rond en verre sur iPhone, flèche Material
/// sur Android. Le geste système (balayage iOS, retour prédictif Android)
/// fonctionne en plus, sans rien à faire.
class WamiBackButton extends StatelessWidget {
  const WamiBackButton({super.key, this.onPressed, this.close = false});
  final VoidCallback? onPressed;

  /// `true` pour une fenêtre plein écran (croix au lieu de flèche).
  final bool close;

  @override
  Widget build(BuildContext context) {
    final action = onPressed ?? () => Navigator.of(context).maybePop();
    if (context.isCupertino) {
      return WamiRoundButton(
        action: WamiBarAction(icon: close ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded, label: close ? 'Fermer' : 'Retour', onTap: action),
      );
    }
    return IconButton(
      onPressed: action,
      tooltip: close ? 'Fermer' : 'Retour',
      icon: Icon(close ? Icons.close : Icons.arrow_back, color: context.wami.ink),
    );
  }
}
