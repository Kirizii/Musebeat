extends Node
## Persists per-track best survival time, kill count, and Beat-Dash combo in user://save_data.json.

const SAVE_PATH: String = "user://save_data.json"

var _records: Dictionary = {}


func _ready() -> void:
	_load_data()


func get_track_record(track_id: String) -> Dictionary:
	if _records.has(track_id) and _records[track_id] is Dictionary:
		var raw: Dictionary = _records[track_id] as Dictionary
		return {
			"best_time": float(raw.get("best_time", 0.0)),
			"best_kills": int(raw.get("best_kills", 0)),
			"best_combo": int(raw.get("best_combo", 0))
		}
	return {"best_time": 0.0, "best_kills": 0, "best_combo": 0}


## Updates per-track records if beaten, persists to disk, and returns record flags.
func submit_run(track_id: String, survival_time: float, kills: int, max_combo: int) -> Dictionary:
	var prev: Dictionary = get_track_record(track_id)
	var new_time: bool = survival_time > float(prev["best_time"])
	var new_kills: bool = kills > int(prev["best_kills"])
	var new_combo: bool = max_combo > int(prev["best_combo"])
	var is_new_record: bool = new_time or new_kills or new_combo

	var updated: Dictionary = {
		"best_time": maxf(survival_time, float(prev["best_time"])),
		"best_kills": maxi(kills, int(prev["best_kills"])),
		"best_combo": maxi(max_combo, int(prev["best_combo"]))
	}
	if is_new_record:
		_records[track_id] = updated
		_save_data()

	return {
		"is_new_record": is_new_record,
		"new_time": new_time,
		"new_kills": new_kills,
		"new_combo": new_combo,
		"record": updated
	}


func format_time(seconds: float) -> String:
	var total: int = maxi(int(seconds), 0)
	return "%02d:%02d" % [total / 60, total % 60]


func _load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_records = {}
		return
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		var root: Dictionary = parsed as Dictionary
		if root.get("records") is Dictionary:
			_records = (root["records"] as Dictionary).duplicate(true)


func _save_data() -> void:
	var payload: Dictionary = {"records": _records}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: Failed to open '%s' for writing." % SAVE_PATH)
		return
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
