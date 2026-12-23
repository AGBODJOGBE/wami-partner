import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/contact.dart';
import '../../../../shared/local_store.dart';
import '../../../../shared/routes.dart';

/// Réglages de l'appareil : affichage (clair, sombre, auto la nuit), app de navigation,
/// son et vibration des nouvelles missions, économie de données.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.theme, required this.store});
  final WamiThemeController theme;
  final LocalStore store;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _nav = 'wami';
  bool _sound = true;
  bool _vibrate = true;
  bool _saver = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final nav = await widget.store.read('nav_app');
    final sound = await widget.store.read('offer_sound');
    final vibrate = await widget.store.read('offer_vibrate');
    final saver = await widget.store.read('data_saver');
    if (!mounted) return;
    setState(() {
      _nav = nav ?? 'wami';
      _sound = sound != 'off';
      _vibrate = vibrate != 'off';
      _saver = saver == 'on';
    });
  }

  void _save(String key, String value) => widget.store.write(key, value);

  @override
  Widget build(BuildContext context) {
    return WamiScreen(
      title: 'Réglages',
      body: Gap(children: [
        const SectionLabel('Navigation'),
        WamiSegmented<String>(
          options: const [('wami', 'WAMI'), ('gmaps', 'Google Maps'), ('waze', 'Waze')],
          value: _nav,
          onChanged: (v) {
            setState(() => _nav = v);
            _save('nav_app', v);
          },
        ),
        GlassGroup(
          header: 'Nouvelles missions',
          children: [
            ToggleRow(
              title: 'Son',
              subtitle: 'Même téléphone en silencieux',
              value: _sound,
              onChanged: (v) {
                setState(() => _sound = v);
                _save('offer_sound', v ? 'on' : 'off');
              },
            ),
            ToggleRow(
              title: 'Vibration',
              value: _vibrate,
              onChanged: (v) {
                setState(() => _vibrate = v);
                _save('offer_vibrate', v ? 'on' : 'off');
              },
            ),
          ],
        ),
        const SectionLabel('Affichage'),
        ListenableBuilder(
          listenable: widget.theme,
          builder: (context, _) => WamiSegmented<WamiDisplayMode>(
            options: [for (final m in WamiDisplayMode.values) (m, m.label)],
            value: widget.theme.mode,
            onChanged: widget.theme.setMode,
          ),
        ),
        GlassGroup(children: [
          ToggleRow(
            title: 'Économie de données',
            subtitle: 'Carte simplifiée, sans photos',
            value: _saver,
            onChanged: (v) {
              setState(() => _saver = v);
              _save('data_saver', v ? 'on' : 'off');
            },
          ),
          ListRow(title: 'Langue', subtitle: 'Français', icon: Icons.language_rounded),
        ]),
        GlassGroup(children: [
          ListRow(title: 'Mon profil et suppression du compte', icon: Icons.person_outline_rounded, onTap: () => context.push(ProRoutes.profile)),
        ]),
      ]),
    );
  }
}

/// Aide et sécurité : urgence, assistance partenaires, questions fréquentes.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key, this.supportPhone = '+22900000000'});

  /// Numéro de l'assistance partenaires (à fixer).
  final String supportPhone;

  static const _faq = [
    ('Quand mes gains sont-ils versés ?', 'Vos gains nets sont disponibles dans le portefeuille ; vous les retirez vers votre Mobile Money quand vous voulez (minimum à valider).'),
    ('Comment marche une sortie de groupe ?', 'Vous prenez l’organisatrice, puis les participants au point de rendez-vous. Vous pointez qui est présent : le prix est divisé entre les présents, un absent ne paie rien.'),
    ('Le destinataire n’a pas de code', 'Prenez une photo de remise et appelez l’assistance : elle valide la livraison avec vous.'),
    ('Pourquoi suis-je hors ligne ?', 'Un document expiré ou des espèces dues au-delà du plafond mettent le compte hors ligne. Réglez depuis le portefeuille ou les documents.'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return WamiScreen(
      title: 'Aide et sécurité',
      body: Gap(children: [
        GlassCard(
          color: WamiColors.danger.withValues(alpha: 0.1),
          onTap: () => context.push(ProRoutes.urgency),
          child: Row(children: [
            const Icon(Icons.sos_rounded, color: WamiColors.danger),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Urgence pendant une mission', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text('Alerte l’équipe et partage votre position', style: t.bodySmall),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: context.wami.inkMuted),
          ]),
        ),
        GlassGroup(
          header: 'Questions fréquentes',
          children: [
            for (final (q, a) in _faq)
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(q, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: [Text(a, style: t.bodySmall?.copyWith(color: context.wami.ink))],
                ),
              ),
          ],
        ),
        Row(children: [
          Expanded(child: WamiGhostButton(label: 'Écrire', icon: Icons.chat_bubble_outline_rounded, onPressed: () => Contact.message(context, supportPhone))),
          const SizedBox(width: 10),
          Expanded(child: WamiGhostButton(label: 'Appeler', icon: Icons.call_rounded, onPressed: () => Contact.call(context, supportPhone))),
        ]),
      ]),
    );
  }
}
