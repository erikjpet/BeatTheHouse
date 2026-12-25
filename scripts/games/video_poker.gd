class_name VideoPokerGame
extends "res://scripts/games/video_poker_room_source.gd"

# Models cabinet wagers, holds, paytables, and Double Up.

const CardShoeScript := preload("res://scripts/core/card_shoe.gd")
const VideoPokerRendererScript := preload("res://scripts/games/video_poker_renderer.gd")
const ReplayScript := preload("res://scripts/games/sealed_action_replay.gd")
const ActionAuthorityScript := preload("res://scripts/core/blackjack_action_authority.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Sleight := preload("res://scripts/games/cheats/sleight.gd")
const StuckHold := preload("res://scripts/games/video_poker/stuck_hold.gd")
const Glitch := preload("res://scripts/games/video_poker/payout_glitch.gd")

const HAND_SIZE := 5
const PENDING_HAND_UI_KEY := "pending_hand_ui"
const FLIP_CHANNEL := "video_poker_flip"
const FLIP_DURATION_MSEC := 760
const RANK_JACK := 11
# Each cabinet stakes one to five coins at its own denomination.
const COIN_LEVELS := [1, 2, 3, 4, 5]
const BET_LADDER := COIN_LEVELS
const MAX_BET_LEVEL := 4
const MAX_COIN_LEVEL := 4
const DOUBLE_UP_CAP := 5
const DOUBLE_UP_RESULT_HOLD_MSEC := 1500
const SEQUENTIAL_ROYAL_BONUS := 400
const DRAW_CASCADE_CHANNEL := "video_poker_cascade"
const WELD_ACTION := "mark_holds"
const GLITCH_ACTION := "payout_glitch"
const LENS := Vector2(903, 82)
const STRATEGY_SAMPLE_CAP := 1024
const STRATEGY_CACHE_LIMIT := 128
const VIDEO_POKER_RITUAL_CONTRACT := "game_ritual/1"
const VIDEO_POKER_RITUAL_ID := "video_poker.machine_session"

const RANK_WORD := {
	2: "Twos", 3: "Threes", 4: "Fours", 5: "Fives", 6: "Sixes", 7: "Sevens",
	8: "Eights", 9: "Nines", 10: "Tens", 11: "Jacks", 12: "Queens", 13: "Kings", 14: "Aces",
}
const SUIT_WORD := {0: "Spades", 1: "Hearts", 2: "Clubs", 3: "Diamonds"}

var machine_renderer := VideoPokerRendererScript.new()
const STRATEGY_HINT_SLICE_USEC := 3000
const STRATEGY_HINT_MAX_COMPLETIONS_PER_SLICE := 2048
var _strategy_hint_job: Dictionary = {}
var _strategy_hold_cache: Dictionary = {}
var _strategy_hold_cache_order: Array[String] = []


func uses_room_focus() -> bool:
	return true


func sealed_action_authority_script() -> Script:
	return ActionAuthorityScript


func defers_embedded_action_presentation_refresh(run_state: RunState, _environment: Dictionary) -> bool:
	# Defer the full cabinet refresh to the guarded next frame.
	return run_state != null and not run_state.is_tutorial_run()


func sealed_action_authority_contract() -> Dictionary:
	return {
		"resolve_proposal_method": &"_machine_game_resolve_proposal",
		"wager_cost_proposal_method": &"_machine_game_wager_cost_proposal",
		# Mutate only the bound cabinet before host settlement.
		"trusted_candidate_resolve_method": &"_machine_game_resolve_candidate",
		"trusted_candidate_wager_method": &"_machine_game_wager_cost_candidate",
		"compact_authority_evidence_method": &"_machine_game_authority_evidence",
		"trusted_candidate_structural_replay_match": true,
		"lightweight_resolution_candidate": true,
		"trusted_candidate_shallow_machine_detach": true,
		"in_place_nonrejecting_commit": true,
		"active_replay_limit": 2,
		"surface_intent_key": "",
		"surface_intent_index_key": "",
		"retry_surface_actions": ["video_poker_retry_pending", "video_poker_draw"],
		"cancel_surface_actions": ["video_poker_cancel_pending"],
		"proposal_requires_apply_key": "machine_game_proposal_requires_apply",
		"authoritative_result_marker": "sealed_action_authoritative",
		"place_bet_action": "",
		"host_pointer_intent": false,
	}


func enter(run_state: RunState, environment: Dictionary) -> Dictionary:
	_strategy_hint_job.clear()
	var result: Dictionary = super.enter(run_state, environment)
	var state: Dictionary = _machine_state(run_state, environment)
	result["message"] = "%s: %s %s, %d Play. Bet 1-5 coins, hold, draw, double up." % [
		str(state.get("machine_name", "Video Poker")),
		str(_variant(state).get("label", "Jacks or Better")),
		str(_paytable_tier(state).get("label", "Standard")),
		_hand_count(state),
	]
	return result


# Provides display/input state for the screen without mutating RunState.
func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var state: Dictionary = _machine_state(run_state, environment)
	var variant: Dictionary = _variant(state)
	var cabinet: Dictionary = _cabinet_spec(str(state.get("cabinet_id", "jacks_or_better")))
	var ui: Dictionary = _normalized_ui_state(ui_state)
	ui["denomination_index"] = _next_playable_denomination_index(state, _denomination_index(ui, state) - 1, run_state, environment)
	ui["bet_level"] = _affordable_bet_level(state, ui, run_state, environment)
	var last_result: Dictionary = _copy_dict(state.get("last_result", {}))
	var hand_active := bool(ui.get("hand_active", false))
	var double_phase := bool(ui.get("double_active", false)) and _pending_double_credits(last_result) > 0
	var double_result_phase := _double_up_result_visible(last_result, ui)
	var showing_result := not hand_active and not last_result.is_empty()
	var idle_phase := not hand_active and last_result.is_empty() and not double_phase and not double_result_phase
	var phase := "double_result" if double_result_phase else ("double_up" if double_phase else ("idle" if idle_phase else ("settled" if showing_result else "hold")))
	var bet_level := _bet_level(ui)
	var coin_count := _coin_count_for_level(bet_level)
	var denomination_index := _denomination_index(ui, state)
	var coin_value := _coin_value(state, denomination_index)
	var hand_count := _hand_count(state)
	var total_bet := _wager_for(state, ui)
	var wager_currency := GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	var wager_capacity := maxi(0, run_state.wager_capacity_for_game(get_id(), environment))

	var hand: Array = []
	var final_hands: Array = []
	var hand_results: Array = []
	var holds: Array = []
	var scoring_indices: Array = []
	var drawn_indices: Array = []
	var category := ""
	var pay_label := ""
	var pay_mult := 0
	if phase == "idle":
		hand = _presentation_cards(HAND_SIZE)
	elif phase == "settled" or phase == "double_up" or phase == "double_result":
		hand = CardShoeScript.card_array(last_result.get("hand", []))
		final_hands = _hands_array(last_result.get("hands", []))
		hand_results = _copy_array(last_result.get("hand_results", []))
		scoring_indices = _index_array(last_result.get("scoring_indices", []))
		drawn_indices = _index_array(last_result.get("drawn_indices", []))
		category = str(last_result.get("pay_key", ""))
		pay_label = str(last_result.get("pay_label", ""))
		pay_mult = int(last_result.get("pay_mult", 0))
	else:
		hand = _dealt_hand(run_state, state, ui)
		holds = _index_array(ui.get("holds", []))
	if hand.size() != HAND_SIZE:
		hand = _presentation_cards(HAND_SIZE) if phase == "idle" else _dealt_hand(run_state, state, ui)

	var opening := _evaluate(hand, _wild_ranks(variant)) if phase == "hold" else {}
	var opening_pay := _pay_for(opening, variant) if phase == "hold" else {}
	var jam := StuckHold.jam(ui.get("jam", {}))
	var suggested := _with_jam(_suggested_holds(hand, variant, opening, opening_pay), jam) if phase == "hold" else []
	var paying_cards := suggested if int(opening_pay.get("mult", 0)) > 0 else []
	var poker_hat_strategy_active := phase == "hold" and _item_bonus("video_poker_strategy_hint", run_state, false) > 0
	var recommended_holds: Array = []
	var strategy_hint_pending := false
	if poker_hat_strategy_active:
		var hint := _strategy_hint_projection(hand, variant, state, coin_count, coin_value, bet_level >= MAX_BET_LEVEL, "%d|%s|%s" % [run_state.get_instance_id(), str(environment.get("id", "")), transient_state_key_context()])
		recommended_holds = hint.holds if bool(hint.pending) else _with_jam(hint.holds, jam)
		strategy_hint_pending = bool(hint.pending)
	else:
		_strategy_hint_job.clear()
	var weld := StuckHold.normalized(ui.get("weld", {})) if phase == "hold" else {}
	var glitch := _glitch_view(ui, state, last_result, phase, run_state, environment)
	var win_credits := int(last_result.get("win_credits", 0)) if (phase == "settled" or phase == "double_up" or phase == "double_result") else 0
	var pending_double := _pending_double_credits(last_result)
	var double_view: Dictionary = _double_up_result_view(last_result) if phase == "double_result" else (_public_double_up_view(_double_up_view(run_state, state, ui, last_result)) if phase == "double_up" else {})
	var flip: Dictionary = _active_flip(ui, last_result, hand_active)
	var pit_boss: Dictionary = run_state.pit_boss_watch_status(environment)
	var display_hands: Array = []
	if phase == "settled" or phase == "double_up" or phase == "double_result":
		display_hands = final_hands
	else:
		for _hand_index in range(hand_count):
			display_hands.append(hand)
	var winning_pay_keys: Array = []
	for result_value in hand_results:
		if typeof(result_value) != TYPE_DICTIONARY:
			continue
		var result_row: Dictionary = result_value
		var result_key := str(result_row.get("pay_key", ""))
		if int(result_row.get("total", 0)) > 0 and not result_key.is_empty() and not winning_pay_keys.has(result_key):
			winning_pay_keys.append(result_key)
	var rendered_hand_signatures: Array = []
	for display_hand_value in display_hands:
		rendered_hand_signatures.append(_hand_signature(display_hand_value if typeof(display_hand_value) == TYPE_ARRAY else []))
	var outcome_headline := ""
	if phase == "settled":
		if win_credits > 0:
			outcome_headline = "WIN: %s • PAID %s" % [pay_label.to_upper(), PlayerTextScript.format_currency_amount(wager_currency, win_credits, true)]
		else:
			outcome_headline = "NO PAY • SET YOUR BET AND PRESS DEAL"
	elif phase == "double_result":
		var double_outcome := str(last_result.get("double_outcome", "lose"))
		var picked_rank := int(last_result.get("double_pick_rank", 0))
		var dealer_rank := int(last_result.get("double_dealer_rank", 0))
		outcome_headline = "DOUBLE UP %s: %s VS %s" % [double_outcome.to_upper(), _rank_word_single(picked_rank).to_upper(), _rank_word_single(dealer_rank).to_upper()]
	elif phase == "hold":
		outcome_headline = "TAP CARDS TO HOLD • THEN PRESS DRAW"
	else:
		outcome_headline = "SET 1-5 COINS PER HAND • PRESS DEAL"
	var result_detail := outcome_headline
	if phase == "settled" and bool(last_result.get("stuck_fault", false)):
		result_detail = "SAME CARD TWICE • THE MACHINE FAULTED • THE WELD LET GO"

	var spec: Dictionary = GameModule.surface_spec({
		"surface_renderer": "card_machine",
		"surface_ui_preference_keys": ["easy_mode"],
		"room_focus_size": VideoPokerRendererScript.DESIGN_SIZE,
		"surface_back_rect": {"x": 796, "y": 29, "w": 86, "h": 34},
		"easy_mode": ui.easy_mode,
		"assisted_hand": ui.assisted_hand,
		"eyes": _eyes(run_state, environment, not weld.is_empty()),
		"weld": weld,
		"weld_green": _weld_green(run_state),
		"weld_heat": Sleight.quote(self, run_state, environment, _weld_heat(run_state)),
		"jam": jam,
		"jam_live": StuckHold.applies(jam, int(state.get("hands_played", 0))) and phase == "hold",
		"jam_heat": Sleight.quote(self, run_state, environment, StuckHold.DEAL_HEAT),
		"jam_twins": StuckHold.twins(hand, jam) if phase == "hold" and StuckHold.applies(jam, int(state.get("hands_played", 0))) else [],
		"stuck_slot": int(last_result.get("stuck_slot", -1)) if phase == "settled" else -1,
		"stuck_fault": bool(last_result.get("stuck_fault", false)) and phase == "settled",
		"glitch": glitch,
		"trick_verdict": ui.get("trick_verdict", {}),
		"weld_fx": ui.get("weld_fx", {}),
		"cash_fx": ui.get("cash_fx", {}) if phase == "settled" else {},
		"cheat_beat": ui.get("cheat_beat", {}),
		"opening_pay": opening_pay,
		"paying_cards": paying_cards,
		"surface_time_msec": _surface_time_msec(ui),
		"can_increase": coin_count < 5 and total_bet + coin_value * hand_count <= wager_capacity,
		"can_change_coin": _next_playable_denomination_index(state, denomination_index, run_state, environment) != denomination_index,
		"hat_heat": maxi(0, _item_bonus("video_poker_win_heat", run_state, false)),
		"sequential_bonus": SEQUENTIAL_ROYAL_BONUS * coin_value * 5,
		"last_double": str(last_result.get("double_outcome", "")),
		"last_bet": int(last_result.get("bet_credits", 0)),
		"last_gross": int(last_result.get("gross_credits", 0)),
		"last_bonus": int(last_result.get("bonus_credits", 0)),
		"surface_renderer_opaque": true,
		"surface_life": "screen",
		"surface_cast": "machine",
		"surface_controls_native": true,
		"surface_fixed_price_actions": true,
		"surface_stake_controls_required": false,
		"surface_embeds_outcomes": true,
		"money_presentation_animation_channel": FLIP_CHANNEL,
		"surface_animates_idle": true,
		"surface_realtime_state_refresh": strategy_hint_pending or double_result_phase or glitch.active,
		"reduce_motion": bool(ui.get("reduce_motion", false)),
		"phase": phase,
		"machine_name": str(state.get("machine_name", "Video Poker")),
		"cabinet_id": str(state.get("cabinet_id", "jacks_or_better")),
		"cabinet_identity": str(cabinet.get("identity", "")),
		"cabinet_theme": str(cabinet.get("theme", "retro")),
		"cabinet_primary": str(cabinet.get("primary", "#19d6ff")),
		"cabinet_secondary": str(cabinet.get("secondary", "#ff4fd8")),
		"cabinet_body": str(cabinet.get("body", "#111a2b")),
		"cabinet_glass": str(cabinet.get("glass", "#071323")),
		"cabinet_button": str(cabinet.get("button", "#1ac8ff")),
		"cabinet_trim": str(cabinet.get("trim", "#f7ef75")),
		"cabinet_key": str(state.get("cabinet_key", "")),
		"variant_id": str(state.get("variant_id", "jacks_or_better")),
		"variant_label": str(variant.get("label", "Jacks or Better")),
		"paytable_tier_id": str(state.get("paytable_tier_id", "standard")),
		"paytable_tier_label": str(_paytable_tier(state).get("label", "Standard")),
		"bet_level": bet_level,
		"bet_options": COIN_LEVELS,
		"coin_count": coin_count,
		"coin_value": coin_value,
		"coin_label": _coin_label(state, denomination_index),
		"coin_denominations": _coin_denominations(state),
		"denomination_index": denomination_index,
		"hand_count": hand_count,
		"multi_hand_mode": "%d Play" % hand_count,
		"bet_credits": total_bet,
		"win_credits": win_credits,
		"bankroll": wager_capacity,
		"wager_currency": wager_currency,
		"account_balance_text": PlayerTextScript.format_currency_account_balance(wager_currency, wager_capacity),
		"win_amount_text": PlayerTextScript.format_currency_amount(wager_currency, win_credits, true),
		"bet_amount_text": PlayerTextScript.format_currency_amount(wager_currency, total_bet, true),
		"progressive_meter": int(state.get("progressive_meter", PROGRESSIVE_BASE)),
		"hand": hand,
		"hands": final_hands,
		"display_hands": display_hands,
		"rendered_hand_signatures": rendered_hand_signatures,
		"hand_results": hand_results,
		"holds": holds,
		"suggested_holds": suggested,
		"poker_hat_strategy_active": poker_hat_strategy_active,
		"recommended_holds": recommended_holds,
		"recommended_hold_text": _strategy_hint_pending_text() if strategy_hint_pending else _recommended_hold_text(recommended_holds),
		"strategy_hint_pending": strategy_hint_pending,
		"scoring_indices": scoring_indices,
		"drawn_indices": drawn_indices,
		"paytable_rows": _paytable_rows(variant),
		"paytable_bets": BET_LADDER,
		"paytable_columns": BET_LADDER.size(),
		"active_paytable_column": bet_level,
		"highlight_bet_column": bet_level,
		"result_pay_key": category,
		"result_pay_label": pay_label,
		"winning_pay_keys": winning_pay_keys,
		"payout_mult": pay_mult,
		"outcome_headline": outcome_headline,
		"result_detail": result_detail,
		"info_text": _info_text(phase, opening_pay, holds, last_result, weld),
		"result_message": str(last_result.get("summary", "")) if showing_result or double_phase else "",
		"result_bankroll_delta": int(last_result.get("bankroll_delta", 0)) if phase == "settled" else 0,
		"result_suspicion_delta": int(last_result.get("suspicion_delta", 0)) if phase == "settled" else 0,
		"double_up_available": pending_double > 0 and phase == "settled",
		"double_up_view": double_view,
		"pending_double_credits": pending_double,
		"pit_boss_watched": bool(pit_boss.get("watched", false)) if bool(pit_boss.get("active", false)) else false,
		"pit_boss_summary": str(pit_boss.get("summary", "")) if bool(pit_boss.get("active", false)) else "",
		"hands_played": int(state.get("hands_played", 0)),
		"native_selected_surface_actions": _selected_surface_actions(ui),
		"surface_animation_channels": [
			GameModule.surface_animation_channel(
				FLIP_CHANNEL,
				str(flip.get("id", "")),
				FLIP_DURATION_MSEC if not str(flip.get("id", "")).is_empty() else 0,
				int(flip.get("started", 0)),
				{"clock_source": "surface"}
			),
			GameModule.surface_animation_channel(
				DRAW_CASCADE_CHANNEL,
				str(flip.get("id", "")),
				FLIP_DURATION_MSEC if not str(flip.get("id", "")).is_empty() else 0,
				int(flip.get("started", 0)),
				{"clock_source": "surface"}
			),
		],
		"surface_action_blocks": [{
			"actions": ["video_poker_deal", "video_poker_draw", "video_poker_mark", "video_poker_glitch", "video_poker_unjam", "video_poker_double", "video_poker_double_pick", "video_poker_bet_down", "video_poker_bet_one", "video_poker_bet_max", "video_poker_denom", "video_poker_hold", "video_poker_suggest", "video_poker_mark", "video_poker_palm"],
			"while_animation": FLIP_CHANNEL,
			"reason": "Let the cards finish revealing before the next play.",
		}],
		"surface_action_bindings": _video_poker_surface_action_bindings(phase, weld, glitch),
		"surface_audio": GameModule.surface_audio_spec({
			"profile_id": "video_poker_machine",
			"selection_seed": run_state.seed_value if run_state != null else 1,
			"action_cues": {
				"video_poker_hold": "video_poker_hold",
				"video_poker_suggest": "video_poker_hold",
				"video_poker_draw": "video_poker_draw",
				"video_poker_mark": "video_poker_cheat",
				"video_poker_unjam": "video_poker_button",
				"video_poker_glitch": "video_poker_cheat",
				"video_poker_deal": "video_poker_deal",
				"video_poker_denom": "video_poker_button",
				"video_poker_guide": "video_poker_button",
				"video_poker_unmark": "video_poker_button",
				"video_poker_bet_down": "video_poker_button",
				"video_poker_bet_one": "video_poker_button",
				"video_poker_bet_max": "video_poker_button",
				"video_poker_double": "video_poker_double",
				"video_poker_double_pick": "video_poker_hold",
			},
			"state_sync": {"method": "cheat_moves"},
		}),
	})
	spec["ritual_contract"] = VIDEO_POKER_RITUAL_CONTRACT
	spec["ritual_id"] = VIDEO_POKER_RITUAL_ID
	spec["ritual_projection"] = _video_poker_live_ritual_projection(phase, spec, flip, pit_boss, hand_active, last_result)
	return spec


func embedded_action_view_patch(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	# Video Poker's surface state is already the complete post-action machine projection.
	var patch := surface_state(run_state, environment, ui_state)
	# The projection already includes the Draw animation.
	patch["surface_action_realtime_refresh_required"] = false
	return patch


func _video_poker_live_ritual_projection(phase: String, spec: Dictionary, flip: Dictionary, pit_boss: Dictionary, hand_active: bool, last_result: Dictionary) -> Dictionary:
	var ritual_phase := "bankroll"
	if phase == "hold":
		ritual_phase = "initial_deal" if not str(flip.get("id", "")).is_empty() else "hold_selection"
	elif phase == "settled":
		ritual_phase = "result_read"
	elif phase == "double_up":
		ritual_phase = "double_up"
	elif phase == "double_result":
		ritual_phase = "payout"
	var watched := bool(pit_boss.get("active", false)) and bool(pit_boss.get("watched", false))
	var win_credits := int(spec.get("win_credits", 0))
	# Never infer one from a locally invented payout threshold.
	var energy_tier := "lockup" if watched else "big_win" if win_credits >= maxi(20, int(spec.get("bet_credits", 0)) * 10) else "engaged" if hand_active else "quiet"
	var actor_states := {
		"attendant_primary": {"visible": watched, "behavior": "security" if watched else "idle"},
		"neighbour_seats": {"visible": true, "behavior": "reacting" if energy_tier in ["big_win", "lockup"] else "playing", "authority": "none"},
	}
	var object_states := {
		"cabinet_body": {"visual_state": "lockup" if watched else "play" if hand_active else "idle"},
		"cabinet_playfield": {"visual_state": "draw" if phase == "hold" and not str(flip.get("id", "")).is_empty() else "holds" if phase == "hold" else "result" if phase == "settled" else "deal"},
		"cabinet_paytable": {"visual_state": "highlighted" if phase == "settled" else "idle"},
		"cabinet_credit_meter": {"visual_state": "ready", "cash_balance": int(spec.get("bankroll", 0)), "machine_credit_ledger": "unavailable"},
		"cabinet_tower_light": {"visual_state": "security" if watched else "service" if energy_tier == "big_win" else "off"},
		"cabinet_money_path": {"visual_state": "idle", "functional_state": "locked"},
		"card_0_to_4": {"visual_state": "replaced" if phase == "settled" else "held" if phase == "hold" else "dealt", "functional_state": "selectable" if phase == "hold" else "locked"},
	}
	return {
		"phase_id": ritual_phase,
		"cabinet_state": "lockup" if watched else "play" if hand_active else "idle",
		"energy_tier": energy_tier,
		"cash_balance": int(spec.get("bankroll", 0)),
		"machine_credit_ledger_available": false,
		"currency_representability_gap": "W0 direct-bankroll play is authoritative; no machine-credit ledger or Video Poker hand-pay boundary exists.",
		"denomination_label": str(spec.get("coin_label", "1c")),
		"tower_state": "security" if watched else "service" if energy_tier == "big_win" else "off",
		"validator_state": "locked" if hand_active else "ready",
		"button_state": "draw" if phase == "hold" else "deal",
		"result_stage": "card_replacements" if phase == "hold" and not str(flip.get("id", "")).is_empty() else "paytable_read" if phase == "settled" else "idle",
		"held_indices": spec.get("holds", []),
		"drawn_indices": spec.get("drawn_indices", []),
		"paytable_line": str(last_result.get("pay_label", "")),
		"acknowledgement_available": false,
		"actors": actor_states,
		"scene_objects": object_states,
	}


func _video_poker_surface_action_bindings(phase: String, weld: Dictionary, glitch: Dictionary) -> Dictionary:
	var beat := {}
	if int(weld.get("slot", -1)) >= 0:
		beat = {"action": "video_poker_weld", "index": weld.slot}
	elif glitch.active:
		beat = {"action": "video_poker_glitch_tap", "index": int(glitch.next) % 2}
	if not beat.is_empty():
		return {"surface_legal": beat, "legal": beat}
	var primary_action := "video_poker_draw" if phase == "hold" else "video_poker_deal"
	var bindings := {
		"surface_legal": {"action": primary_action, "index": 0},
		"legal": {"action": primary_action, "index": 0},
		"surface_stake_down": {"action": "video_poker_bet_down", "index": 0},
		"surface_stake_up": {"action": "video_poker_bet_one", "index": 0},
		"surface_stake_max": {"action": "video_poker_bet_max", "index": 0},
		"video_poker_deal": {"action": "video_poker_deal", "index": 0},
		"video_poker_draw": {"action": "video_poker_draw", "index": 0},
	}
	for card_index in range(HAND_SIZE):
		bindings["video_poker_hold_%d" % card_index] = {"action": "video_poker_hold", "index": card_index}
	return bindings


# The bet is the module-owned ladder wager (2/5/10/15/20 credits), not a host stake.
func wager_cost_for_context(action_id: String, _stake: int, _run_state: RunState, _environment: Dictionary, ui_state: Dictionary = {}) -> int:
	if action_id == "double_up":
		return 0
	if action_id != "draw":
		return 0
	var state: Dictionary = _machine_state(_run_state, _environment)
	return _wager_for(state, _normalized_ui_state(ui_state))


func wager_activity_incomplete(_run_state: RunState, _environment: Dictionary, ui_state: Dictionary = {}) -> bool:
	return bool(_normalized_ui_state(ui_state).get("hand_active", false))


func checkpoint_surface_ui_state(ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> void:
	var machine := _machine_state(run_state, environment)
	var ui := _normalized_ui_state(ui_state)
	if not bool(ui.get("hand_active", false)):
		if machine.has(PENDING_HAND_UI_KEY):
			machine.erase(PENDING_HAND_UI_KEY)
			_update_environment_state(environment, machine)
		return
	# Restore unfinished choices without replaying Deal.
	var holds: Array = []
	for index_value in _index_array(ui.get("holds", [])):
		var hold_index := int(index_value)
		if hold_index < HAND_SIZE:
			holds.append(hold_index)
	var pending := {
		"hand_active": true,
		"hands_played": int(machine.get("hands_played", 0)),
		"holds": holds,
		"bet_level": _bet_level(ui),
		"denomination_index": _denomination_index(ui, machine),
		"easy_mode": ui.easy_mode,
		"assisted_hand": ui.assisted_hand,
		"deal_id": str(ui.get("deal_id", "")),
		"deal_started_msec": int(ui.get("deal_started_msec", 0)),
	}
	if ui.has("jam"):
		pending["jam"] = ui.jam
	machine[PENDING_HAND_UI_KEY] = pending
	_update_environment_state(environment, machine)


func restored_surface_ui_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var machine := _machine_state(run_state, environment)
	var value: Variant = machine.get(PENDING_HAND_UI_KEY, {})
	if typeof(value) != TYPE_DICTIONARY or not bool((value as Dictionary).get("hand_active", false)) \
			or int((value as Dictionary).get("hands_played", -1)) != int(machine.get("hands_played", 0)):
		return _restored_settled_wager_ui_state(run_state, environment, machine)
	var restored := _normalized_ui_state(value as Dictionary)
	# A cold Continue starts a new surface clock.
	restored.erase("deal_id")
	restored.erase("deal_started_msec")
	return restored


func _restored_settled_wager_ui_state(run_state: RunState, environment: Dictionary, machine: Dictionary) -> Dictionary:
	if run_state == null:
		return {}
	var state_key := _cabinet_state_key(environment)
	var binding := RunState.action_authority_table_binding(state_key, environment)
	# Validate the complete ledger here; never promote caller UI or write authority state.
	var ledger := ActionAuthorityScript.validate_persisted_ledger(machine.get(ActionAuthorityScript.LEDGER_KEY, {}), binding)
	if ledger.is_empty() or not (ledger.get("pending_delivery", {}) as Dictionary).is_empty():
		return {}
	var session: Dictionary = ledger.get("session", {})
	if bool(session.get("hand_active", false)) or bool(session.get("double_active", false)):
		return {}
	return _settled_ui(session, _bet_level(session), maxi(0, int(session.get("denomination_index", 0))), StuckHold.jam(session.get("jam", {})))


func draw_surface(surface, surface_state: Dictionary, _render_context: Dictionary = {}) -> bool:
	return machine_renderer.draw(surface, surface_state, _render_context)


func is_cheat_control(action: String, _ui_state: Dictionary, _run_state: RunState, _environment: Dictionary) -> bool:
	return action in ["video_poker_mark", "video_poker_glitch"]


func surface_action_command(surface_action: String, index: int, confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var state: Dictionary = _machine_state(run_state, environment)
	var variant: Dictionary = _variant(state)
	var next: Dictionary = _normalized_ui_state(ui_state)
	next["denomination_index"] = _next_playable_denomination_index(state, _denomination_index(next, state) - 1, run_state, environment)
	next["bet_level"] = _affordable_bet_level(state, next, run_state, environment)
	var active := bool(next.hand_active)
	var jam := StuckHold.jam(next.get("jam", {}))
	var weld: Dictionary = next.get("weld", {})
	var glitch: Dictionary = next.get("glitch", {})
	var now := GameModule.deterministic_time_msec(run_state, ui_state)
	if not weld.is_empty() and surface_action not in ["video_poker_weld", "video_poker_unmark"]:
		return _message_command(next, "Finish the weld or back out first.")
	if not glitch.is_empty() and surface_action not in ["video_poker_glitch_tap", "video_poker_glitch_cash"]:
		return _message_command(next, "Cash out first.")
	if surface_action in ["video_poker_deal", "video_poker_mark", "video_poker_glitch", "video_poker_double"]:
		for key in ["trick_verdict", "weld_fx", "cash_fx", "cheat_beat"]:
			next.erase(key)
	if surface_action == "video_poker_guide":
		if index > 0 and not jam.is_empty():
			return _message_command(next, "Knock the weld loose before you open the guide.")
		next.easy_mode = index > 0
		# Viewing the paytable again must not unlock a cheat after seeing advice.
		if active and next.easy_mode:
			next.assisted_hand = true
		return _message_command(next, "")
	if (next.easy_mode or next.assisted_hand) and surface_action in ["video_poker_mark", "video_poker_weld", "video_poker_glitch"]:
		return _message_command(next, "Cheats are off for this guided hand.")
	if (active or bool(next.get("double_active", false))) and surface_action in ["video_poker_bet_down", "video_poker_bet_one", "video_poker_bet_max", "video_poker_denom", "video_poker_deal", "video_poker_double"]:
		return _message_command(next, "Finish this hand first.")
	match surface_action:
		"video_poker_bet_down":
			next["bet_level"] = maxi(0, _bet_level(next) - 1)
			var down_coins := _coin_count_for_level(_bet_level(next))
			return _bet_command(next, _wager_for(state, next), "Bet %d coin%s per hand." % [down_coins, "" if down_coins == 1 else "s"])
		"video_poker_bet_one":
			var level := mini(MAX_BET_LEVEL, _bet_level(next) + 1)
			next["bet_level"] = level
			next["bet_level"] = _affordable_bet_level(state, next, run_state, environment)
			var shown_coins := _coin_count_for_level(_bet_level(next))
			return _bet_command(next, _wager_for(state, next), "Bet %d coin%s per hand." % [shown_coins, "" if shown_coins == 1 else "s"])
		"video_poker_bet_max":
			next["bet_level"] = MAX_BET_LEVEL
			next["bet_level"] = _affordable_bet_level(state, next, run_state, environment)
			return _bet_command(next, _wager_for(state, next), "Bet %d coins per hand." % _coin_count_for_level(_bet_level(next)))
		"video_poker_denom":
			next["denomination_index"] = _next_playable_denomination_index(state, _denomination_index(next, state), run_state, environment)
			next["bet_level"] = _affordable_bet_level(state, next, run_state, environment)
			return _bet_command(next, _wager_for(state, next), "Denomination: %s." % _coin_label(state, _denomination_index(next, state)))
		"video_poker_deal":
			if _wager_for(state, next) > run_state.wager_capacity_for_game(get_id(), environment):
				return _message_command(next, "You need more funds to deal.")
			var level2 := _bet_level(next)
			var denom2 := _denomination_index(next, state)
			var reduced2 := bool(next.get("reduce_motion", false))
			# Surface-clock animation starts must be positive.
			var deal_started_msec := GameModule.deterministic_time_msec(run_state, ui_state)
			next = {"hand_active": true, "holds": _with_jam([], jam), "bet_level": level2,
				"denomination_index": denom2, "easy_mode": next.easy_mode, "assisted_hand": next.easy_mode}
			if not jam.is_empty():
				next["jam"] = jam
			if reduced2:
				next["reduce_motion"] = true
			next["deal_id"] = "deal_%d" % deal_started_msec
			next["deal_started_msec"] = deal_started_msec
			return GameModule.surface_command({
				"handled": true,
				"ui_state": next,
				"selected_index": index,
				"preserve_surface_ui_state": true,
				"set_stake": _wager_for(state, next),
				"message": "Dealt. Hold what pays, then draw.",
			})
		"video_poker_suggest":
			if not active or not next.easy_mode:
				return _message_command(next, "Open How to Play during a hand for suggestions.")
			var hand := _dealt_hand(run_state, state, next)
			next.holds = _with_jam(_suggested_holds(hand, variant), jam)
			return _message_command(next, "Held: %s." % _hold_summary(next.holds))
		"video_poker_hold":
			if not bool(next.get("hand_active", false)):
				return _message_command(next, "Deal a hand first.")
			if not jam.is_empty() and index == int(jam.slot):
				return _message_command(next, "That HOLD is welded down.")
			next["hand_active"] = true
			var holds: Array = _index_array(next.get("holds", []))
			if holds.has(index):
				holds.erase(index)
			elif index >= 0 and index < HAND_SIZE:
				holds.append(index)
			holds.sort()
			next["holds"] = holds
			return GameModule.surface_command({
				"handled": true,
				"ui_state": next,
				"selected_index": index,
				"preserve_surface_ui_state": true,
				"message": "Held: %s." % _hold_summary(holds),
			})
		"video_poker_draw":
			if not bool(next.get("hand_active", false)):
				return _message_command(next, "Deal a hand first.")
			next["hand_active"] = true
			return _immediate_action_command("draw", "legal", next, index, _wager_for(state, next), "Drawing the un-held cards.")
		"video_poker_mark":
			if not active:
				return _message_command(next, "Deal a hand first.")
			if not jam.is_empty():
				return _message_command(next, "One HOLD is already welded.")
			next["weld"] = {"slot": -1, "at": now}
			return _message_command(next, "Pick the card to keep. Its HOLD gets welded down.")
		"video_poker_unmark":
			next.erase("weld")
			return _message_command(next, "No weld. Your holds are unchanged.")
		"video_poker_weld":
			if weld.is_empty() or not active:
				return _message_command(next, "Press STICK A HOLD first.")
			if int(weld.slot) < 0:
				next["weld"] = {"slot": clampi(index, 0, HAND_SIZE - 1), "at": now}
				return _message_command(next, "Press as the spark crosses the contact. Stay out of the laser.")
			next["weld_at"] = now
			return _immediate_action_command(WELD_ACTION, "cheat", next, index, _wager_for(state, next), "")
		"video_poker_unjam":
			next.erase("jam")
			return _message_command(next, "The button pops back up.")
		"video_poker_glitch":
			var offer := _glitch_view(next, state, _copy_dict(state.get("last_result", {})), "idle" if active else "settled", run_state, environment)
			if not offer.available:
				return _message_command(next, "The attendant pays this one by hand." if offer.hand_pay else "It only glitches on a fresh win.")
			next["glitch"] = {"start": now, "taps": []}
			return _message_command(next, "Press the lit key on the beat. Cash out before the screen goes.")
		"video_poker_glitch_tap":
			if glitch.is_empty() or now < Glitch.beat_at(glitch, 0) - Glitch.HIT_MSEC:
				return _message_command(next, "")
			glitch.taps.append([clampi(index, 0, 1), now])
			next["glitch"] = glitch
			next["glitch_at"] = now
			var heard := Glitch.play(glitch, _glitch_limit(run_state, state), now)
			if heard.dead or Glitch.seen(_eyes(run_state, environment, false), glitch.taps).grade == Sight.CAUGHT:
				return _immediate_action_command(GLITCH_ACTION, "cheat", next, index, 0, "")
			next["cheat_beat"] = Sleight.beat("glitch:%d" % now, "video_poker_button" if heard.last == "miss" else "cheat_glitch")
			return _message_command(next, "")
		"video_poker_glitch_cash":
			if glitch.is_empty():
				return _message_command(next, "")
			if glitch.taps.is_empty():
				next.erase("glitch")
				return _message_command(next, "The machine settles down. Your win is unchanged.")
			next["glitch_at"] = now
			return _immediate_action_command(GLITCH_ACTION, "cheat", next, index, 0, "")
		"video_poker_collect":
			return _message_command(next, "Video poker pays automatically. Deal again or choose DOUBLE UP when available.")
		"video_poker_double":
			var double_started_msec := _surface_time_msec(ui_state)
			next["double_active"] = true
			next.erase("double_pick")
			next["deal_id"] = "double_%d" % double_started_msec
			next["deal_started_msec"] = double_started_msec
			return GameModule.surface_command({
				"handled": true,
				"ui_state": next,
				"selected_index": index,
				"preserve_surface_ui_state": true,
				"message": "Double or nothing: beat the dealer card.",
			})
		"video_poker_double_pick":
			if not bool(next.get("double_active", false)):
				return _message_command(next, "Press DOUBLE UP first.")
			next["double_pick"] = clampi(index, 0, 3)
			return _immediate_action_command("double_up", "legal", next, index, 0, "Card chosen. Flipping now.")
	return {"handled": false}


func resolve(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	return resolve_with_context(action_id, stake, run_state, environment, rng, {})


func _machine_game_resolve_proposal(action_id: String, stake: int, run_snapshot: Dictionary, rng_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot.duplicate(true))
	var proposal_rng := RngStream.new()
	proposal_rng.restore(rng_snapshot.duplicate(true))
	var result := _machine_game_resolve_candidate(action_id, stake, candidate, proposal_rng, ui_state)
	var input_fingerprint := ReplayScript.input_fingerprint(action_id, stake, run_snapshot, rng_snapshot, ui_state)
	return ReplayScript.resolution(input_fingerprint, result.duplicate(true), candidate, proposal_rng)


func _machine_game_resolve_candidate(action_id: String, stake: int, candidate: RunState, proposal_rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	if candidate == null or proposal_rng == null:
		return _empty_result(action_id, stake, {}, "Video Poker resolution requires an isolated run and RNG candidate.")
	var proposal_ui := ui_state.duplicate(true)
	proposal_ui["_sealed_action_defer_apply"] = true
	var result := resolve_with_context(action_id, stake, candidate, candidate.current_environment, proposal_rng, proposal_ui)
	if bool(result.get("ok", false)):
		result["machine_game_proposal_requires_apply"] = true
	return result


func _machine_game_wager_cost_proposal(action_id: String, stake: int, run_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot.duplicate(true))
	var cost := _machine_game_wager_cost_candidate(action_id, stake, candidate, ui_state.duplicate(true))
	return ReplayScript.wager_proposal(cost, action_id, stake, run_snapshot, ui_state)


func _machine_game_wager_cost_candidate(action_id: String, stake: int, candidate: RunState, ui_state: Dictionary = {}) -> int:
	if candidate == null:
		return 0
	return maxi(0, wager_cost_for_context(action_id, stake, candidate, candidate.current_environment, ui_state))


func _machine_game_authority_evidence(candidate: RunState, action_id: String, stake: int, ui_state: Dictionary = {}) -> Dictionary:
	if candidate == null:
		return {}
	var table := _table_state_preview(candidate, candidate.current_environment)
	return ReplayScript.table_evidence(candidate, get_id(), table, action_id, stake, ui_state)


func resolve_with_context(action_id: String, _stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	if action_id == "double_up":
		return _resolve_double_up(run_state, environment, rng, _normalized_ui_state(ui_state))
	if action_id == WELD_ACTION:
		return _resolve_weld(run_state, environment, _normalized_ui_state(ui_state))
	if action_id == GLITCH_ACTION:
		return _resolve_glitch(run_state, environment, _normalized_ui_state(ui_state))
	if action_id != "draw":
		return _empty_result(action_id, 0, environment, "That video poker action is not available.")
	return _resolve_draw(action_id, run_state, environment, rng, _normalized_ui_state(ui_state))


func _resolve_draw(action_id: String, run_state: RunState, environment: Dictionary, rng: RngStream, ui: Dictionary) -> Dictionary:
	var state: Dictionary = _machine_state(run_state, environment)
	var variant: Dictionary = _variant(state)
	ui["denomination_index"] = _next_playable_denomination_index(state, _denomination_index(ui, state) - 1, run_state, environment)

	# Allow every affordable coin level regardless of denomination.
	var wager_capacity := run_state.wager_capacity_for_game(get_id(), environment)
	var affordable := maxi(0, wager_capacity)
	var bet_level := _bet_level(ui)
	ui["bet_level"] = bet_level
	while bet_level > 0 and _wager_for(state, ui) > affordable:
		bet_level -= 1
		ui["bet_level"] = bet_level
	var bet_credits := _wager_for(state, ui)
	var coin_count := _coin_count_for_level(bet_level)
	var denomination_index := _denomination_index(ui, state)
	var coin_value := _coin_value(state, denomination_index)
	var hand_count := _hand_count(state)
	var is_max_bet := bet_level >= MAX_BET_LEVEL
	if bet_credits <= 0 or bet_credits > affordable:
		return _empty_result(action_id, 0, environment, "You do not have enough bankroll to deal.")

	var deck: Array = _deal_deck(run_state, state)
	var opening: Array = _slice_cards(deck, 0, HAND_SIZE)
	var holds: Array = _index_array(ui.get("holds", []))
	var stuck := StuckHold.jam(ui.get("jam", {}))
	var jammed := StuckHold.applies(stuck, int(state.get("hands_played", 0)))
	# The machine deals and discards its own five. The weld only changes the glass.
	var real_holds := holds.duplicate()
	var glass := StuckHold.shown(opening, stuck, int(state.get("hands_played", 0)))
	if jammed:
		real_holds.erase(int(stuck.slot))
	holds = _with_jam(holds, stuck)
	var faults := []
	var final_hands: Array = []
	var hand_results: Array = []
	var total_gross := 0
	var total_progressive_bonus := 0
	var total_bonus := 0
	var best_index := 0
	var best_value := -999999
	var luck_bonus := clampi(run_state.luck_win_chance_bonus() + _item_bonus("win_chance", run_state, false), 0, 35)
	var draw_removed_cards: Array = _draw_removed_cards_for_rule(opening, real_holds, hand_count)
	var draw_base: Array = _deck_without_cards(_base_deck(variant), draw_removed_cards)
	var draw_rule := "single_remaining_deck" if hand_count <= 1 else "independent_deck_minus_held"
	var holds_key := JSON.stringify(holds)
	var wild_ranks := _wild_ranks(variant)
	for hand_index in range(hand_count):
		var draw_stream_key := "draw:%s:%d:%d:%s" % [
			str(state.get("cabinet_key", "")),
			int(state.get("hands_played", 0)),
			hand_index,
			holds_key,
		]
		var hand_rng: RngStream = rng.fork(draw_stream_key)
		# Advance the action RNG once per independently seeded hand.
		rng.randi_range(1, RngStream.MODULUS - 1)
		var final_hand: Array = glass.duplicate(true)
		var drawn_indices: Array = []
		var pool := CardShoeScript.shuffle_cards(draw_base, hand_rng)
		for i in range(HAND_SIZE):
			if not holds.has(i):
				final_hand[i] = pool[drawn_indices.size()]
				drawn_indices.append(i)
		var descriptor: Dictionary = _evaluate(final_hand, wild_ranks)
		var pay_row: Dictionary = _pay_for(descriptor, variant)
		if jammed and not StuckHold.twins(final_hand, stuck).is_empty():
			faults.append(hand_index)
			descriptor = {}
			pay_row = {"key": "", "label": "Fault", "mult": 0}
		elif not jammed and int(pay_row.get("mult", 0)) <= 0 and luck_bonus > 0 and rng.randi_range(1, 100) <= luck_bonus:
			final_hand = _best_redraw(final_hand, holds, variant)
			descriptor = _evaluate(final_hand, wild_ranks)
			pay_row = _pay_for(descriptor, variant)
		var gross_payout := _row_pay(pay_row, coin_count, is_max_bet) * coin_value
		var bonus_layer: Dictionary = {} if hand_index in faults else _bonus_layer(final_hand, descriptor, pay_row, state, coin_count, coin_value, is_max_bet)
		var bonus_payout := int(bonus_layer.get("bonus", 0))
		var hand_total := gross_payout + bonus_payout
		total_gross += hand_total
		total_bonus += bonus_payout
		total_progressive_bonus += int(bonus_layer.get("progressive_bonus", 0))
		var value := -1 if hand_index in faults else _descriptor_value(descriptor, variant) + bonus_payout
		if value > best_value:
			best_value = value
			best_index = hand_index
		var stored_hand := CardShoeScript.card_array(final_hand)
		final_hands.append(stored_hand)
		hand_results.append({
			"hand_index": hand_index,
			"hand": stored_hand,
			"pay_key": str(pay_row.get("key", "")),
			"pay_label": str(pay_row.get("label", "")),
			"pay_mult": int(pay_row.get("mult", 0)),
			"gross": gross_payout,
			"bonus": bonus_payout,
			"total": hand_total,
			"bonus_label": str(bonus_layer.get("label", "")),
			"scoring_indices": _index_array(descriptor.get("scoring_indices", [])),
			"drawn_indices": drawn_indices,
			"draw_deck_rule": draw_rule,
			"draw_stream_key": draw_stream_key,
			"draw_pool_size": draw_base.size(),
			"draw_removed_cards": draw_removed_cards,
		})
	if final_hands.is_empty():
		return _empty_result(action_id, bet_credits, environment, "The machine failed to draw a hand.")
	var primary_result: Dictionary = hand_results[clampi(best_index, 0, hand_results.size() - 1)]
	var final_hand: Array = primary_result.get("hand", []) if typeof(primary_result.get("hand", [])) == TYPE_ARRAY else []
	var primary_descriptor: Dictionary = _evaluate(final_hand, wild_ranks)
	var pay_row: Dictionary = {"key": "", "label": "Fault", "mult": 0} if best_index in faults else _pay_for(primary_descriptor, variant)
	var gross_payout := total_gross
	var bankroll_delta := gross_payout - bet_credits
	var profitable := bankroll_delta > 0
	if profitable:
		bankroll_delta = maxi(1, bankroll_delta + run_state.luck_payout_bonus(bet_credits, true) + _item_bonus("win_bonus", run_state, false))
	elif bankroll_delta < 0:
		bankroll_delta = mini(0, bankroll_delta + _item_bonus("loss_reduction", run_state, false))

	var suspicion_delta := 0
	var poker_hat_heat := maxi(0, _item_bonus("video_poker_win_heat", run_state, false)) if gross_payout > 0 else 0
	var raw_heat := poker_hat_heat
	if jammed:
		raw_heat += Sleight.raw_heat(self, run_state, environment, StuckHold.DEAL_HEAT + (StuckHold.FAULT_HEAT if not faults.is_empty() else 0))
	if raw_heat > 0:
		suspicion_delta = run_state.alcohol_adjusted_suspicion_delta(raw_heat)
	var kept := {}
	if not stuck.is_empty() and faults.is_empty():
		kept = stuck.duplicate(true)
		kept.deals = int(stuck.deals) - (1 if jammed else 0)
		kept = StuckHold.jam(kept)

	var blurb := _hand_blurb(primary_descriptor, pay_row, variant)
	if hand_count > 1:
		blurb = "%s on hand %d" % [blurb, best_index+1]
	var message := _outcome_message(FunctionOptions.VideoPokerOutcomeOptions.from({
		"blurb": blurb, "pay_row": pay_row, "coin_pay": gross_payout,
		"bankroll_delta": bankroll_delta, "suspicion_delta": suspicion_delta,
	}))
	if not faults.is_empty():
		message = "The %s shows twice, so the machine faults and the weld lets go. %s" % [_card_name(stuck.card), message]
	elif jammed and kept.is_empty():
		message += " The weld lets go."
	# The WIN meter and Double Up use gross credits.
	var win_credits := maxi(0, gross_payout)

	var resolved_at := GameModule.deterministic_time_msec(run_state, ui)
	state["progressive_meter"] = PROGRESSIVE_BASE if total_progressive_bonus > 0 else int(state.get("progressive_meter", PROGRESSIVE_BASE)) + maxi(1, int(bet_credits / 30))
	state["last_result"] = {
		"hand": final_hand,
		"hands": final_hands,
		"hand_results": hand_results,
		"pay_key": str(primary_result.get("pay_key", "")),
		"pay_label": str(primary_result.get("pay_label", "")),
		"pay_mult": int(primary_result.get("pay_mult", 0)),
		"scoring_indices": _index_array(primary_result.get("scoring_indices", [])),
		"drawn_indices": _index_array(primary_result.get("drawn_indices", [])),
		"blurb": blurb,
		"bet_level": bet_level,
		"coin_count": coin_count,
		"coin_value": coin_value,
		"coin_label": _coin_label(state, denomination_index),
		"denomination_index": denomination_index,
		"hand_count": hand_count,
		"bet_credits": bet_credits,
		"gross_credits": gross_payout,
		"bonus_credits": total_bonus,
		"progressive_bonus": total_progressive_bonus,
		"win_credits": win_credits,
		"double_credits": win_credits,
		"double_chain": 0,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"stuck_slot": int(stuck.slot) if jammed else -1,
		"stuck_fault": not faults.is_empty(),
		"summary": message,
		"flip_id": "draw_%d" % resolved_at,
		"resolved_at_msec": resolved_at,
	}
	state["hands_played"] = int(state.get("hands_played", 0)) + 1
	_update_environment_state(environment, state)

	var story_entry := {
		"type": "game_action",
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "legal",
		"won": gross_payout > 0,
		"variant": str(state.get("variant_id", "")),
		"paytable_tier": str(state.get("paytable_tier_id", "")),
		"category": str(primary_result.get("pay_key", "")),
		"payout": gross_payout,
		"stake_cost": bet_credits,
		"bet_credits": bet_credits,
		"coin_count": coin_count,
		"coin_value": coin_value,
		"hand_count": hand_count,
		"bankroll_delta": bankroll_delta,
		# Record the account at action time; later journal reads cannot infer it.
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"held_count": holds.size(),
		"stuck_hold": jammed,
		"stuck_fault": not faults.is_empty(),
		"poker_hat_heat": poker_hat_heat,
		"environment_id": environment.get("id", ""),
	}
	var result := _build_result(action_id, "legal", bet_credits, bankroll_delta, suspicion_delta, false, message, story_entry, environment)
	# The host otherwise retains the active Draw input after this hand has settled.
	result["ui_state"] = _settled_ui(ui, bet_level, denomination_index, kept)
	result["preserve_surface_ui_state"] = false
	result["hold_money_for_presentation"] = true
	result["hold_surface_audio_for_presentation"] = true
	result["surface_audio_cue"] = "cheat_breaker" if not faults.is_empty() else "video_poker_win" if gross_payout > 0 else "video_poker_draw"
	result["surface_audio_context"] = {"action": action_id, "cabinet_id": str(state.get("cabinet_id", "")), "won": gross_payout > 0}
	result["video_poker_hand"] = final_hand
	result["video_poker_hands"] = final_hands
	result["video_poker_hand_results"] = hand_results
	result["video_poker_category"] = str(primary_result.get("pay_key", ""))
	result["video_poker_pay_label"] = str(primary_result.get("pay_label", ""))
	result["video_poker_payout_mult"] = int(primary_result.get("pay_mult", 0))
	result["video_poker_gross"] = gross_payout
	result["video_poker_bet"] = bet_credits
	result["video_poker_coin_count"] = coin_count
	result["video_poker_coin_value"] = coin_value
	result["video_poker_hand_count"] = hand_count
	result["video_poker_bonus"] = total_bonus
	result["video_poker_progressive_bonus"] = total_progressive_bonus
	result["video_poker_held_count"] = holds.size()
	result["video_poker_drawn_indices"] = _index_array(primary_result.get("drawn_indices", []))
	result["video_poker_variant"] = str(state.get("variant_id", ""))
	result["video_poker_paytable_tier"] = str(state.get("paytable_tier_id", ""))
	result["video_poker_poker_hat_heat"] = poker_hat_heat
	if not bool(ui.get("_sealed_action_defer_apply", false)):
		GameModule.apply_result(run_state, result, rng)
	return result


# What a finished hand carries to the next one.
func _settled_ui(ui: Dictionary, bet_level: int, denomination: int, jam: Dictionary) -> Dictionary:
	var next := {"bet_level": bet_level, "denomination_index": denomination, "easy_mode": bool(ui.get("easy_mode", false))}
	if not jam.is_empty():
		next["jam"] = jam
	return next


func _with_jam(holds: Array, jam: Dictionary) -> Array:
	var kept := holds.duplicate()
	if not jam.is_empty() and not kept.has(int(jam.slot)):
		kept.append(int(jam.slot))
		kept.sort()
	return kept


func _dealt_hand(run_state: RunState, state: Dictionary, ui: Dictionary) -> Array:
	return StuckHold.shown(_opening_hand(run_state, state), StuckHold.jam(ui.get("jam", {})), int(state.get("hands_played", 0)))


# One ceiling camera. It sweeps the key deck, or the cards while a HOLD is open.
func _eyes(run_state: RunState, environment: Dictionary, welding: bool) -> Array:
	var alert := 3 if bool(run_state.pit_boss_watch_status(environment).get("watched", false)) else 1
	return [Sight.camera(LENS, Vector2(404, 868) if welding else Vector2(172, 640), 354.0 if welding else 514.0, "video_poker:%s" % environment.get("id", ""), alert)]


func _weld_green(run_state: RunState) -> Vector2:
	var impairment := clampi(int(run_state.drunk_level / 4), 0, 28)
	impairment = maxi(0, impairment - _item_bonus("skill_cheat_drunk_window_offset_msec", run_state, true))
	var sharp := maxi(30, StuckHold.SHARP_MSEC + _item_bonus("video_poker_holdout_perfect_msec", run_state, true) - impairment)
	var good := StuckHold.GOOD_MSEC + _item_bonus("video_poker_holdout_good_msec", run_state, true) + _item_bonus("video_poker_holdout_close_msec", run_state, true) / 3 - impairment
	return Vector2(sharp, maxi(sharp + 40, good))


func _weld_heat(run_state: RunState) -> int:
	return maxi(1, StuckHold.HEAT + _item_bonus("video_poker_holdout_heat_delta", run_state, true))


func _resolve_weld(run_state: RunState, environment: Dictionary, ui: Dictionary) -> Dictionary:
	var state := _machine_state(run_state, environment)
	var weld: Dictionary = ui.get("weld", {})
	if not ui.hand_active or ui.assisted_hand or int(weld.get("slot", -1)) < 0 or ui.has("jam"):
		return _empty_result(WELD_ACTION, 0, environment, "There is no HOLD open.")
	var at := int(ui.get("weld_at", 0))
	var slot := int(weld.slot)
	var card: Dictionary = _opening_hand(run_state, state)[slot]
	var left := StuckHold.deals(weld, at, _weld_green(run_state))
	var verdict := Sight.judge(_eyes(run_state, environment, true), at, at, StuckHold.card_rect(StuckHold.lane(0, _hand_count(state)), _hand_count(state), slot), StuckHold.TAIL_MSEC)
	var held: bool = left > 0 and verdict.grade != Sight.CAUGHT
	var message := "The fuse pops. The HOLD still works."
	if verdict.grade == Sight.CAUGHT:
		message = "The camera saw the panel open. The attendant pops the button back up."
	elif held:
		message = "The %s is welded in for %d deals." % [_card_name(card), left]
	var result := Sleight.result(self, run_state, environment, WELD_ACTION, _wager_for(state, ui), _weld_heat(run_state) if left > 0 else StuckHold.MISS_HEAT, verdict, message,
		{"story": {"stuck_card": card, "stuck_deals": left if held else 0}})
	var next := {
		"hand_active": true, "holds": ui.holds, "bet_level": _bet_level(ui), "denomination_index": int(ui.denomination_index),
		"easy_mode": false, "assisted_hand": false, "deal_id": str(ui.get("deal_id", "")), "deal_started_msec": int(ui.get("deal_started_msec", 0)),
		"weld_fx": {"slot": slot, "at": at, "held": held},
		"trick_verdict": Sleight.show_verdict(verdict.merged({"at": at}, true), result),
		"cheat_beat": Sleight.beat("weld:%d" % at, "cheat_caught" if verdict.grade == Sight.CAUGHT else "cheat_relay" if held else "cheat_breaker"),
	}
	if left <= 0:
		next.erase("trick_verdict")
	if held:
		next["jam"] = {"slot": slot, "card": {"rank": int(card.rank), "suit": int(card.suit)}, "from": int(state.get("hands_played", 0)), "deals": left}
		next["holds"] = _with_jam(ui.holds, next.jam)
	result["ui_state"] = next
	result["preserve_surface_ui_state"] = true
	if not bool(ui.get("_sealed_action_defer_apply", false)):
		GameModule.apply_result(run_state, result)
	return result


func _glitch_limit(run_state: RunState, state: Dictionary) -> float:
	return Glitch.limit(run_state.seed_value, int(state.get("hands_played", 0)))


# The surface learns how torn the picture looks, never where it breaks.
func _glitch_view(ui: Dictionary, state: Dictionary, last: Dictionary, phase: String, run_state: RunState, environment: Dictionary) -> Dictionary:
	var win := int(last.get("win_credits", 0))
	var fresh := phase == "settled" and win > 0 and str(last.get("double_outcome", "")).is_empty() and not last.has("glitch")
	var hand_pay := fresh and win > int(last.get("bet_credits", 0)) * Glitch.MOST
	var run := Glitch.normalized(ui.get("glitch", {})) if fresh else {}
	var view := {
		"available": fresh and not hand_pay and run.is_empty() and not bool(ui.get("easy_mode", false)), "hand_pay": hand_pay,
		"active": not run.is_empty(), "win": win, "next": 0,
		"heat": Sleight.quote(self, run_state, environment, Glitch.heat(2, false)),
		"dead": bool((last.get("glitch", {}) as Dictionary).get("dead", false)) and phase == "settled",
	}
	if view.active:
		view.run = run
		view.merge(Glitch.play(run, _glitch_limit(run_state, state), GameModule.deterministic_time_msec(run_state, ui)), true)
	return view


func _resolve_glitch(run_state: RunState, environment: Dictionary, ui: Dictionary) -> Dictionary:
	var state := _machine_state(run_state, environment)
	var last := _copy_dict(state.get("last_result", {}))
	var view := _glitch_view(ui, state, last, "idle" if ui.hand_active else "settled", run_state, environment)
	if not view.active or view.run.taps.is_empty():
		return _empty_result(GLITCH_ACTION, 0, environment, "There is no win to work on.")
	var at := int(ui.get("glitch_at", 0))
	var played := Glitch.play(view.run, _glitch_limit(run_state, state), at)
	var verdict := Glitch.seen(_eyes(run_state, environment, false), view.run.taps)
	var win := int(view.win)
	var times := 1 if played.dead or verdict.grade == Sight.CAUGHT else int(played.times)
	var extra := -win if played.dead else win * (times - 1)
	var message := "The machine pays x%d." % times if times > 1 else "The machine pays once, same as before."
	if played.dead:
		message = "The screen dies and takes the win with it."
	elif verdict.grade == Sight.CAUGHT:
		message = "The camera saw your hands. The attendant resets the machine."
	last["glitch"] = {"dead": played.dead, "times": times, "hits": played.hits}
	last["win_credits"] = win + extra
	last["double_credits"] = 0
	last["bankroll_delta"] = int(last.get("bankroll_delta", 0)) + extra
	last["summary"] = message
	state["last_result"] = last
	_update_environment_state(environment, state)
	var result := Sleight.result(self, run_state, environment, GLITCH_ACTION, int(last.get("bet_credits", 0)), Glitch.heat(int(played.hits), played.dead), verdict, message,
		{"bankroll_delta": extra, "story": {"won": extra > 0, "glitch_times": times, "glitch_crashed": played.dead}})
	var next := _settled_ui(ui, _bet_level(ui), _denomination_index(ui, state), StuckHold.jam(ui.get("jam", {})))
	next["trick_verdict"] = Sleight.show_verdict(verdict.merged({"at": at}, true), result)
	if played.dead:
		next.erase("trick_verdict")
	elif times > 1:
		next["cash_fx"] = {"at": at, "times": times, "amount": win * times}
	next["cheat_beat"] = Sleight.beat("glitch:%d" % at, "cheat_crash" if played.dead else "cheat_caught" if verdict.grade == Sight.CAUGHT else "coin_flood" if times > 1 else "cheat_clean")
	result["ui_state"] = next
	result["preserve_surface_ui_state"] = false
	if not bool(ui.get("_sealed_action_defer_apply", false)):
		GameModule.apply_result(run_state, result)
	return result


func _resolve_double_up(run_state: RunState, environment: Dictionary, rng: RngStream, ui: Dictionary) -> Dictionary:
	var state: Dictionary = _machine_state(run_state, environment)
	var last_result: Dictionary = _copy_dict(state.get("last_result", {}))
	var at_risk := _pending_double_credits(last_result)
	if at_risk <= 0:
		return _empty_result("double_up", 0, environment, "There is no win to gamble.")
	var view: Dictionary = _double_up_view(run_state, state, ui, last_result)
	var dealer_rank := int(view.get("dealer_rank", 7))
	var picks: Array = view.get("pick_ranks", [])
	var pick_index := clampi(int(ui.get("double_pick", 0)), 0, picks.size() - 1) if not picks.is_empty() else 0
	var pick_rank := int(picks[pick_index]) if not picks.is_empty() else 7
	var pick_cards: Array = view.get("picks", []) if typeof(view.get("picks", [])) == TYPE_ARRAY else []
	var picked_card: Dictionary = _copy_dict(pick_cards[pick_index]) if pick_index >= 0 and pick_index < pick_cards.size() else {}
	var dealer_card: Dictionary = _copy_dict(view.get("dealer", {}))
	# Consume the injected stream so the gamble advances the run RNG deterministically.
	rng.randi_range(1, 100)

	var outcome := "win" if pick_rank > dealer_rank else ("push" if pick_rank == dealer_rank else "lose")
	var bankroll_delta := 0
	var next_double := 0
	var chain := int(last_result.get("double_chain", 0))
	if outcome == "win":
		bankroll_delta = at_risk
		chain += 1
		next_double = (at_risk * 2) if chain < DOUBLE_UP_CAP else 0
	elif outcome == "lose":
		bankroll_delta = -at_risk
	var message := _double_up_message(outcome, pick_rank, dealer_rank, bankroll_delta)

	last_result["double_credits"] = next_double
	last_result["double_chain"] = chain
	last_result["win_credits"] = (at_risk * 2) if outcome == "win" else (at_risk if outcome == "push" else 0)
	last_result["summary"] = message
	last_result["double_dealer_rank"] = dealer_rank
	last_result["double_pick_rank"] = pick_rank
	last_result["double_outcome"] = outcome
	var resolved_at_msec := GameModule.deterministic_time_msec(run_state, ui)
	last_result["double_pick_index"] = pick_index
	last_result["double_picked_card"] = picked_card
	last_result["double_dealer_card"] = dealer_card
	last_result["double_at_risk"] = at_risk
	last_result["double_result_until_msec"] = resolved_at_msec + DOUBLE_UP_RESULT_HOLD_MSEC
	last_result["resolved_at_msec"] = resolved_at_msec
	state["last_result"] = last_result
	_update_environment_state(environment, state)

	var story_entry := {
		"type": "game_action",
		"game_id": get_id(),
		"action_id": "double_up",
		"won": outcome == "win",
		"double_outcome": outcome,
		"bankroll_delta": bankroll_delta,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"suspicion_delta": 0,
		"at_risk": at_risk,
		"environment_id": environment.get("id", ""),
	}
	var result := _build_result("double_up", "legal", at_risk, bankroll_delta, 0, false, message, story_entry, environment)
	result["ui_state"] = _settled_ui(ui, _bet_level(ui), _denomination_index(ui, state), StuckHold.jam(ui.get("jam", {})))
	result["preserve_surface_ui_state"] = false
	result["video_poker_double_outcome"] = outcome
	result["video_poker_double_at_risk"] = at_risk
	result["video_poker_double_next"] = next_double
	result["video_poker_double_pick_index"] = pick_index
	result["video_poker_double_pick_rank"] = pick_rank
	result["video_poker_double_dealer_rank"] = dealer_rank
	if not bool(ui.get("_sealed_action_defer_apply", false)):
		GameModule.apply_result(run_state, result, rng)
	return result


func _table_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	return _machine_state(run_state, environment)


func _table_state_preview(run_state: RunState, environment: Dictionary) -> Dictionary:
	return _machine_state(run_state, environment)


func _update_environment_table(environment: Dictionary, state: Dictionary) -> void:
	_update_environment_state(environment, state)


func _update_environment_state(environment: Dictionary, state: Dictionary) -> void:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var writable_states := game_states.duplicate(false)
	writable_states[_cabinet_state_key(environment)] = state
	environment["game_states"] = writable_states


func _normalized_ui_state(ui_state: Dictionary) -> Dictionary:
	var next: Dictionary = ui_state.duplicate(false)
	next["holds"] = _index_array(next.get("holds", []))
	next["hand_active"] = bool(next.get("hand_active", false))
	next["easy_mode"] = bool(next.get("easy_mode", false))
	next["assisted_hand"] = next.hand_active and (next.easy_mode or bool(next.get("assisted_hand", false)))
	next["bet_level"] = clampi(int(next.get("bet_level", 0)), 0, MAX_BET_LEVEL)
	next["denomination_index"] = maxi(0, int(next.get("denomination_index", 0)))
	# Older saves can hold a half-finished card swap. The hand carries on without it.
	for key in ["marked", "holdout_challenge", "swap_notice"]:
		next.erase(key)
	var held := StuckHold.jam(next.get("jam", {}))
	var weld := StuckHold.normalized(next.get("weld", {})) if next.hand_active and held.is_empty() else {}
	var glitch := Glitch.normalized(next.get("glitch", {})) if not next.hand_active else {}
	for pair: Array in [["jam", held], ["weld", weld], ["glitch", glitch]]:
		if pair[1].is_empty():
			next.erase(pair[0])
		else:
			next[pair[0]] = pair[1]
	return next


func _surface_time_msec(ui_state: Dictionary) -> int:
	if ui_state.has("surface_time_msec"):
		return maxi(0, int(ui_state.get("surface_time_msec", 0)))
	if ui_state.has("deal_started_msec"):
		return maxi(0, int(ui_state.get("deal_started_msec", 0)))
	return 0


func _denomination_index(ui: Dictionary, state: Dictionary) -> int:
	var denominations: Array = _coin_denominations(state)
	return clampi(int(ui.get("denomination_index", state.get("denomination_index", 0))), 0, maxi(0, denominations.size() - 1))


func _coin_value(state: Dictionary, index: int) -> int:
	var denominations: Array = _coin_denominations(state)
	if denominations.is_empty():
		return 1
	var entry: Dictionary = denominations[clampi(index, 0, denominations.size() - 1)]
	return maxi(1, int(entry.get("credits", 1)))


func _affordable_bet_level(state: Dictionary, ui: Dictionary, run_state: RunState, environment: Dictionary) -> int:
	var level := _bet_level(ui)
	var wager_capacity := run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else 20
	var affordable := maxi(0, wager_capacity)
	var next: Dictionary = ui.duplicate(false)
	while level > 0:
		next["bet_level"] = level
		if _wager_for(state, next) <= affordable:
			return level
		level -= 1
	return 0


func _next_playable_denomination_index(state: Dictionary, current_index: int, run_state: RunState, environment: Dictionary) -> int:
	var denominations: Array = _coin_denominations(state)
	var wager_capacity := run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else 20
	var playable: Array = _playable_denomination_indices(denominations, _hand_count(state), maxi(0, wager_capacity))
	if playable.is_empty():
		return 0
	for offset in range(1, denominations.size() + 1):
		var candidate := (current_index + offset) % denominations.size()
		if playable.has(candidate):
			return candidate
	return int(playable[0])


func _wild_ranks(variant: Dictionary) -> Array:
	return _int_array(variant.get("wild_ranks", []))


func _bet_level(ui: Dictionary) -> int:
	return clampi(int(ui.get("bet_level", 0)), 0, MAX_BET_LEVEL)


func _coin_count_for_level(level: int) -> int:
	return int(COIN_LEVELS[clampi(level, 0, MAX_COIN_LEVEL)])


func _wager_for(state: Dictionary, ui: Dictionary) -> int:
	# Bet equals denomination times coins times hands.
	var level := _bet_level(ui)
	var coin_count := _coin_count_for_level(level)
	var coin_value := _coin_value(state, _denomination_index(ui, state))
	return maxi(1, coin_count * coin_value * _hand_count(state))


func _deal_deck(run_state: RunState, state: Dictionary) -> Array:
	var hands := int(state.get("hands_played", 0))
	var rng_state := int(run_state.rng_state) if run_state != null else 0
	var seed_text := str(run_state.seed_text) if run_state != null else "video_poker"
	var local_rng := RngStream.new()
	local_rng.configure(JsonCoerceScript._stable_hash("%s:%s:%s:%d:%d:deal" % [get_id(), str(state.get("cabinet_key", "")), seed_text, rng_state, hands]))
	return CardShoeScript.shuffle_cards(_base_deck(_variant(state)), local_rng)


func _opening_hand(run_state: RunState, state: Dictionary) -> Array:
	return _slice_cards(_deal_deck(run_state, state), 0, HAND_SIZE)


func _slice_cards(deck: Array, from_index: int, to_index: int) -> Array:
	var result: Array = []
	for i in range(maxi(0, from_index), mini(to_index, deck.size())):
		if typeof(deck[i]) == TYPE_DICTIONARY:
			result.append((deck[i] as Dictionary).duplicate(true))
	return result


func _base_deck(variant: Dictionary) -> Array:
	var deck: Array = CardShoeScript.build_deck()
	if bool(variant.get("include_joker", false)):
		deck.append({"rank": 0, "suit": 4, "deck": 0, "joker": true})
	return deck


func _deck_without_cards(deck: Array, cards: Array) -> Array:
	var result: Array = CardShoeScript.card_array(deck)
	for remove_value in cards:
		if typeof(remove_value) != TYPE_DICTIONARY:
			continue
		var remove_card: Dictionary = remove_value
		for i in range(result.size()):
			var candidate: Dictionary = result[i] if typeof(result[i]) == TYPE_DICTIONARY else {}
			if _same_card(candidate, remove_card):
				result.remove_at(i)
				break
	return result


func _draw_removed_cards_for_rule(opening: Array, holds: Array, hand_count: int) -> Array:
	var removed: Array = []
	if hand_count <= 1:
		return opening
	for hold_value in holds:
		var hold_index := int(hold_value)
		if hold_index < 0 or hold_index >= opening.size():
			continue
		var card: Dictionary = opening[hold_index] if typeof(opening[hold_index]) == TYPE_DICTIONARY else {}
		if not card.is_empty():
			removed.append(card)
	return removed


func _same_card(a: Dictionary, b: Dictionary) -> bool:
	return int(a.get("rank", -99)) == int(b.get("rank", -98)) and int(a.get("suit", -99)) == int(b.get("suit", -98)) and int(a.get("deck", 0)) == int(b.get("deck", 0))


func _best_redraw(hand: Array, holds: Array, variant: Dictionary) -> Array:
	var wild_ranks: Array = _wild_ranks(variant)
	var best_hand: Array = hand.duplicate(true)
	var trial := hand.duplicate()
	var best_value := _descriptor_value(_evaluate(hand, wild_ranks), variant)
	for i in range(HAND_SIZE):
		if holds.has(i):
			continue
		for suit in range(CardShoeScript.SUIT_COUNT):
			for rank in range(CardShoeScript.RANK_MIN, CardShoeScript.RANK_MAX + 1):
				if _hand_contains(hand, rank, suit, i):
					continue
				trial[i] = {"rank": rank, "suit": suit, "deck": 0}
				var value := _descriptor_value(_evaluate(trial, wild_ranks), variant)
				if value > best_value:
					best_value = value
					best_hand = trial.duplicate(true)
		trial[i] = hand[i]
	return best_hand


func _descriptor_value(descriptor: Dictionary, variant: Dictionary) -> int:
	var pay_row: Dictionary = _pay_for(descriptor, variant)
	return int(pay_row.get("mult", 0)) * 100 + 50 - _row_index(variant, str(pay_row.get("key", "")))


func _hand_contains(hand: Array, rank: int, suit: int, except_index: int) -> bool:
	for i in range(hand.size()):
		if i == except_index:
			continue
		var card: Dictionary = hand[i] if typeof(hand[i]) == TYPE_DICTIONARY else {}
		if int(card.get("rank", 0)) == rank and int(card.get("suit", -1)) == suit:
			return true
	return false


func _evaluate(hand: Array, wild_ranks: Array) -> Dictionary:
	if wild_ranks.is_empty():
		return _evaluate_natural(hand)
	return _evaluate_wild(hand, wild_ranks)


func _evaluate_natural(hand: Array, include_scoring_indices: bool = true) -> Dictionary:
	var ranks: Array = []
	var suits: Array = []
	for card_value in hand:
		var card: Dictionary = card_value if typeof(card_value) == TYPE_DICTIONARY else {}
		ranks.append(int(card.get("rank", 0)))
		suits.append(int(card.get("suit", -1)))
	var rank_counts: Dictionary = _rank_counts(ranks)
	var max_count := _max_count(rank_counts)
	var is_flush := _suits_uniform(suits)
	var straight_high := _natural_straight_high(rank_counts)
	var is_straight := straight_high > 0

	var base := "nothing"
	var quad_rank := 0
	var kicker := 0
	var pair_high := false
	if is_straight and is_flush:
		base = "royal_flush" if straight_high == 14 and _natural_top_keys(rank_counts) == [10, 11, 12, 13, 14] else "straight_flush"
	elif max_count == 4:
		base = "four_kind"
		quad_rank = _rank_with_count(rank_counts, 4)
		kicker = _other_rank(rank_counts, quad_rank)
	elif max_count == 3 and _has_count(rank_counts, 2):
		base = "full_house"
	elif is_flush:
		base = "flush"
	elif is_straight:
		base = "straight"
	elif max_count == 3:
		base = "three_kind"
	elif _pair_count(rank_counts) == 2:
		base = "two_pair"
	elif max_count == 2:
		base = "one_pair"
		pair_high = _high_pair_rank(rank_counts) >= RANK_JACK

	var descriptor := {
		"base": base,
		"quad_rank": quad_rank,
		"kicker": kicker,
		"pair_high": pair_high,
		"straight_high": straight_high,
		"suit": int(suits[0]) if is_flush and not suits.is_empty() else -1,
		"rank_counts": rank_counts,
	}
	if include_scoring_indices:
		descriptor["scoring_indices"] = _natural_scoring_indices(ranks, base, rank_counts)
	return descriptor


func _evaluate_wild(hand: Array, wild_ranks: Array, include_scoring_indices: bool = true) -> Dictionary:
	var naturals: Array = []
	var wilds := 0
	for card_value in hand:
		var card: Dictionary = card_value if typeof(card_value) == TYPE_DICTIONARY else {}
		if wild_ranks.has(int(card.get("rank", 0))):
			wilds += 1
		else:
			naturals.append(card)
	var nat_ranks: Array = []
	var nat_suits: Array = []
	for card_value in naturals:
		var card: Dictionary = card_value
		nat_ranks.append(int(card.get("rank", 0)))
		nat_suits.append(int(card.get("suit", -1)))
	var nat_counts: Dictionary = _rank_counts(nat_ranks)
	var top := _max_count(nat_counts)
	var suits_uniform := _suits_uniform(nat_suits)

	var achievable := {}
	achievable["natural_royal"] = wilds == 0 and suits_uniform and _natural_top_keys(nat_counts) == [10, 11, 12, 13, 14]
	achievable["four_deuces"] = wilds == 4
	achievable["wild_royal"] = wilds > 0 and _can_wild_royal(nat_ranks, nat_suits, wilds)
	achievable["five_kind"] = top + wilds >= 5
	achievable["straight_flush"] = suits_uniform and _wild_straight_possible(nat_ranks, wilds)
	achievable["four_kind"] = top + wilds >= 4
	achievable["full_house"] = _wild_full_house(nat_counts, wilds)
	achievable["flush"] = suits_uniform
	achievable["straight"] = _wild_straight_possible(nat_ranks, wilds)
	achievable["three_kind"] = top + wilds >= 3
	achievable["kings_or_better"] = _wild_kings_or_better(nat_counts, nat_ranks, wilds)

	var descriptor := {
		"base": "wild",
		"wild_achievable": achievable,
		"wild_count": wilds,
	}
	if include_scoring_indices:
		descriptor["scoring_indices"] = [0, 1, 2, 3, 4]
	return descriptor


func _can_wild_royal(nat_ranks: Array, nat_suits: Array, wilds: int) -> bool:
	if wilds == 0:
		return false
	if not _suits_uniform(nat_suits):
		return false
	var seen := {}
	for rank in nat_ranks:
		if int(rank) < 10:
			return false
		if seen.has(int(rank)):
			return false
		seen[int(rank)] = true
	return true


func _wild_straight_possible(nat_ranks: Array, _wilds: int) -> bool:
	var counts := _rank_counts(nat_ranks)
	for rank in counts.keys():
		if int(counts[rank]) >= 2:
			return false
	var distinct: Array = counts.keys()
	if distinct.is_empty():
		return true
	var ace_high: Array = distinct.duplicate()
	ace_high.sort()
	if int(ace_high[ace_high.size() - 1]) - int(ace_high[0]) <= 4:
		return true
	var ace_low: Array = []
	for rank in distinct:
		ace_low.append(1 if int(rank) == 14 else int(rank))
	ace_low.sort()
	return int(ace_low[ace_low.size() - 1]) - int(ace_low[0]) <= 4


func _wild_full_house(nat_counts: Dictionary, wilds: int) -> bool:
	var values: Array = nat_counts.values()
	values.sort()
	values.reverse()
	var a := int(values[0]) if values.size() > 0 else 0
	var b := int(values[1]) if values.size() > 1 else 0
	if nat_counts.size() < 2:
		return false
	return maxi(0, 3 - a) + maxi(0, 2 - b) <= wilds


func _wild_kings_or_better(nat_counts: Dictionary, nat_ranks: Array, wilds: int) -> bool:
	for rank in nat_counts.keys():
		if int(rank) >= 13 and int(nat_counts[rank]) >= 2:
			return true
	if wilds > 0:
		for rank_value in nat_ranks:
			if int(rank_value) >= 13:
				return true
	return false


func _pay_for(descriptor: Dictionary, variant: Dictionary) -> Dictionary:
	var key := _pay_key(descriptor, variant)
	if key.is_empty():
		return {"key": "", "label": "No Pay", "mult": 0}
	for row_value in variant.get("rows", []):
		var row: Dictionary = row_value
		if str(row.get("key", "")) == key:
			return row.duplicate(true)
	return {"key": "", "label": "No Pay", "mult": 0}


func _pay_key(descriptor: Dictionary, variant: Dictionary) -> String:
	if str(descriptor.get("base", "")) == "wild":
		return _wild_pay_key(descriptor, variant)
	var base := str(descriptor.get("base", "nothing"))
	var variant_id := _variant_id_of(variant)
	match base:
		"royal_flush":
			return "royal_flush"
		"straight_flush":
			return "straight_flush"
		"full_house":
			return "full_house"
		"flush":
			return "flush"
		"straight":
			return "straight"
		"three_kind":
			return "three_kind"
		"two_pair":
			return "two_pair"
		"one_pair":
			return "jacks_or_better" if bool(descriptor.get("pair_high", false)) else ""
		"four_kind":
			return _four_kind_key(int(descriptor.get("quad_rank", 0)), int(descriptor.get("kicker", 0)), variant_id)
	return ""


func _four_kind_key(quad_rank: int, kicker: int, variant_id: String) -> String:
	if variant_id == "jacks_or_better":
		return "four_kind"
	if variant_id == "bonus_poker":
		if quad_rank == 14:
			return "four_aces"
		if quad_rank >= 2 and quad_rank <= 4:
			return "four_2_4"
		return "four_5_k"
	if variant_id == "double_double_bonus":
		if quad_rank == 14:
			return "four_aces_kicker" if (kicker >= 2 and kicker <= 4) else "four_aces"
		if quad_rank >= 2 and quad_rank <= 4:
			return "four_2_4_kicker" if (kicker == 14 or (kicker >= 2 and kicker <= 4)) else "four_2_4"
		return "four_5_k"
	return "four_kind"


func _wild_pay_key(descriptor: Dictionary, variant: Dictionary) -> String:
	var achievable: Dictionary = _copy_dict(descriptor.get("wild_achievable", {}))
	var best_key := ""
	var best_mult := -1
	for row_value in variant.get("rows", []):
		var row: Dictionary = row_value
		var key := str(row.get("key", ""))
		if bool(achievable.get(key, false)) and int(row.get("mult", 0)) > best_mult:
			best_mult = int(row.get("mult", 0))
			best_key = key
	return best_key


func _row_pay(pay_row: Dictionary, bet: int, is_max_bet: bool) -> int:
	if is_max_bet and pay_row.has("max_mult"):
		return int(pay_row.get("max_mult", 0)) * bet
	return int(pay_row.get("mult", 0)) * bet


func _bonus_layer(hand: Array, _descriptor: Dictionary, pay_row: Dictionary, state: Dictionary, coin_count: int, coin_value: int, is_max_bet: bool) -> Dictionary:
	var key := str(pay_row.get("key", ""))
	var bonus := 0
	var progressive_bonus := 0
	var labels: Array = []
	var natural_royal := key == "royal_flush" or key == "natural_royal"
	if is_max_bet and natural_royal:
		progressive_bonus = int(state.get("progressive_meter", PROGRESSIVE_BASE))
		bonus += progressive_bonus
		labels.append("progressive")
	if is_max_bet and natural_royal and _is_sequential_royal(hand):
		var sequential_bonus := SEQUENTIAL_ROYAL_BONUS * coin_value * coin_count
		bonus += sequential_bonus
		labels.append("sequential royal")
	return {
		"bonus": bonus,
		"progressive_bonus": progressive_bonus,
		"label": ", ".join(labels),
	}


func _is_sequential_royal(hand: Array) -> bool:
	if hand.size() != HAND_SIZE:
		return false
	var suit := -1
	var expected := [10, 11, 12, 13, 14]
	for i in range(HAND_SIZE):
		var card: Dictionary = hand[i] if typeof(hand[i]) == TYPE_DICTIONARY else {}
		if bool(card.get("joker", false)):
			return false
		if int(card.get("rank", 0)) != int(expected[i]):
			return false
		if i == 0:
			suit = int(card.get("suit", -1))
		elif int(card.get("suit", -2)) != suit:
			return false
	return true


func _row_index(variant: Dictionary, key: String) -> int:
	var rows: Array = variant.get("rows", [])
	for i in range(rows.size()):
		if str((rows[i] as Dictionary).get("key", "")) == key:
			return i
	return rows.size()


func _variant_id_of(variant: Dictionary) -> String:
	var variant_id := str(variant.get("id", "jacks_or_better"))
	return variant_id if VARIANTS.has(variant_id) else "jacks_or_better"


func _rank_counts(ranks: Array) -> Dictionary:
	var counts: Dictionary = {}
	for rank in ranks:
		var value := int(rank)
		if value > 0:
			counts[value] = int(counts.get(value, 0)) + 1
	return counts


func _suits_uniform(suits: Array) -> bool:
	if suits.is_empty():
		return true
	var first := int(suits[0])
	if first < 0:
		return false
	for suit in suits:
		if int(suit) != first:
			return false
	return true


func _natural_top_keys(rank_counts: Dictionary) -> Array:
	var keys: Array = rank_counts.keys()
	keys.sort()
	return keys


func _natural_straight_high(rank_counts: Dictionary) -> int:
	if rank_counts.size() != HAND_SIZE:
		return 0
	var keys: Array = rank_counts.keys()
	keys.sort()
	if int(keys[HAND_SIZE - 1]) - int(keys[0]) == 4:
		return int(keys[HAND_SIZE - 1])
	if keys == [2, 3, 4, 5, 14]:
		return 5
	return 0


func _max_count(rank_counts: Dictionary) -> int:
	var best := 0
	for rank in rank_counts.keys():
		best = maxi(best, int(rank_counts[rank]))
	return best


func _has_count(rank_counts: Dictionary, count: int) -> bool:
	for rank in rank_counts.keys():
		if int(rank_counts[rank]) == count:
			return true
	return false


func _pair_count(rank_counts: Dictionary) -> int:
	var pairs := 0
	for rank in rank_counts.keys():
		if int(rank_counts[rank]) == 2:
			pairs += 1
	return pairs


func _high_pair_rank(rank_counts: Dictionary) -> int:
	for rank in rank_counts.keys():
		if int(rank_counts[rank]) == 2:
			return int(rank)
	return 0


func _rank_with_count(rank_counts: Dictionary, count: int) -> int:
	var best := 0
	for rank in rank_counts.keys():
		if int(rank_counts[rank]) == count and int(rank) > best:
			best = int(rank)
	return best


func _other_rank(rank_counts: Dictionary, exclude_rank: int) -> int:
	for rank in rank_counts.keys():
		if int(rank) != exclude_rank:
			return int(rank)
	return 0


func _natural_scoring_indices(ranks: Array, base: String, rank_counts: Dictionary) -> Array:
	var indices: Array = []
	match base:
		"royal_flush", "straight_flush", "flush", "straight", "full_house":
			for i in range(ranks.size()):
				indices.append(i)
		"four_kind", "three_kind", "one_pair":
			var target := _rank_with_count(rank_counts, _max_count(rank_counts))
			for i in range(ranks.size()):
				if int(ranks[i]) == target:
					indices.append(i)
		"two_pair":
			for i in range(ranks.size()):
				if int(rank_counts.get(int(ranks[i]), 0)) == 2:
					indices.append(i)
		_:
			indices = []
	return indices


# One- and two-card draws are exhaustive; larger draws use a deterministic capped sample.
func _best_odds_holds(hand: Array, variant: Dictionary, state: Dictionary, coin_count: int, coin_value: int, is_max_bet: bool) -> Array:
	if hand.size() != HAND_SIZE:
		return []
	var cache_key := _strategy_cache_key(hand, variant, state, coin_count, coin_value)
	if _strategy_hold_cache.has(cache_key):
		return _index_array(_strategy_hold_cache.get(cache_key, []))
	var deck := _deck_without_cards(_base_deck(variant), hand)
	var best_holds: Array = []
	var best_average := -1.0
	for mask in range(1 << HAND_SIZE):
		var holds: Array = []
		for index in range(HAND_SIZE):
			if (mask & (1 << index)) != 0:
				holds.append(index)
		var score := _hold_expected_pay(hand, deck, holds, variant, state, coin_count, coin_value, is_max_bet, cache_key)
		if score > best_average + 0.000001 or (is_equal_approx(score, best_average) and holds.size() > best_holds.size()):
			best_average = score
			best_holds = holds
	_strategy_cache_holds(cache_key, best_holds)
	return _index_array(best_holds)


func set_transient_state_key_context(state_key: String) -> void:
	if state_key.strip_edges() != transient_state_key_context():
		_strategy_hint_job.clear()
	super.set_transient_state_key_context(state_key)


func surface_realtime_state_patch(run_state: RunState, environment: Dictionary, ui_state: Dictionary, current: Dictionary = {}) -> Dictionary:
	# Only the picture changes between presses of a payout glitch.
	if current.get("glitch", {}).get("active", false) and ui_state.has("glitch"):
		var state := _machine_state(run_state, environment)
		return {"surface_time_msec": _surface_time_msec(ui_state), "glitch": _glitch_view(ui_state, state, state.get("last_result", {}), "settled", run_state, environment)}
	var projection := surface_state(run_state, environment, ui_state)
	if bool(projection.get("strategy_hint_pending", false)) and Engine.get_process_frames() > int(_strategy_hint_job.get("created_frame", -1)):
		_advance_strategy_hint_job(STRATEGY_HINT_SLICE_USEC)
		if _strategy_hint_job.is_empty():
			return surface_state(run_state, environment, ui_state)
		projection["recommended_hold_text"] = _strategy_hint_pending_text()
	return projection


func _strategy_cache_key(hand: Array, variant: Dictionary, state: Dictionary, coin_count: int, coin_value: int) -> String:
	return "%s|%s|%d|%d|%d|%d" % [
		str(variant.get("id", "")),
		str(variant.get("paytable_tier_id", "")),
		coin_count,
		coin_value,
		int(state.get("progressive_meter", PROGRESSIVE_BASE)),
		JsonCoerceScript._stable_hash(_hand_signature(hand)),
	]


func _strategy_cache_holds(cache_key: String, holds: Array) -> void:
	_strategy_hold_cache[cache_key] = _index_array(holds)
	if not _strategy_hold_cache_order.has(cache_key):
		_strategy_hold_cache_order.append(cache_key)
	while _strategy_hold_cache_order.size() > STRATEGY_CACHE_LIMIT:
		_strategy_hold_cache.erase(_strategy_hold_cache_order.pop_front())


func _strategy_hint_projection(hand: Array, variant: Dictionary, state: Dictionary, coin_count: int, coin_value: int, is_max_bet: bool, owner: String) -> Dictionary:
	var key := _strategy_cache_key(hand, variant, state, coin_count, coin_value)
	if _strategy_hold_cache.has(key):
		_strategy_hint_job.clear()
		return {"pending": false, "holds": _index_array(_strategy_hold_cache[key])}
	if str(_strategy_hint_job.get("key", "")) != key or str(_strategy_hint_job.get("owner", "")) != owner:
		var wild_ranks := _wild_ranks(variant)
		var encoded := _strategy_encode_cards(hand, wild_ranks)
		var deck := _deck_without_cards(_base_deck(variant), hand)
		var encoded_deck := _strategy_encode_cards(deck, wild_ranks)
		var context := _strategy_numeric_context(variant, state, coin_count, coin_value, is_max_bet)
		if encoded.size() != HAND_SIZE or encoded_deck.size() != deck.size() or not bool(context.supported):
			return {"pending": false, "holds": _best_odds_holds(hand, variant, state, coin_count, coin_value, is_max_bet)}
		_strategy_hint_job = {"key": key, "owner": owner, "hand": encoded, "deck": encoded_deck,
			"pays": context.pays, "wild_order": context.wild_order, "wild": not wild_ranks.is_empty(),
			"variant_id": _variant_id_of(variant), "progressive": context.progressive, "sequential": context.sequential,
			"mask": 0, "best_average": -1.0, "best_holds": [], "created_frame": Engine.get_process_frames()}
		_start_strategy_hint_mask(_strategy_hint_job)
	return {"pending": true, "holds": []}


func _strategy_hint_pending_text() -> String:
	return "READING THE HAND... %d%%" % (int(_strategy_hint_job.get("mask", 0)) * 100 / 32)


func _start_strategy_hint_mask(job: Dictionary) -> void:
	var holds: Array = []
	var slots := PackedInt32Array()
	for index in range(HAND_SIZE):
		if int(job.mask) & (1 << index):
			holds.append(index)
		else:
			slots.append(index)
	job["holds"] = holds
	job["slots"] = slots
	job["first"] = 0
	job["second"] = 1
	job["samples"] = 0
	job["total"] = 0.0
	if slots.size() > 2:
		var sample_rng := RngStream.new()
		sample_rng.configure(JsonCoerceScript._stable_hash("%s|%s" % [str(job.key), JSON.stringify(holds)]))
		job["rng"] = sample_rng


# Check the time budget after each hold mask.
func _advance_strategy_hint_job(budget_usec: int = STRATEGY_HINT_SLICE_USEC) -> void:
	if _strategy_hint_job.is_empty():
		return
	var job := _strategy_hint_job
	var started_usec := Time.get_ticks_usec()
	var deadline := started_usec + maxi(1, budget_usec)
	var hand: PackedInt32Array = job.hand
	var deck: PackedInt32Array = job.deck
	var pays: PackedInt64Array = job.pays
	var wild_order: PackedInt32Array = job.wild_order
	var is_wild := bool(job.wild)
	var variant_id := str(job.variant_id)
	var progressive := int(job.progressive)
	var sequential := int(job.sequential)
	var slots: PackedInt32Array = job.slots
	var draw_count := slots.size()
	# Keep the working hand private to this slice.
	var completed := hand.duplicate()
	var first := int(job.first)
	var second := int(job.second)
	var samples := int(job.samples)
	var total := float(job.total)
	var sample_rng: RngStream = job.get("rng")
	for _completion in range(STRATEGY_HINT_MAX_COMPLETIONS_PER_SLICE):
		var mask_done := false
		if draw_count == 0:
			mask_done = true
		elif draw_count == 1:
			completed[slots[0]] = deck[first]
			first += 1
			mask_done = first >= deck.size()
		elif draw_count == 2:
			completed[slots[0]] = deck[first]
			completed[slots[1]] = deck[second]
			second += 1
			if second >= deck.size():
				first += 1
				second = first + 1
			mask_done = first >= deck.size() - 1
		else:
			var pool := deck.duplicate()
			for slot in slots:
				var pick := sample_rng.randi_range(0, pool.size() - 1)
				completed[slot] = pool[pick]
				pool.remove_at(pick)
			mask_done = samples + 1 >= STRATEGY_SAMPLE_CAP
		total += _strategy_numeric_pay(completed, pays, wild_order, is_wild, variant_id, progressive, sequential)
		samples += 1
		if mask_done:
			var average := total / float(samples)
			var best := float(job.best_average)
			if average > best + 0.000001 or (is_equal_approx(average, best) and (job.holds as Array).size() > (job.best_holds as Array).size()):
				job.best_average = average
				job.best_holds = (job.holds as Array).duplicate()
			job.mask = int(job.mask) + 1
			if int(job.mask) >= (1 << HAND_SIZE):
				_strategy_cache_holds(str(job.key), job.best_holds)
				_strategy_hint_job.clear()
				return
			_start_strategy_hint_mask(job)
			slots = job.slots
			draw_count = slots.size()
			completed = hand.duplicate()
			first = 0
			second = 1
			samples = 0
			total = 0.0
			sample_rng = job.get("rng")
		if Time.get_ticks_usec() >= deadline:
			break
	job.first = first
	job.second = second
	job.samples = samples
	job.total = total


# Strategy scratch data never enters settlement or saves.
func _hold_expected_pay(hand: Array, deck: Array, holds: Array, variant: Dictionary, state: Dictionary, coin_count: int, coin_value: int, is_max_bet: bool, seed_key: String) -> float:
	var wild_ranks := _wild_ranks(variant)
	var completed := _strategy_encode_cards(hand, wild_ranks)
	var encoded_deck := _strategy_encode_cards(deck, wild_ranks)
	if completed.size() != HAND_SIZE or encoded_deck.size() != deck.size():
		return _hold_expected_pay_generic(hand, deck, holds, variant, state, coin_count, coin_value, is_max_bet, seed_key)
	var context := _strategy_numeric_context(variant, state, coin_count, coin_value, is_max_bet)
	if not bool(context.supported):
		return _hold_expected_pay_generic(hand, deck, holds, variant, state, coin_count, coin_value, is_max_bet, seed_key)
	var pays: PackedInt64Array = context.pays
	var wild_order: PackedInt32Array = context.wild_order
	var draw_slots: Array = []
	for index in range(HAND_SIZE):
		if not holds.has(index):
			draw_slots.append(index)
	var draw_count := draw_slots.size()
	var variant_id := _variant_id_of(variant)
	var progressive := int(context.progressive)
	var sequential := int(context.sequential)
	var is_wild := not wild_ranks.is_empty()
	if draw_count == 0:
		return float(_strategy_numeric_pay(completed, pays, wild_order, is_wild, variant_id, progressive, sequential))
	var total := 0.0
	var samples := 0
	if draw_count == 1:
		for first in range(encoded_deck.size()):
			completed[int(draw_slots[0])] = encoded_deck[first]
			total += _strategy_numeric_pay(completed, pays, wild_order, is_wild, variant_id, progressive, sequential)
			samples += 1
	elif draw_count == 2:
		for first in range(encoded_deck.size() - 1):
			completed[int(draw_slots[0])] = encoded_deck[first]
			for second in range(first + 1, encoded_deck.size()):
				completed[int(draw_slots[1])] = encoded_deck[second]
				total += _strategy_numeric_pay(completed, pays, wild_order, is_wild, variant_id, progressive, sequential)
				samples += 1
	else:
		var sample_rng := RngStream.new()
		sample_rng.configure(JsonCoerceScript._stable_hash("%s|%s" % [seed_key, JSON.stringify(holds)]))
		var pool := PackedInt32Array()
		for _sample in range(STRATEGY_SAMPLE_CAP):
			pool = encoded_deck.duplicate()
			for draw_index in range(draw_count):
				var pick := sample_rng.randi_range(0, pool.size() - 1)
				completed[int(draw_slots[draw_index])] = pool[pick]
				pool.remove_at(pick)
			total += _strategy_numeric_pay(completed, pays, wild_order, is_wild, variant_id, progressive, sequential)
			samples += 1
	return total / float(maxi(1, samples))


enum StrategyPay {
	ROYAL_FLUSH,
	NATURAL_ROYAL,
	STRAIGHT_FLUSH,
	FOUR_KIND,
	FULL_HOUSE,
	FLUSH,
	STRAIGHT,
	THREE_KIND,
	TWO_PAIR,
	JACKS_OR_BETTER,
	FOUR_ACES,
	FOUR_2_4,
	FOUR_5_K,
	FOUR_ACES_KICKER,
	FOUR_2_4_KICKER,
	FOUR_DEUCES,
	WILD_ROYAL,
	FIVE_KIND,
	KINGS_OR_BETTER,
}
const STRATEGY_PAY_KEYS := [
	"royal_flush",
	"natural_royal",
	"straight_flush",
	"four_kind",
	"full_house",
	"flush",
	"straight",
	"three_kind",
	"two_pair",
	"jacks_or_better",
	"four_aces",
	"four_2_4",
	"four_5_k",
	"four_aces_kicker",
	"four_2_4_kicker",
	"four_deuces",
	"wild_royal",
	"five_kind",
	"kings_or_better",
]


func _strategy_encode_cards(cards: Array, wild_ranks: Array) -> PackedInt32Array:
	var result := PackedInt32Array()
	for value in cards:
		if typeof(value) != TYPE_DICTIONARY:
			return PackedInt32Array()
		var card: Dictionary = value
		var rank := int(card.get("rank", 0))
		var suit := int(card.get("suit", -1))
		var wild := wild_ranks.has(rank)
		if (rank < 2 or rank > 14) and not wild or suit < 0 or suit > 4:
			return PackedInt32Array()
		result.append((0 if wild else rank) | (suit << 4))
	return result


func _strategy_numeric_context(variant: Dictionary, state: Dictionary, coin_count: int, coin_value: int, is_max_bet: bool) -> Dictionary:
	var pays := PackedInt64Array()
	pays.resize(STRATEGY_PAY_KEYS.size())
	pays.fill(-1)
	var ordered: Array = []
	var seen := 0
	var supported := true
	for row_value in variant.get("rows", []):
		var row: Dictionary = row_value
		var category := STRATEGY_PAY_KEYS.find(str(row.get("key", "")))
		if category < 0:
			continue
		if not seen & (1 << category):
			pays[category] = _row_pay(row, coin_count, is_max_bet) * coin_value
			seen |= 1 << category
			if pays[category] < 0:
				supported = false
		var multiplier := int(row.get("mult", 0))
		if multiplier < 0:
			continue
		var at := 0
		while at < ordered.size() and int(ordered[at][1]) >= multiplier:
			at += 1
		ordered.insert(at, [category, multiplier])
	var wild_order := PackedInt32Array()
	for entry in ordered:
		wild_order.append(int(entry[0]))
	return {"pays": pays, "wild_order": wild_order, "supported": supported,
		"progressive": int(state.get("progressive_meter", PROGRESSIVE_BASE)) if is_max_bet else 0,
		"sequential": SEQUENTIAL_ROYAL_BONUS * coin_value * coin_count if is_max_bet else 0}


func _strategy_numeric_pay(hand: PackedInt32Array, pays: PackedInt64Array, wild_order: PackedInt32Array, is_wild: bool, variant_id: String, progressive: int, sequential: int) -> int:
	var a := hand[0] & 15
	var b := hand[1] & 15
	var c := hand[2] & 15
	var d := hand[3] & 15
	var e := hand[4] & 15
	var sequential_royal := a == 10 and b == 11 and c == 12 and d == 13 and e == 14
	var suit := -1
	var flush := true
	var wilds := 0
	for card in hand:
		if (card & 15) == 0:
			wilds += 1
		elif suit < 0:
			suit = card >> 4
		elif suit != card >> 4:
			flush = false
	var swap := 0
	if a > b:
		swap = a; a = b; b = swap
	if d > e:
		swap = d; d = e; e = swap
	if c > e:
		swap = c; c = e; e = swap
	if c > d:
		swap = c; c = d; d = swap
	if b > e:
		swap = b; b = e; e = swap
	if a > d:
		swap = a; a = d; d = swap
	if a > c:
		swap = a; a = c; c = swap
	if b > d:
		swap = b; b = d; d = swap
	if b > c:
		swap = b; b = c; c = swap
	var ab := a > 0 and a == b
	var bc := b > 0 and b == c
	var cd := c > 0 and c == d
	var de := d > 0 and d == e
	var repeats := int(ab) + int(bc) + int(cd) + int(de)
	var top := 1 if wilds < HAND_SIZE else 0
	if a > 0 and a == e:
		top = 5
	elif (a > 0 and a == d) or (b > 0 and b == e):
		top = 4
	elif (a > 0 and a == c) or (b > 0 and b == d) or (c > 0 and c == e):
		top = 3
	elif repeats > 0:
		top = 2
	var low := a if a > 0 else b if b > 0 else c if c > 0 else d if d > 0 else e
	var straight := repeats == 0 and (e - low <= 4 or (e == 14 and maxi(1, d) <= 5))
	var category := -1
	if not is_wild:
		if straight and flush:
			category = StrategyPay.ROYAL_FLUSH if a == 10 and e == 14 else StrategyPay.STRAIGHT_FLUSH
		elif top == 4:
			var quad := b
			var kicker := e if a == b else a
			if variant_id != "bonus_poker" and variant_id != "double_double_bonus":
				category = StrategyPay.FOUR_KIND
			elif quad == 14:
				category = StrategyPay.FOUR_ACES_KICKER if variant_id == "double_double_bonus" and kicker >= 2 and kicker <= 4 else StrategyPay.FOUR_ACES
			elif quad >= 2 and quad <= 4:
				category = StrategyPay.FOUR_2_4_KICKER if variant_id == "double_double_bonus" and (kicker == 14 or (kicker >= 2 and kicker <= 4)) else StrategyPay.FOUR_2_4
			else:
				category = StrategyPay.FOUR_5_K
		elif top == 3 and repeats == 3:
			category = StrategyPay.FULL_HOUSE
		elif flush:
			category = StrategyPay.FLUSH
		elif straight:
			category = StrategyPay.STRAIGHT
		elif top == 3:
			category = StrategyPay.THREE_KIND
		elif repeats == 2:
			category = StrategyPay.TWO_PAIR
		elif top == 2 and ((ab and a >= RANK_JACK) or (bc and b >= RANK_JACK) or (cd and c >= RANK_JACK) or (de and d >= RANK_JACK)):
			category = StrategyPay.JACKS_OR_BETTER
	else:
		var distinct := HAND_SIZE - wilds - repeats
		var second := 2 if repeats >= top else 1
		var full_house := distinct >= 2 and maxi(0, 3 - top) + maxi(0, 2 - second) <= wilds
		var kings := (ab and a >= 13) or (bc and b >= 13) or (cd and c >= 13) or (de and d >= 13) or (wilds > 0 and e >= 13)
		var achievable := 0
		if wilds == 0 and flush and a == 10 and e == 14 and repeats == 0:
			achievable |= 1 << StrategyPay.NATURAL_ROYAL
		if wilds == 4:
			achievable |= 1 << StrategyPay.FOUR_DEUCES
		if wilds > 0 and flush and repeats == 0 and (low >= 10 or wilds == HAND_SIZE):
			achievable |= 1 << StrategyPay.WILD_ROYAL
		if top + wilds >= 5:
			achievable |= 1 << StrategyPay.FIVE_KIND
		if straight and flush:
			achievable |= 1 << StrategyPay.STRAIGHT_FLUSH
		if top + wilds >= 4:
			achievable |= 1 << StrategyPay.FOUR_KIND
		if full_house:
			achievable |= 1 << StrategyPay.FULL_HOUSE
		if flush:
			achievable |= 1 << StrategyPay.FLUSH
		if straight:
			achievable |= 1 << StrategyPay.STRAIGHT
		if top + wilds >= 3:
			achievable |= 1 << StrategyPay.THREE_KIND
		if kings:
			achievable |= 1 << StrategyPay.KINGS_OR_BETTER
		for candidate in wild_order:
			if achievable & (1 << candidate):
				category = candidate
				break
	if category < 0 or pays[category] == -1:
		return 0
	var total := pays[category]
	if category == StrategyPay.ROYAL_FLUSH or category == StrategyPay.NATURAL_ROYAL:
		total += progressive
		if flush and sequential_royal:
			total += sequential
	return total


func _hold_expected_pay_generic(hand: Array, deck: Array, holds: Array, variant: Dictionary, state: Dictionary, coin_count: int, coin_value: int, is_max_bet: bool, seed_key: String) -> float:
	var draw_slots: Array = []
	for index in range(HAND_SIZE):
		if not holds.has(index):
			draw_slots.append(index)
	var draw_count := draw_slots.size()
	var completed := hand.duplicate(false)
	var pay_context := _strategy_pay_context(variant, state, coin_count, coin_value, is_max_bet)
	if draw_count == 0:
		return float(_strategy_hand_pay_with_context(completed, variant, pay_context))
	var total := 0.0
	var samples := 0
	if draw_count == 1:
		for first in range(deck.size()):
			completed[int(draw_slots[0])] = deck[first]
			total += _strategy_hand_pay_with_context(completed, variant, pay_context)
			samples += 1
	elif draw_count == 2:
		for first in range(deck.size() - 1):
			completed[int(draw_slots[0])] = deck[first]
			for second in range(first + 1, deck.size()):
				completed[int(draw_slots[1])] = deck[second]
				total += _strategy_hand_pay_with_context(completed, variant, pay_context)
				samples += 1
	else:
		var sample_rng := RngStream.new()
		sample_rng.configure(JsonCoerceScript._stable_hash("%s|%s" % [seed_key, JSON.stringify(holds)]))
		var pool: Array = []
		for _sample in range(STRATEGY_SAMPLE_CAP):
			# Reuse only owned storage, without changing the deterministic sample set.
			pool.assign(deck)
			for draw_index in range(draw_count):
				var pick := sample_rng.randi_range(0, pool.size() - 1)
				completed[int(draw_slots[draw_index])] = pool[pick]
				pool.remove_at(pick)
			total += _strategy_hand_pay_with_context(completed, variant, pay_context)
			samples += 1
	return total / float(maxi(1, samples))


func _strategy_pay_context(variant: Dictionary, state: Dictionary, coin_count: int, coin_value: int, is_max_bet: bool) -> Dictionary:
	var pay_by_key: Dictionary = {}
	for row_value in variant.get("rows", []):
		var row: Dictionary = row_value
		var key := str(row.get("key", ""))
		# Use the first matching payout row.
		if not pay_by_key.has(key):
			pay_by_key[key] = _row_pay(row, coin_count, is_max_bet) * coin_value
	return {
		"wild_ranks": _wild_ranks(variant),
		"pay_by_key": pay_by_key,
		"progressive_bonus": int(state.get("progressive_meter", PROGRESSIVE_BASE)) if is_max_bet else 0,
		"sequential_bonus": SEQUENTIAL_ROYAL_BONUS * coin_value * coin_count if is_max_bet else 0,
	}


func _strategy_hand_pay_with_context(hand: Array, variant: Dictionary, pay_context: Dictionary) -> int:
	var wild_ranks: Array = pay_context.get("wild_ranks", [])
	var descriptor := _evaluate_natural(hand, false) if wild_ranks.is_empty() else _evaluate_wild(hand, wild_ranks, false)
	var key := _pay_key(descriptor, variant)
	var pay_by_key: Dictionary = pay_context.get("pay_by_key", {})
	if key.is_empty() or not pay_by_key.has(key):
		return 0
	var total := int(pay_by_key[key])
	if key == "royal_flush" or key == "natural_royal":
		total += int(pay_context.get("progressive_bonus", 0))
		if int(pay_context.get("sequential_bonus", 0)) != 0 and _is_sequential_royal(hand):
			total += int(pay_context.get("sequential_bonus", 0))
	return total


func _recommended_hold_text(holds: Array) -> String:
	if holds.is_empty():
		return "DRAW ALL FIVE"
	if holds.size() >= HAND_SIZE:
		return "HOLD ALL FIVE"
	var positions: Array[String] = []
	for hold_value in holds:
		positions.append(str(int(hold_value) + 1))
	return "HOLD CARDS %s" % ", ".join(positions)


func _suggested_holds(hand: Array, variant: Dictionary, descriptor: Dictionary = {}, pay_row: Dictionary = {}) -> Array:
	var wild_ranks: Array = _wild_ranks(variant)
	if descriptor.is_empty():
		descriptor = _evaluate(hand, wild_ranks)
		pay_row = _pay_for(descriptor, variant)
	if not wild_ranks.is_empty():
		return _suggested_holds_wild(hand, wild_ranks, pay_row)
	if str(pay_row.get("key", "")).ends_with("_kicker"):
		return hand_all_indices(hand)
	if int(pay_row.get("mult", 0)) > 0:
		return _index_array(descriptor.get("scoring_indices", []))
	var flush_draw: Array = _flush_draw_indices(hand, 4)
	if not flush_draw.is_empty():
		return flush_draw
	var pair: Array = _pair_indices(hand)
	if not pair.is_empty():
		return pair
	var straight_draw: Array = _open_straight_draw_indices(hand)
	if not straight_draw.is_empty():
		return straight_draw
	var highs: Array = _high_card_indices(hand)
	if not highs.is_empty():
		return highs
	return []


# Hold all wilds, then a paying hand or the strongest draw.
func _suggested_holds_wild(hand: Array, wild_ranks: Array, pay_row: Dictionary) -> Array:
	var wild_indices: Array = []
	var natural_indices: Array = []
	for i in range(hand.size()):
		var rank := int((hand[i] as Dictionary).get("rank", 0)) if typeof(hand[i]) == TYPE_DICTIONARY else 0
		if wild_ranks.has(rank):
			wild_indices.append(i)
		else:
			natural_indices.append(i)
	if int(pay_row.get("mult", 0)) > 0:
		return _wild_made_holds(hand, wild_indices, natural_indices, str(pay_row.get("key", "")))
	var holds: Array = wild_indices.duplicate()
	var wilds := wild_indices.size()
	var natural_hand: Array = []
	for i in natural_indices:
		natural_hand.append(hand[i])
	var pair: Array = _pair_indices(natural_hand)
	# A deuce completes a flush, so a suited draw needs one fewer natural per wild.
	var flush_draw: Array = _flush_draw_indices(natural_hand, maxi(3, 4 - mini(wilds, 1)))
	var straight_draw: Array = _open_straight_draw_indices(natural_hand)
	var chosen: Array = []
	if not pair.is_empty():
		chosen = pair
	elif not flush_draw.is_empty():
		chosen = flush_draw
	elif wilds == 0 and not straight_draw.is_empty():
		chosen = straight_draw
	for local_index in chosen:
		holds.append(int(natural_indices[int(local_index)]))
	holds.sort()
	return _index_array(holds)


func hand_all_indices(hand: Array) -> Array:
	var indices: Array = []
	for i in range(hand.size()):
		indices.append(i)
	return indices


func _wild_made_holds(hand: Array, wild_indices: Array, natural_indices: Array, key: String) -> Array:
	if key == "three_kind" or key == "four_kind" or key == "five_kind":
		var nat_counts: Dictionary = {}
		for i in natural_indices:
			var rank := int((hand[int(i)] as Dictionary).get("rank", 0))
			nat_counts[rank] = int(nat_counts.get(rank, 0)) + 1
		var target := _rank_with_count(nat_counts, _max_count(nat_counts))
		var holds: Array = wild_indices.duplicate()
		for i in natural_indices:
			if int((hand[int(i)] as Dictionary).get("rank", 0)) == target:
				holds.append(int(i))
		return _index_array(holds)
	return _index_array(hand_all_indices(hand))


func _pair_indices(hand: Array) -> Array:
	var rank_first: Dictionary = {}
	var pair_rank := -1
	for i in range(hand.size()):
		var rank := int((hand[i] as Dictionary).get("rank", 0)) if typeof(hand[i]) == TYPE_DICTIONARY else 0
		if rank_first.has(rank):
			pair_rank = rank
		else:
			rank_first[rank] = i
	if pair_rank < 0:
		return []
	var indices: Array = []
	for i in range(hand.size()):
		if int((hand[i] as Dictionary).get("rank", 0)) == pair_rank:
			indices.append(i)
	return indices


func _flush_draw_indices(hand: Array, threshold: int) -> Array:
	var by_suit: Dictionary = {}
	for i in range(hand.size()):
		var suit := int((hand[i] as Dictionary).get("suit", -1)) if typeof(hand[i]) == TYPE_DICTIONARY else -1
		var bucket: Array = by_suit.get(suit, [])
		bucket.append(i)
		by_suit[suit] = bucket
	for suit in by_suit.keys():
		var indices: Array = by_suit[suit]
		if indices.size() >= threshold:
			return _index_array(indices)
	return []


func _open_straight_draw_indices(hand: Array) -> Array:
	var rank_first: Dictionary = {}
	for i in range(hand.size()):
		var rank := int((hand[i] as Dictionary).get("rank", 0)) if typeof(hand[i]) == TYPE_DICTIONARY else 0
		if not rank_first.has(rank):
			rank_first[rank] = i
	var unique: Array = rank_first.keys()
	unique.sort()
	for start in range(unique.size() - 3):
		if int(unique[start + 3]) - int(unique[start]) == 3:
			var indices: Array = []
			for offset in range(4):
				indices.append(int(rank_first[unique[start + offset]]))
			return _index_array(indices)
	return []


func _high_card_indices(hand: Array) -> Array:
	var indices: Array = []
	for i in range(hand.size()):
		if int((hand[i] as Dictionary).get("rank", 0)) >= RANK_JACK:
			indices.append(i)
	return indices


func _hold_summary(holds: Array) -> String:
	if holds.is_empty():
		return "none"
	var labels: Array = []
	for hold_index in holds:
		labels.append(str(int(hold_index) + 1))
	return ", ".join(labels)


func _pending_double_credits(last_result: Dictionary) -> int:
	return maxi(0, int(last_result.get("double_credits", 0)))


func _double_up_view(run_state: RunState, state: Dictionary, ui: Dictionary, last_result: Dictionary) -> Dictionary:
	var hands := int(state.get("hands_played", 0))
	var chain := int(last_result.get("double_chain", 0))
	var rng_state := int(run_state.rng_state) if run_state != null else 0
	var seed_text := str(run_state.seed_text) if run_state != null else "video_poker"
	var local_rng := RngStream.new()
	local_rng.configure(JsonCoerceScript._stable_hash("%s:%s:%d:%d:double" % [get_id(), seed_text, rng_state, hands + chain]))
	var deck: Array = CardShoeScript.shuffle_cards(CardShoeScript.build_deck(), local_rng)
	var dealer: Dictionary = deck[0]
	var picks: Array = []
	var pick_ranks: Array = []
	for i in range(4):
		var card: Dictionary = deck[1 + i]
		picks.append(card)
		pick_ranks.append(int(card.get("rank", 0)))
	return {
		"dealer": dealer,
		"dealer_rank": int(dealer.get("rank", 7)),
		"picks": picks,
		"pick_ranks": pick_ranks,
		"selected_pick": clampi(int(ui.get("double_pick", -1)), -1, 3),
		"at_risk": _pending_double_credits(last_result),
	}


func _public_double_up_view(sealed_view: Dictionary) -> Dictionary:
	# Show candidate backs without exposing future cards.
	return {
		"dealer": _copy_dict(sealed_view.get("dealer", {})),
		"dealer_rank": int(sealed_view.get("dealer_rank", 7)),
		"selected_pick": clampi(int(sealed_view.get("selected_pick", -1)), -1, 3),
		"at_risk": maxi(0, int(sealed_view.get("at_risk", 0))),
	}


func _double_up_result_visible(last_result: Dictionary, ui: Dictionary) -> bool:
	if str(last_result.get("double_outcome", "")).is_empty():
		return false
	var until_msec := maxi(0, int(last_result.get("double_result_until_msec", 0)))
	var now_msec := _surface_time_msec(ui)
	return until_msec > 0 and now_msec > 0 and now_msec < until_msec


func _double_up_result_view(last_result: Dictionary) -> Dictionary:
	var selected_pick := clampi(int(last_result.get("double_pick_index", 0)), 0, 3)
	var picked_card := _copy_dict(last_result.get("double_picked_card", {}))
	var picks: Array = []
	for index in range(4):
		picks.append(picked_card if index == selected_pick else {"hidden": true})
	return {
		"dealer": _copy_dict(last_result.get("double_dealer_card", {})),
		"dealer_rank": int(last_result.get("double_dealer_rank", 0)),
		"picks": picks,
		"selected_pick": selected_pick,
		"picked_card": picked_card,
		"picked_rank": int(last_result.get("double_pick_rank", 0)),
		"outcome": str(last_result.get("double_outcome", "")),
		"at_risk": maxi(0, int(last_result.get("double_at_risk", 0))),
		"result_message": str(last_result.get("summary", "")),
		"resolved": true,
	}


func _double_up_message(outcome: String, pick_rank: int, dealer_rank: int, bankroll_delta: int) -> String:
	var pick_word := _rank_word_single(pick_rank)
	var dealer_word := _rank_word_single(dealer_rank)
	match outcome:
		"win":
			return "Double up: your %s beats the %s. Bankroll %+d." % [pick_word, dealer_word, bankroll_delta]
		"push":
			return "Double up: your %s ties the %s. Win held." % [pick_word, dealer_word]
		_:
			return "Double up: your %s loses to the %s. Bankroll %+d." % [pick_word, dealer_word, bankroll_delta]


func _hand_blurb(descriptor: Dictionary, pay_row: Dictionary, variant: Dictionary) -> String:
	var key := str(pay_row.get("key", ""))
	if key.is_empty():
		return "No Pay"
	var label := str(pay_row.get("label", ""))
	if str(descriptor.get("base", "")) == "wild":
		return label
	match str(descriptor.get("base", "")):
		"royal_flush", "straight_flush", "flush":
			return "%s - %s" % [label, _suit_word(int(descriptor.get("suit", 0)))]
		"full_house":
			var counts: Dictionary = _copy_dict(descriptor.get("rank_counts", {}))
			return "%s - %s over %s" % [label, _rank_word(_rank_with_count(counts, 3)), _rank_word(_rank_with_count(counts, 2))]
		"four_kind", "three_kind", "one_pair":
			return "%s - %s" % [label, _rank_word(_rank_with_count(_copy_dict(descriptor.get("rank_counts", {})), _max_count(_copy_dict(descriptor.get("rank_counts", {})))))]
		"two_pair":
			var pair_counts: Dictionary = _copy_dict(descriptor.get("rank_counts", {}))
			return "%s - %s and %s" % [label, _rank_word(_high_two_pair(pair_counts, true)), _rank_word(_high_two_pair(pair_counts, false))]
		"straight":
			return "%s - %s high" % [label, _rank_word(int(descriptor.get("straight_high", 0)))]
		_:
			return label


func _high_two_pair(rank_counts: Dictionary, high: bool) -> int:
	var pairs: Array = []
	for rank in rank_counts.keys():
		if int(rank_counts[rank]) == 2:
			pairs.append(int(rank))
	pairs.sort()
	if pairs.is_empty():
		return 0
	return int(pairs[pairs.size() - 1]) if high else int(pairs[0])


func _outcome_message(options: FunctionOptions.VideoPokerOutcomeOptions) -> String:
	var blurb := str(options.values.get("blurb", ""))
	var pay_row: Dictionary = options.values.get("pay_row", {})
	var coin_pay := int(options.values.get("coin_pay", 0))
	var bankroll_delta := int(options.values.get("bankroll_delta", 0))
	var suspicion_delta := int(options.values.get("suspicion_delta", 0))
	var lead := "You draw %s." % blurb
	var pay_text := "No pay"
	if coin_pay > 0:
		pay_text = "Pays $%d" % coin_pay if int(pay_row.get("mult", 0)) >= 1 else "No pay"
	if bankroll_delta == 0 and coin_pay > 0:
		pay_text = "Pushes (bet returned)"
	var message := "%s %s. Bankroll %+d." % [lead, pay_text, bankroll_delta]
	if suspicion_delta > 0:
		message += " Heat rises +%d." % suspicion_delta
	return message


func _info_text(phase: String, pay_row: Dictionary, holds: Array, last_result: Dictionary, weld: Dictionary = {}) -> String:
	if phase == "idle":
		return "Deal ready."
	if phase == "double_up":
		return "Double or nothing: pick a card to beat the dealer."
	if phase == "double_result":
		return str(last_result.get("summary", "Double up resolved."))
	if phase == "settled" and not last_result.is_empty():
		var bet := int(last_result.get("bet_credits", 0))
		var mult := int(last_result.get("pay_mult", 0))
		var blurb := str(last_result.get("blurb", ""))
		if mult > 0:
			return "%s - pays %dx (bet %d)" % [blurb, mult, bet]
		return "%s - no pay" % blurb
	if not weld.is_empty():
		return "Pick a card to keep." if int(weld.slot) < 0 else "Press as the spark crosses the contact."
	var holding := str(pay_row.get("label", "No Pay")) if int(pay_row.get("mult", 0)) > 0 else "no pay yet"
	return "Holding %d. Best so far: %s." % [holds.size(), holding]


func _paytable_rows(variant: Dictionary) -> Array:
	var rows: Array = []
	for row_value in variant.get("rows", []):
		var row: Dictionary = row_value
		var grid_row := {
			"key": str(row.get("key", "")),
			"label": str(row.get("label", "")),
			"mult": int(row.get("mult", 0)),
		}
		if row.has("max_mult"):
			grid_row["max_mult"] = int(row.get("max_mult", 0))
		rows.append(grid_row)
	return rows


func _rank_word(rank: int) -> String:
	if rank == 0:
		return "Jokers"
	return str(RANK_WORD.get(rank, str(rank)))


func _rank_word_single(rank: int) -> String:
	match rank:
		0:
			return "Joker"
		11:
			return "Jack"
		12:
			return "Queen"
		13:
			return "King"
		14:
			return "Ace"
		_:
			return str(rank)


func _card_name(card: Dictionary) -> String:
	if card.is_empty():
		return "card"
	if bool(card.get("joker", false)) or int(card.get("rank", -1)) == 0:
		return "Joker"
	return "%s of %s" % [_rank_word_single(int(card.get("rank", 0))), _suit_word(int(card.get("suit", 0)))]


func _suit_word(suit: int) -> String:
	return str(SUIT_WORD.get(suit, str(suit)))


func _bet_command(ui_state: Dictionary, set_stake: int, message: String) -> Dictionary:
	var wager_ui_state := ui_state.duplicate(false)
	for transient_key in ["hand_active", "holds", "marked_holds", "selected_action_id", "selected_action_kind", "deal_cards", "draw_cards"]:
		wager_ui_state.erase(transient_key)
	wager_ui_state["hand_active"] = false
	wager_ui_state["holds"] = []
	return GameModule.surface_command({
		"handled": true,
		"ui_state": wager_ui_state,
		"preserve_surface_ui_state": true,
		"set_stake": set_stake,
		"message": message,
	})



func _immediate_action_command(action_id: String, action_kind: String, ui_state: Dictionary, index: int, set_stake: int, message: String) -> Dictionary:
	return GameModule.surface_command({
		"handled": true,
		"ui_state": ui_state,
		"action_id": action_id,
		"action_kind": action_kind,
		"direct_resolve": true,
		# Double Up risks awarded credits without a new wager.
		"skip_stake_validation": action_id != "draw",
		"preserve_surface_ui_state": action_id == WELD_ACTION,
		"set_stake": set_stake,
		"selected_index": index,
		"message": message,
	})


func _message_command(ui_state: Dictionary, message: String) -> Dictionary:
	return GameModule.surface_command({
		"handled": true,
		"ui_state": ui_state,
		"preserve_surface_ui_state": true,
		"message": message,
	})


func _selected_surface_actions(ui_state: Dictionary) -> Array:
	var action_id := str(ui_state.get("selected_action_id", ""))
	var action_kind := str(ui_state.get("selected_action_kind", ""))
	if action_id == "draw" and action_kind == "legal":
		return ["video_poker_draw"]
	if action_id == "double_up" and action_kind == "legal":
		return ["video_poker_double_pick"]
	return []


func _active_flip(ui_state: Dictionary, last_result: Dictionary, hand_active: bool) -> Dictionary:
	if hand_active and ui_state.has("deal_id"):
		return {"id": str(ui_state.get("deal_id", "")), "started": int(ui_state.get("deal_started_msec", 0))}
	if not hand_active and not last_result.is_empty():
		return {"id": str(last_result.get("flip_id", "")), "started": int(last_result.get("resolved_at_msec", 0))}
	return {"id": "", "started": 0}


func _build_result(action_id: String, action_kind: String, stake: int, bankroll_delta: int, suspicion_delta: int, ended: bool, message: String, story_entry: Dictionary, environment: Dictionary) -> Dictionary:
	var deltas: Dictionary = GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = bankroll_delta
	deltas["suspicion_delta"] = suspicion_delta
	deltas["story_log"] = [story_entry]
	deltas["messages"] = [message]
	deltas["ended"] = ended
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": action_kind,
		"stake": stake,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"deltas": deltas,
		"won": bankroll_delta > 0,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
	})
	return _cabinet_result(result, environment)


func _index_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry in value:
		var index := int(entry)
		if index >= 0 and not result.has(index):
			result.append(index)
	result.sort()
	return result


func _hands_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for hand_value in value:
		result.append(CardShoeScript.card_array(hand_value))
	return result


func _hand_signature(value: Variant) -> String:
	if typeof(value) != TYPE_ARRAY:
		return ""
	var parts: Array[String] = []
	for card_value in value:
		if typeof(card_value) != TYPE_DICTIONARY:
			parts.append("?")
			continue
		var card: Dictionary = card_value
		if bool(card.get("hidden", false)):
			parts.append("BACK")
		else:
			parts.append("%d:%d" % [int(card.get("rank", 0)), int(card.get("suit", -1))])
	return "|".join(parts)


func _presentation_cards(count: int) -> Array:
	var cards: Array = []
	for i in range(count):
		cards.append({"hidden": true})
	return cards
