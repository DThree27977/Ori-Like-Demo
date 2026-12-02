extends SceneTree
## Run without --headless and pass -- --capture to also save a GPU-rendered preview.

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var scene: Node2D = load("res://scenes/forest.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	var player: CharacterBody2D = scene.get_node("Player")
	for frame in range(90):
		await physics_frame
	assert(player.is_on_floor(), "Probe must land on the first platform")
	assert(absf(player.position.y - 555.0) < 3.0, "Unexpected floor height")
	for action in ["move_left", "move_right", "jump", "dash", "bash"]:
		assert(InputMap.has_action(action), "Missing action: " + action)
	assert(root.use_hdr_2d, "HDR 2D must be enabled")
	if "--capture" in OS.get_cmdline_user_args():
		# Keep this atmosphere comparison framed at its original reference camera.
		var camera: Camera2D = scene.get_node("Player/Camera2D")
		camera.set_process(false)
		camera.global_position = Vector2(640, 360)
		camera.offset = Vector2.ZERO
		camera.rotation = 0.0
		camera.force_update_scroll()
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		assert(not image.is_empty(), "GPU readback is empty")
		assert(image.save_png("res://preview.png") == OK)
		print("CAPTURE_OK: preview.png ", image.get_size())
		var environment: Environment = scene.get_node("WorldEnvironment").environment
		environment.glow_enabled = false
		for frame in range(3):
			await process_frame
		await RenderingServer.frame_post_draw
		var without_glow := root.get_texture().get_image()
		var difference := 0.0
		# Compare the stationary, bright moss edge. Avoid the moving player and particles.
		for x in range(465, 850, 3):
			for y in range(510, 525, 3):
				var a := image.get_pixel(x, y)
				var b := without_glow.get_pixel(x, y)
				difference += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
		assert(difference > 0.1, "Glow toggle must change the rendered moss edge")
		print("GLOW_COMPARE_OK: sampled RGB difference = ", difference)
		environment.glow_enabled = true
	var start_y := player.position.y
	key(&"jump", true)
	for frame in range(12):
		await physics_frame
	key(&"jump", false)
	assert(player.position.y < start_y - 45.0, "Jump did not rise")
	for frame in range(90):
		await physics_frame
	assert(player.is_on_floor(), "Probe must return to the platform")
	var start_x := player.position.x
	key(&"move_right", true)
	for frame in range(20):
		await physics_frame
	key(&"move_right", false)
	assert(player.position.x > start_x + 40, "Movement did not advance")
	player.position = Vector2(700, 1200)
	for frame in range(3):
		await physics_frame
	assert(player.position.distance_to(player.spawn_point) < 10.0, "Respawn failed")
	print("VERIFY_OK: input, HDR flag, floor collision, jump, movement, respawn.")
	quit()

func key(action: StringName, pressed: bool) -> void:
	var event := InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
