import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/background_location_disclosure.dart';
import '../../../../shared/routes.dart';
import '../bloc/missions_bloc.dart';
import '../widgets/mission_widgets.dart';

/// Onglet Conduire (v2) : carte, état en ligne, indicateurs du jour et un seul
/// curseur qui fait passer en ligne (vers la droite) ou hors ligne (vers la gauche).
/// Une proposition arrive par-dessus, avec 30 s pour répondre.
class MissionsHomePage extends StatelessWidget {
  const MissionsHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<MissionsBloc>();
    return BlocConsumer<MissionsBloc, MissionsState>(
      listenWhen: (a, b) =>
          (b.failure != null && a.failure != b.failure) || (a.active == null && b.active != null) || (a.offer == null && b.offer != null),
      listener: (context, s) {
        if (s.failure != null) showWamiMessage(context, s.failure!.message);
        if (s.offer != null && s.active == null) WamiHaptics.success(context);
        if (s.active != null) context.push(ProRoutes.mission);
      },
      builder: (context, s) {
        if (s.day == null) {
          return Scaffold(
            body: s.status == LoadStatus.failure
                ? WamiErrorView(failure: s.failure ?? const UnexpectedFailure(), onRetry: () => bloc.add(const MissionsStarted()))
                : const WamiLoading(),
          );
        }
        final day = s.day!;
        final since = day.onlineSince;
        final t = Theme.of(context).textTheme;
        return Scaffold(
          body: Stack(
            children: [
              const Positioned.fill(child: RouteMapView(showRoute: false)),
              if (s.offer != null) Positioned.fill(child: ColoredBox(color: Colors.black.withValues(alpha: 0.35))),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        StatusPill(
                          live: day.online,
                          child: Text(day.blocked
                              ? 'Mise hors ligne'
                              : day.online
                                  ? 'En ligne${since == null ? '' : ' · ${Fmt.duration(s.now.difference(since).inMinutes)}'}'
                                  : 'Hors ligne'),
                        ),
                        const Spacer(),
                        WamiIconButton(
                          icon: Icons.notifications_none_rounded,
                          tooltip: 'Notifications',
                          onPressed: () => context.push(ProRoutes.notifications),
                        ),
                        const SizedBox(width: 8),
                        WamiIconButton(icon: Icons.person_outline_rounded, tooltip: 'Mon compte', onPressed: () => context.go(ProRoutes.account)),
                      ]),
                      if (day.online && day.hotZone != null) ...[
                        const SizedBox(height: 10),
                        StatusPill(
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.local_fire_department_rounded, size: 16, color: context.wami.orangeStrong),
                            const SizedBox(width: 6),
                            Text('Forte demande · ${day.hotZone}'),
                          ]),
                        ),
                      ],
                      if (s.active != null) ...[
                        const SizedBox(height: 10),
                        StatusPill(
                          onTap: () => context.push(ProRoutes.mission),
                          child: Text('Mission en cours · ${s.active!.offer.kind.label} — reprendre'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 86),
                  child: s.offer != null
                      ? OfferSheet(
                          offer: s.offer!,
                          remaining: s.offerRemaining,
                          busy: s.busy,
                          onAccept: () => bloc.add(const OfferAccepted()),
                          onDecline: () => bloc.add(const OfferDeclined()),
                        )
                      : WamiSheet(
                          children: [
                            Row(children: [
                              Expanded(
                                child: Text(
                                  day.blocked
                                      ? 'Un point à régler pour reprendre'
                                      : day.online
                                          ? 'Recherche de missions…'
                                          : 'Vous êtes hors ligne',
                                  style: t.titleLarge,
                                ),
                              ),
                            ]),
                            KpiRow(children: [
                              KpiTile(value: Fmt.fcfa(day.earnings), label: 'Aujourd’hui'),
                              KpiTile(value: '${day.missions}', label: 'Missions'),
                              day.online
                                  ? KpiTile(value: '${(day.acceptanceRate * 100).round()} %', label: 'Acceptées')
                                  : KpiTile(value: day.rating.toStringAsFixed(1).replaceAll('.', ','), label: 'Note'),
                            ]),
                            if (day.blocked) _BlockedCard(reason: day.blockedReason!),
                            if (day.online && s.active == null)
                              Center(
                                child: TextButton.icon(
                                  onPressed: () => context.push(ProRoutes.directRide),
                                  icon: const Icon(Icons.hail_rounded),
                                  label: const Text('Prendre un client dans la rue'),
                                ),
                              ),
                            if (day.online)
                              WamiSlideToConfirm(
                                key: const ValueKey('offline'),
                                label: 'Glisser pour passer hors ligne',
                                reversed: true,
                                color: WamiColors.successDeep,
                                foreground: Colors.white,
                                loading: s.busy,
                                onConfirmed: () => bloc.add(const OnlineToggled()),
                              )
                            else
                              WamiSlideToConfirm(
                                key: const ValueKey('online'),
                                label: 'Glisser pour passer en ligne',
                                loading: s.busy,
                                onConfirmed: day.blocked
                                    ? null
                                    : () async {
                                        await BackgroundLocationDisclosure.show(context);
                                        if (context.mounted) bloc.add(const OnlineToggled());
                                      },
                              ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Mise hors ligne imposée : la raison et les deux façons de la lever.
class _BlockedCard extends StatelessWidget {
  const _BlockedCard({required this.reason});
  final String reason;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      color: context.wami.danger.withValues(alpha: 0.1),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.error_outline_rounded, color: context.wami.danger),
          const SizedBox(width: 10),
          Expanded(child: Text(reason, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: WamiGhostButton(label: 'Régler', icon: Icons.account_balance_wallet_outlined, onPressed: () => context.go(ProRoutes.wallet))),
          const SizedBox(width: 10),
          Expanded(child: WamiGhostButton(label: 'Documents', icon: Icons.description_outlined, onPressed: () => context.push(ProRoutes.accountDocuments))),
        ]),
      ]),
    );
  }
}
