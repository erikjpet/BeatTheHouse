extends "res://scripts/games/slots/slot_room_game.gd"

# Wager resolution and machine updates load before the interactive controls.
const BonusRecoveryScript := preload("res://scripts/games/slots/slot_bonus_recovery.gd")
const Token := preload("res://scripts/games/slots/slot_token.gd")
const ResolverScript := preload("res://scripts/games/slots/slot_resolver.gd")
const PresentationScript := preload("res://scripts/games/slots/slot_presentation.gd")
const ReplayScript := preload("res://scripts/games/sealed_action_replay.gd")
const ActionAuthorityScript := preload("res://scripts/core/blackjack_action_authority.gd")
const BONUS_INTRO_MSEC := 2300
const BONUS_EXTRA_MSEC := 1350
const Plug := preload("res://scripts/games/slots/slot_plug.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Sleight := preload("res://scripts/games/cheats/sleight.gd")
const LUCKY_REEL_GREASE_ITEM_ID := "lucky_reel_grease"
const COLD_QUARTERS_ITEM_ID := "cold_quarters"
const SPLIT_REEL_NOTE_ITEM_ID := "split_reel_note"
const CUMQUAT_SANDWICH_ITEM_ID := "cumquat_sandwich"

var resolver


func sealed_action_authority_script() -> Script:
	return ActionAuthorityScript


func sealed_action_authority_contract() -> Dictionary:
	return {
		"resolve_proposal_method": &"_machine_game_resolve_proposal",
		"wager_cost_proposal_method": &"_machine_game_wager_cost_proposal",
		"trusted_candidate_resolve_method": &"_machine_game_resolve_candidate",
		"trusted_candidate_wager_method": &"_machine_game_wager_cost_candidate",
		"proposal_runtime_checkpoint_method": &"_machine_game_runtime_checkpoint",
		"proposal_runtime_restore_method": &"_machine_game_runtime_restore",
		# Mutate only the bound machine before host settlement.
		"compact_authority_evidence_method": &"_machine_game_authority_evidence",
		"compact_authority_native_json_predicate_method": &"_machine_game_uses_native_pinball_evidence",
		"trusted_candidate_structural_replay_match": true,
		"lightweight_resolution_candidate": true,
		# Share read-only history between isolated replay candidates.
		"trusted_candidate_shallow_machine_detach": true,
		"in_place_nonrejecting_commit": true,
		# Keep two responses for retry and save recovery.
		"active_replay_limit": 2,
		"host_auto_tick_method": &"_machine_game_host_needs_auto_tick",
		# Slot deadlines live on the slowed presentation clock.
		"host_auto_tick_uses_drunk_scaled_time": true,
		"surface_intent_key": "",
		"surface_intent_index_key": "",
		"retry_surface_actions": ["slot_retry_pending", "slot_spin", "spin"],
		"cancel_surface_actions": ["slot_cancel_pending"],
		"proposal_requires_apply_key": "machine_game_proposal_requires_apply",
		"authoritative_result_marker": "sealed_action_authoritative",
		"place_bet_action": "",
		# Player clicks must reject an unfunded Spin before staging a delivery.
		"player_wager_preflight_actions": {"slot_spin": "spin", "spin": "spin"},
		"host_pointer_intent": true,
	}


func setup(p_definition: Dictionary, p_library: ContentLibrary = null) -> void:
	super.setup(p_definition, p_library)
	resolver = ResolverScript.new()


func active_item_command(item_id: String, run_state: RunState, environment: Dictionary, _rng: RngStream) -> Dictionary:
	var machine: Dictionary = _ensure_machine_state(run_state, environment, run_state.create_rng("slot_active_item") if run_state != null else null)
	match item_id:
		LUCKY_REEL_GREASE_ITEM_ID:
			return _arm_lucky_reel_grease(machine, environment)
		COLD_QUARTERS_ITEM_ID:
			return _load_cold_quarters(machine, environment)
		SPLIT_REEL_NOTE_ITEM_ID:
			return _arm_split_reel_note(machine, run_state, environment)
		CUMQUAT_SANDWICH_ITEM_ID:
			return _arm_cumquat_sandwich(machine, environment)
		Plug.ID:
			return _seat_plug(machine, run_state, environment)
	return {"handled": false}


func host_action_rollback_snapshot(action_id: String, run_state: RunState, environment: Dictionary) -> Dictionary:
	if _normalize_action(action_id) != "spin" or run_state == null:
		return {}
	var state_key := _machine_state_key(environment)
	var states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var machine_value: Variant = states.get(state_key, null)
	return {
		"supported": true,
		"state_key": state_key,
		"machine_present": typeof(machine_value) == TYPE_DICTIONARY,
		"machine": (machine_value as Dictionary).duplicate(true) if typeof(machine_value) == TYPE_DICTIONARY else {},
		"environment_runtime_revision_present": environment.has("environment_runtime_revision"),
		"environment_runtime_revision": int(environment.get("environment_runtime_revision", 0)),
	}


func restore_host_action_rollback(snapshot: Dictionary, _run_state: RunState, environment: Dictionary) -> bool:
	if not bool(snapshot.get("supported", false)):
		return false
	var state_key := str(snapshot.get("state_key", "")).strip_edges()
	if state_key.is_empty():
		return false
	var states: Dictionary = (environment.get("game_states", {}) as Dictionary).duplicate(false) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	if bool(snapshot.get("machine_present", false)):
		states[state_key] = (snapshot.get("machine", {}) as Dictionary).duplicate(true)
	else:
		states.erase(state_key)
	environment["game_states"] = states
	if bool(snapshot.get("environment_runtime_revision_present", false)):
		environment["environment_runtime_revision"] = int(snapshot.get("environment_runtime_revision", 0))
	else:
		environment.erase("environment_runtime_revision")
	return true


func _slot_handpay_result_id(machine: Dictionary) -> String:
	var spin_count := maxi(0, int(machine.get("spin_count", 0)))
	var outcome_id := str(machine.get("last_outcome_id", ""))
	if spin_count <= 0 or outcome_id.is_empty():
		return ""
	return "slot_result_%d_%s" % [spin_count, outcome_id]


func _slot_handpay_acknowledgement_proposal(environment: Dictionary) -> Dictionary:
	# Only Foundation can commit the detached candidate.
	var machine := _read_machine(environment).duplicate(true)
	var result_id := _slot_handpay_result_id(machine)
	if result_id.is_empty() or not str(machine.get("slot_celebration_tier", "none")) in ["jackpot", "grand"]:
		return {"ok": false, "error_code": "precondition_failed"}
	if str(machine.get("ritual_acknowledged_result_id", "")) == result_id:
		return {"ok": false, "error_code": "already_acknowledged", "result_id": result_id}
	machine["ritual_acknowledged_result_id"] = result_id
	var deltas := GameModule.empty_result_deltas()
	deltas["messages"] = ["The attendant acknowledges jackpot %s." % result_id]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": "slot_handpay_acknowledge",
		"action_kind": "legal",
		"stake": 0,
		"deltas": deltas,
		"won": false,
		"environment_id": str(environment.get("id", "")),
		"environment_archetype_id": str(environment.get("archetype_id", "")),
		"message": str((deltas.get("messages", []) as Array)[0]),
	})
	# Append the sealed acknowledgement after envelope normalization.
	result["slot_handpay_acknowledgement"] = true
	result["slot_handpay_result_id"] = result_id
	result[ActionAuthorityScript.SKIP_ENVIRONMENT_TURN_KEY] = true
	return {"ok": true, "machine": machine, "result": result}


func _plug_block(machine: Dictionary, run_state: RunState) -> String:
	if run_state == null or run_state.challenge_cheat_actions_disabled():
		return "Cheats are off here."
	return _plug_machine_block(machine)


func _plug_machine_block(machine: Dictionary) -> String:
	if StateScript.active_bonus_incomplete(machine) or int(machine.get("free_spins", 0)) > 0:
		return "Finish the bonus first."
	if StateScript.auto_enabled(machine):
		return "Stop Auto first."
	return "" if Plug.live(machine).is_empty() else "The plug is already in."


func _set_plug(machine: Dictionary, environment: Dictionary, plug: Dictionary, done: Dictionary = {}) -> void:
	var items := _copy_dict(machine.get("slot_item_state", {}))
	for pair: Array in [["plug", plug], ["plug_done", done]]:
		if pair[1].is_empty():
			items.erase(pair[0])
		else:
			items[pair[0]] = pair[1]
	machine["slot_item_state"] = items
	_write_machine(environment, machine)


func _new_plug(machine: Dictionary, run_state: RunState, now: int) -> Dictionary:
	return {"at": now, "pace": Plug.pace(run_state.seed_value, int(machine.get("spin_count", 0)), now)}


func _seat_plug(machine: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var block := _plug_block(machine, run_state)
	if not block.is_empty():
		return {"handled": true, "message": block}
	_set_plug(machine, environment, _new_plug(machine, run_state, GameModule.deterministic_time_msec(run_state, {})))
	return _slot_active_item_result(Plug.ID, "seat_payday_plug", "The plug is in. Trip it before the breaker goes.", environment, [Plug.ID], 0)


func _resolve_plug(machine: Dictionary, run_state: RunState, environment: Dictionary, ui_state: Dictionary) -> Dictionary:
	var now := GameModule.deterministic_time_msec(run_state, ui_state)
	var plug := Plug.live(machine)
	var bet := int(StateScript.selected_bet(machine).get("total_credits", 2))
	if plug.is_empty():
		var block := _plug_block(machine, run_state)
		if block.is_empty() and not run_state.inventory.has(Plug.ID):
			block = "You need a Payday Plug."
		if not block.is_empty():
			return _empty_slot_result(Plug.ID, environment, block)
		_set_plug(machine, environment, _new_plug(machine, run_state, now))
		var seated := Sleight.result(self, run_state, environment, Plug.ID, bet, 0, {"grade": Sight.CLEAN}, "The plug is in. Trip it before the breaker goes.", {"inventory_remove": [Plug.ID]})
		seated["host_apply_result"] = true
		return seated
	var band := Plug.band(Plug.level(plug, now))
	var verdict := Sight.judge(Token.eyes(run_state, environment), now, now, Plug.KEY, 160)
	var pay := int(Plug.pays(bet)[band]) if band >= 0 and band < 3 and verdict.grade != Sight.CAUGHT else 0
	var message := "The hopper dumps $%d into the tray." % pay
	var sound := "coin_flood" if band == 0 else "coin_flood_big"
	var base: int = Plug.FIZZLE_HEAT if band < 0 else Plug.BLOWN_HEAT if band == 3 else Plug.HEAT[band]
	if verdict.grade == Sight.CAUGHT:
		message = "The camera saw the box. The attendant pulls it out."
		sound = "cheat_caught"
	elif band < 0:
		message = "Not enough charge. The machine shrugs it off."
		sound = "cheat_breaker"
	elif band == 3:
		message = "The breaker tripped. The box is scrap."
		sound = "cheat_breaker"
	var result := Sleight.result(self, run_state, environment, Plug.ID, bet, base, verdict, message,
		{"bankroll_delta": pay, "story": {"won": pay > 0, "plug_band": band, "payout": pay}})
	_set_plug(machine, environment, {}, {"at": now, "band": band, "pay": pay, "verdict": Sleight.show_verdict(verdict.merged({"at": now}, true), result),
		"beat": Sleight.beat("plug:%d" % now, sound)})
	result["host_apply_result"] = true
	return result


func resolve(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	return resolve_with_context(action_id, stake, run_state, environment, rng, {})


func _machine_game_resolve_proposal(action_id: String, stake: int, run_snapshot: Dictionary, rng_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot)
	var proposal_rng := RngStream.new()
	proposal_rng.restore(rng_snapshot)
	var result := _machine_game_resolve_candidate(action_id, stake, candidate, proposal_rng, ui_state, false)
	var input_fingerprint := ReplayScript.input_fingerprint(action_id, stake, run_snapshot, rng_snapshot, ui_state)
	return ReplayScript.resolution(input_fingerprint, result.duplicate(true), candidate, proposal_rng)


func _machine_game_resolve_candidate(action_id: String, stake: int, candidate: RunState, proposal_rng: RngStream, ui_state: Dictionary = {}, compact_pinball_response: bool = true) -> Dictionary:
	var result: Dictionary
	if action_id == "slot_handpay_acknowledge":
		var acknowledgement := _slot_handpay_acknowledgement_proposal(candidate.current_environment)
		if bool(acknowledgement.get("ok", false)):
			_write_machine(candidate.current_environment, (acknowledgement.get("machine", {}) as Dictionary).duplicate(true), false)
			result = (acknowledgement.get("result", {}) as Dictionary).duplicate(true)
		else:
			result = _empty_slot_result("slot_handpay_acknowledge", candidate.current_environment, "The attendant acknowledgement is unavailable or already receipted.")
	else:
		result = resolve_with_context(action_id, stake, candidate, candidate.current_environment, proposal_rng, ui_state.duplicate(true))
		if bool(result.get("ok", false)) and bool(result.get("host_apply_result", false)):
			result["machine_game_proposal_requires_apply"] = true
	if compact_pinball_response and str(result.get("slot_bonus_family", "")) == "pinball" and not bool(result.get("slot_bonus_complete", false)):
		# The sealed candidate owns the full board.
		var step: Dictionary = (result.get("slot_bonus_step", {}) as Dictionary).duplicate(false)
		step.erase("active_bonus")
		result["slot_bonus_step"] = step
	return result


func _machine_game_wager_cost_proposal(action_id: String, stake: int, run_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot)
	var cost := _machine_game_wager_cost_candidate(action_id, stake, candidate, ui_state)
	return ReplayScript.wager_proposal(cost, action_id, stake, run_snapshot, ui_state)


func _machine_game_wager_cost_candidate(action_id: String, stake: int, candidate: RunState, ui_state: Dictionary = {}) -> int:
	return wager_cost_for_context(action_id, stake, candidate, candidate.current_environment, ui_state.duplicate(true))


func _machine_game_authority_evidence(candidate: RunState, action_id: String, stake: int, ui_state: Dictionary = {}) -> Dictionary:
	if candidate == null:
		return {}
	var environment := candidate.current_environment
	var machine := ReplayScript.table_state(_peek_machine(environment))
	var environment_evidence := {
		"id": str(environment.get("id", "")),
		"archetype_id": str(environment.get("archetype_id", "")),
		"kind": str(environment.get("kind", "")),
		"tier": int(environment.get("tier", 0)),
		"turns": int(environment.get("turns", 0)),
		"economic_profile": _copy_dict(environment.get("economic_profile", {})),
		"security_profile": _copy_dict(environment.get("security_profile", {})),
		"local_narrative_flags": _copy_dict(environment.get("local_narrative_flags", {})),
		"scenario_sequence_state": _copy_dict(environment.get("scenario_sequence_state", {})),
	}
	return {
		"version": 1,
		"game_id": get_id(),
		"state_key": _machine_state_key(environment),
		"action_id": action_id,
		"stake": maxi(0, stake),
		"account_checkpoint": candidate.action_authority_checkpoint_fingerprint(),
		"bankroll": candidate.bankroll,
		"grand_casino_chips": candidate.grand_casino_chips,
		"rng_seed": candidate.rng_seed,
		"rng_state": candidate.rng_state,
		"simulation_msec": candidate.simulation_msec,
		"game_clock_minutes": candidate.game_clock_minutes,
		"challenge_modifiers": candidate.challenge_modifiers(),
		"tutorial_run": candidate.is_tutorial_run(),
		"challenge_cheats_disabled": candidate.challenge_cheat_actions_disabled(),
		"suspicion": candidate.suspicion.duplicate(true),
		"suspicion_level": candidate.suspicion_level(),
		"drunk_level": candidate.drunk_level,
		"alcoholic_level": candidate.alcoholic_level,
		"baseline_luck": candidate.baseline_luck,
		"effective_luck": candidate.effective_luck(),
		"active_item_id": candidate.active_item_id,
		"item_effects": _slot_cross_game_item_effects(candidate, machine, action_id == Token.ACTION),
		"security_risk_bonus": candidate.security_risk_bonus("cheat"),
		"pit_boss_watch": candidate.pit_boss_watch_status(environment),
		"environment": environment_evidence,
		"machine": machine,
		"ui_state": ui_state,
	}


func _machine_game_uses_native_pinball_evidence(candidate: RunState) -> bool:
	var machine := _peek_machine(candidate.current_environment)
	var bonus: Variant = machine.get("active_bonus")
	return bonus is Dictionary and str(bonus.get("family", "")) == "pinball"


func _machine_game_runtime_checkpoint(candidate: RunState) -> Dictionary:
	if candidate == null:
		return {}
	var machine := BonusRecoveryScript.machine_view(_peek_machine(candidate.current_environment), definition)
	if BonusRecoveryScript.recovery_required(machine, definition):
		return {}
	var active: Dictionary = machine.get("active_bonus", {}) if typeof(machine.get("active_bonus", {})) == TYPE_DICTIONARY else {}
	if str(active.get("family", "")) != "pinball":
		return {}
	return {
		"active_bonus": active.duplicate(true),
		"runtime": GameModuleRegistry.pinball_family.feature_script.runtime_transaction_checkpoint(active),
	}


func _machine_game_runtime_restore(checkpoint: Dictionary) -> bool:
	if checkpoint.is_empty():
		return true
	var active: Dictionary = checkpoint.get("active_bonus", {}) if typeof(checkpoint.get("active_bonus", {})) == TYPE_DICTIONARY else {}
	var runtime_checkpoint: Dictionary = checkpoint.get("runtime", {}) if typeof(checkpoint.get("runtime", {})) == TYPE_DICTIONARY else {}
	return GameModuleRegistry.pinball_family.feature_script.restore_runtime_transaction_checkpoint(active, runtime_checkpoint)


func _machine_game_host_needs_auto_tick(surface_time_msec: int, run_state: RunState, environment: Dictionary) -> bool:
	return surface_needs_auto_tick({"surface_time_msec": surface_time_msec, "drunk_scaled_surface_time_msec": surface_time_msec}, run_state, environment)


func resolve_with_context(action_id: String, _stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, _ui_state: Dictionary = {}) -> Dictionary:
	if _bonus_recovery_required(_peek_machine(environment)):
		return _empty_slot_result(action_id, environment, BonusRecoveryScript.recovery_message())
	var machine: Dictionary = _ensure_machine_state(run_state, environment, rng)
	var normalized_action := _normalize_action(action_id)
	if normalized_action.begins_with("slot_bonus_"):
		# _ensure_machine_state returns a private, current-schema candidate.
		var bonus_resolved: Dictionary = resolver.resolve_bonus_action_owned(machine, normalized_action, rng, definition, environment, run_state, _slot_cross_game_item_effects(run_state, machine, false), _ui_state)
		var bonus_machine_value: Variant = bonus_resolved.get("machine", machine)
		var bonus_machine: Dictionary = bonus_machine_value as Dictionary if typeof(bonus_machine_value) == TYPE_DICTIONARY else machine
		if not StateScript.active_bonus_incomplete(bonus_machine):
			bonus_machine.erase("slot_bonus_watchdog_since_msec")
		# A free feature must never queue a paid wager on completion.
		_stop_paid_auto(bonus_machine)
		_schedule_bonus_auto(bonus_machine, _ui_state, run_state)
		_write_machine(environment, bonus_machine)
		var bonus_result_value: Variant = bonus_resolved.get("result", {})
		return _cabinet_result(bonus_result_value, environment) if bonus_result_value is Dictionary else {}
	if normalized_action == Plug.ID:
		return _resolve_plug(machine, run_state, environment, _ui_state)
	if not Plug.live(machine).is_empty():
		return _empty_slot_result(normalized_action, environment, "Trip the plug first.")
	if normalized_action != "spin" and normalized_action != Token.ACTION:
		return _empty_slot_result(normalized_action, environment, "That slot action is not available.")
	var selected_bet: Dictionary = StateScript.selected_bet(machine)
	# Normalize once at the final machine write.
	var resolved: Dictionary = resolver.resolve_spin(FunctionOptions.SlotResolveOptions.from({
		"machine": machine,
		"action_id": normalized_action,
		"selected_bet": selected_bet,
		"rng": rng,
		"definition": definition,
		"environment": environment,
		"normalize_machine": false,
		"audit_metrics_mode": false,
		"run_state": run_state,
		"item_effects": _slot_cross_game_item_effects(run_state, machine, true) if normalized_action == Token.ACTION else _spin_item_effects(run_state, machine),
		"ui_state": _ui_state,
	}))
	var resolved_machine_value: Variant = resolved.get("machine", machine)
	var resolved_machine: Dictionary = resolved_machine_value as Dictionary if typeof(resolved_machine_value) == TYPE_DICTIONARY else machine
	resolved = _apply_tutorial_first_night_match(resolved, resolved_machine, normalized_action, run_state)
	resolved_machine_value = resolved.get("machine", resolved_machine)
	if typeof(resolved_machine_value) == TYPE_DICTIONARY:
		resolved_machine = resolved_machine_value as Dictionary
	if _slot_feature_pending(resolved_machine):
		resolved_machine = _mark_slot_feature_pending(resolved_machine, GameModule.deterministic_time_msec(run_state, _ui_state))
	elif resolved_machine.get("slot_celebration_tier") in ["jackpot", "grand"]:
		_stop_paid_auto(resolved_machine)
	elif bool(resolved_machine.get("slot_autoplay_active", false)):
		resolved_machine["slot_autoplay_next_msec"] = _slot_autoplay_next_msec(resolved_machine, _ui_state, run_state)
	_schedule_bonus_auto(resolved_machine, _ui_state, run_state)
	_write_machine(environment, resolved_machine)
	var result_value: Variant = resolved.get("result", {})
	return _cabinet_result(result_value, environment) if result_value is Dictionary else {}


func _spin_item_effects(run_state: RunState, machine: Dictionary) -> Dictionary:
	var effects := _slot_cross_game_item_effects(run_state, machine, false)
	if run_state != null:
		effects["slot_nudge_perfect_msec_bonus"] = run_state.item_effect_total("slot_nudge_perfect_msec_bonus", get_family(), "cheat")
	return effects


func _apply_tutorial_first_night_match(resolved: Dictionary, machine: Dictionary, action_id: String, run_state: RunState) -> Dictionary:
	if run_state == null or action_id != "spin" or not run_state.is_tutorial_run():
		return resolved
	var friendly_net := maxi(0, int(run_state.challenge_modifiers().get("tutorial_first_slot_net", 0)))
	if friendly_net <= 0 or maxi(0, int(machine.get("spin_count", 0))) != 1:
		return resolved
	var adjusted := resolved.duplicate(true)
	var result := _copy_dict(adjusted.get("result", {}))
	if not bool(result.get("ok", false)):
		return resolved
	var stake_cost := maxi(0, int(result.get("slot_stake_cost", result.get("stake", 0))))
	var payout := stake_cost + friendly_net
	var deltas := _copy_dict(result.get("deltas", {}))
	deltas["bankroll_delta"] = friendly_net
	var story_log := _copy_array(deltas.get("story_log", []))
	if not story_log.is_empty() and typeof(story_log[story_log.size() - 1]) == TYPE_DICTIONARY:
		var story := _copy_dict(story_log[story_log.size() - 1])
		story["bankroll_delta"] = friendly_net
		story["currency_delta"] = friendly_net
		story["payout"] = payout
		story["classification"] = "tutorial_match"
		story["outcome_id"] = "tutorial_first_night_match"
		story["tutorial_first_night_match"] = true
		story_log[story_log.size() - 1] = story
	deltas["story_log"] = story_log
	deltas["messages"] = ["The First Night match adds $%d, leaving this spin $%d ahead." % [payout, friendly_net]]
	result["deltas"] = deltas
	result["bankroll_delta"] = friendly_net
	result["message"] = str(deltas["messages"][0])
	result["messages"] = deltas["messages"]
	result["won"] = true
	result["slot_net"] = friendly_net
	result["slot_payout"] = payout
	result["slot_classification"] = "tutorial_match"
	result["slot_outcome_id"] = "tutorial_first_night_match"
	result["tutorial_first_night_match"] = true
	var adjusted_machine := machine.duplicate(true)
	adjusted_machine["last_net"] = friendly_net
	adjusted_machine["last_payout"] = payout
	adjusted_machine["last_classification"] = "tutorial_match"
	adjusted_machine["last_outcome_id"] = "tutorial_first_night_match"
	adjusted["machine"] = adjusted_machine
	adjusted["result"] = result
	return adjusted


func wager_cost_for_context(action_id: String, _stake: int, run_state: RunState, environment: Dictionary, _ui_state: Dictionary = {}) -> int:
	var normalized_action := _normalize_action(action_id)
	if normalized_action.begins_with("slot_bonus_") or normalized_action in [Token.ACTION, Plug.ID, "slot_bet", "slot_auto_toggle", "slot_handpay_acknowledge"]:
		return 0
	var machine: Dictionary = _query_machine(run_state, environment, "slot_cost")
	var selected: Dictionary = StateScript.selected_bet(machine)
	if normalized_action == "spin" and int(machine.get("free_spins", 0)) > 0:
		return 0
	return maxi(0, int(selected.get("total_credits", 2)))


func minimum_wager_return_for_context(action_id: String, _stake: int, wager_cost: int, run_state: RunState, environment: Dictionary, _ui_state: Dictionary = {}) -> int:
	if _normalize_action(action_id) != "spin" or wager_cost <= 0:
		return 0
	var machine := _query_machine(run_state, environment, "slot_minimum_return")
	var item_effects := _slot_cross_game_item_effects(run_state, machine, false)
	var guaranteed_return := maxi(0, int(item_effects.get("loss_reduction", 0)))
	if str(machine.get("format_id", "")) == "classic_3_reel":
		var refund_percent := maxi(0, int(item_effects.get("slot_three_reel_loss_refund_percent", 0)))
		if refund_percent > 0:
			guaranteed_return += mini(wager_cost, maxi(1, int(round(float(wager_cost) * float(refund_percent) / 100.0))))
	return mini(wager_cost, guaranteed_return)


func _stop_paid_auto(machine: Dictionary) -> void:
	machine["slot_autoplay_active"] = false
	machine["slot_autoplay_next_msec"] = 0


func _schedule_bonus_auto(machine: Dictionary, ui_state: Dictionary, run_state: RunState) -> void:
	if not StateScript.buffalo_reels_active(machine):
		machine.erase("slot_bonus_auto_paused")
	if _buffalo_bonus_auto_action(machine).is_empty():
		machine.erase("slot_bonus_auto_next_msec")
	else:
		machine["slot_bonus_auto_next_msec"] = _slot_bonus_auto_next_msec(machine, ui_state, run_state)


func environment_runtime_tick(run_state: RunState, environment: Dictionary, rng: RngStream, now_msec: int) -> Dictionary:
	var machine: Dictionary = _ensure_machine_state(run_state, environment, rng)
	if machine.is_empty() or not bool(machine.get("slot_autoplay_active", false)):
		return {"handled": false}
	if StateScript.active_bonus_incomplete(machine):
		var paused_family := _slot_active_bonus_family(machine)
		machine = _mark_slot_feature_pending(machine, now_msec)
		_write_machine(environment, machine)
		return {
			"handled": true,
			"message": "Autoplay paused for %s bonus." % paused_family.capitalize(),
			"attention": true,
			"audio_cue": _slot_feature_audio_cue(machine),
			"audio_cue_volume_db": _slot_feature_audio_volume_db(machine),
		}
	if wager_cost_for_context("spin", 0, run_state, environment) > run_state.wager_capacity_for_game(get_id(), environment):
		machine["slot_autoplay_active"] = false
		machine["slot_autoplay_next_msec"] = 0
		_write_machine(environment, machine)
		return {"handled": true, "message": "Autoplay paused. Choose a smaller bet to keep playing."}
	machine["slot_autoplay_next_msec"] = now_msec + _slot_autoplay_delay_msec(machine)
	_write_machine(environment, machine)
	var selected_bet: Dictionary = StateScript.selected_bet(machine)
	var resolved: Dictionary = resolver.resolve_spin(FunctionOptions.SlotResolveOptions.from({
		"machine": machine,
		"action_id": "spin",
		"selected_bet": selected_bet,
		"rng": rng,
		"definition": definition,
		"environment": environment,
		"normalize_machine": false,
		"audit_metrics_mode": false,
		"run_state": run_state,
		"item_effects": _slot_cross_game_item_effects(run_state, machine, false),
		"ui_state": {},
		"include_presentation_payload": false,
	}))
	var resolved_machine_value: Variant = resolved.get("machine", machine)
	var resolved_machine: Dictionary = resolved_machine_value as Dictionary if typeof(resolved_machine_value) == TYPE_DICTIONARY else machine
	var feature_pending := _slot_feature_pending(resolved_machine)
	if feature_pending:
		resolved_machine = _mark_slot_feature_pending(resolved_machine, now_msec)
	elif resolved_machine.get("slot_celebration_tier") in ["jackpot", "grand"]:
		_stop_paid_auto(resolved_machine)
	else:
		resolved_machine["slot_autoplay_active"] = true
		resolved_machine["slot_autoplay_next_msec"] = now_msec + _slot_autoplay_delay_msec(resolved_machine)
	_write_machine(environment, resolved_machine)
	var result_value: Variant = resolved.get("result", {})
	var result: Dictionary = result_value as Dictionary if typeof(result_value) == TYPE_DICTIONARY else {}
	if feature_pending:
		result["slot_pending_feature"] = true
	return {
		"handled": true,
		"result": result,
		"message": "Slot feature ready. Open the machine to play it.",
		"attention": feature_pending,
		"audio_cue": _slot_feature_audio_cue(resolved_machine) if feature_pending else "",
		"audio_cue_volume_db": _slot_feature_audio_volume_db(resolved_machine) if feature_pending else -1.0,
	}


func _slot_feature_pending(machine: Dictionary) -> bool:
	return StateScript.active_bonus_incomplete(machine)


func wager_activity_incomplete(run_state: RunState, environment: Dictionary, _ui_state: Dictionary = {}) -> bool:
	return StateScript.active_bonus_incomplete(_read_machine(environment))


func _mark_slot_feature_pending(machine: Dictionary, now_msec: int) -> Dictionary:
	var marked := machine.duplicate(true)
	marked["slot_autoplay_active"] = false
	marked["slot_autoplay_next_msec"] = 0
	marked["slot_pending_feature_alert"] = true
	marked["slot_pending_feature_alert_msec"] = maxi(0, now_msec)
	return marked


func _arm_lucky_reel_grease(machine: Dictionary, environment: Dictionary) -> Dictionary:
	var item_state: Dictionary = _copy_dict(machine.get("slot_item_state", {}))
	item_state["lucky_reel_grease_spins"] = 10
	item_state["lucky_reel_grease_target"] = 3
	item_state["lucky_reel_grease_near_misses"] = 0
	item_state["lucky_reel_grease_failed_nudge_heat_bonus"] = 14
	machine["slot_item_state"] = item_state
	_write_machine(environment, machine)
	return _slot_active_item_result(
		LUCKY_REEL_GREASE_ITEM_ID,
		"arm_lucky_reel_grease",
		"For ten spins, grease brings more reel teases and gives you longer to nudge after the bell. Misses draw extra heat.",
		environment,
		[LUCKY_REEL_GREASE_ITEM_ID],
		0
	)


func _load_cold_quarters(machine: Dictionary, environment: Dictionary) -> Dictionary:
	var item_state: Dictionary = _copy_dict(machine.get("slot_item_state", {}))
	item_state["cold_quarters_charges"] = maxi(6, int(item_state.get("cold_quarters_charges", 0)))
	item_state["cold_quarter_heat_reduction"] = 6
	machine["slot_item_state"] = item_state
	_write_machine(environment, machine)
	return _slot_active_item_result(
		COLD_QUARTERS_ITEM_ID,
		"load_cold_quarters",
		"Six Cold Quarters are ready for nudges on this cabinet.",
		environment,
		[COLD_QUARTERS_ITEM_ID],
		0
	)


func _arm_split_reel_note(machine: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var item_state: Dictionary = _copy_dict(machine.get("slot_item_state", {}))
	item_state["split_reel_note_armed"] = true
	item_state["split_reel_note_perfect_msec_bonus"] = 55
	item_state["split_reel_note_close_msec_bonus"] = 90
	machine["slot_item_state"] = item_state
	_write_machine(environment, machine)
	var heat_delta := 0
	if run_state != null:
		var watch_status: Dictionary = run_state.pit_boss_watch_status(environment)
		if bool(watch_status.get("watched", false)):
			heat_delta = 6
	var message := "Split-Reel Note gives you longer to nudge after the bell."
	if heat_delta > 0:
		message += " Staff catch the move."
	return _slot_active_item_result(
		SPLIT_REEL_NOTE_ITEM_ID,
		"arm_split_reel_note",
		message,
		environment,
		[SPLIT_REEL_NOTE_ITEM_ID],
		heat_delta
	)


func _arm_cumquat_sandwich(machine: Dictionary, environment: Dictionary) -> Dictionary:
	if not resolver.machine_has_feature_entry(machine, definition):
		return {
			"handled": true,
			"environment_changed": false,
			"message": "This cabinet has no bonus to force.",
		}
	var item_state: Dictionary = _copy_dict(machine.get("slot_item_state", {}))
	if bool(item_state.get("cumquat_force_bonus_pending", false)):
		return {
			"handled": true,
			"environment_changed": false,
			"message": "A bonus is already forced on this cabinet.",
		}
	item_state["cumquat_force_bonus_pending"] = true
	item_state["cumquat_force_bonus_item_id"] = CUMQUAT_SANDWICH_ITEM_ID
	machine["slot_item_state"] = item_state
	_write_machine(environment, machine)
	var practice: bool = environment.get("id") == "practice_slot" \
		and bool(environment.get("local_narrative_flags", {}).get("practice_session", false))
	return _slot_active_item_result(
		CUMQUAT_SANDWICH_ITEM_ID,
		"arm_cumquat_sandwich",
		"Bonus on the next paid spin. You can reuse the sandwich in practice." if practice else "The next slot spin forces a bonus.",
		environment,
		[] if practice else [CUMQUAT_SANDWICH_ITEM_ID],
		0
	)


func _slot_active_item_result(item_id: String, action_id: String, message: String, environment: Dictionary, inventory_remove: Array, suspicion_delta: int) -> Dictionary:
	var deltas := GameModule.empty_result_deltas()
	deltas["inventory_remove"] = inventory_remove.duplicate()
	deltas["suspicion_delta"] = maxi(0, suspicion_delta)
	deltas["messages"] = [message]
	deltas["story_log"] = [{
		"type": "active_item",
		"game_id": get_id(),
		"item_id": item_id,
		"action_id": action_id,
		"inventory_remove": inventory_remove.duplicate(),
		"suspicion_delta": maxi(0, suspicion_delta),
		"environment_id": str(environment.get("id", "")),
	}]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "active_item",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "active_item",
		"stake": 0,
		"deltas": deltas,
		"won": false,
		"environment_id": str(environment.get("id", "")),
		"message": message,
	})
	result["host_apply_result"] = true
	return {
		"handled": true,
		"environment_changed": true,
		"result": result,
		"message": message,
	}


func _query_machine(run_state: RunState, environment: Dictionary, rng_salt: String) -> Dictionary:
	var machine := _peek_machine(environment)
	if not machine.is_empty() and int(machine.get("schema_version", 0)) == StateScript.SCHEMA_VERSION:
		return machine
	return _ensure_machine_state(run_state, environment, run_state.create_rng(rng_salt) if run_state != null else null)


func _table_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	return _ensure_machine_state(run_state, environment, run_state.create_rng("slot_authority_state") if run_state != null else null)


func _table_state_preview(_run_state: RunState, environment: Dictionary) -> Dictionary:
	return _peek_machine(environment)


func _update_environment_table(environment: Dictionary, machine: Dictionary) -> void:
	_write_machine(environment, machine, false)


func _empty_slot_result(action_id: String, environment: Dictionary, text: String) -> Dictionary:
	return GameModule.build_action_result({
		"ok": false,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "unknown",
		"stake": 0,
		"environment_id": str(environment.get("id", "")),
		"message": text,
	})


func _normalize_action(action_id: String) -> String:
	match action_id:
		"slot_spin", "spin":
			return "spin"
		"slot_counterfeit", "counterfeit":
			return Token.ACTION
		_:
			return action_id


func _slot_autoplay_next_msec(machine: Dictionary, ui_state: Dictionary, run_state: RunState = null) -> int:
	var base_msec := _surface_timing_msec(ui_state)
	if base_msec <= 0:
		base_msec = GameModule.deterministic_time_msec(run_state, ui_state)
	return base_msec + _slot_autoplay_delay_msec(machine)


func _slot_bonus_auto_next_msec(machine: Dictionary, ui_state: Dictionary, run_state: RunState = null) -> int:
	var base_msec := _surface_timing_msec(ui_state)
	if base_msec <= 0:
		base_msec = GameModule.deterministic_time_msec(run_state, ui_state)
	return base_msec + _slot_bonus_auto_delay_msec(machine)


func _slot_bonus_auto_delay_msec(machine: Dictionary) -> int:
	var plan: Dictionary = machine.get("slot_animation_plan", {})
	var spring: Dictionary = plan.get("spring", {})
	var minimum := int(spring.get("end", 0)) + 1250 if not spring.is_empty() else 900
	var reveal := _slot_spin_reveal_msec(plan)
	for lock: Dictionary in machine.get("active_bonus", {}).get("last_lock_events", []):
		reveal = maxi(reveal, int(lock.get("reveal_start_msec", 0)))
	return mini(BUFFALO_AUTOPLAY_MAX_DELAY_MSEC, maxi(minimum, reveal + _bonus_readout_msec(machine, 320)))


func _bonus_readout_msec(machine: Dictionary, normal: int) -> int:
	match PresentationScript.bonus_event(machine.get("active_bonus", {})):
		"free_games", "hold_and_spin":
			return BONUS_INTRO_MSEC
		"reset", "retrigger":
			return BONUS_EXTRA_MSEC
	return normal


func _slot_bonus_has_no_live_work(active: Dictionary, ui_state: Dictionary) -> bool:
	var family := str(active.get("family", ""))
	if family == "pinball":
		var status: Dictionary = GameModuleRegistry.pinball_family.feature_script.live_status(active)
		var active_count := maxi(0, int(status.get("active_ball_count", 0)))
		var balls_remaining := maxi(0, int(status.get("balls_remaining", active.get("remaining_steps", 0))))
		var remaining_steps := maxi(0, int(status.get("remaining_steps", balls_remaining + active_count)))
		return balls_remaining <= 0 and active_count <= 0 and remaining_steps <= 0
	if family == "buffalo":
		var mode := str(active.get("mode", ""))
		if mode == "hold_and_spin":
			var locks: Array = active.get("locks", [])
			var max_cells := maxi(0, int(active.get("max_cells", 0)))
			return int(active.get("remaining_steps", active.get("respins_remaining", 0))) <= 0 or int(active.get("respins_remaining", active.get("remaining_steps", 0))) <= 0 or (max_cells > 0 and locks.size() >= max_cells)
		if mode == "free_games":
			return int(active.get("remaining_steps", 0)) <= 0
		if mode == "wheel":
			return not bool(active.get("trophy_pick_active", false)) and int(active.get("remaining_steps", 0)) <= 0
	return int(active.get("remaining_steps", 0)) <= 0


func _buffalo_bonus_auto_action(machine: Dictionary) -> String:
	if not StateScript.buffalo_reels_active(machine) or not StateScript.auto_enabled(machine):
		return ""
	return "" if _slot_bonus_has_no_live_work(machine.active_bonus, {}) else "slot_bonus_launch"


func _surface_timing_msec(ui_state: Dictionary) -> int:
	return maxi(0, int(ui_state.get("drunk_scaled_surface_time_msec", ui_state.get("surface_time_msec", 0))))
