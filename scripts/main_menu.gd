extends Node2D
@export var button_play: Button
@onready var play_sound: AudioStreamPlayer2D = $UI/ButtonPlay/PlayStart
@onready var bg_sound: AudioStreamPlayer2D = $Intro
@onready var btnSprite: AnimatedSprite2D = $UI/ButtonPlay/BtnPlay
@onready var background: Sprite2D = $BgMainMenu
@onready var logo: Sprite2D = $Logo
@onready var play_button: TextureButton = $UI/ButtonPlay
@onready var tagline: Label = $UI/Tagline
@onready var hint_label: Label = $UI/HintLabel
@onready var fade: ColorRect = $Transition/Fade

var _starting: bool = false
var _logo_base_scale: Vector2
var _logo_base_pos: Vector2
var _bg_base_scale: Vector2
var _play_base_scale: Vector2
var _play_base_pos: Vector2
var _tagline_base_pos: Vector2
var _hint_base_pos: Vector2
var _bg_tween: Tween
var _pulse_tween: Tween
var _logo_tween: Tween
var _hint_tween: Tween

# Called when the node enters the scene tree when the scene starts.
func _ready() -> void:
	_logo_base_scale = logo.scale
	_logo_base_pos = logo.position
	_bg_base_scale = background.scale
	_play_base_scale = play_button.scale
	_play_base_pos = play_button.position
	_tagline_base_pos = tagline.position
	_hint_base_pos = hint_label.position
	play_button.pivot_offset = play_button.size / 2.0
	play_button.mouse_entered.connect(_on_play_mouse_entered)
	play_button.mouse_exited.connect(_on_play_mouse_exited)
	btnSprite.play("default")
	_play_intro()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _play_intro() -> void:
	fade.color = Color(0.02, 0.02, 0.06, 1.0)
	logo.modulate.a = 0.0
	logo.scale = _logo_base_scale * 0.72
	tagline.modulate.a = 0.0
	tagline.position = _tagline_base_pos + Vector2(0, 10)
	play_button.modulate.a = 0.0
	play_button.position = _play_base_pos + Vector2(0, 20)
	hint_label.modulate.a = 0.0

	var tw := create_tween().set_parallel(true)
	tw.tween_property(fade, "color:a", 0.0, 0.85).set_ease(Tween.EASE_OUT)
	tw.tween_property(logo, "modulate:a", 1.0, 0.5).set_delay(0.2)
	tw.tween_property(logo, "scale", _logo_base_scale, 0.6).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(tagline, "modulate:a", 1.0, 0.35).set_delay(0.5)
	tw.tween_property(tagline, "position", _tagline_base_pos, 0.4).set_delay(0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(play_button, "modulate:a", 1.0, 0.4).set_delay(0.6)
	tw.tween_property(play_button, "position", _play_base_pos, 0.45).set_delay(0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(hint_label, "modulate:a", 0.95, 0.35).set_delay(0.9)
	await tw.finished
	_start_idle_animation()

func _start_idle_animation() -> void:
	_bg_tween = create_tween().set_loops()
	_bg_tween.tween_property(background, "scale", _bg_base_scale * 1.035, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bg_tween.tween_property(background, "scale", _bg_base_scale, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_logo_tween = create_tween().set_loops()
	_logo_tween.tween_property(logo, "position", _logo_base_pos + Vector2(0, -4), 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_logo_tween.tween_property(logo, "position", _logo_base_pos, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(play_button, "scale", _play_base_scale * 1.04, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(play_button, "scale", _play_base_scale, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	hint_label.modulate.a = 0.95
	_hint_tween = create_tween().set_loops()
	_hint_tween.tween_property(hint_label, "modulate:a", 0.7, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_hint_tween.tween_property(hint_label, "modulate:a", 0.95, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_play_mouse_entered() -> void:
	if not _starting:
		btnSprite.play("hover")

func _on_play_mouse_exited() -> void:
	if not _starting:
		btnSprite.play("default")

func _on_button_play_pressed() -> void:
	if _starting:
		return
	_starting = true
	play_button.disabled = true
	for t in [_bg_tween, _pulse_tween, _logo_tween, _hint_tween]:
		if t and t.is_valid():
			t.kill()
	bg_sound.stop()
	play_sound.play()
	btnSprite.play("active")

	var tw := create_tween().set_parallel(true)
	tw.tween_property(play_button, "scale", _play_base_scale * 1.14, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(logo, "scale", _logo_base_scale * 1.08, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(background, "scale", _bg_base_scale * 1.08, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(hint_label, "modulate:a", 0.0, 0.3)

	await play_sound.finished
	var fade_out := create_tween()
	fade_out.tween_property(fade, "color:a", 1.0, 0.45).set_ease(Tween.EASE_IN)
	await fade_out.finished
	get_tree().change_scene_to_file("res://scenes/MainGame.tscn")
