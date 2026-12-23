import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/wami_palette.dart';
import '../theme/wami_colors.dart';

enum WamiButtonKind { primary, secondary, ghost }

/// Bouton principal WAMI (pleine largeur, 56 px).
///
/// iPhone : `CupertinoButton` (le bouton s'éclaircit à la pression).
/// Android : `FilledButton` / `OutlinedButton` (onde Material).
/// `onPressed == null` → désactivé ; [loading] affiche un indicateur adapté.
class WamiButton extends StatelessWidget {
  const WamiButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = WamiButtonKind.primary,
    this.loading = false,
    this.expand = true,
  });

  const WamiButton.secondary({super.key, required this.label, required this.onPressed, this.loading = false, this.expand = true})
      : kind = WamiButtonKind.secondary;

  const WamiButton.ghost({super.key, required this.label, required this.onPressed, this.loading = false, this.expand = true})
      : kind = WamiButtonKind.ghost;

  final String label;
  final VoidCallback? onPressed;
  final WamiButtonKind kind;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.wami;
    final enabled = onPressed != null && !loading;
    final fg = switch (kind) {
      WamiButtonKind.primary => Colors.white,
      WamiButtonKind.secondary => c.ink,
      WamiButtonKind.ghost => c.tint,
    };
    final child = loading
        ? SizedBox.square(dimension: 22, child: CircularProgressIndicator.adaptive(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation(fg)))
        : Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: fg));

    // Orange estompé pour l'état désactivé : plus lisible qu'une simple opacité.
    final disabledOrange = Color.alphaBlend(WamiColors.orange.withValues(alpha: 0.42), c.bg);

    Widget button;
    if (context.isCupertino) {
      final bg = switch (kind) {
        WamiButtonKind.primary => enabled ? WamiColors.orange : disabledOrange,
        WamiButtonKind.secondary => c.glassFill,
        WamiButtonKind.ghost => Colors.transparent,
      };
      button = SizedBox(
        height: 56,
        child: CupertinoButton(
          onPressed: enabled ? onPressed : null,
          color: bg,
          disabledColor: bg,
          borderRadius: BorderRadius.circular(28),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: child,
        ),
      );
    } else {
      final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
      button = switch (kind) {
        WamiButtonKind.primary => FilledButton(
            onPressed: enabled ? onPressed : null,
            style: FilledButton.styleFrom(
              backgroundColor: WamiColors.orange,
              disabledBackgroundColor: disabledOrange,
              minimumSize: const Size(0, 56),
              shape: shape,
            ),
            child: child,
          ),
        WamiButtonKind.secondary => OutlinedButton(
            onPressed: enabled ? onPressed : null,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56), shape: shape, side: BorderSide(color: c.line)),
            child: child,
          ),
        WamiButtonKind.ghost => TextButton(
            onPressed: enabled ? onPressed : null,
            style: TextButton.styleFrom(minimumSize: const Size(0, 48), shape: shape),
            child: child,
          ),
      };
    }

    final shadowed = kind == WamiButtonKind.primary && enabled
        ? DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [BoxShadow(color: WamiColors.orange.withValues(alpha: 0.32), blurRadius: 24, offset: const Offset(0, 10))],
            ),
            child: button,
          )
        : button;

    return expand ? SizedBox(width: double.infinity, child: shadowed) : shadowed;
  }
}

/// Lien texte (« Regarder d'abord, sans compte »).
class WamiTextLink extends StatelessWidget {
  const WamiTextLink({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.wami.tint);
    if (context.isCupertino) {
      return CupertinoButton(onPressed: onPressed, padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(label, style: style));
    }
    return TextButton(onPressed: onPressed, child: Text(label, style: style));
  }
}
