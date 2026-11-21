class_name GameOverScreen
extends CanvasLayer
## Game Over overlay with run summary and quick Restart button.

var _summary_label: Label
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
	panel.custom_minimum_size = Vector2(360.0, 240.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.11, 0.96)
	style.border_color = Color(1.0, 0.25, 0.55, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "SIGNAL LOST"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.3, 0.55))
	vbox.add_child(title)

	_summary_label = Label.new()
	_summary_label.text = "TIME 00:00  |  WAVE 1"
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_label.add_theme_font_size_override("font_size", 15)
	_summary_label.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	vbox.add_child(_summary_label)

	_restart_btn = Button.new()
	_restart_btn.text = "RESTART"
	_restart_btn.custom_minimum_size = Vector2(180.0, 44.0)
	_restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_restart_btn.add_theme_font_size_override("font_size", 16)
	_restart_btn.pressed.connect(_on_restart_pressed)
	vbox.add_child(_restart_btn)


func _on_player_died() -> void:
	var elapsed: int = int(_hud.get_elapsed_seconds()) if _hud != null else 0
	var wave: int = _hud.get_current_wave() if _hud != null else 1
	var lvl: int = _player.get_stats().level if _player != null else 1
	var best_combo: int = _player.get_stats().best_combo if _player != null else 0
	_summary_label.text = "TIME %02d:%02d   |   WAVE %d\nLEVEL %d   |   BEST COMBO x%d" % [
		elapsed / 60, elapsed % 60, wave, lvl, best_combo
	]
	visible = true
	get_tree().paused = true
	_restart_btn.grab_focus()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
