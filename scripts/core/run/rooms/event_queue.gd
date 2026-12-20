extends RefCounted

const DeliveryJobs := preload("res://scripts/core/run/world/delivery_jobs.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const SaveNormalization := preload("res://scripts/core/run/persistence/save_normalization.gd")


static func event_cadence_begin_visit(run: RunState, environment_data: Dictionary) -> void:
	ensure_event_cadence(run)
	var visit_key := event_cadence_visit_key(run, environment_data)
	if visit_key.is_empty() or visit_key == str(run.event_cadence.get("visit_key", "")):
		return
	var rng := run.create_event_cadence_rng()
	var fires_this_visit := rng.randi_range(1, 100) <= RunState.EVENT_CADENCE_VISIT_EVENT_CHANCE_PERCENT
	var action_index := int(run.event_cadence.get("action_index", 0))
	run.event_cadence["visit_key"] = visit_key
	run.event_cadence["visit_should_fire"] = fires_this_visit
	run.event_cadence["visit_min_action"] = action_index + rng.randi_range(1, 3)
	run.event_cadence["visit_event_count"] = 0
	run.event_cadence["visit_event_ids"] = []
	run.event_cadence["visit_count"] = int(run.event_cadence.get("visit_count", 0)) + 1
	if not fires_this_visit:
		run.event_cadence["quiet_visit_count"] = int(run.event_cadence.get("quiet_visit_count", 0)) + 1
	run.save_event_cadence_rng(rng)


static func event_cadence_allows_world_event(run: RunState, event_id: String, trigger_type: String, source: String, event_definition: Dictionary = {}, departure_cadence: Dictionary = {}) -> bool:
	if event_id == "crew_favor_delivery": return run.crew_package_solicitation_available()
	ensure_event_cadence(run)
	var cadence_value: Variant = event_definition.get("cadence", {})
	var cadence: Dictionary = cadence_value if typeof(cadence_value) == TYPE_DICTIONARY else {}
	if not run.event_cadence_can_open_modal() and not bool(cadence.get("queue_while_modal", false)):
		return false
	if event_cadence_event_bypasses_budget(event_id, trigger_type, source, event_definition):
		return true
	# Travel checks run after arrival. The old room owns its exit event,
	# while the global action gap and modal breather remain live.
	var visit := departure_cadence if not departure_cadence.is_empty() else run.event_cadence
	var action_index := int(run.event_cadence.get("action_index", 0))
	if not bool(visit.get("visit_should_fire", false)):
		return false
	if int(visit.get("visit_event_count", 0)) >= 1:
		return false
	if action_index < int(visit.get("visit_min_action", 0)):
		return false
	if action_index - int(run.event_cadence.get("last_world_event_action", -9999)) < RunState.EVENT_CADENCE_GLOBAL_GAP_ACTIONS:
		return false
	if bool(cadence.get("minor", false)):
		# All small interruptions share one roll per eligible visit. Saved visit
		# identity keeps the roll stable across more actions and Continue.
		var roll := RngStream.derive_seed(run.seed_value, int(visit.get("visit_count", 0)), "minor_events|%s" % visit.get("visit_key", ""))
		if roll % 100 >= RunState.MINOR_EVENT_VISIT_CHANCE_PERCENT:
			return false
	var visit_event_ids_value: Variant = visit.get("visit_event_ids", [])
	var visit_event_ids: Array = visit_event_ids_value if typeof(visit_event_ids_value) == TYPE_ARRAY else []
	if visit_event_ids.has(event_id):
		return false
	return true


static func event_cadence_event_bypasses_budget(event_id: String, trigger_type: String, source: String, event_definition: Dictionary = {}) -> bool:
	var normalized_id := event_id.strip_edges()
	var cadence_value: Variant = event_definition.get("cadence", {})
	var cadence: Dictionary = cadence_value if typeof(cadence_value) == TYPE_DICTIONARY else {}
	if bool(cadence.get("bypass_budget", false)):
		return true
	if [RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID, RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID, "the_collector", "family_loan"].has(normalized_id):
		return true
	if ["event_chain", "debt", "lender", "showdown"].has(source):
		return true
	var conditions_value: Variant = event_definition.get("conditions", {})
	var conditions: Dictionary = conditions_value if typeof(conditions_value) == TYPE_DICTIONARY else {}
	if bool(conditions.get("requires_overdue_debt", false)):
		return true
	return trigger_type == "manual" and source == "event"


static func event_cadence_note_event_enqueued(run: RunState, event_id: String, world_budgeted: bool = true, departure_cadence: Dictionary = {}) -> void:
	var normalized_id := event_id.strip_edges()
	if normalized_id.is_empty():
		return
	ensure_event_cadence(run)
	var action_index := int(run.event_cadence.get("action_index", 0))
	var seen_counts := JsonCoerceScript._copy_dict(run.event_cadence.get("seen_event_counts", {}))
	seen_counts[normalized_id] = int(seen_counts.get(normalized_id, 0)) + 1
	run.event_cadence["seen_event_counts"] = seen_counts
	if not world_budgeted:
		return
	var visit := departure_cadence if not departure_cadence.is_empty() else run.event_cadence
	var visit_event_ids := JsonCoerceScript._copy_array(visit.get("visit_event_ids", []))
	if not visit_event_ids.has(normalized_id):
		visit_event_ids.append(normalized_id)
	visit["visit_event_ids"] = visit_event_ids
	visit["visit_event_count"] = int(visit.get("visit_event_count", 0)) + 1
	run.event_cadence["last_world_event_action"] = action_index


static func event_cadence_summary(run: RunState) -> Dictionary:
	ensure_event_cadence(run)
	return {
		"action_index": int(run.event_cadence.get("action_index", 0)),
		"visit_key": str(run.event_cadence.get("visit_key", "")),
		"visit_should_fire": bool(run.event_cadence.get("visit_should_fire", false)),
		"visit_event_count": int(run.event_cadence.get("visit_event_count", 0)),
		"quiet_visit_count": int(run.event_cadence.get("quiet_visit_count", 0)),
		"visit_count": int(run.event_cadence.get("visit_count", 0)),
		"last_world_event_action": int(run.event_cadence.get("last_world_event_action", -9999)),
	}


static func ensure_event_cadence(run: RunState) -> void:
	if run.event_cadence.is_empty():
		reset_event_cadence_state(run)


static func reset_event_cadence_state(run: RunState) -> void:
	run.event_cadence = _new_event_cadence_state(run)


static func _new_event_cadence_state(run: RunState) -> Dictionary:
	var base_rng := RngStream.new()
	base_rng.configure(run.seed_value, run.seed_value)
	var cadence_rng := base_rng.fork("event_cadence")
	return {
		"rng_seed": cadence_rng.seed_value,
		"rng_state": cadence_rng.state_value,
		"action_index": 0,
		"last_world_event_action": -9999,
		"last_modal_closed_action": -9999,
		"visit_key": "",
		"visit_should_fire": false,
		"visit_min_action": 0,
		"visit_event_count": 0,
		"visit_event_ids": [],
		"seen_event_counts": {},
		"visit_count": 0,
		"quiet_visit_count": 0,
	}


static func event_cadence_visit_key(run: RunState, environment_data: Dictionary) -> String:
	var environment_id := str(environment_data.get("id", "")).strip_edges()
	if environment_id.is_empty():
		environment_id = str(environment_data.get("world_node_id", environment_data.get("archetype_id", ""))).strip_edges()
	if environment_id.is_empty():
		return ""
	return "%s#%d" % [environment_id, run.environment_travel_count()]


static func enqueue_triggered_event(run: RunState, event_id: String, source: String = "", context: Dictionary = {}, entry_overrides: Dictionary = {}, event_environment: Variant = null) -> bool:
	# Rourke's summons, questions and table lines run outside the room queue.
	if run.rourke_showdown_pending_or_active():
		return false
	var normalized_id := event_id.strip_edges()
	if normalized_id == "crew_favor_delivery" and not run.crew_package_solicitation_available(): return false
	if normalized_id.is_empty():
		return false
	if run.is_terminal() and str(entry_overrides.get("presentation", "modal")) == "talk":
		return false
	if str(run.active_triggered_event.get("event_id", "")) == normalized_id:
		return false
	for entry_value in run.pending_triggered_events:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		if str(entry.get("event_id", "")) == normalized_id:
			return false
	if run.pending_triggered_events.size() >= RunState.MAX_PENDING_TRIGGERED_EVENTS:
		return false
	var manual_talk := source == "event_object" or str(context.get("source", "")) == "event_object"
	if str(entry_overrides.get("presentation", "modal")) == "talk" and not manual_talk:
		if run.neutral_talk_dismissed_at_current_boundary(normalized_id):
			return false
	if normalized_id == "crew_favor_delivery" and not DeliveryJobs.crew_package_hourly_attempt(run): return false
	var entry := {
		"event_id": normalized_id,
		"source": source,
		"context": context,
		"environment_id": str(run.current_environment.get("id", "")),
		"environment_turns": int(run.current_environment.get("turns", 0)),
	}
	for key in entry_overrides.keys():
		entry[str(key)] = entry_overrides[key]
	if normalized_id == "crew_favor_delivery":
		run.narrative_flags["crew_package_next_offer_clock"] = run.game_clock_minutes + RunState.CREW_PACKAGE_OFFER_COOLDOWN_MINUTES
	var queued := SaveNormalization.normalize_triggered_event_entry(entry)
	# Snapshot the room once, after admission.
	if event_environment is Dictionary:
		queued["context"]["environment_snapshot"] = RunState.environment_context_snapshot(event_environment)
	run.pending_triggered_events.append(queued)
	return true


static func enqueue_dialogue(run: RunState, dialogue_id: String, event_id: String, speaker: Dictionary, current_node: String, source: String = "dialogue", context: Dictionary = {}) -> bool:
	var clean_dialogue_id := dialogue_id.strip_edges()
	var clean_event_id := event_id.strip_edges()
	if clean_dialogue_id.is_empty():
		return false
	if clean_event_id.is_empty():
		clean_event_id = "dialogue:%s" % clean_dialogue_id
	var node_id := current_node.strip_edges()
	var overrides := {
		"presentation": "talk",
		"dialogue_id": clean_dialogue_id,
		"current_node": node_id,
		"speaker": speaker.duplicate(true),
	}
	return enqueue_triggered_event(run, clean_event_id, source, context, overrides)


static func update_pending_talk_dialogue_node(run: RunState, event_id: String, node_id: String) -> bool:
	var expected_id := event_id.strip_edges()
	var clean_node := node_id.strip_edges()
	if expected_id.is_empty() or clean_node.is_empty():
		return false
	for index in range(run.pending_triggered_events.size()):
		var entry := SaveNormalization.normalize_triggered_event_entry(run.pending_triggered_events[index])
		if str(entry.get("presentation", "modal")) != "talk":
			continue
		if str(entry.get("event_id", "")) != expected_id:
			continue
		if str(entry.get("dialogue_id", "")).strip_edges().is_empty():
			return false
		entry["current_node"] = clean_node
		run.pending_triggered_events[index] = entry
		return true
	return false


static func next_pending_talk_event(run: RunState) -> Dictionary:
	if run.rourke_showdown_pending_or_active():
		return {}
	if run.is_tutorial_run():
		for entry_value in run.pending_triggered_events:
			var intervention_entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
			var intervention_context: Dictionary = intervention_entry.get("context", {}) if typeof(intervention_entry.get("context", {})) == TYPE_DICTIONARY else {}
			var intervention_source := str(intervention_entry.get("source", intervention_context.get("source", "")))
			if str(intervention_entry.get("presentation", "modal")) == "talk" and intervention_source == "tutorial_intervention":
				return intervention_entry
		var family_loan_entry: Dictionary = {}
		var family_debt_guide_pending := false
		for entry_value in run.pending_triggered_events:
			var ordered_entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
			if str(ordered_entry.get("presentation", "modal")) != "talk":
				continue
			var ordered_event_id := str(ordered_entry.get("event_id", ""))
			if ordered_event_id == "family_loan":
				family_loan_entry = ordered_entry
			elif ordered_event_id == "tutorial_guide:tutorial_family_debt":
				family_debt_guide_pending = true
		if not family_loan_entry.is_empty() and family_debt_guide_pending:
			return family_loan_entry
		for entry_value in run.pending_triggered_events:
			var tutorial_entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
			var tutorial_context: Dictionary = tutorial_entry.get("context", {}) if typeof(tutorial_entry.get("context", {})) == TYPE_DICTIONARY else {}
			var is_guide_entry := str(tutorial_entry.get("source", "")) == "tutorial_guide" \
				or str(tutorial_context.get("source", "")) == "tutorial_guide" \
				or not str(tutorial_context.get("tutorial_lesson_id", "")).strip_edges().is_empty()
			if str(tutorial_entry.get("presentation", "modal")) == "talk" and is_guide_entry:
				return tutorial_entry
	for entry_value in run.pending_triggered_events:
		var entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
		if str(entry.get("event_id", "")) == "crew_favor_delivery" and (run.delivery_has_active_run() or not run.crew_package_scene_allows_offer()): continue
		if str(entry.get("presentation", "modal")) == "talk":
			return entry
	return {}


static func neutral_dialogue_dismissal_context(run: RunState, event_id: String) -> Dictionary:
	return {
		"environment_id": str(run.current_environment.get("id", "")),
		"action_index": int(run.event_cadence.get("action_index", 0)),
		"crew_hour": int(run.game_clock_minutes / 60) if event_id == "crew_favor_delivery" else -1,
	}


static func advance_focused_talk_event_actions(run: RunState, amount: int = 1) -> Dictionary:
	var step_count := maxi(0, amount)
	# A conversation left on the floor cannot time out and charge Heat here.
	if step_count <= 0 or run.rourke_showdown_pending_or_active():
		return {}
	for index in range(run.pending_triggered_events.size()):
		var entry_value: Variant = run.pending_triggered_events[index]
		if not RunState._is_pending_triggered_talk(entry_value):
			continue
		# The queue owns the context. Copy only on expiry.
		var entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
		var timing: Dictionary = entry.get("timing", {})
		if not bool(timing.get("expires", false)):
			return {}
		var remaining := maxi(0, int(timing.get("remaining_actions", timing.get("duration_actions", 0))))
		if remaining <= 0:
			run.pending_triggered_events[index] = entry
			return entry.duplicate(true)
		remaining = maxi(0, remaining - step_count)
		timing["remaining_actions"] = remaining
		entry["timing"] = timing
		run.pending_triggered_events[index] = entry
		if remaining <= 0:
			return entry.duplicate(true)
		return {}
	return {}


static func begin_triggered_event_resolution(run: RunState, entry: Dictionary) -> Dictionary:
	var normalized := SaveNormalization.normalize_triggered_event_entry(entry)
	if normalized.is_empty():
		return {}
	if not run.pending_triggered_events.is_empty():
		for index in range(run.pending_triggered_events.size()):
			var pending := SaveNormalization.normalize_triggered_event_entry(run.pending_triggered_events[index])
			if str(pending.get("event_id", "")) == str(normalized.get("event_id", "")):
				run.pending_triggered_events.remove_at(index)
				break
	normalized["active"] = true
	run.active_triggered_event = normalized
	return run.active_triggered_event.duplicate(true)


static func normalize_event_cadence(run: RunState, data: Dictionary) -> Dictionary:
	if data.is_empty():
		return _new_event_cadence_state(run)
	var normalized := data.duplicate(true)
	normalized["rng_seed"] = maxi(1, int(normalized.get("rng_seed", run.seed_value)))
	normalized["rng_state"] = maxi(1, int(normalized.get("rng_state", normalized.get("rng_seed", run.seed_value))))
	normalized["action_index"] = maxi(0, int(normalized.get("action_index", 0)))
	normalized["last_world_event_action"] = int(normalized.get("last_world_event_action", -9999))
	normalized["last_modal_closed_action"] = int(normalized.get("last_modal_closed_action", -9999))
	normalized["visit_key"] = str(normalized.get("visit_key", ""))
	normalized["visit_should_fire"] = bool(normalized.get("visit_should_fire", false))
	normalized["visit_min_action"] = maxi(0, int(normalized.get("visit_min_action", 0)))
	normalized["visit_event_count"] = maxi(0, int(normalized.get("visit_event_count", 0)))
	normalized["visit_event_ids"] = JsonCoerceScript._copy_array(normalized.get("visit_event_ids", []))
	normalized["seen_event_counts"] = JsonCoerceScript._copy_dict(normalized.get("seen_event_counts", {}))
	normalized["visit_count"] = maxi(0, int(normalized.get("visit_count", 0)))
	normalized["quiet_visit_count"] = maxi(0, int(normalized.get("quiet_visit_count", 0)))
	return normalized
