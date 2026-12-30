extends Control
signal timeout

@export var duration: float = 15.0
@export var warning_time: float = 5.0

@onready var clock_icon: TextureRect = $ClockIcon
@onready var time_label: Label = $TimeLabel
@onready var unit_label: Label = $UnitLabel

var time_left: float = 15.0
var _running: bool = false
var _paused: bool = false
var _warning: bool = false
var _pulse_time: float = 0.0
var _panel_style: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size / 2.0
	_panel_style = StyleBoxFlat.new()
	_panel_style.bg_color = Color(0.027, 0.0, 0.18, 0.92)
	_panel_style.border_color = Color(0.68, 0.8, 0.19, 1.0)
	_panel_style.set_border_width_all(2)
	_panel_style.set_corner_radius_all(14)
	_panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	_panel_style.shadow_size = 6
	_panel_style.shadow_offset = Vector2(0, 2)
	reset()

func reset() -> void:
	_running = false
	_paused = false
	time_left = duration
	_warning = false
	_pulse_time = 0.0
	scale = Vector2.ONE
	time_label.modulate = Color.WHITE
	clock_icon.modulate = Color.WHITE
	_update_label()
	queue_redraw()

func start(new_duration: float = -1.0) -> void:
	if new_duration > 0.0:
		duration = new_duration
	time_left = duration
	_paused = false
	_warning = false
	_pulse_time = 0.0
	scale = Vector2.ONE
	time_label.modulate = Color.WHITE
	clock_icon.modulate = Color.WHITE
	_running = true
	_update_label()
	queue_redraw()

func stop() -> void:
	_running = false
	_paused = false
	_warning = false
	_pulse_time = 0.0
	scale = Vector2.ONE
	time_label.modulate = Color.WHITE
	clock_icon.modulate = Color.WHITE
	queue_redraw()

func pause() -> void:
	if _running:
		_running = false
		_paused = true

func resume() -> void:
	if _paused:
		_paused = false
		_running = true

func mark_time_up() -> void:
	_running = false
	_paused = false
	time_left = 0.0
	_warning = true
	scale = Vector2.ONE
	time_label.modulate = Color(1.0, 0.34, 0.3, 1.0)
	clock_icon.modulate = Color(1.0, 0.45, 0.42, 1.0)
	time_label.text = "0"
	queue_redraw()

func _process(delta: float) -> void:
	if not _running:
		return
	time_left = maxf(time_left - delta, 0.0)
	_pulse_time += delta
	_warning = time_left <= warning_time
	if _warning:
		var pulse := 0.5 + 0.5 * sin(_pulse_time * 10.0)
		time_label.modulate = Color(1.0, 0.32 + 0.2 * pulse, 0.28 + 0.15 * pulse, 1.0)
		clock_icon.modulate = Color(1.0, 0.48, 0.45, 1.0)
		scale = Vector2.ONE * (1.0 + 0.05 * pulse)
	else:
		time_label.modulate = Color.WHITE
		clock_icon.modulate = Color.WHITE
		scale = Vector2.ONE
	_update_label()
	queue_redraw()
	if time_left <= 0.0:
		_running = false
		timeout.emit()

func _update_label() -> void:
	time_label.text = str(int(ceil(time_left))) if time_left > 0.0 else "0"

func _draw() -> void:
	if _panel_style == null:
		return
	_panel_style.border_color = Color(1.0, 0.28, 0.24, 1.0) if _warning else Color(0.68, 0.8, 0.19, 1.0)
	draw_style_box(_panel_style, Rect2(Vector2.ZERO, size))
	var ratio := clampf(time_left / maxf(duration, 0.001), 0.0, 1.0)
	var bar_x := 12.0
	var bar_y := size.y - 11.0
	var bar_w := size.x - 24.0
	draw_rect(Rect2(bar_x, bar_y, bar_w, 5.0), Color(0.18, 0.42, 0.75, 0.3))
	if ratio > 0.0:
		var bar_color := Color(1.0, 0.76, 0.28, 1.0)
		if _warning:
			bar_color = Color(1.0, 0.28, 0.24, 1.0)
		draw_rect(Rect2(bar_x, bar_y, bar_w * ratio, 5.0), bar_color)
