extends StaticBody2D
enum Phase { SOLID, WARNING, ABSENT, REFORM }
@export var crumble_delay: float = 0.8
@export var absent_seconds: float = 3.0
@export var reform_seconds: float = 0.4
var phase: Phase = Phase.SOLID
var _clock: float = 0.0
func on_player_stood(_actor: CharacterBody2D, _impact_speed: float) -> bool:
	if phase == Phase.SOLID:
		phase = Phase.WARNING
		_clock = 0.0
	return false
func _physics_process(delta: float) -> void:
	_clock += delta
	match phase:
		Phase.WARNING:
			$Visual.position.x = sin(_clock * 70.0) * 2.0
			var glow := 1.0 + _clock / maxf(crumble_delay, 0.01)
			$Visual.modulate = Color(glow, glow, glow)
			if _clock >= crumble_delay:
				phase = Phase.ABSENT
				_clock = 0.0
				$CollisionShape2D.set_deferred("disabled", true)
				$Visual.hide()
				$Burst.restart()
				$Burst.emitting = true
		Phase.ABSENT:
			if _clock >= absent_seconds:
				phase = Phase.REFORM
				_clock = 0.0
				$Visual.position = Vector2.ZERO
				$Visual.modulate = Color(1, 1, 1, 0)
				$Visual.show()
		Phase.REFORM:
			$Visual.modulate.a = minf(_clock / maxf(reform_seconds, 0.01), 1.0)
			if _clock >= reform_seconds and not _occupied():
				$CollisionShape2D.set_deferred("disabled", false)
				phase = Phase.SOLID
				_clock = 0.0
func _occupied() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = $CollisionShape2D.shape
	query.transform = $CollisionShape2D.global_transform
	query.collision_mask = 2
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
