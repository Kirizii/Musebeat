class_name PlayerStats
extends Node
## Tracks player health, nonlinear XP progression, Beat-Dash combo, and upgrades.

const BASE_MOVE_SPEED: float = 360.0
const BASE_MAGNET_RADIUS: float = 140.0
const BASE_SHOCKWAVE_RADIUS: float = 230.0
const OVERCLOCK_HP_BONUS: float = 25.0
const SIPHON_BASE_HEAL: float = 5.0
const SIPHON_STACK_HEAL: float = 3.0

@export var base_xp: int = 160
@export var xp_growth_multiplier: float = 1.4

var max_hp: float = 100.0
var hp: float = 100.0
var level: int = 1
var xp: int = 0
var xp_to_next: int = 170

var move_speed: float = BASE_MOVE_SPEED
var magnet_radius: float = BASE_MAGNET_RADIUS
var shockwave_radius: float = BASE_SHOCKWAVE_RADIUS
var rhythm_siphon_heal: float = 0.0
var perfect_combo: int = 0
var best_combo: int = 0
var kills: int = 0
var is_dead: bool = false


func _ready() -> void:
	xp_to_next = calculate_next_level_xp(level)
	EventBus.enemy_killed.connect(_on_enemy_killed)


func _on_enemy_killed(_pos: Vector2, _is_big: bool) -> void:
	kills += 1


func emit_initial_state() -> void:
	EventBus.player_hp_changed.emit(hp, max_hp)
	EventBus.player_xp_changed.emit(xp, xp_to_next, level)
	EventBus.combo_changed.emit(perfect_combo)


func calculate_next_level_xp(current_level: int) -> int:
	var scaled: float = float(base_xp) * pow(xp_growth_multiplier, float(maxi(current_level - 1, 0)))
	return int(round(scaled)) + (current_level * 10)


func take_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	hp = maxf(hp - amount, 0.0)
	AudioManager.play_sfx(&"player_hurt")
	EventBus.player_hp_changed.emit(hp, max_hp)
	if hp <= 0.0:
		is_dead = true
		EventBus.player_died.emit()


## Restores HP up to max_hp and returns the actual amount healed.
func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var prev_hp: float = hp
	hp = minf(hp + amount, max_hp)
	var restored: float = hp - prev_hp
	EventBus.player_hp_changed.emit(hp, max_hp)
	if restored > 0.0:
		EventBus.player_healed.emit(restored)
	return restored


## Restores a percentage [0.0, 1.0] of max_hp and returns actual HP restored.
func heal_percent(ratio: float) -> float:
	return heal(max_hp * clampf(ratio, 0.0, 1.0))


func add_xp(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	xp += amount
	if xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = calculate_next_level_xp(level)
		EventBus.player_xp_changed.emit(xp, xp_to_next, level)
		EventBus.level_up_requested.emit(level)
	else:
		EventBus.player_xp_changed.emit(xp, xp_to_next, level)


## Grants an immediate guaranteed level-up (e.g., Mini-Boss reward).
func force_level_up() -> void:
	if is_dead:
		return
	level += 1
	xp_to_next = calculate_next_level_xp(level)
	xp = mini(xp, xp_to_next - 1)
	EventBus.player_xp_changed.emit(xp, xp_to_next, level)
	EventBus.level_up_requested.emit(level)


func record_dash(is_perfect: bool) -> void:
	if is_perfect:
		perfect_combo += 1
		best_combo = maxi(best_combo, perfect_combo)
	else:
		perfect_combo = 0
	EventBus.combo_changed.emit(perfect_combo)


func apply_upgrade(upgrade_id: StringName, weapon: WeaponSystem) -> void:
	match upgrade_id:
		&"speed":
			move_speed *= 1.18
		&"damage":
			if weapon != null:
				weapon.projectile_damage *= 1.35
		&"double_shot":
			if weapon != null:
				weapon.projectile_count += 1
		&"dash_radius":
			shockwave_radius *= 1.35
		&"xp_magnet":
			magnet_radius *= 1.45
		&"overclocked_core":
			max_hp += OVERCLOCK_HP_BONUS
			heal(OVERCLOCK_HP_BONUS)
		&"rhythm_siphon":
			if rhythm_siphon_heal <= 0.0:
				rhythm_siphon_heal = SIPHON_BASE_HEAL
			else:
				rhythm_siphon_heal += SIPHON_STACK_HEAL
		&"heal":
			heal(30.0)
