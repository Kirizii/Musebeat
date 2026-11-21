extends Node2D
## Root arena scene controller: HDR glow environment, trauma camera, and reactive background.

const DEFAULT_TRACK_PATH: String = "res://audio/test_track.ogg"
const FALLBACK_TRACK_PATH: String = "res://audio/int_2.ogg"

const TRAUMA_DECAY: float = 2.2
const SHAKE_FREQUENCY: float = 35.0
const MAX_SHAKE_OFFSET: float = 24.0
const MAX_SHAKE_ROLL: float = 0.035
const BASS_SHAKE_THRESHOLD: float = 0.65
const BASS_SHAKE_SCALE: float = 0.45
const HITSTOP_DURATION: float = 0.03
const HITSTOP_TIME_SCALE: float = 0.02

const ARENA_BG_SHADER: Shader = preload("res://shaders/arena_bg.gdshader")

var _camera: Camera2D
var _player: Player
var _wave_spawner: WaveSpawner
var _hud: GameHud
var _upgrade_screen: UpgradeScreen
var _game_over_screen: GameOverScreen
var _bg_material: ShaderMaterial
var _noise: FastNoiseLite
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _hitstop_active: bool = false


func _ready() -> void:
	_setup_environment()
	_setup_background()
	_setup_camera()
	_setup_ui()
	_spawn_player()
	_setup_wave_spawner()
	_game_over_screen.bind_context(_hud, _player)
	_connect_signals()
	_start_music()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	_update_camera_shake(delta)


## Adds camera shake trauma in the [0.0, 1.0] range.
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _setup_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = 0.9
	env.glow_strength = 1.05
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.85
	env.glow_hdr_scale = 2.0
	env.glow_hdr_luminance_cap = 12.0
	var glow_levels: Array[float] = [0.0, 0.6, 0.8, 0.5, 0.25]
	for i: int in range(glow_levels.size()):
		env.set_glow_level(i, glow_levels[i])

	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)


func _setup_background() -> void:
	var bg_layer: CanvasLayer = CanvasLayer.new()
	bg_layer.name = "BackgroundLayer"
	bg_layer.layer = -10
	add_child(bg_layer)

	_bg_material = ShaderMaterial.new()
	_bg_material.shader = ARENA_BG_SHADER

	var bg_rect: ColorRect = ColorRect.new()
	bg_rect.name = "ArenaBackground"
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_rect.material = _bg_material
	bg_layer.add_child(bg_rect)


func _setup_camera() -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = randi()
	_noise.frequency = 0.5

	_camera = Camera2D.new()
	_camera.name = "MainCamera"
	_camera.position = Vector2.ZERO
	_camera.ignore_rotation = false
	_camera.enabled = true
	add_child(_camera)


func _update_camera_shake(delta: float) -> void:
	if _trauma > 0.0:
		_trauma = maxf(_trauma - TRAUMA_DECAY * delta, 0.0)
		_shake_time += delta * SHAKE_FREQUENCY
		var shake: float = _trauma * _trauma
		_camera.offset = Vector2(
			_noise.get_noise_2d(1.0, _shake_time) * MAX_SHAKE_OFFSET * shake,
			_noise.get_noise_2d(100.0, _shake_time) * MAX_SHAKE_OFFSET * shake
		)
		_camera.rotation = _noise.get_noise_2d(200.0, _shake_time) * MAX_SHAKE_ROLL * shake
	elif _camera.offset != Vector2.ZERO or _camera.rotation != 0.0:
		_camera.offset = Vector2.ZERO
		_camera.rotation = 0.0


func _setup_ui() -> void:
	_hud = GameHud.new()
	add_child(_hud)
	_upgrade_screen = UpgradeScreen.new()
	_upgrade_screen.upgrade_selected.connect(_on_upgrade_selected)
	add_child(_upgrade_screen)
	_game_over_screen = GameOverScreen.new()
	add_child(_game_over_screen)


func _spawn_player() -> void:
	_player = Player.new()
	_player.name = "Player"
	_player.position = Vector2.ZERO
	add_child(_player)


func _setup_wave_spawner() -> void:
	_wave_spawner = WaveSpawner.new()
	_wave_spawner.name = "WaveSpawner"
	_wave_spawner.target_player = _player
	add_child(_wave_spawner)


func _connect_signals() -> void:
	EventBus.bass_pulse.connect(_on_bass_pulse)
	EventBus.player_dashed.connect(_on_player_dashed)
	EventBus.enemy_killed.connect(_on_enemy_killed)


func _start_music() -> void:
	if ResourceLoader.exists(DEFAULT_TRACK_PATH):
		AudioManager.play_track(DEFAULT_TRACK_PATH)
	elif ResourceLoader.exists(FALLBACK_TRACK_PATH):
		print("Main: '%s' not found; playing '%s'." % [DEFAULT_TRACK_PATH, FALLBACK_TRACK_PATH])
		AudioManager.play_track(FALLBACK_TRACK_PATH)
	else:
		push_warning("Main: Audio track '%s' not found." % DEFAULT_TRACK_PATH)


func _on_bass_pulse(intensity: float) -> void:
	if _bg_material != null:
		_bg_material.set_shader_parameter("bass_intensity", intensity)

	if intensity > BASS_SHAKE_THRESHOLD:
		var bass_trauma: float = (intensity - BASS_SHAKE_THRESHOLD) * BASS_SHAKE_SCALE
		_trauma = maxf(_trauma, clampf(bass_trauma, 0.0, 0.35))


func _on_player_dashed(_pos: Vector2, _dir: Vector2, is_on_beat: bool) -> void:
	if is_on_beat:
		add_trauma(0.32)


func _on_upgrade_selected(upgrade_id: StringName) -> void:
	if _player != null:
		_player.apply_upgrade(upgrade_id)


func _on_enemy_killed(_pos: Vector2, is_big_kill: bool) -> void:
	add_trauma(0.28 if is_big_kill else 0.12)
	if is_big_kill:
		_trigger_hitstop(HITSTOP_DURATION)


func _trigger_hitstop(duration: float) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = HITSTOP_TIME_SCALE
	var timer: SceneTreeTimer = get_tree().create_timer(duration, true, false, true)
	await timer.timeout
	Engine.time_scale = 1.0
	_hitstop_active = false
