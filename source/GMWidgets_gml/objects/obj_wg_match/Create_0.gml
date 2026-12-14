message = "";
/// Draws the new score everywhere: the Live Activity and the home screen widget
refresh = function(_alert = undefined) {
	var _m = global.wg_match;
	if (_m.live != "") {
		var _o = { stale_at: _m.ends + 60 };
		if (!is_undefined(_alert)) _o.alert = { title: "Goal!", body: _alert };
		widgets_live_update(_m.live, "match", wg_match_data(), _o, function(_r) { if (!_r.success) message = _r.message; });
	}
	widgets_update("match", "match", wg_match_data());
};
start = function() {
	var _m = global.wg_match;
	_m.red = 0; _m.blue = 0; _m.running = true;
	_m.begins = widgets_time(); _m.ends = widgets_time(180);
	_m.note = "First minutes, both teams are careful";
	if (_m.live != "") widgets_live_end(_m.live, undefined, {}, { dismiss_at: 0 });
	_m.live = widgets_live_start("match", wg_match_data(), { stale_at: _m.ends + 60 });
	message = _m.live != "" ? "Lock the phone or go to the home screen to see the match" : "Live Activity: " + widgets_get_last_error();
	widgets_update("match", "match", wg_match_data());
};
goal = function(_red) {
	var _m = global.wg_match;
	if (_red) _m.red++; else _m.blue++;
	_m.note = "Goal for the " + (_red ? "Comets" : "Waves") + "!";
	refresh(_m.note);
};
finish = function() {
	var _m = global.wg_match;
	_m.running = false;
	_m.ends = min(_m.ends, widgets_time());
	_m.begins = min(_m.begins, _m.ends - 1);
	_m.note = "Full time";
	if (_m.live != "") widgets_live_end(_m.live, "match", wg_match_data(), { dismiss_at: widgets_time(600) });
	_m.live = "";
	message = "";
	_m.begins = widgets_time(5400); _m.ends = widgets_time(5580);   // the next match, for the home screen
	widgets_update("match", "match", wg_match_data());
};
