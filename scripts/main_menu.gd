extends Node2D
## Main menu over the reactive cyber-grid shader with track selector and volume controls.

const ARENA_SCENE_PATH: String = "res://scenes/main.tscn"

var _bg_material: ShaderMaterial
var _track_title_label: Label
var _track_meta_label: Label
var _track_record_label: Label
var _play_btn: Button


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	ArenaBackdrop.attach_environment(self)
	_bg_material = ArenaBackdrop.attach_background(self)
	var cam: Camera2D = Camera2D.new()
	cam.enabled = true
	add_child(cam)
	_build_ui()
	EventBus.bass_pulse.connect(_on_bass_pulse)
	_refresh_track_display()
	AudioManager.play_selected_track()


func _build_ui() -> void:
	var ui_layer: CanvasLayer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(center)

	var panel: PanelContainer = _make_panel(Color(0.0, 0.85, 1.0, 0.75), Vector2(460.0, 0.0), 26)
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var title: Label = _make_label("MUSEBEAT", 40, Color(0.35, 0.95, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var subtitle: Label = _make_label("AUDIO-REACTIVE CYBER ARENA", 13, Color(0.95, 0.35, 0.85))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(subtitle)

	vbox.add_child(_build_track_selector())
	vbox.add_child(_build_volume_panel())

	_play_btn = _make_button("PLAY", Color(0.2, 0.95, 1.0), 46.0)
	_play_btn.pressed.connect(_on_play_pressed)
	vbox.add_child(_play_btn)

	var quit_btn: Button = _make_button("QUIT", Color(0.95, 0.3, 0.55), 38.0)
	quit_btn.pressed.connect(_on_quit_pressed)
	vbox.add_child(quit_btn)

	_play_btn.grab_focus()


func _build_track_selector() -> PanelContainer:
	var box: PanelContainer = _make_panel(Color(0.85, 0.25, 0.95, 0.55), Vector2.ZERO, 12)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)

	var header: Label = _make_label("SELECT TRACK", 12, Color(0.7, 0.8, 0.95))
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(header)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)

	var prev_btn: Button = _make_button("<", Color(0.85, 0.35, 1.0), 36.0)
	prev_btn.custom_minimum_size = Vector2(40.0, 36.0)
	prev_btn.pressed.connect(_on_change_track.bind(-1))
	row.add_child(prev_btn)

	var info_col: VBoxContainer = VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info_col)

	_track_title_label = _make_label("Track", 16, Color(0.95, 0.98, 1.0))
	_track_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_col.add_child(_track_title_label)

	_track_meta_label = _make_label("175 BPM", 12, Color(0.45, 0.95, 0.85))
	_track_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_col.add_child(_track_meta_label)

	_track_record_label = _make_label("NO RECORD YET", 11, Color(1.0, 0.85, 0.4))
	_track_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_col.add_child(_track_record_label)

	var next_btn: Button = _make_button(">", Color(0.85, 0.35, 1.0), 36.0)
	next_btn.custom_minimum_size = Vector2(40.0, 36.0)
	next_btn.pressed.connect(_on_change_track.bind(1))
	row.add_child(next_btn)
	return box


func _build_volume_panel() -> PanelContainer:
	var box: PanelContainer = _make_panel(Color(0.35, 0.55, 1.0, 0.45), Vector2.ZERO, 12)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	box.add_child(col)
	var lbl: Label = _make_label("AUDIO MIXER", 12, Color(0.7, 0.8, 0.95))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lbl)
	col.add_child(VolumeSlidersBox.new())
	return box


func _make_panel(border_col: Color, min_size: Vector2, pad: int) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = min_size
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.03, 0.04, 0.09, 0.86)
	s.border_color = border_col
	s.set_border_width_all(1)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(pad)
	p.add_theme_stylebox_override("panel", s)
	return p


func _make_button(text_val: String, accent: Color, height_px: float) -> Button:
	var btn: Button = Button.new()
	btn.text = text_val
	btn.custom_minimum_size = Vector2(0.0, height_px)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	for state: String in ["normal", "hover", "pressed"]:
		var s: StyleBoxFlat = StyleBoxFlat.new()
		s.bg_color = Color(0.06, 0.08, 0.16, 0.95) if state == "normal" else Color(0.11, 0.16, 0.28, 0.98)
		s.border_color = accent
		s.set_border_width_all(1 if state == "normal" else 2)
		s.set_corner_radius_all(6)
		btn.add_theme_stylebox_override(state, s)
	return btn


func _make_label(text_val: String, size_px: int, col: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _refresh_track_display() -> void:
	var tracks: Array[Dictionary] = AudioManager.get_tracks()
	var track: Dictionary = AudioManager.get_selected_track()
	if track.is_empty():
		_track_title_label.text = "No Tracks Configured"
		_track_meta_label.text = "-- BPM"
		return
	var bpm_val: float = float(track.get("bpm", 128.0))
	var idx_num: int = AudioManager.selected_track_index + 1
	_track_title_label.text = String(track.get("title", "Unknown"))
	_track_meta_label.text = "%.0f BPM  •  TRACK %d / %d" % [bpm_val, idx_num, tracks.size()]

	var rec: Dictionary = SaveManager.get_track_record(AudioManager.get_selected_track_id())
	var best_t: float = float(rec["best_time"])
	var best_k: int = int(rec["best_kills"])
	var best_c: int = int(rec["best_combo"])
	if best_t <= 0.0 and best_k == 0 and best_c == 0:
		_track_record_label.text = "NO RECORD YET"
	else:
		_track_record_label.text = "BEST: %s  •  %d KILLS  •  x%d COMBO" % [
			SaveManager.format_time(best_t), best_k, best_c
		]


func _on_change_track(delta_idx: int) -> void:
	AudioManager.select_track(AudioManager.selected_track_index + delta_idx)
	_refresh_track_display()
	AudioManager.play_selected_track()


func _on_play_pressed() -> void:
	AudioManager.stop_music()
	get_tree().change_scene_to_file(ARENA_SCENE_PATH)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_bass_pulse(intensity: float) -> void:
	if _bg_material != null:
		_bg_material.set_shader_parameter("bass_intensity", intensity)
