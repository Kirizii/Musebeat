extends Node
## Manages tracks, music playback, spectrum analysis, BPM beats, and SFX dispatch.

const LOOP_WRAP_THRESHOLD: float = 0.5
const MIN_LINEAR_MAGNITUDE: float = 0.00001
const BASS_RESPONSE_CURVE: float = 1.4

const TRACKS: Array[Dictionary] = [
	{ "title": "Cyber Pulse (Foreign)", "path": "res://audio/Foreign.ogg", "bpm": 175.0, "beat_divisor": 2.0, "beat_offset_sec": 0.0 },
	{ "title": "Weirun", "path": "res://audio/Weirun.ogg", "bpm": 180.0, "beat_divisor": 2.0, "beat_offset_sec": 0.0 },
	{ "title": "DigitalForest", "path": "res://audio/DigitalForest.ogg", "bpm": 180.0, "beat_divisor": 2.0, "beat_offset_sec": 0.0 },
	{ "title": "Choneo", "path": "res://audio/Choneo.ogg", "bpm": 140.0, "beat_divisor": 2.0, "beat_offset_sec": 0.0 },
	{ "title": "Aha", "path": "res://audio/Aha.ogg", "bpm": 180.0, "beat_divisor": 2.0, "beat_offset_sec": 0.0 }
]

@export var bpm: float = 175.0
@export var beat_divisor: float = 2.0
@export var beat_offset_sec: float = 0.0
@export var loop_music: bool = true
@export var bass_min_hz: float = 20.0
@export var bass_max_hz: float = 150.0
@export var min_db: float = 42.0
@export var attack_speed: float = 24.0
@export var release_speed: float = 8.0

var selected_track_index: int = 0
var _player: AudioStreamPlayer
var _spectrum: AudioEffectSpectrumAnalyzerInstance
var _sfx_pool: SfxPool
var _duck_tween: Tween
var _bass_level: float = 0.0
var _last_song_beat: int = -1
var _loop_beat_offset: int = 0
var _prev_song_time: float = 0.0
var _beat_progress: float = 0.0


func _ready() -> void:
	AudioConfig.ensure_audio_buses()
	_spectrum = AudioConfig.setup_spectrum_analyzer(AudioConfig.MUSIC_BUS)
	_setup_player()
	_sfx_pool = SfxPool.new()
	_sfx_pool.name = "SfxPool"
	add_child(_sfx_pool)
	EventBus.player_dashed.connect(func(_p: Vector2, _d: Vector2, on_beat: bool) -> void:
		play_sfx(&"perfect_dash" if on_beat else &"dash"))
	EventBus.level_up_requested.connect(func(_lvl: int) -> void: play_sfx(&"level_up"))


func _exit_tree() -> void:
	stop_music()
	if _player != null:
		_player.stream = null
	_spectrum = null


func _process(delta: float) -> void:
	_update_bass_level(delta)
	EventBus.bass_pulse.emit(_bass_level)
	_update_beat_tracker()


func get_tracks() -> Array[Dictionary]:
	return TRACKS

func get_selected_track() -> Dictionary:
	return {} if TRACKS.is_empty() else TRACKS[clampi(selected_track_index, 0, TRACKS.size() - 1)]

func get_selected_track_id() -> String:
	var track: Dictionary = get_selected_track()
	return String(track.get("path", track.get("title", "default")))

func select_track(index: int) -> void:
	if not TRACKS.is_empty():
		selected_track_index = posmod(index, TRACKS.size())


func play_selected_track() -> void:
	var track: Dictionary = get_selected_track()
	if track.is_empty():
		return
	beat_divisor = float(track.get("beat_divisor", 1.0))
	beat_offset_sec = float(track.get("beat_offset_sec", 0.0))
	play_track(String(track.get("path", "")), float(track.get("bpm", 128.0)))


func play_track(track_path: String, track_bpm: float = -1.0) -> void:
	if not ResourceLoader.exists(track_path):
		push_warning("AudioManager: Track not found at '%s'." % track_path)
		return
	var stream: AudioStream = load(track_path) as AudioStream
	if stream != null:
		play_stream(stream, track_bpm)


func play_stream(stream: AudioStream, track_bpm: float = -1.0) -> void:
	if track_bpm > 0.0:
		bpm = track_bpm
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop_music
	_reset_beat_state()
	_kill_duck_tween()
	_player.volume_db = 0.0
	_player.stream_paused = false
	_player.stream = stream
	_player.play()

func stop_music() -> void:
	_kill_duck_tween()
	if _player != null:
		_player.stop()
		_player.stream_paused = false
		_player.volume_db = 0.0
	_reset_beat_state()

func set_music_paused(paused: bool) -> void:
	if _player != null:
		_player.stream_paused = paused

func duck_music(target_db: float = -12.0, duration: float = 0.25) -> void:
	_tween_music_volume(target_db, duration, Tween.EASE_OUT)

func restore_music(duration: float = 0.25) -> void:
	_tween_music_volume(0.0, duration, Tween.EASE_IN_OUT)

func _tween_music_volume(target_db: float, duration: float, ease_type: Tween.EaseType) -> void:
	if _player == null:
		return
	_kill_duck_tween()
	_duck_tween = _player.create_tween()
	_duck_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_duck_tween.tween_property(_player, "volume_db", target_db, duration).set_trans(Tween.TRANS_QUAD).set_ease(ease_type)

func _kill_duck_tween() -> void:
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()


func play_sfx(sfx_id: StringName) -> void:
	if _sfx_pool != null:
		_sfx_pool.play(sfx_id)


func get_bass_level() -> float:
	return _bass_level

func get_current_beat() -> int:
	return -1 if _last_song_beat < 0 else _loop_beat_offset + _last_song_beat

func get_beat_progress() -> float:
	return _beat_progress

func get_gameplay_beat_duration() -> float:
	return (60.0 / maxf(bpm, 1.0)) * maxf(beat_divisor, 0.25)

func is_playing() -> bool:
	return _player != null and _player.playing and not _player.stream_paused


func _setup_player() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.bus = AudioConfig.MUSIC_BUS
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_player)

func _update_bass_level(delta: float) -> void:
	var target_bass: float = 0.0
	if _spectrum != null and is_playing():
		var mag_vec: Vector2 = _spectrum.get_magnitude_for_frequency_range(
			bass_min_hz, bass_max_hz, AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX
		)
		var mag: float = maxf((mag_vec.x + mag_vec.y) * 0.5, MIN_LINEAR_MAGNITUDE)
		target_bass = pow(clampf((min_db + linear_to_db(mag)) / min_db, 0.0, 1.0), BASS_RESPONSE_CURVE)
	var speed: float = attack_speed if target_bass > _bass_level else release_speed
	_bass_level = clampf(lerpf(_bass_level, target_bass, minf(1.0, delta * speed)), 0.0, 1.0)

func _update_beat_tracker() -> void:
	if not is_playing() or bpm <= 0.0:
		return
	var song_time: float = _player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() + beat_offset_sec
	if song_time < 0.0:
		return
	var spb: float = get_gameplay_beat_duration()
	if song_time < _prev_song_time - LOOP_WRAP_THRESHOLD:
		_loop_beat_offset += maxi(_last_song_beat + 1, 0)
		_last_song_beat = -1
	_prev_song_time = song_time
	var beat_float: float = song_time / spb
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
