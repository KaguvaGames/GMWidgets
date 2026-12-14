draw_clear(WG_PAPER);
if (step < array_length(steps)) {
	var _next = false;
	try { _next = steps[step](); }
	catch (_e) { check("step " + string(step) + " threw", false, _e.message + " " + string(_e.stacktrace)); _next = true; }
	if (_next) { step++; wait = 0; } else wait++;
	wg_text(360, 400, "Testing... " + string(step) + " / " + string(array_length(steps)), 34, WG_INK, true, fa_center);
	wg_text(360, 460, string(passes) + " passed, " + string(fails) + " failed", 28, WG_INK, false, fa_center);
} else if (!finished) {
	finished = true;
	wg_tour_start();
}
