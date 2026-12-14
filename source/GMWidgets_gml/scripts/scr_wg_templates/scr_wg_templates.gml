// The looks of this demo: a virtual pet for the home screen and a match for the lock screen and the Dynamic Island.
// A template is a plain struct. "{energy}" is replaced by the value of the same name in the data.

/// @desc Gives the widgets the pictures and templates. Once, at the start of the game.
function wg_define_templates() {
	// ---- pictures: the widgets use them by name ----
	var _moods = ["happy", "hungry", "sleepy", "excited"], _icons = ["apple", "ball", "heart", "clock"], _teams = ["red", "blue"], _rooms = ["day", "night"];
	for (var _i = 0; _i < 4; _i++) widgets_image_set_sprite("pet_" + _moods[_i], spr_wg_pet, _i);
	for (var _i = 0; _i < 4; _i++) widgets_image_set_sprite("icon_" + _icons[_i], spr_wg_icons, _i);
	for (var _i = 0; _i < 2; _i++) widgets_image_set_sprite("team_" + _teams[_i], spr_wg_teams, _i);
	for (var _i = 0; _i < 2; _i++) widgets_image_set_sprite("room_" + _rooms[_i], spr_wg_room, _i);

	// ---- the pet ----
	var _ink = "#FFFFFF", _soft = "#D8FFFFFF", _panel = "#991B2440";
	var _energy_bar = { type: "progress", value: "{energy}", total: 100, color: "{bar}", track: "#50FFFFFF", height: 8 };
	// the button works on the home screen, without opening the game: the widget shows the state "fed" and the game hears about it later
	var _feed = { type: "button", text: "Feed", image: "icon_apple", background: "#F0784A", color: _ink,
		tap: { action: "feed", data: { food: "apple", amount: 30 }, background: true, show: "fed" } };
	var _play = { type: "button", text: "Play", image: "icon_ball", background: "#5A6ACF", color: _ink, action: "play" };

	widgets_define("pet", {
		background: { image: "room_{sky}", fit: "fill", color: "#2B3A67" },
		tap: "open_pet",
		small: {
			type: "column",
			children: [
				{ type: "image", image: "pet_{mood}", weight: 1 },
				{ type: "column", background: _panel, height: 46, padding_x: 14, padding_y: 7, gap: 4, children: [
					{ type: "text", text: "{line}", size: 13, bold: true, color: _ink },
					_energy_bar
				] }
			]
		},
		medium: {
			type: "row",
			children: [
				{ type: "image", image: "pet_{mood}", width: 150 },
				{ type: "column", weight: 1, background: _panel, padding: 14, gap: 7, children: [
					{ type: "text", text: "Mochi", size: 19, bold: true, color: _ink },
					{ type: "text", text: "{line}", size: 13, color: _soft },
					_energy_bar,
					{ type: "spacer" },
					{ type: "row", height: 36, gap: 8, children: [_feed, _play] }
				] }
			]
		},
		large: {
			type: "column",
			children: [
				{ type: "row", height: 56, padding_x: 18, padding_y: 12, children: [
					{ type: "text", text: "Mochi", size: 24, bold: true, color: _ink },
					{ type: "row", width: 92, background: _panel, radius: 16, padding_x: 10, gap: 6, align: "right", children: [
						{ type: "image", image: "icon_heart", width: 18 },
						{ type: "text", text: "{hearts}", size: 15, bold: true, color: _ink }
					] }
				] },
				{ type: "image", image: "pet_{mood}", weight: 1 },
				{ type: "column", background: _panel, height: 112, padding: 14, gap: 8, children: [
					{ type: "text", text: "{line}", size: 15, bold: true, color: _ink },
					_energy_bar,
					{ type: "spacer" },
					{ type: "row", height: 38, gap: 10, children: [_feed, _play] }
				] }
			]
		},
		lock_rect: {
			type: "row", gap: 8,
			children: [
				{ type: "ring", value: "{energy}", total: 100, width: 50, height: 50, color: c_white },
				{ type: "column", weight: 1, padding_y: 12, children: [
					{ type: "text", text: "Mochi", size: 15, bold: true },
					{ type: "text", text: "{line}", size: 12 }
				] }
			]
		},
		lock_circle: {
			type: "stack",
			children: [
				{ type: "ring", value: "{energy}", total: 100, color: c_white },
				{ type: "text", text: "{energy}", size: 20, bold: true, align: "center" }
			]
		}
	});

	// ---- a widget with a native view of the game's own: res/layout/wg_care.xml on Android, gmwidgets_custom.swift on iOS ----
	widgets_define("care", {
		background: { color: "#2B3A67", color2: "#3F2F6B", angle: 45 },
		tap: "open_pet",
		medium: { type: "row", padding: 14, gap: 12, children: [
			{ type: "image", image: "pet_{mood}", width: 100 },
			{ type: "custom", weight: 1, name: "wg_care", values: { text_food: "Food", text_sleep: "Sleep", text_fun: "Fun",
				progress_food: "{food}", progress_sleep: "{sleep}", progress_fun: "{fun}" } }
		] }
	});

	// ---- the match ----
	var _night = { color: "#16233F", color2: "#27406F", angle: 60 };
	var _bar = { type: "progress", from: "{begins}", to: "{ends}", color: "#FFC94D", track: "#33FFFFFF", height: 6 };
	var _clock = function(_size) { return { type: "countdown", to: "{ends}", size: _size, bold: true, align: "center", color: "#FFC94D", done_text: "Full time", font: "rounded" }; };
	var _team = function(_side, _name) {
		return { type: "column", width: 74, gap: 2, children: [
			{ type: "image", image: "team_" + _side, weight: 1 },
			{ type: "text", text: _name, size: 12, align: "center", color: "#D8FFFFFF" }
		] };
	};
	widgets_define("match", {
		tint: "#FFC94D",
		background: _night,
		tap: "open_match",
		small: {
			type: "column", padding: 14, gap: 4,
			children: [
				{ type: "text", text: "Next match", size: 13, color: "#D8FFFFFF", align: "center" },
				{ type: "row", weight: 1, gap: 6, children: [{ type: "image", image: "team_red" }, { type: "image", image: "team_blue" }] },
				{ type: "countdown", to: "{begins}", size: 24, bold: true, align: "center", color: "#FFC94D", done_text: "Kick-off!" }
			]
		},
		medium: {
			type: "row", padding: 16, gap: 8,
			children: [
				_team("red", "Comets"),
				{ type: "column", weight: 1, children: [
					{ type: "text", text: "Next match", size: 13, color: "#D8FFFFFF", align: "center" },
					{ type: "countdown", to: "{begins}", size: 34, bold: true, align: "center", color: "#FFC94D", done_text: "Kick-off!", weight: 1 },
					{ type: "button", text: "Set my team", background: "#5A6ACF", height: 34, width: 130, action: "lineup" }
				] },
				_team("blue", "Waves")
			]
		},
		live_height: 112,
		live: {
			type: "column", padding: 14, gap: 8,
			children: [
				{ type: "row", weight: 1, gap: 8, children: [
					_team("red", "Comets"),
					{ type: "column", weight: 1, children: [
						{ type: "text", text: "{red} - {blue}", size: 30, bold: true, align: "center", color: c_white, weight: 3, font: "rounded" },
						{ type: "countdown", to: "{ends}", size: 17, bold: true, align: "center", color: "#FFC94D", done_text: "Full time", weight: 2 }
					] },
					_team("blue", "Waves")
				] },
				_bar
			]
		},
		compact_leading: { type: "row", gap: 4, children: [{ type: "image", image: "team_red", width: 24 }, { type: "text", text: "{red}-{blue}", size: 14, bold: true }] },
		compact_trailing: { type: "countdown", to: "{ends}", size: 14, bold: true, align: "right", color: "#FFC94D", done_text: "End" },
		minimal: { type: "stack", padding: 5, children: [{ type: "ring", from: "{begins}", to: "{ends}", value: 0, color: "#FFC94D", thickness: 3 }, { type: "image", image: "icon_ball", width: 14, height: 14 }] },
		expanded_leading: { type: "row", gap: 6, children: [{ type: "image", image: "team_red", width: 44 }, { type: "text", text: "{red}", size: 28, bold: true }] },
		expanded_trailing: { type: "row", gap: 6, children: [{ type: "text", text: "{blue}", size: 28, bold: true, align: "right" }, { type: "image", image: "team_blue", width: 44 }] },
		expanded_center: _clock(24),
		expanded_bottom: { type: "column", padding_y: 10, gap: 10, children: [{ type: "text", text: "{note}", size: 14, align: "center", height: 20 }, _bar] }
	});
}
