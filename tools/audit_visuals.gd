extends SceneTree
var stats := {"nodes": 0, "polygons": 0, "lines": 0, "lights": 0, "shadow_lights": 0, "particle_emitters": 0, "particle_capacity": 0, "continuous_particles": 0}
func _initialize() -> void:
	call_deferred("run")
func visit(node: Node) -> void:
	stats.nodes += 1
	if node is Polygon2D:
		stats.polygons += 1
	if node is Line2D:
		stats.lines += 1
	if node is PointLight2D:
		stats.lights += 1
		if node.shadow_enabled:
			stats.shadow_lights += 1
	if node is GPUParticles2D:
		stats.particle_emitters += 1
		stats.particle_capacity += node.amount
		if not node.one_shot:
			stats.continuous_particles += node.amount
	for item in node.get_children():
		visit(item)
func run() -> void:
	var scene := (load("res://scenes/modular_level.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	visit(scene)
	print("VISUAL_AUDIT ", JSON.stringify(stats))
	print("INTERPOLATION_4_3 enabled=", ProjectSettings.get_setting("physics/common/physics_interpolation"), " reset=", scene.has_method("reset_physics_interpolation"), " fraction=", Engine.has_method("get_physics_interpolation_fraction"))
	quit()
