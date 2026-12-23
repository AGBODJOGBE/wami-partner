import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/routes.dart';
import '../../domain/entities/partner_account.dart';
import '../cubit/account_cubit.dart';

/// Onglet Compte (v2) : profil, véhicule, documents, qualité, préférences de missions,
/// réglages, aide et sécurité.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.onLogout});

  /// Fourni par le routeur (la session vit dans la couche app).
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<AccountCubit, AccountState>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        final a = s.account;
        final cubit = context.read<AccountCubit>();
        final toRenew = a?.compliance.where((c) => c.state != ComplianceState.ok).toList() ?? const <ComplianceItem>[];
        return WamiScreen(
          title: 'Compte',
          showBack: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          body: a == null
              ? const SizedBox(height: 300, child: WamiLoading())
              : Gap(children: [
                  GlassCard(
                    onTap: () => context.push(ProRoutes.profile),
                    child: Row(children: [
                      WamiAvatar(initials: Fmt.initials(a.name.replaceAll(RegExp(r'[\[\]]'), '')), size: 60),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(a.name, style: t.titleLarge),
                          Text('${a.role} · depuis ${a.memberSince}', style: t.bodySmall),
                        ]),
                      ),
                      Icon(Icons.chevron_right_rounded, color: context.wami.inkMuted),
                    ]),
                  ),
                  GlassGroup(children: [
                    ListRow(
                      title: a.vehicle,
                      subtitle: a.plate,
                      icon: Icons.two_wheeler_rounded,
                      iconColor: WamiColors.accent,
                      onTap: () => context.push(ProRoutes.vehicles),
                    ),
                    ListRow(
                      title: 'Documents',
                      subtitle: toRenew.isEmpty
                          ? 'Tous à jour'
                          : toRenew.map((c) => c.daysLeft == null ? c.label : '${c.label} : ${c.daysLeft} j').join(' · '),
                      icon: Icons.description_outlined,
                      iconColor: toRenew.isEmpty ? null : WamiColors.accent,
                      trailing: toRenew.isEmpty ? null : WamiTag('${toRenew.length}'),
                      onTap: () => context.push(ProRoutes.accountDocuments),
                    ),
                    ListRow(title: 'Qualité', subtitle: 'Note, acceptation, avis', icon: Icons.emoji_events_outlined, onTap: () => context.push(ProRoutes.performance)),
                    ListRow(title: 'Mon contrat de véhicule', subtitle: 'Financement WAMI-CO', icon: Icons.assignment_outlined, onTap: () => context.push(ProRoutes.contract)),
                  ]),
                  GlassGroup(
                    header: 'Missions',
                    children: [
                      ToggleRow(
                        title: 'Recevoir aussi des livraisons',
                        value: a.preferences.acceptDeliveries,
                        onChanged: (v) => cubit.updatePreferences((p) => p.copyWith(acceptDeliveries: v)),
                      ),
                      ToggleRow(
                        title: 'Accepter les paiements en espèces',
                        value: a.preferences.acceptCash,
                        onChanged: (v) => cubit.updatePreferences((p) => p.copyWith(acceptCash: v)),
                      ),
                      ToggleRow(
                        title: 'Courses longues (hors ville)',
                        value: a.preferences.longTrips,
                        onChanged: (v) => cubit.updatePreferences((p) => p.copyWith(longTrips: v)),
                      ),
                    ],
                  ),
                  GlassGroup(children: [
                    ListRow(title: 'Historique', icon: Icons.history_rounded, onTap: () => context.push(ProRoutes.history)),
                    ListRow(title: 'Trajets programmés', subtitle: 'Interurbains et quotidiens', icon: Icons.alt_route_rounded, onTap: () => context.push(ProRoutes.intercity)),
                    ListRow(title: 'Bonus', icon: Icons.card_giftcard_rounded, onTap: () => context.push(ProRoutes.bonus)),
                    ListRow(title: 'Parrainage', icon: Icons.group_add_outlined, onTap: () => context.push(ProRoutes.referrals)),
                    ListRow(title: 'Notifications', icon: Icons.notifications_none_rounded, onTap: () => context.push(ProRoutes.notifications)),
                  ]),
                  GlassGroup(children: [
                    ListRow(title: 'Réglages', subtitle: 'Navigation, sons, affichage', icon: Icons.settings_outlined, onTap: () => context.push(ProRoutes.settings)),
                    ListRow(title: 'Aide et sécurité', subtitle: 'Urgence, assistance, questions', icon: Icons.support_agent_rounded, onTap: () => context.push(ProRoutes.help)),
                    ListRow(title: 'Changer mon mot de passe', icon: Icons.lock_outline_rounded, onTap: () => context.push(ProRoutes.password)),
                  ]),
                  Center(
                    child: TextButton(
                      onPressed: onLogout,
                      child: Text('Se déconnecter', style: TextStyle(color: context.wami.danger, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ]),
        );
      },
    );
  }
}

/// Changement de mot de passe, ouvert depuis l'onglet Compte.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PasswordCubit, AccountState>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        return WamiScreen(
          title: 'Mot de passe',
          body: Gap(
            children: [
              WamiTextField(hint: 'Mot de passe actuel', controller: _current, obscureText: true, icon: Icons.lock_outline_rounded),
              WamiTextField(hint: 'Nouveau mot de passe', controller: _next, obscureText: true, icon: Icons.lock_reset_rounded),
              WamiTextField(hint: 'Confirmer le nouveau mot de passe', controller: _confirm, obscureText: true, icon: Icons.lock_reset_rounded),
              Text('8 caractères minimum, avec une majuscule, une minuscule et un chiffre.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5)),
            ],
          ),
          bottom: WamiPrimaryButton(
            label: 'Changer le mot de passe',
            loading: s.status.isLoading,
            onPressed: () async {
              final ok = await context.read<PasswordCubit>().submit(current: _current.text, next: _next.text, confirm: _confirm.text);
              if (ok && context.mounted) {
                showWamiMessage(context, 'Mot de passe modifié.');
                context.pop();
              }
            },
          ),
        );
      },
    );
  }
}
