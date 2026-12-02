class_name XpGem
extends Area2D
## Neon experience crystal dropped by enemies that magnetizes smoothly to the player.

const PICKUP_RADIUS: float = 22.0
const MAX_PULL_SPEED: float = 780.0
const PULL_ACCELERATION: float = 1900.0
const DRIFT_FRICTION: float = 360.0

var xp_value: int = 10
var is_large: bool = false
var target_player: Player

var _velocity: Vector2 = Vector2.ZERO
var _is_magnetized: bool = false
var _visual_root: Node2D
var _bob_phase: float = 0.0


func _ready() -> void:
	_bob_phase = randf() * TAU
	var angle: float = randf() * TAU
	_velocity = Vector2(cos(angle), sin(angle)) * randf_range(55.0, 125.0)
	_setup_collision()
	_build_visuals()


func _process(delta: float) -> void:
	_bob_phase += delta * 4.5
	_visual_root.rotation += (1.8 if not is_large else 1.2) * delta
	_visual_root.scale = Vector2.ONE * (1.0 + 0.08 * sin(_bob_phase))

	if target_player == null or not is_instance_valid(target_player):
		_velocity = _velocity.move_toward(Vector2.ZERO, DRIFT_FRICTION * delta)
		global_position += _velocity * delta
		return

	var to_player: Vector2 = target_player.global_position - global_position
	var dist: float = to_player.length()
	var magnet_radius: float = target_player.get_magnet_radius()

	if dist <= PICKUP_RADIUS:
		target_player.collect_xp(xp_value)
		AudioManager.play_sfx(&"xp_pickup")
		queue_free()
		return

	if dist <= magnet_radius:
		_is_magnetized = true

	if _is_magnetized:
		var pull_dir: Vector2 = to_player / maxf(dist, 0.001)
		_velocity = _velocity.move_toward(pull_dir * MAX_PULL_SPEED, PULL_ACCELERATION * delta)
	else:
		_velocity = _velocity.move_toward(Vector2.ZERO, DRIFT_FRICTION * delta)

	global_position += _velocity * delta


func _setup_collision() -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 12.0 if is_large else 9.0
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func _build_visuals() -> void:
	_visual_root = Node2D.new()
	add_child(_visual_root)

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var outer_color: Color = Color(2.2, 1.65, 0.35, 1.0) if is_large else Color(0.25, 2.0, 1.45, 1.0)
	var scale_mult: float = 1.45 if is_large else 1.0

	var glow: Sprite2D = Sprite2D.new()
	glow.texture = _create_radial_glow(32 if is_large else 24)
	glow.modulate = Color(outer_color.r * 0.6, outer_color.g * 0.6, outer_color.b * 0.6, 0.65)
	glow.material = add_mat
	_visual_root.add_child(glow)

	var outer_crystal: Polygon2D = Polygon2D.new()
	outer_crystal.polygon = PackedVector2Array([
		Vector2(0.0, -9.0 * scale_mult), Vector2(6.5 * scale_mult, 0.0),
		Vector2(0.0, 9.0 * scale_mult), Vector2(-6.5 * scale_mult, 0.0)
	])
	outer_crystal.color = outer_color
	_visual_root.add_child(outer_crystal)

	var core_crystal: Polygon2D = Polygon2D.new()
	core_crystal.polygon = PackedVector2Array([
		Vector2(0.0, -4.5 * scale_mult), Vector2(3.2 * scale_mult, 0.0),
		Vector2(0.0, 4.5 * scale_mult), Vector2(-3.2 * scale_mult, 0.0)
	])
	core_crystal.color = Color(2.2, 2.5, 2.4, 1.0)
	_visual_root.add_child(core_crystal)


func _create_radial_glow(size_px: int) -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.9))
	grad.add_point(0.45, Color(1.0, 1.0, 1.0, 0.25))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))

	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = size_px
	tex.height = size_px
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex
