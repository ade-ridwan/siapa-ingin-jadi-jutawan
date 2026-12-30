extends RefCounted
# Mengatur kapan host muncul/keluar panggung.

const ENTER_DURATION := 0.35
const EXIT_DURATION := 0.25

var sprite: AnimatedSprite2D
var base_pos: Vector2
var _owner: Node
var _tween: Tween
var _present: bool = false

func _init(owner: Node, host_sprite: AnimatedSprite2D, host_base_pos: Vector2) -> void:
	_owner = owner
	sprite = host_sprite
	base_pos = host_base_pos

func mark_present() -> void:
	_present = true

func is_present() -> bool:
	return _present

func appear(anim_name: String = "talk") -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	sprite.play(anim_name)
	if _present and sprite.visible and sprite.modulate.a >= 0.98 and sprite.position.is_equal_approx(base_pos):
		return
	_present = true
	_tween = _owner.create_tween().set_parallel(true)
	if sprite.visible and sprite.modulate.a > 0.05:
		_tween.tween_property(sprite, "modulate:a", 1.0, 0.18)
		_tween.tween_property(sprite, "position", base_pos, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		sprite.visible = true
		sprite.position = base_pos + Vector2(38, 0)
		sprite.modulate.a = 0.0
		_tween.tween_property(sprite, "modulate:a", 1.0, ENTER_DURATION * 0.8)
		_tween.tween_property(sprite, "position", base_pos, ENTER_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func leave() -> void:
	if not sprite.visible:
		_present = false
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_present = false
	_tween = _owner.create_tween().set_parallel(true)
	_tween.tween_property(sprite, "modulate:a", 0.0, EXIT_DURATION * 0.8)
	_tween.tween_property(sprite, "position", base_pos + Vector2(0, 20), EXIT_DURATION).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(_hide_finished)

func _hide_finished() -> void:
	if _present:
		return
	sprite.visible = false
	sprite.position = base_pos
	sprite.modulate.a = 1.0
