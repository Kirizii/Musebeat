class_name SfxPool
extends Node
## Pooled AudioStreamPlayer manager supporting custom .wav/.ogg files and AudioStreamGenerator synth.

const POOL_SIZE: int = 12

var _lib: SfxLibrary
var _players: Array[AudioStreamPlayer] = []
var _timers: Array[float] = []
var _cursor: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lib = SfxLibrary.new()
	_lib.preload_all()
	for i: int in range(POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = AudioConfig.SFX_BUS
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)
		_timers.append(-1.0)


func _process(delta: float) -> void:
	for i: int in range(_timers.size()):
		if _timers[i] > 0.0:
			_timers[i] -= delta
			if _timers[i] <= 0.0:
				_timers[i] = -1.0
				_players[i].stop()


func play(sfx_id: StringName) -> void:
	if _players.is_empty() or _lib == null:
		return
	var slot: int = _acquire_slot()
	var p: AudioStreamPlayer = _players[slot]
	p.stop()
	p.pitch_scale = randf_range(0.92, 1.08) if (sfx_id == &"xp_pickup" or sfx_id == &"hit") else 1.0

	var file_stream: AudioStream = _lib.get_file_stream(sfx_id)
	if file_stream != null:
		p.stream = file_stream
		p.play()
		_timers[slot] = -1.0
		return

	var buf: PackedFloat32Array = _lib.get_synth_buffer(sfx_id)
	if buf.is_empty():
		return
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = SfxLibrary.MIX_RATE
	gen.buffer_length = 0.45
	p.stream = gen
	p.play()
	var pb: AudioStreamGeneratorPlayback = p.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb != null:
		var push_count: int = mini(buf.size(), pb.get_frames_available())
		for i: int in range(push_count):
			pb.push_frame(Vector2(buf[i], buf[i]))
	_timers[slot] = (float(buf.size()) / SfxLibrary.MIX_RATE) / maxf(p.pitch_scale, 0.5) + 0.03


func _acquire_slot() -> int:
	for i: int in range(_players.size()):
		if not _players[i].playing:
			return i
	var chosen: int = _cursor
	_cursor = (_cursor + 1) % _players.size()
	return chosen
