import 'package:flutter/material.dart';

import '../theme/wami_colors.dart';
import '../theme/wami_palette.dart';

/// Fond des écrans. En v2, fond uni (blanc ou noir) : les lueurs de la v1 sont
/// retirées. Les paramètres `glow` restent acceptés pour ne pas casser le code existant.
class WamiBackground extends StatelessWidget {
  const WamiBackground({
    super.key,
    required this.child,
    this.glow = WamiColors.glowMobilite,
    this.secondaryGlow = WamiColors.glowLivraison,
  });

  final Widget child;
  final Color glow;
  final Color secondaryGlow;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: context.wami.surface, child: child);
  }
}
