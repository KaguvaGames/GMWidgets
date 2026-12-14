# Templates

A template is a struct with a layout for each size:

| Key | What it is | Points (w x h) |
|---|---|---|
| `small` `medium` `large` | home screen | 158x158, 338x158, 338x354 |
| `lock_rect` `lock_circle` `lock_inline` | iOS lock screen: drawn in one colour by the system | 160x72, 72x72, 220x20 |
| `live` | Live Activity on the lock screen (`live_height`: 40 to 160, default 96) | 360 wide |
| `compact_leading` `compact_trailing` `minimal` | Dynamic Island | 56x36, 56x36, 36x36 |
| `expanded_leading` `expanded_trailing` `expanded_center` `expanded_bottom` | Dynamic Island while the player holds it | 84x52, 84x52, 150x52, 330x72 |
| `layout` | used for every home screen size that has no own layout | |
| `background` | behind everything: a colour or `{ color, color2, angle, image, fit }` | |
| `tap` | what a tap outside the buttons does | |
| `tint` | colour of the Dynamic Island's edge | |

Phones have slightly different sizes: the whole picture is scaled to fit. Dynamic Island parts are always on black.

## Data

`"{key}"` is replaced by `data.key`; `"{player.name}"` looks deeper; `"{{"` is a plain brace. A value alone (`value: "{energy}"`) keeps its
type; inside a text it is written out (`"Level {level}"`). Numbers get at most two decimals.

## Nodes

Every node has a `type`. These work on all of them: `width`, `height`, `weight` (share of the free room, default 1), `align`
(`left` `center` `right`), `valign` (`top` `middle` `bottom`), `visible`, `alpha`, `background`, `radius`, `tap`.

| type | Own keys |
|---|---|
| `column`, `row` | `children`, `gap`, `padding`, `padding_x`, `padding_y` |
| `stack` | `children` on top of each other, `padding` |
| `text` | `text`, `size` (14), `color`, `bold`, `lines` (1), `font`: `default` `rounded` `serif` `mono` |
| `image` | `image` (a name), `fit`: `fit` `fill` `stretch`, `pixel` (true = sharp pixel art) |
| `countdown` | `to` (a time), `count_up`, `done_text`, and the keys of `text` |
| `progress` | `value`, `total` (1), `color`, `track`; or `from` and `to` (times): fills by itself |
| `ring` | like `progress`, plus `thickness` |
| `button` | `text`, `image`, `size` (13), `color`, `background` (its colour), `action`, `data` |
| `spacer` | empty room |
| `box` | a coloured box (`background`, `radius`) |
| `custom` | `name`, `values`: your own native view ([CUSTOM.md](CUSTOM.md)) |

Sizes without `width`/`height`: in a column, a text is as high as its lines, a `progress` 8 and a `button` 34; in a row, an `image` or `ring`
is square. Everything else shares what is left by `weight`. If the fixed parts don't fit, they all shrink.

Colours are GameMaker colours (`c_red`) or `"#RRGGBB"` / `"#AARRGGBB"`.

## Taps

`tap: "name"` or:

| Key | |
|---|---|
| `action` | the name your callback gets |
| `data` | a string or a struct |
| `background` | true: react on the home screen without opening the game |
| `show` | with `background`: the state from `options.states` to switch to |
| `label` | what VoiceOver and TalkBack say. A button uses its text |

On a `button`, `background` is its colour, so a background button writes its tap out in full:
`{ type: "button", text: "Feed", background: "#F0784A", tap: { action: "feed", background: true, show: "fed" } }`.

The demo's two templates, with all sizes, are in `scripts/scr_wg_templates`.
