# 微光之森：程序化音乐与音效

现有工程已接入。Godot 4.3 打开 project.godot，F6 测试森林场景或 F5 运行工程即可；M 静音/恢复。无需下载音频文件。

## 文件与节点

- scripts/audio_manager.gd：完整管理器源码，见本文末尾的完整副本。
- scenes/audio_manager.tscn：Inspector 配置入口，根节点 Node，挂 audio_manager.gd。
- default_bus_layout.tres：已保存的音频总线。
- scripts/player.gd：已经插入成功动作的音效调用。

编辑器节点树只有一个 AudioManager (Node)。运行时自动创建：Ambient 合成播放器、SFX 合成播放器、可替换音乐播放器、独立 Bash 蓄力播放器、12 个可复用素材音效播放器。声音通过 Ambient / SFX 发送给 Master。

## 在新项目中设置

1. 保存脚本和 audio_manager.tscn，打开“项目 → 项目设置 → 全局/Autoload”（4.3 为 Autoload 页）。
2. 添加 **res://scenes/audio_manager.tscn**，名称严格填写 **AudioManager**，启用。只添加一次，不要再把它放进森林场景。
3. 选择场景作为 Autoload，才能在编辑器中打开它并给导出属性拖入音频资源。单独注册 .gd 的导出默认值不适合作为素材配置入口。
4. 打开底部 Audio（音频）面板，点击 Add Bus 两次，分别命名 Ambient、SFX。两者 Send 均为 Master。
5. 每条总线的 Effects 中按顺序加入 Delay、Reverb；点效果资源，在 Inspector 输入下表。保存布局到项目根目录 default_bus_layout.tres。Godot 默认加载这个文件。

| 参数 | Ambient | SFX |
|---|---:|---:|
| 总线音量 | -3.74 dB | -1.94 dB |
| Delay / Dry | 1.0 | 1.0 |
| Delay / Tap 1 / Active | On | On |
| Delay / Tap 1 / Delay Ms | 280 | 160 |
| Delay / Tap 1 / Level Db | -18 | -22 |
| Delay / Tap 1 / Pan | 0.2 | 0.2 |
| Delay / Tap 2 / Active | Off | Off |
| Delay / Feedback / Active | Off | Off |
| Reverb / Room Size | 0.82 | 0.72 |
| Reverb / Damping | 0.65 | 0.65 |
| Reverb / Wet | 0.48 | 0.22 |
| Reverb / Dry | 1.0 | 1.0 |
| Reverb / Spread | 1.0 | 1.0 |
| Reverb / Predelay Msec | 150 | 150 |

管理器遇到缺失总线会运行时补建，已有总线则保留原效果，不重复叠加。运行时初始音量由 AudioManager 根节点的 Ambient Volume / Sfx Volume 决定，所以要持久调整音量请改这两个属性。混响让空间变大，SFX 的湿声比例更低，保留动作起音。

## 音色和时钟

铺底是 C–G–B–F# 的 Cmaj7(#11) 持续和弦，9 秒呼吸周期，带缓慢立体声相位变化。随机琶音使用 C 大调五声音阶 C/D/E/G/A，高低八度交错。这是轻量的静态和声氛围生成器，不是完整编曲系统。

跳跃使用上滑正弦音；二段跳叠高八度铃音；落地使用低音与滤波噪声；冲刺使用滤波噪声风声；Bash 蓄力是持续升高的柔和音，释放叠风声与高音铃声。所有短音都有起落包络。

声音按 AudioStreamGeneratorPlayback 的空闲采样帧补充，不用游戏 delta 积分，因此 Engine.time_scale = 0.08 不会让音乐拖慢。管理器 PROCESS_MODE_ALWAYS，暂停菜单内音乐继续。玩家取消 Bash、失焦、暂停、死亡重生、退出场景时都会停止蓄力；混响尾音仍自然衰减。

默认 22050 Hz + 80 ms 缓冲。较低缓冲改善操作延迟，但主线程卡顿容易断音；可尝试 0.05 秒，低性能机器用 0.12 秒。这是 GDScript 主线程实时合成，不能保证任意设备永不欠载。默认使用查表正弦并限制声部。不同机器需要听感和性能调校。

## 替换自己的声音

打开 scenes/audio_manager.tscn，选中根节点：

| Inspector 属性 | 用途 |
|---|---|
| Music Stream | 循环背景音乐，填入后停用程序化 BGM |
| Jump Stream / Double Jump Stream | 起跳 / 二段跳 |
| Land Stream / Dash Stream | 落地 / 冲刺 |
| Bash Charge Stream / Bash Release Stream | 持续蓄力 / 释放 |
| Collect Stream | 收集音，连续收集仍自动升调 |

每个字段留空就使用该项合成音效，可以只替换部分素材。导入 OGG/WAV 后拖入即可，保存场景。音乐与蓄力素材建议在 Import/音频资源中开启 Loop；finished 回调也会重播未循环文件，但重播可能有微小接缝，要求无缝循环应使用正确剪辑并开启 Loop 的文件。其他短音关闭 Loop。

自带文件响度应统一；如果文件在混响后让 Master 变红，请降低 SFX/Ambient 音量。合成器输出使用 tanh 软限幅，但这不等于给外部文件和总线效果后的总输出做限幅。

## 玩家调用

当前 player.gd 已接好下列动作，不要重复添加，否则声音叠加。触发应放在动作确认成功的位置，而不是每帧检查按键。

```gdscript
# 普通工程脚本可直接使用 Autoload 名称。
AudioManager.play_jump()                  # 地面跳/蹬墙跳成功后
AudioManager.play_jump(true)              # 二段跳成功后
AudioManager.play_land(impact_speed)      # 本帧从空中落地，传入移动前的向下速度
AudioManager.play_dash()                  # 冲刺成功进入状态时
AudioManager.start_bash_charge()          # 找到有效目标，进入瞄准时
AudioManager.play_bash_release()          # 释放弹射，内部也会停止蓄力
AudioManager.stop_bash_charge()           # 取消、死亡、退出等清理路径
AudioManager.play_collect()               # 碎片实际收集成功时调用一次

AudioManager.set_muted(true)
AudioManager.set_bus_volume(&"Ambient", 0.5) # 线性音量，0~1
AudioManager.set_bus_volume(&"SFX", 0.8)
AudioManager.set_music(my_ogg)            # 运行时切换素材
AudioManager.set_music(null)              # 恢复程序化 BGM
```

现有 player.gd 使用 `@onready var _audio: Node = get_node("/root/AudioManager")`，调用 `_audio.play_dash()` 等同于上面的单例调用；这也兼容项目现有 --script 玩家测试的预加载顺序。

收集连击以真实时间计时，1.2 秒内下一颗沿五声音阶升高，最多上升两八度后保持顶音；超过间隔则回到起音。管理器提供收集接口，当前森林没有新增碎片玩法。

## 验证

Godot 4.3 headless 验证覆盖：总线存在、Bash 0.08 慢时间持续蓄力、声部和素材播放器池上限、静音、WAV 替换、音乐循环回调和合成回退、输出非零且有限。原有玩家回归测试 30 项全部通过。退出时引擎报告 ObjectDB 实例泄漏警告，未出现脚本运行错误；尚未完成人工听音调校。

官方参考：
- https://docs.godotengine.org/en/4.3/classes/class_audiostreamgenerator.html
- https://docs.godotengine.org/en/4.3/classes/class_audioeffectdelay.html
- https://docs.godotengine.org/en/4.3/classes/class_audioeffectreverb.html

## 完整 audio_manager.gd

```gdscript
extends Node
## Autoload the SCENE, not this script, to edit exported assets in Inspector.
@export_group("Optional replacements — empty uses synthesis")
@export var music_stream: AudioStream
@export var jump_stream: AudioStream
@export var double_jump_stream: AudioStream
@export var land_stream: AudioStream
@export var dash_stream: AudioStream
@export var bash_charge_stream: AudioStream
@export var bash_release_stream: AudioStream
@export var collect_stream: AudioStream
@export_group("Mix")
@export_range(0.0, 1.0) var ambient_volume: float = 0.65
@export_range(0.0, 1.0) var sfx_volume: float = 0.8
@export_range(22050, 48000) var sample_rate: int = 22050
@export_range(0.03, 0.3) var buffer_seconds: float = 0.08
@export_range(1, 24) var max_voices: int = 12
@export_range(0.1, 5.0) var collect_combo_seconds: float = 1.2

const PENTA := [0, 2, 4, 7, 9]
const PAD := [48, 55, 59, 66] # Cmaj7(#11): C, G, B, F# — Lydian colour.
const TABLE_SIZE := 2048
class Voice:
	var kind: StringName
	var phase: float = 0.0
	var age: float = 0.0
	var duration: float
	var frequency: float
	var gain: float
	var pan: float
	var noise: float = 0.0
	func _init(k: StringName, f: float, d: float, g: float, p: float) -> void:
		kind = k
		frequency = f
		duration = d
		gain = g
		pan = p

var _table := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _bg: AudioStreamPlayer
var _fx: AudioStreamPlayer
var _music: AudioStreamPlayer
var _charge_player: AudioStreamPlayer
var _bg_playback: AudioStreamGeneratorPlayback
var _fx_playback: AudioStreamGeneratorPlayback
var _bg_voices: Array[Voice] = []
var _fx_voices: Array[Voice] = []
var _file_players: Array[AudioStreamPlayer] = []
var _pad_phases := PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
var _pad_steps := PackedFloat64Array()
var _clock: float = 0.0
var _next_arp: float = 0.6
var _charge: bool = false
var _charge_level: float = 0.0
var _charge_phase: float = 0.0
var _charge_age: float = 0.0
var _last_collect_msec: int = -100000
var _combo: int = 0
var _pool_cursor: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	for i in range(TABLE_SIZE):
		_table.append(sin(TAU * float(i) / TABLE_SIZE))
	for note in PAD:
		_pad_steps.append(_hz(note) / sample_rate)
	_ensure_bus("Ambient", 0.48, 0.82, 280.0, -18.0)
	_ensure_bus("SFX", 0.22, 0.72, 160.0, -22.0)
	set_bus_volume(&"Ambient", ambient_volume)
	set_bus_volume(&"SFX", sfx_volume)
	_bg = _generator("Ambient")
	_fx = _generator("SFX")
	_bg_playback = _bg.get_stream_playback() as AudioStreamGeneratorPlayback
	_fx_playback = _fx.get_stream_playback() as AudioStreamGeneratorPlayback
	_music = _player("Ambient")
	_music.finished.connect(_restart_music)
	_charge_player = _player("SFX")
	_charge_player.finished.connect(_restart_charge)
	for i in range(max_voices):
		_file_players.append(_player("SFX"))
	set_music(music_stream)
	_fill_audio()

func _ensure_bus(bus_name: String, wet: float, room: float, delay_ms: float, level: float) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return # Preserve the user's saved bus effects.
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")
	var delay := AudioEffectDelay.new()
	delay.tap1_delay_ms = delay_ms
	delay.tap1_level_db = level
	delay.tap2_active = false
	delay.feedback_active = false
	AudioServer.add_bus_effect(index, delay)
	var reverb := AudioEffectReverb.new()
	reverb.room_size = room
	reverb.damping = 0.65
	reverb.wet = wet
	reverb.dry = 1.0
	AudioServer.add_bus_effect(index, reverb)

func _player(bus_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	add_child(player)
	return player

func _generator(bus_name: String) -> AudioStreamPlayer:
	var player := _player(bus_name)
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = sample_rate
	stream.buffer_length = buffer_seconds
	player.stream = stream
	player.play()
	return player

func _process(_delta: float) -> void:
	# Consume available AUDIO frames, never delta or Engine.time_scale.
	_fill_audio()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_M:
			set_muted(not AudioServer.is_bus_mute(0))
			get_viewport().set_input_as_handled()

func set_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(0, muted)

func set_bus_volume(bus_name: StringName, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(clampf(value, 0.0, 1.0), 0.0001)))

func set_music(stream: AudioStream) -> void:
	music_stream = stream
	_music.stop()
	_music.stream = stream
	if stream != null:
		_bg.stop()
		_music.play()
	else:
		if not _bg.playing:
			_bg.play()
		_bg_playback = _bg.get_stream_playback() as AudioStreamGeneratorPlayback

func _restart_music() -> void:
	if music_stream != null:
		_music.play()

func _restart_charge() -> void:
	if _charge:
		_charge_player.play()

func play_jump(is_double: bool = false) -> void:
	if _play_file(double_jump_stream if is_double else jump_stream):
		return
	_add_voice(_fx_voices, &"rise", _hz(79 if is_double else 72), 0.32, 0.22)
	if is_double:
		_add_voice(_fx_voices, &"bell", _hz(86), 0.65, 0.12, 0.3)

func play_land(impact_speed: float = 250.0) -> void:
	if impact_speed < 80.0:
		return
	var gain := clampf(impact_speed / 800.0, 0.15, 0.65)
	if not _play_file(land_stream, 1.0, gain):
		_add_voice(_fx_voices, &"land", 130.0, 0.17, gain * 0.35)

func play_dash() -> void:
	if not _play_file(dash_stream):
		_add_voice(_fx_voices, &"wind", 400.0, 0.26, 0.36)

func start_bash_charge() -> void:
	if _charge:
		return
	_charge = true
	_charge_age = 0.0
	if bash_charge_stream != null:
		_charge_player.stream = bash_charge_stream
		_charge_player.play()

func stop_bash_charge() -> void:
	_charge = false
	_charge_player.stop()

func play_bash_release() -> void:
	stop_bash_charge()
	if not _play_file(bash_release_stream):
		_add_voice(_fx_voices, &"rise", _hz(84), 0.48, 0.25)
		_add_voice(_fx_voices, &"wind", 300.0, 0.3, 0.26)
		_add_voice(_fx_voices, &"bell", _hz(91), 0.8, 0.12, -0.25)

func play_collect() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_collect_msec > collect_combo_seconds * 1000.0:
		_combo = 0
	_last_collect_msec = now
	# Ascend two octaves, then hold the top note instead of growing ultrasonic.
	var step := mini(_combo, 10)
	var semitones: int = PENTA[step % 5] + 12 * int(step / 5)
	_combo += 1
	if not _play_file(collect_stream, pow(2.0, semitones / 12.0)):
		_add_voice(_fx_voices, &"bell", _hz(72 + semitones), 0.85, 0.23, _rng.randf_range(-0.4, 0.4))

func _play_file(stream: AudioStream, pitch: float = 1.0, gain: float = 1.0) -> bool:
	if stream == null:
		return false
	var selected: AudioStreamPlayer = null
	for player in _file_players:
		if not player.playing:
			selected = player
			break
	if selected == null:
		selected = _file_players[_pool_cursor]
		_pool_cursor = (_pool_cursor + 1) % _file_players.size()
	selected.stop()
	selected.stream = stream
	selected.pitch_scale = pitch
	selected.volume_db = linear_to_db(maxf(gain, 0.0001))
	selected.play()
	return true

func _add_voice(voices: Array[Voice], kind: StringName, frequency: float, duration: float, gain: float, pan: float = 0.0) -> void:
	if voices.size() >= max_voices:
		voices.pop_front()
	voices.append(Voice.new(kind, frequency, duration, gain, pan))

func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)

func _sine(phase: float) -> float:
	var position := fposmod(phase, 1.0) * TABLE_SIZE
	var index := int(position)
	return lerpf(_table[index], _table[(index + 1) % TABLE_SIZE], position - index)

func _voices_sample(voices: Array[Voice], dt: float) -> Vector2:
	var output := Vector2.ZERO
	for i in range(voices.size() - 1, -1, -1):
		var voice := voices[i]
		voice.age += dt
		if voice.age >= voice.duration:
			voices.remove_at(i)
			continue
		var progress := voice.age / voice.duration
		var envelope := minf(voice.age / 0.008, 1.0) * pow(1.0 - progress, 2.0)
		var frequency := voice.frequency
		if voice.kind == &"rise":
			frequency *= 0.7 + progress * 0.9
		voice.phase = fposmod(voice.phase + frequency * dt, 1.0)
		var value := _sine(voice.phase)
		if voice.kind == &"bell":
			value = value * 0.75 + _sine(voice.phase * 2.0) * 0.2 + _sine(voice.phase * 4.0) * 0.05
		elif voice.kind == &"wind" or voice.kind == &"land":
			voice.noise = lerpf(voice.noise, _rng.randf_range(-1.0, 1.0), 0.13)
			value = voice.noise * 2.0 if voice.kind == &"wind" else value * 0.4 + voice.noise
		value *= envelope * voice.gain
		output += Vector2(value * (1.0 - voice.pan) * 0.5, value * (1.0 + voice.pan) * 0.5)
	return output

func _fill_audio() -> void:
	var dt := 1.0 / sample_rate
	if music_stream == null and _bg_playback != null:
		for frame in range(_bg_playback.get_frames_available()):
			_clock += dt
			if _clock >= _next_arp:
				var midi: int = 72 + PENTA[_rng.randi_range(0, 4)] + 12 * _rng.randi_range(0, 1)
				_add_voice(_bg_voices, &"bell", _hz(midi), 1.8, 0.10, _rng.randf_range(-0.75, 0.75))
				_next_arp = _clock + _rng.randf_range(0.45, 1.5)
			var value := _voices_sample(_bg_voices, dt)
			var breath := 0.65 + 0.35 * _sine(_clock / 9.0)
			var fade_in := minf(_clock / 2.0, 1.0)
			for i in range(4):
				_pad_phases[i] = fposmod(_pad_phases[i] + _pad_steps[i], 1.0)
				var left := _sine(_pad_phases[i])
				var right := _sine(_pad_phases[i] + 0.012 * _sine(_clock / 7.0 + i * 0.2))
				value += Vector2(left, right) * 0.036 * breath * fade_in
			_bg_playback.push_frame(Vector2(tanh(value.x), tanh(value.y)))
	if _fx_playback != null:
		for frame in range(_fx_playback.get_frames_available()):
			var value := _voices_sample(_fx_voices, dt)
			var target := 1.0 if _charge and bash_charge_stream == null else 0.0
			_charge_level = move_toward(_charge_level, target, dt * 8.0)
			if _charge_level > 0.0:
				_charge_age += dt
				_charge_phase = fposmod(_charge_phase + (330.0 + 180.0 * minf(_charge_age / 1.5, 1.0)) * dt, 1.0)
				var tone := (_sine(_charge_phase) + _sine(_charge_phase * 2.0) * 0.25) * _charge_level * 0.075
				value += Vector2.ONE * tone
			_fx_playback.push_frame(Vector2(tanh(value.x), tanh(value.y)))

```
