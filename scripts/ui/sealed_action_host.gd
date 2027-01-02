class_name SealedActionHost
extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const PlayerTextScript := preload("res://scripts/ui/player_text.gd")
const GameRitualRuntimeScript := preload("res://scripts/core/game_ritual_runtime.gd")

var _foundation: Object


func _init(foundation: Object) -> void:
	_foundation = foundation


func surface_intent(surface_action: String, index: int, confirm_requested: bool = false, surface_time_msec: int = -1) -> Dictionary:
	if _foundation == null:
		return {"ok": false, "error_code": "missing_host", "message": "Sealed action host is unavailable."}
	return surface_intent_in_steps.call(surface_action, index, confirm_requested, surface_time_msec, Signal())


func _sealed_action_host_table_binding(environment: Dictionary = {}) -> String:
	var source = environment if not environment.is_empty() else (_foundation.run_state.current_environment if _foundation.run_state != null else {})
	var state_key := _sealed_action_host_state_key()
	return RunState.action_authority_table_binding(state_key, source)


func _sealed_action_host_state_key() -> String:
	if _foundation.current_game == null:
		return ""
	var game_id = _foundation.current_game.get_id()
	var state_key = _foundation.current_game_state_key.strip_edges()
	if state_key.is_empty():
		state_key = _foundation.current_game.transient_state_key_context().strip_edges()
	if state_key == game_id or state_key.begins_with("%s:" % game_id):
		return state_key
	return game_id


func _sealed_action_host_ledger(candidate: RunState, create: bool = true, reconcile_checkpoint: bool = true) -> Dictionary:
	if candidate == null or not _foundation._current_game_uses_action_authority():
		return {}
	var environment := candidate.current_environment
	var table: Dictionary = _foundation.current_game.call("_table_state", candidate, environment) if create else _foundation.current_game.call("_table_state_preview", candidate, environment)
	var binding := _sealed_action_host_table_binding(environment)
	var expected_checkpoint := candidate.action_authority_checkpoint_fingerprint() if reconcile_checkpoint else ""
	var persisted_ledger: Variant = table.get(_foundation.ActionAuthorityScript.LEDGER_KEY, {})
	var validated: Dictionary = _foundation.ActionAuthorityScript.validate_persisted_ledger_cow(persisted_ledger, binding, expected_checkpoint)
	if not validated.is_empty() or not create:
		return validated
	if reconcile_checkpoint:
		var prior: Dictionary = _foundation.ActionAuthorityScript.validate_persisted_ledger_cow(persisted_ledger, binding)
		if not prior.is_empty() and (prior.get("pending_delivery", {}) as Dictionary).is_empty():
			var rebased: Dictionary = _foundation.ActionAuthorityScript.default_ledger(binding, expected_checkpoint)
			rebased["session"] = (prior.get("session", {}) as Dictionary).duplicate(true)
			rebased["next_request_ordinal"] = maxi(1, int(prior.get("next_request_ordinal", 1)))
			rebased["boundary_ordinal"] = maxi(0, int(prior.get("boundary_ordinal", 0)))
			return rebased
	return _foundation.ActionAuthorityScript.default_ledger(binding, candidate.action_authority_checkpoint_fingerprint())


func _sealed_action_host_store_ledger(candidate: RunState, ledger: Dictionary) -> void:
	var environment := candidate.current_environment
	var table: Dictionary = _foundation.current_game.call("_table_state", candidate, environment)
	table[_foundation.ActionAuthorityScript.LEDGER_KEY] = ledger.duplicate(false)
	table.erase(_foundation.ActionAuthorityScript.PENDING_APPLY_RECEIPT_KEY)
	if _foundation.current_game.has_method("_publish_owned_sealed_action_table"):
		_foundation.current_game.call("_publish_owned_sealed_action_table", environment, table)
		return
	_foundation.current_game.call("_update_environment_table", environment, table)


func _sealed_action_host_compact_evidence_method() -> StringName:
	var method := StringName(_foundation.action_authority_contract.get("compact_authority_evidence_method", &""))
	if _foundation.current_game == null or method.is_empty() or not _foundation.current_game.has_method(method):
		return &""
	return method


func _sealed_action_host_compact_evidence_allowed(candidate: RunState, action_id: String, stake: int, session: Dictionary) -> bool:
	if candidate == null or _sealed_action_host_compact_evidence_method().is_empty():
		return false
	var predicate := StringName(_foundation.action_authority_contract.get("compact_authority_evidence_predicate_method", &""))
	return predicate.is_empty() or (_foundation.current_game.has_method(predicate) and bool(_foundation.current_game.call(predicate, candidate, action_id, stake, session)))


func _sealed_action_host_compact_evidence(candidate: RunState, action_id: String, stake: int, session: Dictionary) -> Dictionary:
	var method := _sealed_action_host_compact_evidence_method()
	if candidate == null or method.is_empty() or not _sealed_action_host_compact_evidence_allowed(candidate, action_id, stake, session):
		return {}
	var value: Variant = _foundation.current_game.call(method, candidate, action_id, stake, session)
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


func _sealed_action_host_trusted_context(candidate: RunState, stake: int, action_id: String = "", legacy_crew_context: bool = false) -> Dictionary:
	var environment := candidate.current_environment
	var canonical_run_fingerprint := ""
	var compact_evidence: Dictionary = {}
	if action_id.begins_with("crew_play:"):
		if not legacy_crew_context:
			compact_evidence = _sealed_action_host_compact_evidence(candidate, action_id, stake, {})
	elif _sealed_action_host_compact_evidence_allowed(candidate, action_id, stake, {}):
		var evidence_method := _sealed_action_host_compact_evidence_method()
		var evidence_value: Variant = _foundation.current_game.call(evidence_method, candidate, "", stake, {})
		if typeof(evidence_value) == TYPE_DICTIONARY:
			compact_evidence = evidence_value as Dictionary
	if not compact_evidence.is_empty():
		canonical_run_fingerprint = _sealed_action_host_evidence_fingerprint(compact_evidence, candidate)
	else:
		var snapshot := candidate.to_save_snapshot(false)
		snapshot.erase("music_tempo_state")
		snapshot.erase("music_choreography_state")
		# Keep per-run Crew authority private.
		var crew_state: Dictionary = (snapshot.get("crew_state", {}) as Dictionary).duplicate(false) if typeof(snapshot.get("crew_state", {})) == TYPE_DICTIONARY else {}
		crew_state.erase("a")
		crew_state.erase("z")
		snapshot["crew_state"] = crew_state
		var snapshot_environment: Dictionary = (snapshot.get("current_environment", {}) as Dictionary).duplicate(false)
		snapshot_environment.erase("environment_runtime_revision")
		var game_states: Dictionary = (snapshot_environment.get("game_states", {}) as Dictionary).duplicate(false)
		var state_key := _sealed_action_host_state_key()
		if typeof(game_states.get(state_key, null)) == TYPE_DICTIONARY:
			var table: Dictionary = (game_states.get(state_key, {}) as Dictionary).duplicate(false)
			table.erase(_foundation.ActionAuthorityScript.LEDGER_KEY)
			table.erase(_foundation.ActionAuthorityScript.PENDING_APPLY_RECEIPT_KEY)
			game_states[state_key] = table
			snapshot_environment["game_states"] = game_states
			snapshot["current_environment"] = snapshot_environment
		canonical_run_fingerprint = GameRitualRuntimeScript.canonical_fingerprint(snapshot)
	return {
		"table_binding": _sealed_action_host_table_binding(environment),
		"environment_id": str(environment.get("id", "")),
		"environment_archetype_id": str(environment.get("archetype_id", "")),
		"stake": maxi(0, stake),
		"canonical_run_fingerprint": canonical_run_fingerprint,
		"account_rng_checkpoint_fingerprint": candidate.action_authority_checkpoint_fingerprint(),
	}


func _sealed_action_host_evidence_fingerprint(evidence: Dictionary, candidate: RunState) -> String:
	var predicate := StringName(_foundation.action_authority_contract.get("compact_authority_native_json_predicate_method", &""))
	var native_json: bool = not predicate.is_empty() and _foundation.current_game.has_method(predicate) \
		and bool(_foundation.current_game.call(predicate, candidate))
	# Each hand or spin changes the table and account. Keep the delivery
	# fingerprint without retaining the full record and its encoded text.
	if native_json or evidence.get("game_id") in ["slot", "video_poker"]:
		return GameRitualRuntimeScript.canonical_fingerprint_uncached(evidence)
	return GameRitualRuntimeScript.canonical_fingerprint(evidence)


func _sealed_action_host_transient_run_snapshot(candidate: RunState) -> Dictionary:
	var snapshot := candidate.to_save_snapshot()
	if _foundation.current_game == null:
		return snapshot
	var environment: Dictionary = (snapshot.get("current_environment", {}) as Dictionary).duplicate(false) if typeof(snapshot.get("current_environment", {})) == TYPE_DICTIONARY else {}
	environment["active_game_id"] = _foundation.current_game.get_id()
	snapshot["current_environment"] = environment
	return snapshot


func _sealed_action_host_detached() -> RunState:
	if _foundation.run_state == null:
		return null
	var candidate = _foundation.run_state.detached_host_action_candidate(_sealed_action_host_state_key())
	if candidate == null or not candidate.scenario_sequence_present() or candidate._scenario_semantic_ready():
		return candidate
	var finalized = candidate.scenario_finalize_installed_environment(
		_foundation.library,
		JsonCoerceScript._copy_dict(candidate.current_environment.get("scenario_layout_context", {}))
	)
	return candidate if bool(finalized.get("ok", false)) else null


func _sealed_action_host_can_commit_in_place(action_id: String = "") -> bool:
	if _foundation.run_state == null \
			or not bool(_foundation.action_authority_contract.get("in_place_nonrejecting_commit", false)) \
			or not _foundation.run_state.host_action_in_place_commit_safe():
		return false
	var host_script: Script = _foundation.get_script()
	if host_script == null or host_script.resource_path != "res://scripts/ui/foundation_main.gd":
		return false
	var predicate := StringName(_foundation.action_authority_contract.get("in_place_nonrejecting_commit_predicate_method", &""))
	return predicate.is_empty() or (_foundation.current_game != null \
			and _foundation.current_game.has_method(predicate) \
			and bool(_foundation.current_game.call(predicate, action_id, _foundation.run_state, _foundation.run_state.current_environment)))


func _sealed_action_host_transaction_candidate(action_id: String = "", slot_control_only := false) -> RunState:
	if slot_control_only:
		var run: RunState = _foundation.run_state
		var key := _ready_slot_key(run)
		if not key.is_empty() and run.get_script() == RunState \
				and _foundation.current_game.get_script().resource_path == GameModuleRegistry.SLOT_MODULE_PATH:
			# Press already prepared the room. Movement writes the private
			# machine session only. Release still starts a full transaction.
			if action_id == "slot_handle_pull_gesture":
				var drag := run.detached_host_resolution_candidate(key)
				# Setting current_environment cleared the unchanged room publication.
				drag._room_presentation_publication = run._room_presentation_publication
				return drag
			return RunState.TurnTransaction.detached_host_action_candidate(run, key, true)
	return _foundation.run_state if _sealed_action_host_can_commit_in_place(action_id) else _sealed_action_host_detached()


func _sealed_action_host_delivery_stake(command: Dictionary, session: Dictionary) -> int:
	if command.has("set_stake"):
		return maxi(0, int(command.get("set_stake", 0)))
	if session.has("locked_stake"):
		var locked_stake := maxi(0, int(session.get("locked_stake", 0)))
		if locked_stake > 0:
			return locked_stake
	if session.has("selected_stake"):
		var selected_stake := maxi(0, int(session.get("selected_stake", 0)))
		if selected_stake > 0:
			return selected_stake
	# Before dealing, use the selected stake.
	return maxi(0, int(_foundation._current_selected_stake()))


func _sealed_action_host_in_place_session_intent_allowed(surface_action: String) -> bool:
	if _foundation.run_state == null or _foundation.run_state.is_terminal() or surface_action.is_empty():
		return false
	var intents_value: Variant = _foundation.action_authority_contract.get("in_place_session_intents", [])
	if typeof(intents_value) != TYPE_ARRAY or not (intents_value as Array).has(surface_action):
		return false
	var predicate := StringName(_foundation.action_authority_contract.get("in_place_session_intent_predicate_method", &""))
	return predicate.is_empty() or (_foundation.current_game.has_method(predicate) and bool(_foundation.current_game.call(predicate, surface_action, _foundation.run_state, _foundation.run_state.current_environment)))


func _sealed_action_host_in_place_ledger() -> Dictionary:
	if _foundation.run_state == null or _foundation.current_game == null:
		return {}
	var states_value: Variant = _foundation.run_state.current_environment.get("game_states", {})
	if typeof(states_value) != TYPE_DICTIONARY:
		return {}
	var table_value: Variant = (states_value as Dictionary).get(_sealed_action_host_state_key(), {})
	if typeof(table_value) != TYPE_DICTIONARY:
		return {}
	return _foundation.ActionAuthorityScript.validate_persisted_ledger_cow(
		(table_value as Dictionary).get(_foundation.ActionAuthorityScript.LEDGER_KEY, {}),
		_sealed_action_host_table_binding(_foundation.run_state.current_environment),
		_foundation.run_state.action_authority_checkpoint_fingerprint()
	)


func _sealed_action_host_store_in_place_ledger(ledger: Dictionary) -> bool:
	if _foundation.run_state == null or _foundation.current_game == null or ledger.is_empty():
		return false
	var states_value: Variant = _foundation.run_state.current_environment.get("game_states", {})
	if typeof(states_value) != TYPE_DICTIONARY:
		return false
	var states := states_value as Dictionary
	var state_key := _sealed_action_host_state_key()
	var table_value: Variant = states.get(state_key, {})
	if typeof(table_value) != TYPE_DICTIONARY:
		return false
	var table := table_value as Dictionary
	table[_foundation.ActionAuthorityScript.LEDGER_KEY] = ledger.duplicate(false)
	table.erase(_foundation.ActionAuthorityScript.PENDING_APPLY_RECEIPT_KEY)
	return true


func _sealed_action_host_in_place_session_intent(surface_action: String, index: int, confirm_requested: bool, surface_time_msec: int) -> Dictionary:
	var method := StringName(_foundation.action_authority_contract.get("in_place_session_intent_method", &""))
	if method.is_empty() or _foundation.current_game == null or not _foundation.current_game.has_method(method):
		return _sealed_action_host_rejection("invalid_intent", "Session-only Blackjack input has no sealed handler.")
	var ledger := _sealed_action_host_in_place_ledger()
	if ledger.is_empty():
		ledger = _sealed_action_host_ledger(_foundation.run_state, true)
		if ledger.is_empty():
			return _sealed_action_host_rejection("internal_fail_closed", "The live table session could not be initialized.")
		_sealed_action_host_store_ledger(_foundation.run_state, ledger)
	if not (ledger.get("pending_delivery", {}) as Dictionary).is_empty():
		if _sealed_action_host_automatic_pending_recovery_enabled():
			return {"_sealed_action_host_requires_transaction": true}
		return _sealed_action_host_rejection("pending_delivery", "Retry or cancel the pending Blackjack action before changing the table.")
	var session: Dictionary = (ledger.get("session", {}) as Dictionary).duplicate(true)
	if surface_time_msec >= 0:
		session = _foundation._apply_game_surface_time_fields(session, surface_time_msec)
	var command_value: Variant = _foundation.current_game.call(method, surface_action, index, confirm_requested, session, _foundation.run_state, _foundation.run_state.current_environment)
	if typeof(command_value) != TYPE_DICTIONARY:
		return _sealed_action_host_rejection("invalid_intent", "Session-only Blackjack input returned an invalid command.")
	var command := command_value as Dictionary
	if bool(command.get("direct_resolve", false)) or bool(command.get("resolve", false)):
		return {"_sealed_action_host_requires_transaction": true}
	if bool(command.get("handled", false)):
		var next_session: Dictionary = command.get("ui_state", session) if typeof(command.get("ui_state", session)) == TYPE_DICTIONARY else session
		ledger = _foundation.ActionAuthorityScript.stage_session_cow(ledger, next_session)
		if not _sealed_action_host_store_in_place_ledger(ledger):
			return _sealed_action_host_rejection("internal_fail_closed", "The live Blackjack session could not be staged.")
		if not command.has("surface_state_patch"):
			var patch_method := StringName(_foundation.action_authority_contract.get("in_place_session_surface_patch_method", &""))
			if not patch_method.is_empty() and _foundation.current_game.has_method(patch_method):
				var patch_session := next_session
				if _foundation.current_game.get_id() == "blackjack":
					patch_session = next_session.duplicate(false)
					patch_session["reduce_motion"] = _foundation._reduce_motion_enabled()
				var patch_value: Variant = _foundation.current_game.call(patch_method, patch_session, _foundation.run_state, _foundation.run_state.current_environment)
				if typeof(patch_value) == TYPE_DICTIONARY and not (patch_value as Dictionary).is_empty():
					command["surface_state_patch"] = patch_value
		# The ledger owns a detached session.
		command["surface_transient"] = true
	return command


func _sealed_action_host_restored_candidate(snapshot: Dictionary, layout_context: Dictionary = {}, trusted_environment: Dictionary = {}) -> RunState:
	var candidate := RunState.new()
	candidate.from_dict(snapshot)
	if candidate.restore_trusted_scenario_semantics(trusted_environment):
		if _foundation.current_game != null:
			candidate.current_environment["active_game_id"] = _foundation.current_game.get_id()
		return candidate
	var finalized := candidate.scenario_finalize_installed_environment(_foundation.library, layout_context)
	if not bool(finalized.get("ok", false)):
		return null
	if _foundation.current_game != null:
		candidate.current_environment["active_game_id"] = _foundation.current_game.get_id()
	return candidate


func _sealed_action_host_publish(candidate: RunState, action_id: String = "", staging_table_action := false) -> bool:
	if candidate == null or _foundation.run_state == null:
		return false
	if candidate == _foundation.run_state:
		return _sealed_action_host_can_commit_in_place(action_id)
	var run: RunState = _foundation.run_state
	if staging_table_action and candidate.get_script() == RunState:
		# Issuing a regular wager leaves the city and room scenario alone.
		# Borrow them only for this synchronous ledger update. Settlement
		# still publishes the full private candidate.
		var staged := RunState.TurnTransaction.environment_turn_publish_snapshot(candidate, run)
		staged["world_map"] = run.world_map
		var room := candidate.current_environment.duplicate(false)
		for key in ["layer_states", "scenario_semantic_inventory", "scenario_sequence_state",
				"scenario_sequence_projection", "scenario_render_snapshot", "scenario_layout_authority",
				"scenario_layout_base_records", "object_manifest", "layout"]:
			if room.has(key) and run.current_environment.has(key):
				room[key] = run.current_environment[key]
		staged["current_environment"] = room
		RunState.TurnTransaction.apply_environment_turn_snapshot(run, staged, true)
	elif not run.publish_host_action_candidate(candidate):
		return false
	_foundation._set_active_game_binding(_foundation.current_game.get_id() if _foundation.current_game != null else "")
	return true


func _sealed_action_host_automatic_pending_recovery_enabled() -> bool:
	return bool(_foundation.action_authority_contract.get("automatic_pending_recovery", false))


func _sealed_action_host_rollback_pending_candidate(candidate: RunState, ledger: Dictionary) -> Dictionary:
	var pending_value: Variant = ledger.get("pending_delivery", {})
	var pending: Dictionary = pending_value as Dictionary if typeof(pending_value) == TYPE_DICTIONARY else {}
	if pending.is_empty():
		return {"ok": true, "handled": false, "ledger": ledger}
	var rolled_back: Dictionary = _foundation.ActionAuthorityScript.cancel_delivery_cow(ledger, pending)
	if not bool(rolled_back.get("ok", false)):
		return rolled_back
	var restored_ledger: Dictionary = rolled_back.get("ledger", ledger)
	_sealed_action_host_store_ledger(candidate, restored_ledger)
	var recovery_method := StringName(_foundation.action_authority_contract.get("restore_recovery_session_method", &""))
	if not recovery_method.is_empty() and _foundation.current_game.has_method(recovery_method):
		_foundation.current_game.call(recovery_method, candidate, restored_ledger.get("session", {}))
	return {
		"ok": true,
		"handled": true,
		"ledger": restored_ledger,
		"ui_state": (restored_ledger.get("session", {}) as Dictionary).duplicate(true),
	}


func _sealed_action_host_rollback_pending_delivery() -> Dictionary:
	if not _sealed_action_host_automatic_pending_recovery_enabled() or _foundation.run_state == null:
		return {"ok": true, "handled": false}
	var candidate := _sealed_action_host_transaction_candidate()
	if candidate == null:
		return _sealed_action_host_rejection("internal_fail_closed", "The prior table state could not be restored.")
	var ledger := _sealed_action_host_ledger(candidate, true)
	if ledger.is_empty():
		return _sealed_action_host_rejection("internal_fail_closed", "The prior table state could not be read.")
	var recovery := _sealed_action_host_rollback_pending_candidate(candidate, ledger)
	if not bool(recovery.get("ok", false)):
		return _sealed_action_host_rejection(str(recovery.get("error_code", "receipt_content_conflict")), "The prior table state did not match the pending action.")
	if not bool(recovery.get("handled", false)):
		return {"ok": true, "handled": false}
	if not _sealed_action_host_publish(candidate):
		return _sealed_action_host_rejection("internal_fail_closed", "The prior table state could not be published.")
	return GameModule.surface_command({
		"ok": true,
		"handled": true,
		"ui_state": recovery.get("ui_state", {}),
	}, true)


func _sealed_action_host_rejection(error_code: String, message: String, request_key: String = "") -> Dictionary:
	var message_key := PlayerTextScript.sealed_action_message_key(error_code)
	var rejection := {
		"ok": false,
		"error_code": error_code,
		"message": PlayerTextScript.resolve(message_key),
		"message_key": message_key,
		"message_params": {},
		"diagnostic_detail": message,
		"request_key": request_key,
	}
	rejection[_foundation.ActionAuthorityScript.HOST_REQUEST_KEY] = request_key
	rejection[_foundation.ActionAuthorityScript.HOST_COMMITTED_KEY] = false
	return rejection


func _sealed_action_host_player_text_params() -> Dictionary:
	var provider_label := ""
	if _foundation != null and _foundation.current_game != null:
		provider_label = str(_foundation.current_game.get_display_name()).strip_edges()
	return {"provider_label": provider_label}


func surface_intent_in_steps(surface_action: String, index: int, confirm_requested: bool, surface_time_msec: int, step: Signal) -> Dictionary:
	if not _foundation._current_game_uses_action_authority() or _foundation.run_state == null or surface_action.is_empty():
		return _sealed_action_host_rejection("invalid_intent", "Blackjack action intent is unavailable.")
	if _sealed_action_host_in_place_session_intent_allowed(surface_action):
		var in_place_command := _sealed_action_host_in_place_session_intent(surface_action, index, confirm_requested, surface_time_msec)
		if not bool(in_place_command.get("_sealed_action_host_requires_transaction", false)):
			return in_place_command
	# These synchronous switches only edit the bound machine and its ledger.
	var slot_control_only := step.is_null() and surface_action in ["slot_bet", "slot_auto_toggle", "slot_fast_stop"]
	var candidate := _sealed_action_host_transaction_candidate(surface_action, slot_control_only)
	if candidate == null:
		return _sealed_action_host_rejection("internal_fail_closed", "Sealed table semantics could not be rebuilt.")
	var ledger := _sealed_action_host_ledger(candidate, true)
	_sealed_action_host_store_ledger(candidate, ledger)
	var pending: Dictionary = ledger.get("pending_delivery", {})
	if not pending.is_empty():
		# Live Retry owns the wager. Re-entry can still roll it back.
		var retry_surface_actions: Array = _foundation.action_authority_contract.get("retry_surface_actions", [])
		if retry_surface_actions.is_empty() and _sealed_action_host_automatic_pending_recovery_enabled():
			var recovery := _sealed_action_host_rollback_pending_candidate(candidate, ledger)
			if not bool(recovery.get("ok", false)):
				return _sealed_action_host_rejection(str(recovery.get("error_code", "receipt_content_conflict")), "The prior table state did not match the pending action.", str(pending.get("request_key", "")))
			ledger = recovery.get("ledger", ledger)
			pending = {}
		else:
			var cancel_surface_actions: Array = _foundation.action_authority_contract.get("cancel_surface_actions", [])
			if surface_action in retry_surface_actions:
				var retry_message_params := _sealed_action_host_player_text_params()
				return GameModule.surface_command({
					"handled": true,
					"action_id": str(pending.get("action_id", "")),
					"action_kind": "legal",
					"direct_resolve": true,
					"skip_stake_validation": true,
					"set_stake": int(pending.get("stake", 0)),
					"ui_state": (ledger.get("session", {}) as Dictionary).duplicate(true),
					"_sealed_action_host_delivery": pending.duplicate(true),
					"message": PlayerTextScript.resolve("sealed_action.retrying", retry_message_params),
					"message_key": "sealed_action.retrying",
					"message_params": retry_message_params,
				})
			if surface_action in cancel_surface_actions:
				var cancelled: Dictionary = _foundation.ActionAuthorityScript.cancel_delivery_cow(ledger, pending)
				if not bool(cancelled.get("ok", false)):
					return _sealed_action_host_rejection(str(cancelled.get("error_code", "receipt_content_conflict")), "Blackjack cancellation did not match the pending action.", str(pending.get("request_key", "")))
				var cancelled_ledger: Dictionary = cancelled.get("ledger", ledger)
				_sealed_action_host_store_ledger(candidate, cancelled_ledger)
				if not _sealed_action_host_publish(candidate, surface_action):
					return _sealed_action_host_rejection("internal_fail_closed", "Blackjack cancellation could not restore the pre-delivery session.", str(pending.get("request_key", "")))
				var cancel_message_params := _sealed_action_host_player_text_params()
				return GameModule.surface_command({
					"handled": true,
					"ui_state": (cancelled_ledger.get("session", {}) as Dictionary).duplicate(true),
					"message": PlayerTextScript.resolve("sealed_action.cancelled", cancel_message_params),
					"message_key": "sealed_action.cancelled",
					"message_params": cancel_message_params,
				})
			return _sealed_action_host_rejection("pending_delivery", "Retry or cancel the pending Blackjack action before changing the table.", str(pending.get("request_key", "")))
	if not step.is_null(): await step
	var recovery_session: Dictionary = ledger.get("session", {})
	var session := recovery_session.duplicate(true)
	if surface_time_msec >= 0:
		session = _foundation._apply_game_surface_time_fields(session, surface_time_msec)
	if _foundation.current_game.has_method("_has_dealt_hand") and not _foundation.current_game.call("_has_dealt_hand", session):
		var selected_stake: int = int(_foundation._current_selected_stake())
		if selected_stake > 0:
			session["selected_stake"] = selected_stake
	if surface_action == "slot_nudge" and _foundation.game_surface_canvas != null:
		# Seal the displayed spin and sample before the wager host does any work.
		var displayed: Dictionary = _foundation.game_surface_canvas.state
		session["nudge_spin"] = str(displayed.get("slot_animation_id", ""))
		session["nudge_ms"] = int(displayed.get("slot_spin_elapsed_msec", -1))
	ledger = _foundation.ActionAuthorityScript.stage_session_cow(ledger, session)
	_sealed_action_host_store_ledger(candidate, ledger)
	# A second press can finish the displayed spin without issuing a wager.
	# Keep the live animation sample out of the saved authority session.
	var input_state := session
	if surface_action in ["slot_spin", "slot_bonus_launch", "slot_fast_stop"] and _foundation.game_surface_canvas != null \
			and not _foundation.game_surface_canvas.surface_animation_active_id("slot_spin").is_empty():
		input_state = session.duplicate(false)
		input_state["surface_runtime_status"] = _foundation.game_surface_canvas.surface_realtime_ui_status()
	if not step.is_null(): await step
	var command: Dictionary = _foundation.current_game.surface_action_command(surface_action, index, confirm_requested, input_state, candidate, candidate.current_environment)
	command.erase("_sealed_action_host_prepared")
	if bool(command.get("handled", false)):
		var next_session: Dictionary = command.get("ui_state", session) if typeof(command.get("ui_state", session)) == TYPE_DICTIONARY else session
		ledger = _foundation.ActionAuthorityScript.stage_session_cow(ledger, next_session)
		if bool(command.get("direct_resolve", false)) or bool(command.get("resolve", false)):
			_sealed_action_host_store_ledger(candidate, ledger)
			var action_id := str(command.get("action_id", ""))
			var delivery_stake := _sealed_action_host_delivery_stake(command, next_session)
			if not step.is_null(): await step
			var trusted_context := _sealed_action_host_trusted_context(candidate, delivery_stake, action_id)
			var issued: Dictionary = _foundation.ActionAuthorityScript.issue_delivery_cow(ledger, action_id, trusted_context, delivery_stake, recovery_session)
			if not bool(issued.get("ok", false)):
				return _sealed_action_host_rejection(str(issued.get("error_code", "receipt_content_conflict")), "Blackjack delivery conflicts with the pending action.")
			ledger = issued.get("ledger", ledger)
			var delivery: Dictionary = issued.get("delivery", {})
			command[_foundation.ActionAuthorityScript.HOST_REQUEST_KEY] = str(delivery.get("request_key", ""))
			command[_foundation.ActionAuthorityScript.HOST_BOUNDARY_ORDINAL_KEY] = int(delivery.get("boundary_ordinal", 0))
			command["_sealed_action_host_delivery"] = delivery.duplicate(true)
	if not step.is_null(): await step
	_sealed_action_host_store_ledger(candidate, ledger)
	var staging_table_action := step.is_null() and command.has("_sealed_action_host_delivery") \
			and _can_stage_without_map(surface_action, str(command.get("action_id", "")))
	if not _sealed_action_host_publish(candidate, surface_action, staging_table_action):
		return _sealed_action_host_rejection("internal_fail_closed", "Blackjack host could not publish the staged action.")
	_prepare_published_delivery(command, candidate, ledger)
	command["surface_transient"] = true
	return command


func _sealed_action_host_pointer_intent(surface_action: String, index: int, phase: String, board_position: Vector2, ui_state: Dictionary) -> Dictionary:
	var dragging := phase == "move" and surface_action == "slot_handle_pull_gesture"
	var candidate := _sealed_action_host_transaction_candidate(surface_action, dragging)
	if candidate == null:
		return _sealed_action_host_rejection("invalid_intent", "Table pointer intent is unavailable.")
	var ledger := _sealed_action_host_ledger(candidate, true)
	if not (ledger.get("pending_delivery", {}) as Dictionary).is_empty():
		if not _sealed_action_host_automatic_pending_recovery_enabled():
			return _sealed_action_host_rejection("pending_delivery", "Retry or cancel the pending table action before changing the ceremony.")
		var recovery := _sealed_action_host_rollback_pending_candidate(candidate, ledger)
		if not bool(recovery.get("ok", false)):
			return _sealed_action_host_rejection(str(recovery.get("error_code", "receipt_content_conflict")), "The prior table state did not match the pending action.")
		ledger = recovery.get("ledger", ledger)
	var session: Dictionary = (ledger.get("session", {}) as Dictionary).duplicate(true)
	for transient_key in ["surface_time_msec", "surface_presentation_time_msec", "drunk_scaled_surface_time_msec", "reduce_motion"]:
		if ui_state.has(transient_key):
			session[transient_key] = ui_state[transient_key]
	var command: Dictionary = _foundation.current_game.surface_pointer_command(surface_action, index, phase, board_position, session, candidate, candidate.current_environment)
	if bool(command.get("handled", false)):
		var next_session: Dictionary = command.get("ui_state", session) if typeof(command.get("ui_state", session)) == TYPE_DICTIONARY else session
		ledger = _foundation.ActionAuthorityScript.stage_session_cow(ledger, next_session)
	_sealed_action_host_store_ledger(candidate, ledger)
	if not _sealed_action_host_publish(candidate, surface_action):
		return _sealed_action_host_rejection("internal_fail_closed", "Table pointer intent could not be persisted.")
	return command


func _sealed_action_host_needs_auto_tick(surface_time_msec: int) -> bool:
	var predicate_method := StringName(_foundation.action_authority_contract.get("host_auto_tick_method", &""))
	if _foundation.run_state == null or _foundation.current_game == null or predicate_method.is_empty() or not _foundation.current_game.has_method(predicate_method):
		return false
	if predicate_method == _foundation.ActionAuthorityScript.HOST_AUTO_TICK_METHOD:
		return bool(_foundation.current_game.call(predicate_method, surface_time_msec, _foundation.run_state, _foundation.run_state.current_environment, _foundation._reduce_motion_enabled(), _foundation.surface_clock.presentation_time_msec(surface_time_msec)))
	var predicate_time_msec := surface_time_msec
	if bool(_foundation.action_authority_contract.get("host_auto_tick_uses_drunk_scaled_time", false)):
		predicate_time_msec = _foundation._drunk_scaled_surface_time_msec(surface_time_msec, _foundation._current_drunk_time_scale())
	return bool(_foundation.current_game.call(predicate_method, predicate_time_msec, _foundation.run_state, _foundation.run_state.current_environment))


func _sealed_action_host_auto_intent(surface_time_msec: int) -> Dictionary:
	var candidate := _sealed_action_host_transaction_candidate()
	if candidate == null:
		return _sealed_action_host_rejection("invalid_intent", "Blackjack auto action intent is unavailable.")
	var ledger := _sealed_action_host_ledger(candidate, true)
	if not (ledger.get("pending_delivery", {}) as Dictionary).is_empty():
		if not _sealed_action_host_automatic_pending_recovery_enabled() or not _foundation.action_authority_contract.get("retry_surface_actions", []).is_empty():
			return {}
		var recovery := _sealed_action_host_rollback_pending_candidate(candidate, ledger)
		if not bool(recovery.get("ok", false)):
			return _sealed_action_host_rejection(str(recovery.get("error_code", "receipt_content_conflict")), "The prior table state did not match the pending action.")
		ledger = recovery.get("ledger", ledger)
	var recovery_session: Dictionary = ledger.get("session", {})
	var session: Dictionary = _foundation._apply_game_surface_time_fields(recovery_session.duplicate(true), surface_time_msec)
	var surface_status := {"reduce_motion": _foundation._reduce_motion_enabled()} if _foundation.current_game.get_id() == "blackjack" else {}
	var command = _foundation.current_game.surface_auto_action_command(session, candidate, candidate.current_environment, surface_status)
	if bool(command.get("handled", false)):
		var next_session: Dictionary = command.get("ui_state", session) if typeof(command.get("ui_state", session)) == TYPE_DICTIONARY else session
		ledger = _foundation.ActionAuthorityScript.stage_session_cow(ledger, next_session)
		if bool(command.get("direct_resolve", false)) or bool(command.get("resolve", false)):
			_sealed_action_host_store_ledger(candidate, ledger)
			var delivery_stake := int(command.get("set_stake", _foundation._current_selected_stake()))
			var auto_action_id := str(command.get("action_id", ""))
			var issued: Dictionary = _foundation.ActionAuthorityScript.issue_delivery_cow(ledger, auto_action_id, _sealed_action_host_trusted_context(candidate, delivery_stake, auto_action_id), delivery_stake, recovery_session)
			if not bool(issued.get("ok", false)):
				return _sealed_action_host_rejection(str(issued.get("error_code", "receipt_content_conflict")), "Blackjack auto delivery conflicts with the pending action.")
			ledger = issued.get("ledger", ledger)
			var delivery: Dictionary = issued.get("delivery", {})
			command["_sealed_action_host_delivery"] = delivery.duplicate(true)
			command[_foundation.ActionAuthorityScript.HOST_REQUEST_KEY] = str(delivery.get("request_key", ""))
	_sealed_action_host_store_ledger(candidate, ledger)
	if not _sealed_action_host_publish(candidate):
		return _sealed_action_host_rejection("internal_fail_closed", "Blackjack host could not publish the auto action.")
	_prepare_published_delivery(command, candidate, ledger)
	return command


func _prepare_published_delivery(command: Dictionary, candidate: RunState, ledger: Dictionary) -> void:
	if not command.has("_sealed_action_host_delivery"):
		return
	command["_sealed_action_host_prepared"] = {
		"candidate": candidate,
		"ledger": ledger,
		"delivery": command.get("_sealed_action_host_delivery", {}),
	}
	var predicate := StringName(_foundation.action_authority_contract.get("prepared_surface_direct_resolve_predicate_method", &""))
	if predicate == &"" or not _foundation.current_game.has_method(predicate):
		return
	if not bool(_foundation.current_game.call(predicate, candidate, str(command.get("action_id", "")))):
		return
	var delivery: Dictionary = command.get("_sealed_action_host_delivery", {})
	command["direct_resolve"] = true
	command["set_stake"] = int(delivery.get("stake", 0))


func _can_stage_without_map(surface_action: String, action: String) -> bool:
	var run: RunState = _foundation.run_state
	if run.get_script() != RunState:
		return false
	match surface_action:
		"slot_spin":
			return action == "spin" and _foundation.current_game.get_script().resource_path == GameModuleRegistry.SLOT_MODULE_PATH \
					and not _ready_slot_key(run).is_empty()
		"blackjack_deal":
			return action == "blackjack_place_bet" and _ready_blackjack_quote(run)
		"blackjack_stand":
			return action == "play_basic" and _ready_blackjack_quote(run)
	return false


# Slot quotes and controls need a full transaction if room setup is
# unfinished or the table and host disagree about the installed machine.
func _ready_slot_key(run: RunState) -> String:
	if run == null or _foundation.current_game == null or _foundation.current_game.get_id() != "slot" \
			or not run.current_environment.has_all(RunState.TurnTransaction.HOST_ENVIRONMENT_FIELDS) \
			or not run.scenario_sequence_present() or not run._scenario_semantic_ready():
		return ""
	var key := _sealed_action_host_state_key()
	var states: Variant = run.current_environment.get("game_states")
	if states is Dictionary and is_same(states.get(key), _foundation.current_game.call("_table_state_preview", run, run.current_environment)):
		return key
	return ""


# A regular Blackjack quote reads the session and only stages the table
# ledger. Keep the full path for dealer assignments and room setup.
func _ready_blackjack_quote(run: RunState) -> bool:
	if run.get_script() != RunState or _foundation.current_game == null:
		return false
	if _foundation.current_game.get_script().resource_path != "res://scripts/games/blackjack.gd" \
			or _foundation.action_authority_contract.get("trusted_candidate_wager_method") != &"_blackjack_wager_cost_candidate" \
			or _sealed_action_host_state_key() != "blackjack":
		return false
	if run.is_tutorial_run() \
			or run._is_grand_casino_environment(run.current_environment) \
			or not run.current_environment.has_all(RunState.TurnTransaction.HOST_ENVIRONMENT_FIELDS) \
			or not run.scenario_sequence_present() or not run._scenario_semantic_ready():
		return false
	var states: Variant = run.current_environment.get("game_states")
	return states is Dictionary and states.get("blackjack") is Dictionary and not states.blackjack.is_empty()


func _sealed_action_host_preview_wager_cost(action_id: String, stake: int) -> int:
	if not _foundation._current_game_uses_action_authority() or _foundation.run_state == null or action_id.is_empty():
		return 0
	var run: RunState = _foundation.run_state
	var key := _ready_slot_key(run) if action_id == "spin" else ""
	if action_id == "blackjack_place_bet" and _ready_blackjack_quote(run):
		key = "blackjack"
	var slot_quote: bool = action_id == "spin" and not key.is_empty() and run.get_script() == RunState \
			and _foundation.current_game.get_script().resource_path == GameModuleRegistry.SLOT_MODULE_PATH \
			and _foundation.action_authority_contract.get("trusted_candidate_wager_method") == &"_machine_game_wager_cost_candidate"
	var candidate := run.detached_host_resolution_candidate(key, slot_quote) if not key.is_empty() else null
	if slot_quote:
		# The quote reads the previous spin and its history. Storing the
		# private ledger can strip pinball_view from the bonus dictionary.
		var machine: Dictionary = candidate.current_environment.game_states[key]
		if machine.get("active_bonus") is Dictionary:
			machine["active_bonus"] = machine.active_bonus.duplicate(false)
	if candidate == null:
		candidate = _sealed_action_host_transaction_candidate(action_id)
	if candidate == null:
		return 0
	var ledger := _sealed_action_host_ledger(candidate, true)
	_sealed_action_host_store_ledger(candidate, ledger)
	var trusted_wager_method := StringName(_foundation.action_authority_contract.get("trusted_candidate_wager_method", &""))
	if not trusted_wager_method.is_empty() and _foundation.current_game.has_method(trusted_wager_method):
		var trusted_session: Dictionary = ledger.get("session", {}) if typeof(ledger.get("session", {})) == TYPE_DICTIONARY else {}
		return maxi(0, int(_foundation.current_game.call(trusted_wager_method, action_id, stake, candidate, trusted_session)))
	var snapshot := _sealed_action_host_transient_run_snapshot(candidate)
	var session: Dictionary = ledger.get("session", {}) if typeof(ledger.get("session", {})) == TYPE_DICTIONARY else {}
	var wager_method := StringName(_foundation.action_authority_contract.get("wager_cost_proposal_method", &""))
	if wager_method.is_empty() or not _foundation.current_game.has_method(wager_method):
		return 0
	var proposal: Dictionary = _foundation.current_game.call(wager_method, action_id, stake, snapshot, session)
	var expected_input := GameRitualRuntimeScript.canonical_fingerprint({
		"action_id": action_id,
		"stake": stake,
		"run_snapshot": snapshot,
		"ui_state": session,
	})
	if str(proposal.get("input_fingerprint", "")) != expected_input:
		return 0
	return maxi(0, int(proposal.get("cost", 0)))


func _sealed_action_host_prepare_delivery(action_id: String, stake: int, delivery_claim: Dictionary = {}) -> Dictionary:
	var requested_key := str(delivery_claim.get("request_key", ""))
	var candidate := _sealed_action_host_detached()
	if candidate == null:
		return _sealed_action_host_rejection("internal_fail_closed", "Blackjack host could not create a detached delivery.", requested_key)
	var ledger := _sealed_action_host_ledger(candidate, true)
	var cache: Dictionary = ledger.get("request_cache", {}) if typeof(ledger.get("request_cache", {})) == TYPE_DICTIONARY else {}
	if not requested_key.is_empty() and cache.has(requested_key):
		if str(delivery_claim.get("action_id", "")) != action_id or int(delivery_claim.get("stake", -1)) != stake:
			return _sealed_action_host_rejection("receipt_content_conflict", "Blackjack request receipt is bound to a different action or stake.", requested_key)
		var cached_response: Dictionary = _foundation.ActionAuthorityScript.cached_replay_response(ledger, requested_key, delivery_claim)
		if cached_response.is_empty() or (not bool(cached_response.get("ok", false)) and cached_response.has("error_code")):
			return _sealed_action_host_rejection("receipt_content_conflict", "Blackjack request receipt is bound to different content.", requested_key)
		return {"ok": true, "cached_response": cached_response}
	var context := _sealed_action_host_trusted_context(candidate, stake, action_id)
	var pending: Dictionary = ledger.get("pending_delivery", {}) if typeof(ledger.get("pending_delivery", {})) == TYPE_DICTIONARY else {}
	if not pending.is_empty():
		if not delivery_claim.is_empty() and GameRitualRuntimeScript.canonical_json_native_uncached(delivery_claim) != GameRitualRuntimeScript.canonical_json_native_uncached(pending):
			return _sealed_action_host_rejection("stale_boundary", "Blackjack delivery belongs to a different action boundary.", requested_key)
		var pending_key := str(pending.get("request_key", ""))
		var matched: Dictionary = _foundation.ActionAuthorityScript.delivery_matches(ledger, pending_key, action_id, context, stake)
		if not bool(matched.get("ok", false)) and action_id.begins_with("crew_play:") \
				and pending.get("action_id") == action_id and int(pending.get("stake", -1)) == stake \
				and _sealed_action_host_compact_evidence_allowed(candidate, action_id, stake, {}):
			# Accept the earlier Crew delivery format.
			var legacy_context := _sealed_action_host_trusted_context(candidate, stake, action_id, true)
			matched = _foundation.ActionAuthorityScript.delivery_matches(ledger, pending_key, action_id, legacy_context, stake)
		if not bool(matched.get("ok", false)):
			return _sealed_action_host_rejection(str(matched.get("error_code", "receipt_content_conflict")), "Blackjack delivery content changed before settlement.", pending_key)
		return {
			"ok": true,
			"delivery": pending.duplicate(true),
			"_sealed_candidate": candidate,
			"_sealed_ledger": ledger,
		}
	if not requested_key.is_empty():
		return _sealed_action_host_rejection("stale_boundary", "Blackjack delivery is no longer pending.", requested_key)
	var issued: Dictionary = _foundation.ActionAuthorityScript.issue_delivery_cow(ledger, action_id, context, stake, ledger.get("session", {}))
	if not bool(issued.get("ok", false)):
		return _sealed_action_host_rejection(str(issued.get("error_code", "receipt_content_conflict")), "Blackjack delivery could not be issued.")
	ledger = issued.get("ledger", ledger)
	_sealed_action_host_store_ledger(candidate, ledger)
	if not _sealed_action_host_publish(candidate, action_id):
		return _sealed_action_host_rejection("internal_fail_closed", "Blackjack delivery could not be persisted.")
	candidate = _sealed_action_host_detached()
	if candidate == null:
		return _sealed_action_host_rejection("internal_fail_closed", "Blackjack delivery could not isolate its transaction histories.")
	ledger = _sealed_action_host_ledger(candidate, false)
	if ledger.is_empty() or GameRitualRuntimeScript.canonical_json_native_uncached(ledger.get("pending_delivery", {})) != GameRitualRuntimeScript.canonical_json_native_uncached(issued.get("delivery", {})):
		return _sealed_action_host_rejection("internal_fail_closed", "Blackjack delivery isolation lost its pending authority.")
	return {
		"ok": true,
		"delivery": (issued.get("delivery", {}) as Dictionary).duplicate(true),
		"_sealed_candidate": candidate,
		"_sealed_ledger": ledger,
	}


func _sealed_action_host_is_canonical_replay(result: Dictionary) -> bool:
	if _foundation.run_state == null or not _foundation._current_game_uses_action_authority():
		return false
	var ledger := _sealed_action_host_ledger(_foundation.run_state, false)
	return not ledger.is_empty() and _foundation.ActionAuthorityScript.valid_cached_replay(ledger, result)


func _sealed_action_host_cached_replay(delivery_claim: Dictionary) -> Dictionary:
	var request_key := str(delivery_claim.get("request_key", ""))
	if request_key.is_empty() or _foundation.run_state == null or not _foundation._current_game_uses_action_authority():
		return {}
	var ledger := _sealed_action_host_ledger(_foundation.run_state, false)
	var cache: Dictionary = ledger.get("request_cache", {}) if typeof(ledger.get("request_cache", {})) == TYPE_DICTIONARY else {}
	if ledger.is_empty() or not cache.has(request_key):
		return {}
	var replay: Dictionary = _foundation.ActionAuthorityScript.cached_replay_response(ledger, request_key, delivery_claim)
	if replay.is_empty() or (not bool(replay.get("ok", false)) and replay.has("error_code")):
		return _sealed_action_host_rejection("receipt_content_conflict", "Blackjack request receipt is bound to different content.", request_key)
	return replay


func _sealed_action_host_present_cached_replay(result: Dictionary) -> bool:
	if not _sealed_action_host_is_canonical_replay(result):
		return false
	if _foundation.FoundationActionViewModelScript == null:
		_foundation.FoundationActionViewModelScript = load(str(_foundation.RUN_UI_SCRIPT_PATHS.get("FoundationActionViewModelScript", ""))) as Script
	if _foundation.FoundationActionViewModelScript == null:
		return false
	# Retries cannot settle twice.
	_foundation.last_game_result = _foundation.FoundationActionViewModelScript.stored_game_result_snapshot(result)
	if _foundation.game_surface_canvas != null and _foundation.current_screen == _foundation.SCREEN_GAME:
		_foundation.game_surface_canvas.render_game_snapshot(_foundation._game_view_snapshot(true))
	else:
		_foundation._refresh()
	return true


func _sealed_action_host_proposal_valid(proposal: Dictionary, proposal_input: Dictionary) -> bool:
	if not _foundation._current_game_uses_action_authority():
		return false
	var keys := proposal.keys()
	keys.sort()
	var expected_keys := ["input_fingerprint", "ok", "output_fingerprint", "result", "rng_snapshot", "run_snapshot"]
	expected_keys.sort()
	if keys != expected_keys \
			or typeof(proposal.get("result", null)) != TYPE_DICTIONARY \
			or typeof(proposal.get("run_snapshot", null)) != TYPE_DICTIONARY \
			or typeof(proposal.get("rng_snapshot", null)) != TYPE_DICTIONARY:
		return false
	if str(proposal.get("input_fingerprint", "")) != GameRitualRuntimeScript.canonical_fingerprint(proposal_input):
		return false
	var output := proposal.duplicate(false)
	var provided_output_fingerprint := str(output.get("output_fingerprint", ""))
	output.erase("output_fingerprint")
	if provided_output_fingerprint != GameRitualRuntimeScript.canonical_fingerprint(output):
		return false
	var resolve_method := StringName(_foundation.action_authority_contract.get("resolve_proposal_method", &""))
	if resolve_method.is_empty() or not _foundation.current_game.has_method(resolve_method):
		return false
	var canonical: Dictionary = _foundation.current_game.call(
		resolve_method,
		str(proposal_input.get("action_id", "")),
		int(proposal_input.get("stake", 0)),
		proposal_input.get("run_snapshot", {}),
		proposal_input.get("rng_snapshot", {}),
		proposal_input.get("ui_state", {})
	)
	var canonical_output := canonical.duplicate(false)
	var canonical_output_fingerprint := str(canonical_output.get("output_fingerprint", ""))
	canonical_output.erase("output_fingerprint")
	if canonical_output_fingerprint.is_empty() \
			or canonical_output_fingerprint != GameRitualRuntimeScript.canonical_fingerprint(canonical_output):
		return false
	return canonical_output_fingerprint == provided_output_fingerprint


func _sealed_action_host_candidate_proposal(resolve_method: StringName, action_id: String, stake: int, base_candidate: RunState, input_ledger: Dictionary, proposal_input: Dictionary, proposal_input_fingerprint: String, session: Dictionary, use_base_candidate: bool = false, compact_evidence: bool = false, fingerprint_output: bool = true, step: Signal = Signal()) -> Dictionary:
	if base_candidate == null or resolve_method.is_empty() or not _foundation.current_game.has_method(resolve_method):
		return {}
	var proposal_candidate := base_candidate
	if not use_base_candidate:
		if bool(_foundation.action_authority_contract.get("lightweight_resolution_candidate", false)):
			proposal_candidate = base_candidate.detached_host_resolution_candidate(
				_sealed_action_host_state_key(),
				bool(_foundation.action_authority_contract.get("trusted_candidate_shallow_machine_detach", false))
			)
		else:
			proposal_candidate = base_candidate.detached_host_action_candidate(_sealed_action_host_state_key())
	_sealed_action_host_store_ledger(proposal_candidate, input_ledger)
	var proposal_rng := RngStream.new()
	proposal_rng.restore(proposal_input.get("rng_snapshot", {}))
	var result: Dictionary
	var staged_method := StringName(str(resolve_method) + "_in_steps")
	if not step.is_null() and _foundation.current_game.has_method(staged_method):
		result = await _foundation.current_game.call(staged_method, action_id, stake, proposal_candidate, proposal_rng, session, step)
		await step
	else:
		result = _foundation.current_game.call(resolve_method, action_id, stake, proposal_candidate, proposal_rng, session)
	var authority_evidence := _sealed_action_host_compact_evidence(proposal_candidate, action_id, stake, session) if compact_evidence else {}
	if compact_evidence and authority_evidence.is_empty():
		return {}
	var proposal := {
		"ok": bool(result.get("ok", false)),
		"input_fingerprint": proposal_input_fingerprint,
		# Compact providers transfer a fresh result.
		"result": result if compact_evidence else result.duplicate(true),
		"run_snapshot": {} if compact_evidence else proposal_candidate.to_save_snapshot(),
		"rng_snapshot": proposal_rng.snapshot(),
	}
	var compact_component_fingerprints: Dictionary = {}
	if compact_evidence and fingerprint_output:
		compact_component_fingerprints = {
			"authority_fingerprint": GameRitualRuntimeScript.canonical_fingerprint_uncached(authority_evidence),
			"rng_fingerprint": GameRitualRuntimeScript.canonical_fingerprint(proposal.get("rng_snapshot", {})),
		}
		proposal["output_fingerprint"] = GameRitualRuntimeScript.canonical_fingerprint({
			"input_fingerprint": proposal_input_fingerprint,
			"ok": bool(proposal.get("ok", false)),
			"rng_fingerprint": compact_component_fingerprints.get("rng_fingerprint", ""),
			"authority_fingerprint": compact_component_fingerprints.get("authority_fingerprint", ""),
		})
	elif not compact_evidence:
		proposal["output_fingerprint"] = GameRitualRuntimeScript.canonical_fingerprint(proposal)
	else:
		proposal["output_fingerprint"] = ""
	return {"proposal": proposal, "candidate": proposal_candidate, "authority_evidence": authority_evidence, "component_fingerprints": compact_component_fingerprints}


func _sealed_action_host_candidate_proposals_match(first: Dictionary, replay: Dictionary, proposal_input: Dictionary, first_authority_evidence: Dictionary = {}, replay_authority_evidence: Dictionary = {}) -> bool:
	var expected_input_fingerprint := str(first.get("input_fingerprint", ""))
	if expected_input_fingerprint.is_empty() or expected_input_fingerprint != str(replay.get("input_fingerprint", "")):
		return false
	var expected_keys := ["input_fingerprint", "ok", "output_fingerprint", "result", "rng_snapshot", "run_snapshot"]
	expected_keys.sort()
	var structural_replay_match := bool(_foundation.action_authority_contract.get("trusted_candidate_structural_replay_match", false)) \
			and not first_authority_evidence.is_empty() and not replay_authority_evidence.is_empty()
	for proposal_index in range(2):
		var proposal: Dictionary = first if proposal_index == 0 else replay
		if typeof(proposal) != TYPE_DICTIONARY:
			return false
		var keys := proposal.keys()
		keys.sort()
		if keys != expected_keys \
				or str(proposal.get("input_fingerprint", "")) != expected_input_fingerprint \
				or typeof(proposal.get("result", null)) != TYPE_DICTIONARY \
				or typeof(proposal.get("run_snapshot", null)) != TYPE_DICTIONARY \
				or typeof(proposal.get("rng_snapshot", null)) != TYPE_DICTIONARY:
			return false
		if str(proposal.get("output_fingerprint", "")).is_empty() and not (structural_replay_match and proposal_index == 1):
			return false
	if structural_replay_match:
		return str(replay.get("output_fingerprint", "")).is_empty() \
				and bool(first.get("ok", false)) == bool(replay.get("ok", false)) \
				and (first.get("result", {}) as Dictionary).recursive_equal(replay.get("result", {}) as Dictionary, 64) \
				and (first.get("run_snapshot", {}) as Dictionary).recursive_equal(replay.get("run_snapshot", {}) as Dictionary, 64) \
				and (first.get("rng_snapshot", {}) as Dictionary).recursive_equal(replay.get("rng_snapshot", {}) as Dictionary, 64) \
				and first_authority_evidence.recursive_equal(replay_authority_evidence, 64)
	return str(first.get("output_fingerprint", "")) == str(replay.get("output_fingerprint", ""))


func _sealed_action_host_snapshot_ledger(snapshot: Dictionary) -> Dictionary:
	var environment: Dictionary = snapshot.get("current_environment", {}) if typeof(snapshot.get("current_environment", {})) == TYPE_DICTIONARY else {}
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var state_key := _sealed_action_host_state_key()
	var table: Dictionary = game_states.get(state_key, {}) if typeof(game_states.get(state_key, {})) == TYPE_DICTIONARY else {}
	return (table.get(_foundation.ActionAuthorityScript.LEDGER_KEY, {}) as Dictionary).duplicate(false) if typeof(table.get(_foundation.ActionAuthorityScript.LEDGER_KEY, {})) == TYPE_DICTIONARY else {}


func _sealed_action_host_snapshot_with_ledger(snapshot: Dictionary, ledger: Dictionary) -> Dictionary:
	var result := snapshot.duplicate(false)
	var environment: Dictionary = (result.get("current_environment", {}) as Dictionary).duplicate(false) if typeof(result.get("current_environment", {})) == TYPE_DICTIONARY else {}
	var game_states: Dictionary = (environment.get("game_states", {}) as Dictionary).duplicate(false) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var state_key := _sealed_action_host_state_key()
	var table: Dictionary = (game_states.get(state_key, {}) as Dictionary).duplicate(false) if typeof(game_states.get(state_key, {})) == TYPE_DICTIONARY else {}
	table[_foundation.ActionAuthorityScript.LEDGER_KEY] = ledger.duplicate(false)
	game_states[state_key] = table
	environment["game_states"] = game_states
	result["current_environment"] = environment
	return result


func _sealed_action_host_compact_proposal_ledger(ledger: Dictionary) -> Dictionary:
	var compact := ledger.duplicate(false)
	compact["request_cache"] = {}
	compact["request_order"] = []
	compact["journal"] = []
	compact["journal_head"] = ""
	return compact


func _sealed_action_host_expand_proposal_ledger(full_input: Dictionary, compact_input: Dictionary, compact_output: Dictionary) -> Dictionary:
	if compact_output.is_empty() \
			or not (compact_output.get("request_cache", {}) as Dictionary).is_empty() \
			or not (compact_output.get("request_order", []) as Array).is_empty() \
			or not (compact_output.get("journal", []) as Array).is_empty() \
			or not str(compact_output.get("journal_head", "")).is_empty():
		return {}
	for key in _foundation.ActionAuthorityScript.LEDGER_KEYS:
		if key in ["checkpoint_fingerprint", "request_cache", "request_order", "journal", "journal_head"]:
			continue
		var output_value: Variant = compact_output.get(key)
		var input_value: Variant = compact_input.get(key)
		if typeof(output_value) != typeof(input_value):
			return {}
		if typeof(output_value) in [TYPE_DICTIONARY, TYPE_ARRAY]:
			if not output_value.recursive_equal(input_value, 64):
				return {}
		elif output_value != input_value:
			return {}
	var expanded := full_input.duplicate(false)
	expanded["checkpoint_fingerprint"] = compact_output.get("checkpoint_fingerprint")
	return expanded


func _sealed_action_host_public_run_snapshot(value: Variant) -> Dictionary:
	var snapshot: Dictionary = (value as Dictionary).duplicate(false) if typeof(value) == TYPE_DICTIONARY else {}
	var crew_state: Dictionary = (snapshot.get("crew_state", {}) as Dictionary).duplicate(false) if typeof(snapshot.get("crew_state", {})) == TYPE_DICTIONARY else {}
	crew_state.erase("a")
	crew_state.erase("z")
	snapshot["crew_state"] = crew_state
	return snapshot


func _sealed_action_host_proposal_fingerprints(proposal: Dictionary, proposal_input: Dictionary, compact_authority_evidence: Dictionary = {}, compact_component_fingerprints: Dictionary = {}) -> Dictionary:
	if not compact_authority_evidence.is_empty():
		var run_fingerprint := str(compact_component_fingerprints.get("authority_fingerprint", ""))
		if run_fingerprint.is_empty():
			run_fingerprint = GameRitualRuntimeScript.canonical_fingerprint(compact_authority_evidence)
		var rng_fingerprint := str(compact_component_fingerprints.get("rng_fingerprint", ""))
		if rng_fingerprint.is_empty():
			rng_fingerprint = GameRitualRuntimeScript.canonical_fingerprint(proposal.get("rng_snapshot", {}))
		return {
			"proposal_fingerprint": str(proposal.get("output_fingerprint", "")),
			"run_fingerprint": run_fingerprint,
			"rng_fingerprint": rng_fingerprint,
		}
	var content := proposal.duplicate(false)
	content.erase("output_fingerprint")
	var public_input := proposal_input.duplicate(false)
	public_input["run_snapshot"] = _sealed_action_host_public_run_snapshot(public_input.get("run_snapshot", {}))
	content["input_fingerprint"] = GameRitualRuntimeScript.canonical_fingerprint(public_input)
	content["run_snapshot"] = _sealed_action_host_public_run_snapshot(content.get("run_snapshot", {}))
	return {
		"proposal_fingerprint": GameRitualRuntimeScript.canonical_fingerprint(content),
		"run_fingerprint": GameRitualRuntimeScript.canonical_fingerprint(content.get("run_snapshot", {})),
		"rng_fingerprint": GameRitualRuntimeScript.canonical_fingerprint(proposal.get("rng_snapshot", {})),
	}


func _sealed_action_host_advance_environment_turn(candidate: RunState) -> Dictionary:
	if candidate != _foundation.run_state:
		return candidate.advance_environment_turns_with_external_rollback(1)
	return candidate.advance_environment_turns(1)


# The ordinary and phased Rourke paths must seal the same proposal inputs.
func _compact_input_fingerprint(candidate: RunState, action_id: String, stake: int, session: Dictionary, proposal_input: Dictionary) -> String:
	var evidence := _sealed_action_host_compact_evidence(candidate, action_id, stake, session)
	if evidence.is_empty():
		return ""
	return GameRitualRuntimeScript.canonical_fingerprint_uncached({
		"action_id": action_id,
		"stake": stake,
		"authority_evidence": evidence,
		"rng_snapshot": proposal_input.get("rng_snapshot", {}),
		"ui_state": session,
	})


func _sealed_action_host_resolve_intent(action_id: String, stake: int, delivery_claim: Dictionary = {}, prepared_claim: Dictionary = {}) -> Dictionary:
	return resolve_intent_in_steps.call(action_id, stake, delivery_claim, prepared_claim, Signal())


func resolve_intent_in_steps(action_id: String, stake: int, delivery_claim: Dictionary, prepared_claim: Dictionary, step: Signal) -> Dictionary:
	var context := _sealed_action_host_prepare_resolution_context(action_id, stake, delivery_claim, prepared_claim)
	if not context.get("candidate") is RunState: return context
	if not step.is_null(): await step
	var candidate: RunState = context["candidate"]
	var request_key: String = context["request_key"]
	var commits_in_place: bool = context["commits_in_place"]
	var session: Dictionary = context["session"]
	var provider_contract: Dictionary = context["provider_contract"]
	var resolve_method: StringName = context["resolve_method"]
	var candidate_resolve_method: StringName = context["candidate_resolve_method"]
	var uses_trusted_candidate_provider: bool = context["uses_trusted_candidate_provider"]
	var uses_compact_authority_evidence: bool = context["uses_compact_authority_evidence"]
	var full_compact_replay: bool = context["full_compact_replay"]
	var first_proposal_owns_transaction: bool = context["first_proposal_owns_transaction"]
	var proposal_input: Dictionary = context["proposal_input"]
	var compact_input_ledger: Dictionary = context["compact_input_ledger"]
	var compact_proposal_input: Dictionary = context["compact_proposal_input"]
	var compact_proposal: Dictionary
	var trusted_proposed_candidate: RunState
	var compact_authority_evidence: Dictionary = {}
	var compact_component_fingerprints: Dictionary = {}
	var runtime_restore_method: StringName = &""
	var runtime_checkpoint: Dictionary = {}
	var accepted_runtime_checkpoint: Dictionary = {}
	var has_runtime_checkpoint := false
	if uses_trusted_candidate_provider:
		var compact_input_fingerprint := ""
		if uses_compact_authority_evidence:
			compact_input_fingerprint = _compact_input_fingerprint(candidate, action_id, stake, session, proposal_input)
			if compact_input_fingerprint.is_empty():
				return _sealed_action_host_rejection("invalid_proposal", "Game authority evidence was unavailable.", request_key)
		else:
			compact_input_fingerprint = GameRitualRuntimeScript.canonical_fingerprint(compact_proposal_input)
		var runtime_checkpoint_method := StringName(provider_contract.get("proposal_runtime_checkpoint_method", &""))
		runtime_restore_method = StringName(provider_contract.get("proposal_runtime_restore_method", &""))
		has_runtime_checkpoint = not runtime_checkpoint_method.is_empty() \
				and not runtime_restore_method.is_empty() \
				and _foundation.current_game.has_method(runtime_checkpoint_method) \
				and _foundation.current_game.has_method(runtime_restore_method)
		runtime_checkpoint = _foundation.current_game.call(runtime_checkpoint_method, candidate) if has_runtime_checkpoint else {}
		var shallow_machine_detach := bool(provider_contract.get("trusted_candidate_shallow_machine_detach", false)) \
				or (commits_in_place and uses_compact_authority_evidence \
				and bool(provider_contract.get("trusted_candidate_in_place_shallow_machine_detach", false)))
		var first_source: RunState = candidate.detached_host_resolution_candidate(_sealed_action_host_state_key(), shallow_machine_detach) if commits_in_place else candidate
		# Only detached candidates can be mutated in place.
		var direct_full_candidate = uses_compact_authority_evidence or first_proposal_owns_transaction
		var structural_replay_match = uses_compact_authority_evidence \
				and bool(provider_contract.get("trusted_candidate_structural_replay_match", false))
		var lightweight_resolution_candidate := bool(provider_contract.get("lightweight_resolution_candidate", false))
		var replay_source: RunState
		if full_compact_replay:
			replay_source = candidate.detached_host_action_candidate(_sealed_action_host_state_key())
		elif first_proposal_owns_transaction:
			replay_source = candidate.detached_host_resolution_candidate(_sealed_action_host_state_key(), false) if lightweight_resolution_candidate else candidate.detached_host_action_candidate(_sealed_action_host_state_key())
		else:
			replay_source = candidate.detached_host_resolution_candidate(_sealed_action_host_state_key(), shallow_machine_detach) if uses_compact_authority_evidence else candidate
		if not step.is_null(): await step
		var first_bundle := await _sealed_action_host_candidate_proposal(candidate_resolve_method, action_id, stake, first_source, compact_input_ledger, compact_proposal_input, compact_input_fingerprint, session, direct_full_candidate, uses_compact_authority_evidence, true, step)
		if has_runtime_checkpoint and not bool(_foundation.current_game.call(runtime_restore_method, runtime_checkpoint)):
			return _sealed_action_host_rejection("invalid_proposal", "Game runtime could not be restored for sealed replay.", request_key)
		if not step.is_null(): await step
		var replay_bundle := await _sealed_action_host_candidate_proposal(candidate_resolve_method, action_id, stake, replay_source, compact_input_ledger, compact_proposal_input, compact_input_fingerprint, session, direct_full_candidate, uses_compact_authority_evidence, not structural_replay_match, step)
		compact_proposal = first_bundle.get("proposal", {})
		var replay_proposal: Dictionary = replay_bundle.get("proposal", {})
		var replay_authority_evidence: Dictionary = replay_bundle.get("authority_evidence", {}) if typeof(replay_bundle.get("authority_evidence", {})) == TYPE_DICTIONARY else {}
		compact_authority_evidence = first_bundle.get("authority_evidence", {}) if typeof(first_bundle.get("authority_evidence", {})) == TYPE_DICTIONARY else {}
		compact_component_fingerprints = first_bundle.get("component_fingerprints", {}) if typeof(first_bundle.get("component_fingerprints", {})) == TYPE_DICTIONARY else {}
		if not _sealed_action_host_candidate_proposals_match(compact_proposal, replay_proposal, compact_proposal_input, compact_authority_evidence, replay_authority_evidence):
			if has_runtime_checkpoint:
				_foundation.current_game.call(runtime_restore_method, runtime_checkpoint)
			return _sealed_action_host_rejection("invalid_proposal", "Blackjack game proposal failed closed validation.", request_key)
		trusted_proposed_candidate = first_bundle.get("candidate", null) as RunState
		if has_runtime_checkpoint:
			var replay_candidate: RunState = replay_bundle.get("candidate", null) as RunState
			accepted_runtime_checkpoint = _foundation.current_game.call(runtime_checkpoint_method, replay_candidate if replay_candidate != null else candidate)
			if not bool(_foundation.current_game.call(runtime_restore_method, runtime_checkpoint)):
				return _sealed_action_host_rejection("invalid_proposal", "Game runtime could not be restored after sealed replay.", request_key)
	else:
		compact_proposal = _foundation.current_game.call(
			resolve_method,
			action_id,
			stake,
			compact_proposal_input.get("run_snapshot", {}),
			compact_proposal_input.get("rng_snapshot", {}),
			session
		)
		if not _sealed_action_host_proposal_valid(compact_proposal, compact_proposal_input):
			return _sealed_action_host_rejection("invalid_proposal", "Blackjack game proposal failed closed validation.", request_key)
	if not step.is_null(): await step
	return await _sealed_action_host_commit_resolution(context, {"compact_proposal": compact_proposal, "trusted_proposed_candidate": trusted_proposed_candidate, "compact_authority_evidence": compact_authority_evidence, "compact_component_fingerprints": compact_component_fingerprints, "has_runtime_checkpoint": has_runtime_checkpoint, "runtime_restore_method": runtime_restore_method, "runtime_checkpoint": runtime_checkpoint, "accepted_runtime_checkpoint": accepted_runtime_checkpoint}, step)


func begin_rourke_owned_resolution(action_id: String, stake: int, delivery: Dictionary, prepared: Dictionary) -> Dictionary:
	var predicate := StringName(_foundation.action_authority_contract.get("prepared_surface_direct_resolve_predicate_method", &""))
	if predicate.is_empty() or not _foundation.current_game.has_method(predicate) \
			or not bool(_foundation.current_game.call(predicate, _foundation.run_state, action_id)) \
			or not StringName(_foundation.action_authority_contract.get("proposal_runtime_checkpoint_method", &"")).is_empty():
		return _sealed_action_host_rejection("invalid_intent", "Rourke phased resolution is unavailable.")
	var context := _sealed_action_host_prepare_resolution_context(action_id, stake, delivery, prepared)
	if not context.get("candidate") is RunState: return context
	if not bool(context["uses_compact_authority_evidence"]) or not bool(context["full_compact_replay"]) or bool(context["commits_in_place"]):
		return _sealed_action_host_rejection("invalid_intent", "Rourke requires two isolated full proposals.")
	context["owned_step"] = 0
	context["owner_run"] = _foundation.run_state
	context["owner_game"] = _foundation.current_game
	return context


func advance_rourke_owned_resolution(context: Dictionary) -> Dictionary:
	if context.get("owner_run") != _foundation.run_state or context.get("owner_game") != _foundation.current_game:
		return _sealed_action_host_rejection("stale_boundary", "Rourke resolution changed owners.")
	var candidate: RunState = context["candidate"]
	var action_id: String = context["action_id"]
	var stake: int = context["stake"]
	var session: Dictionary = context["session"]
	var input_ledger: Dictionary = context["compact_input_ledger"]
	var proposal_input: Dictionary = context["compact_proposal_input"]
	var resolve_method: StringName = context["candidate_resolve_method"]
	match int(context["owned_step"]):
		0:
			var fingerprint := _compact_input_fingerprint(candidate, action_id, stake, session, proposal_input)
			if fingerprint.is_empty(): return _sealed_action_host_rejection("invalid_proposal", "Rourke authority evidence is unavailable.")
			context["input_fingerprint"] = fingerprint
			context["replay_source"] = candidate.detached_host_action_candidate(_sealed_action_host_state_key())
		1:
			context["first_bundle"] = _sealed_action_host_candidate_proposal.call(resolve_method, action_id, stake, candidate,
				input_ledger, proposal_input, str(context["input_fingerprint"]), session, true, true)
		2:
			var replay: RunState = context["replay_source"]
			var replay_bundle: Dictionary = _sealed_action_host_candidate_proposal.call(resolve_method, action_id, stake, replay,
				input_ledger, proposal_input, str(context["input_fingerprint"]), session, true, true, false)
			var first: Dictionary = context["first_bundle"]
			if not _sealed_action_host_candidate_proposals_match(first.get("proposal", {}), replay_bundle.get("proposal", {}),
					proposal_input, first.get("authority_evidence", {}), replay_bundle.get("authority_evidence", {})):
				return _sealed_action_host_rejection("invalid_proposal", "Rourke proposal failed independent replay.")
			context["proposal_state"] = {"compact_proposal": first.get("proposal", {}), "trusted_proposed_candidate": first.get("candidate"),
				"compact_authority_evidence": first.get("authority_evidence", {}), "compact_component_fingerprints": first.get("component_fingerprints", {}),
				"has_runtime_checkpoint": false, "runtime_restore_method": &"", "runtime_checkpoint": {}, "accepted_runtime_checkpoint": {}}
		3:
			context["owned_step"] = 4
			return _sealed_action_host_commit_resolution.call(context, context["proposal_state"], Signal())
		_:
			return _sealed_action_host_rejection("stale_boundary", "Rourke resolution was already consumed.")
	context["owned_step"] = int(context["owned_step"]) + 1
	return {}


func _sealed_action_host_prepare_resolution_context(action_id: String, stake: int, delivery_claim: Dictionary = {}, prepared_claim: Dictionary = {}) -> Dictionary:
	var delivery_key := str(delivery_claim.get("request_key", ""))
	if not _foundation._current_game_uses_action_authority() or _foundation.run_state == null or action_id.is_empty():
		return _sealed_action_host_rejection("invalid_intent", "Blackjack action intent is unavailable.", delivery_key)
	var prepared: Dictionary = prepared_claim
	if not prepared.is_empty():
		var prepared_candidate: RunState = prepared.get("candidate", null) as RunState
		var prepared_ledger: Dictionary = prepared.get("ledger", {}) if typeof(prepared.get("ledger", {})) == TYPE_DICTIONARY else {}
		var prepared_delivery: Dictionary = prepared.get("delivery", {}) if typeof(prepared.get("delivery", {})) == TYPE_DICTIONARY else {}
		if prepared_candidate == null \
				or str(prepared_delivery.get("action_id", "")) != action_id \
				or int(prepared_delivery.get("stake", -1)) != stake \
				or GameRitualRuntimeScript.canonical_json_native_uncached(prepared_delivery) != GameRitualRuntimeScript.canonical_json_native_uncached(delivery_claim) \
				or GameRitualRuntimeScript.canonical_json_native_uncached(prepared_ledger.get("pending_delivery", {})) != GameRitualRuntimeScript.canonical_json_native_uncached(prepared_delivery):
			return _sealed_action_host_rejection("stale_boundary", "Blackjack prepared delivery no longer matched its synchronous action boundary.", delivery_key)
		prepared = {
			"ok": true,
			"delivery": prepared_delivery,
			"_sealed_candidate": prepared_candidate,
			"_sealed_ledger": prepared_ledger,
		}
	else:
		prepared = _sealed_action_host_prepare_delivery(action_id, stake, delivery_claim)
	if not bool(prepared.get("ok", false)):
		return prepared
	if typeof(prepared.get("cached_response", null)) == TYPE_DICTIONARY:
		return (prepared.get("cached_response", {}) as Dictionary).duplicate(true)
	var delivery: Dictionary = prepared.get("delivery", {})
	var request_key := str(delivery.get("request_key", ""))
	var candidate_value: Variant = prepared.get("_sealed_candidate", null)
	var candidate: RunState = candidate_value as RunState
	if candidate == null:
		candidate = _sealed_action_host_detached()
	if candidate == null:
		return _sealed_action_host_rejection("internal_fail_closed", "Sealed table semantics could not be rebuilt.", request_key)
	var commits_in_place = candidate == _foundation.run_state and _sealed_action_host_can_commit_in_place(action_id)
	var prepared_ledger_value: Variant = prepared.get("_sealed_ledger", {})
	var ledger: Dictionary = (prepared_ledger_value as Dictionary).duplicate(false) if typeof(prepared_ledger_value) == TYPE_DICTIONARY else {}
	if ledger.is_empty() or GameRitualRuntimeScript.canonical_json_native_uncached(ledger.get("pending_delivery", {})) != GameRitualRuntimeScript.canonical_json_native_uncached(delivery):
		return _sealed_action_host_rejection("stale_boundary", "Blackjack delivery was not present on the canonical candidate.", request_key)
	var session: Dictionary = ledger.get("session", {}) if typeof(ledger.get("session", {})) == TYPE_DICTIONARY else {}
	var provider_contract: Dictionary = _foundation.action_authority_contract
	var wager_method := StringName(provider_contract.get("wager_cost_proposal_method", &""))
	var resolve_method := StringName(provider_contract.get("resolve_proposal_method", &""))
	var candidate_wager_method := StringName(provider_contract.get("trusted_candidate_wager_method", &""))
	var candidate_resolve_method := StringName(provider_contract.get("trusted_candidate_resolve_method", &""))
	var uses_trusted_candidate_provider = not candidate_wager_method.is_empty() \
			and not candidate_resolve_method.is_empty() \
			and _foundation.current_game.has_method(candidate_wager_method) \
			and _foundation.current_game.has_method(candidate_resolve_method)
	var uses_compact_authority_evidence = uses_trusted_candidate_provider \
			and _sealed_action_host_compact_evidence_allowed(candidate, action_id, stake, session)
	var full_replay_predicate := StringName(provider_contract.get("compact_authority_full_replay_predicate_method", &""))
	var full_compact_replay = uses_compact_authority_evidence and not full_replay_predicate.is_empty() \
			and _foundation.current_game.has_method(full_replay_predicate) \
			and bool(_foundation.current_game.call(full_replay_predicate, candidate, action_id))
	if full_compact_replay:
		if not prepared_claim.is_empty():
			candidate = candidate.detached_host_action_candidate(_sealed_action_host_state_key())
		commits_in_place = false
	var first_proposal_owns_transaction = uses_trusted_candidate_provider \
			and not commits_in_place \
			and bool(provider_contract.get("trusted_candidate_first_proposal_owns_transaction", false))
	if wager_method.is_empty() or resolve_method.is_empty() \
			or not _foundation.current_game.has_method(wager_method) or not _foundation.current_game.has_method(resolve_method):
		return _sealed_action_host_rejection("invalid_intent", "Sealed action proposal methods are unavailable.", request_key)
	var wager_proposal: Dictionary
	if uses_trusted_candidate_provider:
		wager_proposal = {
			"cost": maxi(0, int(_foundation.current_game.call(candidate_wager_method, action_id, stake, candidate, session))),
		}
	else:
		var wager_snapshot := _sealed_action_host_transient_run_snapshot(candidate)
		var wager_input_fingerprint := GameRitualRuntimeScript.canonical_fingerprint({
			"action_id": action_id,
			"stake": stake,
			"run_snapshot": wager_snapshot,
			"ui_state": session,
		})
		wager_proposal = _foundation.current_game.call(wager_method, action_id, stake, wager_snapshot, session)
		if str(wager_proposal.get("input_fingerprint", "")) != wager_input_fingerprint:
			return _sealed_action_host_rejection("invalid_proposal", "Blackjack wager proposal did not match its canonical input.", request_key)
	var wager_cost := maxi(0, int(wager_proposal.get("cost", 0)))
	var funding_preview := candidate.preview_grand_casino_wager_funding(_foundation.current_game.get_id(), wager_cost, candidate.current_environment)
	if not bool(funding_preview.get("ok", false)):
		return _sealed_action_host_rejection("insufficient_funds", str(funding_preview.get("message", "You do not have enough cash or chips for that wager.")), request_key)
	var funding_depletes_liquid_balance := candidate.bankroll - int(funding_preview.get("cash_used", 0)) <= 0 \
		and candidate.grand_casino_chips - int(funding_preview.get("existing_chips_used", 0)) <= 0
	var place_bet_action := str(provider_contract.get("place_bet_action", ""))
	if not place_bet_action.is_empty() and action_id == place_bet_action and funding_depletes_liquid_balance:
		candidate.begin_deferred_bankroll_zero_resolution()
	var funding := candidate.fund_grand_casino_wager(_foundation.current_game.get_id(), wager_cost, candidate.current_environment)
	if not bool(funding.get("ok", false)):
		return _sealed_action_host_rejection("insufficient_funds", str(funding.get("message", "You do not have enough cash or chips for that wager.")), request_key)
	var funded_ledger := ledger.duplicate(false)
	if funded_ledger.is_empty():
		return _sealed_action_host_rejection("invalid_proposal", "Blackjack authority disappeared during wager funding.", request_key)
	funded_ledger["checkpoint_fingerprint"] = candidate.action_authority_checkpoint_fingerprint()
	# Exclude historical responses from resolution.
	var compact_input_ledger := _sealed_action_host_compact_proposal_ledger(funded_ledger)
	var store_compact_only: bool = uses_compact_authority_evidence and not commits_in_place and not full_compact_replay \
		and _foundation.current_game.get_id() == "blackjack"
	_sealed_action_host_store_ledger(candidate, compact_input_ledger if store_compact_only else funded_ledger)
	var rng := candidate.create_rng()
	var proposal_input := {
		"action_id": action_id,
		"stake": stake,
		"run_snapshot": {} if uses_compact_authority_evidence else _sealed_action_host_transient_run_snapshot(candidate),
		"rng_snapshot": rng.snapshot(),
		"ui_state": session,
	}
	var compact_proposal_input := proposal_input.duplicate(false)
	if uses_compact_authority_evidence:
		if not commits_in_place and not store_compact_only:
			_sealed_action_host_store_ledger(candidate, compact_input_ledger)
	else:
		compact_proposal_input["run_snapshot"] = _sealed_action_host_snapshot_with_ledger(
			proposal_input.get("run_snapshot", {}),
			compact_input_ledger
		)
	return {"action_id": action_id, "stake": stake, "candidate": candidate, "delivery": delivery, "request_key": request_key, "commits_in_place": commits_in_place, "session": session, "provider_contract": provider_contract, "resolve_method": resolve_method, "candidate_resolve_method": candidate_resolve_method, "uses_trusted_candidate_provider": uses_trusted_candidate_provider, "uses_compact_authority_evidence": uses_compact_authority_evidence, "full_compact_replay": full_compact_replay, "first_proposal_owns_transaction": first_proposal_owns_transaction, "funded_ledger": funded_ledger, "proposal_input": proposal_input, "compact_input_ledger": compact_input_ledger, "compact_proposal_input": compact_proposal_input, "wager_cost": wager_cost, "funding_preview": funding_preview}


func _sealed_action_host_commit_resolution(context: Dictionary, proposal_state: Dictionary, step: Signal) -> Dictionary:
	var wager_cost: int = context["wager_cost"]
	var funding_preview: Dictionary = context["funding_preview"]
	var action_id: String = context["action_id"]
	var candidate: RunState = context["candidate"]
	var delivery: Dictionary = context["delivery"]
	var request_key: String = context["request_key"]
	var commits_in_place: bool = context["commits_in_place"]
	var session: Dictionary = context["session"]
	var provider_contract: Dictionary = context["provider_contract"]
	var uses_compact_authority_evidence: bool = context["uses_compact_authority_evidence"]
	var funded_ledger: Dictionary = context["funded_ledger"]
	var proposal_input: Dictionary = context["proposal_input"]
	var compact_input_ledger: Dictionary = context["compact_input_ledger"]
	var compact_proposal: Dictionary = proposal_state["compact_proposal"]
	var trusted_proposed_candidate: RunState = proposal_state["trusted_proposed_candidate"]
	var compact_authority_evidence: Dictionary = proposal_state["compact_authority_evidence"]
	var compact_component_fingerprints: Dictionary = proposal_state["compact_component_fingerprints"]
	var has_runtime_checkpoint: bool = proposal_state["has_runtime_checkpoint"]
	var runtime_restore_method: StringName = proposal_state["runtime_restore_method"]
	var runtime_checkpoint: Dictionary = proposal_state["runtime_checkpoint"]
	var accepted_runtime_checkpoint: Dictionary = proposal_state["accepted_runtime_checkpoint"]
	var trusted_output_table: Dictionary
	var compact_output_ledger: Dictionary
	if uses_compact_authority_evidence and trusted_proposed_candidate != null:
		trusted_output_table = _foundation.current_game.call("_table_state_preview", trusted_proposed_candidate, trusted_proposed_candidate.current_environment)
		var ledger_value: Variant = trusted_output_table.get(_foundation.ActionAuthorityScript.LEDGER_KEY, {})
		compact_output_ledger = (ledger_value as Dictionary).duplicate(false) if typeof(ledger_value) == TYPE_DICTIONARY else {}
	else:
		compact_output_ledger = _sealed_action_host_snapshot_ledger(compact_proposal.get("run_snapshot", {}))
	var expanded_ledger := _sealed_action_host_expand_proposal_ledger(funded_ledger, compact_input_ledger, compact_output_ledger)
	if expanded_ledger.is_empty():
		return _sealed_action_host_rejection("invalid_proposal", "Blackjack proposal changed sealed authority history or delivery state.", request_key)
	var proposal := compact_proposal.duplicate(false)
	if not uses_compact_authority_evidence:
		proposal["run_snapshot"] = _sealed_action_host_snapshot_with_ledger(
			compact_proposal.get("run_snapshot", {}),
			expanded_ledger
		)
	var proposal_fingerprints := _sealed_action_host_proposal_fingerprints(proposal, proposal_input, compact_authority_evidence, compact_component_fingerprints)
	var result: Dictionary = (proposal.get("result", {}) as Dictionary).duplicate(false)
	if not bool(proposal.get("ok", false)) or not bool(result.get("ok", false)):
		result["ok"] = false
		result[_foundation.ActionAuthorityScript.HOST_REQUEST_KEY] = request_key
		result[_foundation.ActionAuthorityScript.HOST_COMMITTED_KEY] = false
		return result
	if str(result.get("game_id", result.get("source_id", ""))) != _foundation.current_game.get_id() \
			or str(result.get("action_id", "")) != action_id \
			or str(result.get("environment_id", "")) != str(candidate.current_environment.get("id", "")):
		return _sealed_action_host_rejection("invalid_proposal", "Blackjack result identity did not match the sealed delivery.", request_key)
	var proposed_candidate := trusted_proposed_candidate
	if commits_in_place and trusted_proposed_candidate != null:
		# Compare both executions before publishing.
		var accepted_table := trusted_output_table
		if not uses_compact_authority_evidence:
			accepted_table = _foundation.current_game.call("_table_state_preview", trusted_proposed_candidate, trusted_proposed_candidate.current_environment)
		accepted_table[_foundation.ActionAuthorityScript.LEDGER_KEY] = expanded_ledger.duplicate(false)
		_foundation.current_game.call("_update_environment_table", _foundation.run_state.current_environment, accepted_table)
		proposed_candidate = _foundation.run_state
	if proposed_candidate == null:
		proposed_candidate = _sealed_action_host_restored_candidate(
			compact_proposal.get("run_snapshot", {}),
			JsonCoerceScript._copy_dict(candidate.current_environment.get("scenario_layout_context", {})),
			candidate.current_environment
		)
	if proposed_candidate == null:
		return _sealed_action_host_rejection("invalid_proposal", "Blackjack proposal scenario semantics could not be rebuilt.", request_key)
	if str(expanded_ledger.get("checkpoint_fingerprint", "")) != proposed_candidate.action_authority_checkpoint_fingerprint():
		return _sealed_action_host_rejection("invalid_proposal", "Blackjack proposal checkpoint did not match its canonical account and RNG state.", request_key)
	var proposed_table: Dictionary = _foundation.current_game.call("_table_state", proposed_candidate, proposed_candidate.current_environment)
	proposed_table[_foundation.ActionAuthorityScript.LEDGER_KEY] = expanded_ledger.duplicate(false)
	var publishes_owned_table: bool = _foundation.current_game.get_id() == "blackjack" and _foundation.current_game.has_method("_publish_owned_sealed_action_table")
	if not publishes_owned_table:
		_foundation.current_game.call("_update_environment_table", proposed_candidate.current_environment, proposed_table)
	var proposed_ledger := expanded_ledger.duplicate(false)
	if proposed_ledger.is_empty() or GameRitualRuntimeScript.canonical_json_native_uncached(proposed_ledger.get("pending_delivery", {})) != GameRitualRuntimeScript.canonical_json_native_uncached(delivery):
		return _sealed_action_host_rejection("invalid_proposal", "Blackjack proposal changed its delivery authority.", request_key)
	var proposed_rng := RngStream.new()
	proposed_rng.restore(proposal.get("rng_snapshot", {}))
	var skip_environment_turn := _sealed_action_host_normalize_environment_turn(result, action_id, session)
	var requires_apply := _sealed_action_host_normalize_result_authority(result, provider_contract)
	result[_foundation.ActionAuthorityScript.HOST_COMMITTED_KEY] = true
	result[_foundation.ActionAuthorityScript.HOST_REQUEST_KEY] = request_key
	result[_foundation.ActionAuthorityScript.HOST_DELIVERY_KEY] = delivery.duplicate(true)
	result[_foundation.ActionAuthorityScript.HOST_BOUNDARY_ORDINAL_KEY] = int(delivery.get("boundary_ordinal", 0))
	result[_foundation.ActionAuthorityScript.HOST_WAGER_COST_KEY] = wager_cost
	result[_foundation.ActionAuthorityScript.HOST_FUNDING_LEASE_KEY] = funding_preview.duplicate(true)
	result[_foundation.ActionAuthorityScript.HOST_INTENT_FINGERPRINT_KEY] = str(delivery.get("intent_fingerprint", ""))
	result[_foundation.ActionAuthorityScript.HOST_CONTEXT_FINGERPRINT_KEY] = str(delivery.get("trusted_context_fingerprint", ""))
	var binding := _sealed_action_host_table_binding(proposed_candidate.current_environment)
	var receipt: Dictionary = _foundation.ActionAuthorityScript.receipt_for(
		delivery,
		binding,
		result,
		str(proposal_fingerprints.get("proposal_fingerprint", "")),
		str(proposal_fingerprints.get("run_fingerprint", "")),
		str(proposal_fingerprints.get("rng_fingerprint", ""))
	)
	# Reuse the verified result fingerprint.
	result[_foundation.ActionAuthorityScript.HOST_CONTENT_FINGERPRINT_KEY] = str(receipt.get("result_fingerprint", ""))
	result[_foundation.ActionAuthorityScript.HOST_APPLY_RECEIPT_KEY] = receipt.duplicate(true)
	var environment_id := str(proposed_candidate.current_environment.get("id", ""))
	var suspicion_before := proposed_candidate.suspicion_level_for_environment_id(environment_id)
	var should_apply := requires_apply or bool(result.get("host_apply_result", false))
	if publishes_owned_table:
		# Publish the detached table once with its ledger and receipt together.
		if should_apply:
			proposed_table[_foundation.ActionAuthorityScript.PENDING_APPLY_RECEIPT_KEY] = receipt.duplicate(true)
		_foundation.current_game.call("_publish_owned_sealed_action_table", proposed_candidate.current_environment, proposed_table)
	elif should_apply:
		var table: Dictionary = _foundation.current_game.call("_table_state", proposed_candidate, proposed_candidate.current_environment)
		table[_foundation.ActionAuthorityScript.PENDING_APPLY_RECEIPT_KEY] = receipt.duplicate(true)
		_foundation.current_game.call("_update_environment_table", proposed_candidate.current_environment, table)
	if should_apply:
		GameModule.apply_result(proposed_candidate, result, proposed_rng, str(receipt.get("result_fingerprint", "")))
		var applied_table: Dictionary = _foundation.current_game.call("_peek_table_state", proposed_candidate.current_environment) if publishes_owned_table else _foundation.current_game.call("_table_state_preview", proposed_candidate, proposed_candidate.current_environment)
		if applied_table.has(_foundation.ActionAuthorityScript.PENDING_APPLY_RECEIPT_KEY):
			return _sealed_action_host_rejection("apply_receipt_rejected", "Blackjack result apply did not consume its exact pending receipt.", request_key)
	if proposed_ledger.is_empty():
		return _sealed_action_host_rejection("invalid_proposal", "Blackjack authority disappeared after result apply.", request_key)
	proposed_ledger["checkpoint_fingerprint"] = proposed_candidate.action_authority_checkpoint_fingerprint()
	_sealed_action_host_store_ledger(proposed_candidate, proposed_ledger)
	if not bool(result.get("defer_bankroll_zero_failure", false)) and not skip_environment_turn:
		var turn_result: Dictionary
		if not step.is_null() and proposed_candidate != _foundation.run_state:
			await step
			turn_result = await proposed_candidate.advance_owned_turn_in_steps(1, step)
			await step
		else:
			turn_result = _sealed_action_host_advance_environment_turn(proposed_candidate)
		if not bool(turn_result.get("ok", false)):
			return _sealed_action_host_rejection(str(turn_result.get("error_code", "environment_turn_failed")), "Blackjack transaction could not cross the environment boundary.", request_key)
	var suspicion_after := proposed_candidate.suspicion_level_for_environment_id(environment_id)
	var transaction_suspicion_delta := suspicion_after - suspicion_before
	var action_suspicion_delta := int((result.get("deltas", {}) as Dictionary).get("suspicion_delta", result.get("suspicion_delta", 0))) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else int(result.get("suspicion_delta", 0))
	if transaction_suspicion_delta != action_suspicion_delta:
		result[_foundation.ActionAuthorityScript.HOST_ACTION_SUSPICION_DELTA_KEY] = action_suspicion_delta
		result[_foundation.ActionAuthorityScript.HOST_ENVIRONMENT_TURN_SUSPICION_DELTA_KEY] = transaction_suspicion_delta - action_suspicion_delta
		result["suspicion_delta"] = transaction_suspicion_delta
		var transaction_deltas: Dictionary = result.get("deltas", {}).duplicate(true) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else GameModule.empty_result_deltas()
		transaction_deltas["suspicion_delta"] = transaction_suspicion_delta
		result["deltas"] = transaction_deltas
		GameModule.normalize_skill_cheat_contract(result)
	var committed_session: Dictionary = {}
	if typeof(result.get("ui_state", null)) == TYPE_DICTIONARY:
		committed_session = result.get("ui_state", {})
	elif typeof(result.get(_foundation.ActionAuthorityScript.SURFACE_UI_STATE_KEY, null)) == TYPE_DICTIONARY:
		committed_session = result.get(_foundation.ActionAuthorityScript.SURFACE_UI_STATE_KEY, {})
	elif action_id != "play_basic":
		committed_session = session
	if proposed_ledger.is_empty():
		return _sealed_action_host_rejection("invalid_proposal", "Blackjack ledger disappeared before commit.", request_key)
	proposed_ledger = _foundation.ActionAuthorityScript.stage_session_cow(proposed_ledger, committed_session)
	var committed_receipt: Dictionary = _foundation.ActionAuthorityScript.receipt_for(
		delivery,
		binding,
		result,
		str(proposal_fingerprints.get("proposal_fingerprint", "")),
		str(proposal_fingerprints.get("run_fingerprint", "")),
		str(proposal_fingerprints.get("rng_fingerprint", ""))
	)
	result[_foundation.ActionAuthorityScript.HOST_APPLY_RECEIPT_KEY] = committed_receipt
	result[_foundation.ActionAuthorityScript.HOST_CONTENT_FINGERPRINT_KEY] = str(committed_receipt.get("result_fingerprint", ""))
	proposed_ledger = _foundation.ActionAuthorityScript.commit_response_cow_with_result_fingerprint(
		proposed_ledger,
		delivery,
		result,
		str(proposal_fingerprints.get("proposal_fingerprint", "")),
		str(proposal_fingerprints.get("run_fingerprint", "")),
		str(proposal_fingerprints.get("rng_fingerprint", "")),
		proposed_candidate.action_authority_checkpoint_fingerprint(),
		str(committed_receipt.get("result_fingerprint", "")),
		int(provider_contract.get("active_replay_limit", _foundation.ActionAuthorityScript.ACTIVE_REPLAY_LIMIT))
	)
	_sealed_action_host_store_ledger(proposed_candidate, proposed_ledger)
	if has_runtime_checkpoint and not bool(_foundation.current_game.call(runtime_restore_method, accepted_runtime_checkpoint)):
		return _sealed_action_host_rejection("internal_fail_closed", "Game runtime could not publish the accepted transaction.", request_key)
	if not _sealed_action_host_publish(proposed_candidate, action_id):
		if has_runtime_checkpoint:
			_foundation.current_game.call(runtime_restore_method, runtime_checkpoint)
		return _sealed_action_host_rejection("internal_fail_closed", "Blackjack host could not publish the accepted transaction.", request_key)
	return result


func _sealed_action_host_normalize_result_authority(result: Dictionary, provider_contract: Dictionary) -> bool:
	var proposal_requires_apply_key := str(provider_contract.get("proposal_requires_apply_key", ""))
	var requires_apply := not proposal_requires_apply_key.is_empty() and bool(result.get(proposal_requires_apply_key, false))
	if not proposal_requires_apply_key.is_empty():
		result.erase(proposal_requires_apply_key)
	var authoritative_result_marker := str(provider_contract.get("authoritative_result_marker", ""))
	if not authoritative_result_marker.is_empty():
		result.erase(authoritative_result_marker)
		if requires_apply:
			result[authoritative_result_marker] = true
	return requires_apply


func _sealed_action_host_normalize_environment_turn(result: Dictionary, action_id: String, session: Dictionary = {}) -> bool:
	result.erase(_foundation.ActionAuthorityScript.SKIP_ENVIRONMENT_TURN_KEY)
	if _foundation.current_game == null:
		return false
	var game_id = _foundation.current_game.get_id()
	if game_id == "blackjack" and action_id == "blackjack_place_bet" \
		and bool(session.get("incremental_hand_wager", false)) \
		and int(session.get("wager_debited", 0)) > 0 \
		and bool(result.get("blackjack_incremental_hand_wager", false)):
		return true
	var allowed_value: Variant = _foundation.SEALED_ACTION_HOST_SKIP_ENVIRONMENT_TURN_ALLOWLIST.get(game_id, [])
	var provider_allowed_value: Variant = _foundation.action_authority_contract.get("skip_environment_turn_actions", [])
	var legacy_allowed := typeof(allowed_value) == TYPE_ARRAY and (allowed_value as Array).has(action_id)
	var provider_allowed := typeof(provider_allowed_value) == TYPE_ARRAY and (provider_allowed_value as Array).has(action_id)
	return legacy_allowed or provider_allowed
