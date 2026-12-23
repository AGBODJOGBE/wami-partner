import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/photo_picker.dart';
import '../../../../shared/routes.dart';
import '../../domain/entities/mission.dart';
import '../bloc/missions_bloc.dart';

/// Remise d'une livraison avec le code du destinataire (et encaissement éventuel).
class HandoverPage extends StatefulWidget {
  const HandoverPage({super.key});

  @override
  State<HandoverPage> createState() => _HandoverPageState();
}

class _HandoverPageState extends State<HandoverPage> {
  String _code = '';
  String? _photoPath;
  PaymentMode _mode = PaymentMode.cash;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MissionsBloc, MissionsState>(
      listenWhen: (a, b) => (b.failure != null && a.failure != b.failure) || (a.receipt == null && b.receipt != null),
      listener: (context, s) {
        if (s.failure != null) showWamiMessage(context, s.failure!.message);
        if (s.receipt != null) context.pushReplacement(ProRoutes.summary);
      },
      builder: (context, s) {
        final o = s.active?.offer;
        if (o == null) return const Scaffold(body: WamiLoading());
        return WamiScreen(
          title: 'Remise',
          subtitle: o.dropoff.contactName ?? o.dropoff.label,
          glow: WamiColors.glowLivraison,
          body: Gap(
            children: [
              const Center(child: SectionLabel('Code de remise du destinataire')),
              CodeInput(length: 6, onChanged: (v) => setState(() => _code = v)),
              Text('Le destinataire a reçu ce code à 6 chiffres par SMS. Il prouve la livraison.',
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
              GlassGroup(children: [
                ListRow(
                  title: _photoPath != null ? 'Photo de remise prise' : 'Photo de remise',
                  subtitle: 'Obligatoire pour clore la livraison',
                  icon: _photoPath != null ? Icons.check_circle_rounded : Icons.photo_camera_outlined,
                  iconColor: _photoPath != null ? WamiColors.success : null,
                  onTap: () async {
                    final path = await PhotoPicker.camera();
                    if (path != null) setState(() => _photoPath = path);
                  },
                ),
              ]),
              if (o.cashToCollect > 0)
                GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      const Expanded(child: Text('Encaisser', style: TextStyle(fontWeight: FontWeight.w600))),
                      NumberText(Fmt.fcfa(o.cashToCollect), size: 20),
                    ]),
                    const SizedBox(height: 10),
                    WamiSegmented<PaymentMode>(
                      options: const [(PaymentMode.cash, 'Espèces'), (PaymentMode.mobileMoney, 'Mobile Money')],
                      value: _mode,
                      onChanged: (m) => setState(() => _mode = m),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _mode == PaymentMode.cash
                          ? 'La somme sera déduite de votre solde puis reversée à l’expéditeur.'
                          : 'Le destinataire paie sur son téléphone : rien à reverser.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5),
                    ),
                  ]),
                ),
            ],
          ),
          bottom: WamiPrimaryButton(
            label: 'Confirmer la remise',
            icon: Icons.check_rounded,
            loading: s.busy,
            onPressed: _code.length == 6 && _photoPath != null
                ? () => context.read<MissionsBloc>().add(
                      HandoverConfirmed(code: _code, collectedWith: _mode, photoPath: _photoPath),
                    )
                : null,
          ),
        );
      },
    );
  }
}

/// Fin de mission (v2) : montant, partage entre les présents d'une sortie de groupe,
/// encaissement des espèces confirmé personne par personne, note des passagers.
class MissionSummaryPage extends StatefulWidget {
  const MissionSummaryPage({super.key});

  @override
  State<MissionSummaryPage> createState() => _MissionSummaryPageState();
}

class _MissionSummaryPageState extends State<MissionSummaryPage> {
  int _stars = 5;

  /// Parts en espèces confirmées reçues (sortie de groupe payée en espèces).
  final _received = <String>{};
  bool _cashReceived = false;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<MissionsBloc>().state;
    final r = s.receipt;
    if (r == null) return const Scaffold(body: WamiLoading());
    final percent = (s.policy.commissionRate * 100).round();
    final t = Theme.of(context).textTheme;
    final cash = r.payment == PaymentMode.cash;
    final group = r.shares.isNotEmpty;
    final allCash = !cash || (group ? _received.length == r.shares.length : _cashReceived);
    return PopScope(
      canPop: false,
      child: WamiScreen(
        showBack: false,
        body: Gap(
          children: [
            Center(
              child: Column(children: [
                const SizedBox(height: 8),
                StatusPill(
                  child: Text(group
                      ? 'Course terminée · ${r.shares.length} présent(s)'
                      : (r.kind == MissionKind.ride ? 'Course terminée' : 'Livraison effectuée')),
                ),
                const SizedBox(height: 10),
                Text(Fmt.fcfa(r.total), style: WamiTypography.number(44, color: context.wami.ink)),
                Text('Votre gain net : ${Fmt.fcfa(r.net)}', style: t.bodyMedium?.copyWith(color: context.wami.inkMuted)),
              ]),
            ),
            if (group)
              GlassGroup(
                header: 'Partage entre les présents',
                children: [
                  for (final sh in r.shares)
                    ListRow(
                      leading: WamiAvatar(initials: sh.name.isEmpty ? '?' : sh.name.substring(0, 1), size: 38),
                      title: sh.name,
                      subtitle: 'Sa part · ${Fmt.fcfa(sh.amount)}${sh.organizer ? ' (arrondi compris)' : ''}',
                      trailing: cash
                          ? (_received.contains(sh.participantId)
                              ? WamiTag('Reçu ✓', tint: WamiColors.success)
                              : TextButton(
                                  onPressed: () => setState(() => _received.add(sh.participantId)),
                                  child: const Text('J’ai reçu'),
                                ))
                          : WamiTag(r.payment.label, tint: WamiColors.success),
                    ),
                ],
              ),
            if (!group && cash)
              GlassCard(
                color: WamiColors.accent.withValues(alpha: 0.12),
                child: Row(children: [
                  Expanded(child: Text('Encaissez ${Fmt.fcfa(r.total)} en espèces.', style: t.bodyMedium)),
                  if (_cashReceived)
                    WamiTag('Reçu ✓', tint: WamiColors.success)
                  else
                    TextButton(onPressed: () => setState(() => _cashReceived = true), child: const Text('J’ai reçu')),
                ]),
              ),
            GlassGroup(
              header: 'Détail',
              children: [
                InfoRow(r.kind.label, Fmt.fcfa(r.clientPrice)),
                if (r.waitingFee > 0) InfoRow('Attente facturée', Fmt.fcfa(r.waitingFee)),
                if (r.pauseFee > 0) InfoRow('Pause', Fmt.fcfa(r.pauseFee)),
                InfoRow('Commission WAMI · $percent %', '− ${Fmt.fcfa(r.commission)}', valueColor: context.wami.danger),
                InfoRow('Votre gain', Fmt.fcfa(r.net), strong: true, valueColor: context.wami.success),
              ],
            ),
            if (r.commissionDueFromPartner)
              Text('Espèces : la commission de ${Fmt.fcfa(r.commission)} est à reverser depuis votre portefeuille.', style: t.bodySmall),
            if (r.cashCollected > 0) GlassCard(child: Text('Encaissé pour l’expéditeur : ${Fmt.fcfa(r.cashCollected)}')),
            Text(group ? 'Notez les passagers' : 'Notez le client', style: t.titleMedium),
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: '$i étoile${i > 1 ? 's' : ''}',
                    iconSize: 38,
                    onPressed: () => setState(() => _stars = i),
                    icon: Icon(
                      i <= _stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i <= _stars ? WamiColors.accent : context.wami.border,
                    ),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => context.push(ProRoutes.reportPassenger),
                child: const Text('Signaler un passager'),
              ),
            ),
          ],
        ),
        bottom: WamiPrimaryButton(
          label: allCash ? 'Mission suivante' : 'Confirmez les espèces reçues',
          onPressed: allCash
              ? () {
                  context.read<MissionsBloc>().add(ReceiptClosed(stars: _stars));
                  context.go(ProRoutes.missions);
                }
              : null,
        ),
      ),
    );
  }
}
