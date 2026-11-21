class_name Enemy
extends CharacterBody2D
## Audio-reactive enemy supporting Chaser (triangle) and Tank (hexagon) archetypes.

enum EnemyType { CHASER, TANK }

const HIT_FLASH_SHADER: Shader = preload("res://shaders/hit_flash.gdshader")
const ENEMY_GROUP: StringName = &"enemies"
const FLASH_DURATION: float = 0.08
const KNOCKBACK_DECAY: float = 1100.0
const TANK_ORB_DROP_CHANCE: float = 0.18
const CHASER_ORB_DROP_CHANCE: float = 0.025

var enemy_type: EnemyType = EnemyType.CHASER
var target: Node2D
var xp_value: int = 10

var _max_hp: float = 20.0
var _hp: float = 20.0
var _move_speed: float = 215.0
var _radius: float = 15.0
var _is_big: bool = false
var _accent_color: Color = Color(2.1, 0.25, 0.85, 1.0)

var _visual_root: Node2D
var _outer_ring: Line2D
var _flash_material: ShaderMaterial
var _flash_timer: float = 0.0
var _beat_scale: float = 1.0
var _knockback: Vector2 = Vector2.ZERO
var _is_dead: bool = false


func _ready() -> void:
	add_to_group(ENEMY_GROUP)
	_apply_type_config()
	_setup_collision()
	_build_visuals()
	EventBus.beat_hit.connect(_on_beat_hit)


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		if _flash_timer <= 0.0 and _flash_material != null:
			_flash_material.set_shader_parameter("flash_amount", 0.0)

	_beat_scale = lerpf(_beat_scale, 1.0, minf(1.0, delta * 10.0))
	_visual_root.scale = Vector2.ONE * _beat_scale
	if _outer_ring != null and _is_big:
		_outer_ring.rotation += 1.1 * delta


func _physics_process(delta: float) -> void:
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	var move_dir: Vector2 = Vector2.ZERO
	if target != null and is_instance_valid(target):
		var to_target: Vector2 = target.global_position - global_position
		if to_target.length_squared() > 1.0:
			move_dir = to_target.normalized()
			if not _is_big:
				_visual_root.rotation = lerp_angle(_visual_root.rotation, move_dir.angle(), minf(1.0, delta * 12.0))

	velocity = move_dir * _move_speed + _knockback
	move_and_slide()


## Applies damage, triggers white hit-flash, knockback, and death on zero HP.
func take_damage(amount: float, knockback_impulse: Vector2 = Vector2.ZERO) -> void:
	if _is_dead:
		return

	_hp -= amount
	_knockback += knockback_impulse
	_flash_timer = FLASH_DURATION
	if _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", 1.0)

	if _hp <= 0.0:
		_die()


func _apply_type_config() -> void:
	if enemy_type == EnemyType.TANK:
		_max_hp = 70.0
		_move_speed = 95.0
		_radius = 25.0
		xp_value = 40
		_is_big = true
		_accent_color = Color(2.2, 0.75, 0.2, 1.0)
	else:
		_max_hp = 20.0
		_move_speed = 215.0
		_radius = 15.0
		xp_value = 10
		_is_big = false
		_accent_color = Color(2.1, 0.25, 0.85, 1.0)
	_hp = _max_hp


func _setup_collision() -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = _radius
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func _build_visuals() -> void:
	_visual_root = Node2D.new()
	add_child(_visual_root)

	_flash_material = ShaderMaterial.new()
	_flash_material.shader = HIT_FLASH_SHADER

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var glow: Sprite2D = Sprite2D.new()
	glow.texture = VfxUtils.create_radial_glow(64 if _is_big else 48, 0.85)
	glow.modulate = Color(_accent_color.r * 0.65, _accent_color.g * 0.65, _accent_color.b * 0.65, 0.5)
	glow.material = add_mat
	_visual_root.add_child(glow)

	var outer_pts: PackedVector2Array = _make_polygon_points(6 if _is_big else 3, _radius)
	var inner_pts: PackedVector2Array = _make_polygon_points(6 if _is_big else 3, _radius * 0.48)

	_outer_ring = Line2D.new()
	_outer_ring.closed = true
	_outer_ring.width = 2.6 if _is_big else 2.0
	_outer_ring.default_color = _accent_color
	_outer_ring.points = _make_polygon_points(6 if _is_big else 3, _radius * 1.18)
	_outer_ring.material = add_mat
	_visual_root.add_child(_outer_ring)

	var body_poly: Polygon2D = Polygon2D.new()
	body_poly.polygon = outer_pts
	body_poly.color = Color(_accent_color.r * 0.72, _accent_color.g * 0.72, _accent_color.b * 0.72, 1.0)
	body_poly.material = _flash_material
	_visual_root.add_child(body_poly)

	var core_poly: Polygon2D = Polygon2D.new()
	core_poly.polygon = inner_pts
	core_poly.color = Color(2.3, 1.8, 1.9, 1.0)
	core_poly.material = _flash_material
	_visual_root.add_child(core_poly)


func _make_polygon_points(sides: int, radius: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(sides):
		var angle: float = (TAU * float(i)) / float(sides)
		pts.append(Vector2(cos(angle), sin(angle)) * radius)
	return pts


func _on_beat_hit(_beat_index: int) -> void:
	_beat_scale = 1.22 if _is_big else 1.30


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
