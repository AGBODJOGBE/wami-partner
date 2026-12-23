import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/data_state.dart';
import '../../../../shared/routes.dart';
import '../../domain/entities/social.dart';
import '../cubit/social_cubits.dart';

// ─── Publications ────────────────────────────────────────────────────────────

/// Publications de l'établissement : en cours « Ce soir », passées, statistiques.
/// Rien n'est mis en avant contre paiement ; seules les visites et commandes comptent (RG-52).
class PublicationsPage extends StatefulWidget {
  const PublicationsPage({super.key, this.asTab = false});

  /// Onglet (lieu de loisirs) : grand titre, pas de bouton retour.
  final bool asTab;

  @override
  State<PublicationsPage> createState() => _PublicationsPageState();
}

class _PublicationsPageState extends State<PublicationsPage> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<PublicationsCubit, DataState<List<Publication>>>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        final now = DateTime.now();
        final all = s.data ?? const <Publication>[];
        final items = switch (_filter) {
          1 => all.where((p) => p.liveAt(now)).toList(),
          2 => all.where((p) => !p.liveAt(now)).toList(),
          _ => all,
        };
        return WamiScreen(
          title: 'Publications',
          showBack: !widget.asTab,
          padding: EdgeInsets.fromLTRB(16, 8, 16, widget.asTab ? 110 : 16),
          actions: [
            WamiIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Nouvelle publication',
              onPressed: () async {
                await context.push(BizRoutes.newPublication);
                if (context.mounted) await context.read<PublicationsCubit>().reload();
              },
            ),
          ],
          body: s.data == null
              ? const SizedBox(height: 300, child: WamiLoading())
              : Gap(children: [
                  WamiSegmented<int>(
                    options: const [(0, 'Toutes'), (1, 'En cours'), (2, 'Passées')],
                    value: _filter,
                    onChanged: (v) => setState(() => _filter = v),
                  ),
                  if (items.isEmpty)
                    const EmptyState(icon: Icons.photo_outlined, message: 'Aucune publication ici. Une publication du jour double vos visites en moyenne.')
                  else
                    for (final p in items)
                      GlassCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            if (p.liveAt(now)) WamiTag('Ce soir · jusqu’à ${Fmt.hhmm(p.createdAt.add(const Duration(hours: 24)))}') else WamiTag('Passée', tint: context.wami.inkMuted),
                            const Spacer(),
                            Text(Fmt.relativeDay(p.createdAt), style: t.bodySmall),
                          ]),
                          const SizedBox(height: 8),
                          Text(p.text, style: t.bodyMedium),
                          const SizedBox(height: 8),
                          Text('${Fmt.thousands(p.views)} vues · ${p.goClicks} « Y aller »${p.orders > 0 ? ' · ${p.orders} commandes' : ''}', style: t.bodySmall),
                        ]),
                      ),
                  Text('Pas de points ni de mise en avant payée pour les j’aime : seules les visites et les commandes comptent.', style: t.bodySmall),
                ]),
        );
      },
    );
  }
}

/// Nouvelle publication : photo, texte, option « Ce soir » (24 h en tête de Découvrir).
class NewPublicationPage extends StatefulWidget {
  const NewPublicationPage({super.key, required this.establishmentName});
  final String establishmentName;

  @override
  State<NewPublicationPage> createState() => _NewPublicationPageState();
}

class _NewPublicationPageState extends State<NewPublicationPage> {
  final _text = TextEditingController();
  bool _tonight = true;
  String? _photo;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 82);
    if (x != null && mounted) setState(() => _photo = x.path);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<PublicationsCubit, DataState<List<Publication>>>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        return WamiScreen(
          title: 'Nouvelle publication',
          body: Gap(children: [
            GlassCard(
              onTap: _pick,
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(children: [
                Icon(_photo == null ? Icons.add_photo_alternate_outlined : Icons.check_circle_rounded, size: 36, color: _photo == null ? null : WamiColors.success),
                const SizedBox(height: 8),
                Text(_photo == null ? 'Ajouter une photo' : 'Photo choisie · toucher pour changer', style: t.bodyMedium),
              ]),
            ),
            TextField(
              controller: _text,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(hintText: 'Ce soir : live afrobeat dès 21 h, entrée libre…'),
            ),
            GlassGroup(children: [
              ToggleRow(
                title: 'Ce soir',
                subtitle: 'En tête de Découvrir pendant 24 h, pour les clients à moins de 10 km',
                value: _tonight,
                onChanged: (v) => setState(() => _tonight = v),
              ),
            ]),
            Text('Publié au nom de ${widget.establishmentName}. Les contenus signalés sont revus par la modération.', style: t.bodySmall),
          ]),
          bottom: WamiPrimaryButton(
            label: 'Publier',
            loading: s.busy,
            onPressed: () async {
              final ok = await context.read<PublicationsCubit>().publish(text: _text.text, tonight: _tonight, photoPath: _photo);
              if (ok && context.mounted) {
                showWamiMessage(context, 'Publié. Les statistiques arrivent dans l’heure.');
                context.pop();
              }
            },
          ),
        );
      },
    );
  }
}

// ─── Abonnés ─────────────────────────────────────────────────────────────────

class FollowersPage extends StatelessWidget {
  const FollowersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocBuilder<FollowersCubit, (StatsPeriod, DataState<FollowerStats>)>(
      builder: (context, st) {
        final (period, s) = st;
        final f = s.data;
        final cubit = context.read<FollowersCubit>();
        return WamiScreen(
          title: 'Abonnés',
          body: Gap(children: [
            WamiSegmented<StatsPeriod>(
              options: [for (final p in StatsPeriod.values) (p, p.label)],
              value: period,
              onChanged: cubit.period,
            ),
            if (f == null)
              const SizedBox(height: 260, child: WamiLoading())
            else ...[
              Text(Fmt.thousands(f.total), style: WamiTypography.number(44, color: context.wami.ink)),
              Text('+${f.gained} · ${f.lost} désabonnement(s)', style: t.bodySmall),
              GlassCard(
                child: MiniBarChart(
                  values: f.series,
                  labels: [for (var i = 0; i < f.series.length; i++) ''],
                  highlight: f.series.length - 1,
                  color: WamiColors.accent,
                ),
              ),
              GlassGroup(
                header: 'D’où viennent-ils ?',
                children: [for (final e in f.sources.entries) InfoRow(e.key, '${e.value} %')],
              ),
              Row(children: [
                Icon(Icons.lock_outline_rounded, size: 16, color: context.wami.inkMuted),
                const SizedBox(width: 6),
                Expanded(child: Text('Vous voyez des chiffres, jamais les noms ni les numéros de vos abonnés.', style: t.bodySmall)),
              ]),
            ],
          ]),
        );
      },
    );
  }
}

// ─── Page publique ───────────────────────────────────────────────────────────

/// Ma page : description, horaires, fermeture exceptionnelle, prix moyen, équipements.
class PublicPageEditorPage extends StatefulWidget {
  const PublicPageEditorPage({super.key, this.asTab = false});
  final bool asTab;

  @override
  State<PublicPageEditorPage> createState() => _PublicPageEditorPageState();
}

class _PublicPageEditorPageState extends State<PublicPageEditorPage> {
  static const _allAmenities = ['Terrasse', 'Parking', 'Mobile Money', 'Musique live', 'Climatisation', 'Wi-Fi', 'Accès fauteuil'];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<PublicPageCubit, DataState<PublicPage>>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        final p = s.data;
        final cubit = context.read<PublicPageCubit>();
        return WamiScreen(
          title: 'Ma page',
          showBack: !widget.asTab,
          padding: EdgeInsets.fromLTRB(16, 8, 16, widget.asTab ? 110 : 16),
          actions: [
            WamiIconButton(icon: Icons.visibility_outlined, tooltip: 'Voir comme un client', onPressed: () => context.push(BizRoutes.preview)),
          ],
          body: p == null
              ? const SizedBox(height: 300, child: WamiLoading())
              : Gap(children: [
                  if (p.verified)
                    Row(children: [
                      const Icon(Icons.verified_rounded, color: WamiColors.success, size: 18),
                      const SizedBox(width: 6),
                      Text('Établissement vérifié · ${p.photos} photos', style: t.bodySmall),
                    ]),
                  GlassGroup(children: [
                    ListRow(
                      title: 'Description',
                      subtitle: p.description,
                      icon: Icons.edit_outlined,
                      onTap: () async {
                        final v = await _ask(context, 'Description', p.description, lines: 4);
                        if (v != null) await cubit.save(p.copyWith(description: v));
                      },
                    ),
                    ListRow(
                      title: 'Prix moyen',
                      subtitle: p.priceRange,
                      icon: Icons.payments_outlined,
                      onTap: () async {
                        final v = await _ask(context, 'Prix moyen', p.priceRange);
                        if (v != null) await cubit.save(p.copyWith(priceRange: v));
                      },
                    ),
                    ListRow(
                      title: 'Fermeture exceptionnelle',
                      subtitle: p.closure ?? 'Aucune prévue',
                      icon: Icons.event_busy_outlined,
                      onTap: () async {
                        final v = await _ask(context, 'Fermeture exceptionnelle', p.closure ?? '', hint: 'Ex. : Fermé le 31 décembre');
                        if (v != null) await cubit.save(v.trim().isEmpty ? p.copyWith(clearClosure: true) : p.copyWith(closure: v));
                      },
                    ),
                  ]),
                  GlassGroup(
                    header: 'Horaires',
                    children: [for (final h in p.hours) InfoRow(h.days, h.hours)],
                  ),
                  const SectionLabel('Équipements'),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final a in _allAmenities)
                      WamiChip(
                        label: a,
                        selected: p.amenities.contains(a),
                        onTap: () => cubit.save(p.copyWith(amenities: p.amenities.contains(a) ? (List.of(p.amenities)..remove(a)) : [...p.amenities, a])),
                      ),
                  ]),
                ]),
        );
      },
    );
  }

  Future<String?> _ask(BuildContext context, String title, String initial, {int lines = 1, String? hint}) {
    final c = TextEditingController(text: initial);
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(sheet).bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: Theme.of(sheet).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(controller: c, maxLines: lines, autofocus: true, decoration: InputDecoration(hintText: hint)),
          const SizedBox(height: 12),
          WamiPrimaryButton(label: 'Enregistrer', onPressed: () => Navigator.pop(sheet, c.text)),
        ]),
      ),
    ).whenComplete(c.dispose);
  }
}

/// Aperçu de la page telle que le client la voit (sans les chiffres ni les documents).
class PublicPreviewPage extends StatelessWidget {
  const PublicPreviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.watch<PublicPageCubit>().state.data;
    return WamiScreen(
      title: 'Aperçu client',
      body: p == null
          ? const SizedBox(height: 300, child: WamiLoading())
          : Gap(children: [
              Container(
                height: 200,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), color: context.wami.glass),
                alignment: Alignment.center,
                child: Icon(Icons.photo_outlined, size: 48, color: context.wami.inkMuted),
              ),
              Row(children: [
                Expanded(child: Text(p.name, style: t.displaySmall)),
                if (p.verified) WamiTag('Vérifié', tint: WamiColors.success),
              ]),
              Text('${p.category} · ★ ${p.rating.toStringAsFixed(1).replaceAll('.', ',')} (${p.reviews} avis) · ${p.priceRange}', style: t.bodySmall),
              Wrap(spacing: 8, children: [
                WamiTag(p.closure ?? 'Ouvert aujourd’hui', tint: p.closure == null ? WamiColors.success : WamiColors.danger),
                WamiTag('${Fmt.thousands(p.followers)} abonnés', tint: context.wami.inkMuted),
              ]),
              Text(p.description, style: t.bodyMedium),
              Row(children: [
                const Expanded(child: WamiPrimaryButton(label: 'Y aller', onPressed: null)),
                const SizedBox(width: 10),
                Expanded(child: WamiGhostButton(label: 'Commander', height: 56, onPressed: () {})),
              ]),
              Text('Aperçu : les boutons sont inactifs. Les clients ne voient jamais vos documents ni vos chiffres de vente.', style: t.bodySmall),
            ]),
    );
  }
}
