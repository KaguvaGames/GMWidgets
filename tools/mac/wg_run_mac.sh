#!/bin/bash
# Compiles the GMWidgets demo for macOS with Igor (VM) and runs its autotest in the logged-in desktop session.
#     bash tools/mac/wg_run_mac.sh [work folder]
# No library is needed on macOS. Igor then makes and signs the .app, which fails over SSH (the keychain is locked), but the
# game data (assets/game.ios) is done by then and the runner only needs that.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${1:-/tmp/gmx_gmwidgets_mac}"
RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
BIN="$WORK/bin"; OUT="$WORK/out"
rm -rf "$WORK"; mkdir -p "$BIN" "$OUT"
cp -R "$ROOT/source/GMWidgets_gml" "$WORK/proj"   # never build the repo folder: Igor writes beside the project

echo "== igor ($(basename "$RT"))"
(cd "$WORK" && "$RT/bin/igor/osx/arm64/Igor" -j=8 "--project=$WORK/proj/GMWidgets.yyp" --config=Default "--rp=$RT" "--uf=$UF" "--cache=$WORK/cache" "--temp=$WORK/temp" \
    "--of=$BIN/game.ios" "--tf=$BIN/game.zip" -r=VM -- mac PackageZip > "$OUT/igor.log" 2>&1)
if [ ! -f "$BIN/assets/game.ios" ]; then echo "COMPILE FAILED"; grep -E "Error|error" "$OUT/igor.log" | head -20; tail -15 "$OUT/igor.log"; exit 1; fi
echo "build ok"
cp "$BIN/assets/game.ios" "$BIN/game.ios"; cp "$BIN"/assets/options.ini "$BIN"/ 2>/dev/null; DATA="$BIN/game.ios"

echo "== run"
SAVE="$HOME/Library/Application Support/com.yoyogames.macyoyorunner"   # shared by every game started this way: own file names only
rm -f "$SAVE"/gmwidgets_autotest_*
open -n -a "$RT/mac/YoYo Runner.app" --stdout "$OUT/runner.log" --stderr "$OUT/runner.log" --args -game "$DATA" -autotest "-now=$(date +%s)"
sleep 3
SECS=0
while pgrep -f "game $DATA" > /dev/null && [ $SECS -lt 180 ]; do sleep 1; SECS=$((SECS + 1)); done
if pgrep -f "game $DATA" > /dev/null; then pkill -f "game $DATA"; echo "TIMED OUT"; fi
cp "$SAVE"/gmwidgets_autotest_* "$OUT"/ 2>/dev/null
if [ -f "$OUT/gmwidgets_autotest_log.txt" ]; then cat "$OUT/gmwidgets_autotest_log.txt"; else echo "NO gmwidgets_autotest_log.txt (is someone logged in at the Mac?)"; fi
