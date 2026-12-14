#!/bin/bash
# Builds the whole demo app with the widget program inside, like GameMaker does, for the simulator or a device (unsigned):
#     bash tools/mac/wg_ios_build.sh [work folder] [iphonesimulator|iphoneos] [config]
# Steps: GMWidgets.xcframework -> Igor "ios Package" (makes the Xcode project and a Podfile) -> pod install (runs
# gmwidgets_xcode.rb, which adds the widget target) -> xcodebuild.
# WG_ADD_TARGET=off in front tests the other route: the extension option switched off, and the script run by hand.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${1:-/tmp/gmx_gmwidgets_ios}"; SDK="${2:-iphonesimulator}"; CONFIG="${3:-Autotest}"
export PATH="$HOME/tools/bin:$HOME/.gem/ruby/2.6.0/bin:$PATH" LANG=en_US.UTF-8
RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
HEAVY=""; [ -x ~/tools/heavy.sh ] && HEAVY=~/tools/heavy.sh   # the test Mac runs at most two big builds at once
OUT="$WORK/out"; rm -rf "$WORK"; mkdir -p "$WORK/proj" "$OUT"

echo "== xcframework"
bash "$ROOT/tools/mac/build_xcframework.sh" "$OUT/cmake.log" > "$OUT/xcframework.txt" || { cat "$OUT/xcframework.txt"; exit 1; }

echo "== igor ($(basename "$RT"), $CONFIG)"
cp -R "$ROOT/source/GMWidgets_gml/." "$WORK/proj/"; rm -rf "$WORK/proj/extensions/GMWidgets/source/out"
[ "${WG_ADD_TARGET:-on}" = off ] && perl -0pi -e 's/("%Name": "iosAddTarget",\s*"defaultValue": )"True"/$1"False"/' "$WORK/proj/extensions/GMWidgets/GMWidgets.yy"
(cd "$WORK" && "$RT/bin/igor/osx/arm64/Igor" -j=8 "--project=$WORK/proj/GMWidgets.yyp" "--config=$CONFIG" "--rp=$RT" "--uf=$UF" \
    "--cache=$WORK/cache" "--temp=$WORK/temp" "--of=$WORK/bin/game.ios" "--tf=$WORK/bin/GMWidgets.ipa" -r=VM -- ios Package > "$OUT/igor.log" 2>&1)
XP="$WORK/bin/GMWidgets"
[ -d "$XP/GMWidgets.xcodeproj" ] || { echo "IGOR MADE NO XCODE PROJECT"; grep -iE "error" "$OUT/igor.log" | head -20; exit 1; }
# Igor leaves Fw/ empty when it runs on the Mac itself (the IDE unzips the framework when it builds remotely)
[ -d "$XP/Fw/GMWidgets.xcframework" ] || unzip -q -o "$WORK/proj/extensions/GMWidgets/iOSSourceFromMac/GMWidgets.zip" -d "$XP/Fw"

echo "== pod install (GameMaker's own Podfile)"
(cd "$XP" && pod install > "$OUT/pod.log" 2>&1) || { echo "POD INSTALL FAILED"; tail -30 "$OUT/pod.log"; exit 1; }
grep GMWidgets: "$OUT/pod.log"
if [ "${WG_ADD_TARGET:-on}" = off ]; then
    grep -q GMWidgetsExtension "$XP/GMWidgets.xcodeproj/project.pbxproj" && echo "THE TARGET IS THERE ALREADY"
    echo "== gmwidgets_xcode.rb by hand"; (cd "$XP" && ruby "$(find Fw -name gmwidgets_xcode.rb | head -1)" . ) || exit 1
fi
# a second run must leave the same project
ruby -e 'require "xcodeproj"; p=Xcodeproj::Project.open(ARGV[0]); puts "targets #{p.targets.map(&:name).join(", ")}, objects #{p.objects.count}"' "$XP/GMWidgets.xcodeproj" | tee "$OUT/objects1.txt"
(cd "$XP" && ruby "$(find Fw -name gmwidgets_xcode.rb | head -1)" . ) || exit 1
ruby -e 'require "xcodeproj"; p=Xcodeproj::Project.open(ARGV[0]); puts "targets #{p.targets.map(&:name).join(", ")}, objects #{p.objects.count}"' "$XP/GMWidgets.xcodeproj" > "$OUT/objects2.txt"
cmp -s "$OUT/objects1.txt" "$OUT/objects2.txt" && echo "second run: no change" || { echo "SECOND RUN CHANGED THE PROJECT"; cat "$OUT/objects2.txt"; }

echo "== xcodebuild ($SDK)"
WS=$(ls -d "$XP"/*.xcworkspace 2>/dev/null | head -1)
if [ "$SDK" = iphoneos ]; then DEST="generic/platform=iOS"; SIGN="CODE_SIGNING_ALLOWED=NO"
else DEST="generic/platform=iOS Simulator"
    # signed ad hoc, because the app group needs its entitlement. Without ENABLE_DEBUG_DYLIB=NO Xcode moves the code into a
    # .debug.dylib, and then the simulator's OpenGL frees memory with GameMaker's own delete and crashes.
    SIGN="ENABLE_DEBUG_DYLIB=NO CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= ARCHS=arm64 ONLY_ACTIVE_ARCH=NO"; fi
(cd "$XP" && $HEAVY xcodebuild ${WS:+-workspace "$WS"} $([ -z "$WS" ] && echo "-project GMWidgets.xcodeproj") -scheme GMWidgets -configuration Release -sdk "$SDK" \
    -destination "$DEST" -derivedDataPath "$WORK/dd" $SIGN build > "$OUT/xcodebuild.log" 2>&1)
if ! grep -q "BUILD SUCCEEDED" "$OUT/xcodebuild.log"; then
    echo "XCODEBUILD FAILED"; grep -E "error:|Undefined symbols|referenced from" "$OUT/xcodebuild.log" | sort -u | head -30; exit 1
fi
APP="$WORK/dd/Build/Products/Release-$SDK/GMWidgets.app"; EXT="$APP/PlugIns/GMWidgetsExtension.appex"
echo "build ok: $APP"
[ -d "$EXT" ] || { echo "THE WIDGET PROGRAM IS NOT IN THE APP"; exit 1; }
for f in "$APP" "$EXT"; do
    b=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$f/Info.plist")
    echo "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$f/Info.plist") $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$f/Info.plist") group $(/usr/libexec/PlistBuddy -c 'Print :GMWidgetsAppGroup' "$f/Info.plist") $(lipo -archs "$f/$b")"
done
ls "$APP/PlugIns"; [ -z "$(find "$APP" -name "*.swift")" ] || echo "SWIFT FILES LEFT IN THE APP"
