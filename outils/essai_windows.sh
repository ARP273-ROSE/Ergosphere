#!/bin/sh
# Fabrique, depuis Linux, de quoi essayer sur un PC Windows sans rien y compiler :
#   bin/ergosphere.exe          l'outil de calcul
#   jeu_exporte/ergosphere_3d.exe + la liaison .dll   la scène 3D
# Ensuite, sur le PC : « python run.py » (lanceur) ou double-clic sur jeu_exporte/ergosphere_3d.exe.
# Il faut l'image ergosphere-rust-windows (outils/Dockerfile.windows), Godot et ses modèles d'export.
# Les paquets publiés, eux, sont compilés sur de vraies machines (.github/workflows/binaires.yml).
set -eu
ici=$(cd "$(dirname "$0")/.." && pwd)
[ -f "$ici/outils/local.env" ] && . "$ici/outils/local.env"
docker run --rm --cap-drop ALL --security-opt no-new-privileges \
  --user "$(stat -c %u:%g "$ici")" -e HOME=/tmp -e CARGO_HOME=/cargo \
  -v "${ERGOSPHERE_RACINE_HOTE:-$ici}":/src -v "${ERGOSPHERE_CACHE_HOTE:-$ici/target/cache-cargo}":/cargo \
  -w /src -e CARGO_TERM_COLOR=never ergosphere-rust-windows \
  cargo build --release --locked --target x86_64-pc-windows-gnu -p ergosphere-godot -p ergosphere-outils
cible="$ici/target/x86_64-pc-windows-gnu/release"
mkdir -p "$ici/bin" "$ici/jeu/bin" "$ici/jeu_exporte"
cp "$cible/ergosphere.exe" "$ici/bin/"
cp "$cible/ergosphere_godot.dll" "$ici/jeu/bin/ergosphere_godot.windows.x86_64.dll"
[ -d "$ici/jeu/.godot" ] || timeout 120 godot --headless --path "$ici/jeu" --import >/dev/null 2>&1 || true
godot --headless --path "$ici/jeu" --export-release "Windows x86_64" >/dev/null 2>&1
ls -l "$ici/bin" "$ici/jeu_exporte"
# Le partage réseau refuse de lancer un fichier sans droit d'exécution.
chmod 775 "$ici/bin/"*.exe "$ici/jeu_exporte/"*.exe "$ici/jeu_exporte/"*.dll
