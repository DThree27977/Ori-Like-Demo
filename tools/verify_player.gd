extends SceneTree
## Real input events + Godot physics. Finite waits and non-zero exit on failures.
const Controller = preload("res://scripts/player.gd")
var player: Controller
var stage: Node2D
var jumps: Array[StringName] = []
var failures: int = 0

func _initialize() -> void:
	call_deferred("run_tests")

func step(frames: int = 1) -> void:
	for i in range(frames):
		await physics_frame
		await process_frame

func key(action: StringName, pressed: bool) -> void:
	# 4.3 InputEventAction has an engine bug releasing other held actions (#95716).
	# Exercise the real keyboard bindings instead.
	var event := InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = pressed
	event.echo = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func release_all() -> void:
	for action in [&"jump", &"dash", &"bash", &"move_left", &"move_right", &"aim_up", &"aim_down"]:
		key(action, false)

func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func block(point: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = point
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	body.add_child(shape)
	stage.add_child(body)

func reset_player() -> void:
	release_all()
	player.extra_air_jumps = 1
	player.respawn()
	for i in range(120):
		await step()
		if player.is_on_floor():
			break
	jumps.clear()

func orb_near_player() -> Node2D:
	var orb := Node2D.new()
	orb.position = player.global_position + Vector2(45, -35)
	stage.add_child(orb)
	orb.add_to_group("bashable")
	return orb

func run_tests() -> void:
	stage = Node2D.new()
	root.add_child(stage)
	current_scene = stage
	block(Vector2(200, 225), Vector2(400, 50)) # Top y=200, right edge x=400.
	block(Vector2(620, -50), Vector2(40, 500)) # Left wall face x=600.
	player = load("res://scenes/player.tscn").instantiate()
	player.position = Vector2(100, 120)
	stage.add_child(player)
	player.jumped.connect(func(kind: StringName) -> void: jumps.append(kind))
	await reset_player()
	check(player.is_on_floor() and absf(player.position.y - 185) < 2, "floor collision and capsule dimensions")
	check(player.get_node("Camera2D").get_script() != null, "independent player camera attached")
	key(&"move_right", true)
	await step(5)
	check(player.velocity.x > 0 and player.velocity.x < player.run_speed, "gradual acceleration")
	await step(12)
	check(absf(player.velocity.x - player.run_speed) < 1, "run speed cap")
	key(&"move_right", false)
	await step(12)
	check(absf(player.velocity.x) < 1, "ground braking")
	await reset_player()
	key(&"jump", true)
	await step(5)
	var held_speed := player.velocity.y
	key(&"jump", false)
	await step()
	check(held_speed < -300 and player.velocity.y > held_speed * 0.65, "release cuts jump height")
	key(&"jump", true)
	await step(2)
	check(jumps == [&"ground", &"double"] and player.air_jumps_left == 0, "double jump consumes exactly one air jump")
	key(&"jump", false)
	await step()
	key(&"jump", true)
	await step(2)
	check(jumps.size() == 2, "third jump rejected")
	await reset_player()
	player.position = Vector2(395, 185)
	key(&"move_right", true)
	var left_floor := false
	for i in range(30):
		await step()
		if not player.is_on_floor():
			left_floor = true
			break
	await step(2)
	key(&"jump", true)
	await step()
	check(left_floor and jumps == [&"ground"] and player.air_jumps_left == 1, "coyote jump preserves double jump")
	await reset_player()
	player.extra_air_jumps = 0
	player.respawn()
	player.position = Vector2(100, 110)
	player.velocity = Vector2(0, 320)
	player._coyote = 0.0
	await step(2)
	jumps.clear()
	for i in range(20):
		if player.position.y > 155:
			break
		await step()
	key(&"jump", true)
	await step(10)
	check(jumps == [&"ground"] and player.velocity.y < 0, "buffered jump fires on landing without an air jump")
	await reset_player()
	key(&"jump", true)
	await step(4)
	key(&"move_right", true)
	key(&"dash", true)
	await step(2)
	check(player.state == Controller.State.DASH and not player.dash_available, "air dash entered and consumed")
	check(player.get_node("Effects").get_child_count() > 0, "dash spawns afterimages")
	# Keep the second-dash assertion above all test geometry. Otherwise the
	# actor can legitimately land and refill during the waiting frames.
	player.position.y -= 700.0
	key(&"dash", false)
	await step(16)
	key(&"dash", true)
	await step(2)
	check(player.state != Controller.State.DASH and not player.dash_available, "second air dash rejected")
	await reset_player()
	check(player.dash_available and player.air_jumps_left == 1, "landing resets air abilities")
	player.position = Vector2(590, 50)
	player.velocity = Vector2(0, 300)
	player._coyote = 0.0
	key(&"move_right", true)
	await step(12)
	check(player.is_on_wall() and player.velocity.y <= player.wall_slide_speed + 1, "wall slide clamps fall speed")
	key(&"jump", true)
	await step(2)
	check(jumps.has(&"wall") and player.velocity.x < -300 and player.velocity.y < 0, "wall jump pushes away despite held input")
	await reset_player()
	player.position = Vector2(590, 30)
	player._coyote = 0.0
	key(&"move_right", true)
	key(&"dash", true)
	await step(3)
	check(player.position.x <= 591.1 and player.state == Controller.State.NORMAL, "dash wall impact uses swept collision")
	await reset_player()
	# Exhaust both resources before Bash; verify replenishment is from Bash.
	player.air_jumps_left = 0
	player.dash_available = false
	player.position = Vector2(180, 60)
	await step()
	player.air_jumps_left = 0
	player.dash_available = false
	var orb := orb_near_player()
	key(&"bash", true)
	await step(2)
	check(player.state == Controller.State.BASH_AIM and is_equal_approx(Engine.time_scale, 0.08), "Bash enters 0.08 slow motion")
	var mouse := InputEventMouseMotion.new()
	mouse.position = root.get_final_transform() * player.get_global_transform_with_canvas() * Vector2(90, -40)
	mouse.global_position = mouse.position
	mouse.relative = Vector2(8, 0)
	# parse_input_event expects physical window pixels; account for viewport stretch.
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	await step(2)
	check(player.bash_direction.dot(Vector2(90, -40).normalized()) > 0.98, "mouse aim uses world direction during slow motion")
	key(&"move_right", true)
	key(&"aim_up", true)
	await step(3)
	check(player.bash_direction.x > 0.6 and player.bash_direction.y < -0.6, "keyboard aim updates during slow motion")
	check(player.get_node("BashAim").visible, "Bash displays arrow")
	key(&"bash", false)
	await step(2)
	check(player.state == Controller.State.BASH_LAUNCH and player.velocity.length() > 1000, "release launches at Bash speed")
	check(is_equal_approx(Engine.time_scale, 1.0) and player.dash_available and player.air_jumps_left == 1,
		"Bash restores time and both air abilities")
	orb.queue_free()
	await reset_player()
	Engine.time_scale = 0.5
	orb = orb_near_player()
	key(&"bash", true)
	await step(2)
	orb.queue_free()
	await step(3)
	check(player.state == Controller.State.NORMAL and is_equal_approx(Engine.time_scale, 0.5),
		"deleted target cancels and restores previous (non-1.0) time scale")
	Engine.time_scale = 1.0
	await reset_player()
	orb = orb_near_player()
	key(&"bash", true)
	await step(2)
	player.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(is_equal_approx(Engine.time_scale, 1.0) and player.state == Controller.State.NORMAL, "focus loss cancels slow motion")
	release_all()
	await step()
	key(&"bash", true)
	await step(2)
	paused = true
	check(is_equal_approx(Engine.time_scale, 1.0), "pausing tree releases slow motion ownership")
	paused = false
	release_all()
	await step()
	var camera = player.get_node("Camera2D")
	camera.add_trauma(3.0)
	check(is_equal_approx(camera.trauma, 1.0), "camera trauma clamps at one")
	await step(40)
	check(camera.trauma < 0.3, "camera trauma decays with real time")
	check(player.get_node("Trail").global_position.is_zero_approx(), "trail remains world-space, no doubled transform")
	key(&"bash", true)
	await step(2)
	player.queue_free()
	await step(2)
	check(is_equal_approx(Engine.time_scale, 1.0), "freeing player releases slow motion ownership")
	release_all()
	print("PLAYER_TESTS_COMPLETE: failures=", failures)
	quit(0 if failures == 0 else 1)
