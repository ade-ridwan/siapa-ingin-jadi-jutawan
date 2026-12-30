extends Control
signal closed

@onready var panel: Panel = $Panel
@onready var dim: ColorRect = $Dim
@onready var title_label: Label = $Panel/TitleLabel
@onready var sub_label: Label = $Panel/SubLabel
@onready var bars: VBoxContainer = $Panel/BarsContainer
@onready var suggestion_label: Label = $Panel/SuggestionLabel
@onready var phone_note_label: Label = $Panel/PhoneNoteLabel
@onready var voting_box: VBoxContainer = $Panel/VotingBox
@onready var voting_progress: ProgressBar = $Panel/VotingBox/VotingProgress
@onready var close_btn: Button = $Panel/BtnClose

const VOTING_DELAY := 2.0

var _busy: bool = false
var _closing: bool = false
var _bar_rows: Array[Dictionary] = []
var _panel_base_pos: Vector2

func _ready() -> void:
	visible = false
	voting_box.visible = false
	_panel_base_pos = panel.position
	close_btn.pressed.connect(_on_close_pressed)
	_build_bars()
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

func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	return style

func _build_bars() -> void:
	for i in 4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var name_label := Label.new()
		name_label.custom_minimum_size.x = 124
		name_label.add_theme_font_size_override("font_size", 10)
		name_label.add_theme_color_override("font_color", Color(0.86, 0.94, 1, 1))
		name_label.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.15, 1))
		name_label.add_theme_constant_override("outline_size", 2)
		var bar := ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.custom_minimum_size = Vector2(0, 14)
		bar.show_percentage = false
		bar.max_value = 100
		bar.value = 0
		bar.add_theme_stylebox_override("background", _bar_style(Color(0.06, 0.09, 0.24, 0.85)))
		bar.add_theme_stylebox_override("fill", _bar_style(Color(0.95, 0.72, 0.25, 0.95)))
		var pct_label := Label.new()
		pct_label.custom_minimum_size.x = 34
		pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pct_label.add_theme_font_size_override("font_size", 10)
		pct_label.add_theme_color_override("font_color", Color(0.72, 0.92, 1, 1))
		pct_label.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.15, 1))
		pct_label.add_theme_constant_override("outline_size", 2)
		row.add_child(name_label)
		row.add_child(bar)
		row.add_child(pct_label)
		bars.add_child(row)
		_bar_rows.append({"name": name_label, "bar": bar, "pct": pct_label})

func _open() -> void:
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.92, 0.92)
	modulate.a = 0.0
	visible = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.2)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished

func _close() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.tween_property(panel, "scale", Vector2(0.92, 0.92), 0.16).set_ease(Tween.EASE_IN)
	await tw.finished

func show_audience(option_texts: Array[String], percentages: Array[int]) -> void:
	_closing = false
	_busy = true
	title_label.text = "POLLING PENONTON"
	sub_label.text = "Penonton sedang memilih jawaban..."
	bars.visible = false
	suggestion_label.visible = false
	phone_note_label.visible = false
	voting_box.visible = true
	voting_progress.value = 0.0
	close_btn.text = "TUTUP"
	close_btn.disabled = true
	for i in _bar_rows.size():
		var row := _bar_rows[i]
		var name_label: Label = row["name"]
		var bar: ProgressBar = row["bar"]
		var pct_label: Label = row["pct"]
		var pct: int = percentages[i] if i < percentages.size() else 0
		name_label.text = option_texts[i] if i < option_texts.size() else ""
		pct_label.text = "%d%%" % pct
		bar.value = 0
	await _open()
	var vote_tween := create_tween()
	vote_tween.tween_property(voting_progress, "value", 1.0, VOTING_DELAY).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await vote_tween.finished
	if _closing or not visible:
		return
	voting_box.visible = false
	title_label.text = "HASIL POLLING PENONTON"
	sub_label.text = "Beginilah pilihan audiens saat ini"
	bars.visible = true
	var tween := create_tween().set_parallel(true)
	for i in _bar_rows.size():
		var row := _bar_rows[i]
		var bar: ProgressBar = row["bar"]
		var pct: int = percentages[i] if i < percentages.size() else 0
		tween.tween_property(bar, "value", float(pct), 0.55).set_delay(i * 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	close_btn.disabled = false
	_busy = false
	await closed

func show_phone(option_texts: Array[String], suggested_index: int) -> void:
	_closing = false
	_busy = true
	title_label.text = "MENGHUBUNGI TEMAN..."
	sub_label.text = "Temanmu sedang dihubungi, tunggu sebentar..."
	bars.visible = false
	voting_box.visible = false
	suggestion_label.visible = false
	phone_note_label.visible = false
	close_btn.text = "TUTUP"
	close_btn.disabled = true
	await _open()
	await get_tree().create_timer(1.8).timeout
	if _closing or not visible:
		return
	title_label.text = "SARAN TEMAN"
	sub_label.text = "Temanmu sudah memberikan saran:"
	if suggested_index >= 0 and suggested_index < option_texts.size():
		suggestion_label.text = option_texts[suggested_index]
	else:
		suggestion_label.text = "-"
	suggestion_label.visible = true
	phone_note_label.text = "Saran belum tentu benar. Tetap periksa dan putuskan sendiri!"
	phone_note_label.visible = true
	close_btn.disabled = false
	_busy = false
	await closed

func _on_close_pressed() -> void:
	if _busy or close_btn.disabled or _closing:
		return
	_closing = true
	close_btn.disabled = true
	await _close()
	visible = false
	_closing = false
	closed.emit()
