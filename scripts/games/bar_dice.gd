class_name BarDiceGame
extends GameModule

const Duel := preload("res://scripts/games/bar_dice/duel.gd")
const Salon := preload("res://scripts/games/bar_dice/salon.gd")
const Tricks := preload("res://scripts/games/bar_dice/tricks.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Sleight := preload("res://scripts/games/cheats/sleight.gd")
const RuntimeScript := preload("res://scripts/core/game_ritual_runtime.gd")
const ReplayScript := preload("res://scripts/games/sealed_action_replay.gd")
const ActionAuthorityScript := preload("res://scripts/core/blackjack_action_authority.gd")
const RitualProjectionScript := preload("res://scripts/core/bar_dice_ritual_projection.gd")

const RULESET := "high_five"
const DICE_COUNT := Duel.DICE
const MAX_SHAKES := Duel.ROLLS
const DIE_FACES := 6
const TABLE_INPUTS := ["bar_dice_stake", "bar_dice_roll", "bar_dice_shake", "bar_dice_select",
	"bar_dice_resolve", "bar_dice_load", "bar_dice_pin", "bar_dice_release", "bar_dice_palm", "bar_dice_cancel",
	"bar_dice_cash_out", "bar_dice_double"]
const EDGE_TIER_ORDER := ["friendly", "standard", "sharp"]
const AGREED_ANTE_KEY := "bar_dice_agreed_ante"
const STATE_SCHEMA := "bar_dice_table_state"
const STATE_VERSION := 5
const TUMBLE_CHANNEL := "bar_dice_tumble"
# Clocks from an old process mean nothing on a new surface.
const TRICK_KEYS := ["shake", "palm", "swap_fx", "verdict", "cheat_beat", "sweep"]
const BAR_DICE_PROPOSAL_REQUIRES_APPLY_KEY := "bar_dice_proposal_requires_apply"
const BAR_DICE_SURFACE_INTENT_KEY := "bar_dice_surface_intent"
const BAR_DICE_SURFACE_INTENT_INDEX_KEY := "bar_dice_surface_intent_index"


func sealed_action_authority_script() -> Script:
	# Share Blackjack’s authority engine through a Bar Dice adapter.
	return ActionAuthorityScript


func sealed_action_authority_contract() -> Dictionary:
	return {
		"resolve_proposal_method": &"_bar_dice_resolve_proposal",
		"wager_cost_proposal_method": &"_bar_dice_wager_cost_proposal",
		# Foundation already owns an isolated transaction candidate.
		"trusted_candidate_resolve_method": &"_bar_dice_resolve_candidate",
		"trusted_candidate_wager_method": &"_bar_dice_wager_cost_candidate",
		"trusted_candidate_first_proposal_owns_transaction": true,
		"compact_authority_evidence_method": &"_bar_dice_authority_evidence",
		"trusted_candidate_structural_replay_match": true,
		"lightweight_resolution_candidate": true,
		# The replay candidate is fully detached before the accepted proposal runs.
		"trusted_candidate_shallow_machine_detach": true,
		# Only authored scenarios or rollback fixtures can reject this boundary.
		"in_place_nonrejecting_commit": true,
		"active_replay_limit": 2,
		"host_auto_tick_method": &"",
		"surface_intent_key": BAR_DICE_SURFACE_INTENT_KEY,
		"surface_intent_index_key": BAR_DICE_SURFACE_INTENT_INDEX_KEY,
		"automatic_pending_recovery": true,
		"restore_recovery_session_method": &"_bar_dice_restore_recovery_session",
		"retry_surface_actions": [],
		"cancel_surface_actions": [],
		"proposal_requires_apply_key": BAR_DICE_PROPOSAL_REQUIRES_APPLY_KEY,
		"authoritative_result_marker": "sealed_action_authoritative",
		"place_bet_action": "",
		"host_pointer_intent": false,
	}


func _bar_dice_restore_recovery_session(candidate: RunState, session: Dictionary) -> void:
	var environment := candidate.current_environment
	var table := _dice_state_preview(candidate, environment)
	if _ante_block_reason(table, session, candidate, environment).is_empty():
		return
	# An unfundable legacy preview cannot be settled; return it to choosing an ante.
	session["rolled"] = false
	session["shake_number"] = 0
	session["bar_dice_ritual_phase"] = "agree_wager"
	session.erase(AGREED_ANTE_KEY)
	for key in ["dice", "rival", "final_roll", "reroll", "last_rerolled", "tumble_id", "tumble_started_msec", "tumble_indices", "bar_dice_pending_action_id", "loaded_armed", "palm_armed", "loaded_value", "controlled_roll", "palmed_swap_challenge", "swaps", "selected_action_id", "selected_action_kind"] + TRICK_KEYS:
		session.erase(key)


func restored_surface_ui_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	if run_state == null:
		return {}
	var state := _dice_state_preview(run_state, environment)
	var state_key := transient_state_key_context()
	if state_key != get_id() and not state_key.begins_with("%s:" % get_id()):
		state_key = get_id()
	var binding := RunState.action_authority_table_binding(state_key, environment)
	# Cold restore discards mismatched ledgers.
	var ledger := ActionAuthorityScript.validate_persisted_ledger_cow(state.get(ActionAuthorityScript.LEDGER_KEY, {}), binding)
	if ledger.is_empty() or not (ledger.get("pending_delivery", {}) as Dictionary).is_empty():
		return {}
	var session: Dictionary = ledger.get("session", {})
	var rolled := bool(session.get("rolled", false))
	if not rolled and str(session.get("bar_dice_ritual_phase", "")) != "cover":
		return {}
	if rolled and _int_dice(session.get("dice", [])).size() != DICE_COUNT:
		return {}
	if not _ante_block_reason(state, session, run_state, environment).is_empty():
		return {}
	var restored := session.duplicate(true)
	# The cup and marked dice are durable; an old process's cosmetic tumble clock is not.
	for key in ["tumble_id", "tumble_started_msec", "tumble_indices"] + TRICK_KEYS:
		restored.erase(key)
	return restored


func uses_room_focus() -> bool:
	return true


func enter(run_state: RunState, environment: Dictionary) -> Dictionary:
	var result: Dictionary = super.enter(run_state, environment)
	result["message"] = "Beat one player to double your bet. Cash out or risk the prize again."
	return result


func generate_environment_state(run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	var tier := str(rng.pick(EDGE_TIER_ORDER, "standard"))
	var bar_name := str(rng.pick(["brass rail", "maple bar", "corner rail", "back bar", "long bar"], "bar top"))
	var dealer_name := str(rng.pick(["Nora", "Cal", "Marta", "Dev", "Lou"], "Nora"))
	var ladder := _generated_stake_ladder(environment, rng)
	var default_index := clampi(ladder.size() / 2, 0, maxi(0, ladder.size() - 1))
	var table_key := "%s:%s:%s" % [str(run_state.seed_text if run_state != null else "bar"), str(environment.get("id", "")), bar_name]
	var state := {
		"schema": STATE_SCHEMA,
		"version": STATE_VERSION,
		"table_key": table_key,
		"edge_tier": tier,
		"streak": 0,
		"entry_stake": 0,
		"opener": JsonCoerceScript._stable_hash(table_key + ":first") % Duel.REGULARS.size(),
		"bar_name": bar_name,
		"dealer_name": dealer_name,
		"dealer_profile": _generate_dealer_profile(rng, dealer_name, tier),
		"stake_ladder": ladder,
		"selected_stake_index": default_index,
		"carryover_pot": 0,
		"rounds_played": 0,
		"last_result": {},
	}
	return _normalize_state(state)


func environment_state_generated(run_state: RunState, environment: Dictionary, generated_state: Dictionary) -> void:
	_apply_grand_casino_bartender_assignment(generated_state, run_state, environment)


func wager_cost_for_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> int:
	# Authenticate the action before quoting any charge.
	return 0


func _bar_dice_wager_cost_proposal(action_id: String, stake: int, run_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot.duplicate(true))
	var cost := _bar_dice_wager_cost_candidate(action_id, stake, candidate, ui_state)
	return ReplayScript.wager_proposal(cost, action_id, stake, run_snapshot, ui_state)


func _bar_dice_wager_cost_candidate(action_id: String, stake: int, candidate: RunState, ui_state: Dictionary = {}) -> int:
	if candidate == null:
		return 0
	if action_id == "roll":
		var table := _dice_state_preview(candidate, candidate.current_environment)
		return _sealed_bar_dice_stake(stake, table, ui_state, candidate, candidate.current_environment)
	return 0


func wager_activity_incomplete(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> bool:
	var state := _dice_state_preview(run_state, environment)
	return bool(_normalized_ui_state(run_state, environment, ui_state, state).get("rolled", false))


func _table_patrons(state: Dictionary, ui_state: Dictionary) -> Array:
	return GameModule.patrons_with_talk_focus(state.patrons, ui_state.get("focused_talk_speaker", {}))


func table_approach_talk_snapshot(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var state := _dice_state_preview(run_state, environment)
	# A legacy open cup can still need its seeded rival rolls restored.
	if ui_state.get("rolled", false):
		_normalized_ui_state(run_state, environment, ui_state, state)
	return {"patrons": _table_patrons(state, ui_state), "rounds_played": state.rounds_played}


func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var state := _dice_state_preview(run_state, environment)
	var ui := _normalized_ui_state(run_state, environment, ui_state, state)
	var active_stake := _active_stake_from_context(0, state, ui, run_state, environment)
	var wager_currency := GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	var rolled := bool(ui.rolled)
	var last: Dictionary = state.last_result
	var settled: bool = not rolled and last.has("seat") and not last.get("cashed_out", false)
	var offer := not rolled and int(state.streak) > 0
	var complete := int(state.streak) == Duel.REGULARS.size()
	var prize := Duel.prize(state)
	var entry := int(state.entry_stake) if state.streak > 0 else active_stake
	var hand: Dictionary = ui if rolled else last if settled else {}
	var dice := _int_dice(hand.get("dice" if rolled else "player_dice", []))
	var rival := _int_dice(hand.get("rival" if rolled else "house_dice", []))
	var stage := int(last.stage) if settled else int(state.streak)
	var seat := int(last.seat) if settled else Duel.seat(state)
	var next_seat := Duel.seat(state)
	var opponent: String = Duel.REGULARS[seat].name
	var upcoming: String = Duel.REGULARS[next_seat].name
	var number := int(hand.get("shake_number", 0))
	var moving := _index_array(ui.reroll) if rolled else []
	var shake: Dictionary = ui.shake
	var palm: Dictionary = ui.palm
	var primary := "bar_dice_cash_out" if offer else "bar_dice_roll"
	if rolled:
		primary = "bar_dice_resolve" if moving.is_empty() or number >= MAX_SHAKES else "bar_dice_shake"
	if not shake.is_empty():
		primary = "bar_dice_pin" if Tricks.can_pin(shake) else "bar_dice_release"
	var reason := "" if rolled or complete else _ante_block_reason(state, ui, run_state, environment)
	var ritual_phase := str(ui.bar_dice_ritual_phase)
	var public := _bar_dice_ritual_authority(run_state, environment, state, ui, active_stake, last)
	var projection := RitualProjectionScript.public_projection({
		"schema_version": RitualProjectionScript.STATE_VERSION,
		"ritual_id": RitualProjectionScript.RITUAL_ID, "phase_id": ritual_phase,
	}, public)
	if not shake.is_empty():
		projection.available_controls = ["bar_dice_cancel", "bar_dice_release"]
		if Tricks.can_pin(shake):
			projection.available_controls.append("bar_dice_pin")
	elif offer:
		projection.available_controls = ["bar_dice_cash_out"]
		if not complete and reason.is_empty():
			projection.available_controls.append("bar_dice_double")
	elif rolled and moving.is_empty():
		projection.available_controls.erase("bar_dice_shake")
	var patrons := _table_patrons(state, ui_state)
	var pit := run_state.pit_boss_watch_status(environment) if run_state != null else {}
	var settlement: Dictionary = last.get("settlement", {})
	var delta := int(settlement.get("delta", last.get("bankroll_delta", 0))) if settled else 0
	var now := _surface_time_msec(ui)
	var started := int(hand.get("tumble_started_msec", 0))
	var duration := 1060 if settled else 680
	# Input can be stamped one frame ahead of the host snapshot.
	var animating := started > 0 and now - started >= -100 and now - started < duration
	var channel := GameModule.surface_animation_channel(TUMBLE_CHANNEL,
		str(hand.get("tumble_id", "")) if animating else "", duration if animating else 0, mini(started, now), {"clock_source": "surface"})
	var collected := int(ui.get("collect_msec", 0))
	var collecting: bool = not rolled and not settled and collected > 0 and absi(now - collected) < 520
	var collect_channel := GameModule.surface_animation_channel("bar_dice_collect",
		"cash_%d" % state.rounds_played if collecting else "", 520 if collecting else 0, mini(now, collected), {"clock_source": "surface"})
	var guide := "Pick a chip and beat %s. Win double your bet, then cash out or play on." % opponent
	var amount := PlayerTextScript.format_currency_amount(wager_currency, prize)
	if rolled:
		guide = "High dice held for you. Tap to change. Stand locks your score while %s finishes." % opponent
		if not palm.is_empty():
			guide = "Tap the die to replace. Wait for the light to move off it."
	elif offer:
		if complete:
			guide = "All three beaten! Cash out your full prize to start a new game."
		else:
			guide = "Keep %s or risk it all against %s. Lose and the prize is gone." % [amount, upcoming]
			if last.outcome == "push":
				guide = "Tie. Keep %s or try again against %s for double." % [amount, upcoming]
	elif settled:
		guide = "Tie. Bet returned. Play %s again." % opponent if last.outcome == "push" else "That game is over. Pick a bet to start fresh against %s." % upcoming
	if not shake.is_empty():
		guide = "Throw whenever you like. Pin a die to the wall to keep the face you see. It slips if you hold it too long."
	elif not reason.is_empty():
		guide = reason
	if settled and last.get("luck_lift", false):
		guide = "Luck helped.   " + guide
	return GameModule.surface_spec({
		"room_focus_size": Vector2(VisualStyle.GAME_BOARD_SIZE),
		"surface_renderer": "dice_table", "surface_renderer_opaque": true,
		"surface_life": "bar_dice_table", "surface_cast": "dealer_table",
		"surface_button_navigation": true,
		"surface_back_rect": {"x": 801, "y": 2, "w": 86, "h": 32},
		"surface_controls_native": true, "surface_stake_controls_required": false,
		"surface_action_stake_view": {
			"stake_floor": maxi(1, active_stake), "stake_ceiling": maxi(1, active_stake),
			"base_stake_ceiling": maxi(1, active_stake), "economy_stake_ceiling": maxi(1, active_stake),
			"economy_state": run_state.economy() if run_state != null else {}, "economy_pressure_applied": false,
		},
		"surface_embeds_outcomes": true, "surface_suppresses_game_result_burst": true,
		"surface_animates_idle": true, "surface_table_clock": true,
		"surface_realtime_state_refresh": (rolled or not shake.is_empty()) and bool(ui.get("reduce_motion", false)),
		"money_presentation_animation_channel": TUMBLE_CHANNEL,
		"phase": "select" if rolled else "settled" if settled and shake.is_empty() else "bet",
		"bar_dice_ritual_phase": ritual_phase, "bar_dice_ritual_projection": projection,
		"ritual_actors": [projection.opponent_actor, projection.onlookers_actor],
		"at_risk_total": public.at_risk_total, "covered_total": public.covered_total,
		"ruleset_family": RULESET, "ruleset_label": "High Five",
		"dealer_name": state.dealer_name, "dealer_profile": state.dealer_profile,
		"patrons": patrons, "rail_bettors": patrons, "patron_overlay_mode": "compact",
		"snitch_pressure": _patron_watch_info(state).pressure,
		"suspicion_level": run_state.suspicion_level() if run_state != null else 0,
		"pit_boss_watched": bool(pit.get("active", false)) and bool(pit.get("watched", false)),
		"stake_ladder": state.stake_ladder, "selected_stake_index": ui.selected_stake_index,
		"selected_stake": active_stake, "active_stake": active_stake, "bet_meter": active_stake,
		"wager_currency": wager_currency, "can_cover": reason.is_empty(),
		"chips_meter": run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else 0,
		"stage": stage, "streak": state.streak, "seat": seat, "next_seat": next_seat,
		"opener": state.opener, "opponent_name": opponent, "next_name": upcoming,
		"entry_stake": entry, "hand_stake": int(last.stake) if settled else active_stake,
		"offer": offer, "complete": complete, "prize": prize,
		"can_double": offer and not complete and reason.is_empty(),
		"cashed_out": int(last.gross_payout) if not rolled and last.get("cashed_out", false) else 0,
		"player": dice, "house": rival,
		"player_total": Duel.total(dice), "house_total": Duel.total(rival),
		"reroll": moving, "rival_reroll": Duel.suggested(rival, number) if rolled else [],
		"animated_dice_indices": hand.get("last_rerolled", []), "rival_moving": hand.get("rival_moving", []),
		"shake_number": number, "remaining_shakes": MAX_SHAKES - number,
		"shake": shake, "palm": palm, "swap_fx": ui.get("swap_fx", {}), "verdict": ui.get("verdict", {}), "cheat_beat": ui.get("cheat_beat", {}),
		"pocket_dice": Tricks.Pocket.owned(run_state) if rolled and run_state != null else [],
		"eyes": Tricks.eyes(state, ui, run_state, environment, next_seat if not rolled else seat) if rolled or not shake.is_empty() else [],
		"swap_heat": Sleight.quote(self, run_state, environment, _trick_heat(Tricks.SWAP, run_state)),
		"pin_heat": Sleight.quote(self, run_state, environment, _trick_heat(Tricks.PIN, run_state)),
		"outcome": str(last.outcome) if settled else "", "rounds_played": state.rounds_played,
		"result_message": str(last.summary) if settled else "", "result_bankroll_delta": delta,
		"result_settlement_text": PlayerTextScript.format_settlement_delta(wager_currency, delta) if settled else "",
		"result_suspicion_delta": int(last.get("suspicion_delta", 0)) if settled else 0,
		"luck_lift": settled and bool(last.get("luck_lift", false)),
		"info_text": guide, "primary_action": primary,
		"surface_animation_channels": [channel, collect_channel],
		"surface_action_blocks": [{"actions": TABLE_INPUTS, "while_animation": TUMBLE_CHANNEL}],
		"surface_action_bindings": {
			"legal": {"action": primary, "index": 0},
			"cheat": {"action": "bar_dice_load" if shake.is_empty() else primary, "index": 0},
			"surface_stake_up": {"action": "bar_dice_stake", "index": mini(ui.selected_stake_index + 1, state.stake_ladder.size() - 1)},
			"surface_stake_down": {"action": "bar_dice_stake", "index": maxi(ui.selected_stake_index - 1, 0)},
		},
		"surface_audio": GameModule.surface_audio_spec({
			"profile_id": "bar_dice_table", "selection_seed": run_state.seed_value if run_state != null else 1,
			"action_cues": {"bar_dice_roll": "cash_bar", "bar_dice_stake": "cash_bar", "bar_dice_select": "machine_button",
				"bar_dice_cash_out": "payout", "bar_dice_double": "cash_bar",
				"bar_dice_load": "cup_shake", "bar_dice_pin": "die_pin", "bar_dice_release": "cup_slam", "bar_dice_palm": "die_lift", "bar_dice_cancel": "machine_button"},
			"state_sync": {"method": "bar_dice_table_state", "tumble_channel": TUMBLE_CHANNEL},
		}),
	})


# The cup shake stays playable with cosmetic motion disabled.
func surface_realtime_state_patch(_run: RunState, _environment: Dictionary, ui: Dictionary, _state: Dictionary) -> Dictionary:
	return {"surface_time_msec": _surface_time_msec(ui)}


func draw_surface(surface, state: Dictionary, _render_context: Dictionary = {}) -> bool:
	if state.get("surface_renderer") != "dice_table":
		return false
	surface.surface_begin_design_space(Salon.DESIGN)
	Salon.draw(surface, state)
	surface.surface_end_design_space()
	return true


func is_cheat_control(action: String, _ui_state: Dictionary, _run_state: RunState, _environment: Dictionary) -> bool:
	return action in ["bar_dice_load", "bar_dice_palm"]


func surface_action_command(action: String, index: int, _confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if action not in TABLE_INPUTS:
		return {"handled": false}
	var table := _dice_state_preview(run_state, environment)
	var cup := _normalized_ui_state(run_state, environment, ui_state, table)
	var stake := _active_stake_from_context(0, table, cup, run_state, environment)
	if not cup.shake.is_empty():
		return _shake_command(action, table, cup, stake)
	if action in ["bar_dice_pin", "bar_dice_release"]:
		return _message_command(cup, "Pick up the cup first.")
	if not cup.rolled:
		if table.streak > 0:
			if action == "bar_dice_cash_out":
				# Already paid by the sealed win. Consume the offer exactly once.
				var paid := Duel.prize(table)
				table.last_result = table.last_result.duplicate(true)
				table.last_result.cashed_out = true
				Duel.reset_run(table)
				_update_environment_state(environment, table)
				var amount := PlayerTextScript.format_currency_amount(GameModule.presentation_currency_for_game(run_state, get_id(), environment), paid)
				return _message_command({"rolled": false, "selected_stake_index": table.selected_stake_index, "collect_msec": _surface_time_msec(cup)}, "Cashed out %s." % amount)
			if action not in ["bar_dice_double", "bar_dice_load"] or table.streak >= Duel.REGULARS.size():
				return _message_command(cup, "Cash out to start a new game.")
		elif action == "bar_dice_stake" and index >= 0 and index < table.stake_ladder.size():
			cup.selected_stake_index = index
			cup.erase(AGREED_ANTE_KEY)
			return _message_command(cup, "Bet %s." % PlayerTextScript.format_currency_amount(
				GameModule.presentation_currency_for_game(run_state, get_id(), environment), table.stake_ladder[index]))
		elif action not in ["bar_dice_roll", "bar_dice_resolve", "bar_dice_load"]:
			return _message_command(cup, "Roll to start a hand.")
		var reason := _ante_block_reason(table, cup, run_state, environment)
		if not reason.is_empty():
			return _message_command(cup, reason)
		if action == "bar_dice_load":
			_clear_trick(cup)
			return _begin_shake(cup, table, Duel.ALL, 1, run_state)
		return _throw_dice(table, cup, stake)
	if action == "bar_dice_cancel":
		_clear_trick(cup)
		return _message_command(cup, "Back to your dice.")
	if action == "bar_dice_palm":
		var face := index if index in Tricks.POCKET else 0
		if face not in Tricks.Pocket.owned(run_state):
			return _message_command(cup, "Shops sell pocket dice for $10 to $15.")
		if cup.palm.get("face", 0) == face:
			cup.palm = {}
			return _message_command(cup, "Back in your pocket.")
		cup.palm = {"face": face, "lifted": _surface_time_msec(cup)}
		return _message_command(cup, "The %d is in your palm. Pick the die to replace." % face)
	if not cup.palm.is_empty() and action == "bar_dice_select":
		if index < 0 or index >= DICE_COUNT:
			return _message_command(cup, "Pick a die on the felt.")
		if int(cup.dice[index]) == int(cup.palm.face):
			return _message_command(cup, "That one already shows %d." % cup.palm.face)
		cup.palm.target = index
		cup.palm.released = GameModule.deterministic_time_msec(run_state, cup)
		return _trick_command(cup, stake, Tricks.SWAP)
	cup.palm = {}
	match action:
		"bar_dice_select":
			if index < 0 or index >= DICE_COUNT or cup.shake_number >= MAX_SHAKES:
				return _message_command(cup, "No more dice to change.")
			if index in cup.reroll:
				cup.reroll.erase(index)
			else:
				cup.reroll.append(index)
				cup.reroll.sort()
			return _message_command(cup, "%d held. %d to roll." % [DICE_COUNT - cup.reroll.size(), cup.reroll.size()])
		"bar_dice_shake":
			if cup.shake_number >= MAX_SHAKES or cup.reroll.is_empty():
				return _message_command(cup, "Release a die or stand.")
			return _throw_dice(table, cup, stake)
		"bar_dice_resolve":
			return _finish_command(cup, stake)
		"bar_dice_load":
			if cup.shake_number >= MAX_SHAKES or cup.reroll.is_empty():
				return _message_command(cup, "Release a die or stand.")
			return _begin_shake(cup, table, cup.reroll, cup.shake_number + 1, run_state)
	return _message_command(cup, "Finish this hand before changing the bet.")


func _rolling_command(cup: Dictionary) -> Dictionary:
	cup.tumble_started_msec = _surface_time_msec(cup)
	cup.tumble_id = "roll_%d_%d" % [cup.shake_number, cup.tumble_started_msec]
	return _message_command(cup, "High dice held. Tap any die to change it.")


func _finish_command(cup: Dictionary, stake: int, action: String = "roll") -> Dictionary:
	return GameModule.surface_command({
		"ui_state": cup, "set_stake": stake, "resolve": true,
		"action_id": action, "action_kind": "legal" if action == "roll" else "cheat",
	})


# A trick is one paid cheat in the middle of the hand. The bet is untouched.
func _trick_command(cup: Dictionary, stake: int, action: String) -> Dictionary:
	return GameModule.surface_command({
		"ui_state": cup, "set_stake": stake, "direct_resolve": true, "skip_stake_validation": true,
		"action_id": action, "action_kind": "cheat", "preserve_surface_ui_state": true,
	})


func _ante_up(cup: Dictionary, stake: int) -> void:
	cup[AGREED_ANTE_KEY] = stake
	cup.rolled = true
	cup.bar_dice_ritual_phase = "shake"
	cup.duel = true
	_clear_trick(cup)


func _begin_shake(cup: Dictionary, table: Dictionary, moving: Array, throw_number: int, run_state: RunState) -> Dictionary:
	cup.shake = Tricks.begin_shake(table, moving, throw_number, _surface_time_msec(cup), Tricks.hands(self, run_state))
	return _message_command(cup, "Shake it as long as you like.")


func _shake_command(action: String, table: Dictionary, cup: Dictionary, stake: int) -> Dictionary:
	var now := _surface_time_msec(cup)
	if action == "bar_dice_cancel":
		_clear_trick(cup)
		return _message_command(cup, "You set the cup down.")
	if action == "bar_dice_pin":
		if not Tricks.can_pin(cup.shake):
			return _message_command(cup, "No free fingers. Throw them.")
		Tricks.pin(cup.shake, now)
		return _message_command(cup, "You pin a %d against the wall." % cup.shake.pins[-1].face)
	if action not in ["bar_dice_release", "bar_dice_shake", "bar_dice_roll", "bar_dice_resolve"]:
		return _message_command(cup, "Throw the dice or set the cup down.")
	if not Tricks.held(cup.shake, now).is_empty():
		cup.shake.thrown = now
		return _trick_command(cup, stake, Tricks.PIN)
	cup.shake = {}
	return _throw_dice(table, cup, stake)


func _throw_dice(table: Dictionary, cup: Dictionary, stake: int) -> Dictionary:
	if not cup.rolled:
		_ante_up(cup, stake)
		Duel.advance(table, cup, Duel.ALL)
		return _rolling_command(cup)
	if cup.shake_number == MAX_SHAKES - 1:
		# Draw the final faces only inside the funded, replayed proposal.
		cup.final_roll = true
		return _finish_command(cup, stake)
	Duel.advance(table, cup, cup.reroll)
	return _rolling_command(cup)


func _clear_trick(cup: Dictionary) -> void:
	cup.shake = {}
	cup.palm = {}
	for key in ["loaded_armed", "palm_armed", "controlled_roll", "palmed_swap_challenge"]:
		cup.erase(key)


func resolve(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	return _bar_dice_compatibility_simulation(action_id, stake, run_state, rng, {})


func resolve_with_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	return _bar_dice_compatibility_simulation(action_id, stake, run_state, rng, ui_state)


func _bar_dice_compatibility_simulation(action_id: String, stake: int, run_state: RunState, rng: RngStream, _ui_state: Dictionary) -> Dictionary:
	# Legacy callers receive only an observer rejection.
	if run_state == null or rng == null:
		return _empty_result(action_id, stake, {}, "Bar Dice simulation requires serialized run and RNG inputs.")
	var result := _empty_result(action_id, stake, run_state.current_environment, "Bar Dice settlement requires the authenticated table host.")
	result["sealed_action_authoritative"] = true
	result["bar_dice_compatibility_simulation"] = true
	return result


func _bar_dice_resolve_proposal(action_id: String, stake: int, run_snapshot: Dictionary, rng_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot.duplicate(true))
	var proposal_rng := RngStream.new()
	proposal_rng.restore(rng_snapshot.duplicate(true))
	var result := _bar_dice_resolve_candidate(action_id, stake, candidate, proposal_rng, ui_state)
	var input_fingerprint := ReplayScript.input_fingerprint(action_id, stake, run_snapshot, rng_snapshot, ui_state)
	return ReplayScript.resolution(input_fingerprint, result.duplicate(true), candidate, proposal_rng)


func _bar_dice_resolve_candidate(action_id: String, stake: int, candidate: RunState, proposal_rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	if candidate == null or proposal_rng == null:
		return _empty_result(action_id, stake, {}, "Bar Dice resolution requires an isolated run and RNG candidate.")
	var resolution_ui_state := ui_state.duplicate(true)
	if not resolution_ui_state.has("surface_time_msec"):
		resolution_ui_state["surface_time_msec"] = GameModule.deterministic_time_msec(candidate, {})
	return _resolve_bar_dice_proposal_core(
		action_id,
		stake,
		candidate,
		candidate.current_environment,
		proposal_rng,
		resolution_ui_state
	)


func _bar_dice_authority_evidence(candidate: RunState, action_id: String, stake: int, ui_state: Dictionary = {}) -> Dictionary:
	if candidate == null:
		return {}
	var table := _table_state_preview(candidate, candidate.current_environment)
	return ReplayScript.table_evidence(candidate, get_id(), table, action_id, stake, ui_state)


func _resolve_bar_dice_proposal_core(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	var state := _dice_state(run_state, environment)
	var ui := _normalized_ui_state(run_state, environment, ui_state, state)
	if action_id not in ["roll", Tricks.PIN, Tricks.SWAP] or not (ui.rolled or action_id == Tricks.PIN):
		return _empty_result(action_id, stake, environment, "Start a hand first.")
	var adjusted_stake := _sealed_bar_dice_stake(stake, state, ui, run_state, environment)
	if adjusted_stake <= 0 or adjusted_stake != int(ui.get(AGREED_ANTE_KEY, adjusted_stake)) or adjusted_stake > run_state.wager_balance_for_game(get_id(), environment):
		return _empty_result(action_id, stake, environment, "That bet is unavailable.")
	if action_id == Tricks.SWAP:
		return _resolve_swap(state, ui, adjusted_stake, run_state, environment)
	if action_id == Tricks.PIN:
		return _resolve_pinned_throw(state, ui, adjusted_stake, run_state, environment)
	var moving := []
	var rival_moving := Duel.suggested(ui.rival, ui.shake_number)
	if ui.get("final_roll", false) and ui.shake_number == MAX_SHAKES - 1:
		moving = ui.reroll.duplicate()
		Duel.advance(state, ui, moving)
	# Standing stops only your dice. The rival still gets all three throws.
	while ui.shake_number < MAX_SHAKES:
		Duel.advance(state, ui, [])
	var luck_bonus := clampi(run_state.luck_win_chance_bonus() + _item_effect_total("win_chance", run_state), 0, 45)
	var lucky := false
	# Luck may turn a loss. Keep the award and both visible sums consistent.
	var target := Duel.total(ui.rival)
	if Duel.total(ui.dice) < target and target < 30 and luck_bonus > 0 and rng.randi_range(1, 100) <= luck_bonus:
		lucky = true
		while Duel.total(ui.dice) <= target:
			var slot: int = ui.dice.find(ui.dice.min())
			ui.dice[slot] = mini(6, int(ui.dice[slot]) + target + 1 - Duel.total(ui.dice))
			if slot not in moving:
				moving.append(slot)
	var hand := Duel.settle(state, stake, ui.dice, ui.rival)
	# A legacy pot and run bonuses are separate from the exact 2x prize.
	var carry := int(state.carryover_pot)
	if hand.outcome != "push":
		state.carryover_pot = 0
	var outcome := str(hand.outcome)
	var won := outcome == "win"
	var gross_payout := int(hand.gross_payout)
	var bankroll_delta := gross_payout - stake
	if won:
		bankroll_delta = maxi(1, bankroll_delta + carry + run_state.luck_payout_bonus(stake, true) + _item_effect_total("win_bonus", run_state))
	elif bankroll_delta < 0:
		bankroll_delta = mini(0, bankroll_delta + _item_effect_total("loss_reduction", run_state))
	var currency := GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	var summary := "%s  %d to %d against %s. %s" % [
		"All three beaten!" if state.streak == Duel.REGULARS.size() else "You win!" if won else "Tie. Bet returned." if outcome == "push" else "You lose.",
		hand.player_total, hand.house_total, hand.opponent_name, PlayerTextScript.format_settlement_delta(currency, bankroll_delta)]
	if lucky:
		summary += " Luck turned the hand."
	var resolved_at := GameModule.deterministic_time_msec(run_state, ui)
	state.rounds_played += 1
	state.selected_stake_index = ui.selected_stake_index
	hand.merge({
		"summary": summary, "bankroll_delta": bankroll_delta,
		"suspicion_delta": 0, "luck_lift": lucky,
		"shake_number": MAX_SHAKES, "last_rerolled": moving, "rival_moving": rival_moving,
		"tumble_id": "showdown_%d_%d" % [state.rounds_played, resolved_at], "tumble_started_msec": resolved_at,
	})
	# The room settles down a little after every hand.
	state.eyes_alert = maxi(0, int(state.get("eyes_alert", 0)) - 1)
	state.last_result = hand
	_update_environment_state(environment, state)

	var story_entry := {
		"type": "game_action",
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "legal",
		"won": won,
		"outcome": outcome,
		"ruleset": RULESET,
		"edge_tier": str(state.get("edge_tier", "standard")),
		"player_total": hand.player_total,
		"opponent": hand.opponent_name,
		"opponent_total": hand.house_total,
		"entry_stake": hand.entry_stake,
		"wins": state.streak,
		"pot": hand.pot,
		"rake": 0,
		"payout": gross_payout,
		"stake_cost": adjusted_stake,
		"bar_dice_stake": adjusted_stake,
		"bankroll_delta": bankroll_delta,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"suspicion_delta": 0,
		"swaps": int(ui.get("swaps", 0)),
		"environment_id": environment.get("id", ""),
	}
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = bankroll_delta
	deltas["story_log"] = [story_entry]
	deltas["messages"] = [summary]
	var payload := {
		"ok": true, "type": "game_action", "source_id": get_id(), "game_id": get_id(),
		"action_id": action_id, "action_kind": "legal", "stake": adjusted_stake,
		"bankroll_delta": bankroll_delta, "suspicion_delta": 0, "deltas": deltas, "won": won,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": summary,
	}
	var result := GameModule.build_action_result(payload)
	result["hold_money_for_presentation"] = true
	result["bar_dice_player_dice"] = hand.player_dice
	result["bar_dice_house_dice"] = hand.house_dice
	result["bar_dice_player_total"] = hand.player_total
	result["bar_dice_house_total"] = hand.house_total
	result["bar_dice_outcome"] = outcome
	result["bar_dice_stake"] = stake
	result["bar_dice_pot"] = hand.pot
	result["bar_dice_rake"] = 0
	result["bar_dice_gross_payout"] = gross_payout
	result["bar_dice_prize"] = Duel.prize(state)
	result["bar_dice_wins"] = state.streak
	result["bar_dice_ruleset"] = RULESET
	result[BAR_DICE_PROPOSAL_REQUIRES_APPLY_KEY] = true
	result[ActionAuthorityScript.SURFACE_UI_STATE_KEY] = {
		"bar_dice_ritual_phase": "settle", "rolled": false, "selected_stake_index": ui.selected_stake_index,
	}
	return result


func _resolve_swap(state: Dictionary, ui: Dictionary, stake: int, run: RunState, environment: Dictionary) -> Dictionary:
	var palm: Dictionary = ui.palm
	if not palm.has("target") or int(palm.get("face", 0)) not in Tricks.Pocket.owned(run):
		return _empty_result(Tricks.SWAP, stake, environment, "Palm a pocket die first.")
	var target := int(palm.target)
	var face := int(palm.face)
	var before := int(ui.dice[target])
	var hand := Tricks.hands(self, run)
	var watchers := Tricks.eyes(state, ui, run, environment, Duel.seat(state))
	var verdict := Sight.judge(watchers, palm.released, palm.released + int(hand.slide), Tricks.die_rect(target), int(hand.tail))
	var caught: bool = verdict.grade == Sight.CAUGHT
	var text := "The %d becomes a %d." % [before, face]
	if caught:
		text = "%s takes the loaded die." % ("Security" if verdict.by == "The camera" else verdict.by)
	else:
		ui.dice[target] = face
		ui.reroll.erase(target)
		ui.swaps = int(ui.get("swaps", 0)) + 1
	return _finish_trick(state, ui, Tricks.SWAP, stake, run, environment, verdict, text, {
		"inventory_remove": Tricks.Pocket.spent(run, face, verdict.grade == Sight.CAUGHT),
		"story": {"pocket_face": face, "die_before": before, "die_index": target},
	}, _trick_heat(Tricks.SWAP, run), palm.released, {
		"index": target, "from": before, "to": face, "at": palm.released, "slide": int(hand.slide), "caught": caught,
	})


func _resolve_pinned_throw(state: Dictionary, ui: Dictionary, stake: int, run: RunState, environment: Dictionary) -> Dictionary:
	var shake: Dictionary = ui.shake
	var thrown := int(shake.get("thrown", -1))
	var pins := Tricks.held(shake, thrown) if thrown >= 0 else []
	if pins.is_empty():
		return _empty_result(Tricks.PIN, stake, environment, "Pin a die first.")
	if ui.rolled and int(ui.shake_number) >= MAX_SHAKES:
		return _empty_result(Tricks.PIN, stake, environment, "No throws left.")
	var verdict := Tricks.judge_shake(Tricks.eyes(state, ui, run, environment, Duel.seat(state)), pins, thrown)
	var moving: Array = ui.reroll.duplicate() if ui.rolled else Duel.ALL.duplicate()
	if not ui.rolled:
		_ante_up(ui, stake)
	Duel.advance(state, ui, moving)
	var faces := []
	for pinned: Dictionary in pins:
		faces.append(int(pinned.face))
		if verdict.grade != Sight.CAUGHT and int(pinned.slot) in moving:
			ui.dice[pinned.slot] = int(pinned.face)
	ui.reroll = Duel.suggested(ui.dice, ui.shake_number, moving)
	ui.tumble_started_msec = thrown
	ui.tumble_id = "roll_%d_%d" % [ui.shake_number, thrown]
	var text := "Pinned %s." % " and ".join(faces.map(func(face: int) -> String: return "a %d" % face))
	if verdict.grade == Sight.CAUGHT:
		text = "They heard the quiet and knocked your grip loose."
	return _finish_trick(state, ui, Tricks.PIN, stake, run, environment, verdict, text, {"story": {"pinned": faces}},
		_trick_heat(Tricks.PIN, run) + Tricks.SECOND_PIN_HEAT * (pins.size() - 1), thrown, {})


# Heat, the table's memory and the next view of the same live hand.
func _finish_trick(state: Dictionary, ui: Dictionary, action_id: String, stake: int, run: RunState, environment: Dictionary, verdict: Dictionary, text: String, extra: Dictionary, heat: int, at: int, swap_fx: Dictionary) -> Dictionary:
	var seat := Duel.seat(state)
	var before: Dictionary = ui.duplicate()
	if action_id == Tricks.SWAP and verdict.grade != Sight.CAUGHT:
		before.swaps = int(ui.swaps) - 1
	var watchers := Tricks.eyes(state, before, run, environment, seat)
	state.eyes_alert = clampi(int(state.get("eyes_alert", 0)) + {Sight.CLEAN: 0, Sight.NOTICED: 2, Sight.CAUGHT: 3}[verdict.grade], 0, 6)
	_update_environment_state(environment, state)
	var result := Sleight.result(self, run, environment, action_id, stake, heat, verdict, text, extra)
	_clear_trick(ui)
	ui.erase("sweep")
	ui.sweep = Sight.carry(watchers, Tricks.eyes(state, ui, run, environment, seat), at)
	ui.swap_fx = swap_fx
	ui.verdict = Sleight.show_verdict(verdict, result)
	ui.cheat_beat = Sleight.beat("%s:%d" % [action_id, at], "cheat_" + str(verdict.grade))
	result[ActionAuthorityScript.SKIP_ENVIRONMENT_TURN_KEY] = true
	result[BAR_DICE_PROPOSAL_REQUIRES_APPLY_KEY] = true
	result["preserve_surface_ui_state"] = true
	result["ui_state"] = ui
	return result


func _trick_heat(action_id: String, run: RunState) -> int:
	return maxi(1, int(_action_def(action_id).get("suspicion_delta", 10)) + _item_effect_total("bar_dice_controlled_roll_base_heat", run))


func environment_object_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var state := _dice_state_preview(run_state, environment)
	var last_result := _copy_dict(state.get("last_result", {}))
	var public_dice := _int_dice(last_result.get("player_dice", []))
	var badge := "DICE"
	if not last_result.is_empty():
		badge = str(last_result.get("outcome", "dice")).to_upper().left(5)
	return {
		"runtime_state": {
			"rounds_played": int(state.get("rounds_played", 0)),
			"last_outcome": str(last_result.get("outcome", "")),
			"last_bankroll_delta": int(last_result.get("bankroll_delta", 0)),
			"streak": state.streak,
		},
		"visual_state": {
			"variant": "bar_dice",
			"house": str(state.get("dealer_name", "Bartender")),
			"ruleset": str(state.get("ruleset_label", "High Five")),
			"bonus": "Cash out after any win or double your prize.",
			"pot": Duel.prize(state),
			"die_0": int(public_dice[0]) if public_dice.size() > 0 else 6,
			"die_1": int(public_dice[1]) if public_dice.size() > 1 else 5,
			"die_2": int(public_dice[2]) if public_dice.size() > 2 else 4,
			"die_3": int(public_dice[3]) if public_dice.size() > 3 else 3,
			"die_4": int(public_dice[4]) if public_dice.size() > 4 else 2,
		},
		"status_summary": "%s runs High Five at the %s." % [str(state.get("dealer_name", "The bartender")), str(state.get("bar_name", "bar"))],
		"effect_summary": "Highest total wins. Cash out at 2x, 4x or 8x your bet. Ties return the stake.",
		"state_badge": badge,
	}


func _dice_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var state: Dictionary = game_states.get(get_id(), {}) if typeof(game_states.get(get_id(), {})) == TYPE_DICTIONARY else {}
	if state.is_empty():
		state = _fallback_state(run_state, environment)
		_apply_grand_casino_bartender_assignment(state, run_state, environment)
		game_states[get_id()] = state
		environment["game_states"] = game_states
		return state
	_apply_grand_casino_bartender_assignment(state, run_state, environment)
	if _state_is_current(state):
		return state
	var normalized := _normalize_state(state)
	game_states[get_id()] = normalized
	environment["game_states"] = game_states
	return normalized


func _dice_state_preview(run_state: RunState, environment: Dictionary) -> Dictionary:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var stored: Variant = game_states.get(get_id(), {})
	var has_stored_state := typeof(stored) == TYPE_DICTIONARY and not (stored as Dictionary).is_empty()
	# Copy the shell and borrow patron and result records read-only.
	var stored_state := stored as Dictionary if has_stored_state else {}
	var state: Dictionary
	if not has_stored_state:
		state = _fallback_state(run_state, environment)
	elif _state_is_current(stored_state):
		state = stored_state.duplicate(false)
	else:
		state = stored_state.duplicate(true)
	_apply_grand_casino_bartender_assignment(state, run_state, environment, true)
	return state if _state_is_current(state) else _normalize_state(state)


func _table_state(run_state: RunState, environment: Dictionary, observational: bool = false) -> Dictionary:
	return _dice_state_preview(run_state, environment) if observational else _dice_state(run_state, environment)


func _table_state_preview(run_state: RunState, environment: Dictionary) -> Dictionary:
	return _dice_state_preview(run_state, environment)


func _update_environment_table(environment: Dictionary, table: Dictionary) -> void:
	_update_environment_state(environment, table)


func _apply_grand_casino_bartender_assignment(state: Dictionary, run_state: RunState, environment: Dictionary, observational: bool = false) -> void:
	if run_state == null:
		return
	var assignment := run_state.grand_casino_staff_member_for_game_preview(get_id(), environment) if observational else run_state.grand_casino_staff_member_for_game(get_id(), environment)
	var assignment_id := str(assignment.get("id", "")).strip_edges()
	if assignment_id.is_empty():
		return
	var assignment_day := maxi(1, int(assignment.get("day", run_state.game_day())))
	var previous_id := str(state.get("staff_assignment_id", "")).strip_edges()
	state["staff_assignment_day"] = assignment_day
	if previous_id == assignment_id:
		return
	var profile_rng := run_state.grand_casino_staff_profile_rng("bartender", assignment_id, assignment_day)
	var dealer_name := str(assignment.get("name", "Bartender"))
	var profile := _generate_dealer_profile(profile_rng, dealer_name, str(state.get("edge_tier", "standard")))
	profile["identity_id"] = assignment_id
	profile["style_id"] = str(assignment.get("style_id", "rafi"))
	state["dealer_name"] = dealer_name
	state["dealer_profile"] = profile
	state["staff_assignment_id"] = assignment_id


func _normalize_state(state: Dictionary) -> Dictionary:
	var normalized := state.duplicate(true)
	normalized["schema"] = STATE_SCHEMA
	normalized["version"] = STATE_VERSION
	normalized["ruleset_family"] = RULESET
	normalized["ruleset_label"] = "High Five"
	# Old streaks were independent paid hands. They never create a new prize.
	var old_streak := clampi(int(state.get("streak", 0)), 0, Duel.REGULARS.size() - 1)
	normalized.opener = posmod(int(state.get("opener", old_streak)), Duel.REGULARS.size())
	normalized.entry_stake = maxi(0, int(state.get("entry_stake", 0)))
	normalized.streak = clampi(int(state.get("streak", 0)), 0, Duel.REGULARS.size()) if normalized.entry_stake > 0 else 0
	normalized.erase("sweep_minimum")
	normalized.erase("rake_percent")
	normalized["patrons"] = Duel.REGULARS.duplicate(true)
	normalized["rail_bettors"] = normalized.patrons
	var tier := str(normalized.get("edge_tier", "standard"))
	if not EDGE_TIER_ORDER.has(tier):
		tier = "standard"
	normalized["edge_tier"] = tier
	normalized["dealer_name"] = str(normalized.get("dealer_name", "Bartender"))
	normalized["bar_name"] = str(normalized.get("bar_name", "bar top"))
	normalized["table_key"] = str(normalized.get("table_key", "%s:%s" % [normalized["dealer_name"], normalized["bar_name"]]))
	normalized["dealer_profile"] = _normalize_dealer_profile(normalized.get("dealer_profile", {}), normalized)
	var ladder := _int_array(normalized.get("stake_ladder", []))
	if ladder.is_empty():
		ladder = [2, 5, 10, 20, 40]
	ladder.sort()
	normalized["stake_ladder"] = ladder
	normalized["selected_stake_index"] = clampi(int(normalized.get("selected_stake_index", 0)), 0, maxi(0, ladder.size() - 1))
	normalized["eyes_alert"] = clampi(int(normalized.get("eyes_alert", 0)), 0, 6)
	normalized["carryover_pot"] = maxi(0, int(normalized.get("carryover_pot", 0)))
	normalized["rounds_played"] = maxi(0, int(normalized.get("rounds_played", 0)))
	normalized["last_result"] = _copy_dict(normalized.get("last_result", {}))
	normalized["normalized_version"] = STATE_VERSION
	return normalized


func _state_is_current(state: Dictionary) -> bool:
	return str(state.get("schema", "")) == STATE_SCHEMA and int(state.get("version", 0)) == STATE_VERSION and int(state.get("normalized_version", 0)) == STATE_VERSION


func _update_environment_state(environment: Dictionary, state: Dictionary) -> void:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	state["normalized_version"] = STATE_VERSION
	game_states[get_id()] = state if _state_is_current(state) else _normalize_state(state)
	environment["game_states"] = game_states


func _normalized_ui_state(run_state: RunState, _environment: Dictionary, ui_state: Dictionary, state: Dictionary) -> Dictionary:
	var cup := ui_state.duplicate(true)
	cup.selected_stake_index = _selected_stake_index(state, cup)
	cup.rolled = bool(cup.get("rolled", false))
	cup.shake_number = 0
	cup.reroll = []
	if cup.rolled:
		cup.shake_number = clampi(int(ui_state.get("shake_number", 1)), 1, MAX_SHAKES)
		cup.dice = _int_dice(cup.get("dice", []))
		cup.rival = _int_dice(cup.get("rival", []))
		# A pre-duel checkpoint can contain a real roll and an agreed stake but
		# no opponent. Keep those dice and bring the rival to the same throw.
		if cup.rival.size() != DICE_COUNT or cup.dice.size() != DICE_COUNT:
			var recovery := {}
			for i in cup.shake_number:
				Duel.advance(state, recovery, Duel.ALL)
			cup.rival = recovery.rival
			if cup.dice.size() != DICE_COUNT:
				cup.dice = recovery.dice
		cup.reroll = _index_array(ui_state.get("reroll", []))
		if not cup.has("duel") and cup.reroll.is_empty():
			cup.reroll = Duel.suggested(cup.dice, cup.shake_number)
		cup.duel = true
	cup.shake = Tricks.normalized_shake(ui_state.get("shake", {}))
	cup.palm = Tricks.normalized_palm(ui_state.get("palm", {})) if cup.rolled else {}
	cup.bar_dice_ritual_phase = "shake" if cup.rolled else "settle" if state.last_result.has("seat") and not state.last_result.get("cashed_out", false) else "agree_wager"
	return cup


func _surface_time_msec(ui_state: Dictionary) -> int:
	if ui_state.has("surface_time_msec"):
		return maxi(0, int(ui_state.get("surface_time_msec", 0)))
	return Time.get_ticks_msec()


func _patron_watch_info(state: Dictionary) -> Dictionary:
	var pressure := 0
	var watch_count := 0
	var patrons: Array = state.get("patrons", []) if typeof(state.get("patrons", [])) == TYPE_ARRAY else []
	for patron_value in patrons:
		if typeof(patron_value) != TYPE_DICTIONARY:
			continue
		var patron: Dictionary = patron_value
		if bool(patron.get("watching", true)):
			watch_count += 1
			pressure += int(patron.get("snitch_risk", 0)) + 8
	return {
		"pressure": pressure,
		"watch_count": watch_count,
	}


func _generated_stake_ladder(environment: Dictionary, rng: RngStream) -> Array:
	var economic_profile: Dictionary = environment.get("economic_profile", {}) if typeof(environment.get("economic_profile", {})) == TYPE_DICTIONARY else {}
	var floor := maxi(1, int(economic_profile.get("stake_floor", 2)))
	var ceiling := maxi(floor, int(economic_profile.get("stake_ceiling", 80)))
	var templates := [
		[2, 5, 10, 20, 40],
		[5, 10, 20, 40, 80],
		[1, 2, 5, 10, 25],
	]
	var source: Array = rng.pick(templates, templates[0])
	var ladder: Array = []
	for chip_value in source:
		var chip := clampi(int(chip_value), floor, ceiling)
		if not ladder.has(chip):
			ladder.append(chip)
	if ladder.is_empty():
		ladder = [floor]
	ladder.sort()
	return ladder


func _generate_dealer_profile(rng: RngStream, dealer_name: String, tier: String) -> Dictionary:
	return {
		"name": dealer_name,
		"role": "bar_dice_caller",
		"style": "bar",
		"attention_base": 16 if tier == "friendly" else 24 if tier == "standard" else 32,
		"tell": str(rng.pick(["watches the cup lip", "counts locked dice", "checks hands after shakes"], "watches the cup lip")),
		"read_style": "double or nothing",
		"uniform_accent": "bar towel",
		"gaze_speed": rng.randi_range(80, 130),
		"blink_offset": rng.randi_range(0, 1800),
		"accent": _color_name(str(rng.pick(["cyan", "teal", "yellow", "pink"], "teal"))),
	}


func _normalize_dealer_profile(value: Variant, state: Dictionary) -> Dictionary:
	var dealer := _copy_dict(value)
	if dealer.is_empty():
		var rng := RngStream.new()
		rng.configure(JsonCoerceScript._stable_hash("%s:dealer" % str(state.get("table_key", "bar"))))
		dealer = _generate_dealer_profile(rng, str(state.get("dealer_name", "Bartender")), str(state.get("edge_tier", "standard")))
	dealer["name"] = str(dealer.get("name", state.get("dealer_name", "Bartender")))
	dealer["role"] = str(dealer.get("role", "bar_dice_caller"))
	dealer["attention_base"] = clampi(int(dealer.get("attention_base", 24)), 6, 70)
	dealer["tell"] = str(dealer.get("tell", "tracks the cup"))
	dealer["read_style"] = str(dealer.get("read_style", "double or nothing"))
	dealer["uniform_accent"] = str(dealer.get("uniform_accent", "bar towel"))
	dealer["gaze_speed"] = clampi(int(dealer.get("gaze_speed", 95)), 45, 180)
	dealer["blink_offset"] = maxi(0, int(dealer.get("blink_offset", 0)))
	if not dealer.has("accent"):
		dealer["accent"] = _color_name("teal")
	return dealer


func _selected_stake_index(state: Dictionary, ui_state: Dictionary) -> int:
	var ladder := _int_array(state.get("stake_ladder", []))
	return clampi(int(ui_state.get("selected_stake_index", state.get("selected_stake_index", 0))), 0, maxi(0, ladder.size() - 1))


func _active_stake_from_context(stake: int, state: Dictionary, ui_state: Dictionary, _run_state: RunState, _environment: Dictionary) -> int:
	var ladder := _int_array(state.get("stake_ladder", []))
	if ladder.is_empty():
		return 0
	if state.streak > 0:
		return Duel.prize(state)
	var selected := _selected_stake_index(state, ui_state)
	if not ui_state.has("selected_stake_index") and stake > 0:
		selected = _nearest_chip_index(ladder, stake)
	return int(ladder[selected])


func _ante_block_reason(state: Dictionary, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> String:
	var stake := _active_stake_from_context(0, state, ui_state, run_state, environment)
	var capacity := run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else 0
	if _sealed_bar_dice_stake(stake, state, ui_state, run_state, environment) > 0 and stake <= capacity:
		return ""
	if state.streak > 0:
		return "The full prize is no longer available to risk. Cash out to start again."
	var minimum := 0
	for chip in _int_array(state.get("stake_ladder", [])):
		if _sealed_bar_dice_stake(chip, state, {}, null, environment) > 0:
			minimum = chip if minimum == 0 else mini(minimum, chip)
	var currency := GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	if minimum > capacity:
		return "Need %s to play this table." % PlayerTextScript.format_currency_amount(currency, minimum)
	if stake > capacity:
		return "Pick a smaller bet."
	return "Pick a bet within the table limits."


func _sealed_bar_dice_stake(stake: int, state: Dictionary, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> int:
	# Reject stakes outside the authored ladder or staged selection.
	if stake <= 0:
		return 0
	var ladder := _int_array(state.get("stake_ladder", []))
	# A continuation can exceed the chip ladder. Only the prior result
	# can quote that amount and it must belong to this exact entry bet.
	if state.streak > 0:
		if state.streak >= Duel.REGULARS.size() or stake != Duel.prize(state):
			return 0
		var prior: Dictionary = state.last_result
		if int(prior.get("gross_payout", 0)) != stake or prior.get("cashed_out", false):
			return 0
		if int(ladder[_selected_stake_index(state, ui_state)]) != int(state.entry_stake):
			return 0
		return stake
	if ladder.is_empty() or not ladder.has(stake):
		return 0
	var economic_profile: Dictionary = environment.get("economic_profile", {}) if typeof(environment.get("economic_profile", {})) == TYPE_DICTIONARY else {}
	var stake_floor := maxi(1, int(economic_profile.get("stake_floor", int(ladder[0]))))
	var stake_ceiling := maxi(stake_floor, int(economic_profile.get("stake_ceiling", int(ladder[ladder.size() - 1]))))
	if run_state != null:
		stake_ceiling = run_state.wager_stake_ceiling(stake_ceiling)
	if ui_state.has("selected_stake_index"):
		var selected := clampi(int(ui_state.get("selected_stake_index", 0)), 0, ladder.size() - 1)
		if int(ladder[selected]) != stake:
			return 0
	if stake < stake_floor or stake > stake_ceiling:
		if _accepted_cup_ante(state, ui_state, run_state, environment) != stake:
			return 0
	return stake


func _accepted_cup_ante(state: Dictionary, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> int:
	if run_state == null:
		return 0
	var state_key := transient_state_key_context()
	if state_key != get_id() and not state_key.begins_with("%s:" % get_id()):
		state_key = get_id()
	var binding := RunState.action_authority_table_binding(state_key, environment)
	var canonical_environment := run_state.current_environment
	if canonical_environment.is_empty() or binding != RunState.action_authority_table_binding(state_key, canonical_environment):
		return 0
	var states: Dictionary = canonical_environment.get("game_states", {}) if typeof(canonical_environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var table_value: Variant = states.get(state_key, states.get(get_id(), {}))
	if typeof(table_value) != TYPE_DICTIONARY:
		return 0
	var table: Dictionary = table_value
	# Funding owns the checkpoint update.
	var ledger := ActionAuthorityScript.validate_persisted_ledger_cow(table.get(ActionAuthorityScript.LEDGER_KEY, {}), binding)
	if ledger.is_empty():
		return 0
	var session: Dictionary = ledger.get("session", {})
	var phase := str(session.get("bar_dice_ritual_phase", ""))
	var rolled_value: Variant = session.get("rolled")
	if typeof(rolled_value) != TYPE_BOOL or str(ui_state.get("bar_dice_ritual_phase", "")) != phase or ui_state.get("rolled") != rolled_value:
		return 0
	if phase == "cover":
		if bool(rolled_value):
			return 0
	elif phase in ["shake", "throw", "reveal", "call"]:
		if not bool(rolled_value):
			return 0
		var dice_value: Variant = session.get("dice")
		var caller_dice: Variant = ui_state.get("dice")
		if typeof(dice_value) != TYPE_ARRAY or typeof(caller_dice) != TYPE_ARRAY or dice_value.size() != DICE_COUNT or caller_dice.size() != DICE_COUNT:
			return 0
		for index in range(DICE_COUNT):
			var face: Variant = dice_value[index]
			var caller_face: Variant = caller_dice[index]
			if typeof(face) not in [TYPE_INT, TYPE_FLOAT] or typeof(caller_face) not in [TYPE_INT, TYPE_FLOAT]:
				return 0
			if float(face) != float(int(face)) or int(face) < 1 or int(face) > DIE_FACES or float(caller_face) != float(int(face)) or int(caller_face) != int(face):
				return 0
		var shake_value: Variant = session.get("shake_number")
		if typeof(shake_value) not in [TYPE_INT, TYPE_FLOAT] or float(shake_value) != float(int(shake_value)) or int(shake_value) < 1 or int(shake_value) > MAX_SHAKES or int(ui_state.get("shake_number", 0)) != int(shake_value):
			return 0
	else:
		return 0
	var ladder := _int_array(table.get("stake_ladder", []))
	if ladder != _int_array(state.get("stake_ladder", [])):
		return 0
	var selected_value: Variant = session.get("selected_stake_index")
	if typeof(selected_value) not in [TYPE_INT, TYPE_FLOAT] or float(selected_value) != float(int(selected_value)):
		return 0
	var selected := int(selected_value)
	if selected < 0 or selected >= ladder.size() or not ui_state.has("selected_stake_index") or int(ui_state.selected_stake_index) != selected:
		return 0
	var ante := int(ladder[selected])
	if ante <= 0 or session.has(AGREED_ANTE_KEY) != ui_state.has(AGREED_ANTE_KEY):
		return 0
	if session.has(AGREED_ANTE_KEY):
		var agreed: Variant = session[AGREED_ANTE_KEY]
		var caller_agreed: Variant = ui_state[AGREED_ANTE_KEY]
		if typeof(agreed) not in [TYPE_INT, TYPE_FLOAT] or typeof(caller_agreed) not in [TYPE_INT, TYPE_FLOAT]:
			return 0
		if float(agreed) != float(int(agreed)) or int(agreed) != ante or float(caller_agreed) != float(int(caller_agreed)) or int(caller_agreed) != ante:
			return 0
	# Infer the ante only for validated legacy cups without an explicit ante.
	return ante


func _nearest_chip_index(ladder: Array, stake: int) -> int:
	var best_index := 0
	var best_dist := 999999
	for i in range(ladder.size()):
		var dist := absi(int(ladder[i]) - stake)
		if dist < best_dist:
			best_dist = dist
			best_index = i
	return best_index


func _bar_dice_ritual_authority(run_state: RunState, environment: Dictionary, state: Dictionary, ui_state: Dictionary, active_stake: int, last_result: Dictionary) -> Dictionary:
	var ritual_phase := str(ui_state.get("bar_dice_ritual_phase", "agree_wager"))
	var covered := active_stake if ritual_phase not in ["agree_wager", "settle"] else 0
	var opponent_cash := active_stake
	var result_ref := ""
	if ritual_phase == "settle" and not last_result.is_empty():
		result_ref = "bar_dice:%s:%d:%s" % [
			str(state.get("table_key", "table")),
			int(state.get("rounds_played", 0)),
			RuntimeScript.canonical_fingerprint({
				"dice": last_result.get("player_dice", []),
				"outcome": last_result.get("outcome", ""),
				"delta": last_result.get("bankroll_delta", 0),
			}),
		]
	return {
		"round_id": "%s:%d" % [str(state.get("table_key", "table")), int(state.get("rounds_played", 0)) + (0 if ritual_phase == "settle" else 1)],
		"result_serial": int(state.get("rounds_played", 0)),
		"available_cash": maxi(0, run_state.wager_balance_for_game(get_id(), environment)) if run_state != null else 0,
		"opponent_available_cash": opponent_cash,
		"proposed_total": active_stake,
		"covered_total": covered,
		"returned_stake": int(last_result.get("stake", 0)) if ritual_phase == "settle" and last_result.get("outcome") == "push" else 0,
		"at_risk_total": covered,
		"cover_status": "pending" if ritual_phase == "agree_wager" else "accepted",
		"authoritative_result_ref": result_ref,
		"outcome": str(last_result.get("outcome", "")) if ritual_phase == "settle" else "",
		"payout": maxi(0, int(last_result.get("gross_payout", 0))) if ritual_phase == "settle" else 0,
		"net_change": int(last_result.get("bankroll_delta", 0)) if ritual_phase == "settle" else 0,
		"rake": maxi(0, int(last_result.get("rake", 0))) if ritual_phase == "settle" else 0,
		"carryover_pot": maxi(0, int(state.get("carryover_pot", 0))),
		"rounds_played": int(state.get("rounds_played", 0)),
		"attention": clampi((run_state.suspicion_level() if run_state != null else 0) + Duel.REGULARS.size() * 8, 0, 100),
		"interrupted": false,
		"interruption_reason": "",
		"aftermath_receipt": "",
		"settlement_receipt": result_ref,
	}


func _action_def(action_id: String) -> Dictionary:
	for action_value in definition.get("legal_actions", []):
		if typeof(action_value) == TYPE_DICTIONARY and str((action_value as Dictionary).get("id", "")) == action_id:
			return (action_value as Dictionary).duplicate(true)
	for action_value in definition.get("cheat_actions", []):
		if typeof(action_value) == TYPE_DICTIONARY and str((action_value as Dictionary).get("id", "")) == action_id:
			return (action_value as Dictionary).duplicate(true)
	return {}


func _int_dice(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry in value:
		result.append(clampi(int(entry), 0, DIE_FACES))
	return result


func _index_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry in value:
		var index := int(entry)
		if index >= 0 and index < DICE_COUNT and not result.has(index):
			result.append(index)
	result.sort()
	return result


func _color_name(name: String) -> Dictionary:
	return {"name": name}
