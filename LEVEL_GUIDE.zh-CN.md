# 微光之森：模块化机关与三段式关卡

这版已经接入实际工程，F5 进入 scenes/modular_level.tscn。六种机关是独立 PackedScene，拖进场景、移动位置、修改根节点 Inspector 参数即可复用。原 scenes/forest.tscn 保留作为氛围展示；新关卡复用其程序化森林背景，没有外部图片。

## 先理解统一接口

项目设置 → Autoload 已添加 GameManager（scripts/game_manager.gd）；AudioManager 保留上一版。

- 世界碰撞层 1；玩家层 2、Mask 1；触发 Area2D 的 Layer 0、Mask 2。
- 玩家加入 player 组；灯笼花加入 bashable 组。信号在 _ready() 连接，无需重复在编辑器手连。
- 所有碰撞形状保持不变，压扁/抖动仅作用于 Visual 子节点。
- 根节点不要非均匀缩放；改变尺寸请编辑碰撞 Shape 和视觉节点。
- 蘑菇/碎裂平台用玩家 move_and_slide() 返回的顶面碰撞触发，法线 y < -0.65；从侧面擦过不会触发。
- 地形的碰撞启停用 set_deferred，避免在物理回调内立即修改碰撞。
- 玩家 Capsule 高 30，存档 Marker2D 放在地面上方 24 像素；周围须留出至少 24×40 的安全空间。

## 1. bash_orb.tscn：灵光灯笼花

```text
BashOrb (Node2D) [bash_orb.gd, group: bashable]
├── Visual (Node2D)
│   ├── Halo (Sprite2D / radial GradientTexture2D)
│   ├── Flower (Polygon2D)
│   ├── Core (Sprite2D / radial GradientTexture2D)
│   └── Orbit (Line2D)
├── Light (PointLight2D)
└── Burst (GPUParticles2D)
```

Float Height=8，Float Speed=1.4。悬浮移动根节点，所以目标位置与外观一致。Bash 调用 on_bashed(opposite_impulse)，发射金色粒子，视觉从 (1.5, 0.65) 用 Elastic 恢复到 (1, 1)。固定灯笼花忽略反向冲量；以后可给可推动目标单独实现该接口。

不要给灯笼花添加实体阻挡碰撞，否则会挡住弹射路径。目标寻找由玩家的 bash_radius=135 和视线遮挡判断负责。

## 2. bounce_mushroom.tscn：发光弹跳蘑菇

```text
BounceMushroom (StaticBody2D) [bounce_mushroom.gd]
├── CollisionShape2D (Rectangle 86×14, position 0,-27)
├── Visual (Node2D)
│   ├── Stem (Polygon2D)
│   ├── Cap (Polygon2D)
│   ├── Rim (Line2D)
│   └── Halo (Sprite2D)
├── Light (PointLight2D)
└── Spores (GPUParticles2D)
```

Bounce Speed=850，Retrigger Delay=0.18。根节点放在蘑菇脚下地面；帽盖实体顶面比根节点高 34 像素。玩家下降踩中才弹飞，立即刷新冲刺和二段跳。弹飞不受“松开跳跃键削减高度”影响。实现选择即时弹飞配合压缩回弹动画，避免等待动画给操作带来延迟。

以 gravity=1450 估算，自然上升高度约 249 px；还可叠二段跳。初次教学应在蘑菇下方保留安全地面。

## 3. spirit_shard.tscn：光之碎片

```text
SpiritShard (Area2D) [spirit_shard.gd]
├── CollisionShape2D (Rectangle 26×34)
├── Visual (Node2D)
│   ├── Crystal (Polygon2D)
│   └── Halo (Sprite2D)
├── Light (PointLight2D)
└── Burst (GPUParticles2D)
```

Magnet Radius=100，Magnet Response=3，Collect Radius=20。吸附前做世界层射线检测，避免隔墙吸走隐藏奖励。Shard Id 默认空，自动使用节点完整路径；复制场景实例时无需改 ID。若手动填 ID，必须保证不同碎片的 ID 唯一。

拾取使用本地 _taken 与全局 ID 双重防重入；只计一次，隐藏晶体后保留节点 1.2 秒让粒子播完。死亡不清空收集状态；重玩清空。每颗注册进分母，总数随编辑器实例数量变化，示例关卡共 15 颗。

## 4. spirit_shrine.tscn：灵泉存档点

```text
SpiritShrine (Area2D) [spirit_shrine.gd]
├── CollisionShape2D (Rectangle 96×90, position 0,-35)
├── Visual (Node2D)
│   ├── Basin (Polygon2D)
│   ├── Water (Line2D)
│   └── Spring (Sprite2D)
├── Beam (Polygon2D)
├── Light (PointLight2D)
├── Burst (GPUParticles2D)
└── Respawn (Marker2D, position 0,-24)
```

Activation Seconds=0.8；未激活 Visual 调制较暗、Light Energy=0.25；激活后 Light Energy=1.8，光柱展开、恢复空中能力，并把 Respawn.global_position 写入 GameManager。重新经过旧灵泉仍会把它设为当前重生点，但不重复播放首次点亮动画。

当前主角没有生命值系统，所以“治愈”表现为光柱和能力恢复。以后可在 player.restore_at_shrine() 内加 health=max_health。此版存档点是本次运行的内存检查点，不是退出游戏后仍保留的磁盘存档。

## 5. crumbling_platform.tscn：灵光碎裂平台

```text
CrumblingPlatform (StaticBody2D) [crumbling_platform.gd]
├── CollisionShape2D (Rectangle 128×20, position 0,10)
├── Visual (Node2D)
│   ├── Stone (Polygon2D)
│   ├── Moss (Line2D)
│   └── Crack (Line2D)
└── Burst (GPUParticles2D)
```

Crumble Delay=0.8，Absent Seconds=3.0，Reform Seconds=0.4。根节点 y 即平台顶面。四个状态：SOLID → WARNING → ABSENT → REFORM → SOLID。重复踩踏不重置倒计时；走开也不会取消已经开始的碎裂。

消失后等待 3 秒，再用 0.4 秒凝聚。玩家还在实体区域内时延迟恢复碰撞，防止重生的平台把人夹住。平台时间使用游戏时间，会随 Bash 一起放慢，这是关卡节奏的一部分。

## 6. ancient_tree.tscn：终点远古灵树

```text
AncientTree (Area2D) [ancient_tree.gd]
├── CollisionShape2D (Rectangle 130×130, position 0,-45)
├── Trunk (Line2D)
├── Branch0…6 (Line2D)
├── Crown (Node2D)
│   ├── Canopy0…8 (Sprite2D)
│   └── Leaves0…8 (Polygon2D)
├── Light (PointLight2D)
└── Celebration (CanvasLayer, layer=60)
    ├── Wave (ColorRect, full rect, finish_wave.gdshader)
    └── Petals (GPUParticles2D, 180 particles)
```

Celebration Seconds=2.8。到达后只结算一次，锁定操作、取消 Bash、停止计时；树冠逐渐点亮，光波从树冠屏幕位置向外扩散。Shader 使用宽高比修正圆形，粒子使用 CanvasLayer 的屏幕坐标覆盖画面。光波结束后 GameManager 用 0.8 秒淡入结算面板，显示用时、收集数/总数、死亡数、再玩一次。

远古树根节点放在安全地面；进入触发区会立即停止移动，所以触发区不要伸到悬崖外。庆祝结束仍保留树冠的亮起状态。

## GameManager 与玩家接入

```text
GameManager (Node, Autoload, PROCESS_MODE_ALWAYS)
└── RunUI (CanvasLayer, layer=100, runtime generated)
    ├── HUD (Label)
    ├── DeathFade (ColorRect, full rect)
    └── Results (CenterContainer, full rect)
        └── PanelContainer
            └── VBoxContainer
                ├── Stats (Label)
                └── Restart (Button)
```

管理器用真实时钟计算用时：Bash 不减慢计时，暂停不计时，死亡过渡时间计入通关时间。死亡 fade-out 0.35 秒 → 安全位置 respawn() → fade-in 0.35 秒。重复死亡请求被忽略，过渡中锁定输入。R 键也走死亡流程，作为测试回档入口。

“再玩一次”先清空统计、检查点、收集 ID，再 reload_current_scene()，所以碎片、平台、灵泉、远古树都重置。此管理器针对一张关卡场景的一局；跨多张关卡保存需要额外设计关卡 ID 与磁盘存档。

玩家已经实际接入，迁移到别的玩家脚本时需要：

```gdscript
# _ready():
add_to_group("player")
get_node("/root/GameManager").register_player(self)

# _physics_process() 开头：
if controls_locked:
    return
if global_position.y > death_y:
    get_node("/root/GameManager").request_death(self)
    return

# move_and_slide() 前保存 impact_speed=velocity.y；处理落地后检查顶面：
for index in range(get_slide_collision_count()):
    var hit := get_slide_collision(index)
    var surface := hit.get_collider()
    if hit.get_normal().y < -0.65 and surface.has_method("on_player_stood"):
        if surface.on_player_stood(self, impact_speed):
            return # 蘑菇已接管速度，不再执行普通落地缓冲跳。
```

还需复制本工程 player.gd 末尾的 set_controls_locked、bounce、restore_at_shrine 方法；GameManager 使用 player.spawn_point 与 player.respawn() 完成回档。锁定输入时务必 cancel_bash() 恢复时间，不应无条件改 Engine.time_scale=1，避免破坏其他系统拥有的时间倍率。

## 三段式关卡布局草图

屏幕坐标 y 越小位置越高；`○` 灯笼花、`M` 蘑菇、`S` 灵泉、`C` 碎裂平台、`✦` 碎片、`T` 终点。

```text
                         微光林地                   沉没遗迹                     星辉树冠
                          x 0~1050                 x 1050~2160                  x 2160~3480

y=170                                                                                   ✦
y=230                                                                              ○            T
y=300                                                                        ○   ________✦______
y=360                 ✦○                                                ____✦_
y=420                                                            ○    ✦
y=490                           ✦____                 ○        __S____
y=530                                      ○                 M
y=600      出生 S  ✦ ✦ M         \      C✦   C    C     ________
y=620      ______________          \   /               /
y=690                               _S__             /
y=835                                             ✦ ✦
y=880                                            ___M__  ← 下层隐藏路线，蘑菇返回主路

           安全试用→一次小考          预告→连续应用→下层探索            上升→短暂停留→庆祝
```

示例场景内的具体坐标：

| 片段 | 平台顶面/跨度 | 关键机关 | 设计目的 |
|---|---|---|---|
| 起点 | x=0…720, y=620 | S(280,620)、M(620,620)、○(700,395) | 安全地面先学蘑菇，再看见高处灯笼 |
| 林地出口 | x=780…1040, y=515 | 高处碎片(700,340) | 可选奖励鼓励弹跳后 Bash；普通路线也能通过 |
| 遗迹入口 | x=1050…1350, y=690 | S(1170,690)、○(1400,530) | 下落后停顿，先存档再挑战 |
| 碎裂桥 | 中心 x=1450/1625/1800，y=650/625/600 | 三块 C，○(1630,470)、○(1860,485) | 每块宽128；间隙47，0.8秒足够跑跳，不做盲跳 |
| 隐藏下层 | x=1560…1770, y=880 | ✦(1630,835)、✦(1730,835)、M(1680,880) | 从桥边能见奖励，跌落后有探索与返回机会 |
| 遗迹出口 | x=1900…2160, y=660 | M(2080,660) | 用弹跳把横向节奏变成爬升 |
| 树冠第一层 | x=2220…2440, y=490 | S(2320,490)、○(2200,420) | 最后检查点，给玩家看见上方目标 |
| 树冠第二层 | x=2570…2770, y=360 | ○(2500,325)、✦(2650,310) | 组合二段跳、冲刺、Bash |
| 终点圣所 | x=2880…3480, y=300 | ○(2810,230)、T(3260,300) | 收窄操作压力，留宽地面欣赏结算 |

普通跳理论上升约97px，二段跳可延伸；蘑菇约249px。单次冲刺主要位移约141px，Bash 起始爆发约213px并保留惯性。平台间隙与灯笼间距据此安排，但这只是参数估算：实际连跳路线仍建议试玩调整，尚未做完整人类通关与难度评估。

摆放原则：每次引入新机关先给安全地面；挑战前布灵泉；隐藏路线应先可见再可达，出口返回主路；三连操作后安排宽平台；终点前不要再塞碎裂平台抢走庆祝节奏。

## 验证与文件

Godot 4.3 实测：19 项机关闭环测试通过，30 项玩家测试通过；Forward+ 在实际 GPU 上渲染了林地、遗迹、通关光波和结算面板。测试没有使用传送完成“全关卡通关可达性”的证明，渲染截图通过定位相机获取。引擎部分 headless 退出仍报告 ObjectDB 泄漏警告，功能测试无脚本错误。

tools/build_modules.gd 是离线场景生成器，不需要运行它才能使用交付场景。重新运行会覆盖这些 .tscn 的编辑器修改，修改场景后不要随手重新烘焙。

官方 API 参考：
- https://docs.godotengine.org/en/4.3/classes/class_area2d.html
- https://docs.godotengine.org/en/4.3/classes/class_tween.html

下面附七份完整脚本与 Shader，均与工程实际文件一致。


## scripts/bash_orb.gd

```gdscript
extends Node2D
@export var float_height: float = 8.0
@export var float_speed: float = 1.4
var _home := Vector2.ZERO
var _clock: float = 0.0
var _tween: Tween
func _ready() -> void:
	add_to_group("bashable")
	_home = position
func _physics_process(delta: float) -> void:
	_clock += delta
	position = _home + Vector2(0, sin(_clock * float_speed) * float_height)
	$Visual/Orbit.rotation = _clock * 0.3
func on_bashed(_opposite_impulse: Vector2) -> void:
	$Burst.restart()
	$Burst.emitting = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	$Visual.scale = Vector2(1.5, 0.65)
	_tween = create_tween()
	_tween.tween_property($Visual, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

```

## scripts/bounce_mushroom.gd

```gdscript
extends StaticBody2D
@export var bounce_speed: float = 850.0
@export var retrigger_delay: float = 0.18
var _cooldown: float = 0.0
var _tween: Tween
func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
func on_player_stood(actor: CharacterBody2D, impact_speed: float) -> bool:
	if _cooldown > 0.0 or impact_speed < 0.0 or not actor.has_method("bounce"):
		return false
	_cooldown = retrigger_delay
	actor.bounce(bounce_speed)
	$Spores.restart()
	$Spores.emitting = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	$Visual.scale = Vector2(1.3, 0.58)
	_tween = create_tween()
	_tween.tween_property($Visual, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	get_node("/root/AudioManager").play_jump(true)
	return true

```

## scripts/spirit_shard.gd

```gdscript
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

```

## scripts/spirit_shrine.gd

```gdscript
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

```

## scripts/crumbling_platform.gd

```gdscript
extends StaticBody2D
enum Phase { SOLID, WARNING, ABSENT, REFORM }
@export var crumble_delay: float = 0.8
@export var absent_seconds: float = 3.0
@export var reform_seconds: float = 0.4
var phase: Phase = Phase.SOLID
var _clock: float = 0.0
func on_player_stood(_actor: CharacterBody2D, _impact_speed: float) -> bool:
	if phase == Phase.SOLID:
		phase = Phase.WARNING
		_clock = 0.0
	return false
func _physics_process(delta: float) -> void:
	_clock += delta
	match phase:
		Phase.WARNING:
			$Visual.position.x = sin(_clock * 70.0) * 2.0
			var glow := 1.0 + _clock / maxf(crumble_delay, 0.01)
			$Visual.modulate = Color(glow, glow, glow)
			if _clock >= crumble_delay:
				phase = Phase.ABSENT
				_clock = 0.0
				$CollisionShape2D.set_deferred("disabled", true)
				$Visual.hide()
				$Burst.restart()
				$Burst.emitting = true
		Phase.ABSENT:
			if _clock >= absent_seconds:
				phase = Phase.REFORM
				_clock = 0.0
				$Visual.position = Vector2.ZERO
				$Visual.modulate = Color(1, 1, 1, 0)
				$Visual.show()
		Phase.REFORM:
			$Visual.modulate.a = minf(_clock / maxf(reform_seconds, 0.01), 1.0)
			if _clock >= reform_seconds and not _occupied():
				$CollisionShape2D.set_deferred("disabled", false)
				phase = Phase.SOLID
				_clock = 0.0
func _occupied() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = $CollisionShape2D.shape
	query.transform = $CollisionShape2D.global_transform
	query.collision_mask = 2
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

```

## scripts/ancient_tree.gd

```gdscript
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

```

## scripts/game_manager.gd

```gdscript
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

```

## shaders/finish_wave.gdshader

```glsl
shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 origin = vec2(0.5);
uniform float aspect = 1.77778;
void fragment() {
	vec2 p = (UV - origin) * vec2(aspect, 1.0);
	float radius = progress * 3.0;
	float ring = exp(-pow((length(p) - radius) / 0.075, 2.0));
	float veil = (1.0 - smoothstep(0.0, radius + 0.01, length(p))) * 0.14;
	float fade = smoothstep(0.0, 0.08, progress) * (1.0 - smoothstep(0.65, 1.0, progress));
	COLOR = vec4(vec3(0.65, 1.0, 0.84) * 1.6, (ring * 0.65 + veil) * fade);
}

```
