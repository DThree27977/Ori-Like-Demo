extends Area2D
@export var activation_seconds: float = 0.8
var activated: bool = false
@onready var _game: Node = get_node("/root/GameManager")
func _ready() -> void:
	body_entered.connect(_activate)
func _activate(body: Node2D) -> void:
	if not body.is_in_group("player") or _game.transitioning or _game.finished:
		return
	_game.set_checkpoint($Respawn.global_position)
	if body.has_method("restore_at_shrine"):
		body.restore_at_shrine()
	if activated:
		return
	activated = true
	$Burst.restart()
	$Burst.emitting = true
	get_node("/root/AudioManager").play_collect()
	var tween := create_tween().set_parallel(true)
	tween.tween_property($Visual, "modulate", Color(1.6, 1.8, 1.7), activation_seconds)
	tween.tween_property($Light, "energy", 1.8, activation_seconds)
	tween.tween_property($Beam, "modulate:a", 0.6, activation_seconds)
	tween.tween_property($Beam, "scale:y", 1.0, activation_seconds).set_trans(Tween.TRANS_SINE)
