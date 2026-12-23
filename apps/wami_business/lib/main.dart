import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wami_core/wami_core.dart';

import 'app.dart';
import 'app/di/injection.dart';

/// Lancement :
///   flutter run                                   → faux backend (démo complète)
///   flutter run --dart-define=WAMI_FAKE_BACKEND=false --dart-define=WAMI_API_URL=https://…
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies(AppConfig.fromEnvironment());

  // Thème clair, sombre ou automatique la nuit, mémorisé sur l'appareil.
  final prefs = await SharedPreferences.getInstance();
  final theme = sl<WamiThemeController>()..setMode(WamiDisplayMode.parse(prefs.getString('theme')));
  theme.addListener(() => prefs.setString('theme', theme.mode.name));

  runApp(const WamiBusinessApp());
}
