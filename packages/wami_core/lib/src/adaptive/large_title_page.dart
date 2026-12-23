import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/wami_palette.dart';
import '../theme/wami_colors.dart';
import 'bar_action.dart';

/// Page à grand titre qui se réduit au défilement (Découvrir, Carte, Sorties…).
///
/// - iPhone : `CupertinoSliverNavigationBar` translucide, rafraîchissement iOS.
/// - Android : `SliverAppBar.large` Material 3, `RefreshIndicator`.
///
/// [pinned] reste collé sous la barre (ex. puces d'envies). La hauteur de la
/// barre d'onglets flottante est déjà comprise dans `MediaQuery.padding.bottom`
/// (Scaffold `extendBody`) ; [bottomInset] ajoute un peu d'air en plus.
class WamiLargeTitlePage extends StatelessWidget {
  const WamiLargeTitlePage({
    super.key,
    required this.title,
    required this.slivers,
    this.subtitle,
    this.actions = const [],
    this.pinned,
    this.pinnedHeight = 52,
    this.onRefresh,
    this.controller,
    this.bottomInset = 24,
  });

  final String title;
  final Widget? subtitle;
  final List<WamiBarAction> actions;
  final List<Widget> slivers;
  final Widget? pinned;
  final double pinnedHeight;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.wami;
    final cupertino = context.isCupertino;

    final bar = cupertino
        ? CupertinoSliverNavigationBar(
            largeTitle: Text(title),
            backgroundColor: c.glass,
            border: Border(bottom: BorderSide(color: c.line, width: 0.5)),
            transitionBetweenRoutes: false,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final a in actions)
                  Padding(padding: const EdgeInsets.only(left: 8), child: WamiRoundButton(action: a, size: 36)),
              ],
            ),
          )
        : SliverAppBar.large(
            title: Text(title),
            backgroundColor: c.bg,
            surfaceTintColor: WamiColors.orange,
            scrolledUnderElevation: 3,
            actions: [for (final a in actions) WamiRoundButton(action: a), const SizedBox(width: 4)],
          );

    final content = <Widget>[
      bar,
      if (cupertino && onRefresh != null) CupertinoSliverRefreshControl(onRefresh: onRefresh),
      if (subtitle != null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: DefaultTextStyle.merge(style: const TextStyle(fontSize: 16).copyWith(color: c.tint, fontWeight: FontWeight.w600), child: subtitle!),
          ),
        ),
      if (pinned != null)
        SliverPersistentHeader(pinned: true, delegate: _PinnedDelegate(child: pinned!, height: pinnedHeight, background: c.bg)),
      ...slivers,
      SliverToBoxAdapter(child: SizedBox(height: bottomInset + MediaQuery.paddingOf(context).bottom)),
    ];

    final scroll = CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: content,
    );

    if (!cupertino && onRefresh != null) {
      return RefreshIndicator(onRefresh: onRefresh!, color: WamiColors.orange, edgeOffset: 120, child: scroll);
    }
    return scroll;
  }
}

class _PinnedDelegate extends SliverPersistentHeaderDelegate {
  _PinnedDelegate({required this.child, required this.height, required this.background});
  final Widget child;
  final double height;
  final Color background;

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ColoredBox(
      color: background,
      child: Align(alignment: Alignment.centerLeft, child: child),
    );
  }

  @override
  bool shouldRebuild(_PinnedDelegate old) => old.child != child || old.height != height || old.background != background;
}
