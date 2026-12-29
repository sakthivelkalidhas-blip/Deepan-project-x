extends Node

# Procedural audio. Every sound is synthesized from sine, triangle, square and
# noise-like waves at runtime, so the game needs no audio asset files. Short
# sounds reuse a fixed pool of AudioStreamPlayer voices.

const MIX_RATE := 22050
const AMBIENT_RATE := 11025
const ENGINE_RATE := 11025
const VOICE_POOL_SIZE := 12

var _streams: Dictionary = {}
var _voice_pool: ObjectPool
var _ambient_player: AudioStreamPlayer
var _engine_player: AudioStreamPlayer
var _synthesized_seconds: float = 0.0
var _engine_started: bool = false


func _ready() -> void:
	_build_streams()
	_voice_pool = ObjectPool.new(self, "_create_voice", self, VOICE_POOL_SIZE)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientSynth"
	add_child(_ambient_player)
	_ambient_player.stream = _streams["ambient"]
	_ambient_player.volume_db = -24.0
	_ambient_player.play()

	_engine_player = AudioStreamPlayer.new()
	_engine_player.name = "EngineSynth"
	add_child(_engine_player)
	_engine_player.stream = _streams["engine"]
	_engine_player.volume_db = -18.0


func _build_streams() -> void:
	_streams["ui_click"] = _make_tone(720.0, 720.0, 0.07, "sine", 0.32, 0.005, 0.035, 0.0)
	_streams["ui_confirm"] = _make_tone(640.0, 1080.0, 0.16, "triangle", 0.32, 0.008, 0.06, 0.0)
	_streams["horn"] = _make_chord([392.0, 494.0, 330.0], 0.38, "square", 0.20)
	_streams["reaction"] = _make_tone(540.0, 760.0, 0.11, "sine", 0.26, 0.006, 0.05, 0.15)
	_streams["footstep"] = _make_noise(0.08, 0.22, 0.2, 90.0, 90.0)
	_streams["enter_vehicle"] = _make_noise(0.16, 0.30, 0.12, 72.0, 44.0)
	_streams["crash"] = _make_noise(0.32, 0.38, 0.25, 115.0, 52.0)
	_streams["job_complete"] = _make_melody([523.25, 659.25, 783.99, 1046.5], 0.48, "triangle", 0.34)
	_streams["job_failed"] = _make_melody([392.0, 329.63, 261.63], 0.42, "triangle", 0.30)
	_streams["ambient"] = _make_ambient(4.0, 0.22)
	_streams["engine"] = _make_engine(0.5, 0.42)


func _encode(data: PoolByteArray, sample: float) -> PoolByteArray:
	var clamped: float = clamp(sample, -1.0, 1.0)
	var value: int = int(round(clamped * 32767.0))
	if value < 0:
		value += 65536
	data.append(value & 0xFF)
	data.append((value >> 8) & 0xFF)
	return data


func _make_stream(data: PoolByteArray, mix_rate: int, loop: bool) -> AudioStreamSample:
	var stream := AudioStreamSample.new()
	stream.format = AudioStreamSample.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamSample.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(data.size() / 2)
	else:
		stream.loop_mode = AudioStreamSample.LOOP_DISABLED
	_synthesized_seconds += float(data.size() / 2) / float(mix_rate)
	return stream


func _wave_value(waveform: String, phase: float, harmonic: float = 0.0) -> float:
	var sine := sin(phase)
	match waveform:
		"square":
			return 1.0 if sine >= 0.0 else -1.0
		"triangle":
			return asin(sine) * 0.63662
		"saw":
			return fmod(phase / TAU, 1.0) * 2.0 - 1.0
		_:
			return sine + harmonic * sin(phase * 2.0)


func _make_tone(freq: float, sweep_to: float, duration: float, waveform: String, volume: float, attack: float, release: float, harmonic: float) -> AudioStreamSample:
	var count := int(duration * MIX_RATE)
	var data := PoolByteArray()
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var ratio := t / duration
		var current_freq: float = lerp(freq, sweep_to, ratio)
		phase += TAU * current_freq / float(MIX_RATE)
		var envelope := 1.0
		if t < attack:
			envelope = t / max(attack, 0.0001)
		elif t > duration - release:
			envelope = max((duration - t) / max(release, 0.0001), 0.0)
		data = _encode(data, _wave_value(waveform, phase, harmonic) * envelope * volume)
	return _make_stream(data, MIX_RATE, false)


func _make_chord(freqs: Array, duration: float, waveform: String, volume: float) -> AudioStreamSample:
	var count := int(duration * MIX_RATE)
	var data := PoolByteArray()
	var attack := 0.02
	var release := 0.08
	var norm := 1.0 / max(float(freqs.size()), 1.0)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var envelope := 1.0
		if t < attack:
			envelope = t / attack
		elif t > duration - release:
			envelope = max((duration - t) / release, 0.0)
		var sample := 0.0
		for freq in freqs:
			sample += _wave_value(waveform, TAU * float(freq) * t, 0.0)
		data = _encode(data, sample * norm * envelope * volume)
	return _make_stream(data, MIX_RATE, false)


func _make_noise(duration: float, volume: float, noise_mix: float, tone_freq: float, sweep_to: float) -> AudioStreamSample:
	var count := int(duration * MIX_RATE)
	var data := PoolByteArray()
	var smooth_noise := 0.0
	var phase := 0.0
	var seed_value := 12345
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var ratio := t / duration
		seed_value = (seed_value * 1103515245 + 12345) & 0x7FFFFFFF
		var raw_noise := (float(seed_value) / 1073741824.0) - 1.0
		smooth_noise = lerp(smooth_noise, raw_noise, 0.18)
		var current_freq: float = lerp(tone_freq, sweep_to, ratio)
		phase += TAU * current_freq / float(MIX_RATE)
		var envelope: float = pow(1.0 - ratio, 2.0)
		var sample := (smooth_noise * noise_mix + sin(phase) * (1.0 - noise_mix)) * envelope
		data = _encode(data, sample * volume)
	return _make_stream(data, MIX_RATE, false)


func _make_melody(freqs: Array, total_duration: float, waveform: String, volume: float) -> AudioStreamSample:
	var count := int(total_duration * MIX_RATE)
	var data := PoolByteArray()
	var note_count := max(freqs.size(), 1)
	var segment := total_duration / float(note_count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var note_index: int = clamp(int(t / segment), 0, note_count - 1)
		var local_t := t - float(note_index) * segment
		var local_ratio := local_t / segment
		var envelope: float = sin(PI * clamp(local_ratio, 0.0, 1.0))
		var freq: float = float(freqs[note_index])
		var phase := TAU * freq * local_t
		data = _encode(data, _wave_value(waveform, phase, 0.12) * envelope * volume)
	return _make_stream(data, MIX_RATE, false)


func _make_ambient(duration: float, volume: float) -> AudioStreamSample:
	var count := int(duration * AMBIENT_RATE)
	var data := PoolByteArray()
	for i in range(count):
		var t := float(i) / float(AMBIENT_RATE)
		var hum := 0.34 * sin(TAU * 55.0 * t) + 0.22 * sin(TAU * 82.5 * t) + 0.14 * sin(TAU * 110.0 * t)
		var wind := (
			0.10 * sin(TAU * 30.0 * t + 0.5 * sin(TAU * 0.25 * t))
			+ 0.08 * sin(TAU * 47.0 * t + 1.3)
			+ 0.05 * sin(TAU * 83.0 * t + 2.1)
			+ 0.04 * sin(TAU * 121.0 * t + 0.7)
		) * (0.7 + 0.3 * sin(TAU * 0.5 * t))
		data = _encode(data, (hum + wind) * volume)
	return _make_stream(data, AMBIENT_RATE, true)


func _make_engine(duration: float, volume: float) -> AudioStreamSample:
	var count := int(duration * ENGINE_RATE)
	var data := PoolByteArray()
	for i in range(count):
		var t := float(i) / float(ENGINE_RATE)
		var pulse := 0.62 + 0.38 * sin(TAU * 30.0 * t)
		var rumble := (
			0.42 * sin(TAU * 60.0 * t)
			+ 0.26 * sin(TAU * 120.0 * t)
			+ 0.16 * sin(TAU * 180.0 * t)
			+ 0.10 * sin(TAU * 240.0 * t + 0.4 * sin(TAU * 30.0 * t))
		)
		data = _encode(data, rumble * pulse * volume)
	return _make_stream(data, ENGINE_RATE, true)


func _create_voice() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.name = "SfxVoice"
	voice.connect("finished", self, "_on_voice_finished", [voice])
	return voice


func _on_voice_finished(voice: AudioStreamPlayer) -> void:
	_voice_pool.release(voice)


func play_sfx(sound_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> bool:
	if not _streams.has(sound_name):
		return false
	var voice = _voice_pool.acquire() as AudioStreamPlayer
	if voice == null:
		return false
	voice.stream = _streams[sound_name]
	voice.volume_db = volume_db - 4.0
	voice.pitch_scale = pitch_scale
	voice.play()
	return true


func start_engine() -> void:
	if _engine_player == null:
		return
	_engine_started = true
	if not _engine_player.playing:
		_engine_player.play()


func update_engine(speed_ratio: float) -> void:
	if _engine_player == null or not _engine_started:
		return
	var ratio: float = clamp(speed_ratio, 0.0, 1.4)
	_engine_player.pitch_scale = lerp(0.65, 2.15, clamp(ratio, 0.0, 1.0))
	_engine_player.volume_db = lerp(-22.0, -8.0, clamp(ratio, 0.0, 1.0))


func stop_engine() -> void:
	_engine_started = false
	if _engine_player != null:
		_engine_player.stop()


func has_stream(sound_name: String) -> bool:
	return _streams.has(sound_name)


func get_stream_names() -> Array:
	return _streams.keys()


func get_sfx_stats() -> Dictionary:
	return {
		"streams": _streams.size(),
		"synthesized_seconds": _synthesized_seconds,
		"voices_created": _voice_pool.get_created_count() if _voice_pool != null else 0,
		"voices_active": _voice_pool.get_in_use_count() if _voice_pool != null else 0,
		"voices_available": _voice_pool.get_available_count() if _voice_pool != null else 0,
		"ambient_playing": _ambient_player.playing if _ambient_player != null else false,
		"engine_started": _engine_started,
	}
