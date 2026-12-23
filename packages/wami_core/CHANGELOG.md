# Changelog — wami_core

Chaque version publiée porte un tag git `core-vX.Y.Z`.

## 0.3.0 — design v2

- **Thème v2** : orange WAMI sur fond blanc (clair) ou noir (sombre), police du système,
  même identité que l'app client. `WamiTheme.light()` / `dark()` acceptent une plateforme forcée.
- `WamiPalette` : nouvelles couleurs `card`, `tint`, `glassFill` et alias `bg`, `bg2`, `muted`, `line` ;
  `context.isCupertino`, `context.reduceMotion`.
- `WamiThemeController` : clair, sombre ou automatique (sombre de 18 h 30 à 6 h 30) ; la mémorisation reste dans l'app.
- Couche adaptative iOS / Android reprise de l'app client (`src/adaptive`) : `WamiGlass`, `WamiButton`,
  `WamiBackButton`, `WamiRoundButton`, `showWamiAlert`, `showWamiActionSheet`, `showWamiToast`,
  `WamiCheckRow`, `pickWamiDateTime`, `WamiLargeTitlePage`, `WamiHaptics`.
- `WamiSlideToConfirm` : curseur à glisser pour les actions qui engagent (dans un sens ou dans l'autre).
- Composants restylés sans changer leur API : boutons, cartes (`GlassCard`, `GlassGroup` avec en-tête),
  segments, puces, interrupteur, barre d'onglets en capsule, KPI, carte du trajet (claire ou sombre).
- `WamiPrimaryButton.color`, `WamiGhostButton.color`, `WamiIconButton.badge`, `GlassCard.color`.
- Toujours en pur Dart / Flutter : aucune nouvelle dépendance.

## 0.2.0

- `ApiClient` : `patch`, `delete`, envois `multipart` (`postForm`, `patchForm`), option `unwrapEnvelope`
  (enveloppe `{success, data}`), lecture des trois formes d'erreur du serveur (message affichable).
- `AuthInterceptor` : `token` et rappel `onSessionExpired` sur 401 quand un jeton était envoyé.
- `WamiTextField.obscureText` (mot de passe).
- Toujours en pur Dart : aucune nouvelle dépendance.

## 0.1.0

- Design system WAMI : couleurs, typographie (Unbounded, DM Sans), tokens, thème sombre et clair.
- Widgets : écrans, cartes en verre, boutons, sélecteurs, champs, feuilles, barre d'onglets, KPI, graphique en barres, saisie de code.
- Réseau : `ApiClient` (dio), `AuthInterceptor`.
- Erreurs : exceptions de la couche data, `Failure`, `Result`, `guard()`.
- Configuration : `AppConfig` (`WAMI_FAKE_BACKEND`, `WAMI_API_URL`), `FakeBackend`, localisateur `sl`.
