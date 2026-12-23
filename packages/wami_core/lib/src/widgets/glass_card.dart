import 'package:flutter/material.dart';

import '../theme/wami_palette.dart';
import '../theme/wami_tokens.dart';

/// Carte WAMI v2 : fond gris iOS (ou gris foncé en sombre), coins de 20, sans flou.
/// Le nom « Glass » est conservé pour le code v1 ; [blur] n'a plus d'effet.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = WamiRadius.lg,
    this.onTap,
    this.borderColor,
    this.gradient,
    this.blur = true,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Gradient? gradient;
  final bool blur;

  /// Fond imposé (sinon gris de groupe).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.wami;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? p.glass) : null,
        gradient: gradient,
        borderRadius: shape,
        border: borderColor == null ? null : Border.all(color: borderColor!, width: 1.5),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Groupe de lignes façon Réglages iOS : fond de carte, filets fins entre les lignes.
class GlassGroup extends StatelessWidget {
  const GlassGroup({super.key, required this.children, this.header});
  final List<Widget> children;

  /// En-tête gris au-dessus du groupe (facultatif).
  final String? header;

  @override
  Widget build(BuildContext context) {
    final p = context.wami;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(Divider(indent: 16, height: 0.5, color: p.border));
      rows.add(children[i]);
    }
    final group = ClipRRect(
      borderRadius: BorderRadius.circular(WamiRadius.lg),
      child: ColoredBox(
        color: p.glass,
        child: Column(mainAxisSize: MainAxisSize.min, children: rows),
      ),
    );
    if (header == null) return group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Text(header!, style: Theme.of(context).textTheme.labelSmall),
        ),
        group,
      ],
    );
  }
}
