// The demo's own rules and drawing helpers. Nothing here is part of GMWidgets.

#macro WG_INK $402A1E
#macro WG_PAPER $E4EFF7
#macro WG_ORANGE $4A78F0
#macro WG_BLUE $CF6A5A
#macro WG_PET_FILE "gmwidgets_demo_pet.json"

// ---- the pet: full energy lasts 10 hours, also while the game is closed ----

function wg_pet_load() {
	global.wg_pet = { energy: 70, hearts: 3, stamp: widgets_time() };
	if (file_exists(WG_PET_FILE)) {
		var _b = buffer_load(WG_PET_FILE);
		try {
			var _p = json_parse(buffer_read(_b, buffer_text));
			if (is_struct(_p) && struct_exists(_p, "stamp")) global.wg_pet = _p;
		} catch (_e) { show_debug_message("new pet"); }
		buffer_delete(_b);
	}
}
function wg_pet_save() {
	var _t = json_stringify(global.wg_pet), _b = buffer_create(string_byte_length(_t), buffer_fixed, 1);
	buffer_write(_b, buffer_text, _t);
	buffer_save(_b, WG_PET_FILE);
	buffer_delete(_b);
}

/// Energy at a moment (0..100)
function wg_pet_energy(_time = widgets_time()) {
	return clamp(global.wg_pet.energy - (_time - global.wg_pet.stamp) / 360, 0, 100);
}

/// What the widget needs to know about a moment
function wg_pet_look(_energy, _hours_ahead = 0) {
	var _hour = (date_get_hour(date_current_datetime()) + _hours_ahead) mod 24;
	var _out = { energy: round(_energy), hearts: global.wg_pet.hearts, sky: (_hour >= 20 || _hour < 7) ? "night" : "day", mood: "happy", line: "I feel great!", bar: "#8BE07A" };
	if (_energy < 25) { _out.mood = "hungry"; _out.line = "I'm so hungry..."; _out.bar = "#FF7A6B"; }
	else if (_energy < 50) { _out.mood = "sleepy"; _out.line = "A snack, please?"; _out.bar = "#FFC94D"; }
	return _out;
}

/// Puts the pet on the home screen: now, and how it will feel in the next hours without the game running
function wg_pet_publish() {
	var _now = widgets_time(), _energy = wg_pet_energy(_now), _later = [];
	for (var _h = 1; _h <= 12; _h++) array_push(_later, { at: _now + _h * 3600, data: wg_pet_look(wg_pet_energy(_now + _h * 3600), _h) });
	if (global.wg_test_soon) array_push(_later, { at: _now + 60, data: { line: "Scheduled look" } });   // the device tests wait for this one: a minute after the player leaves the game
	var _fed = wg_pet_look(min(100, _energy + 30));
	_fed.mood = "excited";
	_fed.line = "Yum! Thank you!";
	widgets_update("care", "care", { mood: _energy > 40 ? "happy" : "hungry", food: _energy / 100, sleep: 0.8, fun: min(1, global.wg_pet.hearts / 10) });
	return widgets_update("pet", "pet", wg_pet_look(_energy), { schedule: _later, states: { fed: _fed } });
}

function wg_pet_feed(_amount) {
	var _p = global.wg_pet;
	_p.energy = min(100, wg_pet_energy() + _amount);
	_p.stamp = widgets_time();
	wg_pet_save();
	wg_pet_publish();
}
function wg_pet_play() {
	var _p = global.wg_pet;
	_p.energy = max(0, wg_pet_energy() - 10);
	_p.hearts++;
	_p.stamp = widgets_time();
	wg_pet_save();
	wg_pet_publish();
}

// ---- the match ----

function wg_match_data() {
	var _m = global.wg_match;
	return { red: _m.red, blue: _m.blue, begins: _m.begins, ends: _m.ends, note: _m.note };
}

// ---- drawing ----

function wg_text(_x, _y, _text, _size, _colour = WG_INK, _bold = false, _halign = fa_left, _width = -1) {
	draw_set_font(_bold ? fnt_wg_bold : fnt_wg);
	draw_set_halign(_halign);
	draw_set_valign(fa_middle);
	var _k = _size * 1.3 / string_height("Mg");
	if (_width > 0) _k = min(_k, _width / max(1, string_width(_text)));
	draw_text_transformed_colour(_x, _y, _text, _k, _k, 0, _colour, _colour, _colour, _colour, 1);
}
function wg_panel(_x, _y, _w, _h, _colour, _r = 24, _alpha = 1) {
	__widgets_draw_panel(_x, _y, _w, _h, _r, _colour, _colour, 90, _alpha);
}
/// A button; true on the frame it is pressed
/// The press is not on the tab bar. Asked at the moment of the press: a finger has no place before it touches.
function wg_press_free() { return device_mouse_y_to_gui(0) < display_get_gui_height() - 104 * display_get_gui_width() / 720; }
function wg_button(_x, _y, _w, _h, _text, _colour = WG_BLUE, _on = true, _icon = -1) {
	var _over = _on && mouse_x >= _x && mouse_y >= _y && mouse_x < _x + _w && mouse_y < _y + _h;
	wg_panel(_x, _y, _w, _h, _on ? (_over && mouse_check_button(mb_left) ? merge_colour(_colour, c_black, 0.2) : _colour) : merge_colour(_colour, c_ltgray, 0.7), 22);
	if (_icon >= 0) {
		draw_sprite_stretched(spr_wg_icons, _icon, _x + 22, _y + _h / 2 - 22, 44, 44);
		wg_text(_x + _w / 2 + 26, _y + _h / 2, _text, 26, c_white, true, fa_center, _w - 100);
	} else wg_text(_x + _w / 2, _y + _h / 2, _text, 26, c_white, true, fa_center, _w - 24);
	return _over && mouse_check_button_pressed(mb_left) && wg_press_free();
}
function wg_toast(_text) {
	global.wg_toast = _text;
	global.wg_toast_time = current_time;
	show_debug_message("demo: " + _text);
}
/// Autotest builds on a phone: says the autotest's result again. A phone's log is shared by every app and soon overwritten, so a
/// test run that ends long after the autotest still finds the result next to the taps.
function wg_report() {
	if (os_get_config() != "Autotest" || !file_exists("gmwidgets_autotest_log.txt")) return;
	var _f = file_text_open_read("gmwidgets_autotest_log.txt");
	for (var _n = 0; _n < 2000 && !file_text_eof(_f); _n++) {
		var _l = file_text_readln(_f);
		if (string_pos("passed ", _l) == 1 || string_pos("FAIL", _l) == 1) show_debug_message("GMWG again " + string_trim(_l));
	}
	file_text_close(_f);
}
function wg_on_tap(_tap) {
	wg_report();
	show_debug_message("GMWG tap " + json_stringify(_tap));
	if (os_get_config() == "Autotest") {
		var _f = file_text_open_append("gmwidgets_autotest_taps.txt");
		file_text_write_string(_f, json_stringify(_tap) + "\n");
		file_text_close(_f);
	}
	var _go = !global.wg_testing;   // the autotest chooses the rooms itself
	switch (_tap.action) {
		case "feed":
			wg_pet_feed(_tap.data.amount);
			wg_toast("Mochi ate an " + _tap.data.food + (_tap.source == "preview" ? " (preview)" : " on the home screen"));
			break;
		case "open_pet": if (_go && room != rm_wg_pet) room_goto(rm_wg_pet); break;
		case "play": wg_pet_play(); wg_toast("Mochi played with you!"); if (_go && room != rm_wg_pet) room_goto(rm_wg_pet); break;
		case "open_match": case "lineup": wg_toast("Opened from the match"); if (_go && room != rm_wg_match) room_goto(rm_wg_match); break;
		default: wg_toast("Tap: " + _tap.action);
	}
}
function wg_autotest_on() {
	// on a phone it runs once for each installation: after that a tap on a widget opens the demo
	if (__widgets_native() && file_exists("gmwidgets_autotest_log.txt")) return false;
	if (os_get_config() == "Autotest" || environment_get_variable("GMWG_AUTOTEST") == "1") return true;
	for (var _i = 0; _i <= parameter_count(); _i++) if (parameter_string(_i) == "-autotest") return true;
	return false;
}
/// Draws an iPhone-like dark piece of wallpaper behind previews
function wg_wallpaper(_x, _y, _w, _h) { __widgets_draw_panel(_x, _y, _w, _h, 32, $7A4A3C, $3A221C, 70, 1); }

// ---- the end of the autotest: a picture of every room, then the game closes (desktop) or stays open (phones, web) ----
function wg_tour_start() {
	global.wg_tour_list = [[rm_wg_pet, "pet"], [rm_wg_match, "match"], [rm_wg_gallery, "gallery"]];
	global.wg_tour_at = 0;
	var _m = global.wg_match;
	_m.red = 2; _m.blue = 1; _m.begins = widgets_time(-75); _m.ends = widgets_time(105); _m.note = "Goal for the Comets!"; _m.running = true;
	wg_pet_publish();
	widgets_update("match", "match", { red: 0, blue: 0, begins: widgets_time(5400), ends: widgets_time(5580), note: "" });
	room_goto(rm_wg_pet);
	global.wg_toast_time = -10000;
	call_later(40, time_source_units_frames, wg_tour_next);
}
function wg_tour_next() {
	screen_save("gmwidgets_autotest_" + global.wg_tour_list[global.wg_tour_at][1] + ".png");
	global.wg_tour_at++;
	if (global.wg_tour_at < array_length(global.wg_tour_list)) {
		room_goto(global.wg_tour_list[global.wg_tour_at][0]);
		call_later(40, time_source_units_frames, wg_tour_next);
		return;
	}
	global.wg_testing = false;
	widgets_set_tap_callback(wg_on_tap);
	if (__widgets_native()) {
		global.wg_test_soon = true;
		wg_pet_publish();
		widgets_update("match", "match", { red: 0, blue: 0, begins: widgets_time(150), ends: widgets_time(330), note: "" });
	}
	if (widgets_is_supported(WidgetsFeature.LiveActivity)) {   // stays on the lock screen for the pictures of the test scripts
		global.wg_match.ends = widgets_time(900);
		global.wg_match.begins = widgets_time(-600);
		global.wg_match.live = widgets_live_start("match", wg_match_data());
	}
	room_goto(rm_wg_pet);
	show_debug_message("GMWG TOUR done");
	var _f = file_text_open_append("gmwidgets_autotest_log.txt");
	file_text_write_string(_f, "TOUR done\n");
	file_text_close(_f);
	if (os_browser == browser_not_a_browser && (os_type == os_windows || os_type == os_macosx || os_type == os_linux)) game_end();
}
