import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../error/failures.dart';
import '../theme/wami_colors.dart';
import '../theme/wami_palette.dart';
import '../theme/wami_tokens.dart';
import 'wami_background.dart';
import 'wami_buttons.dart';

/// Écran standard WAMI : fond futuriste, en-tête (retour + titre), contenu,
/// et zone d'action fixe en bas (bouton principal).
class WamiScreen extends StatelessWidget {
  /// Route de repli quand il n'y a rien à dépiler (à fixer au démarrage de chaque app).
  static String homeRoute = '/home';

  const WamiScreen({
    super.key,
    required this.body,
    this.title,
    this.subtitle,
    this.onBack,
    this.showBack = true,
    this.actions = const [],
    this.bottom,
    this.glow = WamiColors.glowMobilite,
    this.scrollable = true,
    this.padding = const EdgeInsets.fromLTRB(WamiSpace.s4, 8, WamiSpace.s4, 16),
  });

  final Widget body;
  final String? title;
  final String? subtitle;
  final VoidCallback? onBack;
  final bool showBack;
  final List<Widget> actions;
  final Widget? bottom;
  final Color glow;
  final bool scrollable;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // En-tête v2 : avec retour, titre centré (17 px) ; sans retour, grand titre à gauche (34 px).
    final back = showBack
        ? WamiIconButton(
            icon: context.isCupertino ? Icons.arrow_back_ios_new_rounded : Icons.arrow_back_rounded,
            tooltip: 'Retour',
            onPressed: onBack ?? () => context.canPop() ? context.pop() : context.go(homeRoute),
          )
        : null;
    final Widget header;
    if (showBack) {
      header = Padding(
        padding: const EdgeInsets.fromLTRB(WamiSpace.s4, 8, WamiSpace.s4, 6),
        child: Row(
          children: [
            back!,
            const SizedBox(width: 8),
            Expanded(
              child: title == null
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        Text(title!, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                        if (subtitle != null)
                          Text(subtitle!, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                      ],
                    ),
            ),
            const SizedBox(width: 8),
            if (actions.isEmpty) const SizedBox(width: 44) else Row(mainAxisSize: MainAxisSize.min, children: actions),
          ],
        ),
      );
    } else {
      header = Padding(
        padding: const EdgeInsets.fromLTRB(WamiSpace.s4, 8, WamiSpace.s4, 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: title == null
                  ? const SizedBox(height: 44)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title!, style: t.displayMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                        if (subtitle != null) Text(subtitle!, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
            ),
            ...actions,
          ],
        ),
      );
    }

    final content = Padding(padding: padding, child: body);

    return Scaffold(
      backgroundColor: context.wami.surface,
      body: WamiBackground(
        glow: glow,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              header,
              Expanded(child: scrollable ? SingleChildScrollView(child: content) : content),
              if (bottom != null)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(WamiSpace.s4, 4, WamiSpace.s4, 16),
                    child: bottom,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Colonne avec espacement régulier entre les enfants.
class Gap extends StatelessWidget {
  const Gap({super.key, required this.children, this.gap = 14, this.crossAxisAlignment = CrossAxisAlignment.stretch});
  final List<Widget> children;
  final double gap;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final out = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) out.add(SizedBox(height: gap));
      out.add(children[i]);
    }
    return Column(crossAxisAlignment: crossAxisAlignment, mainAxisSize: MainAxisSize.min, children: out);
  }
}

/// Chargement plein écran.
class WamiLoading extends StatelessWidget {
  const WamiLoading({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(strokeWidth: 2.6, color: WamiColors.orange),
          ),
          if (label != null) ...[
            const SizedBox(height: 12),
            Text(label!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// Erreur avec bouton « Réessayer ».
class WamiErrorView extends StatelessWidget {
  const WamiErrorView({super.key, required this.failure, this.onRetry});
  final Failure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(WamiSpace.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 36, color: context.wami.danger),
            const SizedBox(height: 12),
            Text(failure.message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              WamiGhostButton(label: 'Réessayer', icon: Icons.refresh_rounded, onPressed: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}

void showWamiMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Écran de réussite (réservation, transfert, recharge…).
class WamiSuccessView extends StatelessWidget {
  const WamiSuccessView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.children = const [],
    this.positive = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> children;

  /// `true` : vert (livré, envoyé). `false` : orange (réservé, payé).
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final color = positive ? context.wami.success : WamiColors.orange;
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        const SizedBox(height: 40),
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.16)),
          child: Icon(icon, color: color, size: 46),
        ),
        const SizedBox(height: 22),
        Text(title, style: t.displaySmall, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(message, style: t.bodyMedium?.copyWith(color: context.wami.inkMuted), textAlign: TextAlign.center),
        const SizedBox(height: 22),
        ...children,
      ],
    );
  }
}
