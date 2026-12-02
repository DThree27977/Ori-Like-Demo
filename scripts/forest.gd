extends Node2D

@export var camera_world_bounds := Rect2(0, -400, 2900, 1600)
@export var camera_framing := Vector2(150, -170)

func _ready() -> void:
	var camera = $Player/Camera2D
	camera.use_world_bounds = true
	camera.world_bounds = camera_world_bounds
	camera.framing_offset = camera_framing
	camera.snap_to_target()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			$HUD.visible = not $HUD.visible
		if event.keycode == KEY_G:
			var environment: Environment = $WorldEnvironment.environment
			environment.glow_enabled = not environment.glow_enabled
