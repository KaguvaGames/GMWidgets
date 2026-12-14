// The autotest: runs by itself with the Autotest config, GMWG_AUTOTEST=1 or -autotest. One test step runs per Draw event, so that
// surfaces and callbacks work like in a game. Writes gmwidgets_autotest_log.txt and pictures of the demo, then closes the game.
passes = 0; fails = 0; log = ""; step = 0; wait = 0; calls = 0; reply = undefined; taps = []; finished = false;
native = __widgets_native();
good = native ? WidgetsError.Ok : WidgetsError.NotSupported;   // the answer of a correct call
surf = -1;

check = function(_name, _ok, _info = "") {
	if (_ok) passes++; else fails++;
	var _l = (_ok ? "ok    " : "FAIL  ") + _name + (_ok ? "" : "   <- " + string(_info));
	log += _l + "\n";
	show_debug_message("GMWG " + _l);
};
equal = function(_name, _got, _want) { check(_name, _got == _want, "got " + string(_got) + ", want " + string(_want)); };
near = function(_name, _got, _want, _by) { check(_name, abs(_got - _want) <= _by, "got " + string(_got) + ", want " + string(_want)); };
/// Elements of one size of a template, or undefined
els = function(_layout, _data = {}, _family = "small") {
	var _pass = new __WidgetsPass(_data), _t = {};
	struct_set(_t, _family, _layout);
	var _f = __widgets_resolve(_t, _family, _pass);
	last_err = _pass.err;
	return is_undefined(_f) ? undefined : _f.els;
};
box = function(_name, _e, _x, _y, _w, _h) {
	check(_name, abs(_e.x - _x) < 0.02 && abs(_e.y - _y) < 0.02 && abs(_e.w - _w) < 0.02 && abs(_e.h - _h) < 0.02,
		"got " + string([_e.x, _e.y, _e.w, _e.h]) + ", want " + string([_x, _y, _w, _h]));
};
/// The template is refused with a message that has _part
refused = function(_name, _layout, _data, _part) {
	var _e = els(_layout, _data);
	check(_name, is_undefined(_e) && string_pos(_part, last_err) > 0, "message: \"" + last_err + "\"");
};
save_log = function() {
	var _f = file_text_open_write("gmwidgets_autotest_log.txt");
	file_text_write_string(_f, log);
	file_text_close(_f);
};
/// Draws on a fresh 400x400 surface
on_surface = function(_draw) {
	if (!surface_exists(surf)) surf = surface_create(400, 400);
	surface_set_target(surf);
	draw_clear_alpha(c_black, 0);
	_draw();
	surface_reset_target();
};
/// Draws one layout as a small widget, 2 pixels for a point unless _w says otherwise
show = function(_layout, _w = 316, _time = undefined, _bg = undefined) {
	show_t = { small: _layout };
	if (!is_undefined(_bg)) show_t.background = _bg;
	show_w = _w; show_time = _time;
	on_surface(function() { show_h = widgets_preview_draw_template(show_t, {}, "small", 0, 0, show_w, show_time); });
	if (show_h == 0) check("draws", false, widgets_get_last_error());
};
pixel = function(_x, _y) { var _p = surface_getpixel_ext(surf, _x, _y); return [_p & 255, (_p >> 8) & 255, (_p >> 16) & 255, (_p >> 24) & 255]; };
is_pixel = function(_name, _x, _y, _r, _g, _b, _tol = 4) {
	var _p = pixel(_x, _y);
	check(_name, abs(_p[0] - _r) <= _tol && abs(_p[1] - _g) <= _tol && abs(_p[2] - _b) <= _tol && _p[3] > 250, "got " + string(_p));
};
ink = function(_x1, _y1, _x2, _y2) {   // painted pixels in an area
	// in one read: thousands of surface_getpixel calls take minutes on an Android emulator
	var _sw = surface_get_width(surf), _sh = surface_get_height(surf), _n = 0;
	var _buf = buffer_create(_sw * _sh * 4, buffer_fixed, 1);
	buffer_get_surface(_buf, surf, 0);
	for (var _yy = _y1; _yy < min(_y2, _sh); _yy += 2) for (var _xx = _x1; _xx < min(_x2, _sw); _xx += 2) if (buffer_peek(_buf, (_yy * _sw + _xx) * 4 + 3, buffer_u8) > 100) _n++;
	buffer_delete(_buf);
	return _n;
};

steps = [
// ---- information -------------------------------------------------------------------------------------------------------
function() {
	log += "GMWidgets " + widgets_get_version() + ", GameMaker " + GM_runtime_version + ", os " + string(os_type) + ", native " + string(native) + "\n";
	equal("version", widgets_get_version(), "1.0.0");
	var _k = widgets_get_kinds();
	equal("kinds from the options", array_length(_k), 3);
	if (array_length(_k) == 3) {
		equal("kind 1", _k[0].id, "pet");
		equal("kind 2", _k[1].id, "match");
		equal("kind 3", _k[2].id, "care");
		equal("title", _k[0].title, "Mochi");
		check("sizes", array_length(_k[0].families) == 5 && _k[0].families[3] == "lock_rect", _k[0].families);
	}
	if (!native) {
		for (var _i = 0; _i < 6; _i++) check("feature " + string(_i) + " is false here", !widgets_is_supported(_i));
		equal("no live activities here", array_length(widgets_live_list()), 0);
	}
	var _t = widgets_time();
	check("time is after 2026", _t > 1767225600 && _t < 4102444800, _t);
	near("time from now", widgets_time(90) - widgets_time(), 90, 0.05);
	var _now = environment_get_variable("GMWG_NOW");
	for (var _i = 0; _i <= parameter_count(); _i++) if (string_pos("-now=", parameter_string(_i)) == 1) _now = string_delete(parameter_string(_i), 1, 5);
	if (string_digits(_now) != "") check("time is the real unix time", abs(_t - real(_now)) < 900, string(_t) + " vs " + _now);
	return true;
},
// ---- binding -----------------------------------------------------------------------------------------------------------
function() {
	var _p = new __WidgetsPass({ n: 5, f: 2.5, s: "hi", b: true, deep: { er: { v: 7 } }, list: [1, 2] });
	check("bind: whole value stays a number", is_numeric(_p.bind("{n}", "")) && _p.bind("{n}", "") == 5);
	check("bind: whole array", is_array(_p.bind("{list}", "")));
	equal("bind: in a text", _p.bind("a {n} b {f} {s}", ""), "a 5 b 2.5 hi");
	equal("bind: nested", _p.bind("{deep.er.v}", ""), 7);
	equal("bind: two values side by side", _p.bind("{n}{n}", ""), "55");
	equal("bind: written braces", _p.bind("{{n}} {n}", ""), "{n} 5");
	equal("bind: no braces", _p.bind("plain", ""), "plain");
	equal("bind: no mistake so far", _p.err, "");
	_p.bind("x {nope}", "here");
	check("bind: missing key is named", string_pos("here", _p.err) == 1 && string_pos("nope", _p.err) > 0, _p.err);
	_p.err = ""; _p.bind("a {n", "w"); check("bind: open brace", _p.err != "");
	equal("number text 3", __widgets_number_text(3), "3");
	equal("number text 2.50", __widgets_number_text(2.5), "2.5");
	equal("number text -0.25", __widgets_number_text(-0.25), "-0.25");
	equal("colour from GameMaker", __widgets_color(make_colour_rgb(255, 128, 1)), "#FFFF8001");
	equal("colour with alpha", __widgets_color(c_white, 0.5), "#80FFFFFF");
	equal("colour text", __widgets_color("#a0b1c2"), "#FFA0B1C2");
	equal("colour text with alpha", __widgets_color("#80FFFFFF", 0.5), "#40FFFFFF");
	check("colour: bad texts", is_undefined(__widgets_color("red")) && is_undefined(__widgets_color("#12345")) && is_undefined(__widgets_color("#GG0000")));
	equal("clock 0", __widgets_clock_text(0), "0:00");
	equal("clock 75", __widgets_clock_text(75), "1:15");
	equal("clock 3700", __widgets_clock_text(3700), "1:01:40");
	equal("clock below zero", __widgets_clock_text(-5), "0:00");
	return true;
},
// ---- layout (small = 158 x 158) ----------------------------------------------------------------------------------------
function() {
	var _b = function(_o = {}) { _o.type = "box"; _o.background = c_red; return _o; };
	var _e = els({ type: "column", children: [_b(), _b({ weight: 3 }), _b({ height: 38 })] });
	box("column: weight 1", _e[0], 0, 0, 158, 30);
	box("column: weight 3", _e[1], 0, 30, 158, 90);
	box("column: fixed height", _e[2], 0, 120, 158, 38);
	_e = els({ type: "row", padding: 10, gap: 6, children: [_b(), _b()] });
	box("row: padding and gap", _e[0], 10, 10, 66, 138);
	box("row: second", _e[1], 82, 10, 66, 138);
	_e = els({ type: "column", children: [_b({ height: 200 }), _b({ height: 116 })] });
	box("too tall: everything shrinks", _e[0], 0, 0, 158, 100);
	box("too tall: second", _e[1], 0, 100, 158, 58);
	_e = els({ type: "stack", children: [_b({ width: 40, height: 20 }), _b({ width: 40, height: 20, align: "right", valign: "bottom" }), _b({ width: 40, align: "left" })] });
	box("stack: centered", _e[0], 59, 69, 40, 20);
	box("stack: right bottom", _e[1], 118, 138, 40, 20);
	box("stack: left, full height", _e[2], 0, 0, 40, 158);
	_e = els({ type: "column", gap: 10, children: [_b(), _b({ visible: "{off}" }), _b()] }, { off: false });
	equal("data: a key named like a built-in variable", __widgets_lookup({ a: { visible: 3, score: 4 } }, "a.visible"), 3);
	equal("hidden nodes take no room", array_length(_e), 2);
	box("hidden: no gap either", _e[1], 0, 84, 158, 74);
	_e = els({ type: "column", children: [{ type: "text", text: "Lv {lv}", size: 20, align: "right", bold: true }, { type: "spacer" }, { type: "progress", value: 30, total: 120 }] }, { lv: 4 });
	equal("text: bound", _e[0].s, "Lv 4");
	check("text: style", _e[0].z == 20 && _e[0].al == 2 && _e[0].wt == 1 && _e[0].h == 25 && _e[0].c == "#FFFFFFFF", _e[0]);
	check("progress: value of total", _e[1].v == 0.25 && _e[1].h == 8 && _e[1].y == 150 && _e[1].r == 4, _e[1]);
	_e = els({ type: "row", height: 30, children: [{ type: "image", image: "icon_apple" }, { type: "text", text: "x" }] });
	box("row: an image is square", _e[0], 0, 64, 30, 30);
	_e = els({ type: "button", text: "Go", action: "go", data: { level: 3 }, background: "#112233", height: 34 });
	check("button: panel, text, tap", array_length(_e) == 3 && _e[0].t == "rect" && _e[1].t == "txt" && _e[2].t == "tap", last_err);
	check("button: tap data as JSON", _e[2].a == "go" && json_parse(_e[2].d).level == 3, _e[2]);
	check("button: its text is the name for screen readers", _e[2].l == _e[1].s, _e[2]);
	_e = els({ type: "column", tap: "outer", children: [{ type: "button", text: "in", action: "inner" }] });
	check("taps: the child comes last", _e[0].a == "outer" && _e[array_length(_e) - 1].a == "inner", _e);
	_e = els({ type: "ring", value: 0.5, width: 50, height: 50 });
	check("ring: thickness", _e[0].k == 6 && _e[0].v == 0.5, _e[0]);
	_e = els({ type: "countdown", to: 1000, count_up: true, done_text: "now" });
	check("countdown", _e[0].to == 1000 && _e[0].up && _e[0].done == "now", _e[0]);
	_e = els({ type: "custom", name: "mine", values: { title: "Lv {n}", hp: "{n}" } }, { n: 9 });
	check("custom: values", _e[0].n == "mine" && _e[0].d.title == "Lv 9" && _e[0].d.hp == 9, _e[0]);
	return true;
},
// ---- mistakes in templates ---------------------------------------------------------------------------------------------
function() {
	refused("mistake: unknown type", { type: "colum" }, {}, "unknown type");
	refused("mistake: no type", { text: "x" }, {}, "type");
	refused("mistake: place in the template", { type: "column", children: [{ type: "box" }, { type: "text", text: "{hp}" }] }, {}, "small[1].text");
	refused("mistake: missing data", { type: "text", text: "{hp}" }, {}, "hp");
	refused("mistake: colour", { type: "text", text: "x", color: "red" }, {}, "color");
	refused("mistake: number", { type: "text", text: "x", size: "big" }, {}, "expected a number");
	refused("mistake: align", { type: "text", text: "x", align: "middle" }, {}, "align");
	refused("mistake: fit", { type: "image", image: "icon_apple", fit: "cover" }, {}, "fit");
	refused("mistake: unknown image", { type: "image", image: "nope" }, {}, "nope");
	refused("mistake: countdown without to", { type: "countdown" }, {}, "to");
	refused("mistake: timed bar backwards", { type: "progress", from: 10, to: 5 }, {}, "later");
	refused("mistake: tap without action", { type: "button", text: "x" }, {}, "action");
	refused("mistake: children", { type: "row", children: 5 }, {}, "array");
	var _deep = { type: "box" };
	repeat (20) _deep = { type: "stack", children: [_deep] };
	refused("mistake: nested too deep", _deep, {}, "deep");

	equal("define: no name", widgets_define("", {}), WidgetsError.InvalidArgument);
	equal("define: no size", widgets_define("t", { tap: "x" }), WidgetsError.InvalidArgument);
	equal("define: ok", widgets_define("t", { layout: { type: "text", text: "{v}" } }), WidgetsError.Ok);
	equal("define ok: no words", widgets_get_last_error(), "");
	equal("update: unknown widget", widgets_update("nope", "t", { v: 1 }), WidgetsError.NotFound);
	equal("update: unknown template", widgets_update("pet", "nope"), WidgetsError.NotFound);
	equal("update: missing data", widgets_update("pet", "t"), WidgetsError.InvalidArgument);
	check("update: the words say what", string_pos("\"v\"", widgets_get_last_error()) > 0, widgets_get_last_error());
	equal("update: schedule without at", widgets_update("pet", "t", { v: 1 }, { schedule: [{ data: {} }] }), WidgetsError.InvalidArgument);
	equal("update: schedule not an array", widgets_update("pet", "t", { v: 1 }, { schedule: 5 }), WidgetsError.InvalidArgument);
	equal("update: too many entries", widgets_update("pet", "t", { v: 1 }, { schedule: array_create(61, { at: 1 }) }), WidgetsError.InvalidArgument);
	equal("update: show without state", widgets_update("pet", { layout: { type: "button", text: "x", tap: { action: "a", background: true, show: "gone" } } }), WidgetsError.InvalidArgument);
	equal("clear: unknown widget", widgets_clear("nope"), WidgetsError.NotFound);
	equal("image: bad name", widgets_image_set_sprite("a b", spr_wg_icons), WidgetsError.InvalidArgument);
	equal("image: no sprite", widgets_image_set_sprite("x", -1), WidgetsError.NotFound);
	equal("image: no surface", widgets_image_set_surface("x", -1), WidgetsError.NotFound);
	equal("image: remove unknown", widgets_image_remove("nope"), WidgetsError.NotFound);
	equal("installed: no function", widgets_get_installed("x"), WidgetsError.InvalidArgument);
	equal("tap callback: no function", widgets_set_tap_callback("x"), WidgetsError.InvalidArgument);
	equal("live: template without live", widgets_live_start("t", { v: 1 }), "");
	check("live: the words say why", string_pos("live", widgets_get_last_error()) > 0, widgets_get_last_error());
	equal("live callback: no function", widgets_live_set_callback("x"), WidgetsError.InvalidArgument);
	equal("preview: nothing published", widgets_preview_draw("match2", "small", 0, 0, 100), 0);
	return true;
},
// ---- the scene a phone gets --------------------------------------------------------------------------------------------
function() {
	equal("update: a correct call", widgets_update("pet", { small: { type: "column", children: [{ type: "text", text: "{v}" }, { type: "image", image: "icon_ball" },
		{ type: "button", text: "b", tap: { action: "hit", data: "{v}", background: true, show: "pressed" } }] }, large: { type: "text", text: "L{v}" } },
		{ v: 1, other: "kept" }, { schedule: [{ at: widgets_time(7200), data: { v: 3 } }, { at: widgets_time(3600), data: { v: 2 } }], states: { pressed: { v: 99 } } }), good);
	var _s = __widgets_state().published.pet;
	equal("scene: entries", array_length(_s.entries), 3);
	check("scene: entries in order of time", _s.entries[0].at == 0 && _s.entries[1].fam.small.els[0].s == "2" && _s.entries[2].fam.small.els[0].s == "3", _s.entries);
	check("scene: only the sizes of the template", struct_exists(_s.entries[0].fam, "large") && !struct_exists(_s.entries[0].fam, "medium"));
	equal("scene: state", _s.states.pressed.fam.small.els[0].s, "99");
	check("scene: pictures it uses", array_length(_s.images) == 1 && _s.images[0] == "icon_ball", _s.images);
	var _j = json_stringify(_s);
	equal("scene: JSON keeps everything", string_length(json_stringify(json_parse(_j))), string_length(_j));
	var _tap = _s.entries[0].fam.small.els[4];
	check("scene: background tap", _tap.t == "tap" && _tap.bg && _tap.show == "pressed" && _tap.d == "1", _tap);

	var _now = widgets_time();
	equal("schedule: now", __widgets_scene_at(_s, _now).small.els[0].s, "1");
	equal("schedule: after an hour", __widgets_scene_at(_s, _now + 3700).small.els[0].s, "2");
	equal("schedule: after two hours", __widgets_scene_at(_s, _now + 9000).small.els[0].s, "3");
	equal("clear: a correct call", widgets_clear("pet"), good);
	equal("clear: the preview is empty too", widgets_preview_draw("pet", "small", 0, 0, 100), 0);

	var _l = widgets_live_export("match", { red: 2, blue: 1, begins: 100, ends: 280, note: "n" });
	var _lv = json_parse(_l);
	check("live: export", struct_exists(_lv.fam, "live") && struct_exists(_lv.fam, "minimal") && _lv.tint == "#FFFFC94D", _l);
	equal("live: height of the template", _lv.fam.live.h, 112);
	log += "      live scene of the demo: " + string(string_byte_length(_l)) + " bytes\n";
	return true;
},
// ---- callbacks: once, on a later frame ---------------------------------------------------------------------------------
function() {
	if (wait == 0) {
		calls = 0;
		equal("installed: a correct call", widgets_get_installed(function(_r) { calls++; reply = _r; }), good);
		equal("callback: not in the same frame", calls, 0);
	}
	if (wait < 60 && (calls == 0 || wait < 5)) return false;
	equal("callback: once", calls, 1);
	check("callback: reply", reply.success == native && reply.error == good && is_array(reply.widgets), reply);
	log += "      installed: " + json_stringify(reply.widgets) + "\n";
	return true;
},
function() {
	if (native) return true;
	if (wait == 0) {
		calls = 0;
		equal("request add: answers", widgets_request_add("pet", function(_r) { calls++; reply = _r; }), WidgetsError.NotSupported);
		equal("live update: answers", widgets_live_update("x", "match", { red: 0, blue: 0, begins: 1, ends: 2, note: "" }, {}, function(_r) { calls += 10; }), WidgetsError.NotSupported);
		equal("live end: answers", widgets_live_end("x", undefined, {}, {}, function(_r) { calls += 100; }), WidgetsError.NotSupported);
		equal("live start: no id", widgets_live_start("match", { red: 0, blue: 0, begins: 1, ends: 2, note: "" }), "");
		equal("request add: unknown widget", widgets_request_add("nope", function(_r) { calls += 1000; }), WidgetsError.NotFound);
	}
	if (wait < 5) return false;
	equal("every callback once, also after a mistake", calls, 1111);
	check("reply: not supported", !reply.success && reply.error == WidgetsError.NotSupported && reply.message != "", reply);
	return true;
},
// ---- the preview: pixels ------------------------------------------------------------------------------------------------
function() {
	draw_set_colour(c_lime); draw_set_alpha(0.5); draw_set_halign(fa_right);
	on_surface(function() {
		height = widgets_preview_draw_template({ background: "#FF0000", small: { type: "column", children: [
			{ type: "box", background: "#0000FF", height: 79 },
			{ type: "progress", value: 0.5, color: "#FFFFFF", track: "#000000", height: 79, radius: 0 }] } }, {}, "small", 20, 30, 316);
	});
	check("draw state comes back", draw_get_colour() == c_lime && abs(draw_get_alpha() - 0.5) < 0.01 && draw_get_halign() == fa_right, [draw_get_colour(), draw_get_alpha(), draw_get_halign(), gpu_get_ztestenable()]);
	draw_set_colour(c_white); draw_set_alpha(1); draw_set_halign(fa_left);
	equal("preview: height", height, 316);
	is_pixel("pixel: blue box", 178, 100, 0, 0, 255);
	is_pixel("pixel: bar, full half", 90, 270, 255, 255, 255);
	is_pixel("pixel: bar, empty half", 270, 270, 0, 0, 0);
	check("pixel: outside is untouched", pixel(10, 100)[3] == 0 && pixel(178, 355)[3] == 0);
	show({ type: "spacer" }, 316, undefined, "#FF0000");
	check("pixel: round corner", pixel(2, 2)[3] == 0 && pixel(313, 313)[3] == 0, pixel(2, 2));
	show({ type: "box", background: "#00FF00", height: 40, valign: "bottom" }, 316, undefined, "#FF0000");
	check("pixel: a panel at the edge is cut too", pixel(2, 313)[3] == 0 && pixel(2, 240)[1] > 250 && pixel(158, 313)[1] > 250, [pixel(2, 313), pixel(2, 240), pixel(158, 313)]);
	is_pixel("pixel: background", 158, 20, 255, 0, 0);
	show({ type: "box", background: { color: "#000000", color2: "#FFFFFF" } }, 200);
	check("pixel: gradient goes down", pixel(100, 10)[0] < 40 && pixel(100, 190)[0] > 215 && abs(pixel(100, 100)[0] - 128) < 14, [pixel(100, 10), pixel(100, 100), pixel(100, 190)]);
	show({ type: "box", background: { color: "#000000", color2: "#FFFFFF", angle: 0 } }, 200);
	check("pixel: gradient to the right", pixel(10, 100)[0] < 40 && pixel(190, 100)[0] > 215, [pixel(10, 100), pixel(190, 100)]);
	show({ type: "ring", value: 0.25, color: "#00FF00", track: "#FF0000", thickness: 20 });
	is_pixel("pixel: ring, first quarter", 256, 60, 0, 255, 0);
	is_pixel("pixel: ring, the rest", 60, 256, 255, 0, 0);
	check("pixel: ring is hollow", pixel(158, 158)[3] == 0);
	return true;
},
function() {
	// a picture made by the game: left half red, right half blue
	var _sf = surface_create(100, 50);
	surface_set_target(_sf);
	draw_clear(c_blue);
	draw_sprite_stretched_ext(spr_wg_room, 0, 0, 0, 1, 1, c_white, 0);
	draw_set_colour(c_red); draw_rectangle(-1, -1, 49, 51, false); draw_set_colour(c_white);
	surface_reset_target();
	equal("image from a surface", widgets_image_set_surface("half", _sf), good);
	surface_free(_sf);
	show({ type: "image", image: "half" }, 200);
	check("image fit: whole picture, centered", pixel(50, 100)[0] > 250 && pixel(150, 100)[2] > 250 && pixel(50, 40)[3] == 0, [pixel(50, 100), pixel(150, 100)]);
	show({ type: "image", image: "half", fit: "fill", radius: 30 }, 200);
	check("image fill: covers, corners cut", pixel(50, 20)[0] > 250 && pixel(150, 180)[2] > 250 && pixel(2, 2)[3] == 0, [pixel(50, 20), pixel(2, 2)]);
	show({ type: "image", image: "half", fit: "stretch" }, 200);
	check("image stretch", pixel(20, 5)[0] > 250 && pixel(180, 195)[2] > 250, [pixel(20, 5), pixel(180, 195)]);
	equal("image remove", widgets_image_remove("half"), good);
	equal("image removed", els({ type: "image", image: "half" }), undefined);

	show({ type: "text", text: "HHHH", size: 30, align: "left" });
	var _l = ink(0, 100, 130, 210), _r = ink(200, 100, 316, 210);
	check("text: left", _l > 100 && _r == 0, [_l, _r]);
	show({ type: "text", text: "HHHH", size: 30, align: "right", valign: "top" });
	check("text: right and top", ink(0, 0, 110, 80) == 0 && ink(200, 0, 316, 80) > 100 && ink(0, 100, 316, 316) == 0);
	show({ type: "text", text: "A very long text that can not fit in one line of a small widget", size: 30 }, 200);
	equal("text: never leaves its box", ink(202, 0, 400, 200), 0);
	show({ type: "countdown", to: 1000, done_text: "DONE DONE", size: 30 }, 316, 900);
	var _a = ink(0, 0, 316, 316);
	show({ type: "countdown", to: 1000, done_text: "DONE DONE", size: 30 }, 316, 1001);
	var _b = ink(0, 0, 316, 316);
	check("countdown: the text at the end", _b > _a * 1.5 && _a > 50, [_a, _b]);
	show({ type: "progress", from: 100, to: 200, color: "#FFFFFF", track: "#000000", radius: 0 }, 200, 175);
	// height 8 of 158, centered? a lone bar fills its cell
	check("timed bar: three quarters", pixel(140, 100)[0] > 250 && pixel(160, 100)[0] < 5, [pixel(140, 100), pixel(160, 100)]);
	return true;
},
function() {
	live_data = { red: 1, blue: 0, begins: 100, ends: 280, note: "note" };
	on_surface(function() {
		live_h = [widgets_preview_draw_live("match", live_data, "lock", 0, 0, 360, 190), widgets_preview_draw_live("match", live_data, "compact", 0, 120, 250, 190),
			widgets_preview_draw_live("match", live_data, "minimal", 0, 170, 160, 190), widgets_preview_draw_live("match", live_data, "expanded", 0, 220, 370, 190)];
	});
	check("live preview: heights", live_h[0] == 112 && live_h[1] == 37 && live_h[2] == 37 && live_h[3] == 148, live_h);
	is_pixel("live preview: the island is black", 125, 125, 0, 0, 0);
	equal("live preview: unknown mode", widgets_preview_draw_live("match", live_data, "huge", 0, 0, 100), 0);
	equal("preview height", widgets_preview_height("medium", 338), 158);
	return true;
},
// ---- taps on the preview -------------------------------------------------------------------------------------------------
function() {
	equal("tap callback: set", widgets_set_tap_callback(function(_t) { array_push(taps, _t); }), good);
	taps = [];
	widgets_update("pet", { tap: { action: "whole", data: "w" }, small: { type: "column", tap: "column", padding: 20, children: [
		{ type: "button", text: "a", tap: { action: "first", data: { n: 5 }, background: true, show: "on" }, height: 40 }, { type: "spacer" }] },
		medium: { type: "spacer" } }, {}, { states: { on: {} } });
	widgets_preview_tap("pet", "small", 100, 100, 158, 100 + 79, 100 + 40);
	widgets_preview_tap("pet", "small", 100, 100, 158, 100 + 79, 100 + 120);
	widgets_preview_tap("pet", "medium", 0, 0, 338, 5, 5);
	equal("tap: outside", widgets_preview_tap("pet", "small", 100, 100, 158, 90, 120), undefined);
	equal("taps heard", array_length(taps), 3);
	if (array_length(taps) == 3) {
		check("tap: the button wins", taps[0].action == "first" && taps[0].background && taps[0].source == "preview" && taps[0].kind == "pet", taps[0]);
		equal("tap: data is a struct again", taps[0].data.n, 5);
		check("tap: the column", taps[1].action == "column" && !taps[1].background, taps[1]);
		check("tap: the whole widget", taps[2].action == "whole" && taps[2].data == "w", taps[2]);
	}
	equal("tap: shows the state", __widgets_state().published.pet.shown, "on");
	return true;
},
// ---- the phone itself ----------------------------------------------------------------------------------------------------
function() {
	if (!native) return true;
	log += "      info: " + widgets_native_info() + "\n";
	check("phone: home screen widgets", widgets_is_supported(WidgetsFeature.HomeScreen));
	equal("phone: publish the pet", wg_pet_publish(), WidgetsError.Ok);
	equal("phone: publish the match", widgets_update("match", "match", wg_match_data()), WidgetsError.Ok);
	equal("phone: picture", widgets_image_set_sprite("icon_clock", spr_wg_icons, 3), WidgetsError.Ok);
	live_ok = widgets_is_supported(WidgetsFeature.LiveActivity);
	log += "      live activities: " + string(live_ok) + "\n";
	if (!live_ok) {
		equal("phone: no live activity", widgets_live_start("match", wg_match_data()), "");
		check("phone: says why", widgets_get_last_error() != "", "");
	}
	return true;
},
function() {
	if (!native || !live_ok) return true;
	if (wait == 0) {
		live_events = 0; calls = 0;
		widgets_live_set_callback(function(_e) { log += "      live event: " + json_stringify(_e) + "\n"; live_events++; });
		global.wg_match.begins = widgets_time(); global.wg_match.ends = widgets_time(180);
		live_id = widgets_live_start("match", wg_match_data(), { stale_at: widgets_time(240) });
		check("live: started", live_id != "", widgets_get_last_error());
		equal("live: in the list", array_length(array_filter(widgets_live_list(), function(_a) { return _a.id == live_id; })), 1);
		equal("live: update is accepted", widgets_live_update(live_id, "match", { red: 3, blue: 2, begins: widgets_time(-60), ends: widgets_time(120), note: "Goal!" }, {}, function(_r) { calls++; reply = _r; }), WidgetsError.Ok);
		equal("live: unknown id", widgets_live_update("nope", "match", wg_match_data(), {}, function(_r) { calls += 10; }), WidgetsError.NotFound);
	}
	if (wait < 300 && calls < 11) return false;
	equal("live: update callbacks, once each", calls, 11);
	check("live: updated", reply.success, reply);
	return true;
},
function() {
	if (!native || !live_ok) return true;
	if (wait == 0) { calls = 0; widgets_live_end(live_id, "match", wg_match_data(), { dismiss_at: 0 }, function(_r) { calls++; reply = _r; }); }
	if (wait < 300 && (calls == 0 || live_events == 0)) return false;
	equal("live: ended", calls, 1);
	check("live: end reply", reply.success, reply);
	check("live: an event came", live_events > 0, live_events);
	return true;
},
function() {
	if (surface_exists(surf)) surface_free(surf);
	log += "passed " + string(passes) + ", failed " + string(fails) + "\n";
	save_log();
	show_debug_message("GMWG RESULT passed " + string(passes) + " failed " + string(fails));
	return true;
}
];
