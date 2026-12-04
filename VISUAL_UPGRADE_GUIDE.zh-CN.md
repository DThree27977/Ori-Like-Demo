# 梦幻水面、TileMapLayer 法线与高刷新率检查

本次没有替换你的主关卡。新增 scenes/water_showcase.tscn 与 scenes/tile_normal_demo.tscn，分别打开后按 F6 运行。主关卡仍为 modular_level.tscn。文末附完整 water.gdshader 与 water_surface.gd。

## 一、水面：可拖放的屏幕空间反射

```text
WaterSurface (Node2D, water_surface.gd, Z Index=30)
├── WorldSnapshot (BackBufferCopy, Copy Mode=Viewport)
└── Surface (ColorRect, Mouse Filter=Ignore)
    └── ShaderMaterial → water.gdshader
```

把 scenes/water_surface.tscn 拖入世界场景，根节点位置就是水面的左上角，Inspector 的 Size 设置宽度与深度。示例放在 (0,645)，Size=(1040,300)。它是装饰性水面，不添加游泳、浮力或死亡碰撞。

Surface 的 ShaderMaterial 参数：

| 参数 | 默认 | 用途 |
|---|---:|---|
| Reflection Strength | 0.72 | 倒影强度 |
| Wave Pixels | 2.4 | 屏幕像素单位的反射扰动 |
| Wave Speed | 0.7 | 水波速度 |
| Foam Width | 3 | 水面局部坐标单位的泡沫宽度 |
| Foam Energy | 1.6 | 青白泡沫 HDR 强度 |
| Shallow Color | (0.025,0.15,0.18) | 浅水底色 |
| Deep Color | (0.006,0.022,0.055) | 深水底色 |

水线三个 UV 参数由脚本自动同步，不需要手填。脚本在相机 _process 之后更新，因此相机前瞻、缩放、旋转震屏时，反射轴跟着实际水线走，不是假设水面永远在 SCREEN_UV.y=0.5。

### 绘制顺序必须正确

```text
森林 / 普通地形 / 主角
        ↓
BackBufferCopy（完整屏幕快照）
        ↓
水面 ColorRect（读取快照并沿水线镜像）
        ↓
希望盖在水面上的岸边装饰
        ↓
CanvasLayer HUD / 死亡过渡 / 结算
```

当前场景普通内容 z<=20，水面 z=30；HUD 在独立 CanvasLayer 中，默认不会进入这次世界快照。若希望前景草盖住水面，请把对应草的 Z Index 调到31以上；它也将不进入该水面的反射源。

BackBufferCopy 必须复制反射来源所在区域。不能只复制“水下面积”然后采样上方森林，那是读取未复制的数据。示例使用 Viewport 全屏复制，行为可靠但有带宽成本。多片互不重叠的同高度水面可共享一次世界快照：保留第一个 Copy，其余 Copy Mode=Disabled，并保证共享快照先于所有水面执行。每个水面都复制时，后一个可能读到前一个已经画出的水面。

### 这种倒影的边界

- 只能反射本视口内、快照之前已绘制的像素。屏幕外森林不能凭空出现在倒影里；超出屏幕的采样会渐隐为深水色，不拉伸边缘。
- 不具备物体级遮挡信息，不能单独排除某棵树或区分水上/水下物体。反射只能准确对应水线上方的二维屏幕内容。
- 反射读取合成前的 HDR 发光像素；最后的 Glow 再作用于整体画面。不是把已经模糊完成的整屏 Bloom 又复制一次。
- shader 的 TIME 用于视觉水波，允许随游戏时间变化；没有用它驱动物理。
- 需要屏幕外反射时应改用专门的 SubViewport/反射场景或扩大渲染区域，代价是额外场景与渲染管理。不要简单共享同一 World2D 又把水面自己渲染进去，造成递归反馈。

GPU 验证已经覆盖正常镜头以及 camera rotation=0.04、zoom=(1.15,1.15)，截图可见主角、蘑菇、平台和森林的倒影。

## 二、TileMapLayer + 自定义法线贴图

### 资源与节点结构

```text
Level (Node2D)
├── CanvasModulate（控制环境底光）
├── Terrain (TileMapLayer，受光底图)
│   └── TileSet
│       └── TileSetAtlasSource
│           └── Texture: CanvasTexture
│               ├── Diffuse Texture: terrain_color.png
│               ├── Normal Texture: terrain_normal.png
│               └── Specular Texture: 可选高光遮罩
├── MossGlow (TileMapLayer 或 Polygon2D，自发光装饰)
└── PointLight2D（主角携带或场景重点光源）
```

Godot 4.3 直接使用 TileMapLayer。不要照 Godot 3 教程寻找 Sprite.normal_map 或多层 TileMap 的旧接口。

### Inspector 设置步骤

1. 新建 TileMapLayer，在 Tile Set 里新建 TileSet，Tile Size 设成实际瓦片尺寸，如 64×64。
2. 在底部 TileSet 面板创建 Atlas Source；选中该图集源，在 Texture 属性创建 CanvasTexture。也可以先保存一个独立 CanvasTexture .tres，再把它拖入图集 Texture。
3. 展开 CanvasTexture：Diffuse Texture 放彩色图集，Normal Texture 放对应法线图集。二者的尺寸、瓦片排列、边距和透明轮廓必须完全一致。
4. Atlas Source 的 Texture Region Size 设为64×64；Margins/Separation 与实际图集一致，再创建瓦片。不要对正常图集自动切片后又单独裁剪法线图。
5. Terrain 的 Material 留空，或使用 CanvasItemMaterial 且 Light Mode=Normal。不要使用 Unshaded，也不要使用带 render_mode unshaded 的 ShaderMaterial。
6. Terrain 的 Visibility → Light Mask=1；PointLight2D 的 Range → Item Cull Mask=1，两者按位相交才能受光。这个掩码与物理 Collision Layer 是不同系统。
7. PointLight2D 设置 Texture 为径向 GradientTexture2D，Energy 从1.0开始，Height 从40~100像素尝试；示例为80。法线偏暗时先检查 Height、掩码和材质，再加 Energy。
8. CanvasModulate 保留基础环境光，例如 (0.35,0.40,0.45)。实际森林可以更暗，但先在明亮测试场景确认法线起效，再做夜景调色。
9. 如果需要湿石高光，CanvasTexture 的 Specular Shininess 从16起调，Specular Color 用偏暗灰色；默认 Shininess=1 实际禁用这项高光。高光遮罩让干石暗、潮湿苔藓亮，不要整张都像塑料。
10. 需要碰撞时，在 TileSet 添加 Physics Layer 并绘制碰撞多边形；需要投影时再添加 Occlusion Layer/遮挡多边形并启用灯光 Shadows。法线只改变受光，不会自动生成碰撞、轮廓厚度或阴影。

本工程 shaders/emission.gdshader 明确使用 unshaded, blend_add；tools/build_modules.gd 生成的多边形也使用 Unshaded。它们很适合自发光装饰，不适合作为“要吃光”的地形底图。建议 Terrain 负责明暗体积，MossGlow 负责辉光；不要把整张手绘底图设置成大于1的发光颜色，否则灯光变化很难看出来。

### 自定义 Normal Map 的制作约定

- 中性平面约为 RGB(128,128,255)，不是灰色高度图。法线是方向，Height Map 才是高度。
- 先画几何高度：石块中心略高、裂缝低、边缘圆角。不要直接把手绘投影和颜色明暗全当高度，否则画好的阴影会变成沟槽。
- 对高度图求水平/垂直梯度，生成归一化法线，再映射到0~1。Godot CanvasTexture 文档要求 X+、Y+、Z+ 约定。
- 如果导入素材的凹凸看起来反了，用灯从上、下、左、右移动测试；检查绿通道/Y约定，不要凭感觉同时翻转整个RGB。
- 颜色图与法线图用同一 UV；导入先选无损压缩，正常图启用或自动识别 Normal Map，避免有损色块。法线数据不做艺术色彩调整；自写 Shader 采法线的 sampler 不标 source_color。
- 对有透明边缘的图集做颜色/法线边缘扩展，保持同样的 padding。缩小显示时开启匹配的 mipmap 并检查图集接缝；像素风用 Nearest，柔和手绘可用 Linear。

### 附带的零外部素材对照场景

scenes/tile_normal_demo.tscn 左侧是纯 Diffuse，右侧是同色图 + CanvasTexture Normal，移动鼠标移动灯光。resources/moss_normal_canvas.tres 内嵌程序生成的 ImageTexture，所以无需下载图片。tools/build_visual_samples.gd 给出高度→法线→CanvasTexture→TileSetAtlasSource→TileMapLayer 的完整离线生成代码；可用于理解法线制作，手绘项目仍可替换成自己的PNG。

## 三、60/120/144Hz 物理一致性与性能检查

### 实测，不把刷新率和物理帧率混为一谈

测试 tools/verify_refresh_rates.gd 保持 Physics Ticks Per Second=60，以相同物理 tick 序列注入真实按键事件，只改变 Engine.max_fps。结果单位为像素：

| 渲染 FPS 上限 | 物理 Hz | 跑动120 ticks | 持续按住跳跃的最大高度 | 冲刺9 ticks位移 |
|---:|---:|---:|---:|---:|
| 60 | 60 | 599.6673 | 101.2917 | 132.0000 |
| 120 | 60 | 599.6673 | 101.2917 | 132.0000 |
| 144 | 60 | 599.6673 | 101.2917 | 132.0000 |

这是 headless 的限帧运行测量，不是三台显示器的输入延迟测试，也不是 GT 1030 的全关卡稳定144FPS证明。显示性能需在目标设备用GPU场景单独测量。

### 已核对/已修改

| 代码位置 | 结论与处理 |
|---|---|
| scripts/player.gd / _physics_process、_update_normal | 移动、加减速、重力、土狼时间、跳跃缓冲、冲刺定时均使用物理delta；move_and_slide()无参数，不再乘一次delta。保持现有数值。 |
| scripts/player.gd / _input | 已锁存按下/松开边沿，短输入不会完全依赖渲染采样；响应仍会量化到下一物理tick。 |
| scripts/bash_orb.gd / _physics_process | 本次已把可被 Bash 选中的灯笼花运动从 _process 改到物理更新，避免物理查询读取依赖渲染帧的目标位置。 |
| scripts/player.gd / _update_trail | 本次复用一个 Curve2D；仅在增加/删除采样点时重建，避免每个144Hz渲染帧都分配新曲线。拖尾仍是视觉效果，采样密度可能随渲染率略变，不影响碰撞/位移。 |
| scripts/camera_2d.gd / _process | 采用指数平滑，优于固定 lerp(...,0.1)。real_delta被限制到0.05，卡顿时镜头/震屏会放慢追赶，这是视觉选择。 |
| scripts/audio_manager.gd / _fill_audio | 以音频缓冲空闲帧驱动，Bash不会改变声音时钟；GDScript逐采样合成仍可能占CPU，应该在Profiler测量。 |
| scripts/game_manager.gd | 用真实时钟计时，暂停排除、Bash不减慢计时；不是用帧数作为时间。 |

玩家30项回归测试再次通过。部分headless退出仍有既有ObjectDB泄漏警告；没有把它描述为完全零警告构建。

### 物理插值：4.3有，但不要仅勾一个开关

当前 physics/common/physics_interpolation=false，physics ticks默认60。60Hz物理在144Hz屏幕上仍会有离散姿态，物理结果一致不等于画面完全丝滑。

建议先保持物理60Hz，在独立测试分支配置 Physics → Common → Physics Interpolation=On，同时 Physics Jitter Fix=0。相机、拖尾、Tween的处理要配套：

1. 所有影响碰撞与目标位置的 transform 放到 _physics_process。灯笼花已修改；主角和碎片也是物理更新。
2. 当前自定义 Camera2D 在 _process 读取最新物理位置。开启插值后要选择一条完整路径：相机改为物理回调并让渲染器插值；或者保持渲染回调、关闭相机自身插值，并用前后物理位置与 Engine.get_physics_interpolation_fraction() 给相机提供插值后的目标。不要对同一路径重复插值。
3. 对需要引擎插值的节点，视觉Tween也考虑 set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)。世界空间 Line2D 的点数组不会仅因根节点插值就自动平滑；拖尾应单独设计插值或固定采样。
4. 重生/传送后调用 reset_physics_interpolation()，并重置相机前后位置缓存、清拖尾，再 snap_to_target()，避免从死亡点“拉一条线”回检查点。
5. 高刷新率追求更低输入延迟时，可评估统一120Hz物理；CPU成本会上升，重力积分与0.16秒冲刺的tick取整也会略变，需要重新测跳高/距离。不要随显示器60/120/144Hz动态切物理帧率。

本次没有自动全局启用插值，避免在未改完相机/Tween采样策略时引入新抖动。VSync保持按设备调节；测试上限时关闭VSync防止锁到屏幕刷新率。不要用 Engine.max_fps 去代替 physics_ticks_per_second。

### 场景成本清单与优先级

对当前 scenes/modular_level.tscn 实例化统计：1190个节点、405个Polygon2D、277个Line2D、30个PointLight2D、0个开启阴影的光源、35个粒子发射器；配置粒子容量总计1479，其中持续环境粒子250。节点数不等于draw call；one-shot容量也不等于每帧活跃粒子数。

**优先级1：控制重叠光照与全屏透明填充。**

- 15颗碎片已有Sprite光晕，可以先移除其真实PointLight2D，保留主角、灵泉和关键灯笼的真实照明。根据Profiler再决定哪些灯关闭，不必为了发光每个物件都开真光源。
- 先以“同屏4~8个受光范围有限的真实灯”为调优起点，不是引擎硬限制。缩小Texture Scale，用Range Item Cull Mask限制只照地形底图。
- 阴影默认全关，当前确实为0。需要时优先只给主角/少数关键灯开启；先用PCF5再评估更贵过滤，不要所有装饰灯开阴影。
- Glow、薄雾、God Rays、水面均占填充带宽。144FPS帧预算约6.94ms，120FPS为8.33ms，60FPS为16.67ms。按同一场景分别关掉效果比较GPU帧时，再决定优先级，不根据节点数猜瓶颈。

**优先级2：粒子按房间分区。**

- 目前两组环境粒子的Visibility Rect宽约3560，几乎整关可见，裁剪收益有限。改为按约600~1000px房间段分发射器，进入邻近房间再发射，走远后停止发射；不要每次跨屏边界立刻restart导致爆发/空窗。
- GPUParticles2D的Visibility Rect不是碰撞区，也不是隐藏区域。用编辑器“Generate Visibility Rect”覆盖完整寿命验证，然后加少量余量。太小会裁掉飞出的粒子，太大则长期保持可见。
- 模块爆发默认Rect(-400,-400,800,800)相对其速度45~130px/s、寿命0.9s偏大，可先测试收紧至约±160~200范围；世界坐标粒子还要计入发射器移动距离。以实际轨迹为准。
- LandingDust现有Rect(-120,-100,240,170)已较紧；全屏庆祝花瓣单独用大范围合理，因为只在结算期间出现。
- 默认粒子Fixed FPS=30、Interpolate=On已适合柔和孢子；重点爆发可尝试60。不要为了144Hz屏幕把所有粒子模拟强制144Hz。
- amount_ratio适合渐变发射密度，但官方说明底层amount仍影响GPU需求，不能把amount_ratio=0当成彻底卸载。长期离开的区域停止发射或卸载节点，保留一次性效果的尾迹生命周期。

**优先级3：CPU与资源复用。**

- _spawn_afterimage()每隔0.035秒duplicate Visual，当前少量短冲刺通常可以接受；大量角色/长冲刺时再改成池化，不要每帧duplicate整个玩家。
- 现在的TileMapLayer替换重复地形多边形后，可减少编辑与碰撞管理复杂度；实际绘制收益取决于共享材质、纹理与排序，不承诺自动合批所有节点。
- 同一个水域尽量只有一次全屏快照。多个复制节点 + 不必要的mipmap模糊会增加带宽；本水Shader只做一次普通屏幕纹理采样，没有隐含屏幕mipmap模糊。
- 对音频合成先测CPU；瓶颈明显时用离线烘焙OGG替换Pad，或把采样内核迁移到C#/GDExtension。不要用减少填充帧的方式“优化”，那会造成断音。

### 可复现命令

```powershell
# 在项目根目录，使用你的Godot可执行文件路径。
godot --headless --path . --script res://tools/verify_refresh_rates.gd -- 60
godot --headless --path . --script res://tools/verify_refresh_rates.gd -- 120
godot --headless --path . --script res://tools/verify_refresh_rates.gd -- 144
godot --headless --path . --script res://tools/audit_visuals.gd
```

官方参考：
- Screen reading / BackBufferCopy：https://docs.godotengine.org/en/4.3/classes/class_backbuffercopy.html
- CanvasTexture法线约定：https://docs.godotengine.org/en/4.3/classes/class_canvastexture.html
- 2D光照/Height：https://docs.godotengine.org/en/4.3/tutorials/2d/2d_lights_and_shadows.html
- 粒子裁剪和容量：https://docs.godotengine.org/en/4.3/classes/class_gpuparticles2d.html
- 4.3物理插值：https://docs.godotengine.org/en/4.3/classes/class_scenetree.html

## 完整源码


### shaders/water.gdshader

```glsl
shader_type canvas_item;
render_mode unshaded;

// Snapshot must be taken AFTER the world/player, BEFORE this surface/UI.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 shore_start_uv = vec2(0.0, 0.5);
uniform vec2 shore_end_uv = vec2(1.0, 0.5);
uniform vec2 deep_point_uv = vec2(0.0, 1.0);
uniform vec2 water_size = vec2(1000.0, 260.0);
uniform vec4 shallow_color : source_color = vec4(0.025, 0.15, 0.18, 1.0);
uniform vec4 deep_color : source_color = vec4(0.006, 0.022, 0.055, 1.0);
uniform vec4 foam_color : source_color = vec4(0.45, 1.0, 0.85, 1.0);
uniform float reflection_strength : hint_range(0.0, 1.0) = 0.72;
uniform float wave_pixels : hint_range(0.0, 12.0) = 2.4;
uniform float wave_speed : hint_range(0.0, 3.0) = 0.7;
uniform float foam_width : hint_range(0.5, 12.0) = 3.0;
uniform float foam_energy : hint_range(0.0, 4.0) = 1.6;

void fragment() {
	vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 origin = shore_start_uv * screen_size;
	vec2 tangent = normalize((shore_end_uv - shore_start_uv) * screen_size);
	vec2 normal = vec2(-tangent.y, tangent.x);
	if (dot(normal, (deep_point_uv - shore_start_uv) * screen_size) < 0.0) {
		normal = -normal;
	}
	vec2 pixel = SCREEN_UV * screen_size;
	float depth_px = max(dot(pixel - origin, normal), 0.0);
	float x = UV.x * water_size.x;
	float y = UV.y * water_size.y;
	float t = TIME * wave_speed;
	float ripple = sin(x * 0.035 + y * 0.09 - t * 1.8)
		+ 0.45 * sin(x * 0.079 - y * 0.055 + t * 2.3);
	float amplitude = wave_pixels * smoothstep(0.0, 20.0, depth_px);
	// Reflect about the actual projected waterline, including camera rotation.
	vec2 reflected_pixel = pixel - 2.0 * depth_px * normal;
	reflected_pixel += tangent * ripple * amplitude;
	reflected_pixel += normal * sin(x * 0.025 + t) * amplitude * 0.25;
	vec2 reflected_uv = reflected_pixel * SCREEN_PIXEL_SIZE;
	// Out-of-screen samples fade to water instead of smearing edge pixels.
	vec2 border = min(reflected_uv, vec2(1.0) - reflected_uv);
	float valid = smoothstep(0.0, 0.018, min(border.x, border.y));
	vec3 reflection = texture(screen_texture, clamp(reflected_uv, vec2(0.001), vec2(0.999))).rgb;
	vec3 base = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.0, 0.9, UV.y));
	float fresnel = mix(1.0, 0.3, smoothstep(0.0, 1.0, UV.y));
	vec3 color = mix(base, reflection * vec3(0.78, 0.94, 1.0), reflection_strength * fresnel * valid);
	float edge = foam_width * (0.85 + 0.2 * sin(x * 0.07 + t * 1.3));
	float foam = 1.0 - smoothstep(edge, edge + 1.5, y);
	float flecks = pow(max(0.0, sin(x * 0.12 - t) * sin(x * 0.043 + t * 0.7)), 8.0);
	float foam_band = exp(-pow((y - edge * 2.4) / 2.0, 2.0)) * flecks;
	color += foam_color.rgb * foam_energy * (foam * 0.65 + foam_band);
	float glimmer = pow(max(0.0, ripple * 0.66), 12.0) * exp(-y / 80.0);
	color += foam_color.rgb * glimmer * 0.1;
	COLOR = vec4(color, 1.0);
}

```

### scripts/water_surface.gd

```gdscript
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

```
