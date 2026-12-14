# Testing

The demo's room `rm_wg_tests` is the autotest. It starts by itself in the config **Autotest**, with the environment variable
`GMWG_AUTOTEST=1`, or with `-autotest`. It writes `gmwidgets_autotest_log.txt` and one picture of each demo room to the save folder. On a
phone it runs once for each installation, then the demo behaves normally.

| Script | What it does |
|---|---|
| `tools/push_windows.sh` | builds on the test PC, runs the autotest, results in `out/windows` |
| `tools/push_mac.sh tools/mac/wg_run_mac.sh` | the same on the Mac |
| `tools/web/run_web.sh` | HTML5 build, name table check, autotest in a headless browser |
| `tools/windows/wg_android.ps1 -Config Autotest` | APK with the debug key (Windows) |
| `tools/mac/wg_emu.sh <apk>` | autotest on the Android emulator, then widgets on the real home screen: add, schedule, resize, buttons, taps |
| `tools/push_mac.sh tools/mac/wg_ios_build.sh` | the whole iOS app with the widget program inside; `<work> iphoneos` for a device (unsigned); `WG_ADD_TARGET=off` tests the by-hand route |
| `tools/mac/wg_ios_test.sh` | the next two in one go, taking turns with the Android emulator, and shuts the simulator down at the end |
| `tools/mac/wg_ios_sim.sh` | runs it in its own simulator and reads the autotest |
| `tools/mac/wg_ios_ui.sh` | after that: adds widgets to the simulator's home screen, presses the buttons, pictures of the Dynamic Island and the lock screen |

All of them build a copy of the project, never the repo folder.

Changing the native side: edit `extensions/GMWidgets/spec.gmidl` and `source/src`, then run `tools/extgen.sh` (it also runs
`tools/gen_project.py`, which writes the extension's options and injections, the Android resources and the project file) and
`tools/mac/build_xcframework.sh`.

## Simulator traps (iOS 27, GameMaker 2024.14)

- An app linked with the iOS 27 SDK stops at start, because GameMaker doesn't use UIKit scenes. `wg_ios_sim.sh` marks the simulator build as
  linked with the iOS 18 SDK. This is only for the simulator test.
- App groups need signing with entitlements, also in the simulator. A signed Release build gets a `.debug.dylib` unless
  `ENABLE_DEBUG_DYLIB=NO`; with it the simulator's OpenGL crashes when it compiles a shader.

## By hand, on real phones

- [ ] Android 12+ and one older phone: add each size, look at it in light and dark mode, resize it, restart the phone.
- [ ] iPhone: the same; the lock screen sizes; StandBy; a Live Activity on a phone without Dynamic Island.
- [ ] iPhone: signing with the app group, and an upload to TestFlight.
- [ ] TalkBack / VoiceOver say the names of the buttons.
