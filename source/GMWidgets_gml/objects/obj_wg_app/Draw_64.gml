if (room == rm_wg_tests) exit;
var _gw = display_get_gui_width(), _gh = display_get_gui_height(), _k = _gw / 720, _h = 104 * _k;
var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
draw_set_colour(c_white);
draw_rectangle(0, _gh - _h, _gw, _gh, false);
var _w = _gw / array_length(tabs);
for (var _i = 0; _i < array_length(tabs); _i++) {
	var _on = room == tabs[_i][0];
	if (_on) wg_panel(_i * _w + 24 * _k, _gh - _h + 16 * _k, _w - 48 * _k, _h - 32 * _k, WG_INK, 30 * _k);
	wg_text((_i + 0.5) * _w, _gh - _h / 2, tabs[_i][1], 26 * _k, _on ? c_white : WG_INK, true, fa_center);
	if (mouse_check_button_pressed(mb_left) && _my >= _gh - _h && floor(_mx / _w) == _i && !_on) room_goto(tabs[_i][0]);
}
var _age = current_time - global.wg_toast_time;
if (_age < 3500) {
	var _a = clamp((3500 - _age) / 400, 0, 1);
	wg_panel(40 * _k, _gh - _h - 84 * _k, _gw - 80 * _k, 64 * _k, WG_INK, 28 * _k, 0.92 * _a);
	if (_a > 0.5) wg_text(_gw / 2, _gh - _h - 52 * _k, global.wg_toast, 24 * _k, c_white, false, fa_center, _gw - 120 * _k);
}
