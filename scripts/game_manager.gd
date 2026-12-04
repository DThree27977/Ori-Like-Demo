extends Node
## In-memory run/checkpoints, not a persistent disk save.
signal progress_changed(collected: int, total: int)
signal checkpoint_changed(point: Vector2)
signal run_finished(seconds: float, collected: int, deaths: int)
@export var fade_seconds: float = 0.35
var shards: int = 0
var deaths: int = 0
var elapsed: float = 0.0
var checkpoint := Vector2.ZERO
var has_checkpoint: bool = false
var finished: bool = false
var transitioning: bool = false
var player: Node2D
var _started: bool = false
var _last_usec: int = 0
var _registered: Dictionary = {}
var _collected: Dictionary = {}
var _fade_stage: int = 0
var _fade_clock: float = 0.0
var _ui: CanvasLayer
var _black: ColorRect
var _hud: Label
var _results: CenterContainer
var _stats: Label
var _restart: Button
var _result_alpha: float = -1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_usec = Time.get_ticks_usec()
	_build_ui()

func register_player(actor: Node2D) -> void:
	player = actor
	if not _started:
		checkpoint = actor.global_position
		has_checkpoint = true
		_started = true
	actor.spawn_point = checkpoint

func register_shard(id: String) -> bool:
	_registered[id] = true
	progress_changed.emit(shards, _registered.size())
	return _collected.has(id)

func collect_shard(id: String) -> bool:
	if finished or transitioning or _collected.has(id):
		return false
	_collected[id] = true
	shards += 1
	progress_changed.emit(shards, _registered.size())
	return true

func set_checkpoint(point: Vector2) -> void:
	checkpoint = point
	has_checkpoint = true
	if is_instance_valid(player):
		player.spawn_point = point
	checkpoint_changed.emit(point)

func request_death(actor: Node2D) -> void:
	if finished or transitioning or not is_instance_valid(actor):
		return
	player = actor
	deaths += 1
	transitioning = true
	actor.set_controls_locked(true)
	_fade_stage = 1
	_fade_clock = 0.0
	_black.show()

func finish_run(actor: Node2D) -> bool:
	if finished or transitioning:
		return false
	finished = true
	actor.set_controls_locked(true)
	run_finished.emit(elapsed, shards, deaths)
	return true

func reveal_results() -> void:
	_stats.text = "森林再次呼吸\n\n用时  %s\n光之碎片  %d / %d\n死亡次数  %d" % [format_time(elapsed), shards, _registered.size(), deaths]
	_results.modulate.a = 0.0
	_results.show()
	_result_alpha = 0.0
	_restart.grab_focus()

func restart_run() -> void:
	_restart.disabled = true
	get_tree().paused = false
	if is_instance_valid(player):
		player.cancel_bash()
	shards = 0
	deaths = 0
	elapsed = 0.0
	has_checkpoint = false
	finished = false
	transitioning = false
	_started = false
	_registered.clear()
	_collected.clear()
	_fade_stage = 0
	_result_alpha = -1.0
	_results.hide()
	_black.hide()
	player = null
	_reload.call_deferred()

func _reload() -> void:
	var error := get_tree().reload_current_scene()
	_restart.disabled = false
	if error != OK:
		push_error("Cannot reload level: %s" % error)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_delta := float(now - _last_usec) / 1000000.0
	_last_usec = now
	if _started and not finished and not get_tree().paused:
		elapsed += real_delta
	_hud.text = "✦ %d / %d    %s    死亡 %d    M 静音" % [shards, _registered.size(), format_time(elapsed), deaths]
	if _fade_stage != 0:
		_fade_clock += real_delta
		var weight := clampf(_fade_clock / maxf(fade_seconds, 0.01), 0.0, 1.0)
		_black.color.a = weight if _fade_stage == 1 else 1.0 - weight
		if weight >= 1.0:
			if _fade_stage == 1:
				if is_instance_valid(player):
					player.spawn_point = checkpoint
					player.respawn()
				_fade_stage = 2
				_fade_clock = 0.0
			else:
				_fade_stage = 0
				transitioning = false
				_black.hide()
				if is_instance_valid(player):
					player.set_controls_locked(false)
	if _result_alpha >= 0.0:
		_result_alpha = minf(_result_alpha + real_delta / 0.8, 1.0)
		_results.modulate.a = _result_alpha

func format_time(seconds: float) -> String:
	return "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 100
	_ui.name = "RunUI"
	add_child(_ui)
	_hud = Label.new()
	_hud.name = "HUD"
	_hud.position = Vector2(24, 20)
	_hud.add_theme_color_override("font_color", Color(0.65, 0.95, 0.9))
	_hud.add_theme_font_size_override("font_size", 19)
	_ui.add_child(_hud)
	_black = ColorRect.new()
	_black.name = "DeathFade"
	_black.color = Color(0.005, 0.012, 0.025, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_black)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.hide()
	_results = CenterContainer.new()
	_results.name = "Results"
	_ui.add_child(_results)
	_results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.06, 0.09, 0.94)
	style.set_corner_radius_all(20)
	style.content_margin_left = 60
	style.content_margin_right = 60
	style.content_margin_top = 45
	style.content_margin_bottom = 45
	panel.add_theme_stylebox_override("panel", style)
	_results.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	panel.add_child(box)
	_stats = Label.new()
	_stats.name = "Stats"
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.add_theme_font_size_override("font_size", 26)
	box.add_child(_stats)
	_restart = Button.new()
	_restart.name = "Restart"
	_restart.text = "再玩一次"
	_restart.custom_minimum_size = Vector2(260, 52)
	_restart.pressed.connect(restart_run)
	box.add_child(_restart)
	_results.hide()
