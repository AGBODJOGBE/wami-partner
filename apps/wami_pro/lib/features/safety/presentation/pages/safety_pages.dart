import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/contact.dart';
import '../cubit/safety_cubit.dart';

/// Urgence (RG-60) : l'alerte part dès l'ouverture, la position est partagée avec
/// l'équipe Opérations, et les numéros de secours du Bénin sont à un toucher.
class UrgencyPage extends StatefulWidget {
  const UrgencyPage({super.key, this.missionId, this.supportPhone = '+22900000000'});
  final String? missionId;

  /// Numéro de l'équipe Opérations (à fixer).
  final String supportPhone;

  @override
  State<UrgencyPage> createState() => _UrgencyPageState();
}

class _UrgencyPageState extends State<UrgencyPage> {
  @override
  void initState() {
    super.initState();
    context.read<SafetyCubit>().sos(widget.missionId);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocBuilder<SafetyCubit, SafetyState>(
      builder: (context, s) {
        final danger = context.wami.danger;
        return WamiScreen(
          title: 'Urgence',
          body: Gap(children: [
            Center(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: WamiColors.danger,
                  boxShadow: [
                    BoxShadow(color: WamiColors.danger.withValues(alpha: 0.18), spreadRadius: 14),
                    BoxShadow(color: WamiColors.danger.withValues(alpha: 0.08), spreadRadius: 28),
                  ],
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (s.busy)
                    const SizedBox.square(dimension: 36, child: CircularProgressIndicator(color: Colors.white))
                  else
                    Icon(s.failure == null ? Icons.sos_rounded : Icons.error_outline_rounded, color: Colors.white, size: 44),
                  const SizedBox(height: 6),
                  Text(
                    s.busy ? 'Envoi…' : (s.failure == null ? 'Alerte envoyée' : 'Échec de l’envoi'),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ]),
              ),
            ),
            Text(
              s.failure == null
                  ? 'L’équipe Opérations WAMI voit votre position en direct et vous rappelle.'
                  : '${s.failure!.message} Appelez directement les secours ou l’équipe WAMI.',
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(color: context.wami.inkMuted),
            ),
            if (s.failure != null)
              WamiGhostButton(label: 'Renvoyer l’alerte', color: danger, onPressed: () => context.read<SafetyCubit>().sos(widget.missionId)),
            GlassGroup(children: [
              ListRow(title: 'Position partagée', subtitle: 'Avec l’équipe, jusqu’à la fin de la course', icon: Icons.my_location_rounded, trailing: WamiTag('Actif', tint: WamiColors.success)),
              ListRow(title: 'Appeler l’équipe WAMI', subtitle: '24 h sur 24', icon: Icons.support_agent_rounded, onTap: () => Contact.call(context, widget.supportPhone)),
            ]),
            GlassGroup(
              header: 'Secours',
              children: [
                ListRow(title: '117 · Police', icon: Icons.local_police_outlined, iconColor: danger, onTap: () => Contact.call(context, '117')),
                ListRow(title: '118 · Sapeurs-pompiers', icon: Icons.local_fire_department_outlined, iconColor: danger, onTap: () => Contact.call(context, '118')),
                ListRow(title: '112 · SAMU', icon: Icons.medical_services_outlined, iconColor: danger, onTap: () => Contact.call(context, '112')),
              ],
            ),
          ]),
          bottom: WamiGhostButton(label: 'Je suis en sécurité', height: 56, onPressed: () => context.pop()),
        );
      },
    );
  }
}

/// Signaler un passager après une course (anonyme pour lui ; réponse de l'équipe sous 24 h).
class ReportPassengerPage extends StatefulWidget {
  const ReportPassengerPage({super.key, this.missionId});
  final String? missionId;

  @override
  State<ReportPassengerPage> createState() => _ReportPassengerPageState();
}

class _ReportPassengerPageState extends State<ReportPassengerPage> {
  static const _reasons = ['Comportement agressif', 'Dégâts au véhicule', 'Refus de payer', 'Passager en état d’ivresse', 'Autre'];
  final _picked = <String>{};
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<SafetyCubit, SafetyState>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        if (s.sent) {
          return WamiScreen(
            showBack: false,
            body: const WamiSuccessView(
              positive: true,
              icon: Icons.check_rounded,
              title: 'Signalement envoyé',
              message: 'L’équipe vous répond sous 24 h. Suivi dans Compte › Aide.',
            ),
            bottom: WamiPrimaryButton(label: 'Fermer', onPressed: () => context.pop()),
          );
        }
        return WamiScreen(
          title: 'Signaler un passager',
          body: Gap(children: [
            Text('Que s’est-il passé ?', style: t.titleMedium),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final r in _reasons)
                WamiChip(
                  label: r,
                  selected: _picked.contains(r),
                  onTap: () => setState(() => _picked.contains(r) ? _picked.remove(r) : _picked.add(r)),
                ),
            ]),
            WamiTextField(hint: 'Décrivez les faits (facultatif)', controller: _comment, maxLines: 4),
            Row(children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: context.wami.inkMuted),
              const SizedBox(width: 6),
              Expanded(child: Text('Le passager ne sait pas qui l’a signalé.', style: t.bodySmall)),
            ]),
          ]),
          bottom: WamiPrimaryButton(
            label: 'Envoyer le signalement',
            loading: s.busy,
            onPressed: _picked.isEmpty
                ? null
                : () => context.read<SafetyCubit>().report(missionId: widget.missionId, reasons: _picked.toList(), comment: _comment.text),
          ),
        );
      },
    );
  }
}
