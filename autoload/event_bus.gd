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
