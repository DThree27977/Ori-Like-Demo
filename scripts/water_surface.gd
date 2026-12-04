@tool
extends Node2D
## Decorative screen-space water, no swimming/collision behaviour.
@export var size := Vector2(1000.0, 260.0):
	set(value):
		size = Vector2(maxf(value.x, 1.0), maxf(value.y, 1.0))
		if is_node_ready():
			$Surface.size = size
var _material: ShaderMaterial

func _ready() -> void:
	# Run after the player's render-frame camera update.
	process_priority = 100
	_material = $Surface.material.duplicate() as ShaderMaterial
	$Surface.material = _material
	$Surface.size = size
	_sync_shader()

func _process(_delta: float) -> void:
	_sync_shader()

func _sync_shader() -> void:
	if _material == null:
		return
	var rect: ColorRect = $Surface
	var transform_to_screen := rect.get_global_transform_with_canvas()
	var viewport_size := get_viewport_rect().size
	_material.set_shader_parameter("shore_start_uv", (transform_to_screen * Vector2.ZERO) / viewport_size)
	_material.set_shader_parameter("shore_end_uv", (transform_to_screen * Vector2(size.x, 0)) / viewport_size)
	_material.set_shader_parameter("deep_point_uv", (transform_to_screen * Vector2(0, size.y)) / viewport_size)
	_material.set_shader_parameter("water_size", size)
