extends Control
# Panel kanan: jackpot, checkpoint hadiah (awal/tengah/akhir), uang diperoleh, tangga hadiah dari bawah.

const QuizDataScript = preload("res://scripts/quiz_data.gd")
const CHECKPOINT_CAPTIONS := ["AWAL", "TENGAH", "AKHIR"]

@onready var jackpot_label: Label = $JackpotLabel
@onready var jackpot_tiers: HBoxContainer = $JackpotTiers
@onready var earned_label: Label = $EarnedLabel
@onready var rows: VBoxContainer = $Rows

var _row_panels: Array[PanelContainer] = []
var _row_index_labels: Array[Label] = []
var _row_amount_labels: Array[Label] = []
var _checkpoint_indices: Array[int] = []
var _tier_cards: Array[PanelContainer] = []
var _tier_amount_labels: Array[Label] = []
var _style_done: StyleBoxFlat
var _style_current: StyleBoxFlat
var _style_future: StyleBoxFlat
var _style_checkpoint: StyleBoxFlat
var _style_tier: StyleBoxFlat
var _style_tier_done: StyleBoxFlat
var _win_tween: Tween

func _ready() -> void:
	_style_done = _make_row_style(Color(0.05, 0.25, 0.14, 0.65), Color(0.25, 0.85, 0.45, 0.8))
	_style_current = _make_row_style(Color(0.28, 0.18, 0.03, 0.9), Color(1.0, 0.72, 0.22, 1.0))
	_style_future = _make_row_style(Color(0.06, 0.09, 0.24, 0.55), Color(0.2, 0.32, 0.6, 0.35))
	_style_checkpoint = _make_row_style(Color(0.07, 0.12, 0.3, 0.7), Color(1.0, 0.72, 0.22, 0.55))
	_style_tier = _make_row_style(Color(0.08, 0.1, 0.28, 0.85), Color(1.0, 0.72, 0.22, 0.55))
	_style_tier_done = _make_row_style(Color(0.05, 0.25, 0.14, 0.85), Color(0.25, 0.85, 0.45, 0.9))

func _make_row_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 5.0
	style.content_margin_right = 5.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0
	return style

func setup(prizes: Array[String], checkpoints: Array[int], jackpot_amount: int) -> void:
	for child in jackpot_tiers.get_children():
		child.queue_free()
	for child in rows.get_children():
		child.queue_free()
	_row_panels.clear()
	_row_index_labels.clear()
	_row_amount_labels.clear()
	_tier_cards.clear()
	_tier_amount_labels.clear()
	_checkpoint_indices = checkpoints.duplicate()

	jackpot_label.text = QuizDataScript.format_prize(jackpot_amount)
	_build_checkpoint_cards(prizes)

	# Tangga hadiah dari bawah ke atas: baris terbawah = hadiah soal 1.
	for actual_index in range(prizes.size() - 1, -1, -1):
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(0, 23)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		var idx := Label.new()
		idx.text = str(actual_index + 1)
		idx.custom_minimum_size.x = 16
		idx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		idx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		idx.add_theme_font_size_override("font_size", 9)
		idx.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.1, 1))
		idx.add_theme_constant_override("outline_size", 2)
		var amount := Label.new()
		amount.text = prizes[actual_index]
		amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		amount.add_theme_font_size_override("font_size", 10)
		amount.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.1, 1))
		amount.add_theme_constant_override("outline_size", 2)
		box.add_child(idx)
		box.add_child(amount)
		panel.add_child(box)
		rows.add_child(panel)
		_row_panels.append(panel)
		_row_index_labels.append(idx)
		_row_amount_labels.append(amount)

	update_state(0, 0, false, false)

func _build_checkpoint_cards(prizes: Array[String]) -> void:
	for i in _checkpoint_indices.size():
		var idx := _checkpoint_indices[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 25)
		card.add_theme_stylebox_override("panel", _style_tier)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -3)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		var caption := Label.new()
		caption.text = CHECKPOINT_CAPTIONS[i] if i < CHECKPOINT_CAPTIONS.size() else "CP %d" % (i + 1)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size", 7)
		caption.add_theme_color_override("font_color", Color(0.72, 0.9, 1, 0.95))
		caption.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.15, 1))
		caption.add_theme_constant_override("outline_size", 2)
		var amount := Label.new()
		var value := QuizDataScript.parse_prize(prizes[idx]) if idx < prizes.size() else 0
		amount.text = QuizDataScript.format_compact(value)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amount.add_theme_font_size_override("font_size", 8)
		amount.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
		amount.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.01, 1))
		amount.add_theme_constant_override("outline_size", 2)
		box.add_child(caption)
		box.add_child(amount)
		card.add_child(box)
		jackpot_tiers.add_child(card)
		_tier_cards.append(card)
		_tier_amount_labels.append(amount)

func update_state(current_index: int, earned: int, won: bool, finished: bool = false) -> void:
	if earned_label == null:
		return
	earned_label.text = QuizDataScript.format_prize(earned)
	var row_count := _row_panels.size()
	for display_pos in row_count:
		var actual_index := row_count - 1 - display_pos
		var state := "future"
		if won or actual_index < current_index:
			state = "done"
		elif actual_index == current_index and not finished:
			state = "current"
		var panel := _row_panels[display_pos]
		var idx := _row_index_labels[display_pos]
		var amount := _row_amount_labels[display_pos]
		var style: StyleBoxFlat
		var text_color: Color
		match state:
			"done":
				style = _style_done
				text_color = Color(0.7, 1.0, 0.8, 1.0)
			"current":
				style = _style_current
				text_color = Color(1.0, 0.9, 0.6, 1.0)
			_:
				var is_cp := _checkpoint_indices.has(actual_index)
				style = _style_checkpoint if is_cp else _style_future
				text_color = Color(0.72, 0.86, 1.0, 0.9) if is_cp else Color(0.68, 0.8, 1.0, 0.85)
		panel.add_theme_stylebox_override("panel", style)
		idx.add_theme_color_override("font_color", text_color)
		amount.add_theme_color_override("font_color", text_color)

	for i in _tier_cards.size():
		var cp_idx := _checkpoint_indices[i]
		var passed := won or cp_idx < current_index
		_tier_cards[i].add_theme_stylebox_override("panel", _style_tier_done if passed else _style_tier)
		_tier_amount_labels[i].add_theme_color_override(
			"font_color",
			Color(0.72, 1.0, 0.82, 1.0) if passed else Color(1.0, 0.88, 0.45, 1.0)
		)

	earned_label.add_theme_color_override(
		"font_color",
		Color(1.0, 0.86, 0.4, 1.0) if won else Color(0.85, 0.95, 1.0, 1.0)
	)

func celebrate() -> void:
	if _win_tween and _win_tween.is_valid():
		_win_tween.kill()
	jackpot_label.pivot_offset = jackpot_label.size / 2.0
	_win_tween = create_tween().set_loops()
	_win_tween.tween_property(jackpot_label, "scale", Vector2(1.07, 1.07), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_win_tween.tween_property(jackpot_label, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
