class_name Player
extends CharacterBody2D
## Audio-reactive player controller with inertia movement, mouse aim, Beat-Dash, and stats.

const ACCELERATION: float = 2400.0
const FRICTION: float = 1700.0
const ARENA_MARGIN: float = 28.0
const INVULN_DURATION: float = 0.45

const DASH_SPEED: float = 980.0
const PERFECT_DASH_SPEED: float = 1240.0
const DASH_DURATION: float = 0.14
const DASH_COOLDOWN: float = 0.50
const BEAT_WINDOW_SEC: float = 0.18

var _stats: PlayerStats
var _visuals: PlayerVisuals
var _weapon: WeaponSystem
var _hitbox: Area2D
var _target_aim_angle: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _invuln_timer: float = 0.0
var _is_perfect_dash: bool = false
var _time_since_beat: float = 99.0


func _ready() -> void:
	VfxUtils.ensure_input_actions({
		&"move_up": [KEY_W, KEY_UP], &"move_down": [KEY_S, KEY_DOWN],
		&"move_left": [KEY_A, KEY_LEFT], &"move_right": [KEY_D, KEY_RIGHT],
		&"dash": [KEY_SPACE]
	})
	_add_circle_collider(self, 14.0)
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_add_circle_collider(_hitbox, 16.0)
	add_child(_hitbox)
	_stats = PlayerStats.new()
	add_child(_stats)
	_visuals = PlayerVisuals.new()
	add_child(_visuals)
	_weapon = WeaponSystem.new()
	add_child(_weapon)
	EventBus.beat_hit.connect(_on_beat_hit)
	_stats.emit_initial_state()


func _process(delta: float) -> void:
	_time_since_beat += delta
	_invuln_timer = maxf(_invuln_timer - delta, 0.0)
	_target_aim_angle = _weapon.get_target_aim_angle()
	_visuals.modulate.a = 0.45 if (_invuln_timer > 0.0 and fmod(_invuln_timer, 0.12) > 0.06) else 1.0
	_visuals.update_visuals(
		delta,
		_target_aim_angle,
		_dash_timer > 0.0,
		_dash_timer > 0.0 and _is_perfect_dash,
		_is_within_beat_window()
	)


func _physics_process(delta: float) -> void:
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	_handle_dash_input()
	_update_movement(delta)
	move_and_slide()
	_clamp_to_arena()
	_check_enemy_contact()


func collect_xp(amount: int) -> void:
	_stats.add_xp(amount)

func grant_instant_level_up() -> void:
	_stats.force_level_up()

func heal_percent(ratio: float) -> float:
	return _stats.heal_percent(ratio)

func take_external_damage(amount: float, knockback: Vector2 = Vector2.ZERO) -> void:
	if _invuln_timer > 0.0 or _dash_timer > 0.0 or _stats.is_dead or amount <= 0.0:
		return
	_stats.take_damage(amount)
	_invuln_timer = INVULN_DURATION
	velocity += knockback

func get_magnet_radius() -> float:
	return _stats.magnet_radius

func apply_upgrade(upgrade_id: StringName) -> void:
	_stats.apply_upgrade(upgrade_id, _weapon)

func get_stats() -> PlayerStats:
	return _stats

func _add_circle_collider(parent_node: Node, radius: float) -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = radius
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	parent_node.add_child(collider)


func _check_enemy_contact() -> void:
	if _invuln_timer > 0.0 or _dash_timer > 0.0 or _stats.is_dead:
		return
	for body: Node2D in _hitbox.get_overlapping_bodies():
		if body.is_in_group(&"enemies") and body.has_method("get_contact_damage"):
			var dmg: float = float(body.call("get_contact_damage"))
			if dmg <= 0.0:
				continue
			_stats.take_damage(dmg)
			_invuln_timer = INVULN_DURATION
			var push_dir: Vector2 = (global_position - body.global_position).normalized()
			if push_dir != Vector2.ZERO:
				velocity += push_dir * 320.0
			break


func _handle_dash_input() -> void:
	if _dash_timer > 0.0 or _dash_cooldown > 0.0:
		return
	if not Input.is_action_just_pressed(&"dash"):
		return

	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var dash_dir: Vector2 = input_dir.normalized() if input_dir.length_squared() > 0.01 else Vector2.RIGHT.rotated(_visuals.get_aim_angle())
	_is_perfect_dash = _is_within_beat_window()
	_dash_timer = DASH_DURATION
	_dash_cooldown = DASH_COOLDOWN
	velocity = dash_dir * (PERFECT_DASH_SPEED if _is_perfect_dash else DASH_SPEED)
	_visuals.trigger_ring_pulse(1.65 if _is_perfect_dash else 1.12)
	_stats.record_dash(_is_perfect_dash)

	if _is_perfect_dash:
		_spawn_shockwave()
		_spawn_perfect_popup()
	EventBus.player_dashed.emit(global_position, dash_dir, _is_perfect_dash)


func _update_movement(delta: float) -> void:
	if _dash_timer > 0.0:
		_dash_timer = maxf(_dash_timer - delta, 0.0)
		return
	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input_dir.length_squared() > 0.0:
		velocity = velocity.move_toward(input_dir.normalized() * _stats.move_speed, ACCELERATION * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)


func _clamp_to_arena() -> void:
	var half_bounds: Vector2 = get_viewport_rect().size * 0.5 - Vector2(ARENA_MARGIN, ARENA_MARGIN)
	if half_bounds.x > 0.0 and half_bounds.y > 0.0:
		global_position = global_position.clamp(-half_bounds, half_bounds)


func _spawn_shockwave() -> void:
	var shockwave: ShockwaveEffect = ShockwaveEffect.new()
	shockwave.global_position = global_position
	shockwave.damage = _weapon.projectile_damage * 2.0
	shockwave.end_radius = _stats.shockwave_radius
	if _stats.rhythm_siphon_heal > 0.0:
		shockwave.hit_triggered.connect(_on_shockwave_siphon)
	if get_parent() != null:
		get_parent().add_child(shockwave)

func _on_shockwave_siphon() -> void:
	var restored: float = _stats.heal(_stats.rhythm_siphon_heal)
	if restored <= 0.0 or get_parent() == null:
		return
	var fx: FloatingHealFx = FloatingHealFx.new()
	fx.global_position = global_position
	fx.label_text = "+%d HP" % roundi(restored)
	fx.spawn_particles = false
	get_parent().add_child(fx)

func _spawn_perfect_popup() -> void:
	if get_parent() == null:
		return
	var fx: FloatingHealFx = FloatingHealFx.new()
	fx.global_position = global_position + Vector2(0.0, -14.0)
	fx.label_text = "PERFECT!"
	fx.text_color = Color(1.0, 0.92, 0.35)
	fx.outline_color = Color(0.05, 0.35, 0.45, 0.95)
	fx.font_size = 17
	fx.spawn_particles = false
	get_parent().add_child(fx)

func _is_within_beat_window() -> bool:
	if AudioManager.is_playing() and AudioManager.bpm > 0.0:
		var spb: float = AudioManager.get_gameplay_beat_duration()
		var p: float = AudioManager.get_beat_progress()
		return minf(p, 1.0 - p) * spb <= BEAT_WINDOW_SEC
	return _time_since_beat <= BEAT_WINDOW_SEC

func _on_beat_hit(_beat_index: int) -> void:
	_time_since_beat = 0.0
