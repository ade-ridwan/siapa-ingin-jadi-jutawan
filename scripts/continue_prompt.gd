extends Control
signal decision(keep_going: bool)

const QuizDataScript = preload("res://scripts/quiz_data.gd")

@onready var panel: Panel = $Panel
@onready var dim: ColorRect = $Dim
@onready var title_label: Label = $Panel/TitleLabel
@onready var message_label: Label = $Panel/MessageLabel
@onready var sub_label: Label = $Panel/SubLabel
@onready var btn_continue: Button = $Panel/BtnContinue
@onready var btn_stop: Button = $Panel/BtnStop

var _busy: bool = false
var _panel_base_pos: Vector2

func _ready() -> void:
	visible = false
	_panel_base_pos = panel.position
	btn_continue.pressed.connect(_choose.bind(true))
	btn_stop.pressed.connect(_choose.bind(false))
	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()

func _layout_ui() -> void:
	var view := get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	size = view
	dim.position = Vector2.ZERO
	dim.size = view
	var off := (view - Vector2(640, 360)) * 0.5
	panel.position = _panel_base_pos + off

func ask(current_prize: int, safe_prize: int, just_checkpoint: bool, next_number: int, total: int) -> bool:
	_busy = false
	btn_continue.disabled = true
	btn_stop.disabled = true
	if just_checkpoint:
		title_label.text = "CHECKPOINT TERCAPAI!"
		title_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.4, 1.0))
	else:
		title_label.text = "LANJUT KE SOAL BERIKUTNYA?"
		title_label.add_theme_color_override("font_color", Color(0.8, 0.93, 1.0, 1.0))
	message_label.text = "Hadiah Anda sekarang: %s" % QuizDataScript.format_prize(current_prize)
	if just_checkpoint:
		sub_label.text = "Checkpoint aman: %s  •  Soal berikutnya %d/%d" % [
			QuizDataScript.format_prize(safe_prize), next_number, total
		]
	elif safe_prize > 0:
		sub_label.text = "Jika salah, hadiah aman terakhir: %s" % QuizDataScript.format_prize(safe_prize)
	else:
		sub_label.text = "Belum ada checkpoint aman  •  Soal berikutnya %d/%d" % [next_number, total]

	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.9, 0.9)
	modulate.a = 0.0
	visible = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.2)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	btn_continue.disabled = false
	btn_stop.disabled = false
	var result: bool = await decision
	return result

func _choose(keep_going: bool) -> void:
	if _busy:
		return
	_busy = true
	btn_continue.disabled = true
	btn_stop.disabled = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.tween_property(panel, "scale", Vector2(0.92, 0.92), 0.16).set_ease(Tween.EASE_IN)
	await tw.finished
	visible = false
	decision.emit(keep_going)
