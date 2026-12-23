import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/routes.dart';
import '../../domain/entities/partner.dart';
import '../cubit/onboarding_cubit.dart';

/// Compte › Documents (v2) : état de chaque pièce et mise à jour par photo.
/// Une pièce expirée met le compte hors ligne automatiquement (rappel 15 jours avant, à valider).
class DocumentsRenewalPage extends StatefulWidget {
  const DocumentsRenewalPage({super.key});

  @override
  State<DocumentsRenewalPage> createState() => _DocumentsRenewalPageState();
}

class _DocumentsRenewalPageState extends State<DocumentsRenewalPage> {
  @override
  void initState() {
    super.initState();
    context.read<OnboardingCubit>().loadDocuments();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        final t = Theme.of(context).textTheme;
        final attention = s.documents.where((d) => d.status == DocumentStatus.missing || d.status == DocumentStatus.rejected).toList();
        return WamiScreen(
          title: 'Documents',
          body: s.documents.isEmpty
              ? const SizedBox(height: 300, child: WamiLoading())
              : Gap(children: [
                  if (attention.isNotEmpty)
                    GlassCard(
                      color: WamiColors.accent.withValues(alpha: 0.12),
                      child: Row(children: [
                        Icon(Icons.warning_amber_rounded, color: context.wami.orangeStrong),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${attention.length} pièce(s) à envoyer. Un document expiré vous met hors ligne automatiquement.',
                            style: t.bodyMedium,
                          ),
                        ),
                      ]),
                    ),
                  GlassGroup(children: [
                    for (final d in s.documents)
                      ListRow(
                        title: d.type.label,
                        subtitle: d.status == DocumentStatus.rejected ? (d.rejectionReason ?? 'Refusé : renvoyez une photo lisible') : d.status.label,
                        icon: switch (d.status) {
                          DocumentStatus.approved => Icons.check_circle_rounded,
                          DocumentStatus.pending => Icons.hourglass_top_rounded,
                          DocumentStatus.missing || DocumentStatus.rejected => Icons.error_outline_rounded,
                        },
                        iconColor: switch (d.status) {
                          DocumentStatus.approved => WamiColors.success,
                          DocumentStatus.pending => WamiColors.accent,
                          DocumentStatus.missing || DocumentStatus.rejected => WamiColors.danger,
                        },
                        trailing: s.uploading == d.type
                            ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : TextButton(
                                onPressed: () => context.push(ProRoutes.accountDocumentCapture, extra: d.type),
                                child: Text(d.status == DocumentStatus.approved ? 'Mettre à jour' : 'Envoyer'),
                              ),
                      ),
                  ]),
                  Row(children: [
                    Icon(Icons.lock_outline_rounded, size: 16, color: context.wami.inkMuted),
                    const SizedBox(width: 6),
                    Expanded(child: Text('Vos documents ne sont jamais montrés aux clients. Seule l’équipe Vérification y a accès.', style: t.bodySmall)),
                  ]),
                ]),
        );
      },
    );
  }
}
