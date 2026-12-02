extends SceneTree
## GPU smoke test and real game screenshots. Run without --headless.
func _initialize() -> void:
	call_deferred("capture")

func step(frames: int) -> void:
	for i in range(frames):
		await physics_frame
		await process_frame

func key(action: StringName, pressed: bool) -> void:
	var event := InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path) == OK)
	print("PLAYER_CAPTURE_OK: ", path)

func capture() -> void:
	var scene: Node2D = load("res://scenes/forest.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await step(90)
	await screenshot("res://player-preview.png")
	key(&"bash", true)
	await step(2)
	key(&"move_right", true)
	key(&"aim_up", true)
	await step(8)
	assert(is_equal_approx(Engine.time_scale, 0.08))
	await screenshot("res://player-bash-aim.png")
	key(&"bash", false)
	await step(5)
	await screenshot("res://player-bash-launch.png")
	key(&"move_right", false)
	key(&"aim_up", false)
	scene.get_node("Player").respawn()
	await step(30)
	key(&"jump", true)
	await step(4)
	key(&"move_right", true)
	key(&"dash", true)
	await step(5)
	await screenshot("res://player-dash.png")
	for action in [&"jump", &"move_right", &"dash"]:
		key(action, false)
	assert(is_equal_approx(Engine.time_scale, 1.0))
	print("PLAYER_GPU_OK: scenes, HDR, particles, Bash, dash rendered.")
	quit()
