#!/bin/sh
# Range la page d'une version publiée : n'y laisse que ce qu'une personne télécharge (installeur Windows, archive
# Linux) et ce que la mise à jour automatique lit (archives « app » et « maj », manifeste signé, empreintes).
# Les fichiers intermédiaires de la fabrication (exécutables nus, bibliothèques, image d'essai — déjà dans
# l'installeur ou sans usage) y arrivent parce que la publication met à plat tous les artefacts ; ils sont retirés ici.
# Usage : ranger_release.sh DEPOT VERSION     (ex. : ranger_release.sh proprietaire/Ergosphere 0.1.0)
set -eu
R="$1"; V="$2"
GARDER="Ergosphere-Setup-$V.exe Ergosphere-Setup.exe Ergosphere-$V-linux-x86_64.tar.gz Ergosphere-linux-x86_64.tar.gz ergosphere-app-$V.zip ergosphere-signature-$V.json SHA256SUMS"
T=$(mktemp -d)
gh release view "v$V" -R "$R" --json assets --jq '.assets[].name' > "$T/actifs"
while read -r a; do
  case " $GARDER " in *" $a "*) continue ;; esac
  case "$a" in ergosphere-maj-*-"$V".zip) continue ;; esac
  echo "retire $a"
  gh release delete-asset "v$V" "$a" -R "$R" --yes
done < "$T/actifs"
# empreintes : seulement celles des fichiers restants
gh release download "v$V" -R "$R" -p SHA256SUMS -D "$T"
gh release view "v$V" -R "$R" --json assets --jq '.assets[].name' > "$T/restants"
: > "$T/SHA256SUMS.neuf"
while read -r somme nom; do
  if grep -qxF "${nom#\*}" "$T/restants"; then echo "$somme  ${nom#\*}" >> "$T/SHA256SUMS.neuf"; fi
done < "$T/SHA256SUMS"
mv "$T/SHA256SUMS.neuf" "$T/SHA256SUMS"
gh release upload "v$V" "$T/SHA256SUMS" -R "$R" --clobber
# mot d'accueil en tête des notes (une seule fois)
gh release view "v$V" -R "$R" --json body --jq .body > "$T/notes"
if ! grep -q "^> \*\*Sous Windows" "$T/notes"; then
  {
    echo "> **Sous Windows : téléchargez \`Ergosphere-Setup-$V.exe\`, lancez-le, c'est tout.**"
    echo "> Les autres fichiers servent à Linux et à la mise à jour automatique."
    echo "> *On Windows: download \`Ergosphere-Setup-$V.exe\` and run it. The other files are for Linux and automatic updates.*"
    echo
    cat "$T/notes"
  } > "$T/notes.neuf"
  gh release edit "v$V" -R "$R" --notes-file "$T/notes.neuf" > /dev/null
fi
rm -rf "$T"
gh release view "v$V" -R "$R" --json assets --jq '.assets[] | "\(.name) \(.size)"'
