class_name EnemyProjectile
extends Area2D
## Dodgeable crimson-magenta enemy projectile with HDR glow and short neon trail.

const TRAIL_MAX_POINTS: int = 9
const OFFSCREEN_MARGIN: float = 90.0
const MAX_LIFETIME: float = 5.0

var speed: float = 265.0
var damage: float = 12.0
var direction: Vector2 = Vector2.RIGHT

var _trail: Line2D
var _age: float = 0.0
var _has_hit: bool = false


func _ready() -> void:
	rotation = direction.angle()
	_setup_collision()
	_build_visuals()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_trail.add_point(global_position)
	while _trail.get_point_count() > TRAIL_MAX_POINTS:
		_trail.remove_point(0)

	if _age >= MAX_LIFETIME or _is_outside_screen():
		queue_free()


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta


func _setup_collision() -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 6.5
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func _build_visuals() -> void:
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_trail = _create_trail(add_mat)
	add_child(_trail)

	var glow: Sprite2D = Sprite2D.new()
	glow.texture = VfxUtils.create_radial_glow(32, 0.95)
	glow.modulate = Color(2.2, 0.25, 0.65, 0.75)
	glow.material = add_mat
	add_child(glow)

	var outer_orb: Polygon2D = Polygon2D.new()
	outer_orb.polygon = PackedVector2Array([
		Vector2(10.0, 0.0), Vector2(0.0, -7.0), Vector2(-10.0, 0.0), Vector2(0.0, 7.0)
	])
	outer_orb.color = Color(2.4, 0.22, 0.68, 1.0)
	add_child(outer_orb)

	var core: Polygon2D = Polygon2D.new()
	core.polygon = PackedVector2Array([
		Vector2(5.5, 0.0), Vector2(0.0, -3.5), Vector2(-5.5, 0.0), Vector2(0.0, 3.5)
	])
	core.color = Color(2.6, 1.3, 1.6, 1.0)
	add_child(core)


func _create_trail(add_mat: CanvasItemMaterial) -> Line2D:
	var trail: Line2D = Line2D.new()
	trail.top_level = true
	trail.z_index = -1
	trail.width = 6.0
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	trail.material = add_mat

	var width_curve: Curve = Curve.new()
	width_curve.add_point(Vector2(0.0, 0.0))
	width_curve.add_point(Vector2(1.0, 1.0))
	trail.width_curve = width_curve

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.4, 0.1, 0.45, 0.0))
	grad.set_color(1, Color(2.3, 0.3, 0.75, 0.9))
	trail.gradient = grad
	return trail


func _is_outside_screen() -> bool:
	var vp: Viewport = get_viewport()
	if vp == null:
		return false
	var half_size: Vector2 = vp.get_visible_rect().size * 0.5 + Vector2(OFFSCREEN_MARGIN, OFFSCREEN_MARGIN)
	var cam: Camera2D = vp.get_camera_2d()
	var center: Vector2 = cam.get_screen_center_position() if cam != null else Vector2.ZERO
	var offset: Vector2 = (global_position - center).abs()
	return offset.x > half_size.x or offset.y > half_size.y


func _on_body_entered(body: Node2D) -> void:
	if _has_hit:
		return
	if body is Player:
		_has_hit = true
		var player: Player = body as Player
		player.take_external_damage(damage, direction * 180.0)
		queue_free()
