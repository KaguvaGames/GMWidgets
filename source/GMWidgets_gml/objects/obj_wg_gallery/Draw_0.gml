draw_clear(WG_PAPER);
wg_text(30, 52, "Sizes", 44, WG_INK, true);
if (wg_button(244, 20, 140, 64, "Care", kind == "care" ? WG_INK : WG_BLUE)) kind = "care";
if (wg_button(400, 20, 140, 64, "Pet", kind == "pet" ? WG_INK : WG_BLUE)) kind = "pet";
if (wg_button(556, 20, 140, 64, "Match", kind == "match" ? WG_INK : WG_BLUE)) kind = "match";

wg_wallpaper(22, 100, 676, 1000);
var _t = widgets_time(ahead * 3600);
if (kind != "care") widgets_preview_draw(kind, "small", 44, 124, 196, _t);
widgets_preview_draw(kind, "medium", 256, 124, 420, _t);
if (kind == "pet") {
	widgets_preview_draw(kind, "large", 44, 340, 440, _t);
	widgets_preview_draw(kind, "lock_rect", 496, 356, 190, _t);
	widgets_preview_draw(kind, "lock_circle", 536, 470, 110, _t);
	wg_text(590, 610, "lock screen", 20, c_white, false, fa_center);
	// the schedule: what the home screen will show later, without the game
	wg_text(44, 860, "In " + string(ahead) + " h", 28, c_white, true);
	if (wg_button(200, 826, 100, 64, "-", WG_INK, ahead > 0)) ahead--;
	if (wg_button(316, 826, 100, 64, "+", WG_INK, ahead < 12)) ahead++;
	var _sc = widgets_time();
	for (var _i = 0; _i < 4; _i++) {
		widgets_preview_draw(kind, "small", 44 + _i * 161, 930, 148, _sc + _i * 4 * 3600);
		wg_text(118 + _i * 161, 1088 - 1, "+" + string(_i * 4) + " h", 16, c_white, false, fa_center);
	}
}
if (widgets_is_supported(WidgetsFeature.RequestAdd)) {
	if (wg_button(22, 1108, 676, 60, "Put this widget on my home screen", WG_INK)) widgets_request_add(kind);
}
