extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


static func initialize_from_profile(run: RunState, home_archetype: Dictionary, node_id: String, profile: Dictionary) -> void:
	var home_id := str(home_archetype.get("id", "")).strip_edges()
	var home_node_id := node_id.strip_edges()
	if home_node_id.is_empty():
		home_node_id = home_id
	if home_id.is_empty() or home_node_id.is_empty():
		return
	var current_day := run.game_day()
	var tenure_profile := JsonCoerceScript._copy_dict(profile.get("tenure", {}))
	var tenure_type := str(tenure_profile.get("type", "")).strip_edges().to_lower()
	var tenure: Dictionary = {}
	var owned := bool(run.challenge_modifiers().get("owned", false)) and home_id == run.selected_home_archetype_id()
	if owned or tenure_type == "free":
		tenure = {}
	elif tenure_type == RunState.HOME_TENURE_STAY:
		tenure = {
			"type": RunState.HOME_TENURE_STAY,
			"days_remaining": maxi(0, int(tenure_profile.get("prepaid_days", tenure_profile.get("days_remaining", 3)))),
			"renewal_cost": maxi(0, int(tenure_profile.get("renewal_cost", 45))),
			"renewal_days": maxi(1, int(tenure_profile.get("renewal_days", 1))),
			"expiry_message": str(tenure_profile.get("expiry_message", "")),
		}
	else:
		var first_due_in_days := maxi(0, int(tenure_profile.get("first_due_in_days", tenure_profile.get("due_in_days", 7))))
		var payment_label := str(tenure_profile.get("payment_label", "rent")).strip_edges().to_lower()
		if payment_label.is_empty():
			payment_label = "rent"
		var action_label := str(tenure_profile.get("action_label", "Pay %s" % payment_label.capitalize())).strip_edges()
		if action_label.is_empty():
			action_label = "Pay %s" % payment_label.capitalize()
		tenure = {
			"type": RunState.HOME_TENURE_RENT,
			"rent_amount": maxi(0, int(tenure_profile.get("rent_amount", 90))),
			"due_day": current_day + first_due_in_days,
			"cycle_days": maxi(1, int(tenure_profile.get("cycle_days", 7))),
			"grace_days": maxi(0, int(tenure_profile.get("grace_days", 3))),
			"payment_label": payment_label,
			"action_label": action_label,
			"eviction_message": str(tenure_profile.get("eviction_message", "")),
		}
	var home_display_name := str(home_archetype.get("display_name", "")).strip_edges()
	if home_display_name.is_empty():
		var name_nouns := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(home_archetype.get("name_nouns", [])))
		home_display_name = str(name_nouns[0]) if not name_nouns.is_empty() else home_id.replace("_", " ").capitalize()
	run.home_state = normalize_state({
		"active": true,
		"owned": owned,
		"lost": false,
		"act_index": maxi(1, run.act_index),
		"home_archetype_id": home_id,
		"home_node_id": home_node_id,
		"parent_archetype_id": str(home_archetype.get("parent_archetype", "")).strip_edges(),
		"display_name": home_display_name,
		"started_day": current_day,
		"lost_day": 0,
		"lost_reason": "",
		"tenure": tenure,
	})


static func coffee(run: RunState) -> Dictionary:
	if not run.is_current_home_environment() or run.is_terminal():
		return {"ok": false, "message": "Come home for coffee."}
	if int(run.home_state.get("coffee_day", 0)) == run.game_day():
		return {"ok": false, "message": "One cup a day. Come back tomorrow."}
	var settings: Dictionary = RunState.ItemGrants.CarryRules.config().coffee
	var day := run.game_day()
	var result := run.advance_game_clock_minutes(int(settings.minutes))
	if not result.ok: return {"ok": false, "message": "No time for coffee."}
	run.home_state.coffee_day = day
	run.change_drunk(-mini(run.drunk_level, int(settings.drunk)))
	return {"ok": true, "message": "A cup of coffee. Ten minutes to clear your head."}


static func sleep(run: RunState) -> Dictionary:
	if run.is_terminal():
		return {"ok": false, "message": "This run is already over."}
	if not run.is_current_home_environment():
		return {"ok": false, "message": "You need to be home to sleep."}
	if run.current_environment.get("kind") != "home":
		return {"ok": false, "message": "There’s no bed here."}
	var rollback_run := run.to_dict()
	var rollback_environment := run.current_environment.duplicate(true)
	var rollback_world_map := run.world_map.duplicate(true)
	var rollback_room_states := run.grand_casino_room_states.duplicate(true)
	var rng := run.create_rng()
	var hours := rng.randi_range(RunState.HOME_SLEEP_MIN_HOURS, RunState.HOME_SLEEP_MAX_HOURS)
	run.save_rng(rng)
	var minutes := hours * 60
	var heat_before := run.suspicion_level()
	var drunk_before := run.drunk_level
	var pending_drunk_before := run.pending_drunk_absorption_amount()
	if pending_drunk_before > 0:
		run.change_pending_drunk_absorption(-pending_drunk_before)
	var heat_recovery := mini(heat_before, hours * RunState.HOME_SLEEP_HEAT_RECOVERY_PER_HOUR)
	if heat_recovery > 0:
		run.add_suspicion("home_sleep", -heat_recovery, "recovery", true, {
			"environment_id": str(run.current_environment.get("id", "")),
			"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
		})
	var drunk_recovery := mini(run.drunk_level, hours * RunState.HOME_SLEEP_DRUNK_RECOVERY_PER_HOUR)
	if drunk_recovery > 0:
		run.change_drunk(-drunk_recovery)
	var clock_result := run.advance_game_clock_minutes(minutes)
	if not bool(clock_result.get("ok", false)):
		run.from_dict(rollback_run)
		run.current_environment = rollback_environment
		run.world_map = rollback_world_map
		run.grand_casino_room_states = rollback_room_states
		return {"ok": false, "message": "Sleep could not cross the night boundary safely.", "errors": JsonCoerceScript._copy_array(clock_result.get("errors", []))}
	var heat_after := run.suspicion_level()
	var drunk_after := run.drunk_level
	var message := "You sleep for %d hours and wake with a clearer head." % hours
	run.log_story({
		"type": "home_sleep",
		"hours": hours,
		"minutes": minutes,
		"heat_delta": heat_after - heat_before,
		"drunk_delta": drunk_after - drunk_before,
		"pending_drunk_cleared": pending_drunk_before,
		"game_clock_minutes": run.game_clock_minutes,
		"environment_id": str(run.current_environment.get("id", "")),
		"message": message,
	})
	return {
		"ok": true,
		"type": "home_sleep",
		"hours": hours,
		"minutes": minutes,
		"heat_before": heat_before,
		"heat_after": heat_after,
		"heat_delta": heat_after - heat_before,
		"drunk_before": drunk_before,
		"drunk_after": drunk_after,
		"drunk_delta": drunk_after - drunk_before,
		"pending_drunk_cleared": pending_drunk_before,
		"message": message,
	}


static func status_summary(run: RunState) -> String:
	if run.home_state.is_empty():
		return "No home clock."
	if bool(run.home_state.get("lost", false)):
		return "Home lost on day %d." % maxi(1, int(run.home_state.get("lost_day", run.game_day())))
	var name := str(run.home_state.get("display_name", "Home"))
	var tenure := JsonCoerceScript._copy_dict(run.home_state.get("tenure", {}))
	var tenure_type := str(tenure.get("type", "")).strip_edges()
	if tenure_type == RunState.HOME_TENURE_STAY:
		var days_remaining := maxi(0, int(tenure.get("days_remaining", 0)))
		var day_word := "day" if days_remaining == 1 else "days"
		return "%s: %d prepaid %s left." % [name, days_remaining, day_word]
	if tenure_type == RunState.HOME_TENURE_RENT:
		var status := tenure_status(run)
		var rent_amount := int(status.get("amount", tenure.get("rent_amount", 0)))
		var payment_label := str(status.get("payment_label", tenure.get("payment_label", "rent"))).strip_edges().to_lower()
		if payment_label.is_empty():
			payment_label = "rent"
		if bool(status.get("due", false)):
			if bool(status.get("overdue", false)):
				return "%s: %s $%d overdue, %d grace day(s) left." % [name, payment_label, rent_amount, int(status.get("grace_remaining", 0))]
			return "%s: %s $%d due today." % [name, payment_label, rent_amount]
		return "%s: %s $%d due day %d." % [name, payment_label, rent_amount, int(status.get("due_day", run.game_day()))]
	return name


static func tenure_status(run: RunState) -> Dictionary:
	if run.home_state.is_empty():
		return {"active": false, "summary": "No home."}
	var state := normalize_state(run.home_state)
	var tenure := JsonCoerceScript._copy_dict(state.get("tenure", {}))
	var tenure_type := str(tenure.get("type", "")).strip_edges()
	var current_day := run.game_day()
	if tenure.is_empty() and state.active:
		return {"active": true, "type": "free", "due": false, "summary": state.display_name}
	if bool(state.get("lost", false)) or not bool(state.get("active", false)):
		return {
			"active": false,
			"lost": true,
			"summary": "Home access is lost.",
		}
	if tenure_type == RunState.HOME_TENURE_STAY:
		var days_remaining := maxi(0, int(tenure.get("days_remaining", 0)))
		var day_word := "day" if days_remaining == 1 else "days"
		return {
			"active": true,
			"type": RunState.HOME_TENURE_STAY,
			"days_remaining": days_remaining,
			"renewal_cost": maxi(0, int(tenure.get("renewal_cost", 0))),
			"renewal_days": maxi(1, int(tenure.get("renewal_days", 1))),
			"due": days_remaining <= 1,
			"overdue": days_remaining <= 0,
			"summary": "%s: %d prepaid %s left." % [str(state.get("display_name", "Home")), days_remaining, day_word],
		}
	var due_day := maxi(1, int(tenure.get("due_day", current_day)))
	var grace_days := maxi(0, int(tenure.get("grace_days", 0)))
	var overdue_days := maxi(0, current_day - due_day)
	var due := current_day >= due_day
	var rent_amount := maxi(0, int(tenure.get("rent_amount", 0)))
	var payment_label := str(tenure.get("payment_label", "rent")).strip_edges().to_lower()
	if payment_label.is_empty():
		payment_label = "rent"
	var action_label := str(tenure.get("action_label", "Pay %s" % payment_label.capitalize())).strip_edges()
	if action_label.is_empty():
		action_label = "Pay %s" % payment_label.capitalize()
	var summary := "%s: %s $%d due day %d." % [str(state.get("display_name", "Home")), payment_label, rent_amount, due_day]
	if due:
		summary = "%s: %s $%d due today." % [str(state.get("display_name", "Home")), payment_label, rent_amount]
	if overdue_days > 0:
		summary = "%s: %s $%d overdue, %d grace day(s) left." % [str(state.get("display_name", "Home")), payment_label, rent_amount, maxi(0, grace_days - overdue_days)]
	return {
		"active": true,
		"type": RunState.HOME_TENURE_RENT,
		"amount": rent_amount,
		"payment_label": payment_label,
		"action_label": action_label,
		"due_day": due_day,
		"cycle_days": maxi(1, int(tenure.get("cycle_days", 1))),
		"grace_days": grace_days,
		"due": due,
		"overdue": overdue_days > 0,
		"overdue_days": overdue_days,
		"grace_remaining": maxi(0, grace_days - overdue_days),
		"eviction_day": due_day + grace_days + 1,
		"summary": summary,
	}


static func tenure_action_status(run: RunState) -> Dictionary:
	var status := tenure_status(run)
	if not bool(status.get("active", false)) or not run.is_current_home_environment():
		return {"available": false, "enabled": false, "label": "Home", "disabled_reason": "No active home tenure here."}
	var tenure_type := str(status.get("type", ""))
	if tenure_type == RunState.HOME_TENURE_STAY:
		var renewal_cost := maxi(0, int(status.get("renewal_cost", 0)))
		var enabled := run.bankroll >= renewal_cost
		return {
			"available": true,
			"enabled": enabled,
			"type": RunState.HOME_TENURE_STAY,
			"label": "Renew Stay",
			"cost": renewal_cost,
			"disabled_reason": "" if enabled else "Need $%d to renew the room." % renewal_cost,
		}
	if tenure_type == RunState.HOME_TENURE_RENT:
		var payment_label := str(status.get("payment_label", "rent")).strip_edges().to_lower()
		if payment_label.is_empty():
			payment_label = "rent"
		var action_label := str(status.get("action_label", "Pay %s" % payment_label.capitalize())).strip_edges()
		if action_label.is_empty():
			action_label = "Pay %s" % payment_label.capitalize()
		if not bool(status.get("due", false)):
			return {
				"available": false,
				"enabled": false,
				"type": RunState.HOME_TENURE_RENT,
				"label": action_label,
				"payment_label": payment_label,
				"cost": int(status.get("amount", 0)),
				"disabled_reason": "%s is not due until day %d." % [payment_label.capitalize(), int(status.get("due_day", run.game_day()))],
			}
		var amount := maxi(0, int(status.get("amount", 0)))
		var enabled := run.bankroll >= amount
		return {
			"available": true,
			"enabled": enabled,
			"type": RunState.HOME_TENURE_RENT,
			"label": action_label,
			"payment_label": payment_label,
			"cost": amount,
			"disabled_reason": "" if enabled else "Need $%d to pay %s." % [amount, payment_label],
		}
	return {"available": false, "enabled": false, "label": "Home", "disabled_reason": "Home tenure is not configured."}


static func pay_tenure(run: RunState) -> Dictionary:
	var action := tenure_action_status(run)
	if not bool(action.get("available", false)):
		return {"ok": false, "message": str(action.get("disabled_reason", "No payment is due."))}
	if not bool(action.get("enabled", false)):
		return {"ok": false, "message": str(action.get("disabled_reason", "Not enough bankroll."))}
	var tenure := JsonCoerceScript._copy_dict(run.home_state.get("tenure", {}))
	var action_type := str(action.get("type", ""))
	var cost := maxi(0, int(action.get("cost", 0)))
	if cost > 0:
		run.change_bankroll(-cost, true)
		run.run_spending_score = maxi(0, run.run_spending_score + cost)
	var message := ""
	if action_type == RunState.HOME_TENURE_STAY:
		var added_days := maxi(1, int(tenure.get("renewal_days", 1)))
		tenure["days_remaining"] = maxi(0, int(tenure.get("days_remaining", 0))) + added_days
		run.home_state["tenure"] = tenure
		message = "Renewed the room for %d more day(s)." % added_days
	elif action_type == RunState.HOME_TENURE_RENT:
		var cycle_days := maxi(1, int(tenure.get("cycle_days", 1)))
		tenure["due_day"] = run.game_day() + cycle_days
		run.home_state["tenure"] = tenure
		var payment_label := str(action.get("payment_label", tenure.get("payment_label", "rent"))).strip_edges().to_lower()
		if payment_label.is_empty():
			payment_label = "rent"
		message = "Paid %s. Next due day %d." % [payment_label, int(tenure.get("due_day", run.game_day()))]
	else:
		return {"ok": false, "message": "Home payment is not configured."}
	run.log_story({
		"type": "home_tenure_payment",
		"home_archetype_id": str(run.home_state.get("home_archetype_id", "")),
		"amount": cost,
		"day": run.game_day(),
		"message": message,
	})
	return {"ok": true, "message": message, "bankroll_delta": -cost}


static func place_container(run: RunState, item_id: String, display_name: String, capacity: int) -> Dictionary:
	var clean_item_id := item_id.strip_edges()
	if clean_item_id.is_empty() or capacity <= 0:
		return {"ok": false, "message": "Container item is not configured."}
	if not run.is_current_home_environment():
		return {"ok": false, "message": "Containers can only be placed at your home."}
	if not run.inventory.has(clean_item_id):
		return {"ok": false, "message": "That container is not in your inventory."}
	var containers := run.current_home_containers()
	var container_id := _next_home_container_id(run, containers, clean_item_id)
	run.remove_item(clean_item_id)
	containers.append({
		"id": container_id,
		"item_id": clean_item_id,
		"display_name": display_name if not display_name.strip_edges().is_empty() else clean_item_id.replace("_", " ").capitalize(),
		"capacity": maxi(1, capacity),
		"items": [],
	})
	_set_current_home_containers(run, containers)
	var message := "Placed %s at home." % str(display_name if not display_name.strip_edges().is_empty() else clean_item_id.replace("_", " ").capitalize())
	run.log_story({
		"type": "home_container_placed",
		"container_id": container_id,
		"item_id": clean_item_id,
		"day": run.game_day(),
		"message": message,
	})
	return {"ok": true, "message": message, "container_id": container_id}


# The run owns the resolved items. Keep their complete record, including
# rolled effects and identity, separate from the persistent collection.
static func transfer(run: RunState, service: MetaCollectionService, index: int, taking: bool) -> Dictionary:
	if not run.is_current_home_environment() or not run.home_state.get("owned", false):
		return {"ok": false, "message": "This isn’t your place."}
	var stored: Array = run.home_state.get("storage", [])
	var source := stored if taking else run.inventory
	if index < 0 or index >= source.size():
		return {"ok": false, "message": "Choose an item."}
	var item: Variant = source[index]
	var id := RunState._inventory_item_id(item)
	if taking:
		if run.inventory.has(item): return {"ok": false, "message": "Already carrying one."}
		var grant := RunState.ItemGrants.grant(run, item, "pickup")
		if not grant.ok: return grant
		stored.remove_at(index)
	else:
		var used := stored_space(run, service)
		if used + RunState.ItemGrants.CarryRules.space(item) > service.storage_slots():
			return {"ok": false, "message": "No room at Home."}
		if RunState.ItemGrants.CarryRules.space(item) == 0:
			return {"ok": false, "message": "This stays with you and takes no space."}
		stored.append(item)
		run.inventory.remove_at(index)
		if run.active_item_id == id: run.active_item_id = ""
	run.home_state.storage = stored
	run.invalidate_inventory_effect_cache()
	return {"ok": true, "message": "Taken." if taking else "Stored."}


static func stored_space(run: RunState, service: MetaCollectionService) -> int:
	var used := RunState.ItemGrants.CarryRules.count(run.home_state.get("storage", []))
	var packed: Array = run.challenge_modifiers().get("meta_collection_carried_instance_ids", [])
	for item in service.presentation_snapshot().owned_instances:
		if not packed.has(int(item.instance_id)): used += service._space(item)
	return used


static func store_item(run: RunState, container_id: String, item_id: String) -> Dictionary:
	var clean_container_id := container_id.strip_edges()
	var clean_item_id := item_id.strip_edges()
	if clean_container_id.is_empty() or clean_item_id.is_empty():
		return {"ok": false, "message": "Storage transfer is not configured."}
	if not run.is_current_home_environment():
		return {"ok": false, "message": "Home storage is not available here."}
	if not run.inventory.has(clean_item_id):
		return {"ok": false, "message": "That item is not in your inventory."}
	var containers := run.current_home_containers()
	var index := _container_index(containers, clean_container_id)
	if index < 0:
		return {"ok": false, "message": "Container is no longer available."}
	var container: Dictionary = containers[index]
	if bool(container.get("meta_loadout", false)):
		return {"ok": false, "message": "Meta-home loadout bags mirror the items already packed for this run."}
	var stored_items := JsonCoerceScript._copy_array(container.get("items", []))
	var capacity := maxi(0, int(container.get("capacity", 0)))
	if stored_items.size() >= capacity:
		return {"ok": false, "message": "%s is full." % str(container.get("display_name", "Container"))}
	run.remove_item(clean_item_id)
	stored_items.append(clean_item_id)
	container["items"] = stored_items
	containers[index] = container
	_set_current_home_containers(run, containers)
	var message := "Stored %s in %s." % [clean_item_id.replace("_", " ").capitalize(), str(container.get("display_name", "Container"))]
	return {"ok": true, "message": message, "container_id": clean_container_id, "item_id": clean_item_id}


static func retrieve_item(run: RunState, container_id: String, item_id: String) -> Dictionary:
	var clean_container_id := container_id.strip_edges()
	var clean_item_id := item_id.strip_edges()
	if clean_container_id.is_empty() or clean_item_id.is_empty():
		return {"ok": false, "message": "Storage transfer is not configured."}
	if not run.is_current_home_environment():
		return {"ok": false, "message": "Home storage is not available here."}
	if run.inventory.has(clean_item_id):
		return {"ok": false, "message": "You already carry %s." % clean_item_id.replace("_", " ").capitalize()}
	var containers := run.current_home_containers()
	var index := _container_index(containers, clean_container_id)
	if index < 0:
		return {"ok": false, "message": "Container is no longer available."}
	var container: Dictionary = containers[index]
	if bool(container.get("meta_loadout", false)):
		return {"ok": false, "message": "These items are already carried from the meta-home loadout."}
	var stored_items := JsonCoerceScript._copy_array(container.get("items", []))
	if not stored_items.has(clean_item_id):
		return {"ok": false, "message": "That item is not stored here."}
	var grant := RunState.ItemGrants.grant(run, clean_item_id, "pickup")
	if not grant.ok: return grant
	stored_items.erase(clean_item_id)
	container["items"] = stored_items
	containers[index] = container
	_set_current_home_containers(run, containers)
	var message := "Took %s from %s." % [clean_item_id.replace("_", " ").capitalize(), str(container.get("display_name", "Container"))]
	return {"ok": true, "message": message, "container_id": clean_container_id, "item_id": clean_item_id}


static func move_item(run: RunState, from_container_id: String, to_container_id: String, item_id: String) -> Dictionary:
	var clean_from_container_id := from_container_id.strip_edges()
	var clean_to_container_id := to_container_id.strip_edges()
	var clean_item_id := item_id.strip_edges()
	if clean_from_container_id.is_empty() or clean_to_container_id.is_empty() or clean_item_id.is_empty():
		return {"ok": false, "message": "Storage transfer is not configured."}
	if clean_from_container_id == clean_to_container_id:
		return {"ok": false, "message": "Choose another container."}
	if not run.is_current_home_environment():
		return {"ok": false, "message": "Home storage is not available here."}
	var containers := run.current_home_containers()
	var from_index := _container_index(containers, clean_from_container_id)
	var to_index := _container_index(containers, clean_to_container_id)
	if from_index < 0 or to_index < 0:
		return {"ok": false, "message": "Container is no longer available."}
	var from_container: Dictionary = containers[from_index]
	var to_container: Dictionary = containers[to_index]
	if bool(from_container.get("meta_loadout", false)):
		return {"ok": false, "message": "These items are already carried from the meta-home loadout."}
	if bool(to_container.get("meta_loadout", false)):
		return {"ok": false, "message": "Meta-home loadout bags are read-only during this run."}
	var from_items := JsonCoerceScript._copy_array(from_container.get("items", []))
	var to_items := JsonCoerceScript._copy_array(to_container.get("items", []))
	if not from_items.has(clean_item_id):
		return {"ok": false, "message": "That item is not stored here."}
	var to_capacity := maxi(0, int(to_container.get("capacity", 0)))
	if to_capacity > 0 and to_items.size() >= to_capacity:
		return {"ok": false, "message": "%s is full." % str(to_container.get("display_name", "Container"))}
	from_items.erase(clean_item_id)
	to_items.append(clean_item_id)
	from_container["items"] = from_items
	to_container["items"] = to_items
	containers[from_index] = from_container
	containers[to_index] = to_container
	_set_current_home_containers(run, containers)
	var message := "Moved %s from %s to %s." % [
		clean_item_id.replace("_", " ").capitalize(),
		str(from_container.get("display_name", "Container")),
		str(to_container.get("display_name", "Container")),
	]
	return {
		"ok": true,
		"message": message,
		"from_container_id": clean_from_container_id,
		"to_container_id": clean_to_container_id,
		"item_id": clean_item_id,
	}


static func lose_home(run: RunState, reason: String = "lost") -> Dictionary:
	if run.home_state.get("owned", false):
		return {"ok": false, "message": "This home is yours."}
	if run.home_state.is_empty() or bool(run.home_state.get("lost", false)):
		return {"ok": false, "message": "Home access is already gone."}
	var clean_reason := reason.strip_edges()
	if clean_reason.is_empty():
		clean_reason = "lost"
	var home_node_id := str(run.home_state.get("home_node_id", "")).strip_edges()
	var losing_current_home := run.is_current_home_environment()
	run.home_state["active"] = false
	run.home_state["lost"] = true
	run.home_state["lost_reason"] = clean_reason
	run.home_state["lost_day"] = run.game_day()
	run.narrative_flags["home_lost"] = true
	run.narrative_flags["home_lost_reason"] = clean_reason
	if losing_current_home:
		run.current_environment["home_containers"] = []
		run.current_environment["home_lost"] = true
		run.current_environment["layout"] = EnvironmentInstance.ensure_generated_layout(run.current_environment)
	if not run.world_map.is_empty() and not home_node_id.is_empty():
		run.world_map = WorldMap.mark_home_lost(run.world_map, home_node_id)
	var message := "Your home access is gone. Anything stored there is lost."
	run.log_story({
		"type": "home_lost",
		"home_node_id": home_node_id,
		"reason": clean_reason,
		"day": run.game_day(),
		"message": message,
	})
	return {"ok": true, "message": message}


static func advance_day_rollovers(run: RunState, previous_day: int, next_day: int) -> void:
	if previous_day >= next_day or not run.home_is_active():
		return
	for day in range(previous_day + 1, next_day + 1):
		_advance_home_for_day(run, day)
		if not run.home_is_active():
			return


static func _advance_home_for_day(run: RunState, current_day: int) -> void:
	var tenure := JsonCoerceScript._copy_dict(run.home_state.get("tenure", {}))
	var tenure_type := str(tenure.get("type", "")).strip_edges()
	if tenure_type == RunState.HOME_TENURE_STAY:
		var days_remaining := maxi(0, int(tenure.get("days_remaining", 0)) - 1)
		tenure["days_remaining"] = days_remaining
		run.home_state["tenure"] = tenure
		if days_remaining <= 0:
			lose_home(run, "stay_expired")
	elif tenure_type == RunState.HOME_TENURE_RENT:
		var due_day := maxi(1, int(tenure.get("due_day", current_day)))
		var grace_days := maxi(0, int(tenure.get("grace_days", 0)))
		if current_day > due_day + grace_days:
			lose_home(run, "evicted")


static func _set_current_home_containers(run: RunState, containers: Array) -> void:
	run.current_environment["home_containers"] = normalize_containers(containers)
	run.current_environment["layout"] = EnvironmentInstance.ensure_generated_layout(run.current_environment)
	run.store_current_world_node_environment()


static func _next_home_container_id(run: RunState, containers: Array, item_id: String) -> String:
	var next_index := maxi(1, int(run.current_environment.get("home_container_index", 0)) + 1)
	var existing: Dictionary = {}
	for container_value in containers:
		if typeof(container_value) != TYPE_DICTIONARY:
			continue
		var container: Dictionary = container_value
		var existing_id := str(container.get("id", "")).strip_edges()
		if not existing_id.is_empty():
			existing[existing_id] = true
	while true:
		var candidate := "%s_%02d" % [item_id, next_index]
		if not existing.has(candidate):
			run.current_environment["home_container_index"] = next_index
			return candidate
		next_index += 1
	return "%s_%02d" % [item_id, next_index]


static func _container_index(containers: Array, container_id: String) -> int:
	for index in range(containers.size()):
		if typeof(containers[index]) != TYPE_DICTIONARY:
			continue
		var container: Dictionary = containers[index]
		if str(container.get("id", "")) == container_id:
			return index
	return -1


static func normalize_containers(containers: Array) -> Array:
	var result: Array = []
	for container_value in containers:
		if typeof(container_value) != TYPE_DICTIONARY:
			continue
		var container: Dictionary = container_value
		var container_id := str(container.get("id", "")).strip_edges()
		var item_id := str(container.get("item_id", "")).strip_edges()
		if container_id.is_empty():
			container_id = item_id
		if container_id.is_empty() or item_id.is_empty():
			continue
		var normalized_items: Array = []
		for item_value in JsonCoerceScript._copy_array(container.get("items", [])):
			var stored_item_id := str(item_value).strip_edges()
			if not stored_item_id.is_empty():
				normalized_items.append(stored_item_id)
		var capacity := maxi(0, int(container.get("capacity", normalized_items.size())))
		if normalized_items.size() > capacity and capacity > 0:
			normalized_items = normalized_items.slice(0, capacity)
		var normalized_container := {
			"id": container_id,
			"item_id": item_id,
			"display_name": str(container.get("display_name", item_id.replace("_", " ").capitalize())),
			"capacity": capacity,
			"items": normalized_items,
		}
		if bool(container.get("meta_loadout", false)):
			normalized_container["meta_loadout"] = true
			normalized_container["meta_container_instance_id"] = maxi(0, int(container.get("meta_container_instance_id", 0)))
			var item_definitions := JsonCoerceScript._copy_dict(container.get("item_definitions", {}))
			var normalized_definitions := {}
			for stored_item_id in normalized_items:
				var stored_definition := JsonCoerceScript._copy_dict(item_definitions.get(stored_item_id, {}))
				if not stored_definition.is_empty():
					normalized_definitions[stored_item_id] = stored_definition
			normalized_container["item_definitions"] = normalized_definitions
		result.append(normalized_container)
	return result


static func normalize_state(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	var normalized := data.duplicate(true)
	var lost := bool(normalized.get("lost", false))
	normalized["active"] = bool(normalized.get("active", not lost)) and not lost
	normalized["lost"] = lost
	normalized["act_index"] = maxi(0, int(normalized.get("act_index", 0)))
	normalized["home_archetype_id"] = str(normalized.get("home_archetype_id", "")).strip_edges()
	normalized["home_node_id"] = str(normalized.get("home_node_id", normalized.get("home_archetype_id", ""))).strip_edges()
	normalized["parent_archetype_id"] = str(normalized.get("parent_archetype_id", "")).strip_edges()
	normalized["display_name"] = str(normalized.get("display_name", normalized.get("home_archetype_id", "Home"))).strip_edges()
	if normalized["display_name"].is_empty():
		normalized["display_name"] = "Home"
	normalized["started_day"] = maxi(1, int(normalized.get("started_day", 1)))
	normalized["lost_day"] = maxi(0, int(normalized.get("lost_day", 0)))
	normalized["lost_reason"] = str(normalized.get("lost_reason", ""))
	if normalized.get("owned", false):
		normalized.tenure = {}
		return normalized
	var tenure := JsonCoerceScript._copy_dict(normalized.get("tenure", {}))
	var tenure_type := str(tenure.get("type", "")).strip_edges().to_lower()
	if tenure_type == RunState.HOME_TENURE_STAY:
		tenure["type"] = RunState.HOME_TENURE_STAY
		tenure["days_remaining"] = maxi(0, int(tenure.get("days_remaining", tenure.get("prepaid_days", 0))))
		tenure["renewal_cost"] = maxi(0, int(tenure.get("renewal_cost", 0)))
		tenure["renewal_days"] = maxi(1, int(tenure.get("renewal_days", 1)))
		tenure["expiry_message"] = str(tenure.get("expiry_message", ""))
	elif tenure_type == RunState.HOME_TENURE_RENT:
		tenure["type"] = RunState.HOME_TENURE_RENT
		tenure["rent_amount"] = maxi(0, int(tenure.get("rent_amount", 0)))
		tenure["due_day"] = maxi(1, int(tenure.get("due_day", 1)))
		tenure["cycle_days"] = maxi(1, int(tenure.get("cycle_days", 1)))
		tenure["grace_days"] = maxi(0, int(tenure.get("grace_days", 0)))
		tenure["payment_label"] = str(tenure.get("payment_label", "rent")).strip_edges().to_lower()
		if str(tenure.get("payment_label", "")).is_empty():
			tenure["payment_label"] = "rent"
		tenure["action_label"] = str(tenure.get("action_label", "Pay %s" % str(tenure.get("payment_label", "rent")).capitalize())).strip_edges()
		if str(tenure.get("action_label", "")).is_empty():
			tenure["action_label"] = "Pay %s" % str(tenure.get("payment_label", "rent")).capitalize()
		tenure["eviction_message"] = str(tenure.get("eviction_message", ""))
	else:
		tenure = {}
	normalized["tenure"] = tenure
	return normalized
