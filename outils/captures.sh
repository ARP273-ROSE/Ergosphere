#!/bin/sh
# Refait les captures de docs/captures (rendu logiciel si la machine n'a pas de carte graphique).
set -eu
ici=$(cd "$(dirname "$0")/.." && pwd)
# Premier lancement : sans le cache d'import, la liaison Rust n'est pas connue du moteur.
[ -d "$ici/jeu/.godot" ] || timeout 120 godot --headless --path "$ici/jeu" --import >/dev/null 2>&1 || true
mkdir -p "$ici/docs/captures"
prise() {
    nom=$1; shift
    xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path "$ici/jeu" --resolution 1600x900 -- \
        --echelle=1 --qualite=2 --capture="/tmp/ergosphere_$nom.png" "$@" >/dev/null 2>&1
    convert "/tmp/ergosphere_$nom.png" -quality 88 "$ici/docs/captures/$nom.jpg"
    rm -f "/tmp/ergosphere_$nom.png"
}
prise centre_galactique --langue=fr --astre=sgr_a --depart=immobile --r0=30 --inclinaison=10 --fige
prise m87 --langue=fr --astre=m87 --depart=immobile --r0=40 --inclinaison=12 --fige
prise cygnus_x1_disque_refroidi --langue=fr --astre=cygnus_x1 --depart=immobile --r0=14 --inclinaison=6 --disque=froid --fige
prise etoile_a_neutrons --langue=fr --astre=j0740 --depart=immobile --r0=18 --inclinaison=20 --fige
prise chute_schemas --langue=fr --astre=sgr_a --depart=chute --r0=7 --inclinaison=15 --images=30
prise gamma_10 --langue=en --astre=sgr_a --depart=immobile --r0=4000 --inclinaison=20 --lacet=90 --rapidite=3 --fige
ls -la "$ici/docs/captures"
