#!/bin/bash
# HTML5 build of the demo (Autotest config, from a copy), the name table check, and the autotest in a headless browser:
#     bash tools/web/run_web.sh [--no-build]
set -u
cd "$(dirname "$0")/../.."; ROOT=$(pwd -W 2>/dev/null || pwd); W=${WG_WEB_WORK:-${TEMP:-/tmp}/GMWidgets/web}
[ "${1:-}" = --no-build ] || powershell -NoProfile -ExecutionPolicy Bypass -File tools/web/build_html5.ps1 -Project "$ROOT/source/GMWidgets_gml/GMWidgets.yyp" -Out "$W" -Config Autotest
[ -f "$W/out/game.zip" ] || { grep -iE "error" "$W/build.log" | head; exit 1; }
rm -rf "$W/site"; mkdir -p "$W/site"; unzip -q "$W/out/game.zip" -d "$W/site"
JS=$(ls "$W"/site/html5game/GMWidgets*.js | head -1)
# GameMaker's web build shortens names: one that is also a built-in function can't be read with struct_get
echo "names twice in the name table: $(grep -oE '[{,][[:space:]]*[a-z_][A-Za-z_0-9]*[[:space:]]*:[[:space:]]*"_[A-Za-z0-9]*"' "$JS" | sed -E 's/^[{,][[:space:]]*//; s/[[:space:]]//g' | sort -u | awk -F: '{c[$1]++} END{for(k in c) if(c[k]>1) printf "%s ", k}')"
PORT=$((8600 + RANDOM % 300))
python -m http.server $PORT --bind 127.0.0.1 -d "$W/site" > /dev/null 2>&1 & SRV=$!
mkdir -p out/web; node tools/web/wg_cdp.mjs "http://127.0.0.1:$PORT/index.html" "$ROOT/out/web" tools/web/plan_autotest.json; kill $SRV
grep -vE "\] ok " out/web/console.txt | tail -25; rm -rf out/web/profile_*
