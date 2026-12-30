extends Button

func _ready() -> void:
	pressed.connect(_toggle_fullscreen)

func _toggle_fullscreen() -> void:
	if OS.has_feature("web"):
		_toggle_web_fullscreen()
		return
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _toggle_web_fullscreen() -> void:
	var js := """
	(function () {
		var doc = document;
		var el = doc.documentElement;
		if (!doc.fullscreenElement && !doc.webkitFullscreenElement) {
			var req = el.requestFullscreen || el.webkitRequestFullscreen;
			if (req) {
				var p = req.call(el);
				if (p && p.catch) p.catch(function () {});
			}
			try {
				if (screen.orientation && screen.orientation.lock) {
					var lp = screen.orientation.lock('landscape');
					if (lp && lp.catch) lp.catch(function () {});
				}
			} catch (e) {}
		} else {
			var ex = doc.exitFullscreen || doc.webkitExitFullscreen;
			if (ex) ex.call(doc);
			try {
				if (screen.orientation && screen.orientation.unlock) {
					screen.orientation.unlock();
				}
			} catch (e) {}
		}
	})();
	"""
	JavaScriptBridge.eval(js, true)
