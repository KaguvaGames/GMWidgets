// GMWidgets preview: draws widgets and Live Activities inside the game, on every platform, from the same scene the
// phone gets. Design on a PC, then build for the phone. Text uses the fonts of widgets_preview_set_fonts; the phone uses
// its system font, so leave a little room in texts. Call the draw functions from a Draw or Draw GUI event.

/// @func widgets_preview_set_fonts(normal, [bold])
/// @desc The fonts the preview draws with, -1 = GameMaker's default. Large fonts (40+ points) look best: they are scaled down.
/// @param {Asset.GMFont} _normal
/// @param {Asset.GMFont} [_bold]
function widgets_preview_set_fonts(_normal, _bold = undefined) {
	var _s = __widgets_state();
	_s.font_normal = _normal;
	_s.font_bold = _bold ?? _normal;
}

/// @func widgets_preview_height(family, width)
/// @desc How tall a size is when drawn _width wide
/// @param {String} _family
/// @param {Real} _width
/// @returns {Real}
function widgets_preview_height(_family, _width) {
	var _f = __widgets_families();
	if (!struct_exists(_f, _family)) return 0;
	var _z = struct_get(_f, _family);
	return _width * _z.h / _z.w;
}

/// The look a published kind has at a time: the state a background button chose, or the newest schedule entry that has begun
/// @ignore
function __widgets_scene_at(_scene, _time) {
	if (_scene.shown != "" && struct_exists(_scene.states, _scene.shown)) return struct_get(_scene.states, _scene.shown).fam;
	var _fam = _scene.entries[0].fam;
	for (var _i = 1; _i < array_length(_scene.entries); _i++) if (_scene.entries[_i].at <= _time) _fam = _scene.entries[_i].fam;
	return _fam;
}

/// @func widgets_preview_draw(kind, family, x, y, width, [time])
/// @desc Draws what widgets_update gave to this widget. time (widgets_time): look into the schedule's future.
/// @param {String} _kind
/// @param {String} _family
/// @param {Real} _x
/// @param {Real} _y
/// @param {Real} _width
/// @param {Real} [_time]
/// @returns {Real} The height it drew, 0 when there is nothing to draw
function widgets_preview_draw(_kind, _family, _x, _y, _width, _time = undefined) {
	_time ??= widgets_time();
	var _all = __widgets_state().published;
	if (!is_string(_kind) || !struct_exists(_all, _kind)) { __widgets_result(WidgetsError.NotFound, "widgets_preview_draw: nothing published for \"" + string(_kind) + "\""); return 0; }
	var _fam = __widgets_scene_at(struct_get(_all, _kind), _time);
	if (!struct_exists(_fam, _family)) { __widgets_result(WidgetsError.NotFound, "widgets_preview_draw: the template has no size \"" + string(_family) + "\""); return 0; }
	var _f = struct_get(_fam, _family), _k = _width / _f.w;
	__widgets_draw_scene(_f, _x, _y, _k, _time, __widgets_corner(_family) * _k);
	return _f.h * _k;
}

/// @func widgets_preview_draw_template(template, data, family, x, y, width, [time])
/// @desc Draws one size of a template with any data, without publishing it.
/// @param {String|Struct} _template
/// @param {Struct} _data
/// @param {String} _family
/// @param {Real} _x
/// @param {Real} _y
/// @param {Real} _width
/// @param {Real} [_time]
/// @returns {Real} The height it drew, 0 when the template has a mistake (widgets_get_last_error)
function widgets_preview_draw_template(_template, _data, _family, _x, _y, _width, _time = undefined) {
	_time ??= widgets_time();
	var _t = __widgets_template(_template);
	if (is_undefined(_t)) { __widgets_result(WidgetsError.NotFound, "widgets_preview_draw_template: no template \"" + string(_template) + "\""); return 0; }
	if (!struct_exists(__widgets_families(), _family)) { __widgets_result(WidgetsError.InvalidArgument, "widgets_preview_draw_template: no size \"" + string(_family) + "\""); return 0; }
	var _pass = new __WidgetsPass(_data);
	var _f = __widgets_resolve(_t, _family, _pass);
	if (is_undefined(_f)) {
		__widgets_result(WidgetsError.InvalidArgument, "widgets_preview_draw_template: " + (_pass.err != "" ? _pass.err : "the template has no size \"" + _family + "\""));
		return 0;
	}
	var _k = _width / _f.w;
	__widgets_draw_scene(_f, _x, _y, _k, _time, __widgets_corner(_family) * _k);
	return _f.h * _k;
}

/// @func widgets_preview_tap(kind, family, x, y, width, px, py)
/// @desc A press at px, py on a preview drawn with the same values: finds the button there, runs the tap callback like the phone would
/// (source "preview"), and switches the look when the button has "show". Returns the tap struct, or undefined outside the widget.
/// @param {String} _kind
/// @param {String} _family
/// @param {Real} _x
/// @param {Real} _y
/// @param {Real} _width
/// @param {Real} _px
/// @param {Real} _py
/// @returns {Struct|Undefined}
function widgets_preview_tap(_kind, _family, _x, _y, _width, _px, _py) {
	var _all = __widgets_state().published;
	if (!is_string(_kind) || !struct_exists(_all, _kind)) return undefined;
	var _scene = struct_get(_all, _kind), _now = widgets_time(), _fam = __widgets_scene_at(_scene, _now);
	if (!struct_exists(_fam, _family)) return undefined;
	var _f = struct_get(_fam, _family), _k = _width / _f.w;
	var _u = (_px - _x) / _k, _v = (_py - _y) / _k;
	if (_u < 0 || _v < 0 || _u >= _f.w || _v >= _f.h) return undefined;
	var _hit = struct_exists(_f, "tap") ? _f.tap : { a: "", d: "" };
	for (var _i = 0; _i < array_length(_f.els); _i++) {
		var _e = _f.els[_i];
		if (_e.t == "tap" && _u >= _e.x && _v >= _e.y && _u < _e.x + _e.w && _v < _e.y + _e.h) _hit = _e;
	}
	var _bg = struct_exists(_hit, "bg") && _hit.bg;
	if (_bg && struct_exists(_hit, "show")) _scene.shown = _hit.show;
	var _tap = { source: "preview", kind: _kind, action: _hit.a, data: _hit.d, time: _now, background: _bg, launched: false };
	__widgets_deliver_tap(_tap);
	return _tap;
}

/// @func widgets_preview_draw_live(template, data, mode, x, y, width, [time])
/// @desc Draws a Live Activity: mode "lock" (lock screen card), "compact" and "minimal" (Dynamic Island), "expanded" (held island).
/// @param {String|Struct} _template
/// @param {Struct} _data
/// @param {String} _mode
/// @param {Real} _x
/// @param {Real} _y
/// @param {Real} _width
/// @param {Real} [_time]
/// @returns {Real} The height it drew, 0 on a mistake
function widgets_preview_draw_live(_template, _data, _mode, _x, _y, _width, _time = undefined) {
	_time ??= widgets_time();
	if (_mode == "lock") return widgets_preview_draw_template(_template, _data, "live", _x, _y, _width, _time);
	var _t = __widgets_template(_template);
	if (is_undefined(_t)) { __widgets_result(WidgetsError.NotFound, "widgets_preview_draw_live: no template \"" + string(_template) + "\""); return 0; }
	var _pass = new __WidgetsPass(_data), _parts = [], _w = 0, _h = 0;
	switch (_mode) {
		case "compact": _w = 250; _h = 37; _parts = [["compact_leading", 8, 0.5], ["compact_trailing", _w - 64, 0.5]]; break;
		case "minimal": _w = 160; _h = 37; _parts = [["minimal", _w - 36.5, 0.5]]; break;
		case "expanded":
			_w = 370; _h = 148;
			_parts = [["expanded_leading", 18, 12], ["expanded_trailing", _w - 18 - 84, 12], ["expanded_center", 110, 12], ["expanded_bottom", 20, 68]];
			break;
		default: __widgets_result(WidgetsError.InvalidArgument, "widgets_preview_draw_live: mode is \"lock\", \"compact\", \"minimal\" or \"expanded\""); return 0;
	}
	var _k = _width / _w;
	__widgets_draw_panel(_x, _y, _width, _h * _k, min(_h / 2, 44) * _k, c_black, c_black, 90, 1);
	for (var _i = 0; _i < array_length(_parts); _i++) {
		var _f = __widgets_resolve(_t, _parts[_i][0], _pass);
		if (_pass.err != "") { __widgets_result(WidgetsError.InvalidArgument, "widgets_preview_draw_live: " + _pass.err); return 0; }
		if (!is_undefined(_f)) __widgets_draw_scene(_f, _x + _parts[_i][1] * _k, _y + _parts[_i][2] * _k, _k, _time, 0);
	}
	return _h * _k;
}

/// @ignore
function __widgets_corner(_family) {
	switch (_family) {
		case "small": case "medium": case "large": case "live": return 22;
	}
	return 0;
}

// ---- drawing ------------------------------------------------------------------------------------------------------------

/// "#AARRGGBB" -> [colour, alpha], remembered
/// @ignore
function __widgets_paint(_c) {
	static _seen = {};
	if (!struct_exists(_seen, _c)) struct_set(_seen, _c, [make_colour_rgb(__widgets_unhex(_c, 4), __widgets_unhex(_c, 6), __widgets_unhex(_c, 8)), __widgets_unhex(_c, 2) / 255]);
	return struct_get(_seen, _c);
}

/// 0 -> 1 between from and to
/// @ignore
function __widgets_time_value(_e, _time) {
	return struct_exists(_e, "from") ? clamp((_time - _e.from) / (_e.to - _e.from), 0, 1) : _e.v;
}

/// 75 -> "1:15", 3700 -> "1:01:40"
/// @ignore
function __widgets_clock_text(_seconds) {
	var _s = max(0, floor(_seconds)), _h = _s div 3600, _m = (_s div 60) mod 60, _ss = _s mod 60;
	var _sec = (_ss < 10 ? "0" : "") + string(_ss);
	return _h > 0 ? string(_h) + ":" + (_m < 10 ? "0" : "") + string(_m) + ":" + _sec : string(_m) + ":" + _sec;
}

/// @ignore
function __widgets_draw_scene(_f, _x, _y, _k, _time, _corner) {
	var _col = draw_get_colour(), _alp = draw_get_alpha(), _fnt = draw_get_font(), _ha = draw_get_halign(), _va = draw_get_valign();
	var _tc, _c, _v, _r;
	gpu_push_state();
	gpu_set_ztestenable(false);   // everything lies in one plane: painted in order, also in a 3D game
	for (var _i = 0; _i < array_length(_f.els); _i++) {
		var _e = _f.els[_i];
		var _ex = _x + _e.x * _k, _ey = _y + _e.y * _k, _ew = _e.w * _k, _eh = _e.h * _k;
		switch (_e.t) {
			case "rect":
				_c = __widgets_paint(_e.c);
				var _c2 = struct_exists(_e, "c2") ? __widgets_paint(_e.c2) : _c;
				_r = struct_exists(_e, "r") ? _e.r * _k : 0;
				_r = __widgets_radii(_e, _f, _r, _corner);
				__widgets_draw_panel(_ex, _ey, _ew, _eh, _r, _c[0], _c2[0], struct_exists(_e, "an") ? _e.an : 90, _c[1]);
				break;
			case "img":
				__widgets_draw_image(_e, _ex, _ey, _ew, _eh, __widgets_radii(_e, _f, struct_exists(_e, "r") ? _e.r * _k : 0, _corner));
				break;
			case "txt":
				__widgets_draw_text(_e, _e.s, _ex, _ey, _ew, _eh, _k);
				break;
			case "cd":
				var _left = _e.up ? _time - _e.to : _e.to - _time;
				var _clock = (!_e.up && _left <= 0 && struct_exists(_e, "done")) ? _e.done : __widgets_clock_text(_e.up ? _left : ceil(_left));
				__widgets_draw_text(_e, _clock, _ex, _ey, _ew, _eh, _k);
				break;
			case "bar":
				_tc = __widgets_paint(_e.tc); _c = __widgets_paint(_e.c); _v = __widgets_time_value(_e, _time); _r = _e.r * _k;
				__widgets_draw_panel(_ex, _ey, _ew, _eh, _r, _tc[0], _tc[0], 90, _tc[1]);
				if (_v > 0) __widgets_draw_panel(_ex, _ey, max(_ew * _v, min(_r * 2, _ew)), _eh, _r, _c[0], _c[0], 90, _c[1]);
				break;
			case "ring":
				_tc = __widgets_paint(_e.tc); _c = __widgets_paint(_e.c); _r = min(_ew, _eh) / 2;
				__widgets_draw_arc(_ex + _ew / 2, _ey + _eh / 2, _r, _e.k * _k, 1, _tc[0], _tc[1]);
				__widgets_draw_arc(_ex + _ew / 2, _ey + _eh / 2, _r, _e.k * _k, __widgets_time_value(_e, _time), _c[0], _c[1]);
				break;
			case "cus":
				__widgets_draw_panel(_ex, _ey, _ew, _eh, 8 * _k, $665544, $665544, 90, 0.6);
				__widgets_draw_text({ al: 1, va: 1, ln: 1, z: 11, wt: 0, c: "#FFFFFFFF" }, "custom: " + _e.n, _ex, _ey, _ew, _eh, _k);
				break;
		}
	}
	gpu_pop_state();
	draw_set_colour(_col); draw_set_alpha(_alp); draw_set_font(_fnt); draw_set_halign(_ha); draw_set_valign(_va);
}

/// The phone cuts a widget's corners: an element that lies in one gets that corner's radius. Returns a radius, or
/// [right top, left top, left bottom, right bottom]
/// @ignore
function __widgets_radii(_e, _f, _r, _corner) {
	if (_corner <= _r) return _r;
	var _l = _e.x < 1, _t = _e.y < 1, _rt = _e.x + _e.w > _f.w - 1, _b = _e.y + _e.h > _f.h - 1;
	if (!(_l || _rt) || !(_t || _b)) return _r;
	return [_rt && _t ? _corner : _r, _l && _t ? _corner : _r, _l && _b ? _corner : _r, _rt && _b ? _corner : _r];
}

/// A filled rounded rectangle with soft edges and an optional gradient (angle 90 = first colour on top, 0 = first colour on the left)
/// @ignore
function __widgets_draw_panel(_x, _y, _w, _h, _r, _c1, _c2, _angle, _alpha) {
	if (_w <= 0 || _h <= 0) return;
	if (!is_array(_r)) _r = min(_r, _w / 2, _h / 2);
	var _soft = is_array(_r) || _r > 0;
	var _pts = __widgets_outline(_x, _y, _w, _h, _r), _n = array_length(_pts);
	var _dx = dcos(_angle), _dy = dsin(_angle), _len = max(0.001, abs(_dx) * _w + abs(_dy) * _h);
	var _cx = _x + _w / 2, _cy = _y + _h / 2, _mid = _c1 == _c2 ? _c1 : merge_colour(_c1, _c2, 0.5);
	draw_primitive_begin(pr_trianglelist);
	for (var _i = 0; _i < _n; _i++) {
		var _a = _pts[_i], _b = _pts[(_i + 1) mod _n];
		var _ca = _c1, _cb = _c1;
		if (_c1 != _c2) {
			_ca = merge_colour(_c1, _c2, clamp(0.5 + ((_a[0] - _cx) * _dx + (_a[1] - _cy) * _dy) / _len, 0, 1));
			_cb = merge_colour(_c1, _c2, clamp(0.5 + ((_b[0] - _cx) * _dx + (_b[1] - _cy) * _dy) / _len, 0, 1));
		}
		draw_vertex_colour(_cx, _cy, _mid, _alpha);
		draw_vertex_colour(_a[0], _a[1], _ca, _alpha);
		draw_vertex_colour(_b[0], _b[1], _cb, _alpha);
		if (_soft) {   // one soft pixel around the curve
			draw_vertex_colour(_a[0], _a[1], _ca, _alpha);
			draw_vertex_colour(_b[0], _b[1], _cb, _alpha);
			draw_vertex_colour(_a[0] + _a[2], _a[1] + _a[3], _ca, 0);
			draw_vertex_colour(_b[0], _b[1], _cb, _alpha);
			draw_vertex_colour(_a[0] + _a[2], _a[1] + _a[3], _ca, 0);
			draw_vertex_colour(_b[0] + _b[2], _b[1] + _b[3], _cb, 0);
		}
	}
	draw_primitive_end();
}

/// Points around a rounded rectangle: [x, y, outward x, outward y]. _r: a radius, or one for each corner (right top, left top,
/// left bottom, right bottom)
/// @ignore
function __widgets_outline(_x, _y, _w, _h, _r) {
	if (!is_array(_r)) {
		if (_r <= 0) return [[_x, _y, 0, 0], [_x + _w, _y, 0, 0], [_x + _w, _y + _h, 0, 0], [_x, _y + _h, 0, 0]];
		_r = [_r, _r, _r, _r];
	}
	var _pts = [];
	for (var _c = 0; _c < 4; _c++) {
		var _q = min(_r[_c], _w / 2, _h / 2), _steps = _q <= 0 ? 0 : clamp(ceil(_q / 3), 4, 12);
		var _cx = (_c == 0 || _c == 3) ? _x + _w - _q : _x + _q, _cy = _c < 2 ? _y + _q : _y + _h - _q;
		for (var _i = 0; _i <= _steps; _i++) {
			var _a = _c * 90 + (_steps == 0 ? 45 : 90 * _i / _steps), _ux = dcos(_a), _uy = -dsin(_a);
			array_push(_pts, [_cx + _ux * _q, _cy + _uy * _q, _ux, _uy]);
		}
	}
	return _pts;
}

/// @ignore
function __widgets_draw_arc(_cx, _cy, _rad, _th, _v, _c, _alpha) {
	if (_v <= 0) return;
	var _n = max(6, ceil(72 * _v)), _in = max(1, _rad - _th);
	// three strips: a soft inner edge, the ring, a soft outer edge
	var _rings = [[_in - 1, 0, _in, _alpha], [_in, _alpha, _rad, _alpha], [_rad, _alpha, _rad + 1, 0]];
	for (var _j = 0; _j < 3; _j++) {
		var _q = _rings[_j];
		draw_primitive_begin(pr_trianglestrip);
		for (var _i = 0; _i <= _n; _i++) {
			var _a = 90 - 360 * _v * _i / _n, _ux = dcos(_a), _uy = -dsin(_a);
			draw_vertex_colour(_cx + _ux * _q[0], _cy + _uy * _q[0], _c, _q[1]);
			draw_vertex_colour(_cx + _ux * _q[2], _cy + _uy * _q[2], _c, _q[3]);
		}
		draw_primitive_end();
	}
}

/// @ignore
function __widgets_draw_image(_e, _x, _y, _w, _h, _r) {
	var _all = __widgets_state().image_list;
	if (!struct_exists(_all, _e.n) || _w <= 0 || _h <= 0) return;
	var _im = struct_get(_all, _e.n);
	if (!sprite_exists(_im.spr)) return;
	var _sw = sprite_get_width(_im.spr), _sh = sprite_get_height(_im.spr);
	var _filter = gpu_get_texfilter();
	gpu_set_texfilter(!(struct_exists(_e, "px") && _e.px));
	if (_e.fit == "fit") {
		var _k = min(_w / _sw, _h / _sh);
		draw_sprite_stretched_ext(_im.spr, _im.sub, _x + (_w - _sw * _k) / 2, _y + (_h - _sh * _k) / 2, _sw * _k, _sh * _k, c_white, 1);
	} else {
		// the part of the picture that shows: all of it (stretch) or the middle (fill)
		var _pw = _sw, _ph = _sh;
		if (_e.fit == "fill") { var _k2 = max(_w / _sw, _h / _sh); _pw = _w / _k2; _ph = _h / _k2; }
		var _px = (_sw - _pw) / 2, _py = (_sh - _ph) / 2;
		var _uv = sprite_get_uvs(_im.spr, _im.sub);
		if ((is_array(_r) || _r > 0) && _uv[6] >= 0.999 && _uv[7] >= 0.999) {
			var _pts = __widgets_outline(_x, _y, _w, _h, _r), _n = array_length(_pts);
			// _uv[6], _uv[7]: the part of the picture the texture holds. Above 1 in a browser, where a picture made by the game has empty room beside it
			var _u0 = _uv[0], _v0 = _uv[1], _us = (_uv[2] - _uv[0]) / (_sw * _uv[6]), _vs = (_uv[3] - _uv[1]) / (_sh * _uv[7]);
			draw_primitive_begin_texture(pr_trianglefan, sprite_get_texture(_im.spr, _im.sub));
			draw_vertex_texture_colour(_x + _w / 2, _y + _h / 2, _u0 + (_px + _pw / 2) * _us, _v0 + (_py + _ph / 2) * _vs, c_white, 1);
			for (var _i = 0; _i <= _n; _i++) {
				var _p = _pts[_i mod _n];
				draw_vertex_texture_colour(_p[0], _p[1], _u0 + (_px + (_p[0] - _x) / _w * _pw) * _us, _v0 + (_py + (_p[1] - _y) / _h * _ph) * _vs, c_white, 1);
			}
			draw_primitive_end();
		} else draw_sprite_part_ext(_im.spr, _im.sub, _px, _py, _pw, _ph, _x, _y, _w / _pw, _h / _ph, c_white, 1);
	}
	gpu_set_texfilter(_filter);
}

/// Text inside a box: as large as its size says, smaller when it doesn't fit (down to half), then cut with "..."
/// @ignore
function __widgets_draw_text(_e, _text, _x, _y, _w, _h, _k) {
	if (_text == "" || _w <= 0) return;
	var _s = __widgets_state(), _c = __widgets_paint(_e.c), _lines = struct_exists(_e, "ln") ? _e.ln : 1;
	draw_set_font(_e.wt == 1 ? _s.font_bold : _s.font_normal);
	draw_set_halign(_e.al == 0 ? fa_left : (_e.al == 1 ? fa_center : fa_right));
	draw_set_valign(_e.va == 0 ? fa_top : (_e.va == 1 ? fa_middle : fa_bottom));
	var _line = string_height("Mg"), _z = _e.z * 1.2 * _k / _line, _min = _z * 0.5;
	var _dx = _x + _w * _e.al / 2, _dy = _y + _h * _e.va / 2;
	if (_lines <= 1) {
		var _tw = string_width(_text) * _z;
		if (_tw > _w) {
			_z = max(_min, _z * _w / _tw);
			if (string_width(_text) * _z > _w + 0.5) {
				while (string_length(_text) > 1 && string_width(_text + "...") * _z > _w) _text = string_delete(_text, string_length(_text), 1);
				_text += "...";
			}
		}
		draw_text_transformed_colour(_dx, _dy, _text, _z, _z, 0, _c[0], _c[0], _c[0], _c[0], _c[1]);
	} else {
		while (_z > _min && string_height_ext(_text, _line, _w / _z) > _lines * _line + 1) _z *= 0.95;
		draw_text_ext_transformed_colour(_dx, _dy, _text, _line, _w / _z, _z, _z, 0, _c[0], _c[0], _c[0], _c[0], _c[1]);
	}
}
