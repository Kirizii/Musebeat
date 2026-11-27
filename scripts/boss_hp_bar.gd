class_name BossHpBar
extends PanelContainer
## Top-center dark sci-fi boss health bar shown during Mini-Boss encounters.

var _title_label: Label
var _hp_bar: ProgressBar


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(420.0, 0.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_style()
	_build_content()
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_hp_changed.connect(_on_boss_hp_changed)
	EventBus.boss_defeated.connect(_on_boss_defeated)


func _apply_style() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.02, 0.08, 0.86)
	style.border_color = Color(1.0, 0.22, 0.65, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)


func _build_content() -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "RESONANCE CORE"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_size_override("font_size", 13)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.78))
	vbox.add_child(_title_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.04, 0.12, 0.95)
	bg.set_corner_radius_all(3)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.2, 0.6, 1.0)
	fill.set_corner_radius_all(3)
	_hp_bar.add_theme_stylebox_override("background", bg)
	_hp_bar.add_theme_stylebox_override("fill", fill)
	vbox.add_child(_hp_bar)


func _on_boss_spawned(boss_name: String, max_hp: float) -> void:
	_title_label.text = "%s  —  %d / %d" % [boss_name, ceili(max_hp), ceili(max_hp)]
	_hp_bar.max_value = max_hp
	_hp_bar.value = max_hp
	visible = true


func _on_boss_hp_changed(current_hp: float, max_hp: float) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = current_hp
	_title_label.text = "RESONANCE CORE  —  %d / %d" % [ceili(current_hp), ceili(max_hp)]


func _on_boss_defeated() -> void:
	visible = false
