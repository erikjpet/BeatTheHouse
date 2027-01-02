extends RefCounted

const Carry := preload("res://scripts/core/run/player/carry_rules.gd")
const Text := preload("res://scripts/core/items/item_text.gd")
const ItemIconArt := preload("res://scripts/ui/collection/item_icon_art.gd")


# Ordinary row text and art depend only on the packaged definition, the
# instance's four rolls and whether it is packed. Add live quotes, leases,
# display slots and actions to a detached row on each visit.
static var _collection_rows: Dictionary = {}


static func _owned_row(resolver: CollectionItemResolver, item: Dictionary, packed: bool) -> Dictionary:
	var id := int(item.instance_id)
	var key := "meta:item:%d" % id
	var stamp := []
	if item.get("item_class") == CollectionItemResolver.ITEM_CLASS_COLLECTION and Thread.is_main_thread():
		stamp = [id, item.itemdef_id, item.potency, item.condition, item.resonance, item.usage, packed]
		if _collection_rows.has(stamp):
			return _collection_rows[stamp].duplicate(true)
	var resolved := resolver.resolve_run_item(item)
	var row := _row(resolved, resolver.item_definition(item.itemdef_id), key, id, packed)
	if resolver.is_players_card_instance(item):
		row.tier = str(resolved.get("meta_collection", {}).get("players_card_tier", "")).capitalize()
		row.card = true
	if not stamp.is_empty():
		if _collection_rows.size() >= 64:
			_collection_rows.clear()
		_collection_rows[stamp] = row.duplicate(true)
	return row


static func build(app: FoundationMain, selected: String, display: int, notice: String) -> Dictionary:
	var service := app.meta_collection_service
	var saved := service.presentation_snapshot()
	var run := app.run_state
	var between := app._is_meta_session()
	var active: Array = service.carried_instance_ids() if between else run.challenge_modifiers().get("meta_collection_carried_instance_ids", [])
	var rows := []
	var resolver := CollectionItemResolver.new()
	var shown: Dictionary = saved.shown
	var display_slots := int(service.housing_definition().display_slots) if between and display < 0 else 0
	for item in saved.owned_instances:
		var id := int(item.instance_id)
		var packed := active.has(id)
		if not between and packed: continue
		var row := _owned_row(resolver, item, packed)
		var quote := service.sale_quote("item", id)
		if row.card:
			var stamp: Dictionary = item.get("instance_data", {})
			if between and selected.is_empty() and saved.get("tour") == "card" and stamp.get("starter_card", false):
				selected = row.key
		var slot := str(shown.find_key(id))
		var away := between and service.item_leases.has(id)
		row.place = "Out on tonight’s run" if away else ("At Home tonight" if not between else row.place)
		if slot != "<null>": row.place += " · On show"
		row.worn = float(item.usage) < 1.0
		row.wear = "%d%% worn" % roundi((1.0 - float(item.usage)) * 100) if row.worn else "Like new"
		if quote.get("ok", false): row.price = "Sal offers %d gold" % quote.price
		if between and not away:
			if resolver.is_loadout_eligible(item): _action(row, "move", "Store" if packed else "Take", {"id": id, "taking": not packed})
			if slot != "<null>": _action(row, "display", "Put away", {"id": 0, "slot": int(slot)})
			if display >= 0:
				_action(row, "display", "Show here", {"id": id, "slot": display})
			else:
				var names := ["Dresser", "TV", "Counter"]
				for i in display_slots:
					if not shown.has(str(i)): _action(row, "display", "Show on " + (names[i] if i < names.size() else "shelf %d" % (i + 1)), {"id": id, "slot": i})
		rows.append(row)
	if not between:
		for taking in [false, true]:
			var source: Array = run.home_state.get("storage", []) if taking else run.inventory
			for i in source.size():
				var item: Variant = source[i]
				var id := RunState._inventory_item_id(item)
				var base := app.library.item(id)
				var row := _row(item if item is Dictionary else base, base, "night:%s:%d" % [taking, i], i, not taking)
				if Carry.space(item) == 0:
					row.place = "Takes no space"
				else:
					_action(row, "night", "Take" if taking else "Store", {"index": i, "taking": taking})
				if not taking and Carry.size_of(item) > 0:
					_action(row, "swap", "Use this one", {"index": i})
				rows.append(row)
		for container in run.current_home_containers():
			if container.get("meta_loadout", false): continue
			for id in container.items:
				var base := app.library.item(id)
				var row := _row(base, base, "old:%s:%s" % [container.id, id], 0, false)
				_action(row, "legacy", "Take", {"container": container.id, "id": id})
				rows.append(row)
	var bags := []
	if between:
		for row in service.containers():
			bags.append({"name": "%s   +%d" % [str(row.item_id).capitalize(), row.capacity], "id": row.instance_id})
	var used := service.carried_count() if between else Carry.count(run.inventory)
	var limit := service.carry_capacity() if between else Carry.capacity(run)
	var stored := service.stored_count() if between else RunState.HomeManagement.stored_space(run, service)
	var title := "Choose an item to put on show" if display >= 0 else "Storage"
	if not between:
		var chosen := RunState._inventory_item_id(Carry.chosen(run))
		title = "Tonight   ·   " + (chosen.capitalize() if not chosen.is_empty() else "Pockets")
	return {"storage": true, "rows": rows, "title": title, "selected_key": selected, "bags": bags,
		"spaces": [Vector2i(used, limit), Vector2i(stored, service.storage_slots())],
		"summary": notice if not notice.is_empty() else ("Take packs an item for next night. Store leaves it here." if between else "Take adds an item to your inventory. Store leaves it here.")}


static func _action(row: Dictionary, action: String, label: String, payload: Dictionary) -> void:
	row.actions.append({"id": action, "label": label, "payload": payload})


static func _row(item: Dictionary, base: Dictionary, key: String, id: int, carried: bool) -> Dictionary:
	var text := Text.describe(item, {}, false)
	var collection := str(base.get("collection_id", ""))
	var icon := str(item.get("icon_key", base.get("icon_key", "")))
	var art := str(base.get("asset_path", ItemIconArt.asset_path_for_icon(icon)))
	return {"key": key, "name": text.name, "newest": id, "tier": str(base.get("tier", "")).capitalize(),
		"games": text.games, "type": str(base.get("item_class", base.get("class", ""))).capitalize(),
		"collection": collection.capitalize(), "packed": carried, "place": "Carrying" if carried else "At Home",
		"summary": text.summary if not str(text.summary).is_empty() else item.get("description", base.get("flavor", "")),
		"wear": "", "worn": false, "price": "", "art": art, "actions": [],
		"effects": text.lines, "card": false}
