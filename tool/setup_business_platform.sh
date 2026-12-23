#!/usr/bin/env bash
# Génère les dossiers android/ et ios/ de WAMI Business puis y déclare SES permissions
# (règle 4 : jamais dans le socle, jamais dans WAMI Pro).
#
# Business n'a besoin que de la caméra (scan des pass à l'entrée) et des photos
# (publications) : aucune localisation, aucune notification en arrière-plan ici.
#
# Usage : ./tool/setup_business_platform.sh        (depuis la racine, Flutter ≥ 3.27 requis)
# Idempotent : relançable sans doubler les lignes.
set -euo pipefail

APP="apps/wami_business"
cd "$(dirname "$0")/.."

command -v flutter >/dev/null || { echo "Flutter est introuvable dans le PATH." >&2; exit 1; }

# L'identifiant bj.wami devient l'ID de store : à valider avant la première publication.
( cd "$APP" && flutter create --org bj.wami --project-name wami_business --platforms android,ios . )

python3 - "$APP" <<'PY'
import re, sys, pathlib

app = pathlib.Path(sys.argv[1])

# ── Android ──────────────────────────────────────────────────────────────────
manifest = app / "android/app/src/main/AndroidManifest.xml"
text = manifest.read_text()
perms = ["android.permission.INTERNET", "android.permission.CAMERA"]
lines = "".join(f'    <uses-permission android:name="{p}"/>\n' for p in perms if p not in text)
# Permissions que des plugins pourraient ajouter sans que Business en ait besoin.
removed = [
    "android.permission.RECORD_AUDIO",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.ACCESS_BACKGROUND_LOCATION",
]
lines += "".join(
    f'    <uses-permission android:name="{p}" tools:node="remove"/>\n'
    for p in removed if f'{p}" tools:node="remove"' not in text
)
if lines:
    text = text.replace("<application", lines + "    <application", 1)
if "xmlns:tools" not in text:
    text = text.replace("<manifest ", '<manifest xmlns:tools="http://schemas.android.com/tools" ', 1)
manifest.write_text(text)

# mobile_scanner exige minSdk 21 (déjà la valeur Flutter récente) : rien à forcer ici.

# ── iOS ──────────────────────────────────────────────────────────────────────
plist = app / "ios/Runner/Info.plist"
p = plist.read_text()
entries = {
    "NSCameraUsageDescription":
        "L’appareil photo sert à scanner les pass à l’entrée de vos événements et à photographier vos plats et votre lieu.",
    "NSPhotoLibraryUsageDescription":
        "Vous pouvez choisir une photo existante pour vos publications et votre page.",
}
add = "".join(f"\t<key>{k}</key>\n\t<string>{v}</string>\n" for k, v in entries.items() if k not in p)
if add:
    p = p.replace("</dict>\n</plist>", add + "</dict>\n</plist>", 1)
plist.write_text(p)
print("Permissions de WAMI Business déclarées (caméra, photos). Relisez le manifeste fusionné avant publication (README).")
PY
