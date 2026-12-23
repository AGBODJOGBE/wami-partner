import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/data_state.dart';
import '../../../../shared/routes.dart';
import '../../domain/entities/event.dart';
import '../cubit/events_cubits.dart';

Color statusTint(EventStatus s) => switch (s) {
      EventStatus.onSale => WamiColors.success,
      EventStatus.review || EventStatus.draft => WamiColors.accent,
      EventStatus.cancelRequested => WamiColors.danger,
      EventStatus.past => WamiColors.nuitLight,
    };

// ─── Onglet Événements (organisateur) ────────────────────────────────────────

class EventsPage extends StatelessWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<EventsCubit, DataState<List<WamiEvent>>>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        final items = s.data;
        return WamiScreen(
          title: 'Événements',
          showBack: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          actions: [WamiIconButton(icon: Icons.add_rounded, tooltip: 'Créer un événement', onPressed: () => _open(context, BizRoutes.newEvent))],
          body: items == null
              ? const SizedBox(height: 300, child: WamiLoading())
              : Gap(children: [
                  if (items.isEmpty) const EmptyState(icon: Icons.confirmation_number_outlined, message: 'Aucun événement. Créez le premier : il sera vérifié par l’équipe Catalogue avant la mise en vente.'),
                  for (final e in items)
                    GlassCard(
                      onTap: () => _open(context, BizRoutes.eventDetail, e),
                      child: Row(children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(color: WamiColors.nuit, borderRadius: BorderRadius.circular(14)),
                          alignment: Alignment.center,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text('${e.date.day}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                            Text(Fmt.dayMonth(e.date).split(' ').last, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12)),
                          ]),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(e.name, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                            Text('${e.venue} · ${e.sold}/${e.capacity}', style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            WamiTag(e.status.label, tint: statusTint(e.status)),
                          ]),
                        ),
                        Icon(Icons.chevron_right_rounded, color: context.wami.inkMuted),
                      ]),
                    ),
                  WamiPrimaryButton(label: 'Créer un événement', icon: Icons.add_rounded, onPressed: () => _open(context, BizRoutes.newEvent)),
                ]),
        );
      },
    );
  }

  /// Ouvre une page plein écran puis recharge la liste au retour.
  Future<void> _open(BuildContext context, String route, [Object? extra]) async {
    await context.push(route, extra: extra);
    if (context.mounted) await context.read<EventsCubit>().reload();
  }
}

// ─── Création (3 étapes + pass) ──────────────────────────────────────────────

class EventEditorPage extends StatefulWidget {
  const EventEditorPage({super.key});

  @override
  State<EventEditorPage> createState() => _EventEditorPageState();
}

class _EventEditorPageState extends State<EventEditorPage> {
  int _step = 0;
  final _name = TextEditingController();
  final _edition = TextEditingController();
  final _description = TextEditingController();
  final _venue = TextEditingController();
  final _hours = TextEditingController(text: '20 h – 2 h');
  DateTime _date = DateTime.now().add(const Duration(days: 30));
  final _artists = <String>[];
  final _categories = <PassCategory>[const PassCategory(name: 'Standard', price: 5000, quantity: 500)];

  static const _titles = ['L’événement', 'Lieu et date', 'Artistes', 'Pass'];

  @override
  void dispose() {
    for (final c in [_name, _edition, _description, _venue, _hours]) {
      c.dispose();
    }
    super.dispose();
  }

  WamiEvent get _draft => WamiEvent(
        id: '',
        name: _name.text.trim(),
        venue: _venue.text.trim(),
        date: _date,
        hours: _hours.text.trim(),
        status: EventStatus.draft,
        categories: List.of(_categories),
        edition: _edition.text.trim(),
        description: _description.text.trim(),
        artists: List.of(_artists),
      );

  Future<void> _addArtist() async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Ajouter un artiste'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Nom de scène')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Ajouter')),
        ],
      ),
    );
    c.dispose();
    if (name != null && name.isNotEmpty) setState(() => _artists.add(name));
  }

  Future<void> _addCategory() async {
    final name = TextEditingController();
    final price = TextEditingController();
    final qty = TextEditingController();
    final limit = TextEditingController(text: '10');
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(sheet).bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Catégorie de pass', style: Theme.of(sheet).textTheme.titleLarge),
          const SizedBox(height: 12),
          WamiTextField(hint: 'Nom (ex. Prévente)', controller: name),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: WamiTextField(hint: 'Prix (F)', controller: price, keyboardType: TextInputType.number)),
            const SizedBox(width: 8),
            Expanded(child: WamiTextField(hint: 'Quantité', controller: qty, keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 8),
          WamiTextField(hint: 'Limite par acheteur (1 à 10)', controller: limit, keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          WamiPrimaryButton(label: 'Ajouter', onPressed: () => Navigator.pop(sheet, true)),
        ]),
      ),
    );
    if (ok == true) {
      setState(() => _categories.add(PassCategory(
            name: name.text.trim().isEmpty ? 'Catégorie ${_categories.length + 1}' : name.text.trim(),
            price: int.tryParse(price.text.replaceAll(' ', '')) ?? 0,
            quantity: int.tryParse(qty.text.replaceAll(' ', '')) ?? 0,
            perBuyerLimit: int.tryParse(limit.text) ?? 10,
          )));
    }
    for (final c in [name, price, qty, limit]) {
      c.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final busy = context.watch<EventsCubit>().state.busy;
    return BlocListener<EventsCubit, DataState<List<WamiEvent>>>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      child: WamiScreen(
        title: 'Nouvel événement',
        subtitle: 'Étape ${_step + 1} sur 4 · ${_titles[_step]}',
        onBack: _step == 0 ? null : () => setState(() => _step--),
        body: Gap(children: [
          Row(children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Container(
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i <= _step ? WamiColors.accent : context.wami.glassFill,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ]),
          ...switch (_step) {
            0 => [
                WamiTextField(hint: 'Nom de l’événement', controller: _name),
                WamiTextField(hint: 'Édition (facultatif)', controller: _edition),
                WamiTextField(hint: 'Description', controller: _description, maxLines: 4),
                GlassCard(
                  child: Row(children: [
                    const Icon(Icons.add_photo_alternate_outlined),
                    const SizedBox(width: 10),
                    Expanded(child: Text('Visuel : ajouté après validation (format 4:5 conseillé).', style: t.bodySmall)),
                  ]),
                ),
              ],
            1 => [
                WamiTextField(hint: 'Lieu (catalogue WAMI)', controller: _venue, icon: Icons.place_outlined),
                Text('Lieu absent du catalogue ? Proposez-le : l’équipe Catalogue le vérifie.', style: t.bodySmall),
                GlassGroup(children: [
                  ListRow(
                    title: 'Date',
                    subtitle: Fmt.dayMonth(_date),
                    icon: Icons.calendar_today_outlined,
                    onTap: () async {
                      final d = await pickWamiDateTime(context, initial: _date, first: DateTime.now(), last: DateTime.now().add(const Duration(days: 365)));
                      if (d != null) setState(() => _date = d);
                    },
                  ),
                ]),
                WamiTextField(hint: 'Horaires (ex. 20 h – 2 h)', controller: _hours, icon: Icons.schedule_rounded),
              ],
            2 => [
                if (_artists.isEmpty) Text('Ajoutez les artistes (facultatif).', style: t.bodySmall),
                GlassGroup(children: [
                  for (final a in _artists)
                    ListRow(
                      title: a,
                      icon: Icons.mic_none_rounded,
                      trailing: IconButton(
                        tooltip: 'Retirer',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _artists.remove(a)),
                      ),
                    ),
                  ListRow(title: 'Ajouter un artiste', icon: Icons.add_rounded, onTap: _addArtist),
                ]),
              ],
            _ => [
                for (final c in _categories)
                  GlassCard(
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(c.name, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                          Text('${c.quantity} pass · au plus ${c.perBuyerLimit} par acheteur', style: t.bodySmall),
                        ]),
                      ),
                      Text(Fmt.fcfa(c.price), style: t.titleMedium),
                      IconButton(tooltip: 'Retirer', icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => _categories.remove(c))),
                    ]),
                  ),
                WamiGhostButton(label: 'Ajouter une catégorie', icon: Icons.add_rounded, onPressed: _addCategory),
                Text('Pas de plan de salle. Le pass se paie en ligne uniquement, jamais en espèces (RG-49). Commission billetterie : à définir.', style: t.bodySmall),
              ],
          },
        ]),
        bottom: _step < 3
            ? WamiPrimaryButton(label: 'Continuer', onPressed: () => setState(() => _step++))
            : WamiPrimaryButton(
                label: 'Envoyer à l’équipe Catalogue',
                loading: busy,
                onPressed: () async {
                  final e = await context.read<EventsCubit>().submit(_draft);
                  if (e != null && context.mounted) context.pushReplacement(BizRoutes.eventDetail, extra: e);
                },
              ),
      ),
    );
  }
}

// ─── Statut d'un événement ───────────────────────────────────────────────────

class EventDetailPage extends StatelessWidget {
  const EventDetailPage({super.key, required this.event});
  final WamiEvent event;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = event;
    final reviewed = e.status != EventStatus.draft && e.status != EventStatus.review;
    Widget step(bool done, bool current, String title, String sub) => ListRow(
          title: title,
          subtitle: sub,
          icon: done ? Icons.check_circle_rounded : (current ? Icons.hourglass_top_rounded : Icons.radio_button_unchecked_rounded),
          iconColor: done ? WamiColors.success : (current ? WamiColors.accent : null),
        );
    return WamiScreen(
      title: e.name,
      subtitle: '${Fmt.dayMonth(e.date)} · ${e.hours}',
      body: Gap(children: [
        Row(children: [
          WamiTag(e.status.label, tint: statusTint(e.status)),
          const SizedBox(width: 8),
          Expanded(child: Text(e.venue, style: t.bodySmall, overflow: TextOverflow.ellipsis)),
        ]),
        GlassGroup(children: [
          step(true, false, 'Envoyé', 'Nom, lieu, date, pass'),
          step(reviewed, e.status == EventStatus.review, 'Vérification par l’équipe Catalogue', 'Lieu, visuel, prix · sous 24 h'),
          step(e.status == EventStatus.onSale || e.status == EventStatus.past, false, 'En vente', 'Visible dans Découvrir et sur la carte'),
        ]),
        GlassGroup(
          header: 'Pass',
          children: [
            for (final c in e.categories) InfoRow('${c.name} · ${c.sold}/${c.quantity}', Fmt.fcfa(c.price)),
          ],
        ),
        if (e.status == EventStatus.review)
          Text('Vous pouvez encore modifier l’événement. Chaque modification relance la vérification.', style: t.bodySmall),
        if (e.status == EventStatus.onSale) ...[
          WamiPrimaryButton(label: 'Suivre les ventes', icon: Icons.show_chart_rounded, onPressed: () => context.go(BizRoutes.activity)),
          WamiGhostButton(label: 'Publier une annonce', icon: Icons.campaign_outlined, onPressed: () => context.push(BizRoutes.newPublication)),
        ],
        if (e.status == EventStatus.onSale || e.status == EventStatus.review)
          Center(
            child: TextButton(
              onPressed: () => context.push(BizRoutes.cancelEvent, extra: e),
              child: Text('Demander l’annulation', style: TextStyle(color: context.wami.danger)),
            ),
          ),
      ]),
    );
  }
}

/// Demande d'annulation : remboursement intégral et automatique des acheteurs (RG-37).
class CancelEventPage extends StatefulWidget {
  const CancelEventPage({super.key, required this.event});
  final WamiEvent event;

  @override
  State<CancelEventPage> createState() => _CancelEventPageState();
}

class _CancelEventPageState extends State<CancelEventPage> {
  static const _reasons = ['Météo ou sécurité', 'Artiste indisponible', 'Lieu indisponible', 'Autre'];
  String _reason = _reasons.first;
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final busy = context.watch<EventsCubit>().state.busy;
    return WamiScreen(
      title: 'Annuler l’événement',
      body: Gap(children: [
        GlassCard(
          color: context.wami.danger.withValues(alpha: 0.1),
          child: Text(
            'Les ${widget.event.sold} acheteurs seront remboursés intégralement, automatiquement, sur leur moyen de paiement d’origine, sous 7 jours. Aucun reversement ne vous sera fait.',
            style: t.bodyMedium,
          ),
        ),
        const SectionLabel('Motif'),
        for (final r in _reasons)
          WamiOptionTile(title: r, selected: r == _reason, onTap: () => setState(() => _reason = r)),
        WamiTextField(hint: 'Message aux acheteurs (facultatif)', controller: _message, maxLines: 3),
        Text('Un report de date se fait en modifiant l’événement, pas en l’annulant. L’équipe WAMI vous appelle avant de confirmer.', style: t.bodySmall),
      ]),
      bottom: WamiPrimaryButton(
        label: 'Envoyer la demande',
        color: WamiColors.nuit,
        loading: busy,
        onPressed: () async {
          final ok = await context.read<EventsCubit>().requestCancel(widget.event.id, _reason, _message.text.trim().isEmpty ? null : _message.text.trim());
          if (ok && context.mounted) {
            showWamiMessage(context, 'Demande envoyée. Les ventes sont suspendues.');
            context.pop();
          }
        },
      ),
    );
  }
}

// ─── Onglet Ventes (organisateur) ────────────────────────────────────────────

class SalesPage extends StatelessWidget {
  const SalesPage({super.key, required this.events});

  /// Événements en vente (le premier est suivi en direct).
  final List<WamiEvent> events;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocBuilder<SalesCubit, DataState<WamiEvent>>(
      builder: (context, s) {
        final e = s.data;
        return WamiScreen(
          title: 'Ventes',
          showBack: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          actions: [if (e != null) const StatusPill(live: true, child: Text('En direct'))],
          body: e == null
              ? (s.status == LoadStatus.ready || events.isEmpty
                  ? const EmptyState(icon: Icons.confirmation_number_outlined, message: 'Aucun événement en vente pour le moment.')
                  : const SizedBox(height: 300, child: WamiLoading()))
              : Gap(children: [
                  Text('${e.name} · ${Fmt.dayMonth(e.date)}', style: t.bodySmall),
                  Text('${e.sold}', style: WamiTypography.number(56, color: context.wami.ink)),
                  Text('pass vendus sur ${e.capacity}', style: t.bodySmall),
                  for (final c in e.categories)
                    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        Expanded(child: Text('${c.name} · ${Fmt.fcfa(c.price)}', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
                        Text('${c.sold} / ${c.quantity}', style: t.bodySmall),
                      ]),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(value: c.progress, minHeight: 8, color: WamiColors.accent, backgroundColor: context.wami.glassFill),
                      ),
                    ]),
                  GlassGroup(children: [
                    InfoRow('Recettes brutes', Fmt.fcfa(e.gross), strong: true),
                    const InfoRow('Commission billetterie', 'à définir (RG-35)'),
                    const InfoRow('Reversement', '3 jours après l’événement'),
                  ]),
                  Row(children: [
                    Expanded(child: WamiPrimaryButton(label: 'Préparer l’entrée', onPressed: () => context.push(BizRoutes.entry, extra: e))),
                  ]),
                ]),
        );
      },
    );
  }
}

// ─── Entrée : liste hors ligne, contrôleurs, scan ────────────────────────────

class EntryPrepPage extends StatelessWidget {
  const EntryPrepPage({super.key, required this.event, this.asTab = false, this.scanRoute = BizRoutes.scan, this.showTeam = true});
  final WamiEvent? event;
  final bool asTab;

  /// Route du scan (onglet Activité ou espace du contrôleur d'entrée).
  final String scanRoute;

  /// Inviter des contrôleurs : titulaire seulement.
  final bool showTeam;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = event;
    return BlocConsumer<EntryCubit, EntryState>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, s) => showWamiMessage(context, s.failure!.message),
      builder: (context, s) {
        return WamiScreen(
          title: 'Entrée',
          showBack: !asTab,
          padding: EdgeInsets.fromLTRB(16, 8, 16, asTab ? 110 : 16),
          body: e == null
              ? const EmptyState(icon: Icons.qr_code_scanner_rounded, message: 'Aucun événement en vente aujourd’hui.')
              : Gap(children: [
                  Text('${e.name} · portes ${e.hours.split('–').first.trim()}', style: t.bodySmall),
                  GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(s.list == null ? 'Avant l’ouverture' : 'Liste à jour', style: t.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        s.list == null
                            ? 'Téléchargez la liste des pass : le scan marche ensuite sans réseau, puis se synchronise au retour de la connexion.'
                            : '${s.total} pass · téléchargée à ${Fmt.hhmm(s.list!.downloadedAt)}. Un pass ne laisse entrer qu’une fois, même scanné sur deux téléphones : le double passage est refusé à la synchronisation.',
                        style: t.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      if (s.list == null)
                        WamiPrimaryButton(label: 'Télécharger ${e.sold} pass', icon: Icons.download_rounded, loading: s.busy, onPressed: () => context.read<EntryCubit>().download(e.id))
                      else
                        WamiGhostButton(label: 'Mettre à jour la liste', icon: Icons.refresh_rounded, onPressed: () => context.read<EntryCubit>().download(e.id)),
                    ]),
                  ),
                  if (showTeam)
                    GlassGroup(
                    header: 'Contrôleurs d’entrée',
                    children: [
                      ListRow(title: 'Inviter un contrôleur', subtitle: 'Il n’aura accès qu’au scan', icon: Icons.person_add_alt_rounded, onTap: () => context.push(BizRoutes.team)),
                    ],
                  ),
                  WamiPrimaryButton(
                    label: 'Ouvrir le scan',
                    icon: Icons.qr_code_scanner_rounded,
                    onPressed: s.list == null ? null : () => context.push(scanRoute, extra: e),
                  ),
                ]),
        );
      },
    );
  }
}

/// Scan à l'entrée : vert (valide) ou rouge (déjà utilisé, remboursé, autre événement),
/// en moins d'une seconde, sans réseau. Saisie du code possible si la caméra ne lit pas.
class ScanPage extends StatefulWidget {
  const ScanPage({super.key, required this.event});
  final WamiEvent event;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _camera = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  late final EntryCubit _entry;
  DateTime _pauseUntil = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _entry = context.read<EntryCubit>();
  }

  @override
  void dispose() {
    _camera.dispose();
    // Envoie au serveur les entrées scannées hors ligne (gardées si le réseau manque).
    _entry.sync();
    super.dispose();
  }

  void _handle(String code) {
    final now = DateTime.now();
    if (now.isBefore(_pauseUntil)) return;
    _pauseUntil = now.add(const Duration(milliseconds: 1200));
    final c = _entry.check(code);
    if (c == null) return;
    c.verdict.ok ? HapticFeedback.mediumImpact() : HapticFeedback.vibrate();
  }

  Future<void> _manual() async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Saisir le code du pass'),
        content: TextField(controller: ctrl, autofocus: true, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(hintText: 'Ex. P0001')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(d, ctrl.text), child: const Text('Vérifier')),
        ],
      ),
    );
    ctrl.dispose();
    if (code != null && code.trim().isNotEmpty) _handle(code);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EntryCubit, EntryState>(
      builder: (context, s) {
        final c = s.last;
        final ok = c?.verdict.ok;
        final panel = switch (ok) {
          true => const Color(0xFF1F9D55),
          false => const Color(0xFFD93A1F),
          null => const Color(0xFF1C1C1E),
        };
        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(children: [
            Positioned.fill(
              child: MobileScanner(
                controller: _camera,
                onDetect: (capture) {
                  final raw = capture.barcodes.firstOrNull?.rawValue;
                  if (raw != null) _handle(raw);
                },
              ),
            ),
            Center(
              child: Container(
                width: 260,
                height: 260,
                margin: const EdgeInsets.only(bottom: 160),
                decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 4), borderRadius: BorderRadius.circular(24)),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(children: [
                  IconButton(
                    style: IconButton.styleFrom(backgroundColor: const Color(0x29FFFFFF)),
                    tooltip: 'Fermer',
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: const Color(0x29FFFFFF), borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      s.pendingSync > 0 ? 'Hors ligne · ${s.pendingSync} à synchroniser' : 'Liste · ${s.total} pass',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    style: IconButton.styleFrom(backgroundColor: const Color(0x29FFFFFF)),
                    tooltip: 'Saisir le code',
                    onPressed: _manual,
                    icon: const Icon(Icons.keyboard_rounded, color: Colors.white),
                  ),
                ]),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
                decoration: BoxDecoration(color: panel, borderRadius: const BorderRadius.vertical(top: Radius.circular(30))),
                child: Semantics(
                  liveRegion: true,
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      c == null ? 'Visez le QR du pass' : '${ok! ? '✓' : '✕'} ${c.verdict.label}',
                      style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c == null
                          ? 'La réponse s’affiche en moins d’une seconde.'
                          : [if (c.holder != null) c.holder!, if (c.category != null) c.category!, if (c.detail != null) c.detail!].join(' · '),
                      style: const TextStyle(color: Colors.white, fontSize: 17),
                    ),
                    const SizedBox(height: 12),
                    Text('Entrées : ${s.entered} / ${s.total}', style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 14)),
                  ]),
                ),
              ),
            ),
          ]),
        );
      },
    );
  }
}

// ─── Rôle contrôleur d'entrée ────────────────────────────────────────────────

/// Accueil du contrôleur d'entrée : les événements du lieu, le scan et rien d'autre.
class GatekeeperHomePage extends StatelessWidget {
  const GatekeeperHomePage({super.key, required this.memberName, required this.onLogout, this.onLeaveDemo});
  final String memberName;
  final VoidCallback onLogout;

  /// Démo : revenir au rôle de titulaire.
  final VoidCallback? onLeaveDemo;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocBuilder<EventsCubit, DataState<List<WamiEvent>>>(
      builder: (context, s) {
        final onSale = (s.data ?? const <WamiEvent>[]).where((e) => e.status == EventStatus.onSale).toList();
        final later = (s.data ?? const <WamiEvent>[]).where((e) => e.status != EventStatus.onSale).toList();
        return WamiScreen(
          title: 'Entrée',
          showBack: false,
          actions: [WamiIconButton(icon: Icons.logout_rounded, tooltip: 'Se déconnecter', onPressed: onLogout)],
          body: Gap(children: [
            GlassCard(
              child: Row(children: [
                WamiAvatar(initials: Fmt.initials(memberName), size: 44),
                const SizedBox(width: 12),
                Expanded(child: Text('$memberName · contrôleur d’entrée', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
              ]),
            ),
            Row(children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: context.wami.inkMuted),
              const SizedBox(width: 6),
              Expanded(child: Text('Votre rôle donne accès au scan uniquement : pas de ventes, de finances ni de page.', style: t.bodySmall)),
            ]),
            if (s.data == null) const SizedBox(height: 200, child: WamiLoading()),
            if (onSale.isNotEmpty) const SectionLabel('Ce soir'),
            for (final e in onSale)
              GlassCard(
                onTap: () => context.push(BizRoutes.gateEntry, extra: e),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(e.name, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                      Text('${Fmt.dayMonth(e.date)} · ${e.hours}', style: t.bodySmall),
                    ]),
                  ),
                  const Icon(Icons.qr_code_scanner_rounded),
                ]),
              ),
            if (later.isNotEmpty) const SectionLabel('À venir'),
            for (final e in later)
              GlassCard(child: Text('${e.name} · ${Fmt.dayMonth(e.date)} · liste disponible le jour même', style: t.bodySmall)),
            if (onLeaveDemo != null)
              Center(child: TextButton(onPressed: onLeaveDemo, child: const Text('Revenir au rôle de titulaire (démo)'))),
          ]),
        );
      },
    );
  }
}
