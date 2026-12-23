import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/pro_accent.dart';
import '../../../../shared/routes.dart';
import '../../domain/entities/earnings.dart';
import '../cubit/earnings_cubits.dart';

// ─── Onglet Gains ────────────────────────────────────────────────────────────

class EarningsPage extends StatelessWidget {
  const EarningsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocBuilder<EarningsCubit, (EarningsPeriod, DataState<EarningsSummary>)>(
      builder: (context, st) {
        final (period, s) = st;
        final cubit = context.read<EarningsCubit>();
        final e = s.data;
        return WamiBackground(
          glow: ProAccent.glow,
          child: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(WamiSpace.screen, 12, WamiSpace.screen, 110),
                children: [
                  Row(children: [
                    Expanded(child: Text('Gains', style: t.displayMedium)),
                    WamiIconButton(icon: Icons.history_rounded, tooltip: 'Historique', onPressed: () => context.push(ProRoutes.history)),
                    const SizedBox(width: 8),
                    WamiIconButton(icon: Icons.emoji_events_outlined, tooltip: 'Qualité', onPressed: () => context.push(ProRoutes.performance)),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    for (final p in EarningsPeriod.values) ...[
                      WamiChip(label: p.label, selected: p == period, onTap: () => cubit.load(p)),
                      const SizedBox(width: 8),
                    ],
                  ]),
                  const SizedBox(height: 16),
                  if (s.status == LoadStatus.failure)
                    WamiErrorView(failure: s.failure!, onRetry: cubit.load)
                  else if (e == null)
                    const SizedBox(height: 300, child: WamiLoading())
                  else ...[
                    Text(e.rangeLabel, style: t.bodySmall),
                    Text(Fmt.fcfa(e.total), style: WamiTypography.number(40, color: context.wami.ink)),
                    Text(
                      '${e.trendPercent >= 0 ? '+' : ''}${e.trendPercent} % par rapport à la période précédente',
                      style: t.bodySmall?.copyWith(color: e.trendPercent >= 0 ? WamiColors.success : context.wami.danger),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(child: MiniBarChart(values: e.bars, labels: e.barLabels, highlight: e.bestIndex)),
                    const SizedBox(height: 14),
                    GlassGroup(children: [
                      for (final l in e.lines)
                        InfoRow(l.label, Fmt.fcfa(l.amount), valueColor: l.amount < 0 ? context.wami.danger : null),
                    ]),
                    const SizedBox(height: 14),
                    GlassGroup(children: [
                      ListRow(
                        title: 'Bonus de la semaine',
                        subtitle: 'Activité du jour, paliers de missions, qualité',
                        icon: Icons.card_giftcard_rounded,
                        iconColor: WamiColors.accent,
                        onTap: () => context.push(ProRoutes.bonus),
                      ),
                      ListRow(
                        title: 'Portefeuille',
                        subtitle: 'Retirer, recharger, régler les espèces dues',
                        icon: Icons.account_balance_wallet_outlined,
                        onTap: () => context.go(ProRoutes.wallet),
                      ),
                    ]),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Portefeuille partenaire (onglet) ────────────────────────────────────────

/// Portefeuille v2 : disponible au retrait (gains moins commission due sur les espèces),
/// Retirer vers Mobile Money, Recharger pour régler les espèces dues, mouvements.
class PartnerWalletPage extends StatelessWidget {
  const PartnerWalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<PartnerWalletCubit, DataState<PartnerWallet>>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        final w = s.data;
        final cubit = context.read<PartnerWalletCubit>();
        return WamiScreen(
          title: 'Portefeuille',
          showBack: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          body: w == null
              ? (s.status == LoadStatus.failure
                  ? WamiErrorView(failure: s.failure!, onRetry: cubit.load)
                  : const SizedBox(height: 300, child: WamiLoading()))
              : Gap(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: context.isDark ? const Color(0xFF1C2A4D) : WamiColors.nuit,
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Disponible au retrait', style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 14)),
                        Text(Fmt.fcfa(w.withdrawable), style: WamiTypography.number(40, color: Colors.white)),
                        const SizedBox(height: 8),
                        _line('Gains sur votre solde', Fmt.fcfa(w.available)),
                        _line('Commission espèces due', '− ${Fmt.fcfa(w.cashCommissionDue)}'),
                        const SizedBox(height: 4),
                        Text(w.payoutSchedule, style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 12.5)),
                      ]),
                    ),
                    Row(children: [
                      Expanded(
                        child: WamiPrimaryButton(
                          label: 'Retirer',
                          icon: Icons.upload_rounded,
                          onPressed: w.withdrawable == 0
                              ? null
                              : () async {
                                  await context.push(ProRoutes.withdraw);
                                  await cubit.load();
                                },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: WamiGhostButton(
                          label: 'Recharger',
                          icon: Icons.download_rounded,
                          height: 56,
                          onPressed: () async {
                            await context.push(ProRoutes.topUp);
                            await cubit.load();
                          },
                        ),
                      ),
                    ]),
                    if (w.cashCommissionDue > 0)
                      GlassCard(
                        color: (w.overCeiling ? context.wami.danger : WamiColors.accent).withValues(alpha: 0.12),
                        child: Row(children: [
                          Icon(Icons.info_outline_rounded, color: w.overCeiling ? context.wami.danger : context.wami.orangeStrong),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              w.overCeiling
                                  ? 'Espèces dues au-delà de ${Fmt.fcfa(PartnerWallet.cashCeiling)} : vous êtes hors ligne jusqu’au règlement.'
                                  : 'Plafond d’espèces dues : ${Fmt.fcfa(PartnerWallet.cashCeiling)} (à fixer). Au-delà, mise hors ligne jusqu’au règlement.',
                              style: t.bodySmall?.copyWith(color: context.wami.ink),
                            ),
                          ),
                        ]),
                      ),
                    GlassGroup(children: [
                      ListRow(
                        title: 'Envoyer de l’argent',
                        subtitle: 'Vers un autre portefeuille WAMI',
                        icon: Icons.send_rounded,
                        onTap: () => context.push(ProRoutes.transfer),
                      ),
                      ListRow(title: w.payoutMethod, subtitle: 'Numéro de retrait', icon: Icons.phone_android_rounded, trailing: WamiTag('Par défaut', tint: WamiColors.success)),
                    ]),
                    GlassGroup(
                      header: 'Mouvements',
                      children: [
                        for (final m in w.movements)
                          InfoRow(
                            '${m.label} · ${Fmt.relativeDay(m.date)}',
                            Fmt.fcfa(m.amount, signed: true),
                            valueColor: m.amount > 0 ? context.wami.success : null,
                          ),
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 14))),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Choix de l'opérateur Mobile Money (retrait ou recharge).
class _OperatorPicker extends StatelessWidget {
  const _OperatorPicker({required this.value, required this.onChanged, required this.defaultNumber});
  final MobileMoneyOperator value;
  final ValueChanged<MobileMoneyOperator> onChanged;
  final String defaultNumber;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (final op in MobileMoneyOperator.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: WamiOptionTile(
            title: op.label,
            subtitle: op == MobileMoneyOperator.mtn ? defaultNumber : 'Ajouter un numéro (vérification)',
            selected: op == value,
            onTap: () => onChanged(op),
          ),
        ),
    ]);
  }
}

/// Retrait d'un montant choisi vers le Mobile Money du compte, confirmé au curseur.
class WithdrawPage extends StatefulWidget {
  const WithdrawPage({super.key});

  @override
  State<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends State<WithdrawPage> {
  int? _amount;
  MobileMoneyOperator _op = MobileMoneyOperator.mtn;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PartnerWalletCubit, DataState<PartnerWallet>>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        final w = s.data;
        if (w == null) return const Scaffold(body: WamiLoading());
        final amount = _amount ?? w.withdrawable;
        if (s.done) {
          return WamiScreen(
            showBack: false,
            body: WamiSuccessView(
              positive: true,
              icon: Icons.check_rounded,
              title: 'Retrait envoyé',
              message: '${Fmt.fcfa(amount)} arrivent sur ${_op.label} en quelques minutes. Un SMS de l’opérateur confirmera.',
            ),
            bottom: WamiPrimaryButton(
              label: 'Retour au portefeuille',
              onPressed: () {
                context.read<PartnerWalletCubit>().acknowledge();
                context.pop();
              },
            ),
          );
        }
        final quick = <int>{10000, 20000, w.withdrawable}.where((v) => v > 0 && v <= w.withdrawable).toList()..sort();
        return WamiScreen(
          title: 'Retirer mes gains',
          body: Gap(children: [
            Center(
              child: Column(children: [
                Text('Montant', style: Theme.of(context).textTheme.bodySmall),
                Text(Fmt.fcfa(amount), style: WamiTypography.number(44, color: context.wami.ink)),
                Text('Disponible : ${Fmt.fcfa(w.withdrawable)}', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final v in quick)
                  WamiChip(label: v == w.withdrawable ? 'Tout' : Fmt.fcfa(v), selected: v == amount, onTap: () => setState(() => _amount = v)),
              ],
            ),
            const SectionLabel('Vers'),
            _OperatorPicker(value: _op, onChanged: (o) => setState(() => _op = o), defaultNumber: w.payoutMethod),
            Text('Le numéro de retrait est celui de votre compte. Le changer demande une vérification.',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
          bottom: WamiSlideToConfirm(
            label: 'Glisser pour retirer ${Fmt.fcfa(amount)}',
            loading: s.busy,
            onConfirmed: amount <= 0 ? null : () => context.read<PartnerWalletCubit>().withdraw(amount),
          ),
        );
      },
    );
  }
}

/// Recharge par Mobile Money : règle la commission due sur les espèces, ou fait une avance.
/// Le partenaire valide la demande sur son téléphone (3 minutes au plus).
class TopUpPage extends StatefulWidget {
  const TopUpPage({super.key});

  @override
  State<TopUpPage> createState() => _TopUpPageState();
}

class _TopUpPageState extends State<TopUpPage> {
  int? _amount;
  MobileMoneyOperator _op = MobileMoneyOperator.mtn;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<PartnerWalletCubit, DataState<PartnerWallet>>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        final w = s.data;
        if (w == null) return const Scaffold(body: WamiLoading());
        final amount = _amount ?? (w.cashCommissionDue > 0 ? w.cashCommissionDue : 5000);
        if (s.done) {
          return WamiScreen(
            showBack: false,
            body: const WamiSuccessView(
              positive: true,
              icon: Icons.check_rounded,
              title: 'Paiement reçu',
              message: 'Votre compte est rechargé. Vous pouvez rester en ligne.',
            ),
            bottom: WamiPrimaryButton(
              label: 'Retour au portefeuille',
              onPressed: () {
                context.read<PartnerWalletCubit>().acknowledge();
                context.pop();
              },
            ),
          );
        }
        if (s.busy) {
          return WamiScreen(
            showBack: false,
            body: Column(children: [
              const SizedBox(height: 80),
              const SizedBox.square(dimension: 64, child: CircularProgressIndicator(strokeWidth: 6)),
              const SizedBox(height: 24),
              Text('Confirmez sur votre téléphone', style: t.displaySmall, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                'Validez la demande de ${Fmt.fcfa(amount)} avec votre code ${_op.label}. Sans réponse dans 3 minutes, elle est annulée.',
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: context.wami.inkMuted),
              ),
            ]),
          );
        }
        final quick = <int>{if (w.cashCommissionDue > 0) w.cashCommissionDue, 5000, 10000}.toList();
        return WamiScreen(
          title: 'Recharger',
          body: Gap(children: [
            Text('Réglez la commission due sur vos courses en espèces, ou ajoutez une avance pour ne jamais être bloqué.', style: t.bodyMedium),
            Center(child: Text(Fmt.fcfa(amount), style: WamiTypography.number(44, color: context.wami.ink))),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final v in quick)
                  WamiChip(
                    label: v == w.cashCommissionDue ? 'Espèces dues · ${Fmt.fcfa(v)}' : Fmt.fcfa(v),
                    selected: v == amount,
                    onTap: () => setState(() => _amount = v),
                  ),
              ],
            ),
            const SectionLabel('Payer avec'),
            _OperatorPicker(value: _op, onChanged: (o) => setState(() => _op = o), defaultNumber: w.payoutMethod),
          ]),
          bottom: WamiPrimaryButton(
            label: 'Payer ${Fmt.fcfa(amount)}',
            onPressed: () => context.read<PartnerWalletCubit>().topUp(amount, _op),
          ),
        );
      },
    );
  }
}

// ─── Performances ────────────────────────────────────────────────────────────

class PerformancePage extends StatelessWidget {
  const PerformancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocBuilder<PerformanceCubit, DataState<Performance>>(
      builder: (context, s) {
        final p = s.data;
        return WamiScreen(
          title: 'Performances',
          glow: ProAccent.glow,
          body: p == null
              ? const SizedBox(height: 300, child: WamiLoading())
              : Gap(
                  children: [
                    KpiRow(children: [
                      KpiTile(value: p.rating.toStringAsFixed(1).replaceAll('.', ','), label: 'note moyenne', color: WamiColors.star),
                      KpiTile(value: '${(p.acceptanceRate * 100).round()} %', label: 'acceptées'),
                      KpiTile(value: '${(p.cancellationRate * 100).round()} %', label: 'annulées'),
                    ]),
                    ActionCard(
                      hot: true,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [
                          const Icon(Icons.card_giftcard_rounded, color: WamiColors.orangeLight),
                          const SizedBox(width: 8),
                          Expanded(child: Text('Objectif de la semaine', style: t.titleSmall)),
                          WamiTag('+ ${Fmt.fcfa(p.goalBonus)}'),
                        ]),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(value: p.goalProgress, minHeight: 8, color: WamiColors.orangeLight, backgroundColor: context.wami.glassFill),
                        ),
                        const SizedBox(height: 6),
                        Text('${p.goalDone} missions sur ${p.goalTarget}', style: t.bodySmall),
                      ]),
                    ),
                    GlassCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Niveau ${p.level}', style: t.titleSmall),
                        Text(p.nextLevelHint, style: t.bodySmall),
                      ]),
                    ),
                    const SectionLabel('Ce que disent les clients'),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final e in p.tags.entries) WamiChip(label: '${e.key} · ${e.value}', selected: false, onTap: null),
                    ]),
                    if (p.lastReview != null) GlassCard(child: Text('« ${p.lastReview} »')),
                  ],
                ),
        );
      },
    );
  }
}

// ─── Envoyer de l'argent ─────────────────────────────────────────────────────

class TransferPage extends StatefulWidget {
  const TransferPage({super.key});

  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  final _phone = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<TransferCubit, DataState<TransferReceipt>>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        final r = s.data;
        return WamiScreen(
          title: 'Envoyer de l’argent',
          glow: ProAccent.glow,
          body: r != null && s.done
              ? Gap(children: [
                  Text('Envoi effectué', style: t.titleMedium),
                  GlassGroup(children: [
                    InfoRow('Envoyé', Fmt.fcfa(r.sent)),
                    InfoRow('Frais', Fmt.fcfa(r.fee)),
                    InfoRow('Reçu par le destinataire', Fmt.fcfa(r.received), strong: true),
                    InfoRow('Solde restant', Fmt.fcfa(r.remaining)),
                  ]),
                ])
              : Gap(children: [
                  WamiTextField(hint: 'Numéro du destinataire', prefixText: '+229 ', controller: _phone, keyboardType: TextInputType.phone),
                  WamiTextField(hint: 'Montant (FCFA)', controller: _amount, keyboardType: TextInputType.number),
                  WamiTextField(hint: 'Note (facultatif)', controller: _note),
                  Text('Seul votre solde principal peut être envoyé, pas le bonus. Des frais s’appliquent.', style: t.bodySmall?.copyWith(fontSize: 11.5)),
                ]),
          bottom: r != null && s.done
              ? WamiPrimaryButton(label: 'Terminé', onPressed: () => Navigator.of(context).maybePop())
              : WamiPrimaryButton(
                  label: 'Envoyer',
                  icon: Icons.send_rounded,
                  loading: s.busy,
                  onPressed: () => context.read<TransferCubit>().send(
                        phone: _phone.text,
                        amount: int.tryParse(_amount.text.trim()) ?? 0,
                        note: _note.text,
                      ),
                ),
        );
      },
    );
  }
}
