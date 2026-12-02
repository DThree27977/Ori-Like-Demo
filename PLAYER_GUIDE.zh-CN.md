# 独立光灵玩家 · Godot 4.3+

已接入当前 `scenes/forest.tscn`。打开原项目按 **F5** 即可体验，不需要重新导入项目，也不需要另装插件。`scenes/player.tscn` 是独立玩家预制体，双击可编辑；单独 F6 运行它没有地形，测试时请使用完整森林关卡。

`player.tscn` 只依赖 `scripts/player.gd` 和 `scripts/camera_2d.gd`，所有视觉纹理、材质、碰撞形状与粒子资源都内嵌在场景里。三个文件保持相同目录即可复制到另一个 Godot 4.3+ 项目。

## 1. 节点树

```text
Player (CharacterBody2D)                        [player.gd]
├── CollisionShape2D                          CapsuleShape2D，半径9 / 高30
├── Visual (Node2D)                           position=(0,15)，脚底形变支点
│   └── Facing (Node2D)                       只在此处翻转朝向
│       ├── Aura (Sprite2D)                   径向 GradientTexture2D
│       ├── EarLeft (Polygon2D)
│       ├── EarRight (Polygon2D)
│       ├── Body (Polygon2D)
│       ├── EyeLeft (Polygon2D)
│       └── EyeRight (Polygon2D)
├── PointLight2D                              柔和青白局部照明
├── Trail (Line2D)                            世界坐标拖尾
├── Effects (Node2D)                          世界坐标特效容器
│   ├── [运行时] Visual 副本…                  冲刺 / 弹射残影
│   └── [运行时] Line2D…                      二段跳 / 弹射扩散光环
├── LandingDust (GPUParticles2D)              One Shot 落地扬尘
├── WallLeft (RayCast2D)                      终点=(-14,0)
├── WallRight (RayCast2D)                     终点=(14,0)
├── BashAim (Node2D)                          瞄准时显示
│   ├── Shaft (Line2D)
│   ├── Head (Polygon2D)
│   └── TargetRing (Line2D)                   跟随被选中的光球
└── Camera2D                                 [camera_2d.gd]
```

脚本中 `$Visual`、`$WallLeft` 等节点路径与本场景一致。手工搭建时保持名称和层级，否则需要同步修改脚本。完整、可复制的 `.tscn` 内容也放在 `玩家完整源码.md` 中。

## 2. 操作与 Input Map

| Action | 当前键位 | 功能 |
|---|---|---|
| `move_left` | A / 左箭头 | 左移、瞄准左 |
| `move_right` | D / 右箭头 | 右移、瞄准右 |
| `jump` | Space / W / 上箭头 | 起跳、二段跳；松键缩短跳跃 |
| `dash` | Shift / K | 冲刺，空中一次 |
| `bash` | E / J | 靠近光球后按住瞄准，松开弹射 |
| `aim_up` | W / 上箭头 | 冲刺 / Bash 向上 |
| `aim_down` | S / 下箭头 | 冲刺 / Bash 向下 |
| `ui_cancel` | Escape，Godot 内置动作 | 取消 Bash |

动作 Deadzone=0.2。方向键可以组合出斜向；冲刺未输入方向时朝面向方向。保留了之前 W/上箭头的跳跃绑定，瞄准状态会忽略跳跃请求。推荐用 Space 跳跃，WASD 瞄准；如果想完全分离跳跃和向上瞄准，在 Input Map 删除 jump 的 W/上箭头绑定即可。

R 重生，G 对比 Glow，F1 隐藏操作提示。R 是调试按键，由 `allow_debug_respawn` 控制；G/F1 仍由森林脚本处理。

## 3. 推荐物理参数（均在 Player Inspector 暴露）

| 分组 | 参数 | 默认值 |
|---|---|---|
| Run | Run Speed | 310 px/s |
| Run | Ground Acceleration / Deceleration | 2100 / 2600 px/s² |
| Run | Air Acceleration / Deceleration | 1300 / 650 px/s² |
| Jump | Gravity | 1450 px/s² |
| Jump | Fall Gravity Multiplier | 1.25 |
| Jump | Terminal Fall Speed | 900 px/s |
| Jump | Jump Speed / Double Jump Speed | 530 / 495 px/s |
| Jump | Jump Release Multiplier | 0.45 |
| Jump | Coyote Time / Jump Buffer Time | 0.12 / 0.14 秒 |
| Jump | Extra Air Jumps | 1，即地面起跳后再跳一次 |
| Wall | Wall Slide Speed | 85 px/s |
| Wall | Wall Jump Horizontal / Vertical Speed | 390 / 515 px/s |
| Wall | Wall Jump Control Lock | 0.16 秒 |
| Wall | Wall Slide Requires Input | On，需要按向墙壁 |
| Wall | Wall Jump Refills Air Jump | On，蹬墙后可二段跳 |
| Dash | Dash Speed / Duration | 880 px/s / 0.16 秒 |
| Dash | Dash Cooldown / Exit Speed | 0.22 秒 / 370 px/s |
| Dash | Eight Direction Dash | On |
| Bash | Bash Radius | 135 px |
| Bash | Bash Time Scale | **0.08** |
| Bash | Bash Speed / Launch Duration | 1120 px/s / 0.19 秒 |
| Bash | Bash Momentum Grace | 0.24 秒 |
| Bash | Momentum Control Multiplier | 0.25 |
| Bash | Bash Target Impulse | 850 px/s，传给目标的反向速度向量 |
| Bash | Bash Max Aim Real Seconds | 0，默认不限制按住时长 |
| Bash | Bash Requires Line Of Sight | On，首次选取不能穿过实体墙 |
| Bash | Bash Obstacle Mask | Layer 1 |
| Respawn | Death Y | 1150 |

Collider、RayCast2D、粒子等内置节点自己的尺寸/参数也可在 Inspector 调整。碰撞层：Player Layer=2、Mask=1；平台 Layer=1。`floor_snap_length=4`，碰撞胶囊始终不缩放。

普通跳跃优先级为：地面/土狼跳 → 蹬墙跳 → 二段跳。土狼跳不会吃掉二段跳；第三次空中跳跃被拒绝。二段跳已经用完时，落地前按 jump 可触发跳跃缓冲。若尚有二段跳，空中按 jump 会立即使用它。

空中冲刺一次，落地恢复；蹬墙跳默认恢复二段跳，不恢复冲刺。Bash 发射恢复二段跳和冲刺，并清空冲刺冷却。冲刺与弹射的短暂飞行段不受普通移动加速度覆盖；弹射段结束后还有可调的惯性过渡，避免速度瞬间归零。高速运动仍通过 `move_and_slide()` 处理碰撞，没有直接用位置加法穿越墙壁。

## 4. 视觉与特效

- Visual.Modulate 在 `_ready()` 中设为 `(1.7,1.7,1.7,1)`；材质为 Unshaded，身体保持青白色并参与 HDR Glow。项目继续使用 Forward+、HDR 2D 与已有的 WorldEnvironment。
- PointLight2D 的 Energy=0.7、Texture Scale=5，真正照亮邻近岩石。Glow 只负责光晕，不能替代这盏灯。
- 拉伸和压扁用 `create_tween()` 修改 Visual.scale；恢复前会 kill 上一次形变 Tween，避免连续跳跃时多个 Tween 争夺 scale。Visual 的原点在脚底，压扁时不会把碰撞胶囊压进地面。
- Facing 单独翻转左右，避免把物理根节点或 Camera2D 翻转。
- Trail 每约 0.012 秒记录一次世界位置，保留 0.24 秒/最多 28 点。Curve2D 切线和平滑采样生成 Line2D 点列，Width Curve 从尾部0渐变到头部1，Gradient 从透明蓝过渡到青白亮色。
- Trail 与 Effects 在 `_ready()` 设置 `top_level=true` 和单位世界变换。相机或玩家移动不会让拖尾重复偏移，残影也不会随玩家一起飞走。
- 二段跳和弹射会生成 Line2D 环，0.32 秒内从半径12扩大到48并淡出；结束自动释放。
- 残影仅复制 Visual，不复制碰撞、相机、玩家脚本。默认每0.035秒生成一次，0.22秒淡出并释放。
- LandingDust 使用18个 GPUParticles2D 粒子，Lifetime=0.5、One Shot=On、Explosiveness=1、Local Coords=Off。只有落地速度超过160才触发，静止在地面不会不断喷粒子。

这些颜色、时间、数量与宽度分别位于 Player 的 Visual 分组或对应内置资源 Inspector。**不要缩放 Player 根节点来做形变。**

## 5. Bash 目标与时间控制

森林里已放置六个 `bash_orb.tscn` 实例，根节点属于 `bashable` 分组。初始位置右上方就有一个光球，可以原地按住 E 测试。第三个平台上方有石柱可测试贴墙与蹬墙。

最小 Bash 目标只需要一个位于世界画布中的 Node2D，并在 Node → Groups 中加入 `bashable`。不要求 Area2D、碰撞体或额外脚本。玩家会寻找135像素内最近且无遮挡的目标。

进入瞄准时先记住原来的 Engine.time_scale，再设为0.08；角色暂停位移，世界以慢速运行。移动鼠标会切换鼠标瞄准，按下方向键会切换键盘瞄准。键盘松开方向键后保留最后瞄准方向；鼠标指向主角中心时也保留上一次有效方向。

瞄准箭头使用世界鼠标坐标，所以 Camera2D 滚动与画面缩放不需要另乘一个分辨率比例。相机和瞄准指示的脉冲使用 `Time.get_ticks_usec()` 计算真实时间，避免慢动作下反馈拖沓。游戏位移与普通特效仍按游戏时间运行。

松开 bash 时朝箭头方向弹射，并恢复保存的时间倍率。取消、目标被删除/移出分组/超出范围、角色重生、窗口失焦、SceneTree 暂停及角色退出场景，也会恢复时间倍率。代码不会把恢复值硬写成1，因此进入 Bash 前若世界是0.5倍速，退出后仍回到0.5。

`Engine.time_scale` 是全局设置，本控制器以一个静态拥有者避免两个玩家同时覆盖同一轮 Bash。其他系统需要中止瞄准时可调用 `player.cancel_bash()`。

目标可选实现如下接口，接收反方向的速度向量；提供的静态光球只做一次闪光动画：

```gdscript
func on_bashed(opposite_impulse: Vector2) -> void:
    # 若目标也是 CharacterBody2D，可用 velocity = opposite_impulse。
    # 若目标是 RigidBody2D，应按质量/手感把速度向量换成合适的冲量。
    pass
```

玩家还提供 `jumped(kind)`、`landed(impact_speed)`、`bashed(target,direction)` 信号，方便后续连接音效、战斗和关卡事件。

## 6. Camera2D

`camera_2d.gd` 直接挂在 Player/Camera2D。节点虽然是主角子节点，运行时会设为 Top Level，并自行在世界坐标平滑跟随；内置 Position Smoothing 关闭，避免双重平滑导致明显拖迟。

| 参数 | 默认值 |
|---|---|
| Framing Offset | (100,-70) |
| Horizontal / Vertical Response | 8 / 5，越高越紧跟 |
| Vertical Dead Zone | 45 px |
| Look Ahead Distance | (115,30) |
| Reference Speed | 310 px/s |
| Look Ahead Response | 5 |
| Trauma Decay | 1.6 / 秒 |
| Shake Pixels | (9,6) |
| Shake Rotation | 0.008 弧度 |
| Shake Frequency | 18 |
| Use World Bounds | 独立预制体默认 Off |

森林脚本在 `_ready()` 中启用关卡边界并把 framing_offset 设为(150,-170)，以保留森林构图。改变当前关卡构图时修改 Forest 根节点的 Camera World Bounds / Camera Framing；复用玩家到其他关卡则可直接设置相机自己的 Inspector 参数。

调用方式：

```gdscript
$Player/Camera2D.add_trauma(0.18) # 叠加到现有震动，最终限制在0…1。
$Player/Camera2D.snap_to_target() # 传送/重生后立即对齐。
```

震动强度使用 trauma²，FastNoiseLite 生成连续位移/旋转，随真实时间衰减；不会永久改变跟随中心。默认冲刺加0.18，弹射加0.32，保持细微震感。

## 7. 完整代码与验证

`玩家完整源码.md` 完整收录 player.gd、camera_2d.gd、player.tscn、bash_orb.gd 和 bash_orb.tscn，无省略段落。直接复制原文件也可以。

测试命令：

```powershell
godot --headless --path . --script res://tools/verify_player.gd
godot --path . --script res://tools/capture_player.gd
```

第一条运行实际 Godot 物理与输入测试，最后输出 `PLAYER_TESTS_COMPLETE: failures=0`。第二条使用 GPU 渲染森林、Bash 箭头和冲刺残影，输出实际截图。

测试使用真实 InputEventKey，而不是 InputEventAction，以避开 Godot 4.3 的合成动作互相释放问题；不影响正常键盘操作。官方记录：[Godot #95716](https://github.com/godotengine/godot/issues/95716)。

相关官方接口说明：[CharacterBody2D](https://docs.godotengine.org/en/4.3/classes/class_characterbody2d.html)、[Engine.time_scale](https://docs.godotengine.org/en/4.3/classes/class_engine.html#class-engine-property-time-scale)、[Camera2D](https://docs.godotengine.org/en/4.3/classes/class_camera2d.html)。
