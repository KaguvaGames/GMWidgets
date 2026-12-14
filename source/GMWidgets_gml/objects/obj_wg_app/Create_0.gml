// The start of the demo: one persistent object that owns the taps and the tab bar.
if (instance_number(obj_wg_app) > 1) { instance_destroy(); exit; }
persistent = true;
depth = -1000;
global.wg_toast = "";
global.wg_toast_time = -10000;
global.wg_test_soon = false;
global.wg_match = { red: 0, blue: 0, begins: widgets_time(5400), ends: widgets_time(5580), note: "Kick-off soon", live: "", running: false };
tabs = [[rm_wg_pet, "Pet"], [rm_wg_match, "Match"], [rm_wg_gallery, "All sizes"]];

widgets_preview_set_fonts(fnt_wg, fnt_wg_bold);
wg_define_templates();
wg_pet_load();

// Every tap on a widget comes here: the one that opened the game, and the Feed button pressed while the game was closed.
global.wg_testing = wg_autotest_on();
widgets_set_tap_callback(wg_on_tap);
widgets_live_set_callback(function(_event) {
	show_debug_message("live activity " + _event.id + " state " + string(_event.state));
	if (_event.id == global.wg_match.live && _event.state >= WidgetsLiveState.Ended) global.wg_match.live = "";
});

// a Live Activity from before the game was closed is still ours
var _running = widgets_live_list();
for (var _i = 0; _i < array_length(_running); _i++) if (_running[_i].state == WidgetsLiveState.Active) global.wg_match.live = _running[_i].id;

wg_pet_publish();
widgets_update("match", "match", wg_match_data());
was_paused = false;
if (global.wg_testing) room_goto(rm_wg_tests);
