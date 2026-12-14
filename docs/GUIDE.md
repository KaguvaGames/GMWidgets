# Guide

## How it works

1. You describe a look once as a **template** (a GML struct), and give the widgets their pictures.
2. `widgets_update("pet", "pet", data)` puts the data in, works out where everything goes, and hands the phone a finished list of
   shapes, pictures and texts. The phone keeps it and draws it, also when the game is closed.
3. The in-game preview draws the same list, so the widget can be designed on a PC.

A widget never runs your GML. Everything it can do without the game (change later, count down, react to a button) is in what you gave it.

## A first widget

In the extension's options (GMWidgets > WIDGET 1): switch the widget on, give it an **Id** (here `pet`), a title and its sizes. Then:

```gml
// once, at the start of the game
widgets_image_set_sprite("cat", spr_cat);
widgets_define("pet", {
    background: "#2B3A67",
    tap: "open_pet",
    layout: { type: "column", padding: 12, gap: 6, children: [
        { type: "image", image: "cat", weight: 1 },
        { type: "text", text: "{name} is {mood}", size: 15, bold: true, align: "center" },
        { type: "progress", value: "{energy}", total: 100, color: "#8DE07A" }
    ] }
});
widgets_set_tap_callback(function(_tap) {
    if (_tap.action == "open_pet") room_goto(rm_pet);
});

// when something changes, and when the player leaves the game
widgets_update("pet", "pet", { name: "Mochi", mood: "happy", energy: 70 });
```

Check the answer while you develop. A mistake in a template says where it is:

```gml
if (widgets_update("pet", "pet", _data) != WidgetsError.Ok) show_debug_message(widgets_get_last_error());
// pet.small[1].color: expected a colour or "#RRGGBB"
```

## See it on a PC

```gml
var _h = widgets_preview_draw("pet", "small", 40, 40, 300);                        // what widgets_update published
widgets_preview_draw("pet", "small", 40, 40, 300, widgets_time(3600));             // how it looks in an hour
widgets_preview_draw_template("pet", _data, "medium", 40, 400, 600);               // any data, nothing published
if (mouse_check_button_pressed(mb_left)) widgets_preview_tap("pet", "small", 40, 40, 300, mouse_x, mouse_y);
```

`widgets_preview_tap` runs your tap callback like the phone does. The preview uses your game's font (`widgets_preview_set_fonts`), the
phone its own, so leave a little room in text boxes. On Windows, macOS, Linux and HTML5 `widgets_update` checks the template, keeps the
result for the preview and answers `WidgetsError.NotSupported`.

In a browser, a few data keys named like GameMaker functions (`power` is one) get lost, so a template can't find them. This is a limit of
GameMaker's web build; choose another name (`strength`) if you use the preview there.

## Change later, without the game

```gml
widgets_update("pet", "pet", _now_data, { schedule: [
    { at: widgets_time(2 * 3600), data: { mood: "hungry", energy: 40 } },
    { at: widgets_time(6 * 3600), data: { mood: "sleepy", energy: 10 } }
] });
```

Each entry's data is added to the first data. Both phones decide the exact moment: plan for steps of 15 minutes or more, and for some
minutes of delay. On Android the change is exact only if your game may set exact alarms (see [Android](#android)).

For a clock, don't publish every second: a `countdown` node, and a `progress` or `ring` with `from` and `to`, move by themselves.

## Buttons

- A tap **opens the game** and the callback gets `{ source, kind, action, data, time, background, launched }`. `launched` is true when the
  tap started the game.
- With `tap: { action: "feed", background: true, show: "fed" }` the button works **on the home screen**. The widget switches to the look
  `options.states.fed`, and the callback gets the tap the next time the game runs, with the time it happened. The look stays until the
  game publishes again.

```gml
widgets_update("pet", "pet", _data, { states: { fed: { mood: "excited", energy: 100 } } });
```

Set the callback at the start of the game, before anything slow: the taps wait for it. On iOS the small size and the lock screen sizes
have room for one tap only: the template's `tap`, or else the first button. Background buttons need iOS 17; on iOS 16 they open the game.

## Put it on the home screen

```gml
if (widgets_is_supported(WidgetsFeature.RequestAdd))
    widgets_request_add("pet", function(_r) { if (_r.success) show_message_async("Done!"); });
else if (widgets_is_supported())
    show_help("Hold the home screen, tap Edit, and pick the game");                // iOS has no such request
```

`widgets_get_installed(callback)` says which widgets the player has.

## Live Activities (iOS 16.2+)

```gml
global.match = widgets_live_start("match", { red: 0, blue: 0, begins: widgets_time(), ends: widgets_time(900), note: "Kick-off" });
widgets_live_update(global.match, "match", _data, { alert: { title: "Goal!", body: "2 - 1" } });
widgets_live_end(global.match, "match", _final, { dismiss_at: widgets_time(600) });
```

- The game must be in front to start one. iOS ends it after 8 hours.
- iOS pauses a game soon after the player leaves it, so the game can't update the card from then on. Let a `countdown` and a `progress`
  with `from`/`to` do the moving, or use a server ([LIVE_PUSH.md](LIVE_PUSH.md)).
- The whole look may take about 3.7 KB (compressed); pictures don't count, they are stored on the phone. More is `TooLarge`.
- iOS asks the player once, on the lock screen, whether the game may show Live Activities.
- After a restart of the game, `widgets_live_list()` gives the ids that are still there.

Design it on a PC with `widgets_preview_draw_live(template, data, "lock" | "compact" | "minimal" | "expanded", x, y, width)`.

## Pictures

`widgets_image_set_sprite(name, sprite)` or `widgets_image_set_surface(name, surface)`. They stay on the phone. 512 pixels is the default
limit, because both phones limit the memory of a widget. For text in the game's own font, draw it to a surface and use it as a picture.

## Android

- Works from Android 5; adding from the game needs Android 8, rounded corners by the system Android 12.
- Scheduled changes: up to Android 11 they are exact. From Android 12 the game needs the permission `SCHEDULE_EXACT_ALARM` for that, which
  the extension **doesn't** ask for (Google Play limits it); without it the system may be up to 10 minutes late.
- Widgets come back by themselves after a phone restart or a game update.
- A `progress` with `from`/`to` moves in steps, not smoothly.
- There are no lock screen sizes and no Live Activities.

## iOS

Widgets are a second small program inside the app. The build adds it for you, but signing and the app group need attention:
[IOS_SETUP.md](IOS_SETUP.md).
