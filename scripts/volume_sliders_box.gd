class_name VolumeSlidersBox
extends VBoxContainer
## Reusable Master / Music / SFX volume slider group for menus.

var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_add_bus_row("MASTER", AudioConfig.MASTER_BUS)
	_add_bus_row("MUSIC", AudioConfig.MUSIC_BUS)
	_add_bus_row("SFX", AudioConfig.SFX_BUS)
	refresh_values()


func refresh_values() -> void:
	for bus_name: StringName in _sliders.keys():
		var val: float = AudioConfig.get_bus_volume_linear(bus_name)
		var slider: HSlider = _sliders[bus_name] as HSlider
		slider.set_value_no_signal(val)
		_update_label(bus_name, val)


func _add_bus_row(title_text: String, bus_name: StringName) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)

	var name_lbl: Label = Label.new()
	name_lbl.text = title_text
	name_lbl.custom_minimum_size = Vector2(68.0, 0.0)
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	row.add_child(name_lbl)

	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.02
	slider.custom_minimum_size = Vector2(170.0, 20.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(_on_slider_changed.bind(bus_name))
	row.add_child(slider)
	_sliders[bus_name] = slider

	var pct_lbl: Label = Label.new()
	pct_lbl.custom_minimum_size = Vector2(42.0, 0.0)
	pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct_lbl.add_theme_font_size_override("font_size", 13)
	pct_lbl.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	row.add_child(pct_lbl)
	_value_labels[bus_name] = pct_lbl


func _on_slider_changed(value: float, bus_name: StringName) -> void:
	AudioConfig.set_bus_volume_linear(bus_name, value)
	_update_label(bus_name, value)


func _update_label(bus_name: StringName, value: float) -> void:
	var lbl: Label = _value_labels[bus_name] as Label
	if lbl != null:
		lbl.text = "%d%%" % roundi(value * 100.0)
