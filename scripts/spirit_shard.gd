extends Area2D
@export var shard_id: String = ""
@export var magnet_radius: float = 100.0
@export var magnet_response: float = 3.0
@export var collect_radius: float = 20.0
var _taken: bool = false
var _clock: float = 0.0
var _key: String
@onready var _game: Node = get_node("/root/GameManager")
func _ready() -> void:
	_key = shard_id if not shard_id.is_empty() else str(get_path())
	if _game.register_shard(_key):
		queue_free()
		return
	body_entered.connect(_on_body_entered)
func _physics_process(delta: float) -> void:
	if _taken:
		return
	_clock += delta
	$Visual.position.y = sin(_clock * 2.4) * 6.0
	$Visual.rotation = _clock * 0.7
	var actor: Node2D = _game.player
	if not is_instance_valid(actor) or _game.transitioning or _game.finished:
		return
	var distance := global_position.distance_to(actor.global_position)
	if distance < magnet_radius and _can_reach(actor):
		global_position = global_position.lerp(actor.global_position, 1.0 - exp(-magnet_response * delta))
		if distance <= collect_radius:
			_collect()
func _can_reach(actor: Node2D) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, actor.global_position, 1)
	query.exclude = [actor.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_collect()
func _collect() -> void:
	if _taken or not _game.collect_shard(_key):
		return
	_taken = true
	set_deferred("monitoring", false)
	$Visual.hide()
	$Light.hide()
	$Burst.restart()
	$Burst.emitting = true
	get_node("/root/AudioManager").play_collect()
	get_tree().create_timer(1.2).timeout.connect(queue_free)
