extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


static func carried_collection_baseline_luck(run: RunState) -> int:
	const CACHE_KEY := "carried_collection_baseline_luck"
	if run._item_effect_total_cache.has(CACHE_KEY):
		return int(run._item_effect_total_cache[CACHE_KEY])
	var total := 0
	var seen_instances := {}
	for entry in run.inventory:
		if not entry is Dictionary:
			continue
		var meta: Variant = entry.get("meta_collection")
		if not meta is Dictionary or meta.get("item_class") != CollectionItemResolver.ITEM_CLASS_COLLECTION:
			continue
		var instance_id := int(meta.get("instance_id", 0))
		if instance_id <= 0 or seen_instances.has(instance_id):
			continue
		seen_instances[instance_id] = true
		var effect: Variant = entry.get("effect")
		if effect is Dictionary:
			total += _numeric_effect_value(effect, "baseline_luck_delta")
	run._item_effect_total_cache[CACHE_KEY] = total
	return total


static func effect_total(run: RunState, key: String, game_family: String = "", action_kind: String = "") -> int:
	var effect_key := key.strip_edges()
	if effect_key.is_empty():
		return 0
	var family_key := game_family.strip_edges()
	var action_key := action_kind.strip_edges()
	var cache_key := "%s|%s|%s" % [effect_key, family_key, action_key]
	if run._item_effect_total_cache.has(cache_key):
		return int(run._item_effect_total_cache.get(cache_key, 0))
	var effects_by_id := _effect_index(run)
	var owned_lookup := _owned_item_lookup(run)
	var total := 0
	for inventory_entry in run.inventory:
		var item_id := RunState._inventory_item_id(inventory_entry)
		if item_id.is_empty():
			continue
		var effect := _entry_effect(inventory_entry)
		if effect.is_empty():
			effect = JsonCoerceScript._copy_dict(effects_by_id.get(item_id, {}))
		if effect.is_empty():
			continue
		total += _numeric_effect_value(effect, effect_key)
		if action_key == "cheat":
			total += _numeric_effect_value(effect, "cheat_%s" % effect_key)
		elif action_key == "legal":
			total += _numeric_effect_value(effect, "legal_%s" % effect_key)
		if not family_key.is_empty():
			var families := JsonCoerceScript._copy_dict(effect.get("families", {}))
			total += _numeric_effect_value(JsonCoerceScript._copy_dict(families.get(family_key, {})), effect_key)
		total += _synergy_effect_total(effect, effect_key, family_key, action_key, owned_lookup)
	run._item_effect_total_cache[cache_key] = total
	return total


static func effect_totals(run: RunState, keys: Array, game_family: String = "", action_kind: String = "") -> Dictionary:
	var normalized_keys: Array[String] = []
	for key_value in keys:
		var effect_key := str(key_value).strip_edges()
		if not effect_key.is_empty() and not normalized_keys.has(effect_key):
			normalized_keys.append(effect_key)
	normalized_keys.sort()
	if normalized_keys.is_empty():
		return {}
	var family_key := game_family.strip_edges()
	var action_key := action_kind.strip_edges()
	var cache_key := "%s|%s|%s" % [family_key, action_key, ",".join(normalized_keys)]
	if run._item_effect_bundle_cache.has(cache_key):
		return (run._item_effect_bundle_cache.get(cache_key, {}) as Dictionary).duplicate(false)
	var totals: Dictionary = {}
	for effect_key in normalized_keys:
		totals[effect_key] = effect_total(run, effect_key, family_key, action_key)
	run._item_effect_bundle_cache[cache_key] = totals
	return totals.duplicate(false)


static func _entry_effect(entry: Variant) -> Dictionary:
	if typeof(entry) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = entry
	return JsonCoerceScript._copy_dict(data.get("effect", {}))


static func _owned_item_lookup(run: RunState) -> Dictionary:
	if run._owned_item_lookup_cache_valid:
		return run._owned_item_lookup_cache
	var result := {}
	for inventory_entry in run.inventory:
		var item_id := RunState._inventory_item_id(inventory_entry)
		if not item_id.is_empty():
			result[item_id] = true
	run._owned_item_lookup_cache = result
	run._owned_item_lookup_cache_valid = true
	return run._owned_item_lookup_cache


static func _synergy_effect_total(effect: Dictionary, effect_key: String, family_key: String, action_key: String, owned_lookup: Dictionary) -> int:
	var total := 0
	for synergy_value in JsonCoerceScript._copy_array(effect.get("synergies", [])):
		if typeof(synergy_value) != TYPE_DICTIONARY:
			continue
		var synergy: Dictionary = synergy_value
		if not _synergy_requirements_met(synergy, owned_lookup):
			continue
		var synergy_effects := JsonCoerceScript._copy_dict(synergy.get("effects", {}))
		total += _numeric_effect_value(synergy_effects, effect_key)
		if action_key == "cheat":
			total += _numeric_effect_value(synergy_effects, "cheat_%s" % effect_key)
		elif action_key == "legal":
			total += _numeric_effect_value(synergy_effects, "legal_%s" % effect_key)
		if not family_key.is_empty():
			var families := JsonCoerceScript._copy_dict(synergy.get("families", {}))
			var family_effect := JsonCoerceScript._copy_dict(families.get(family_key, {}))
			total += _numeric_effect_value(family_effect, effect_key)
	return total


static func _synergy_requirements_met(synergy: Dictionary, owned_lookup: Dictionary) -> bool:
	for item_id in JsonCoerceScript._string_array(JsonCoerceScript._copy_array(synergy.get("requires_all", []))):
		if not owned_lookup.has(str(item_id)):
			return false
	var required_any := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(synergy.get("requires_any", [])))
	if required_any.is_empty():
		return true
	for item_id in required_any:
		if owned_lookup.has(str(item_id)):
			return true
	return false


static func _effect_index(run: RunState) -> Dictionary:
	if run._item_effects_loaded:
		return run._item_effects_by_id
	run._item_effects_loaded = true
	run._item_effects_by_id = {}
	if not FileAccess.file_exists(RunState.ITEM_DEFINITIONS_PATH):
		return run._item_effects_by_id
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RunState.ITEM_DEFINITIONS_PATH))
	if typeof(parsed) != TYPE_ARRAY:
		return run._item_effects_by_id
	for item_value in parsed as Array:
		if typeof(item_value) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_value
		var item_id := str(item.get("id", "")).strip_edges()
		if item_id.is_empty():
			continue
		var effect := JsonCoerceScript._copy_dict(item.get("effect", {}))
		if not effect.is_empty():
			run._item_effects_by_id[item_id] = effect
	return run._item_effects_by_id


static func definition_index(run: RunState) -> Dictionary:
	if run._item_definitions_loaded:
		return run._item_definitions_by_id
	run._item_definitions_loaded = true
	run._item_definitions_by_id = {}
	if not FileAccess.file_exists(RunState.ITEM_DEFINITIONS_PATH):
		return run._item_definitions_by_id
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RunState.ITEM_DEFINITIONS_PATH))
	if typeof(parsed) != TYPE_ARRAY:
		return run._item_definitions_by_id
	for item_value in parsed as Array:
		if typeof(item_value) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_value
		var item_id := str(item.get("id", "")).strip_edges()
		if item_id.is_empty():
			continue
		run._item_definitions_by_id[item_id] = item.duplicate(true)
	return run._item_definitions_by_id


static func _numeric_effect_value(effect: Dictionary, key: String) -> int:
	var value: Variant = effect.get(key, 0)
	var value_type := typeof(value)
	if value_type == TYPE_INT or value_type == TYPE_FLOAT:
		return int(value)
	return 0
