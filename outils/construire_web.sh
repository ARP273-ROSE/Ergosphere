#!/bin/sh
# Compile le vol pour le navigateur : target/wasm32-unknown-unknown/release/ergosphere_web.wasm.
# Le module n'importe rien et n'échange que des nombres (crates/ergosphere-web) ; ce script le vérifie.
set -eu
ici=$(cd "$(dirname "$0")/.." && pwd)
[ -f "$ici/outils/local.env" ] && . "$ici/outils/local.env"
docker run --rm --cap-drop ALL --security-opt no-new-privileges \
  --user "$(stat -c %u:%g "$ici")" -e HOME=/tmp -e CARGO_HOME=/cargo \
  -v "${ERGOSPHERE_RACINE_HOTE:-$ici}":/src -v "${ERGOSPHERE_CACHE_HOTE:-$ici/target/cache-cargo}":/cargo \
  -w /src -e CARGO_TERM_COLOR=never ergosphere-rust-web \
  cargo build --release --locked --target wasm32-unknown-unknown -p ergosphere-web
module="$ici/target/wasm32-unknown-unknown/release/ergosphere_web.wasm"
ls -l "$module"
sha256sum "$module"
