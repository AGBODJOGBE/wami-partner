import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/wami_palette.dart';

/// Surface flottante (barres, boutons ronds, capsule d'onglets).
///
/// - iPhone : verre flouté façon iOS 26 (le contenu défile dessous).
/// - Android : surface opaque avec ombre douce. Le flou en temps réel coûte
///   cher sur les téléphones d'entrée de gamme, majoritaires au Bénin.
class WamiGlass extends StatelessWidget {
  const WamiGlass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.padding,
    this.shadow = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final c = context.wami;
    final shadows = shadow
        ? [BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? 0.5 : 0.12), blurRadius: 28, offset: const Offset(0, 8))]
        : const <BoxShadow>[];

    if (!context.isCupertino) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: context.isDark ? c.bg2 : c.card,
          borderRadius: borderRadius,
          boxShadow: shadows,
          border: Border.all(color: c.line, width: 0.5),
        ),
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: borderRadius, boxShadow: shadows),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.isDark ? const Color(0x9E1E1E20) : const Color(0xB8FFFFFF),
              borderRadius: borderRadius,
              border: Border.all(color: c.glassBorder, width: 0.5),
            ),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        ),
      ),
    );
  }
}
