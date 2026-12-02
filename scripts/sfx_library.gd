class_name SfxLibrary
extends RefCounted
## Loads custom SFX from res://audio/sfx/ or synthesizes procedural PCM waves for AudioStreamGenerator.

const SFX_DIR: String = "res://audio/sfx/"
const MIX_RATE: float = 44100.0
const SFX_IDS: Array[StringName] = [
	&"shoot", &"hit", &"dash", &"perfect_dash", &"xp_pickup", &"level_up", &"player_hurt"
]

var _file_streams: Dictionary = {}
var _synth_buffers: Dictionary = {}


func preload_all() -> void:
	for sfx_id: StringName in SFX_IDS:
		var loaded: AudioStream = _try_load_file(sfx_id)
		if loaded != null:
			_file_streams[sfx_id] = loaded
		else:
			_synth_buffers[sfx_id] = _generate_pcm(sfx_id)


func get_file_stream(sfx_id: StringName) -> AudioStream:
	return _file_streams.get(sfx_id, null) as AudioStream


func get_synth_buffer(sfx_id: StringName) -> PackedFloat32Array:
	if _synth_buffers.has(sfx_id):
		return _synth_buffers[sfx_id] as PackedFloat32Array
	return PackedFloat32Array()


func _try_load_file(sfx_id: StringName) -> AudioStream:
	for ext: String in [".wav", ".ogg"]:
		var path: String = "%s%s%s" % [SFX_DIR, String(sfx_id), ext]
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			if stream != null:
				return stream
	return null


func _generate_pcm(sfx_id: StringName) -> PackedFloat32Array:
	match sfx_id:
		&"shoot":
			return _sweep_wave(0.07, 680.0, 210.0, 0.16, 0.15)
		&"hit":
			return _sweep_wave(0.06, 200.0, 72.0, 0.22, 0.35)
		&"dash":
			return _noise_whoosh(0.11, 0.16)
		&"perfect_dash":
			return _perfect_chord(0.24, 0.24)
		&"xp_pickup":
			return _sweep_wave(0.085, 880.0, 1320.0, 0.15, 0.0)
		&"level_up":
			return _arpeggio([440.0, 554.37, 659.25, 880.0], 0.085, 0.20)
		&"player_hurt":
			return _sweep_wave(0.18, 150.0, 52.0, 0.26, 0.55)
		_:
			return _sweep_wave(0.06, 440.0, 440.0, 0.12, 0.0)


func _sweep_wave(dur: float, f0: float, f1: float, amp: float, grit: float) -> PackedFloat32Array:
	var count: int = int(dur * MIX_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(maxi(count - 1, 1))
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / MIX_RATE
		var env: float = (1.0 - t) * minf(t * 25.0, 1.0)
		var wave: float = sin(phase) + grit * clampf(sin(phase * 2.0) * 0.5, -0.5, 0.5)
		buf[i] = wave * env * amp
	return buf


func _noise_whoosh(dur: float, amp: float) -> PackedFloat32Array:
	var count: int = int(dur * MIX_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	var prev: float = 0.0
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(maxi(count - 1, 1))
		phase += TAU * lerpf(320.0, 120.0, t) / MIX_RATE
		prev = lerpf(prev, randf_range(-1.0, 1.0), 0.18)
		var env: float = (1.0 - t) * minf(t * 18.0, 1.0)
		buf[i] = (prev * 0.65 + sin(phase) * 0.35) * env * amp
	return buf


func _perfect_chord(dur: float, amp: float) -> PackedFloat32Array:
	var count: int = int(dur * MIX_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	var freqs: Array[float] = [110.0, 220.0, 329.63, 440.0]
	var phases: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for i: int in range(count):
		var t: float = float(i) / float(maxi(count - 1, 1))
		var env: float = pow(1.0 - t, 1.4) * minf(t * 30.0, 1.0)
		var mix_val: float = 0.0
		for j: int in range(freqs.size()):
			var f: float = freqs[j] * (0.6 if (j == 0 and t > 0.3) else 1.0)
			phases[j] += TAU * f / MIX_RATE
			mix_val += sin(phases[j])
		buf[i] = (mix_val / float(freqs.size())) * env * amp
	return buf


func _arpeggio(notes: Array[float], note_dur: float, amp: float) -> PackedFloat32Array:
	var note_samples: int = int(note_dur * MIX_RATE)
	var total: int = note_samples * notes.size()
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(total)
	var phase: float = 0.0
	for i: int in range(total):
		var idx: int = mini(i / note_samples, notes.size() - 1)
		var local_t: float = float(i % note_samples) / float(maxi(note_samples - 1, 1))
		phase += TAU * notes[idx] / MIX_RATE
		var env: float = (1.0 - local_t * 0.65) * minf(local_t * 20.0, 1.0)
		buf[i] = sin(phase) * env * amp
	return buf
