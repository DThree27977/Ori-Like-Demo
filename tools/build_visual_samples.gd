extends SceneTree
func _initialize() -> void:
	call_deferred("build")

func height_at(x: float, y: float) -> float:
	var edge := minf(minf(x, 63.0 - x), minf(y, 63.0 - y))
	return smoothstep(1.0, 12.0, edge) * (0.8 + 0.035 * sin(x * 0.24) * sin(y * 0.19))

func build() -> void:
	DirAccess.make_dir_recursive_absolute("res://resources")
	var diffuse := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var normal := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in range(64):
		for x in range(64):
			var h := height_at(x, y)
			var paint := Color(0.13, 0.24, 0.28).lerp(Color(0.3, 0.49, 0.43), h)
			paint *= 0.94 + 0.06 * sin(x * 1.7 + y * 0.9)
			diffuse.set_pixel(x, y, paint)
			var dx := (height_at(x + 1, y) - height_at(x - 1, y)) * 2.0
			var dy := (height_at(x, y + 1) - height_at(x, y - 1)) * 2.0
			var n := Vector3(-dx, dy, 1).normalized()
			normal.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	var canvas := CanvasTexture.new()
	canvas.diffuse_texture = ImageTexture.create_from_image(diffuse)
	canvas.normal_texture = ImageTexture.create_from_image(normal)
	canvas.specular_color = Color(0.25, 0.3, 0.25)
	canvas.specular_shininess = 16
	assert(ResourceSaver.save(canvas, "res://resources/moss_normal_canvas.tres") == OK)
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(64, 64)
	for i in range(2):
		var source := TileSetAtlasSource.new()
		source.texture = canvas.diffuse_texture if i == 0 else canvas
		source.texture_region_size = Vector2i(64, 64)
		source.create_tile(Vector2i.ZERO)
		tile_set.add_source(source, i)
	var scene := Node2D.new()
	scene.name = "TileNormalDemo"
	scene.set_script(load("res://scripts/normal_light_demo.gd"))
	var bg := CanvasModulate.new()
	bg.name = "CanvasModulate"
	bg.color = Color(0.35, 0.4, 0.45)
	scene.add_child(bg)
	bg.owner = scene
	var tiles := TileMapLayer.new()
	tiles.name = "TileMapLayer"
	tiles.tile_set = tile_set
	scene.add_child(tiles)
	tiles.owner = scene
	for y in range(3, 8):
		for x in range(2, 18):
			if x == 9 or x == 10:
				continue
			tiles.set_cell(Vector2i(x, y), 0 if x < 9 else 1, Vector2i.ZERO)
	var lamp := PointLight2D.new()
	lamp.name = "PointLight2D"
	lamp.height = 80
	lamp.energy = 2.2
	lamp.position = Vector2(640, 300)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	lamp.texture = texture
	lamp.texture_scale = 2.0
	scene.add_child(lamp)
	lamp.owner = scene
	var ui := CanvasLayer.new()
	ui.name = "Guide"
	scene.add_child(ui)
	ui.owner = scene
	var label := Label.new()
	label.name = "Instructions"
	label.position = Vector2(140, 100)
	label.text = "LEFT: diffuse only                 RIGHT: CanvasTexture normals\nMove mouse to move the PointLight2D. No external textures."
	label.add_theme_font_size_override("font_size", 22)
	ui.add_child(label)
	label.owner = scene
	var packed := PackedScene.new()
	assert(packed.pack(scene) == OK)
	assert(ResourceSaver.save(packed, "res://scenes/tile_normal_demo.tscn") == OK)
	scene.free()
	print("NORMAL_TILE_DEMO_BUILT")
	quit()
