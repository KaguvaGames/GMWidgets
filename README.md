# GMWidgets

Home screen widgets for Android and iOS, and iOS **Live Activities** with the Dynamic Island, controlled from GameMaker. You describe a widget
with GML structs: most games need no Kotlin, Java or Swift.

```gml
widgets_image_set_sprite("cat", spr_cat);
widgets_define("pet", {
    background: "#2B3A67",
    tap: "open_pet",
    layout: { type: "column", padding: 12, gap: 6, children: [
        { type: "image", image: "cat", weight: 1 },
        { type: "text", text: "{line}", size: 15, bold: true, align: "center" },
        { type: "progress", value: "{energy}", total: 100, color: "#8DE07A" }
    ] }
});
widgets_update("pet", "pet", { line: "I feel great!", energy: 70 }, {
    schedule: [{ at: widgets_time(2 * 3600), data: { line: "I'm hungry...", energy: 30 } }]
});
```

- **Templates** with pictures, text, progress bars, rings, live countdowns and buttons, in small, medium, large and lock screen sizes.
- **Updates** from the game, and **on a schedule** while the game is closed.
- **Taps** open the game with your data. Background buttons work on the home screen without opening it.
- **Live Activities:** start, update, alert and end; lock screen card and every Dynamic Island size.
- **In-game preview** on every platform: design the widget on a PC, with its schedule and buttons.
- **iOS without hand work in Xcode:** the build adds the widget program, the app group and their settings by itself.
- **Custom views:** your own Android layout or SwiftUI view, when a template isn't enough.

## When to use it

**A good choice for:**

- Games with something to look at between visits: a pet, energy, or a timer on the phone's home screen.
- Matches or timers shown on the iPhone's lock screen and Dynamic Island as a Live Activity.

**Better with something else:**

- Only a reminder to come back: a normal phone notification is simpler, and the player has no widget to add.
- News that changes on your server while the game is closed: updates sent by a server are described but not built in.
- Computer and web games: only a preview works there. For a small game window on the desktop, use GMWindow.

## What works where

| | Android 5+ | iOS 16.2+ | Windows, macOS, Linux, HTML5 |
|---|---|---|---|
| Home screen widgets | yes | yes | preview only: calls answer `NotSupported` |
| Lock screen widgets | no | yes | preview |
| Schedule, countdowns | yes | yes | preview |
| Background buttons | yes | iOS 17+ | preview |
| The game asks to add a widget | Android 8+ | no (iOS has no such request) | no |
| Live Activities, Dynamic Island | no | yes | preview |

Live Activities updated by a server (push) are described in [docs/LIVE_PUSH.md](docs/LIVE_PUSH.md), not built in.

## Start

1. Import the extension `GMWidgets`, `ExtensionCore`, and the scripts of the folder *GMWidgets* into your game.
2. Switch on your widgets in the options of GMWidgets: id, title, sizes.
3. iOS only: read "What you do" in [docs/IOS_SETUP.md](docs/IOS_SETUP.md), about signing and the app group.

| | |
|---|---|
| [docs/GUIDE.md](docs/GUIDE.md) | from the first widget to Live Activities, and the limits of each system |
| [docs/TEMPLATES.md](docs/TEMPLATES.md) | every node and key |
| [docs/API.md](docs/API.md) | every function |
| [docs/IOS_SETUP.md](docs/IOS_SETUP.md) | the widget program, signing, problems |
| [docs/CUSTOM.md](docs/CUSTOM.md) | your own native views |
| [docs/TESTING.md](docs/TESTING.md) | the autotest and the build scripts |

GMWidgets: free to use, also in games you sell. Your game's credits must say "Uses GMWidgets by Kaguva Games". See [LICENSE](LICENSE).

The demo has a virtual pet for the home screen, a match timer as a Live Activity, and a page with all sizes and the schedule.

## Status

Version 1.0.0, tested on 2026-12-12 with GameMaker 2024.14.4. Autotest also passed on an iPhone 13 (2026-12-13).

| Where | Autotest | Also seen working |
|---|---|---|
| Windows | 163 passed | preview of every size |
| macOS | 163 passed | |
| HTML5 (Edge) | 162 passed | |
| Android 15 emulator | 154 passed | on the real home screen: adding a widget from the game, the scheduled look with the game closed, resizing, a background button, a tap that opens the game, an own XML layout |
| iOS 27 simulator | 161 passed | on the real home screen: small and medium widgets, the scheduled look, a background button with the game closed, a tap that opens the game, an own SwiftUI view; Live Activity on the lock screen and in the Dynamic Island (compact, expanded) |
| iPhone 13, iOS 27.2.1 | 161 passed | signed with the app group; Live Activity started, updated and ended. The pet widget shows on its home screen (seen by a person) |
| Pixel 9 | 154 passed | by a person on 2026-12-23: adding the widget from the game, the scheduled look with the game closed, widening it, the Feed button without opening the game (also after Android had stopped the game), Play and the picture opening the game |

Not tested: TestFlight; the lock screen widget sizes on iOS; older Android versions; Linux (it
uses the same preview code as the other desktops).

## Support

GMWidgets is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.
