class_name EventModule
extends RefCounted

const PlayerTextScript := preload("res://scripts/ui/player_text.gd")

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

# Data-backed event contract for trigger checks, player choices, conversations,
# consequences, follow-ups, character chains, and shared ActionResult deltas.

const CrewRecruitmentModelScript := preload("res://scripts/core/crew_recruitment_model.gd")
const CharacterChainModelScript := preload("res://scripts/core/character_chain_model.gd")
const CharacterRosterScript := preload("res://scripts/core/character_roster.gd")

var definition: Dictionary = {}
var content_library: ContentLibrary = null
var _owned_resolution: Dictionary = {}
var _crew_offer_clock: int = -1


func can_resolve_ordinary_atomically(run_state: RunState, choice_id: String) -> bool:
	# A small, unobserved consumption has no expensive post-turn command. Keeping
	# its existing model operation synchronous removes the newly introduced yield
	# and both full-run continuation encodings, rather than weakening their check.
	# Dynamic services, explicit hooks and subscribed scenario events retain the
	# existing guarded continuation. Resolution still runs every normal validator.
	if run_state == null or not _owned_resolution.is_empty(): return false
	if run_state.is_layered_environment() or run_state._is_grand_casino_environment(run_state.current_environment) \
			or bool(run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)) \
			or run_state._scenario_observes_event_result(get_id()): return false
	if typeof(definition.get("payload", {})) != TYPE_DICTIONARY: return false
	var payload: Dictionary = definition.get("payload", {})
	if not str(payload.get("kind", "")).is_empty(): return false
	if typeof(payload.get("choices", [])) != TYPE_ARRAY: return false
	for value in payload.get("choices", []):
		if typeof(value) != TYPE_DICTIONARY or str(value.get("id", "")) != choice_id: continue
		if typeof(value.get("consequences", {})) != TYPE_DICTIONARY: return false
		var consequences: Dictionary = value.get("consequences", {})
		if typeof(consequences.get("resolve_event")) != TYPE_BOOL or consequences.get("resolve_event") != true: return false
		for key in consequences:
			if key not in ["resolve_event", "bankroll_delta", "suspicion_delta", "flags", "add_next_archetypes"]: return false
		for key in ["bankroll_delta", "suspicion_delta"]:
			var amount: Variant = consequences.get(key, 0)
			if typeof(amount) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(amount)) or absf(float(amount)) > 1000000.0: return false
		if typeof(consequences.get("flags", {})) != TYPE_DICTIONARY \
				or typeof(consequences.get("add_next_archetypes", [])) != TYPE_ARRAY: return false
		if (consequences.get("flags", {}) as Dictionary).size() > 64: return false
		for flag in consequences.get("flags", {}):
			if typeof(consequences["flags"][flag]) != TYPE_BOOL: return false
		var next: Array = consequences.get("add_next_archetypes", [])
		# Revealing world-map nodes is a materially larger model command. It keeps
		# the checked turn/result continuation, even with the cheaper room compiler.
		if not next.is_empty(): return false
		return true
	return false


func begin_owned_resolution(run_state: RunState, environment: Dictionary, choice_id: String) -> Dictionary:
	if not _owned_resolution.is_empty():
		return {"complete": true, "result": _empty_result(choice_id, environment, "An owned event response is already completing.")}
	var owner: Dictionary = {}
	var result := _resolve_event_choice(run_state, environment, choice_id, true, false, owner)
	# Specialized events retain their original synchronous implementation.
	if owner.is_empty(): return {"complete": true, "result": result}
	_owned_resolution = owner
	return {"complete": false}


func finish_owned_resolution() -> Dictionary:
	if _owned_resolution.is_empty():
		return _empty_result("", {}, "No owned event response is pending.")
	var owner := _owned_resolution
	_owned_resolution = {}
	var run_state: RunState = owner["run_state"]
	var result: Dictionary = owner["result"]
	# This check is once at an accepted action's new asynchronous boundary, never
	# on view lookup. It covers the closed runtime fields and mutable submodels.
	if _owned_application_state_bytes(run_state) != owner["state_bytes"]:
		result["ok"] = false
		result["errors"] = ["The run changed while its event response was completing."]
		result["message"] = str(result["errors"][0])
		return result
	_finish_event_result_application(run_state, result, owner["application"])
	if get_id() == "crew_favor_delivery":
		run_state.resolve_crew_favor_delivery_job(str(owner["choice_key"]), {"success": owner["consequences"]})
	return result


func _owned_application_state_bytes(run_state: RunState) -> PackedByteArray:
	var fields: Dictionary = {}
	for property_value in run_state.get_property_list():
		var property: Dictionary = property_value
		if (int(property.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0: continue
		var name := str(property.get("name", ""))
		if name.is_empty() or name == "script": continue
		var value: Variant = run_state.get(name)
		fields[name] = value.get_instance_id() if typeof(value) == TYPE_OBJECT and value != null else value
	fields["owned_mutable_models"] = {
		"numbers": {"state": run_state.numbers_state.snapshot(), "config": run_state.numbers_state.config} if run_state.numbers_state != null else {},
		"town": {"state": run_state.town_state.snapshot(), "conditions": run_state.town_state.get("_conditions")} if run_state.town_state != null else {},
	}
	# The temporary view is serialized immediately; no live mutable aliases are
	# retained by the continuation. Equality is exact and uses no readiness flag.
	return var_to_bytes(fields)


# One shared classification keeps person events on the TalkDock path. A speaker
# explicitly marked as a non-room actor is not enough on its own; authored talk
# presentation still counts (for example a phone contact).
static func is_person_conversation_definition(event_definition: Dictionary) -> bool:
	if str(event_definition.get("presentation", "")).strip_edges() == "talk":
		return true
	if str(event_definition.get("visual_type", "")).strip_edges() == "character":
		return true
	var speaker: Dictionary = event_definition.get("speaker", {}) if typeof(event_definition.get("speaker", {})) == TYPE_DICTIONARY else {}
	return not speaker.is_empty() and bool(speaker.get("environment_actor", true))


# Stores the event definition used by this module.
func setup(p_definition: Dictionary, p_library: ContentLibrary = null) -> void:
	definition = p_definition.duplicate(true)
	content_library = p_library
	_crew_offer_clock = -1


# Returns this event id.
func get_id() -> String:
	return str(definition.get("id", ""))


# Returns the player-facing event name.
func get_display_name() -> String:
	return str(definition.get("display_name", get_id()))


# Returns the event type.
func get_event_type() -> String:
	return str(definition.get("type", ""))


# Returns the event interaction mode.
func get_interaction_mode() -> String:
	return str(definition.get("interaction_mode", "interactable"))


# Returns available event choices.
func choices(run_state: RunState = null, environment: Dictionary = {}) -> Array:
	var payload := JsonCoerceScript._copy_dict(definition.get("payload", {}))
	if get_id() == "crew_planning_table":
		return run_state.crew_heist_table_choices() if run_state != null else []
	if get_id() == "heist_live_table":
		return run_state.crew_heist_live_table_choices() if run_state != null else []
	if str(payload.get("kind", "")) == "crew_rook_signpost":
		return CrewRecruitmentModelScript.rook_signpost_choices(run_state) if run_state != null else []
	if str(payload.get("kind", "")) == "crew_rook_leads":
		return CrewRecruitmentModelScript.rook_signpost_choices(run_state, false) if run_state != null else []
	if str(payload.get("kind", "")) == "crew_contact":
		return _crew_timed_choices(CrewRecruitmentModelScript.contact_choices(run_state, environment, str(payload.get("member_id", "")), content_library), run_state) if run_state != null else []
	if str(payload.get("kind", "")) == "crew_job_board":
		return _crew_timed_choices(run_state.crew_job_board_choices(payload), run_state) if run_state != null else []
	if str(payload.get("kind", "")) == "crew_practice_rig":
		return run_state.crew_practice_rig_choices() if run_state != null else []
	if str(payload.get("kind", "")) == "crew_stake_horse_loss":
		return run_state.crew_stake_horse_loss_choices() if run_state != null else []
	if str(payload.get("kind", "")) == "crew_collection_press":
		return run_state.crew_collection_choices() if run_state != null else []
	if str(payload.get("kind", "")) == "crew_rook_ride":
		if run_state == null:
			return []
		var ride := run_state.crew_rook_ride_status()
		return [
			{"id": "call_ride", "label": "Call Rook's ride", "text": "%d/%d rides remain · %d%% route discount." % [int(ride.get("uses_remaining", 0)), int(ride.get("cap", 0)), int(ride.get("discount_percent", 0))], "consequences": {"event_hooks": [{"type": "crew_rook_ride"}]}, "conditions": {"requires_flags": {}}},
			{"id": "leave", "label": "Keep walking", "text": "Rook leaves the engine quiet.", "consequences": {}},
		] if bool(ride.get("available", false)) else [{"id": "leave", "label": "Ride unavailable", "text": "Travel is locked or today's rides are used.", "consequences": {}}]
	if str(payload.get("kind", "")) == "crew_mags_bench":
		if run_state == null:
			return []
		return _mags_bench_choices(payload, run_state, environment)
	if str(payload.get("kind", "")) == "grand_casino_showdown":
		return _grand_casino_showdown_choices(payload, run_state, environment)
	if str(payload.get("kind", "")) == "grand_casino_high_roller_cashout":
		return _grand_casino_high_roller_choices(payload, run_state, environment)
	var result: Array = []
	for choice_value in JsonCoerceScript._copy_array(payload.get("choices", [])):
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice_data: Dictionary = (choice_value as Dictionary).duplicate(true)
		if _choice_conditions_allow(choice_data, run_state, environment):
			result.append(_contextualized_choice(choice_data, run_state, environment))
	return result


# Returns player-facing choices, retaining explicitly displayable unmet
# conditions as disabled responses. Authority still resolves through choices(),
# so a stale or forged enabled flag can never bypass the condition check.
func choice_views(run_state: RunState = null, environment: Dictionary = {}) -> Array:
	var payload := JsonCoerceScript._copy_dict(definition.get("payload", {}))
	# Dynamic choice providers already return their complete player-facing view.
	# Preserve provider availability and its player-facing explanation.
	if get_id() in ["crew_planning_table", "heist_live_table"] \
			or str(payload.get("kind", "")) in [
				"crew_rook_signpost", "crew_rook_leads", "crew_contact",
				"crew_job_board", "crew_practice_rig", "crew_stake_horse_loss",
				"crew_collection_press", "crew_rook_ride", "crew_mags_bench",
				"grand_casino_showdown", "grand_casino_high_roller_cashout",
			]:
		var dynamic_views: Array = []
		for choice_value in choices(run_state, environment):
			if typeof(choice_value) != TYPE_DICTIONARY:
				continue
			var choice_data := (choice_value as Dictionary).duplicate(true)
			var choice_enabled := not bool(choice_data.get("disabled", false)) and bool(choice_data.get("enabled", true))
			choice_data["enabled"] = choice_enabled
			var reason := str(choice_data.get("disabled_reason", "")).strip_edges()
			if not choice_enabled and reason.is_empty():
				reason = str(choice_data.get("text", "")).strip_edges()
				if reason.is_empty():
					reason = "This response is unavailable."
			choice_data["disabled_reason"] = "" if choice_enabled else reason
			dynamic_views.append(choice_data)
		return dynamic_views
	var result: Array = []
	for choice_value in JsonCoerceScript._copy_array(payload.get("choices", [])):
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice_data := (choice_value as Dictionary).duplicate(true)
		var enabled := _choice_conditions_allow(choice_data, run_state, environment)
		var choice_conditions := JsonCoerceScript._copy_dict(choice_data.get("conditions", {}))
		# Ordinary unmet choice conditions remain hidden, preserving existing story
		# secrecy. Active-count hand-offs are deliberately visible so Cass can tell
		# the player what is missing without resolving the encounter. Do not expose
		# the choice when any other authored condition is unmet.
		if not enabled:
			if not bool(choice_conditions.get("requires_active_count", false)):
				continue
			var other_conditions := choice_conditions.duplicate(true)
			other_conditions.erase("requires_active_count")
			if not _conditions_allow(run_state, environment, {"choice_conditions": true, "conditions_override": other_conditions}):
				continue
		choice_data = _contextualized_choice(choice_data, run_state, environment)
		choice_data["enabled"] = enabled
		choice_data["disabled_reason"] = "" if enabled else _choice_disabled_reason(choice_conditions, run_state)
		result.append(choice_data)
	return result


func conversation_summary(run_state: RunState = null, environment: Dictionary = {}, projected_choices: Array = []) -> String:
	if get_id() == "crew_favor_delivery" and run_state != null:
		if bool(run_state.narrative_flags.get("crew_delivery_post_miss", false)):
			return "You missed the last package. No more excuses: take the replacement and finish the job. Refusing adds 18 Heat. %d deliveries still owed." % run_state.crew_delivery_obligation_count()
		return "The Crew wants a package delivered. %d deliveries owed; no cash repayment. Refusing adds 9 Heat." % run_state.crew_delivery_obligation_count()
	var payload := JsonCoerceScript._copy_dict(definition.get("payload", {}))
	var views := projected_choices if not projected_choices.is_empty() else choice_views(run_state, environment)
	var summary := str(payload.get("summary", "")).strip_edges()
	if summary.is_empty():
		summary = str(definition.get("start_summary", "")).strip_edges()
	var any_enabled := false
	var live_scene_summary := ""
	var consequence_summary := ""
	for choice_value in views:
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice_data := choice_value as Dictionary
		any_enabled = any_enabled or bool(choice_data.get("enabled", true))
		var choice_summary := str(choice_data.get("scene_summary", "")).strip_edges()
		if live_scene_summary.is_empty() and not choice_summary.is_empty():
			live_scene_summary = choice_summary
		if consequence_summary.is_empty():
			consequence_summary = str(choice_data.get("presentation_consequence_summary", choice_data.get("consequence_summary", ""))).strip_edges()
	if not live_scene_summary.is_empty():
		summary = live_scene_summary
	elif summary.is_empty() and not consequence_summary.is_empty():
		summary = consequence_summary
	var active_count_missing_line := str(payload.get("active_count_missing_line", "")).strip_edges()
	if not any_enabled and not active_count_missing_line.is_empty():
		summary = active_count_missing_line
	var rumor_importance_line := str(payload.get("rumor_importance_line", "")).strip_edges()
	var event_conditions := JsonCoerceScript._copy_dict(definition.get("conditions", {}))
	if bool(event_conditions.get("requires_available_rumor", false)) and not rumor_importance_line.is_empty() and not summary.contains(rumor_importance_line):
		summary = "%s\n%s" % [summary, rumor_importance_line] if not summary.is_empty() else rumor_importance_line
	return _short_conversation_summary(summary)


func _short_conversation_summary(value: String) -> String:
	var lines: Array = []
	for line_value in value.split("\n", false):
		var line := str(line_value).strip_edges()
		if line.is_empty():
			continue
		lines.append(line)
		if lines.size() == 3:
			break
	return "\n".join(lines)


func _contextualized_choice(choice_data: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var resolved := _rumor_delivery_choice(choice_data, run_state, environment)
	if get_id() == "crew_favor_delivery" and str(resolved.get("id", "")) in ["run_package", "run_package_after_miss"] and run_state != null:
		if _crew_offer_clock < 0: _crew_offer_clock = run_state.game_clock_minutes
		var preview := run_state.delivery_crew_offer("crew_favor_delivery", _crew_offer_clock)
		resolved["text"] = "%s Missing the window loses the package and payment, reduces Crew trust by 5 and adds 9 Heat." % str(preview.get("message", ""))
		# Presentation only: generic choice.text can describe a result instead of
		# an offer, so explicitly identify the existing package preview for the UI.
		resolved["package_offer_terms"] = resolved["text"]
		var delivery_summary := str(resolved.get("consequence_summary", "")).strip_edges()
		if not delivery_summary.is_empty():
			resolved["package_offer_terms"] = "%s\nOn delivery: %s" % [resolved["package_offer_terms"], delivery_summary]
		resolved["crew_offer_clock"] = _crew_offer_clock
	resolved = _traveler_context_choice(resolved, run_state)
	resolved = _reputation_context_choice(resolved, environment)
	resolved = CharacterChainModelScript.contextualize_choice(get_id(), resolved, run_state)
	resolved = _collector_settlement_choice(resolved, run_state)
	return _lender_terms_choice(resolved, run_state)


func _crew_timed_choices(rows: Array, run_state: RunState) -> Array:
	if _crew_offer_clock < 0: _crew_offer_clock = run_state.game_clock_minutes
	var result: Array = []
	for row_value in rows:
		var row: Dictionary = row_value.duplicate(true)
		var omit := false
		var consequences := JsonCoerceScript._copy_dict(row.get("consequences", {}))
		for hook in consequences.get("event_hooks", []):
			if str(hook.get("type", "")) != "crew_job_accept": continue
			var definition_id := str(hook.get("definition_id", ""))
			var definition := CrewStateModel.job_definition(definition_id)
			var kind := str(definition.get("kind", ""))
			if run_state.CrewDeliveryScheduleScript.is_route_kind(kind) and run_state.delivery_has_active_run():
				omit = true
				break
			if not run_state.CrewDeliveryScheduleScript.is_package_kind(kind): continue
			if not run_state.crew_package_scene_allows_offer():
				omit = true
				break
			var preview := run_state.delivery_crew_offer(definition_id, _crew_offer_clock)
			if not bool(preview.get("ok", false)) or not run_state.crew_package_scene_allows_offer():
				omit = true
				break
			hook["offered_clock"] = _crew_offer_clock
			var original_lines := str(row.get("text", "")).split("\n", false)
			row["text"] = "%s\n$%d / trust +%d. Missing a drop loses payment and %d trust; the Crew records the failure." % [str(preview.get("message", "")), int(definition.get("rewards", {}).get("cash", 0)), int(definition.get("rewards", {}).get("trust", 0)), -int(definition.get("failure", {}).get("trust", 0))]
			if original_lines.size() > 1: row["text"] = "%s\n%s" % [original_lines[0], row["text"]]
			row["package_offer_terms"] = row["text"]
		row["consequences"] = consequences
		if not omit: result.append(row)
	return result


func _choice_disabled_reason(conditions: Dictionary, run_state: RunState) -> String:
	if bool(conditions.get("requires_active_count", false)):
		if run_state == null:
			return "Come back when you're actually counting."
		var count_reason := str(run_state.active_player_count_status().get("reason", "")).strip_edges()
		if not count_reason.is_empty():
			return count_reason
	return "That response is not available right now."


# Quote the existing Collector payment without changing its authored command.
# Resolution still obtains and validates its own current settlement preview.
func _collector_settlement_choice(choice_data: Dictionary, run_state: RunState) -> Dictionary:
	if get_id() != "scenario_debt_court_office_hours" or str(choice_data.get("id", "")) != "settle_the_marker" or run_state == null:
		return choice_data
	var consequences := JsonCoerceScript._copy_dict(choice_data.get("consequences", {}))
	if not consequences.has("debt_settlement_discount_percent"):
		return choice_data
	var preview := run_state.discounted_debt_settlement_preview(int(consequences["debt_settlement_discount_percent"]))
	if str(preview.get("debt_id", "")).is_empty():
		return choice_data
	var payment := int(preview.get("payment", 0))
	var balance := int(preview.get("balance", 0))
	var discount := int(preview.get("discount_percent", 0))
	var resolved := choice_data.duplicate(true)
	resolved["label"] = "%s ($%d)" % [str(choice_data.get("label", "Settle the marker")), payment]
	var quote := "Pay $%d to clear the $%d marker at %d%% off." % [payment, balance, discount]
	var authored_text := str(choice_data.get("text", "")).strip_edges()
	resolved["text"] = "%s %s" % [quote, authored_text] if not authored_text.is_empty() else quote
	resolved["presentation_consequence_summary"] = "Bankroll -%d; $%d marker cleared (%d%% off)" % [payment, balance, discount]
	return resolved


func _lender_terms_choice(choice_data: Dictionary, run_state: RunState) -> Dictionary:
	var consequences := JsonCoerceScript._copy_dict(choice_data.get("consequences", {}))
	var lender_id := str(consequences.get("lender_hook", "")).strip_edges()
	if lender_id.is_empty() or run_state == null or content_library == null:
		return choice_data
	var resolver := RunActionService.new()
	resolver.setup(content_library, run_state)
	var option := resolver.hook_option("lender", lender_id)
	var terms_summary := str(option.get("terms_summary", "")).strip_edges()
	if terms_summary.is_empty():
		return choice_data
	var resolved := choice_data.duplicate(true)
	var authored_text := str(resolved.get("text", "")).strip_edges()
	resolved["text"] = "%s %s" % [authored_text, terms_summary] if not authored_text.is_empty() else terms_summary
	resolved["consequence_summary"] = terms_summary
	resolved["loan_terms"] = JsonCoerceScript._copy_dict(option.get("loan_terms", {}))
	resolved["requires_confirm"] = true
	return resolved


# Finds one event choice by id.
func choice(choice_id: String, run_state: RunState = null, environment: Dictionary = {}) -> Dictionary:
	for option in choices(run_state, environment):
		if option.get("id", "") == choice_id:
			return option.duplicate(true)
	return {}


# Projects Mags' authored catalog through the ordinary event consequence path.
func _mags_bench_choices(payload: Dictionary, run_state: RunState, environment: Dictionary) -> Array:
	var status := run_state.crew_mags_bench_status()
	if not bool(status.get("available", false)):
		return [{"id": "leave", "label": "Cases closed", "text": str(status.get("message", "Mags keeps the cases shut.")), "consequences": {}}]
	var result: Array = []
	for entry_value in JsonCoerceScript._copy_array(payload.get("catalog", [])):
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var output_item := str(entry.get("output_item", "")).strip_edges()
		var required_items := JsonCoerceScript._raw_string_array(entry.get("requires_items", []))
		var cash_cost := maxi(0, int(entry.get("cash_cost", 0)))
		var minimum_rank := str(entry.get("min_member_rank", "associate")).strip_edges()
		var conditions := {
			"min_bankroll": cash_cost,
			"crew_member_rank_at_least": {"crew_mags": minimum_rank},
			"requires_items": required_items,
			"blocked_by_items": [output_item],
		}
		var choice_data := {
			"id": str(entry.get("id", output_item)),
			"label": str(entry.get("label", "Build gear")),
			"text": "%s\n%s" % [str(entry.get("text", "")), str(entry.get("risk_delta_note", ""))],
			"consequence_summary": "Bankroll -%d; parts become %s" % [cash_cost, output_item],
			"conditions": conditions,
			"consequences": {"bankroll_delta": -cash_cost, "inventory_remove": required_items, "inventory_add": [output_item]},
		}
		if _choice_conditions_allow(choice_data, run_state, environment):
			result.append(choice_data)
	result.append({"id": "leave", "label": "Leave the cases", "text": "Mags closes nothing you paid for.", "consequences": {}})
	return result


# Checks whether this event can fire in the current run context.
func can_trigger(run_state: RunState, environment: Dictionary, context: Dictionary = {}) -> bool:
	if get_id() == "crew_favor_delivery" and (run_state.delivery_has_active_run() or not run_state.crew_delivery_request_context_valid() or (not run_state.crew_package_solicitation_available() and not run_state.triggered_event_pending(get_id()))): return false
	var min_suspicion := int(definition.get("min_suspicion", 0))
	var tier_min := int(definition.get("tier_min", 1))
	if int(run_state.suspicion.get("level", 0)) < min_suspicion:
		return false
	if int(environment.get("tier", 1)) < tier_min:
		return false
	var event_ids := _readonly_array(environment.get("event_ids", []))
	if get_interaction_mode() != "triggered" and not event_ids.is_empty() and not event_ids.has(get_id()):
		return false
	var resolved := _readonly_array(environment.get("resolved_event_ids", []))
	# Most room events are one-shot. Authored recurring obligations may rearm
	# after their condition becomes true again; their prior resolution remains
	# valid visit history but must not permanently suppress the new obligation.
	if resolved.has(get_id()) and not bool(definition.get("repeatable", false)):
		return false
	var scopes := _readonly_array(definition.get("scopes", []))
	if not scopes.is_empty() and not scopes.has("any") and not scopes.has(str(environment.get("kind", ""))):
		return false
	# Crew obligations already require authoritative physical Crew presence above.
	# Recovery venues still exclude unrelated ambient actors, but must not retire
	# a valid request made by the Crew member actually present there.
	if _event_requires_room_actor(context) and not _environment_allows_room_actor(environment) and get_id() != "crew_favor_delivery":
		return false
	if not _conditions_allow(run_state, environment, context):
		return false
	# Crew's persisted hourly policy owns eligibility; elapsed room turns are
	# not an additional requirement for a clock-generated package request.
	if get_id() == "crew_favor_delivery": return true
	return _trigger_allows(environment, context)


# Applies simple event consequences to the run.
func resolve(
	run_state: RunState,
	environment: Dictionary,
	choice_id: String = "",
	external_rollback_owner: bool = false,
	profile_stages: bool = false
) -> Dictionary:
	if not _owned_resolution.is_empty():
		return _empty_result(choice_id, environment, "An owned event response is already completing.")
	return _resolve_event_choice(run_state, environment, choice_id, external_rollback_owner, profile_stages)


func _resolve_event_choice(
	run_state: RunState,
	environment: Dictionary,
	choice_id: String = "",
	external_rollback_owner: bool = false,
	profile_stages: bool = false,
	application_owner: Variant = null
) -> Dictionary:
	var profile_started_usec := Time.get_ticks_usec() if profile_stages else 0
	if run_state != null:
		var room_authority := run_state.validate_room_action_authority(not bool(run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)))
		if not bool(room_authority.get("ok", false)):
			return _empty_result(choice_id, environment, PlayerTextScript.support_message("Room object authority is invalid."))
	# Loaded saves and sealed game transactions can leave renderer-owned scenario
	# proof pending its trusted rebuild while the durable causal state remains
	# valid. An event choice immediately following a game must repair that
	# non-causal seal before its environment-turn preflight, just as other shared
	# player-action boundaries do. Never attempt to authorize the event when the
	# exact current room cannot be finalized.
	if run_state != null and run_state.scenario_sequence_present() and not run_state._scenario_semantic_ready():
		var finalized := run_state.scenario_finalize_installed_environment(
			content_library,
			JsonCoerceScript._copy_dict(run_state.current_environment.get("scenario_layout_context", {}))
		)
		if not bool(finalized.get("ok", false)):
			var finalization_errors := JsonCoerceScript._copy_array(finalized.get("errors", []))
			var finalization_message := str(finalization_errors[0]) if not finalization_errors.is_empty() else "Dynamic room sequence semantic records could not be finalized."
			return _empty_result(choice_id, environment, finalization_message)
	# Resolution is an authority boundary, not merely a UI convenience. A stale
	# module reference or copied pre-resolution environment must not replay an
	# event. Triggered/talk events are authorized by the host queue; ordinary
	# events are authorized by the live RunState environment, never this caller's
	# presentation snapshot.
	var host_authorized := false
	if run_state != null:
		host_authorized = run_state.triggered_event_pending(get_id()) if get_interaction_mode() == "triggered" else can_trigger(run_state, run_state.current_environment)
	if not host_authorized:
		return _empty_result(choice_id, environment, "Event is no longer available.")
	if get_id() == "crew_favor_delivery" and (run_state.delivery_has_active_run() or not run_state.crew_delivery_request_context_valid()):
		return _empty_result(choice_id, environment, "The Crew cannot make that package request here now.")
	var payload := JsonCoerceScript._copy_dict(definition.get("payload", {}))
	if str(payload.get("kind", "")) == "grand_casino_showdown":
		return _resolve_grand_casino_showdown(run_state, environment, payload, choice_id)
	if str(payload.get("kind", "")) == "grand_casino_high_roller_cashout":
		return _resolve_grand_casino_high_roller_cashout(run_state, environment, payload, choice_id)
	var selected_choice := choice(choice_id, run_state, environment)
	_crew_offer_clock = -1
	if not choice_id.is_empty() and selected_choice.is_empty():
		return _empty_result(choice_id, environment, "Event choice is not available.")
	var consequences := _consequences(selected_choice)
	consequences = _resolved_checked_consequences(run_state, environment, selected_choice, consequences)
	consequences = _resolved_lender_hook_consequences(run_state, consequences)
	if get_id() == "comped_suite_offer" and str(selected_choice.get("id", "")) == "take_comp":
		var comp_flags := JsonCoerceScript._copy_dict(consequences.get("flags", {}))
		comp_flags.merge(run_state.comped_suite_offer_grant_flags(), true)
		consequences["flags"] = comp_flags
	var debt_settlement: Dictionary = {}
	if consequences.has("debt_settlement_discount_percent"):
		debt_settlement = run_state.discounted_debt_settlement_preview(int(consequences.get("debt_settlement_discount_percent", 0)))
		if not bool(debt_settlement.get("ok", false)):
			return _empty_result(choice_id, environment, str(debt_settlement.get("reason", "The marker cannot be settled.")))
		consequences["bankroll_delta"] = int(consequences.get("bankroll_delta", 0)) - int(debt_settlement.get("payment", 0))
		consequences["discounted_debt_settlement"] = debt_settlement.duplicate(true)
	var bankroll_delta := int(consequences.get("bankroll_delta", 0))
	var suspicion_delta := int(consequences.get("suspicion_delta", 0))
	var alcohol_intake := int(consequences.get("alcohol_intake", 0))
	var drunk_delta := int(consequences.get("drunk_delta", 0))
	var pending_drunk_absorption_delta := int(consequences.get("pending_drunk_absorption_delta", 0))
	var drunk_distortion_suppression_turns := int(consequences.get("drunk_distortion_suppression_turns", 0))
	var heat_cooldown_actions := int(consequences.get("heat_cooldown_actions", 0))
	var heat_cooldown_per_action := int(consequences.get("heat_cooldown_per_action", 0))
	var alcoholic_delta := int(consequences.get("alcoholic_delta", 0))
	var baseline_luck_delta := int(consequences.get("baseline_luck_delta", 0))
	if not consequences.has("baseline_luck_delta"):
		for item_id in JsonCoerceScript._unique_string_array(consequences.get("inventory_add", [])):
			baseline_luck_delta += run_state.scene_item_acquisition_luck(item_id)
		if baseline_luck_delta != 0:
			consequences["baseline_luck_delta"] = baseline_luck_delta
	var choice_key := str(selected_choice.get("id", choice_id))
	var message := _message(selected_choice)
	var story_entry := {
		"type": "event",
		"event_id": get_id(),
		"choice_id": choice_key,
		"message": message,
		"environment_id": environment.get("id", ""),
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"alcohol_intake": alcohol_intake,
		"drunk_delta": drunk_delta,
		"pending_drunk_absorption_delta": pending_drunk_absorption_delta,
		"drunk_distortion_suppression_turns": drunk_distortion_suppression_turns,
		"heat_cooldown_actions": heat_cooldown_actions,
		"heat_cooldown_per_action": heat_cooldown_per_action,
		"alcoholic_delta": alcoholic_delta,
		"baseline_luck_delta": baseline_luck_delta,
	}
	var deltas := _consequence_deltas(consequences, story_entry, message)
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "event",
		"source_id": get_id(),
		"action_id": choice_key,
		"action_kind": "event",
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"deltas": deltas,
		"environment_id": environment.get("id", ""),
		"message": message,
	})
	result["event_id"] = get_id()
	result["choice_id"] = choice_key
	result["interaction_mode"] = get_interaction_mode()
	var audio_cue := str(selected_choice.get("audio_cue", consequences.get("audio_cue", ""))).strip_edges()
	if not audio_cue.is_empty():
		result["audio_cue"] = audio_cue
		result["audio_cue_volume_db"] = float(selected_choice.get("audio_cue_volume_db", consequences.get("audio_cue_volume_db", -1.0)))
	var conclusion_animation := str(selected_choice.get("conclusion_animation", consequences.get("conclusion_animation", ""))).strip_edges()
	if conclusion_animation.is_empty() and bankroll_delta > 0:
		conclusion_animation = "bankroll_transfer"
	result["conclusion_animation"] = conclusion_animation
	if get_id() == "crew_favor_delivery" and choice_key in ["run_package", "run_package_after_miss"]:
		var delivery_rollback := run_state.to_dict()
		var delivery_rollback_environment := run_state.current_environment.duplicate(true)
		var delivery_rollback_world_map := run_state.world_map.duplicate(true)
		var delivery_rollback_room_states := run_state.grand_casino_room_states.duplicate(true)
		var delivery_result := run_state.resolve_crew_favor_delivery_job(choice_key, {
			"success": consequences,
			"failure": JsonCoerceScript._copy_dict(selected_choice.get("streets_failure", {})),
		}, int(selected_choice.get("crew_offer_clock", -1)))
		if not bool(delivery_result.get("ok", false)):
			result["ok"] = false
			result["message"] = str(delivery_result.get("message", "That package is no longer available."))
			result["crew_offer_requote"] = not bool(run_state.delivery_crew_offer("crew_favor_delivery", int(selected_choice.get("crew_offer_clock", -1))).get("ok", false))
			return result
		var sequence_schedule := {"ok": true, "inactive": true}
		if bool(delivery_result.get("ok", false)):
			sequence_schedule = _schedule_choice_world_sequence(run_state, selected_choice, delivery_result)
			if not bool(sequence_schedule.get("ok", false)):
				run_state.from_dict(delivery_rollback)
				run_state.current_environment = delivery_rollback_environment
				run_state.world_map = delivery_rollback_world_map
				run_state.grand_casino_room_states = delivery_rollback_room_states
				result["ok"] = false
				result["delivery_started"] = false
				result["world_sequence_scheduled"] = false
				result["errors"] = JsonCoerceScript._copy_array(sequence_schedule.get("errors", []))
				result["message"] = str((result["errors"] as Array)[0]) if not (result["errors"] as Array).is_empty() else "The Crew route could not be staged safely."
				return result
		var start_message := str(delivery_result.get("message", "The route is marked. Keep your head down."))
		var start_deltas := JsonCoerceScript._copy_dict(result.get("deltas", {}))
		start_deltas["bankroll_delta"] = 0
		start_deltas["suspicion_delta"] = 0
		start_deltas["flags_set"] = {}
		start_deltas["messages"] = [start_message]
		var start_story := JsonCoerceScript._copy_array(start_deltas.get("story_log", []))
		if not start_story.is_empty() and typeof(start_story[0]) == TYPE_DICTIONARY:
			var entry := JsonCoerceScript._copy_dict(start_story[0])
			entry["bankroll_delta"] = 0
			entry["suspicion_delta"] = 0
			start_story[0] = entry
		start_deltas["story_log"] = start_story
		result["bankroll_delta"] = 0
		result["suspicion_delta"] = 0
		result["deltas"] = start_deltas
		result["message"] = start_message
		result["conclusion_animation"] = ""
		result["delivery_started"] = bool(delivery_result.get("ok", false))
		result["delivery_snapshot"] = delivery_result.get("snapshot", {})
		result["world_sequence_scheduled"] = bool(sequence_schedule.get("ok", false)) and not bool(sequence_schedule.get("inactive", false))
		result["world_sequence_owner_token"] = str(sequence_schedule.get("owner_token", ""))
		apply_event_result(run_state, result)
		return result
	if application_owner != null:
		var owner: Dictionary = application_owner
		owner["run_state"] = run_state
		owner["result"] = result
		owner["application"] = _begin_event_result_application(run_state, result, true, false)
		owner["choice_key"] = choice_key
		owner["consequences"] = consequences
		owner["state_bytes"] = _owned_application_state_bytes(run_state)
		return result
	var apply_started_usec := Time.get_ticks_usec() if profile_stages else 0
	apply_event_result(run_state, result, external_rollback_owner, profile_stages)
	if profile_stages:
		var timing: Dictionary = result.get("debug_event_resolve_usec", {}) if typeof(result.get("debug_event_resolve_usec", {})) == TYPE_DICTIONARY else {}
		timing["resolve_before_apply"] = apply_started_usec - profile_started_usec
		timing["apply_total"] = Time.get_ticks_usec() - apply_started_usec
		timing["total"] = Time.get_ticks_usec() - profile_started_usec
		result["debug_event_resolve_usec"] = timing
	if get_id() == "crew_favor_delivery":
		run_state.resolve_crew_favor_delivery_job(choice_key, {"success": consequences})
	return result


# Schedules an authored owner sequence using only the public result returned by
# the existing owning model. The package id is allowlisted in trusted code;
# authored event data cannot supply a path, model method, node, or owner token.
func _schedule_choice_world_sequence(run_state: RunState, selected_choice: Dictionary, owner_start_result: Dictionary) -> Dictionary:
	var package_id := str(selected_choice.get("world_sequence_package_id", "")).strip_edges()
	if package_id.is_empty():
		return {"ok": true, "inactive": true}
	var snapshot := JsonCoerceScript._copy_dict(owner_start_result.get("snapshot", {}))
	var targets := JsonCoerceScript._copy_array(snapshot.get("targets", []))
	var target := JsonCoerceScript._copy_dict(targets[0]) if not targets.is_empty() else {}
	var node_id := str(target.get("node_id", "")).strip_edges()
	var public_instance_token := str(snapshot.get("job_id", "")).strip_edges()
	if public_instance_token.is_empty():
		public_instance_token = str(snapshot.get("run_id", "")).strip_edges()
	if node_id.is_empty() or public_instance_token.is_empty():
		return {"ok": false, "errors": ["World sequence owner start result lacks a public instance or target."]}
	return run_state.world_sequence_schedule_mount(
		package_id,
		public_instance_token,
		node_id
	)


# Applies a shared event result and records event-specific outcomes.
func apply_event_result(run_state: RunState, result: Dictionary, external_rollback_owner: bool = false, profile_stages: bool = false) -> void:
	var application := _begin_event_result_application(run_state, result, external_rollback_owner, profile_stages)
	_finish_event_result_application(run_state, result, application)


func _begin_event_result_application(run_state: RunState, result: Dictionary, external_rollback_owner: bool = false, profile_stages: bool = false) -> Dictionary:
	if run_state == null or not bool(result.get("ok", false)):
		return {}
	var blackjack_checkpoint_before := run_state._blackjack_checkpoint_before_external_event()
	var profile_started_usec := Time.get_ticks_usec() if profile_stages else 0
	var profile_stage_started_usec := profile_started_usec
	var profile_timing: Dictionary = {}
	# Foundation already owns a complete lifecycle rollback for player-facing
	# event resolution. Reusing it avoids serializing a mature run and cloning all
	# stored world-map rooms again before a simple response can begin. Direct
	# model callers retain this module-owned rollback by leaving the flag false.
	var rollback_run := run_state.to_dict() if not external_rollback_owner else {}
	var rollback_environment := run_state.current_environment.duplicate(true) if not external_rollback_owner else {}
	var rollback_world_map := run_state.world_map.duplicate(true) if not external_rollback_owner else {}
	var rollback_room_states := run_state.grand_casino_room_states.duplicate(true) if not external_rollback_owner else {}
	if profile_stages:
		profile_timing["rollback"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_stage_started_usec = Time.get_ticks_usec()
	var deltas: Dictionary = result.get("deltas", {})
	var debt_settlement := JsonCoerceScript._copy_dict(deltas.get("discounted_debt_settlement", {}))
	if not debt_settlement.is_empty():
		var settlement_result := run_state.apply_discounted_debt_settlement(debt_settlement)
		if not bool(settlement_result.get("ok", false)):
			result["ok"] = false
			result["message"] = str(settlement_result.get("message", "The marker settlement failed."))
			return {}
	# Facts and storage services take effect on the side of the boundary where
	# the player chose them. In particular, a sweep advanced by this action must
	# see an item after Knuckles hid it, never confiscate it first.
	for hook in deltas.get("event_hooks", []):
		if typeof(hook) != TYPE_DICTIONARY:
			continue
		var pre_hook: Dictionary = hook
		var service_result: Dictionary = {}
		match str(pre_hook.get("type", "")):
			"hear_rumor":
				run_state.hear_rumor(
					str(pre_hook.get("rumor_id", "")),
					bool(pre_hook.get("retain_environment_rumor", false))
				)
			"crew_switch_reveal":
				service_result = run_state.crew_switch_reveal_node(str(pre_hook.get("node_id", "")))
			"crew_knuckles_stash":
				service_result = run_state.crew_knuckles_stash_inventory_entry(int(pre_hook.get("inventory_index", -1)), str(pre_hook.get("item_id", "")))
			"crew_knuckles_retrieve":
				service_result = run_state.crew_knuckles_retrieve_stash_entry(int(pre_hook.get("stash_index", -1)), str(pre_hook.get("item_id", "")))
			"crew_lucky_collection":
				service_result = run_state.numbers_begin_collection_route()
			"crew_job_accept":
				service_result = run_state.crew_job_accept_definition(str(pre_hook.get("definition_id", "")), int(pre_hook.get("offered_clock", -1)))
			"crew_practice_rig":
				service_result = run_state.crew_practice_rig_session(str(pre_hook.get("window", "")))
			"crew_stake_loss_choice":
				service_result = run_state.crew_resolve_stake_horse_loss(str(pre_hook.get("choice", "")))
			"crew_collection_choice":
				service_result = run_state.crew_resolve_collection(str(pre_hook.get("choice", "")))
			"crew_rook_ride":
				service_result = run_state.crew_rook_begin_ride()
			"crew_heist":
				service_result = run_state.crew_record_heist_event_result(result)
		if not service_result.is_empty():
			if not bool(service_result.get("ok", false)):
				result["ok"] = false
				result["message"] = "That Crew service is no longer available."
				return {}
			result["crew_service_result"] = service_result
			# Heist abort/forced-abort facts are public command outcomes. Preserve
			# them at the shared Event result boundary used by UI and automation;
			# private Turn state remains confined to the sealed Crew capsule.
			if str(pre_hook.get("type", "")) == "crew_heist":
				for public_key in ["cost", "forced", "run_ended"]:
					if service_result.has(public_key): result[public_key] = service_result.get(public_key)
				# A live heist decision replaces its mounted presentation package.
				# Unmounting invalidates the room's semantic seal until the trusted
				# finalizer composes the next package. Do that inside this event's
				# rollback boundary, before the ordinary environment-turn preflight.
				if bool(run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)):
					var rebuilt := run_state.scenario_finalize_installed_environment(
						content_library,
						JsonCoerceScript._copy_dict(run_state.current_environment.get("scenario_layout_context", {}))
					)
					if not bool(rebuilt.get("ok", false)):
						if not external_rollback_owner:
							run_state.from_dict(rollback_run)
							run_state.current_environment = rollback_environment
							run_state.world_map = rollback_world_map
							run_state.grand_casino_room_states = rollback_room_states
						result["ok"] = false
						result["errors"] = JsonCoerceScript._copy_array(rebuilt.get("errors", []))
						result["message"] = str((result["errors"] as Array)[0]) if not (result["errors"] as Array).is_empty() else "The heist room could not be finalized safely."
						return {}
	var advance_result := run_state.advance_environment_turns_with_external_rollback(1) \
		if external_rollback_owner else run_state.advance_environment_turns(1)
	if profile_stages:
		profile_timing["pre_hooks"] = profile_stage_started_usec - profile_started_usec - int(profile_timing.get("rollback", 0))
		profile_timing["advance_turn"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_stage_started_usec = Time.get_ticks_usec()
	if not bool(advance_result.get("ok", false)):
		if not external_rollback_owner:
			run_state.from_dict(rollback_run)
			run_state.current_environment = rollback_environment
			run_state.world_map = rollback_world_map
			run_state.grand_casino_room_states = rollback_room_states
		var advance_errors: Array = advance_result.get("errors", []) if typeof(advance_result.get("errors", [])) == TYPE_ARRAY else []
		result["ok"] = false
		result["message"] = str(advance_errors[0]) if not advance_errors.is_empty() else "The event boundary could not advance safely."
		result["errors"] = advance_errors.duplicate(true)
		return {}
	return {"deltas": deltas, "profile_stages": profile_stages, "profile_started_usec": profile_started_usec, "profile_stage_started_usec": profile_stage_started_usec, "profile_timing": profile_timing, "blackjack_checkpoint_before": blackjack_checkpoint_before}


func _finish_event_result_application(run_state: RunState, result: Dictionary, context: Dictionary) -> void:
	if context.is_empty(): return
	var deltas: Dictionary = context["deltas"]
	var profile_stages: bool = context["profile_stages"]
	var profile_started_usec: int = context["profile_started_usec"]
	var profile_stage_started_usec: int = context["profile_stage_started_usec"]
	var profile_timing: Dictionary = context["profile_timing"]
	# Own the authored command before shared application mutates the room/map.
	# The membership compiler reconstructs only these appends from its private
	# prior room; every other live input still has to match exactly.
	var membership_next_additions := JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(deltas.get("travel_changes", {})).get("add_next_archetypes", []))
	# The River Queen normally keeps the player aboard for its authored action
	# window. Accepting the Grand invitation is a concrete departure handoff:
	# the host's launch is waiting at the dock. Release only that venue-authored
	# lock; a police-sweep lock remains authoritative and must still be served.
	if get_id() == "grand_casino_invite" and str(result.get("choice_id", "")) == "accept_invite" \
			and str(run_state.current_environment.get("archetype_id", "")) == "delta_queen" \
			and str(run_state.current_environment.get("travel_lock_source", "")) != "police_sweep":
		run_state.current_environment["travel_lock_remaining"] = 0
	GameModule.apply_result(run_state, result)
	if profile_stages:
		profile_timing["apply_shared_result"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_stage_started_usec = Time.get_ticks_usec()
	# Recruitment aftermath is committed from this exact resolved event result,
	# before resolve_event removes the live placement. The host derives member,
	# path and outcome; consequence payloads never write Crew state directly.
	if get_id().begins_with("recruitment_") and get_id() not in ["recruitment_rook_signpost", "recruitment_rook_leads"]:
		result["crew_recruitment_result"] = run_state.crew_record_recruitment_event_result(result)
	var contact_payload := JsonCoerceScript._copy_dict(definition.get("payload", {}))
	if str(contact_payload.get("kind", "")) == "crew_contact":
		for contact_hook in deltas.get("event_hooks", []):
			run_state.crew_reward_contact(str(contact_payload.get("member_id", "")), str(JsonCoerceScript._copy_dict(contact_hook).get("type", "")))
	for hook in deltas.get("event_hooks", []):
		if typeof(hook) != TYPE_DICTIONARY:
			continue
		var hook_data := JsonCoerceScript._copy_dict(hook)
		match str(hook_data.get("type", "")):
			"resolve_event":
				var membership_result := run_state.resolve_event(str(hook_data.get("event_id", "")), profile_stages, membership_next_additions)
				if profile_stages and not membership_result.is_empty():
					result["debug_event_membership_usec"] = JsonCoerceScript._copy_dict(membership_result.get("debug_membership_usec", {}))
			"trigger_event":
				_apply_trigger_event_hook(run_state, result, hook_data)
			"hear_rumor":
				pass
			"crew_recruit", "crew_meet":
				pass
			"crew_rook_lead_closed":
				run_state.crew_close_rook_leads_event()
			"resolve_lender_favor":
				result["lender_favor_result"] = CharacterChainModelScript.resolve_lender_favor(
					run_state,
					str(hook_data.get("lender_id", "")),
					str(hook_data.get("resolution", ""))
				)
			"crew_switch_reveal", "crew_lucky_collection", "crew_knuckles_stash", "crew_knuckles_retrieve", "crew_job_accept", "crew_practice_rig", "crew_stake_loss_choice", "crew_collection_choice", "crew_rook_ride", "crew_heist":
				pass
	if profile_stages:
		profile_timing["event_hooks"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_stage_started_usec = Time.get_ticks_usec()
	CharacterChainModelScript.apply_to_environment(run_state, run_state.current_environment, content_library)
	if profile_stages:
		profile_timing["character_chain"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_stage_started_usec = Time.get_ticks_usec()
	run_state.scenario_publish_event_result(result)
	# The event action already advanced the authoritative world boundary above.
	# Consume its correlated scenario fact on that same boundary so an accepted
	# choice cannot leave sequence aftermath pending until another player action.
	run_state.scenario_flush_facts()
	run_state._rebind_blackjack_checkpoint_after_external_event(str(context.get("blackjack_checkpoint_before", "")))
	if profile_stages:
		profile_timing["scenario_publish"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_timing["apply_measured_total"] = Time.get_ticks_usec() - profile_started_usec
		result["debug_event_resolve_usec"] = profile_timing


# Returns a no-op event result for invalid choices.
func _empty_result(choice_id: String, environment: Dictionary, text: String) -> Dictionary:
	var result := GameModule.build_action_result({
		"ok": false,
		"type": "event",
		"source_id": get_id(),
		"action_id": choice_id,
		"action_kind": "event",
		"environment_id": environment.get("id", ""),
		"message": text,
	})
	result["event_id"] = get_id()
	result["choice_id"] = choice_id
	return result


# Converts event consequences into the shared result-delta shape.
func _consequence_deltas(consequences: Dictionary, story_entry: Dictionary, message: String) -> Dictionary:
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = int(consequences.get("bankroll_delta", 0))
	deltas["suspicion_delta"] = int(consequences.get("suspicion_delta", 0))
	deltas["alcohol_intake"] = int(consequences.get("alcohol_intake", 0))
	deltas["drunk_delta"] = int(consequences.get("drunk_delta", 0))
	deltas["pending_drunk_absorption_delta"] = int(consequences.get("pending_drunk_absorption_delta", 0))
	deltas["drunk_distortion_suppression_turns"] = int(consequences.get("drunk_distortion_suppression_turns", 0))
	deltas["heat_cooldown_actions"] = int(consequences.get("heat_cooldown_actions", 0))
	deltas["heat_cooldown_per_action"] = int(consequences.get("heat_cooldown_per_action", 0))
	deltas["alcoholic_delta"] = int(consequences.get("alcoholic_delta", 0))
	deltas["baseline_luck_delta"] = int(consequences.get("baseline_luck_delta", 0))
	if consequences.has("debt"):
		deltas["debt_changes"] = [JsonCoerceScript._copy_dict(consequences.get("debt", {}))]
	else:
		deltas["debt_changes"] = JsonCoerceScript._copy_array(consequences.get("debt_changes", []))
	deltas["inventory_add"] = JsonCoerceScript._copy_array(consequences.get("inventory_add", []))
	deltas["inventory_remove"] = JsonCoerceScript._copy_array(consequences.get("inventory_remove", []))
	var pending_bag_value: Variant = consequences.get("pending_bags", consequences.get("pending_bag", []))
	if typeof(pending_bag_value) == TYPE_DICTIONARY:
		deltas["pending_bags"] = [pending_bag_value]
	else:
		deltas["pending_bags"] = JsonCoerceScript._copy_array(pending_bag_value)
	deltas["flags_set"] = JsonCoerceScript._copy_dict(consequences.get("flags", consequences.get("flags_set", {})))
	var story_flags := JsonCoerceScript._copy_dict(consequences.get("story_flags_set", {}))
	var single_story_flag := str(consequences.get("set_story_flag", "")).strip_edges()
	if not single_story_flag.is_empty():
		story_flags[single_story_flag] = true
	for story_flag_id in _single_or_array_strings(consequences.get("set_story_flags", [])):
		story_flags[str(story_flag_id)] = true
	deltas["story_flags_set"] = story_flags
	deltas["environment_layer_discovery"] = JsonCoerceScript._copy_dict(consequences.get("environment_layer_discovery", {}))
	var travel_hooks := JsonCoerceScript._copy_array(consequences.get("travel_hooks_add", []))
	for route_id in _single_or_array_strings(consequences.get("unlock_travel_route", consequences.get("unlock_travel_routes", []))):
		var route_target := _destination_archetype_for_route(str(route_id))
		if route_target.is_empty():
			route_target = str(route_id)
		if not travel_hooks.has(route_target):
			travel_hooks.append(route_target)
	deltas["travel_hooks_add"] = travel_hooks
	var travel_changes := JsonCoerceScript._copy_dict(consequences.get("travel_changes", {}))
	if consequences.has("set_next_archetypes"):
		travel_changes["set_next_archetypes"] = JsonCoerceScript._copy_array(consequences.get("set_next_archetypes", []))
	if consequences.has("add_next_archetypes"):
		travel_changes["add_next_archetypes"] = JsonCoerceScript._copy_array(consequences.get("add_next_archetypes", []))
	deltas["travel_changes"] = travel_changes
	var story_entries := [story_entry]
	story_entries.append_array(JsonCoerceScript._copy_array(consequences.get("story_log", [])))
	deltas["story_log"] = story_entries
	var messages := JsonCoerceScript._copy_array(consequences.get("messages", []))
	if not message.is_empty():
		messages.push_front(message)
	deltas["messages"] = messages
	deltas["event_hooks"] = JsonCoerceScript._copy_array(consequences.get("event_hooks", []))
	var recruit_member_id := str(consequences.get("crew_recruit_member", "")).strip_edges()
	if not recruit_member_id.is_empty():
		deltas["event_hooks"].append({"type": "crew_recruit", "member_id": recruit_member_id})
	var meet_member_id := str(consequences.get("crew_meet_member", "")).strip_edges()
	if not meet_member_id.is_empty():
		deltas["event_hooks"].append({"type": "crew_meet", "member_id": meet_member_id})
	deltas["demo_finale"] = JsonCoerceScript._copy_dict(consequences.get("demo_finale", {}))
	deltas["discounted_debt_settlement"] = JsonCoerceScript._copy_dict(consequences.get("discounted_debt_settlement", {}))
	if bool(consequences.get("resolve_event", false)):
		deltas["event_hooks"].append({
			"type": "resolve_event",
			"event_id": get_id(),
		})
	var trigger_event := JsonCoerceScript._copy_dict(consequences.get("trigger_event", {}))
	if not trigger_event.is_empty():
		trigger_event["type"] = "trigger_event"
		trigger_event["source_event_id"] = get_id()
		trigger_event["source_choice_id"] = str(story_entry.get("choice_id", ""))
		var target_event_id := str(trigger_event.get("event_id", "")).strip_edges()
		var target_event := content_library.event(target_event_id) if content_library != null and not target_event_id.is_empty() else {}
		if not target_event.is_empty():
			var target_defaults := {
				"presentation": str(target_event.get("presentation", "modal")),
				"speaker": JsonCoerceScript._copy_dict(target_event.get("speaker", {})),
			}
			trigger_event["entry_overrides"] = _merge_triggered_entry_overrides(target_defaults, JsonCoerceScript._copy_dict(trigger_event.get("entry_overrides", {})))
		deltas["event_hooks"].append(trigger_event)
	var hear_rumor_id := str(consequences.get("hear_rumor_id", "")).strip_edges()
	if not hear_rumor_id.is_empty():
		deltas["event_hooks"].append({
			"type": "hear_rumor",
			"rumor_id": hear_rumor_id,
			"retain_environment_rumor": bool(definition.get("retain_rumor_after_delivery", false)),
		})
	return deltas


func _destination_archetype_for_route(route_id: String) -> String:
	var clean_id := route_id.strip_edges()
	if clean_id.is_empty() or content_library == null:
		return ""
	var route := content_library.route(clean_id)
	if route.is_empty():
		return ""
	return str(route.get("destination_archetype", "")).strip_edges()


func _resolved_lender_hook_consequences(run_state: RunState, consequences: Dictionary) -> Dictionary:
	var lender_id := str(consequences.get("lender_hook", "")).strip_edges()
	if lender_id.is_empty() or run_state == null or content_library == null:
		return consequences
	var resolver := RunActionService.new()
	resolver.setup(content_library, run_state)
	var lender_result := resolver.hook_result("lender", lender_id)
	if lender_result.is_empty() or not bool(lender_result.get("ok", false)):
		return consequences
	var lender_deltas := JsonCoerceScript._copy_dict(lender_result.get("deltas", {}))
	var resolved := consequences.duplicate(true)
	for key in ["bankroll_delta", "suspicion_delta", "alcohol_intake", "drunk_delta", "pending_drunk_absorption_delta", "drunk_distortion_suppression_turns", "heat_cooldown_actions", "heat_cooldown_per_action", "alcoholic_delta", "baseline_luck_delta"]:
		resolved[key] = int(resolved.get(key, 0)) + int(lender_deltas.get(key, 0))
	var debt_changes := JsonCoerceScript._copy_array(resolved.get("debt_changes", []))
	debt_changes.append_array(JsonCoerceScript._copy_array(lender_deltas.get("debt_changes", [])))
	resolved["debt_changes"] = debt_changes
	var flags := JsonCoerceScript._copy_dict(resolved.get("flags_set", resolved.get("flags", {})))
	var lender_flags := JsonCoerceScript._copy_dict(lender_deltas.get("flags_set", {}))
	for flag_key in lender_flags.keys():
		flags[str(flag_key)] = lender_flags[flag_key]
	resolved["flags_set"] = flags
	var story_log := JsonCoerceScript._copy_array(resolved.get("story_log", []))
	story_log.append_array(JsonCoerceScript._copy_array(lender_deltas.get("story_log", [])))
	resolved["story_log"] = story_log
	var messages := JsonCoerceScript._copy_array(resolved.get("messages", []))
	messages.append_array(JsonCoerceScript._copy_array(lender_deltas.get("messages", [])))
	resolved["messages"] = messages
	return resolved


# Applies a chain hook after the source event result has already mutated the run.
func _apply_trigger_event_hook(run_state: RunState, source_result: Dictionary, hook_data: Dictionary) -> void:
	var target_id := str(hook_data.get("event_id", "")).strip_edges()
	if run_state == null or target_id.is_empty():
		return
	var chance := clampf(float(hook_data.get("chance", 1.0)), 0.0, 1.0)
	var chance_overrides: Dictionary = run_state.challenge_modifiers().get("tutorial_event_chain_chances", {}) if typeof(run_state.challenge_modifiers().get("tutorial_event_chain_chances", {})) == TYPE_DICTIONARY else {}
	# The guided family call is an authored tutorial beat, not a probability
	# lesson. Guarantee the pickup even if an older/custom tutorial save is
	# missing the challenge's chance override.
	if run_state.is_tutorial_run() and target_id == "family_loan":
		chance = 1.0
	elif chance_overrides.has(target_id):
		chance = clampf(float(chance_overrides.get(target_id, chance)), 0.0, 1.0)
	var threshold := clampi(int(round(chance * 10000.0)), 0, 10000)
	var rng := run_state.create_rng()
	var roll := rng.randi_range(0, 9999)
	run_state.save_rng(rng)
	var success := roll < threshold
	_apply_trigger_hook_flags(run_state, JsonCoerceScript._copy_dict(hook_data.get("success_flags" if success else "failure_flags", {})))
	_apply_trigger_hook_story(run_state, JsonCoerceScript._copy_array(hook_data.get("success_story_log" if success else "failure_story_log", [])))
	if success:
		var context := JsonCoerceScript._copy_dict(hook_data.get("context", {}))
		context["trigger"] = "chain"
		context["type"] = "chain"
		context["source_event_id"] = str(hook_data.get("source_event_id", source_result.get("event_id", "")))
		context["source_choice_id"] = str(hook_data.get("source_choice_id", source_result.get("choice_id", "")))
		context["chance"] = chance
		context["roll"] = roll
		run_state.enqueue_triggered_event(target_id, "event_chain", context, _triggered_event_entry_overrides(target_id, run_state, hook_data))
	else:
		var failure_audio_cue := str(hook_data.get("failure_audio_cue", "")).strip_edges()
		if not failure_audio_cue.is_empty():
			source_result["audio_cue"] = failure_audio_cue
			source_result["audio_cue_volume_db"] = float(hook_data.get("failure_audio_cue_volume_db", source_result.get("audio_cue_volume_db", -1.0)))
		var failure_message := str(hook_data.get("failure_message", "The follow-up does not land.")).strip_edges()
		if not failure_message.is_empty():
			source_result["event_chain_miss_message"] = failure_message
			source_result["post_resolution_message"] = failure_message
		run_state.log_story({
			"type": "event_chain_miss",
			"event_id": str(hook_data.get("source_event_id", source_result.get("event_id", ""))),
			"choice_id": str(hook_data.get("source_choice_id", source_result.get("choice_id", ""))),
			"target_event_id": target_id,
			"chance": chance,
			"roll": roll,
			"message": failure_message,
		})


func _triggered_event_entry_overrides(target_id: String, run_state: RunState, hook_data: Dictionary) -> Dictionary:
	var target_event := content_library.event(target_id) if content_library != null else {}
	var defaults := {}
	if not target_event.is_empty():
		defaults = {
			"presentation": str(target_event.get("presentation", "modal")),
			"speaker": JsonCoerceScript._copy_dict(target_event.get("speaker", {})),
			"timing": _triggered_event_timing(JsonCoerceScript._copy_dict(target_event.get("payload", {}))),
		}
	var overrides := _merge_triggered_entry_overrides(defaults, JsonCoerceScript._copy_dict(hook_data.get("entry_overrides", {})))
	var speaker := JsonCoerceScript._copy_dict(overrides.get("speaker", {}))
	if not speaker.is_empty():
		speaker = CharacterRosterScript.resolve_speaker(speaker, content_library, run_state, target_id, str(speaker.get("voice_line_key", "")))
		overrides["speaker"] = speaker
	return overrides


static func _merge_triggered_entry_overrides(defaults: Dictionary, authored: Dictionary) -> Dictionary:
	var merged := defaults.duplicate(true)
	for key_value in authored.keys():
		var key := str(key_value)
		if key == "speaker" and typeof(authored.get(key, {})) == TYPE_DICTIONARY:
			var speaker := JsonCoerceScript._copy_dict(merged.get("speaker", {}))
			for speaker_key in (authored.get(key, {}) as Dictionary).keys():
				speaker[str(speaker_key)] = (authored.get(key, {}) as Dictionary)[speaker_key]
			merged["speaker"] = speaker
		else:
			merged[key] = authored[key_value]
	return merged


static func _triggered_event_timing(payload: Dictionary) -> Dictionary:
	var timing := JsonCoerceScript._copy_dict(payload.get("timing", {}))
	var duration_actions := maxi(0, int(timing.get("duration_actions", 0)))
	var timeout_choice_id := str(timing.get("timeout_choice_id", "")).strip_edges()
	var expires := bool(timing.get("expires", false)) and duration_actions > 0 and not timeout_choice_id.is_empty()
	return {
		"expires": expires,
		"duration_actions": duration_actions if expires else 0,
		"remaining_actions": duration_actions if expires else 0,
		"timeout_choice_id": timeout_choice_id if expires else "",
	}


static func _apply_trigger_hook_flags(run_state: RunState, flags: Dictionary) -> void:
	if run_state == null:
		return
	for flag_key in flags.keys():
		run_state.narrative_flags[str(flag_key)] = flags[flag_key]


static func _apply_trigger_hook_story(run_state: RunState, entries: Array) -> void:
	if run_state == null:
		return
	for entry_value in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		run_state.log_story(entry_value as Dictionary)


# Checks the event trigger payload.
func _trigger_allows(environment: Dictionary, context: Dictionary = {}) -> bool:
	var trigger := _readonly_dict(definition.get("trigger", {"type": "manual"}))
	var trigger_type := str(trigger.get("type", "manual"))
	match trigger_type:
		"manual":
			return true
		"timed":
			var turns := int(context.get("turns", environment.get("turns", 0)))
			return turns >= int(trigger.get("turns", 0))
		"travel":
			return str(context.get("trigger", context.get("type", ""))) == "travel"
		"random":
			if str(context.get("trigger", context.get("type", ""))) != "action":
				return false
			var turns := int(context.get("turns", environment.get("turns", 0)))
			return turns >= int(trigger.get("turns", trigger.get("min_turns", 0)))
		"heat_threshold":
			if str(context.get("trigger", context.get("type", ""))) != "heat_threshold":
				return false
			return int(context.get("threshold", 0)) == int(trigger.get("level", 0))
		"table_approach":
			if str(context.get("trigger", context.get("type", ""))) != "table_approach":
				return false
			var games := JsonCoerceScript._raw_string_array(trigger.get("games", []))
			var game_id := str(context.get("game_id", "")).strip_edges()
			if not games.is_empty() and not games.has(game_id):
				return false
			return int(context.get("hands_played", context.get("rounds_played", 0))) >= int(trigger.get("min_hands", 0))
		_:
			return false


func _event_requires_room_actor(context: Dictionary = {}) -> bool:
	if str(context.get("trigger", context.get("type", ""))) == "travel":
		return false
	var speaker := _readonly_dict(definition.get("speaker", {}))
	if speaker.is_empty():
		return false
	if speaker.has("environment_actor") and not bool(speaker.get("environment_actor", true)):
		return false
	return true


func _environment_allows_room_actor(environment: Dictionary) -> bool:
	var kind := str(environment.get("kind", "")).strip_edges().to_lower()
	var archetype_id := str(environment.get("archetype_id", "")).strip_edges().to_lower()
	if ["home", "recovery"].has(kind):
		return false
	if ["beach"].has(archetype_id):
		return false
	return true


# Checks optional run-state/system conditions without mutating the run.
func _conditions_allow(run_state: RunState, environment: Dictionary, context: Dictionary = {}) -> bool:
	var conditions := _readonly_dict(context.get("conditions_override", definition.get("conditions", {})))
	if conditions.is_empty():
		return true
	if run_state == null:
		return false
	if conditions.has("min_bankroll") and run_state.bankroll < int(conditions.get("min_bankroll", 0)):
		return false
	if conditions.has("max_bankroll") and run_state.bankroll > int(conditions.get("max_bankroll", 0)):
		return false
	if conditions.has("min_suspicion") and run_state.suspicion_level() < int(conditions.get("min_suspicion", 0)):
		return false
	if conditions.has("max_suspicion") and run_state.suspicion_level() > int(conditions.get("max_suspicion", 0)):
		return false
	if conditions.has("min_drunk") and run_state.drunk_level < int(conditions.get("min_drunk", 0)):
		return false
	if conditions.has("max_drunk") and run_state.drunk_level > int(conditions.get("max_drunk", 0)):
		return false
	if conditions.has("min_alcoholic") and run_state.alcoholic_level < int(conditions.get("min_alcoholic", 0)):
		return false
	if conditions.has("max_alcoholic") and run_state.alcoholic_level > int(conditions.get("max_alcoholic", 0)):
		return false
	if conditions.has("min_tier") and int(environment.get("tier", 1)) < int(conditions.get("min_tier", 1)):
		return false
	if conditions.has("max_tier") and int(environment.get("tier", 1)) > int(conditions.get("max_tier", 99)):
		return false
	if conditions.has("min_luck") and run_state.effective_luck() < int(conditions.get("min_luck", 0)):
		return false
	if conditions.has("max_luck") and run_state.effective_luck() > int(conditions.get("max_luck", 0)):
		return false
	if bool(conditions.get("requires_active_count", false)) and not bool(run_state.active_player_count_status().get("active", false)):
		return false
	var economy_states := JsonCoerceScript._raw_string_array(conditions.get("economy_states", []))
	if not economy_states.is_empty() and not economy_states.has(run_state.economy()):
		return false
	var requires_flags := _readonly_dict(conditions.get("requires_flags", {}))
	for key in requires_flags.keys():
		if run_state.narrative_flags.get(str(key), null) != requires_flags[key]:
			return false
	var completed_tutorial_lessons := _readonly_dict(run_state.narrative_flags.get("tutorial_lessons_completed", {}))
	for lesson_id in JsonCoerceScript._raw_string_array(conditions.get("requires_tutorial_lessons", [])):
		if not bool(completed_tutorial_lessons.get(lesson_id, false)):
			return false
	var requires_story_flags := _readonly_dict(conditions.get("requires_story_flags", {}))
	for key in requires_story_flags.keys():
		if _story_flag_value(run_state, str(key)) != requires_story_flags[key]:
			return false
	for flag_id in JsonCoerceScript._raw_string_array(conditions.get("blocked_by_flags", [])):
		if bool(run_state.narrative_flags.get(flag_id, false)):
			return false
	for flag_id in JsonCoerceScript._raw_string_array(conditions.get("missing_flags", [])):
		if bool(run_state.narrative_flags.get(flag_id, false)):
			return false
	for flag_id in JsonCoerceScript._raw_string_array(conditions.get("blocked_by_story_flags", [])):
		if _story_flag_is_true(run_state, flag_id):
			return false
	for flag_id in JsonCoerceScript._raw_string_array(conditions.get("missing_story_flags", [])):
		if _story_flag_is_true(run_state, flag_id):
			return false
	var requires_any_flags := JsonCoerceScript._raw_string_array(conditions.get("requires_any_flags", []))
	if not requires_any_flags.is_empty():
		var found_any_flag := false
		for flag_id in requires_any_flags:
			if _story_flag_is_true(run_state, flag_id) or bool(run_state.narrative_flags.get(flag_id, false)):
				found_any_flag = true
				break
		if not found_any_flag:
			return false
	for item_id in JsonCoerceScript._raw_string_array(conditions.get("requires_items", [])):
		if not run_state.inventory.has(item_id):
			return false
	for item_id in JsonCoerceScript._raw_string_array(conditions.get("blocked_by_items", [])):
		if run_state.inventory.has(item_id):
			return false
	if conditions.has("min_bankroll") and run_state.bankroll < int(conditions.get("min_bankroll", 0)):
		return false
	var archetype_ids := JsonCoerceScript._raw_string_array(conditions.get("archetype_ids", []))
	if not archetype_ids.is_empty() and not archetype_ids.has(str(environment.get("archetype_id", ""))):
		return false
	for archetype_id in JsonCoerceScript._raw_string_array(conditions.get("blocked_archetype_ids", [])):
		if str(environment.get("archetype_id", "")) == archetype_id:
			return false
	var scenario_ids := JsonCoerceScript._raw_string_array(conditions.get("scenario_ids", []))
	var environment_scenario_id := str(environment.get("scenario_id", _readonly_dict(environment.get("scenario_state", {})).get("id", "")))
	if not scenario_ids.is_empty() and not scenario_ids.has(environment_scenario_id):
		return false
	var environment_node_id := str(environment.get("world_node_id", environment.get("archetype_id", ""))).strip_edges()
	for flag_id in JsonCoerceScript._raw_string_array(conditions.get("story_flag_matches_node", [])):
		if str(_story_flag_value(run_state, flag_id)).strip_edges() != environment_node_id:
			return false
	for character_id in JsonCoerceScript._raw_string_array(conditions.get("requires_traveler_here", [])):
		if run_state.traveler_node(character_id) != environment_node_id:
			return false
	var pressure_band := _readonly_dict(conditions.get("pressure_band", {}))
	if not pressure_band.is_empty():
		var heat_met := pressure_band.has("min_suspicion") and run_state.suspicion_level() >= int(pressure_band.get("min_suspicion", 0))
		var winnings_met := pressure_band.has("min_bankroll") and run_state.bankroll >= int(pressure_band.get("min_bankroll", 0))
		if not heat_met and not winnings_met:
			return false
	if bool(conditions.get("requires_available_rumor", false)) and _next_environment_rumor(environment).is_empty():
		return false
	for rumor_id in JsonCoerceScript._raw_string_array(conditions.get("requires_rumor_fact_ids", [])):
		if run_state.rumor_fact(rumor_id).is_empty():
			return false
	var layer_ids := JsonCoerceScript._raw_string_array(conditions.get("layer_ids", []))
	if not layer_ids.is_empty() and not layer_ids.has(str(environment.get("current_layer_id", ""))):
		return false
	for layer_id in JsonCoerceScript._raw_string_array(conditions.get("blocked_layer_ids", [])):
		if str(environment.get("current_layer_id", "")) == layer_id:
			return false
	var minimum_crew_rank := str(conditions.get("min_crew_rank", "")).strip_edges()
	if not minimum_crew_rank.is_empty():
		var ranks := CrewStateModel.RANK_IDS
		if not ranks.has(minimum_crew_rank) or ranks.find(str(run_state.crew_standing().get("rank", "stranger"))) < ranks.find(minimum_crew_rank):
			return false
	var member_rank_maximum := _readonly_dict(conditions.get("crew_member_rank_at_most", {}))
	for member_id_value in member_rank_maximum.keys():
		var member_id := str(member_id_value)
		var maximum := str(member_rank_maximum.get(member_id_value, "stranger"))
		var ranks := CrewStateModel.RANK_IDS
		if not CrewStateModel.MEMBER_IDS.has(member_id) or not ranks.has(maximum) or ranks.find(run_state.crew_rank(member_id)) > ranks.find(maximum):
			return false
	var member_rank_minimum := _readonly_dict(conditions.get("crew_member_rank_at_least", {}))
	for member_id_value in member_rank_minimum.keys():
		var member_id := str(member_id_value)
		var minimum := str(member_rank_minimum.get(member_id_value, "stranger"))
		var ranks := CrewStateModel.RANK_IDS
		if not CrewStateModel.MEMBER_IDS.has(member_id) or not ranks.has(minimum) or ranks.find(run_state.crew_rank(member_id)) < ranks.find(minimum):
			return false
	var requires_games := JsonCoerceScript._raw_string_array(conditions.get("requires_games", []))
	if not requires_games.is_empty():
		var environment_games := JsonCoerceScript._raw_string_array(environment.get("game_ids", []))
		for game_id in requires_games:
			if not environment_games.has(game_id):
				return false
	if conditions.has("requires_debt"):
		var requires_debt := bool(conditions.get("requires_debt", false))
		if requires_debt != (run_state.debt.size() > 0):
			return false
	if conditions.has("requires_collectible_debt"):
		var has_collectible_debt := not str(run_state.discounted_debt_settlement_preview(0).get("debt_id", "")).is_empty()
		if bool(conditions.get("requires_collectible_debt", false)) != has_collectible_debt:
			return false
	if conditions.has("requires_overdue_debt") and bool(conditions.get("requires_overdue_debt", false)) != _has_debt_with_status(run_state, ["overdue", "favor_due"]):
		return false
	var lender_ids := JsonCoerceScript._raw_string_array(conditions.get("requires_lender_debt", []))
	if not lender_ids.is_empty() and not _has_lender_debt(run_state, lender_ids):
		return false
	var travel_ids := JsonCoerceScript._raw_string_array(conditions.get("requires_travel_targets", []))
	if not travel_ids.is_empty():
		var available_travel := _event_travel_targets(run_state, environment)
		for travel_id in travel_ids:
			if not available_travel.has(travel_id):
				return false
	var context_flags := _readonly_dict(conditions.get("requires_context", {}))
	for key in context_flags.keys():
		if context.get(str(key), null) != context_flags[key]:
			return false
	return true


func _rumor_delivery_choice(choice_data: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var conditions := JsonCoerceScript._copy_dict(definition.get("conditions", {}))
	var required := bool(conditions.get("requires_available_rumor", false))
	var speaker := JsonCoerceScript._copy_dict(definition.get("speaker", {}))
	var dave_delivery := str(speaker.get("character_id", "")) == "dave_bus_regular"
	if not required and not bool(definition.get("rumor_delivery", false)) and not dave_delivery:
		return choice_data
	var rumor := _next_environment_rumor(environment)
	if rumor.is_empty() or run_state == null:
		return choice_data
	var resolved := choice_data.duplicate(true)
	if required:
		resolved["scene_summary"] = str(rumor.get("line", ""))
		resolved["text"] = str(rumor.get("line", ""))
	else:
		resolved["text"] = "%s %s" % [str(resolved.get("text", "")).strip_edges(), str(rumor.get("line", "")).strip_edges()]
		resolved["text"] = str(resolved.get("text", "")).strip_edges()
	var consequences := JsonCoerceScript._copy_dict(resolved.get("consequences", {}))
	consequences["hear_rumor_id"] = str(rumor.get("id", rumor.get("fact_id", "")))
	resolved["consequences"] = consequences
	return resolved


func _traveler_context_choice(choice_data: Dictionary, run_state: RunState) -> Dictionary:
	var speaker := JsonCoerceScript._copy_dict(definition.get("speaker", {}))
	var character_id := str(speaker.get("character_id", "")).strip_edges()
	if run_state == null or character_id != "dave_bus_regular" or run_state.town_state == null:
		return choice_data
	var context_line := run_state.town_state.traveler_context_line(character_id)
	if context_line.contains("{") or context_line.contains(" ."):
		context_line = ""
	if context_line.is_empty():
		context_line = str(JsonCoerceScript._copy_dict(definition.get("payload", {})).get("summary", "")).strip_edges()
	if context_line.is_empty():
		return choice_data
	var resolved := choice_data.duplicate(true)
	resolved["text"] = "%s %s" % [str(resolved.get("text", "")).strip_edges(), context_line]
	resolved["traveler_context_line"] = context_line
	return resolved


func _reputation_context_choice(choice_data: Dictionary, environment: Dictionary) -> Dictionary:
	if str(definition.get("id", "")) != "town_reputation_reaction":
		return choice_data
	var reputation := JsonCoerceScript._copy_dict(environment.get("town_reputation", {}))
	var staff_line := str(reputation.get("staff_line", "")).strip_edges()
	if staff_line.is_empty():
		return choice_data
	var resolved := choice_data.duplicate(true)
	resolved["text"] = staff_line
	resolved["reputation_context_line"] = staff_line
	return resolved


func _next_environment_rumor(environment: Dictionary) -> Dictionary:
	for rumor_value in JsonCoerceScript._copy_array(environment.get("town_rumors", [])):
		if typeof(rumor_value) == TYPE_DICTIONARY:
			return (rumor_value as Dictionary).duplicate(true)
	return {}


func _story_flag_value(run_state: RunState, flag_id: String) -> Variant:
	if run_state == null:
		return null
	if run_state.story_flags.has(flag_id):
		return run_state.story_flags.get(flag_id)
	return run_state.narrative_flags.get(flag_id, null)


func _story_flag_is_true(run_state: RunState, flag_id: String) -> bool:
	var value: Variant = _story_flag_value(run_state, flag_id)
	match typeof(value):
		TYPE_BOOL:
			return bool(value)
		TYPE_NIL:
			return false
		TYPE_INT:
			return int(value) != 0
		TYPE_FLOAT:
			return not is_zero_approx(float(value))
		TYPE_STRING:
			var text := str(value).strip_edges().to_lower()
			return text == "true" or text == "1" or text == "yes"
		_:
			return false


func _event_travel_targets(run_state: RunState, environment: Dictionary) -> Array:
	var result: Array = []
	for source in [
		environment.get("next_archetypes", []),
		environment.get("travel_hooks", []),
		run_state.unlocked_travel,
	]:
		for target_id in JsonCoerceScript._raw_string_array(source):
			if not result.has(target_id):
				result.append(target_id)
	return result


func _has_lender_debt(run_state: RunState, lender_ids: Array) -> bool:
	for debt_entry in run_state.debt:
		if typeof(debt_entry) != TYPE_DICTIONARY:
			continue
		var debt_data := debt_entry as Dictionary
		if lender_ids.has(str(debt_data.get("lender_id", ""))):
			return true
	return false


func _has_debt_with_status(run_state: RunState, statuses: Array) -> bool:
	for debt_entry in run_state.debt:
		if typeof(debt_entry) != TYPE_DICTIONARY:
			continue
		var debt_data := debt_entry as Dictionary
		if statuses.has(str(debt_data.get("status", "active"))):
			return true
	return false


func _choice_conditions_allow(choice_data: Dictionary, run_state: RunState, environment: Dictionary) -> bool:
	var choice_conditions := JsonCoerceScript._copy_dict(choice_data.get("conditions", {}))
	if choice_conditions.is_empty():
		return true
	return _conditions_allow(run_state, environment, {"choice_conditions": true, "conditions_override": choice_conditions})


# Returns consequences from a selected choice or legacy top-level event data.
func _consequences(selected_choice: Dictionary) -> Dictionary:
	if not selected_choice.is_empty():
		return JsonCoerceScript._copy_dict(selected_choice.get("consequences", {}))
	return JsonCoerceScript._copy_dict(definition.get("consequences", {}))


func _resolved_checked_consequences(run_state: RunState, environment: Dictionary, selected_choice: Dictionary, consequences: Dictionary) -> Dictionary:
	var check := JsonCoerceScript._copy_dict(consequences.get("check", {}))
	if check.is_empty() or run_state == null:
		return consequences
	var chance := clampi(int(check.get("chance_percent", 50)), 0, 100)
	var item_bonus := JsonCoerceScript._copy_dict(check.get("item_success_bonus", {}))
	for item_id_value in item_bonus.keys():
		if run_state.inventory.has(str(item_id_value)):
			chance += int(item_bonus[item_id_value])
	chance = clampi(chance, int(check.get("min_chance", 0)), int(check.get("max_chance", 100)))
	var rng := run_state.create_rng()
	var roll := rng.randi_range(1, 100)
	run_state.save_rng(rng)
	var outcome_key := "success_consequences" if roll <= chance else "failure_consequences"
	var resolved := consequences.duplicate(true)
	resolved.erase("check")
	var outcome := JsonCoerceScript._copy_dict(check.get(outcome_key, {}))
	for key in outcome.keys():
		resolved[key] = outcome[key]
	var story := JsonCoerceScript._copy_array(resolved.get("story_log", []))
	story.append({
		"type": "event_check",
		"event_id": get_id(),
		"choice_id": str(selected_choice.get("id", "")),
		"environment_id": str(environment.get("id", "")),
		"chance_percent": chance,
		"roll": roll,
		"success": roll <= chance,
	})
	resolved["story_log"] = story
	return resolved


# Returns the player-facing event resolution text.
func _message(selected_choice: Dictionary) -> String:
	if not selected_choice.is_empty():
		return str(selected_choice.get("text", selected_choice.get("label", get_display_name())))
	var payload := JsonCoerceScript._copy_dict(definition.get("payload", {}))
	return str(definition.get("text", payload.get("summary", "")))


func _grand_casino_showdown_choices(payload: Dictionary, run_state: RunState, environment: Dictionary) -> Array:
	var all_choices := JsonCoerceScript._copy_array(payload.get("choices", []))
	if run_state == null:
		return all_choices
	var active := bool(run_state.narrative_flags.get("grand_casino_showdown_active", false))
	var pending := bool(run_state.narrative_flags.get("grand_casino_showdown_pending", false)) or bool(run_state.narrative_flags.get("the_house_calls_pending", false))
	if not active and pending:
		return _grand_casino_showdown_presented_choices(all_choices)
	if not active:
		return []
	var config := _grand_casino_showdown_config(payload)
	var step := str(run_state.narrative_flags.get("grand_casino_showdown_step", ""))
	match step:
		RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK:
			return _grand_casino_showdown_walk_choices(payload, run_state)
		RunState.GRAND_CASINO_SHOWDOWN_STEP_PAT_DOWN:
			var pat_down_config := JsonCoerceScript._copy_dict(payload.get("pat_down", {}))
			var continue_choice := JsonCoerceScript._copy_dict(pat_down_config.get("continue_choice", {}))
			if continue_choice.is_empty():
				return []
			var pat_down := JsonCoerceScript._copy_dict(run_state.narrative_flags.get("grand_casino_showdown_pat_down", {}))
			var tier := str(pat_down.get("tier", "clean"))
			continue_choice["scene_summary"] = _grand_casino_pat_down_summary(payload, pat_down, tier)
			continue_choice["presentation_consequence_summary"] = str(continue_choice.get("consequence_summary", ""))
			return [continue_choice]
		RunState.GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION:
			var choices := run_state.grand_casino_showdown_interrogation_choices(config)
			var scene_summary := _grand_casino_interrogation_scene_summary(run_state.grand_casino_showdown_interrogation_status(config))
			for index in range(choices.size()):
				if typeof(choices[index]) == TYPE_DICTIONARY:
					var choice_data := (choices[index] as Dictionary).duplicate(true)
					choice_data["scene_summary"] = scene_summary
					choice_data["text"] = "%s %s" % [str(choice_data.get("text", "")), _grand_casino_answer_effect(choice_data)]
					choice_data["presentation_consequence_summary"] = str(choice_data.get("consequence_summary", ""))
					choices[index] = choice_data
			return choices
	return []


func _resolve_grand_casino_showdown(run_state: RunState, environment: Dictionary, payload: Dictionary, choice_id: String) -> Dictionary:
	var selected_choice := choice(choice_id, run_state, environment)
	if selected_choice.is_empty():
		return _empty_result(choice_id, environment, "Showdown choice is not available.")
	var config := _grand_casino_showdown_config(payload)
	var choice_key := str(selected_choice.get("id", choice_id))
	var outcome := {}
	if choice_key == "enter_back_room":
		outcome = run_state.start_grand_casino_showdown(config)
	elif str(run_state.narrative_flags.get("grand_casino_showdown_step", "")) == RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK:
		outcome = run_state.resolve_grand_casino_showdown_walk(str(selected_choice.get("showdown_method", "")), str(selected_choice.get("item_id", "")), config)
	elif str(run_state.narrative_flags.get("grand_casino_showdown_step", "")) == RunState.GRAND_CASINO_SHOWDOWN_STEP_PAT_DOWN:
		outcome = run_state.continue_grand_casino_showdown_pat_down(config)
	elif str(run_state.narrative_flags.get("grand_casino_showdown_step", "")) == RunState.GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION:
		outcome = run_state.resolve_grand_casino_showdown_interrogation(choice_key, config)
	else:
		outcome = {"ok": false, "message": "The showdown cannot advance from here."}
	var ok := bool(outcome.get("ok", false))
	var message := str(outcome.get("message", selected_choice.get("text", get_display_name())))
	var deltas := GameModule.empty_result_deltas()
	deltas["messages"] = [] if message.is_empty() else [message]
	deltas["ended"] = run_state.is_terminal()
	var result := GameModule.build_action_result({
		"ok": ok,
		"type": "event",
		"source_id": get_id(),
		"action_id": choice_key,
		"action_kind": "event",
		"deltas": deltas,
		"environment_id": environment.get("id", ""),
		"message": message,
		"ended": run_state.is_terminal(),
	})
	result["event_id"] = get_id()
	result["choice_id"] = choice_key
	result["showdown"] = JsonCoerceScript._copy_dict(outcome.get("status", run_state.grand_casino_showdown_status(config)))
	result["showdown_check"] = JsonCoerceScript._copy_dict(outcome.get("check", {}))
	result["grand_casino_duel_terms"] = JsonCoerceScript._copy_dict(run_state.narrative_flags.get("grand_casino_duel_terms", {}))
	result["duel_ready"] = bool(outcome.get("duel_ready", false))
	result["grand_casino_duel"] = JsonCoerceScript._copy_dict(outcome.get("duel", {}))
	if outcome.has("success"):
		result["success"] = bool(outcome.get("success", false))
	if run_state.is_terminal():
		result["state"] = GameModule.RESULT_ENDED
	return result


func _grand_casino_showdown_config(payload: Dictionary) -> Dictionary:
	var config := JsonCoerceScript._copy_dict(payload.get("showdown_tuning", {}))
	for key in ["walk", "pat_down", "interrogation", "duel_terms"]:
		config[key] = JsonCoerceScript._copy_dict(payload.get(key, {}))
	config["success_message"] = str(payload.get("success_message", ""))
	config["failure_message"] = str(payload.get("failure_message", ""))
	return config


func _grand_casino_showdown_presented_choices(choices: Array) -> Array:
	var result: Array = []
	for choice_value in choices:
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice_data := (choice_value as Dictionary).duplicate(true)
		choice_data["presentation_consequence_summary"] = str(choice_data.get("consequence_summary", ""))
		result.append(choice_data)
	return result


func _grand_casino_showdown_walk_choices(payload: Dictionary, run_state: RunState) -> Array:
	var walk_config := JsonCoerceScript._copy_dict(payload.get("walk", {}))
	var status := run_state.grand_casino_showdown_walk_status()
	if bool(status.get("ditch_used", false)):
		return []
	var inventory_items := JsonCoerceScript._copy_array(status.get("inventory", []))
	var pat_down_config := JsonCoerceScript._copy_dict(payload.get("pat_down", {}))
	var summary := "Rourke will search you at the door. You can move one item before he does."
	var result: Array = []
	for option_value in JsonCoerceScript._copy_array(walk_config.get("choices", [])):
		if typeof(option_value) != TYPE_DICTIONARY:
			continue
		var option: Dictionary = option_value
		var method := str(option.get("method", ""))
		if method == "keep":
			var keep_choice := option.duplicate(true)
			keep_choice["showdown_method"] = method
			keep_choice["item_id"] = ""
			keep_choice["scene_summary"] = summary
			keep_choice["presentation_consequence_summary"] = str(keep_choice.get("consequence_summary", ""))
			result.append(keep_choice)
			continue
		if bool(option.get("requires_crew", false)) and not bool(status.get("crew_available", false)):
			continue
		var offered_items := {}
		for item_value in inventory_items:
			var item_id := RunState._inventory_item_id(item_value)
			var item_index := run_state.grand_casino_showdown_walk_item_index(item_id)
			if item_index < 0 or offered_items.has(item_id):
				continue
			offered_items[item_id] = true
			var item_label := _grand_casino_showdown_item_label(inventory_items[item_index])
			var choice_data := option.duplicate(true)
			choice_data["id"] = "%s__%s" % [str(option.get("id", method)), item_id]
			choice_data["label"] = str(option.get("label", item_label)).replace("{item}", item_label)
			choice_data["text"] = str(option.get("text", "")).replace("{item}", item_label)
			choice_data["showdown_method"] = method
			choice_data["item_id"] = item_id
			choice_data["scene_summary"] = summary
			var classification := RunState.GrandCasinoShowdownModelScript.item_classification_id(item_id, pat_down_config)
			if not classification.is_empty():
				choice_data["text"] = "%s Rourke looks for this %s." % [choice_data["text"], "tool" if classification == "surveillance" else "contraband"]
			choice_data["presentation_consequence_summary"] = str(choice_data.get("consequence_summary", ""))
			result.append(choice_data)
	return result


func _grand_casino_showdown_item_label(item_value: Variant) -> String:
	var item_id := RunState._inventory_item_id(item_value)
	var entry := JsonCoerceScript._copy_dict(item_value)
	var label := str(entry.get("display_name", "")).strip_edges()
	if label.is_empty() and content_library != null:
		var definition := content_library.item(item_id)
		if not definition.is_empty():
			label = str(definition.get("display_name", ""))
	if label.is_empty():
		label = item_id.replace("_", " ").capitalize()
	var meta := JsonCoerceScript._copy_dict(entry.get("meta_collection", {}))
	var instance_id := int(meta.get("instance_id", entry.get("instance_id", 0)))
	if instance_id > 0:
		label += " #%d" % instance_id
	return label


func _grand_casino_pat_down_summary(payload: Dictionary, search: Dictionary, tier: String) -> String:
	var seized := PackedStringArray()
	for item in JsonCoerceScript._raw_string_array(search.get("confiscated_items", [])):
		seized.append(_grand_casino_showdown_item_label(item))
	if seized.is_empty():
		return "Rourke finds nothing to take. Your opening stack and ante get no search penalties."
	var summary := "Rourke confiscates %s." % ", ".join(seized)
	if tier == "serious":
		var terms := JsonCoerceScript._copy_dict(payload.get("duel_terms", {}))
		summary += " Search penalty: −%d starting chips and +%d to the ante." % [
			int(search.get("handicap", 0)), maxi(0, int(terms.get("serious_forced_ante", 5))),
		]
	return summary


func _grand_casino_interrogation_scene_summary(status: Dictionary) -> String:
	return "Question %d of %d\n%s" % [
		int(status.get("beat_number", 0)), int(status.get("beat_count", 0)),
		str(status.get("evidence_text", "Rourke opens the ledger.")),
	]


func _grand_casino_answer_effect(choice: Dictionary) -> String:
	var strength := int(choice.get("strength", 0))
	if strength == 0:
		return "This answer gives you no leverage with the opening stack."
	var direction := "helps" if strength > 0 else "hurts"
	return "This answer %s your case for the opening stack (%+d leverage)." % [direction, strength]


func _grand_casino_high_roller_choices(payload: Dictionary, run_state: RunState, _environment: Dictionary) -> Array:
	var all_choices := JsonCoerceScript._copy_array(payload.get("choices", []))
	if run_state == null:
		return all_choices
	if not bool(run_state.narrative_flags.get("high_roller_cashout_pending", false)):
		return []
	if bool(run_state.narrative_flags.get("grand_casino_showdown_pending", false)) or bool(run_state.narrative_flags.get("grand_casino_showdown_active", false)):
		return []
	var result: Array = []
	for choice_value in all_choices:
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice_data := (choice_value as Dictionary).duplicate(true)
		if str(choice_data.get("id", "")) == RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID:
			result.append(choice_data)
	return result


func _resolve_grand_casino_high_roller_cashout(run_state: RunState, environment: Dictionary, payload: Dictionary, choice_id: String) -> Dictionary:
	var selected_choice := choice(choice_id, run_state, environment)
	if selected_choice.is_empty():
		return _empty_result(choice_id, environment, "The Players Card desk is not available.")
	var config := {
		"success_message": str(payload.get("success_message", "")),
	}
	var outcome := run_state.complete_grand_casino_high_roller_cashout(config)
	var ok := bool(outcome.get("ok", false))
	var message := str(outcome.get("message", selected_choice.get("text", get_display_name())))
	var deltas := GameModule.empty_result_deltas()
	deltas["messages"] = [] if message.is_empty() else [message]
	deltas["ended"] = run_state.is_terminal()
	var choice_key := str(selected_choice.get("id", choice_id))
	var result := GameModule.build_action_result({
		"ok": ok,
		"type": "event",
		"source_id": get_id(),
		"action_id": choice_key,
		"action_kind": "event",
		"deltas": deltas,
		"environment_id": environment.get("id", ""),
		"message": message,
		"ended": run_state.is_terminal(),
	})
	result["event_id"] = get_id()
	result["choice_id"] = choice_key
	result["high_roller_cashout"] = JsonCoerceScript._copy_dict(outcome.get("status", {}))
	if run_state.is_terminal():
		result["state"] = GameModule.RESULT_ENDED
	return result


# Safely duplicates array content.
# Normalizes a variant array into string ids.
static func _readonly_array(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []


static func _readonly_dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


static func _single_or_array_strings(value: Variant) -> Array:
	if typeof(value) == TYPE_ARRAY:
		return JsonCoerceScript._raw_string_array(value)
	var text := str(value).strip_edges()
	return [] if text.is_empty() else [text]


# Safely duplicates dictionary content.
