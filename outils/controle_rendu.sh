#!/bin/sh
# Contrôle de l'image rendue : le nuanceur compile peut-être, mais peint-il la bonne physique ?
# On mesure le diamètre de l'ombre d'un trou noir de Schwarzschild vu par un observateur immobile
# à r = 30 GM/c² : sin α = (√27/r)·√(1 − 2/r), soit 174,6 pixels de diamètre sur une image de
# 720 pixels de haut (demi-champ vertical : tan = 0,7). Tolérance : 2 pixels.
set -eu
ici=$(cd "$(dirname "$0")/.." && pwd)
# Premier lancement : sans le cache d'import, la liaison Rust n'est pas connue du moteur.
[ -d "$ici/jeu/.godot" ] || timeout 120 godot --headless --path "$ici/jeu" --import >/dev/null 2>&1 || true
sortie=${1:-/tmp/ergosphere_ombre.png}
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path "$ici/jeu" --resolution 1280x720 -- \
  --astre=sgr_a --rotation=0 --depart=immobile --r0=30 --inclinaison=0 --echelle=1 --qualite=2 --fige --nu --ciel=photo \
  --capture="$sortie" >/dev/null 2>&1
# (--ciel=photo : un fond lumineux continu, pour que le bord de l'ombre soit net sur toute la ligne.)
# Ligne centrale : nombre de pixels noirs consécutifs autour du centre.
largeur=$(convert "$sortie" -crop 1280x1+0+360 -colorspace Gray -threshold 3% txt:- | awk -F'[,:]' '
  NR>1 { noir[$1] = ($0 ~ /gray\(0\)|#000000/) }
  END { g=640; while (g>0 && noir[g-1]) g--; d=640; while (d<1279 && noir[d+1]) d++; print d-g+1 }')
echo "diamètre de l'ombre : $largeur px (attendu 174,6)"
[ "$largeur" -ge 173 ] && [ "$largeur" -le 177 ]
