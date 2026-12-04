extends SceneTree
var failures: int = 0
var stage: Node2D
var actor: CharacterBody2D
var game: Node
func _initialize() -> void:
	call_deferred("run")
func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
func wait_real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
func add(scene: String, point: Vector2) -> Node2D:
	var item := (load("res://scenes/" + scene + ".tscn") as PackedScene).instantiate() as Node2D
	item.position = point
	stage.add_child(item)
	return item
func run() -> void:
	game = root.get_node("GameManager")
	stage = Node2D.new()
	root.add_child(stage)
	current_scene = stage
	actor = add("player", Vector2(0, -80)) as CharacterBody2D
	actor.death_y = 10000
	var mushroom := add("bounce_mushroom", Vector2(0, 0))
	actor.dash_available = false
	await wait_real(0.3)
	check(actor.velocity.y < -500 and actor.dash_available, "actual top collision bounces and refills dash")
	actor.set_controls_locked(true)
	actor.position = Vector2(500, -100)
	var orb := add("bash_orb", Vector2(500, -100))
	check(orb.is_in_group("bashable"), "orb group registered")
	orb.on_bashed(Vector2.LEFT * 500)
	check(orb.get_node("Burst").emitting, "Bash orb emits particles")
	var shrine := add("spirit_shrine", Vector2(500, -80))
	await wait_real(0.1)
	check(shrine.activated and game.checkpoint == shrine.get_node("Respawn").global_position, "shrine collision updates checkpoint")
	var shard := add("spirit_shard", Vector2(570, -100))
	var before := shard.position.x
	await wait_real(0.15)
	check(shard.position.x < before, "shard attracts toward player")
	shard._collect()
	shard._collect()
	check(game.shards == 1, "duplicate collection counts once")
	var platform := add("crumbling_platform", Vector2(900, 0))
	platform.on_player_stood(actor, 50.0)
	await wait_real(0.85)
	check(platform.get_node("CollisionShape2D").disabled, "platform vanishes after 0.8 seconds")
	await wait_real(2.7)
	check(platform.get_node("CollisionShape2D").disabled, "platform stays absent for three seconds")
	actor.position = Vector2(900, 8)
	await wait_real(0.8)
	check(platform.get_node("CollisionShape2D").disabled, "reforming platform does not trap overlapping player")
	actor.position = Vector2(500, -100)
	await wait_real(0.1)
	check(not platform.get_node("CollisionShape2D").disabled, "platform reforms when clear")
	actor.set_controls_locked(false)
	actor._begin_bash(orb)
	check(is_equal_approx(Engine.time_scale, 0.08), "death scenario starts during Bash")
	game.request_death(actor)
	game.request_death(actor)
	check(game.deaths == 1 and is_equal_approx(Engine.time_scale, 1.0), "death deduplicated and Bash time restored")
	await wait_real(0.75)
	check(not game.transitioning and not actor.controls_locked, "death fade completes and unlocks input")
	check(actor.global_position.distance_to(game.checkpoint) < 15 and game.shards == 1, "checkpoint respawn preserves shards")
	actor.set_controls_locked(true)
	var elapsed_before: float = game.elapsed
	paused = true
	await wait_real(0.15)
	check(absf(game.elapsed - elapsed_before) < 0.04, "pause excluded from timer")
	paused = false
	var tree := add("ancient_tree", Vector2(500, -80))
	tree._arrive(actor)
	tree._arrive(actor)
	check(game.finished and actor.controls_locked, "goal freezes player and completes once")
	var frozen_time: float = game.elapsed
	await wait_real(3.0)
	check(game._results.visible and game.elapsed == frozen_time, "celebration shows result UI and timer stays frozen")
	# Give the test scene a real reload destination, then exercise UI action.
	stage.scene_file_path = "res://scenes/modular_level.tscn"
	game.restart_run()
	await wait_real(0.3)
	check(not game.finished and game.deaths == 0 and game.shards == 0, "replay resets all run statistics")
	check(game._registered.size() == 15 and is_instance_valid(game.player), "replay loads demo and registers 15 shards")
	print("MODULE_TESTS_COMPLETE failures=", failures)
	quit(1 if failures > 0 else 0)
