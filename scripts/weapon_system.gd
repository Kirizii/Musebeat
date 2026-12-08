class_name WeaponSystem
extends Node2D
## Beat-synchronized weapon module supporting cursor aim or nearest-enemy targeting.

const MUZZLE_OFFSET: float = 22.0
const MUZZLE_FLASH_DURATION: float = 0.085
const ENEMY_GROUP: StringName = &"enemies"
const MULTI_SHOT_SPREAD: float = 0.14

@export var enabled: bool = true
@export var fire_every_n_beats: int = 1
@export var auto_target_nearest_enemy: bool = false
@export var projectile_speed: float = 960.0
@export var projectile_damage: float = 10.0
@export var projectile_count: int = 1

var _muzzle_flash: Node2D
var _flash_timer: float = 0.0


func _ready() -> void:
	_ensure_toggle_action()
	_build_muzzle_flash()
	EventBus.beat_hit.connect(_on_beat_hit)


func _exit_tree() -> void:
	if EventBus.beat_hit.is_connected(_on_beat_hit):
		EventBus.beat_hit.disconnect(_on_beat_hit)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed(&"toggle_auto_aim"):
		auto_target_nearest_enemy = not auto_target_nearest_enemy

	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		var t: float = _flash_timer / MUZZLE_FLASH_DURATION
		_muzzle_flash.modulate.a = t
		_muzzle_flash.scale = Vector2.ONE * lerpf(0.35, 1.15, t)
		if _flash_timer <= 0.0:
			_muzzle_flash.visible = false


## Returns the aim angle toward nearest enemy (if auto-target is on) or mouse cursor.
func get_target_aim_angle() -> float:
	return _get_aim_direction().angle()


func _get_aim_direction() -> Vector2:
	if not is_inside_tree() or get_tree() == null:
		return Vector2.RIGHT

	if auto_target_nearest_enemy:
		var nearest: Node2D = _find_nearest_enemy()
		if nearest != null:
			var to_enemy: Vector2 = nearest.global_position - global_position
			if to_enemy.length_squared() > 1.0:
				return to_enemy.normalized()

	var to_mouse: Vector2 = get_global_mouse_position() - global_position
	if to_mouse.length_squared() > 1.0:
		return to_mouse.normalized()
	return Vector2.RIGHT


func _find_nearest_enemy() -> Node2D:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null

	var nearest: Node2D = null
	var best_dist_sq: float = INF
	for node: Node in tree.get_nodes_in_group(ENEMY_GROUP):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var dist_sq: float = global_position.distance_squared_to(enemy.global_position)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			nearest = enemy
	return nearest


func _on_beat_hit(beat_index: int) -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	if not enabled:
		return
	var interval: int = maxi(fire_every_n_beats, 1)
	if beat_index % interval != 0:
		return
	_fire()


func _fire() -> void:
	var aim_dir: Vector2 = _get_aim_direction()
	var world_root: Node = get_parent().get_parent() if get_parent() != null else null
	if world_root == null:
		return

	var count: int = maxi(projectile_count, 1)
	var base_angle: float = aim_dir.angle()
	for i: int in range(count):
		var offset_idx: float = float(i) - float(count - 1) * 0.5
		var shot_dir: Vector2 = Vector2.RIGHT.rotated(base_angle + offset_idx * MULTI_SHOT_SPREAD)
		var projectile: Projectile = Projectile.new()
		projectile.direction = shot_dir
		projectile.speed = projectile_speed
		projectile.damage = projectile_damage
		projectile.global_position = global_position + shot_dir * MUZZLE_OFFSET
		world_root.add_child(projectile)

	_trigger_muzzle_flash(aim_dir)
	AudioManager.play_sfx(&"shoot")


func _trigger_muzzle_flash(aim_dir: Vector2) -> void:
	_muzzle_flash.position = aim_dir * MUZZLE_OFFSET
	_muzzle_flash.rotation = aim_dir.angle()
	_muzzle_flash.scale = Vector2.ONE * randf_range(0.95, 1.25)
	_muzzle_flash.modulate.a = 1.0
	_muzzle_flash.visible = true
	_flash_timer = MUZZLE_FLASH_DURATION


func _build_muzzle_flash() -> void:
	_muzzle_flash = Node2D.new()
	_muzzle_flash.name = "MuzzleFlash"
	_muzzle_flash.visible = false
	add_child(_muzzle_flash)

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var glow: Sprite2D = Sprite2D.new()
	glow.texture = _create_flash_texture(36)
	glow.modulate = Color(0.8, 2.0, 2.5, 1.0)
	glow.material = add_mat
	_muzzle_flash.add_child(glow)

	var spike_h: Polygon2D = Polygon2D.new()
	spike_h.polygon = PackedVector2Array([
		Vector2(18.0, 0.0), Vector2(0.0, -3.0), Vector2(-6.0, 0.0), Vector2(0.0, 3.0)
	])
	spike_h.color = Color(2.2, 2.5, 2.8, 1.0)
	spike_h.material = add_mat
	_muzzle_flash.add_child(spike_h)

	var spike_v: Polygon2D = Polygon2D.new()
	spike_v.polygon = PackedVector2Array([
		Vector2(3.0, 0.0), Vector2(0.0, -10.0), Vector2(-3.0, 0.0), Vector2(0.0, 10.0)
	])
	spike_v.color = Color(1.6, 2.3, 2.6, 1.0)
	spike_v.material = add_mat
	_muzzle_flash.add_child(spike_v)


func _create_flash_texture(size_px: int) -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.35, Color(1.0, 1.0, 1.0, 0.45))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))

	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = size_px
	tex.height = size_px
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex


func _ensure_toggle_action() -> void:
	if not InputMap.has_action(&"toggle_auto_aim"):
		InputMap.add_action(&"toggle_auto_aim")
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = KEY_TAB
		InputMap.action_add_event(&"toggle_auto_aim", ev)
