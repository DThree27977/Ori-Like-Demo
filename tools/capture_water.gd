extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func frame_wait(frames: int) -> void:
	for i in range(frames):
		await process_frame
func screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path) == OK)
func run() -> void:
	var scene := (load("res://scenes/water_showcase.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	var actor := scene.get_node("Player")
	actor.position = Vector2(480, 580)
	actor.get_node("Camera2D").snap_to_target()
	await frame_wait(80)
	await screenshot("res://tools/water-preview.png")
	# Rotation + zoom exercise screen-space waterline updates.
	actor.set_controls_locked(true)
	var camera := actor.get_node("Camera2D")
	camera.set_process(false)
	camera.rotation = 0.04
	camera.zoom = Vector2(1.15, 1.15)
	camera.force_update_scroll()
	await frame_wait(20)
	await screenshot("res://tools/water-rotated.png")
	scene.queue_free()
	await frame_wait(2)
	var normal_scene := (load("res://scenes/tile_normal_demo.tscn") as PackedScene).instantiate()
	root.add_child(normal_scene)
	current_scene = normal_scene
	normal_scene.set_process(false)
	normal_scene.get_node("PointLight2D").position = Vector2(770, 300)
	await frame_wait(30)
	await screenshot("res://tools/normal-preview.png")
	print("WATER_NORMAL_GPU_OK")
	quit()
