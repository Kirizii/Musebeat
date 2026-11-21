extends Node
## Manages music playback, real-time bass spectrum analysis, and BPM beat tracking.

const MASTER_BUS_NAME: StringName = &"Master"
const SPECTRUM_BUFFER_LENGTH: float = 0.1
const MIN_LINEAR_MAGNITUDE: float = 0.00001
const BASS_RESPONSE_CURVE: float = 1.4
const LOOP_WRAP_THRESHOLD: float = 0.5

@export var bpm: float = 175.0
@export var beat_divisor: float = 2.0
@export var beat_offset_sec: float = 0.0
@export var loop_music: bool = true
@export var bass_min_hz: float = 20.0
@export var bass_max_hz: float = 150.0
@export var min_db: float = 42.0
@export var attack_speed: float = 24.0
@export var release_speed: float = 8.0

var _player: AudioStreamPlayer
var _spectrum: AudioEffectSpectrumAnalyzerInstance
var _bass_level: float = 0.0
var _last_song_beat: int = -1
var _loop_beat_offset: int = 0
var _prev_song_time: float = 0.0
var _beat_progress: float = 0.0


func _ready() -> void:
	_setup_spectrum_analyzer()
	_setup_player()


func _exit_tree() -> void:
	stop_music()
	if _player != null:
		_player.stream = null
	_spectrum = null


func _process(delta: float) -> void:
	_update_bass_level(delta)
	EventBus.bass_pulse.emit(_bass_level)
	_update_beat_tracker()


## Loads and plays an audio track from a resource path, optionally overriding BPM.
func play_track(track_path: String, track_bpm: float = -1.0) -> void:
	if not ResourceLoader.exists(track_path):
		push_warning("AudioManager: Track not found at '%s'." % track_path)
		return

	var stream: AudioStream = load(track_path) as AudioStream
	if stream == null:
		push_warning("AudioManager: Failed to load AudioStream from '%s'." % track_path)
		return

	play_stream(stream, track_bpm)


## Plays the given AudioStream and resets beat tracking state.
func play_stream(stream: AudioStream, track_bpm: float = -1.0) -> void:
	if track_bpm > 0.0:
		bpm = track_bpm

	if stream is AudioStreamOggVorbis:
		var ogg_stream: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
		ogg_stream.loop = loop_music

	_reset_beat_state()
	_player.stream = stream
	_player.play()


## Stops active music playback and resets beat tracking.
func stop_music() -> void:
	_player.stop()
	_reset_beat_state()


## Returns the smoothed normalized bass level in [0.0, 1.0].
func get_bass_level() -> float:
	return _bass_level


## Returns the current monotonically increasing beat index (0-based), or -1 before first beat.
func get_current_beat() -> int:
	if _last_song_beat < 0:
		return -1
	return _loop_beat_offset + _last_song_beat


## Returns normalized progress [0.0, 1.0) toward the next gameplay beat.
func get_beat_progress() -> float:
	return _beat_progress


## Returns duration in seconds of one gameplay beat (accounting for beat_divisor).
func get_gameplay_beat_duration() -> float:
	return (60.0 / maxf(bpm, 1.0)) * maxf(beat_divisor, 0.25)


## Returns true if music is actively playing.
func is_playing() -> bool:
	return _player != null and _player.playing and not _player.stream_paused


func _setup_spectrum_analyzer() -> void:
	var master_idx: int = AudioServer.get_bus_index(MASTER_BUS_NAME)
	if master_idx < 0:
		push_error("AudioManager: Master audio bus not found.")
		return

	var effect_idx: int = -1
	var effect_count: int = AudioServer.get_bus_effect_count(master_idx)
	for i: int in range(effect_count):
		if AudioServer.get_bus_effect(master_idx, i) is AudioEffectSpectrumAnalyzer:
			effect_idx = i
			break

	if effect_idx < 0:
		var analyzer: AudioEffectSpectrumAnalyzer = AudioEffectSpectrumAnalyzer.new()
		analyzer.buffer_length = SPECTRUM_BUFFER_LENGTH
		analyzer.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_2048
		AudioServer.add_bus_effect(master_idx, analyzer)
		effect_idx = AudioServer.get_bus_effect_count(master_idx) - 1

	_spectrum = AudioServer.get_bus_effect_instance(
		master_idx,
		effect_idx
	) as AudioEffectSpectrumAnalyzerInstance


func _setup_player() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.bus = MASTER_BUS_NAME
	add_child(_player)


func _update_bass_level(delta: float) -> void:
	var target_bass: float = 0.0
	if _spectrum != null and is_playing():
		var mag_vec: Vector2 = _spectrum.get_magnitude_for_frequency_range(
			bass_min_hz,
			bass_max_hz,
			AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX
		)
		var magnitude: float = maxf((mag_vec.x + mag_vec.y) * 0.5, MIN_LINEAR_MAGNITUDE)
		var linear_energy: float = clampf((min_db + linear_to_db(magnitude)) / min_db, 0.0, 1.0)
		target_bass = pow(linear_energy, BASS_RESPONSE_CURVE)

	var speed: float = attack_speed if target_bass > _bass_level else release_speed
	_bass_level = clampf(lerpf(_bass_level, target_bass, minf(1.0, delta * speed)), 0.0, 1.0)


func _update_beat_tracker() -> void:
	if not is_playing() or bpm <= 0.0:
		return

	var song_time: float = (
		_player.get_playback_position()
		+ AudioServer.get_time_since_last_mix()
		- AudioServer.get_output_latency()
		+ beat_offset_sec
	)
	if song_time < 0.0:
		return

	var seconds_per_beat: float = get_gameplay_beat_duration()
	if song_time < _prev_song_time - LOOP_WRAP_THRESHOLD:
		_loop_beat_offset += maxi(_last_song_beat + 1, 0)
		_last_song_beat = -1

	_prev_song_time = song_time
	var beat_float: float = song_time / seconds_per_beat
	_beat_progress = fposmod(beat_float, 1.0)

	var song_beat: int = int(floor(beat_float))
	if song_beat > _last_song_beat:
		_last_song_beat = song_beat
		EventBus.beat_hit.emit(_loop_beat_offset + song_beat)


func _reset_beat_state() -> void:
	_last_song_beat = -1
	_loop_beat_offset = 0
	_prev_song_time = 0.0
	_beat_progress = 0.0
