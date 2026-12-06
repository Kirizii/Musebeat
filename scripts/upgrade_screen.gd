class_name UpgradeScreen
extends CanvasLayer
## Pause modal offering 3 random roguelike upgrades on level-up.

signal upgrade_selected(upgrade_id: StringName)

const UPGRADE_POOL: Array[Dictionary] = [
	{
		"id": &"speed",
		"title": "Velocity Overdrive",
		"desc": "+18% Move Speed for sharper dodging.",
		"icon": "res://assets/icons/speed.png",
		"color": Color(0.25, 0.9, 1.0),
		"glow_modulate": Color(0.35, 1.65, 2.0, 1.0)
	},
	{
		"id": &"damage",
		"title": "Overcharged Core",
		"desc": "+35% Weapon & Beat-Dash Shockwave Damage.",
		"icon": "res://assets/icons/damage.png",
		"color": Color(1.0, 0.65, 0.2),
		"glow_modulate": Color(1.9, 1.25, 0.3, 1.0)
	},
	{
		"id": &"double_shot",
		"title": "Twin Pulse",
		"desc": "+1 Projectile per beat volley.",
		"icon": "res://assets/icons/double_shot.png",
		"color": Color(0.45, 0.85, 1.0),
		"glow_modulate": Color(0.4, 1.55, 2.0, 1.0)
	},
	{
		"id": &"dash_radius",
		"title": "Resonant Shockwave",
		"desc": "+35% Perfect Beat-Dash Shockwave Radius.",
		"icon": "res://assets/icons/dash_radius.png",
		"color": Color(0.3, 0.95, 1.0),
		"glow_modulate": Color(0.35, 1.7, 2.0, 1.0)
	},
	{
		"id": &"xp_magnet",
		"title": "Gravity Well",
		"desc": "+45% XP Crystal Magnet Range.",
		"icon": "res://assets/icons/Gravity Well.png",
		"color": Color(0.25, 0.95, 0.72),
		"glow_modulate": Color(0.35, 1.85, 1.25, 1.0)
	},
	{
		"id": &"overclocked_core",
		"title": "Overclocked Core",
		"desc": "+25 Max HP and immediately heal 25 HP.",
		"icon": "res://assets/icons/overclocked_core.png",
		"color": Color(0.35, 1.0, 0.6),
		"glow_modulate": Color(0.4, 1.9, 0.9, 1.0)
	},
	{
		"id": &"rhythm_siphon",
		"title": "Rhythm Siphon",
		"desc": "Perfect Beat-Dash hits restore +5 HP (+3 HP per stack).",
		"icon": "res://assets/icons/rhythm_siphon.png",
		"color": Color(0.35, 0.95, 0.85),
		"glow_modulate": Color(0.35, 1.75, 1.55, 1.0)
	}
]

var _cards_row: HBoxContainer
var _subtitle: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	EventBus.level_up_requested.connect(_on_level_up_requested)


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.02, 0.06, 0.78)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

	var title: Label = Label.new()
	title.text = "SYSTEM UPGRADE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	vbox.add_child(title)

	_subtitle = Label.new()
	_subtitle.text = "LEVEL 2 — SELECT 1 MODULE"
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_size_override("font_size", 14)
	_subtitle.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
	vbox.add_child(_subtitle)

	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 18)
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_cards_row)


func _on_level_up_requested(new_level: int) -> void:
	_subtitle.text = "LEVEL %d — SELECT 1 MODULE" % new_level
	_populate_cards()
	visible = true
	get_tree().paused = true
	AudioManager.duck_music()


func _populate_cards() -> void:
	for child: Node in _cards_row.get_children():
		child.queue_free()

	var pool: Array[Dictionary] = UPGRADE_POOL.duplicate()
	pool.shuffle()
	for i: int in range(mini(3, pool.size())):
		_cards_row.add_child(_create_card(pool[i]))


func _create_card(data: Dictionary) -> Button:
	var upgrade_id: StringName = data["id"] as StringName
	var col: Color = data["color"] as Color

	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(220.0, 230.0)
	btn.add_theme_stylebox_override("normal", _card_style(Color(0.05, 0.07, 0.14, 0.95), col, 1))
	btn.add_theme_stylebox_override("hover", _card_style(Color(0.09, 0.13, 0.24, 0.98), col, 2))
	btn.add_theme_stylebox_override("pressed", _card_style(Color(0.14, 0.2, 0.32, 1.0), col, 2))
	btn.pressed.connect(_on_card_pressed.bind(upgrade_id))

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	btn.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	var icon_wrap: CenterContainer = CenterContainer.new()
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_view: UpgradeIconView = UpgradeIconView.new()
	var glow_mod: Color = data.get("glow_modulate", Color(1.4, 1.4, 1.4, 1.0)) as Color
	icon_view.setup(String(data["icon"]), col, glow_mod)
	icon_wrap.add_child(icon_view)
	vbox.add_child(icon_wrap)

	var name_lbl: Label = Label.new()
	name_lbl.text = String(data["title"])
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", col)
	vbox.add_child(name_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = String(data["desc"])
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	vbox.add_child(desc_lbl)
	return btn


func _card_style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(8)
	return s


func _on_card_pressed(upgrade_id: StringName) -> void:
	visible = false
	get_tree().paused = false
	AudioManager.restore_music()
	upgrade_selected.emit(upgrade_id)
