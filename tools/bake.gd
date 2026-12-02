extends SceneTree

func _initialize() -> void:
	var builder := preload("res://scripts/forest_builder.gd").new()
	builder.configure_input()
	var platform: StaticBody2D = builder.make_platform()
	var packed: PackedScene = builder.save_scene(platform, "res://scenes/moss_platform.tscn")
	var forest: Node2D = builder.make_forest(packed)
	builder.save_scene(forest, "res://scenes/forest.tscn")
	var tree_file := FileAccess.open("res://SCENE_TREE.txt", FileAccess.WRITE)
	write_tree(forest, tree_file, 0)
	tree_file.close()
	print("BAKE_OK: editable forest and reusable platform saved.")
	forest.free()
	platform.free()
	quit()

func write_tree(node: Node, file: FileAccess, depth: int) -> void:
	file.store_line("  ".repeat(depth) + str(node.name) + " [" + node.get_class() + "]")
	for child in node.get_children():
		write_tree(child, file, depth + 1)
