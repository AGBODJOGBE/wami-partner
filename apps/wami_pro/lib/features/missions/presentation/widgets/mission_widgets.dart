import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:wami_core/wami_core.dart';

import '../../domain/entities/fare.dart';
import '../../domain/entities/mission.dart';

IconData kindIcon(MissionKind k) => switch (k) {
      MissionKind.ride => Icons.two_wheeler_rounded,
      MissionKind.parcel => Icons.inventory_2_outlined,
      MissionKind.meal => Icons.restaurant_rounded,
    };

String km(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

/// Étapes de la mission : départ → (rendez-vous d'une sortie de groupe) → arrivée.
class StopsCard extends StatelessWidget {
  const StopsCard({super.key, required this.offer});
  final MissionOffer offer;

  @override
  Widget build(BuildContext context) {
    final g = offer.group;
    final stops = <(int, String, String)>[
      (0, offer.pickup.label, 'à ${km(offer.distanceToPickupKm)} km de vous${offer.isGroup ? ' · organisatrice' : ''}'),
      if (g != null) (1, 'Rendez-vous : ${g.meetingPoint}', '${g.participants.length - 1} passager(s) attendu(s)'),
      (2, offer.dropoff.label, '${km(offer.tripKm)} km · ~${offer.tripMinutes} min'),
    ];
    return Column(
      children: [
        for (var i = 0; i < stops.length; i++) _StopRow(kind: stops[i].$1, title: stops[i].$2, sub: stops[i].$3, last: i == stops.length - 1),
      ],
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({required this.kind, required this.title, required this.sub, required this.last});

  /// 0 : départ, 1 : rendez-vous, 2 : arrivée.
  final int kind;
  final String title;
  final String sub;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = context.wami;
    final t = Theme.of(context).textTheme;
    final dot = Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: kind == 2 ? WamiColors.accent : p.surface,
        border: Border.all(color: kind == 0 ? p.ink : WamiColors.accent, width: 3),
      ),
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(children: [
            const SizedBox(height: 2),
            dot,
            if (!last) Expanded(child: Container(width: 2, color: p.border)),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text(sub, style: t.bodySmall),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Proposition de mission : gain net en grand, anneau de 30 s, étapes, Refuser / Accepter.
class OfferSheet extends StatelessWidget {
  const OfferSheet({
    super.key,
    required this.offer,
    required this.remaining,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final MissionOffer offer;
  final int remaining;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final g = offer.group;
    final badge = g != null
        ? 'Sortie de groupe · ${g.participants.length} passagers'
        : [offer.kind.label, if (offer.parcelSize != null) 'colis ${offer.parcelSize}', if (offer.fragile) 'fragile'].join(' · ');
    return Semantics(
      liveRegion: true,
      label: 'Nouvelle mission : $badge, gain net ${Fmt.fcfa(offer.netEarning)}',
      child: WamiSheet(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: g != null ? WamiColors.nuit : WamiColors.accent,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(g != null ? Icons.groups_rounded : kindIcon(offer.kind), size: 16, color: g != null ? Colors.white : WamiColors.nuit),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(badge,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: g != null ? Colors.white : WamiColors.nuit)),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    Text(Fmt.fcfa(offer.netEarning), style: WamiTypography.number(40, color: context.wami.ink)),
                    Text(
                      offer.kind == MissionKind.ride
                          ? 'Gain net · prix client ${Fmt.fcfa(offer.clientPrice)} · ${offer.payment.label.toLowerCase()}'
                          : 'Gain net · ${offer.payment.label.toLowerCase()}',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              CountdownRing(remaining: remaining, total: offer.acceptSeconds, size: 68),
            ],
          ),
          StopsCard(offer: offer),
          if (offer.cashToCollect > 0)
            GlassCard(
              child: Row(children: [
                Icon(Icons.payments_outlined, color: context.wami.orangeStrong),
                const SizedBox(width: 10),
                const Expanded(child: Text('À encaisser au destinataire')),
                NumberText(Fmt.fcfa(offer.cashToCollect), size: 15),
              ]),
            ),
          if (offer.customerRating > 0)
            Row(children: [
              RatingText(offer.customerRating, size: 13),
              const SizedBox(width: 6),
              Text(g != null ? 'Organisatrice · profil vérifié' : 'Client', style: t.bodySmall),
            ]),
          Row(children: [
            Expanded(child: WamiGhostButton(label: 'Refuser', onPressed: busy ? null : onDecline, height: 56)),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: WamiPrimaryButton(label: 'Accepter', loading: busy, onPressed: onAccept)),
          ]),
        ],
      ),
    );
  }
}

/// Compteur d'attente (identique à celui que voit le client).
class WaitingRing extends StatelessWidget {
  const WaitingRing({super.key, required this.waited, required this.policy});
  final int waited;
  final FarePolicy policy;

  @override
  Widget build(BuildContext context) {
    final fee = policy.waitingFee(waited);
    final free = policy.freeLeft(waited);
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(fee > 0 ? 'Attente payante · + ${Fmt.fcfa(fee)}' : 'Attente gratuite', style: t.bodySmall),
            Text(fee > 0 ? Fmt.clock(waited) : Fmt.clock(free), style: WamiTypography.number(52, color: context.wami.ink)),
            Text(
              fee > 0
                  ? '${Fmt.fcfa(policy.waitingRatePerMinute)}/min · le client voit le même compteur'
                  : 'Le client voit le même compteur',
              style: t.bodySmall,
            ),
          ]),
        ),
        SizedBox.square(
          dimension: 72,
          child: CustomPaint(
            painter: _WaitPainter(waited: waited, free: policy.freeWaitingSeconds, track: context.wami.glassFill, ink: context.wami.ink),
          ),
        ),
      ],
    );
  }
}

class _WaitPainter extends CustomPainter {
  _WaitPainter({required this.waited, required this.free, required this.track, required this.ink});
  final int waited;
  final int free;
  final Color track;
  final Color ink;
  static const _span = 600;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(5);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    const start = -math.pi / 2;
    final freeSweep = math.min(waited, free) / _span * math.pi * 2;
    canvas.drawArc(r, start, freeSweep, false, p..color = ink.withValues(alpha: 0.7));
    if (waited > free) {
      final paid = (math.min(waited, _span) - free) / _span * math.pi * 2;
      canvas.drawArc(r, start + freeSweep, paid, false, p..color = WamiColors.accent);
    }
  }

  @override
  bool shouldRepaint(_WaitPainter old) => old.waited != waited || old.ink != ink;
}

/// Bandeau de pause, visible aussi chez le client.
class PauseBanner extends StatelessWidget {
  const PauseBanner({super.key, required this.seconds, required this.policy});
  final int seconds;
  final FarePolicy policy;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      color: WamiColors.accent.withValues(alpha: 0.12),
      child: Row(children: [
        Icon(Icons.pause_circle_filled_rounded, color: context.wami.orangeStrong, size: 32),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Course en pause', style: Theme.of(context).textTheme.titleSmall),
            Text(
              policy.pauseBilled ? 'Le client est prévenu · ${Fmt.fcfa(policy.pauseRatePerMinute)}/min (à valider)' : 'Le client est prévenu',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ]),
        ),
        NumberText(Fmt.clock(seconds), size: 18),
      ]),
    );
  }
}

/// Contact du client (appel masqué, message), affiché avant le démarrage seulement.
class CustomerDock extends StatelessWidget {
  const CustomerDock({super.key, required this.name, required this.onMessage, required this.onCall, this.subtitle});
  final String name;
  final String? subtitle;
  final VoidCallback onMessage;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(children: [
      WamiAvatar(initials: Fmt.initials(name), size: 52),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: t.titleMedium, overflow: TextOverflow.ellipsis),
          if (subtitle != null) Text(subtitle!, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      ),
      WamiIconButton(icon: Icons.call_rounded, tooltip: 'Appeler (numéro masqué)', onPressed: onCall),
      const SizedBox(width: 8),
      WamiIconButton(icon: Icons.chat_bubble_outline_rounded, tooltip: 'Écrire à $name', onPressed: onMessage),
    ]);
  }
}

/// Bandeau de navigation (bleu nuit) : prochaine consigne et bouton d'ouverture dans l'app de navigation.
class NavBanner extends StatelessWidget {
  const NavBanner({super.key, required this.title, required this.subtitle, this.onOpenMaps, this.onCollapse});
  final String title;
  final String subtitle;
  final VoidCallback? onOpenMaps;
  final VoidCallback? onCollapse;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 10, 10),
      decoration: BoxDecoration(
        color: context.isDark ? const Color(0xFF22305A) : WamiColors.nuit,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 30, offset: Offset(0, 10))],
      ),
      child: Row(children: [
        IconButton(
          onPressed: onCollapse,
          tooltip: 'Réduire',
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 28),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 14)),
          ]),
        ),
        if (onOpenMaps != null)
          IconButton(
            onPressed: onOpenMaps,
            tooltip: 'Ouvrir dans l’app de navigation',
            style: IconButton.styleFrom(backgroundColor: const Color(0x24FFFFFF)),
            icon: const Icon(Icons.map_outlined, color: Colors.white),
          ),
      ]),
    );
  }
}
