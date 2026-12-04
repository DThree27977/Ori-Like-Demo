extends Area2D
@export var celebration_seconds: float = 2.8
var _won: bool = false
var _clock: float = 0.0
var _last_usec: int = 0
@onready var _game: Node = get_node("/root/GameManager")
func _ready() -> void:
	body_entered.connect(_arrive)
	$Celebration/Wave.hide()
	$Celebration/Wave.material = $Celebration/Wave.material.duplicate()
func _arrive(body: Node2D) -> void:
	if _won or not body.is_in_group("player") or not _game.finish_run(body):
		return
	_won = true
	_last_usec = Time.get_ticks_usec()
	var rect := get_viewport_rect()
	var origin := (get_global_transform_with_canvas() * Vector2(0, -160)) / rect.size
	$Celebration/Wave.material.set_shader_parameter("origin", origin)
	$Celebration/Wave.material.set_shader_parameter("aspect", rect.size.x / rect.size.y)
	$Celebration/Wave.show()
	var petals: GPUParticles2D = $Celebration/Petals
	petals.position = Vector2(rect.size.x * 0.5, -30)
	var material := petals.process_material.duplicate() as ParticleProcessMaterial
	material.emission_box_extents = Vector3(rect.size.x * 0.55, 25, 0)
	petals.process_material = material
	petals.restart()
	petals.emitting = true
	get_node("/root/AudioManager").play_bash_release()
func _process(_delta: float) -> void:
	if not _won:
		return
	var now := Time.get_ticks_usec()
	_clock += float(now - _last_usec) / 1000000.0
	_last_usec = now
	var progress := clampf(_clock / maxf(celebration_seconds, 0.1), 0.0, 1.0)
	$Celebration/Wave.material.set_shader_parameter("progress", progress)
	$Crown.modulate = Color(0.15, 0.22, 0.2).lerp(Color(1.3, 1.8, 1.4), minf(progress * 2.0, 1.0))
	$Light.energy = lerpf(0.3, 2.5, minf(progress * 2.0, 1.0))
	if progress >= 1.0:
		$Celebration/Wave.hide()
		_game.reveal_results()
		set_process(false)
