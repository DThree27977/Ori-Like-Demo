extends StaticBody2D
@export var bounce_speed: float = 850.0
@export var retrigger_delay: float = 0.18
var _cooldown: float = 0.0
var _tween: Tween
func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
func on_player_stood(actor: CharacterBody2D, impact_speed: float) -> bool:
	if _cooldown > 0.0 or impact_speed < 0.0 or not actor.has_method("bounce"):
		return false
	_cooldown = retrigger_delay
	actor.bounce(bounce_speed)
	$Spores.restart()
	$Spores.emitting = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	$Visual.scale = Vector2(1.3, 0.58)
	_tween = create_tween()
	_tween.tween_property($Visual, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	get_node("/root/AudioManager").play_jump(true)
	return true
