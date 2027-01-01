extends RefCounted

const CrewDeliveryScheduleScript := preload("res://scripts/core/crew/crew_delivery_schedule.gd")
const CrewHeistModelScript := preload("res://scripts/core/crew/crew_heist_model.gd")
const CrewRecruitmentModelScript := preload("res://scripts/core/crew/crew_recruitment_model.gd")
const CrewStateModelScript := preload("res://scripts/core/crew/crew_state_model.gd")
const CrewWorldSequenceAdapterScript := preload("res://scripts/core/crew/crew_world_sequence_adapter.gd")
const DebtLedger := preload("res://scripts/core/run/player/debt_ledger.gd")
const DeliveryRunModelScript := preload("res://scripts/core/town/delivery_run_model.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const WorldSequences := preload("res://scripts/core/run/world/world_sequences.gd")


static func resolve_crew_favor_delivery_job(run: RunState, choice_id: String, authored_consequences: Dictionary = {}, offered_clock: int = -1) -> Dictionary:
	if run.delivery_has_active_run():
		return {"ok": false, "message": "Finish your current delivery before taking another package."}
	if not crew_delivery_request_context_valid(run): return {"ok": false, "message": "A package request requires outstanding deliveries and Crew present here."}
	if not run.triggered_event_pending("crew_favor_delivery") and not run.crew_package_solicitation_available(): return {"ok": false, "message": "The Crew waits six game hours before another package request."}
	if not choice_id in ["run_package", "run_package_after_miss", "refuse", "refuse_after_miss"]: return {"ok": false, "message": "That package response is unavailable."}
	if choice_id.ends_with("_after_miss") != bool(run.narrative_flags.get("crew_delivery_post_miss", false)): return {"ok": false, "message": "The package request has changed. Read the current offer."}
	var accepting := choice_id in ["run_package", "run_package_after_miss"]
	var preview := run.delivery_crew_offer("crew_favor_delivery", offered_clock) if accepting else {}
	if accepting and not bool(preview.get("ok", false)): return preview
	run.narrative_flags["crew_package_next_offer_clock"] = run.game_clock_minutes + RunState.CREW_PACKAGE_OFFER_COOLDOWN_MINUTES
	var offered := run.job_offer(CrewStateModelScript.job_definition("crew_favor_delivery"), run._crew_job_host_capability)
	var job_id := str(offered.get("id", ""))
	if job_id.is_empty() or run.job_accept(job_id, run._crew_job_host_capability).is_empty() or run.job_activate(job_id, run._crew_job_host_capability).is_empty():
		return {}
	if not accepting:
		return run.job_resolve(job_id, "failed", run._crew_job_host_capability)
	var favor_spec := JsonCoerceScript._copy_dict(preview.get("spec", {}))
	favor_spec.merge({
		"run_id": "crew_favor_delivery",
		"job_id": job_id,
		"source_event_id": "crew_favor_delivery",
		"attempt": int(offered.get("offered_action", 0)),
		"deadline_kind": DeliveryRunModelScript.DEADLINE_CLOCK,
		"deadline_minutes": 180,
		"initial_cargo_state": DeliveryRunModelScript.CARGO_CARRIED,
		"cargo_id": "crew_package",
		"cargo_label": "The Package",
		"cargo_heat_per_travel": 0,
		"consumer_payload": run._delivery_event_consumer_payload(authored_consequences),
	}, true)
	(favor_spec["consumer_payload"] as Dictionary)["meeting_windows"] = JsonCoerceScript._copy_dict((preview.get("spec", {}) as Dictionary).get("consumer_payload", {})).get("meeting_windows", [])
	var started := run.delivery_begin_package(favor_spec)
	if not bool(started.get("ok", false)):
		run.job_resolve(job_id, "failed", run._crew_job_host_capability)
	else:
		run.narrative_flags["crew_favor_pending"] = false
	return started


static func crew_package_hourly_attempt(run: RunState) -> bool:
	if not run.crew_package_solicitation_available() or run.triggered_event_pending("crew_favor_delivery"): return false
	if run.game_clock_minutes < int(run.narrative_flags.get("crew_package_next_attempt_clock", 0)): return false
	var hour := int(floor(float(run.game_clock_minutes) / 60.0))
	if hour <= int(run.narrative_flags.get("crew_package_last_attempt_hour", -1)): return false
	var stream_seed := RunState.text_to_seed("%s|crew_package_hourly" % run.seed_text)
	var rng := RngStream.new()
	rng.configure(stream_seed, int(run.narrative_flags.get("crew_package_offer_rng_state", stream_seed)))
	var roll := rng.randi_range(1, 100)
	run.narrative_flags["crew_package_offer_rng_state"] = rng.state_value
	run.narrative_flags["crew_package_last_attempt_hour"] = hour
	run.narrative_flags["crew_package_next_attempt_clock"] = run.game_clock_minutes + 60
	run.narrative_flags["crew_package_last_attempt_roll"] = roll
	return roll <= 25


static func crew_delivery_request_context_valid(run: RunState, environment: Dictionary = {}) -> bool:
	if run.crew_delivery_obligation_count() <= 0: return false
	var scene := run.current_environment if environment.is_empty() else environment
	var present := not run.crew_present_member_ids(scene).is_empty() or JsonCoerceScript._copy_array(scene.get("lender_hooks", [])).has(RunState.CREW_LENDER_ID)
	if not present:
		var events := JsonCoerceScript._copy_array(scene.get("event_ids", []))
		var retired := JsonCoerceScript._copy_array(scene.get("resolved_event_ids", []))
		for member_id in CrewStateModelScript.MEMBER_IDS:
			var event_id := str(CrewRecruitmentModelScript.member_definition(str(member_id)).get("event_id", ""))
			if not event_id.is_empty() and events.has(event_id) and not retired.has(event_id):
				present = true
				break
	return present and run.crew_package_scene_allows_offer(scene)


static func migrate_crew_delivery_obligations(run: RunState) -> void:
	if int(run.narrative_flags.get("crew_delivery_rules_version", 0)) >= 1: return
	var obligations := 0
	var known_borrows := 0
	var unknown_borrow_count := false
	var unknown_completion_credit := false
	var legacy_blackjack_marker := false
	var locations: Array = []
	var retained_debt: Array = []
	for value in run.debt:
		var entry := JsonCoerceScript._copy_dict(value)
		if str(entry.get("lender_id", "")) != RunState.CREW_LENDER_ID:
			retained_debt.append(value)
			continue
		if str(entry.get("id", "")).begins_with("crew_blackjack_backoff:"):
			legacy_blackjack_marker = true
			continue
		if str(entry.get("status", "active")) not in ["active", "overdue", "favor_due"] or int(entry.get("balance", 0)) <= 0: continue
		var recorded_loans := maxi(0, int(entry.get("loan_count", 0)))
		known_borrows += recorded_loans
		if str(entry.get("debt_kind", "")) == "favor":
			var remaining := maxi(0, int(entry.get("balance", 0)))
			obligations += mini(recorded_loans * 2, recorded_loans + remaining) if recorded_loans > 0 else remaining
		else:
			obligations += recorded_loans * 2 if recorded_loans > 0 else 1
			unknown_completion_credit = true
		unknown_borrow_count = unknown_borrow_count or recorded_loans == 0
		for location in DebtLedger.unique_lender_source_locations(entry, {}):
			if not locations.has(location): locations.append(location)
	run.debt = retained_debt
	var favor_route := str(run.active_delivery_run.get("run_id", "")) == "crew_favor_delivery"
	var pending_route := favor_route and (run.delivery_has_active_run() or not bool(run.active_delivery_run.get("world_applied", true)))
	if pending_route and obligations == 0:
		if legacy_blackjack_marker:
			run.narrative_flags["crew_delivery_legacy_nonloan_job"] = str(run.active_delivery_run.get("job_id", ""))
		else:
			obligations = 1
			unknown_borrow_count = true
	var last_missed := CrewDeliveryScheduleScript.is_crew_route(run.active_delivery_run) and str(run.active_delivery_run.get("status", "")) == "resolved" and str(JsonCoerceScript._copy_dict(run.active_delivery_run.get("resolution", {})).get("reason", "")) == "deadline"
	run.narrative_flags["crew_delivery_rules_version"] = 1
	run.narrative_flags["crew_delivery_obligations"] = obligations
	run.narrative_flags["crew_delivery_borrow_count"] = known_borrows
	run.narrative_flags["crew_delivery_loan_locations"] = locations if obligations > 0 else []
	run.narrative_flags["crew_delivery_post_miss"] = obligations > 0 and last_missed
	run.narrative_flags["crew_delivery_migration"] = {"recorded_open_borrows": known_borrows, "historical_count_scope": "Open markers only; cleared borrowing history is not reconstructed.", "unknown_historical_borrow_count": unknown_borrow_count, "unknown_prior_completion_credit": unknown_completion_credit, "outstanding_deliveries": obligations}
	run.narrative_flags["crew_favor_pending"] = false
	run.narrative_flags["crew_marker_converted_to_cash"] = false
	for index in range(run.pending_triggered_events.size() - 1, -1, -1):
		if str(JsonCoerceScript._copy_dict(run.pending_triggered_events[index]).get("event_id", "")) == "crew_favor_delivery": run.pending_triggered_events.remove_at(index)
	if str(run.active_triggered_event.get("event_id", "")) == "crew_favor_delivery": run.active_triggered_event = {}
	if obligations > 0 and str(run.active_delivery_run.get("mode", "")) in [DeliveryRunModelScript.MODE_PACKAGE, DeliveryRunModelScript.MODE_MULTI_STOP] and str(run.active_delivery_run.get("status", "")) == "resolved" and not pending_route:
		run.narrative_flags["crew_package_next_offer_clock"] = maxi(int(run.narrative_flags.get("crew_package_next_offer_clock", 0)), run.game_clock_minutes + RunState.CREW_PACKAGE_OFFER_COOLDOWN_MINUTES)


static func settle(run: RunState, expected_receipt: Dictionary = {}, materialize_adapter: bool = true) -> Dictionary:
	if run.active_delivery_run.is_empty() or str(run.active_delivery_run.get("status", "")) != "resolved":
		return {"ok": true, "inactive": true, "errors": []}
	if bool(run.active_delivery_run.get("world_applied", false)):
		var checkpoint := DeliveryRunModelScript.closed_checkpoint(run.active_delivery_run)
		var applied_instance := str(run.active_delivery_run.get("job_id", "")).strip_edges()
		if applied_instance.is_empty(): applied_instance = str(run.active_delivery_run.get("run_id", "")).strip_edges()
		var applied_owner := run.world_sequence_owner_for_public_instance("delivery_handoff", applied_instance)
		var applied_entry := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.current_environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {})).get(applied_owner, {}))
		if checkpoint.is_empty() and not applied_owner.is_empty() and not applied_entry.is_empty():
			return {"ok": false, "errors": ["mounted applied delivery is missing its closed checkpoint"]}
		if not checkpoint.is_empty():
			var checkpoint_token := str(checkpoint.get("owner_token", ""))
			var materialized := run.world_sequence_materialize_delivery_checkpoint(checkpoint_token)
			if not bool(materialized.get("ok", false)): return materialized
		var retried := _retry_sequence_lifecycle(run)
		if not bool(retried.get("ok", false)): return retried
		return {"ok": true, "replayed": true, "public_result": JsonCoerceScript._copy_dict(checkpoint.get("public_result", {})), "errors": []}
	var resolution := JsonCoerceScript._copy_dict(run.active_delivery_run.get("resolution", {}))
	run._delivery_remove_inventory_cargo()
	var succeeded := str(resolution.get("outcome", "")) == "success"
	var reason := str(resolution.get("reason", "failed"))
	var job_id := str(run.active_delivery_run.get("job_id", ""))
	var run_id := str(run.active_delivery_run.get("run_id", ""))
	var public_instance_token := job_id if not job_id.is_empty() else run_id
	var owner_token := run.world_sequence_owner_for_public_instance("delivery_handoff", public_instance_token)
	var live_entry := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.current_environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {})).get(owner_token, {}))
	var mounted := not owner_token.is_empty() and not live_entry.is_empty()
	var outcome_id := "delivered" if succeeded else ("abandoned" if reason == "abandoned" else "expired")
	var owner_cause := WorldSequences.delivery_owner_cause(run, owner_token, outcome_id) if mounted else {}
	var receipt := expected_receipt.duplicate(true)
	if mounted:
		var preview := CrewWorldSequenceAdapterScript.preview_outcome(run.current_environment, owner_token, WorldSequences.registered_definition(run, owner_token), outcome_id, owner_cause)
		if not bool(preview.get("ok", false)): return preview
		var trusted_receipt := JsonCoerceScript._copy_dict(preview.get("receipt", {}))
		if not receipt.is_empty() and receipt != trusted_receipt:
			return {"ok": false, "errors": ["delivery consequence preview changed before commit"]}
		receipt = trusted_receipt
	# Only a heist transition, a missing favor obligation or a mounted
	# checkpoint can reject settlement after rewards have been applied.
	var heist := run_id.begins_with("heist:")
	var completed_favor := succeeded and run_id == "crew_favor_delivery"
	var can_rollback := heist or completed_favor or mounted
	var rollback_run := run.to_dict() if can_rollback else {}
	var rollback_environment := run.current_environment.duplicate(true) if can_rollback else {}
	var rollback_world_map := run.world_map.duplicate(true) if can_rollback else {}
	var rollback_room_states := run.grand_casino_room_states.duplicate(true) if can_rollback else {}
	var payload := JsonCoerceScript._copy_dict(run.active_delivery_run.get("consumer_payload", {}))
	var effects := JsonCoerceScript._copy_dict(payload.get("success" if succeeded else "failure", {}))
	var cash := maxi(0, int(effects.get("cash", 0)))
	if succeeded and bool(resolution.get("clean", false)) and bool(resolution.get("fast", false)):
		cash += maxi(0, int(effects.get("clean_speed_bonus_cash", 0)))
	if cash > 0:
		run.change_bankroll(cash, true)
	var heat := maxi(0, int(effects.get("heat", 0)))
	if reason == "abandoned":
		heat = 0
	if heat > 0:
		run.add_suspicion("delivery:%s" % reason, heat, "contraband", true, {"run_id": str(run.active_delivery_run.get("run_id", ""))}, true)
	for flag_value in JsonCoerceScript._copy_dict(effects.get("flags", {})).keys():
		run.narrative_flags[str(flag_value)] = JsonCoerceScript._copy_dict(effects.get("flags", {})).get(flag_value)
	if not job_id.is_empty():
		var job_result := run.job_resolve(job_id, "success" if succeeded else "failed", run._crew_job_host_capability)
		var payment_note := str(job_result.get("payment_note", "")).strip_edges()
		if not payment_note.is_empty():
			run.active_delivery_run["receipt"] = {
				"posted_cash": int(job_result.get("posted_cash", 0)),
				"paid_cash": int(job_result.get("paid_cash", 0)),
				"payment_note": payment_note,
			}
	if heist:
		if not run._crew_heist_apply_delivery_resolution(run_id, succeeded, resolution):
			run.from_dict(rollback_run)
			run.current_environment = rollback_environment
			run.world_map = rollback_world_map
			run.grand_casino_room_states = rollback_room_states
			return {"ok": false, "errors": ["crew heist live-table membership reconciliation failed during delivery resolution"]}
	if run_id.begins_with("crew_collection:"):
		var collection_job_id := run_id.trim_prefix("crew_collection:")
		var collection_job := run._crew_job(collection_job_id)
		if not collection_job.is_empty() and str(collection_job.get("status", "")) == "active":
			if succeeded:
				var collection_payload := JsonCoerceScript._copy_dict(collection_job.get("payload", {}))
				collection_payload["press_choice_pending"] = true
				collection_job["payload"] = collection_payload
				run.crew_jobs[collection_job_id] = collection_job
				run._crew_add_room_event("crew_collection_press")
			else:
				run.job_resolve(collection_job_id, "failed", run._crew_job_host_capability)
	if run.numbers_state != null:
		if run_id.begins_with("numbers_collection:"):
			run.numbers_state.resolve_collection(succeeded, reason, resolution)
			if not succeeded and reason == "abandoned":
				run.grievance_add({"member_id": "crew_lucky", "kind": "job_abandoned", "weight": 1, "source_ref": str(run.active_delivery_run.get("job_id", run_id))})
		elif run_id.begins_with("numbers_fix_bribe:"):
			run.numbers_state.fix_record_bribe(succeeded, resolution)
	if CrewDeliveryScheduleScript.is_crew_route(run.active_delivery_run):
		if completed_favor and run.crew_delivery_obligation_count() <= 0 and str(run.narrative_flags.get("crew_delivery_legacy_nonloan_job", "")) != job_id:
			run.from_dict(rollback_run)
			run.current_environment = rollback_environment
			run.world_map = rollback_world_map
			run.grand_casino_room_states = rollback_room_states
			return {"ok": false, "errors": ["successful Crew delivery has no outstanding obligation"]}
		run.narrative_flags["crew_delivery_post_miss"] = not succeeded
		if succeeded and run.crew_delivery_obligation_count() > 0:
			run.narrative_flags["crew_delivery_obligations"] = run.crew_delivery_obligation_count() - 1
			if run.crew_delivery_obligation_count() == 0:
				run.narrative_flags["crew_delivery_loan_locations"] = []
				run.narrative_flags["crew_marker_clear"] = true
		run.narrative_flags["crew_favor_pending"] = false
	if str(run.active_delivery_run.get("mode", "")) in [DeliveryRunModelScript.MODE_PACKAGE, DeliveryRunModelScript.MODE_MULTI_STOP]:
		run.narrative_flags["crew_package_next_offer_clock"] = run.game_clock_minutes + RunState.CREW_PACKAGE_OFFER_COOLDOWN_MINUTES
	if not succeeded and reason == "deadline" and str(run.active_delivery_run.get("mode", "")) in [DeliveryRunModelScript.MODE_PACKAGE, DeliveryRunModelScript.MODE_MULTI_STOP]:
		var failure_text := "Missed delivery: %s. The package is lost; no payment." % run.delivery_timing_text()
		var failed_job := run._crew_job(job_id)
		var configured_failure := JsonCoerceScript._copy_dict(failed_job.get("failure", {}))
		if not configured_failure.is_empty(): failure_text += " Crew trust %+d; the missed job is recorded." % int(configured_failure.get("trust", 0))
		if heat > 0: failure_text += " Heat +%d." % heat
		run.active_delivery_run["receipt"] = {"failure_message": failure_text}
		run.log_story({"type": "delivery_missed_window", "message": failure_text})
	var reporting_mode := str(run.active_delivery_run.get("mode", ""))
	if reporting_mode in [DeliveryRunModelScript.MODE_PACKAGE, DeliveryRunModelScript.MODE_MULTI_STOP]:
		var reporting_key := "profile_delivery_runs_completed" if succeeded else "profile_delivery_packages_lost"
		run.narrative_flags[reporting_key] = maxi(0, int(run.narrative_flags.get(reporting_key, 0))) + 1
	var delivery_receipt := JsonCoerceScript._copy_dict(run.active_delivery_run.get("receipt", {}))
	var public_result := {"ok": true, "resolved": true, "message": str(delivery_receipt.get("payment_note", "The package changes hands. Nothing else does.")) if succeeded else str(delivery_receipt.get("failure_message", "The delivery failed."))}
	if not succeeded: public_result["outcome"] = outcome_id
	if mounted:
		var checkpointed := DeliveryRunModelScript.commit_closed_checkpoint(run.active_delivery_run, WorldSequences.delivery_binding(receipt), public_result)
		if not bool(checkpointed.get("ok", false)):
			run.from_dict(rollback_run)
			run.current_environment = rollback_environment
			run.world_map = rollback_world_map
			run.grand_casino_room_states = rollback_room_states
			return checkpointed
		run.active_delivery_run = JsonCoerceScript._copy_dict(checkpointed.get("state", {}))
		if materialize_adapter:
			var confirmed := CrewWorldSequenceAdapterScript.confirm_outcome(run.current_environment, owner_token, WorldSequences.registered_definition(run, owner_token), receipt, owner_cause)
			if not bool(confirmed.get("ok", false)):
				return confirmed
			WorldSequences.refresh_registration(run, owner_token, false)
	else:
		run.active_delivery_run["world_applied"] = true
	var lifecycle_reason := "expired" if reason == "deadline" else ("abandoned" if reason == "abandoned" else "")
	if not lifecycle_reason.is_empty() and mounted:
		run.active_delivery_run["world_sequence_lifecycle_retry"] = {"owner_token": owner_token, "outcome": lifecycle_reason}
		var lifecycle := _retry_sequence_lifecycle(run)
		if not bool(lifecycle.get("ok", false)): return lifecycle
	var count_setup_tuning := JsonCoerceScript._copy_dict(CrewHeistModelScript.plan(CrewHeistModelScript.PLAN_COUNT).get("setup", {}))
	if heist and succeeded and bool(count_setup_tuning.get("chain_setup", false)):
		var chained_result := {}
		if run_id == "heist:%s:schedule" % CrewHeistModelScript.PLAN_COUNT:
			chained_result = run.crew_heist_begin_count_swap_cart(run._crew_heist_host_capability)
		elif run_id == "heist:%s:swap_cart" % CrewHeistModelScript.PLAN_COUNT:
			chained_result = run.crew_heist_begin_play(run._crew_heist_host_capability)
		if not chained_result.is_empty() and not bool(chained_result.get("ok", false)):
			run.from_dict(rollback_run)
			run.current_environment = rollback_environment
			run.world_map = rollback_world_map
			run.grand_casino_room_states = rollback_room_states
			return {"ok": false, "errors": ["completed Count setup could not advance its chained next stage"]}
	return {"ok": true, "public_result": public_result, "errors": []}


static func _pending_lifecycle_receipt(run: RunState, owner_token: String, outcome_id: String) -> Dictionary:
	for outcome in run.world_sequence_pending_outcomes(owner_token):
		if outcome is Dictionary and str(outcome.get("channel_id", "")) == "delivery_handoff" and str(outcome.get("outcome", "")) == outcome_id:
			return outcome
	return {}


static func _retry_sequence_lifecycle(run: RunState) -> Dictionary:
	var retry := JsonCoerceScript._copy_dict(run.active_delivery_run.get("world_sequence_lifecycle_retry", {}))
	if retry.is_empty(): return {"ok": true, "inactive": true, "errors": []}
	var owner_token := str(retry.get("owner_token", ""))
	var outcome_id := str(retry.get("outcome", ""))
	if owner_token.is_empty() or outcome_id not in ["expired", "abandoned"]:
		return {"ok": false, "errors": ["delivery world-sequence lifecycle retry authority is invalid"]}
	var matching_receipt := _pending_lifecycle_receipt(run, owner_token, outcome_id)
	if matching_receipt.is_empty():
		var sync_result := run.world_sequence_sync_owner(owner_token, false, outcome_id)
		if not bool(sync_result.get("ok", false)): return sync_result
		matching_receipt = _pending_lifecycle_receipt(run, owner_token, outcome_id)
	if matching_receipt.is_empty():
		return {"ok": false, "errors": ["delivery world-sequence lifecycle outcome receipt was not emitted"]}
	var consumed := run.world_sequence_consume_delivery_outcome(owner_token, str(matching_receipt.get("receipt_id", "")), run.current_world_node_id())
	if bool(consumed.get("ok", false)):
		run.active_delivery_run.erase("world_sequence_lifecycle_retry")
	return consumed


static func migrate_legacy_streets_run(run: RunState, legacy_state: Dictionary) -> void:
	var legacy_status := str(legacy_state.get("status", "")).strip_edges()
	if legacy_status.is_empty():
		return
	var job_id := str(legacy_state.get("job_id", "")).strip_edges()
	if not job_id.is_empty():
		var job := run._crew_job(job_id)
		if not job.is_empty() and str(job.get("status", "")) != "resolved":
			job["status"] = "resolved"
			job["outcome"] = "migration_closed"
			job["resolved_action"] = run._crew_action_index()
			run.crew_jobs[job_id] = job
	var route_id := str(legacy_state.get("route_id", ""))
	if run.numbers_state != null and route_id.begins_with("numbers_collection:") and str(run.numbers_state.collection_state.get("status", "")) == "active":
		run.numbers_state.resolve_collection(false, "migration_closed", {})
	elif run.numbers_state != null and route_id.begins_with("numbers_fix_bribe:"):
		run.numbers_state.fix_record_bribe(false, {"reason": "migration_closed"})
	run.narrative_flags["delivery_legacy_board_migrated"] = true
	run.log_story({
		"type": "delivery_migration",
		"message": "An old street-board route was closed cleanly during save migration.",
		"legacy_route_id": route_id,
		"job_id": job_id,
	})
	print("RUN_SAVE_MIGRATION active_streets_run closed; synthetic geography is no longer supported.")
