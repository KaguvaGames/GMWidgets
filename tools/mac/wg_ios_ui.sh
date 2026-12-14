#!/bin/bash
# After wg_ios_sim.sh: puts the widget on the simulator's home screen, presses its button and takes pictures of the widget, the
# Dynamic Island and the lock screen (UI test of Apple's home screen app):
#     bash tools/mac/wg_ios_ui.sh [work folder] [test ...]      for example testA_addWidget
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; WORK="${1:-/tmp/gmx_gmwidgets_ios}"; shift 2>/dev/null
HEAVY=""; [ -x ~/tools/heavy.sh ] && HEAVY=~/tools/heavy.sh
OUT="$WORK/out"; T="$WORK/uitest"; mkdir -p "$T"; cp "$HERE/uitest/GMWidgetsUITests.swift" "$T/"
UDID=$(xcrun simctl list devices | grep " gmwidgets_sim (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
[ -d "$T/UITest.xcodeproj" ] || (cd "$T" && GEM_HOME=~/.gem/ruby/2.6.0 ruby -e '
require "xcodeproj"
p = Xcodeproj::Project.new("UITest.xcodeproj")
t = p.new_target(:ui_test_bundle, "UITest", :ios, "16.2", nil, :swift)
t.source_build_phase.add_file_reference(p.main_group.new_reference("GMWidgetsUITests.swift"))
t.build_configurations.each { |c| c.build_settings.merge!("PRODUCT_BUNDLE_IDENTIFIER" => "com.kaguva.gmwidgets.uitest", "SWIFT_VERSION" => "5.0", "GENERATE_INFOPLIST_FILE" => "YES", "CODE_SIGN_IDENTITY" => "-", "TARGETED_DEVICE_FAMILY" => "1") }
p.save
s = Xcodeproj::XCScheme.new; s.add_test_target(t); s.save_as(p.path, "UITest", true)')
ONLY=""; for t in "$@"; do ONLY="$ONLY -only-testing:UITest/GMWidgetsUITests/$t"; done
(cd "$T" && TEST_RUNNER_OUT="$OUT" $HEAVY xcodebuild test -project UITest.xcodeproj -scheme UITest -destination "id=$UDID" -derivedDataPath "$T/dd" $ONLY > "$OUT/uitest.log" 2>&1)
grep -E "GMWG-UI|error:|Test Case.*(passed|failed)|TEST (SUCCEEDED|FAILED)" "$OUT/uitest.log" | head -60
ls "$OUT"/ui_*.png 2>/dev/null
