extends Node
## Global event bus for decoupled communication between game systems.

@warning_ignore("unused_signal")
signal beat_hit(beat_index: int)

@warning_ignore("unused_signal")
signal bass_pulse(intensity: float)

@warning_ignore("unused_signal")
signal enemy_killed(position: Vector2, is_big_kill: bool)

@warning_ignore("unused_signal")
signal player_dashed(position: Vector2, direction: Vector2, is_on_beat: bool)

@warning_ignore("unused_signal")
signal player_hp_changed(current_hp: float, max_hp: float)

@warning_ignore("unused_signal")
signal player_healed(amount: float)

@warning_ignore("unused_signal")
signal player_xp_changed(current_xp: int, xp_to_next: int, level: int)

@warning_ignore("unused_signal")
signal combo_changed(combo_count: int)

@warning_ignore("unused_signal")
signal wave_spawned(wave_number: int)

@warning_ignore("unused_signal")
signal level_up_requested(new_level: int)

@warning_ignore("unused_signal")
signal player_died()

@warning_ignore("unused_signal")
signal boss_spawned(boss_name: String, max_hp: float)

@warning_ignore("unused_signal")
signal boss_hp_changed(current_hp: float, max_hp: float)

@warning_ignore("unused_signal")
signal boss_defeated()
