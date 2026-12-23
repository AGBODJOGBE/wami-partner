import 'package:flutter/material.dart';

import '../adaptive/haptics.dart';
import '../theme/wami_colors.dart';
import '../theme/wami_palette.dart';
import '../theme/wami_tokens.dart';

/// Bouton principal v2 : orange WAMI uni, texte blanc 17 px gras, 56 px de haut.
/// Désactivé : orange estompé (plus lisible qu'une simple opacité).
class WamiPrimaryButton extends StatelessWidget {
  const WamiPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.height = 56,
    this.expand = true,
    this.color = WamiColors.orange,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final double height;
  final bool expand;

  /// Fond (orange par défaut ; bleu nuit pour une action de fin, par exemple).
  final Color color;

  Widget _label() => Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: WamiColors.onPrimary, fontSize: 17, fontWeight: FontWeight.w700),
      );

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final radius = BorderRadius.circular(WamiRadius.cta);
    final bg = enabled || loading ? color : Color.alphaBlend(color.withValues(alpha: 0.42), context.wami.surface);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: bg,
        borderRadius: radius,
        child: InkWell(
          onTap: enabled
              ? () {
                  WamiHaptics.tap(context);
                  onPressed!();
                }
              : null,
          borderRadius: radius,
          child: SizedBox(
            height: height,
            width: expand ? double.infinity : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: WamiColors.white),
                    )
                  else ...[
                    if (icon != null) ...[
                      Icon(icon, color: WamiColors.onPrimary, size: 20),
                      const SizedBox(width: 10),
                    ],
                    // Flexible seulement en pleine largeur : dans une Row non bornée,
                    // un enfant flexible ferait planter la mise en page.
                    if (expand) Flexible(child: _label()) else _label(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton secondaire v2 : contour de la couleur du texte, fond transparent.
class WamiGhostButton extends StatelessWidget {
  const WamiGhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 50,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  /// Couleur du texte et du contour (encre par défaut ; rouge pour « Urgence »).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.wami.ink;
    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          backgroundColor: Colors.transparent,
          side: BorderSide(color: onPressed == null ? fg.withValues(alpha: 0.3) : fg, width: 1.5),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(WamiRadius.cta)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 8)],
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

/// Bouton rond de barre (retour, notifications, filtres) : 44 px, fond gris translucide.
class WamiIconButton extends StatelessWidget {
  const WamiIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 44,
    this.color,
    this.badge = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final Color? color;

  /// Point rouge « nouveau ».
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final p = context.wami;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.glassFill,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 21, color: color ?? p.ink),
                if (badge)
                  Positioned(
                    top: size * 0.2,
                    right: size * 0.22,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: WamiColors.danger,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.surface, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton rond orange (appel, action principale ronde).
class GlowOrbButton extends StatelessWidget {
  const GlowOrbButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 48,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: WamiColors.orange,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, color: WamiColors.white, size: 21),
          ),
        ),
      ),
    );
  }
}
