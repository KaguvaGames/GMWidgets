// the widget shows the newest state when the player comes back or leaves
var _paused = os_is_paused();
if (_paused != was_paused) { was_paused = _paused; wg_pet_publish(); wg_report(); }
