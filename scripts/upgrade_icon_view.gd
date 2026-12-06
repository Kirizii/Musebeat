class_name UpgradeIconView
extends PanelContainer
## Framed TextureRect icon loader for upgrade cards with overbright HDR neon tint.


func setup(icon_path: String, border_color: Color, glow_modulate: Color) -> void:
	custom_minimum_size = Vector2(68.0, 68.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.15, 0.95)
	style.border_color = Color(border_color.r, border_color.g, border_color.b, 0.65)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(6)
	add_theme_stylebox_override("panel", style)

	var rect: TextureRect = TextureRect.new()
	rect.texture = load(icon_path) as Texture2D
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.modulate = glow_modulate
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
