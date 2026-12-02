class_name MiniBoss
extends CharacterBody2D
## "Resonance Core" mini-boss with bullet ring, dash, and guaranteed level-up rewards.

const ENEMY_GROUP: StringName = &"enemies"
const BOSS_GROUP: StringName = &"bosses"

const BASE_SPEED: float = 84.0
const DASH_SPEED: float = 540.0
const DASH_DURATION: float = 0.28
const KNOCKBACK_DECAY: float = 1400.0
const BULLET_RING_COUNT: int = 12

var max_hp: float = 520.0
var contact_damage: float = 30.0
var target: Node2D

var _hp: float = 520.0
var _visuals: MiniBossVisuals
var _dash_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _knockback: Vector2 = Vector2.ZERO
var _ring_phase_toggle: bool = false
var _is_dead: bool = false


func _ready() -> void:
	_hp = max_hp
	add_to_group(ENEMY_GROUP)
	add_to_group(BOSS_GROUP)
	_setup_collision()
	_visuals = MiniBossVisuals.new()
	add_child(_visuals)
	EventBus.beat_hit.connect(_on_beat_hit)
	EventBus.boss_spawned.emit("RESONANCE CORE", max_hp)


func _physics_process(delta: float) -> void:
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	if _dash_timer > 0.0:
		_dash_timer = maxf(_dash_timer - delta, 0.0)
		velocity = _dash_dir * DASH_SPEED + _knockback * 0.25
	else:
		var move_dir: Vector2 = Vector2.ZERO
		if target != null and is_instance_valid(target):
			move_dir = (target.global_position - global_position).normalized()
		velocity = move_dir * BASE_SPEED + _knockback
	move_and_slide()


func take_damage(amount: float, knockback_impulse: Vector2 = Vector2.ZERO) -> void:
	if _is_dead:
		return
	_hp = maxf(_hp - amount, 0.0)
	_knockback += knockback_impulse * 0.22
	_visuals.trigger_hit_flash()
	AudioManager.play_sfx(&"hit")
	EventBus.boss_hp_changed.emit(_hp, max_hp)
	if _hp <= 0.0:
		_die()


func get_contact_damage() -> float:
	return contact_damage


func _setup_collision() -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 40.0
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func _on_beat_hit(beat_index: int) -> void:
	_visuals.trigger_beat_pulse(1.18)
	if beat_index <= 0:
		return
	if beat_index % 4 == 0:
		_fire_bullet_ring()
	var mod8: int = beat_index % 8
	if mod8 == 5:
		_visuals.set_telegraph(true)
	elif mod8 == 6:
		_visuals.set_telegraph(false)
		_start_dash()


func _start_dash() -> void:
	if target != null and is_instance_valid(target):
		_dash_dir = (target.global_position - global_position).normalized()
	if _dash_dir == Vector2.ZERO:
		_dash_dir = Vector2.RIGHT
	_dash_timer = DASH_DURATION
	_visuals.trigger_beat_pulse(1.28)


func _fire_bullet_ring() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var offset: float = (TAU / float(BULLET_RING_COUNT * 2)) if _ring_phase_toggle else 0.0
	_ring_phase_toggle = not _ring_phase_toggle
	for i: int in range(BULLET_RING_COUNT):
		var dir: Vector2 = Vector2.RIGHT.rotated(offset + (TAU * float(i)) / float(BULLET_RING_COUNT))
		var proj: EnemyProjectile = EnemyProjectile.new()
		proj.direction = dir
		proj.speed = 235.0
		proj.damage = 14.0
		proj.global_position = global_position + dir * 44.0
		parent_node.add_child(proj)
	_visuals.trigger_beat_pulse(1.26)


func _die() -> void:
	_is_dead = true
	var parent_node: Node = get_parent()
	if parent_node != null:
		for offset_vec: Vector2 in [Vector2(-18.0, -10.0), Vector2(18.0, 10.0)]:
			var vfx: EnemyDeathVfx = EnemyDeathVfx.new()
			vfx.global_position = global_position + offset_vec
			vfx.burst_color = Color(2.4, 0.4, 1.4, 1.0)
			vfx.is_big = true
			parent_node.add_child.call_deferred(vfx)
		var ring_fx: ShockwaveEffect = ShockwaveEffect.new()
		ring_fx.global_position = global_position
		ring_fx.damage = 0.0
		ring_fx.end_radius = 320.0
		parent_node.add_child.call_deferred(ring_fx)
		for side: float in [-28.0, 28.0]:
			var orb: HealthOrb = HealthOrb.new()
			orb.global_position = global_position + Vector2(side, randf_range(-16.0, 16.0))
			orb.target_player = target as Player
			parent_node.add_child.call_deferred(orb)
	if target is Player:
		(target as Player).grant_instant_level_up.call_deferred()
	EventBus.boss_defeated.emit()
	EventBus.enemy_killed.emit(global_position, true)
	queue_free()
