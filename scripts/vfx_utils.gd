class_name VfxUtils
extends RefCounted
## Shared procedural texture and material helpers for neon 2D entities.


static func create_radial_glow(size_px: int, peak_alpha: float = 0.9) -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, peak_alpha))
	grad.add_point(0.45, Color(1.0, 1.0, 1.0, peak_alpha * 0.3))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))

	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = size_px
	tex.height = size_px
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex


static func ensure_input_actions(key_bindings: Dictionary) -> void:
	for action: StringName in key_bindings.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var keys: Array = key_bindings[action]
		for key_code: int in keys:
			var ev: InputEventKey = InputEventKey.new()
			ev.physical_keycode = key_code as Key
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)
