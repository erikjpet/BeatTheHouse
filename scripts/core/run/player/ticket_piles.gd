extends RefCounted


static func stamp_origin(ticket: Dictionary, environment: Dictionary, origin_key: String = "") -> void:
	ticket["origin_key"] = origin_key if not origin_key.is_empty() else RunState.portable_ticket_origin_key(environment)
	ticket["origin_name"] = RunState.portable_ticket_origin_name(environment)
	ticket["origin_environment_id"] = str(environment.get("id", "")).strip_edges()
	ticket["origin_world_node_id"] = str(environment.get("world_node_id", "")).strip_edges()


static func remember_state(run: RunState, kind: String, environment: Dictionary, state: Dictionary) -> void:
	var clean_kind := kind.strip_edges()
	var origin_key := RunState.portable_ticket_origin_key(environment)
	if not RunState.PORTABLE_TICKET_KINDS.has(clean_kind) or origin_key.is_empty():
		return
	var stored := _state_for_live_storage(clean_kind, state)
	stamp_origin(stored, environment, origin_key)
	stored["origin_archetype_id"] = str(environment.get("archetype_id", "")).strip_edges()
	var origins_value: Variant = run.portable_ticket_piles.get(clean_kind, {})
	var origins: Dictionary = (origins_value as Dictionary).duplicate(false) if typeof(origins_value) == TYPE_DICTIONARY else {}
	origins[origin_key] = stored
	run.portable_ticket_piles[clean_kind] = origins
	sync_inventory_markers(run)


static func capture_piles_from_environment(run: RunState, environment: Dictionary, only_missing: bool = false) -> void:
	if environment.is_empty():
		return
	var game_states_value: Variant = environment.get("game_states", {})
	if typeof(game_states_value) != TYPE_DICTIONARY:
		return
	var game_states: Dictionary = game_states_value
	for kind_value in RunState.PORTABLE_TICKET_KINDS:
		var kind := str(kind_value)
		var machine_value: Variant = game_states.get(kind, {})
		if typeof(machine_value) != TYPE_DICTIONARY or (machine_value as Dictionary).is_empty():
			continue
		var existing := run.portable_ticket_state(kind, environment)
		if only_missing and not existing.is_empty():
			continue
		var player_state := RunState._portable_ticket_player_state(kind, machine_value as Dictionary)
		if _state_count(kind, player_state, true) > 0 or not existing.is_empty():
			remember_state(run, kind, environment, player_state)


static func restore_piles_to_environment(run: RunState, environment: Dictionary) -> void:
	if environment.is_empty():
		return
	var game_states_value: Variant = environment.get("game_states", {})
	if typeof(game_states_value) != TYPE_DICTIONARY:
		return
	var game_states: Dictionary = (game_states_value as Dictionary).duplicate(false)
	var changed := false
	for kind_value in RunState.PORTABLE_TICKET_KINDS:
		var kind := str(kind_value)
		var portable := run.portable_ticket_state(kind, environment)
		if portable.is_empty():
			continue
		var machine_value: Variant = game_states.get(kind, {})
		if typeof(machine_value) != TYPE_DICTIONARY or (machine_value as Dictionary).is_empty():
			continue
		var machine: Dictionary = machine_value
		RunState._apply_portable_ticket_state_to_machine(kind, portable, machine)
		game_states[kind] = machine
		changed = true
	if changed:
		environment["game_states"] = game_states


static func pile_summary(run: RunState, item_id: String) -> Dictionary:
	var kind := RunState.portable_ticket_kind_for_item(item_id)
	if kind.is_empty():
		return {}
	var total_count := 0
	var unplayed_count := 0
	var winner_count := 0
	var face_value := 0
	var origin_names: Array = []
	var origins_value: Variant = run.portable_ticket_piles.get(kind, {})
	if typeof(origins_value) == TYPE_DICTIONARY:
		for state_value in (origins_value as Dictionary).values():
			if typeof(state_value) != TYPE_DICTIONARY:
				continue
			var state: Dictionary = state_value
			var state_count := _state_count(kind, state)
			if state_count <= 0:
				continue
			total_count += state_count
			var origin_name := str(state.get("origin_name", "Unknown location")).strip_edges()
			if not origin_name.is_empty() and not origin_names.has(origin_name):
				origin_names.append(origin_name)
			var winners := _dictionary_array(state.get("winner_pile", []))
			winner_count += winners.size()
			for ticket in winners:
				face_value += maxi(0, int((ticket as Dictionary).get("payout", 0)))
			if kind == "pull_tabs":
				unplayed_count += _array_size(state.get("tray_stack", []))
				for ticket in _dictionary_array(state.get("ticket_stack", [])):
					var ticket_data: Dictionary = ticket
					if int(ticket_data.get("revealed_count", 0)) < _array_size(ticket_data.get("rows")):
						unplayed_count += 1
			else:
				unplayed_count += _unplayed_scratch_count(state)
	return {
		"kind": kind,
		"item_id": str(RunState.PORTABLE_TICKET_ITEM_IDS.get(kind, "")),
		"ticket_count": total_count,
		"unplayed_count": unplayed_count,
		"winner_count": winner_count,
		"face_value": face_value,
		"sal_cash_value": int(face_value / 5),
		"origin_count": origin_names.size(),
		"origin_names": origin_names,
	}


static func surrender_winners_to_sal(run: RunState, item_id: String) -> Dictionary:
	var summary := pile_summary(run, item_id)
	var kind := str(summary.get("kind", ""))
	var face_value := maxi(0, int(summary.get("face_value", 0)))
	var cash_value := maxi(0, int(summary.get("sal_cash_value", 0)))
	if kind.is_empty() or int(summary.get("winner_count", 0)) <= 0:
		return {"ok": false, "message": "There are no revealed winning tickets for Sal to cash."}
	if cash_value <= 0:
		return {"ok": false, "message": "Those winning tickets are worth less than $5; Sal cannot pay a whole dollar for them."}
	var removed_count := 0
	var origins_value: Variant = run.portable_ticket_piles.get(kind, {})
	if typeof(origins_value) == TYPE_DICTIONARY:
		for origin_key_value in (origins_value as Dictionary).keys():
			var state_value: Variant = (origins_value as Dictionary).get(origin_key_value, {})
			if typeof(state_value) != TYPE_DICTIONARY:
				continue
			var state: Dictionary = state_value
			removed_count += _array_size(state.get("winner_pile", []))
			state["winner_pile"] = []
	sync_inventory_markers(run)
	return {
		"ok": true,
		"kind": kind,
		"item_id": item_id,
		"ticket_count": removed_count,
		"face_value": face_value,
		"cash_value": cash_value,
	}


static func sync_inventory_markers(run: RunState) -> void:
	for kind_value in RunState.PORTABLE_TICKET_KINDS:
		var kind := str(kind_value)
		var item_id := str(RunState.PORTABLE_TICKET_ITEM_IDS.get(kind, ""))
		var count := 0
		var origins_value: Variant = run.portable_ticket_piles.get(kind, {})
		if typeof(origins_value) == TYPE_DICTIONARY:
			for state_value in (origins_value as Dictionary).values():
				if typeof(state_value) == TYPE_DICTIONARY:
					count += _state_count(kind, state_value as Dictionary)
		if count > 0:
			if not run.inventory.has(item_id):
				RunState.ItemGrants.grant(run, item_id, "story")
		elif run.inventory.has(item_id):
			run.inventory.erase(item_id)
			if run.active_item_id == item_id:
				run.active_item_id = ""
	run.invalidate_inventory_effect_cache()


static func compact_ticket_receipt(ticket: Dictionary, fields: Array, deep_copy: bool) -> Dictionary:
	var receipt: Dictionary = {}
	for key_value in fields:
		var key := str(key_value)
		if not ticket.has(key):
			continue
		var value: Variant = ticket.get(key)
		receipt[key] = RunState._persistent_copy_value(value) if deep_copy else value
	return receipt


static func _compact_pull_tab_receipt(ticket: Dictionary, deep_copy: bool) -> Dictionary:
	return compact_ticket_receipt(ticket, RunState.PORTABLE_PULL_TAB_RECEIPT_FIELDS, deep_copy)


static func _compact_scratch_ticket_receipt_array(value: Variant, deep_copy: bool) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for ticket_value in value as Array:
		if typeof(ticket_value) == TYPE_DICTIONARY:
			result.append(RunState._compact_scratch_ticket_receipt(ticket_value as Dictionary, deep_copy))
	return result


static func _compact_pull_tab_receipt_array(value: Variant, deep_copy: bool) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for ticket_value in value as Array:
		if typeof(ticket_value) == TYPE_DICTIONARY:
			result.append(_compact_pull_tab_receipt(ticket_value as Dictionary, deep_copy))
	return result


static func _bounded_loser_receipts(receipts: Array, existing_archive_count: int, limit: int) -> Dictionary:
	var archive_count := maxi(0, existing_archive_count)
	var retained := receipts
	if retained.size() > limit:
		var overflow := retained.size() - limit
		archive_count += overflow
		retained = retained.slice(overflow, retained.size())
	for index in range(retained.size()):
		var value: Variant = retained[index]
		if typeof(value) == TYPE_DICTIONARY:
			(value as Dictionary)["pile_depth_index"] = archive_count + index
	return {"receipts": retained, "archive_count": archive_count}


static func compact_state(kind: String, state: Dictionary, deep_copy: bool = false) -> Dictionary:
	var stored := state.duplicate(true) if deep_copy else state.duplicate(false)
	if kind == "pull_tabs":
		stored["winner_pile"] = _compact_pull_tab_receipt_array(state.get("winner_pile", []), deep_copy)
		var pull_losers := _compact_pull_tab_receipt_array(state.get("loser_pile", []), deep_copy)
		var bounded_pull := _bounded_loser_receipts(pull_losers, int(state.get("loser_archive_count", 0)), RunState.PORTABLE_PULL_TAB_LOSER_RECEIPT_LIMIT)
		stored["loser_pile"] = bounded_pull.get("receipts", [])
		stored["loser_archive_count"] = int(bounded_pull.get("archive_count", 0))
		return stored
	if kind != "scratch_tickets":
		return stored
	stored["winner_pile"] = _compact_scratch_ticket_receipt_array(state.get("winner_pile", []), deep_copy)
	var scratch_losers := _compact_scratch_ticket_receipt_array(state.get("loser_pile", []), deep_copy)
	var bounded_scratch := _bounded_loser_receipts(scratch_losers, int(state.get("loser_archive_count", 0)), RunState.PORTABLE_SCRATCH_TICKET_LOSER_RECEIPT_LIMIT)
	stored["loser_pile"] = bounded_scratch.get("receipts", [])
	stored["loser_archive_count"] = int(bounded_scratch.get("archive_count", 0))
	var last_value: Variant = state.get("last_settled_ticket", {})
	stored["last_settled_ticket"] = RunState._compact_scratch_ticket_receipt(last_value as Dictionary, deep_copy) if typeof(last_value) == TYPE_DICTIONARY and not (last_value as Dictionary).is_empty() else {}
	return stored


static func _state_for_live_storage(kind: String, state: Dictionary) -> Dictionary:
	return compact_state(kind, state, false)


static func _state_count(kind: String, state: Dictionary, include_history := false) -> int:
	var count := _array_size(state.get("winner_pile", []))
	if kind == "pull_tabs" or include_history:
		count += _array_size(state.get("loser_pile", [])) + maxi(0, int(state.get("loser_archive_count", 0)))
	if kind == "pull_tabs":
		return count + _array_size(state.get("tray_stack", [])) + _array_size(state.get("ticket_stack", []))
	if kind == "scratch_tickets":
		count += _unplayed_scratch_count(state)
	return count


static func _unplayed_scratch_count(state: Dictionary) -> int:
	var active: Variant = state.get("active_ticket")
	var count := _array_size(state.get("tray_stack")) + _array_size(state.get("pending_queue"))
	if active is Dictionary and not active.is_empty():
		count += 1
	return count


static func _array_size(value: Variant) -> int:
	return (value as Array).size() if typeof(value) == TYPE_ARRAY else 0


static func _dictionary_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry in value as Array:
		if typeof(entry) == TYPE_DICTIONARY:
			result.append(entry)
	return result


static func normalize_piles(value: Dictionary) -> Dictionary:
	var result := {}
	for kind_value in RunState.PORTABLE_TICKET_KINDS:
		var kind := str(kind_value)
		var origins_value: Variant = value.get(kind, {})
		var origins := {}
		if typeof(origins_value) == TYPE_DICTIONARY:
			for origin_key_value in (origins_value as Dictionary).keys():
				var origin_key := str(origin_key_value).strip_edges()
				var state_value: Variant = (origins_value as Dictionary).get(origin_key_value, {})
				if origin_key.is_empty() or typeof(state_value) != TYPE_DICTIONARY:
					continue
				var state := compact_state(kind, state_value as Dictionary, true)
				state["origin_key"] = origin_key
				origins[origin_key] = state
		if not origins.is_empty() or value.has(kind):
			result[kind] = origins
	return result
