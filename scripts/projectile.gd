class_name Projectile
extends Area2D
## High-speed neon projectile with overbright HDR visuals, trail, and offscreen cleanup.

const TRAIL_MAX_POINTS: int = 10
const OFFSCREEN_MARGIN: float = 80.0
const MAX_LIFETIME: float = 3.0
const HIT_KNOCKBACK: float = 120.0

var speed: float = 960.0
var damage: float = 10.0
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
	shape.radius = 6.0
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func _build_visuals() -> void:
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_trail = _create_trail(add_mat)
	add_child(_trail)

	var glow: Sprite2D = Sprite2D.new()
	glow.texture = _create_radial_glow(32)
	glow.modulate = Color(0.35, 1.5, 2.2, 0.7)
	glow.material = add_mat
	add_child(glow)

	var outer_bolt: Polygon2D = Polygon2D.new()
	outer_bolt.polygon = PackedVector2Array([
		Vector2(15.0, 0.0), Vector2(0.0, -4.5), Vector2(-11.0, 0.0), Vector2(0.0, 4.5)
	])
	outer_bolt.color = Color(0.45, 1.85, 2.4, 1.0)
	add_child(outer_bolt)

	var inner_core: Polygon2D = Polygon2D.new()
	inner_core.polygon = PackedVector2Array([
		Vector2(9.0, 0.0), Vector2(0.0, -2.2), Vector2(-5.0, 0.0), Vector2(0.0, 2.2)
	])
	inner_core.color = Color(2.2, 2.5, 2.8, 1.0)
	add_child(inner_core)


func _create_trail(add_mat: CanvasItemMaterial) -> Line2D:
	var trail: Line2D = Line2D.new()
	trail.top_level = true
	trail.z_index = -1
	trail.width = 6.5
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	trail.material = add_mat

	var width_curve: Curve = Curve.new()
	width_curve.add_point(Vector2(0.0, 0.0))
	width_curve.add_point(Vector2(1.0, 1.0))
	trail.width_curve = width_curve

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.1, 0.9, 1.8, 0.0))
	grad.set_color(1, Color(0.5, 1.9, 2.5, 0.95))
	trail.gradient = grad
	return trail


func _create_radial_glow(size_px: int) -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.95))
	grad.add_point(0.45, Color(1.0, 1.0, 1.0, 0.3))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))

	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = size_px
	tex.height = size_px
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex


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
	if body.is_in_group(&"enemies") and body.has_method("take_damage"):
		_has_hit = true
		body.call("take_damage", damage, direction * HIT_KNOCKBACK)
		queue_free()
