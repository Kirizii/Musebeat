class_name EnemyDeathVfx
extends Node2D
## One-shot GPUParticles2D neon explosion spawned when an enemy is destroyed.

var burst_color: Color = Color(2.2, 0.35, 1.0, 1.0)
var is_big: bool = false


func _ready() -> void:
	_spawn_particles()
	var cleanup_timer: SceneTreeTimer = get_tree().create_timer(0.65)
	cleanup_timer.timeout.connect(queue_free)


func _spawn_particles() -> void:
	var tex: GradientTexture2D = _create_glow_dot(20)
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(2.4, 2.4, 2.6, 1.0))
	ramp.add_point(0.25, burst_color)
	ramp.set_color(ramp.get_point_count() - 1, Color(burst_color.r, burst_color.g, burst_color.b, 0.0))

	var ramp_tex: GradientTexture1D = GradientTexture1D.new()
	ramp_tex.gradient = ramp

	var proc_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc_mat.spread = 180.0
	proc_mat.initial_velocity_min = 140.0 if not is_big else 190.0
	proc_mat.initial_velocity_max = 360.0 if not is_big else 520.0
	proc_mat.gravity = Vector3.ZERO
	proc_mat.damping_min = 320.0
	proc_mat.damping_max = 600.0
	proc_mat.scale_min = 0.5 if not is_big else 0.75
	proc_mat.scale_max = 1.15 if not is_big else 1.65
	proc_mat.color_ramp = ramp_tex

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var particles: GPUParticles2D = GPUParticles2D.new()
	particles.amount = 42 if is_big else 22
	particles.lifetime = 0.52 if is_big else 0.40
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.texture = tex
	particles.process_material = proc_mat
	particles.material = add_mat
	particles.emitting = true
	add_child(particles)


func _create_glow_dot(size_px: int) -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.35, Color(1.0, 1.0, 1.0, 0.45))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))

	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = size_px
	tex.height = size_px
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex
