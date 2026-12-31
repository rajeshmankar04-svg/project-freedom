extends Node
## Procedural synthesized audio engine for Project Freedom.
## Generates lightweight 16-bit PCM AudioStreamWAV assets in memory (zero external files).

var _sfx_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer
var _engine_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer

var _wav_step: AudioStreamWAV
var _wav_jump: AudioStreamWAV
var _wav_horn: AudioStreamWAV
var _wav_chime: AudioStreamWAV
var _wav_click: AudioStreamWAV
var _wav_crash: AudioStreamWAV
var _wav_engine: AudioStreamWAV
var _wav_rain: AudioStreamWAV
var _wav_ambient: AudioStreamWAV

var _engine_active: bool = false
var _rain_active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx_player = _make_player(0.0)
	_horn_player = _make_player(-3.0)
	_engine_player = _make_player(-16.0)
	_rain_player = _make_player(-18.0)
	_ambient_player = _make_player(-24.0)

	_wav_step = _synth_noise_burst(0.075, 0.28, 0.15)
	_wav_jump = _synth_sweep(180.0, 420.0, 0.14, 0.26)
	_wav_horn = _synth_dual_horn(0.36)
	_wav_chime = _synth_chime()
	_wav_click = _synth_sweep(560.0, 720.0, 0.045, 0.18)
	_wav_crash = _synth_noise_burst(0.28, 0.65, 0.45)
	_wav_engine = _synth_engine_loop(0.5)
	_wav_rain = _synth_rain_loop(1.2)
	_wav_ambient = _synth_ambient_loop(1.6)

	_ambient_player.stream = _wav_ambient
	_ambient_player.play()


func _make_player(vol_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = vol_db
	p.bus = "Master"
	add_child(p)
	return p


func play_step() -> void:
	_sfx_player.stream = _wav_step
	_sfx_player.pitch_scale = randf_range(0.88, 1.15)
	_sfx_player.volume_db = -14.0
	_sfx_player.play()


func play_jump() -> void:
	_sfx_player.stream = _wav_jump
	_sfx_player.pitch_scale = 1.0
	_sfx_player.volume_db = -10.0
	_sfx_player.play()


func play_click() -> void:
	_sfx_player.stream = _wav_click
	_sfx_player.pitch_scale = 1.0
	_sfx_player.volume_db = -12.0
	_sfx_player.play()


func play_chime() -> void:
	_sfx_player.stream = _wav_chime
	_sfx_player.pitch_scale = 1.0
	_sfx_player.volume_db = -5.0
	_sfx_player.play()


func play_crash() -> void:
	_sfx_player.stream = _wav_crash
	_sfx_player.pitch_scale = randf_range(0.85, 1.1)
	_sfx_player.volume_db = -5.0
	_sfx_player.play()


func play_horn(is_bike: bool = false) -> void:
	_horn_player.stream = _wav_horn
	_horn_player.pitch_scale = 1.38 if is_bike else 1.0
	_horn_player.play()


func update_engine(active: bool, speed_ratio: float, is_bike: bool) -> void:
	if not active:
		if _engine_active:
			_engine_active = false
			_engine_player.stop()
		return

	if not _engine_active:
		_engine_active = true
		_engine_player.stream = _wav_engine
		_engine_player.play()

	var base_pitch: float = 1.45 if is_bike else 0.72
	_engine_player.pitch_scale = clampf(base_pitch + absf(speed_ratio) * (1.25 if is_bike else 1.15), 0.55, 2.8)
	_engine_player.volume_db = lerpf(-18.0, -9.0, clampf(absf(speed_ratio), 0.0, 1.0))


func set_rain(enabled: bool) -> void:
	if enabled == _rain_active:
		return
	_rain_active = enabled
	if enabled:
		_rain_player.stream = _wav_rain
		_rain_player.play()
	else:
		_rain_player.stop()


# --- PCM synthesizers ---

func _pack_wav(samples: PackedFloat32Array, mix_rate: int, looped: bool = false) -> AudioStreamWAV:
	var byte_data := PackedByteArray()
	byte_data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		if v < 0:
			v += 65536
		byte_data[i * 2] = v & 0xFF
		byte_data[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = byte_data
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _synth_noise_burst(dur: float, amp: float, lp_alpha: float) -> AudioStreamWAV:
	var sr: int = 16000
	var count: int = int(dur * float(sr))
	var out := PackedFloat32Array()
	out.resize(count)
	var prev: float = 0.0
	for i in range(count):
		var env: float = 1.0 - float(i) / float(count)
		prev = prev + (randf_range(-1.0, 1.0) - prev) * lp_alpha
		out[i] = prev * env * env * amp
	return _pack_wav(out, sr, false)


func _synth_sweep(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var sr: int = 16000
	var count: int = int(dur * float(sr))
	var out := PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var f: float = lerpf(f0, f1, t)
		phase += TAU * f / float(sr)
		var env: float = sin(PI * t)
		out[i] = sin(phase) * env * amp
	return _pack_wav(out, sr, false)


func _synth_dual_horn(dur: float) -> AudioStreamWAV:
	var sr: int = 16000
	var count: int = int(dur * float(sr))
	var out := PackedFloat32Array()
	out.resize(count)
	for i in range(count):
		var t: float = float(i) / float(sr)
		var p: float = float(i) / float(count)
		var env: float = minf(p * 12.0, 1.0) * minf((1.0 - p) * 10.0, 1.0)
		var s: float = (sin(TAU * 415.0 * t) + 0.7 * sin(TAU * 523.0 * t) + 0.25 * sin(TAU * 830.0 * t)) * 0.28
		out[i] = clampf(s * env, -0.9, 0.9)
	return _pack_wav(out, sr, false)


func _synth_chime() -> AudioStreamWAV:
	var sr: int = 16000
	var notes := [523.25, 659.25, 783.99, 1046.5]
	var note_len: int = int(0.11 * float(sr))
	var out := PackedFloat32Array()
	out.resize(note_len * notes.size())
	for n in range(notes.size()):
		var freq: float = notes[n]
		for i in range(note_len):
			var t: float = float(i) / float(sr)
			var env: float = exp(-t * 9.0)
			out[n * note_len + i] = sin(TAU * freq * t) * env * 0.34
	return _pack_wav(out, sr, false)


func _synth_engine_loop(dur: float) -> AudioStreamWAV:
	var sr: int = 16000
	var count: int = int(dur * float(sr))
	var out := PackedFloat32Array()
	out.resize(count)
	for i in range(count):
		var t: float = float(i) / float(sr)
		var s: float = 0.45 * sin(TAU * 56.0 * t) + 0.28 * sin(TAU * 112.0 * t) + 0.14 * sin(TAU * 168.0 * t)
		out[i] = clampf(s * 0.32, -0.8, 0.8)
	return _pack_wav(out, sr, true)


func _synth_rain_loop(dur: float) -> AudioStreamWAV:
	var sr: int = 12000
	var count: int = int(dur * float(sr))
	var out := PackedFloat32Array()
	out.resize(count)
	var lp: float = 0.0
	for i in range(count):
		lp = lp + (randf_range(-1.0, 1.0) - lp) * 0.22
		out[i] = lp * 0.24
	return _pack_wav(out, sr, true)


func _synth_ambient_loop(dur: float) -> AudioStreamWAV:
	var sr: int = 8000
	var count: int = int(dur * float(sr))
	var out := PackedFloat32Array()
	out.resize(count)
	var lp: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(sr)
		lp = lp + (randf_range(-1.0, 1.0) - lp) * 0.05
		var hum: float = 0.06 * sin(TAU * 62.0 * t)
		out[i] = (lp * 0.18 + hum)
	return _pack_wav(out, sr, true)
