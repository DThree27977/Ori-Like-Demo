extends CharacterBody2D
## Godot 4.3+. This script owns time_scale only during Bash aiming.
signal jumped(kind: StringName)
signal landed(impact_speed: float)
signal bashed(target: Node2D, direction: Vector2)

enum State { NORMAL, DASH, BASH_AIM, BASH_LAUNCH }
static var _time_scale_owner: Node = null

@export_group("Run")
@export_range(1.0, 1000.0) var run_speed: float = 310.0
@export_range(1.0, 10000.0) var ground_acceleration: float = 2100.0
@export_range(1.0, 10000.0) var ground_deceleration: float = 2600.0
@export_range(1.0, 10000.0) var air_acceleration: float = 1300.0
@export_range(1.0, 10000.0) var air_deceleration: float = 650.0

@export_group("Jump")
@export_range(1.0, 5000.0) var gravity: float = 1450.0
@export_range(1.0, 3.0) var fall_gravity_multiplier: float = 1.25
@export_range(1.0, 3000.0) var terminal_fall_speed: float = 900.0
@export_range(1.0, 1500.0) var jump_speed: float = 530.0
@export_range(1.0, 1500.0) var double_jump_speed: float = 495.0
@export_range(0.0, 1.0) var jump_release_multiplier: float = 0.45
@export_range(0.0, 0.5) var coyote_time: float = 0.12
@export_range(0.0, 0.5) var jump_buffer_time: float = 0.14
@export_range(0, 5) var extra_air_jumps: int = 1

@export_group("Wall")
@export_range(1.0, 500.0) var wall_slide_speed: float = 85.0
@export_range(1.0, 1500.0) var wall_jump_horizontal_speed: float = 390.0
@export_range(1.0, 1500.0) var wall_jump_vertical_speed: float = 515.0
@export_range(0.0, 0.5) var wall_jump_control_lock: float = 0.16
@export var wall_slide_requires_input: bool = true
@export var wall_jump_refills_air_jump: bool = true

@export_group("Dash")
@export_range(1.0, 2500.0) var dash_speed: float = 880.0
@export_range(0.01, 1.0) var dash_duration: float = 0.16
@export_range(0.0, 2.0) var dash_cooldown: float = 0.22
@export_range(0.0, 1500.0) var dash_exit_speed: float = 370.0
@export var eight_direction_dash: bool = true

@export_group("Bash")
@export_range(1.0, 500.0) var bash_radius: float = 135.0
@export_range(0.01, 1.0) var bash_time_scale: float = 0.08
@export_range(1.0, 3000.0) var bash_speed: float = 1120.0
@export_range(0.01, 1.0) var bash_launch_duration: float = 0.19
@export_range(0.0, 1.0) var bash_momentum_grace: float = 0.24
@export_range(0.0, 1.0) var momentum_control_multiplier: float = 0.25
@export_range(0.0, 5000.0) var bash_target_impulse: float = 850.0
@export_range(0.0, 10.0) var bash_max_aim_real_seconds: float = 0.0
@export var bash_requires_line_of_sight: bool = true
@export_flags_2d_physics var bash_obstacle_mask: int = 1

@export_group("Visual")
@export_range(1.2, 5.0) var emission_energy: float = 1.7
@export var jump_stretch := Vector2(0.75, 1.28)
@export var land_squash := Vector2(1.30, 0.73)
@export_range(0.01, 1.0) var squash_attack: float = 0.055
@export_range(0.01, 1.0) var squash_recovery: float = 0.19
@export_range(0.0, 1000.0) var landing_dust_min_speed: float = 160.0
@export_range(0.01, 1.0) var trail_lifetime: float = 0.24
@export_range(2, 100) var trail_max_points: int = 28
@export_range(0.005, 0.1) var trail_sample_interval: float = 0.012
@export_range(0.01, 0.2) var afterimage_interval: float = 0.035
@export_range(0.01, 1.0) var afterimage_lifetime: float = 0.22
@export_range(0.0, 1.0) var afterimage_alpha: float = 0.38
@export_range(0.01, 1.0) var ring_lifetime: float = 0.32
@export_range(0.0, 1.0) var dash_trauma: float = 0.18
@export_range(0.0, 1.0) var bash_trauma: float = 0.32

@export_group("Respawn")
@export var death_y: float = 1150.0
@export var allow_debug_respawn: bool = true

@onready var _audio: Node = get_node("/root/AudioManager")
@onready var visual: Node2D = $Visual
@onready var facing_visual: Node2D = $Visual/Facing
@onready var trail: Line2D = $Trail
@onready var effects: Node2D = $Effects
@onready var dust: GPUParticles2D = $LandingDust
@onready var wall_left: RayCast2D = $WallLeft
@onready var wall_right: RayCast2D = $WallRight
@onready var aim_arrow: Node2D = $BashAim
@onready var target_ring: Line2D = $BashAim/TargetRing
@onready var camera = $Camera2D

var state: State = State.NORMAL
var controls_locked: bool = false
var spawn_point := Vector2.ZERO
var facing: float = 1.0
var air_jumps_left: int = 1
var dash_available: bool = true
var bash_direction := Vector2.RIGHT
var _coyote: float = 0.0
var _jump_buffer: float = 0.0
var _wall_lock: float = 0.0
var _dash_cooldown: float = 0.0
var _burst_time: float = 0.0
var _momentum_time: float = 0.0
var _ghost_time: float = 0.0
var _burst_direction := Vector2.RIGHT
var _jump_cut_armed: bool = false
var _jump_requested: bool = false
var _dash_requested: bool = false
var _bash_requested: bool = false
var _bash_release_requested: bool = false
var _cut_requested: bool = false
var _bash_target: Node2D
var _time_scale_before_bash: float = 1.0
var _aim_started_usec: int = 0
var _aim_uses_mouse: bool = true
var _squash_tween: Tween
var _trail_points: Array[Vector2] = []
var _trail_times: Array[float] = []
var _trail_clock: float = 0.0
var _trail_sample_time: float = 0.0
var _trail_curve := Curve2D.new()

func _ready() -> void:
	add_to_group("player")
	spawn_point = global_position
	_refill_air_abilities()
	visual.modulate = Color(emission_energy, emission_energy, emission_energy, 1.0)
	trail.top_level = true
	trail.global_transform = Transform2D.IDENTITY
	effects.top_level = true
	effects.global_transform = Transform2D.IDENTITY
	target_ring.points = _circle_points(20.0)
	aim_arrow.hide()
	get_node("/root/GameManager").register_player(self)

func _input(event: InputEvent) -> void:
	if controls_locked:
		return
	# Latch input edges; short taps between physics ticks are preserved.
	if event.is_action_pressed("jump"):
		_jump_requested = true
	if event.is_action_released("jump"):
		_cut_requested = true
	if event.is_action_pressed("dash"):
		_dash_requested = true
	if event.is_action_pressed("bash"):
		_bash_requested = true
	if event.is_action_released("bash"):
		_bash_release_requested = true
	if event.is_action_pressed("ui_cancel") and state == State.BASH_AIM:
		cancel_bash()
	if state == State.BASH_AIM:
		if event is InputEventMouseMotion and event.relative.length_squared() > 1.0:
			_aim_uses_mouse = true
		for action in [&"move_left", &"move_right", &"aim_up", &"aim_down"]:
			if event.is_action_pressed(action):
				_aim_uses_mouse = false
	if allow_debug_respawn and event is InputEventKey:
		if event.pressed and not event.echo and event.physical_keycode == KEY_R:
			get_node("/root/GameManager").request_death(self)

func _physics_process(delta: float) -> void:
	if controls_locked:
		return
	if global_position.y > death_y:
		get_node("/root/GameManager").request_death(self)
		return
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_wall_lock = maxf(0.0, _wall_lock - delta)
	_momentum_time = maxf(0.0, _momentum_time - delta)
	if state == State.BASH_AIM:
		_clear_movement_requests()
		if not _bash_target_valid():
			cancel_bash()
		elif _bash_release_requested or not Input.is_action_pressed("bash"):
			_launch_bash()
		else:
			velocity = Vector2.ZERO
			move_and_slide()
		_bash_release_requested = false
		return
	_bash_release_requested = false
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	if _jump_requested:
		_jump_buffer = maxf(jump_buffer_time, delta)
	_jump_requested = false
	var on_ground := is_on_floor() and velocity.y >= 0.0
	if state == State.NORMAL and on_ground:
		_coyote = coyote_time
		_refill_air_abilities()
	else:
		_coyote = maxf(0.0, _coyote - delta)
	if _bash_requested:
		_bash_requested = false
		var candidate := _find_bash_target()
		if is_instance_valid(candidate) and _begin_bash(candidate):
			return
	if _dash_requested:
		_dash_requested = false
		if state == State.NORMAL and dash_available and _dash_cooldown <= 0.0:
			_begin_dash()
	var was_on_floor := is_on_floor()
	if state == State.DASH or state == State.BASH_LAUNCH:
		_update_burst(delta)
	else:
		_update_normal(delta, on_ground)
	var impact_speed := velocity.y
	move_and_slide() # Godot 4: velocity is a property; no arguments.
	if state == State.DASH or state == State.BASH_LAUNCH:
		for index in range(get_slide_collision_count()):
			if get_slide_collision(index).get_normal().dot(_burst_direction) < -0.5:
				_finish_burst(true)
				break
	if not was_on_floor and is_on_floor():
		_on_landed(impact_speed)
	for index in range(get_slide_collision_count()):
		var hit := get_slide_collision(index)
		var surface := hit.get_collider()
		if hit.get_normal().y < -0.65 and surface.has_method("on_player_stood"):
			if surface.on_player_stood(self, impact_speed):
				_cut_requested = false
				return
	if state == State.NORMAL and is_on_floor() and _jump_buffer > 0.0:
		_ground_jump()
	_cut_requested = false

func _update_normal(delta: float, on_ground: bool) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	if not is_zero_approx(direction) and _wall_lock <= 0.0:
		facing = signf(direction)
	if _wall_lock <= 0.0:
		var acceleration := ground_acceleration if on_ground else air_acceleration
		if is_zero_approx(direction):
			acceleration = ground_deceleration if on_ground else air_deceleration
		if _momentum_time > 0.0:
			acceleration *= momentum_control_multiplier
		velocity.x = move_toward(velocity.x, direction * run_speed, acceleration * delta)
	if not on_ground:
		var factor := fall_gravity_multiplier if velocity.y > 0.0 else 1.0
		velocity.y = minf(velocity.y + gravity * factor * delta, terminal_fall_speed)
	var normal := _wall_normal()
	if not on_ground and normal != 0.0 and velocity.y > 0.0:
		if not wall_slide_requires_input or direction * normal < 0.0:
			velocity.y = minf(velocity.y, wall_slide_speed)
	if _jump_buffer > 0.0:
		if on_ground or _coyote > 0.0:
			_ground_jump()
		elif normal != 0.0:
			_wall_jump(normal)
		elif air_jumps_left > 0:
			air_jumps_left -= 1
			_start_jump(double_jump_speed, &"double")
			_spawn_ring(global_position, Color(0.4, 1.4, 1.7, 0.9))
	if _jump_cut_armed and velocity.y < 0.0:
		if _cut_requested or not Input.is_action_pressed("jump"):
			velocity.y *= jump_release_multiplier
			_jump_cut_armed = false
	elif velocity.y >= 0.0:
		_jump_cut_armed = false

func _ground_jump() -> void:
	_start_jump(jump_speed, &"ground")

func _start_jump(speed: float, kind: StringName) -> void:
	velocity.y = -speed
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cut_armed = true
	_squash(jump_stretch)
	jumped.emit(kind)
	_audio.play_jump(kind == &"double")

func _wall_jump(normal: float) -> void:
	velocity.x = normal * wall_jump_horizontal_speed
	facing = normal
	_wall_lock = wall_jump_control_lock
	if wall_jump_refills_air_jump:
		air_jumps_left = extra_air_jumps
	_start_jump(wall_jump_vertical_speed, &"wall")

func _wall_normal() -> float:
	wall_left.force_raycast_update()
	wall_right.force_raycast_update()
	if wall_left.is_colliding() and wall_left.get_collision_normal().x > 0.7:
		return 1.0
	if wall_right.is_colliding() and wall_right.get_collision_normal().x < -0.7:
		return -1.0
	return 0.0

func _begin_dash() -> void:
	_audio.play_dash()
	state = State.DASH
	dash_available = false
	_dash_cooldown = dash_cooldown
	_burst_time = dash_duration
	_burst_direction = _direction_input() if eight_direction_dash else Vector2.ZERO
	if _burst_direction.is_zero_approx():
		_burst_direction = Vector2(facing, 0.0)
	velocity = _burst_direction * dash_speed
	_jump_cut_armed = false
	_jump_buffer = 0.0
	_coyote = 0.0
	_ghost_time = 0.0
	camera.add_trauma(dash_trauma)
	_squash(Vector2(1.3, 0.78))

func _update_burst(delta: float) -> void:
	velocity = _burst_direction * (dash_speed if state == State.DASH else bash_speed)
	_burst_time -= delta
	_ghost_time -= delta
	if _ghost_time <= 0.0:
		_spawn_afterimage()
		_ghost_time = afterimage_interval
	if _burst_time <= 0.0:
		_finish_burst(false)

func _finish_burst(blocked: bool) -> void:
	if not blocked and state == State.DASH:
		velocity = _burst_direction * dash_exit_speed
	if state == State.BASH_LAUNCH:
		_momentum_time = bash_momentum_grace
	state = State.NORMAL

func _direction_input() -> Vector2:
	return Input.get_vector("move_left", "move_right", "aim_up", "aim_down")

func _find_bash_target() -> Node2D:
	var nearest: Node2D = null
	var best_distance := bash_radius * bash_radius
	for candidate in get_tree().get_nodes_in_group("bashable"):
		if not candidate is Node2D or candidate == self or candidate.is_queued_for_deletion():
			continue
		var target := candidate as Node2D
		var distance := global_position.distance_squared_to(target.global_position)
		if distance <= best_distance and _can_see_target(target):
			nearest = target
			best_distance = distance
	return nearest

func _can_see_target(target: Node2D) -> bool:
	if not bash_requires_line_of_sight:
		return true
	var query := PhysicsRayQueryParameters2D.create(global_position, target.global_position,
		bash_obstacle_mask, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == target

func _begin_bash(target: Node2D) -> bool:
	if is_instance_valid(_time_scale_owner) and _time_scale_owner != self:
		return false
	_time_scale_owner = self
	_time_scale_before_bash = Engine.time_scale
	Engine.time_scale = bash_time_scale
	_bash_target = target
	state = State.BASH_AIM
	velocity = Vector2.ZERO
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cut_armed = false
	_clear_movement_requests()
	_aim_started_usec = Time.get_ticks_usec()
	_aim_uses_mouse = _direction_input().is_zero_approx()
	bash_direction = Vector2(facing, 0.0)
	_update_aim()
	aim_arrow.show()
	_audio.start_bash_charge()
	return true

func _bash_target_valid() -> bool:
	return is_instance_valid(_bash_target) and not _bash_target.is_queued_for_deletion() \
		and _bash_target.is_inside_tree() and _bash_target.is_in_group("bashable") \
		and global_position.distance_to(_bash_target.global_position) <= bash_radius

func _update_aim() -> void:
	var desired := get_global_mouse_position() - global_position if _aim_uses_mouse else _direction_input()
	if desired.length_squared() > 0.001:
		bash_direction = desired.normalized()
	aim_arrow.rotation = bash_direction.angle()
	if is_instance_valid(_bash_target):
		target_ring.global_position = _bash_target.global_position
		var seconds := float(Time.get_ticks_usec() - _aim_started_usec) / 1000000.0
		target_ring.scale = Vector2.ONE * (1.0 + sin(seconds * 6.0) * 0.07)

func _launch_bash() -> void:
	_audio.play_bash_release()
	_update_aim()
	var target := _bash_target
	_restore_time_scale()
	_bash_target = null
	aim_arrow.hide()
	_clear_movement_requests()
	_refill_air_abilities()
	_dash_cooldown = 0.0
	_wall_lock = 0.0
	_jump_buffer = 0.0
	_burst_direction = bash_direction.normalized()
	_burst_time = bash_launch_duration
	_ghost_time = 0.0
	state = State.BASH_LAUNCH
	velocity = _burst_direction * bash_speed
	_spawn_ring(global_position, Color(0.8, 1.7, 2.1, 1.0))
	camera.add_trauma(bash_trauma)
	_squash(jump_stretch)
	bashed.emit(target, _burst_direction)
	if is_instance_valid(target) and target.has_method("on_bashed"):
		target.call("on_bashed", -_burst_direction * bash_target_impulse)

func cancel_bash() -> void:
	if state != State.BASH_AIM:
		return
	_restore_time_scale()
	state = State.NORMAL
	_bash_target = null
	velocity = Vector2.ZERO
	_jump_buffer = 0.0
	_bash_release_requested = false
	_clear_movement_requests()
	if is_instance_valid(aim_arrow):
		aim_arrow.hide()

func _restore_time_scale() -> void:
	if _time_scale_owner == self:
		_audio.stop_bash_charge()
		Engine.time_scale = _time_scale_before_bash
		_time_scale_owner = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_PAUSED:
		cancel_bash()

func _exit_tree() -> void:
	_restore_time_scale()

func _clear_movement_requests() -> void:
	_jump_requested = false
	_dash_requested = false
	_bash_requested = false
	_cut_requested = false

func _refill_air_abilities() -> void:
	air_jumps_left = extra_air_jumps
	dash_available = true

func _on_landed(impact: float) -> void:
	_refill_air_abilities()
	_jump_cut_armed = false
	landed.emit(impact)
	_audio.play_land(impact)
	if impact >= landing_dust_min_speed:
		_squash(land_squash)
		dust.restart()
		dust.emitting = true

func _process(delta: float) -> void:
	facing_visual.scale.x = facing
	_update_trail(delta)
	if state == State.BASH_AIM:
		_update_aim()
		var seconds := float(Time.get_ticks_usec() - _aim_started_usec) / 1000000.0
		if bash_max_aim_real_seconds > 0.0 and seconds >= bash_max_aim_real_seconds:
			cancel_bash()

func _squash(target_scale: Vector2) -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(visual, "scale", target_scale, squash_attack) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(visual, "scale", Vector2.ONE, squash_recovery) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _update_trail(delta: float) -> void:
	var dirty := false
	_trail_clock += delta
	_trail_sample_time -= delta
	if _trail_sample_time <= 0.0:
		_trail_sample_time = trail_sample_interval
		_trail_points.append(global_position + Vector2(0.0, 3.0))
		_trail_times.append(_trail_clock)
		dirty = true
	while not _trail_times.is_empty():
		if _trail_clock - _trail_times[0] <= trail_lifetime and _trail_points.size() <= trail_max_points:
			break
		_trail_times.pop_front()
		dirty = true
		_trail_points.pop_front()
	if _trail_points.size() < 2:
		trail.clear_points()
		return
	if not dirty:
		return
	_trail_curve.clear_points()
	_trail_curve.bake_interval = 3.0
	for i in range(_trail_points.size()):
		var previous := _trail_points[maxi(i - 1, 0)]
		var following := _trail_points[mini(i + 1, _trail_points.size() - 1)]
		var tangent := (following - previous) / 6.0
		_trail_curve.add_point(_trail_points[i], -tangent, tangent)
	trail.points = _trail_curve.get_baked_points()

func _spawn_afterimage() -> void:
	var ghost := visual.duplicate() as Node2D
	effects.add_child(ghost)
	ghost.global_transform = visual.global_transform
	ghost.modulate = Color(0.35 * emission_energy, 0.8 * emission_energy, emission_energy, afterimage_alpha)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, afterimage_lifetime)
	tween.tween_callback(ghost.queue_free)

func _circle_points(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(49):
		points.append(Vector2.from_angle(TAU * float(i) / 48.0) * radius)
	return points

func _spawn_ring(point: Vector2, color: Color) -> void:
	var ring := Line2D.new()
	ring.points = _circle_points(12.0)
	ring.width = 2.0
	ring.default_color = color
	ring.antialiased = true
	ring.material = trail.material
	effects.add_child(ring)
	ring.global_position = point
	var tween := ring.create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * 4.0, ring_lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, ring_lifetime)
	tween.chain().tween_callback(ring.queue_free)

func respawn() -> void:
	cancel_bash()
	state = State.NORMAL
	global_position = spawn_point
	velocity = Vector2.ZERO
	_coyote = 0.0
	_jump_buffer = 0.0
	_wall_lock = 0.0
	_dash_cooldown = 0.0
	_momentum_time = 0.0
	_jump_cut_armed = false
	_clear_movement_requests()
	_refill_air_abilities()
	_trail_points.clear()
	_trail_times.clear()
	trail.clear_points()
	for effect in effects.get_children():
		effect.queue_free()
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	visual.scale = Vector2.ONE
	camera.snap_to_target()

func set_controls_locked(locked: bool) -> void:
	controls_locked = locked
	if locked:
		cancel_bash()
		_clear_movement_requests()
		velocity = Vector2.ZERO

func bounce(speed: float) -> void:
	cancel_bash()
	state = State.NORMAL
	_refill_air_abilities()
	_dash_cooldown = 0.0
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cut_armed = false
	velocity.y = -absf(speed)
	_squash(jump_stretch)

func restore_at_shrine() -> void:
	_refill_air_abilities()
	_dash_cooldown = 0.0
