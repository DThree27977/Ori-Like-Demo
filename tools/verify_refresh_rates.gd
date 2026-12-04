extends SceneTree
var actor: CharacterBody2D
func _initialize() -> void:
	call_deferred("run")
func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame
func key(action: StringName, down: bool) -> void:
	var event := InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func run() -> void:
	var fps := OS.get_cmdline_user_args()[0].to_int()
	Engine.max_fps = fps
	Engine.physics_ticks_per_second = 60
	var stage := Node2D.new()
	root.add_child(stage)
	current_scene = stage
	var floor_node := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20000, 40)
	shape.shape = rect
	floor_node.add_child(shape)
	floor_node.position = Vector2(0, 120)
	stage.add_child(floor_node)
	actor = (load("res://scenes/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	stage.add_child(actor)
	await ticks(50)
	var start := actor.position
	key(&"move_right", true)
	await ticks(120)
	var run_distance := actor.position.x - start.x
	key(&"move_right", false)
	await ticks(30)
	var ground_y := actor.position.y
	var top := ground_y
	key(&"jump", true)
	for i in range(55):
		await ticks(1)
		top = minf(top, actor.position.y)
	key(&"jump", false)
	await ticks(20)
	actor.position = Vector2(0, -500)
	actor.velocity = Vector2.ZERO
	actor.dash_available = true
	await ticks(2)
	var dash_start := actor.position.x
	key(&"move_right", true)
	key(&"dash", true)
	await ticks(9)
	var dash_distance := actor.position.x - dash_start
	key(&"dash", false)
	key(&"move_right", false)
	print("RATE_METRICS ", JSON.stringify({"render_cap": fps, "physics_hz": Engine.physics_ticks_per_second, "run_120_ticks": run_distance, "jump_height": ground_y - top, "dash_9_ticks": dash_distance}))
	quit()
