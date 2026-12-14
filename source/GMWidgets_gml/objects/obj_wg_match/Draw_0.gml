draw_clear(WG_PAPER);
var _m = global.wg_match, _d = wg_match_data();
wg_text(30, 52, "Match", 44, WG_INK, true);
wg_text(690, 52, _m.running ? "playing" : "next match", 24, WG_INK, false, fa_right);

if (wg_button(22, 100, 330, 84, "Start", WG_INK, !_m.running)) start();
if (wg_button(368, 100, 330, 84, "End", WG_INK, _m.running)) finish();
if (wg_button(22, 200, 330, 84, "Comets goal", $4A4AE0, _m.running)) goal(true);
if (wg_button(368, 200, 330, 84, "Waves goal", WG_BLUE, _m.running)) goal(false);
wg_text(360, 318, message, 22, WG_INK, false, fa_center, 660);

wg_text(30, 366, "Lock screen", 28, WG_INK, true);
wg_wallpaper(22, 394, 676, 240);
widgets_preview_draw_live("match", _d, "lock", 44, 416, 632);
wg_text(30, 676, "Dynamic Island", 28, WG_INK, true);
wg_wallpaper(22, 704, 676, 398);
widgets_preview_draw_live("match", _d, "compact", 50, 730, 380);
widgets_preview_draw_live("match", _d, "minimal", 448, 730, 228);
widgets_preview_draw_live("match", _d, "expanded", 60, 820, 600);
