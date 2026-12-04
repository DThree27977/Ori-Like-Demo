extends Node2D
@export var float_height: float = 8.0
@export var float_speed: float = 1.4
var _home := Vector2.ZERO
var _clock: float = 0.0
var _tween: Tween
func _ready() -> void:
	add_to_group("bashable")
	_home = position
func _physics_process(delta: float) -> void:
	_clock += delta
	position = _home + Vector2(0, sin(_clock * float_speed) * float_height)
	$Visual/Orbit.rotation = _clock * 0.3
func on_bashed(_opposite_impulse: Vector2) -> void:
	$Burst.restart()
	$Burst.emitting = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	$Visual.scale = Vector2(1.5, 0.65)
	_tween = create_tween()
	_tween.tween_property($Visual, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
