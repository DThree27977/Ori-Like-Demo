extends SceneTree
## Offline authoring: serialized nodes are visible and editable without @tool.
var unlit := CanvasItemMaterial.new()
var glow := CanvasItemMaterial.new()
var dot: GradientTexture2D

func _initialize() -> void:
	call_deferred("build")

func build() -> void:
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	dot = GradientTexture2D.new()
	dot.gradient = gradient
	dot.width = 128
	dot.height = 128
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1, 0.5)
	bash_orb()
	mushroom()
	shard()
	shrine()
	crumble()
	tree()
	level()
	print("MODULE_SCENES_BUILT")
	quit()

func child(parent: Node, node: Node, title: String) -> Node:
	node.name = title
	parent.add_child(node)
	return node

func visual(parent: Node) -> Node2D:
	return child(parent, Node2D.new(), "Visual") as Node2D

func poly(parent: Node, title: String, points: PackedVector2Array, color: Color) -> Polygon2D:
	var node := child(parent, Polygon2D.new(), title) as Polygon2D
	node.polygon = points
	node.color = color
	node.material = unlit
	return node

func line(parent: Node, title: String, points: PackedVector2Array, width: float, color: Color) -> Line2D:
	var node := child(parent, Line2D.new(), title) as Line2D
	node.points = points
	node.width = width
	node.default_color = color
	node.material = unlit
	node.antialiased = true
	return node

func circle(radius: float, count: int = 40) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(count + 1):
		result.append(Vector2.from_angle(TAU * float(i) / count) * radius)
	return result

func halo(parent: Node, title: String, point: Vector2, size: Vector2, color: Color) -> Sprite2D:
	var node := child(parent, Sprite2D.new(), title) as Sprite2D
	node.texture = dot
	node.position = point
	node.scale = size / 128.0
	node.modulate = color
	node.material = glow
	return node

func light(parent: Node, point: Vector2, color: Color, energy: float = 1.0) -> void:
	var node := child(parent, PointLight2D.new(), "Light") as PointLight2D
	node.texture = dot
	node.position = point
	node.color = color
	node.energy = energy
	node.texture_scale = 2.5

func burst(parent: Node, title: String, color: Color, amount: int = 32) -> GPUParticles2D:
	var node := child(parent, GPUParticles2D.new(), title) as GPUParticles2D
	node.emitting = false
	node.one_shot = true
	node.amount = amount
	node.lifetime = 0.9
	node.explosiveness = 1.0
	node.local_coords = false
	node.texture = dot
	node.material = glow
	node.visibility_rect = Rect2(-400, -400, 800, 800)
	var process := ParticleProcessMaterial.new()
	process.particle_flag_disable_z = true
	process.direction = Vector3(0, -1, 0)
	process.spread = 180
	process.gravity = Vector3(0, 25, 0)
	process.initial_velocity_min = 45
	process.initial_velocity_max = 130
	process.damping_min = 35
	process.damping_max = 60
	process.scale_min = 0.025
	process.scale_max = 0.065
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([color, Color(color.r, color.g, color.b, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	process.color_ramp = ramp
	node.process_material = process
	return node

func collision(parent: Node, size: Vector2, point: Vector2 = Vector2.ZERO) -> CollisionShape2D:
	var node := child(parent, CollisionShape2D.new(), "CollisionShape2D") as CollisionShape2D
	var shape := RectangleShape2D.new()
	shape.size = size
	node.shape = shape
	node.position = point
	return node

func area(title: String, script: String, size: Vector2, point: Vector2 = Vector2.ZERO) -> Area2D:
	var node := Area2D.new()
	node.name = title
	node.collision_layer = 0
	node.collision_mask = 2
	node.set_script(load("res://scripts/" + script + ".gd"))
	collision(node, size, point)
	return node

func own(node: Node, root_node: Node) -> void:
	for item in node.get_children():
		item.owner = root_node
		own(item, root_node)

func save_scene(node: Node, path: String) -> void:
	own(node, node)
	var packed := PackedScene.new()
	assert(packed.pack(node) == OK)
	assert(ResourceSaver.save(packed, "res://scenes/" + path + ".tscn") == OK)
	node.free()

func bash_orb() -> void:
	var root_node := Node2D.new()
	root_node.name = "BashOrb"
	root_node.set_script(load("res://scripts/bash_orb.gd"))
	root_node.add_to_group("bashable", true)
	var v := visual(root_node)
	halo(v, "Halo", Vector2.ZERO, Vector2(140, 160), Color(1.2, 0.8, 0.16, 0.45))
	poly(v, "Flower", PackedVector2Array([Vector2(-18, -9), Vector2(-8, -30), Vector2(0, -16), Vector2(8, -30), Vector2(18, -9), Vector2(10, 15), Vector2(0, 24), Vector2(-10, 15)]), Color(1.5, 1.1, 0.3))
	halo(v, "Core", Vector2.ZERO, Vector2(38, 52), Color(2.0, 1.7, 0.8))
	line(v, "Orbit", circle(29), 1.2, Color(1.4, 1.0, 0.3, 0.55))
	light(root_node, Vector2.ZERO, Color(1, 0.8, 0.3))
	burst(root_node, "Burst", Color(1.8, 1.3, 0.4))
	save_scene(root_node, "bash_orb")

func mushroom() -> void:
	var root_node := StaticBody2D.new()
	root_node.name = "BounceMushroom"
	root_node.set_script(load("res://scripts/bounce_mushroom.gd"))
	root_node.collision_layer = 1
	collision(root_node, Vector2(86, 14), Vector2(0, -27))
	var v := visual(root_node)
	poly(v, "Stem", PackedVector2Array([Vector2(-9, 0), Vector2(-5, -30), Vector2(5, -30), Vector2(9, 0)]), Color(0.15, 0.65, 0.6))
	poly(v, "Cap", PackedVector2Array([Vector2(-48, -24), Vector2(-34, -40), Vector2(-12, -48), Vector2(12, -48), Vector2(34, -40), Vector2(48, -24)]), Color(0.22, 1.2, 0.85))
	line(v, "Rim", PackedVector2Array([Vector2(-46, -24), Vector2(0, -20), Vector2(46, -24)]), 3, Color(0.7, 1.7, 1.2))
	halo(v, "Halo", Vector2(0, -30), Vector2(180, 80), Color(0.1, 1.3, 0.65, 0.4))
	light(root_node, Vector2(0, -30), Color(0.4, 1, 0.7))
	burst(root_node, "Spores", Color(0.5, 1.5, 1.0)).position.y = -35
	save_scene(root_node, "bounce_mushroom")

func shard() -> void:
	var root_node := area("SpiritShard", "spirit_shard", Vector2(26, 34))
	var v := visual(root_node)
	poly(v, "Crystal", PackedVector2Array([Vector2(0, -16), Vector2(9, 0), Vector2(0, 16), Vector2(-9, 0)]), Color(0.8, 1.6, 2.0))
	halo(v, "Halo", Vector2.ZERO, Vector2(75, 95), Color(0.24, 0.6, 0.75, 0.4))
	light(root_node, Vector2.ZERO, Color(0.3, 0.8, 1), 0.45)
	burst(root_node, "Burst", Color(0.6, 1.4, 2.0))
	save_scene(root_node, "spirit_shard")

func shrine() -> void:
	var root_node := area("SpiritShrine", "spirit_shrine", Vector2(96, 90), Vector2(0, -35))
	var v := visual(root_node)
	v.modulate = Color(0.3, 0.35, 0.4)
	poly(v, "Basin", PackedVector2Array([Vector2(-52, 0), Vector2(-40, -22), Vector2(40, -22), Vector2(52, 0)]), Color(0.3, 0.6, 0.65))
	line(v, "Water", PackedVector2Array([Vector2(-38, -23), Vector2(38, -23)]), 5, Color(0.5, 1.4, 1.8))
	halo(v, "Spring", Vector2(0, -35), Vector2(150, 110), Color(0.4, 1.3, 1.5, 0.6))
	var beam := poly(root_node, "Beam", PackedVector2Array([Vector2(-30, -10), Vector2(-60, -260), Vector2(60, -260), Vector2(30, -10)]), Color(0.4, 1.2, 1.4, 0.35))
	beam.modulate.a = 0
	beam.scale.y = 0.02
	light(root_node, Vector2(0, -40), Color(0.4, 0.9, 1), 0.25)
	burst(root_node, "Burst", Color(0.7, 1.6, 1.9)).position.y = -35
	var marker := child(root_node, Marker2D.new(), "Respawn") as Marker2D
	marker.position = Vector2(0, -24)
	save_scene(root_node, "spirit_shrine")

func crumble() -> void:
	var root_node := StaticBody2D.new()
	root_node.name = "CrumblingPlatform"
	root_node.set_script(load("res://scripts/crumbling_platform.gd"))
	root_node.collision_layer = 1
	collision(root_node, Vector2(128, 20), Vector2(0, 10))
	var v := visual(root_node)
	poly(v, "Stone", PackedVector2Array([Vector2(-64, 0), Vector2(64, 0), Vector2(50, 30), Vector2(-45, 35)]), Color(0.13, 0.25, 0.3))
	line(v, "Moss", PackedVector2Array([Vector2(-64, 0), Vector2(64, 0)]), 4, Color(0.3, 1.4, 1.1))
	line(v, "Crack", PackedVector2Array([Vector2(-12, 0), Vector2(0, 12), Vector2(-7, 24)]), 1.5, Color(0.6, 1.5, 1.6))
	burst(root_node, "Burst", Color(0.4, 1.2, 1.4), 45)
	save_scene(root_node, "crumbling_platform")

func tree() -> void:
	var root_node := area("AncientTree", "ancient_tree", Vector2(130, 130), Vector2(0, -45))
	line(root_node, "Trunk", PackedVector2Array([Vector2(0, 0), Vector2(-15, -80), Vector2(12, -180), Vector2(0, -260)]), 32, Color(0.15, 0.35, 0.3))
	for i in range(7):
		var side := -1.0 if i % 2 == 0 else 1.0
		line(root_node, "Branch%d" % i, PackedVector2Array([Vector2(0, -80 - i * 22), Vector2(side * (55 + i * 10), -145 - i * 22), Vector2(side * (100 + i * 8), -185 - i * 20)]), 10.0 - i * 0.8, Color(0.2, 0.5, 0.4))
	var crown := child(root_node, Node2D.new(), "Crown") as Node2D
	crown.modulate = Color(0.15, 0.22, 0.2)
	for i in range(9):
		var point := Vector2(cos(i * 2.4) * 110, -255 + sin(i * 2.4) * 65)
		halo(crown, "Canopy%d" % i, point, Vector2(180, 145), Color(0.15, 0.45, 0.33, 0.24))
		var leaf := poly(crown, "Leaves%d" % i, circle(48, 9), Color(0.2, 0.7, 0.45, 0.55))
		leaf.position = point
	light(root_node, Vector2(0, -200), Color(0.6, 1.0, 0.7), 0.3)
	var canvas := child(root_node, CanvasLayer.new(), "Celebration") as CanvasLayer
	canvas.layer = 60
	var wave := child(canvas, ColorRect.new(), "Wave") as ColorRect
	wave.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/finish_wave.gdshader")
	wave.material = mat
	var petals := burst(canvas, "Petals", Color(1.4, 0.9, 1.0), 180)
	petals.lifetime = 6
	petals.explosiveness = 0.45
	petals.visibility_rect = Rect2(-2200, -100, 4400, 2000)
	var pm := petals.process_material as ParticleProcessMaterial
	pm.direction = Vector3(0.3, 1, 0)
	pm.spread = 35
	pm.gravity = Vector3(0, 18, 0)
	pm.initial_velocity_min = 90
	pm.initial_velocity_max = 170
	pm.damping_min = 0
	pm.damping_max = 0
	pm.scale_min = 0.06
	pm.scale_max = 0.12
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(700, 25, 0)
	pm.angle_min = -180
	pm.angle_max = 180
	pm.angular_velocity_min = -90
	pm.angular_velocity_max = 90
	var petal_texture := dot.duplicate() as GradientTexture2D
	petal_texture.width = 48
	petal_texture.height = 128
	petals.texture = petal_texture
	save_scene(root_node, "ancient_tree")

func instance(root_node: Node, scene: String, title: String, point: Vector2) -> Node2D:
	var node := (load("res://scenes/" + scene + ".tscn") as PackedScene).instantiate() as Node2D
	node.name = title
	node.position = point
	root_node.add_child(node)
	node.owner = root_node
	return node

func floor_piece(root_node: Node, title: String, point: Vector2, width: float) -> void:
	var body := child(root_node, StaticBody2D.new(), title) as StaticBody2D
	body.position = point
	body.collision_layer = 1
	collision(body, Vector2(width, 70), Vector2(width * 0.5, 35))
	poly(body, "Stone", PackedVector2Array([Vector2.ZERO, Vector2(width, 0), Vector2(width - 20, 70), Vector2(20, 70)]), Color(0.025, 0.1, 0.12))
	line(body, "Moss", PackedVector2Array([Vector2.ZERO, Vector2(width, 0)]), 4, Color(0.2, 1.2, 0.8))
	own(body, root_node)
	body.owner = root_node

func level() -> void:
	var root_node := Node2D.new()
	root_node.name = "ModularLevel"
	var backdrop := (load("res://scenes/forest.tscn") as PackedScene).instantiate()
	backdrop.name = "Atmosphere"
	backdrop.set_script(null)
	for title in ["Player", "Terrain", "BashTargets", "HUD"]:
		backdrop.get_node(title).free()
	root_node.add_child(backdrop)
	backdrop.owner = root_node
	# Make the existing procedural atmosphere editable in this demonstration.
	own(backdrop, root_node)
	backdrop.scene_file_path = ""
	floor_piece(root_node, "GladeStart", Vector2(0, 620), 720)
	floor_piece(root_node, "GladeLedge", Vector2(780, 515), 260)
	floor_piece(root_node, "RuinsEntry", Vector2(1050, 690), 300)
	floor_piece(root_node, "RuinsExit", Vector2(1900, 660), 260)
	floor_piece(root_node, "CanopyStep", Vector2(2220, 490), 220)
	floor_piece(root_node, "CanopyRest", Vector2(2570, 360), 200)
	floor_piece(root_node, "TreeSanctuary", Vector2(2880, 300), 600)
	floor_piece(root_node, "HiddenShelf", Vector2(1560, 880), 210)
	instance(root_node, "spirit_shrine", "StartShrine", Vector2(280, 620))
	instance(root_node, "bounce_mushroom", "FirstMushroom", Vector2(620, 620))
	instance(root_node, "spirit_shrine", "RuinsShrine", Vector2(1170, 690))
	instance(root_node, "bounce_mushroom", "HiddenReturnMushroom", Vector2(1680, 880))
	instance(root_node, "bounce_mushroom", "CanopyMushroom", Vector2(2080, 660))
	instance(root_node, "spirit_shrine", "CanopyShrine", Vector2(2320, 490))
	for i in range(3):
		instance(root_node, "crumbling_platform", "Crumble%d" % i, Vector2(1450 + i * 175, 650 - i * 25))
	var orbs := [Vector2(700, 395), Vector2(1400, 530), Vector2(1630, 470), Vector2(1860, 485), Vector2(2200, 420), Vector2(2500, 325), Vector2(2810, 230)]
	for i in range(orbs.size()):
		instance(root_node, "bash_orb", "Lantern%d" % i, orbs[i])
	var pickups := [Vector2(420, 570), Vector2(520, 550), Vector2(700, 340), Vector2(870, 460), Vector2(1310, 600), Vector2(1450, 600), Vector2(1630, 420), Vector2(1630, 835), Vector2(1730, 835), Vector2(1980, 610), Vector2(2230, 380), Vector2(2460, 270), Vector2(2650, 310), Vector2(2820, 170), Vector2(3020, 250)]
	for i in range(pickups.size()):
		instance(root_node, "spirit_shard", "Shard%02d" % i, pickups[i])
	instance(root_node, "ancient_tree", "GoalTree", Vector2(3260, 300))
	var actor := instance(root_node, "player", "Player", Vector2(180, 570))
	actor.death_y = 1080
	var camera := actor.get_node("Camera2D")
	camera.use_world_bounds = true
	camera.world_bounds = Rect2(0, -300, 3500, 1500)
	# Preserve reusable PackedScene instances (do not flatten their children).
	var packed := PackedScene.new()
	assert(packed.pack(root_node) == OK)
	assert(ResourceSaver.save(packed, "res://scenes/modular_level.tscn") == OK)
	root_node.free()
