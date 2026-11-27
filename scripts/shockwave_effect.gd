class_name ShockwaveEffect
extends Node2D
## Expanding neon shockwave ring and particle burst for Perfect Beat Dash.

signal hit_triggered()

const RING_SEGMENTS: int = 48
const START_RADIUS: float = 18.0
const DURATION: float = 0.42
const ENEMY_GROUP: StringName = &"enemies"

var end_radius: float = 230.0
var damage: float = 20.0
var knockback_force: float = 520.0

var _outer_ring: Line2D
var _inner_ring: Line2D
var _radius: float = START_RADIUS
var _hit_enemy_ids: Dictionary = {}
var _has_triggered_hit: bool = false


func _ready() -> void:
	_build_rings()
	_build_particles()
	_animate_shockwave()


func _build_rings() -> void:
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_outer_ring = Line2D.new()
	_outer_ring.closed = true
	_outer_ring.width = 7.0
	_outer_ring.default_color = Color(0.4, 1.9, 2.4, 1.0)
	_outer_ring.material = add_mat
	add_child(_outer_ring)

	_inner_ring = Line2D.new()
	_inner_ring.closed = true
	_inner_ring.width = 3.5
	_inner_ring.default_color = Color(2.0, 0.5, 2.2, 0.95)
	_inner_ring.material = add_mat
	add_child(_inner_ring)

	_update_ring_points(START_RADIUS)


func _build_particles() -> void:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.35, Color(1.0, 1.0, 1.0, 0.5))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))

	var dot_tex: GradientTexture2D = GradientTexture2D.new()
	dot_tex.width = 24
	dot_tex.height = 24
	dot_tex.fill = GradientTexture2D.FILL_RADIAL
	dot_tex.fill_from = Vector2(0.5, 0.5)
	dot_tex.fill_to = Vector2(0.5, 0.0)
	dot_tex.gradient = grad

	var color_ramp: Gradient = Gradient.new()
	color_ramp.set_color(0, Color(0.6, 2.0, 2.4, 1.0))
	color_ramp.add_point(0.4, Color(1.8, 0.5, 2.2, 0.85))
	color_ramp.set_color(color_ramp.get_point_count() - 1, Color(0.3, 0.8, 1.5, 0.0))

	var ramp_tex: GradientTexture1D = GradientTexture1D.new()
	ramp_tex.gradient = color_ramp

	var proc_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc_mat.spread = 180.0
	proc_mat.initial_velocity_min = 220.0
	proc_mat.initial_velocity_max = 480.0
	proc_mat.gravity = Vector3.ZERO
	proc_mat.damping_min = 450.0
	proc_mat.damping_max = 750.0
	proc_mat.scale_min = 0.45
	proc_mat.scale_max = 1.15
	proc_mat.color_ramp = ramp_tex

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var particles: GPUParticles2D = GPUParticles2D.new()
	particles.amount = 36
	particles.lifetime = 0.45
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.texture = dot_tex
	particles.process_material = proc_mat
	particles.material = add_mat
	particles.emitting = true
	add_child(particles)


func _animate_shockwave() -> void:
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_method(_set_ring_radius, START_RADIUS, end_radius, DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_outer_ring, "width", 1.0, DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_outer_ring, "modulate:a", 0.0, DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(_inner_ring, "modulate:a", 0.0, DURATION * 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.set_parallel(false)
	tween.tween_interval(0.15)
	tween.tween_callback(queue_free)


func _set_ring_radius(new_radius: float) -> void:
	_radius = new_radius
	_update_ring_points(_radius)
	_apply_shockwave_damage(_radius)


func _apply_shockwave_damage(current_radius: float) -> void:
	if damage <= 0.0 or not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var enemy_id: int = enemy.get_instance_id()
		if _hit_enemy_ids.has(enemy_id):
			continue
		var to_enemy: Vector2 = enemy.global_position - global_position
		if to_enemy.length() <= current_radius:
			_hit_enemy_ids[enemy_id] = true
			var push_dir: Vector2 = to_enemy.normalized() if to_enemy.length_squared() > 0.01 else Vector2.RIGHT
			enemy.call("take_damage", damage, push_dir * knockback_force)
			if not _has_triggered_hit:
				_has_triggered_hit = true
				hit_triggered.emit()


func _update_ring_points(radius: float) -> void:
	var outer_pts: PackedVector2Array = PackedVector2Array()
	var inner_pts: PackedVector2Array = PackedVector2Array()
	var inner_r: float = maxf(radius * 0.72, 6.0)
	for i: int in range(RING_SEGMENTS):
		var angle: float = (TAU * float(i)) / float(RING_SEGMENTS)
		var dir: Vector2 = Vector2(cos(angle), sin(angle))
		outer_pts.append(dir * radius)
		inner_pts.append(dir * inner_r)
	_outer_ring.points = outer_pts
	_inner_ring.points = inner_pts
