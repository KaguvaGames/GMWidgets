# Functions

<!-- made by tools/gen_api_docs.py from the comments in the scripts -->

## Widgets and Live Activities

### widgets_get_version()


Returns String

### widgets_get_last_error()

What went wrong in the last call, in words ("" when it was Ok). Template mistakes say where: "small[1].color: ...".

Returns String

### widgets_is_supported(feature)

What this device can do. LiveActivity is also false while the player has Live Activities turned off.

- `feature` WidgetsFeature

Returns Bool

### widgets_get_kinds()

The widgets this game offers, from the extension's options (Widget 1..4): an array of { id, title, families }.

Returns Array<Struct>

### widgets_time([seconds_from_now])

A moment as unix time (seconds, UTC), for countdowns, schedules and Live Activities: widgets_time(90) is in a minute and a half.

- `from_now` Real

Returns Real

### widgets_define(name, template)

Registers a template: a struct with a layout for every size it supports ("small", "medium", "large", "lock_rect", ...,
"live" for Live Activities) or one "layout" for all home screen sizes. See docs/TEMPLATES.md. Values may use "{key}" from the data.

- `name` String
- `template` Struct

Returns WidgetsError

### widgets_image_set_sprite(name, sprite, [subimg], [max_size])

Gives the widgets a picture from a sprite. Templates use it by name. Larger pictures are made smaller (max_size, default 512
pixels): phones limit the memory of a widget. Set a name again to replace its picture, then call widgets_update.

- `name` String: Letters, numbers, _ and -
- `sprite` Asset.GMSprite
- `subimg` Real
- `max` Real

Returns WidgetsError

### widgets_image_set_surface(name, surface)

Gives the widgets a picture from a surface: anything the game can draw (a level thumbnail, text in the game's own font).

- `name` String
- `surface` Id.Surface

Returns WidgetsError

### widgets_image_remove(name)


- `name` String

Returns WidgetsError

### widgets_update(kind, template, [data], [options])

Draws a widget: every copy the player has on the home screen changes now, and copies added later show the same.
It stays after the game closes. Call it when something the widget shows changes, and when the player leaves the game.
options.schedule: [{ at: widgets_time(3600), data: { .. } }, ..] changes the widget later without the game running (data is added to
the base data; about 15 minutes is the shortest useful step, phones may be some minutes late).
options.states: { fed: { mood: "happy" } } looks that a background button can switch to with show: "fed".

- `kind` String: A widget id from the extension options
- `template` String|Struct
- `data` Struct
- `options` Struct

Returns WidgetsError

### widgets_clear(kind)

Forgets what the widget shows: it goes back to the "open the game" placeholder.

- `kind` String

Returns WidgetsError

### widgets_get_installed(callback)

Which widgets the player has on the home screen. callback({ success, error, message, widgets: [{ kind, family, width, height }] })

- `callback` Function

Returns WidgetsError

### widgets_request_add(kind, [callback])

Android 8+: the system asks the player to put the widget on the home screen. iOS has no such request (NotSupported): tell the
player to hold the home screen and tap Edit. callback({ success, error, message }): success is true when the widget was added.
Android says nothing when the player closes the request, so the callback then comes when the game is in front again.

- `kind` String
- `callback` Function

Returns WidgetsError

### widgets_set_tap_callback(callback)

callback(tap) runs for every tap on a widget or Live Activity, also the one that started the game and the background buttons
pressed while it was closed (in order). Set it once, at the start of the game. undefined removes it.
tap: { source: "widget" | "live" | "preview", kind, action, data, time (unix), background, launched }.
data is the string or struct the template gave.

- `callback` Function|Undefined

Returns WidgetsError

### widgets_live_start(template, [data], [options])

Starts a Live Activity (lock screen + Dynamic Island). The game must be in front. It stays at most 8 hours.
options.stale_at: the time from which its data is old (widgets_time).

- `template` String|Struct: It needs a "live" layout; "compact_leading", "expanded_bottom".. are for the Dynamic Island
- `data` Struct
- `options` Struct

Returns String. Its id, or "" (widgets_get_last_error)

### widgets_live_update(id, template, [data], [options], [callback])

Changes a Live Activity. options.stale_at as in widgets_live_start; options.alert: { title, body } lights up the screen.
callback({ success, error, message })

- `id` String
- `template` String|Struct
- `data` Struct
- `options` Struct
- `callback` Function

Returns WidgetsError

### widgets_live_end(id, [template], [data], [options], [callback])

Ends a Live Activity. With a template and data it shows that last look. options.dismiss_at: when it leaves the lock screen: a time
(at most 4 hours from now), 0 = now; without it the system decides.

- `id` String
- `template` String|Struct|Undefined
- `data` Struct
- `options` Struct
- `callback` Function

Returns WidgetsError

### widgets_live_list()

The Live Activities of this game, also those from before it was closed: [{ id, name, state }] (WidgetsLiveState).

Returns Array<Struct>

### widgets_live_set_callback(callback)

callback({ id, state }) runs when a Live Activity changes state, for example when the player removes it.

- `callback` Function|Undefined

Returns WidgetsError

### widgets_live_export(template, data)

The "scene" string of a Live Activity look, for a game server that updates it by push (docs/LIVE_PUSH.md). "" when the template is wrong.

- `template` String|Struct
- `data` Struct

Returns String

## In-game preview

### widgets_preview_set_fonts(normal, [bold])

The fonts the preview draws with, -1 = GameMaker's default. Large fonts (40+ points) look best: they are scaled down.

- `normal` Asset.GMFont
- `bold` Asset.GMFont

Returns 

### widgets_preview_height(family, width)

How tall a size is when drawn _width wide

- `family` String
- `width` Real

Returns Real

### widgets_preview_draw(kind, family, x, y, width, [time])

Draws what widgets_update gave to this widget. time (widgets_time): look into the schedule's future.

- `kind` String
- `family` String
- `x` Real
- `y` Real
- `width` Real
- `time` Real

Returns Real. The height it drew, 0 when there is nothing to draw

### widgets_preview_draw_template(template, data, family, x, y, width, [time])

Draws one size of a template with any data, without publishing it.

- `template` String|Struct
- `data` Struct
- `family` String
- `x` Real
- `y` Real
- `width` Real
- `time` Real

Returns Real. The height it drew, 0 when the template has a mistake (widgets_get_last_error)

### widgets_preview_tap(kind, family, x, y, width, px, py)

A press at px, py on a preview drawn with the same values: finds the button there, runs the tap callback like the phone would
(source "preview"), and switches the look when the button has "show". Returns the tap struct, or undefined outside the widget.

- `kind` String
- `family` String
- `x` Real
- `y` Real
- `width` Real
- `px` Real
- `py` Real

Returns Struct|Undefined

### widgets_preview_draw_live(template, data, mode, x, y, width, [time])

Draws a Live Activity: mode "lock" (lock screen card), "compact" and "minimal" (Dynamic Island), "expanded" (held island).

- `template` String|Struct
- `data` Struct
- `mode` String
- `x` Real
- `y` Real
- `width` Real
- `time` Real

Returns Real. The height it drew, 0 on a mistake

## Enums

| WidgetsError | |
|---|---|
| `Ok` 0 | |
| `NotSupported` -1 | this device or platform can't do it |
| `InvalidArgument` -2 | a mistake in the template or the call: `widgets_get_last_error()` |
| `NotFound` -3 | no such widget id, template, picture or Live Activity |
| `StorageUnavailable` -4 | iOS: the app group is missing ([IOS_SETUP.md](IOS_SETUP.md)) |
| `TooLarge` -5 | a picture over 1024 pixels, or a Live Activity over 3.7 KB |
| `NotAllowed` -6 | the player or the system said no |
| `IoError` -7, `Failed` -8 | |

`WidgetsFeature`: `HomeScreen`, `LockScreen`, `BackgroundButtons`, `RequestAdd`, `LiveActivity`, `DynamicIsland`.

`WidgetsLiveState`: `Active`, `Stale`, `Ended`, `Dismissed`.
