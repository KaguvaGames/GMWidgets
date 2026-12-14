#!/bin/bash
# Runs the app of wg_ios_build.sh in its own simulator ("gmwidgets_sim"; never a real device) and reads the autotest:
#     bash tools/mac/wg_ios_sim.sh [work folder]
# The simulator stays on for wg_ios_ui.sh (puts widgets on the home screen); "wg_ios_sim.sh <work> off" shuts it down.
set -u
WORK="${1:-/tmp/gmx_gmwidgets_ios}"; OUT="$WORK/out"; SIM=gmwidgets_sim; BUNDLE=com.kaguva.gmwidgets
UDID=$(xcrun simctl list devices | grep " $SIM (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
if [ "${2:-}" = off ]; then [ -n "$UDID" ] && xcrun simctl shutdown "$UDID"; exit 0; fi
APP="$WORK/dd/Build/Products/Release-iphonesimulator/GMWidgets.app"

# iOS 27 stops apps linked with its SDK that don't use UIKit scenes, and GameMaker 2024.14's don't: for this simulator test
# only, mark the program as linked with the iOS 18 SDK and sign it again with the same entitlements.
if ! otool -l "$APP/GMWidgets" | grep -A4 LC_BUILD_VERSION | grep -q "sdk 18.0"; then
    codesign -d --entitlements "$OUT/app.entitlements" --xml "$APP" 2>/dev/null
    vtool -set-build-version 7 15.0 18.0 -replace -output "$APP/GMWidgets.tmp" "$APP/GMWidgets" 2> "$OUT/vtool.log" && mv "$APP/GMWidgets.tmp" "$APP/GMWidgets"
    rm -rf "$APP"/PlugIns/*.xctest "$APP"/PlugIns/*.dSYM
    codesign -f -s - $([ -s "$OUT/app.entitlements" ] && echo "--entitlements $OUT/app.entitlements") "$APP" 2>> "$OUT/vtool.log" || cat "$OUT/vtool.log"
fi
if [ -z "$UDID" ]; then
    RUNTIME=$(xcrun simctl list runtimes | grep -E "^iOS " | grep -v unavailable | tail -1 | sed -E 's/.* - (com\.apple\.[^ ]+).*/\1/')
    TYPE=$(xcrun simctl list devicetypes | grep -E "^iPhone 17 \(" | head -1 | sed -E 's/.*\((com\.apple\.[^)]+)\).*/\1/')
    UDID=$(xcrun simctl create "$SIM" "$TYPE" "$RUNTIME"); echo "created $SIM $UDID ($RUNTIME)"
fi
# A clean phone each time: an uninstall with its widgets still on the home screen left the widget service of iOS 27.2 stuck
xcrun simctl shutdown "$UDID" 2>/dev/null; xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID" 2>/dev/null; xcrun simctl bootstatus "$UDID" -b > /dev/null 2>&1
xcrun simctl install "$UDID" "$APP" || { echo "INSTALL FAILED"; exit 1; }
echo "app group: $(xcrun simctl get_app_container "$UDID" $BUNDLE groups 2>&1)"
xcrun simctl launch --console-pty "$UDID" $BUNDLE > "$OUT/console.log" 2>&1 &
LPID=$!
DATA=$(xcrun simctl get_app_container "$UDID" $BUNDLE data); SECS=0; LOG=""
while [ $SECS -lt 240 ]; do
    sleep 2; SECS=$((SECS + 2))
    LOG=$(find "$DATA" -name gmwidgets_autotest_log.txt 2>/dev/null | head -1)
    [ -n "$LOG" ] && grep -q "TOUR" "$LOG" && break
    kill -0 $LPID 2>/dev/null || { echo "the app ended"; break; }
done
sleep 4; xcrun simctl io "$UDID" screenshot "$OUT/sim_app.png" > /dev/null 2>&1
if [ -n "$LOG" ]; then cp "$(dirname "$LOG")"/gmwidgets_autotest_* "$OUT/"; cat "$LOG"; else echo "NO LOG after ${SECS}s"; tail -30 "$OUT/console.log"; fi
echo "udid $UDID"
