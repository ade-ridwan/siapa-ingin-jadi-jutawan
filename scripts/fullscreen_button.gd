extends Button

const TIME_TEXTURE := preload("res://assets/sprites/ui/assets_time.webp")
const EXPAND_REGION := Rect2(1797, 57, 383, 383)
const COLLAPSE_REGION := Rect2(2240, 57, 382, 383)

var _expand_icon: AtlasTexture
var _collapse_icon: AtlasTexture
var _state: bool = false
var _poll: float = 0.0

func _ready() -> void:
	pressed.connect(_toggle_fullscreen)
	_expand_icon = _make_atlas(EXPAND_REGION)
	_collapse_icon = _make_atlas(COLLAPSE_REGION)
	_state = _is_fullscreen()
	icon = _collapse_icon if _state else _expand_icon

func _make_atlas(region: Rect2) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = TIME_TEXTURE
	tex.region = region
	return tex

func _process(delta: float) -> void:
	_poll += delta
	if _poll < 0.3:
		return
	_poll = 0.0
	_set_fullscreen_state(_is_fullscreen())

func _is_fullscreen() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("!!(document.fullscreenElement || document.webkitFullscreenElement)", true))
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN

func _set_fullscreen_state(value: bool) -> void:
	if _state == value and icon != null:
		return
	_state = value
	icon = _collapse_icon if value else _expand_icon

func _toggle_fullscreen() -> void:
	if OS.has_feature("web"):
		_toggle_web_fullscreen()
	else:
		var mode := DisplayServer.window_get_mode()
		if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_poll = 0.0

func _toggle_web_fullscreen() -> void:
	var js := """
	(function () {
		var doc = document;
		var el = doc.documentElement;
		function lockLandscape() {
			try {
				if (screen.orientation && screen.orientation.lock) {
					var lp = screen.orientation.lock('landscape');
					if (lp && lp.catch) lp.catch(function () {});
				}
			} catch (e) {}
		}
		if (!doc.fullscreenElement && !doc.webkitFullscreenElement) {
			var req = el.requestFullscreen || el.webkitRequestFullscreen;
			if (req) {
				try {
					var p = req.call(el);
					if (p && p.then) {
						p.then(lockLandscape).catch(function () {});
					} else {
						lockLandscape();
					}
				} catch (e) {}
			}
		} else {
			var ex = doc.exitFullscreen || doc.webkitExitFullscreen;
			if (ex) {
				try {
					var ep = ex.call(doc);
					if (ep && ep.catch) ep.catch(function () {});
				} catch (e) {}
			}
			try {
				if (screen.orientation && screen.orientation.unlock) {
					screen.orientation.unlock();
				}
			} catch (e) {}
		}
	})();
	"""
	JavaScriptBridge.eval(js, true)
