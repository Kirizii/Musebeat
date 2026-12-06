class_name PauseMenu
extends CanvasLayer
## In-game Esc pause overlay with Resume, Restart, Main Menu, and volume sliders.

const MAIN_MENU_PATH: String = "res://scenes/main_menu.tscn"

var _sliders: VolumeSlidersBox
var _resume_btn: Button
var _upgrade_screen: UpgradeScreen
var _game_over_screen: GameOverScreen


func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func bind_screens(upgrade_screen: UpgradeScreen, game_over_screen: GameOverScreen) -> void:
	_upgrade_screen = upgrade_screen
	_game_over_screen = game_over_screen


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _is_blocked_by_other_modal():
		return
	get_viewport().set_input_as_handled()
	_set_paused(not visible)


func _is_blocked_by_other_modal() -> bool:
	if _upgrade_screen != null and _upgrade_screen.visible:
		return true
	if _game_over_screen != null and _game_over_screen.visible:
		return true
	return false


func _set_paused(paused: bool) -> void:
	visible = paused
	get_tree().paused = paused
	AudioManager.set_music_paused(paused)
	if paused:
		_sliders.refresh_values()
		_resume_btn.grab_focus()


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.02, 0.06, 0.78)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.09, 0.94)
	style.border_color = Color(0.25, 0.85, 1.0, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.4, 0.95, 1.0))
	vbox.add_child(title)

	_sliders = VolumeSlidersBox.new()
	vbox.add_child(_sliders)

	_resume_btn = _make_button("Resume", Color(0.25, 0.95, 1.0))
	_resume_btn.pressed.connect(_on_resume_pressed)
	vbox.add_child(_resume_btn)

	var restart_btn: Button = _make_button("Restart", Color(0.85, 0.45, 1.0))
	restart_btn.pressed.connect(_on_restart_pressed)
	vbox.add_child(restart_btn)

	var menu_btn: Button = _make_button("Main Menu", Color(1.0, 0.35, 0.6))
	menu_btn.pressed.connect(_on_main_menu_pressed)
	vbox.add_child(menu_btn)


func _make_button(text_val: String, border_col: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = text_val
	btn.custom_minimum_size = Vector2(0.0, 40.0)
	btn.add_theme_font_size_override("font_size", 15)
	for state: String in ["normal", "hover", "pressed"]:
		var s: StyleBoxFlat = StyleBoxFlat.new()
		s.bg_color = Color(0.06, 0.08, 0.16, 0.95) if state == "normal" else Color(0.11, 0.16, 0.28, 0.98)
		s.border_color = border_col
		s.set_border_width_all(1 if state == "normal" else 2)
		s.set_corner_radius_all(6)
		btn.add_theme_stylebox_override(state, s)
	return btn


func _on_resume_pressed() -> void:
	_set_paused(false)


func _on_restart_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.set_music_paused(false)
	AudioManager.restore_music(0.05)
	get_tree().reload_current_scene()


func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.set_music_paused(false)
	AudioManager.stop_music()
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
