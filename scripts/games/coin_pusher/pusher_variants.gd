extends "res://scripts/games/cabinet_room_source.gd"
## The practice TV can list cabinets before loading the live pile and renderer.


func practice_variants() -> Dictionary:
	var choices := {}
	for entry: Dictionary in _tuning().get("variation_distribution", []):
		var id := str(entry.id)
		choices[id] = _variation_display_name(id)
	return choices


func _tuning() -> Dictionary:
	var value: Variant = definition.get("coin_pusher_tuning")
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _variation_config(variation_id: String) -> Dictionary:
	var variations: Dictionary = _tuning().get("variations", {}) if typeof(_tuning().get("variations", {})) == TYPE_DICTIONARY else {}
	var value: Variant = variations.get(variation_id, {})
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _variation_display_name(variation_id: String) -> String:
	return str(_variation_config(variation_id).get("display_name", "Quarter Falls")) if variation_id != "quarter_falls" else "Quarter Falls"
