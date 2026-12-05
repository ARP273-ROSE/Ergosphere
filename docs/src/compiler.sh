#!/bin/sh
# Compile les manuels (deux passes pour la table des matières), les place dans docs/
# (manuel-fr.pdf, manuel-en.pdf), puis supprime les temporaires.
set -e
cd "$(dirname "$0")"
printf '\\newcommand{\\versionapp}{%s}\n' "$(tr -d ' \r\n' < ../../VERSION)" > version.tex
for lg in ${*:-fr en}; do
  [ -f "manuel-$lg.tex" ] || continue
  for passe in 1 2; do
    pdflatex -interaction=nonstopmode -halt-on-error "manuel-$lg.tex" > /dev/null \
      || { grep -A6 '^!' "manuel-$lg.log" | head -20; exit 1; }
  done
  grep -c 'Overfull' "manuel-$lg.log" | sed "s/^/manuel-$lg : débordements = /" || true
  mv -f "manuel-$lg.pdf" ..
done
rm -f *.aux *.log *.out *.toc
