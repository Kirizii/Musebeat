class_name ArenaBackdrop
extends RefCounted
## Shared setup for the HDR Glow WorldEnvironment and reactive cyber-grid background.

const ARENA_BG_SHADER: Shader = preload("res://shaders/arena_bg.gdshader")


static func attach_environment(parent: Node) -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = 0.9
	env.glow_strength = 1.05
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.85
	env.glow_hdr_scale = 2.0
	env.glow_hdr_luminance_cap = 12.0
	var glow_levels: Array[float] = [0.0, 0.6, 0.8, 0.5, 0.25]
	for i: int in range(glow_levels.size()):
		env.set_glow_level(i, glow_levels[i])

	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	parent.add_child(world_env)


static func attach_background(parent: Node) -> ShaderMaterial:
	var bg_layer: CanvasLayer = CanvasLayer.new()
	bg_layer.name = "BackgroundLayer"
	bg_layer.layer = -10
	parent.add_child(bg_layer)

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = ARENA_BG_SHADER

	var bg_rect: ColorRect = ColorRect.new()
	bg_rect.name = "ArenaBackground"
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_rect.material = mat
	bg_layer.add_child(bg_rect)
	return mat
