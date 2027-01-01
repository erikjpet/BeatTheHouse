extends RefCounted

const ScenarioSemanticViewModelScript := preload("res://scripts/ui/rooms/scenario_semantic_view_model.gd")

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func activate_record_command(action: Dictionary, command_id: String, record: Dictionary = {}) -> bool:
	return activate_scenario_action(
		str(action.get("scenario_owner_namespace", record.get("scenario_owner_namespace", record.get("owner_namespace", "scenario")))),
		str(action.get("scenario_stable_object_id", record.get("scenario_stable_object_id", record.get("stable_object_id", "")))),
		command_id,
		str(action.get("scenario_idempotency_key", "")),
		str(action.get("action_origin_owner_namespace", record.get("scenario_owner_namespace", ""))),
		str(action.get("action_origin_stable_object_id", record.get("scenario_stable_object_id", ""))),
		str(action.get("action_origin_receipt_key", "")),
		str(action.get("action_origin_boundary_id", "")),
		str(action.get("action_origin_fingerprint", ""))
	)


func activate_scenario_action_token(token: String) -> bool:
	var descriptor := ScenarioSemanticViewModelScript.action_descriptor_for_token(app._interactable_object_view_list(), token)
	if not descriptor.is_empty():
		if descriptor.has("sequence_action"):
			return activate_scenario_sequence_action(descriptor.sequence_record, descriptor.sequence_action)
		return activate_scenario_action(
			str(descriptor.get("owner_namespace", "scenario")),
			str(descriptor.get("stable_object_id", "")),
			str(descriptor.get("command_id", "")),
			str(descriptor.get("idempotency_key", "")),
			str(descriptor.get("action_origin_owner_namespace", "")),
			str(descriptor.get("action_origin_stable_object_id", "")),
			str(descriptor.get("action_origin_receipt_key", "")),
			str(descriptor.get("action_origin_boundary_id", "")),
			str(descriptor.get("action_origin_fingerprint", ""))
		)
	app._show_message("That room action is no longer available.")
	app._refresh()
	return false


func activate_scenario_action(owner_namespace: String, stable_object_id: String, command_id: String, authored_idempotency_key: String = "", action_origin_owner_namespace: String = "", action_origin_stable_object_id: String = "", action_origin_receipt_key: String = "", action_origin_boundary_id: String = "", action_origin_fingerprint: String = "") -> bool:
	if app.run_state == null or stable_object_id.strip_edges().is_empty() or command_id.strip_edges().is_empty():
		return false
	var projection := app.run_state.scenario_sequence_projection()
	var idempotency_key := authored_idempotency_key.strip_edges()
	if idempotency_key.is_empty():
		idempotency_key = "ui:%d:%s:%s:%s" % [maxi(0, int(projection.get("boundary_serial", 0))), owner_namespace, stable_object_id, command_id]
	var result := app.run_state.scenario_sequence_command(command_id, idempotency_key, {}, owner_namespace, stable_object_id, _scenario_host_interaction_availability(), action_origin_owner_namespace, action_origin_stable_object_id, action_origin_receipt_key, action_origin_boundary_id, action_origin_fingerprint)
	if not bool(result.get("ok", false)):
		var errors := FoundationMain.JsonCoerceScript._copy_array(result.get("errors", []))
		app._show_message(str(errors[0]) if not errors.is_empty() else "That room action could not be completed.")
		app._refresh()
		return false
	var cost := maxi(0, int(result.get("cost", 0)))
	if not bool(result.get("replayed", false)):
		app.run_state.advance_environment_turns(1)
	_consume_scenario_event_requests()
	var transition_message := consume_scenario_transitions()
	projection = app.run_state.scenario_sequence_projection()
	var message := transition_message
	if message.is_empty():
		message = str(projection.get("last_feedback", "Room state updated."))
	if cost > 0:
		message = "%s Paid $%d." % [message, cost]
	app.room_catalog.clear_interaction_focus()
	app._clear_recent_result_feedback()
	app._show_environment_action_acknowledgement(message)
	_record_scenario_action_feedback(result, message)
	app.autosaves.save_run("Room sequence saved.")
	app._refresh()
	return true


func activate_scenario_sequence_action(object_data: Dictionary, action: Dictionary) -> bool:
	if app.run_state == null:
		return false
	if app.scene_overlays.guard_player_input_route():
		return false
	if app.scenario_sequence_action_pending:
		return false
	var action_id := str(action.get("id", ""))
	if action_id.is_empty():
		return false
	var world_owner_token := str(action.get("world_sequence_owner_token", object_data.get("world_sequence_owner_token", "")))
	if not world_owner_token.is_empty():
		return activate_world_sequence_action(world_owner_token, object_data, action)
	app.scenario_sequence_action_pending = true
	app.call_deferred("_finish_deferred_scenario_sequence_action", object_data.duplicate(true), action.duplicate(true))
	return true


func execute_scenario_sequence_action(object_data: Dictionary, action: Dictionary) -> bool:
	if app.run_state == null:
		return false
	var action_id := str(action.get("id", ""))
	if action_id.is_empty():
		return false
	var stored: Variant = app.run_state.current_environment.get("scenario_sequence_state")
	var sequence_state: Dictionary = stored if stored is Dictionary else {}
	var previous_phase := str(sequence_state.get("phase_id", ""))
	var previous_status := str(sequence_state.get("status", ""))
	var receipts: Variant = sequence_state.get("command_receipts")
	var receipt_ordinal: int = receipts.size() if receipts is Array else 0
	var visit_id := str(app.run_state.current_environment.get("environment_visit_id", "visit"))
	var receipt_id := "scenario:%s:%s:%s:%d" % [visit_id, str(object_data.get("object_id", "interaction")), action_id, receipt_ordinal]
	var host_availability := _scenario_host_interaction_availability()
	var result := app.run_state.scenario_sequence_command(
		action_id,
		receipt_id,
		{},
		str(action.get("attached_owner_namespace", object_data.get("owner_namespace", ""))),
		str(action.get("attached_stable_object_id", object_data.get("stable_object_id", ""))),
		host_availability,
		str(action.get("action_origin_owner_namespace", object_data.get("owner_namespace", ""))),
		str(action.get("action_origin_stable_object_id", object_data.get("stable_object_id", ""))),
		str(action.get("action_origin_receipt_key", "")),
		str(action.get("action_origin_boundary_id", "")),
		str(action.get("action_origin_fingerprint", ""))
	)
	if not bool(result.get("ok", false)):
		var errors := FoundationMain.JsonCoerceScript._copy_array(result.get("errors", []))
		app._show_message(str(errors[0]) if not errors.is_empty() else "That room action is no longer available.")
		app._refresh()
		return false
	var next_sequence_state: Dictionary = app.run_state.current_environment.get("scenario_sequence_state", {})
	if str(next_sequence_state.get("phase_id", "")) != previous_phase \
			or str(next_sequence_state.get("status", "")) != previous_status:
		app.room_catalog.clear_interaction_focus(false, false)
		if app.environment_canvas != null:
			app.environment_canvas.set_selected_object("")
	var accepted_acknowledgement: String = app.EnvironmentInteractionViewModelScript.accepted_scenario_action_acknowledgement(object_data, action)
	app._clear_recent_result_feedback()
	app._show_environment_action_acknowledgement(accepted_acknowledgement)
	_record_scenario_action_feedback(result, accepted_acknowledgement)
	app.call_deferred("_finish_scenario_sequence_action", accepted_acknowledgement)
	return true


func _record_scenario_action_feedback(command_result: Dictionary, message: String) -> bool:
	if app.run_state == null or message.strip_edges().is_empty():
		return false
	if typeof(command_result.get("ok")) != TYPE_BOOL or not bool(command_result.ok):
		return false
	if typeof(command_result.get("replayed", false)) != TYPE_BOOL or bool(command_result.get("replayed", false)):
		return false
	var receipt_value: Variant = command_result.get("result_receipt")
	if typeof(receipt_value) != TYPE_DICTIONARY:
		return false
	var receipt: Dictionary = receipt_value
	if typeof(receipt.get("replayed", false)) != TYPE_BOOL or bool(receipt.get("replayed", false)):
		return false
	for key in ["receipt_id", "command_id", "scenario_id", "node_id"]:
		if typeof(receipt.get(key)) != TYPE_STRING or str(receipt.get(key)).strip_edges().is_empty():
			return false
	var visit_value: Variant = app.run_state.current_environment.get("environment_visit_id")
	if typeof(visit_value) != TYPE_STRING or str(visit_value).strip_edges().is_empty():
		return false
	var visit_id := str(visit_value)
	var feedback_id := JSON.stringify([receipt.scenario_id, receipt.node_id, visit_id, receipt.command_id, receipt.receipt_id])
	for value in app.run_state.story_log:
		if typeof(value) == TYPE_DICTIONARY and str(value.get("type", "")) == "scenario_action_feedback" and str(value.get("feedback_id", "")) == feedback_id:
			return false
	app.run_state.log_story({
		"type": "scenario_action_feedback",
		"feedback_schema": "bth.scenario_action_feedback/v1",
		"feedback_id": feedback_id,
		"scenario_id": str(receipt.scenario_id),
		"node_id": str(receipt.node_id),
		"environment_visit_id": visit_id,
		"command_id": str(receipt.command_id),
		"command_receipt_id": str(receipt.receipt_id),
		"message": message,
		"bankroll_delta": 0,
		"chips_delta": 0,
		"suspicion_delta": 0,
	})
	return true


func finish_scenario_sequence_action(fallback_feedback: String) -> void:
	var consequence_feedback := _consume_scenario_event_requests()
	var feedback := consume_scenario_transitions()
	if feedback.is_empty():
		feedback = consequence_feedback if not consequence_feedback.is_empty() else fallback_feedback
	elif not consequence_feedback.is_empty():
		feedback = "%s %s" % [consequence_feedback, feedback]
	if not feedback.is_empty():
		app._show_message(feedback)
	app.autosaves.save_run("Scenario progress saved.")
	app._refresh()


func activate_world_sequence_action(owner_token: String, object_data: Dictionary, action: Dictionary) -> bool:
	var action_id := str(action.get("id", "")).strip_edges()
	var projection := app.run_state.world_sequence_projection(owner_token)
	if action_id.is_empty() or projection.is_empty(): return false
	var command_stable_id := str(action.get("attached_stable_object_id", object_data.get("stable_object_id", "")))
	var idempotency_key := "ui:%d:%s:%s:%s" % [maxi(0, int(projection.get("boundary_serial", 0))), owner_token, command_stable_id, action_id]
	var result := app.run_state.world_sequence_command(FunctionOptions.world_sequence_command(owner_token, action_id, idempotency_key, {
		"payload": {},
		"owner_namespace": str(action.get("attached_owner_namespace", object_data.get("owner_namespace", ""))),
		"stable_object_id": command_stable_id,
		"host_interaction_availability": _scenario_host_interaction_availability(),
		"action_origin_owner_namespace": str(action.get("action_origin_owner_namespace", object_data.get("owner_namespace", ""))),
		"action_origin_stable_object_id": str(action.get("action_origin_stable_object_id", object_data.get("stable_object_id", ""))),
		"action_origin_receipt_key": str(action.get("action_origin_receipt_key", "")),
		"action_origin_boundary_id": str(action.get("action_origin_boundary_id", "")),
		"action_origin_fingerprint": str(action.get("action_origin_fingerprint", "")),
	}))
	if not bool(result.get("ok", false)):
		var errors := FoundationMain.JsonCoerceScript._copy_array(result.get("errors", []))
		app._show_message(str(errors[0]) if not errors.is_empty() else "That Crew action is no longer available.")
		app._refresh()
		return false
	if FoundationMain.JsonCoerceScript._copy_array(result.get("outcomes", [])).has("delivered"):
		var committed := app.run_state.world_sequence_commit_delivery_outcome(owner_token, app.run_state.current_world_node_id())
		if not bool(committed.get("ok", false)):
			var commit_errors := FoundationMain.JsonCoerceScript._copy_array(committed.get("errors", []))
			app._show_message(str(commit_errors[0]) if not commit_errors.is_empty() else "That delivery outcome could not be committed safely.")
			app._refresh()
			return false
	var outcome_result := _consume_world_sequence_outcomes(owner_token)
	if not bool(outcome_result.get("ok", false)):
		var outcome_errors := FoundationMain.JsonCoerceScript._copy_array(outcome_result.get("errors", []))
		app._show_message(str(outcome_errors[0]) if not outcome_errors.is_empty() else "That outcome could not be applied safely.")
		app._refresh()
		return false
	var message := str(outcome_result.get("message", FoundationMain.JsonCoerceScript._copy_dict(result.get("state", {})).get("last_feedback", "Room state updated.")))
	app.room_catalog.clear_interaction_focus()
	app._clear_recent_result_feedback()
	app._show_environment_action_acknowledgement(message)
	app.autosaves.save_run("Crew sequence saved.")
	app._refresh()
	return true


func _consume_world_sequence_outcomes(owner_token: String) -> Dictionary:
	for outcome_value in app.run_state.world_sequence_pending_outcomes(owner_token):
		var outcome := FoundationMain.JsonCoerceScript._copy_dict(outcome_value)
		var channel_id := str(outcome.get("channel_id", ""))
		var receipt_id := str(outcome.get("receipt_id", ""))
		match channel_id:
			"delivery_handoff": pass
			_: return {"ok": false, "errors": ["World sequence outcome channel is not registered in the UI: %s" % channel_id]}
		var consumed := app.run_state.world_sequence_consume_delivery_outcome(owner_token, receipt_id, app.run_state.current_world_node_id())
		if not bool(consumed.get("ok", false)): return consumed
		var message := str(consumed.get("message", ""))
		_record_world_sequence_outcome_feedback(owner_token, receipt_id, message)
		return {"ok": true, "message": message, "errors": []}
	return {"ok": true, "inactive": true, "errors": []}


func _record_world_sequence_outcome_feedback(owner_token: String, receipt_id: String, message: String) -> bool:
	if app.run_state == null or owner_token.is_empty() or receipt_id.is_empty() or message.strip_edges().is_empty():
		return false
	var feedback_id := "%s|%s" % [owner_token, receipt_id]
	for value in app.run_state.story_log:
		if typeof(value) == TYPE_DICTIONARY and str(value.get("type", "")) == "world_sequence_feedback" and str(value.get("feedback_id", "")) == feedback_id:
			return false
	app.run_state.log_story({
		"type": "world_sequence_feedback",
		"feedback_schema": "bth.world_sequence_feedback/v1",
		"feedback_id": feedback_id,
		"channel_id": "delivery_handoff",
		"owner_token": owner_token,
		"outcome_receipt_id": receipt_id,
		"message": message,
		"bankroll_delta": 0,
		"suspicion_delta": 0,
	})
	return true


func resume_pending_world_sequence_outcomes() -> Dictionary:
	var resumed := false
	var materialized := app.run_state.world_sequence_resume_delivery_checkpoint()
	if not bool(materialized.get("ok", false)): return materialized
	if not bool(materialized.get("inactive", false)): resumed = true
	for token_value in app.run_state.world_sequence_pending_owner_tokens():
		var result := _consume_world_sequence_outcomes(str(token_value))
		if not bool(result.get("ok", false)): return result
		if not bool(result.get("inactive", false)): resumed = true
	return {"ok": true, "inactive": not resumed, "errors": []}


func _scenario_host_interaction_availability() -> Dictionary:
	var availability: Dictionary = {}
	var records := app.interactable_object_view_cache if app.interactable_object_view_cache_valid else app._interactable_object_view_list()
	for record in records:
		if record is not Dictionary:
			continue
		var owner := str(record.get("owner_namespace", "")).strip_edges()
		var stable_id := str(record.get("stable_object_id", "")).strip_edges()
		if owner.is_empty() or stable_id.is_empty():
			continue
		availability["%s::%s" % [owner, stable_id]] = bool(record.get("enabled", true)) and bool(record.get("interactive", true))
		var actions: Variant = record.get("scenario_sequence_actions")
		if actions is not Array:
			continue
		for action in actions:
			if action is not Dictionary:
				continue
			var attached_owner := str(action.get("attached_owner_namespace", "")).strip_edges()
			var attached_stable_id := str(action.get("attached_stable_object_id", "")).strip_edges()
			if not attached_owner.is_empty() and not attached_stable_id.is_empty():
				availability["%s::%s" % [attached_owner, attached_stable_id]] = bool(action.get("enabled", true))
	return availability


func _scenario_delivery_pending(transitions: bool) -> bool:
	if app.run_state == null \
		or not bool(app.run_state.current_environment.get("scenario_semantic_ready", false)) \
		or bool(app.run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)) \
		or not app.run_state.scenario_sequence_present():
		return false
	var definition := RunState.ScenarioSession.sequence_definition_readonly(app.run_state)
	return RunState.ScenarioEngineScript.sequence_delivery_pending(app.run_state.current_environment, definition, transitions)


func consume_scenario_transitions() -> String:
	if not _scenario_delivery_pending(true):
		return ""
	var reduced_motion := app._reduce_motion_enabled()
	var drained := app.run_state.scenario_drain_transitions(reduced_motion)
	if not bool(drained.get("ok", false)):
		return ""
	var messages: Array[String] = []
	for transition_value in FoundationMain.JsonCoerceScript._copy_array(drained.get("transitions", [])):
		var transition := FoundationMain.JsonCoerceScript._copy_dict(transition_value)
		var cue_id := str(transition.get("cue_id", "")).strip_edges()
		if not cue_id.is_empty():
			if str(transition.get("op", "")) == "music":
				app.game_audio.on_game_surface_music_cue(cue_id, {"source": "scenario", "transition": transition})
			else:
				app.game_audio.play_environment_cue(cue_id, -1.0, "scenario_transition", transition)
		var message := _transition_message(transition, drained.get("projection", {}), reduced_motion)
		if not message.is_empty() and not messages.has(message):
			messages.append(message)
	return " ".join(messages)


func _transition_message(transition: Dictionary, projection: Dictionary, reduced_motion: bool) -> String:
	var message := str(transition.get("message", "")).strip_edges()
	if transition.get("op") != "stage" or projection.get("phase_id") != "arrival":
		return message
	# These opening stages describe the first task as already done. Use
	# the current briefing without changing the stage or its saved receipt.
	var venue := str(app.run_state.current_environment.get("archetype_id", ""))
	if venue in ["small_underground_casino", "kitty_cat_lounge"] \
			or projection.get("scenario_id") in ["bar_darts_league_night", "jazz_club_union_trouble"] \
			or (reduced_motion and venue in ["bar", "jazz_club", "delta_queen", "grand_casino"]):
		return str(projection.get("last_feedback", message)).strip_edges()
	return message


func _consume_scenario_event_requests() -> String:
	if not _scenario_delivery_pending(false):
		return ""
	var drained := app.run_state.scenario_drain_event_requests()
	if not bool(drained.get("ok", false)):
		return ""
	var messages: Array[String] = []
	for request_value in FoundationMain.JsonCoerceScript._copy_array(drained.get("requests", [])):
		var request := FoundationMain.JsonCoerceScript._copy_dict(request_value)
		var kind := str(request.get("kind", "event"))
		var message := str(request.get("message", "")).strip_edges()
		if kind == "item":
			var item_id := str(request.get("item_id", "")).strip_edges()
			if app.library != null and not app.library.item(item_id).is_empty():
				var luck_delta := app.run_state.scene_item_acquisition_luck(item_id)
				RunState.ItemGrants.grant(app.run_state, item_id, "gift")
				app.run_state.change_baseline_luck(luck_delta)
				if not message.is_empty(): messages.append(message)
			continue
		if kind == "cash":
			var amount := clampi(int(request.get("amount", 0)), 0, 100)
			if amount > 0:
				app.run_state.change_bankroll(amount)
				if not message.is_empty(): messages.append(message)
			continue
		var event_id := str(request.get("event_id", "")).strip_edges()
		if not event_id.is_empty():
			app.events.activate_event_object(event_id)
	return " ".join(messages)
