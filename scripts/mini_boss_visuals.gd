class_name MiniBossVisuals
extends Node2D
## Multi-ring procedural visuals, hit-flash, and dash telegraph for Resonance Core.

const HIT_FLASH_SHADER: Shader = preload("res://shaders/hit_flash.gdshader")
const FLASH_DURATION: float = 0.08

var _outer_ring: Line2D
var _mid_ring: Node2D
var _inner_core: Polygon2D
var _telegraph_ring: Line2D
var _flash_material: ShaderMaterial

var _flash_timer: float = 0.0
var _beat_scale: float = 1.0
var _telegraph_active: bool = false


func _ready() -> void:
	_build_visuals()


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		if _flash_timer <= 0.0 and _flash_material != null and not _telegraph_active:
			_flash_material.set_shader_parameter("flash_amount", 0.0)

	_beat_scale = lerpf(_beat_scale, 1.0, minf(1.0, delta * 9.0))
	scale = Vector2.ONE * _beat_scale
	_outer_ring.rotation += 0.9 * delta
	_mid_ring.rotation -= 1.65 * delta
	_inner_core.rotation += 2.4 * delta
	if _telegraph_active:
		_telegraph_ring.scale = Vector2.ONE * (1.08 + 0.14 * sin(Time.get_ticks_msec() * 0.02))


func trigger_hit_flash() -> void:
	_flash_timer = FLASH_DURATION
	if _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", 1.0)


func trigger_beat_pulse(target_scale: float) -> void:
	_beat_scale = maxf(_beat_scale, target_scale)


func set_telegraph(active: bool) -> void:
	_telegraph_active = active
	_telegraph_ring.visible = active
	if not active and _flash_material != null and _flash_timer <= 0.0:
		_flash_material.set_shader_parameter("flash_amount", 0.0)
	elif active and _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", 0.55)


func _build_visuals() -> void:
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = HIT_FLASH_SHADER

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var glow: Sprite2D = Sprite2D.new()
	glow.texture = VfxUtils.create_radial_glow(144, 0.9)
	glow.modulate = Color(2.0, 0.25, 1.15, 0.65)
	glow.material = add_mat
	add_child(glow)

	_outer_ring = _make_ring_line(8, 56.0, 3.2, Color(2.2, 0.35, 1.2, 0.95), add_mat)
	add_child(_outer_ring)

	_mid_ring = _make_segmented_ring(44.0, Color(0.5, 1.9, 2.3, 0.9), add_mat)
	add_child(_mid_ring)

	_telegraph_ring = _make_ring_line(16, 66.0, 3.0, Color(2.5, 1.9, 0.4, 0.95), add_mat)
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	var body_poly: Polygon2D = Polygon2D.new()
	body_poly.polygon = _make_poly_pts(8, 38.0, 1.0)
	body_poly.color = Color(1.4, 0.2, 0.78, 1.0)
	body_poly.material = _flash_material
	add_child(body_poly)

	_inner_core = Polygon2D.new()
	_inner_core.polygon = _make_poly_pts(8, 20.0, 0.48)
	_inner_core.color = Color(2.4, 1.5, 2.2, 1.0)
	_inner_core.material = _flash_material
	add_child(_inner_core)


func _make_ring_line(sides: int, r: float, w: float, col: Color, mat: CanvasItemMaterial) -> Line2D:
	var line: Line2D = Line2D.new()
	line.closed = true
	line.width = w
	line.default_color = col
	line.material = mat
	line.points = _make_poly_pts(sides, r, 1.0)
	return line


func _make_segmented_ring(r: float, col: Color, mat: CanvasItemMaterial) -> Node2D:
	var holder: Node2D = Node2D.new()
	for seg: int in range(4):
		var arc: Line2D = Line2D.new()
		arc.width = 3.0
		arc.default_color = col
		arc.material = mat
		var pts: PackedVector2Array = PackedVector2Array()
		var base_a: float = float(seg) * (TAU * 0.25)
		for step: int in range(8):
			pts.append(Vector2.RIGHT.rotated(base_a + lerpf(-0.48, 0.48, float(step) / 7.0)) * r)
		arc.points = pts
		holder.add_child(arc)
	return holder


func _make_poly_pts(sides: int, r: float, alt_scale: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(sides):
		var rad: float = r if (i % 2 == 0) else r * alt_scale
		pts.append(Vector2.RIGHT.rotated((TAU * float(i)) / float(sides)) * rad)
	return pts
