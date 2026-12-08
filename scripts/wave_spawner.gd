class_name WaveSpawner
extends Node2D
## Beat-driven wave spawner that spawns enemy clusters off-screen with escalating difficulty.

const SPAWN_MARGIN: float = 64.0
const CLUSTER_SPREAD: float = 70.0
const MAX_ACTIVE_ENEMIES: int = 75
const ENEMY_GROUP: StringName = &"enemies"
const BOSS_GROUP: StringName = &"bosses"

@export var spawn_beat_interval: int = 4
@export var heavy_wave_interval: int = 8
@export var boss_spawn_interval_sec: float = 60.0

var target_player: Node2D
var _elapsed_time: float = 0.0
var _boss_timer: float = 0.0
var _wave_count: int = 0
var _boss_count: int = 0


func _ready() -> void:
	EventBus.beat_hit.connect(_on_beat_hit)


func _exit_tree() -> void:
	if EventBus.beat_hit.is_connected(_on_beat_hit):
		EventBus.beat_hit.disconnect(_on_beat_hit)


func _process(delta: float) -> void:
	_elapsed_time += delta
	_boss_timer += delta
	if _boss_timer >= boss_spawn_interval_sec:
		_boss_timer -= boss_spawn_interval_sec
		_spawn_mini_boss()


func _on_beat_hit(beat_index: int) -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	if beat_index <= 0:
		return
	var interval: int = maxi(spawn_beat_interval, 1)
	if beat_index % interval != 0:
		return
	var is_heavy: bool = (beat_index % maxi(heavy_wave_interval, 1) == 0)
	_spawn_wave(is_heavy)


func _spawn_wave(is_heavy: bool) -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var active_count: int = get_tree().get_nodes_in_group(ENEMY_GROUP).size()
	if active_count >= MAX_ACTIVE_ENEMIES:
		return

	_wave_count += 1
	EventBus.wave_spawned.emit(_wave_count)

	var difficulty: int = int(_elapsed_time / 14.0)
	var group_size: int = mini(3 + difficulty + (2 if is_heavy else 0), 12)
	var allowed: int = mini(group_size, MAX_ACTIVE_ENEMIES - active_count)
	var anchor: Vector2 = _pick_offscreen_anchor()

	var tank_count: int = 0
	if is_heavy:
		tank_count = mini(1 + int(_elapsed_time / 30.0), maxi(allowed / 2, 1))
	elif _elapsed_time >= 20.0 and randf() < 0.35:
		tank_count = 1

	var shooter_count: int = 0
	if _elapsed_time >= 10.0:
		shooter_count = mini(1 + int(_elapsed_time / 35.0), maxi(allowed - tank_count, 0))

	for i: int in range(allowed):
		var enemy: Enemy = Enemy.new()
		if i < tank_count:
			enemy.enemy_type = Enemy.EnemyType.TANK
		elif i < tank_count + shooter_count:
			enemy.enemy_type = Enemy.EnemyType.SHOOTER
		else:
			enemy.enemy_type = Enemy.EnemyType.CHASER
		enemy.target = target_player
		var jitter: Vector2 = Vector2(
			randf_range(-CLUSTER_SPREAD, CLUSTER_SPREAD),
			randf_range(-CLUSTER_SPREAD, CLUSTER_SPREAD)
		)
		enemy.global_position = anchor + jitter
		parent_node.add_child(enemy)


func _spawn_mini_boss() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null or not get_tree().get_nodes_in_group(BOSS_GROUP).is_empty():
		return
	var boss: MiniBoss = MiniBoss.new()
	boss.max_hp = 520.0 + float(_boss_count) * 220.0
	boss.target = target_player
	boss.global_position = _pick_offscreen_anchor()
	parent_node.add_child(boss)
	_boss_count += 1


func _pick_offscreen_anchor() -> Vector2:
	var vp: Viewport = get_viewport()
	var half_size: Vector2 = (
		vp.get_visible_rect().size * 0.5 + Vector2(SPAWN_MARGIN, SPAWN_MARGIN)
		if vp != null
		else Vector2(640.0, 400.0)
	)
	var cam: Camera2D = vp.get_camera_2d() if vp != null else null
	var center: Vector2 = cam.get_screen_center_position() if cam != null else Vector2.ZERO

	var edge: int = randi_range(0, 3)
	match edge:
		0:
			return center + Vector2(randf_range(-half_size.x, half_size.x), -half_size.y)
		1:
			return center + Vector2(randf_range(-half_size.x, half_size.x), half_size.y)
		2:
			return center + Vector2(-half_size.x, randf_range(-half_size.y, half_size.y))
		_:
			return center + Vector2(half_size.x, randf_range(-half_size.y, half_size.y))
