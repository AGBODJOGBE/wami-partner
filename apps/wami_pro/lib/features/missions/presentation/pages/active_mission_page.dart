import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/contact.dart';
import '../../../../shared/dialogs.dart';
import '../../../../shared/photo_picker.dart';
import '../../../../shared/routes.dart';
import '../../domain/entities/fare.dart';
import '../../domain/entities/mission.dart';
import '../bloc/missions_bloc.dart';
import '../widgets/mission_widgets.dart';

/// Mission en cours (v2). Carte plein écran, bandeau de navigation, panneau du bas qui change
/// selon l'étape. Les actions qui engagent se font au curseur à glisser.
///
/// Course : vers le client → sur place (attente) → [sortie de groupe : pointage] → en course → fin.
/// Livraison : vers le retrait → collecte (photo) → vers le destinataire → remise (code + photo).
class ActiveMissionPage extends StatelessWidget {
  const ActiveMissionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MissionsBloc, MissionsState>(
      listenWhen: (a, b) =>
          (b.failure != null && a.failure != b.failure) ||
          (a.receipt == null && b.receipt != null) ||
          (a.active != null && b.active == null && b.receipt == null),
      listener: (context, s) {
        if (s.failure != null) showWamiMessage(context, s.failure!.message);
        // Mission annulée, client absent ou colis rendu : retour à l'accueil.
        if (s.active == null && s.receipt == null && context.canPop()) context.pop();
        // Seul l'écran visible navigue (la page de remise peut être au-dessus).
        if (s.receipt != null && (ModalRoute.of(context)?.isCurrent ?? true)) context.pushReplacement(ProRoutes.summary);
      },
      builder: (context, s) {
        final m = s.active;
        if (m == null) return const Scaffold(body: WamiLoading());
        final onTrip = m.stage == MissionStage.inProgress || m.stage == MissionStage.paused;
        final (title, subtitle) = _headline(m);
        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(child: RouteMapView(progress: onTrip ? m.progress(s.now) : null)),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: NavBanner(
                    title: title,
                    subtitle: subtitle,
                    onCollapse: () => context.pop(),
                    onOpenMaps: () => showWamiMessage(context, 'Ouverture dans l’app de navigation : à brancher'),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: WamiSheet(key: ValueKey('${m.stage}-${m.presentIds != null}'), children: _panel(context, s, m)),
              ),
            ],
          ),
        );
      },
    );
  }

  (String, String) _headline(ActiveMission m) {
    final o = m.offer;
    final g = o.group;
    return switch (m.stage) {
      MissionStage.toPickup => ('Vers ${o.pickup.label}', [o.pickup.address, if (o.pickup.note != null) '« ${o.pickup.note} »'].where((e) => e.isNotEmpty).join(' · ')),
      MissionStage.atPickup when g != null && m.presentIds == null => ('Rendez-vous', g.meetingPoint),
      MissionStage.atPickup => (o.kind.isDelivery ? 'Collecte' : 'Sur place', o.kind.isDelivery ? o.pickup.label : 'Attente du client'),
      MissionStage.inProgress => ('Vers ${o.dropoff.label}', '${km(o.tripKm)} km · ~${o.tripMinutes} min'),
      MissionStage.paused => ('Course en pause', o.dropoff.label),
      MissionStage.completed => ('Terminé', ''),
      MissionStage.cancelled => ('Annulée', ''),
      MissionStage.failed => ('Livraison échouée', o.pickup.label),
      MissionStage.returning => ('Retour du colis', o.pickup.label),
    };
  }

  List<Widget> _panel(BuildContext context, MissionsState s, ActiveMission m) {
    final bloc = context.read<MissionsBloc>();
    final dest = s.destinationChange;
    final banner = <Widget>[
      if (dest != null)
        GlassCard(
          color: WamiColors.accent.withValues(alpha: 0.12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Le client veut changer de destination', style: Theme.of(context).textTheme.titleSmall),
            Text(dest.address, style: Theme.of(context).textTheme.bodyMedium),
            Text('Répondez dans ${dest.expiresInSeconds} s. Le prix sera recalculé.', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: WamiGhostButton(label: 'Refuser', onPressed: () => bloc.add(const DestinationAnswered(accept: false)))),
              const SizedBox(width: 10),
              Expanded(child: WamiPrimaryButton(label: 'Accepter', onPressed: () => bloc.add(const DestinationAnswered(accept: true)))),
            ]),
          ]),
        ),
    ];
    return [...banner, ..._stagePanel(context, s, m, bloc, m.offer)];
  }

  Future<void> _cancel(BuildContext context, ActiveMission m) async {
    final reason = await askReason(
      context,
      title: 'Annuler la mission ?',
      hint: 'Motif (facultatif)',
      confirmLabel: 'Annuler la mission',
      suggestions: m.offer.kind.isDelivery
          ? const ['Colis introuvable', 'Problème de véhicule']
          : const ['Le client m’a demandé d’annuler', 'Trop de passagers ou de bagages', 'Problème de véhicule', 'Je ne me sens pas en sécurité'],
    );
    if (reason != null && context.mounted) context.read<MissionsBloc>().add(CancelRequested(reason));
  }

  Future<void> _fail(BuildContext context) async {
    final reason = await askReason(
      context,
      title: 'Signaler un échec',
      hint: 'Que s’est-il passé ?',
      confirmLabel: 'Signaler',
      suggestions: const ['Expéditeur absent', 'Colis non prêt', 'Adresse introuvable', 'Destinataire absent', 'Refus du colis'],
      required: true,
    );
    if (reason != null && context.mounted) context.read<MissionsBloc>().add(FailureReported(reason));
  }

  List<Widget> _stagePanel(BuildContext context, MissionsState s, ActiveMission m, MissionsBloc bloc, MissionOffer o) {
    final t = Theme.of(context).textTheme;
    switch (m.stage) {
      case MissionStage.toPickup:
        return [
          CustomerDock(
            name: o.pickup.contactName ?? o.customerName,
            subtitle: '${km(o.distanceToPickupKm)} km · ${o.pickup.label}',
            onMessage: () => context.push(ProRoutes.chat),
            onCall: () => Contact.call(context, o.pickup.contactPhone),
          ),
          if (o.group != null)
            GlassCard(
              child: Row(children: [
                const Icon(Icons.groups_rounded),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sortie de groupe : ensuite, rendez-vous à ${o.group!.meetingPoint} pour ${o.group!.participants.length - 1} passager(s).',
                    style: t.bodySmall?.copyWith(color: context.wami.ink),
                  ),
                ),
              ]),
            ),
          WamiSlideToConfirm(
            label: switch (o.kind) {
              MissionKind.ride => 'Je suis arrivé',
              MissionKind.parcel => 'Je suis au point de collecte',
              MissionKind.meal => 'Je suis au restaurant',
            },
            loading: s.busy,
            onConfirmed: () => bloc.add(const ArrivedPressed()),
          ),
          Center(
            child: TextButton(
              onPressed: s.busy ? null : () => _cancel(context, m),
              child: Text('Annuler la mission', style: TextStyle(color: context.wami.inkMuted)),
            ),
          ),
        ];

      case MissionStage.atPickup:
        if (o.kind.isDelivery) {
          return [
            _PickupPanel(mission: m, busy: s.busy),
            Center(child: TextButton(onPressed: s.busy ? null : () => _fail(context), child: const Text('Signaler un problème à la collecte'))),
          ];
        }
        if (o.group != null && m.presentIds == null) {
          return [_BoardingPanel(mission: m, busy: s.busy, waited: m.waitedSeconds(s.now))];
        }
        return [
          _RideStartPanel(mission: m, waited: m.waitedSeconds(s.now), policy: s.policy, busy: s.busy),
        ];

      case MissionStage.inProgress:
      case MissionStage.paused:
        final fare = s.liveFare;
        final present = m.present;
        return [
          if (m.stage == MissionStage.paused) PauseBanner(seconds: m.pausedSeconds(s.now), policy: s.policy),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Vers ${o.dropoff.label}', style: t.titleLarge),
                Text(
                  '${(o.tripMinutes * (1 - m.progress(s.now))).ceil()} min restantes'
                  '${fare != null && o.kind == MissionKind.ride ? ' · ${Fmt.fcfa(fare.total)} en cours' : ''}',
                  style: t.bodySmall,
                ),
              ]),
            ),
            if (present.isNotEmpty)
              Row(mainAxisSize: MainAxisSize.min, children: [
                for (final p in present.take(4))
                  Padding(padding: const EdgeInsets.only(left: 4), child: WamiAvatar(initials: p.initials, size: 32)),
              ]),
          ]),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: m.progress(s.now),
              minHeight: 8,
              color: WamiColors.accent,
              backgroundColor: context.wami.glassFill,
            ),
          ),
          if (o.kind == MissionKind.ride) ...[
            Row(children: [
              Expanded(
                child: WamiGhostButton(
                  label: m.stage == MissionStage.paused ? 'Reprendre' : 'Pause',
                  icon: m.stage == MissionStage.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  onPressed: s.busy ? null : () => bloc.add(const PauseToggled()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: WamiGhostButton(
                  label: 'Urgence',
                  icon: Icons.sos_rounded,
                  color: context.wami.danger,
                  onPressed: () => context.push(ProRoutes.urgency),
                ),
              ),
            ]),
            WamiSlideToConfirm(
              label: 'Terminer la course',
              color: context.isDark ? const Color(0xFF2B3B63) : WamiColors.nuit,
              foreground: Colors.white,
              loading: s.busy,
              onConfirmed: () => bloc.add(const CompleteRequested()),
            ),
          ] else ...[
            CustomerDock(
              name: o.dropoff.contactName ?? 'Destinataire',
              subtitle: [o.dropoff.label, if (o.dropoff.note != null) '« ${o.dropoff.note} »'].join(' · '),
              onMessage: () => context.push(ProRoutes.chat),
              onCall: () => Contact.call(context, o.dropoff.contactPhone),
            ),
            WamiSlideToConfirm(label: 'Je suis arrivé', onConfirmed: () => context.push(ProRoutes.handover)),
            Center(child: TextButton(onPressed: s.busy ? null : () => _fail(context), child: const Text('Destinataire absent ou remise impossible'))),
          ],
        ];

      case MissionStage.failed:
        return [
          Text('Livraison échouée', style: t.titleLarge),
          Text(
            m.canReturn
                ? 'Rapportez le colis à l’expéditeur (aller et retour payés), ou annulez la mission.'
                : 'Le colis n’a pas été collecté : annulez la mission.',
            style: t.bodySmall,
          ),
          if (m.canReturn) WamiSlideToConfirm(label: 'Rapporter le colis', loading: s.busy, onConfirmed: () => bloc.add(const ReturnStarted())),
          WamiGhostButton(label: 'Annuler la mission', onPressed: s.busy ? null : () => _cancel(context, m)),
        ];

      case MissionStage.returning:
        return [
          Text('Retour du colis', style: t.titleLarge),
          Text('Rendez le colis à ${o.pickup.contactName ?? 'l’expéditeur'}, puis confirmez.', style: t.bodySmall),
          WamiSlideToConfirm(label: 'Colis rendu', loading: s.busy, onConfirmed: () => bloc.add(const ReturnCompleted())),
        ];

      case MissionStage.completed:
      case MissionStage.cancelled:
        return const [SizedBox(height: 120, child: WamiLoading())];
    }
  }
}

/// Course classique (ou sortie de groupe après le pointage) : compteur d'attente puis départ.
class _RideStartPanel extends StatelessWidget {
  const _RideStartPanel({required this.mission, required this.waited, required this.policy, required this.busy});
  final ActiveMission mission;
  final int waited;
  final FarePolicy policy;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final o = mission.offer;
    final present = mission.present;
    final bloc = context.read<MissionsBloc>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (present.isEmpty) ...[
          WaitingRing(waited: waited, policy: policy),
          const SizedBox(height: 12),
          CustomerDock(
            name: o.customerName,
            subtitle: o.pickup.note == null ? o.pickup.label : '« ${o.pickup.note} »',
            onMessage: () => context.push(ProRoutes.chat),
            onCall: () => Contact.call(context, o.pickup.contactPhone),
          ),
        ] else
          GlassCard(
            child: Row(children: [
              const Icon(Icons.how_to_reg_rounded),
              const SizedBox(width: 10),
              Expanded(child: Text('${present.length} à bord : ${present.map((p) => p.firstName).join(', ')}')),
            ]),
          ),
        const SizedBox(height: 12),
        WamiSlideToConfirm(
          label: present.isEmpty ? 'Client à bord · démarrer' : 'Démarrer · ${present.length} à bord',
          loading: busy,
          onConfirmed: () => bloc.add(const StartRequested()),
        ),
        if (present.isEmpty && waited >= policy.noShowCancelSeconds)
          Center(
            child: TextButton(
              onPressed: busy ? null : () => bloc.add(const NoShowRequested()),
              child: const Text('Client absent : annuler avec frais'),
            ),
          ),
      ],
    );
  }
}

/// Sortie de groupe : le chauffeur pointe chaque participant attendu (présent ou absent).
/// Le prix est divisé entre les présents ; un absent ne paie rien.
class _BoardingPanel extends StatefulWidget {
  const _BoardingPanel({required this.mission, required this.busy, required this.waited});
  final ActiveMission mission;
  final bool busy;
  final int waited;

  @override
  State<_BoardingPanel> createState() => _BoardingPanelState();
}

class _BoardingPanelState extends State<_BoardingPanel> {
  late final Map<String, bool?> _marks = {
    for (final p in widget.mission.offer.group!.participants) p.id: p.organizer ? true : null,
  };

  @override
  Widget build(BuildContext context) {
    final g = widget.mission.offer.group!;
    final t = Theme.of(context).textTheme;
    final present = _marks.entries.where((e) => e.value == true).map((e) => e.key).toSet();
    final ready = _marks.values.every((v) => v != null);
    final share = present.isEmpty ? 0 : (widget.mission.offer.clientPrice ~/ present.length) ~/ 50 * 50;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(child: Text('Qui monte ?', style: t.titleLarge)),
          StatusPill(child: Text(Fmt.clock(widget.waited))),
        ]),
        Text(
          'Le prix est divisé entre les présents ; un absent ne paie rien.'
          '${present.isEmpty ? '' : ' Part estimée : ${Fmt.fcfa(share)}.'}',
          style: t.bodySmall,
        ),
        const SizedBox(height: 10),
        for (final p in g.participants)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(children: [
                WamiAvatar(initials: p.initials, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.firstName, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                    if (p.note != null) Text(p.note!, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                _PresenceToggle(
                  value: _marks[p.id],
                  onChanged: (v) {
                    WamiHaptics.tap(context);
                    setState(() => _marks[p.id] = v);
                  },
                ),
              ]),
            ),
          ),
        WamiSlideToConfirm(
          label: ready ? 'Valider · ${present.length} présent(s)' : 'Pointez chaque passager',
          loading: widget.busy,
          onConfirmed: ready && present.isNotEmpty ? () => context.read<MissionsBloc>().add(BoardingConfirmed(present)) : null,
        ),
        if (ready && present.isEmpty)
          Center(
            child: TextButton(
              onPressed: () => context.read<MissionsBloc>().add(const NoShowRequested()),
              child: const Text('Personne n’est venu : annuler avec frais'),
            ),
          ),
      ],
    );
  }
}

/// Présent / Absent, sans choix par défaut (le chauffeur doit pointer chacun).
class _PresenceToggle extends StatelessWidget {
  const _PresenceToggle({required this.value, required this.onChanged});
  final bool? value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.wami;
    Widget option(bool v, String label) {
      final on = value == v;
      return Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          onTap: () => onChanged(v),
          child: AnimatedContainer(
            duration: WamiMotion.fast,
            width: 80,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: on ? (v ? WamiColors.success : p.card) : Colors.transparent,
              boxShadow: on && !v ? [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 4)] : null,
            ),
            child: Text(
              label,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: on && v ? Colors.white : (on ? p.inkMuted : p.ink)),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: p.glassFill, borderRadius: BorderRadius.circular(14)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [option(true, 'Présent'), option(false, 'Absent')]),
    );
  }
}

/// Livraison : liste de contrôle et photo à la collecte.
class _PickupPanel extends StatefulWidget {
  const _PickupPanel({required this.mission, required this.busy});
  final ActiveMission mission;
  final bool busy;

  @override
  State<_PickupPanel> createState() => _PickupPanelState();
}

class _PickupPanelState extends State<_PickupPanel> {
  final _checked = <String>{};
  String? _photoPath;

  @override
  Widget build(BuildContext context) {
    final o = widget.mission.offer;
    final items = PickupChecklist.itemsFor(o);
    final needPhoto = PickupChecklist.photoRequired(o);
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(o.kind == MissionKind.meal ? 'Commande ${o.orderNumber ?? ''}' : 'Collecte du colis', style: t.titleLarge),
        if (o.items.isNotEmpty) ...[
          const SizedBox(height: 8),
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final it in o.items) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(it)),
              Text('Payé en ligne : rien à encaisser', style: t.bodySmall),
            ]),
          ),
        ],
        const SizedBox(height: 10),
        GlassGroup(children: [
          for (final it in items)
            WamiCheckRow(
              value: _checked.contains(it),
              onChanged: (v) => setState(() => v ? _checked.add(it) : _checked.remove(it)),
              child: Text(it),
            ),
          if (needPhoto)
            ListRow(
              title: _photoPath != null ? 'Photo prise' : 'Photo du colis',
              subtitle: 'Protège le livreur et l’expéditeur en cas de litige',
              icon: _photoPath != null ? Icons.check_circle_rounded : Icons.photo_camera_outlined,
              iconColor: _photoPath != null ? WamiColors.success : null,
              onTap: () async {
                final path = await PhotoPicker.camera();
                if (path != null) setState(() => _photoPath = path);
              },
            ),
        ]),
        const SizedBox(height: 12),
        WamiSlideToConfirm(
          label: o.kind == MissionKind.meal ? 'Repas récupéré' : 'Colis récupéré',
          loading: widget.busy,
          onConfirmed: () => context.read<MissionsBloc>().add(
                PickupConfirmed(checked: {..._checked}, photoTaken: _photoPath != null, photoPath: _photoPath),
              ),
        ),
      ],
    );
  }
}
