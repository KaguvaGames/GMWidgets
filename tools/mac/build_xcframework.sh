#!/bin/bash
# Builds GMWidgets.xcframework (device + simulator) and puts it, with the widget target's sources and gmwidgets_xcode.rb, into
# iOSSourceFromMac/GMWidgets.zip, the file GameMaker unzips into the Xcode project. Run it on a Mac:
#     bash tools/mac/build_xcframework.sh [log file]
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; LOG="${1:-/tmp/gmwidgets_xcframework.log}"
export PATH="$HOME/tools/bin:$PATH"
EXT="$ROOT/source/GMWidgets_gml/extensions/GMWidgets"
HEAVY=""; [ -x ~/tools/heavy.sh ] && HEAVY=~/tools/heavy.sh
(cd "$EXT/source" && cmake --preset ios-xcframework-release > "$LOG" 2>&1 \
    && $HEAVY cmake --build out/build/ios-xcframework-release --config Release --target package_ios_xcframework >> "$LOG" 2>&1) \
    || { echo "XCFRAMEWORK BUILD FAILED"; grep -E "error" "$LOG" | sort -u | head -30; exit 1; }
grep -E "warning:" "$LOG" | grep -v "has no symbols" | sort -u | head -20
# the widget target compiles the store file too: one source, two programs
STAGE="$(mktemp -d)/GMWidgets.xcframework/WidgetExtension"; mkdir -p "$STAGE"
cp "$EXT"/WidgetExtension/*.swift "$EXT"/WidgetExtension/gmwidgets_xcode.rb "$EXT/source/src/ios/GMWidgetsStore.swift" "$STAGE/"
ZIP="$EXT/iOSSourceFromMac/GMWidgets.zip"
(cd "$STAGE/../.." && zip -q -r "$ZIP" GMWidgets.xcframework)
# GameMaker talks to the library through Objective-C: the Swift module files are not needed, and they clash with a game whose
# project is called GMWidgets too
zip -q -d "$ZIP" '*.swiftmodule/*' > /dev/null
unzip -l "$ZIP" | grep -E "Widget|\.a$|files$"
