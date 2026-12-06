class_name GameOverScreen
extends CanvasLayer
## Game Over overlay showing run summary, per-track records, and Restart/Menu buttons.

const MAIN_MENU_PATH: String = "res://scenes/main_menu.tscn"

var _new_record_label: Label
var _summary_label: Label
var _record_label: Label
var _restart_btn: Button
var _hud: GameHud
var _player: Player


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	EventBus.player_died.connect(_on_player_died)


func bind_context(hud: GameHud, player: Player) -> void:
	_hud = hud
	_player = player


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.01, 0.05, 0.84)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(420.0, 270.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.11, 0.96)
	style.border_color = Color(1.0, 0.25, 0.55, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "SIGNAL LOST"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.3, 0.55))
	vbox.add_child(title)

	_new_record_label = Label.new()
	_new_record_label.text = "★ NEW RECORD! ★"
	_new_record_label.visible = false
	_new_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_new_record_label.add_theme_font_size_override("font_size", 18)
	_new_record_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	vbox.add_child(_new_record_label)

	_summary_label = Label.new()
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_label.add_theme_font_size_override("font_size", 15)
	_summary_label.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	vbox.add_child(_summary_label)

	_record_label = Label.new()
	_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_record_label.add_theme_font_size_override("font_size", 13)
	_record_label.add_theme_color_override("font_color", Color(0.45, 0.95, 0.85))
	vbox.add_child(_record_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(btn_row)

	_restart_btn = Button.new()
	_restart_btn.text = "RESTART"
	_restart_btn.custom_minimum_size = Vector2(155.0, 42.0)
	_restart_btn.add_theme_font_size_override("font_size", 15)
	_restart_btn.pressed.connect(_on_restart_pressed)
	btn_row.add_child(_restart_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.custom_minimum_size = Vector2(155.0, 42.0)
	menu_btn.add_theme_font_size_override("font_size", 15)
	menu_btn.pressed.connect(_on_main_menu_pressed)
	btn_row.add_child(menu_btn)


func _on_player_died() -> void:
	var elapsed_sec: float = _hud.get_elapsed_seconds() if _hud != null else 0.0
	var wave: int = _hud.get_current_wave() if _hud != null else 1
	var stats: PlayerStats = _player.get_stats() if _player != null else null
	var lvl: int = stats.level if stats != null else 1
	var kills: int = stats.kills if stats != null else 0
	var best_combo: int = stats.best_combo if stats != null else 0

	var res: Dictionary = SaveManager.submit_run(
		AudioManager.get_selected_track_id(), elapsed_sec, kills, best_combo
	)
	var rec: Dictionary = res["record"] as Dictionary
	_new_record_label.visible = bool(res["is_new_record"])
	_summary_label.text = "TIME %s   |   KILLS %d   |   WAVE %d\nLEVEL %d   |   COMBO x%d" % [
		SaveManager.format_time(elapsed_sec), kills, wave, lvl, best_combo
	]
	_record_label.text = "TRACK BEST: %s   •   %d KILLS   •   x%d COMBO" % [
		SaveManager.format_time(float(rec["best_time"])),
		int(rec["best_kills"]),
		int(rec["best_combo"])
	]
	visible = true
	get_tree().paused = true
	AudioManager.duck_music(-18.0, 0.35)
	_restart_btn.grab_focus()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.restore_music(0.05)
	get_tree().reload_current_scene()


func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.stop_music()
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
