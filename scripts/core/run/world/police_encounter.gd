extends RefCounted

const DeliveryRunModelScript := preload("res://scripts/core/town/delivery_run_model.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const NumbersDesk := preload("res://scripts/core/run/world/numbers_desk.gd")
const NumbersModelScript := preload("res://scripts/core/town/numbers_model.gd")
const PoliceSweepModelScript := preload("res://scripts/core/town/police_sweep_model.gd")


static func check_police_sweep_boundary(run: RunState) -> Dictionary:
	if run.town_state == null or run.current_environment.is_empty() or run.is_terminal():
		return {}
	var node_id := run.current_world_node_id()
	if node_id.is_empty() or node_id.begins_with("grand_casino"):
		return {}
	if run.town_state.sweep_is_at(node_id):
		var rollback: Dictionary = run._environment_turn_snapshot()
		run.town_state.record_sweep_sighting("direct", run._world1_host_capability)
		if run.crew_capability_active("sweep_intel"):
			run.report_sweep_intel_at_boundary()
		var claim := run.town_state.claim_sweep_encounter(node_id, run._world1_host_capability)
		if claim.is_empty(): return {}
		var proposal := run.town_state.police_sweep.encounter_proposal(claim, _sweep_cargo_context(run), _sweep_exit_node_ids(run, node_id), run._world1_host_capability, run.crew_capability_active("sweep_intel"))
		var result := _resolve(run, claim, run._world1_host_capability, proposal)
		if result.is_empty():
			run._apply_environment_turn_snapshot(rollback, false)
		return result
	if run.town_state.sweep_adjacent_sighting_due(node_id):
		var marker := run.town_state.record_sweep_sighting("adjacent", run._world1_host_capability)
		run.enqueue_triggered_event("police_sweep_adjacent_sighting", "police_sweep", {
			"sweep_marker": marker,
			"node_id": node_id,
		}, {"presentation": "talk"})
		return {"outcome": "adjacent_sighting", "marker": marker}
	return {}


static func _resolve(run: RunState, claim: Dictionary, host_capability: Variant = null, proposal: Dictionary = {}) -> Dictionary:
	if claim.is_empty() or run.town_state == null or host_capability == null or host_capability != run._world1_host_capability \
			or PoliceSweepModelScript.normalize_encounter_proposal(proposal).is_empty():
		return {}
	var tuning := run.town_state.sweep_encounter_config()
	var heat := run.suspicion_level()
	var contraband_ids := _carried_contraband_ids(run)
	var street_debt_count := _active_street_debt_count(run)
	var score := _sweep_heat_points(heat, JsonCoerceScript._copy_array(tuning.get("heat_bands", [])))
	score += contraband_ids.size() * maxi(0, int(tuning.get("contraband_points_each", 2)))
	score += street_debt_count * maxi(0, int(tuning.get("street_debt_points_each", 1)))
	var node_id := str(claim.get("node_id", run.current_world_node_id()))
	var archetype_id := str(run.current_environment.get("archetype_id", node_id))
	var punchline := node_id == "small_underground_casino" or archetype_id == "small_underground_casino"
	var punchline_threshold := clampi(int(tuning.get("punchline_l2_heat_threshold", 75)), 0, 100)
	var outcome := "pass_over"
	if not punchline:
		if score <= int(tuning.get("pass_over_max_score", 1)):
			outcome = "pass_over"
		elif score <= int(tuning.get("shakedown_max_score", 4)):
			outcome = "shakedown"
		elif score <= int(tuning.get("confiscation_max_score", 7)):
			outcome = "confiscation"
		else:
			outcome = "travel_lock"
	elif heat >= punchline_threshold:
		outcome = "punchline_l2_near_miss"
	var result := {
		"type": "police_sweep_encounter",
		"outcome": outcome,
		"score": score,
		"heat": heat,
		"contraband_count": contraband_ids.size(),
		"street_debt_count": street_debt_count,
		"node_id": node_id,
		"segment_index": int(claim.get("segment_index", -1)),
		"run_continues": true,
		"punchline_layer": 2 if outcome == "punchline_l2_near_miss" else 1 if punchline else 0,
		"encounter_public_state": PoliceSweepModelScript.encounter_public_state(proposal),
	}
	var encounter_rng := RngStream.new()
	var encounter_seed := maxi(1, int(claim.get("encounter_seed", run.seed_value)))
	encounter_rng.configure(encounter_seed, encounter_seed)
	match outcome:
		"pass_over":
			_apply_sweep_fee_or_delay(run,
				result,
				tuning.get("pass_over_fee", [2, 6]),
				maxi(1, int(tuning.get("pass_over_fallback_lock_actions", 1))),
				claim,
				encounter_rng
			)
		"shakedown":
			_apply_sweep_fee_or_delay(run,
				result,
				tuning.get("shakedown_fee", [10, 28]),
				maxi(1, int(tuning.get("shakedown_fallback_lock_actions", 1))),
				claim,
				encounter_rng
			)
		"confiscation":
			if not contraband_ids.is_empty():
				contraband_ids.sort()
				var confiscated_id := str(contraband_ids[encounter_rng.randi_range(0, contraband_ids.size() - 1)])
				if confiscated_id.begins_with("delivery:"):
					run.active_delivery_run = DeliveryRunModelScript.confiscate(run.active_delivery_run, "swept")
					run._apply_delivery_resolution()
				else:
					run.remove_item(confiscated_id)
				result["confiscated_item_id"] = confiscated_id
				result["cost_kind"] = "contraband"
				result["cost_amount"] = 1
			else:
				_apply_sweep_fee_or_delay(run,
					result,
					tuning.get("empty_confiscation_fee", [8, 16]),
					maxi(1, int(tuning.get("empty_confiscation_fallback_lock_actions", 2))),
					claim,
					encounter_rng
				)
		"travel_lock":
			if _sweep_foreign_travel_lock_active(run):
				_apply_sweep_foreign_lock_cost(run, result, tuning, encounter_rng, claim)
			else:
				var lock_range := _sweep_int_range(tuning.get("travel_lock_actions", [2, 4]), 2, 4)
				var rolled_lock := encounter_rng.randi_range(int(lock_range[0]), int(lock_range[1]))
				var lock_actions := _apply_sweep_delay(run, rolled_lock, claim)
				result["travel_lock_actions"] = lock_actions
				result["escape_after_actions"] = lock_actions
				result["cost_kind"] = "travel_delay"
				result["cost_amount"] = lock_actions
		"punchline_l2_near_miss":
			if _sweep_foreign_travel_lock_active(run):
				_apply_sweep_foreign_lock_cost(run, result, tuning, encounter_rng, claim)
			else:
				var near_miss_lock := _apply_sweep_delay(run, maxi(1, int(tuning.get("punchline_near_miss_lock_actions", 2))), claim)
				result["travel_lock_actions"] = near_miss_lock
				result["escape_after_actions"] = near_miss_lock
				result["cost_kind"] = "travel_delay"
				result["cost_amount"] = near_miss_lock
	if run.numbers_state != null and str(result.get("confiscated_item_id", "")).begins_with("delivery:numbers_slips"):
		var swept_bag_value := maxi(0, int(run.numbers_state.collection_state.get("bag_value", 0)))
		var swept_collection := run.numbers_state.confiscate_open_slips("collection_sweep")
		var collection_job_id := str(run.active_delivery_run.get("job_id", ""))
		var swept_heat := maxi(0, int(JsonCoerceScript._copy_dict(NumbersModelScript.tuning().get("runner", {})).get("swept_heat", 14)))
		if swept_heat > 0:
			run.add_suspicion("numbers_collection_swept", swept_heat, "contraband", true, {"node_id": node_id}, true)
		run.register_rumor_fact("numbers_whisper", "numbers_collection_swept:%d" % run._crew_action_index(), {
			"target_node_id": node_id, "source_id": "numbers_collection_swept", "fact_detail": "the collector lost the whole bag under blue lights",
		})
		result["numbers_collection_confiscated"] = swept_collection
		result["numbers_collection_bag_value_confiscated"] = swept_bag_value
		run.enqueue_triggered_event("numbers_lucky_swept_collection", "numbers", {
			"bag_value": swept_bag_value,
			"node_id": node_id,
			"job_id": collection_job_id,
		}, {"presentation": "talk"})
	if str(result.get("confiscated_item_id", "")) == "numbers_slips" and run.numbers_state != null:
		result["numbers_slips_confiscated"] = run.numbers_state.confiscate_open_slips("police_sweep")
	NumbersDesk.sync_inventory_marker(run)
	var tombstone := run.town_state.police_sweep.record_encounter_resolution(run._world1_host_capability, claim, outcome, str(result.get("cost_kind", "")), int(result.get("cost_amount", -1)))
	if tombstone.is_empty():
		return {}
	result["encounter_tombstone"] = tombstone
	var event_id := "police_sweep_%s" % outcome
	run.enqueue_triggered_event(event_id, "police_sweep", result, {"presentation": "talk"})
	run.log_story(result)
	return result


static func _sweep_cargo_context(run: RunState) -> Dictionary:
	if run.delivery_has_active_run():
		var snapshot := run.delivery_snapshot()
		var physical := JsonCoerceScript._copy_dict(snapshot.get("physical", {}))
		if str(physical.get("cargo_state", "")) == "carried":
			return {"cargo_id": "delivery:%s" % str(run.active_delivery_run.get("cargo_id", "cargo")), "cargo_label": str(run.active_delivery_run.get("cargo_label", "Delivery cargo")), "contraband": bool(snapshot.get("carrying_contraband", false))}
	var contraband := _carried_contraband_ids(run)
	if not contraband.is_empty():
		contraband.sort()
		return {"cargo_id": str(contraband[0]), "cargo_label": str(contraband[0]).replace("_", " ").capitalize(), "contraband": true}
	return {}


static func _sweep_exit_node_ids(run: RunState, node_id: String) -> Array:
	var result: Array = []
	for edge_value in JsonCoerceScript._copy_array(run.world_map.get("edges", [])):
		var edge := JsonCoerceScript._copy_dict(edge_value)
		var a := str(edge.get("a", "")); var b := str(edge.get("b", ""))
		var exit_id := b if a == node_id else a if b == node_id else ""
		if not exit_id.is_empty() and not result.has(exit_id): result.append(exit_id)
	result.sort()
	return result


static func _sweep_heat_points(heat: int, bands: Array) -> int:
	for band_value in bands:
		if typeof(band_value) != TYPE_DICTIONARY:
			continue
		var band: Dictionary = band_value
		if heat <= int(band.get("max", 100)):
			return maxi(0, int(band.get("points", 0)))
	return 0


static func _apply_sweep_fee_or_delay(run: RunState, result: Dictionary, fee_value: Variant, fallback_lock_actions: int, claim: Dictionary, rng: RngStream) -> void:
	var fee_range := _sweep_int_range(fee_value, 1, 1)
	var quoted_fee := rng.randi_range(int(fee_range[0]), int(fee_range[1]))
	var paid := mini(quoted_fee, maxi(0, run.bankroll - 1))
	if paid > 0:
		run.change_bankroll(-paid)
		result["fee"] = paid
		result["cost_kind"] = "cash"
		result["cost_amount"] = paid
		return
	if _sweep_foreign_travel_lock_active(run):
		_apply_sweep_foreign_lock_cost(run, result, run.town_state.sweep_encounter_config(), rng, claim)
		return
	var lock_actions := _apply_sweep_delay(run, maxi(1, fallback_lock_actions), claim)
	result["fee"] = 0
	result["travel_lock_actions"] = lock_actions
	result["escape_after_actions"] = lock_actions
	result["cost_kind"] = "travel_delay"
	result["cost_amount"] = lock_actions


static func _sweep_foreign_travel_lock_active(run: RunState) -> bool:
	return maxi(0, int(run.current_environment.get("travel_lock_remaining", 0))) > 0 \
		and str(run.current_environment.get("travel_lock_source", "")) != "police_sweep"


static func _apply_sweep_foreign_lock_cost(run: RunState, result: Dictionary, tuning: Dictionary, rng: RngStream, claim: Dictionary) -> void:
	var fine_range := _sweep_int_range(tuning.get("occupied_lock_fine", [6, 12]), 6, 12)
	var fine := rng.randi_range(int(fine_range[0]), int(fine_range[1]))
	var paid := mini(fine, maxi(0, run.bankroll - 1))
	result["foreign_lock_preserved"] = true
	if paid > 0:
		run.change_bankroll(-paid)
		result["fee"] = paid
		result["cost_kind"] = "cash"
		result["cost_amount"] = paid
		return
	var debt_id := "police_sweep_fine_%d_%d" % [int(claim.get("segment_index", 0)), int(claim.get("action_index", run.town_state.action_index))]
	run.add_debt({
		"id": debt_id,
		"lender_id": "police_sweep",
		"debt_kind": "cash",
		"principal": fine,
		"balance": fine,
		"status": "active",
		"source_location_id": run.current_world_node_id(),
	})
	result["debt_id"] = debt_id
	result["cost_kind"] = "street_debt"
	result["cost_amount"] = fine


static func _apply_sweep_delay(run: RunState, requested_actions: int, claim: Dictionary) -> int:
	var until_departure := maxi(1, int(claim.get("sweep_departure_action", run.town_state.action_index + 1)) - int(run.town_state.action_index))
	var lock_actions := mini(maxi(1, requested_actions), until_departure)
	run.current_environment["travel_locked_actions"] = maxi(int(run.current_environment.get("travel_locked_actions", 0)), lock_actions)
	run.current_environment["travel_lock_remaining"] = maxi(int(run.current_environment.get("travel_lock_remaining", 0)), lock_actions)
	run.current_environment["travel_lock_source"] = "police_sweep"
	return lock_actions


static func _sweep_int_range(value: Variant, fallback_min: int, fallback_max: int) -> Array:
	if typeof(value) == TYPE_ARRAY and (value as Array).size() >= 2:
		var first := int((value as Array)[0])
		var second := int((value as Array)[1])
		return [mini(first, second), maxi(first, second)]
	return [mini(fallback_min, fallback_max), maxi(fallback_min, fallback_max)]


static func _carried_contraband_ids(run: RunState) -> Array:
	var definitions := run._item_definition_index()
	var result: Array = []
	for inventory_entry in run.inventory:
		var item_id := RunState._inventory_item_id(inventory_entry)
		var definition := JsonCoerceScript._copy_dict(definitions.get(item_id, {}))
		var risk_flags := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(definition.get("risk_flags", [])))
		if str(definition.get("class", "")).strip_edges().to_lower() == "contraband" or risk_flags.has("contraband"):
			result.append(item_id)
	if run.delivery_has_active_run() and bool(run.delivery_snapshot().get("carrying_contraband", false)):
		var delivery_cargo_id := str(run.active_delivery_run.get("cargo_id", "cargo"))
		if not result.has(delivery_cargo_id):
			result.append("delivery:%s" % delivery_cargo_id)
	return result


static func _active_street_debt_count(run: RunState) -> int:
	var count := 0
	for debt_value in run.debt:
		if typeof(debt_value) != TYPE_DICTIONARY:
			continue
		var debt_data: Dictionary = debt_value
		if str(debt_data.get("debt_kind", "")) == "casino_marker":
			continue
		if ["active", "overdue", "favor_due"].has(str(debt_data.get("status", "active"))):
			count += 1
	return count
