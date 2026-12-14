// GMWidgets public API (widgets_*): home screen widgets for Android and iOS, Live Activities for iOS, and an in-game
// preview everywhere else. Guide: docs/GUIDE.md, every function: docs/API.md.
//
// Rules shared by every function:
// - Functions that do something return a WidgetsError (0 = Ok, negative = why not); widgets_get_last_error() has the words.
// - Arguments are checked first, on every platform, so a wrong template shows up on your PC. A correct call answers
//   WidgetsError.NotSupported where widgets don't exist (desktop, HTML5, consoles); what was published is still kept
//   in memory for widgets_preview_draw.
// - A callback is called exactly once, on a later frame, also when the request failed.

#macro GMWIDGETS_VERSION "1.0.0"

/// @ignore
function __widgets_state() {
	static _s = {
		templates: {},      // name -> template struct
		published: {},      // kind -> scene
		image_list: {},     // name -> { spr, sub, own }
		kinds: undefined,   // [{ id, title, families }]
		last_code: 0, last_text: "",
		tap_callback: undefined, live_callback: undefined, listening: false, live_listening: false,
		native_info: undefined,
		font_normal: -1, font_bold: -1
	};
	return _s;
}

/// True where the native library exists. In a browser os_type can still say Android or iOS.
/// @ignore
function __widgets_native() {
	static _n = (os_type == os_android || os_type == os_ios) && os_browser == browser_not_a_browser;
	return _n;
}

/// @ignore
function __widgets_result(_code, _text = "") {
	var _s = __widgets_state();
	if (_code != WidgetsError.Ok && _code != WidgetsError.NotSupported && _text != _s.last_text) show_debug_message("GMWidgets: " + _text);
	_s.last_code = _code;
	_s.last_text = _text;
	return _code;
}
/// @ignore
function __widgets_from_native(_code) {
	return __widgets_result(_code, _code == WidgetsError.Ok ? "" : widgets_native_last_error());
}
/// @ignore
function __widgets_unsupported() { return __widgets_result(WidgetsError.NotSupported, "widgets are not supported on this platform"); }

/// Calls _callback(_value) on the next frame
/// @ignore
function __widgets_later(_callback, _value) {
	if (is_undefined(_callback)) return;
	call_later(1, time_source_units_frames, method({ cb: _callback, v: _value }, function() { cb(v); }));
}
/// { success, error, message } for callbacks
/// @ignore
function __widgets_reply(_code, _text) { return { success: _code == WidgetsError.Ok, error: _code, message: _text }; }
/// @ignore
function __widgets_reply_last() { var _s = __widgets_state(); return __widgets_reply(_s.last_code, _s.last_text); }

// =======================================================================================================================
// Information
// =======================================================================================================================

/// @func widgets_get_version()
/// @returns {String}
function widgets_get_version() { return GMWIDGETS_VERSION; }

/// @func widgets_get_last_error()
/// @desc What went wrong in the last call, in words ("" when it was Ok). Template mistakes say where: "small[1].color: ...".
/// @returns {String}
function widgets_get_last_error() { return __widgets_state().last_text; }

/// What the phone can do: { os, features: [..], storage, app_group }
/// @ignore
function __widgets_info() {
	var _s = __widgets_state();
	if (is_undefined(_s.native_info)) _s.native_info = __widgets_native() ? json_parse(widgets_native_info()) : { os: "none", features: [], storage: false, app_group: "" };
	return _s.native_info;
}

/// @func widgets_is_supported(feature)
/// @desc What this device can do. LiveActivity is also false while the player has Live Activities turned off.
/// @param {Enum.WidgetsFeature} _feature
/// @returns {Bool}
function widgets_is_supported(_feature = WidgetsFeature.HomeScreen) {
	if (!__widgets_native()) return false;
	__widgets_state().native_info = undefined;   // the player can change it in Settings at any time
	var _list = __widgets_info().features;
	for (var _i = 0; _i < array_length(_list); _i++) if (_list[_i] == _feature) return true;
	return false;
}

/// @func widgets_get_kinds()
/// @desc The widgets this game offers, from the extension's options (Widget 1..4): an array of { id, title, families }.
/// @returns {Array<Struct>}
function widgets_get_kinds() {
	var _s = __widgets_state();
	if (is_undefined(_s.kinds)) {
		_s.kinds = [];
		for (var _i = 1; _i <= 4; _i++) {
			var _id = string_trim(string(extension_get_option_value("GMWidgets", "widget" + string(_i) + "Id") ?? ""));
			var _on = string_lower(string(extension_get_option_value("GMWidgets", "widget" + string(_i) + "Enabled") ?? "true"));
			if (_id == "" || _id == "undefined" || _on == "false" || _on == "0") continue;
			var _fam = string_split(string_replace_all(string(extension_get_option_value("GMWidgets", "widget" + string(_i) + "Sizes") ?? ""), " ", ""), ",", true);
			array_push(_s.kinds, { id: _id, title: string(extension_get_option_value("GMWidgets", "widget" + string(_i) + "Title") ?? _id), families: _fam });
		}
	}
	return _s.kinds;
}
/// @ignore
function __widgets_kind_exists(_kind) {
	var _k = widgets_get_kinds();
	for (var _i = 0; _i < array_length(_k); _i++) if (_k[_i].id == _kind) return true;
	return false;
}

/// @func widgets_time([seconds_from_now])
/// @desc A moment as unix time (seconds, UTC), for countdowns, schedules and Live Activities: widgets_time(90) is in a minute and a half.
/// @param {Real} [_from_now]
/// @returns {Real}
function widgets_time(_from_now = 0) {
	var _tz = date_get_timezone();
	date_set_timezone(timezone_utc);
	var _t = (date_current_datetime() - 25569) * 86400;
	date_set_timezone(_tz);
	return round((_t + _from_now) * 1000) / 1000;
}

// =======================================================================================================================
// Templates
// =======================================================================================================================

/// @func widgets_define(name, template)
/// @desc Registers a template: a struct with a layout for every size it supports ("small", "medium", "large", "lock_rect", ...,
/// "live" for Live Activities) or one "layout" for all home screen sizes. See docs/TEMPLATES.md. Values may use "{key}" from the data.
/// @param {String} _name
/// @param {Struct} _template
/// @returns {Enum.WidgetsError}
function widgets_define(_name, _template) {
	if (!is_string(_name) || _name == "") return __widgets_result(WidgetsError.InvalidArgument, "widgets_define: a template needs a name");
	if (!is_struct(_template)) return __widgets_result(WidgetsError.InvalidArgument, "widgets_define: the template \"" + _name + "\" is not a struct");
	var _known = __widgets_families(), _found = struct_exists(_template, "layout"), _names = struct_get_names(_known);
	for (var _i = 0; _i < array_length(_names); _i++) if (struct_exists(_template, _names[_i])) _found = true;
	if (!_found) return __widgets_result(WidgetsError.InvalidArgument, "widgets_define: \"" + _name + "\" has no size (small, medium, large, ..., live) and no layout");
	struct_set(__widgets_state().templates, _name, _template);
	return __widgets_result(WidgetsError.Ok);
}

/// A registered template by name, or the struct itself
/// @ignore
function __widgets_template(_t) {
	if (is_struct(_t)) return _t;
	var _all = __widgets_state().templates;
	return is_string(_t) && struct_exists(_all, _t) ? struct_get(_all, _t) : undefined;
}

// =======================================================================================================================
// Images
// =======================================================================================================================

/// @ignore
function __widgets_image_known(_name) { return struct_exists(__widgets_state().image_list, _name); }

/// @ignore
function __widgets_image_name_ok(_name) {
	if (!is_string(_name) || _name == "" || string_length(_name) > 64) return false;
	var _ok = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-";
	for (var _i = 1; _i <= string_length(_name); _i++) if (string_pos(string_char_at(_name, _i), _ok) == 0) return false;
	return true;
}

/// Keeps the sprite for the preview and forgets the one before
/// @ignore
function __widgets_image_keep(_name, _spr, _sub, _own) {
	var _list = __widgets_state().image_list;
	if (struct_exists(_list, _name)) {
		var _old = struct_get(_list, _name);
		if (_old.own && _old.spr != _spr && sprite_exists(_old.spr)) sprite_delete(_old.spr);
	}
	struct_set(_list, _name, { spr: _spr, sub: _sub, own: _own });
}

/// Saves a surface as the shared picture _name
/// @ignore
function __widgets_image_export(_name, _surface) {
	if (!__widgets_native()) return __widgets_unsupported();
	if (!directory_exists("gmwidgets")) directory_create("gmwidgets");
	var _file = "gmwidgets/" + _name + ".png";
	surface_save(_surface, _file);
	return __widgets_from_native(widgets_native_image(_name, game_save_id + _file));
}

/// @func widgets_image_set_sprite(name, sprite, [subimg], [max_size])
/// @desc Gives the widgets a picture from a sprite. Templates use it by name. Larger pictures are made smaller (max_size, default 512
/// pixels): phones limit the memory of a widget. Set a name again to replace its picture, then call widgets_update.
/// @param {String} _name Letters, numbers, _ and -
/// @param {Asset.GMSprite} _sprite
/// @param {Real} [_subimg]
/// @param {Real} [_max]
/// @returns {Enum.WidgetsError}
function widgets_image_set_sprite(_name, _sprite, _subimg = 0, _max = 512) {
	if (!__widgets_image_name_ok(_name)) return __widgets_result(WidgetsError.InvalidArgument, "widgets_image_set_sprite: a name has 1 to 64 letters, numbers, _ or -");
	if (!sprite_exists(_sprite)) return __widgets_result(WidgetsError.NotFound, "widgets_image_set_sprite: the sprite for \"" + _name + "\" doesn't exist");
	__widgets_image_keep(_name, _sprite, _subimg, false);
	if (!__widgets_native()) return __widgets_unsupported();
	var _w = sprite_get_width(_sprite), _h = sprite_get_height(_sprite);
	var _k = min(1, clamp(_max, 16, 1024) / max(_w, _h));
	var _sf = surface_create(max(1, round(_w * _k)), max(1, round(_h * _k)));
	surface_set_target(_sf);
	draw_clear_alpha(c_black, 0);
	var _blend = gpu_get_blendmode_ext_sepalpha();
	gpu_set_blendmode_ext_sepalpha(bm_one, bm_zero, bm_one, bm_zero);   // copy colour and alpha as they are
	draw_sprite_ext(_sprite, _subimg, sprite_get_xoffset(_sprite) * _k, sprite_get_yoffset(_sprite) * _k, _k, _k, 0, c_white, 1);
	gpu_set_blendmode_ext_sepalpha(_blend[0], _blend[1], _blend[2], _blend[3]);
	surface_reset_target();
	var _r = __widgets_image_export(_name, _sf);
	surface_free(_sf);
	return _r;
}

/// @func widgets_image_set_surface(name, surface)
/// @desc Gives the widgets a picture from a surface: anything the game can draw (a level thumbnail, text in the game's own font).
/// @param {String} _name
/// @param {Id.Surface} _surface
/// @returns {Enum.WidgetsError}
function widgets_image_set_surface(_name, _surface) {
	if (!__widgets_image_name_ok(_name)) return __widgets_result(WidgetsError.InvalidArgument, "widgets_image_set_surface: a name has 1 to 64 letters, numbers, _ or -");
	if (!surface_exists(_surface)) return __widgets_result(WidgetsError.NotFound, "widgets_image_set_surface: the surface for \"" + _name + "\" doesn't exist");
	var _w = surface_get_width(_surface), _h = surface_get_height(_surface);
	if (max(_w, _h) > 1024) return __widgets_result(WidgetsError.TooLarge, "widgets_image_set_surface: \"" + _name + "\" is larger than 1024 pixels");
	__widgets_image_keep(_name, sprite_create_from_surface(_surface, 0, 0, _w, _h, false, false, 0, 0), 0, true);
	if (!__widgets_native()) return __widgets_unsupported();
	return __widgets_image_export(_name, _surface);
}

/// @func widgets_image_remove(name)
/// @param {String} _name
/// @returns {Enum.WidgetsError}
function widgets_image_remove(_name) {
	var _list = __widgets_state().image_list;
	if (!is_string(_name) || !struct_exists(_list, _name)) return __widgets_result(WidgetsError.NotFound, "widgets_image_remove: no image \"" + string(_name) + "\"");
	var _old = struct_get(_list, _name);
	if (_old.own && sprite_exists(_old.spr)) sprite_delete(_old.spr);
	struct_remove(_list, _name);
	if (!__widgets_native()) return __widgets_unsupported();
	return __widgets_from_native(widgets_native_image(_name, ""));
}

// =======================================================================================================================
// Home screen widgets
// =======================================================================================================================

/// @ignore
function __widgets_merged(_base, _over) {
	var _out = {}, _n = struct_get_names(_base);
	for (var _i = 0; _i < array_length(_n); _i++) struct_set(_out, _n[_i], __widgets_get(_base, _n[_i]));
	if (is_struct(_over)) {
		_n = struct_get_names(_over);
		for (var _i = 0; _i < array_length(_n); _i++) struct_set(_out, _n[_i], __widgets_get(_over, _n[_i]));
	}
	return _out;
}

/// Builds the whole scene of a kind. Returns the scene, or undefined after setting the error.
/// @ignore
function __widgets_build(_kind, _template, _data, _options, _who) {
	var _t = __widgets_template(_template);
	if (is_undefined(_t)) { __widgets_result(WidgetsError.NotFound, _who + ": no template \"" + string(_template) + "\" (widgets_define)"); return undefined; }
	if (!is_struct(_data)) { __widgets_result(WidgetsError.InvalidArgument, _who + ": data is not a struct"); return undefined; }
	if (!is_struct(_options)) { __widgets_result(WidgetsError.InvalidArgument, _who + ": options is not a struct"); return undefined; }
	var _pass = new __WidgetsPass(_data), _names = __widgets_home_names();
	var _scene = { v: 1, kind: _kind, made: widgets_time(), entries: [], states: {}, images: [] };

	var _fam = __widgets_resolve_all(_t, _data, _names, _pass);
	if (is_undefined(_fam)) { __widgets_result(WidgetsError.InvalidArgument, _who + ": " + _pass.err); return undefined; }
	array_push(_scene.entries, { at: 0, fam: _fam });

	if (struct_exists(_options, "schedule")) {
		var _list = _options.schedule;
		if (!is_array(_list) || array_length(_list) > 60) { __widgets_result(WidgetsError.InvalidArgument, _who + ": schedule is an array of at most 60 { at, data }"); return undefined; }
		for (var _i = 0; _i < array_length(_list); _i++) {
			var _e = _list[_i], _w = _who + ": schedule[" + string(_i) + "]";
			if (!is_struct(_e) || !struct_exists(_e, "at") || !is_numeric(_e.at)) { __widgets_result(WidgetsError.InvalidArgument, _w + " needs \"at\": a time from widgets_time()"); return undefined; }
			var _et = struct_exists(_e, "template") ? __widgets_template(_e.template) : _t;
			if (is_undefined(_et)) { __widgets_result(WidgetsError.NotFound, _w + ": unknown template"); return undefined; }
			_fam = __widgets_resolve_all(_et, __widgets_merged(_data, struct_exists(_e, "data") ? _e.data : undefined), _names, _pass);
			if (is_undefined(_fam)) { __widgets_result(WidgetsError.InvalidArgument, _w + ": " + _pass.err); return undefined; }
			array_push(_scene.entries, { at: real(_e.at), fam: _fam });
		}
		array_sort(_scene.entries, function(_a, _b) { return sign(_a.at - _b.at); });
	}
	if (struct_exists(_options, "states")) {
		if (!is_struct(_options.states)) { __widgets_result(WidgetsError.InvalidArgument, _who + ": states is a struct of name: data"); return undefined; }
		var _sn = struct_get_names(_options.states);
		for (var _i = 0; _i < array_length(_sn); _i++) {
			_fam = __widgets_resolve_all(_t, __widgets_merged(_data, struct_get(_options.states, _sn[_i])), _names, _pass);
			if (is_undefined(_fam)) { __widgets_result(WidgetsError.InvalidArgument, _who + ": state \"" + _sn[_i] + "\": " + _pass.err); return undefined; }
			struct_set(_scene.states, _sn[_i], { fam: _fam });
		}
	}
	var _bad = __widgets_bad_show(_scene);
	if (_bad != "") { __widgets_result(WidgetsError.InvalidArgument, _who + ": a tap shows the state \"" + _bad + "\", but options.states doesn't have it"); return undefined; }
	_scene.images = struct_get_names(_pass.images);
	return _scene;
}

/// The first "show" that names a state the scene doesn't have ("" = none)
/// @ignore
function __widgets_bad_show(_scene) {
	var _sets = [], _sn = struct_get_names(_scene.states);
	for (var _i = 0; _i < array_length(_scene.entries); _i++) array_push(_sets, _scene.entries[_i].fam);
	for (var _i = 0; _i < array_length(_sn); _i++) array_push(_sets, struct_get(_scene.states, _sn[_i]).fam);
	for (var _i = 0; _i < array_length(_sets); _i++) {
		var _fn = struct_get_names(_sets[_i]);
		for (var _j = 0; _j < array_length(_fn); _j++) {
			var _els = struct_get(_sets[_i], _fn[_j]).els;
			for (var _k = 0; _k < array_length(_els); _k++)
				if (_els[_k].t == "tap" && struct_exists(_els[_k], "show") && !struct_exists(_scene.states, _els[_k].show)) return _els[_k].show;
		}
	}
	return "";
}

/// @func widgets_update(kind, template, [data], [options])
/// @desc Draws a widget: every copy the player has on the home screen changes now, and copies added later show the same.
/// It stays after the game closes. Call it when something the widget shows changes, and when the player leaves the game.
/// options.schedule: [{ at: widgets_time(3600), data: { .. } }, ..] changes the widget later without the game running (data is added to
/// the base data; about 15 minutes is the shortest useful step, phones may be some minutes late).
/// options.states: { fed: { mood: "happy" } } looks that a background button can switch to with show: "fed".
/// @param {String} _kind A widget id from the extension options
/// @param {String|Struct} _template
/// @param {Struct} [_data]
/// @param {Struct} [_options]
/// @returns {Enum.WidgetsError}
function widgets_update(_kind, _template, _data = {}, _options = {}) {
	if (!__widgets_kind_exists(_kind)) return __widgets_result(WidgetsError.NotFound, "widgets_update: no widget \"" + string(_kind) + "\" in the extension options (Widget 1..4 id)");
	var _scene = __widgets_build(_kind, _template, _data, _options, "widgets_update");
	if (is_undefined(_scene)) return __widgets_state().last_code;
	var _json = json_stringify(_scene);
	if (string_byte_length(_json) > 1000000) return __widgets_result(WidgetsError.TooLarge, "widgets_update: the widget is larger than 1 MB: use fewer schedule entries");
	_scene.shown = "";
	struct_set(__widgets_state().published, _kind, _scene);
	if (!__widgets_native()) return __widgets_unsupported();
	return __widgets_from_native(widgets_native_publish(_kind, _json));
}

/// @func widgets_clear(kind)
/// @desc Forgets what the widget shows: it goes back to the "open the game" placeholder.
/// @param {String} _kind
/// @returns {Enum.WidgetsError}
function widgets_clear(_kind) {
	if (!__widgets_kind_exists(_kind)) return __widgets_result(WidgetsError.NotFound, "widgets_clear: no widget \"" + string(_kind) + "\" in the extension options");
	struct_remove(__widgets_state().published, _kind);
	if (!__widgets_native()) return __widgets_unsupported();
	return __widgets_from_native(widgets_native_clear(_kind));
}

/// @func widgets_get_installed(callback)
/// @desc Which widgets the player has on the home screen. callback({ success, error, message, widgets: [{ kind, family, width, height }] })
/// @param {Function} _callback
/// @returns {Enum.WidgetsError}
function widgets_get_installed(_callback) {
	if (!is_callable(_callback)) return __widgets_result(WidgetsError.InvalidArgument, "widgets_get_installed: the callback is not a function");
	if (!__widgets_native()) {
		__widgets_unsupported();
		var _r = __widgets_reply_last();
		_r.widgets = [];
		__widgets_later(_callback, _r);
		return WidgetsError.NotSupported;
	}
	return __widgets_from_native(widgets_native_installed(__widgets_wrap(_callback)));
}

/// @func widgets_request_add(kind, [callback])
/// @desc Android 8+: the system asks the player to put the widget on the home screen. iOS has no such request (NotSupported): tell the
/// player to hold the home screen and tap Edit. callback({ success, error, message }): success is true when the widget was added.
/// Android says nothing when the player closes the request, so the callback then comes when the game is in front again.
/// @param {String} _kind
/// @param {Function} [_callback]
/// @returns {Enum.WidgetsError}
function widgets_request_add(_kind, _callback = undefined) {
	if (!__widgets_kind_exists(_kind)) __widgets_result(WidgetsError.NotFound, "widgets_request_add: no widget \"" + string(_kind) + "\" in the extension options");
	else if (!__widgets_native()) __widgets_unsupported();
	else return __widgets_from_native(widgets_native_request_add(_kind, __widgets_wrap(_callback)));
	__widgets_later(_callback, __widgets_reply_last());
	return __widgets_state().last_code;
}

/// A native callback that gets JSON, for a GML callback that gets a struct
/// @ignore
function __widgets_wrap(_callback) {
	return method({ cb: _callback }, function(_json) {
		if (is_undefined(cb)) return;
		var _r = json_parse(_json);
		_r.success = bool(_r.success);
		cb(_r);
	});
}

// =======================================================================================================================
// Taps
// =======================================================================================================================

/// @func widgets_set_tap_callback(callback)
/// @desc callback(tap) runs for every tap on a widget or Live Activity, also the one that started the game and the background buttons
/// pressed while it was closed (in order). Set it once, at the start of the game. undefined removes it.
/// tap: { source: "widget" | "live" | "preview", kind, action, data, time (unix), background, launched }.
/// data is the string or struct the template gave.
/// @param {Function|Undefined} _callback
/// @returns {Enum.WidgetsError}
function widgets_set_tap_callback(_callback) {
	if (!is_undefined(_callback) && !is_callable(_callback)) return __widgets_result(WidgetsError.InvalidArgument, "widgets_set_tap_callback: the callback is not a function");
	var _s = __widgets_state();
	_s.tap_callback = _callback;
	if (!__widgets_native()) return __widgets_unsupported();
	if (!_s.listening && !is_undefined(_callback)) {
		var _e = widgets_native_listen(function(_json) { __widgets_deliver_tap(json_parse(_json)); });
		_s.listening = _e == WidgetsError.Ok;
		return __widgets_from_native(_e);
	}
	return __widgets_result(WidgetsError.Ok);
}

/// @ignore
function __widgets_deliver_tap(_tap) {
	var _c = string_char_at(_tap.data, 1);
	if (_c == "{" || _c == "[") {
		try { _tap.data = json_parse(_tap.data); } catch (_e) { /* stays a string */ }
	}
	_tap.background = bool(_tap.background);
	_tap.launched = bool(_tap.launched);
	var _cb = __widgets_state().tap_callback;
	if (!is_undefined(_cb)) _cb(_tap);
}

// =======================================================================================================================
// Live Activities (iOS 16.2+)
// =======================================================================================================================

/// @ignore
function __widgets_live_build(_template, _data, _options, _who) {
	var _t = __widgets_template(_template);
	if (is_undefined(_t)) { __widgets_result(WidgetsError.NotFound, _who + ": no template \"" + string(_template) + "\" (widgets_define)"); return undefined; }
	if (!struct_exists(_t, "live")) { __widgets_result(WidgetsError.InvalidArgument, _who + ": the template has no \"live\" layout"); return undefined; }
	if (!is_struct(_data) || !is_struct(_options)) { __widgets_result(WidgetsError.InvalidArgument, _who + ": data and options are structs"); return undefined; }
	var _pass = new __WidgetsPass(_data);
	var _fam = __widgets_resolve_all(_t, _data, __widgets_live_names(), _pass);
	if (is_undefined(_fam)) { __widgets_result(WidgetsError.InvalidArgument, _who + ": " + _pass.err); return undefined; }
	var _scene = { v: 1, fam: _fam };
	if (struct_exists(_t, "tint")) _scene.tint = __widgets_color(_t.tint) ?? "#FFFFFFFF";
	var _out = { name: is_string(_template) ? _template : "live", scene: json_stringify(_scene) };
	if (struct_exists(_options, "stale_at")) _out.stale_at = real(_options.stale_at);
	if (struct_exists(_options, "dismiss_at")) _out.dismiss_at = real(_options.dismiss_at);
	if (struct_exists(_options, "alert")) {
		var _al = _options.alert;
		_out.alert = { title: struct_exists(_al, "title") ? string(_al.title) : "", body: struct_exists(_al, "body") ? string(_al.body) : "" };
	}
	return json_stringify(_out);
}

/// @func widgets_live_start(template, [data], [options])
/// @desc Starts a Live Activity (lock screen + Dynamic Island). The game must be in front. It stays at most 8 hours.
/// options.stale_at: the time from which its data is old (widgets_time).
/// @param {String|Struct} _template It needs a "live" layout; "compact_leading", "expanded_bottom".. are for the Dynamic Island
/// @param {Struct} [_data]
/// @param {Struct} [_options]
/// @returns {String} Its id, or "" (widgets_get_last_error)
function widgets_live_start(_template, _data = {}, _options = {}) {
	var _json = __widgets_live_build(_template, _data, _options, "widgets_live_start");
	if (is_undefined(_json)) return "";
	if (!__widgets_native()) { __widgets_unsupported(); return ""; }
	var _r = json_parse(widgets_native_live_start(_json));
	__widgets_result(_r.error, _r.message);
	return _r.id;
}

/// @func widgets_live_update(id, template, [data], [options], [callback])
/// @desc Changes a Live Activity. options.stale_at as in widgets_live_start; options.alert: { title, body } lights up the screen.
/// callback({ success, error, message })
/// @param {String} _id
/// @param {String|Struct} _template
/// @param {Struct} [_data]
/// @param {Struct} [_options]
/// @param {Function} [_callback]
/// @returns {Enum.WidgetsError}
function widgets_live_update(_id, _template, _data = {}, _options = {}, _callback = undefined) {
	var _json = __widgets_live_build(_template, _data, _options, "widgets_live_update");
	if (!is_undefined(_json)) {
		if (__widgets_native()) return __widgets_from_native(widgets_native_live_update(string(_id), _json, __widgets_wrap(_callback)));
		__widgets_unsupported();
	}
	__widgets_later(_callback, __widgets_reply_last());
	return __widgets_state().last_code;
}

/// @func widgets_live_end(id, [template], [data], [options], [callback])
/// @desc Ends a Live Activity. With a template and data it shows that last look. options.dismiss_at: when it leaves the lock screen: a time
/// (at most 4 hours from now), 0 = now; without it the system decides.
/// @param {String} _id
/// @param {String|Struct|Undefined} [_template]
/// @param {Struct} [_data]
/// @param {Struct} [_options]
/// @param {Function} [_callback]
/// @returns {Enum.WidgetsError}
function widgets_live_end(_id, _template = undefined, _data = {}, _options = {}, _callback = undefined) {
	var _json = undefined;
	if (is_undefined(_template)) {
		var _plain = { name: "live", scene: "" };
		if (struct_exists(_options, "dismiss_at")) _plain.dismiss_at = real(_options.dismiss_at);
		_json = json_stringify(_plain);
	}
	else _json = __widgets_live_build(_template, _data, _options, "widgets_live_end");
	if (!is_undefined(_json)) {
		if (__widgets_native()) return __widgets_from_native(widgets_native_live_end(string(_id), _json, __widgets_wrap(_callback)));
		__widgets_unsupported();
	}
	__widgets_later(_callback, __widgets_reply_last());
	return __widgets_state().last_code;
}

/// @func widgets_live_list()
/// @desc The Live Activities of this game, also those from before it was closed: [{ id, name, state }] (WidgetsLiveState).
/// @returns {Array<Struct>}
function widgets_live_list() {
	if (!__widgets_native()) { __widgets_unsupported(); return []; }
	return json_parse(widgets_native_live_list());
}

/// @func widgets_live_set_callback(callback)
/// @desc callback({ id, state }) runs when a Live Activity changes state, for example when the player removes it.
/// @param {Function|Undefined} _callback
/// @returns {Enum.WidgetsError}
function widgets_live_set_callback(_callback) {
	if (!is_undefined(_callback) && !is_callable(_callback)) return __widgets_result(WidgetsError.InvalidArgument, "widgets_live_set_callback: the callback is not a function");
	var _s = __widgets_state();
	_s.live_callback = _callback;
	if (!__widgets_native()) return __widgets_unsupported();
	if (!_s.live_listening && !is_undefined(_callback)) {
		var _e = widgets_native_live_listen(function(_json) {
			var _cb = __widgets_state().live_callback;
			if (!is_undefined(_cb)) _cb(json_parse(_json));
		});
		_s.live_listening = _e == WidgetsError.Ok;
		return __widgets_from_native(_e);
	}
	return __widgets_result(WidgetsError.Ok);
}

/// @func widgets_live_export(template, data)
/// @desc The "scene" string of a Live Activity look, for a game server that updates it by push (docs/LIVE_PUSH.md). "" when the template is wrong.
/// @param {String|Struct} _template
/// @param {Struct} [_data]
/// @returns {String}
function widgets_live_export(_template, _data = {}) {
	var _json = __widgets_live_build(_template, _data, {}, "widgets_live_export");
	if (is_undefined(_json)) return "";
	__widgets_result(WidgetsError.Ok);
	return json_parse(_json).scene;
}
