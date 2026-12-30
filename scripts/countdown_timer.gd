extends Control
signal timeout

const TIME_TEXTURE := preload("res://assets/sprites/ui/assets_time.webp")
const PANEL_REGION := Rect2(66, 24, 956, 428)
const PANEL_RECT := Rect2(0, 4, 102, 46)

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

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size / 2.0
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
	var panel_tint := Color.WHITE
	if _warning:
		var pulse := 0.5 + 0.5 * sin(_pulse_time * 10.0)
		panel_tint = Color(1.0, 0.78 + 0.12 * pulse, 0.74 + 0.15 * pulse, 1.0)
	draw_texture_rect_region(TIME_TEXTURE, PANEL_RECT, PANEL_REGION, panel_tint)
	var ratio := clampf(time_left / maxf(duration, 0.001), 0.0, 1.0)
	var bar_x := 20.0
	var bar_y := 36.0
	var bar_w := 60.0
	draw_rect(Rect2(bar_x, bar_y, bar_w, 4.0), Color(0.02, 0.04, 0.14, 0.55))
	if ratio > 0.0:
		var bar_color := Color(0.36, 0.82, 1.0, 1.0)
		if _warning:
			bar_color = Color(1.0, 0.32, 0.28, 1.0)
		draw_rect(Rect2(bar_x, bar_y, bar_w * ratio, 4.0), bar_color)
