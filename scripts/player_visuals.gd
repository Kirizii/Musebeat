class_name PlayerVisuals
extends Node2D
## Multi-layered procedural neon visuals, trail, and rhythm cue aura for Player.

const RING_RADIUS: float = 23.0
const RING_ROTATION_SPEED: float = 1.9
const TRAIL_MAX_POINTS: int = 22
const AURA_SEGMENTS: int = 40

const BASE_CORE_COLOR: Color = Color(0.35, 1.65, 2.2, 1.0)
const PERFECT_CORE_COLOR: Color = Color(2.2, 1.6, 0.45, 1.0)

var _core_pivot: Node2D
var _outer_body: Polygon2D
var _outer_ring: Node2D
var _rhythm_aura: Line2D
var _trail: Line2D
var _ring_scale: float = 1.0


func _ready() -> void:
	_build_visuals()
	EventBus.beat_hit.connect(_on_beat_hit)


## Updates aim rotation, ring spin, neon trail, and beat-timing aura.
func update_visuals(delta: float, aim_angle: float, is_perfect_dashing: bool, on_beat_window: bool) -> void:
	_core_pivot.rotation = lerp_angle(_core_pivot.rotation, aim_angle, minf(1.0, delta * 24.0))
	_outer_ring.rotation += RING_ROTATION_SPEED * delta
	_ring_scale = lerpf(_ring_scale, 1.0, minf(1.0, delta * 12.0))
	_outer_ring.scale = Vector2.ONE * _ring_scale

	var target_color: Color = PERFECT_CORE_COLOR if is_perfect_dashing else BASE_CORE_COLOR
	_outer_body.color = _outer_body.color.lerp(target_color, minf(1.0, delta * 14.0))

	_trail.add_point(global_position)
	while _trail.get_point_count() > TRAIL_MAX_POINTS:
		_trail.remove_point(0)

	_update_rhythm_aura(on_beat_window)


## Triggers a scale pulse on the rotating outer ring (e.g., on dash).
func trigger_ring_pulse(target_scale: float) -> void:
	_ring_scale = maxf(_ring_scale, target_scale)


## Returns the current smoothed facing angle of the player ship.
func get_aim_angle() -> float:
	return _core_pivot.rotation if _core_pivot != null else 0.0


func _build_visuals() -> void:
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_trail = _create_trail()
	add_child(_trail)

	var glow: Sprite2D = Sprite2D.new()
	glow.texture = _create_radial_glow(96)
	glow.modulate = Color(0.2, 0.95, 1.4, 0.55)
	glow.material = add_mat
	add_child(glow)

	_rhythm_aura = Line2D.new()
	_rhythm_aura.closed = true
	_rhythm_aura.width = 2.0
	_rhythm_aura.material = add_mat
	add_child(_rhythm_aura)
	_update_aura_geometry(36.0)

	_outer_ring = _create_outer_ring(add_mat)
	add_child(_outer_ring)

	_core_pivot = Node2D.new()
	add_child(_core_pivot)

	_outer_body = Polygon2D.new()
	_outer_body.polygon = PackedVector2Array([
		Vector2(18.0, 0.0), Vector2(-10.0, -11.0), Vector2(-5.0, 0.0), Vector2(-10.0, 11.0)
	])
	_outer_body.color = BASE_CORE_COLOR
	_core_pivot.add_child(_outer_body)

	var inner_core: Polygon2D = Polygon2D.new()
	inner_core.polygon = PackedVector2Array([
		Vector2(10.0, 0.0), Vector2(-4.0, -5.0), Vector2(-1.0, 0.0), Vector2(-4.0, 5.0)
	])
	inner_core.color = Color(1.9, 2.2, 2.5, 1.0)
	_core_pivot.add_child(inner_core)


func _create_trail() -> Line2D:
	var trail: Line2D = Line2D.new()
	trail.top_level = true
	trail.z_index = -1
	trail.width = 16.0
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND

	var width_curve: Curve = Curve.new()
	width_curve.add_point(Vector2(0.0, 0.0))
	width_curve.add_point(Vector2(1.0, 1.0))
	trail.width_curve = width_curve

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.0, 0.5, 1.2, 0.0))
	grad.set_color(1, Color(0.35, 1.7, 2.2, 0.85))
	trail.gradient = grad
	return trail


func _create_outer_ring(add_mat: CanvasItemMaterial) -> Node2D:
	var ring_node: Node2D = Node2D.new()
	for seg: int in range(4):
		var arc: Line2D = Line2D.new()
		arc.width = 2.6
		arc.default_color = Color(0.3, 1.6, 2.2, 0.95)
		arc.material = add_mat
		var base_angle: float = float(seg) * (TAU * 0.25)
		var pts: PackedVector2Array = PackedVector2Array()
		for step: int in range(9):
			var a: float = base_angle + lerpf(-0.52, 0.52, float(step) / 8.0)
			pts.append(Vector2(cos(a), sin(a)) * RING_RADIUS)
		arc.points = pts
		ring_node.add_child(arc)
	return ring_node


func _create_radial_glow(size_px: int) -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.9))
	grad.add_point(0.4, Color(1.0, 1.0, 1.0, 0.25))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = size_px
	tex.height = size_px
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex


func _update_rhythm_aura(on_beat_window: bool) -> void:
	var progress: float = AudioManager.get_beat_progress()
	_update_aura_geometry(lerpf(50.0, 26.0, progress))
	if on_beat_window:
		_rhythm_aura.default_color = Color(2.0, 1.45, 0.4, 0.9)
		_rhythm_aura.width = 2.8
	else:
		_rhythm_aura.default_color = Color(0.25, 1.0, 1.4, 0.32)
		_rhythm_aura.width = 1.6


func _update_aura_geometry(radius: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(AURA_SEGMENTS):
		var a: float = (TAU * float(i)) / float(AURA_SEGMENTS)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	_rhythm_aura.points = pts


func _on_beat_hit(_beat_index: int) -> void:
	_ring_scale = 1.38
