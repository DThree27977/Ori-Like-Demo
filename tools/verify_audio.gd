extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var audio := root.get_node("AudioManager")
	assert(AudioServer.get_bus_index("Ambient") >= 0)
	assert(AudioServer.get_bus_index("SFX") >= 0)
	assert(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("SFX")) == 2)
	audio.play_jump()
	audio.play_jump(true)
	audio.play_land(600.0)
	audio.play_dash()
	audio.start_bash_charge()
	Engine.time_scale = 0.08
	await create_timer(0.2, true, false, true).timeout
	assert(audio._charge_level > 0.9)
	audio.play_bash_release()
	assert(not audio._charge)
	for i in range(30):
		audio.play_collect()
	assert(audio._fx_voices.size() <= audio.max_voices)
	Engine.time_scale = 1.0
	audio.set_muted(true)
	assert(AudioServer.is_bus_mute(0))
	audio.set_muted(false)
	# A real WAV resource exercises optional assets and the bounded file pool.
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	var silence := PackedByteArray()
	silence.resize(2205)
	wav.data = silence
	audio.collect_stream = wav
	for i in range(30):
		audio.play_collect()
	assert(audio._file_players.size() == audio.max_voices)
	audio.set_music(wav)
	assert(not audio._bg.playing)
	await create_timer(0.25, true, false, true).timeout
	assert(audio._music.playing)
	audio.set_music(null)
	assert(audio._bg.playing)
	# Measure generated waveform before bus effects, checking finite/nonzero signal.
	audio.play_jump(true)
	var energy: float = 0.0
	var peak: float = 0.0
	for i in range(22050):
		var sample: Vector2 = audio._voices_sample(audio._fx_voices, 1.0 / 22050.0)
		assert(is_finite(sample.x) and is_finite(sample.y))
		energy += sample.length_squared()
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	assert(energy > 0.01 and peak < 1.0)
	await create_timer(1.0, true, false, true).timeout
	print("AUDIO PASS: buses, slow-time charge, bounded voices, mute, WAV replacement, music fallback, finite waveform; peak=", peak)
	quit()
