class_name FloatingHealFx
extends Node2D
## Green heal particle burst and floating "+HP" text spawned on healing pickups.

var label_text: String = "+HP"
var spawn_particles: bool = true
var text_color: Color = Color(0.4, 1.0, 0.68)
var outline_color: Color = Color(0.02, 0.06, 0.04, 0.9)
var font_size: int = 15


func _ready() -> void:
	z_index = 20
	if spawn_particles:
		_build_particles()
	_build_floating_label()


func _build_particles() -> void:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.4, Color(1.0, 1.0, 1.0, 0.45))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))

	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = 18
	tex.height = 18
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad

	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1.5, 2.5, 1.7, 1.0))
	ramp.add_point(0.35, Color(0.3, 2.2, 0.85, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.15, 1.4, 0.6, 0.0))

	var ramp_tex: GradientTexture1D = GradientTexture1D.new()
	ramp_tex.gradient = ramp

	var proc_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc_mat.spread = 180.0
	proc_mat.initial_velocity_min = 90.0
	proc_mat.initial_velocity_max = 220.0
	proc_mat.gravity = Vector3.ZERO
	proc_mat.damping_min = 280.0
	proc_mat.damping_max = 480.0
	proc_mat.scale_min = 0.45
	proc_mat.scale_max = 1.0
	proc_mat.color_ramp = ramp_tex

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var particles: GPUParticles2D = GPUParticles2D.new()
	particles.amount = 18
	particles.lifetime = 0.45
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.texture = tex
	particles.process_material = proc_mat
	particles.material = add_mat
	particles.emitting = true
	add_child(particles)


func _build_floating_label() -> void:
	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.position = Vector2(-50.0, -24.0)
	lbl.custom_minimum_size = Vector2(100.0, 24.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", text_color)
	lbl.add_theme_color_override("font_outline_color", outline_color)
	lbl.add_theme_constant_override("outline_size", 3)
	add_child(lbl)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "position:y", -54.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)
