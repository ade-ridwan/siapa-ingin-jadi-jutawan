extends RefCounted
# Mengelola 4 tombol jawaban: teks auto-fit, style warna, dan animasi pilihan.

signal chosen(index: int)

const REGION_NORMAL := Rect2(51, 15, 1241, 447) # biru
const REGION_HIGHLIGHT := Rect2(1395, 15, 1242, 447) # emas
const REGION_CORRECT := Rect2(51, 1052, 1241, 447) # hijau
const REGION_WRONG := Rect2(1395, 1052, 1241, 447) # merah

const CONTENT_MARGIN_X := 24.0
const CONTENT_MARGIN_Y := 3.0
const FONT_SIZES := [12, 11, 10, 9]
const LETTERS := ["A", "B", "C", "D"]

var buttons: Array[Button] = []
var _base_positions: Array[Vector2] = []
var _default_styles: Array[Dictionary] = []
var _layout_offset: Vector2 = Vector2.ZERO
var _tween_owner: Node
var _choice_tween: Tween
var _pulse_tween: Tween

func _init(owner: Node, answer_buttons: Array[Button]) -> void:
	_tween_owner = owner
	buttons = answer_buttons
	for i in buttons.size():
		var btn := buttons[i]
		btn.pressed.connect(_on_pressed.bind(i))
		btn.pivot_offset = btn.size / 2.0
		_base_positions.append(btn.position)
		var styles := {}
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			styles[state] = btn.get_theme_stylebox(state)
		_default_styles.append(styles)

func _on_pressed(index: int) -> void:
	chosen.emit(index)

func base_position(index: int) -> Vector2:
	return _base_positions[index] + _layout_offset

func set_layout_offset(offset: Vector2) -> void:
	_layout_offset = offset
	for i in buttons.size():
		buttons[i].position = base_position(i)

func reset_styles() -> void:
	for i in buttons.size():
		for state in _default_styles[i]:
			buttons[i].add_theme_stylebox_override(state, _default_styles[i][state])

func _apply_style(index: int, region: Rect2) -> void:
	var btn := buttons[index]
	var base: StyleBoxTexture = _default_styles[index]["normal"]
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxTexture = base.duplicate()
		style.region_rect = region
		btn.add_theme_stylebox_override(state, style)

func prepare_question(options: Array) -> void:
	reset_styles()
	for i in buttons.size():
		var btn := buttons[i]
		btn.text = "%s. %s" % [LETTERS[i], options[i]] if i < options.size() else ""
		btn.disabled = false
		btn.visible = true
		btn.modulate = Color(1, 1, 1, 0)
		btn.position = base_position(i) + Vector2(0, 18)
		btn.scale = Vector2.ONE
		_fit_text(btn)

func add_reveal_tweens(tween: Tween) -> void:
	for i in buttons.size():
		var delay := 0.25 + i * 0.07
		tween.tween_property(buttons[i], "modulate:a", 1.0, 0.2).set_delay(delay)
		tween.tween_property(buttons[i], "position", base_position(i), 0.32).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func focus_choice(index: int) -> void:
	kill_tweens()
	_apply_style(index, REGION_HIGHLIGHT)
	_choice_tween = _tween_owner.create_tween().set_parallel(true)
	for i in buttons.size():
		if i == index:
			_choice_tween.tween_property(buttons[i], "scale", Vector2(1.06, 1.06), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_choice_tween.tween_property(buttons[i], "modulate:a", 0.45, 0.25)
	_pulse_tween = _tween_owner.create_tween().set_loops()
	_pulse_tween.tween_interval(0.2)
	_pulse_tween.tween_property(buttons[index], "scale", Vector2(1.075, 1.075), 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(buttons[index], "scale", Vector2(1.05, 1.05), 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func eliminate(indices: Array) -> void:
	for idx in indices:
		if idx < 0 or idx >= buttons.size():
			continue
		var btn := buttons[idx]
		btn.disabled = true
		var tw := _tween_owner.create_tween()
		tw.tween_property(btn, "modulate:a", 0.25, 0.22)

func mark_correct(index: int) -> void:
	kill_tweens()
	_apply_style(index, REGION_CORRECT)
	_animate_result(index, index, true)

func mark_wrong(selected_index: int, correct_index: int) -> void:
	kill_tweens()
	if selected_index >= 0:
		_apply_style(selected_index, REGION_WRONG)
	_apply_style(correct_index, REGION_CORRECT)
	_animate_result(selected_index, correct_index, false)

func hide_animated() -> void:
	kill_tweens()
	for i in buttons.size():
		var btn := buttons[i]
		btn.disabled = true
		var tw := _tween_owner.create_tween().set_parallel(true)
		tw.tween_property(btn, "modulate:a", 0.0, 0.25).set_delay(i * 0.04)
		tw.tween_property(btn, "position", base_position(i) + Vector2(0, 14), 0.25).set_delay(i * 0.04).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(_hide_button.bind(btn))

func kill_tweens() -> void:
	if _choice_tween and _choice_tween.is_valid():
		_choice_tween.kill()
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()

func _animate_result(selected_index: int, correct_index: int, is_correct: bool) -> void:
	for btn in buttons:
		btn.scale = Vector2.ONE
	_choice_tween = _tween_owner.create_tween().set_parallel(true)
	for i in buttons.size():
		var btn := buttons[i]
		if i == selected_index and is_correct:
			_choice_tween.tween_property(btn, "scale", Vector2(1.1, 1.1), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif i == correct_index and not is_correct:
			_choice_tween.tween_property(btn, "scale", Vector2(1.08, 1.08), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_choice_tween.tween_property(btn, "modulate:a", 1.0, 0.2)
		elif i != selected_index and i != correct_index:
			_choice_tween.tween_property(btn, "modulate:a", 0.35, 0.25)

func _hide_button(btn: Button) -> void:
	btn.visible = false

func _wrapped_height(font: Font, text: String, width: float, font_size: int, break_flags: int) -> float:
	return font.get_multiline_string_size(
		text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, -1, break_flags
	).y

func _truncate_to_fit(font: Font, text: String, width: float, font_size: int, max_height: float, break_flags: int) -> String:
	var low := 0
	var high := text.length()
	var best := "…"
	while low <= high:
		var mid := (low + high) / 2
		var candidate := text.left(mid).strip_edges() + "…"
		if _wrapped_height(font, candidate, width, font_size, break_flags) <= max_height:
			best = candidate
			low = mid + 1
		else:
			high = mid - 1
	return best

func _fit_text(btn: Button) -> void:
	btn.tooltip_text = ""
	var font := btn.get_theme_font("font")
	var available_width := btn.size.x - CONTENT_MARGIN_X * 2.0
	var available_height := btn.size.y - CONTENT_MARGIN_Y * 2.0
	var break_flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var chosen_size: int = FONT_SIZES.back()
	var fits := false
	for font_size in FONT_SIZES:
		if _wrapped_height(font, btn.text, available_width, font_size, break_flags) <= available_height:
			chosen_size = font_size
			fits = true
			break
	btn.add_theme_font_size_override("font_size", chosen_size)
	if not fits:
		btn.tooltip_text = btn.text
		btn.text = _truncate_to_fit(font, btn.text, available_width, chosen_size, available_height, break_flags)
