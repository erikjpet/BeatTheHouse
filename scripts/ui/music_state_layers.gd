class_name MusicStateLayers
extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const CONFIG_PATH := "res://data/audio/music_state_layers.json"

static var _config: Dictionary = {}


static func load_config() -> Dictionary:
	if _config.is_empty():
		_config = JsonCoerceScript._copy_dict(JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH)))
	return _config


static func select_state(input: Dictionary) -> String:
	if input.get("showdown", false):
		return "showdown"
	if input.get("watched", false):
		return "watched"
	if input.get("big_win", false) or float(input.get("big_win_bars_remaining", 0)) > 0:
		return "win"
	if input.get("overdue_debt", false) or float(input.get("bankroll_pressure", 0)) >= 0.6:
		return "broke"
	if int(input.get("alcohol_tier", 0)) >= 2:
		return "drunk"
	var heat := float(input.get("heat", 0))
	if heat >= 80:
		return "heatmax"
	return "heat" if heat >= 45 else "calm"


static func state_config(state: String) -> Dictionary:
	return load_config().get("states", {}).get(state, {})


static func pull_back(state: String) -> Dictionary:
	return state_config(state).get("pull_back", {})


static func fx(state: String) -> Dictionary:
	return state_config(state).get("fx", {})
