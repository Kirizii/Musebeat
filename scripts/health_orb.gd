class_name HealthOrb
extends Area2D
## Neon emerald health cross pickup that restores 20% of player max HP.

const HEAL_RATIO: float = 0.20
const PICKUP_RADIUS: float = 24.0
const BASE_MAGNET_RANGE: float = 125.0
const MAX_PULL_SPEED: float = 680.0
const PULL_ACCEL: float = 1700.0
const DRIFT_FRICTION: float = 340.0
const RING_SEGMENTS: int = 28

var target_player: Player

var _velocity: Vector2 = Vector2.ZERO
var _is_magnetized: bool = false
var _visual_root: Node2D
var _pulse_ring: Line2D
var _pulse_phase: float = 0.0


func _ready() -> void:
	_pulse_phase = randf() * TAU
	var angle: float = randf() * TAU
	_velocity = Vector2(cos(angle), sin(angle)) * randf_range(45.0, 95.0)
	_setup_collision()
	_build_visuals()


func _process(delta: float) -> void:
	_pulse_phase += delta * 5.0
	var s: float = 1.0 + 0.12 * sin(_pulse_phase)
	_visual_root.scale = Vector2.ONE * s
	_pulse_ring.scale = Vector2.ONE * (1.0 + 0.18 * cos(_pulse_phase))

	if target_player == null or not is_instance_valid(target_player):
		_velocity = _velocity.move_toward(Vector2.ZERO, DRIFT_FRICTION * delta)
		global_position += _velocity * delta
		return

	var to_player: Vector2 = target_player.global_position - global_position
	var dist: float = to_player.length()
	if dist <= PICKUP_RADIUS:
		_collect()
		return

	var magnet_range: float = maxf(BASE_MAGNET_RANGE, target_player.get_magnet_radius() * 0.85)
	if dist <= magnet_range:
		_is_magnetized = true

	if _is_magnetized:
		_velocity = _velocity.move_toward((to_player / maxf(dist, 0.001)) * MAX_PULL_SPEED, PULL_ACCEL * delta)
	else:
		_velocity = _velocity.move_toward(Vector2.ZERO, DRIFT_FRICTION * delta)
	global_position += _velocity * delta


func _collect() -> void:
	var restored: float = target_player.heal_percent(HEAL_RATIO)
	var parent_node: Node = get_parent()
	if parent_node != null:
		var fx: FloatingHealFx = FloatingHealFx.new()
		fx.global_position = global_position
		fx.label_text = "+%d HP" % roundi(restored) if restored >= 1.0 else "+HP"
		parent_node.add_child(fx)
	queue_free()


func _setup_collision() -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 13.0
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func _build_visuals() -> void:
	_visual_root = Node2D.new()
	add_child(_visual_root)

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var glow: Sprite2D = Sprite2D.new()
	glow.texture = _create_radial_glow(40)
	glow.modulate = Color(0.25, 1.9, 0.75, 0.7)
	glow.material = add_mat
	_visual_root.add_child(glow)

	_pulse_ring = Line2D.new()
	_pulse_ring.closed = true
	_pulse_ring.width = 2.0
	_pulse_ring.default_color = Color(0.35, 2.2, 0.9, 0.85)
	_pulse_ring.material = add_mat
	var ring_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(RING_SEGMENTS):
		var a: float = (TAU * float(i)) / float(RING_SEGMENTS)
		ring_pts.append(Vector2(cos(a), sin(a)) * 15.0)
	_pulse_ring.points = ring_pts
	_visual_root.add_child(_pulse_ring)

	_visual_root.add_child(_make_cross_bar(Vector2(18.0, 6.0), Color(0.35, 2.3, 0.85, 1.0)))
	_visual_root.add_child(_make_cross_bar(Vector2(6.0, 18.0), Color(0.35, 2.3, 0.85, 1.0)))
	_visual_root.add_child(_make_cross_bar(Vector2(12.0, 3.0), Color(1.7, 2.6, 1.9, 1.0)))
	_visual_root.add_child(_make_cross_bar(Vector2(3.0, 12.0), Color(1.7, 2.6, 1.9, 1.0)))


func _make_cross_bar(bar_size: Vector2, col: Color) -> Polygon2D:
	var hw: float = bar_size.x * 0.5
	var hh: float = bar_size.y * 0.5
	var poly: Polygon2D = Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)
	])
	poly.color = col
	return poly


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
