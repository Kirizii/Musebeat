class_name Player
extends CharacterBody2D
## Audio-reactive player controller with inertia movement, mouse aim, and Beat-Dash.

const MOVE_SPEED: float = 360.0
const ACCELERATION: float = 2400.0
const FRICTION: float = 1700.0
const ARENA_MARGIN: float = 28.0

const DASH_SPEED: float = 980.0
const PERFECT_DASH_SPEED: float = 1240.0
const DASH_DURATION: float = 0.14
const DASH_COOLDOWN: float = 0.50
const BEAT_WINDOW_SEC: float = 0.15

var _visuals: PlayerVisuals
var _target_aim_angle: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _is_perfect_dash: bool = false
var _time_since_beat: float = 99.0


func _ready() -> void:
	_ensure_input_actions()
	_setup_collision()
	_visuals = PlayerVisuals.new()
	_visuals.name = "Visuals"
	add_child(_visuals)
	EventBus.beat_hit.connect(_on_beat_hit)


func _process(delta: float) -> void:
	_time_since_beat += delta
	var to_mouse: Vector2 = get_global_mouse_position() - global_position
	if to_mouse.length_squared() > 1.0:
		_target_aim_angle = to_mouse.angle()
	_visuals.update_visuals(
		delta,
		_target_aim_angle,
		_dash_timer > 0.0 and _is_perfect_dash,
		_is_within_beat_window()
	)


func _physics_process(delta: float) -> void:
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	_handle_dash_input()
	_update_movement(delta)
	move_and_slide()
	_clamp_to_arena()


func _setup_collision() -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 14.0
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func _handle_dash_input() -> void:
	if _dash_timer > 0.0 or _dash_cooldown > 0.0:
		return
	if not Input.is_action_just_pressed(&"dash"):
		return

	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var dash_dir: Vector2 = (
		input_dir.normalized()
		if input_dir.length_squared() > 0.01
		else Vector2.RIGHT.rotated(_visuals.get_aim_angle())
	)
	_is_perfect_dash = _is_within_beat_window()
	_dash_timer = DASH_DURATION
	_dash_cooldown = DASH_COOLDOWN
	velocity = dash_dir * (PERFECT_DASH_SPEED if _is_perfect_dash else DASH_SPEED)
	_visuals.trigger_ring_pulse(1.55 if _is_perfect_dash else 1.25)

	if _is_perfect_dash:
		_spawn_shockwave()
	EventBus.player_dashed.emit(global_position, dash_dir, _is_perfect_dash)


func _update_movement(delta: float) -> void:
	if _dash_timer > 0.0:
		_dash_timer = maxf(_dash_timer - delta, 0.0)
		return
	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input_dir.length_squared() > 0.0:
		velocity = velocity.move_toward(input_dir.normalized() * MOVE_SPEED, ACCELERATION * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)


func _clamp_to_arena() -> void:
	var half_bounds: Vector2 = get_viewport_rect().size * 0.5 - Vector2(ARENA_MARGIN, ARENA_MARGIN)
	if half_bounds.x > 0.0 and half_bounds.y > 0.0:
		global_position = global_position.clamp(-half_bounds, half_bounds)


func _spawn_shockwave() -> void:
	var shockwave: ShockwaveEffect = ShockwaveEffect.new()
	shockwave.global_position = global_position
	var parent_node: Node = get_parent()
	if parent_node != null:
		parent_node.add_child(shockwave)


func _is_within_beat_window() -> bool:
	if AudioManager.is_playing() and AudioManager.bpm > 0.0:
		var spb: float = 60.0 / AudioManager.bpm
		var p: float = AudioManager.get_beat_progress()
		return minf(p, 1.0 - p) * spb <= BEAT_WINDOW_SEC
	return _time_since_beat <= BEAT_WINDOW_SEC


func _on_beat_hit(_beat_index: int) -> void:
	_time_since_beat = 0.0


func _ensure_input_actions() -> void:
	var key_bindings: Dictionary = {
		&"move_up": [KEY_W, KEY_UP],
		&"move_down": [KEY_S, KEY_DOWN],
		&"move_left": [KEY_A, KEY_LEFT],
		&"move_right": [KEY_D, KEY_RIGHT],
		&"dash": [KEY_SPACE]
	}
	for action: StringName in key_bindings.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var keys: Array = key_bindings[action]
		for key_code: int in keys:
			var ev: InputEventKey = InputEventKey.new()
			ev.physical_keycode = key_code as Key
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)
