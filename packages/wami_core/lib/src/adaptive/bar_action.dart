import 'package:flutter/material.dart';

import '../theme/wami_palette.dart';
import '../theme/wami_colors.dart';
import 'glass.dart';

/// Bouton d'une barre du haut (recherche, notifications, messages…).
class WamiBarAction {
  const WamiBarAction({required this.icon, required this.label, required this.onTap, this.badge = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Point orange « nouveau ».
  final bool badge;
}

/// Bouton rond : en verre sur iPhone, bouton icône Material sur Android.
class WamiRoundButton extends StatelessWidget {
  const WamiRoundButton({super.key, required this.action, this.size = 44});
  final WamiBarAction action;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(action.icon, size: 21, color: context.wami.ink);
    final withBadge = Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        if (action.badge)
          Positioned(
            top: -3,
            right: -3,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: WamiColors.accent,
                shape: BoxShape.circle,
                border: Border.all(color: context.wami.bg, width: 1.5),
              ),
            ),
          ),
      ],
    );

    if (!context.isCupertino) {
      return IconButton(
        onPressed: action.onTap,
        tooltip: action.label,
        icon: withBadge,
        style: IconButton.styleFrom(minimumSize: Size.square(size)),
      );
    }

    return Semantics(
      button: true,
      label: action.label,
      child: GestureDetector(
        onTap: action.onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox.square(
          dimension: size,
          child: WamiGlass(child: Center(child: withBadge)),
        ),
      ),
    );
  }
}
