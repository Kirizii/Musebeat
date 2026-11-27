class_name GameHud
extends CanvasLayer
## Minimalist dark sci-fi HUD showing HP, XP/level, survival time, wave, and Beat Combo.

var _hp_bar: ProgressBar
var _hp_label: Label
var _xp_bar: ProgressBar
var _lvl_label: Label
var _time_wave_label: Label
var _combo_panel: PanelContainer
var _combo_label: Label

var _elapsed_sec: float = 0.0
var _wave_number: int = 1


func _ready() -> void:
	layer = 10
	_build_ui()
	_connect_signals()


func _process(delta: float) -> void:
	_elapsed_sec += delta
	_refresh_time_wave()
	if _combo_panel.scale != Vector2.ONE:
		_combo_panel.scale = _combo_panel.scale.lerp(Vector2.ONE, minf(1.0, delta * 12.0))
	if _hp_bar.modulate != Color.WHITE:
		_hp_bar.modulate = _hp_bar.modulate.lerp(Color.WHITE, minf(1.0, delta * 9.0))


func get_elapsed_seconds() -> float:
	return _elapsed_sec


func get_current_wave() -> int:
	return _wave_number


func _build_ui() -> void:
	var root: MarginContainer = MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		root.add_theme_constant_override(side, 20)
	add_child(root)

	var main_col: VBoxContainer = VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 10)
	main_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(main_col)

	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_col.add_child(top_bar)

	top_bar.add_child(_build_vitals_panel())
	var spacer_l: Control = Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer_l)
	top_bar.add_child(_build_time_wave_panel())
	var spacer_r: Control = Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer_r)
	top_bar.add_child(_build_combo_panel())

	var boss_wrap: CenterContainer = CenterContainer.new()
	boss_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_wrap.add_child(BossHpBar.new())
	main_col.add_child(boss_wrap)


func _build_vitals_panel() -> PanelContainer:
	var panel: PanelContainer = _make_sci_fi_panel(Color(0.0, 0.85, 1.0, 0.55), Vector2(270.0, 0.0))
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vbox)

	var hp_row: HBoxContainer = HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hp_row)
	_hp_label = _make_label("HP 100 / 100", 13, Color(0.95, 0.98, 1.0))
	hp_row.add_child(_hp_label)

	_hp_bar = _make_bar(Color(0.95, 0.2, 0.45), 14.0)
	vbox.add_child(_hp_bar)

	var xp_row: HBoxContainer = HBoxContainer.new()
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(xp_row)
	_lvl_label = _make_label("LVL 1   0 / 50 XP", 12, Color(0.55, 0.95, 0.85))
	xp_row.add_child(_lvl_label)

	_xp_bar = _make_bar(Color(0.15, 0.95, 0.72), 9.0)
	_xp_bar.value = 0.0
	vbox.add_child(_xp_bar)
	return panel


func _build_time_wave_panel() -> PanelContainer:
	var panel: PanelContainer = _make_sci_fi_panel(Color(0.45, 0.55, 1.0, 0.45), Vector2(190.0, 0.0))
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_time_wave_label = _make_label("00:00  |  WAVE 1", 15, Color(0.88, 0.94, 1.0))
	_time_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(_time_wave_label)
	return panel


func _build_combo_panel() -> PanelContainer:
	_combo_panel = _make_sci_fi_panel(Color(0.95, 0.7, 0.2, 0.55), Vector2(190.0, 0.0))
	_combo_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_combo_panel.pivot_offset = Vector2(95.0, 22.0)
	_combo_label = _make_label("BEAT COMBO x0", 15, Color(0.7, 0.75, 0.85))
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_panel.add_child(_combo_label)
	return _combo_panel


func _make_sci_fi_panel(border_col: Color, min_size: Vector2) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.09, 0.78)
	style.border_color = border_col
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_bar(fill_col: Color, height_px: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0.0, height_px)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.1, 0.16, 0.95)
	bg.set_corner_radius_all(3)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _make_label(text_val: String, font_size: int, col: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _connect_signals() -> void:
	EventBus.player_hp_changed.connect(_on_hp_changed)
	EventBus.player_healed.connect(_on_player_healed)
	EventBus.player_xp_changed.connect(_on_xp_changed)
	EventBus.combo_changed.connect(_on_combo_changed)
	EventBus.wave_spawned.connect(_on_wave_spawned)

func _on_player_healed(_amount: float) -> void:
	_hp_bar.modulate = Color(0.5, 2.0, 1.1, 1.0)

func _on_hp_changed(current_hp: float, max_hp: float) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = current_hp
	_hp_label.text = "HP %d / %d" % [ceili(current_hp), ceili(max_hp)]

func _on_xp_changed(current_xp: int, xp_to_next: int, level: int) -> void:
	_xp_bar.max_value = float(xp_to_next)
	_xp_bar.value = float(current_xp)
	_lvl_label.text = "LVL %d   %d / %d XP" % [level, current_xp, xp_to_next]

func _on_combo_changed(combo_count: int) -> void:
	_combo_label.text = "BEAT COMBO x%d" % combo_count
	if combo_count > 0:
		_combo_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
		_combo_panel.scale = Vector2(1.14, 1.14)
	else:
		_combo_label.add_theme_color_override("font_color", Color(0.65, 0.72, 0.85))

func _on_wave_spawned(wave_number: int) -> void:
	_wave_number = wave_number
	_refresh_time_wave()


func _refresh_time_wave() -> void:
	var total_sec: int = int(_elapsed_sec)
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	_time_wave_label.text = "%02d:%02d  |  WAVE %d" % [mins, secs, _wave_number]
