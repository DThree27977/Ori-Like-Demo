extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func wait_frames(count: int) -> void:
	for i in range(count):
		await process_frame
func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path) == OK)
func capture() -> void:
	var level := (load("res://scenes/modular_level.tscn") as PackedScene).instantiate()
	root.add_child(level)
	current_scene = level
	await wait_frames(90)
	await shot("res://tools/modules-glade.png")
	var actor := level.get_node("Player")
	actor.position = Vector2(1600, 580)
	actor.set_controls_locked(true)
	actor.get_node("Camera2D").snap_to_target()
	await wait_frames(30)
	await shot("res://tools/modules-ruins.png")
	actor.position = Vector2(3230, 270)
	actor.get_node("Camera2D").snap_to_target()
	level.get_node("GoalTree")._arrive(actor)
	await wait_frames(50)
	await shot("res://tools/modules-finish-wave.png")
	await create_timer(3.0).timeout
	await shot("res://tools/modules-results.png")
	print("MODULE_GPU_CAPTURE_OK")
	quit()
