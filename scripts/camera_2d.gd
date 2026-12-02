extends Camera2D
## World-space follow; real-time look-ahead and trauma also work during Bash.
@export_group("Follow")
@export var target_path: NodePath = NodePath("..")
@export var framing_offset := Vector2(100.0, -70.0)
@export_range(0.1, 30.0) var horizontal_response: float = 8.0
@export_range(0.1, 30.0) var vertical_response: float = 5.0
@export_range(0.0, 200.0) var vertical_dead_zone: float = 45.0
@export var use_world_bounds: bool = false
@export var world_bounds := Rect2(0.0, -400.0, 2900.0, 1600.0)
@export_group("Look Ahead")
@export var look_ahead_distance := Vector2(115.0, 30.0)
@export_range(1.0, 2000.0) var reference_speed: float = 310.0
@export_range(0.1, 30.0) var look_ahead_response: float = 5.0
@export_group("Trauma")
@export_range(0.01, 10.0) var trauma_decay: float = 1.6
@export var shake_pixels := Vector2(9.0, 6.0)
@export_range(0.0, 0.1) var shake_rotation: float = 0.008
@export_range(0.1, 100.0) var shake_frequency: float = 18.0
@export var noise_seed: int = 8314

var trauma: float = 0.0
var _target: Node2D
var _noise := FastNoiseLite.new()
var _look := Vector2.ZERO
var _follow := Vector2.ZERO
var _anchor_y: float = 0.0
var _clock: float = 0.0
var _last_usec: int = 0

func _ready() -> void:
	_target = get_node_or_null(target_path) as Node2D
	top_level = true
	position_smoothing_enabled = false # Avoid double smoothing.
	ignore_rotation = false
	_noise.seed = noise_seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_last_usec = Time.get_ticks_usec()
	if is_instance_valid(_target):
		snap_to_target()

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_delta := clampf(float(now - _last_usec) / 1000000.0, 0.0, 0.05)
	_last_usec = now
	if not is_instance_valid(_target):
		return
	var target_velocity := Vector2.ZERO
	if _target is CharacterBody2D:
		target_velocity = (_target as CharacterBody2D).velocity
	var desired_look := Vector2(
		clampf(target_velocity.x / reference_speed, -1.0, 1.0) * look_ahead_distance.x,
		clampf(target_velocity.y / reference_speed, -1.0, 1.0) * look_ahead_distance.y)
	_look = _look.lerp(desired_look, 1.0 - exp(-look_ahead_response * real_delta))
	var displacement := _target.global_position.y - _anchor_y
	if absf(displacement) > vertical_dead_zone:
		_anchor_y = _target.global_position.y - signf(displacement) * vertical_dead_zone
	var desired := Vector2(_target.global_position.x, _anchor_y) + framing_offset + _look
	_follow.x = lerpf(_follow.x, desired.x, 1.0 - exp(-horizontal_response * real_delta))
	_follow.y = lerpf(_follow.y, desired.y, 1.0 - exp(-vertical_response * real_delta))
	_follow = _constrain(_follow)
	global_position = _follow
	_clock += real_delta * shake_frequency
	trauma = move_toward(trauma, 0.0, trauma_decay * real_delta)
	var strength := trauma * trauma
	offset = Vector2(_noise.get_noise_2d(_clock, 0.0),
		_noise.get_noise_2d(_clock, 31.0)) * shake_pixels * strength
	rotation = _noise.get_noise_2d(_clock, 67.0) * shake_rotation * strength

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + maxf(amount, 0.0), 0.0, 1.0)

func snap_to_target() -> void:
	if not is_instance_valid(_target):
		return
	_anchor_y = _target.global_position.y
	_look = Vector2.ZERO
	_follow = _constrain(_target.global_position + framing_offset)
	global_position = _follow
	offset = Vector2.ZERO
	rotation = 0.0
	trauma = 0.0
	force_update_scroll()

func _constrain(point: Vector2) -> Vector2:
	if not use_world_bounds:
		return point
	var half_view := get_viewport_rect().size / zoom * 0.5
	var low := world_bounds.position + half_view
	var high := world_bounds.end - half_view
	point.x = clampf(point.x, low.x, high.x) if low.x <= high.x else world_bounds.get_center().x
	point.y = clampf(point.y, low.y, high.y) if low.y <= high.y else world_bounds.get_center().y
	return point
