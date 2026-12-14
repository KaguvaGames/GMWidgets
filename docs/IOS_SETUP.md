# iOS: the widget program, the app group and signing

On iOS a widget is a second small program (a "widget extension") inside the app, with its own bundle id and signing. GameMaker can't make
one, so GMWidgets adds it to the Xcode project during the build. The parts you do yourself are in **What you do**.

## What happens in a build

1. GameMaker writes the Xcode project and puts the extension's files in its `Fw` folder.
2. GameMaker runs `pod install`. A few lines that GMWidgets put in the Podfile (no pod is added) wait until it is done, then run
   `gmwidgets_xcode.rb`.
3. The script adds the target **GMWidgetsExtension** to the project: its Swift files, Info.plist, entitlements, the sizes and titles from
   the extension's options, your team and version numbers, and the step that puts it inside the app.
4. Xcode builds the app with the widget inside.

The build log says `GMWidgets: widget target ready in <game>.xcodeproj (...)`. Running it again changes nothing, so it is safe in every build.

## What you do

**Once on the Mac:** install Xcode and CocoaPods, as for any GameMaker extension with pods.

**Once for each game:**

1. In GameMaker: iOS options > your bundle id and team id. Minimum iOS version 15 or later. The widgets themselves need iOS 16.2; on an
   older iPhone the game runs and `widgets_is_supported()` is false.
2. In the GMWidgets options: the widgets you offer. Leave **App group** as it is (`group.` + your bundle id), unless the game already has one.
3. Signing. Two ids and one group have to exist in your Apple developer account:

| What | Default |
|---|---|
| App id | `com.you.game` with the capability **App Groups** |
| Widget id | `com.you.game.widgets` with the capability **App Groups** |
| App group | `group.com.you.game`, ticked in both |

- **Automatic signing** (GameMaker's default when you only fill in the team): Xcode can make all three. The first time, open the generated
  project in Xcode, choose the target GMWidgetsExtension > Signing & Capabilities, check the team, and build once on a connected iPhone.
- **Manual signing:** on developer.apple.com > Identifiers make the group and both ids, then one provisioning profile for each id. In Xcode
  choose the widget's profile for the target GMWidgetsExtension. GameMaker makes a new project for a clean build, so set it again then, or
  use automatic signing.

**For the App Store:** upload as usual. App Store Connect needs nothing extra for the widget.

## Without CocoaPods, or by hand

Switch off **Add the widget target by itself**, build the project in GameMaker, then on the Mac in the folder with the `.xcodeproj`:

```bash
gem install --user-install xcodeproj
ruby Fw/GMWidgets.xcframework/WidgetExtension/gmwidgets_xcode.rb .
```

No Ruby at all: in Xcode choose File > New > Target > Widget Extension, name it `GMWidgetsExtension`, delete the files Xcode made, add the
Swift files of `Fw/GMWidgets.xcframework/WidgetExtension` to it, and write `GMWidgetsKinds.swift` like the one in the demo's build. Set
minimum iOS 16.2 and Swift 5, add the App Groups capability with the same group, and add `GMWidgetsAppGroup` (the group) and
`GMWidgetsScheme` (`gmwidgets.` + the game's bundle id) to the target's Info.plist.

## If it doesn't work

| What you see | Why |
|---|---|
| `widgets_update` answers `StorageUnavailable` | The app isn't signed with the app group. Check the capability of the app id |
| The widget says "Open the game" for ever | The widget's own id lacks the group, or the game never called `widgets_update` with this id |
| The game isn't in the widget list | Open the game once. Restart the iPhone after the very first install. Check that `PlugIns/GMWidgetsExtension.appex` is in the app |
| Log: `gmwidgets_xcode.rb is missing from the Fw folder` | The extension's `iOSSourceFromMac/GMWidgets.zip` is missing or old: build it with `tools/mac/build_xcframework.sh` |
| "bundle identifier is not prefixed" | The widget id must start with the game's id: change only its ending in the options |
| The widget stays empty or old on the simulator after reinstalling the app | The simulator's widget service is stuck: remove the widgets before you uninstall, or erase the simulator |
| The simulator app crashes at start with "pointer being freed was not allocated" | Build with `ENABLE_DEBUG_DYLIB=NO`, as `tools/mac/wg_ios_build.sh` does. Seen only on the simulator |
| `widgets_live_start` answers `NotAllowed` | The player turned Live Activities off for the game, or the game wasn't in front |

Another extension that also adds its own target works next to this one: the script only touches its own.
