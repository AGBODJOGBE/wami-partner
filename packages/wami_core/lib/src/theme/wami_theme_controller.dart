import 'dart:async';

import 'package:flutter/material.dart';

/// Choix d'affichage de l'utilisateur (Réglages › Affichage).
enum WamiDisplayMode {
  light('Clair'),
  dark('Sombre'),
  auto('Auto la nuit');

  const WamiDisplayMode(this.label);
  final String label;

  static WamiDisplayMode parse(String? name) =>
      WamiDisplayMode.values.where((m) => m.name == name).firstOrNull ?? WamiDisplayMode.auto;
}

/// Thème clair, sombre ou automatique, partagé par les apps partenaires.
///
/// En automatique, l'app passe en sombre de 18 h 30 à 6 h 30 (règle de l'app client) :
/// utile aux chauffeurs la nuit. La mémorisation du choix reste dans chaque app
/// (le socle n'embarque aucun plugin de stockage) : passer [onChanged].
class WamiThemeController extends ChangeNotifier {
  WamiThemeController({
    WamiDisplayMode initial = WamiDisplayMode.auto,
    this.onChanged,
    DateTime Function()? clock,
  })  : _mode = initial,
        _clock = clock ?? DateTime.now {
    _resolved = _resolve();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  final void Function(WamiDisplayMode mode)? onChanged;
  final DateTime Function() _clock;
  late final Timer _timer;
  WamiDisplayMode _mode;
  late ThemeMode _resolved;

  WamiDisplayMode get mode => _mode;

  /// Mode réellement appliqué (en automatique, dépend de l'heure).
  ThemeMode get themeMode => _resolved;

  bool get isNight {
    final n = _clock();
    final minutes = n.hour * 60 + n.minute;
    return minutes >= 18 * 60 + 30 || minutes < 6 * 60 + 30;
  }

  void setMode(WamiDisplayMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    _resolved = _resolve();
    onChanged?.call(mode);
    notifyListeners();
  }

  ThemeMode _resolve() => switch (_mode) {
        WamiDisplayMode.light => ThemeMode.light,
        WamiDisplayMode.dark => ThemeMode.dark,
        WamiDisplayMode.auto => isNight ? ThemeMode.dark : ThemeMode.light,
      };

  void _refresh() {
    final next = _resolve();
    if (next == _resolved) return;
    _resolved = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
