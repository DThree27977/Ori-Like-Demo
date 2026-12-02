extends Node2D
## Any Node2D in group "bashable" works. This stationary orb adds visual feedback.
@export var pulse_speed: float = 2.0
@export var pulse_amount: float = 0.12
var _clock: float = 0.0
var _flash: Tween
@onready var _core_scale: Vector2 = $Core.scale

func _process(delta: float) -> void:
	_clock += delta
	$Halo.scale = Vector2.ONE * (1.5 + sin(_clock * pulse_speed) * pulse_amount)
	$Orbit.rotation = _clock * 0.4

func on_bashed(_opposite_impulse: Vector2) -> void:
	# Projectiles/enemies can apply this impulse to their own velocity instead.
	if _flash != null and _flash.is_valid():
		_flash.kill()
	$Core.scale = _core_scale * 1.9
	_flash = create_tween()
	_flash.tween_property($Core, "scale", _core_scale, 0.3).set_trans(Tween.TRANS_QUAD)
