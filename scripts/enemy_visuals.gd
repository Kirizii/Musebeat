class_name EnemyVisuals
extends Node2D
## Multi-layered procedural visuals, hit-flash, and attack telegraph for enemies.

const HIT_FLASH_SHADER: Shader = preload("res://shaders/hit_flash.gdshader")
const FLASH_DURATION: float = 0.08

var _outer_ring: Line2D
var _telegraph_ring: Line2D
var _flash_material: ShaderMaterial
var _flash_timer: float = 0.0
var _beat_scale: float = 1.0
var _is_rotating_ring: bool = false
var _telegraph_active: bool = false
var _telegraph_phase: float = 0.0


func setup(shape_kind: int, radius: float, accent_color: Color, rotate_ring: bool) -> void:
	_is_rotating_ring = rotate_ring
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = HIT_FLASH_SHADER

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var glow: Sprite2D = Sprite2D.new()
	glow.texture = VfxUtils.create_radial_glow(64 if radius >= 22.0 else 48, 0.85)
	glow.modulate = Color(accent_color.r * 0.65, accent_color.g * 0.65, accent_color.b * 0.65, 0.5)
	glow.material = add_mat
	add_child(glow)

	var outer_pts: PackedVector2Array = _build_shape(shape_kind, radius)
	var inner_pts: PackedVector2Array = _build_shape(shape_kind, radius * 0.48)

	_outer_ring = Line2D.new()
	_outer_ring.closed = true
	_outer_ring.width = 2.6 if radius >= 22.0 else 2.0
	_outer_ring.default_color = accent_color
	_outer_ring.points = _build_shape(shape_kind, radius * 1.2)
	_outer_ring.material = add_mat
	add_child(_outer_ring)

	_telegraph_ring = Line2D.new()
	_telegraph_ring.closed = true
	_telegraph_ring.width = 2.4
	_telegraph_ring.default_color = Color(2.5, 2.1, 0.7, 0.95)
	_telegraph_ring.points = _build_shape(8, radius * 1.45)
	_telegraph_ring.material = add_mat
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	var body_poly: Polygon2D = Polygon2D.new()
	body_poly.polygon = outer_pts
	body_poly.color = Color(accent_color.r * 0.72, accent_color.g * 0.72, accent_color.b * 0.72, 1.0)
	body_poly.material = _flash_material
	add_child(body_poly)

	var core_poly: Polygon2D = Polygon2D.new()
	core_poly.polygon = inner_pts
	core_poly.color = Color(2.3, 1.8, 1.9, 1.0)
	core_poly.material = _flash_material
	add_child(core_poly)


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		if _flash_timer <= 0.0 and _flash_material != null and not _telegraph_active:
			_flash_material.set_shader_parameter("flash_amount", 0.0)

	_beat_scale = lerpf(_beat_scale, 1.0, minf(1.0, delta * 10.0))
	scale = Vector2.ONE * _beat_scale
	if _outer_ring != null and _is_rotating_ring:
		_outer_ring.rotation += 1.25 * delta

	if _telegraph_active:
		_telegraph_phase += delta * 22.0
		var pulse: float = 0.45 + 0.45 * sin(_telegraph_phase)
		_telegraph_ring.scale = Vector2.ONE * (1.05 + 0.2 * sin(_telegraph_phase))
		if _flash_material != null and _flash_timer <= 0.0:
			_flash_material.set_shader_parameter("flash_amount", pulse)


func trigger_hit_flash() -> void:
	_flash_timer = FLASH_DURATION
	if _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", 1.0)


func trigger_beat_pulse(target_scale: float) -> void:
	_beat_scale = maxf(_beat_scale, target_scale)


func set_telegraph(active: bool) -> void:
	_telegraph_active = active
	_telegraph_ring.visible = active
	if active:
		_beat_scale = 1.35
	elif _flash_material != null and _flash_timer <= 0.0:
		_flash_material.set_shader_parameter("flash_amount", 0.0)


func _build_shape(shape_kind: int, radius: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	if shape_kind == 4:
		for i: int in range(8):
			var angle: float = (TAU * float(i)) / 8.0
			var r: float = radius if (i % 2 == 0) else radius * 0.52
			pts.append(Vector2(cos(angle), sin(angle)) * r)
		return pts
	for i: int in range(shape_kind):
		var angle: float = (TAU * float(i)) / float(shape_kind)
		pts.append(Vector2(cos(angle), sin(angle)) * radius)
	return pts
