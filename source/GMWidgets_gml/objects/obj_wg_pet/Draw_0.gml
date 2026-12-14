draw_clear(WG_PAPER);
var _energy = wg_pet_energy(), _look = wg_pet_look(_energy);
wg_text(30, 52, "Mochi", 44, WG_INK, true);
draw_sprite_stretched(spr_wg_icons, 2, 600, 30, 44, 44);
wg_text(690, 52, string(global.wg_pet.hearts), 32, WG_INK, true, fa_right);

// the pet at home
draw_sprite_part(spr_wg_room, _look.sky == "night" ? 1 : 0, 0, 180, 676, 440, 22, 100);
var _mood = hop > 0 ? 3 : (_look.mood == "hungry" ? 1 : (_look.mood == "sleepy" ? 2 : 0));
var _sq = 1 + dsin(current_time / 5) * 0.02, _pw = 300;
draw_sprite_stretched(spr_wg_pet, _mood, 360 - _pw / _sq / 2, 516 - _pw * _sq - abs(dsin(hop * 540)) * 70, _pw / _sq, _pw * _sq);
wg_panel(50, 124, 330, 64, c_white, 28, 0.94);
wg_text(215, 156, _look.line, 24, WG_INK, true, fa_center, 300);
wg_panel(50, 506, 620, 18, c_black, 9, 0.35);
var _c = __widgets_paint(__widgets_color(_look.bar));
if (_energy > 2) wg_panel(50, 506, 620 * _energy / 100, 18, _c[0], 9);

if (wg_button(22, 560, 330, 84, "Feed", WG_ORANGE, true, 0)) { wg_pet_feed(30); hop = 1; }
if (wg_button(368, 560, 330, 84, "Play", WG_BLUE, _energy > 10, 1)) { wg_pet_play(); hop = 1; }

// the same widgets as on the phone's home screen, from the same scene; their buttons work too
wg_text(30, 696, "On the home screen", 28, WG_INK, true);
wg_wallpaper(22, 726, 676, 262);
var _pv = [["small", 40, 754, 206], ["medium", 262, 754, 418]];
for (var _i = 0; _i < 2; _i++) {
	widgets_preview_draw("pet", _pv[_i][0], _pv[_i][1], _pv[_i][2], _pv[_i][3]);
	if (mouse_check_button_pressed(mb_left) && wg_press_free()) widgets_preview_tap("pet", _pv[_i][0], _pv[_i][1], _pv[_i][2], _pv[_i][3], mouse_x, mouse_y);
}

if (widgets_is_supported(WidgetsFeature.RequestAdd)) {
	if (wg_button(22, 1012, 676, 76, "Put Mochi on my home screen", WG_INK)) {
		var _e = widgets_request_add("pet", function(_r) { added_text = _r.success ? "Mochi moved in!" : "Not added"; });
		if (_e != WidgetsError.Ok) added_text = widgets_get_last_error();
	}
} else wg_text(360, 1050, widgets_is_supported() ? "Hold your home screen, tap Edit and add Mochi" : "This is the preview. On a phone, Mochi lives on the home screen.", 22, WG_INK, false, fa_center, 660);
wg_text(360, 1122, added_text, 22, WG_INK, false, fa_center, 660);
