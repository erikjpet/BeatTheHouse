extends RefCounted

const RuntimeScript := preload("res://scripts/core/game_ritual_runtime.gd")
const ActionAuthorityScript := preload("res://scripts/core/blackjack_action_authority.gd")


static func wager_proposal(cost: int, action_id: String, stake: int, run_snapshot: Dictionary, ui_state: Dictionary) -> Dictionary:
	return {
		"cost": maxi(0, cost),
		"input_fingerprint": RuntimeScript.canonical_fingerprint({
			"action_id": action_id,
			"stake": stake,
			"run_snapshot": run_snapshot,
			"ui_state": ui_state,
		}),
	}


static func input_fingerprint(action_id: String, stake: int, run_snapshot: Dictionary, rng_snapshot: Dictionary, ui_state: Dictionary) -> String:
	return RuntimeScript.canonical_fingerprint({
		"action_id": action_id,
		"stake": stake,
		"run_snapshot": run_snapshot,
		"rng_snapshot": rng_snapshot,
		"ui_state": ui_state,
	})


static func resolution(fingerprint: String, result: Dictionary, candidate: RunState, rng: RngStream) -> Dictionary:
	var proposal := {
		"ok": bool(result.get("ok", false)),
		"input_fingerprint": fingerprint,
		"result": result,
		"run_snapshot": candidate.to_save_snapshot(),
		"rng_snapshot": rng.snapshot(),
	}
	proposal["output_fingerprint"] = RuntimeScript.canonical_fingerprint(proposal)
	return proposal


static func table_state(source: Dictionary) -> Dictionary:
	# The host authenticates the ledger and pending receipt separately.
	var table := source.duplicate(false)
	table.erase(ActionAuthorityScript.LEDGER_KEY)
	table.erase(ActionAuthorityScript.PENDING_APPLY_RECEIPT_KEY)
	return table


static func table_evidence(candidate: RunState, game_id: String, table: Dictionary, action_id: String, stake: int, ui_state: Dictionary) -> Dictionary:
	var environment := candidate.current_environment.duplicate(false)
	environment.erase("environment_runtime_revision")
	environment["game_states"] = {game_id: table_state(table)}
	var evidence := {
		"version": 1,
		"game_id": game_id,
		"action_id": action_id,
		"stake": maxi(0, stake),
	}
	append_run_evidence(evidence, candidate, environment)
	evidence["ui_state"] = ui_state
	return evidence


static func append_run_evidence(evidence: Dictionary, candidate: RunState, environment: Dictionary, room_context: Variant = null) -> void:
	evidence["account_checkpoint"] = candidate.action_authority_checkpoint_fingerprint()
	evidence["bankroll"] = candidate.bankroll
	evidence["grand_casino_chips"] = candidate.grand_casino_chips
	evidence["rng_seed"] = candidate.rng_seed
	evidence["rng_state"] = candidate.rng_state
	evidence["simulation_msec"] = candidate.simulation_msec
	evidence["game_clock_minutes"] = candidate.game_clock_minutes
	evidence["seed_text"] = candidate.seed_text
	evidence["seed_value"] = candidate.seed_value
	evidence["run_status"] = candidate.run_status
	evidence["economic_state"] = candidate.economic_state
	evidence["challenge_config"] = candidate.challenge_config
	evidence["inventory"] = candidate.inventory
	evidence["active_item_id"] = candidate.active_item_id
	evidence["suspicion"] = candidate.suspicion
	evidence["baseline_luck"] = candidate.baseline_luck
	evidence["drunk_level"] = candidate.drunk_level
	evidence["alcoholic_level"] = candidate.alcoholic_level
	evidence["narrative_flags"] = candidate.narrative_flags
	evidence["crew_play_state"] = candidate.crew_play_state
	evidence["grand_casino_staffing"] = candidate.grand_casino_staffing
	if room_context != null:
		evidence["grand_casino_room_context"] = room_context
	evidence["rourke_current_room"] = candidate.rourke_current_room
	evidence["rourke_current_spot"] = candidate.rourke_current_spot
	evidence["rourke_facing"] = candidate.rourke_facing
	evidence["rourke_off_floor_actions"] = candidate.rourke_off_floor_actions
	evidence["environment"] = environment
