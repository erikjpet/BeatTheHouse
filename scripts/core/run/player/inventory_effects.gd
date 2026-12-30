extends RefCounted

const ItemAbilities := preload("res://scripts/core/items/item_abilities.gd")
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
	var totals := {effect_key: 0}
	_sum_carried(run, totals, family_key, action_key)
	run._item_effect_total_cache[cache_key] = totals[effect_key]
	return totals[effect_key]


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
	var totals := {}
	var missing := {}
	var suffix := "|%s|%s" % [family_key, action_key]
	for effect_key in normalized_keys:
		var cached: Variant = run._item_effect_total_cache.get(effect_key + suffix)
		totals[effect_key] = cached
		if cached == null:
			missing[effect_key] = 0
	if not missing.is_empty():
		_sum_carried(run, missing, family_key, action_key)
		for effect_key in missing:
			totals[effect_key] = missing[effect_key]
			run._item_effect_total_cache[effect_key + suffix] = missing[effect_key]
	run._item_effect_bundle_cache[cache_key] = totals
	return totals.duplicate(false)


static func _entry_effect(entry: Variant) -> Dictionary:
	if not entry is Dictionary:
		return {}
	var effect: Variant = entry.get("effect")
	return effect if effect is Dictionary else {}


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


# Resolve each carried item and its combinations once per group of missing keys.
static func _sum_carried(run: RunState, totals: Dictionary, family_key: String, action_key: String) -> void:
	var owned_lookup := _owned_item_lookup(run)
	var prefix := action_key + "_" if action_key == "cheat" or action_key == "legal" else ""
	for inventory_entry in run.inventory:
		var item_id := RunState._inventory_item_id(inventory_entry)
		if item_id.is_empty():
			continue
		var effect := _entry_effect(inventory_entry)
		if effect.is_empty():
			effect = _entry_effect(definition_index(run).get(item_id))
		if effect.is_empty():
			continue
		_add_modifiers(totals, effect, effect.get("families"), family_key, prefix)
		var synergies: Variant = effect.get("synergies")
		if synergies is Array:
			for pair in synergies:
				if pair is Dictionary and _synergy_requirements_met(pair, owned_lookup):
					_add_modifiers(totals, pair.get("effects"), pair.get("families"), family_key, prefix)


static func _add_modifiers(totals: Dictionary, values: Variant, families: Variant, family_key: String, prefix: String) -> void:
	var family: Variant = families.get(family_key) if not family_key.is_empty() and families is Dictionary else null
	for key: String in totals:
		var amount := 0
		if values is Dictionary:
			amount = _numeric_effect_value(values, key)
			if not prefix.is_empty():
				amount += _numeric_effect_value(values, prefix + key)
		if family is Dictionary:
			amount += _numeric_effect_value(family, key)
		if amount:
			totals[key] += amount


static func _synergy_requirements_met(synergy: Dictionary, owned_lookup: Dictionary) -> bool:
	for item_id in JsonCoerceScript._string_array(synergy.get("requires_all")):
		if not owned_lookup.has(str(item_id)):
			return false
	var required_any := JsonCoerceScript._string_array(synergy.get("requires_any"))
	if required_any.is_empty():
		return true
	for item_id in required_any:
		if owned_lookup.has(str(item_id)):
			return true
	return false


static func definition_index(run: RunState, loaded_items: Array = []) -> Dictionary:
	if run._item_definitions_loaded:
		return run._item_definitions_by_id
	run._item_definitions_loaded = true
	run._item_definitions_by_id = {}
	var items: Array
	if not loaded_items.is_empty():
		# The full library has already filtered this pack through ItemAbilities.
		# Keep the run independent of later edits to the library.
		items = loaded_items.duplicate(true)
	else:
		if not FileAccess.file_exists(RunState.ITEM_DEFINITIONS_PATH):
			return run._item_definitions_by_id
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RunState.ITEM_DEFINITIONS_PATH))
		if typeof(parsed) != TYPE_ARRAY:
			return run._item_definitions_by_id
		items = ItemAbilities.accepted(parsed)
	for item_value in items:
		if typeof(item_value) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_value
		var item_id := str(item.get("id", "")).strip_edges()
		if item_id.is_empty():
			continue
		run._item_definitions_by_id[item_id] = item
	return run._item_definitions_by_id


static func _numeric_effect_value(effect: Dictionary, key: String) -> int:
	var value: Variant = effect.get(key, 0)
	var value_type := typeof(value)
	if value_type == TYPE_INT or value_type == TYPE_FLOAT:
		return int(value)
	return 0
