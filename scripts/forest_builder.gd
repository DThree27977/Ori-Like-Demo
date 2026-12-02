extends RefCounted
## Deterministic, offline scene authoring. Everything is serialized to editable .tscn.
## Run tools/bake.gd only when you want to regenerate the supplied scenes.

var rng := RandomNumberGenerator.new()
var unlit := CanvasItemMaterial.new()
var emission := ShaderMaterial.new()
var grass := ShaderMaterial.new()
var dark_grass := ShaderMaterial.new()
var dot_texture: GradientTexture2D
var white_texture: GradientTexture2D

func _init() -> void:
	rng.seed = 831406
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	emission.shader = load("res://shaders/emission.gdshader")
	emission.set_shader_parameter("energy", 2.4)
	grass.shader = load("res://shaders/glowing_grass.gdshader")
	dark_grass.shader = grass.shader
	dark_grass.set_shader_parameter("root_color", Color("020b16"))
	dark_grass.set_shader_parameter("tip_color", Color("082329"))
	dark_grass.set_shader_parameter("energy", 0.7)
	dark_grass.set_shader_parameter("sway_pixels", 11.0)
	dot_texture = radial_texture()
	white_texture = GradientTexture2D.new()
	white_texture.width = 64
	white_texture.height = 64
	var white_gradient := Gradient.new()
	white_gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE])
	white_texture.gradient = white_gradient

func radial_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8),
		Color(1, 1, 1, 0.17), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture

func add(parent: Node, child: Node, node_name: String) -> void:
	child.name = node_name
	parent.add_child(child, true)

func polygon(parent: Node, points: PackedVector2Array, color: Color,
		node_name: String, material: Material = null) -> Polygon2D:
	var node := Polygon2D.new()
	node.polygon = points
	node.color = color
	node.antialiased = true
	node.material = material
	add(parent, node, node_name)
	return node

func line(parent: Node, points: PackedVector2Array, width: float, color: Color,
		node_name: String, material: Material = null, taper: bool = false) -> Line2D:
	var node := Line2D.new()
	node.points = points
	node.width = width
	node.default_color = color
	node.joint_mode = Line2D.LINE_JOINT_ROUND
	node.begin_cap_mode = Line2D.LINE_CAP_ROUND
	node.end_cap_mode = Line2D.LINE_CAP_ROUND
	node.antialiased = true
	node.material = material
	if taper:
		var curve := Curve.new()
		curve.add_point(Vector2(0, 1))
		curve.add_point(Vector2(1, 0.03))
		node.width_curve = curve
	add(parent, node, node_name)
	return node

func halo(parent: Node, point: Vector2, size: Vector2, color: Color,
		node_name: String, additive: bool = true) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = dot_texture
	sprite.position = point
	sprite.scale = size / 64.0
	sprite.modulate = color
	sprite.material = emission if additive else unlit
	add(parent, sprite, node_name)
	return sprite

func rect(parent: Node, point: Vector2, size: Vector2, shader_path: String,
		node_name: String) -> ColorRect:
	var node := ColorRect.new()
	node.position = point
	node.size = size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = load(shader_path)
	node.material = material
	add(parent, node, node_name)
	return node

func layer(parent: Node, node_name: String, speed: Vector2, z: int) -> Parallax2D:
	var node := Parallax2D.new()
	node.scroll_scale = speed
	node.z_index = z
	# A finite, deliberately composed 3200-pixel forest; no repeating seams.
	node.repeat_size = Vector2.ZERO
	add(parent, node, node_name)
	return node

func blade(parent: Node, x: float, y: float, height: float, width: float,
		material: Material, index: int) -> void:
	var lean := rng.randf_range(-height * 0.3, height * 0.3)
	var points := PackedVector2Array([Vector2(-width, 0), Vector2(-width * 0.7, -height * 0.48),
		Vector2(lean, -height), Vector2(width * 0.6, -height * 0.48), Vector2(width, 0)])
	var node := polygon(parent, points, Color.WHITE, "Blade%03d" % index, material)
	node.position = Vector2(x, y)
	# Polygon2D UVs are texture-pixel coordinates. A real texture is required
	# for Godot to pass this UV stream to the canvas shader.
	node.texture = white_texture
	node.uv = PackedVector2Array([Vector2(0, 64), Vector2(9.6, 33.28),
		Vector2(32, 0), Vector2(54.4, 33.28), Vector2(64, 64)])

func make_platform() -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = "MossPlatform"
	body.collision_layer = 1
	body.collision_mask = 0
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(420, 0),
		Vector2(400, 65), Vector2(339, 98), Vector2(290, 155), Vector2(210, 124),
		Vector2(140, 182), Vector2(88, 112), Vector2(21, 72)])
	polygon(body, outline, Color("527d88"), "Rock")
	var collider := CollisionPolygon2D.new()
	collider.polygon = outline
	add(body, collider, "CollisionPolygon2D")
	polygon(body, PackedVector2Array([Vector2(0, 0), Vector2(420, 0), Vector2(392, 24),
		Vector2(320, 18), Vector2(245, 32), Vector2(150, 19), Vector2(60, 30)]),
		Color("172f38"), "EarthLip", unlit)
	polygon(body, PackedVector2Array([Vector2(40, 40), Vector2(140, 182), Vector2(165, 72)]),
		Color("3a677c"), "RockFacetA")
	polygon(body, PackedVector2Array([Vector2(250, 35), Vector2(290, 155), Vector2(339, 98)]),
		Color("365064"), "RockFacetB")
	var moss_points := PackedVector2Array()
	for i in range(43):
		moss_points.append(Vector2(i * 10.0, rng.randf_range(-1.8, 1.8)))
	line(body, moss_points, 9.0, Color(0.06, 0.38, 0.27, 0.5), "MossSoftEdge", emission)
	line(body, moss_points, 2.0, Color(0.18, 0.78, 0.39, 1), "MossCore", emission)
	var grass_group := Node2D.new()
	add(body, grass_group, "Grass")
	for i in range(64):
		blade(grass_group, 5.0 + i * 6.4, 0.0, rng.randf_range(9, 35),
			rng.randf_range(1.5, 3.6), grass, i)
	var plants := Node2D.new()
	add(body, plants, "Ferns")
	for i in range(4):
		var base := Vector2(38 + i * 106, 0)
		var h := rng.randf_range(34, 58)
		line(plants, PackedVector2Array([base, base + Vector2(5, -h * 0.6),
			base + Vector2(15, -h)]), 1.2, Color("43a48b"), "Stem", unlit)
		for j in range(1, 6):
			var p := base + Vector2(j * 2, -j * h / 6)
			var w := (7 - j) * 3.3
			for side in [-1.0, 1.0]:
				polygon(plants, PackedVector2Array([p, p + Vector2(side * w, -10),
					p + Vector2(side * w * 0.7, -1), p + Vector2(0, 3)]),
					Color("235f53"), "Frond", unlit)
	var roots := Node2D.new()
	add(body, roots, "HangingRoots")
	for i in range(9):
		var x := rng.randf_range(25, 395)
		var length := rng.randf_range(32, 105)
		var points := PackedVector2Array([Vector2(x, 12), Vector2(x - 8, length * 0.5),
			Vector2(x + 5, length), Vector2(x - 3, length + 14)])
		line(roots, points, 2.5, Color("235b55"), "Root%d" % i, unlit, true)
		if i % 3 == 0:
			halo(roots, points[-1], Vector2(8, 13), Color(0.24, 0.93, 0.65, 0.8), "Dew%d" % i)
	return body

func branch(parent: Node, start: Vector2, angle: float, length: float,
		width: float, depth: int, glowing: bool) -> void:
	var points := PackedVector2Array()
	var direction := Vector2(cos(angle), sin(angle))
	var normal := Vector2(-direction.y, direction.x)
	for i in range(7):
		var t := float(i) / 6.0
		points.append(start + direction * length * t + normal * sin(t * PI) * length * 0.12)
	line(parent, points, width, Color("103039") if glowing else Color("0c2433"),
		"Branch", unlit, true)
	if glowing and depth >= 1:
		line(parent, points, maxf(0.8, width * 0.035), Color(0.12, 0.54, 0.46, 0.65),
			"LuminousVein", emission, true)
	if depth > 0:
		branch(parent, points[4], angle - rng.randf_range(0.35, 0.75), length * 0.66,
			width * 0.46, depth - 1, glowing)
		branch(parent, points[6], angle + rng.randf_range(0.25, 0.70), length * 0.64,
			width * 0.48, depth - 1, glowing)
	elif glowing:
		for i in range(3):
			var p := points[5] + Vector2(rng.randf_range(-40, 40), rng.randf_range(-18, 15))
			polygon(parent, PackedVector2Array([p + Vector2(-14, 0), p + Vector2(-2, -7),
				p + Vector2(21, -9), p + Vector2(7, 3)]), Color("123e39"), "CanopyLeaf", unlit)
		for i in range(5):
			var point := points[5] + Vector2(rng.randf_range(-48, 48), rng.randf_range(-24, 20))
			halo(parent, point, Vector2(3, 5), Color(0.25, 0.9, 0.65, 0.85), "LeafLight")

func particles(parent: Node, node_name: String, amount: int, color: Color,
		point: Vector2, extents: Vector2, scale_range: Vector2) -> void:
	var node := GPUParticles2D.new()
	node.position = point
	node.amount = amount
	node.lifetime = 10.0
	node.preprocess = 10.0
	node.randomness = 0.75
	node.local_coords = false
	node.visibility_rect = Rect2(-extents - Vector2(180, 240), extents * 2 + Vector2(360, 480))
	node.texture = dot_texture
	node.material = emission
	var process := ParticleProcessMaterial.new()
	process.particle_flag_disable_z = true
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(extents.x, extents.y, 1)
	process.direction = Vector3(0.4, -1, 0)
	process.spread = 65.0
	process.initial_velocity_min = 4.0
	process.initial_velocity_max = 14.0
	process.gravity = Vector3.ZERO
	process.scale_min = scale_range.x
	process.scale_max = scale_range.y
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 1.5
	process.turbulence_noise_scale = 4.0
	process.turbulence_influence_min = 0.08
	process.turbulence_influence_max = 0.2
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.72, 1.0])
	gradient.colors = PackedColorArray([Color(color, 0.0), color, color, Color(color, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	process.color_ramp = ramp
	node.process_material = process
	add(parent, node, node_name)

func make_forest(platform_scene: PackedScene) -> Node2D:
	var root := Node2D.new()
	root.name = "Forest"
	root.set_script(load("res://scripts/forest.gd"))
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_canvas_max_layer = 0
	environment.glow_enabled = true
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.glow_intensity = 0.8
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.0
	environment.glow_hdr_scale = 2.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	for i in range(7):
		environment.set_glow_level(i, 0.0)
	environment.set_glow_level(1, 0.35)
	environment.set_glow_level(2, 0.7)
	environment.set_glow_level(3, 0.55)
	environment.set_glow_level(4, 0.35)
	var world := WorldEnvironment.new()
	world.environment = environment
	add(root, world, "WorldEnvironment")
	var modulate := CanvasModulate.new()
	modulate.color = Color(0.18, 0.32, 0.48, 1)
	add(root, modulate, "CanvasModulate")

	var sky_canvas := CanvasLayer.new()
	sky_canvas.layer = -10
	add(root, sky_canvas, "SkyCanvas")
	var sky := TextureRect.new()
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0, 0.48, 1])
	gradient.colors = PackedColorArray([Color("030916"), Color("11353e"), Color("071c2e")])
	var sky_texture := GradientTexture2D.new()
	sky_texture.gradient = gradient
	sky_texture.width = 16
	sky_texture.height = 512
	sky_texture.fill_from = Vector2(0, 0)
	sky_texture.fill_to = Vector2(0, 1)
	sky.texture = sky_texture
	sky.material = unlit
	add(sky_canvas, sky, "SkyGradient")

	var stars := layer(root, "Stars", Vector2(0.08, 0.04), -100)
	for i in range(90):
		halo(stars, Vector2(rng.randf_range(-700, 3300), rng.randf_range(-220, 480)),
			Vector2.ONE * rng.randf_range(2, 4), Color(0.48, 0.77, 0.79, 0.6), "Star%03d" % i)
	halo(stars, Vector2(870, 180), Vector2(820, 640), Color(0.05, 0.27, 0.25, 0.27), "MoonHaze")
	halo(stars, Vector2(720, 135), Vector2(300, 300), Color(0.11, 0.42, 0.45, 0.14), "MoonHalo")
	halo(stars, Vector2(720, 135), Vector2(48, 48), Color(0.50, 0.88, 0.83, 0.5), "MoonCore")

	var far := layer(root, "FarForest", Vector2(0.20, 0.10), -80)
	for i in range(17):
		var x := -650.0 + i * 230.0
		branch(far, Vector2(x, 820), -PI * 0.5 + rng.randf_range(-0.1, 0.1),
			rng.randf_range(420, 650), rng.randf_range(18, 45), 2, false)
	var far_mist := rect(far, Vector2(-900, 240), Vector2(4400, 500),
		"res://shaders/mist.gdshader", "DistanceMist")
	far_mist.material.set_shader_parameter("opacity", 0.22)

	var ancient := layer(root, "AncientTree", Vector2(0.38, 0.18), -60)
	halo(ancient, Vector2(1030, 340), Vector2(690, 720), Color(0.08, 0.48, 0.35, 0.16), "TreeAura")
	branch(ancient, Vector2(1040, 730), -1.67, 435, 124, 4, true)
	branch(ancient, Vector2(1040, 700), -2.25, 330, 70, 3, true)
	branch(ancient, Vector2(1060, 680), -0.88, 360, 70, 3, true)
	for i in range(7):
		var x := 810 + i * 76.0
		line(ancient, PackedVector2Array([Vector2(1040, 590), Vector2(x, 740),
			Vector2(x - 90, 800)]), 26.0, Color("0b2a32"), "AncientRoot", unlit, true)

	var vines := layer(root, "MidVines", Vector2(0.68, 0.35), -35)
	for i in range(22):
		var x := -450.0 + i * 155.0
		var length := rng.randf_range(115, 340)
		var points := PackedVector2Array()
		for j in range(16):
			points.append(Vector2(x + sin(j * 0.38 + i) * 19, -110 + j * length / 15.0))
		line(vines, points, rng.randf_range(2, 5), Color("123b3c"), "Vine%02d" % i, unlit, true)
		for j in range(3, 15, 3):
			var p: Vector2 = points[j]
			var side := 1.0 if j % 2 == 0 else -1.0
			polygon(vines, PackedVector2Array([p, p + Vector2(23 * side, -9),
				p + Vector2(11 * side, 8)]), Color("17463f"), "VineLeaf", unlit)
		if i % 3 == 0:
			halo(vines, points[-1], Vector2(8, 12), Color(0.25, 0.85, 0.61, 0.8), "VineDew")

	var rays := rect(root, Vector2(-500, -180), Vector2(3500, 1050),
		"res://shaders/god_rays.gdshader", "GodRays")
	rays.z_index = -20
	var terrain := Node2D.new()
	add(root, terrain, "Terrain")
	var locations := [Vector2(-60, 570), Vector2(450, 515), Vector2(920, 445),
		Vector2(1440, 525), Vector2(1950, 465), Vector2(2440, 555)]
	for i in range(locations.size()):
		var platform: Node2D = platform_scene.instantiate()
		platform.position = locations[i]
		add(terrain, platform, "Platform%02d" % i)
		if i == 0:
			platform.scale.x = 1.1

	var motes := Node2D.new()
	motes.z_index = 5
	add(root, motes, "AirLife")
	particles(motes, "Fireflies", 100, Color(0.78, 0.92, 0.3, 1), Vector2(1280, 330),
		Vector2(1600, 290), Vector2(0.045, 0.10))
	particles(motes, "Spores", 150, Color(0.23, 0.8, 0.83, 0.7), Vector2(1280, 380),
		Vector2(1600, 360), Vector2(0.025, 0.065))

	var near := layer(root, "Foreground", Vector2(1.18, 1.0), 20)
	polygon(near, PackedVector2Array([Vector2(-1000, 760), Vector2(-1000, 630),
		Vector2(0, 668), Vector2(340, 716), Vector2(730, 700), Vector2(1230, 650),
		Vector2(2000, 702), Vector2(3500, 630), Vector2(3500, 1000), Vector2(-1000, 1000)]),
		Color("020b17"), "NearBank", unlit)
	for i in range(160):
		var x := -500.0 + i * 25.0
		blade(near, x, 731.0 + sin(x * 0.006) * 28.0, rng.randf_range(35, 100),
			rng.randf_range(3, 8), dark_grass, i)
	line(near, PackedVector2Array([Vector2(-130, 850), Vector2(-70, 490), Vector2(-25, 270),
		Vector2(75, 100), Vector2(260, -55), Vector2(530, -150)]), 120,
		Color("020b16"), "LeftFramingTrunk", unlit, true)
	var fog := rect(root, Vector2(-800, 485), Vector2(4200, 400),
		"res://shaders/mist.gdshader", "LowMist")
	fog.z_index = 10
	fog.material.set_shader_parameter("opacity", 0.13)

	var player: CharacterBody2D = load("res://scenes/player.tscn").instantiate()
	player.position = Vector2(260, 510)
	player.get_node("Camera2D").use_world_bounds = true
	player.get_node("Camera2D").framing_offset = Vector2(150, -170)
	add(root, player, "Player")
	add_ability_targets(root)

	var overlay := CanvasLayer.new()
	overlay.layer = 1
	add(root, overlay, "Finish")
	var vignette := rect(overlay, Vector2.ZERO, Vector2(1280, 720),
		"res://shaders/vignette.gdshader", "Vignette")
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hud := CanvasLayer.new()
	hud.layer = 2
	add(root, hud, "HUD")
	var title := Label.new()
	title.position = Vector2(42, 34)
	title.text = "M O O N L I T"
	title.add_theme_font_size_override("font_size", 26)
	title.modulate = Color(0.64, 0.82, 0.79, 0.8)
	add(hud, title, "Title")
	var subtitle := Label.new()
	subtitle.position = Vector2(44, 69)
	subtitle.text = "T H E   S I L E N T   G R O V E"
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.modulate = Color(0.5, 0.73, 0.73, 0.6)
	add(hud, subtitle, "Subtitle")
	var hint := Label.new()
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(44, -36)
	hint.text = "A/D MOVE   SPACE DOUBLE JUMP   SHIFT DASH   HOLD E + AIM, RELEASE TO BASH   R RESPAWN   F1 HIDE UI"
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(0.65, 0.8, 0.79, 0.65)
	add(hud, hint, "Controls")
	return root

func set_owners(node: Node, scene_root: Node) -> void:
	for child in node.get_children():
		child.owner = scene_root
		if child.scene_file_path.is_empty():
			set_owners(child, scene_root)

func save_scene(node: Node, path: String) -> PackedScene:
	set_owners(node, node)
	var packed := PackedScene.new()
	assert(packed.pack(node) == OK, "Cannot pack " + path)
	assert(ResourceSaver.save(packed, path) == OK, "Cannot save " + path)
	return packed

func configure_input() -> void:
	var bindings := {"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE, KEY_W, KEY_UP], "dash": [KEY_SHIFT, KEY_K], "bash": [KEY_E, KEY_J],
		"aim_up": [KEY_W, KEY_UP], "aim_down": [KEY_S, KEY_DOWN]}
	for action in bindings:
		var events: Array[InputEvent] = []
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			events.append(event)
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.2, "events": events})
	assert(ProjectSettings.save() == OK)

func add_ability_targets(root: Node2D) -> void:
	if root.has_node("BashTargets"):
		return
	var targets := Node2D.new()
	add(root, targets, "BashTargets")
	var orb_scene: PackedScene = load("res://scenes/bash_orb.tscn")
	var positions := [Vector2(350, 475), Vector2(650, 350), Vector2(1090, 240),
		Vector2(1420, 330), Vector2(1850, 280), Vector2(2350, 330)]
	for i in range(positions.size()):
		var orb: Node2D = orb_scene.instantiate()
		orb.position = positions[i]
		add(targets, orb, "Orb%02d" % i)
	var wall := StaticBody2D.new()
	wall.position = Vector2(1160, 230)
	wall.collision_layer = 1
	wall.collision_mask = 0
	add(targets, wall, "WallJumpPillar")
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(36, 0), Vector2(36, 215), Vector2(0, 215)])
	polygon(wall, outline, Color("527d88"), "Stone")
	var shape := CollisionPolygon2D.new()
	shape.polygon = outline
	add(wall, shape, "CollisionPolygon2D")
	line(wall, PackedVector2Array([Vector2(0, 215), Vector2(0, 0), Vector2(36, 0)]),
		2.0, Color(0.18, 0.78, 0.39, 1), "MossRim", emission)
