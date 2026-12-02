class_name Enemy
extends CharacterBody2D
## Audio-reactive enemy supporting Chaser, Tank, and Pulse Shooter archetypes.

enum EnemyType { CHASER, TANK, SHOOTER }

const ENEMY_GROUP: StringName = &"enemies"
const KNOCKBACK_DECAY: float = 1100.0
const TANK_ORB_DROP_CHANCE: float = 0.18
const CHASER_ORB_DROP_CHANCE: float = 0.025
const SHOOTER_MIN_DIST: float = 225.0
const SHOOTER_MAX_DIST: float = 325.0
const SHOOTER_SHOT_INTERVAL: int = 4

var enemy_type: EnemyType = EnemyType.CHASER
var target: Node2D
var xp_value: int = 10
var contact_damage: float = 15.0

var _max_hp: float = 20.0
var _hp: float = 20.0
var _move_speed: float = 215.0
var _radius: float = 15.0
var _is_big: bool = false
var _accent_color: Color = Color(2.1, 0.25, 0.85, 1.0)
var _strafe_sign: float = 1.0

var _visuals: EnemyVisuals
var _knockback: Vector2 = Vector2.ZERO
var _is_dead: bool = false


func _ready() -> void:
	add_to_group(ENEMY_GROUP)
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	_apply_type_config()
	_setup_collision()
	_setup_visuals()
	EventBus.beat_hit.connect(_on_beat_hit)


func _physics_process(delta: float) -> void:
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	var move_dir: Vector2 = _compute_move_direction(delta)
	velocity = move_dir * _move_speed + _knockback
	move_and_slide()


## Applies damage, triggers white hit-flash, knockback, and death on zero HP.
func take_damage(amount: float, knockback_impulse: Vector2 = Vector2.ZERO) -> void:
	if _is_dead:
		return
	_hp -= amount
	_knockback += knockback_impulse
	_visuals.trigger_hit_flash()
	AudioManager.play_sfx(&"hit")
	if _hp <= 0.0:
		_die()


func get_contact_damage() -> float:
	return contact_damage


func _compute_move_direction(delta: float) -> Vector2:
	if target == null or not is_instance_valid(target):
		return Vector2.ZERO
	var to_target: Vector2 = target.global_position - global_position
	var dist: float = to_target.length()
	if dist <= 1.0:
		return Vector2.ZERO
	var dir: Vector2 = to_target / dist

	if enemy_type == EnemyType.SHOOTER:
		_visuals.rotation = lerp_angle(_visuals.rotation, dir.angle(), minf(1.0, delta * 10.0))
		if dist > SHOOTER_MAX_DIST:
			return dir
		if dist < SHOOTER_MIN_DIST:
			return -dir
		return Vector2(-dir.y, dir.x) * _strafe_sign * 0.65

	if enemy_type == EnemyType.CHASER:
		_visuals.rotation = lerp_angle(_visuals.rotation, dir.angle(), minf(1.0, delta * 12.0))
	return dir


func _apply_type_config() -> void:
	match enemy_type:
		EnemyType.TANK:
			_max_hp = 70.0
			_move_speed = 95.0
			_radius = 25.0
			xp_value = 40
			contact_damage = 25.0
			_is_big = true
			_accent_color = Color(2.2, 0.75, 0.2, 1.0)
		EnemyType.SHOOTER:
			_max_hp = 30.0
			_move_speed = 165.0
			_radius = 16.0
			xp_value = 20
			contact_damage = 0.0
			_is_big = false
			_accent_color = Color(2.1, 0.22, 1.35, 1.0)
		_:
			_max_hp = 20.0
			_move_speed = 215.0
			_radius = 15.0
			xp_value = 10
			contact_damage = 15.0
			_is_big = false
			_accent_color = Color(2.1, 0.25, 0.85, 1.0)
	_hp = _max_hp


func _setup_collision() -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = _radius
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func _setup_visuals() -> void:
	_visuals = EnemyVisuals.new()
	add_child(_visuals)
	var shape_kind: int = 3
	if enemy_type == EnemyType.TANK:
		shape_kind = 6
	elif enemy_type == EnemyType.SHOOTER:
		shape_kind = 4
	_visuals.setup(shape_kind, _radius, _accent_color, enemy_type != EnemyType.CHASER)


func _on_beat_hit(beat_index: int) -> void:
	_visuals.trigger_beat_pulse(1.22 if _is_big else 1.30)
	if enemy_type != EnemyType.SHOOTER or beat_index <= 0:
		return

	var mod_beat: int = beat_index % SHOOTER_SHOT_INTERVAL
	if mod_beat == SHOOTER_SHOT_INTERVAL - 1:
		_visuals.set_telegraph(true)
	elif mod_beat == 0:
		_visuals.set_telegraph(false)
		_fire_projectile()


func _fire_projectile() -> void:
	if target == null or not is_instance_valid(target) or get_parent() == null:
		return
	var aim_dir: Vector2 = (target.global_position - global_position).normalized()
	if aim_dir == Vector2.ZERO:
		aim_dir = Vector2.RIGHT

	var proj: EnemyProjectile = EnemyProjectile.new()
	proj.direction = aim_dir
	proj.speed = 265.0
	proj.damage = 12.0
	proj.global_position = global_position + aim_dir * (_radius + 8.0)
	get_parent().add_child(proj)
	_knockback -= aim_dir * 45.0


func _die() -> void:
	_is_dead = true
	var parent_node: Node = get_parent()
	if parent_node != null:
		_spawn_death_drops(parent_node)
	EventBus.enemy_killed.emit(global_position, _is_big)
	queue_free()


func _spawn_death_drops(parent_node: Node) -> void:
	var vfx: EnemyDeathVfx = EnemyDeathVfx.new()
	vfx.global_position = global_position
	vfx.burst_color = _accent_color
	vfx.is_big = _is_big
	parent_node.add_child.call_deferred(vfx)

	var gem: XpGem = XpGem.new()
	gem.global_position = global_position
	gem.xp_value = xp_value
	gem.is_large = _is_big
	gem.target_player = target as Player
	parent_node.add_child.call_deferred(gem)

	var drop_chance: float = TANK_ORB_DROP_CHANCE if _is_big else CHASER_ORB_DROP_CHANCE
	if randf() < drop_chance:
		var orb: HealthOrb = HealthOrb.new()
		orb.global_position = global_position + Vector2(randf_range(-12.0, 12.0), randf_range(-12.0, 12.0))
		orb.target_player = target as Player
		parent_node.add_child.call_deferred(orb)
