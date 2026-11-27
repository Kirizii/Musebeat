extends Node2D
## Root arena scene controller: HDR glow environment, trauma camera, and reactive background.

const TRAUMA_DECAY: float = 2.2
const SHAKE_FREQUENCY: float = 35.0
const MAX_SHAKE_OFFSET: float = 24.0
const MAX_SHAKE_ROLL: float = 0.035
const BASS_SHAKE_THRESHOLD: float = 0.65
const BASS_SHAKE_SCALE: float = 0.45
const HITSTOP_DURATION: float = 0.03
const HITSTOP_TIME_SCALE: float = 0.02

var _camera: Camera2D
var _player: Player
var _wave_spawner: WaveSpawner
var _hud: GameHud
var _upgrade_screen: UpgradeScreen
var _game_over_screen: GameOverScreen
var _pause_menu: PauseMenu
var _bg_material: ShaderMaterial
var _noise: FastNoiseLite
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _hitstop_active: bool = false


func _ready() -> void:
	ArenaBackdrop.attach_environment(self)
	_bg_material = ArenaBackdrop.attach_background(self)
	_setup_camera()
	_setup_ui()
	_spawn_player()
	_setup_wave_spawner()
	_game_over_screen.bind_context(_hud, _player)
	_pause_menu.bind_screens(_upgrade_screen, _game_over_screen)
	_connect_signals()
	_start_music()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	_update_camera_shake(delta)


## Adds camera shake trauma in the [0.0, 1.0] range.
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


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
	_pause_menu = PauseMenu.new()
	add_child(_pause_menu)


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
	EventBus.boss_defeated.connect(_on_boss_defeated)


func _start_music() -> void:
	AudioManager.play_selected_track()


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

func _on_boss_defeated() -> void:
	add_trauma(0.75)
	_trigger_hitstop(0.05)

func _trigger_hitstop(duration: float) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = HITSTOP_TIME_SCALE
	var timer: SceneTreeTimer = get_tree().create_timer(duration, true, false, true)
	await timer.timeout
	Engine.time_scale = 1.0
	_hitstop_active = false
