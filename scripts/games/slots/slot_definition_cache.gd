class_name SlotDefinitionCache
extends RefCounted

# Returned arrays are live cache values and must never be mutated by callers.

const StateScript := preload("res://scripts/games/slots/slot_machine_state.gd")

var _definition_fingerprint := 0
var _views: Dictionary = {}
var _definition: Dictionary = {}


func configure(definition: Dictionary) -> void:
	var fingerprint := hash(JSON.stringify(definition))
	if fingerprint == _definition_fingerprint and not _views.is_empty():
		return
	_definition_fingerprint = fingerprint
	_definition = definition
	_views.clear()


func bind_machine(machine: Dictionary) -> Dictionary:
	var view := view_for_machine(machine)
	if view.is_empty():
		return machine
	machine["reel_count"] = int(view.get("reel_count", machine.get("reel_count", 3)))
	machine["row_count"] = int(view.get("row_count", machine.get("row_count", 1)))
	machine["pay_model"] = str(view.get("pay_model", machine.get("pay_model", "single_line")))
	machine["reel_heights"] = view.get("reel_heights", [])
	machine["reel_strips"] = view.get("reel_strips", [])
	machine["bonus_reel_strips"] = view.get("bonus_reel_strips", view.get("reel_strips", []))
	return machine


func compact_machine_for_storage(machine: Dictionary) -> Dictionary:
	for key in StateScript.IMMUTABLE_DEFINITION_STATE_KEYS:
		machine.erase(key)
	return machine


func owned_runtime_machine(source: Dictionary) -> Dictionary:
	if source.is_empty():
		return {}
	# Fork the machine shell because nested writers copy their own fields.
	var result: Dictionary = source.duplicate(false)
	for key in StateScript.IMMUTABLE_DEFINITION_STATE_KEYS:
		result.erase(key)
	return bind_machine(result)


func view_for_machine(machine: Dictionary) -> Dictionary:
	if _definition.is_empty():
		return {}
	var family_id := str(machine.get("type_id", "pinball"))
	var format_id := str(machine.get("format_id", "classic_3_reel"))
	var key := "%s|%s" % [family_id, format_id]
	var cached: Variant = _views.get(key)
	if typeof(cached) == TYPE_DICTIONARY:
		return cached as Dictionary
	var geometry := StateScript.canonical_geometry(_definition, family_id, format_id)
	var reel_count := maxi(1, int(geometry.get("reel_count", machine.get("reel_count", 3))))
	var strips := StateScript.configured_strips(_definition, family_id, format_id, reel_count)
	var view := {
		"reel_count": reel_count,
		"row_count": maxi(1, int(geometry.get("row_count", machine.get("row_count", 1)))),
		"pay_model": str(geometry.get("pay_model", machine.get("pay_model", "single_line"))),
		"reel_heights": StateScript.reel_heights(strips),
		"reel_strips": strips,
		"bonus_reel_strips": strips,
	}
	_views[key] = view
	return view
