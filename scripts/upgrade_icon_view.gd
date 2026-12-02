class_name UpgradeIconView
extends Control
## Loads a custom icon from res://assets/icons/ into a neon-tinted TextureRect or draws a placeholder.

const ICON_BASE_DIR: String = "res://assets/icons/"

var upgrade_id: StringName = &"speed"
var accent_color: Color = Color(0.2, 0.9, 1.0, 1.0)
var _texture_rect: TextureRect


func setup(id: StringName, col: Color, card_title: String = "", glow_modulate: Color = Color.WHITE) -> void:
	upgrade_id = id
	accent_color = col
	custom_minimum_size = Vector2(64.0, 64.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _texture_rect != null:
		_texture_rect.queue_free()
		_texture_rect = null

	var loaded_tex: Texture2D = _try_load_icon(id, card_title)
	if loaded_tex != null:
		_texture_rect = TextureRect.new()
		_texture_rect.texture = loaded_tex
		_texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side: String in ["offset_left", "offset_top"]:
			_texture_rect.set(side, 6.0)
		for side: String in ["offset_right", "offset_bottom"]:
			_texture_rect.set(side, -6.0)
		_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_texture_rect.modulate = glow_modulate
		_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_texture_rect)

	queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.05, 0.08, 0.15, 0.95), true)
	draw_rect(rect, Color(accent_color.r, accent_color.g, accent_color.b, 0.65), false, 1.5)

	if _texture_rect != null:
		return

	var c: Vector2 = size * 0.5
	match upgrade_id:
		&"speed":
			_draw_chevron(c + Vector2(-7.0, 0.0), 11.0)
			_draw_chevron(c + Vector2(6.0, 0.0), 11.0)
		&"damage":
			draw_line(c - Vector2(14.0, 0.0), c + Vector2(14.0, 0.0), accent_color, 2.5, true)
			draw_line(c - Vector2(0.0, 14.0), c + Vector2(0.0, 14.0), accent_color, 2.5, true)
			draw_circle(c, 5.5, Color(1.0, 0.95, 0.85, 0.95))
		&"double_shot":
			_draw_bolt(c + Vector2(0.0, -7.0))
			_draw_bolt(c + Vector2(0.0, 7.0))
		&"dash_radius":
			draw_arc(c, 18.0, 0.0, TAU, 32, accent_color, 2.2, true)
			draw_arc(c, 10.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.85), 2.0, true)
		&"xp_magnet":
			draw_arc(c, 14.0, PI * 0.15, PI * 0.85, 24, accent_color, 3.0, true)
			draw_arc(c, 14.0, PI * 1.15, PI * 1.85, 24, accent_color, 3.0, true)
			draw_circle(c, 4.5, Color(0.3, 1.0, 0.8, 0.95))
		&"overclocked_core":
			draw_arc(c, 17.0, 0.0, TAU, 6, accent_color, 2.4, true)
			draw_line(c - Vector2(8.0, 0.0), c + Vector2(8.0, 0.0), Color(0.7, 1.0, 0.8), 3.0, true)
			draw_line(c - Vector2(0.0, 8.0), c + Vector2(0.0, 8.0), Color(0.7, 1.0, 0.8), 3.0, true)
		&"rhythm_siphon":
			draw_arc(c, 15.0, 0.0, TAU, 28, accent_color, 2.2, true)
			var pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(-12.0, 0.0), c + Vector2(-5.0, -9.0),
				c + Vector2(3.0, 9.0), c + Vector2(12.0, 0.0)
			])
			draw_polyline(pts, Color(0.35, 1.0, 0.7), 2.5, true)
		_:
			draw_line(c - Vector2(10.0, 0.0), c + Vector2(10.0, 0.0), accent_color, 3.5, true)
			draw_line(c - Vector2(0.0, 10.0), c + Vector2(0.0, 10.0), accent_color, 3.5, true)


func _draw_chevron(center: Vector2, half_h: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(-5.0, -half_h), center + Vector2(6.0, 0.0), center + Vector2(-5.0, half_h)
	])
	draw_polyline(pts, accent_color, 2.8, true)


func _draw_bolt(center: Vector2) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(-12.0, 0.0), center + Vector2(2.0, -3.5),
		center + Vector2(13.0, 0.0), center + Vector2(2.0, 3.5)
	])
	draw_colored_polygon(pts, accent_color)


func _try_load_icon(id: StringName, card_title: String) -> Texture2D:
	var candidates: Array[String] = []
	if not card_title.is_empty():
		candidates.append(card_title)
	candidates.append(String(id))
	candidates.append("upgrade_%s" % String(id))

	for base_name: String in candidates:
		for ext: String in [".png", ".svg"]:
			var path: String = "%s%s%s" % [ICON_BASE_DIR, base_name, ext]
			if ResourceLoader.exists(path):
				var tex: Texture2D = load(path) as Texture2D
				if tex != null:
					return tex
	return null
