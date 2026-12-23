class_name SlotResolver
extends RefCounted


const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

const MathScript := preload("res://scripts/games/slots/slot_rng_math.gd")
const StateScript := preload("res://scripts/games/slots/slot_machine_state.gd")
const HeatScript := preload("res://scripts/games/slots/slot_heat.gd")
const BonusRecoveryScript := preload("res://scripts/games/slots/slot_bonus_recovery.gd")
const PinballScript := preload("res://scripts/games/slots/slot_family_pinball.gd")
const BuffaloScript := preload("res://scripts/games/slots/slot_family_buffalo.gd")

const SPIN_ACTION := "spin"
const Token := preload("res://scripts/games/slots/slot_token.gd")
const BONUS_WATCHDOG_ACTION := "slot_bonus_watchdog"
const HOST_APPLY_FLAG := "host_apply_result"
const WIN_REVEAL_BEAT_SEC := 0.18
const BUFFALO_BONUS_MAX_ANIMATION_MSEC := 10000
var pinball
var buffalo


func _init() -> void:
	pinball = PinballScript.new()
	buffalo = BuffaloScript.new()


func machine_has_feature_entry(machine: Dictionary, definition: Dictionary) -> bool:
	var family = _family_hook(str(machine.get("type_id", "pinball")))
	if family == null:
		return false
	return not _feature_entry_for_family(machine, family, definition, false).is_empty()


func resolve_spin(options: FunctionOptions.SlotResolveOptions) -> Dictionary:
	var machine: Dictionary = options.values.get("machine", {})
	var action_id := str(options.values.get("action_id", ""))
	var selected_bet: Dictionary = options.values.get("selected_bet", {})
	var rng: RngStream = options.values.get("rng") as RngStream
	var definition: Dictionary = options.values.get("definition", {})
	var environment: Dictionary = options.values.get("environment", {})
	var normalize_machine := bool(options.values.get("normalize_machine", true))
	var audit_metrics_mode := bool(options.values.get("audit_metrics_mode", false))
	var run_state: RunState = options.values.get("run_state") as RunState
	var item_effects: Dictionary = options.values.get("item_effects", {})
	var ui_state: Dictionary = options.values.get("ui_state", {})
	var include_presentation_payload := bool(options.values.get("include_presentation_payload", true))
	if normalize_machine:
		machine = StateScript.normalize(machine)
	var normalized_action := _normalize_action(action_id)
	var resolved_item_effects: Dictionary = item_effects.duplicate(false) if not include_presentation_payload else item_effects.duplicate(true)
	var family_id := str(machine.get("type_id", "pinball"))
	var family = _family_hook(family_id)
	var stake := maxi(1, int(selected_bet.get("total_credits", 2)))
	var bet_id := str(selected_bet.get("id", "bet_2"))
	if normalized_action == Token.ACTION:
		return _resolve_nudge(machine, ui_state, family, rng, definition, environment, run_state, resolved_item_effects)
	if normalized_action != SPIN_ACTION:
		return _blocked_result(machine, normalized_action, stake, environment, "Unknown slot action.")
	if StateScript.active_bonus_incomplete(machine):
		return _blocked_result(machine, normalized_action, stake, environment, "Finish the active bonus first.")
	var free_spin := int(machine.get("free_spins", 0)) > 0 and normalized_action == SPIN_ACTION
	var stake_cost := 0 if free_spin else stake
	machine.erase("token_armed")
	machine.erase("nudge_armed_msec")
	machine.erase("token_cooldown")
	if free_spin:
		machine["free_spins"] = maxi(0, int(machine.get("free_spins", 0)) - 1)

	var entry: Dictionary = {}
	var grid: Array = []
	var stops: Array = []
	var previous_grid: Array = [] if audit_metrics_mode or not include_presentation_payload else JsonCoerceScript._copy_array(machine.get("last_grid", []))
	entry = _select_entry(machine, family, definition, rng, free_spin, resolved_item_effects)
	entry = _apply_lucky_reel_grease_entry(machine, family, definition, rng, entry, normalized_action, stake_cost)
	entry = _apply_cumquat_sandwich_entry(machine, family, definition, entry, normalized_action, stake_cost, free_spin)
	if audit_metrics_mode and family_id == "pinball":
		grid = StateScript.blank_grid(int(machine.get("reel_count", 3)), int(machine.get("row_count", 1)))
	else:
		var reel_strips_value: Variant = machine.get("reel_strips", [])
		var reel_strips: Array = reel_strips_value as Array if typeof(reel_strips_value) == TYPE_ARRAY else []
		stops = MathScript.pick_reel_stops(reel_strips, rng)
		grid = MathScript.project_grid(
			reel_strips,
			stops,
			int(machine.get("reel_count", 3)),
			int(machine.get("row_count", 1))
		)
	grid = family.force_outcome_symbols(machine, grid, entry, rng, definition)
	var classification := str(entry.get("classification", "zero_loss"))
	var side_effects: Dictionary = _derive_grid_side_effects(machine, grid, family_id, stake, entry, definition)
	var side_grid: Variant = side_effects.get("grid", grid)
	grid = side_grid as Array if audit_metrics_mode and typeof(side_grid) == TYPE_ARRAY else JsonCoerceScript._copy_array(side_grid)
	var feature_triggered: bool = family.opens_feature(classification)
	var active_bonus: Dictionary = {}
	var headline_payout := 0
	if not feature_triggered:
		headline_payout = _grid_payout_for_family(family, grid, stake, stake_cost, machine, definition, entry)
	var spring := {}
	if (classification == "near_miss" or feature_triggered) and headline_payout == 0 and not free_spin \
			and include_presentation_payload and not audit_metrics_mode and not entry.has("preserve_active_bonus") \
			and (run_state == null or not run_state.challenge_cheat_actions_disabled()):
		spring = Token.offer(machine, entry, resolved_item_effects, stops)
		if not spring.is_empty():
			Token.set_symbols(grid, entry, family_id == "buffalo", feature_triggered)
			machine["slot_bonus_trigger_revealed"] = false
	var immediate_payout := 0
	machine["last_grid"] = grid
	if family_id == "buffalo" and normalized_action == SPIN_ACTION and stake_cost > 0:
		buffalo.record_paid_spin(machine, bet_id, feature_triggered)
		buffalo.advance_grand_prize(machine, stake_cost, stake, bet_id)
	if feature_triggered:
		var preserved_bonus: Dictionary = JsonCoerceScript._copy_dict(entry.get("preserve_active_bonus", {}))
		if not preserved_bonus.is_empty():
			active_bonus = preserved_bonus
		elif family_id == "pinball":
			active_bonus = family.open_feature(machine, stake, rng, definition, resolved_item_effects)
		else:
			active_bonus = family.open_feature(machine, entry, stake, rng, definition)
		machine["active_bonus"] = active_bonus
		machine["last_bonus_total"] = maxi(0, int(active_bonus.get("feature_total", active_bonus.get("pending_award", 0))))
		machine["last_bonus_mode"] = str(active_bonus.get("mode", classification))
		machine["last_bonus_complete"] = false
	else:
		immediate_payout += headline_payout
		machine["active_bonus"] = {"active": false, "complete": true}
		machine["last_bonus_total"] = 0
		machine["last_bonus_mode"] = ""
		machine["last_bonus_complete"] = false

	var base_bankroll_delta := immediate_payout - stake_cost
	var cross_effects: Dictionary = _slot_resolve_cross_effects(immediate_payout, stake, stake_cost, base_bankroll_delta, false, normalized_action, run_state, definition, environment, machine, resolved_item_effects)
	var luck_payout_bonus := int(cross_effects.get("luck_payout_bonus", 0))
	var item_payout_bonus := int(cross_effects.get("item_payout_bonus", 0))
	var item_loss_reduction := int(cross_effects.get("item_loss_reduction", 0))
	var slot_loss_refund := int(cross_effects.get("slot_loss_refund", 0))
	if luck_payout_bonus + item_payout_bonus > 0:
		immediate_payout = maxi(1, immediate_payout + luck_payout_bonus + item_payout_bonus)
	var bankroll_delta := immediate_payout - stake_cost
	if item_loss_reduction > 0 and bankroll_delta < 0:
		bankroll_delta = mini(0, bankroll_delta + item_loss_reduction)
	if slot_loss_refund > 0 and bankroll_delta < 0:
		immediate_payout += slot_loss_refund
		bankroll_delta = mini(0, bankroll_delta + slot_loss_refund)
	var suspicion_delta := int(cross_effects.get("suspicion_delta", 0))
	var security_bankroll_delta := int(cross_effects.get("security_bankroll_delta", 0))
	if security_bankroll_delta != 0:
		bankroll_delta += security_bankroll_delta
	var finalized_classification := _final_classification(classification, immediate_payout, stake_cost, feature_triggered)
	var win_attribution: Dictionary = {}
	if include_presentation_payload:
		win_attribution = _win_attribution(machine, grid, family_id, finalized_classification, immediate_payout, stake, stake_cost, feature_triggered, active_bonus, side_effects, entry)
		_capture_previous_result(machine)
		_apply_win_attribution(machine, win_attribution)
	else:
		machine["previous_result_payout"] = int(machine.get("last_payout", 0))
		machine["previous_result_net"] = int(machine.get("last_net", 0))
		machine["previous_result_classification"] = str(machine.get("last_classification", "idle"))
		machine["previous_result_reason"] = str(machine.get("slot_win_reason", ""))
	machine["spin_count"] = maxi(0, int(machine.get("spin_count", 0))) + 1
	machine["coin_in"] = maxi(0, int(machine.get("coin_in", 0))) + stake_cost
	machine["coin_out"] = maxi(0, int(machine.get("coin_out", 0))) + immediate_payout
	machine["reel_stops"] = stops.duplicate(true)
	machine["last_previous_grid"] = previous_grid
	machine["last_grid"] = grid
	machine["last_reels"] = stops.duplicate(true)
	machine["last_payout"] = immediate_payout
	machine["last_net"] = bankroll_delta
	machine["last_stake_cost"] = stake_cost
	machine["last_line_payout"] = headline_payout
	machine["last_classification"] = finalized_classification
	machine["last_outcome_id"] = str(entry.get("id", classification))
	if audit_metrics_mode:
		return {
			"machine": machine,
			"result": {
				"ok": true,
				"bankroll_delta": bankroll_delta,
				"slot_outcome_id": str(entry.get("id", "")),
				"slot_classification": finalized_classification,
				"slot_payout": immediate_payout,
				"slot_stake": stake,
				"slot_stake_cost": stake_cost,
				"slot_feature_triggered": feature_triggered,
				"slot_active_bonus": active_bonus.duplicate(true),
				"slot_gold_conversion": bool(side_effects.get("conversion", false)),
			},
		}
	if not include_presentation_payload:
		machine["last_tease_events"] = []
		machine.erase("slot_animation_plan")
		machine.erase("slot_reel_stop_times")
		machine.erase("slot_reel_timeline")
		machine["slot_animation_id"] = ""
		machine["slot_animation_duration_msec"] = 0
		machine["slot_animation_started_msec"] = 0
		machine["slot_bonus_start_time"] = 0.0
		return {
			"machine": machine,
			"result": _offscreen_spin_result(machine, entry, stake, stake_cost, immediate_payout, bankroll_delta, feature_triggered, environment, cross_effects),
		}
	machine["last_tease_events"] = [{"type": "near_miss", "banner": "SO CLOSE"}] if classification == "near_miss" else []
	var animation_plan := _animation_plan(machine, finalized_classification, active_bonus, win_attribution, {}, spring)
	if feature_triggered:
		active_bonus["animation_duration_msec"] = int(animation_plan.get("feature_duration_msec", 0))
		machine["active_bonus"] = active_bonus
		machine["slot_bonus_trigger_revealed"] = false
	_apply_animation_plan_to_machine(machine, animation_plan)
	var result: Dictionary = _spin_result(FunctionOptions.SlotSpinResultOptions.from({
		"machine": machine,
		"entry": entry,
		"action_id": normalized_action,
		"stake": stake,
		"stake_cost": stake_cost,
		"payout": immediate_payout,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"environment": environment,
		"animation_plan": animation_plan,
		"feature_triggered": feature_triggered,
		"active_bonus": active_bonus,
		"side_effects": side_effects,
		"free_spin": free_spin,
		"cross_effects": cross_effects,
		"include_presentation_payload": include_presentation_payload,
	}))
	return {"machine": StateScript.normalize(machine) if normalize_machine else machine, "result": result}


# The paid spin already owns the stake, stops, item effects and natural
# result. Only its unplayed bonus can change. Ignoring the spring costs
# nothing and never invokes this path.
func _resolve_nudge(machine: Dictionary, ui: Dictionary, family, rng: RngStream, definition: Dictionary, environment: Dictionary, run_state: RunState, effects: Dictionary) -> Dictionary:
	var stake := int(machine.get("last_stake_cost", 0))
	if stake <= 0 or not Token.can_press(machine, ui) or (run_state != null and run_state.challenge_cheat_actions_disabled()):
		return _blocked_result(machine, Token.ACTION, 0, environment, "Wait for the reel tease.")
	var hit := Token.sample(machine.slot_animation_plan.spring, int(ui.nudge_ms))
	var caught: bool = hit.skill_outcome == "perfect"
	var natural := StateScript.active_bonus_incomplete(machine)
	hit["busted"] = natural and not caught
	hit["seen"] = Token.Sight.watching(Token.eyes(run_state, environment), GameModule.deterministic_time_msec(run_state, ui), Token.SHOVE)
	var spec: Dictionary = machine.slot_animation_plan.spring
	var buffalo_game: bool = machine.type_id == "buffalo"
	var entry := {"id":"nudge_miss", "classification":"zero_loss"}
	var grid: Array = machine.last_grid.duplicate(true)
	var bonus := {}
	if caught:
		if natural:
			entry = {"id":machine.last_outcome_id, "classification":machine.last_classification}
			# The host replays this move, so the live bonus stays untouched.
			bonus = (machine.active_bonus as Dictionary).duplicate(true)
			if hit.again:
				hit["extra"] = Token.sweeten(bonus)
		else:
			entry = _feature_entry_for_family(machine, family, definition, false, rng)
			if entry.is_empty():
				return _blocked_result(machine, Token.ACTION, 0, environment, "No bonus on this reel.")
			if buffalo_game:
				# Reset the streak without advancing the Grand or paying another spin.
				buffalo.record_paid_spin(machine, str(StateScript.selected_bet(machine).id), true)
			Token.set_symbols(grid, entry, buffalo_game, true)
			machine["last_grid"] = grid
			bonus = family.open_feature(machine, entry, stake, rng, definition) if buffalo_game else family.open_feature(machine, stake, rng, definition, effects)
		entry["id"] = "nudge_hit"
	else:
		Token.set_symbols(grid, entry, buffalo_game, false)
		machine.erase("slot_pending_feature_alert")
		machine.erase("slot_pending_feature_alert_msec")
		machine.erase("slot_bonus_watchdog_since_msec")
	machine["active_bonus"] = bonus if caught else {"active": false, "complete": true}
	machine["last_bonus_mode"] = str(bonus.get("mode", ""))
	machine["last_bonus_total"] = int(bonus.get("feature_total", 0))
	machine["last_bonus_complete"] = false
	machine["last_grid"] = grid
	machine["last_outcome_id"] = entry.id
	machine["last_classification"] = entry.classification
	machine["last_tease_events"] = [hit]
	machine["slot_bonus_trigger_revealed"] = false
	machine.erase("slot_animation_resume_elapsed_msec")
	var win := _win_attribution(machine, grid, machine.type_id, entry.classification, 0, stake, 0, caught, bonus, {}, entry)
	_apply_win_attribution(machine, win)
	var plan := _animation_plan(machine, entry.classification, bonus, win, hit, Token.encore(spec, bonus) if caught else {})
	if caught:
		bonus["animation_duration_msec"] = int(plan.feature_duration_msec)
	HeatScript.apply_token_heat(machine, effects, hit)
	var costs := _slot_resolve_cross_effects(0, stake, 0, 0, true, Token.ACTION, run_state, definition, environment, machine, effects)
	var delta := int(costs.security_bankroll_delta)
	hit["heat"] = int(costs.suspicion_delta)
	hit["security_cost"] = delta
	_apply_animation_plan_to_machine(machine, plan)
	machine["last_net"] = int(machine.last_net) + delta
	var result := _spin_result(FunctionOptions.SlotSpinResultOptions.from({
		"machine": machine, "entry": entry, "action_id": Token.ACTION, "stake": stake, "stake_cost": 0,
		"payout": 0, "bankroll_delta": delta, "suspicion_delta": costs.suspicion_delta,
		"environment": environment, "animation_plan": plan, "feature_triggered": caught,
		"active_bonus": bonus, "token_event": hit, "cross_effects": costs,
	}))
	return {"machine": machine, "result": result}


func _offscreen_spin_result(machine: Dictionary, entry: Dictionary, stake: int, stake_cost: int, payout: int, bankroll_delta: int, feature_triggered: bool, environment: Dictionary, cross_effects: Dictionary) -> Dictionary:
	var classification := str(machine.get("last_classification", "zero_loss"))
	var environment_id := str(environment.get("id", ""))
	var story_entry := _compact_story_receipt({
		"type": "game_action",
		"slot_event": "slot_spin",
		"game_id": "slot",
		"action_id": "spin",
		"family": str(machine.get("type_id", "")),
		"format_id": str(machine.get("format_id", "")),
		"outcome_id": str(entry.get("id", "")),
		"classification": classification,
		"stake_cost": stake_cost,
		"payout": payout,
		"bankroll_delta": bankroll_delta,
		"currency": "cash",
		"currency_delta": bankroll_delta,
		"luck_payout_bonus": int(cross_effects.get("luck_payout_bonus", 0)),
		"item_payout_bonus": int(cross_effects.get("item_payout_bonus", 0)),
		"item_loss_reduction": int(cross_effects.get("item_loss_reduction", 0)),
		"slot_loss_refund": int(cross_effects.get("slot_loss_refund", 0)),
		"environment_id": environment_id,
	})
	return {
		"ok": true,
		"type": "game_action",
		"source_id": "slot",
		"game_id": "slot",
		"action_id": "spin",
		"action_kind": "legal",
		"stake": stake,
		"environment_id": environment_id,
		"environment_archetype_id": str(environment.get("archetype_id", "")),
		"message": "",
		"won": payout > stake_cost or feature_triggered,
		"host_apply_result": true,
		"deltas": {"bankroll_delta": bankroll_delta, "story_log": [story_entry]},
		"slot_outcome_id": str(entry.get("id", "")),
		"slot_classification": classification,
		"slot_payout": payout,
		"slot_stake": stake,
		"slot_stake_cost": stake_cost,
		"slot_net": bankroll_delta,
		"slot_feature_triggered": feature_triggered,
		"slot_luck_payout_bonus": int(cross_effects.get("luck_payout_bonus", 0)),
		"slot_item_payout_bonus": int(cross_effects.get("item_payout_bonus", 0)),
		"slot_item_loss_reduction": int(cross_effects.get("item_loss_reduction", 0)),
		"slot_loss_refund": int(cross_effects.get("slot_loss_refund", 0)),
		"slot_luck_win_chance_ignored": true,
	}


# Keep owned history through the bonus step.
func resolve_bonus_action_owned(machine: Dictionary, action_id: String, rng: RngStream, definition: Dictionary, environment: Dictionary = {}, run_state: RunState = null, item_effects: Dictionary = {}, ui_state: Dictionary = {}) -> Dictionary:
	machine = BonusRecoveryScript.machine_view(machine, definition)
	if BonusRecoveryScript.recovery_required(machine, definition):
		var rejected := _zero_result(machine, action_id, environment, BonusRecoveryScript.recovery_message())
		rejected["ok"] = false
		rejected["host_apply_result"] = false
		return {"machine": machine, "result": rejected}
	machine = StateScript.normalize_owned(machine)
	var normalized_action := _normalize_bonus_action(action_id)
	var active_before: Dictionary = JsonCoerceScript._copy_dict(machine.get("active_bonus", {}))
	if active_before.is_empty() or not bool(active_before.get("active", false)):
		return {
			"machine": machine,
			"result": _zero_result(machine, action_id, environment, "No bonus is active."),
		}
	var family_id := str(active_before.get("family", machine.get("type_id", "pinball")))
	var family = _family_hook_strict(family_id)
	if family == null:
		return {
			"machine": machine,
			"result": _zero_result(machine, action_id, environment, "Unknown bonus family: %s." % family_id),
		}
	var bonus_ui_state: Dictionary = ui_state.duplicate(true)
	bonus_ui_state["slot_item_effects"] = item_effects.duplicate(true)
	var step: Dictionary = family.step_bonus(machine, normalized_action, rng, definition, bonus_ui_state)
	_apply_bonus_step_display(machine, family_id, active_before, step)
	var complete := bool(step.get("complete", false))
	var award := maxi(0, int(step.get("award", 0)))
	# Settle the pinball total only when the feature ends.
	if family_id == "pinball" and not complete:
		award = 0
		step["award"] = 0
	if complete and award <= 0:
		award = _bonus_completion_award_from_step(step)
		if award > 0:
			step["award"] = award
	var luck_payout_bonus := 0
	var item_payout_bonus := 0
	var first_bonus_item_award := 0
	var pinball_momentum_hit_count := maxi(0, int(step.get("pinball_momentum_hit_count", 0))) if family_id == "pinball" else 0
	var pinball_momentum_bonus := maxi(0, int(step.get("pinball_momentum_bonus", 0))) if family_id == "pinball" else 0
	if award > 0:
		luck_payout_bonus = run_state.luck_payout_bonus(maxi(1, int(active_before.get("stake", 1))), true) if run_state != null else 0
		item_payout_bonus = int(item_effects.get("win_bonus", 0)) + int(item_effects.get("payout_delta", 0))
	if luck_payout_bonus + item_payout_bonus > 0:
		award = maxi(1, award + luck_payout_bonus + item_payout_bonus)
		step["award"] = award
		step["luck_payout_bonus"] = luck_payout_bonus
		step["item_payout_bonus"] = item_payout_bonus
	if award > 0:
		first_bonus_item_award = _slot_first_bonus_item_award(machine, award, item_effects)
		if first_bonus_item_award > 0:
			award += first_bonus_item_award
			step["award"] = award
			step["slot_first_bonus_item_award"] = first_bonus_item_award
	if pinball_momentum_bonus > 0:
		award += pinball_momentum_bonus
		step["award"] = award
	if complete:
		machine["coin_out"] = maxi(0, int(machine.get("coin_out", 0))) + award
		machine["last_bonus_complete"] = true
		machine["last_payout"] = award
		machine["last_net"] = award
		var bonus_win: Dictionary = _bonus_win_attribution(active_before, step, award)
		_apply_win_attribution(machine, bonus_win)
		var bonus_plan: Dictionary = _bonus_step_animation_plan(machine, active_before, step, bonus_win, true) if _bonus_step_uses_reel_animation(family_id, active_before, step) else _bonus_completion_animation_plan(machine, bonus_win)
		var replay_duration := maxi(0, int(step.get("replay_duration_msec", 0)))
		if replay_duration > 0:
			bonus_plan["duration_msec"] = maxi(int(bonus_plan.get("duration_msec", 0)), replay_duration)
			bonus_plan["feature_duration_msec"] = maxi(int(bonus_plan.get("feature_duration_msec", 0)), replay_duration)
		if family_id == "buffalo":
			bonus_plan = _cap_buffalo_animation_plan(machine, bonus_plan)
		machine["slot_animation_id"] = str(bonus_plan.get("id", ""))
		machine["slot_animation_duration_msec"] = int(bonus_plan.get("duration_msec", 0))
		machine["slot_animation_started_msec"] = 0
		machine["slot_animation_plan"] = bonus_plan.duplicate(true)
		machine["slot_reel_stop_times"] = JsonCoerceScript._copy_array(bonus_plan.get("reel_stop_times", []))
		machine["slot_reel_timeline"] = JsonCoerceScript._copy_array(bonus_plan.get("reel_timeline", []))
		machine["slot_bonus_start_time"] = float(bonus_plan.get("bonus_start_time", 0.0))
		var bonus_state: Dictionary = JsonCoerceScript._copy_dict(machine.get("bonus_state", {}))
		bonus_state["feature_completions"] = maxi(0, int(bonus_state.get("feature_completions", 0))) + 1
		var bet_id := str(active_before.get("bet_id", "bet_2"))
		var buckets: Dictionary = JsonCoerceScript._copy_dict(bonus_state.get("per_bet", {}))
		var bucket: Dictionary = JsonCoerceScript._copy_dict(buckets.get(bet_id, {}))
		bucket["feature_completion_count"] = maxi(0, int(bucket.get("feature_completion_count", 0))) + 1
		buckets[bet_id] = bucket
		bonus_state["per_bet"] = buckets
		machine["bonus_state"] = bonus_state
		var completed_active: Dictionary = _finalize_bonus_completion_state(machine, active_before, step, award)
		if family_id == "buffalo" and int(completed_active.get("grand_prize_awarded", 0)) > 0:
			buffalo.reset_grand_prize(machine, maxi(1, int(active_before.get("stake", 1))), bet_id)
	var message := str(step.get("message", "Bonus advances."))
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = award
	deltas["messages"] = [message]
	deltas["story_log"] = [_compact_story_receipt({
		"type": "game_action",
		"slot_event": "slot_bonus_step",
		"game_id": "slot",
		"family": family_id,
		"action_id": action_id,
		"mode": str(active_before.get("mode", "")),
		"complete": complete,
		"watchdog": normalized_action == BONUS_WATCHDOG_ACTION,
		"payout": award,
		"luck_payout_bonus": luck_payout_bonus,
		"item_payout_bonus": item_payout_bonus,
		"slot_first_bonus_item_award": first_bonus_item_award,
		"pinball_momentum_hit_count": pinball_momentum_hit_count,
		"pinball_momentum_bonus": pinball_momentum_bonus,
		"bankroll_delta": award,
		"currency": "cash",
		"currency_delta": award,
		"suspicion_delta": 0,
		"won": award > 0,
		"environment_id": str(environment.get("id", "")),
	})]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": "slot",
		"game_id": "slot",
		"action_id": action_id,
		"action_kind": "bonus",
		"stake": 0,
		"deltas": deltas,
		"won": award > 0,
		"environment_id": str(environment.get("id", "")),
		"message": message,
	})
	result[HOST_APPLY_FLAG] = true
	result["slot_bonus_step"] = step
	result["slot_bonus_complete"] = complete
	result["slot_bonus_award"] = award
	result["slot_bonus_family"] = family_id
	result["pinball_momentum_hit_count"] = pinball_momentum_hit_count
	result["pinball_momentum_bonus"] = pinball_momentum_bonus
	if family_id == "pinball" and pinball_momentum_hit_count > 0:
		result["surface_audio_cue"] = "pinball_bumper_pop"
		result["surface_audio_context"] = {
			"action": "pinball_bumper_pop",
			"volume_db": -5.5,
			"pitch": clampf(0.96 + minf(0.18, float(pinball_momentum_hit_count) * 0.035), 0.96, 1.14),
			"hit_count": pinball_momentum_hit_count,
			"bonus": pinball_momentum_bonus,
		}
	elif family_id == "pinball" and award > 0 and complete:
		result["surface_audio_cue"] = "pinball_money_ding"
		result["surface_audio_context"] = {
			"action": "pinball_money_ding",
			"volume_db": -4.5,
			"pitch": clampf(0.98 + minf(0.18, float(award) / 140.0), 0.98, 1.16),
		}
	result["slot_animation_id"] = str(machine.get("slot_animation_id", ""))
	result["slot_animation_duration_msec"] = int(machine.get("slot_animation_duration_msec", 0))
	result["slot_reel_timeline"] = JsonCoerceScript._copy_array(machine.get("slot_reel_timeline", []))
	result["slot_reel_stop_times"] = JsonCoerceScript._copy_array(machine.get("slot_reel_stop_times", []))
	result["slot_luck_payout_bonus"] = luck_payout_bonus
	result["slot_item_payout_bonus"] = item_payout_bonus
	result["slot_first_bonus_item_award"] = first_bonus_item_award
	result["slot_luck_win_chance_ignored"] = true
	result["slot_bonus_watchdog"] = normalized_action == BONUS_WATCHDOG_ACTION
	if complete:
		result.merge(_result_win_fields(machine), true)
	return {"machine": StateScript.normalize_owned(machine), "result": result}


func _bonus_completion_award_from_step(step: Dictionary) -> int:
	var active: Dictionary = JsonCoerceScript._copy_dict(step.get("active_bonus", {}))
	return maxi(maxi(maxi(0, int(active.get("awarded", 0))), int(active.get("feature_total", 0))), int(active.get("pending_award", 0)))


func _finalize_bonus_completion_state(machine: Dictionary, active_before: Dictionary, step: Dictionary, award: int) -> Dictionary:
	var completed_active: Dictionary = JsonCoerceScript._copy_dict(step.get("active_bonus", {}))
	if completed_active.is_empty():
		completed_active = active_before.duplicate(true)
	var visual_total := maxi(maxi(maxi(0, award), int(completed_active.get("awarded", 0))), maxi(int(completed_active.get("feature_total", 0)), int(completed_active.get("pending_award", 0))))
	completed_active["active"] = false
	completed_active["complete"] = true
	completed_active["visual_replay"] = false
	completed_active["awarded"] = visual_total
	completed_active["feature_total"] = visual_total
	completed_active["pending_award"] = visual_total
	completed_active["remaining_steps"] = 0
	completed_active["balls_remaining"] = 0
	completed_active["active_ball_count"] = 0
	completed_active["launch_in_progress"] = false
	completed_active["respins_remaining"] = 0
	machine["last_bonus_replay"] = completed_active.duplicate(true)
	machine["last_bonus_total"] = visual_total
	machine["last_bonus_mode"] = str(completed_active.get("mode", active_before.get("mode", "")))
	machine["active_bonus"] = {"active": false, "complete": true}
	machine["slot_bonus_trigger_revealed"] = false
	machine["slot_pending_feature_alert"] = false
	machine.erase("slot_pending_feature_alert_msec")
	machine.erase("slot_bonus_watchdog_since_msec")
	step["active_bonus"] = completed_active.duplicate(true)
	return completed_active


func _grid_payout_for_family(family, grid: Array, stake: int, stake_cost: int, machine: Dictionary, definition: Dictionary, entry: Dictionary) -> int:
	# Each family attributes wins through its own payout rules.
	if family != null and family.has_method("grid_payout_for_entry"):
		return maxi(0, int(family.grid_payout_for_entry(grid, stake, stake_cost, machine, definition, entry)))
	if family != null and family.has_method("grid_payout"):
		return maxi(0, int(family.grid_payout(grid, stake, stake_cost, machine, definition)))
	return maxi(0, int(family.payout_for(entry, stake, stake_cost, machine, definition)))


func _select_entry(machine: Dictionary, family, definition: Dictionary, rng: RngStream, free_spin: bool, item_effects: Dictionary = {}) -> Dictionary:
	if str(machine.get("type_id", "")) == "buffalo":
		var bet_id := str(JsonCoerceScript._copy_dict(machine.get("bet_ladder", {})).get("selected_id", "bet_2"))
		var bonus_state: Dictionary = JsonCoerceScript._copy_dict(machine.get("bonus_state", {}))
		var buckets: Dictionary = JsonCoerceScript._copy_dict(bonus_state.get("per_bet", {}))
		var bucket: Dictionary = JsonCoerceScript._copy_dict(buckets.get(bet_id, {}))
		if not free_spin and BuffaloScript.spins_left(machine) == 1:
			bucket["must_hit_ready"] = false
			bucket["must_hit_meter"] = 100
			buckets[bet_id] = bucket
			bonus_state["per_bet"] = buckets
			bonus_state["must_hit_forces"] = maxi(0, int(bonus_state.get("must_hit_forces", 0))) + 1
			machine["bonus_state"] = bonus_state
			var table: Array = family.outcome_table(machine, definition, free_spin)
			for entry_value in table:
				var entry: Dictionary = entry_value
				if str(entry.get("id", "")) == "free_games":
					entry["forced_by_meter"] = true
					return entry.duplicate(true)
	return MathScript.weighted_pick(_slot_item_adjusted_outcome_table(machine, family, definition, free_spin, item_effects), rng)


func _slot_item_adjusted_outcome_table(machine: Dictionary, family, definition: Dictionary, free_spin: bool, item_effects: Dictionary) -> Array:
	var table: Array = family.outcome_table(machine, definition, free_spin)
	if free_spin:
		return table
	var feature_bonus_percent := maxi(0, int(item_effects.get("slot_feature_weight_bonus_percent", 0)))
	var reel_win_percent := clampi(int(item_effects.get("slot_reel_win_weight_percent", 100)), 0, 1000)
	if feature_bonus_percent <= 0 and reel_win_percent == 100:
		return table
	var result: Array = []
	for entry_value in table:
		var entry: Dictionary = JsonCoerceScript._copy_dict(entry_value)
		var base_weight := maxi(0, int(entry.get("weight", 0)))
		var classification := str(entry.get("classification", ""))
		if base_weight <= 0:
			result.append(entry)
			continue
		if family != null and bool(family.opens_feature(classification)):
			entry["weight"] = maxi(1, int(round(float(base_weight) * float(100 + feature_bonus_percent) / 100.0)))
			entry["slot_item_weight_adjusted"] = true
		elif classification in ["replay", "ldw", "true_win"]:
			entry["weight"] = maxi(1, int(round(float(base_weight) * float(reel_win_percent) / 100.0)))
			entry["slot_item_weight_adjusted"] = true
		result.append(entry)
	return result


func _apply_cumquat_sandwich_entry(machine: Dictionary, family, definition: Dictionary, entry: Dictionary, action_id: String, stake_cost: int, free_spin: bool) -> Dictionary:
	if action_id != SPIN_ACTION or stake_cost <= 0 or free_spin:
		return entry
	var item_state: Dictionary = JsonCoerceScript._copy_dict(machine.get("slot_item_state", {}))
	if not bool(item_state.get("cumquat_force_bonus_pending", false)):
		return entry
	var forced_entry: Dictionary = _feature_entry_for_family(machine, family, definition, free_spin)
	if forced_entry.is_empty():
		item_state.erase("cumquat_force_bonus_pending")
		item_state.erase("cumquat_force_bonus_item_id")
		item_state["cumquat_force_bonus_failed"] = true
		machine["slot_item_state"] = item_state
		return entry
	item_state.erase("cumquat_force_bonus_pending")
	item_state.erase("cumquat_force_bonus_item_id")
	item_state["cumquat_force_bonus_consumed_count"] = maxi(0, int(item_state.get("cumquat_force_bonus_consumed_count", 0))) + 1
	machine["slot_item_state"] = item_state
	forced_entry["forced_by_cumquat_sandwich"] = true
	return forced_entry


func _feature_entry_for_family(machine: Dictionary, family, definition: Dictionary, free_spin: bool, rng: RngStream = null) -> Dictionary:
	if family == null:
		return {}
	var table: Array = family.outcome_table(machine, definition, free_spin)
	var features := []
	for entry_value in table:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var classification := str(entry.get("classification", ""))
		if bool(family.opens_feature(classification)):
			if rng == null:
				return entry.duplicate(true)
			if int(entry.get("weight", 0)) > 0:
				features.append(entry)
	return MathScript.weighted_pick(features, rng) if not features.is_empty() else {}


func _apply_lucky_reel_grease_entry(machine: Dictionary, family, definition: Dictionary, rng: RngStream, entry: Dictionary, action_id: String, stake_cost: int) -> Dictionary:
	if action_id != SPIN_ACTION or stake_cost <= 0:
		return entry
	var item_state: Dictionary = JsonCoerceScript._copy_dict(machine.get("slot_item_state", {}))
	var remaining := maxi(0, int(item_state.get("lucky_reel_grease_spins", 0)))
	if remaining <= 0:
		item_state["lucky_reel_grease_last_tease"] = false
		machine["slot_item_state"] = item_state
		return entry
	var target := maxi(1, int(item_state.get("lucky_reel_grease_target", 3)))
	var current := clampi(int(item_state.get("lucky_reel_grease_near_misses", 0)), 0, target)
	var needed := maxi(0, target - current)
	var force_near_miss: bool = needed > 0 and rng.randi_range(1, remaining) <= needed
	var classification := str(entry.get("classification", "zero_loss"))
	var selected_opens_feature: bool = family != null and bool(family.opens_feature(classification))
	var adjusted: Dictionary = entry.duplicate(true)
	if force_near_miss and not selected_opens_feature:
		adjusted = _entry_for_classification(machine, family, definition, "near_miss")
		adjusted["lucky_reel_grease_forced"] = true
		current += 1
	adjusted["lucky_reel_grease_active"] = true
	remaining -= 1
	if remaining <= 0:
		item_state.erase("lucky_reel_grease_spins")
		item_state.erase("lucky_reel_grease_target")
		item_state.erase("lucky_reel_grease_near_misses")
	else:
		item_state["lucky_reel_grease_spins"] = remaining
		item_state["lucky_reel_grease_target"] = target
		item_state["lucky_reel_grease_near_misses"] = current
	item_state["lucky_reel_grease_last_tease"] = str(adjusted.get("classification", "")) == "near_miss"
	machine["slot_item_state"] = item_state
	return adjusted


func _derive_grid_side_effects(machine: Dictionary, grid: Array, family_id: String, stake: int, entry: Dictionary = {}, definition: Dictionary = {}) -> Dictionary:
	if family_id == "buffalo":
		return buffalo.apply_grid_side_effects(machine, grid, stake, entry, definition)
	return {
		"grid": grid,
		"pinball_count": MathScript.count_symbol(grid, "PINBALL"),
		"gold_token_count": 0,
		"lock_count": 0,
		"conversion": false,
		"conversion_award": 0,
	}


func _final_classification(classification: String, payout: int, stake_cost: int, feature_triggered: bool) -> String:
	if feature_triggered:
		return classification
	if classification == "near_miss":
		return "near_miss"
	if payout > stake_cost:
		return "true_win"
	if payout > 0 and payout <= stake_cost:
		return "ldw"
	return "zero_loss"


func _entry_for_classification(machine: Dictionary, family, definition: Dictionary, classification: String) -> Dictionary:
	var table: Array = family.outcome_table(machine, definition, false)
	for entry_value in table:
		var entry: Dictionary = entry_value
		if str(entry.get("classification", "")) == classification or str(entry.get("id", "")) == classification:
			return entry.duplicate(true)
	return {"id": classification, "classification": classification, "weight": 1, "payout": 0, "payout_multiplier": 0.0}


func _gold_tease_profile(machine: Dictionary, classification: String, win_attribution: Dictionary) -> Dictionary:
	if str(machine.get("type_id", "")) != "buffalo":
		return {}
	if str(win_attribution.get("symbol", "")) != "GOLD_TOKEN":
		return {}
	var cells: Array = _cells_sorted_by_reel(JsonCoerceScript._copy_array(win_attribution.get("cells", [])))
	if cells.is_empty():
		return {}
	var reel_count := maxi(1, int(machine.get("reel_count", 3)))
	var coin_count := mini(3, cells.size())
	var first_cell: Dictionary = JsonCoerceScript._copy_dict(cells[0])
	var first_reel := clampi(int(first_cell.get("reel", 0)), 0, reel_count - 1)
	var second_reel := mini(reel_count - 1, first_reel + 1)
	if cells.size() > 1:
		var second_cell: Dictionary = JsonCoerceScript._copy_dict(cells[1])
		second_reel = clampi(int(second_cell.get("reel", second_reel)), 0, reel_count - 1)
	var start_tease := clampi(first_reel + 1, 0, reel_count - 1)
	if coin_count >= 2:
		start_tease = mini(start_tease, second_reel)
	var tease_reels: Array = []
	for reel_index in range(start_tease, reel_count):
		tease_reels.append(reel_index)
	return {
		"symbol": "GOLD_TOKEN",
		"classification": classification,
		"coin_count": coin_count,
		"first_coin_reel": first_reel,
		"second_coin_reel": second_reel,
		"tease_reels": tease_reels,
	}


func _cells_sorted_by_reel(cells: Array) -> Array:
	var result: Array = JsonCoerceScript._copy_array(cells)
	result.sort_custom(func(a: Variant, b: Variant) -> bool:
		var cell_a: Dictionary = JsonCoerceScript._copy_dict(a)
		var cell_b: Dictionary = JsonCoerceScript._copy_dict(b)
		var reel_a := int(cell_a.get("reel", 0))
		var reel_b := int(cell_b.get("reel", 0))
		if reel_a == reel_b:
			return int(cell_a.get("row", 0)) < int(cell_b.get("row", 0))
		return reel_a < reel_b
	)
	return result


func _animation_plan(machine: Dictionary, classification: String, active_bonus: Dictionary, win_attribution: Dictionary, nudge: Dictionary = {}, spring: Dictionary = {}) -> Dictionary:
	var format_id := str(machine.get("format_id", "classic_3_reel"))
	var reel_count := maxi(1, int(machine.get("reel_count", 3)))
	var base := 0.86
	var step := 0.42
	var settle := 0.24
	if format_id == "line_5x3":
		base = 0.62
		step = 0.24
		settle = 0.20
	elif format_id == "video_feature":
		base = 0.48
		step = 0.14
		settle = 0.17
	var stop_times: Array = []
	var timeline: Array = []
	var tease_reel := reel_count - 1
	var shown := win_attribution
	if not spring.is_empty() and nudge.is_empty() and machine.type_id == "buffalo":
		# Only the two visible coins may influence the lead-in to the catch.
		shown = {"symbol":"GOLD_TOKEN", "cells":[{"reel":tease_reel-2,"row":int(machine.row_count)/2},
			{"reel":tease_reel-1,"row":int(machine.row_count)/2}]}
	var gold_tease: Dictionary = _gold_tease_profile(machine, classification, shown) if nudge.is_empty() else {}
	var gold_tease_reels: Array = JsonCoerceScript._copy_array(gold_tease.get("tease_reels", []))
	var gold_tease_lookup: Dictionary = {}
	for reel_value in gold_tease_reels:
		gold_tease_lookup[int(reel_value)] = true
	for reel_index in range(reel_count):
		var stop_time := base + step * float(reel_index)
		var tease := classification == "near_miss" and reel_index == tease_reel
		if not gold_tease.is_empty():
			tease = bool(gold_tease_lookup.get(reel_index, false))
		var peek := not spring.is_empty() and nudge.is_empty() and reel_index == tease_reel
		if peek:
			tease = true
		if tease:
			stop_time += 0.34 + 0.12 * float(int(gold_tease.get("coin_count", 1))) + 0.08 * float(reel_index)
		if not nudge.is_empty():
			# A press continues the moving drum. The other reels remain latched.
			stop_times.append(Token.SNAP_SEC if reel_index == tease_reel else 0.0)
			timeline.append({"reel": reel_index, "seated": true, "stop_time": stop_times.back(),
				"settle_end": maxf(Token.SNAP_SEC + Token.SETTLE_SEC + Token.RESULT_HOLD_SEC, int(spring.get("end", 0)) * 0.001 + 0.08) if reel_index == tease_reel else 0.0})
			continue
		if peek:
			var previous := float(timeline[-1].settle_end) if not timeline.is_empty() else 0.0
			Token.schedule(spring, maxf(previous, stop_time-0.55))
			stop_time = int(spring.end)*0.001 + Token.SNAP_SEC
		stop_times.append(stop_time)
		var spin_up_end := 0.16 + 0.025 * float(reel_index)
		var coast_end := int(spring.start)*0.001+0.17 if peek else stop_time
		var decel_start := maxf(spin_up_end + 0.10, coast_end - (0.68 if tease else 0.32))
		timeline.append({
			"reel": reel_index,
			"spin_up_start": 0.0,
			"spin_up_end": spin_up_end,
			"decel_start": decel_start,
			"coast_end": coast_end,
			"stop_time": stop_time,
			"settle_end": stop_time + settle,
			"tease": tease,
			"tease_symbol": str(gold_tease.get("symbol", "")),
			"tease_level": int(gold_tease.get("coin_count", 0)),
			"phase_order": ["spin_up", "spin", "tease_slow_roll" if tease else "decel", "settle"],
		})
	var last_stop := float(stop_times[stop_times.size() - 1]) if not stop_times.is_empty() else base
	var bonus_steps := maxi(0, int(active_bonus.get("total_steps", 0))) if not active_bonus.is_empty() else 0
	var total := float(timeline[-1].settle_end)
	var tier := str(win_attribution.get("tier", "none"))
	var celebration_duration := _celebration_duration_msec(tier)
	var celebration_start := total + WIN_REVEAL_BEAT_SEC
	if celebration_duration > 0:
		total += WIN_REVEAL_BEAT_SEC + float(celebration_duration) / 1000.0
	var feature_duration := 0
	if bonus_steps > 0:
		feature_duration = int(round(float(bonus_steps) * 720.0 + 900.0))
		total += float(feature_duration) / 1000.0
	var id := "%s:%d:%s" % [str(machine.get("machine_key", "")), int(machine.get("spin_count", 0)) + 1, classification]
	var plan := {
		"id": id,
		"duration_msec": int(ceil(total * 1000.0)),
		"reel_stop_times": stop_times,
		"reel_timeline": timeline,
		"bonus_start_time": last_stop + 0.40,
		"feature_duration_msec": feature_duration,
		"tease_active": not spring.is_empty() or classification == "near_miss" or not gold_tease.is_empty(),
		"tease_reel": tease_reel if not spring.is_empty() or classification == "near_miss" else int(gold_tease.get("first_coin_reel", -1)),
		"tease_reels": gold_tease_reels,
		"tease_coin_count": int(gold_tease.get("coin_count", 0)),
		"tease_first_coin_reel": int(gold_tease.get("first_coin_reel", -1)),
		"tease_second_coin_reel": int(gold_tease.get("second_coin_reel", -1)),
		"tease_text": str(win_attribution.get("reason", "")),
		"celebration_tier": tier,
		"celebration_start_msec": int(round(celebration_start * 1000.0)),
		"celebration_duration_msec": celebration_duration,
		"count_up_start_msec": int(round(celebration_start * 1000.0)),
		"count_up_end_msec": int(round(celebration_start * 1000.0)) + celebration_duration,
	}
	if not nudge.is_empty():
		plan["nudge"] = nudge
		plan["id"] = ("shove:" if nudge.get("again", false) else "nudge:") + id
	if not spring.is_empty():
		plan["spring"] = spring
	if not spring.is_empty() or not nudge.is_empty():
		plan["bonus_start_time"] = celebration_start
		plan["duration_msec"] = maxi(int(plan.duration_msec), ceili(celebration_start * 1000.0) + 100)
	return _cap_buffalo_animation_plan(machine, plan)


func _bonus_completion_animation_plan(machine: Dictionary, win_attribution: Dictionary) -> Dictionary:
	var tier := str(win_attribution.get("tier", "none"))
	var celebration_duration := _celebration_duration_msec(tier)
	var duration := maxi(900, celebration_duration + 300)
	var plan := {
		"id": "bonus:%s:%d" % [str(machine.get("machine_key", "")), int(machine.get("spin_count", 0))],
		"duration_msec": duration,
		"reel_stop_times": [],
		"reel_timeline": [],
		"bonus_start_time": 0.0,
		"feature_duration_msec": duration,
		"tease_active": false,
		"tease_reel": -1,
		"tease_text": "",
		"celebration_tier": tier,
		"celebration_start_msec": 80,
		"celebration_duration_msec": celebration_duration,
		"count_up_start_msec": 80,
		"count_up_end_msec": 80 + celebration_duration,
	}
	return _cap_buffalo_animation_plan(machine, plan)


func _bonus_step_uses_reel_animation(family_id: String, active_before: Dictionary, step: Dictionary) -> bool:
	if family_id != "buffalo" or JsonCoerceScript._copy_array(step.get("grid", [])).is_empty():
		return false
	var mode := str(active_before.get("mode", ""))
	return mode == "free_games" or mode == "hold_and_spin"


func _bonus_step_animation_plan(machine: Dictionary, active_before: Dictionary, step: Dictionary, win_attribution: Dictionary, completing: bool) -> Dictionary:
	var classification := str(step.get("classification", "bonus_step"))
	var plan: Dictionary = _animation_plan(machine, classification, {}, win_attribution)
	var step_active: Dictionary = JsonCoerceScript._copy_dict(step.get("active_bonus", {}))
	var step_index := maxi(1, int(step_active.get("step_index", int(active_before.get("step_index", 0)) + 1)))
	var id_prefix := "bonus" if completing else "bonus-step"
	plan["id"] = "%s:%s:%d:%d:%s" % [id_prefix, str(machine.get("machine_key", "")), int(machine.get("spin_count", 0)), step_index, classification]
	plan["feature_duration_msec"] = 0
	if completing:
		var spin_duration := maxi(900, int(plan.get("duration_msec", 0)))
		var reveal_count := JsonCoerceScript._copy_array(step_active.get("coin_reveals", [])).size()
		var collect_duration := 900 if int(step.get("coin_collect_total", step_active.get("coin_collect_total", 0))) > 0 else 450
		if reveal_count > 0:
			collect_duration = maxi(collect_duration, 520 + reveal_count * 170)
		var tier := str(win_attribution.get("tier", "feature"))
		var celebration_duration := _celebration_duration_msec(tier)
		var celebration_start := spin_duration + collect_duration
		plan["duration_msec"] = spin_duration + collect_duration + celebration_duration
		plan["feature_duration_msec"] = collect_duration + celebration_duration
		plan["coin_collect_start_msec"] = spin_duration
		plan["coin_collect_duration_msec"] = collect_duration
		plan["celebration_tier"] = tier
		plan["celebration_start_msec"] = celebration_start
		plan["celebration_duration_msec"] = celebration_duration
		plan["count_up_start_msec"] = celebration_start
		plan["count_up_end_msec"] = celebration_start + celebration_duration
	return _cap_buffalo_animation_plan(machine, plan)


func _cap_buffalo_animation_plan(machine: Dictionary, plan: Dictionary) -> Dictionary:
	if str(machine.get("type_id", "")) != "buffalo":
		return plan
	var duration := maxi(0, int(plan.get("duration_msec", 0)))
	if duration <= BUFFALO_BONUS_MAX_ANIMATION_MSEC:
		return plan
	plan["duration_msec"] = BUFFALO_BONUS_MAX_ANIMATION_MSEC
	if plan.has("feature_duration_msec"):
		plan["feature_duration_msec"] = mini(maxi(0, int(plan.get("feature_duration_msec", 0))), BUFFALO_BONUS_MAX_ANIMATION_MSEC)
	for key in ["celebration_start_msec", "count_up_start_msec", "count_up_end_msec"]:
		if plan.has(key):
			plan[key] = mini(maxi(0, int(plan.get(key, 0))), BUFFALO_BONUS_MAX_ANIMATION_MSEC)
	if plan.has("celebration_duration_msec"):
		var celebration_start := maxi(0, int(plan.get("celebration_start_msec", 0)))
		plan["celebration_duration_msec"] = mini(maxi(0, int(plan.get("celebration_duration_msec", 0))), maxi(0, BUFFALO_BONUS_MAX_ANIMATION_MSEC - celebration_start))
	if plan.has("coin_collect_duration_msec"):
		var collect_start := maxi(0, int(plan.get("coin_collect_start_msec", 0)))
		plan["coin_collect_duration_msec"] = mini(maxi(0, int(plan.get("coin_collect_duration_msec", 0))), maxi(0, BUFFALO_BONUS_MAX_ANIMATION_MSEC - collect_start))
	return plan


func _apply_animation_plan_to_machine(machine: Dictionary, plan: Dictionary) -> void:
	machine["slot_animation_id"] = str(plan.get("id", ""))
	machine["slot_animation_duration_msec"] = int(plan.get("duration_msec", 0))
	machine["slot_animation_started_msec"] = 0
	machine["slot_animation_plan"] = plan.duplicate(true)
	machine["slot_reel_stop_times"] = JsonCoerceScript._copy_array(plan.get("reel_stop_times", []))
	machine["slot_reel_timeline"] = JsonCoerceScript._copy_array(plan.get("reel_timeline", []))
	machine["slot_bonus_start_time"] = float(plan.get("bonus_start_time", 0.0))


func _apply_bonus_step_display(machine: Dictionary, family_id: String, active_before: Dictionary, step: Dictionary) -> void:
	var grid: Array = JsonCoerceScript._copy_array(step.get("grid", []))
	if grid.is_empty():
		return
	var previous_grid: Array = JsonCoerceScript._copy_array(machine.get("last_grid", []))
	machine["last_previous_grid"] = previous_grid
	machine["last_grid"] = grid
	var stops: Array = JsonCoerceScript._copy_array(step.get("reel_stops", []))
	if not stops.is_empty():
		machine["reel_stops"] = stops.duplicate(true)
		machine["last_reels"] = stops.duplicate(true)
	var classification := str(step.get("classification", "bonus_step"))
	machine["last_classification"] = classification
	machine["last_outcome_id"] = str(step.get("id", classification))
	machine["last_line_payout"] = maxi(0, int(step.get("spin_award", 0)))
	var entry: Dictionary = {
		"id": str(step.get("id", classification)),
		"classification": classification,
		"forced_placement": JsonCoerceScript._copy_dict(step.get("forced_placement", {})),
	}
	var attribution: Dictionary = _win_attribution(machine, grid, family_id, classification, int(step.get("spin_award", 0)), maxi(1, int(active_before.get("stake", 1))), 0, false, active_before, {}, entry)
	_apply_win_attribution(machine, attribution)
	if _bonus_step_uses_reel_animation(family_id, active_before, step) and not bool(step.get("complete", false)):
		_apply_animation_plan_to_machine(machine, _bonus_step_animation_plan(machine, active_before, step, attribution, false))


func _slot_first_bonus_item_award(machine: Dictionary, award: int, item_effects: Dictionary) -> int:
	var percent := maxi(0, int(item_effects.get("slot_first_bonus_bonus_percent", 0)))
	if percent <= 0 or award <= 0:
		return 0
	var bonus_state: Dictionary = JsonCoerceScript._copy_dict(machine.get("bonus_state", {}))
	if bool(bonus_state.get("neon_players_charm_used", false)):
		return 0
	var cap := maxi(1, int(item_effects.get("slot_first_bonus_bonus_cap", 40)))
	var bonus := mini(cap, maxi(1, int(round(float(award) * float(percent) / 100.0))))
	bonus_state["neon_players_charm_used"] = true
	machine["bonus_state"] = bonus_state
	return bonus


func _slot_resolve_cross_effects(payout: int, stake: int, stake_cost: int, bankroll_delta: int, is_cheat: bool, action_id: String, run_state: RunState, definition: Dictionary, environment: Dictionary, machine: Dictionary, item_effects: Dictionary) -> Dictionary:
	var effects := {
		"luck_payout_bonus": 0,
		"item_payout_bonus": 0,
		"item_loss_reduction": 0,
		"slot_loss_refund": 0,
		"suspicion_delta": 0,
		"security_bankroll_delta": 0,
		"security_message": "",
		"security_ended": false,
		"pit_boss_watched": false,
		"pit_boss_heat_bonus": 0,
	}
	var stake_basis := maxi(1, stake_cost if stake_cost > 0 else stake)
	# A nudge pays only the displayed result. Bonus winnings settle during play.
	if not is_cheat and payout > 0:
		if run_state != null:
			effects["luck_payout_bonus"] = run_state.luck_payout_bonus(stake_basis, true)
		else:
			effects["luck_payout_bonus"] = int(round(float(stake_basis) * float(item_effects.get("runtime_effective_luck", 0)) * 0.03))
		effects["item_payout_bonus"] = int(item_effects.get("win_bonus", 0)) + int(item_effects.get("payout_delta", 0))
	elif not is_cheat and bankroll_delta < 0:
		effects["item_loss_reduction"] = maxi(0, int(item_effects.get("loss_reduction", 0)))
	if not is_cheat and bankroll_delta < 0 and stake_cost > 0 and str(machine.get("format_id", "")) == "classic_3_reel":
		var refund_percent := clampi(int(item_effects.get("slot_three_reel_loss_refund_percent", 0)), 0, 100)
		if refund_percent > 0:
			effects["slot_loss_refund"] = mini(absi(bankroll_delta), maxi(1, int(round(float(stake_cost) * float(refund_percent) / 100.0))))
	if is_cheat:
		var heat: Dictionary = HeatScript.cheat_heat(action_id, stake_basis, run_state, definition, environment, item_effects)
		for key in heat.keys():
			effects[key] = heat[key]
	effects["slot_cold_quarter_used"] = bool(item_effects.get("slot_cold_quarter_used", false))
	effects["slot_cold_quarters_remaining"] = maxi(0, int(item_effects.get("slot_cold_quarters_remaining", 0)))
	effects["slot_grease_failed_nudge_heat_bonus_applied"] = maxi(0, int(item_effects.get("slot_grease_failed_nudge_heat_bonus_applied", 0)))
	return effects


func _spin_result(options: FunctionOptions.SlotSpinResultOptions) -> Dictionary:
	var machine: Dictionary = options.values.get("machine", {})
	var entry: Dictionary = options.values.get("entry", {})
	var action_id := str(options.values.get("action_id", ""))
	var stake := int(options.values.get("stake", 0))
	var stake_cost := int(options.values.get("stake_cost", 0))
	var payout := int(options.values.get("payout", 0))
	var bankroll_delta := int(options.values.get("bankroll_delta", 0))
	var suspicion_delta := int(options.values.get("suspicion_delta", 0))
	var environment: Dictionary = options.values.get("environment", {})
	var animation_plan: Dictionary = options.values.get("animation_plan", {})
	var feature_triggered := bool(options.values.get("feature_triggered", false))
	var active_bonus: Dictionary = options.values.get("active_bonus", {})
	var side_effects: Dictionary = options.values.get("side_effects", {})
	var free_spin := bool(options.values.get("free_spin", false))
	var token_event: Dictionary = options.values.get("token_event", {})
	var cross_effects: Dictionary = options.values.get("cross_effects", {})
	var include_presentation_payload := bool(options.values.get("include_presentation_payload", true))
	var classification := str(machine.get("last_classification", "zero_loss"))
	var grade := str(token_event.get("skill_outcome", ""))
	var accuracy := 100 if grade == "perfect" else 50 if grade == "close" else 0
	var margin := int(token_event.get("margin_msec", 0))
	var base_suspicion_delta := maxi(0, int(cross_effects.get("base_suspicion_delta", suspicion_delta)))
	var message := _message_for_spin(classification, payout, stake_cost, feature_triggered, active_bonus, token_event)
	var slot_loss_refund := int(cross_effects.get("slot_loss_refund", 0))
	if slot_loss_refund > 0:
		message = "%s Coin-Return Shim kicks back $%d." % [message, slot_loss_refund]
	if bool(cross_effects.get("slot_cold_quarter_used", false)):
		message = "%s A Cold Quarter chills the heat." % message
	var grease_heat_bonus := int(cross_effects.get("slot_grease_failed_nudge_heat_bonus_applied", 0))
	if grease_heat_bonus > 0:
		message = "%s Grease adds heat on a miss." % message
	var security_message := str(cross_effects.get("security_message", ""))
	if not security_message.is_empty():
		message = "%s %s" % [message, security_message]
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = bankroll_delta
	deltas["suspicion_delta"] = suspicion_delta
	deltas["messages"] = [message]
	deltas["ended"] = bool(cross_effects.get("security_ended", false))
	deltas["story_log"] = [_compact_story_receipt({
		"type": "game_action",
		"slot_event": "slot_spin",
		"game_id": "slot",
		"action_id": action_id,
		"family": str(machine.get("type_id", "")),
		"format_id": str(machine.get("format_id", "")),
		"outcome_id": str(entry.get("id", "")),
		"classification": classification,
		"stake_cost": stake_cost,
		"payout": payout,
		"bankroll_delta": bankroll_delta,
		"currency": "cash",
		"currency_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"luck_payout_bonus": int(cross_effects.get("luck_payout_bonus", 0)),
		"item_payout_bonus": int(cross_effects.get("item_payout_bonus", 0)),
		"item_loss_reduction": int(cross_effects.get("item_loss_reduction", 0)),
		"slot_loss_refund": slot_loss_refund,
		"slot_cold_quarter_used": bool(cross_effects.get("slot_cold_quarter_used", false)),
		"slot_grease_failed_nudge_heat_bonus": grease_heat_bonus,
		"security_bankroll_delta": int(cross_effects.get("security_bankroll_delta", 0)),
		"skill_outcome": grade,
		"skill_grade": grade,
		"skill_accuracy": accuracy,
		"skill_margin_msec": margin,
		"base_suspicion_delta": base_suspicion_delta,
		"pit_boss_watched": bool(cross_effects.get("pit_boss_watched", false)),
		"pit_boss_heat_bonus": int(cross_effects.get("pit_boss_heat_bonus", 0)),
		"environment_id": str(environment.get("id", "")),
	})]
	var result := GameModule.build_canonical_owned_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": "slot",
		"game_id": "slot",
		"action_id": action_id,
		"action_kind": "cheat" if action_id == Token.ACTION else "legal",
		"stake": stake,
		"deltas": deltas,
		"won": payout > stake_cost or feature_triggered,
		"environment_id": str(environment.get("id", "")),
		"message": message,
		"skill_outcome": grade,
		"skill_grade": grade,
		"skill_accuracy": accuracy,
		"skill_margin_msec": margin,
		"base_suspicion_delta": base_suspicion_delta,
		"skill_security_pressure_checked": action_id == Token.ACTION,
		"security_message": security_message,
	})
	result[HOST_APPLY_FLAG] = true
	result["slot_outcome_id"] = str(entry.get("id", ""))
	result["slot_classification"] = classification
	result["slot_payout"] = payout
	result["slot_stake"] = stake
	result["slot_stake_cost"] = stake_cost
	result["slot_net"] = bankroll_delta
	result["slot_free_spin"] = free_spin
	result["slot_token_grade"] = grade
	result["slot_jackpot_won"] = machine.get("slot_celebration_tier", "") in ["jackpot", "grand"]
	result["slot_feature_triggered"] = feature_triggered
	result["slot_forced_bonus_item"] = bool(entry.get("forced_by_cumquat_sandwich", false))
	result["slot_animation_id"] = str(animation_plan.get("id", ""))
	result["slot_animation_duration_msec"] = int(animation_plan.get("duration_msec", 0))
	result["slot_bonus_start_time"] = float(animation_plan.get("bonus_start_time", 0.0))
	if include_presentation_payload:
		result["slot_active_bonus"] = active_bonus.duplicate(true)
		result["slot_grid"] = JsonCoerceScript._copy_array(machine.get("last_grid", []))
		result["slot_reel_stops"] = JsonCoerceScript._copy_array(machine.get("reel_stops", []))
		result["slot_animation_plan"] = animation_plan.duplicate(true)
		result["slot_reel_stop_times"] = JsonCoerceScript._copy_array(animation_plan.get("reel_stop_times", []))
		result["slot_reel_timeline"] = JsonCoerceScript._copy_array(animation_plan.get("reel_timeline", []))
	result["slot_gold_conversion"] = bool(side_effects.get("conversion", false))
	result["slot_conversion_award"] = int(side_effects.get("conversion_award", 0))
	result["slot_scatter_count"] = int(side_effects.get("gold_token_count", side_effects.get("pinball_count", 0)))
	result["slot_lock_count"] = int(side_effects.get("lock_count", 0))
	result["slot_luck_payout_bonus"] = int(cross_effects.get("luck_payout_bonus", 0))
	result["slot_item_payout_bonus"] = int(cross_effects.get("item_payout_bonus", 0))
	result["slot_item_loss_reduction"] = int(cross_effects.get("item_loss_reduction", 0))
	result["slot_loss_refund"] = slot_loss_refund
	result["slot_cold_quarter_used"] = bool(cross_effects.get("slot_cold_quarter_used", false))
	result["slot_cold_quarters_remaining"] = int(cross_effects.get("slot_cold_quarters_remaining", 0))
	result["slot_grease_failed_nudge_heat_bonus"] = grease_heat_bonus
	result["slot_security_bankroll_delta"] = int(cross_effects.get("security_bankroll_delta", 0))
	result["slot_pit_boss_watched"] = bool(cross_effects.get("pit_boss_watched", false))
	result["slot_pit_boss_heat_bonus"] = int(cross_effects.get("pit_boss_heat_bonus", 0))
	result["slot_luck_win_chance_ignored"] = true
	result.merge(_result_win_fields(machine), true)
	return result


func _message_for_spin(classification: String, payout: int, stake_cost: int, feature_triggered: bool, active_bonus: Dictionary, nudge: Dictionary) -> String:
	if feature_triggered:
		var mode := str(active_bonus.get("mode", "bonus")).replace("_", " ")
		if not nudge.is_empty():
			if active_bonus.get("family") == "pinball":
				return "Coin caught! Launch the ball."
			if mode == "wheel":
				return "Coin caught! Pick a trophy."
			return "Coin caught! %s started." % mode.capitalize()
		return "%s started." % mode.capitalize()
	if not nudge.is_empty():
		return Token.feedback(nudge)
	if classification == "near_miss":
		return "Near miss."
	if payout > stake_cost:
		return "Slot pays $%d." % payout
	if payout > 0:
		return "Partial return: $%d." % payout
	return "No payout."


func _win_attribution(machine: Dictionary, grid: Array, family_id: String, classification: String, payout: int, stake: int, stake_cost: int, feature_triggered: bool, active_bonus: Dictionary, side_effects: Dictionary, entry: Dictionary = {}) -> Dictionary:
	var reel_count := maxi(1, int(machine.get("reel_count", 3)))
	var row_count := maxi(1, int(machine.get("row_count", 1)))
	var center_row := clampi(row_count / 2, 0, row_count - 1)
	var trigger_symbol := "GOLD_TOKEN" if family_id == "buffalo" else "PINBALL"
	var forced_placement: Dictionary = JsonCoerceScript._copy_dict(entry.get("forced_placement", {}))
	var result: Dictionary = {
		"cells": [],
		"symbol": "",
		"count": 0,
		"kind": "none",
		"line_index": -1,
		"multiplier": 1,
		"amount": maxi(0, payout),
		"reason": "",
		"tier": "none",
	}
	match str(entry.get("id", "")):
		"nudge_miss":
			result["reason"] = "Nudge missed"
			return result
	if feature_triggered:
		var scatter_cells: Array = _placement_cells(forced_placement, trigger_symbol)
		if scatter_cells.is_empty():
			scatter_cells = _symbol_cells(grid, trigger_symbol)
		result["cells"] = scatter_cells
		result["symbol"] = trigger_symbol
		result["count"] = scatter_cells.size()
		result["kind"] = "feature"
		result["reason"] = "%d %s starts %s" % [scatter_cells.size(), trigger_symbol, str(active_bonus.get("mode", "bonus")).replace("_", " ").capitalize()]
		result["tier"] = "feature"
		return result
	if classification == "near_miss":
		var near_cells: Array = _placement_cells(forced_placement, trigger_symbol)
		if near_cells.is_empty():
			near_cells = _symbol_cells(grid, trigger_symbol)
		result["cells"] = near_cells
		result["symbol"] = trigger_symbol
		result["count"] = near_cells.size()
		result["kind"] = "tease"
		result["reason"] = "SO CLOSE - %d of 3 %s" % [near_cells.size(), trigger_symbol]
		result["tier"] = "tease"
		return result
	if classification == "true_win" or classification == "ldw":
		var line: Dictionary = _line_attribution(grid, family_id, reel_count, center_row, forced_placement)
		result["cells"] = JsonCoerceScript._copy_array(line.get("cells", []))
		result["symbol"] = str(line.get("symbol", ""))
		result["count"] = int(line.get("count", 0))
		result["kind"] = str(line.get("kind", "ways" if family_id == "buffalo" and reel_count > 3 else "line"))
		result["line_index"] = int(line.get("line_index", -1))
		result["multiplier"] = maxi(1, int(line.get("multiplier", 1)))
		var count_label := "%dx %s" % [int(result.get("count", 0)), str(result.get("symbol", ""))]
		if result["kind"] == "ways":
			count_label = "%d %s, %d ways" % [int(result.get("count", 0)), str(result.get("symbol", "")), _ways_hint_for_cells(grid, str(result.get("symbol", "")), JsonCoerceScript._copy_array(result.get("cells", [])))]
		result["reason"] = "%s on line %d" % [count_label, int(result.get("line_index", -1)) + 1] if result["kind"] == "line" else count_label
		if classification == "ldw":
			result["reason"] = "%s (small return)" % str(result.get("reason", ""))
		if int(result.get("multiplier", 1)) > 1:
			result["reason"] = "%s x%d" % [str(result.get("reason", "")), int(result.get("multiplier", 1))]
		result["tier"] = _win_tier(payout, stake_cost, str(result.get("kind", "line")), "")
		return result
	if int(side_effects.get("conversion_award", 0)) > 0:
		var buffalo_cells: Array = _symbol_cells(grid, "BUFFALO")
		result["cells"] = buffalo_cells
		result["symbol"] = "BUFFALO"
		result["count"] = buffalo_cells.size()
		result["kind"] = "ways"
		result["reason"] = "Gold Buffalo conversion"
		result["tier"] = _win_tier(payout, stake, "ways", "")
	return result


func _bonus_win_attribution(active_bonus: Dictionary, step: Dictionary, award: int) -> Dictionary:
	var mode := str(active_bonus.get("mode", step.get("mode", "feature")))
	var jackpot_tier := str(step.get("jackpot_tier", active_bonus.get("jackpot_tier", "")))
	return {
		"cells": [],
		"symbol": "",
		"count": 0,
		"kind": "feature",
		"line_index": -1,
		"multiplier": 1,
		"amount": maxi(0, award),
		"reason": "%s feature total" % mode.replace("_", " ").capitalize(),
		"tier": _win_tier(award, maxi(1, int(active_bonus.get("stake", 1))), "feature", jackpot_tier),
	}


func _line_attribution(grid: Array, family_id: String, reel_count: int, center_row: int, forced_placement: Dictionary = {}) -> Dictionary:
	var forced_cells: Array = JsonCoerceScript._copy_array(forced_placement.get("cells", []))
	if not forced_cells.is_empty():
		var forced_symbol := str(forced_placement.get("symbol", ""))
		var multiplier_forced := 1
		for cell_value in forced_cells:
			var cell: Dictionary = JsonCoerceScript._copy_dict(cell_value)
			multiplier_forced *= _symbol_multiplier(MathScript.cell_symbol(grid, int(cell.get("reel", 0)), int(cell.get("row", 0))))
		return {
			"cells": forced_cells,
			"symbol": forced_symbol,
			"count": forced_cells.size(),
			"multiplier": maxi(1, multiplier_forced),
			"kind": str(forced_placement.get("kind", "ways" if family_id == "buffalo" and reel_count > 3 else "line")),
			"line_index": int(forced_placement.get("line_index", -1)),
		}
	if family_id == "buffalo":
		var buffalo_line: Dictionary = _buffalo_full_line_attribution(grid, reel_count)
		if not buffalo_line.is_empty():
			return buffalo_line
	var symbol := ""
	for reel_index in range(reel_count):
		var cell_symbol := MathScript.cell_symbol(grid, reel_index, center_row)
		if not _wild_symbol(cell_symbol, family_id) and cell_symbol != "BLANK":
			symbol = cell_symbol
			break
	if symbol.is_empty():
		symbol = "BUFFALO" if family_id == "buffalo" else "BALL"
	var cells: Array = []
	var multiplier := 1
	for reel_index in range(reel_count):
		var current_symbol := MathScript.cell_symbol(grid, reel_index, center_row)
		if current_symbol == symbol or _wild_symbol(current_symbol, family_id):
			cells.append({"reel": reel_index, "row": center_row})
			multiplier *= _symbol_multiplier(current_symbol)
		else:
			break
	if cells.size() < mini(3, reel_count):
		cells = MathScript.line_cells(mini(3, reel_count), maxi(1, MathScript.first_reel_height(grid)), center_row)
	return {
		"cells": cells,
		"symbol": symbol,
		"count": cells.size(),
		"multiplier": maxi(1, multiplier),
		"kind": "ways" if family_id == "buffalo" and reel_count > 3 else "line",
		"line_index": center_row,
	}


func _buffalo_full_line_attribution(grid: Array, reel_count: int) -> Dictionary:
	var row_count := MathScript.first_reel_height(grid)
	for line_index in range(MathScript.payline_count(row_count)):
		var cells: Array = MathScript.payline_cells(reel_count, row_count, line_index)
		var symbol := ""
		var multiplier := 1
		var compatible := true
		for cell_value in cells:
			var cell: Dictionary = JsonCoerceScript._copy_dict(cell_value)
			var current_symbol := MathScript.cell_symbol(grid, int(cell.get("reel", -1)), int(cell.get("row", -1)))
			if current_symbol == "BLANK":
				compatible = false
				break
			if _wild_symbol(current_symbol, "buffalo"):
				multiplier *= _symbol_multiplier(current_symbol)
				continue
			if symbol.is_empty():
				symbol = current_symbol
				continue
			if current_symbol != symbol:
				compatible = false
				break
		if compatible:
			if symbol.is_empty():
				symbol = "BUFFALO"
			return {
				"cells": cells,
				"symbol": symbol,
				"count": cells.size(),
				"multiplier": maxi(1, multiplier),
				"kind": "line",
				"line_index": line_index,
			}
	return {}


func _placement_cells(placement: Dictionary, expected_symbol: String) -> Array:
	if placement.is_empty():
		return []
	var symbol := str(placement.get("symbol", ""))
	if not symbol.is_empty() and symbol != expected_symbol:
		return []
	return JsonCoerceScript._copy_array(placement.get("cells", []))


func _symbol_cells(grid: Array, symbol_id: String) -> Array:
	var result: Array = []
	for reel_index in range(grid.size()):
		var column: Array = grid[reel_index] if typeof(grid[reel_index]) == TYPE_ARRAY else []
		for row_index in range(column.size()):
			if str(column[row_index]) == symbol_id:
				result.append({"reel": reel_index, "row": row_index})
	return result


func _wild_symbol(symbol: String, family_id: String) -> bool:
	if family_id == "buffalo":
		return symbol == "SUNSET" or symbol == "SUNSET_2X" or symbol == "SUNSET_3X"
	return symbol == "WILD" or symbol == "DOUBLE" or symbol == "DOUBLE_7"


func _symbol_multiplier(symbol: String) -> int:
	if symbol == "SUNSET_3X":
		return 3
	if symbol == "SUNSET_2X" or symbol == "DOUBLE" or symbol == "DOUBLE_7":
		return 2
	return 1


func _ways_hint(grid: Array, symbol_id: String) -> int:
	var ways := 1
	for reel_index in range(grid.size()):
		var column: Array = grid[reel_index] if typeof(grid[reel_index]) == TYPE_ARRAY else []
		var matches := 0
		for symbol_value in column:
			var symbol := str(symbol_value)
			if symbol == symbol_id or _wild_symbol(symbol, "buffalo"):
				matches += 1
		if matches <= 0:
			break
		ways *= matches
	return maxi(1, ways)


func _ways_hint_for_cells(grid: Array, symbol_id: String, cells: Array) -> int:
	if cells.is_empty():
		return _ways_hint(grid, symbol_id)
	var reel_lookup := {}
	for cell_value in cells:
		var cell: Dictionary = JsonCoerceScript._copy_dict(cell_value)
		var reel_index := int(cell.get("reel", -1))
		if reel_index >= 0 and reel_index < grid.size():
			reel_lookup[reel_index] = true
	if reel_lookup.is_empty():
		return _ways_hint(grid, symbol_id)
	var ways := 1
	for reel_value in reel_lookup.keys():
		var reel_index := int(reel_value)
		var column: Array = grid[reel_index] if typeof(grid[reel_index]) == TYPE_ARRAY else []
		var matches := 0
		for symbol_value in column:
			var symbol := str(symbol_value)
			if symbol == symbol_id or _wild_symbol(symbol, "buffalo"):
				matches += 1
		ways *= maxi(1, matches)
	return maxi(1, ways)


func _win_tier(amount: int, stake: int, kind: String, jackpot_tier: String) -> String:
	var safe_stake := maxi(1, stake)
	if not jackpot_tier.is_empty():
		if jackpot_tier == "grand" or jackpot_tier == "major":
			return "jackpot"
		return "big"
	if amount <= 0:
		return "feature" if kind == "feature" else "none"
	if amount >= safe_stake * 250:
		return "jackpot"
	if amount >= safe_stake * 80:
		return "mega"
	if amount >= safe_stake * 20:
		return "big"
	if kind == "feature":
		return "feature"
	return "line"


func _celebration_duration_msec(tier: String) -> int:
	match tier:
		"jackpot":
			return 4900
		"mega":
			return 3700
		"big":
			return 2700
		"feature":
			return 1200
		"line":
			return 900
		_:
			return 0


func _apply_win_attribution(machine: Dictionary, win_attribution: Dictionary) -> void:
	machine["slot_win_cells"] = JsonCoerceScript._copy_array(win_attribution.get("cells", []))
	machine["slot_win_symbol"] = str(win_attribution.get("symbol", ""))
	machine["slot_win_count"] = maxi(0, int(win_attribution.get("count", 0)))
	machine["slot_win_kind"] = str(win_attribution.get("kind", "none"))
	machine["slot_win_line_index"] = int(win_attribution.get("line_index", -1))
	machine["slot_win_multiplier"] = maxi(1, int(win_attribution.get("multiplier", 1)))
	machine["slot_win_amount"] = maxi(0, int(win_attribution.get("amount", 0)))
	machine["slot_win_reason"] = str(win_attribution.get("reason", ""))
	machine["slot_celebration_tier"] = str(win_attribution.get("tier", "none"))


func _capture_previous_result(machine: Dictionary) -> void:
	machine["previous_result_payout"] = maxi(0, int(machine.get("last_payout", 0)))
	machine["previous_result_net"] = int(machine.get("last_net", 0))
	machine["previous_result_classification"] = str(machine.get("last_classification", "idle"))
	machine["previous_result_reason"] = str(machine.get("slot_win_reason", ""))


func _result_win_fields(machine: Dictionary) -> Dictionary:
	return {
		"slot_win_cells": JsonCoerceScript._copy_array(machine.get("slot_win_cells", [])),
		"slot_win_symbol": str(machine.get("slot_win_symbol", "")),
		"slot_win_count": maxi(0, int(machine.get("slot_win_count", 0))),
		"slot_win_kind": str(machine.get("slot_win_kind", "none")),
		"slot_win_line_index": int(machine.get("slot_win_line_index", -1)),
		"slot_win_multiplier": maxi(1, int(machine.get("slot_win_multiplier", 1))),
		"slot_win_amount": maxi(0, int(machine.get("slot_win_amount", 0))),
		"slot_win_reason": str(machine.get("slot_win_reason", "")),
		"slot_celebration_tier": str(machine.get("slot_celebration_tier", "none")),
	}


func _blocked_result(machine: Dictionary, action_id: String, stake: int, environment: Dictionary, message: String) -> Dictionary:
	return {
		"machine": machine,
		"result": GameModule.build_action_result({
			"ok": false,
			"type": "game_action",
			"source_id": "slot",
			"game_id": "slot",
			"action_id": action_id,
			"action_kind": "legal",
			"stake": stake,
			"environment_id": str(environment.get("id", "")),
			"message": message,
		}),
	}


func _zero_result(_machine: Dictionary, action_id: String, environment: Dictionary, message: String) -> Dictionary:
	var deltas := GameModule.empty_result_deltas()
	deltas["messages"] = [message]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": "slot",
		"game_id": "slot",
		"action_id": action_id,
		"action_kind": "bonus",
		"stake": 0,
		"deltas": deltas,
		"environment_id": str(environment.get("id", "")),
		"message": message,
	})
	result[HOST_APPLY_FLAG] = true
	return result


func _family_hook(family_id: String):
	if family_id == "buffalo":
		return buffalo
	return pinball


func _family_hook_strict(family_id: String):
	if family_id == "pinball":
		return pinball
	if family_id == "buffalo":
		return buffalo
	return null


func _normalize_action(action_id: String) -> String:
	match action_id:
		"slot_spin", "spin":
			return SPIN_ACTION
		"slot_counterfeit", "counterfeit":
			return Token.ACTION
		_:
			return action_id


func _normalize_bonus_action(action_id: String) -> String:
	match action_id:
		"launch":
			return "slot_bonus_launch"
		"left":
			return "slot_bonus_left"
		"right":
			return "slot_bonus_right"
		"both":
			return "slot_bonus_both"
		_:
			return action_id


func _compact_story_receipt(entry: Dictionary) -> Dictionary:
	# Persist non-default facts and omit redundant autoplay fields.
	for key in [
		"suspicion_delta", "base_suspicion_delta", "payout", "bankroll_delta",
		"luck_payout_bonus", "item_payout_bonus", "item_loss_reduction",
		"slot_loss_refund", "slot_grease_failed_nudge_heat_bonus",
		"security_bankroll_delta", "pit_boss_heat_bonus", "skill_margin_msec",
		"pinball_momentum_hit_count", "pinball_momentum_bonus",
	]:
		if entry.has(key) and (typeof(entry.get(key)) == TYPE_INT or typeof(entry.get(key)) == TYPE_FLOAT) and float(entry.get(key)) == 0.0:
			entry.erase(key)
	for key in [
		"won", "slot_cold_quarter_used", "pit_boss_watched", "complete",
		"watchdog", "slot_first_bonus_item_award",
	]:
		if entry.has(key) and not bool(entry.get(key)):
			entry.erase(key)
	for key_value in entry.keys():
		var value: Variant = entry.get(key_value)
		if typeof(value) == TYPE_STRING and str(value).is_empty():
			entry.erase(key_value)
		elif typeof(value) == TYPE_ARRAY and (value as Array).is_empty():
			entry.erase(key_value)
		elif typeof(value) == TYPE_DICTIONARY and (value as Dictionary).is_empty():
			entry.erase(key_value)
	return entry
