extends Node2D

const QuizData = preload("res://scripts/quiz_data.gd")
const AnswerOptions = preload("res://scripts/answer_options.gd")
const HostController = preload("res://scripts/host_controller.gd")

@onready var btn_answers: Array[Button] = [
	$UI/BtnOption,
	$UI/BtnOption2,
	$UI/BtnOption3,
	$UI/BtnOption4
]
@onready var correct_sound: AudioStreamPlayer2D = $Correct
@onready var wrong_sound: AudioStreamPlayer2D = $Wrong
@onready var main_theme: AudioStreamPlayer2D = $MainTheme
@onready var jackpot_sound: AudioStreamPlayer2D = $Jackpot
@onready var phone_sound: AudioStreamPlayer2D = $PhoneSound
@onready var play_start_sound: AudioStreamPlayer2D = $PlayStart
@onready var contestant: AnimatedSprite2D = $Contestant
@onready var host_sprite: AnimatedSprite2D = $Host
@onready var question_label: RichTextLabel = $UI/QuestionLabel
@onready var countdown: Control = $UI/Timer
@onready var prize_board: Control = $UI/PrizeBoard
@onready var continue_prompt: Control = $UI/ContinuePrompt
@onready var lifeline_popup: Control = $UI/LifelinePopup
@onready var play_again_button: Button = $UI/ButtonPlayAgain
@onready var fullscreen_button: Control = $UI/FullscreenButton
@onready var btn_audience: Button = $UI/ButtonVote
@onready var btn_fifty: Button = $UI/ButtonFifty
@onready var btn_phone: Button = $UI/ButtonCall
@onready var background: Sprite2D = $BgMainMenu
@onready var camera: Camera2D = $Camera2D
@onready var flash: ColorRect = $Transition/Flash
@onready var fade: ColorRect = $Transition/Fade

const SUSPENSE_DURATION := 1.5
const CORRECT_RESULT_DURATION := 2.3
const QUESTION_TIME := 15.0
const HOST_READ_HOLD := 0.6
const HOST_TALK_HOLD := 1.1
const CAMERA_OVERVIEW_POS := Vector2(320, 180)
const CAMERA_ZOOM := 1.25
const CAMERA_HOST_ZOOM := 1.28
const PLAY_AREA_RIGHT := 454.0
const PLAY_AREA_CENTER_X := PLAY_AREA_RIGHT * 0.5
const HOST_CAMERA_SCREEN_Y := 104.0
const CAMERA_DURATION := 0.45
const DESIGN_SIZE := Vector2(640, 360)
const LIFELINE_SOUND_DB := 8.0
const MAIN_THEME_DUCK_DB := -10.0
const LETTERS := ["A", "B", "C", "D"]

var quiz := QuizData.new()
var answer_options: AnswerOptions
var _host: HostController
var _lifelines_used := {"audience": false, "fifty": false, "phone": false}
var current_index: int = 0
var current_prize: int = 0
var safe_prize: int = 0
var last_checkpoint_index: int = -1
var is_answering: bool = false

var _label_base_pos: Vector2
var _host_base_pos: Vector2
var _contestant_base_pos: Vector2
var _bg_base_scale: Vector2
var _design_label_pos: Vector2
var _design_timer_pos: Vector2
var _design_fullscreen_pos: Vector2
var _design_board_pos: Vector2
var _design_play_again_pos: Vector2
var _design_lifeline_positions: Array[Vector2] = []
var _design_bg_pos: Vector2
var _design_bg_scale: Vector2
var _question_tween: Tween
var _shake_tween: Tween
var _ambient_tween: Tween
var _camera_tween: Tween
var _play_again_tween: Tween
var _theme_duck_tween: Tween

func _ready() -> void:
	quiz.load_from()
	_label_base_pos = question_label.position
	_design_label_pos = question_label.position
	_design_timer_pos = countdown.position
	_design_fullscreen_pos = fullscreen_button.position
	_design_board_pos = prize_board.position
	_design_play_again_pos = play_again_button.position
	_design_lifeline_positions = [btn_audience.position, btn_fifty.position, btn_phone.position]
	_host_base_pos = host_sprite.position
	_contestant_base_pos = contestant.position
	_design_bg_pos = background.position
	_design_bg_scale = background.scale
	_bg_base_scale = background.scale
	question_label.pivot_offset = question_label.size / 2.0
	camera.make_current()
	camera.position = CAMERA_OVERVIEW_POS
	camera.zoom = Vector2.ONE
	camera.offset = Vector2.ZERO

	answer_options = AnswerOptions.new(self, btn_answers)
	answer_options.chosen.connect(_on_answer_pressed)
	_host = HostController.new(self, host_sprite, _host_base_pos)
	countdown.timeout.connect(_on_time_up)
	prize_board.setup(quiz.prize_list(), quiz.checkpoint_indices(), quiz.jackpot_amount())
	btn_audience.pressed.connect(_use_audience)
	btn_fifty.pressed.connect(_use_fifty)
	btn_phone.pressed.connect(_use_phone)
	play_again_button.pressed.connect(_on_play_again_pressed)
	play_again_button.visible = false
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_apply_layout()

	await _play_intro()

func _on_viewport_size_changed() -> void:
	_apply_layout()

func _apply_layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var off := (view - DESIGN_SIZE) * 0.5

	_label_base_pos = _design_label_pos + off
	question_label.position = _label_base_pos
	countdown.position = _design_timer_pos + off
	fullscreen_button.position = _design_fullscreen_pos + off
	prize_board.position = _design_board_pos + Vector2(off.x * 2.0, off.y)
	play_again_button.position = _design_play_again_pos + off
	var lifelines := [btn_audience, btn_fifty, btn_phone]
	for i in lifelines.size():
		lifelines[i].position = _design_lifeline_positions[i] + off
	if answer_options != null:
		answer_options.set_layout_offset(off)

	# Pertahankan komposisi background asli 16:9; perbesar hanya secukupnya
	# di sekitar pusat kamera agar menutupi seluruh viewport tanpa menggeser
	# posisi host/contestant terhadap panggung background.
	var anchor := CAMERA_OVERVIEW_POS
	var half_tex := background.texture.get_size() * 0.5
	var rel_center := _design_bg_pos - anchor
	var base_half := half_tex * _design_bg_scale
	var ext_x_right := rel_center.x + base_half.x
	var ext_x_left := -(rel_center.x - base_half.x)
	var ext_y_bottom := rel_center.y + base_half.y
	var ext_y_top := -(rel_center.y - base_half.y)
	var need_x := view.x * 0.5
	var need_y := view.y * 0.5
	var bg_k := 1.0
	if ext_x_right > 0.0:
		bg_k = maxf(bg_k, need_x / ext_x_right)
	if ext_x_left > 0.0:
		bg_k = maxf(bg_k, need_x / ext_x_left)
	if ext_y_bottom > 0.0:
		bg_k = maxf(bg_k, need_y / ext_y_bottom)
	if ext_y_top > 0.0:
		bg_k = maxf(bg_k, need_y / ext_y_top)
	if bg_k > 1.0:
		bg_k *= 1.02
	_bg_base_scale = _design_bg_scale * bg_k
	background.scale = _bg_base_scale
	background.position = anchor + rel_center * bg_k
	if _ambient_tween and _ambient_tween.is_valid():
		_ambient_tween.kill()
		_start_ambient()

# ---------- Intro & ambient ----------

func _play_intro() -> void:
	fade.color = Color(0.02, 0.02, 0.06, 1.0)
	flash.color = Color(1, 1, 1, 0)
	flash.visible = true
	question_label.visible = false
	question_label.modulate.a = 0.0
	play_again_button.visible = false
	countdown.reset()
	countdown.modulate.a = 0.0
	for btn in btn_answers:
		btn.visible = false
		btn.modulate.a = 0.0
	host_sprite.modulate.a = 0.0
	host_sprite.position = _host_base_pos + Vector2(0, 26)
	contestant.modulate.a = 0.0
	contestant.position = _contestant_base_pos + Vector2(-28, 0)
	main_theme.play()

	var tw := create_tween().set_parallel(true)
	tw.tween_property(fade, "color:a", 0.0, 0.75).set_ease(Tween.EASE_OUT)
	tw.tween_property(host_sprite, "modulate:a", 1.0, 0.45).set_delay(0.15)
	tw.tween_property(host_sprite, "position", _host_base_pos, 0.65).set_delay(0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(contestant, "modulate:a", 1.0, 0.45).set_delay(0.25)
	tw.tween_property(contestant, "position", _contestant_base_pos, 0.65).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	_host.mark_present()
	_start_ambient()
	show_question()

func _start_ambient() -> void:
	if _ambient_tween and _ambient_tween.is_valid():
		_ambient_tween.kill()
	_ambient_tween = create_tween().set_loops()
	_ambient_tween.tween_property(background, "scale", _bg_base_scale * 1.03, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ambient_tween.tween_property(background, "scale", _bg_base_scale, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _zoom_camera_to_host() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	camera.offset = Vector2.ZERO
	if _camera_tween and _camera_tween.is_valid():
		_camera_tween.kill()
	# Posisikan host di bagian atas tengah layar, di atas kotak soal.
	var host_center := host_sprite.position
	var cam_y := host_center.y - (HOST_CAMERA_SCREEN_Y - 180.0) / CAMERA_HOST_ZOOM
	var target := Vector2(host_center.x, cam_y)
	_camera_tween = create_tween().set_parallel(true)
	_camera_tween.tween_property(camera, "position", target, CAMERA_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_property(camera, "zoom", Vector2(CAMERA_HOST_ZOOM, CAMERA_HOST_ZOOM), CAMERA_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _zoom_camera_to_contestant() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	camera.offset = Vector2.ZERO
	if _camera_tween and _camera_tween.is_valid():
		_camera_tween.kill()
	# Fokus zoom ke contestant, di tengah area permainan (kiri sampai tepi papan skor).
	var target := contestant.position
	target.x = contestant.position.x - (PLAY_AREA_CENTER_X - 320.0) / CAMERA_ZOOM
	_camera_tween = create_tween().set_parallel(true)
	_camera_tween.tween_property(camera, "position", target, CAMERA_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_property(camera, "zoom", Vector2(CAMERA_ZOOM, CAMERA_ZOOM), CAMERA_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _reset_camera() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	camera.offset = Vector2.ZERO
	if _camera_tween and _camera_tween.is_valid():
		_camera_tween.kill()
	_camera_tween = create_tween().set_parallel(true)
	_camera_tween.tween_property(camera, "position", CAMERA_OVERVIEW_POS, CAMERA_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_property(camera, "zoom", Vector2.ONE, CAMERA_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _fade_question_label_for_zoom() -> void:
	var tw := create_tween()
	tw.tween_property(question_label, "modulate:a", 0.0, 0.22)

func _restore_question_label_after_zoom() -> void:
	var tw := create_tween()
	tw.tween_property(question_label, "modulate:a", 1.0, 0.22)

# ---------- Alur soal ----------

func show_question() -> void:
	if _question_tween and _question_tween.is_valid():
		_question_tween.kill()
	if _play_again_tween and _play_again_tween.is_valid():
		_play_again_tween.kill()
	play_again_button.visible = false
	if current_index >= quiz.size():
		_reset_camera()
		_play_win_sequence()
		return
	_zoom_camera_to_host()

	if not main_theme.playing:
		main_theme.volume_db = 0.0
		main_theme.play()
	is_answering = false
	contestant.play("think")
	_host.appear("read")

	var q := quiz.get_question(current_index)
	question_label.text = q["question"]
	question_label.visible = true
	question_label.visible_ratio = 0.0
	question_label.modulate.a = 0.0
	question_label.scale = Vector2(0.94, 0.94)
	question_label.position = _label_base_pos + Vector2(0, 10)
	question_label.pivot_offset = question_label.size / 2.0
	countdown.reset()
	countdown.modulate.a = 0.0
	answer_options.prepare_question(q["options"])
	prize_board.update_state(current_index, current_prize, false, false)

	_question_tween = create_tween()
	_question_tween.set_parallel(true)
	_question_tween.tween_property(question_label, "modulate:a", 1.0, 0.18)
	_question_tween.tween_property(question_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_question_tween.tween_property(question_label, "position", _label_base_pos, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_question_tween.tween_property(question_label, "visible_ratio", 1.0, 0.55).set_delay(0.1).set_ease(Tween.EASE_IN_OUT)
	_question_tween.tween_property(countdown, "modulate:a", 1.0, 0.2).set_delay(0.1)
	answer_options.add_reveal_tweens(_question_tween)
	_question_tween.chain().tween_callback(_finish_question_reveal.bind(current_index))

func _finish_question_reveal(q_index: int) -> void:
	if current_index != q_index:
		return
	is_answering = true
	countdown.start(QUESTION_TIME)
	# Beri waktu host membaca dengan animasi yang lebih lambat.
	await get_tree().create_timer(HOST_READ_HOLD).timeout
	if current_index != q_index or not is_answering:
		return
	host_sprite.play("talk")
	await get_tree().create_timer(HOST_TALK_HOLD).timeout
	if is_answering and current_index == q_index and host_sprite.visible:
		host_sprite.play("idle")
		_reset_camera()

# ---------- Lifelines ----------

func _can_use_lifeline(id: String) -> bool:
	return is_answering and not bool(_lifelines_used.get(id, true)) and not lifeline_popup.visible

func _mark_lifeline_used(btn: Button, id: String) -> void:
	_lifelines_used[id] = true
	btn.disabled = true
	btn.modulate = Color(1, 1, 1, 0.35)
	btn.mouse_default_cursor_shape = Control.CURSOR_ARROW

func _lettered_options(options: Array) -> Array[String]:
	var out: Array[String] = []
	for i in options.size():
		var letter: String = LETTERS[i] if i < LETTERS.size() else str(i + 1)
		out.append("%s. %s" % [letter, str(options[i])])
	return out

func _set_theme_duck(duck: bool) -> void:
	if _theme_duck_tween and _theme_duck_tween.is_valid():
		_theme_duck_tween.kill()
	_theme_duck_tween = create_tween()
	_theme_duck_tween.tween_property(main_theme, "volume_db", MAIN_THEME_DUCK_DB if duck else 0.0, 0.15)

func _start_lifeline_sound() -> void:
	if phone_sound.stream is AudioStreamMP3:
		phone_sound.stream.loop = true
	phone_sound.stop()
	phone_sound.volume_db = LIFELINE_SOUND_DB
	phone_sound.attenuation = 0.0
	phone_sound.play()
	_set_theme_duck(true)

func _stop_lifeline_sound() -> void:
	phone_sound.stop()
	phone_sound.volume_db = LIFELINE_SOUND_DB
	_set_theme_duck(false)

func _stop_all_audio() -> void:
	if _theme_duck_tween and _theme_duck_tween.is_valid():
		_theme_duck_tween.kill()
	main_theme.volume_db = 0.0
	for player in [main_theme, correct_sound, wrong_sound, jackpot_sound, phone_sound, play_start_sound]:
		if player:
			player.stop()
			player.volume_db = 0.0

func _use_fifty() -> void:
	if not _can_use_lifeline("fifty"):
		return
	_mark_lifeline_used(btn_fifty, "fifty")
	_start_lifeline_sound()
	var q := quiz.get_question(current_index)
	var correct := int(q["answer"])
	var wrongs: Array[int] = []
	for i in 4:
		if i != correct:
			wrongs.append(i)
	wrongs.shuffle()
	answer_options.eliminate([wrongs[0], wrongs[1]])
	await get_tree().create_timer(1.3).timeout
	if not lifeline_popup.visible:
		_stop_lifeline_sound()

func _build_audience_poll(correct_index: int) -> Array[int]:
	var percents: Array[int] = [0, 0, 0, 0]
	var correct_pct := randi_range(55, 75)
	percents[correct_index] = correct_pct
	var remaining := 100 - correct_pct
	var wrongs: Array[int] = []
	for i in 4:
		if i != correct_index:
			wrongs.append(i)
	var weights: Array[float] = []
	var total_weight := 0.0
	for i in wrongs.size():
		var w := randf_range(0.5, 1.0)
		weights.append(w)
		total_weight += w
	var allocated := 0
	for j in wrongs.size():
		var value: int
		if j < wrongs.size() - 1:
			value = int(round(float(remaining) * weights[j] / total_weight))
		else:
			value = remaining - allocated
		percents[wrongs[j]] = value
		allocated += value
	return percents

func _use_audience() -> void:
	if not _can_use_lifeline("audience"):
		return
	_mark_lifeline_used(btn_audience, "audience")
	var q := quiz.get_question(current_index)
	var correct := int(q["answer"])
	var percents := _build_audience_poll(correct)
	var labels := _lettered_options(q["options"])
	_start_lifeline_sound()
	countdown.pause()
	await lifeline_popup.show_audience(labels, percents)
	_stop_lifeline_sound()
	if is_answering:
		countdown.resume()

func _use_phone() -> void:
	if not _can_use_lifeline("phone"):
		return
	_mark_lifeline_used(btn_phone, "phone")
	var q := quiz.get_question(current_index)
	var correct := int(q["answer"])
	var suggestion := correct
	if randf() > 0.85:
		var wrongs: Array[int] = []
		for i in 4:
			if i != correct:
				wrongs.append(i)
		suggestion = wrongs[randi() % wrongs.size()]
	var labels := _lettered_options(q["options"])
	_start_lifeline_sound()
	countdown.pause()
	await lifeline_popup.show_phone(labels, suggestion)
	_stop_lifeline_sound()
	if is_answering:
		countdown.resume()

# ---------- Input jawaban ----------

func _on_answer_pressed(selected_index: int) -> void:
	if not is_answering:
		return
	is_answering = false
	countdown.stop()
	_stop_lifeline_sound()
	_zoom_camera_to_contestant()
	_fade_question_label_for_zoom()

	var q := quiz.get_question(current_index)
	var correct_index: int = int(q["answer"])
	answer_options.focus_choice(selected_index)

	# Tunggu kamera selesai zoom ke meja user sebelum tombol ditekan.
	await _camera_tween.finished
	_host.appear("point")
	contestant.play("press")
	await get_tree().create_timer(SUSPENSE_DURATION).timeout

	if selected_index == correct_index:
		await _handle_correct(selected_index)
	else:
		var message := "Jawaban Salah! Hadiah: %s" % QuizData.format_prize(safe_prize) if safe_prize > 0 else "Jawaban Salah! Tidak mendapat hadiah."
		_show_wrong_state(selected_index, correct_index, message)

func _handle_correct(selected_index: int) -> void:
	_reset_camera()
	_restore_question_label_after_zoom()
	answer_options.mark_correct(selected_index)
	main_theme.stop()

	var q_index := current_index
	current_prize = quiz.prize_amount(q_index)
	var is_final_question := q_index >= quiz.size() - 1
	# Soal terakhir (checkpoint ke-3/jackpot) ditangani oleh win sequence, bukan prompt checkpoint.
	var just_checkpoint := quiz.is_checkpoint(q_index) and not is_final_question
	if just_checkpoint:
		safe_prize = current_prize
		last_checkpoint_index = q_index
		_play_jackpot_sound()
	else:
		correct_sound.volume_db = 0.0
		correct_sound.play()
	prize_board.update_state(q_index + 1, current_prize, false, false)
	_host.appear("correct")
	contestant.play("correct")
	_flash(Color(0.25, 0.95, 0.45, 0.35), 0.4)

	if just_checkpoint:
		# Tunggu fanfare jackpot selesai sebelum menampilkan prompt lanjut/berhenti.
		await jackpot_sound.finished
	else:
		await get_tree().create_timer(CORRECT_RESULT_DURATION).timeout
		var sound_fade := create_tween()
		sound_fade.tween_property(correct_sound, "volume_db", -40.0, 0.3)
		await sound_fade.finished
		correct_sound.stop()
		correct_sound.volume_db = 0.0

	if q_index >= quiz.size() - 1:
		current_index += 1
		show_question()
		return

	_host.appear("idle_alt")
	var keep_going: bool = await continue_prompt.ask(
		current_prize, safe_prize, just_checkpoint, q_index + 2, quiz.size()
	)
	if not keep_going:
		_finish_stopped()
		return

	current_index += 1
	show_question()

func _on_time_up() -> void:
	if not is_answering:
		return
	is_answering = false
	_stop_lifeline_sound()
	countdown.mark_time_up()
	var correct_index: int = int(quiz.get_question(current_index)["answer"])
	var message := "WAKTU HABIS! Hadiah: %s" % QuizData.format_prize(safe_prize) if safe_prize > 0 else "WAKTU HABIS! Tidak mendapat hadiah."
	_show_wrong_state(-1, correct_index, message)

func _show_wrong_state(selected_index: int, correct_index: int, message: String) -> void:
	_reset_camera()
	answer_options.mark_wrong(selected_index, correct_index)
	prize_board.update_state(last_checkpoint_index + 1, safe_prize, false, true)
	main_theme.stop()
	wrong_sound.play()
	_host.appear("wrong")
	contestant.play("wrong")
	_flash(Color(1.0, 0.2, 0.2, 0.32), 0.4)
	_shake(7.0, 0.35)

	question_label.text = message
	question_label.visible_ratio = 1.0
	question_label.modulate.a = 0.0
	question_label.scale = Vector2(0.85, 0.85)
	question_label.pivot_offset = question_label.size / 2.0
	var label_tween := create_tween().set_parallel(true)
	label_tween.tween_property(question_label, "modulate:a", 1.0, 0.2)
	label_tween.tween_property(question_label, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_schedule_play_again(1.5, 0.95)

func _finish_stopped() -> void:
	is_answering = false
	countdown.stop()
	_reset_camera()
	var timer_fade := create_tween()
	timer_fade.tween_property(countdown, "modulate:a", 0.0, 0.25)
	prize_board.update_state(current_index + 1, current_prize, false, true)
	answer_options.hide_animated()
	_host.appear("correct")
	contestant.play("stand")
	_flash(Color(1.0, 0.85, 0.3, 0.35), 0.5)
	main_theme.stop()
	wrong_sound.stop()
	correct_sound.volume_db = 0.0
	correct_sound.play()
	var stop_tween := create_tween()
	stop_tween.tween_interval(1.6)
	stop_tween.tween_property(correct_sound, "volume_db", -40.0, 0.4)
	stop_tween.tween_callback(_stop_player.bind(correct_sound))

	question_label.visible = true
	question_label.text = "ANDA BERHENTI! Hadiah: %s" % QuizData.format_prize(current_prize)
	question_label.visible_ratio = 1.0
	question_label.modulate.a = 0.0
	question_label.scale = Vector2(0.8, 0.8)
	question_label.position = _label_base_pos
	question_label.pivot_offset = question_label.size / 2.0
	if _question_tween and _question_tween.is_valid():
		_question_tween.kill()
	_question_tween = create_tween().set_parallel(true)
	_question_tween.tween_property(question_label, "modulate:a", 1.0, 0.2)
	_question_tween.tween_property(question_label, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_schedule_play_again(1.0)

func _play_win_sequence() -> void:
	is_answering = false
	countdown.stop()
	prize_board.update_state(quiz.size(), quiz.jackpot_amount(), true, true)
	prize_board.celebrate()
	var timer_fade := create_tween()
	timer_fade.tween_property(countdown, "modulate:a", 0.0, 0.25)
	answer_options.hide_animated()
	_host.appear("correct")
	contestant.play("correct")
	_play_jackpot_sound()
	_flash(Color(1.0, 0.85, 0.3, 0.5), 0.6)

	question_label.visible = true
	question_label.text = "SELAMAT! ANDA MEMENANGKAN JACKPOT\n%s" % QuizData.format_prize(quiz.jackpot_amount())
	question_label.visible_ratio = 1.0
	question_label.modulate.a = 0.0
	question_label.scale = Vector2(0.7, 0.7)
	question_label.position = _label_base_pos
	question_label.pivot_offset = question_label.size / 2.0
	_question_tween = create_tween().set_parallel(true)
	_question_tween.tween_property(question_label, "modulate:a", 1.0, 0.2)
	_question_tween.tween_property(question_label, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_question_tween.chain().tween_callback(_celebrate_win_pulse)
	_schedule_play_again(1.2)

func _schedule_play_again(delay: float, hide_delay: float = -1.0) -> void:
	if _play_again_tween and _play_again_tween.is_valid():
		_play_again_tween.kill()
	play_again_button.visible = false
	play_again_button.disabled = true
	_play_again_tween = create_tween()
	if hide_delay >= 0.0:
		_play_again_tween.tween_interval(hide_delay)
		_play_again_tween.tween_callback(answer_options.hide_animated)
	var remaining := maxf(delay - maxf(hide_delay, 0.0), 0.0)
	if remaining > 0.0:
		_play_again_tween.tween_interval(remaining)
	_play_again_tween.tween_callback(_reveal_play_again)

func _reveal_play_again() -> void:
	play_again_button.visible = true
	play_again_button.disabled = false
	play_again_button.pivot_offset = play_again_button.size / 2.0
	play_again_button.modulate.a = 0.0
	play_again_button.scale = Vector2(0.85, 0.85)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(play_again_button, "modulate:a", 1.0, 0.2)
	tw.tween_property(play_again_button, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_play_again_pressed() -> void:
	if play_again_button.disabled:
		return
	play_again_button.disabled = true
	_stop_all_audio()
	play_start_sound.volume_db = 0.0
	play_start_sound.attenuation = 0.0
	play_start_sound.play()
	await play_start_sound.finished
	get_tree().change_scene_to_file("res://scenes/MainGame.tscn")

func _celebrate_win_pulse() -> void:
	var pulse := create_tween().set_loops()
	pulse.tween_property(question_label, "scale", Vector2(1.04, 1.04), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(question_label, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _stop_player(player: AudioStreamPlayer2D) -> void:
	player.stop()
	player.volume_db = 0.0

func _play_jackpot_sound() -> void:
	if _theme_duck_tween and _theme_duck_tween.is_valid():
		_theme_duck_tween.kill()
	main_theme.stop()
	main_theme.volume_db = 0.0
	correct_sound.stop()
	wrong_sound.stop()
	phone_sound.stop()
	jackpot_sound.stop()
	jackpot_sound.volume_db = 0.0
	jackpot_sound.attenuation = 0.0
	jackpot_sound.play()

# ---------- Efek layar ----------

func _flash(color: Color, duration: float) -> void:
	flash.color = Color(color.r, color.g, color.b, 0.0)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", color.a, duration * 0.25)
	tw.tween_property(flash, "color:a", 0.0, duration * 0.75).set_ease(Tween.EASE_OUT)

func _shake(intensity: float, duration: float) -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween()
	var steps := 6
	for i in range(steps):
		var falloff := 1.0 - float(i) / float(steps)
		var offset := Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)) * falloff
		_shake_tween.tween_property(camera, "offset", offset, duration / float(steps))
	_shake_tween.tween_property(camera, "offset", Vector2.ZERO, 0.08)
