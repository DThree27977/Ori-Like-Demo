extends SceneTree
## Upgrades only the player/camera, preserves existing forest art and terrain edits.
func _initialize() -> void:
	var builder := preload("res://scripts/forest_builder.gd").new()
	# Preserve the old scene before the first integration.
	var backup := "res://tools/forest_before_player.tscn.bak"
	if not FileAccess.file_exists(backup):
		assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("res://scenes/forest.tscn"),
			ProjectSettings.globalize_path(backup)) == OK)
	var forest: Node2D = load("res://scenes/forest.tscn").instantiate()
	var spawn := Vector2(260, 510)
	if forest.has_node("Player"):
		var old := forest.get_node("Player") as Node2D
		spawn = old.position
		forest.remove_child(old)
		old.free()
	if forest.has_node("Camera2D"):
		var old_camera := forest.get_node("Camera2D")
		forest.remove_child(old_camera)
		old_camera.free()
	var player: CharacterBody2D = load("res://scenes/player.tscn").instantiate()
	player.name = "Player"
	player.position = spawn
	player.get_node("Camera2D").use_world_bounds = true
	player.get_node("Camera2D").framing_offset = Vector2(150, -170)
	forest.add_child(player)
	builder.add_ability_targets(forest)
	if forest.has_node("HUD/Controls"):
		forest.get_node("HUD/Controls").text = "A/D MOVE   SPACE DOUBLE JUMP   SHIFT DASH   HOLD E + AIM, RELEASE TO BASH   R RESPAWN   F1 HIDE UI"
	# Only add new actions; preserve the user's existing Input Map.
	for action in {"aim_up": [KEY_W, KEY_UP], "aim_down": [KEY_S, KEY_DOWN]}:
		if ProjectSettings.has_setting("input/" + action):
			continue
		var events: Array[InputEvent] = []
		var keys := [KEY_W, KEY_UP] if action == "aim_up" else [KEY_S, KEY_DOWN]
		for key in keys:
			var event := InputEventKey.new()
			event.physical_keycode = key
			events.append(event)
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.2, "events": events})
	assert(ProjectSettings.save() == OK)
	builder.save_scene(forest, "res://scenes/forest.tscn")
	var tree_file := FileAccess.open("res://SCENE_TREE.txt", FileAccess.WRITE)
	write_tree(forest, tree_file, 0)
	tree_file.close()
	forest.free()
	print("PLAYER_INTEGRATED: standalone scene, camera, six bash orbs, wall pillar.")
	quit()

func write_tree(node: Node, file: FileAccess, depth: int) -> void:
	file.store_line("  ".repeat(depth) + str(node.name) + " [" + node.get_class() + "]")
	for child in node.get_children():
		write_tree(child, file, depth + 1)
