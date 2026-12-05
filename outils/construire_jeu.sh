#!/bin/sh
# Compile la liaison Rust (mode optimisé) et la pose dans le projet Godot, sous le nom que
# jeu/ergosphere.gdextension attend pour ce système.
set -eu
ici=$(cd "$(dirname "$0")/.." && pwd)
"$ici/outils/cargo.sh" build --release -p ergosphere-godot -p ergosphere-outils
mkdir -p "$ici/jeu/bin"
cp "$ici/target/release/libergosphere_godot.so" "$ici/jeu/bin/libergosphere_godot.linux.$(uname -m | sed 's/aarch64/arm64/').so"
echo "posé : jeu/bin/"
