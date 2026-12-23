#!/bin/bash
# Tests the demo APK (Autotest config) on the Mac's Android emulator: the autotest, then a widget on the home screen:
#     bash tools/mac/wg_emu.sh <apk> [work folder]
# Uses the emulator of ~/tools/emu_start.sh and its lock (~/emu/.lock): one user at a time.
set -u
APK="$1"; OUT="${2:-/tmp/gmx_gmwidgets_emu}"; P=com.kaguva.gmwidgets
export JAVA_HOME=~/tools/jdk17/Contents/Home ANDROID_HOME=~/Library/Android/sdk
A="$ANDROID_HOME/platform-tools/adb -s emulator-5554"; L=~/emu/.lock
rm -rf "$OUT"; mkdir -p "$OUT" ~/emu
for i in $(seq 1 2000); do mkdir $L 2>/dev/null && break; P0=$(cat $L/pid 2>/dev/null); [ -n "$P0" ] && ! kill -0 "$P0" 2>/dev/null && rm -rf $L; sleep 5; done
[ -d $L ] && [ ! -f $L/pid ] && echo $$ > $L/pid; [ "$(cat $L/pid 2>/dev/null)" = $$ ] || { echo "emulator busy"; exit 9; }
trap 'rm -rf $L' EXIT
bash ~/tools/emu_start.sh </dev/null > "$OUT/emu_start.txt" 2>&1
shot() { $A exec-out screencap -p > "$OUT/$1.png"; }
ui() { $A shell uiautomator dump /sdcard/gmwg.xml > /dev/null 2>&1; $A exec-out cat /sdcard/gmwg.xml > "$OUT/ui.xml"; }
# the middle of the first element whose text, description or id has $1
find_ui() { ui; python3 - "$OUT/ui.xml" "$1" <<'P'
import re,sys
t=open(sys.argv[1],encoding='utf8',errors='replace').read()
for n in re.findall(r'<node [^>]*>',t):
    if any(sys.argv[2].lower() in v.lower() for v in re.findall(r'(?:text|content-desc|resource-id)="([^"]*)"',n)):
        a=list(map(int,re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',n).groups())); print((a[0]+a[2])//2,(a[1]+a[3])//2); break
P
}
log() { $A logcat -d -v time > "$OUT/log.txt" 2>/dev/null; }
launch() { $A shell monkey -p $P -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1; }
$A shell input keyevent WAKEUP; $A shell wm dismiss-keyguard
$A uninstall $P > /dev/null 2>&1; $A install -r -g "$APK" 2>&1 | tail -1
$A logcat -c; launch
for i in $(seq 1 200); do sleep 3; log; grep -q "GMWG TOUR done" "$OUT/log.txt" && break; done
grep -oE "GMWG (FAIL|RESULT|TOUR).*" "$OUT/log.txt"
grep -E "FATAL|AndroidRuntime: (Caused|java)|E/GMWidgets|W/GMWidgets" "$OUT/log.txt" | head
sleep 2; shot app

echo "== add the widget (the game's own button, then the system's question)"
SIZE=$($A shell wm size | grep -oE "[0-9]+x[0-9]+" | tail -1); W=${SIZE%x*}; H=${SIZE#*x}
# the button is at 360,1050 of the 720x1280 room; the room keeps its shape in the middle of the screen
read X Y <<< $(python3 -c "w,h=$W,$H; k=min(w/720,h/1280); print(int((w-720*k)/2+360*k), int((h-1280*k)/2+1050*k))")
# a game looks at the screen once a frame: hold the press a little
$A shell input swipe $X $Y $X $Y 250; sleep 6; shot pin
B=$(find_ui "Add to home"); echo "system button at: $B"; [ -n "$B" ] && $A shell input tap $B; sleep 4
log; grep -oE "demo: .*|GMWG tap .*" "$OUT/log.txt" | tail -3
shot app_after_pin; $A shell input keyevent HOME; sleep 4; shot home
$A shell dumpsys appwidget > "$OUT/appwidget.txt"; grep -c "$P" "$OUT/appwidget.txt"
$A shell dumpsys alarm | grep -B2 -A6 "gmwidgets.ALARM" | head -24

echo "== the schedule, without the game (the look changes 60 s after the game was left, Android may be up to 10 min late)"
$A shell am kill $P; $A shell pidof $P || echo "the game is closed"
for i in $(seq 1 50); do [ -n "$(find_ui "Scheduled look")" ] && { echo "the scheduled look is on the home screen after $((i * 15)) s at most"; break; }; sleep 12; done
shot home_scheduled

echo "== the medium size, its background button and a tap that opens the game"
# the first size of the demo's pet is small: hold it and pull its right edge, like a player
R=$(python3 - "$OUT/ui.xml" <<'P2'
import re,sys
t=open(sys.argv[1],encoding='utf8',errors='replace').read()
for n in re.findall(r'<node [^>]*>',t):
    if 'AppWidgetHostView' in n or 'content-desc="Mochi"' in n:
        print(*re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',n).groups()); break
P2
)
echo "widget at: $R"; read X1 Y1 X2 Y2 <<< "$R"
if [ -n "$R" ]; then
    MX=$(((X1 + X2) / 2)); MY=$(((Y1 + Y2) / 2))
    $A shell input swipe $MX $MY $MX $MY 1200; sleep 2; shot resize0
    $A shell input swipe $((X2 - 4)) $MY $((W - 20)) $MY 900; sleep 2; shot resize1
    $A shell input keyevent BACK; sleep 3; shot home_medium
    B=$(find_ui "Feed"); echo "Feed at: $B"
    if [ -n "$B" ]; then
        $A shell am kill $P; $A shell input tap $B; sleep 6; shot home_fed
        [ -n "$(find_ui "Yum")" ] && echo "the widget shows the fed look" || echo "NO FED LOOK"
        $A shell dumpsys activity activities | grep -m1 -E "topResumedActivity|ResumedActivity"
        $A logcat -c; $A shell input tap $MX $((Y1 + 60)); sleep 25; log; shot opened
        grep -oE "GMWG tap .*" "$OUT/log.txt"
    fi
fi

echo "== a layout of the game's own (wg_care.xml), added from the page with all the sizes"
at() { python3 -c "w,h=$W,$H; k=min(w/720,h/1280); print(int((w-720*k)/2+$1*k), int((h-1280*k)/2+$2*k))"; }
press() { local x y; read x y <<< $(at $1 $2); $A shell input swipe $x $y $x $y 250; sleep 4; }
launch; sleep 25; press 600 1228; press 314 52; shot care_preview; press 360 1138; sleep 4; shot care_pin
B=$(find_ui "Add to home"); echo "system button at: $B"; [ -n "$B" ] && $A shell input tap $B; sleep 4
$A shell input keyevent HOME; sleep 4; shot care_home0
for i in 1 2 3; do [ -n "$(find_ui "Sleep")" ] && { echo "the game's own layout is on the home screen"; break; }; $A shell input swipe $((W * 9 / 10)) $((H * 6 / 10)) $((W / 10)) $((H * 6 / 10)) 250; sleep 3; done
shot care_home
$A shell input keyevent HOME; $A uninstall $P | tail -1
echo "output: $OUT"
