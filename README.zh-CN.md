# 微光之森 · Godot 4.3+ 零外部图像素材项目

已更新第二阶段：独立光灵、完整跳跃能力、Dash、Bash 与相机已接入。玩家相关节点和最新参数请阅读 `PLAYER_GUIDE.zh-CN.md`；完整玩家文件集中在 `玩家完整源码.md`。

这是一个可以直接打开的 2D 森林氛围项目：幽蓝夜色、分层古树、青绿苔藓、摇曳草叶、薄雾、斜向光束与金色萤火虫。图像全部来自 Polygon2D、Line2D、内置渐变、GPUParticles2D 和 CanvasItem Shader。字体使用 Godot 默认字体。

项目已包含生成后的场景，**导入 project.godot，按 F6 预览 forest.tscn 或按 F5 运行即可**。首次运行要等待 Shader 编译。无需先运行生成器，也无需下载美术素材。

项目包括环境搭建和完整的独立玩家控制器。光束是 2D 程序化丁达尔近似，不是 3D 体积雾，不会自动计算树木遮挡。

## 1. 文件与使用方式

| 文件 | 用途 |
|---|---|
| `project.godot` | 输入、分辨率、HDR 2D、渲染配置 |
| `scenes/forest.tscn` | 已生成、可直接编辑的完整森林 |
| `scenes/moss_platform.tscn` | 可复用的静态碰撞平台，直接拖入关卡 |
| `scripts/forest.gd` | 关卡相机边界、G 切换 Glow、F1 切换 UI |
| `scripts/player.gd` | 移动、二段跳、蹬墙、Dash、Bash、特效与重生 |
| `scripts/camera_2d.gd` | 移动前瞻、平滑跟随和 trauma 震屏 |
| `scenes/player.tscn` | 独立光灵玩家 |
| `scenes/bash_orb.tscn` | 可弹射光球 |
| `scripts/forest_builder.gd` | 完整程序化造景源码，所有具体数值都在这里 |
| `shaders/*.gdshader` | 完整独立 Shader，可复制到其他项目 |
| `SCENE_TREE.txt` | 展开所有平台实例、每一棵树枝和每一片草叶的完整节点树 |
| `完整源码.md` | 集中列出全部 GDScript、Shader 和项目配置，方便一次复制 |
| `tools/bake.gd` | 离线生成场景，不在游戏运行时调用 |
| `tools/verify.gd` | Godot 引擎内验证脚本 |

A/D 或左右箭头移动；Space/W/上箭头跳跃；R 返回起点；G 对比 Glow；F1 隐藏文字。

生成器使用固定随机种子 `831406`。生成后的节点都已设置 owner 并保存，不依赖运行时生成才能看到效果。编辑已保存的 `.tscn` 即可调整关卡；**再次运行 bake 会覆盖这两份生成场景和 Input Map**，手改后应先另存场景。

## 2. Project Settings 与输入

| Inspector / Project Settings 路径 | 数值 |
|---|---|
| Rendering Method | **Forward+** |
| Display → Window → Size → Viewport Width / Height | **1280 / 720** |
| Window Width / Height Override | 1280 / 720 |
| Display → Window → Stretch → Mode | `canvas_items` |
| Stretch → Aspect | `expand` |
| Rendering → Viewport → HDR 2D | **On，修改后重启编辑器** |
| Rendering → Anti Aliasing → Quality → MSAA 2D | 4× |
| Rendering → Environment → Defaults → Default Clear Color | `(0.008, 0.018, 0.042, 1)` |
| Physics → Common → Physics Ticks Per Second | 60 |
| Physics → 2D → Default Gravity | 1200 |

`canvas_items` 适合这类平滑矢量场景，高分辨率窗口下继续按窗口精度绘制。`expand` 在宽高比变化时显示更多世界；需要锁定 16:9 构图时改用 `keep`，允许黑边。演示地图有限长，极端超宽屏需要扩展背景覆盖范围。

在 Input Map 中按物理键位配置，所有动作 Deadzone 为 `0.2`：

| Action | 键位 | 当前用途 |
|---|---|---|
| `move_left` | A、Left | 左移 |
| `move_right` | D、Right | 右移 |
| `jump` | Space、W、Up | 跳跃；提前松键缩短跳跃 |
| `dash` | Shift、K | 冲刺 |
| `bash` | E、J | 按住瞄准、松开弹射 |
| `aim_up` | W、Up | 向上瞄准 |
| `aim_down` | S、Down | 向下瞄准 |

Godot 4.3 的 HDR 2D 可用于 Forward+ / Mobile；本项目按 Forward+ 调校。不要切到 Compatibility 后期待完全相同的 HDR 泛光链路。官方说明：[2D Glow](https://docs.godotengine.org/en/4.3/tutorials/3d/environment_and_post_processing.html#using-glow-in-2d)。

## 3. Scene Tree

下列树列出完整结构，重复的程序化绘制节点按范围合并；`SCENE_TREE.txt` 提供无省略版本和实际名称。

```text
Forest (Node2D) [forest.gd]
├── WorldEnvironment
├── CanvasModulate
├── SkyCanvas (CanvasLayer, layer=-10)
│   └── SkyGradient (TextureRect + GradientTexture2D)
├── Stars (Parallax2D, z=-100)
│   ├── Star000…Star089 (Sprite2D + radial GradientTexture2D)
│   ├── MoonHaze (Sprite2D)
│   ├── MoonHalo (Sprite2D)
│   └── MoonCore (Sprite2D)
├── FarForest (Parallax2D, z=-80)
│   ├── Branch… (Line2D，17 组递归远树)
│   └── DistanceMist (ColorRect + mist.gdshader)
├── AncientTree (Parallax2D, z=-60)
│   ├── TreeAura (Sprite2D)
│   ├── Branch… (Line2D)
│   ├── LuminousVein… (Line2D + emission.gdshader)
│   ├── CanopyLeaf… (Polygon2D)
│   ├── LeafLight… (Sprite2D)
│   └── AncientRoot… (Line2D)
├── MidVines (Parallax2D, z=-35)
│   ├── Vine00…Vine21 (Line2D)
│   ├── VineLeaf… (Polygon2D)
│   └── VineDew… (Sprite2D)
├── GodRays (ColorRect, z=-20) [god_rays.gdshader]
├── Terrain (Node2D, z=0)
│   └── Platform00…Platform05 (moss_platform.tscn 实例)
├── AirLife (Node2D, z=5)
│   ├── Fireflies (GPUParticles2D)
│   └── Spores (GPUParticles2D)
├── Foreground (Parallax2D, z=20)
│   ├── NearBank (Polygon2D)
│   ├── Blade000…Blade159 (Polygon2D + 暗色草材质)
│   └── LeftFramingTrunk (Line2D)
├── LowMist (ColorRect, z=10) [mist.gdshader]
├── Player (player.tscn 实例；完整子树见 PLAYER_GUIDE.zh-CN.md)
│   └── Camera2D [camera_2d.gd]
├── BashTargets (Node2D)
│   ├── Orb00…Orb05 (bash_orb.tscn 实例)
│   └── WallJumpPillar (StaticBody2D + CollisionPolygon2D)
├── Finish (CanvasLayer, layer=1)
│   └── Vignette (ColorRect, Full Rect) [vignette.gdshader]
└── HUD (CanvasLayer, layer=2)
    ├── Title (Label)
    ├── Subtitle (Label)
    └── Controls (Label)

MossPlatform (StaticBody2D)
├── Rock (Polygon2D)
├── CollisionPolygon2D
├── EarthLip (Polygon2D)
├── RockFacetA (Polygon2D)
├── RockFacetB (Polygon2D)
├── MossSoftEdge (Line2D)
├── MossCore (Line2D)
├── Grass (Node2D)
│   └── Blade000…Blade063 (Polygon2D)
├── Ferns (Node2D)
│   ├── Stem… (Line2D，4 组)
│   └── Frond… (Polygon2D，40 片叶)
└── HangingRoots (Node2D)
    ├── Root0…Root8 (Line2D)
    └── Dew0、Dew3、Dew6 (Sprite2D)
```

`z_index` 控制同一画布的绘制顺序；CanvasLayer 的 `layer` 控制不同画布的顺序，两者不是同一个概念。背景与游戏主体参与环境后处理，layer 1 的暗角和 layer 2 的文字在后处理之后合成。

## 4. 核心光影：具体 Inspector 参数

选择 `WorldEnvironment`，新建 Environment：

| Environment 属性 | 值 |
|---|---|
| Background → Mode | Canvas |
| Background → Canvas Max Layer | 0 |
| Glow → Enabled | On |
| Glow → Blend Mode | Additive |
| Glow → Intensity | 0.8 |
| Glow → Strength | 1.0 |
| Glow → Bloom | **0.0** |
| Glow → HDR Threshold | **1.0** |
| Glow → HDR Scale | 2.0 |
| Glow → HDR Luminance Cap | 12.0，默认 |
| Glow → Normalized | Off |
| Glow → Levels 1…7 | `0, 0.35, 0.7, 0.55, 0.35, 0, 0` |
| Tonemap → Mode / Exposure | Filmic / 1.0 |

Levels 在 Inspector 中从 1 开始；代码 `set_glow_level(index, value)` 从 0 开始。例如 Inspector Level 3 对应代码 index 2。

这里需要的是超亮像素产生的 Glow，因此 `Bloom=0` 仍会发光。Bloom 调高会让低于阈值的区域也泛光，容易把夜色洗灰。相关属性见官方 [Environment](https://docs.godotengine.org/en/4.3/classes/class_environment.html)。

`CanvasModulate.color = Color(0.18, 0.32, 0.48, 1.0)`。它压暗普通受光岩石；角色附近的 PointLight2D 会重新照亮这些表面。

材质按用途分配：

| 对象 | Material | 原因 |
|---|---|---|
| Rock、RockFacetA/B | 无自定义材质 | 受 CanvasModulate 和 PointLight2D 影响 |
| 星点、树脉、苔藓、孢子、角色 | `emission.gdshader`，Energy 2.4 | `unshaded` 保留自发光，`blend_add` 柔和叠加 |
| 草叶 | `glowing_grass.gdshader` | 根部暗、尖端 HDR，自带风动 |
| 远树、树冠、藤蔓、蕨叶 | CanvasItemMaterial → Light Mode = Unshaded | 用预设暗色维持分层，避免被再次压黑 |
| 光束 / 薄雾 / 暗角 | 各自的 Shader，均 unshaded | 控制独立的透明度、色彩和层次 |

并非把任意一个颜色通道设成 `1.01` 就保证肉眼可见泛光：最终输出还受颜色空间、透明混合、阈值及发光面积影响。本项目在 Shader 中将线性 RGB 乘 Energy，并通过 G 键对照效果。`unshaded` 不会屏蔽节点自己的 `modulate`，别给发光节点的祖先额外设置很暗的 Modulate。

Shader 的可调颜色使用 `: source_color`，适配 HDR 2D 的线性工作空间。若自行增加颜色纹理采样器，也声明 `uniform sampler2D albedo : source_color;`。当前渐变只储存 0…1 的颜色，HDR 能量由 Shader 产生；若把大于 1 的颜色直接写进 Gradient，需打开 GradientTexture2D 的 Use HDR。

Glow 负责光晕，不会自动照亮附近岩石；真正的局部照明来自 Player/PointLight2D。其 Texture 为同款径向渐变，Texture Scale=5、Color=(0.24,0.8,0.95)、Energy=0.7、Shadow Enabled=Off。

## 5. 多层背景、镜头与渐变

| Parallax2D | Scroll Scale | Z Index |
|---|---|---|
| Stars | `(0.08, 0.04)` | -100 |
| FarForest | `(0.20, 0.10)` | -80 |
| AncientTree | `(0.38, 0.18)` | -60 |
| MidVines | `(0.68, 0.35)` | -35 |
| Foreground | `(1.18, 1.0)` | 20 |

全部 `Follow Viewport=On`、`Ignore Camera Scroll=Off`、`Repeat Size=(0,0)`、`Autoscroll=(0,0)`。这些背景直接位于世界画布，跟随 Camera2D。这里是一段有构图的有限长森林，不是无缝循环贴图；不要盲目开启 Repeat Size，否则树根会露出接缝。相机滚动比例的定义见 [Parallax2D 官方文档](https://docs.godotengine.org/en/4.3/classes/class_parallax2d.html)。

Camera2D 现位于 Player 子树，由独立 camera_2d.gd 平滑跟随并带方向前瞻。森林根节点配置世界边界和 Framing Offset；相机最新 Inspector 参数见 PLAYER_GUIDE.zh-CN.md。内置 Position Smoothing 关闭，避免与脚本的指数平滑叠加。

天空 TextureRect：Layout=Full Rect，Mouse Filter=Ignore，使用 GradientTexture2D；Width=16，Height=512，Fill=Linear，From=(0,0)，To=(0,1)，渐变色标：

| Offset | Color |
|---|---|
| 0.0 | `#030916` |
| 0.48 | `#11353e` |
| 1.0 | `#071c2e` |

星点、露珠、光晕与粒子共用程序化径向 GradientTexture2D：64×64，Fill=Radial，From=(0.5,0.5)，To=(1,0.5)。Offsets=`[0,0.18,0.5,1]`，Colors=`[(1,1,1,1),(1,1,1,0.8),(1,1,1,0.17),(1,1,1,0)]`。端点 RGB 保持白色而 Alpha=0，避免透明边缘出现黑边。

树枝使用带 Width Curve 的 Line2D，根部宽度到末端从 1 渐变至 0.03，Joint / Cap 均 Round，Antialiased=On。古树另外叠加极细的发光树脉，不把整棵树做成白色灯管。各个具体顶点由 `forest_builder.gd` 确定。

## 6. 光束、薄雾与暗角

`GodRays` 是世界空间 ColorRect，Position=(-500,-180)，Size=(3500,1050)，Z=-20，Mouse Filter=Ignore。挂载 god_rays.gdshader：

| Shader Parameter | 值 |
|---|---|
| Ray Color | `(0.42,0.90,0.79,1)` |
| Energy | 1.7 |
| Opacity | 0.13 |
| Slant | 0.38 |
| Speed | 0.018 |
| Density | 23 |

光束缓慢变化并向底部衰减，无需噪声贴图。若只照亮一个林间缺口，缩小 ColorRect 即可；如果希望始终覆盖屏幕，可改放在 layer=0 的 CanvasLayer 下，并设 Layout=Full Rect。其外观会随矩形宽高比变化，需要重新调整 Slant / Density。

它不会读取遮挡物，也没有真正的体积散射。当前位于平台后面，因此不透明平台自然挡住光束；若要精准树冠遮光，下一步可增加程序化遮罩或独立光束多边形。

薄雾使用 `mist.gdshader`：Mist Color=(0.10,0.40,0.44,1)，Speed=0.025。DistanceMist 的 Position=(-900,240)、Size=(4400,500)、Opacity=0.22；LowMist 的 Position=(-800,485)、Size=(4200,400)、Opacity=0.13、Z=10。漂移由 Shader 完成，节点不累积移动，所以不会逐渐飘出地图。

Vignette 位于 layer=1，Full Rect，Mouse Filter=Ignore，Strength=0.52。它不使用屏幕采样纹理，只叠加透明深蓝边缘。所有装饰 ColorRect 均设 Mouse Filter=Ignore，避免阻挡后续鼠标交互。

## 7. GPUParticles2D：萤火虫与孢子

两组粒子的 `Texture` 都使用上面的径向渐变，`Material` 使用 emission.gdshader（Energy=2.4）。**注意 Material 与 Process Material 是两个不同属性。** Process Material 新建 ParticleProcessMaterial：

| 参数 | Fireflies | Spores |
|---|---|---|
| Position | (1280,330) | (1280,380) |
| Amount | 100 | 150 |
| Lifetime / Preprocess | 10 / 10 秒 | 10 / 10 秒 |
| Randomness | 0.75 | 0.75 |
| Local Coords | Off | Off |
| Visibility Rect | (-1780,-530,3560,1060) | (-1780,-600,3560,1200) |
| Process → Particle Flags → Disable Z | On | On |
| Emission Shape | Box | Box |
| Emission Box Extents | (1600,290,1) | (1600,360,1) |
| Direction / Spread | (0.4,-1,0) / 65° | 同左 |
| Initial Velocity Min / Max | 4 / 14 | 4 / 14 |
| Gravity | (0,0,0) | (0,0,0) |
| Scale Min / Max | 0.045 / 0.10 | 0.025 / 0.065 |
| Color Ramp 的主色 | (0.78,0.92,0.3,1) | (0.23,0.8,0.83,0.7) |
| Turbulence Enabled | On | On |
| Turbulence Noise Strength / Scale | 1.5 / 4.0 | 同左 |
| Turbulence Influence Min / Max | 0.08 / 0.2 | 同左 |

Color Ramp 使用 GradientTexture1D，Offsets=[0,0.15,0.72,1]；两端 Alpha=0，中间保持该主色的 Alpha。这样出生、死亡时平滑淡入淡出。64 像素粒子纹理乘 0.045…0.1 的缩放，实际只有约 3…6 像素，不会变成大量漂浮的大光球。

Visibility Rect 是相对发射器的局部包围框，已给速度和寿命留出余量；设置太小会导致摄像机移动时粒子突然消失。Local Coords=Off 让已发射粒子留在世界空间。配置依据：[ParticleProcessMaterial](https://docs.godotengine.org/en/4.3/classes/class_particleprocessmaterial.html)。

## 8. 手工搭建发光苔藓平台

1. 新建场景，根节点 StaticBody2D，命名 MossPlatform。Collision Layer 只开 1；Collision Mask 全关（数值 0）。
2. 加 Polygon2D 命名 Rock，Color=`#527d88`，Antialiased=On，Material 留空。
3. 加 CollisionPolygon2D，将相同顶点写入 Polygon；Build Mode=Solids。平台上边沿统一在局部 Y=0。
4. 加 MossSoftEdge 和 MossCore 两个 Line2D，沿上边缘画线，使用 emission.gdshader；软层 Width=9、Color=(0.06,0.38,0.27,0.5)，核心 Width=2、Color=(0.18,0.78,0.39,1)。
5. 加 Grass(Node2D)，下面放若干草叶 Polygon2D，按下一节设置纹理、UV 与 Shader。草叶只负责视觉，不添加碰撞。
6. 加暗色岩石切面、蕨叶和悬垂细根。细根末端放一个 8×13 像素的径向渐变光点，形成露珠。
7. 保存为 moss_platform.tscn，并实例化到主场景。角色 Collision Layer=2，Collision Mask=1。

Rock 与 CollisionPolygon2D 的顶点，按顺序：

```gdscript
PackedVector2Array([
    Vector2(0, 0), Vector2(420, 0), Vector2(400, 65),
    Vector2(339, 98), Vector2(290, 155), Vector2(210, 124),
    Vector2(140, 182), Vector2(88, 112), Vector2(21, 72)
])
```

不必再重复第一个点来闭合。静态平台允许这种简单凹多边形，不能出现自相交。若手改 Rock 的轮廓，记得同步 CollisionPolygon2D；保存的普通场景不会自动同步两者。

MossCore 和 MossSoftEdge 使用相同点列：X=0…420，每 10 像素一个点，Y 在 -1.8…1.8 之间微小随机扰动。它与 Y=0 的碰撞面视觉上只相差约 2 像素。

演示关卡平台 Position 依次为 `(-60,570)`、`(450,515)`、`(920,445)`、`(1440,525)`、`(1950,465)`、`(2440,555)`。首个平台横向 Scale=1.1，其余为 1。长期制作建议通过轮廓顶点扩宽平台，便于保持草叶和苔藓的像素密度。

TileMapLayer 更适合大量规则地块；这一阶段用 StaticBody2D + CollisionPolygon2D 可以直接塑造不规则漂浮岛，也无需额外制作 TileSet。

## 9. 草叶 Shader 的正确接线

每片草叶的局部原点在根部，负 Y 向上。以高度 30、半宽 3 的草为例：

```gdscript
polygon = PackedVector2Array([
    Vector2(-3, 0), Vector2(-2.1, -14.4), Vector2(4, -30),
    Vector2(1.8, -14.4), Vector2(3, 0)
])
```

给它一张 **64×64 的纯白 GradientTexture2D**：Gradient 两端都为白色。这是 Godot 内部生成的纹理，没有外部素材。绑定 glowing_grass.gdshader，并明确写入 UV：

```gdscript
uv = PackedVector2Array([
    Vector2(0, 64), Vector2(9.6, 33.28), Vector2(32, 0),
    Vector2(54.4, 33.28), Vector2(64, 64)
])
```

**Polygon2D 的 UV 数组使用纹理像素坐标，进入 Shader 后变为归一化 UV。** 因此根部 UV.y=1、顶部 UV.y=0。不能把 0…1 的数组直接当成这里的 64×64 纹理像素坐标；也不能只写 UV 却不给 Polygon2D 绑定纹理。

Shader Material 参数：Root Color=(0.015,0.12,0.12,1)，Tip Color=(0.28,0.89,0.54,1)，Energy=2.3，Sway Pixels=7，Wind Speed=1.4，Spatial Frequency=0.018。风相位取世界 X 坐标，乘顶端权重平方，根部保持固定。

前景草共用同一个 Shader，但使用独立 ShaderMaterial：Root=`#020b16`，Tip=`#082329`，Energy=0.7，Sway Pixels=11。改某个实例时先 Make Unique，否则同一共享材质的草会一起改变。

## 10. 源码、重建和验证

完整代码均在 `scripts/`、`shaders/`、`tools/` 中，`完整源码.md` 把它们逐份放在代码块中。不存在被省略的第三方脚本或纹理。

如果要从代码重建，在项目根目录运行（将 godot 替换为本机 Godot 4.3+ 可执行文件路径）：

```powershell
godot --headless --path . --script res://tools/bake.gd
godot --headless --path . --script res://tools/verify.gd
```

在支持 Vulkan 的图形环境下运行 GPU 验证并输出实际截图：

```powershell
godot --path . --script res://tools/verify.gd -- --capture
```

`preview.png` 是运行后输出的预览截图，游戏没有引用它。测试涵盖输入动作、HDR 标志、落地高度、跳跃、水平移动、落坑重生；GPU 模式还会切换 Glow 并对照苔藓区域的像素差异。截图时刻、GPU 粒子随机状态不同，画面会略有变化。

所有角色移动都用 Godot 4 的 CharacterBody2D、velocity 属性和**无参数** `move_and_slide()`。异步等待采用 `await`；项目没有使用 Godot 3 的旧角色节点和旧等待语法。

需要降低开销时，先把 MSAA 改 2×，再降低粒子 Amount 或关闭粒子 Turbulence；若 GPU 瓶颈仍在，再减少半透明雾层的覆盖面积。保持 HDR 2D 开启才能维持本项目的发光表现。当前用大量独立节点强调可读性与可编辑性，正式长关卡可把静态草组批量合并。
