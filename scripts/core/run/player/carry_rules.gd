extends RefCounted

static var rules: Dictionary
static var sizes: Dictionary


static func config() -> Dictionary:
	if rules.is_empty():
		rules = CollectionItemResolver.new().meta_home_config()
	return rules


static func space(item: Variant) -> int:
	return 0 if RunState._inventory_item_id(item) in config().carry_exempt else 1


static func count(items: Array) -> int:
	var used := 0
	for item in items:
		used += space(item)
	return used


static func chosen(run: RunState) -> Variant:
	if run.narrative_flags.has("carry_container"):
		return run.narrative_flags.carry_container
	var rows: Array = run.challenge_modifiers().get("meta_collection_containers", [])
	if rows.is_empty(): return ""
	var best: Dictionary = rows[0]
	if not run.challenge_modifiers().has("chosen_container"):
		for row in rows:
			if row.capacity > best.capacity: best = row
	return {"id": best.item_id, "from_home": true, "display_name": str(best.item_id).capitalize()}


static func size_of(item: Variant) -> int:
	var item_id := RunState._inventory_item_id(item)
	if item_id.is_empty():
		return 0
	if sizes.is_empty():
		var capacities: Dictionary = {}
		var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items/items.json"))
		if rows is Array:
			for row in rows:
				if row is Dictionary and row.has("container_capacity"):
					capacities[str(row.get("id", "")).strip_edges()] = maxi(0, int(row.container_capacity))
		sizes = capacities
	return int(sizes.get(item_id, 0))


static func capacity(run: RunState) -> int:
	return int(config().pockets) + size_of(chosen(run))


static func can_take(run: RunState, item: Variant, reason: String) -> Dictionary:
	if reason in ["purchase", "pickup"] and space(item) > 0:
		var used := count(run.inventory)
		var limit := capacity(run)
		if used >= limit:
			return {"ok": false, "message": "No room. You’re carrying %d of %d." % [used, limit]}
	return {"ok": true, "message": ""}


static func swap(run: RunState, index: int) -> Dictionary:
	if index < 0 or index >= run.inventory.size() or size_of(run.inventory[index]) == 0:
		return {"ok": false, "message": "Choose a container."}
	var next: Variant = run.inventory[index]
	var old: Variant = chosen(run)
	var used := count(run.inventory) - (1 if RunState._inventory_item_id(old).is_empty() else 0)
	if used > int(config().pockets) + size_of(next):
		return {"ok": false, "message": "Put something away first."}
	if old is String and old != "" and old != next and run.inventory.has(old):
		return {"ok": false, "message": "Put the spare away first."}
	run.inventory.remove_at(index)
	run.narrative_flags.carry_container = next
	if not RunState._inventory_item_id(old).is_empty():
		RunState.ItemGrants.grant(run, old, "returned")
	run.invalidate_inventory_effect_cache()
	return {"ok": true, "message": "Using the %s." % RunState._inventory_item_id(next).capitalize()}


static func prize_items(run: RunState) -> Array:
	var items := run.inventory.duplicate()
	items.append_array(run.home_state.get("storage", []))
	items.append(chosen(run))
	return items.filter(func(i): return not (i is Dictionary and i.get("from_home", false)) and i != "")
