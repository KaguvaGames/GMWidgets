// GMWidgets layout engine: turns a template (nested GML structs) + data into a flat scene.
//
// A scene is the only thing the phone gets: a list of positioned elements for every widget size. The in-game preview
// (GMWidgets_preview), Android (GMWidgetsRenderer.java) and iOS (GMWidgetsView.swift) draw the same list, so a widget
// designed on a PC looks the same on the phone. Keep the element format below in step in all three.
//
//   rect  {t:"rect", x,y,w,h, c:"#AARRGGBB", [c2, an], [r]}
//   img   {t:"img", x,y,w,h, n:name, fit:"fit"|"fill"|"stretch", [r], [px:true pixel art], [al, va]}
//   txt   {t:"txt", x,y,w,h, s:string, z:size, c, wt:0|1 bold, al:0|1|2, va:0|1|2, ln:lines, f:font}
//   cd    {t:"cd",  x,y,w,h, to, up:bool, z, c, wt, al, va, f, [done]}              a live clock (unix seconds)
//   bar   {t:"bar", x,y,w,h, v:0..1, c, tc:track, r, [from, to]}                    from/to: fills by itself
//   ring  {t:"ring", x,y,w,h, v:0..1, c, tc, k:thickness, [from, to]}
//   tap   {t:"tap", x,y,w,h, a:action, d:data, bg:bool, show:state, l:label}                 an area that reacts to a tap
//   cus   {t:"cus", x,y,w,h, n:name, d:struct}                                      drawn by the game's own native code

/// Size of each area in points: the iOS size on a 6.1" iPhone. Android widgets stretch the scene to their real size.
/// @ignore
function __widgets_families() {
	static _f = {
		small: { w: 158, h: 158 }, medium: { w: 338, h: 158 }, large: { w: 338, h: 354 },
		lock_rect: { w: 160, h: 72 }, lock_circle: { w: 72, h: 72 }, lock_inline: { w: 220, h: 20 },
		live: { w: 360, h: 96 },
		compact_leading: { w: 56, h: 36 }, compact_trailing: { w: 56, h: 36 }, minimal: { w: 36, h: 36 },
		expanded_leading: { w: 84, h: 52 }, expanded_trailing: { w: 84, h: 52 },
		expanded_center: { w: 150, h: 52 }, expanded_bottom: { w: 330, h: 72 }
	};
	return _f;
}
/// @ignore
function __widgets_home_names() { static _n = ["small", "medium", "large", "lock_rect", "lock_circle", "lock_inline"]; return _n; }
/// @ignore
function __widgets_live_names() {
	static _n = ["live", "compact_leading", "compact_trailing", "minimal",
		"expanded_leading", "expanded_trailing", "expanded_center", "expanded_bottom"];
	return _n;
}

// ---- small helpers ----------------------------------------------------------------------------------------------------

/// @ignore
function __widgets_round(_v) { return round(_v * 100) / 100; }

/// @ignore
function __widgets_hex2(_v) {
	static _d = "0123456789ABCDEF";
	_v = clamp(round(_v), 0, 255);
	return string_char_at(_d, (_v div 16) + 1) + string_char_at(_d, (_v mod 16) + 1);
}

/// GameMaker colour (or "#RRGGBB" / "#AARRGGBB") + alpha -> "#AARRGGBB"; undefined when it is neither
/// @ignore
function __widgets_color(_c, _alpha = 1) {
	if (is_string(_c)) {
		_c = string_upper(_c);
		var _n = string_length(_c);
		if (string_char_at(_c, 1) != "#" || (_n != 7 && _n != 9)) return undefined;
		for (var _i = 2; _i <= _n; _i++) if (string_pos(string_char_at(_c, _i), "0123456789ABCDEF") == 0) return undefined;
		if (_n == 7) return "#" + __widgets_hex2(_alpha * 255) + string_copy(_c, 2, 6);
		if (_alpha >= 1) return _c;
		return "#" + __widgets_hex2(__widgets_unhex(_c, 2) * _alpha) + string_copy(_c, 4, 6);
	}
	if (!is_numeric(_c)) return undefined;
	return "#" + __widgets_hex2(_alpha * 255) + __widgets_hex2(color_get_red(_c)) + __widgets_hex2(color_get_green(_c)) + __widgets_hex2(color_get_blue(_c));
}
/// @ignore
function __widgets_unhex(_s, _at) {
	static _d = "0123456789ABCDEF";
	return (string_pos(string_char_at(_s, _at), _d) - 1) * 16 + string_pos(string_char_at(_s, _at + 1), _d) - 1;
}

/// @ignore
function __widgets_number_text(_v) {
	if (is_bool(_v)) return _v ? "true" : "false";
	if (frac(_v) == 0) return string_format(_v, 1, 0);
	var _t = string_format(_v, 1, 2);
	while (string_char_at(_t, string_length(_t)) == "0") _t = string_delete(_t, string_length(_t), 1);
	return _t;
}

/// struct_get that also works in a browser for names GameMaker uses itself, such as "visible": there struct_get can't find them
/// @ignore
function __widgets_get(_struct, _key) {
	static _web = os_browser != browser_not_a_browser;
	var _v = struct_get(_struct, _key);
	if (!is_undefined(_v) || !_web) return _v;
	var _found = { key: _key, value: undefined };
	struct_foreach(_struct, method(_found, function(_name, _val) { if (_name == key) value = _val; }));
	return _found.value;
}
/// "{a.b}" -> the value in the data; undefined when it isn't there
/// @ignore
function __widgets_lookup(_data, _key) {
	var _parts = string_split(_key, ".");
	var _v = _data;
	for (var _i = 0; _i < array_length(_parts); _i++) {
		if (!is_struct(_v)) return undefined;
		_v = __widgets_get(_v, _parts[_i]);
	}
	return _v;
}

// ---- the resolver -----------------------------------------------------------------------------------------------------

/// One resolve pass: the data, the elements so far, and the first mistake found (with the place it is in).
/// @ignore
function __WidgetsPass(_data) constructor {
	data = _data;
	els = [];
	err = "";
	images = {};   // names used: checked against the images the game registered
	depth_now = 0;

	static fail = function(_where, _msg) { if (err == "") err = _where + ": " + _msg; };

	/// Puts the data into a value: "{energy}" alone gives the value itself, inside a text it is written out
	static bind = function(_v, _where) {
		if (!is_string(_v) || string_pos("{", _v) == 0) return _v;
		var _n = string_length(_v);
		if (string_char_at(_v, 1) == "{" && string_char_at(_v, 2) != "{" && string_pos("}", _v) == _n) {
			var _raw = __widgets_lookup(data, string_copy(_v, 2, _n - 2));
			if (is_undefined(_raw)) { fail(_where, "the data has no \"" + string_copy(_v, 2, _n - 2) + "\""); return 0; }
			return _raw;
		}
		var _out = "", _i = 1;
		while (_i <= _n) {
			var _c = string_char_at(_v, _i);
			if (_c == "{") {
				if (string_char_at(_v, _i + 1) == "{") { _out += "{"; _i += 2; continue; }
				var _end = string_pos_ext("}", _v, _i);
				if (_end == 0) { fail(_where, "a { without its } in \"" + _v + "\""); return _v; }
				var _key = string_copy(_v, _i + 1, _end - _i - 1);
				var _val = __widgets_lookup(data, _key);
				if (is_undefined(_val)) { fail(_where, "the data has no \"" + _key + "\""); return _v; }
				_out += is_numeric(_val) ? __widgets_number_text(_val) : string(_val);
				_i = _end + 1;
				continue;
			}
			if (_c == "}" && string_char_at(_v, _i + 1) == "}") { _out += "}"; _i += 2; continue; }
			_out += _c;
			_i++;
		}
		return _out;
	};

	static num = function(_node, _key, _default, _where) {
		if (!struct_exists(_node, _key)) return _default;
		var _v = bind(struct_get(_node, _key), _where + "." + _key);
		if (is_undefined(_v)) return _default;
		if (is_numeric(_v)) return real(_v);
		fail(_where + "." + _key, "expected a number, got \"" + string(_v) + "\"");
		return is_undefined(_default) ? 0 : _default;
	};
	static str = function(_node, _key, _default, _where) {
		if (!struct_exists(_node, _key)) return _default;
		var _v = bind(struct_get(_node, _key), _where + "." + _key);
		if (is_undefined(_v)) return _default;
		return is_numeric(_v) ? __widgets_number_text(_v) : string(_v);
	};
	static flag = function(_node, _key, _default, _where) {
		var _v = __widgets_get(_node, _key);
		if (is_undefined(_v)) return _default;
		_v = bind(_v, _where + "." + _key);
		if (is_numeric(_v)) return _v > 0.5;
		fail(_where + "." + _key, "expected true or false");
		return _default;
	};
	static col = function(_node, _key, _default, _where) {
		var _a = num(_node, "alpha", 1, _where);
		var _v = struct_exists(_node, _key) ? bind(struct_get(_node, _key), _where + "." + _key) : _default;
		if (is_undefined(_v)) return undefined;
		var _c = __widgets_color(_v, _a);
		if (is_undefined(_c)) { fail(_where + "." + _key, "expected a colour or \"#RRGGBB\""); return "#FFFFFFFF"; }
		return _c;
	};
	static halign = function(_node, _default, _where) {
		switch (str(_node, "align", _default, _where)) {
			case "left": return 0;
			case "center": return 1;
			case "right": return 2;
		}
		fail(_where + ".align", "expected \"left\", \"center\" or \"right\"");
		return 0;
	};
	static valign = function(_node, _default, _where) {
		switch (str(_node, "valign", _default, _where)) {
			case "top": return 0;
			case "middle": return 1;
			case "bottom": return 2;
		}
		fail(_where + ".valign", "expected \"top\", \"middle\" or \"bottom\"");
		return 1;
	};

	static image = function(_name, _where) {
		if (_name == "") { fail(_where, "an image needs a name"); return _name; }
		if (!__widgets_image_known(_name)) fail(_where, "no image \"" + _name + "\": call widgets_image_set_sprite first");
		struct_set(images, _name, true);
		return _name;
	};

	/// A panel behind a node: a colour, or { color, color2, angle, alpha, image, fit }
	static panel = function(_bg, _x, _y, _w, _h, _radius, _where) {
		if (!is_struct(_bg)) _bg = { color: _bg };
		var _c = col(_bg, "color", undefined, _where);
		if (!is_undefined(_c)) {
			var _e = { t: "rect", x: __widgets_round(_x), y: __widgets_round(_y), w: __widgets_round(_w), h: __widgets_round(_h), c: _c };
			if (struct_exists(_bg, "color2")) { _e.c2 = col(_bg, "color2", undefined, _where); _e.an = num(_bg, "angle", 90, _where); }
			if (_radius > 0) _e.r = _radius;
			array_push(els, _e);
		}
		if (struct_exists(_bg, "image")) {
			var _e2 = { t: "img", x: __widgets_round(_x), y: __widgets_round(_y), w: __widgets_round(_w), h: __widgets_round(_h),
				n: image(str(_bg, "image", "", _where), _where), fit: str(_bg, "fit", "fill", _where) };
			if (flag(_bg, "pixel", false, _where)) _e2.px = true;
			if (_radius > 0) _e2.r = _radius;
			array_push(els, _e2);
		}
	};

	static tap = function(_t, _x, _y, _w, _h, _where, _name = "") {
		if (is_string(_t)) _t = { action: _t };
		if (!is_struct(_t)) { fail(_where, "tap is an action name or { action, data, background, show, label }"); return; }
		var _d = struct_exists(_t, "data") ? struct_get(_t, "data") : "";
		_d = is_string(_d) ? string(bind(_d, _where + ".data")) : json_stringify(_d);
		var _e = { t: "tap", x: __widgets_round(_x), y: __widgets_round(_y), w: __widgets_round(_w), h: __widgets_round(_h),
			a: str(_t, "action", "", _where), d: _d };
		if (_e.a == "") fail(_where, "a tap needs an action name");
		if (flag(_t, "background", false, _where)) _e.bg = true;
		var _show = str(_t, "show", "", _where);
		if (_show != "") _e.show = _show;
		_name = str(_t, "label", _name, _where);   // what VoiceOver and TalkBack say
		if (_name != "") _e.l = _name;
		array_push(els, _e);
	};

	/// The size a node takes along a column (vertical) or row when the template doesn't say; undefined = shares what is left
	static natural = function(_node, _vertical, _cross, _where) {
		var _key = _vertical ? "height" : "width";
		if (struct_exists(_node, _key)) return num(_node, _key, 0, _where);
		if (struct_exists(_node, "weight")) return undefined;
		switch (_node.type) {
			case "text": case "countdown":
				return _vertical ? num(_node, "size", 14, _where) * 1.25 * num(_node, "lines", 1, _where) : undefined;
			case "progress": return _vertical ? 8 : undefined;
			case "button": return _vertical ? 34 : undefined;
			case "image": case "ring": return _vertical ? undefined : _cross;   // a square icon in a row
		}
		return undefined;
	};

	/// Adds a node and its children inside the cell x, y, w, h
	static add = function(_node, _x, _y, _w, _h, _where) {
		if (err != "") return;
		if (!is_struct(_node) || !struct_exists(_node, "type")) { fail(_where, "expected a struct with a \"type\""); return; }
		if (!flag(_node, "visible", true, _where)) return;
		if (++depth_now > 16) { fail(_where, "nested too deep (16 levels)"); depth_now--; return; }

		// a node smaller than its cell is placed with align / valign
		var _nw = num(_node, "width", _w, _where), _nh = num(_node, "height", _h, _where);
		if (_nw < _w) {
			var _a = halign(_node, "center", _where);
			_x += (_w - _nw) * _a / 2;
			_w = _nw;
		}
		if (_nh < _h) {
			var _a = valign(_node, "middle", _where);
			_y += (_h - _nh) * _a / 2;
			_h = _nh;
		}
		_w = max(0, _w); _h = max(0, _h);

		var _r = min(num(_node, "radius", 0, _where), _w / 2, _h / 2);
		var _t = _node.type;
		if (_t != "button" && struct_exists(_node, "background")) panel(_node.background, _x, _y, _w, _h, _r, _where + ".background");

		var _rx = __widgets_round(_x), _ry = __widgets_round(_y), _rw = __widgets_round(_w), _rh = __widgets_round(_h);
		var _tap_done = false;
		switch (_t) {
			case "column": case "row": case "stack": {
				var _p = num(_node, "padding", 0, _where);
				var _px = num(_node, "padding_x", _p, _where), _py = num(_node, "padding_y", _p, _where);
				var _ix = _x + _px, _iy = _y + _py, _iw = max(0, _w - _px * 2), _ih = max(0, _h - _py * 2);
				// the container's own tap goes first, so its children's taps win
				if (struct_exists(_node, "tap")) { tap(_node.tap, _x, _y, _w, _h, _where + ".tap"); _tap_done = true; }
				var _kids = struct_exists(_node, "children") ? _node.children : [];
				if (!is_array(_kids)) { fail(_where + ".children", "expected an array"); break; }
				if (_t == "stack") {
					for (var _i = 0; _i < array_length(_kids); _i++) add(_kids[_i], _ix, _iy, _iw, _ih, _where + "[" + string(_i) + "]");
					break;
				}
				var _vert = _t == "column", _gap = num(_node, "gap", 0, _where);
				var _sizes = [], _fixed = 0, _weights = 0, _shown = 0;
				for (var _i = 0; _i < array_length(_kids); _i++) {
					var _k = _kids[_i], _kw = _where + "[" + string(_i) + "]";
					if (!is_struct(_k) || !struct_exists(_k, "type")) { fail(_kw, "expected a struct with a \"type\""); break; }
					if (!flag(_k, "visible", true, _kw)) { array_push(_sizes, -1); continue; }
					_shown++;
					var _s = natural(_k, _vert, _vert ? _iw : _ih, _kw);
					array_push(_sizes, _s);
					if (is_undefined(_s)) _weights += max(0, num(_k, "weight", 1, _kw)); else _fixed += _s;
				}
				if (err != "") break;
				var _room = max(0, (_vert ? _ih : _iw) - _gap * max(0, _shown - 1));
				var _shrink = _fixed > _room && _fixed > 0 ? _room / _fixed : 1;    // too much for this size: everything gets smaller
				var _left = max(0, _room - _fixed * _shrink);
				var _at = _vert ? _iy : _ix;
				for (var _i = 0; _i < array_length(_kids); _i++) {
					if (_sizes[_i] == -1) continue;
					var _kw = _where + "[" + string(_i) + "]";
					var _s = is_undefined(_sizes[_i]) ? (_weights > 0 ? _left * max(0, num(_kids[_i], "weight", 1, _kw)) / _weights : 0) : _sizes[_i] * _shrink;
					if (_vert) add(_kids[_i], _ix, _at, _iw, _s, _kw); else add(_kids[_i], _at, _iy, _s, _ih, _kw);
					_at += _s + _gap;
				}
			} break;

			case "spacer": case "box": break;

			case "text": {
				if (!struct_exists(_node, "text")) { fail(_where, "a text node needs \"text\""); break; }
				array_push(els, { t: "txt", x: _rx, y: _ry, w: _rw, h: _rh, s: str(_node, "text", "", _where), z: num(_node, "size", 14, _where),
					c: col(_node, "color", c_white, _where), wt: flag(_node, "bold", false, _where) ? 1 : 0, al: halign(_node, "left", _where),
					va: valign(_node, "middle", _where), ln: max(1, num(_node, "lines", 1, _where)), f: font_name(_node, _where) });
			} break;

			case "countdown": {
				if (!struct_exists(_node, "to")) { fail(_where, "a countdown needs \"to\": a time from widgets_time()"); break; }
				var _e = { t: "cd", x: _rx, y: _ry, w: _rw, h: _rh, to: num(_node, "to", 0, _where), z: num(_node, "size", 14, _where),
					c: col(_node, "color", c_white, _where), wt: flag(_node, "bold", false, _where) ? 1 : 0, al: halign(_node, "left", _where),
					va: valign(_node, "middle", _where), f: font_name(_node, _where), up: flag(_node, "count_up", false, _where) };
				var _done = str(_node, "done_text", "", _where);
				if (_done != "") _e.done = _done;
				array_push(els, _e);
			} break;

			case "image": {
				var _fit = str(_node, "fit", "fit", _where);
				if (_fit != "fit" && _fit != "fill" && _fit != "stretch") fail(_where + ".fit", "expected \"fit\", \"fill\" or \"stretch\"");
				var _e = { t: "img", x: _rx, y: _ry, w: _rw, h: _rh, n: image(str(_node, "image", "", _where), _where), fit: _fit };
				if (_r > 0) _e.r = _r;
				if (flag(_node, "pixel", false, _where)) _e.px = true;
				array_push(els, _e);
			} break;

			case "progress": case "ring": {
				var _ring = _t == "ring";
				var _total = num(_node, "total", 1, _where);
				if (_total == 0) _total = 1;
				var _e = { t: _ring ? "ring" : "bar", x: _rx, y: _ry, w: _rw, h: _rh,
					v: clamp(__widgets_round(num(_node, "value", 0, _where) / _total), 0, 1),
					c: col(_node, "color", c_white, _where), tc: col(_node, "track", "#40FFFFFF", _where) };
				if (_ring) _e.k = num(_node, "thickness", max(3, min(_w, _h) * 0.12), _where);
				else _e.r = __widgets_round(struct_exists(_node, "radius") ? _r : min(_w, _h) / 2);
				if (struct_exists(_node, "from") && struct_exists(_node, "to")) {
					_e.from = num(_node, "from", 0, _where);
					_e.to = num(_node, "to", 0, _where);
					if (_e.to <= _e.from) fail(_where, "\"to\" must be later than \"from\"");
				}
				array_push(els, _e);
			} break;

			case "button": {
				var _br = struct_exists(_node, "radius") ? _r : min(_w, _h) / 2;
				panel(struct_exists(_node, "background") ? _node.background : "#33FFFFFF", _x, _y, _w, _h, _br, _where + ".background");
				var _z = num(_node, "size", 13, _where);
				var _tx = _x + 4, _tw = _w - 8;
				var _txt = str(_node, "text", "", _where);
				if (struct_exists(_node, "image")) {
					var _is = min(_h - 8, _z * 1.6);
					var _ix = _txt == "" ? _x + (_w - _is) / 2 : _x + 10;
					array_push(els, { t: "img", x: __widgets_round(_ix), y: __widgets_round(_y + (_h - _is) / 2), w: __widgets_round(_is), h: __widgets_round(_is),
						n: image(str(_node, "image", "", _where), _where), fit: "fit" });
					if (_txt != "") { _tx = _ix + _is + 4; _tw = _x + _w - 8 - _tx; }
				}
				if (_txt != "") array_push(els, { t: "txt", x: __widgets_round(_tx), y: _ry, w: __widgets_round(max(0, _tw)), h: _rh, s: _txt, z: _z,
					c: col(_node, "color", c_white, _where), wt: flag(_node, "bold", true, _where) ? 1 : 0, al: 1, va: 1, ln: 1, f: font_name(_node, _where) });
				if (!struct_exists(_node, "tap")) {   // action and data may stand on the button itself; "background" is its colour there, so a background tap needs tap: { .. }
						var _short = { action: struct_exists(_node, "action") ? _node.action : "" };
						if (struct_exists(_node, "data")) struct_set(_short, "data", struct_get(_node, "data"));
						tap(_short, _x, _y, _w, _h, _where, _txt);
					}
			} break;

			case "custom": {
				var _vals = {}, _src = struct_exists(_node, "values") ? _node.values : {};
				var _names = struct_get_names(_src);
				for (var _i = 0; _i < array_length(_names); _i++) struct_set(_vals, _names[_i], bind(struct_get(_src, _names[_i]), _where + ".values." + _names[_i]));
				var _nm = str(_node, "name", "", _where);
				if (_nm == "") fail(_where, "a custom node needs the name of your layout / view");
				array_push(els, { t: "cus", x: _rx, y: _ry, w: _rw, h: _rh, n: _nm, d: _vals });
			} break;

			default: fail(_where, "unknown type \"" + string(_t) + "\"");
		}
		if (!_tap_done && struct_exists(_node, "tap")) tap(_node.tap, _x, _y, _w, _h, _where + ".tap", _node.type == "button" ? str(_node, "text", "", _where) : "");
		depth_now--;
	};

	static font_name = function(_node, _where) {
		var _f = str(_node, "font", "default", _where);
		if (_f != "default" && _f != "rounded" && _f != "serif" && _f != "mono") fail(_where + ".font", "expected \"default\", \"rounded\", \"serif\" or \"mono\"");
		return _f;
	};
}

/// Resolves one size of a template. Returns { w, h, els, [tap] } or undefined (the pass has the error).
/// @ignore
function __widgets_resolve(_template, _family, _pass) {
	var _size = struct_get(__widgets_families(), _family);
	var _node = undefined;
	if (struct_exists(_template, _family)) _node = struct_get(_template, _family);
	else if ((_family == "small" || _family == "medium" || _family == "large") && struct_exists(_template, "layout")) _node = _template.layout;
	if (is_undefined(_node)) return undefined;
	_pass.els = [];
	_pass.depth_now = 0;
	var _w = _size.w, _h = _size.h;
	if (_family == "live") _h = clamp(_pass.num(_template, "live_height", _h, "live_height"), 40, 160);
	// lock screen and island have the system's own background
	var _own_bg = _family == "small" || _family == "medium" || _family == "large" || _family == "live";
	if (_own_bg && struct_exists(_template, "background")) _pass.panel(_template.background, 0, 0, _w, _h, 0, "background");
	var _bg_count = array_length(_pass.els);
	_pass.add(_node, 0, 0, _w, _h, _family);
	if (_pass.err != "") return undefined;
	var _out = { w: _w, h: _h, bg: _bg_count, els: _pass.els };
	if (struct_exists(_template, "tap")) {
		_pass.els = [];
		_pass.tap(_template.tap, 0, 0, _w, _h, "tap");
		if (_pass.err != "") return undefined;
		_out.tap = { a: _pass.els[0].a, d: _pass.els[0].d };
	}
	return _out;
}

/// Resolves every size in _names that the template has. Returns a struct by size name, or undefined + the pass error.
/// @ignore
function __widgets_resolve_all(_template, _data, _names, _pass) {
	var _out = {}, _n = 0;
	_pass.data = _data;
	for (var _i = 0; _i < array_length(_names); _i++) {
		var _f = __widgets_resolve(_template, _names[_i], _pass);
		if (_pass.err != "") return undefined;
		if (!is_undefined(_f)) { struct_set(_out, _names[_i], _f); _n++; }
	}
	if (_n == 0) { _pass.err = "the template has none of these sizes: " + string_join_ext(", ", _names); return undefined; }
	return _out;
}
