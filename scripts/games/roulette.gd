class_name RouletteGame
extends GameModule

# A paid launch locks the bets. Settlement consumes that flight exactly once.
const Dynamics := preload("res://scripts/games/roulette/wheel_dynamics.gd")
const Nudge := preload("res://scripts/games/roulette/nudge.gd")
const WheelPlayback := preload("res://scripts/games/roulette/wheel_playback.gd")
const WheelView := preload("res://scripts/games/roulette/wheel_view.gd")
const Salon := preload("res://scripts/games/roulette/salon.gd")
const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const TableVisualsScript := preload("res://scripts/games/table_game_visuals.gd")
const RuntimeScript := preload("res://scripts/core/game_ritual_runtime.gd")
const ReplayScript := preload("res://scripts/games/sealed_action_replay.gd")
const ActionAuthorityScript := preload("res://scripts/core/blackjack_action_authority.gd")
const C_DARK := VisualStyleScript.DARK
const C_PINK := VisualStyleScript.PINK
const C_PINK_2 := VisualStyleScript.PINK_2
const C_CYAN := VisualStyleScript.CYAN
const C_TEAL := VisualStyleScript.TEAL
const C_YELLOW := VisualStyleScript.YELLOW
const C_AMBER := VisualStyleScript.AMBER
const C_ORANGE := VisualStyleScript.ORANGE
const C_WHITE := VisualStyleScript.WHITE
const C_SOFT := VisualStyleScript.SOFT

const SETTLE_ACTION := "roulette_settle"
const NUDGE_ACTION := "roulette_nudge"
const PRESS := "roulette_charge"
const RELEASE := "roulette_release"
const CANCEL := "roulette_cancel_charge"
# Leave room for the sealed payout during the final coast, after all impacts.
const SETTLE_LEAD_MSEC := 180
const ROULETTE_SPIN_CHANNEL := "roulette_spin"
const ROULETTE_PAYOUT_CHANNEL := "roulette_payout"
const SPIN_ANIMATION_DURATION_MSEC := Dynamics.SPIN_MSEC
const PAYOUT_ANIMATION_DURATION_MSEC := 1800
const ROULETTE_RESULT_REVEAL_MSEC := 1600
const ROULETTE_ROUND_DELAY_MSEC := 40000
const ROULETTE_NO_MORE_BETS_MSEC := 650
const ROULETTE_BALL_SETTLE_MSEC := 1100
const ROULETTE_CLEARING_MSEC := 650
const ROULETTE_RITUAL_PHASES := ["betting", "no_more_bets", "spin", "ball_settle", "croupier_settlement"]
const TABLE_GAME_HOST_TRANSIENT_UI_KEYS := [
	"surface_time_msec", "drunk_scaled_surface_time_msec", "reduce_motion",
	"selected_action_id", "selected_action_kind", "selected_index",
	"focused_talk_speaker",
]
const ROULETTE_REALTIME_UI_KEYS := [
	"surface_time_msec", "drunk_scaled_surface_time_msec", "reduce_motion",
	"selected_action_id", "selected_action_kind", "selected_index", "focused_talk_speaker",
]
const WHEEL_CENTER := Vector2(205, 192)
const SPIN_CENTER := Vector2(214, 235)
const DEALER_TRAY := Vector2(420, 130)
# The felt has a single position for drawing, hit testing and settlement.
const GRID_LEFT := 485.0
const GRID_RECT := Rect2(GRID_LEFT, 156, 360, 108)
const CELL_W := 30.0
const CELL_H := 36.0
const ZERO_RECT := Rect2(GRID_LEFT - 52, 210, 52, 54)
const DOUBLE_ZERO_RECT := Rect2(GRID_LEFT - 52, 156, 52, 54)
const SINGLE_ZERO_RECT := Rect2(GRID_LEFT - 52, 156, 52, 108)
const LINE_BET_Y := 264.0
const LINE_BET_H := 8.0
const OUTSIDE_Y := 272.0
const RECENT_NUMBERS_RECT := Rect2(250, 6, 436, 28)
const BET_INFORMATION_RECT := Rect2(660, 127, 233, 21)
const LATE_CHIP_RECT := Rect2(312, 360, 114, 45)
const TABLE_NOTICE_RECT := Rect2(644, 352, 238, 60)
const HISTORY_LIMIT := 12
const MAX_VISIBLE_PATRONS := 3
const PAST_POST_ACTION_ID := "past_post"
const PAST_POST_PERFECT_MSEC := 120
const PAST_POST_GOOD_MSEC := 260
const PAST_POST_WINDOW_MSEC := 700
const PAST_POST_BASE_HEAT := 18
const PAST_POST_BLOWN_HEAT_BONUS := 16
const PAST_POST_PARTIAL_HEAT_BONUS := 4
const PAST_POST_MISS_HEAT_BONUS := 8
const PAST_POST_PERFECT_HEAT_REDUCTION := 4
const PAST_POST_ITEM_EFFECT_KEYS := [
	"roulette_past_post_perfect_msec",
	"roulette_past_post_good_msec",
	"roulette_past_post_window_msec",
	"roulette_past_post_base_heat",
	"skill_cheat_drunk_window_offset_msec",
]
const WHEEL_READ_ACTION_ID := "read_wheel_bias"
const WHEEL_READ_ITEM_EFFECT_KEYS := [
	"roulette_past_post_perfect_msec",
	"roulette_past_post_good_msec",
	"roulette_past_post_window_msec",
	"skill_cheat_drunk_window_offset_msec",
]
const WHEEL_READ_FAILED_HEAT := 20
const WHEEL_BIAS_GREEN_MAGNET_CHANCE_PERCENT := 8
const WHEEL_BIAS_FAVORED_PERCENT := 60
const WHEEL_BIAS_GREEN_MULTIPLIER := 2
const WHEEL_BIAS_EXPLOIT_HEAT_CAP := 64
const WHEEL_BIAS_PAIRS := [
	{"axis": "color", "favored_bet": "red", "favored_label": "RED", "opposed_bet": "black", "opposed_label": "BLACK"},
	{"axis": "color", "favored_bet": "black", "favored_label": "BLACK", "opposed_bet": "red", "opposed_label": "RED"},
	{"axis": "range", "favored_bet": "low", "favored_label": "1-18", "opposed_bet": "high", "opposed_label": "19-36"},
	{"axis": "range", "favored_bet": "high", "favored_label": "19-36", "opposed_bet": "low", "opposed_label": "1-18"},
	{"axis": "parity", "favored_bet": "even", "favored_label": "EVEN", "opposed_bet": "odd", "opposed_label": "ODD"},
	{"axis": "parity", "favored_bet": "odd", "favored_label": "ODD", "opposed_bet": "even", "opposed_label": "EVEN"},
]

const AMERICAN_SEQUENCE := [
	"0", "28", "9", "26", "30", "11", "7", "20", "32", "17", "5", "22", "34", "15", "3", "24", "36", "13", "1", "00", "27", "10", "25", "29", "12", "8", "19", "31", "18", "6", "21", "33", "16", "4", "23", "35", "14", "2"
]
const EUROPEAN_SEQUENCE := [
	"0", "32", "15", "19", "4", "21", "2", "25", "17", "34", "6", "27", "13", "36", "11", "30", "8", "23", "10", "5", "24", "16", "33", "1", "20", "14", "31", "9", "22", "18", "29", "7", "28", "12", "35", "3", "26"
]
const RED_NUMBERS := ["1", "3", "5", "7", "9", "12", "14", "16", "18", "19", "21", "23", "25", "27", "30", "32", "34", "36"]
const BLACK_NUMBERS := ["2", "4", "6", "8", "10", "11", "13", "15", "17", "20", "22", "24", "26", "28", "29", "31", "33", "35"]
var bet_targets_cache: Dictionary = {}
var completed_presentation_spin_id := ""
var playback := WheelPlayback.new()
# A captured press is transient. Only a completed strike belongs in a save.
var charge_spin_id := ""
var charge_age := -1


func sealed_action_authority_script() -> Script:
	return ActionAuthorityScript


func sealed_action_authority_contract() -> Dictionary:
	return {
		"resolve_proposal_method": &"_table_game_resolve_proposal",
		"wager_cost_proposal_method": &"_table_game_wager_cost_proposal",
		# Roulette mutates only its bound table until the host applies the accepted result.
		"trusted_candidate_resolve_method": &"_table_game_resolve_candidate",
		"trusted_candidate_wager_method": &"_table_game_wager_cost_candidate",
		"trusted_candidate_first_proposal_owns_transaction": true,
		"compact_authority_evidence_method": &"_table_game_authority_evidence",
		"trusted_candidate_structural_replay_match": true,
		"host_auto_tick_method": &"_table_game_host_needs_auto_tick",
		"automatic_pending_recovery": true,
		"surface_intent_key": "roulette_intent",
		"surface_intent_index_key": "roulette_intent_index",
		"retry_surface_actions": ["table_game_retry_pending", "roulette_retry_pending"],
		"cancel_surface_actions": ["table_game_cancel_pending", "roulette_cancel_pending"],
		"proposal_requires_apply_key": "table_game_proposal_requires_apply",
		"authoritative_result_marker": "table_game_authoritative",
		"place_bet_action": "",
		"host_pointer_intent": false,
		# Resolving variants restart on the isolated transaction path.
		"in_place_session_intents": [
			"roulette_chip", "roulette_bet", "roulette_patron_focus", "roulette_patron_bet",
			"roulette_clear", "roulette_remove", "roulette_undo", "roulette_rebet",
			"roulette_double", "roulette_max_bet", "roulette_spin", NUDGE_ACTION, PRESS, RELEASE, CANCEL,
			"roulette_read_wheel", "roulette_past_post",
		],
		"in_place_session_intent_method": &"surface_action_command",
		"in_place_session_surface_patch_method": &"_roulette_in_place_session_surface_patch",
	}


func surface_action_uses_lightweight_ui_state(_surface_action: String) -> bool:
	return true


func surface_pointer_uses_lightweight_ui_state(_action: String) -> bool:
	return true


# Forward press/release through the same sealed session path as chip input.
# Pointer movement while charging never creates a table transaction.
func surface_pointer_command(action: String, _index: int, phase: String, _point: Vector2, _ui: Dictionary, _run: RunState, _env: Dictionary) -> Dictionary:
	if action != NUDGE_ACTION or phase not in ["begin", "end", "cancel"]:
		return {"handled": false}
	return {"roulette_intent": PRESS if phase == "begin" else RELEASE if phase == "end" else CANCEL}


func surface_action_ui_state_keys() -> Array:
	return TABLE_GAME_HOST_TRANSIENT_UI_KEYS


func checkpoint_surface_ui_state_for_save_requires_ui_state() -> bool:
	return false


func enter(run_state: RunState, environment: Dictionary) -> Dictionary:
	var result: Dictionary = super.enter(run_state, environment)
	var table := _table_state_preview(run_state, environment)
	playback = WheelPlayback.new()
	charge_spin_id = ""
	charge_age = -1
	# A paid result is history. An unsettled launch still owns its stakes.
	var last := _last_result_source(table)
	completed_presentation_spin_id = "" if _in_flight(last) else str(last.get("spin_id", ""))
	if bool(table.get("table_barred", false)):
		result["message"] = str(table.get("barred_reason", "The croupier refuses more roulette action at this wheel."))
		return result
	var rules: Dictionary = _table_rules(table)
	result["message"] = "%s palms the dolly beside the %s wheel. Inside minimum $%d; outside minimum $%d." % [
		str(table.get("dealer_name", "The croupier")),
		"double-zero" if int(rules.get("zero_count", 2)) == 2 else "single-zero",
		int(rules.get("inside_min_total", 1)),
		int(rules.get("outside_min_each", 1)),
	]
	return result


func generate_environment_state(_run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	var security: Dictionary = environment.get("security_profile", {}) if typeof(environment.get("security_profile", {})) == TYPE_DICTIONARY else {}
	var strictness := str(security.get("strictness", "low"))
	var catch_base := 12
	match strictness:
		"boss":
			catch_base = 28
		"high":
			catch_base = 22
		"private", "uneven":
			catch_base = 17
		_:
			catch_base = 11
	var variant := "american_double_zero"
	var names := ["Neon Wheel", "Velvet Zero", "Copper Rotor", "Midnight 00", "Cyan Dolly"]
	var table_max := maxi(50, _roulette_room_ceiling(environment, 100))
	var table_min := maxi(1, GameModule.stake_floor_for_game(environment, get_id(), 1))
	var chip_denominations: Array = []
	for chip_value in [1, 5, 10, 25, 50, 100, 250, 500]:
		if int(chip_value) >= table_min and int(chip_value) <= table_max:
			chip_denominations.append(int(chip_value))
	if table_max >= 100 and not chip_denominations.has(50):
		chip_denominations.push_front(50)
	if not chip_denominations.has(table_min):
		chip_denominations.push_front(table_min)
	if chip_denominations.is_empty():
		chip_denominations.append(table_min)
	return {
		"schema": "roulette_table_state",
		"version": 2,
		"normalized_version": 2,
		"table_name": str(rng.pick(names, names[0])),
		"dealer_name": str(rng.pick(["Vega", "Mara", "Rook", "June", "Sal"], "Vega")),
		"variant": variant,
		"wheel_sequence": AMERICAN_SEQUENCE.duplicate(true),
		"red_numbers": RED_NUMBERS.duplicate(true),
		"black_numbers": BLACK_NUMBERS.duplicate(true),
		"rules": {
			"zero_count": 2,
			"la_partage": false,
			"en_prison": false,
			"call_bets_enabled": false,
			"late_bets_allowed": false,
			"inside_min_total": table_min,
			"outside_min_each": table_min,
			"table_max": table_max,
		},
		"physics_profile": _standard_physics_profile(rng),
		"wheel_bias": _generate_wheel_bias(rng),
		"dealer_profile": _generate_dealer_profile(rng, catch_base),
		"patrons": _generate_table_patrons(rng, int(environment.get("depth", 0))),
		"chip_denominations": chip_denominations,
		"table_layout": "immersive_roulette",
		"spin_count": 0,
		"last_results": [],
		"last_result": {},
		"bias_read": {},
		"bias_exploit_wins": 0,
		"dealer_catch_base": catch_base,
		"table_barred": false,
		"barred_reason": "",
		"table_round_timer_started_msec": 0,
	}


func environment_state_generated(run_state: RunState, environment: Dictionary, generated_state: Dictionary) -> void:
	_apply_grand_casino_dealer_assignment(generated_state, run_state, environment)


func surface_realtime_patch_preserves_host_state() -> bool:
	# Sealed actions refresh all surface state.
	return true


func surface_realtime_uses_lightweight_ui_state() -> bool:
	return true


func surface_realtime_ui_state_keys() -> Array:
	return ROULETTE_REALTIME_UI_KEYS


func _roulette_room_ceiling(environment: Dictionary, fallback_ceiling: int) -> int:
	return maxi(0, GameModule.stake_ceiling_for_game(environment, get_id(), fallback_ceiling))


func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var table := _table_state_preview(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	var bets: Array = _bet_array(session.get("roulette_bets", []))
	var bet_targets := _roulette_bet_targets(table)
	var rebet_layout := _roulette_rebet_layout(session, table)
	var selected_chip := int(session.get("selected_chip", _chip_denominations(table)[0]))
	var chip_denoms := _chip_denominations(table)
	var total_wager := _total_wager(bets)
	var inside_total := _wager_total_for_family(bets, "inside")
	var outside_total := _wager_total_for_family(bets, "outside")
	var wager_currency := GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	var last_result_source := _visible_flight(table, session)
	var last_result := _surface_last_result(last_result_source)
	var now_msec := _surface_time_msec_for_result(ui_state, last_result_source)
	var phase_status := _roulette_phase_status_for_result(last_result_source, now_msec)
	var spin_elapsed_msec := int(phase_status.get("elapsed_msec", -1))
	var spin_active := bool(phase_status.get("spin_active", false))
	var nudge := _nudge_view(last_result_source, now_msec)
	var payout_active := bool(phase_status.get("payout_active", false))
	var result_reveal_active := bool(phase_status.get("result_reveal_active", false))
	var roulette_wheel_locked := bool(phase_status.get("motion_active", false))
	var result_settled_for_display := _roulette_result_settled_for_surface(last_result_source, phase_status)
	var past_post_window := _past_post_window_status(table, session, last_result, now_msec, run_state)
	var past_post_challenge := _normalized_past_post_challenge(session.get("past_post_challenge", {}))
	var past_post_available := bool(past_post_window.get("available", false))
	var wheel_read_challenge := _normalized_wheel_read_challenge(session.get("wheel_read_challenge", {}))
	var wheel_read_active := not wheel_read_challenge.is_empty() and str(wheel_read_challenge.get("skill_grade", "")).is_empty()
	var roulette_motion_active := roulette_wheel_locked or past_post_available or wheel_read_active
	var rules := _table_rules(table)
	var barred := bool(table.get("table_barred", false))
	var visible_last_results := _roulette_visible_last_results(table, last_result_source, result_settled_for_display)
	var recent_numbers := _roulette_recent_numbers_from_history(visible_last_results)
	var visible_bankroll := _roulette_visible_bankroll(run_state, environment, last_result_source, result_settled_for_display)
	var surface_patrons := _patron_view(table, last_result, now_msec, ui_state, nudge)
	var ritual_phase := _roulette_ritual_phase(phase_status, barred)
	var ritual_projection := _roulette_ritual_projection(
		ritual_phase,
		bets,
		last_result_source,
		phase_status,
		visible_bankroll,
		surface_patrons,
		run_state.suspicion_level() if run_state != null else 0
	)
	var timer_active := not barred and not roulette_wheel_locked
	var round_timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next spin", ROULETTE_ROUND_DELAY_MSEC) if timer_active else {}
	var table_notice := _table_notice(table, session, last_result, spin_active, payout_active or result_reveal_active or not result_settled_for_display, round_timer)
	if past_post_available:
		table_notice = "The payout lock is open. A late chip could still slide."
	elif wheel_read_active:
		table_notice = "Track the cyan tick and lock it over the timing marker."
	if barred:
		table_notice = str(table.get("barred_reason", "The roulette wheel is closed to you."))
	var patron_layout := _roulette_patron_layout(surface_patrons)
	var past_post_item_modifiers := skill_item_modifier_badges(run_state, PAST_POST_ITEM_EFFECT_KEYS)
	var wheel_read_item_modifiers := skill_item_modifier_badges(run_state, WHEEL_READ_ITEM_EFFECT_KEYS)
	var authority_ledger: Dictionary = table.get("_blackjack_action_authority", {}) if typeof(table.get("_blackjack_action_authority", {})) == TYPE_DICTIONARY else {}
	var pending_delivery: Dictionary = authority_ledger.get("pending_delivery", {}) if typeof(authority_ledger.get("pending_delivery", {})) == TYPE_DICTIONARY else {}
	var spec := GameModule.surface_spec({
		"surface_renderer": "roulette",
		"surface_renderer_opaque": true,
		"surface_life": "immersive_table",
		"surface_cast": "dealer_table",
		"surface_controls_native": true,
		"surface_stake_controls_required": true,
		"surface_embeds_outcomes": true,
		"surface_suppresses_game_result_burst": true,
		"surface_animates_idle": true,
		"surface_dynamic_overlay_channels": [ROULETTE_SPIN_CHANNEL, ROULETTE_PAYOUT_CHANNEL],
		"surface_realtime_state_refresh": roulette_motion_active,
		"surface_time_msec": now_msec,
		"surface_table_clock": true,
		"surface_state_labels": [
			{"label": "Wager", "value": PlayerTextScript.format_currency_amount(wager_currency, total_wager)},
			{"label": "Wheel", "value": "00" if int(rules.get("zero_count", 2)) == 2 else "0"},
		],
		"surface_animation_channels": _table_animation_channels(last_result, spin_active, payout_active),
		"surface_action_blocks": _surface_action_blocks(roulette_wheel_locked, bool(nudge.get("available", false))),
		"nudge": nudge,
		"nudge_open": _nudge_open(last_result_source, now_msec),
		"phase": "barred" if barred else "spinning" if spin_active else "payout" if payout_active or result_reveal_active else "betting",
		"wager_currency": wager_currency,
		"ritual_contract": "game_ritual/1",
		"ritual_id": "roulette.table.v1",
		"ritual_phase": ritual_phase,
		"ritual_phase_sequence": ROULETTE_RITUAL_PHASES.duplicate(),
		"ritual_projection": ritual_projection,
		"available_funds": int(ritual_projection.get("available_funds", 0)),
		"total_new_stake": int(ritual_projection.get("total_new_stake", 0)),
		"at_risk_stake": int(ritual_projection.get("at_risk_stake", 0)),
		"per_bet_resolutions": _dictionary_array(ritual_projection.get("per_bet_resolutions", [])),
		"ritual_actors": _dictionary_array(ritual_projection.get("actors", [])),
		"ritual_scene_objects": _dictionary_array(ritual_projection.get("scene_objects", [])),
		"ritual_energy": _copy_dict(ritual_projection.get("energy", {})),
		"table_barred": barred,
		"barred_reason": str(table.get("barred_reason", "")),
		"table_name": str(table.get("table_name", "Roulette")),
		"dealer_name": str(table.get("dealer_name", "Croupier")),
		"dealer_profile": _copy_dict(table.get("dealer_profile", {})),
		"patrons": surface_patrons,
		"patron_layout": patron_layout,
		"focused_patron_index": _focused_patron_index(session, surface_patrons),
		"patron_wager_action": "roulette_patron_bet",
		"patron_wager_quotes": _patron_wager_quotes(session, table, run_state, environment) if not barred and not roulette_motion_active and result_settled_for_display else {},
		"snitch_pressure": _patron_snitch_pressure(surface_patrons),
		"suspicion_level": run_state.suspicion_level() if run_state != null else 0,
		"dealer_attention_pressure": 12 if spin_active else 8 if payout_active else 0,
		"rules": rules,
		"variant": str(table.get("variant", "american_double_zero")),
		"wheel_sequence": _string_array(table.get("wheel_sequence", [])),
		"red_numbers": _string_array(table.get("red_numbers", RED_NUMBERS)),
		"black_numbers": _string_array(table.get("black_numbers", BLACK_NUMBERS)),
		"physics_profile": _copy_dict(_dict_ref(last_result_source.get("physics", {})).get("profile", table.get("physics_profile", {}))),
		"physics_profile_summary": _physics_summary(table),
		"bet_targets": bet_targets,
		"roulette_bets": bets,
		"roulette_focused_stack_id": str(session.get("roulette_focused_stack_id", "")),
		"roulette_rebet": rebet_layout,
		"selected_chip": selected_chip,
		"selected_stake": selected_chip,
		"chip_denominations": chip_denoms,
		"chip_stack": TableVisualsScript.chip_stack_for_stake(total_wager, chip_denoms),
		"total_wager_cost": total_wager,
		"inside_wager_total": inside_total,
		"outside_wager_total": outside_total,
		"can_spin": not barred and not roulette_wheel_locked,
		"can_undo": not barred and not roulette_wheel_locked and not (_copy_array(session.get("roulette_undo_stack", [])).is_empty()),
		"can_clear": not barred and not roulette_wheel_locked and not bets.is_empty(),
		"can_remove": not barred and not roulette_wheel_locked and not bets.is_empty(),
		"can_rebet": not barred and not roulette_wheel_locked and not rebet_layout.is_empty(),
		"bankroll": visible_bankroll,
		"last_result": last_result,
		"last_results": visible_last_results,
		"recent_numbers": recent_numbers,
		"roulette_recent_numbers": recent_numbers,
		"past_post_available": past_post_available,
		"past_post_window": past_post_window,
		"past_post_challenge": past_post_challenge,
		"past_post_item_modifiers": past_post_item_modifiers,
		"wheel_read_challenge": wheel_read_challenge,
		"wheel_read_meter": _wheel_read_meter(wheel_read_challenge, session),
		"wheel_read_active": wheel_read_active,
		"wheel_read_heat_preview": _read_wheel_heat(table, run_state),
		"wheel_read_item_modifiers": wheel_read_item_modifiers,
		"bias_read": _copy_dict(table.get("bias_read", {})),
		"result_reveal_active": result_reveal_active,
		"roulette_result_settled": result_settled_for_display,
		"money_presentation_pending": not result_settled_for_display,
		"roulette_motion_active": roulette_motion_active,
		"result_message": str(last_result.get("summary", "")) if result_settled_for_display else "",
		"surface_back_rect": {"x": 801, "y": 3, "w": 88, "h": 33},
		"table_notice": table_notice,
		"table_round_timer": round_timer,
		"spin_trajectory": _dictionary_array(last_result_source.get("trajectory", [])),
		"spin_contacts": _contact_times(last_result_source),
		"spin_duration_msec": _spin_duration(last_result_source),
		"spin_lock": float(last_result_source.get("physics", {}).get("lock_fraction", Dynamics.LOCK_FRACTION)),
		"spin_elapsed_msec": spin_elapsed_msec,
		"native_selected_surface_actions": _selected_surface_actions(session),
		"surface_action_bindings": _roulette_bindings(spin_active, past_post_available),
		"surface_audio": GameModule.surface_audio_spec({
			"profile_id": "roulette_table",
			"selection_seed": run_state.seed_value if run_state != null else 1,
			"action_cues": {
				"roulette_chip": "roulette_chip_select",
				"roulette_patron_focus": "roulette_chip_select",
				"roulette_clear": "clear",
				"roulette_remove": "roulette_chip_lift",
				"roulette_undo": "roulette_chip_lift",
				"roulette_rebet": "roulette_chip_stack",
				"roulette_double": "roulette_chip_stack",
				"roulette_max_bet": "roulette_chip_stack",
				"roulette_spin": "roulette_spin",
				"roulette_read_wheel": "roulette_read_wheel",
				"roulette_past_post": "roulette_chip_place",
				"surface_stake_up": "roulette_chip_select",
				"surface_stake_down": "roulette_chip_lift",
				"surface_stake_max": "roulette_chip_stack",
			},
			"state_sync": {
				"method": "roulette_table_state",
				"audible_with_reduce_motion": true,
				"spin_animation_channel": ROULETTE_SPIN_CHANNEL,
				"payout_animation_channel": ROULETTE_PAYOUT_CHANNEL,
			},
		}),
	})
	if not pending_delivery.is_empty():
		spec["table_game_host_pending_delivery"] = pending_delivery.duplicate(true)
		spec["table_game_host_retry_available"] = true
		spec["table_game_host_cancel_available"] = true
		spec["table_notice"] = "A sealed action is waiting. Retry it or cancel back to the prior table ceremony."
		spec["can_spin"] = false
		spec["can_clear"] = false
		spec["can_undo"] = false
		spec["can_rebet"] = false
		spec["surface_action_bindings"] = {
			"legal": {"action": "table_game_retry_pending", "index": 0},
			"cheat": {"action": "table_game_cancel_pending", "index": 0},
			"surface_stake_down": {"action": "table_game_cancel_pending", "index": 0},
			"surface_stake_up": {"action": "table_game_retry_pending", "index": 0},
			"surface_stake_max": {"action": "table_game_retry_pending", "index": 0},
		}
	return spec


func _roulette_bindings(spin_active: bool, past_post_available: bool) -> Dictionary:
	var cheat_binding_action := NUDGE_ACTION if spin_active else "roulette_past_post" if past_post_available else "roulette_read_wheel"
	return {
		"legal": {"action": "roulette_spin", "index": 0},
		"cheat": {"action": cheat_binding_action, "index": 0},
		"surface_stake_down": {"action": "roulette_remove", "index": -1},
		"surface_stake_up": {"action": "roulette_chip", "index": 0},
		"surface_stake_max": {"action": "roulette_max_bet", "index": 0},
	}


func surface_realtime_state_patch(run_state: RunState, environment: Dictionary, ui_state: Dictionary, current_surface_state: Dictionary = {}) -> Dictionary:
	var table := _peek_table_state(environment)
	if table.is_empty():
		return {}
	var session := _realtime_session_view(table, ui_state, current_surface_state)
	var bets: Array = _bet_array(session.get("roulette_bets", current_surface_state.get("roulette_bets", [])))
	var last_result_source := _visible_flight(table, session)
	var last_result := _surface_last_result(last_result_source)
	var now_msec := _surface_time_msec_for_result(ui_state, last_result_source)
	var phase_status := _roulette_phase_status_for_result(last_result_source, now_msec)
	var spin_active := bool(phase_status.get("spin_active", false))
	var nudge := _nudge_view(last_result_source, now_msec)
	var payout_active := bool(phase_status.get("payout_active", false))
	var result_reveal_active := bool(phase_status.get("result_reveal_active", false))
	var roulette_wheel_locked := bool(phase_status.get("motion_active", false))
	var result_settled_for_display := _roulette_result_settled_for_surface(last_result_source, phase_status)
	var past_post_window := _past_post_window_status(table, session, last_result, now_msec, run_state)
	var past_post_available := bool(past_post_window.get("available", false))
	var wheel_read_challenge := _normalized_wheel_read_challenge(session.get("wheel_read_challenge", current_surface_state.get("wheel_read_challenge", {})))
	var wheel_read_active := not wheel_read_challenge.is_empty() and str(wheel_read_challenge.get("skill_grade", "")).is_empty()
	var roulette_motion_active := roulette_wheel_locked or past_post_available or wheel_read_active
	var barred := bool(table.get("table_barred", false))
	var ritual_phase := _roulette_ritual_phase(phase_status, barred)
	var visible_last_results := _roulette_visible_last_results(table, last_result_source, result_settled_for_display)
	var recent_numbers := _roulette_recent_numbers_from_history(visible_last_results)
	var timer_active := not barred and not roulette_wheel_locked
	var round_timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next spin", ROULETTE_ROUND_DELAY_MSEC) if timer_active else {}
	var table_notice := _table_notice(table, session, last_result, spin_active, payout_active or result_reveal_active or not result_settled_for_display, round_timer)
	if past_post_available:
		table_notice = "The payout lock is open. A late chip could still slide."
	elif wheel_read_active:
		table_notice = "Track the cyan tick and lock it over the timing marker."
	if barred:
		table_notice = str(table.get("barred_reason", "The roulette wheel is closed to you."))
	var patch := {
		"surface_realtime_state_refresh": roulette_motion_active,
		"surface_time_msec": now_msec,
		"surface_animation_channels": _table_animation_channels(last_result, spin_active, payout_active),
		"surface_action_blocks": _surface_action_blocks(roulette_wheel_locked, bool(nudge.get("available", false))),
		"nudge": nudge,
		"nudge_open": _nudge_open(last_result_source, now_msec),
		"phase": "barred" if barred else "spinning" if spin_active else "payout" if payout_active or result_reveal_active else "betting",
		"ritual_phase": ritual_phase,
		"patrons": _patron_view(table, last_result, now_msec, ui_state, nudge),
		"patron_wager_quotes": _patron_wager_quotes(session, table, run_state, environment) if not barred and not roulette_motion_active and result_settled_for_display else {},
		"dealer_attention_pressure": 12 if spin_active else 8 if payout_active else 0,
		"can_spin": not barred and not roulette_wheel_locked,
		"can_undo": not barred and not roulette_wheel_locked and not (_copy_array(session.get("roulette_undo_stack", [])).is_empty()),
		"can_clear": not barred and not roulette_wheel_locked and not bets.is_empty(),
		"can_remove": not barred and not roulette_wheel_locked and not bets.is_empty(),
		"can_rebet": not barred and not roulette_wheel_locked and not _roulette_rebet_layout(session, table).is_empty(),
		"bankroll": _roulette_visible_bankroll(run_state, environment, last_result_source, result_settled_for_display),
		"last_result": last_result,
		"last_results": visible_last_results,
		"recent_numbers": recent_numbers,
		"roulette_recent_numbers": recent_numbers,
		"past_post_available": past_post_available,
		"past_post_window": past_post_window,
		"wheel_read_challenge": wheel_read_challenge,
		"wheel_read_meter": _wheel_read_meter(wheel_read_challenge, session),
		"wheel_read_active": wheel_read_active,
		"result_reveal_active": result_reveal_active,
		"roulette_result_settled": result_settled_for_display,
		"money_presentation_pending": not result_settled_for_display,
		"roulette_motion_active": roulette_motion_active,
		"result_message": str(last_result.get("summary", "")) if result_settled_for_display else "",
		"table_notice": table_notice,
		"table_round_timer": round_timer,
		"spin_elapsed_msec": int(phase_status.get("elapsed_msec", -1)),
		"native_selected_surface_actions": _selected_surface_actions(session),
	}
	# The same shortcut follows the ticket through landing, late chip and
	# betting. An interrupted delivery keeps its retry/cancel controls.
	if not current_surface_state.get("table_game_host_retry_available", false) and (
			spin_active != (current_surface_state.get("phase") == "spinning")
			or past_post_available != bool(current_surface_state.get("past_post_available", false))):
		patch["surface_action_bindings"] = _roulette_bindings(spin_active, past_post_available)
	return patch


func _realtime_session_view(table: Dictionary, ui_state: Dictionary, current_surface_state: Dictionary) -> Dictionary:
	# Refresh realtime only after the session is installed.
	var host_ledger: Dictionary = table.get("_blackjack_action_authority", {}) if typeof(table.get("_blackjack_action_authority", {})) == TYPE_DICTIONARY else {}
	var stored_value: Variant = host_ledger.get("session", {}) if bool(host_ledger.get("initialized", false)) else current_surface_state
	var session: Dictionary = (stored_value as Dictionary).duplicate(false) if typeof(stored_value) == TYPE_DICTIONARY else current_surface_state.duplicate(false)
	for key in ROULETTE_REALTIME_UI_KEYS:
		if ui_state.has(key):
			session[key] = ui_state[key]
	return session


func prepare_surface_render_state(state: Dictionary) -> void:
	playback.prepare(state)


func draw_surface(surface, surface_state: Dictionary, _render_context: Dictionary = {}) -> bool:
	if str(surface_state.get("surface_renderer", "")) != "roulette":
		return false
	surface.surface_begin_design_space(surface.surface_board_size())
	var motion := _roulette_wheel_motion(surface, surface_state)
	var progress := float(motion.progress)
	var spinning: bool = surface_state.get("phase") == "spinning" or surface.surface_animation_active(ROULETTE_SPIN_CHANNEL)
	var reduced := bool(surface_state.get("reduce_motion", false))
	var duration := int(surface_state.get("spin_duration_msec", Dynamics.SPIN_MSEC))
	var zoom := playback.focus(progress if spinning else 1.0, _surface_clock(surface), reduced)
	if spinning and reduced:
		progress = clampf(float(surface_state.get("spin_elapsed_msec", 0)) / duration, 0.0, 1.0)
	if not spinning:
		playback.previous_pose = motion
	_draw_roulette_room(surface, surface_state)
	_draw_roulette_table(surface, surface_state)
	_draw_round_timer(surface, surface_state)
	# Stow only the controls the bowl passes over. Bring them back locked
	# before the payout so that the late-chip target never moves.
	var stowed := smoothstep(0.0, 0.28, zoom)
	if stowed < 1.0:
		_draw_chip_rack(surface, surface_state, not spinning)
		if spinning and progress * duration >= Dynamics.DROP_MSEC:
			Salon.key(surface, LATE_CHIP_RECT, "LATE CHIP", Salon.ROSE, false, false, false)
		if stowed > 0.0:
			Salon.rail_finish(surface, 430, stowed)
	_draw_roulette_wheel(surface, surface_state, motion, zoom)
	_draw_table_patrons(surface, surface_state)
	_draw_croupier_station(surface, surface_state)
	_draw_recent_numbers(surface, surface_state)
	_draw_betting_layout(surface, surface_state)
	_draw_bet_chips(surface, surface_state)
	if spinning:
		var locked := _array_ref(_dict_ref(surface_state.get("last_result", {})).get("bets", []))
		var amount := _roulette_surface_amount(surface_state, _total_wager(locked))
		Salon.spin_rail(surface, progress, TABLE_NOTICE_RECT, amount, locked.size(), surface_state)
		surface.surface_label_centered("NO MORE BETS", BET_INFORMATION_RECT, 10, Salon.GOLD)
	else:
		_draw_table_notice(surface, surface_state)
		_draw_table_actions(surface, surface_state)
		_draw_spin_result(surface, surface_state)
		_draw_rule_hover_overlay(surface, surface_state)
		_draw_payout_animation(surface, surface_state)
	return true


func surface_motion_signature(surface, surface_state: Dictionary) -> Dictionary:
	var motion := _roulette_wheel_motion(surface, surface_state)
	return {
		"wheel_angle_mdeg": int(round(float(motion.get("wheel_angle", 0.0)) * 1000.0)),
		"ball_angle_mdeg": int(round(float(motion.get("ball_angle", 0.0)) * 1000.0)),
		"ball_radius_mm": roundi(float(motion.ball_radius) * 1000.0),
		"height_mm": roundi(float(motion.height_m) * 1000.0),
	}


func _spin_duration(last: Dictionary) -> int:
	return maxi(SPIN_ANIMATION_DURATION_MSEC, int(last.get("duration_msec", 0)))


func _in_flight(last: Dictionary) -> bool:
	return bool(last.get("landing_pending", false))


func wager_activity_incomplete(_run_state: RunState, environment: Dictionary, _ui_state: Dictionary = {}) -> bool:
	return _in_flight(_last_result_source(_peek_table_state(environment)))


func _nudge_open(last: Dictionary, now: int) -> bool:
	var age := now - int(last.get("resolved_at_msec", 0))
	return _in_flight(last) and not last.get("nudged", false) and age >= Dynamics.DROP_MSEC and age < int(last.get("nudge_until_msec", 0))


func _landing_due(last: Dictionary, now: int, session: Dictionary) -> bool:
	var age := now - int(last.resolved_at_msec)
	var duration := int(session.get("landing_duration_msec", _spin_duration(last)))
	return age < 0 or age >= duration - SETTLE_LEAD_MSEC


func _landing_command(session: Dictionary, last: Dictionary) -> Dictionary:
	var nudged := session.has("landing_tap_msec")
	session["landing_spin_id"] = last.spin_id
	return GameModule.surface_command({
		"handled": true, "ui_state": session, "direct_resolve": true,
		"action_id": NUDGE_ACTION if nudged else SETTLE_ACTION,
		"action_kind": "cheat" if nudged else "legal",
		"skip_stake_validation": true, "set_stake": 0,
		"message": "You tap the bowl." if nudged else "The ball runs free.",
	})


func surface_uses_auto_tick() -> bool:
	return true


func surface_needs_auto_tick(ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> bool:
	# Stored state is already normalized by every mutation path.
	var table := _peek_table_state(environment)
	if table.is_empty() or bool(table.get("table_barred", false)):
		return false
	var last_result: Dictionary = _last_result_source(table)
	var now_msec := _surface_time_msec_for_result(ui_state, last_result)
	if _in_flight(last_result):
		return _landing_due(last_result, now_msec, ui_state)
	var timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next spin", ROULETTE_ROUND_DELAY_MSEC)
	if _roulette_motion_active(table, now_msec) and not bool(timer.get("due", false)):
		return false
	if bool(timer.get("active", false)):
		return bool(timer.get("due", false))
	return not last_result.is_empty()


func _table_game_host_needs_auto_tick(surface_time_msec: int, _run_state: RunState, environment: Dictionary) -> bool:
	var states_value: Variant = environment.get("game_states")
	if typeof(states_value) != TYPE_DICTIONARY:
		return false
	var table_value: Variant = (states_value as Dictionary).get("roulette")
	if typeof(table_value) != TYPE_DICTIONARY:
		return false
	var table: Dictionary = table_value
	if table.is_empty() or bool(table.get("table_barred")):
		return false
	var last_result_value: Variant = table.get("last_result")
	if typeof(last_result_value) != TYPE_DICTIONARY or (last_result_value as Dictionary).is_empty():
		return false
	if _in_flight(last_result_value):
		var ledger := _dict_ref(table.get("_blackjack_action_authority", {}))
		return _landing_due(last_result_value, surface_time_msec, _dict_ref(ledger.get("session", {})))
	var elapsed_msec := surface_time_msec - int((last_result_value as Dictionary).get("resolved_at_msec", 0))
	var reveal_end_msec := _spin_duration(last_result_value) + PAYOUT_ANIMATION_DURATION_MSEC + ROULETTE_RESULT_REVEAL_MSEC
	var timer_started_msec := int(table.get("table_round_timer_started_msec", 0))
	if timer_started_msec > surface_time_msec:
		return true
	var timer_due := timer_started_msec != 0 and maxi(0, surface_time_msec - timer_started_msec) >= ROULETTE_ROUND_DELAY_MSEC
	if elapsed_msec >= 0 and elapsed_msec < reveal_end_msec and not timer_due:
		return false
	if timer_started_msec != 0:
		return timer_due
	return true


func surface_auto_action_command(ui_state: Dictionary, run_state: RunState, environment: Dictionary, _surface_status: Dictionary = {}) -> Dictionary:
	var table := _table_state_preview(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	var flight := _last_result_source(table)
	var now_msec := _surface_time_msec_for_result(ui_state, flight)
	if _in_flight(flight):
		return _landing_command(session, flight) if _landing_due(flight, now_msec, session) else {"handled": false}
	var timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next spin", ROULETTE_ROUND_DELAY_MSEC)
	if int(table.get("table_round_timer_started_msec", 0)) > now_msec:
		GameModule.reset_table_round_timer(table, now_msec)
		_update_environment_table(environment, table)
		return {"handled": false}
	if _roulette_motion_active(table, now_msec) and not bool(timer.get("due", false)):
		return {"handled": false}
	if bool(table.get("table_barred", false)):
		return {"handled": false}
	if not bool(timer.get("active", false)):
		var last_result: Dictionary = _last_result_source(table)
		if last_result.is_empty():
			return {"handled": false}
		timer = GameModule.table_round_timer_status(table, now_msec, "Next spin", ROULETTE_ROUND_DELAY_MSEC)
		_update_environment_table(environment, table)
		return {"handled": false}
	if not bool(timer.get("due", false)):
		return {"handled": false}
	var bets := _bet_array(session.get("roulette_bets", []))
	session["roulette_live"] = true
	session["roulette_sit_out"] = bets.is_empty()
	GameModule.reset_table_round_timer(table)
	_update_environment_table(environment, table)
	# Validate before the host publishes a delivery, as the manual Spin command already does.
	if not bets.is_empty():
		var validation := _validate_roulette_bets(bets, table, run_state, environment)
		if not bool(validation.get("ok", false)):
			return _message_command(session, str(validation.get("message", "Those roulette bets cannot be placed.")))
	return GameModule.surface_command({
		"handled": true,
		"ui_state": session,
		"action_id": "spin_roulette",
		"action_kind": "legal",
		"direct_resolve": true,
		"skip_stake_validation": true,
		"preserve_surface_ui_state": false,
		"message": "The croupier spins; you sit this one out." if bool(session.get("roulette_sit_out", false)) else "The croupier spins the working layout.",
	})


func surface_action_command(surface_action: String, index: int, confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var table := _table_state_preview(run_state, environment)
	var next_state := _normalized_session(run_state, environment, ui_state, table)
	if bool(table.get("table_barred", false)):
		return _message_command(next_state, str(table.get("barred_reason", "The croupier closes the roulette table to you.")))
	var flight := _last_result_source(table)
	if surface_action in [PRESS, RELEASE, CANCEL, NUDGE_ACTION]:
		return _charge_command(surface_action, table, next_state, GameModule.deterministic_time_msec(run_state, next_state))
	if _in_flight(flight):
		return _message_command(next_state, "Your chips are locked until the ball settles.")
	if surface_action == "roulette_past_post":
		return _past_post_command(index, next_state, table, run_state, environment, confirm_requested)
	if _surface_locked(table, next_state):
		return _message_command(next_state, "No more bets while the wheel is moving.")
	match surface_action:
		"roulette_chip":
			return _select_chip_command(index, next_state, table)
		"roulette_bet":
			return _place_bet_command(index, next_state, table, run_state, environment)
		"roulette_patron_focus":
			return _patron_focus_command(index, next_state, table)
		"roulette_patron_bet":
			return _patron_bet_command(index, next_state, table, run_state, environment)
		"roulette_clear":
			return _clear_bets_command(next_state)
		"roulette_remove":
			return _remove_bet_chip_command(index, next_state, table)
		"roulette_undo":
			return _undo_bets_command(next_state)
		"roulette_rebet":
			return _rebet_command(next_state, table, run_state, environment)
		"roulette_double":
			return _double_bets_command(next_state, table, run_state, environment)
		"roulette_max_bet":
			return _max_bet_command(next_state, table, run_state, environment)
		"roulette_spin":
			return _spin_command(next_state, table, run_state, environment, confirm_requested)
		"roulette_read_wheel":
			return _read_wheel_command(index, next_state, table, run_state, environment, confirm_requested)
	return {"handled": false}


func _roulette_in_place_session_surface_patch(session: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var table := _peek_table_state(environment)
	if table.is_empty():
		return {}
	var last_result_source := _last_result_source(table)
	var last_result := _surface_last_result(last_result_source)
	var now_msec := _surface_time_msec_for_result(session, last_result_source)
	var phase_status := _roulette_phase_status_for_result(last_result_source, now_msec)
	var result_settled_for_display := _roulette_result_settled_for_surface(last_result_source, phase_status)
	var past_post_available := bool(_past_post_window_status(table, session, last_result, now_msec, run_state).get("available", false))
	var wheel_read_challenge := _normalized_wheel_read_challenge(session.get("wheel_read_challenge", {}))
	var wheel_read_active := not wheel_read_challenge.is_empty() and str(wheel_read_challenge.get("skill_grade", "")).is_empty()
	var roulette_motion_active := bool(phase_status.get("motion_active", false)) or past_post_available or wheel_read_active
	var bets := _bet_array(session.get("roulette_bets", []))
	var denominations := _chip_denominations(table)
	var selected_chip := int(session.get("selected_chip", denominations[0]))
	var total_wager := _total_wager(bets)
	var barred := bool(table.get("table_barred", false))
	var visible_bankroll := _roulette_visible_bankroll(run_state, environment, _last_result_source(table), true)
	var wager_currency := GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	return {
		"roulette_bets": bets,
		"roulette_focused_stack_id": str(session.get("roulette_focused_stack_id", "")),
		"selected_chip": selected_chip,
		"selected_stake": selected_chip,
		"chip_stack": TableVisualsScript.chip_stack_for_stake(total_wager, denominations),
		"total_wager_cost": total_wager,
		"inside_wager_total": _wager_total_for_family(bets, "inside"),
		"outside_wager_total": _wager_total_for_family(bets, "outside"),
		"surface_state_labels": [
			{"label": "Wager", "value": PlayerTextScript.format_currency_amount(wager_currency, total_wager)},
			{"label": "Wheel", "value": "00" if int(_table_rules(table).get("zero_count", 2)) == 2 else "0"},
		],
		"can_spin": not barred,
		"can_undo": not barred and not _copy_array(session.get("roulette_undo_stack", [])).is_empty(),
		"can_clear": not barred and not bets.is_empty(),
		"can_remove": not barred and not bets.is_empty(),
		"can_rebet": not barred and not _roulette_rebet_layout(session, table).is_empty(),
		"focused_patron_index": _focused_patron_index(session, _dictionary_array(table.get("patrons", []))),
		"patron_wager_quotes": _patron_wager_quotes(session, table, run_state, environment) if not barred and not roulette_motion_active and result_settled_for_display else {},
		"wheel_read_challenge": _normalized_wheel_read_challenge(session.get("wheel_read_challenge", {})),
		"past_post_challenge": _normalized_past_post_challenge(session.get("past_post_challenge", {})),
		"native_selected_surface_actions": _selected_surface_actions(session),
		"available_funds": maxi(0, visible_bankroll - total_wager),
		"total_new_stake": total_wager,
	}


func resolve(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	return resolve_with_context(action_id, stake, run_state, environment, rng, {})


func resolve_with_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	return _table_game_compatibility_simulation(action_id, stake, run_state, environment, rng, ui_state)


func _table_game_compatibility_simulation(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary) -> Dictionary:
	if run_state == null or rng == null:
		return _empty_result(action_id, stake, environment, "Roulette simulation requires serialized run and RNG inputs.")
	var simulation_environment := environment.duplicate(true)
	var simulation_rng := RngStream.new()
	simulation_rng.restore(rng.snapshot())
	var run_rng_seed := run_state.rng_seed
	var run_rng_state := run_state.rng_state
	var staffing_before := run_state.grand_casino_staffing.duplicate(true)
	var result := _resolve_roulette_proposal_core(action_id, stake, run_state, simulation_environment, simulation_rng, ui_state.duplicate(true))
	run_state.rng_seed = run_rng_seed
	run_state.rng_state = run_rng_state
	run_state.grand_casino_staffing = staffing_before
	result.erase("table_game_proposal_requires_apply")
	result.erase("blackjack_host_apply_receipt")
	result.erase("blackjack_host_content_fingerprint")
	result["table_game_compatibility_simulation"] = true
	result["table_game_authoritative"] = false
	return result


func _table_game_resolve_proposal(action_id: String, stake: int, run_snapshot: Dictionary, rng_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot)
	var proposal_rng := RngStream.new()
	proposal_rng.restore(rng_snapshot)
	var result := _table_game_resolve_candidate(action_id, stake, candidate, proposal_rng, ui_state)
	var input_fingerprint := ReplayScript.input_fingerprint(action_id, stake, run_snapshot, rng_snapshot, ui_state)
	return ReplayScript.resolution(input_fingerprint, result, candidate, proposal_rng)


func _table_game_wager_cost_proposal(action_id: String, stake: int, run_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var table := _peek_table_state(_owned_dict(run_snapshot.get("current_environment", {})))
	var bets := _bet_array(ui_state.get("roulette_bets", []))
	var sit_out := bool(ui_state.get("roulette_sit_out", false)) and bets.is_empty()
	var cost := _total_wager(bets) if action_id == "spin_roulette" and not sit_out and not bool(table.get("table_barred", false)) else 0
	return ReplayScript.wager_proposal(cost, action_id, stake, run_snapshot, ui_state)


func _table_game_resolve_candidate(action_id: String, stake: int, candidate: RunState, proposal_rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	if candidate == null or proposal_rng == null:
		return _empty_result(action_id, stake, {}, "Roulette resolution requires an isolated run and RNG candidate.")
	return _resolve_roulette_proposal_core(
		action_id,
		stake,
		candidate,
		candidate.current_environment,
		proposal_rng,
		ui_state.duplicate(true)
	)


func _table_game_wager_cost_candidate(action_id: String, _stake: int, candidate: RunState, ui_state: Dictionary = {}) -> int:
	if action_id != "spin_roulette" or candidate == null:
		return 0
	var table := _table_state_preview(candidate, candidate.current_environment)
	if bool(table.get("table_barred", false)):
		return 0
	return maxi(0, _roulette_session_wager(ui_state))


func _table_game_authority_evidence(candidate: RunState, action_id: String, stake: int, ui_state: Dictionary = {}) -> Dictionary:
	if candidate == null:
		return {}
	var table := _table_state_preview(candidate, candidate.current_environment)
	return ReplayScript.table_evidence(candidate, get_id(), table, action_id, stake, ui_state)


func _resolve_roulette_proposal_core(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	var last := _last_result_source(_peek_table_state(environment))
	if _in_flight(last):
		return _finish_flight(action_id, run_state, environment, rng, ui_state)
	if action_id == "read_wheel_bias":
		return _resolve_read_wheel(action_id, run_state, environment, rng, ui_state)
	if action_id == PAST_POST_ACTION_ID:
		return _resolve_past_post(action_id, run_state, environment, rng, ui_state)
	if action_id != "spin_roulette":
		return _empty_result(action_id, stake, environment, "That roulette action is not available.")
	var result_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var table := _table_state(run_state, environment)
	if bool(table.get("table_barred", false)):
		return _empty_result(action_id, stake, environment, str(table.get("barred_reason", "The croupier refuses more roulette action at this wheel.")))
	var session := _normalized_session(run_state, environment, ui_state, table)
	var bets := _bet_array(session.get("roulette_bets", []))
	var sit_out := bool(session.get("roulette_sit_out", false)) and bets.is_empty()
	if bets.is_empty() and not sit_out:
		bets = [_default_smoke_bet(maxi(1, stake))]
	if not sit_out:
		var validation := _validate_roulette_bets(bets, table, run_state, environment)
		if not bool(validation.get("ok", false)):
			return _empty_result(action_id, stake, environment, str(validation.get("message", "Those roulette bets cannot be placed.")))
	var modifiers := _physics_modifiers(run_state, environment, table)
	var effective_profile := _effective_physics_profile(table, modifiers)
	var spin := _simulate_spin(table, effective_profile, rng)
	if not spin.physics.capture.seated:
		return _empty_result(action_id, stake, environment, "The ball did not settle. The croupier calls a no spin.")
	spin = _apply_table_wheel_bias(spin, table, rng, modifiers)
	# Only a live paid spin needs a second input boundary. Compatibility
	# simulations and sit-outs still complete in one operation.
	if not sit_out and bool(session.get("roulette_live", false)):
		return _lock_flight(table, spin, bets, session, run_state, environment, result_msec)
	return _settle_spin(action_id, run_state, environment, rng, session, table, spin, bets, result_msec)


func _lock_flight(table: Dictionary, spin: Dictionary, bets: Array, session: Dictionary, run_state: RunState, environment: Dictionary, now: int) -> Dictionary:
	# The host has validated and funded the wager. Keep it on the felt
	# until capture so profile stats, heat and payouts see one net result.
	var last := spin.duplicate(false)
	last["landing_pending"] = true
	last["duration_msec"] = spin.physics.duration_msec
	last["resolved_at_msec"] = now
	last["nudge_until_msec"] = Dynamics.DROP_MSEC + mini(Dynamics.NUDGE_WINDOW_MSEC, floori((float(spin.physics.settle_time) - Dynamics.STEP) * 1000.0))
	last["bets"] = bets
	last["presentation_patrons"] = _dictionary_array(table.get("patrons", []))
	last["nudge_plan"] = Nudge.plan(last, table, run_state, environment)
	table["last_result"] = last
	GameModule.reset_table_round_timer(table)
	_update_environment_table(environment, table)
	var result := GameModule.build_action_result({
		"ok": true, "type": "game_action", "game_id": get_id(), "source_id": get_id(),
		"action_id": "spin_roulette", "action_kind": "legal", "stake": 0,
		"bankroll_delta": 0, "deltas": GameModule.empty_result_deltas(), "won": false,
		"environment_id": environment.get("id", ""), "environment_archetype_id": environment.get("archetype_id", ""),
		"message": "No more bets. The ball is away.",
	})
	result["ui_state"] = _roulette_session_after_spin(session)
	result["roulette_spin_id"] = spin.spin_id
	result["table_game_proposal_requires_apply"] = true
	result["hold_money_for_presentation"] = true
	result["continues_paid_attempt"] = true
	result["defer_bankroll_zero_failure"] = true
	return result


func _nudge_view(last: Dictionary, now: int) -> Dictionary:
	if last.has("nudge_result"):
		return last.nudge_result
	if not _in_flight(last) or not last.has("nudge_plan"):
		return {}
	var age := now - int(last.resolved_at_msec)
	if age >= int(last.nudge_until_msec) or age < 0:
		return {}
	var held := age - charge_age if charge_spin_id == last.spin_id else -1
	var quote := Nudge.sample(last.nudge_plan, age, held)
	quote["available"] = true
	return quote


func _charge_command(action: String, table: Dictionary, session: Dictionary, now: int) -> Dictionary:
	var last := _last_result_source(table)
	var age := now - int(last.get("resolved_at_msec", 0))
	var holding := charge_age >= 0 and charge_spin_id == str(last.get("spin_id", ""))
	# A discrete cheat shortcut toggles the same press and release.
	if action == NUDGE_ACTION:
		action = RELEASE if holding else PRESS
	if action == PRESS:
		if not holding and not session.has("landing_tap_msec") and _in_flight(last) and last.has("nudge_plan") \
				and age >= 0 and age < int(last.nudge_until_msec):
			charge_spin_id = last.spin_id
			charge_age = age
		else:
			return {"handled": false}
	else:
		if not holding:
			return {"handled": false}
		var held := clampi(age - charge_age, 0, Nudge.FULL_CHARGE_MSEC)
		charge_spin_id = ""
		charge_age = -1
		if action == RELEASE and not session.has("landing_tap_msec") and _nudge_open(last, now):
			return _tap_command(table, session, age, held)
	# Releasing on the rim, losing focus or holding past capture is harmless.
	return GameModule.surface_command({"ui_state": session, "surface_state_patch": {"nudge": _nudge_view(last, now)}})


# Record only the input and the new coast deadline in the sealed session.
# The preview can be rebuilt after Continue. Settlement always simulates the
# recorded tap independently, never trusting a winner from the display.
func _visible_flight(table: Dictionary, session: Dictionary) -> Dictionary:
	var last := _last_result_source(table)
	if not _in_flight(last) or not session.has("landing_tap_msec"):
		return last
	var age := int(session.landing_tap_msec)
	var held := int(session.get("landing_hold_msec", 0))
	if playback.redirect.get("spin_id") != last.spin_id or playback.redirect.get("tap_msec") != age or playback.redirect.get("hold_msec") != held:
		playback.redirect = _apply_nudged_spin(last, table, age, held)
	return playback.redirect


func _tap_command(table: Dictionary, session: Dictionary, age: int, held: int) -> Dictionary:
	session["landing_tap_msec"] = age
	session["landing_hold_msec"] = held
	var flight := _visible_flight(table, session)
	if flight.physics.nudge.is_empty() or not bool(flight.physics.capture.seated):
		session.erase("landing_tap_msec")
		session.erase("landing_hold_msec")
		return _message_command(session, "The tap missed the ball.")
	session["landing_duration_msec"] = flight.duration_msec
	var visible := _surface_last_result(flight)
	var power := float(flight.nudge_result.power)
	return GameModule.surface_command({
		"handled": true, "ui_state": session,
		"surface_audio_cue": NUDGE_ACTION, "surface_audio_action": NUDGE_ACTION,
		"surface_audio_context": {"volume_db": lerpf(-8.0, -1.5, power), "pitch": lerpf(1.08, 0.68, power)},
		"surface_state_patch": {
			"last_result": visible, "nudge_open": false, "nudge": flight.nudge_result,
			"surface_action_blocks": _surface_action_blocks(true),
			"surface_animation_channels": _table_animation_channels(visible, true, false),
			"spin_trajectory": flight.trajectory, "spin_contacts": _contact_times(flight),
			"spin_duration_msec": flight.duration_msec, "spin_lock": flight.physics.lock_fraction,
		},
	})


func _finish_flight(action_id: String, run_state: RunState, environment: Dictionary, rng: RngStream, session: Dictionary) -> Dictionary:
	var table := _table_state(run_state, environment)
	var last := _last_result_source(table)
	var now := GameModule.deterministic_time_msec(run_state, session)
	var nudged := session.has("landing_tap_msec")
	var expected := NUDGE_ACTION if nudged else SETTLE_ACTION
	if action_id != expected or session.get("landing_spin_id") != last.spin_id or not _landing_due(last, now, session):
		return _empty_result(action_id, 0, environment, "That landing is not available.")
	var spin := last
	if nudged:
		var age := int(session.landing_tap_msec)
		if not _nudge_open(last, int(last.resolved_at_msec) + age):
			return _empty_result(action_id, 0, environment, "The ball is already seated.")
		spin = _apply_nudged_spin(last, table, age, int(session.get("landing_hold_msec", 0)))
		if spin.physics.nudge.is_empty() or not bool(spin.physics.capture.seated):
			return _empty_result(action_id, 0, environment, "The tap missed the ball.")
	return _settle_spin(action_id, run_state, environment, rng, session, table, spin, last.bets, mini(now, int(last.resolved_at_msec)))


func _settle_spin(action_id: String, run_state: RunState, environment: Dictionary, rng: RngStream, session: Dictionary, table: Dictionary, spin: Dictionary, bets: Array, result_msec: int) -> Dictionary:
	var sit_out := bets.is_empty()
	var used_nudge := action_id == NUDGE_ACTION
	var strike: Dictionary = spin.get("nudge_result", {})
	var watched := used_nudge and not (strike.witnesses as Array).is_empty()
	var winning_number := str(spin.get("winning_number", "0"))
	var bet_results := _settle_roulette_bets(winning_number, bets, table)
	var bankroll_delta := 0
	for result_value in bet_results:
		if typeof(result_value) == TYPE_DICTIONARY:
			bankroll_delta += int((result_value as Dictionary).get("bankroll_delta", 0))
	var bias_exploitation := _record_revealed_bias_exploitation(table, bets, winning_number)
	var bias_exploit_heat := int(bias_exploitation.get("heat", 0))
	var suspicion_delta := bias_exploit_heat
	var used_cheat := used_nudge
	var pit_boss_status := run_state.pit_boss_watch_status(environment) if run_state != null and used_cheat else {}
	var pit_boss_bonus := int(pit_boss_status.get("cheat_heat_bonus", 0)) if bool(pit_boss_status.get("active", false)) else 0
	if used_nudge:
		suspicion_delta += int(strike.heat)
	var security_pressure: Dictionary = run_state.security_action_pressure("cheat", _total_wager(bets), run_state.suspicion_level() + suspicion_delta) if run_state != null and suspicion_delta > 0 else {}
	var security_bankroll_delta := int(security_pressure.get("bankroll_delta", 0))
	bankroll_delta += security_bankroll_delta
	var security_message := str(security_pressure.get("message", ""))
	var message := _roulette_result_message(winning_number, spin, bet_results, bankroll_delta, security_message)
	if sit_out:
		message = "You sit out the spin. %s" % message
	elif used_nudge:
		message += " %s nudge at %d%% power. Heat +%d." % [str(strike.grade).capitalize(), roundi(float(strike.power) * 100), strike.heat]
	if bias_exploit_heat > 0:
		message = "%s The croupier notices your repeated %s wins. Heat +%d." % [message, str(bias_exploitation.get("favored_label", "biased-wheel")), bias_exploit_heat]
	var table_pressure := _roulette_pressure_message(table, pit_boss_status) if bias_exploit_heat > 0 else ""
	if used_nudge:
		table_pressure = "Spotted by %s." % ", ".join(strike.witnesses) if watched else "Nobody saw the nudge."
	if not table_pressure.is_empty():
		message = "%s %s" % [message, table_pressure]
	var result_action_kind := "cheat" if used_cheat or suspicion_delta > 0 else "legal"
	_update_table_after_spin(table, bets, bet_results, spin, bankroll_delta, suspicion_delta, rng, result_msec)
	var stored_last_result := _copy_dict(table.get("last_result", {}))
	stored_last_result["summary"] = message
	stored_last_result["bias_exploitation"] = bias_exploitation.duplicate(true)
	table["last_result"] = stored_last_result
	_apply_patron_rapport_after_roulette(table, session, bets, winning_number)
	_update_environment_table(environment, table)
	var story_entry := {
		"spin_id": spin.spin_id,
		"type": "game_action",
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": result_action_kind,
		"stake": _total_wager(bets),
		"total_wager": _total_wager(bets),
		"bankroll_delta": bankroll_delta,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"cheated": used_cheat,
		"sat_out": sit_out,
		"wheel_nudge": used_nudge,
		"roulette_bias_exploitation": bias_exploitation,
		"wheel_nudge_watched": watched,
		"winning_number": winning_number,
		"winning_color": str(spin.get("winning_color", "")),
		"bet_results": bet_results,
		"physics": _copy_dict(spin.get("physics", {})),
		"environment_id": environment.get("id", ""),
		"pit_boss_watched": bool(pit_boss_status.get("watched", false)),
		"pit_boss_heat_bonus": pit_boss_bonus,
		"table_pressure": table_pressure,
		"security_message": security_message,
	}
	if used_nudge and strike.has("error_msec"):
		# Grade the player's timing independently of whether their bets paid.
		var timing := GameModule.skill_timing_grade_from_distance(absi(int(strike.error_msec)),
			Nudge.PERFECT_MSEC, Nudge.GOLD_MSEC, Nudge.CLOSE_MSEC)
		story_entry["nudge_result"] = strike
		story_entry["skill_grade"] = timing.skill_grade
		story_entry["skill_outcome"] = GameModule.skill_outcome_for_grade(NUDGE_ACTION, timing.skill_grade)
		story_entry["skill_accuracy"] = timing.skill_accuracy
		story_entry["skill_margin_msec"] = timing.skill_distance_msec
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = bankroll_delta
	deltas["suspicion_delta"] = suspicion_delta
	deltas["story_log"] = [story_entry]
	deltas["messages"] = [message]
	deltas["ended"] = bool(security_pressure.get("ended", false))
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": result_action_kind,
		"stake": _total_wager(bets),
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"deltas": deltas,
		"won": bankroll_delta > 0,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
	})
	result["roulette_winning_number"] = winning_number
	result["hold_money_for_presentation"] = true
	result["roulette_winning_color"] = str(spin.get("winning_color", ""))
	result["roulette_bets"] = bets
	result["roulette_bet_results"] = bet_results
	result["roulette_spin_physics"] = _copy_dict(spin.get("physics", {}))
	result["roulette_spin_trajectory"] = _dictionary_array(spin.get("trajectory", []))
	result["roulette_spin_id"] = str(spin.get("spin_id", ""))
	result["roulette_total_wager"] = _total_wager(bets)
	result["roulette_cheated"] = used_cheat
	result["roulette_sat_out"] = sit_out
	result["roulette_wheel_nudge"] = used_nudge
	result["roulette_wheel_nudge_watched"] = watched
	result["roulette_bias_exploitation"] = bias_exploitation
	result["roulette_bias_exploit_heat"] = bias_exploit_heat
	result["roulette_pit_boss_watched"] = bool(pit_boss_status.get("watched", false))
	result["roulette_pit_boss_heat_bonus"] = pit_boss_bonus
	result["roulette_table_pressure"] = table_pressure
	# Clear input before the timer can rebuy the same chips.
	result["ui_state"] = _roulette_session_after_spin(session)
	result["table_game_proposal_requires_apply"] = true
	return result


func _past_post_command(index: int, state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary, confirm_requested: bool) -> Dictionary:
	var last_result := _copy_dict(table.get("last_result", {}))
	var now_msec := _surface_time_msec(state)
	var window := _past_post_window_status(table, state, last_result, now_msec, run_state)
	if not bool(window.get("available", false)):
		return _message_command(state, str(window.get("message", "The croupier has locked this payout.")))
	var challenge := _normalized_past_post_challenge(state.get("past_post_challenge", {}))
	if challenge.is_empty() or str(challenge.get("spin_id", "")) != str(last_result.get("spin_id", "")):
		challenge = _start_past_post_challenge(state, run_state, table, environment, last_result)
	var already_armed := bool(state.get("past_post_armed", false)) or (str(state.get("selected_action_id", "")) == PAST_POST_ACTION_ID and str(state.get("selected_action_kind", "")) == "cheat")
	var resolving := confirm_requested or already_armed
	if resolving:
		challenge["input_msec"] = maxi(0, int(state.get("past_post_input_msec", now_msec)))
		challenge["input_target"] = _past_post_target_from_input(state, table, str(challenge.get("winning_number", "0")), index)
		challenge = _grade_past_post_challenge(challenge)
		state.erase("past_post_input_msec")
		state.erase("past_post_input_target")
		state.erase("past_post_input_target_index")
	state["past_post_challenge"] = challenge
	state["past_post_armed"] = not resolving
	return GameModule.surface_command({
		"handled": true,
		"ui_state": state,
		"action_id": PAST_POST_ACTION_ID,
		"action_kind": "cheat",
		"resolve": resolving,
		"selected_index": index,
		"preserve_surface_ui_state": not resolving,
		"message": "Late chip selected. Click again before the payout lock." if not resolving else "Late-chip timing locked: %s." % str(challenge.get("skill_grade", "miss")).replace("_", " "),
	})


func _resolve_past_post(action_id: String, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary) -> Dictionary:
	var table := _table_state(run_state, environment)
	var last_result := _copy_dict(table.get("last_result", {}))
	if last_result.is_empty():
		return _empty_result(action_id, 0, environment, "There is no settled roulette number to past-post.")
	if bool(last_result.get("past_post_resolved", false)):
		return _empty_result(action_id, 0, environment, "The croupier has already locked that payout.")
	var challenge := _finalize_past_post_challenge(ui_state, run_state, table, environment, last_result)
	if challenge.is_empty() or str(challenge.get("spin_id", "")) != str(last_result.get("spin_id", "")):
		return _empty_result(action_id, 0, environment, "The late-chip window is gone.")
	var grade := str(challenge.get("skill_grade", "miss"))
	var applied := _past_post_grade_applies(grade)
	var chip_value := maxi(1, int(challenge.get("chip_value", ui_state.get("selected_chip", 1))))
	var target := _past_post_target_for_grade(challenge, table)
	var payout_mult := _past_post_payout_mult_for_grade(grade, target)
	var bankroll_delta := chip_value * payout_mult if applied else 0
	if grade == "blown":
		bankroll_delta = -chip_value
	var watch := _roulette_table_watch_status(table, run_state, environment)
	var pit_boss_status := run_state.pit_boss_watch_status(environment) if run_state != null else {}
	var pit_boss_active := bool(pit_boss_status.get("active", false))
	var pit_boss_watched := (pit_boss_active and bool(pit_boss_status.get("watched", false))) or bool(watch.get("watched", false)) or bool(challenge.get("watched_start", false))
	var pit_boss_bonus := int(pit_boss_status.get("cheat_heat_bonus", 0)) if pit_boss_active else 0
	var base_suspicion_delta := maxi(1, int(challenge.get("base_heat", _past_post_base_heat(run_state))) + _item_effect_total("cheat_suspicion_delta", run_state) + _past_post_grade_heat_modifier(grade))
	var raw_heat := base_suspicion_delta
	if run_state != null:
		raw_heat += run_state.security_risk_bonus("cheat") + pit_boss_bonus
	var suspicion_delta := run_state.alcohol_adjusted_suspicion_delta(raw_heat) if run_state != null else raw_heat
	var security_pressure: Dictionary = run_state.security_action_pressure("cheat", chip_value, run_state.suspicion_level() + suspicion_delta) if run_state != null else {}
	var security_bankroll_delta := int(security_pressure.get("bankroll_delta", 0))
	if security_bankroll_delta != 0:
		bankroll_delta += security_bankroll_delta
	var security_message := str(security_pressure.get("message", ""))
	var skill_outcome := _past_post_skill_outcome(grade)
	var table_pressure := _roulette_pressure_message(table, pit_boss_status)
	var message := _past_post_message(grade, chip_value, target, bankroll_delta, suspicion_delta, table_pressure, security_message)
	_record_past_post_table_result(table, last_result, challenge, target, bankroll_delta, suspicion_delta, message)
	_update_environment_table(environment, table)
	var skill_context := {
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "cheat",
		"skill_outcome": skill_outcome,
		"skill_grade": grade,
		"skill_accuracy": clampi(int(challenge.get("skill_accuracy", 0)), 0, 100),
		"skill_margin_msec": int(challenge.get("skill_margin_msec", 0)),
		"suspicion_delta": suspicion_delta,
		"base_suspicion_delta": base_suspicion_delta,
		"bankroll_delta": bankroll_delta,
		"watched": pit_boss_watched,
		"pit_boss_heat_bonus": pit_boss_bonus,
		"security_pressure_checked": true,
		"winning_number": str(challenge.get("winning_number", "")),
		"chip_value": chip_value,
		"input_target": target.duplicate(true),
	}
	var story_entry := {
		"type": "game_action",
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "cheat",
		"stake": chip_value,
		"bankroll_delta": bankroll_delta,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"cheated": true,
		"winning_number": str(challenge.get("winning_number", "")),
		"skill_outcome": skill_outcome,
		"skill_grade": grade,
		"skill_accuracy": clampi(int(challenge.get("skill_accuracy", 0)), 0, 100),
		"skill_margin_msec": int(challenge.get("skill_margin_msec", 0)),
		"base_suspicion_delta": base_suspicion_delta,
		"pit_boss_watched": pit_boss_watched,
		"pit_boss_heat_bonus": pit_boss_bonus,
		"table_pressure": table_pressure,
		"security_message": security_message,
		"skill_security_pressure_checked": true,
		"environment_id": environment.get("id", ""),
		"skill_story_context": skill_context.duplicate(true),
	}
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = bankroll_delta
	deltas["suspicion_delta"] = suspicion_delta
	deltas["messages"] = [message]
	deltas["story_log"] = [story_entry]
	deltas["ended"] = bool(security_pressure.get("ended", false))
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "cheat",
		"stake": chip_value,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"deltas": deltas,
		"won": bankroll_delta > 0,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
		"pit_boss_watched": pit_boss_watched,
		"pit_boss_heat_bonus": pit_boss_bonus,
		"skill_outcome": skill_outcome,
		"skill_security_pressure_checked": true,
		"security_message": security_message,
		"skill_story_context": skill_context,
	})
	result["roulette_past_post"] = true
	result["roulette_past_post_applied"] = applied
	result["roulette_past_post_challenge"] = challenge
	result["roulette_past_post_grade"] = grade
	result["roulette_past_post_accuracy"] = clampi(int(challenge.get("skill_accuracy", 0)), 0, 100)
	result["roulette_past_post_margin_msec"] = int(challenge.get("skill_margin_msec", 0))
	result["roulette_past_post_bet"] = target
	result["roulette_past_post_payout_mult"] = payout_mult
	result["roulette_past_post_chip_value"] = chip_value
	result["roulette_winning_number"] = str(challenge.get("winning_number", ""))
	result["roulette_pit_boss_watched"] = pit_boss_watched
	result["roulette_pit_boss_heat_bonus"] = pit_boss_bonus
	result["roulette_table_pressure"] = table_pressure
	result["skill_grade"] = grade
	result["skill_accuracy"] = clampi(int(challenge.get("skill_accuracy", 0)), 0, 100)
	result["skill_margin_msec"] = int(challenge.get("skill_margin_msec", 0))
	result["base_suspicion_delta"] = base_suspicion_delta
	GameModule.normalize_skill_cheat_contract(result, result)
	result["table_game_proposal_requires_apply"] = true
	return result


func _surface_time_msec(ui_state: Dictionary) -> int:
	if ui_state.has("surface_time_msec"):
		return maxi(0, int(ui_state.get("surface_time_msec", 0)))
	return Time.get_ticks_msec()


func _past_post_windows(run_state: RunState) -> Dictionary:
	var perfect := PAST_POST_PERFECT_MSEC + _item_effect_total("roulette_past_post_perfect_msec", run_state)
	var good := PAST_POST_GOOD_MSEC + _item_effect_total("roulette_past_post_good_msec", run_state)
	var window := PAST_POST_WINDOW_MSEC + _item_effect_total("roulette_past_post_window_msec", run_state)
	var impairment := clampi(int(run_state.drunk_level / 4), 0, 40) if run_state != null else 0
	impairment = maxi(0, impairment - _item_effect_total("skill_cheat_drunk_window_offset_msec", run_state))
	perfect = maxi(36, perfect - impairment)
	good = maxi(perfect + 48, good - impairment * 2)
	window = maxi(good + 120, window - impairment * 4)
	return {"perfect": perfect, "good": good, "window": window}


func _past_post_base_heat(run_state: RunState) -> int:
	var base_heat := PAST_POST_BASE_HEAT + _item_effect_total("roulette_past_post_base_heat", run_state)
	return maxi(1, base_heat)


func _past_post_window_status(_table: Dictionary, _session: Dictionary, last_result: Dictionary, now_msec: int, run_state: RunState) -> Dictionary:
	if last_result.is_empty() or _in_flight(last_result):
		return {"available": false, "message": "No settled number is on the layout."}
	if bool(last_result.get("past_post_resolved", false)):
		return {"available": false, "message": "The croupier has already locked that payout."}
	var resolved_at := int(last_result.get("resolved_at_msec", 0))
	var windows := _past_post_windows(run_state)
	var window_start := resolved_at + _spin_duration(last_result)
	var window_end := mini(window_start + int(windows.get("window", PAST_POST_WINDOW_MSEC)), window_start + PAYOUT_ANIMATION_DURATION_MSEC)
	var payout_end := window_start + PAYOUT_ANIMATION_DURATION_MSEC
	var available := now_msec >= window_start and now_msec <= window_end
	var message := ""
	if now_msec < window_start:
		message = "The ball has not settled enough for a late chip."
	elif now_msec > payout_end:
		message = "The payout is locked."
	elif now_msec > window_end:
		message = "The dealer's dolly is already over the number."
	return {
		"available": available,
		"message": message,
		"spin_id": str(last_result.get("spin_id", "")),
		"winning_number": str(last_result.get("winning_number", "0")),
		"window_start_msec": window_start,
		"window_end_msec": window_end,
		"payout_end_msec": payout_end,
		"remaining_msec": maxi(0, window_end - now_msec),
		"item_modifiers": skill_item_modifier_badges(run_state, PAST_POST_ITEM_EFFECT_KEYS),
	}


func _start_past_post_challenge(ui_state: Dictionary, run_state: RunState, table: Dictionary, environment: Dictionary, last_result: Dictionary) -> Dictionary:
	var winning_number := str(last_result.get("winning_number", "0"))
	var now_msec := _surface_time_msec(ui_state)
	var resolved_at := int(last_result.get("resolved_at_msec", now_msec))
	var windows := _past_post_windows(run_state)
	var window_start := resolved_at + _spin_duration(last_result)
	var window_end := window_start + int(windows.get("window", PAST_POST_WINDOW_MSEC))
	var spin_id := str(last_result.get("spin_id", "roulette"))
	var seed := "%s:%s:%s:%d" % [get_id(), spin_id, str(run_state.seed_text if run_state != null else ""), now_msec]
	var watch := _roulette_table_watch_status(table, run_state, environment)
	var target := _past_post_target_from_input(ui_state, table, winning_number, -1)
	return {
		"challenge_id": "roulette_past_%d" % _stable_hash(seed),
		"spin_id": spin_id,
		"winning_number": winning_number,
		"allowed_targets": _past_post_allowed_targets(table, winning_number),
		"no_more_bets_msec": resolved_at,
		"window_start_msec": window_start,
		"window_end_msec": window_end,
		"perfect_window_msec": int(windows.get("perfect", PAST_POST_PERFECT_MSEC)),
		"good_window_msec": int(windows.get("good", PAST_POST_GOOD_MSEC)),
		"window_msec": int(windows.get("window", PAST_POST_WINDOW_MSEC)),
		"input_target": target,
		"chip_value": maxi(1, int(ui_state.get("selected_chip", _chip_denominations(table)[0]))),
		"base_heat": _past_post_base_heat(run_state),
		"watched_start": bool(watch.get("watched", false)),
		"dealer_attention": int(watch.get("dealer_attention", 0)),
		"patron_pressure": int(watch.get("patron_pressure", 0)),
		"item_modifiers": skill_item_modifier_badges(run_state, PAST_POST_ITEM_EFFECT_KEYS),
	}


func _normalized_past_post_challenge(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var source: Dictionary = value
	if str(source.get("challenge_id", "")).strip_edges().is_empty():
		return {}
	var result := source.duplicate(true)
	result["challenge_id"] = str(result.get("challenge_id", ""))
	result["spin_id"] = str(result.get("spin_id", ""))
	result["winning_number"] = str(result.get("winning_number", "0"))
	result["allowed_targets"] = _string_array(result.get("allowed_targets", []))
	result["no_more_bets_msec"] = maxi(0, int(result.get("no_more_bets_msec", 0)))
	result["window_start_msec"] = maxi(0, int(result.get("window_start_msec", 0)))
	result["window_end_msec"] = maxi(int(result.get("window_start_msec", 0)), int(result.get("window_end_msec", 0)))
	var timing_windows := GameModule.normalize_skill_timing_windows(
		int(result.get("perfect_window_msec", PAST_POST_PERFECT_MSEC)),
		int(result.get("good_window_msec", PAST_POST_GOOD_MSEC)),
		int(result.get("window_msec", PAST_POST_WINDOW_MSEC))
	)
	result["perfect_window_msec"] = int(timing_windows.get("perfect_window_msec", PAST_POST_PERFECT_MSEC))
	result["good_window_msec"] = int(timing_windows.get("good_window_msec", PAST_POST_GOOD_MSEC))
	result["window_msec"] = int(timing_windows.get("close_window_msec", PAST_POST_WINDOW_MSEC))
	result["chip_value"] = maxi(1, int(result.get("chip_value", 1)))
	result["base_heat"] = maxi(1, int(result.get("base_heat", PAST_POST_BASE_HEAT)))
	if typeof(result.get("input_target", {})) == TYPE_DICTIONARY:
		result["input_target"] = _copy_dict(result.get("input_target", {}))
	else:
		result["input_target"] = {}
	if result.has("input_msec"):
		result["input_msec"] = maxi(0, int(result.get("input_msec", 0)))
	if result.has("skill_grade"):
		result["skill_grade"] = str(result.get("skill_grade", ""))
	if result.has("skill_accuracy"):
		result["skill_accuracy"] = clampi(int(result.get("skill_accuracy", 0)), 0, 100)
	if result.has("skill_margin_msec"):
		result["skill_margin_msec"] = int(result.get("skill_margin_msec", 0))
	return result


func _finalize_past_post_challenge(ui_state: Dictionary, run_state: RunState, table: Dictionary, environment: Dictionary, last_result: Dictionary) -> Dictionary:
	var challenge := _normalized_past_post_challenge(ui_state.get("past_post_challenge", {}))
	if challenge.is_empty():
		challenge = _start_past_post_challenge(ui_state, run_state, table, environment, last_result)
	if ui_state.has("past_post_input_msec") and not challenge.has("input_msec"):
		challenge["input_msec"] = maxi(0, int(ui_state.get("past_post_input_msec", 0)))
	if not challenge.has("input_msec"):
		challenge["input_msec"] = _surface_time_msec(ui_state)
	challenge["input_target"] = _past_post_target_from_input(ui_state, table, str(challenge.get("winning_number", "0")), -1)
	return _grade_past_post_challenge(challenge)


func _grade_past_post_challenge(challenge: Dictionary) -> Dictionary:
	var graded := _normalized_past_post_challenge(challenge)
	if graded.is_empty():
		return {}
	if not graded.has("input_msec") or int(graded.get("input_msec", 0)) <= 0:
		graded["skill_grade"] = "miss"
		graded["skill_margin_msec"] = 0
		graded["reaction_msec"] = 0
		graded["skill_accuracy"] = 0
		return graded
	var window_start := int(graded.get("window_start_msec", 0))
	var reaction := int(graded.get("input_msec", 0)) - window_start
	var grade := "blown"
	var accuracy := 0
	if reaction >= 0:
		var timing := GameModule.skill_timing_grade_from_distance(
			reaction,
			int(graded.get("perfect_window_msec", PAST_POST_PERFECT_MSEC)),
			int(graded.get("good_window_msec", PAST_POST_GOOD_MSEC)),
			int(graded.get("window_msec", PAST_POST_WINDOW_MSEC))
		)
		grade = str(timing.get("skill_grade", "blown"))
		accuracy = clampi(int(timing.get("skill_accuracy", 0)), 0, 100)
	graded["skill_grade"] = grade
	graded["reaction_msec"] = reaction
	graded["skill_margin_msec"] = reaction
	graded["skill_accuracy"] = accuracy
	return graded


func _past_post_grade_applies(grade: String) -> bool:
	return GameModule.skill_grade_applies(grade)


func _past_post_grade_heat_modifier(grade: String) -> int:
	match grade:
		"perfect":
			return -PAST_POST_PERFECT_HEAT_REDUCTION
		"partial":
			return PAST_POST_PARTIAL_HEAT_BONUS
		"miss":
			return PAST_POST_MISS_HEAT_BONUS
		"blown":
			return PAST_POST_BLOWN_HEAT_BONUS
	return 0


func _past_post_skill_outcome(grade: String) -> String:
	return GameModule.skill_outcome_for_grade("past_post", grade)


func _past_post_payout_mult_for_grade(grade: String, target: Dictionary) -> int:
	if grade == "perfect":
		return int(target.get("payout", 35))
	if grade == "good":
		return mini(int(target.get("payout", 17)), 17)
	if grade == "partial":
		return 1
	return 0


func _past_post_target_from_input(ui_state: Dictionary, table: Dictionary, winning_number: String, index: int = -1) -> Dictionary:
	if typeof(ui_state.get("past_post_input_target", {})) == TYPE_DICTIONARY:
		var explicit_target := _copy_dict(ui_state.get("past_post_input_target", {}))
		if not explicit_target.is_empty():
			return _normalize_past_post_target(explicit_target)
	var target_index := index
	if target_index < 0 and ui_state.has("past_post_input_target_index"):
		target_index = int(ui_state.get("past_post_input_target_index", -1))
	var targets := _roulette_bet_targets_cached(table)
	if target_index >= 0 and target_index < targets.size():
		return _normalize_past_post_target(targets[target_index])
	var exact := _roulette_target_for_type_numbers(targets, "straight", [winning_number])
	if not exact.is_empty():
		return _normalize_past_post_target(exact)
	return _normalize_past_post_target(_default_smoke_bet(1))


func _past_post_target_for_grade(challenge: Dictionary, table: Dictionary) -> Dictionary:
	var winning_number := str(challenge.get("winning_number", "0"))
	var target := _copy_dict(challenge.get("input_target", {}))
	if str(challenge.get("skill_grade", "")) == "partial":
		var outside := _past_post_outside_target(table, winning_number)
		if not outside.is_empty():
			return outside
	if target.is_empty():
		return _past_post_target_from_input({}, table, winning_number, -1)
	return _normalize_past_post_target(target)


func _past_post_outside_target(table: Dictionary, winning_number: String) -> Dictionary:
	var targets := _roulette_bet_targets_cached(table)
	var color := _roulette_color(winning_number)
	if color == "red":
		return _normalize_past_post_target(_roulette_target_for_type_numbers(targets, "red", RED_NUMBERS))
	if color == "black":
		return _normalize_past_post_target(_roulette_target_for_type_numbers(targets, "black", BLACK_NUMBERS))
	var low := _roulette_target_for_type_numbers(targets, "low", _range_strings(1, 18))
	return _normalize_past_post_target(low)


func _normalize_past_post_target(value: Variant) -> Dictionary:
	var target := _copy_dict(value)
	if target.is_empty():
		return {}
	target["type"] = str(target.get("type", "straight"))
	target["numbers"] = _string_array(target.get("numbers", []))
	target["payout"] = maxi(0, int(target.get("payout", 0)))
	target["label"] = str(target.get("label", ",".join(_string_array(target.get("numbers", [])))))
	target["family"] = str(target.get("family", "inside"))
	if not target.has("id"):
		target["id"] = _canonical_bet_id(str(target.get("type", "straight")), _string_array(target.get("numbers", [])))
	target["stake"] = maxi(1, int(target.get("stake", 1)))
	if not target.has("placement"):
		target["placement"] = _vector_to_dict(GRID_RECT.get_center())
	return target


func _past_post_allowed_targets(table: Dictionary, winning_number: String) -> Array:
	var targets := _roulette_bet_targets_cached(table)
	var allowed: Array = []
	var exact := _roulette_target_for_type_numbers(targets, "straight", [winning_number])
	if not exact.is_empty():
		allowed.append(str(exact.get("id", "")))
	var sequence := _wheel_sequence(table)
	var index := sequence.find(winning_number)
	if index >= 0:
		for offset in [-1, 1]:
			var neighbor := str(sequence[posmod(index + int(offset), sequence.size())])
			var neighbor_target := _roulette_target_for_type_numbers(targets, "straight", [neighbor])
			if not neighbor_target.is_empty():
				allowed.append(str(neighbor_target.get("id", "")))
	var outside := _past_post_outside_target(table, winning_number)
	if not outside.is_empty():
		allowed.append(str(outside.get("id", "")))
	return allowed


func _past_post_message(grade: String, chip_value: int, target: Dictionary, bankroll_delta: int, suspicion_delta: int, table_pressure: String, security_message: String) -> String:
	var label := str(target.get("label", "the layout"))
	var message := ""
	match grade:
		"perfect":
			message = "Perfect late chip: $%d lands on %s before the dolly. Bankroll %+d; heat %+d." % [chip_value, label, bankroll_delta, suspicion_delta]
		"good":
			message = "Good late chip: the slide catches %s with a capped payoff. Bankroll %+d; heat %+d." % [label, bankroll_delta, suspicion_delta]
		"partial":
			message = "Partial late chip: you only reach an outside cover bet. Bankroll %+d; heat %+d." % [bankroll_delta, suspicion_delta]
		"blown":
			message = "Blown late chip: the croupier catches the move and voids the chip. Bankroll %+d; heat %+d." % [bankroll_delta, suspicion_delta]
		_:
			message = "Missed late chip: your hand hangs over the felt. Bankroll %+d; heat %+d." % [bankroll_delta, suspicion_delta]
	if not table_pressure.is_empty():
		message = "%s %s" % [message, table_pressure]
	if not security_message.is_empty():
		message = "%s %s" % [message, security_message]
	return message


func _record_past_post_table_result(table: Dictionary, last_result: Dictionary, challenge: Dictionary, target: Dictionary, bankroll_delta: int, suspicion_delta: int, message: String) -> void:
	last_result["past_post_resolved"] = true
	last_result["past_post_challenge_id"] = str(challenge.get("challenge_id", ""))
	last_result["past_post_grade"] = str(challenge.get("skill_grade", "miss"))
	last_result["past_post_bankroll_delta"] = bankroll_delta
	last_result["past_post_suspicion_delta"] = suspicion_delta
	last_result["past_post_bet"] = target.duplicate(true)
	last_result["past_post_summary"] = message
	last_result["summary"] = message
	table["last_result"] = last_result


func wager_cost_for_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> int:
	if action_id != "spin_roulette":
		return 0
	var table := _table_state_preview(run_state, environment)
	if bool(table.get("table_barred", false)):
		return 0
	var session := _normalized_session(run_state, environment, ui_state, table)
	return _roulette_session_wager(session)


func _roulette_session_wager(session: Dictionary) -> int:
	var bets := _bet_array(session.get("roulette_bets", []))
	if bool(session.get("roulette_sit_out", false)) and bets.is_empty():
		return 0
	return _total_wager(bets) if not bets.is_empty() else 0


func environment_object_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var table := _table_state_preview(run_state, environment)
	if table.is_empty():
		return {}
	var last_results := _dictionary_array(table.get("last_results", []))
	var last_label := "fresh wheel"
	if not last_results.is_empty():
		last_label = "last %s" % str((last_results[0] as Dictionary).get("winning_number", "?"))
	var barred := bool(table.get("table_barred", false))
	return {
		"runtime_state": {
			"spin_count": int(table.get("spin_count", 0)),
			"variant": str(table.get("variant", "american_double_zero")),
			"last_result": last_label,
			"patron_count": _dictionary_array(table.get("patrons", [])).size(),
		},
		"visual_state": {
			"prop": "roulette_table",
			"status": "barred" if barred else "open",
			"badge": "BARRED" if barred else "00 WHEEL",
			"summary": str(table.get("barred_reason", "")) if barred else "%s, %d spins, %s." % [str(table.get("dealer_name", "Croupier")), int(table.get("spin_count", 0)), last_label],
			"accent": "pink" if barred else "yellow",
		},
	}


func _standard_physics_profile(rng: RngStream) -> Dictionary:
	return {
		"preset": "standard_casino_wheel",
		"wheel_radius_m": 0.36,
		"rim_radius_m": 0.42,
		"ball_radius_m": 0.0095,
		"ball_mass_kg": 0.006,
		"rotor_initial_omega_min": -3.2,
		"rotor_initial_omega_max": -2.2,
		"rotor_angular_decel": 0.018,
		"ball_initial_omega_min": 18.0,
		"ball_initial_omega_max": 22.0,
		"ball_angular_decel_min": 0.86,
		"ball_angular_decel_max": 1.16,
		"drop_omega_threshold": 6.8,
		"diamond_count": 8,
		"diamond_phase": _rng_float(rng, 0.0, TAU),
		"diamond_restitution": 0.42,
		"diamond_scatter_degrees": 24.0,
		"pocket_depth": 0.62,
		"pocket_rebound": 0.18,
		"tilt_degrees": 0.0,
		"tilt_angle": _rng_float(rng, 0.0, TAU),
		"level_bias_strength": 0.0,
		"micro_scatter": 0.035,
	}


func _generate_wheel_bias(rng: RngStream) -> Dictionary:
	if rng.randi_range(1, 100) <= WHEEL_BIAS_GREEN_MAGNET_CHANCE_PERCENT:
		return {
			"id": "green_magnet",
			"type": "green_magnet",
			"favored_bet": "green",
			"favored_label": "GREEN",
			"green_multiplier": WHEEL_BIAS_GREEN_MULTIPLIER,
		}
	var selected: Dictionary = rng.pick(WHEEL_BIAS_PAIRS, WHEEL_BIAS_PAIRS[0])
	var result := selected.duplicate(true)
	result["id"] = "%s_%s" % [str(result.get("axis", "outside")), str(result.get("favored_bet", "red"))]
	result["type"] = "outside_skew"
	result["favored_percent"] = WHEEL_BIAS_FAVORED_PERCENT
	return result


func _fallback_wheel_bias(table: Dictionary) -> Dictionary:
	var bias_rng := RngStream.new()
	bias_rng.configure(_stable_hash("roulette_bias:%s:%s:%s" % [
		str(table.get("table_name", "roulette")),
		str(table.get("dealer_name", "croupier")),
		str(table.get("variant", "american_double_zero")),
	]))
	return _generate_wheel_bias(bias_rng)


func _normalize_wheel_bias(value: Variant, table: Dictionary = {}) -> Dictionary:
	var bias: Dictionary = (value as Dictionary).duplicate(true) if typeof(value) == TYPE_DICTIONARY else {}
	if bias.is_empty():
		bias = _fallback_wheel_bias(table)
	if str(bias.get("type", "")) == "green_magnet":
		return {
			"id": "green_magnet",
			"type": "green_magnet",
			"favored_bet": "green",
			"favored_label": "GREEN",
			"green_multiplier": WHEEL_BIAS_GREEN_MULTIPLIER,
		}
	var favored_bet := str(bias.get("favored_bet", "red"))
	for pair_value in WHEEL_BIAS_PAIRS:
		var pair: Dictionary = pair_value
		if str(pair.get("favored_bet", "")) == favored_bet:
			var result := pair.duplicate(true)
			result["id"] = "%s_%s" % [str(result.get("axis", "outside")), favored_bet]
			result["type"] = "outside_skew"
			result["favored_percent"] = WHEEL_BIAS_FAVORED_PERCENT
			return result
	return _normalize_wheel_bias({}, table)


func _effective_physics_profile(table: Dictionary, modifiers: Array) -> Dictionary:
	var profile := _normalize_physics_profile(table.get("physics_profile", {}))
	for modifier in modifiers:
		if typeof(modifier) == TYPE_DICTIONARY:
			profile = _apply_physics_modifier(profile, modifier as Dictionary)
	return profile


func _physics_modifiers(_run_state: RunState, _environment: Dictionary, _table: Dictionary) -> Array:
	# Collect future equipment and table effects here from the sealed run.
	# Each can change physical parameters and/or provide pocket_multipliers
	# keyed by wheel label. Never take arbitrary weights from a surface command.
	return []


func _apply_physics_modifier(profile: Dictionary, modifier: Dictionary) -> Dictionary:
	var result := profile.duplicate(true)
	for key in ["diamond_scatter_degrees", "tilt_degrees", "level_bias_strength", "micro_scatter", "drop_omega_threshold"]:
		var delta_key := "%s_delta" % key
		if modifier.has(delta_key):
			result[key] = float(result.get(key, 0.0)) + float(modifier.get(delta_key, 0.0))
	if modifier.has("ball_angular_decel_delta"):
		result["ball_angular_decel_min"] = float(result.get("ball_angular_decel_min", 0.86)) + float(modifier.get("ball_angular_decel_delta", 0.0))
		result["ball_angular_decel_max"] = float(result.get("ball_angular_decel_max", 1.16)) + float(modifier.get("ball_angular_decel_delta", 0.0))
	return _normalize_physics_profile(result)


func _simulate_spin(table: Dictionary, profile: Dictionary, rng: RngStream) -> Dictionary:
	var sequence := _wheel_sequence(table)
	var launch := _sample_launch_conditions(profile, rng)
	# Retain the draw count and order of the existing seeded wheel.
	launch["scatter"] = deg_to_rad(_rng_float(rng, -1.0, 1.0) * float(profile.diamond_scatter_degrees))
	launch["micro"] = _rng_float(rng, -1.0, 1.0)
	var physics := Dynamics.new().solve(launch, profile, sequence.size())
	var trajectory: Array = physics.trajectory
	physics.erase("trajectory")
	physics["profile"] = profile.duplicate(true)
	var capture: Dictionary = physics.capture
	var index := int(capture.index)
	var number := str(sequence[index])
	capture["number"] = number
	physics["winning_index"] = index
	return {
		"spin_id": "roulette_%d_%d_%d" % [int(table.get("spin_count", 0)) + 1, int(launch.launch_nonce), index],
		"winning_number": number, "winning_index": index, "winning_color": _roulette_color(number),
		"drop_time": physics.drop_time, "drop_angle": physics.drop.ball_angle,
		"deflector_index": physics.deflector_index, "physics": physics, "trajectory": trajectory,
	}


func _apply_table_wheel_bias(spin: Dictionary, table: Dictionary, rng: RngStream, modifiers: Array = []) -> Dictionary:
	var bias := _normalize_wheel_bias(table.get("wheel_bias", {}), table)
	var target := _sample_biased_winning_number(table, bias, rng, modifiers)
	var result := _align_rotor(spin, table, target, "bias")
	result["wheel_bias_applied"] = str(bias.get("id", ""))
	return result


func _sample_biased_winning_number(table: Dictionary, bias_value: Variant, rng: RngStream, modifiers: Array = []) -> String:
	var bias := _normalize_wheel_bias(bias_value, table)
	var sequence := _wheel_sequence(table)
	if sequence.is_empty():
		return ""
	var green_numbers := _green_numbers(table)
	# Only trusted game effects supply factors. Keep the historical draws for
	# standard tables, including when an effect changes only the physical model.
	var factors: Array = []
	for modifier in modifiers:
		var weights := _dict_ref(_dict_ref(modifier).get("pocket_multipliers", {}))
		if not weights.is_empty():
			factors.append(weights)
	if not factors.is_empty():
		var weighted := _sample_modified_pocket(sequence, green_numbers, bias, factors, rng)
		if not weighted.is_empty():
			return weighted
	if str(bias.get("type", "")) == "green_magnet":
		var total_weight := sequence.size() + green_numbers.size() * (WHEEL_BIAS_GREEN_MULTIPLIER - 1)
		var roll := rng.randi_range(0, maxi(0, total_weight - 1))
		for number_value in sequence:
			var number := str(number_value)
			var weight := WHEEL_BIAS_GREEN_MULTIPLIER if green_numbers.has(number) else 1
			if roll < weight:
				return number
			roll -= weight
		return str(sequence[sequence.size() - 1])
	if rng.randi_range(1, sequence.size()) <= green_numbers.size():
		return str(rng.pick(green_numbers, green_numbers[0]))
	var favored_numbers := _numbers_for_bias_bet(str(bias.get("favored_bet", "red")))
	var opposed_numbers := _numbers_for_bias_bet(str(bias.get("opposed_bet", "black")))
	var pool := favored_numbers if rng.randi_range(1, 100) <= WHEEL_BIAS_FAVORED_PERCENT else opposed_numbers
	return str(rng.pick(pool, pool[0] if not pool.is_empty() else sequence[0]))


func _sample_modified_pocket(sequence: Array, green: Array, bias: Dictionary, factors: Array, rng: RngStream) -> String:
	# Base weight is one for each ordinary pocket. A 60/40 lean is 1.2 vs 0.8,
	# leaving zero's share unchanged. Additional effects multiply before sampling.
	var magnet := str(bias.type) == "green_magnet"
	var favored := _numbers_for_bias_bet(str(bias.favored_bet))
	var cumulative := PackedFloat64Array()
	var total := 0.0
	for number in sequence:
		var weight := 1.0
		if green.has(number):
			if magnet:
				weight = WHEEL_BIAS_GREEN_MULTIPLIER
		elif not magnet:
			var side := WHEEL_BIAS_FAVORED_PERCENT if favored.has(number) else 100 - WHEEL_BIAS_FAVORED_PERCENT
			weight = side / 50.0
		for factor in factors:
			weight *= maxf(0.0, float(factor.get(number, 1.0)))
		total += weight
		cumulative.append(total)
	if total <= 0.0 or not is_finite(total):
		return ""
	var roll := total * float(rng.randi_range(0, 999999)) / 1000000.0
	for i in range(sequence.size()):
		if roll < cumulative[i]:
			return str(sequence[i])
	return ""


func _green_numbers(table: Dictionary) -> Array:
	return ["0"] if int(_table_rules(table).get("zero_count", 2)) == 1 else ["0", "00"]


func _numbers_for_bias_bet(bet_type: String) -> Array:
	match bet_type:
		"red":
			return RED_NUMBERS.duplicate(true)
		"black":
			return BLACK_NUMBERS.duplicate(true)
		"low":
			return _range_strings(1, 18)
		"high":
			return _range_strings(19, 36)
		"even":
			return _even_numbers()
		"odd":
			return _odd_numbers()
	return []


func _sample_launch_conditions(profile: Dictionary, rng: RngStream) -> Dictionary:
	return {
		"launch_nonce": rng.randi_range(100000, 999999),
		"ball_angle0": _rng_float(rng, 0.0, TAU),
		"rotor_angle0": _rng_float(rng, 0.0, TAU),
		"ball_omega0": _rng_float(rng, float(profile.get("ball_initial_omega_min", 18.0)), float(profile.get("ball_initial_omega_max", 22.0))),
		"rotor_omega0": _rng_float(rng, float(profile.get("rotor_initial_omega_min", -3.2)), float(profile.get("rotor_initial_omega_max", -2.2))),
		"ball_decel": _rng_float(rng, float(profile.get("ball_angular_decel_min", 0.86)), float(profile.get("ball_angular_decel_max", 1.16))),
		"rotor_decel": float(profile.get("rotor_angular_decel", 0.018)),
	}


func _roulette_bet_targets(table: Dictionary) -> Array:
	return _copy_bet_targets(_roulette_bet_targets_cached(table))


func _roulette_bet_targets_cached(table: Dictionary) -> Array:
	var key := _roulette_bet_target_cache_key(table)
	if not bet_targets_cache.has(key):
		bet_targets_cache[key] = _build_roulette_bet_targets(key == "american_double_zero:2")
	return bet_targets_cache.get(key, [])


func _roulette_bet_target_cache_key(table: Dictionary) -> String:
	var rules_value: Variant = table.get("rules", {})
	var zero_count := 2
	if typeof(rules_value) == TYPE_DICTIONARY:
		zero_count = 1 if str(table.get("variant", "american_double_zero")) == "european_single_zero" else int((rules_value as Dictionary).get("zero_count", 2))
	if str(table.get("variant", "american_double_zero")) == "european_single_zero":
		zero_count = 1
	return "%s:%d" % [str(table.get("variant", "american_double_zero")), zero_count]


func _build_roulette_bet_targets(american: bool) -> Array:
	var targets: Array = []
	targets.append(_bet_target("straight", ["0"], 35, "0", (ZERO_RECT if american else SINGLE_ZERO_RECT).grow(-5), "inside"))
	if american:
		targets.append(_bet_target("straight", ["00"], 35, "00", DOUBLE_ZERO_RECT.grow(-5), "inside"))
	for number in range(1, 37):
		targets.append(_bet_target("straight", [str(number)], 35, str(number), _number_cell(number).grow(-4), "inside"))
	for row in range(12):
		var base := row * 3 + 1
		targets.append(_bet_target("street", [str(base), str(base + 1), str(base + 2)], 11, "%d-%d-%d" % [base, base + 1, base + 2], Rect2(GRID_RECT.position.x + float(row) * CELL_W + 4, LINE_BET_Y, CELL_W - 8, LINE_BET_H), "inside"))
	for row in range(11):
		var base := row * 3 + 1
		var nums: Array = []
		for n in range(base, base + 6):
			nums.append(str(n))
		targets.append(_bet_target("six_line", nums, 5, "%d-%d" % [base, base + 5], Rect2(GRID_RECT.position.x + float(row + 1) * CELL_W - 6, LINE_BET_Y, 12, LINE_BET_H), "inside"))
	for row in range(12):
		var base := row * 3 + 1
		targets.append(_bet_target("split", [str(base), str(base + 1)], 17, "%d/%d" % [base, base + 1], _split_rect(base, base + 1), "inside"))
		targets.append(_bet_target("split", [str(base + 1), str(base + 2)], 17, "%d/%d" % [base + 1, base + 2], _split_rect(base + 1, base + 2), "inside"))
	for row in range(11):
		for col in range(3):
			var n := row * 3 + col + 1
			targets.append(_bet_target("split", [str(n), str(n + 3)], 17, "%d/%d" % [n, n + 3], _split_rect(n, n + 3), "inside"))
	for row in range(11):
		for col in range(2):
			var n := row * 3 + col + 1
			targets.append(_bet_target("corner", [str(n), str(n + 1), str(n + 3), str(n + 4)], 8, "%d/%d/%d/%d" % [n, n + 1, n + 3, n + 4], _corner_rect(n), "inside"))
	targets.append(_bet_target("trio", ["0", "1", "2"], 11, "0/1/2", Rect2(GRID_LEFT - 14, 220, 18, 14), "inside"))
	if american:
		targets.append(_bet_target("split", ["0", "00"], 17, "0/00", Rect2(GRID_LEFT - 44, 205, 28, 10), "inside"))
		targets.append(_bet_target("trio", ["0", "00", "2"], 11, "0/00/2", Rect2(GRID_LEFT - 14, 203, 18, 14), "inside"))
		targets.append(_bet_target("trio", ["00", "2", "3"], 11, "00/2/3", Rect2(GRID_LEFT - 14, 186, 18, 14), "inside"))
		targets.append(_bet_target("top_line", ["0", "00", "1", "2", "3"], 6, "0/00/1/2/3", Rect2(GRID_LEFT - 46, LINE_BET_Y, 44, LINE_BET_H), "inside"))
	else:
		targets.append(_bet_target("first_four", ["0", "1", "2", "3"], 8, "0/1/2/3", Rect2(GRID_LEFT - 46, LINE_BET_Y, 44, LINE_BET_H), "inside"))
	_add_outside_targets(targets)
	return targets


func _copy_bet_targets(targets: Array) -> Array:
	var result: Array = []
	for target_value in targets:
		if typeof(target_value) == TYPE_DICTIONARY:
			result.append((target_value as Dictionary).duplicate(true))
	return result


func _add_outside_targets(targets: Array) -> void:
	targets.append(_bet_target("dozen", _range_strings(1, 12), 2, "1st 12", Rect2(GRID_LEFT, OUTSIDE_Y, 120, 28), "outside"))
	targets.append(_bet_target("dozen", _range_strings(13, 24), 2, "2nd 12", Rect2(GRID_LEFT + 120, OUTSIDE_Y, 120, 28), "outside"))
	targets.append(_bet_target("dozen", _range_strings(25, 36), 2, "3rd 12", Rect2(GRID_LEFT + 240, OUTSIDE_Y, 120, 28), "outside"))
	targets.append(_bet_target("low", _range_strings(1, 18), 1, "1-18", Rect2(GRID_LEFT, OUTSIDE_Y + 32, 60, 28), "outside"))
	targets.append(_bet_target("even", _even_numbers(), 1, "EVEN", Rect2(GRID_LEFT + 60, OUTSIDE_Y + 32, 60, 28), "outside"))
	targets.append(_bet_target("red", RED_NUMBERS.duplicate(true), 1, "RED", Rect2(GRID_LEFT + 120, OUTSIDE_Y + 32, 60, 28), "outside"))
	targets.append(_bet_target("black", BLACK_NUMBERS.duplicate(true), 1, "BLACK", Rect2(GRID_LEFT + 180, OUTSIDE_Y + 32, 60, 28), "outside"))
	targets.append(_bet_target("odd", _odd_numbers(), 1, "ODD", Rect2(GRID_LEFT + 240, OUTSIDE_Y + 32, 60, 28), "outside"))
	targets.append(_bet_target("high", _range_strings(19, 36), 1, "19-36", Rect2(GRID_LEFT + 300, OUTSIDE_Y + 32, 60, 28), "outside"))
	targets.append(_bet_target("column", _column_numbers(0), 2, "2 TO 1", Rect2(GRID_RECT.end.x, GRID_RECT.end.y - CELL_H, 46, CELL_H), "outside"))
	targets.append(_bet_target("column", _column_numbers(1), 2, "2 TO 1", Rect2(GRID_RECT.end.x, GRID_RECT.position.y + CELL_H, 46, CELL_H), "outside"))
	targets.append(_bet_target("column", _column_numbers(2), 2, "2 TO 1", Rect2(GRID_RECT.end.x, GRID_RECT.position.y, 46, CELL_H), "outside"))


func _bet_target(type: String, numbers: Array, payout: int, label: String, rect: Rect2, family: String) -> Dictionary:
	var normalized_numbers := _string_array(numbers)
	return {
		"id": _canonical_bet_id(type, normalized_numbers),
		"type": type,
		"numbers": normalized_numbers,
		"stake": 0,
		"payout": payout,
		"label": label,
		"family": family,
		"origin": "layout",
		"rect": _rect_to_dict(rect),
		"placement": _vector_to_dict(rect.get_center()),
	}


func _validate_roulette_bets(bets: Array, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if bets.is_empty():
		return {"ok": false, "message": "Place chips on the layout before the spin."}
	var rules := _table_rules(table)
	var total := _total_wager(bets)
	if total <= 0:
		return {"ok": false, "message": "No roulette chips are at risk."}
	var max_table := int(rules.get("table_max", 100))
	if total > max_table:
		return {"ok": false, "message": "That exceeds the table maximum."}
	var bankroll := maxi(0, run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else total)
	if total > bankroll:
		return {"ok": false, "message": "You do not have enough bankroll for those roulette chips."}
	var outside_min := int(rules.get("outside_min_each", 1))
	var inside_total := 0
	for bet_value in bets:
		if typeof(bet_value) != TYPE_DICTIONARY:
			continue
		var bet: Dictionary = bet_value
		var stake := int(bet.get("stake", 0))
		if stake <= 0:
			return {"ok": false, "message": "Roulette bets must have positive chips."}
		if str(bet.get("family", "inside")) == "inside":
			inside_total += stake
		elif stake < outside_min:
			return {"ok": false, "message": "Outside bets must meet the outside minimum."}
	var inside_min := int(rules.get("inside_min_total", 1))
	if inside_total > 0 and inside_total < inside_min:
		return {"ok": false, "message": "Inside bets must meet the inside minimum."}
	var room_ceiling := _roulette_room_ceiling(environment, max_table)
	if room_ceiling > 0 and total > room_ceiling:
		return {"ok": false, "message": "This room's stake ceiling will not cover those chips."}
	return {"ok": true}


func _settle_roulette_bets(winning_number: String, bets: Array, table: Dictionary) -> Array:
	var results: Array = []
	var color := _roulette_color(winning_number)
	var rules := _table_rules(table)
	var la_partage_enabled := bool(rules.get("la_partage", false))
	for bet_value in bets:
		if typeof(bet_value) != TYPE_DICTIONARY:
			continue
		var bet: Dictionary = bet_value
		var numbers := _string_array(bet.get("numbers", []))
		var stake := maxi(0, int(bet.get("stake", 0)))
		var payout := maxi(0, int(bet.get("payout", 0)))
		var won := numbers.has(winning_number)
		# Return the stake separately from net settlement.
		var stake_return := stake if won else 0
		var payout_profit := stake * payout if won else 0
		if not won and _is_zero(winning_number) and la_partage_enabled and str(bet.get("family", "")) == "outside" and payout == 1:
			stake_return = int(floor(float(stake) * 0.5))
		var gross_return := stake_return + payout_profit
		var bankroll_delta := gross_return - stake
		var celebration_score := _roulette_celebration_score(bet, won)
		results.append({
			"id": str(bet.get("id", "")),
			"type": str(bet.get("type", "")),
			"label": str(bet.get("label", "")),
			"numbers": numbers,
			"stake": stake,
			"payout": payout,
			"stake_return": stake_return,
			"payout_profit": payout_profit,
			"gross_return": gross_return,
			"won": won,
			"winning_number": winning_number,
			"winning_color": color,
			"bankroll_delta": bankroll_delta,
			"celebration_score": celebration_score,
			"detail": "wins %d to 1" % payout if won else "zero half-loss" if bankroll_delta > -stake else "loses",
		})
	return results


func _roulette_celebration_score(bet: Dictionary, won: bool) -> int:
	if not won:
		return 0
	var payout := maxi(0, int(bet.get("payout", 0)))
	var stake := maxi(1, int(bet.get("stake", 1)))
	return clampi(payout * 2 + int(round(log(float(stake) + 1.0) / log(2.0))), 1, 100)


func _record_revealed_bias_exploitation(table: Dictionary, bets: Array, winning_number: String) -> Dictionary:
	var read := _copy_dict(table.get("bias_read", {}))
	if not bool(read.get("applied", false)):
		return {}
	var bias := _normalize_wheel_bias(table.get("wheel_bias", {}), table)
	if not _bets_exploit_bias_win(bets, winning_number, bias, table):
		return {}
	var exploit_wins := clampi(int(table.get("bias_exploit_wins", 0)) + 1, 1, 1000000)
	table["bias_exploit_wins"] = exploit_wins
	var heat := 0
	if exploit_wins > 1:
		heat = mini(WHEEL_BIAS_EXPLOIT_HEAT_CAP, 1 << mini(6, exploit_wins - 1))
	return {
		"bias_id": str(bias.get("id", "")),
		"favored_bet": str(bias.get("favored_bet", "")),
		"favored_label": str(bias.get("favored_label", "the wheel's tell")),
		"exploit_wins": exploit_wins,
		"heat": heat,
	}


func _bets_exploit_bias_win(bets: Array, winning_number: String, bias: Dictionary, table: Dictionary) -> bool:
	if str(bias.get("type", "")) == "green_magnet":
		var green_numbers := _green_numbers(table)
		if not green_numbers.has(winning_number):
			return false
		for bet_value in bets:
			if typeof(bet_value) != TYPE_DICTIONARY:
				continue
			var numbers := _string_array((bet_value as Dictionary).get("numbers", []))
			if numbers.has(winning_number) and not numbers.is_empty() and _all_numbers_in_pool(numbers, green_numbers):
				return true
		return false
	var favored_bet := str(bias.get("favored_bet", ""))
	if not _numbers_for_bias_bet(favored_bet).has(winning_number):
		return false
	for bet_value in bets:
		if typeof(bet_value) == TYPE_DICTIONARY and str((bet_value as Dictionary).get("type", "")) == favored_bet:
			return true
	return false


func _all_numbers_in_pool(numbers: Array, pool: Array) -> bool:
	for number in numbers:
		if not pool.has(str(number)):
			return false
	return true


func _select_chip_command(index: int, state: Dictionary, table: Dictionary) -> Dictionary:
	var denoms := _chip_denominations(table)
	var chip: int = int(denoms[clampi(index, 0, denoms.size() - 1)])
	state["selected_chip"] = chip
	state["selected_stake"] = chip
	return GameModule.surface_command({
		"handled": true,
		"ui_state": state,
		"set_stake": chip,
		"selected_index": index,
		"message": "$%d roulette chip selected." % chip,
	})


func _place_bet_command(index: int, state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var targets := _roulette_bet_targets_cached(table)
	if index < 0 or index >= targets.size():
		return _message_command(state, "That roulette space is not available.")
	var target: Dictionary = targets[index]
	var bets := _bet_array(state.get("roulette_bets", []))
	var chip := maxi(1, int(state.get("selected_chip", _chip_denominations(table)[0])))
	if str(target.get("family", "")) == "outside":
		var rules := _table_rules(table)
		var current_total := _total_wager(bets)
		var outside_min := int(rules.get("outside_min_each", 1))
		if chip < outside_min:
			var bankroll_room := maxi(0, (run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else chip) - current_total)
			var table_room := maxi(0, int(rules.get("table_max", 100)) - current_total)
			var room_cap := mini(bankroll_room, table_room)
			var room_ceiling := _roulette_room_ceiling(environment, int(rules.get("table_max", 100)))
			if room_ceiling > 0:
				room_cap = mini(room_cap, maxi(0, room_ceiling - current_total))
			if room_cap >= outside_min:
				chip = outside_min
			else:
				return _message_command(state, "That outside bet cannot meet the table minimum.")
	var placed := false
	for i in range(bets.size()):
		var bet: Dictionary = bets[i]
		if str(bet.get("id", "")) == str(target.get("id", "")):
			bet["stake"] = int(bet.get("stake", 0)) + chip
			bets[i] = bet
			placed = true
			break
	if not placed:
		var next_bet := target.duplicate(true)
		next_bet["stake"] = chip
		bets.append(next_bet)
	var validation := _validate_roulette_bets(bets, table, run_state, environment)
	if not bool(validation.get("ok", false)):
		return _message_command(state, str(validation.get("message", "Those chips cannot stay on the layout.")))
	_push_undo_state(state)
	state["roulette_bets"] = bets
	state["selected_chip"] = chip
	state["selected_stake"] = chip
	state["roulette_focused_stack_id"] = str(target.get("id", ""))
	state.erase("table_social_alignment")
	return GameModule.surface_command({
		"handled": true,
		"ui_state": state,
		"set_stake": chip,
		"selected_index": index,
		"surface_audio_cue": "roulette_chip_place",
		"surface_audio_context": {"action": "roulette_bet", "index": index},
		"message": "$%d on %s." % [chip, str(target.get("label", "roulette"))],
	})


func _patron_focus_command(index: int, state: Dictionary, table: Dictionary) -> Dictionary:
	var patrons := _dictionary_array(table.get("patrons", []))
	var visible_count := mini(patrons.size(), MAX_VISIBLE_PATRONS)
	if index < 0 or index >= visible_count:
		return _message_command(state, "That roulette player is no longer seated.")
	var patron: Dictionary = patrons[index]
	var wager := _patron_roulette_wager(patron, table, index)
	state["focused_patron_index"] = index
	state["selected_patron_index"] = index
	state["selected_surface_action"] = "roulette_patron_focus"
	var wager_label := str(wager.get("label", "the layout")) if not wager.is_empty() else "the rail"
	return GameModule.surface_command({
		"handled": true,
		"ui_state": state,
		"selected_index": index,
		"preserve_surface_ui_state": true,
		"message": "%s is watching %s. Choose WITH to follow their bet or FADE to oppose it." % [str(patron.get("name", "Patron")), wager_label],
	})


func _patron_wager_quotes(state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var focused_index := _focused_patron_index(state, _dictionary_array(table.get("patrons", [])))
	if focused_index < 0:
		return {}
	var quotes: Dictionary = {}
	for direction in ["with", "fade"]:
		var proposal := _patron_bet_proposal(focused_index + (100 if direction == "fade" else 0), state, table, run_state, environment)
		quotes[direction] = {
			"ok": bool(proposal.get("ok", false)),
			"stake": int(proposal.get("stake", 0)),
			"message": str(proposal.get("message", "")),
			"target_id": str(proposal.get("bet_id", "")),
			"target_label": str(proposal.get("target_label", "")),
		}
	return quotes


func _patron_bet_proposal(index: int, state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var fade := index >= 100
	var patron_index := index % 100
	var patrons := _dictionary_array(table.get("patrons", []))
	if patron_index < 0 or patron_index >= patrons.size():
		return {"ok": false, "message": "That roulette player is no longer seated."}
	var patron: Dictionary = patrons[patron_index]
	var source_target := _patron_roulette_wager(patron, table, patron_index)
	if source_target.is_empty():
		return {"ok": false, "message": "That player's roulette action is not on the layout."}
	var target := _roulette_fade_target(source_target, table, patron_index) if fade else source_target
	if target.is_empty():
		return {"ok": false, "message": "There is no legal opposing bet for that wager."}
	var bets := _bet_array(state.get("roulette_bets", []))
	var rules := _table_rules(table)
	var wager := maxi(1, int(source_target.get("patron_stake", source_target.get("stake", 1))))
	var bankroll_room := maxi(0, (run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else wager) - _total_wager(bets))
	var table_room := maxi(0, int(rules.get("table_max", 100)) - _total_wager(bets))
	var chip := mini(wager, mini(bankroll_room, table_room))
	if chip <= 0:
		return {"ok": false, "message": "No bankroll left to take that social roulette action."}
	if str(target.get("family", "")) == "outside":
		var outside_min := int(rules.get("outside_min_each", 1))
		if chip < outside_min:
			if mini(bankroll_room, table_room) >= outside_min:
				chip = outside_min
			else:
				return {"ok": false, "message": "That outside bet cannot meet the table minimum."}
	var placed := false
	for i in range(bets.size()):
		var bet: Dictionary = bets[i]
		if str(bet.get("id", "")) == str(target.get("id", "")):
			bet["stake"] = int(bet.get("stake", 0)) + chip
			bets[i] = bet
			placed = true
			break
	if not placed:
		var next_bet := target.duplicate(true)
		next_bet["stake"] = chip
		bets.append(next_bet)
	var validation := _validate_roulette_bets(bets, table, run_state, environment)
	if not bool(validation.get("ok", false)):
		return {"ok": false, "message": str(validation.get("message", "Those social roulette chips cannot stay on the layout."))}
	return {
		"ok": true, "bets": bets, "stake": chip, "fade": fade,
		"patron_index": patron_index,
		"patron_id": str(patron.get("id", "patron_%d" % patron_index)),
		"patron_name": str(patron.get("name", "Patron")),
		"source_bet": str(source_target.get("id", "")),
		"bet_id": str(target.get("id", "")),
		"target_label": str(target.get("label", "roulette")),
	}


func _patron_bet_command(index: int, state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var proposal := _patron_bet_proposal(index, state, table, run_state, environment)
	if not bool(proposal.get("ok", false)):
		return _message_command(state, str(proposal.get("message", "Those social roulette chips cannot stay on the layout.")))
	var chip := int(proposal.get("stake", 0))
	var patron_index := int(proposal.get("patron_index", -1))
	var fade := bool(proposal.get("fade", false))
	_push_undo_state(state)
	state["roulette_bets"] = proposal.get("bets", [])
	state["table_social_alignment"] = {
		"game": "roulette",
		"patron_id": str(proposal.get("patron_id", "")),
		"patron_name": str(proposal.get("patron_name", "Patron")),
		"stance": "against" if fade else "with",
		"source_bet": str(proposal.get("source_bet", "")),
		"bet_id": str(proposal.get("bet_id", "")),
		"stake": chip,
	}
	return GameModule.surface_command({
		"handled": true,
		"ui_state": state,
		"set_stake": chip,
		"selected_index": patron_index,
		"surface_audio_cue": "roulette_chip_place",
		"surface_audio_context": {"action": "roulette_patron_bet", "index": patron_index},
		"message": "%s %s: $%d on %s." % ["Fading" if fade else "Following", str(proposal.get("patron_name", "Patron")), chip, str(proposal.get("target_label", "roulette"))],
	})


func _patron_roulette_wager(patron: Dictionary, table: Dictionary, seat_index: int = 0) -> Dictionary:
	var targets := _roulette_bet_targets_cached(table)
	var style := str(patron.get("bet_style", "outside_red"))
	var target := {}
	match style:
		"outside_red":
			target = _roulette_target_for_type_numbers(targets, "red", RED_NUMBERS)
		"columns":
			target = _roulette_target_for_type_numbers(targets, "column", _column_numbers(seat_index % 3))
		"favorite_17":
			target = _roulette_target_for_type_numbers(targets, "straight", ["17"])
		"dozens":
			var dozen_start := 1 + (seat_index % 3) * 12
			target = _roulette_target_for_type_numbers(targets, "dozen", _range_strings(dozen_start, dozen_start + 11))
		"chaotic_spread":
			target = _roulette_target_for_type_numbers(targets, "odd", _odd_numbers()) if seat_index % 2 == 0 else _roulette_target_for_type_numbers(targets, "black", BLACK_NUMBERS)
		_:
			target = _roulette_target_for_type_numbers(targets, "red", RED_NUMBERS)
	if target.is_empty():
		return {}
	target = target.duplicate(true)
	target["patron_stake"] = maxi(1, int(patron.get("cosmetic_bet", maxi(1, int(patron.get("chip_stack", 25)) / 4))))
	return target


func _roulette_fade_target(source_target: Dictionary, table: Dictionary, seat_index: int = 0) -> Dictionary:
	var targets := _roulette_bet_targets_cached(table)
	var source_type := str(source_target.get("type", ""))
	match source_type:
		"red":
			return _roulette_target_for_type_numbers(targets, "black", BLACK_NUMBERS)
		"black":
			return _roulette_target_for_type_numbers(targets, "red", RED_NUMBERS)
		"odd":
			return _roulette_target_for_type_numbers(targets, "even", _even_numbers())
		"even":
			return _roulette_target_for_type_numbers(targets, "odd", _odd_numbers())
		"low":
			return _roulette_target_for_type_numbers(targets, "high", _range_strings(19, 36))
		"high":
			return _roulette_target_for_type_numbers(targets, "low", _range_strings(1, 18))
		"dozen":
			var nums: Array = _string_array(source_target.get("numbers", []))
			var next_start: int = 25 if nums.has("1") else 1 if nums.has("25") else 1
			return _roulette_target_for_type_numbers(targets, "dozen", _range_strings(next_start, next_start + 11))
		"column":
			return _roulette_target_for_type_numbers(targets, "column", _column_numbers((seat_index + 1) % 3))
		"straight":
			var nums: Array = _string_array(source_target.get("numbers", []))
			var number: String = str(nums[0]) if not nums.is_empty() else "17"
			var color := _roulette_color(number)
			if color == "red":
				return _roulette_target_for_type_numbers(targets, "black", BLACK_NUMBERS)
			if color == "black":
				return _roulette_target_for_type_numbers(targets, "red", RED_NUMBERS)
			return _roulette_target_for_type_numbers(targets, "high", _range_strings(19, 36))
		_:
			return _roulette_target_for_type_numbers(targets, "black", BLACK_NUMBERS)


func _roulette_target_for_type_numbers(targets: Array, type: String, numbers: Array) -> Dictionary:
	var target_id := _canonical_bet_id(type, _string_array(numbers))
	for target_value in targets:
		var target: Dictionary = target_value
		if str(target.get("id", "")) == target_id:
			return target
	return {}


func _roulette_bets_include_id(bets: Array, id: String) -> bool:
	for bet_value in bets:
		if typeof(bet_value) == TYPE_DICTIONARY and str((bet_value as Dictionary).get("id", "")) == id:
			return int((bet_value as Dictionary).get("stake", 0)) > 0
	return false


func _apply_patron_rapport_after_roulette(table: Dictionary, session: Dictionary, bets: Array, winning_number: String) -> void:
	var patrons := _dictionary_array(table.get("patrons", []))
	if patrons.is_empty():
		return
	var alignment := _copy_dict(session.get("table_social_alignment", {}))
	for i in range(patrons.size()):
		var patron: Dictionary = patrons[i]
		var source_target := _patron_roulette_wager(patron, table, i)
		var fade_target := _roulette_fade_target(source_target, table, i)
		var same := not source_target.is_empty() and _roulette_bets_include_id(bets, str(source_target.get("id", "")))
		var against := not fade_target.is_empty() and _roulette_bets_include_id(bets, str(fade_target.get("id", "")))
		var delta := 0
		if same:
			delta += 2
		if against:
			delta -= 2
		if str(alignment.get("patron_id", "")) == str(patron.get("id", "patron_%d" % i)):
			delta += 4 if str(alignment.get("stance", "")) == "with" else -4
		if delta != 0:
			var patron_won := _string_array(source_target.get("numbers", [])).has(winning_number)
			if patron_won and same:
				delta += 1
			if patron_won and against:
				delta -= 1
			patron["rapport"] = clampi(int(patron.get("rapport", 50)) + delta, 0, 100)
			patron["last_social_delta"] = delta
			patron["last_social_stance"] = "with" if delta > 0 else "against"
		else:
			patron["last_social_delta"] = 0
			patron["last_social_stance"] = "neutral"
		patrons[i] = patron
	table["patrons"] = patrons


func _clear_bets_command(state: Dictionary) -> Dictionary:
	var bets := _bet_array(state.get("roulette_bets", []))
	if bets.is_empty():
		return _message_command(state, "The layout is already clear.")
	_push_undo_state(state)
	state["roulette_bets"] = []
	state.erase("table_social_alignment")
	return GameModule.surface_command({"handled": true, "ui_state": state, "message": "The croupier clears your unspun chips."})


func _remove_bet_chip_command(index: int, state: Dictionary, table: Dictionary) -> Dictionary:
	var bets := _bet_array(state.get("roulette_bets", []))
	if bets.is_empty():
		return _message_command(state, "There is no pending roulette chip to remove.")
	var remove_index := index if index >= 0 and index < bets.size() else -1
	if remove_index < 0:
		var focused_id := str(state.get("roulette_focused_stack_id", ""))
		for bet_index in range(bets.size()):
			if str((bets[bet_index] as Dictionary).get("id", "")) == focused_id:
				remove_index = bet_index
				break
	if remove_index < 0:
		return _message_command(state, "Focus a named roulette stack before removing a chip.")
	var bet: Dictionary = bets[remove_index]
	var selected_chip := maxi(1, int(state.get("selected_chip", _chip_denominations(table)[0])))
	var removed := mini(selected_chip, maxi(0, int(bet.get("stake", 0))))
	var remaining := int(bet.get("stake", 0)) - removed
	var minimum := int(_table_rules(table).get("outside_min_each", 1)) if str(bet.get("family", "")) == "outside" else 1
	if remaining > 0 and remaining < minimum:
		removed += remaining
		remaining = 0
	_push_undo_state(state)
	if remaining <= 0:
		bets.remove_at(remove_index)
		state["roulette_focused_stack_id"] = str((bets[mini(remove_index, bets.size() - 1)] as Dictionary).get("id", "")) if not bets.is_empty() else ""
	else:
		bet["stake"] = remaining
		bets[remove_index] = bet
	state["roulette_bets"] = bets
	state.erase("table_social_alignment")
	return GameModule.surface_command({
		"handled": true,
		"ui_state": state,
		"surface_audio_cue": "roulette_chip_lift",
		"message": "$%d removed from %s; no other stack changed." % [removed, str(bet.get("label", "roulette"))],
	})


func _undo_bets_command(state: Dictionary) -> Dictionary:
	var undo_stack := _copy_array(state.get("roulette_undo_stack", []))
	if undo_stack.is_empty():
		return _message_command(state, "No roulette bet to undo.")
	state["roulette_bets"] = _pop_undo_state(state)
	state.erase("table_social_alignment")
	return GameModule.surface_command({"handled": true, "ui_state": state, "message": "Last roulette chip move undone."})


func _rebet_command(state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var rebet := _roulette_rebet_layout(state, table)
	if rebet.is_empty():
		return _message_command(state, "No previous roulette bet to repeat.")
	var validation := _validate_roulette_bets(rebet, table, run_state, environment)
	if not bool(validation.get("ok", false)):
		return _message_command(state, str(validation.get("message", "The previous roulette bet will not fit this table.")))
	_push_undo_state(state)
	state["roulette_bets"] = rebet.duplicate(true)
	state.erase("table_social_alignment")
	return GameModule.surface_command({"handled": true, "ui_state": state, "message": "Previous roulette layout repeated."})


func _double_bets_command(state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var bets := _bet_array(state.get("roulette_bets", []))
	if bets.is_empty():
		return _message_command(state, "Place roulette chips before doubling.")
	var doubled: Array = []
	for bet_value in bets:
		var bet: Dictionary = (bet_value as Dictionary).duplicate(true)
		bet["stake"] = int(bet.get("stake", 0)) * 2
		doubled.append(bet)
	var validation := _validate_roulette_bets(doubled, table, run_state, environment)
	if not bool(validation.get("ok", false)):
		return _message_command(state, str(validation.get("message", "Doubling would exceed the table or bankroll.")))
	_push_undo_state(state)
	state["roulette_bets"] = doubled
	return GameModule.surface_command({"handled": true, "ui_state": state, "message": "All roulette bets doubled."})


func _max_bet_command(state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var denoms := _chip_denominations(table)
	var max_chip := int(denoms[denoms.size() - 1])
	max_chip = mini(max_chip, maxi(1, _roulette_room_ceiling(environment, max_chip)))
	if run_state != null:
		max_chip = mini(max_chip, maxi(1, run_state.wager_capacity_for_game(get_id(), environment)))
	state["selected_chip"] = max_chip
	state["selected_stake"] = max_chip
	return GameModule.surface_command({"handled": true, "ui_state": state, "set_stake": max_chip, "message": "$%d roulette chip selected." % max_chip})


func _spin_command(state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary, confirm_requested: bool) -> Dictionary:
	var bets := _bet_array(state.get("roulette_bets", []))
	var sit_out := bets.is_empty()
	if not sit_out:
		var validation := _validate_roulette_bets(bets, table, run_state, environment)
		if not bool(validation.get("ok", false)):
			return _message_command(state, str(validation.get("message", "Those roulette bets cannot be placed.")))
	state["locked_bets"] = bets.duplicate(true)
	state["roulette_live"] = true
	state["roulette_sit_out"] = sit_out
	var resolving := confirm_requested or bool(state.get("roulette_spin_armed", false))
	state["roulette_spin_armed"] = not resolving
	return GameModule.surface_command({
		"handled": true,
		"ui_state": state,
		"action_id": "spin_roulette",
		"action_kind": "legal",
		"resolve": resolving,
		"skip_stake_validation": sit_out,
		"preserve_surface_ui_state": not resolving,
		"message": "No wager down. Click again to sit out this spin." if sit_out and not resolving else "Spin selected. Click again to confirm the wheel." if not resolving else "No more bets. The ball is away.",
	})


func _read_wheel_command(index: int, state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary, confirm_requested: bool) -> Dictionary:
	var challenge := _normalized_wheel_read_challenge(state.get("wheel_read_challenge", {}))
	var selected := str(state.get("selected_action_id", "")) == WHEEL_READ_ACTION_ID and str(state.get("selected_action_kind", "")) == "cheat"
	var resolving := confirm_requested or selected or (not challenge.is_empty() and str(challenge.get("skill_grade", "")).is_empty())
	if challenge.is_empty() or not str(challenge.get("skill_grade", "")).is_empty():
		challenge = _start_wheel_read_challenge(state, table, run_state, environment)
		resolving = false
	if resolving:
		challenge["input_msec"] = GameModule.deterministic_time_msec(run_state, state)
		challenge = _grade_wheel_read_challenge(challenge)
		state["bias_read"] = _wheel_read_context_for_grade(table, challenge)
	state["wheel_read_challenge"] = challenge
	var watch := _roulette_table_watch_status(table, run_state, environment)
	var risk := "FAILURE: HEAT +%d" % int(challenge.get("base_heat", _read_wheel_heat(table, run_state)))
	if bool(watch.get("watched", false)):
		risk = "%s; WATCHED" % risk
	var message := "Wheel read armed. Stop the cyan tick on the timing marker. %s." % risk
	if resolving:
		message = _wheel_read_input_message(str(challenge.get("skill_grade", "miss")), risk)
	return GameModule.surface_command({
		"handled": true,
		"ui_state": state,
		"action_id": WHEEL_READ_ACTION_ID,
		"action_kind": "cheat",
		"resolve": resolving,
		"preserve_surface_ui_state": not resolving,
		"selected_index": index,
		"message": message,
	})


func _start_wheel_read_challenge(ui_state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var action := _action(WHEEL_READ_ACTION_ID)
	var now_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var period := maxi(600, int(action.get("skill_period_msec", 1400)))
	var perfect := int(action.get("skill_perfect_msec", 90)) + _item_effect_total("roulette_past_post_perfect_msec", run_state)
	var good := int(action.get("skill_good_msec", 220)) + _item_effect_total("roulette_past_post_good_msec", run_state)
	var close := int(action.get("skill_close_msec", 360)) + int(round(float(_item_effect_total("roulette_past_post_window_msec", run_state)) * 0.5))
	var impairment := clampi(int(run_state.drunk_level / 4), 0, 30) if run_state != null else 0
	impairment = maxi(0, impairment - _item_effect_total("skill_cheat_drunk_window_offset_msec", run_state))
	perfect = maxi(36, perfect - impairment)
	good = maxi(perfect + 48, good - impairment * 2)
	close = maxi(good + 48, close - impairment * 3)
	var windows := GameModule.normalize_skill_timing_windows(perfect, good, close, 24)
	var profile := _normalize_physics_profile(table.get("physics_profile", {}))
	var seed := "%s:%s:%s:%d:%.4f" % [
		str(run_state.seed_text if run_state != null else "roulette"),
		str(environment.get("id", "")),
		str(table.get("table_name", "roulette")),
		int(table.get("spin_count", 0)),
		float(profile.get("tilt_degrees", 0.0)),
	]
	var target_phase := int(_stable_hash(seed) % period)
	return {
		"challenge_id": "wheel_read_%d" % _stable_hash(seed),
		"meter_started_msec": now_msec,
		"meter_period_msec": period,
		"target_msec": now_msec + target_phase,
		"perfect_window_msec": int(windows.get("perfect_window_msec", perfect)),
		"good_window_msec": int(windows.get("good_window_msec", good)),
		"close_window_msec": int(windows.get("close_window_msec", close)),
		"base_heat": _read_wheel_heat(table, run_state),
		"pit_boss_watched_start": bool(_roulette_table_watch_status(table, run_state, environment).get("watched", false)),
		"item_modifiers": skill_item_modifier_badges(run_state, WHEEL_READ_ITEM_EFFECT_KEYS),
	}


func _normalized_wheel_read_challenge(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var source: Dictionary = (value as Dictionary).duplicate(true)
	var challenge_id := str(source.get("challenge_id", "")).strip_edges()
	if challenge_id.is_empty():
		return {}
	var started := maxi(0, int(source.get("meter_started_msec", 0)))
	var period := maxi(600, int(source.get("meter_period_msec", 1400)))
	var windows := GameModule.normalize_skill_timing_windows(
		int(source.get("perfect_window_msec", 90)),
		int(source.get("good_window_msec", 220)),
		int(source.get("close_window_msec", 360)),
		24
	)
	var result := {
		"challenge_id": challenge_id,
		"meter_started_msec": started,
		"meter_period_msec": period,
		"target_msec": maxi(started, int(source.get("target_msec", started))),
		"perfect_window_msec": int(windows.get("perfect_window_msec", 90)),
		"good_window_msec": int(windows.get("good_window_msec", 220)),
		"close_window_msec": int(windows.get("close_window_msec", 360)),
		"base_heat": maxi(1, int(source.get("base_heat", 8))),
		"pit_boss_watched_start": bool(source.get("pit_boss_watched_start", false)),
		"item_modifiers": _copy_array(source.get("item_modifiers", [])),
	}
	if source.has("input_msec"):
		result["input_msec"] = maxi(0, int(source.get("input_msec", 0)))
	var grade := str(source.get("skill_grade", ""))
	if ["perfect", "good", "partial", "miss", "blown"].has(grade):
		result["skill_grade"] = grade
		result["skill_accuracy"] = clampi(int(source.get("skill_accuracy", 0)), 0, 100)
		result["skill_margin_msec"] = int(source.get("skill_margin_msec", 0))
	return result


func _grade_wheel_read_challenge(value: Dictionary) -> Dictionary:
	var challenge := _normalized_wheel_read_challenge(value)
	if challenge.is_empty():
		return {}
	if not challenge.has("input_msec") or int(challenge.get("input_msec", 0)) <= 0:
		challenge["skill_grade"] = "miss"
		challenge["skill_accuracy"] = 0
		challenge["skill_margin_msec"] = 0
		return challenge
	var period := maxi(1, int(challenge.get("meter_period_msec", 1400)))
	var started := int(challenge.get("meter_started_msec", 0))
	var input_phase := (int(challenge.get("input_msec", 0)) - started) % period
	var target_phase := (int(challenge.get("target_msec", started)) - started) % period
	if input_phase < 0:
		input_phase += period
	if target_phase < 0:
		target_phase += period
	var margin := input_phase - target_phase
	var half_period := int(period / 2)
	if margin > half_period:
		margin -= period
	elif margin < -half_period:
		margin += period
	var timing := GameModule.skill_timing_grade_from_distance(
		absi(margin),
		int(challenge.get("perfect_window_msec", 90)),
		int(challenge.get("good_window_msec", 220)),
		int(challenge.get("close_window_msec", 360)),
		24
	)
	challenge["skill_grade"] = str(timing.get("skill_grade", "blown"))
	challenge["skill_accuracy"] = clampi(int(timing.get("skill_accuracy", 0)), 0, 100)
	challenge["skill_margin_msec"] = margin
	return challenge


func _wheel_read_meter(challenge: Dictionary, ui_state: Dictionary) -> Dictionary:
	if challenge.is_empty():
		return {}
	var started := int(challenge.get("meter_started_msec", 0))
	var period := maxi(1, int(challenge.get("meter_period_msec", 1400)))
	var now_msec := int(ui_state.get("surface_time_msec", started))
	var phase := (now_msec - started) % period
	var target := (int(challenge.get("target_msec", started)) - started) % period
	if phase < 0:
		phase += period
	if target < 0:
		target += period
	return {
		"progress": float(phase) / float(period),
		"target": float(target) / float(period),
		"skill_grade": str(challenge.get("skill_grade", "")),
	}


func _wheel_read_context_for_grade(table: Dictionary, challenge: Dictionary) -> Dictionary:
	var grade := str(challenge.get("skill_grade", "miss"))
	if not GameModule.skill_grade_applies(grade):
		return {
			"applied": false,
			"quality": "blown" if grade == "blown" else "miss",
			"message": "The croupier catches your stare and the wheel read gives you nothing." if grade == "blown" else "Your eyes lose the timing mark and the wheel read gives you nothing.",
		}
	var bias := _normalize_wheel_bias(table.get("wheel_bias", {}), table)
	var read := bias.duplicate(true)
	read["applied"] = true
	read["quality"] = "exact"
	if str(bias.get("type", "")) == "green_magnet":
		var green_label := "0" if _green_numbers(table).size() == 1 else "0 and 00"
		read["message"] = "TABLE READ: A hidden green magnet makes %s land twice as often as a normal pocket." % green_label
	else:
		read["message"] = "TABLE READ: On non-green spins, %s is favored %d/40 over %s." % [
			str(bias.get("favored_label", "one side")),
			int(bias.get("favored_percent", WHEEL_BIAS_FAVORED_PERCENT)),
			str(bias.get("opposed_label", "the other side")),
		]
	return read


func _wheel_read_input_message(grade: String, risk: String) -> String:
	match grade:
		"perfect":
			return "Perfect wheel read locked. The table tell is yours; no Heat gained."
		"good":
			return "Clean wheel read locked. The table tell is yours; no Heat gained."
		"partial":
			return "The timing mark just holds. The table tell is yours; no Heat gained."
		"blown":
			return "The croupier catches your stare before the tick lines up. %s." % risk
		_:
			return "The low-side tick gets away from you. %s." % risk


func _resolve_read_wheel(action_id: String, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary) -> Dictionary:
	var table := _table_state(run_state, environment)
	var challenge := _normalized_wheel_read_challenge(ui_state.get("wheel_read_challenge", {}))
	if challenge.is_empty():
		challenge = _start_wheel_read_challenge(ui_state, table, run_state, environment)
	challenge = _grade_wheel_read_challenge(challenge)
	var grade := str(challenge.get("skill_grade", "miss"))
	var read_applied := GameModule.skill_grade_applies(grade)
	var pit_boss_status := run_state.pit_boss_watch_status(environment) if run_state != null else {}
	var pit_boss_bonus := int(pit_boss_status.get("cheat_heat_bonus", 0)) if bool(pit_boss_status.get("active", false)) else 0
	var base_suspicion_delta := 0 if read_applied else WHEEL_READ_FAILED_HEAT
	var suspicion_delta := base_suspicion_delta
	var security_pressure: Dictionary = run_state.security_action_pressure("cheat", 0, run_state.suspicion_level() + suspicion_delta) if run_state != null and suspicion_delta > 0 else {}
	var bankroll_delta := int(security_pressure.get("bankroll_delta", 0))
	var read := _wheel_read_context_for_grade(table, challenge)
	if read_applied:
		table["bias_read"] = read.duplicate(true)
		_update_environment_table(environment, table)
	var message := str(read.get("message", "Your wheel read breaks down."))
	if suspicion_delta > 0:
		message = "%s Heat +%d." % [message, suspicion_delta]
	var pit_boss_summary := str(pit_boss_status.get("summary", "")) if bool(pit_boss_status.get("active", false)) else ""
	if not pit_boss_summary.is_empty():
		message = "%s %s" % [message, pit_boss_summary]
	var table_pressure := _roulette_pressure_message(table, pit_boss_status)
	if not table_pressure.is_empty():
		message = "%s %s" % [message, table_pressure]
	if not str(security_pressure.get("message", "")).is_empty():
		message = "%s %s" % [message, str(security_pressure.get("message", ""))]
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = bankroll_delta
	deltas["suspicion_delta"] = suspicion_delta
	deltas["messages"] = [message]
	deltas["story_log"] = [{
		"type": "game_action",
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "cheat",
		"bankroll_delta": bankroll_delta,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"base_suspicion_delta": base_suspicion_delta,
		"skill_outcome": GameModule.skill_outcome_for_grade("wheel_read", grade),
		"skill_grade": grade,
		"skill_accuracy": int(challenge.get("skill_accuracy", 0)),
		"skill_margin_msec": int(challenge.get("skill_margin_msec", 0)),
		"environment_id": environment.get("id", ""),
		"pit_boss_watched": bool(pit_boss_status.get("watched", false)),
		"pit_boss_heat_bonus": pit_boss_bonus,
		"table_pressure": table_pressure,
		"security_message": str(security_pressure.get("message", "")),
	}]
	deltas["ended"] = bool(security_pressure.get("ended", false))
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "cheat",
		"stake": 0,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"deltas": deltas,
		"won": read_applied,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
		"pit_boss_watched": bool(pit_boss_status.get("watched", false)),
		"pit_boss_heat_bonus": pit_boss_bonus,
		"base_suspicion_delta": base_suspicion_delta,
		"skill_outcome": GameModule.skill_outcome_for_grade("wheel_read", grade),
		"skill_grade": grade,
		"skill_accuracy": int(challenge.get("skill_accuracy", 0)),
		"skill_margin_msec": int(challenge.get("skill_margin_msec", 0)),
		"skill_security_pressure_checked": true,
		"security_message": str(security_pressure.get("message", "")),
		"skill_story_context": {
			"game_id": get_id(),
			"action_id": action_id,
			"action_kind": "cheat",
			"skill_outcome": GameModule.skill_outcome_for_grade("wheel_read", grade),
			"skill_grade": grade,
			"skill_accuracy": int(challenge.get("skill_accuracy", 0)),
			"skill_margin_msec": int(challenge.get("skill_margin_msec", 0)),
			"suspicion_delta": suspicion_delta,
			"base_suspicion_delta": base_suspicion_delta,
			"bankroll_delta": bankroll_delta,
			"watched": bool(pit_boss_status.get("watched", false)),
			"pit_boss_heat_bonus": pit_boss_bonus,
			"security_pressure_checked": true,
		},
	})
	result["roulette_bias_read"] = read
	result["roulette_wheel_read_challenge"] = challenge
	result["roulette_wheel_read_grade"] = grade
	result["roulette_wheel_read_applied"] = read_applied
	result["roulette_pit_boss_watched"] = bool(pit_boss_status.get("watched", false))
	result["roulette_pit_boss_heat_bonus"] = pit_boss_bonus
	result["roulette_table_pressure"] = table_pressure
	result["table_game_proposal_requires_apply"] = true
	return result


func _draw_roulette_room(surface, surface_state: Dictionary) -> void:
	Salon.room(surface, surface_state, _surface_clock(surface))


func _draw_roulette_table(surface, _surface_state: Dictionary) -> void:
	Salon.table(surface)


func _draw_roulette_wheel(surface, surface_state: Dictionary, motion: Dictionary, zoom: float) -> void:
	var center := WHEEL_CENTER.lerp(SPIN_CENTER, zoom)
	var strike: Dictionary = surface_state.get("nudge", {})
	if strike.has("age") and not strike.get("available", false) and not surface_state.get("reduce_motion", false):
		# Damped response of the bowl on its mount. The felt and camera stay fixed.
		var time := (int(surface_state.get("spin_elapsed_msec", 0)) - int(strike.age)) * 0.001
		if time > 0.0 and time < 0.4:
			center += Vector2(-0.6, -2.2) * float(strike.strength) * sin(time * 47.0) * exp(-16.0 * time)
	var sequence := _array_ref(surface_state.get("wheel_sequence", AMERICAN_SEQUENCE))
	if sequence.is_empty():
		return
	if not surface is CanvasItem or DisplayServer.get_name() == "headless":
		WheelView.draw_profile(surface, center, motion, sequence, RED_NUMBERS, zoom)
		return
	var view := surface.get_node_or_null("RouletteWheel") as WheelView
	if not is_instance_valid(view):
		view = WheelView.new()
		surface.add_child(view)
	var progress := float(motion.progress)
	if zoom > 0.0 and progress < 1.0:
		# A short shutter catches a slice of the actual flight, including reversals.
		motion.shutter = _trajectory_keyframe(_array_ref(surface_state.get("spin_trajectory", [])), progress - 12.0 / int(surface_state.get("spin_duration_msec", Dynamics.SPIN_MSEC)))
	view.present(surface, surface_state, motion, center, zoom)


func _roulette_wheel_motion(surface, surface_state: Dictionary) -> Dictionary:
	var trajectory := _array_ref(surface_state.get("spin_trajectory", []))
	var active := bool(surface.surface_animation_active(ROULETTE_SPIN_CHANNEL))
	var pending := str(surface_state.get("phase", "")) == "spinning"
	var result := _dict_ref(surface_state.get("last_result", {}))
	var now := int(surface_state.get("surface_time_msec", 0))
	if surface.has_method("surface_simulation_time_msec"):
		now = int(surface.surface_simulation_time_msec())
	var elapsed := maxi(0, now - int(result.get("resolved_at_msec", 0)))
	var progress := 1.0
	if active:
		progress = float(surface.surface_animation_progress(ROULETTE_SPIN_CHANNEL))
	elif pending:
		# The channel and its phase can arrive on adjacent frames.
		progress = 0.0 if bool(surface_state.get("reduce_motion", false)) else clampf(float(elapsed) / _spin_duration(result), 0.0, 1.0)
	var frame := _trajectory_keyframe(trajectory, progress)
	var clock := _surface_clock(surface)
	var dims := Dynamics.geometry(_dict_ref(surface_state.get("physics_profile", {})))
	var wheel_angle := float(frame.get("wheel_angle", -0.16 * clock))
	var ball_angle := float(frame.get("ball_angle", -0.72 + 0.22 * clock))
	var radius := float(frame.get("radius_m", 0.0))
	var height := float(frame.get("height_m", 0.0))
	var wheel_speed := -0.16
	var ball_speed := 0.22
	var mark := -1
	if not result.is_empty() and progress >= 1.0 and not pending:
		mark = int(result.get("winning_index", -1))
		var t := maxf(0.0, (elapsed - _spin_duration(result)) * 0.001) if not bool(surface_state.get("reduce_motion", false)) else 0.0
		var speed := -1.8
		if trajectory.size() >= 2:
			var b: Dictionary = trajectory.back()
			var a: Dictionary = trajectory[-2]
			var dt := (float(b.t) - float(a.t)) * _spin_duration(result) * 0.001
			speed = angle_difference(float(a.wheel_angle), float(b.wheel_angle)) / maxf(0.0001, dt)
		var decay := exp(-1.45 * t)
		var drift := -0.18 * t + (speed + 0.18) * (1.0 - decay) / 1.45
		wheel_speed = -0.18 + (speed + 0.18) * decay
		ball_speed = wheel_speed
		wheel_angle += drift
		ball_angle += drift
	if radius <= 0.0:
		# No spin yet or an older save with pixel-space samples.
		if mark >= 0:
			var count := maxi(1, _array_ref(surface_state.get("wheel_sequence", AMERICAN_SEQUENCE)).size())
			ball_angle = wheel_angle + TAU * (mark + 0.5) / count
			radius = dims.x * 0.68
			height = dims.z - dims.w
		else:
			radius = dims.y
			height = Dynamics.race_height(dims)
	return {"progress": progress, "mark": mark, "wheel_angle": fposmod(wheel_angle, TAU),
		"wheel_speed": wheel_speed, "ball_speed": ball_speed,
		"ball_angle": fposmod(ball_angle, TAU), "ball_radius": radius, "height_m": height}


func _draw_table_patrons(surface, surface_state: Dictionary) -> void:
	var patrons := _array_ref(surface_state.get("patrons", []))
	var layout := _array_ref(surface_state.get("patron_layout", []))
	if layout.size() < patrons.size():
		layout = _roulette_patron_layout(patrons)
	var focused_index := _focused_patron_index(surface_state, patrons)
	for i in range(patrons.size()):
		if i >= layout.size():
			break
		var patron: Dictionary = patrons[i]
		var slot: Dictionary = layout[i]
		var rect := _rect_from_dict(slot.get("rect", {}))
		var foot := _vector_from_dict(slot.get("foot", {}), Salon.patron_foot(i))
		var watching := bool(patron.get("watching_player", false))
		var covered := bool(patron.get("covered", false))
		var risk := int(patron.get("active_snitch_risk", patron.get("snitch_risk", 0)))
		var accent := Salon.ROSE if watching else Salon.MINT if covered else Salon.IVORY
		var selected := focused_index == i
		var phase := fmod((_surface_clock(surface) + float(int(patron.get("animation_offset", i * 217))) / 1000.0) / 2.2, 1.0)
		var bob := sin(phase * PI * 2.0) * (2.0 if watching else 1.0)
		var telling := bool(patron.get("tell_active", false))
		var lean := float(patron.get("lean", 0.0))
		var model_foot := foot + Vector2(-lean - (4 if telling else 0), bob)
		var pose := "covered" if covered else "snitch" if telling else "watching" if watching else "idle"
		if selected or bool(surface.surface_region_hovered("roulette_patron_focus", i)):
			TableVisualsScript.draw_flat_neon_panel(surface, rect.grow(3), accent, 0.18 if selected else 0.10)
		TableVisualsScript._draw_table_character(surface, {
			"role": "patron", "identity": str(patron.get("name", "")), "seat_style": str(patron.get("seat_style", "")),
			"formal": true, "accent": accent, "hair": _patron_hair_color(patron),
			"jacket": _patron_jacket_color(patron),
			"pose": pose,
			"silhouette": str(patron.get("silhouette", "coat")),
			"blink": phase > 0.92 and not telling, "eye_offset": -1.6 if telling else -0.8 if watching else 1.5 if covered else 0.0,
		}, model_foot, 0.69, _surface_clock(surface))
		var strip := Rect2(rect.position + Vector2(0, 56), Vector2(rect.size.x, 25))
		surface.draw_rect(strip, Salon.INK)
		surface.surface_label_centered_plain(str(patron.get("name", "Guest")), Rect2(strip.position, Vector2(46, 20)), 9, Salon.IVORY)
		surface.surface_label_centered_plain(str(patron.get("behavior", "")).to_upper(), Rect2(strip.position + Vector2(46, 0), Vector2(52, 20)), 8, accent)
		surface.draw_rect(Rect2(strip.position + Vector2(4, 20), Vector2(90.0 * clampf(float(risk) / 60.0, 0, 1), 2)), accent)
		_draw_small_color_chip(surface, foot + Vector2(41, -20), _chip_color_name(str(patron.get("chip_color", "cyan"))), maxi(1, int(patron.get("chip_stack", 0)) / 4))
		surface.surface_add_exact_hit(rect, "roulette_patron_focus", i)
		if selected:
			surface.draw_rect(rect.grow(1), Color(accent.r, accent.g, accent.b, 0.64), false, 2)
	_draw_focused_patron_panel(surface, surface_state, patrons, focused_index)


func _roulette_patron_layout(patrons: Array) -> Array:
	var count := clampi(patrons.size(), 0, MAX_VISIBLE_PATRONS)
	var result: Array = []
	if count <= 0:
		return result
	for i in range(count):
		var foot := Salon.patron_foot(i)
		var rect := Rect2(foot.x - 45, foot.y - 56, 99, 81)
		result.append({
			"index": i,
			"foot": _vector_to_dict(foot),
			"rect": _rect_to_dict(rect),
		})
	return result


func _roulette_surface_amount(surface_state: Dictionary, amount: int) -> String:
	return PlayerTextScript.format_currency_amount(str(surface_state.get("wager_currency", "cash")), amount, true)


func _draw_focused_patron_panel(surface, surface_state: Dictionary, patrons: Array, focused_index: int) -> void:
	if focused_index < 0 or focused_index >= patrons.size():
		return
	var patron: Dictionary = patrons[focused_index]
	var action := str(surface_state.get("patron_wager_action", ""))
	if action.is_empty():
		return
	var box := Rect2(431, 127, 83, 21)
	var wager := _dict_ref(patron.get("visible_bet", {}))
	var wager_text := "%s   %s   %s" % [str(patron.get("name", "Patron")), _roulette_surface_amount(surface_state, int(wager.get("stake", 0))), str(wager.get("label", "bet"))]
	surface.draw_rect(box, Salon.INK)
	Salon.rim(surface, box, Salon.BRASS)
	surface.surface_label_centered_plain(wager_text, box.grow(-1), 9, Salon.IVORY)
	var quotes := _dict_ref(surface_state.get("patron_wager_quotes", {}))
	for direction in ["with", "fade"]:
		var quote := _dict_ref(quotes.get(direction, {}))
		var enabled := bool(quote.get("ok", false))
		var label: String = "%s %s" % [str(direction).to_upper(), _roulette_surface_amount(surface_state, int(quote.get("stake", 0)))] if enabled else str(direction).to_upper()
		var is_fade: bool = direction == "fade"
		_draw_table_button(surface, Rect2(589 if is_fade else 519, 127, 65, 20), label, action, focused_index + (100 if is_fade else 0), Salon.ROSE if is_fade else Salon.MINT, enabled)


func _draw_small_color_chip(surface, center: Vector2, color: Color, value: int) -> void:
	surface.draw_circle(center, 8.0, Color(C_DARK.r, C_DARK.g, C_DARK.b, 0.92))
	surface.draw_circle(center, 6.4, color)
	surface.draw_circle(center, 2.6, Color("#f8f4dc"))
	surface.surface_label_centered_plain("%d" % value, Rect2(center + Vector2(-8, 7), Vector2(16, 8)), 6, color)


func _draw_croupier_station(surface, state: Dictionary) -> void:
	var focus := TableVisualsScript.dealer_focus_for_state(state)
	var eyes: Array = state.get("nudge", {}).get("eyes", [])
	if not eyes.is_empty() and _in_flight(state.last_result):
		var looking := bool(eyes[0])
		focus.peek_danger = 90 if looking else 10
		focus.peek_window_open = not looking
		focus.gaze_phase = "watching" if looking else "away"
		focus.body_language = "Your hands" if looking else "The wheel"
		focus.eye_offset = 1.6 if looking else -1.8
		focus.blink = false
	var danger := int(focus.peek_danger)
	var accent := Salon.ROSE if danger >= 65 else Salon.GOLD if danger >= 42 else Salon.MINT
	TableVisualsScript._draw_table_character(surface, {
		"identity": str(state.get("dealer_name", "")), "uniform_accent": str(state.get("dealer_profile", {}).get("uniform_accent", "")),
		"formal": true, "role": "dealer", "skin": Color("#d8b18a"), "hair": Color("#261825"), "jacket": Color("#25243a"),
		"accent": accent, "pose": "lookaway" if bool(focus.peek_window_open) else "watching",
		"eye_offset": focus.eye_offset, "blink": focus.blink,
	}, Vector2(419, 120), 0.80, _surface_clock(surface))
	surface.draw_rect(Rect2(455, 51, 112, 66), Salon.INK)
	Salon.rim(surface, Rect2(455, 51, 112, 66), Salon.BRASS)
	surface.surface_label_centered_plain(str(state.get("dealer_name", "Dealer")).to_upper(), Rect2(458, 54, 106, 17), 11, Salon.IVORY)
	surface.surface_label_centered_plain(str(focus.gaze_phase).to_upper(), Rect2(458, 72, 106, 14), 9, accent)
	for i in range(14):
		surface.draw_rect(Rect2(463 + 7 * i, 89, 5, 4), accent if i * 100 < danger * 14 else Color("#392831"))
	surface.surface_label_centered_plain(str(focus.body_language), Rect2(458, 97, 106, 14), 8, Salon.IVORY)
	if _focused_patron_index(state, _array_ref(state.get("patrons", []))) >= 0:
		return
	var rules := _dict_ref(state.get("rules", {}))
	var read := _dict_ref(state.get("bias_read", {}))
	var kind := "SINGLE ZERO" if int(rules.get("zero_count", 2)) == 1 else "DOUBLE ZERO"
	var limits := "Min %s    Max %s" % [_roulette_surface_amount(state, int(rules.get("inside_min_total", 1))), _roulette_surface_amount(state, int(rules.get("table_max", 100)))]
	if bool(read.get("applied", false)):
		kind = "GREEN  ×2" if str(read.get("type", "")) == "green_magnet" else "%s   60 / 40" % str(read.get("favored_label", ""))
	surface.draw_rect(Rect2(431, 127, 224, 21), Salon.INK)
	surface.surface_label_centered_plain(kind, Rect2(434, 128, 96, 19), 10, Salon.MINT if bool(read.get("applied", false)) else Salon.GOLD)
	Salon.diamond(surface, Vector2(533, 137), Vector2(2, 4), Salon.BRASS)
	surface.surface_label_centered_plain(limits, Rect2(537, 128, 114, 19), 9, Salon.IVORY)


func _draw_recent_numbers(surface, state: Dictionary) -> void:
	var recent := _array_ref(state.get("recent_numbers", []))
	var rect := RECENT_NUMBERS_RECT
	surface.draw_rect(rect, Color("#090c13"))
	surface.surface_label_centered_plain("RECENT", Rect2(251, 6, 59, 28), 9, Salon.GOLD)
	for i in range(HISTORY_LIMIT):
		var center := rect.position + Vector2(76 + i * 31, 14)
		if i >= recent.size():
			Salon.diamond(surface, center, Vector2(2, 3), Color("#805b43"))
			continue
		var number := str(recent[i].number)
		surface.draw_circle(center, 11, _pocket_color(number))
		surface.draw_circle(center, 11, Salon.GOLD if i == 0 else Salon.BRASS, false, 1)
		surface.surface_label_centered_plain(number, Rect2(center - Vector2(11, 7), Vector2(22, 14)), 10, Salon.IVORY)


func _draw_betting_layout(surface, state: Dictionary) -> void:
	var american := int(_dict_ref(state.get("rules", {})).get("zero_count", 2)) == 2
	Salon.rim(surface, Rect2(GRID_LEFT - 55, 153, 464, 114), Salon.BRASS)
	Salon.cell(surface, ZERO_RECT if american else SINGLE_ZERO_RECT, "0", Color("#067b55"), false)
	if american:
		Salon.cell(surface, DOUBLE_ZERO_RECT, "00", Color("#067b55"), false)
	for n in range(1, 37):
		var ink := Salon.RED if RED_NUMBERS.has(str(n)) else Salon.INK
		Salon.cell(surface, _number_cell(n), str(n), ink, true)
	for i in range(12):
		var x := GRID_RECT.position.x + CELL_W * (i + 0.5)
		surface.draw_rect(Rect2(x - 5, 267, 10, 2), Salon.GOLD)
		if i > 0:
			Salon.diamond(surface, Vector2(x - CELL_W * 0.5, 268), Vector2(3, 3), Salon.GOLD)
	var targets := _array_ref(state.get("bet_targets", []))
	for target in targets:
		if target.family != "outside":
			continue
		var ink := Salon.RED if target.type == "red" else Salon.INK if target.type == "black" else Color("#104b40")
		Salon.cell(surface, _rect_from_dict(target.rect), "2:1" if target.type == "column" else str(target.label).to_upper(), ink, false)
	if state.get("phase") == "spinning" or surface.surface_animation_active(ROULETTE_SPIN_CHANNEL):
		return
	var hovered := int(surface.surface_hovered_index("roulette_bet")) if surface.has_method("surface_hovered_index") else -1
	if hovered >= 0 and hovered < targets.size() and bool(state.get("can_spin", false)):
		var target: Dictionary = targets[hovered]
		for number in target.numbers:
			var cell := SINGLE_ZERO_RECT if number == "0" and not american else _layout_rect_for_number(str(number))
			surface.draw_rect(cell.grow(-1), Color(1.0, 0.95, 0.55, 0.20))
			surface.draw_rect(cell.grow(-1), Salon.GOLD, false, 1)
		var rect := _rect_from_dict(target.rect)
		surface.draw_rect(rect, Salon.MINT, false, 2)
	if surface.has_method("surface_add_cached_exact_hits"):
		surface.surface_add_cached_exact_hits(_roulette_bet_hit_cache_key(state, targets), targets, "roulette_bet")
	else:
		for i in range(targets.size()):
			surface.surface_add_exact_hit(_rect_from_dict(targets[i].rect), "roulette_bet", i)


func _roulette_bet_hit_cache_key(surface_state: Dictionary, targets: Array) -> String:
	var rules: Dictionary = surface_state.get("rules", {}) if typeof(surface_state.get("rules", {})) == TYPE_DICTIONARY else {}
	return "roulette_bets:%s:%d:%d" % [
		str(surface_state.get("variant", surface_state.get("table_layout", "roulette"))),
		int(rules.get("zero_count", 2)),
		targets.size(),
	]


func _draw_bet_chips(surface, state: Dictionary) -> void:
	_draw_patron_roulette_chips(surface, state)
	var phase := str(state.get("phase", "betting"))
	if phase in ["spinning", "payout"] or surface.surface_animation_active(ROULETTE_SPIN_CHANNEL):
		var result := _dict_ref(state.get("last_result", {}))
		var payout := 0.0
		if phase == "payout":
			payout = float(surface.surface_animation_progress(ROULETTE_PAYOUT_CHANNEL)) if surface.surface_animation_active(ROULETTE_PAYOUT_CHANNEL) else 1.0
		for bet in _array_ref(result.get("bet_results", result.get("bets", []))):
			var pos := _current_placement(state, bet)
			if phase == "payout" and not bool(bet.get("won", false)):
				if payout >= 0.36:
					continue
				pos = pos.lerp(DEALER_TRAY, smoothstep(0.0, 0.36, payout))
			var stake := int(bet.stake)
			Salon.chip(surface, pos, stake, 10.5, _chip_color(stake), phase == "payout" and bool(bet.won))
		return
	var bets := _array_ref(state.get("roulette_bets", []))
	for i in range(bets.size()):
		var pos := _current_placement(state, bets[i])
		var stake := int(bets[i].stake)
		var hover := bool(surface.surface_region_hovered("roulette_remove", i))
		Salon.chip(surface, pos, stake, 10.5, _chip_color(stake), hover)
		surface.surface_add_exact_hit(Rect2(pos - Vector2(11, 11), Vector2(22, 22)), "roulette_remove", i)


func _current_placement(state: Dictionary, bet: Dictionary) -> Vector2:
	# Resolve through the live felt so a rebet from an older save follows the
	# current zero, column and split locations without rewriting its receipt.
	var target := _roulette_surface_target_by_id(_array_ref(state.get("bet_targets", [])), str(bet.get("id", "")))
	return _vector_from_dict(target.get("placement", bet.get("placement", {})), GRID_RECT.get_center())


func _draw_patron_roulette_chips(surface, surface_state: Dictionary) -> void:
	var patrons := _array_ref(surface_state.get("patrons", []))
	var targets := _array_ref(surface_state.get("bet_targets", []))
	for i in range(patrons.size()):
		var patron: Dictionary = patrons[i]
		var wager := _dict_ref(patron.get("visible_bet", {}))
		var target := _roulette_surface_target_by_id(targets, str(wager.get("id", "")))
		if target.is_empty():
			continue
		var placement := _vector_from_dict(target.get("placement", {}), GRID_RECT.get_center())
		var center := placement + Vector2((i - 1) * 13, -13)
		var color := _chip_color_name(str(patron.get("chip_color", "cyan")))
		if bool(patron.get("tell_active", false)):
			surface.draw_circle(center, 8.0, Salon.ROSE, false, 1)
		surface.draw_circle(center, 6.6, color.darkened(0.75))
		surface.draw_circle(center, 5.6, color)
		surface.surface_label_centered_plain(str(patron.get("name", "?")).left(1), Rect2(center - Vector2(5, 5), Vector2(10, 10)), 7, Salon.INK)


func _roulette_surface_target_by_id(targets: Array, id: String) -> Dictionary:
	for target_value in targets:
		var target: Dictionary = target_value
		if str(target.get("id", "")) == id:
			return target
	return {}


func _draw_table_notice(surface, surface_state: Dictionary) -> void:
	var notice := str(surface_state.get("table_notice", ""))
	var bets := _array_ref(surface_state.get("roulette_bets", []))
	var show_wagers: bool = (surface_state.get("phase") == "betting" and not bets.is_empty()
		and not bool(surface_state.get("wheel_read_active", false))
		and _dict_ref(surface_state.get("last_result", {})).is_empty() and _dict_ref(surface_state.get("bias_read", {})).is_empty())
	if show_wagers:
		var wagers: Array[String] = []
		for i in range(mini(3, bets.size())):
			wagers.append("%s on %s" % [_roulette_surface_amount(surface_state, int(bets[i].stake)), str(bets[i].label)])
		if bets.size() > 3:
			wagers.append("+%d more" % (bets.size() - 3))
		notice = "   •   ".join(wagers)
	if notice.is_empty():
		return
	var rect := TABLE_NOTICE_RECT
	Salon.docket(surface, rect)
	var lines := _roulette_notice_lines(notice, 41, 4)
	var start := rect.get_center().y - float(lines.size()) * 6.25
	for i in range(lines.size()):
		var line := Rect2(rect.position.x + 9, start + i * 12.5, rect.size.x - 18, 12)
		surface.surface_label_centered_plain(str(lines[i]), line, 9, Color("#412330"))


func _roulette_notice_lines(text: String, max_chars: int = 46, max_lines: int = 4) -> Array:
	var words := text.strip_edges().split(" ", false)
	var lines: Array = []
	var current := ""
	for word_value in words:
		var word := str(word_value)
		if current.is_empty():
			current = word
		elif current.length() + 1 + word.length() <= max_chars:
			current = "%s %s" % [current, word]
		else:
			lines.append(current)
			current = word
	if not current.is_empty():
		lines.append(current)
	if lines.size() <= max_lines:
		return lines
	var visible: Array = []
	for line_index in range(max_lines):
		visible.append(lines[line_index])
	var final_line := str(visible[max_lines - 1])
	visible[max_lines - 1] = "%s..." % final_line.left(maxi(1, max_chars - 3))
	return visible


func _draw_round_timer(surface, state: Dictionary) -> void:
	var timer := _dict_ref(state.get("table_round_timer", {}))
	var caption := "CLOSED" if bool(state.get("table_barred", false)) else "BALL IN PLAY" if state.get("phase", "") == "spinning" else "PAYOUT"
	if not timer.is_empty():
		caption = "NEXT   %02ds" % int(timer.get("remaining_seconds", 0))
	var accent := Salon.ROSE if bool(timer.get("warning", false)) else Salon.MINT
	surface.surface_label_centered_plain(caption, Rect2(696, 5, 94, 24), 11, accent)
	surface.draw_rect(Rect2(704, 30, 78, 2), Color("#51303d"))
	surface.draw_rect(Rect2(704, 30, 78 * (1.0 - float(timer.get("progress", 0))), 2), accent)


func _draw_chip_rack(surface, state: Dictionary, interactive: bool) -> void:
	var rack := Rect2(9, 351, 286, 67)
	surface.draw_rect(rack, Salon.INK)
	Salon.rim(surface, rack, Salon.BRASS)
	var chips := _array_ref(state.get("chip_denominations", []))
	var gap := minf(46.0, 278.0 / maxi(1, chips.size()))
	var stake := int(state.get("total_wager_cost", 0))
	if state.get("phase", "") in ["spinning", "payout"]:
		stake = _total_wager(_array_ref(_dict_ref(state.get("last_result", {})).get("bets", [])))
	surface.surface_label_centered_plain("CHIP RAIL", Rect2(15, 354, 90, 16), 10, Salon.IVORY)
	surface.surface_label_centered_plain("BET   %s" % _roulette_surface_amount(state, stake), Rect2(125, 354, 157, 16), 11, Salon.GOLD)
	for i in range(chips.size()):
		var center := Vector2(152.0 + (i - (chips.size() - 1) * 0.5) * gap, 394)
		var selected := int(state.get("selected_chip", 1)) == int(chips[i])
		var hover := interactive and bool(surface.surface_region_hovered("roulette_chip", i))
		if selected or hover:
			center.y -= 3
		Salon.chip(surface, center, int(chips[i]), minf(15.5, gap * 0.39), _chip_color(int(chips[i])), selected or hover)
		if interactive:
			surface.surface_add_exact_hit(Rect2(center - Vector2(gap * 0.5, 19), Vector2(gap, 38)), "roulette_chip", i)


func _draw_table_actions(surface, state: Dictionary) -> void:
	var panel := Rect2(303, 351, 331, 67)
	if bool(state.get("table_game_host_retry_available", false)):
		_draw_table_button(surface, Rect2(310, 358, 150, 49), "RETRY", "table_game_retry_pending", 0, Salon.GOLD, true, true)
		_draw_table_button(surface, Rect2(470, 358, 150, 49), "CANCEL", "table_game_cancel_pending", 0, Salon.IVORY, bool(state.get("table_game_host_cancel_available", false)))
		return
	if bool(state.get("table_barred", false)):
		surface.surface_label_centered("TABLE CLOSED", panel, 15, Salon.ROSE)
		return
	var selected := _array_ref(state.get("native_selected_surface_actions", []))
	var phase := str(state.get("phase", "betting"))
	if phase == "payout":
		var armed := selected.has("roulette_past_post")
		var available := bool(state.get("past_post_available", false))
		_draw_table_button(surface, LATE_CHIP_RECT, "SLIDE CHIP" if armed else "LATE CHIP", "roulette_past_post", 0, Salon.ROSE, available, armed)
		var window := _dict_ref(state.get("past_post_window", {}))
		var detail := "%d ms" % int(window.get("remaining_msec", 0)) if available else "LOCKED"
		surface.surface_label_centered("PAYOUT   %s" % detail, Rect2(433, 360, 186, 45), 12, Salon.IVORY)
		return
	var armed := selected.has("roulette_spin")
	var label := "CONFIRM" if armed else "SIT OUT" if int(state.get("total_wager_cost", 0)) <= 0 else "SPIN"
	_draw_table_button(surface, Rect2(305, 354, 83, 58), label, "roulette_spin", 0, Salon.GOLD, bool(state.get("can_spin", false)), armed)
	_draw_table_button(surface, Rect2(395, 354, 56, 26), "UNDO", "roulette_undo", 0, Salon.IVORY, bool(state.get("can_undo", false)))
	_draw_table_button(surface, Rect2(456, 354, 57, 26), "CLEAR", "roulette_clear", 0, Salon.ROSE, bool(state.get("can_clear", false)))
	_draw_table_button(surface, Rect2(518, 354, 62, 26), "REBET", "roulette_rebet", 0, Salon.MINT, bool(state.get("can_rebet", false)))
	_draw_table_button(surface, Rect2(585, 354, 45, 26), "2X", "roulette_double", 0, Salon.GOLD, bool(state.get("can_clear", false)))
	var reading := bool(state.get("wheel_read_active", false))
	_draw_table_button(surface, Rect2(395, 387, 91, 25), "LOCK READ" if reading else "READ WHEEL", "roulette_read_wheel", 0, Salon.ROSE, true, reading)
	if reading:
		_draw_wheel_read_meter(surface, state, Rect2(494, 398, 134, 12))
	else:
		surface.surface_label_centered_plain("NUDGE ON DROP", Rect2(488, 387, 79, 25), 9, Salon.ROSE)
		_draw_table_button(surface, Rect2(568, 387, 62, 25), "MAX", "roulette_max_bet", 0, Salon.GOLD, true)


func _draw_wheel_read_meter(surface, state: Dictionary, rect: Rect2) -> void:
	var meter := _dict_ref(state.get("wheel_read_meter", {}))
	if meter.is_empty():
		return
	surface.draw_rect(rect, Color("#070812"))
	surface.draw_rect(rect, Color(C_PINK_2.r, C_PINK_2.g, C_PINK_2.b, 0.42), false, 1)
	var target_x := rect.position.x + rect.size.x * clampf(float(meter.get("target", 0.0)), 0.0, 1.0)
	var progress_x := rect.position.x + rect.size.x * clampf(float(meter.get("progress", 0.0)), 0.0, 1.0)
	surface.draw_rect(Rect2(target_x - 4.0, rect.position.y - 2.0, 8.0, rect.size.y + 4.0), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.46))
	surface.draw_rect(Rect2(progress_x - 2.0, rect.position.y - 3.0, 4.0, rect.size.y + 6.0), C_CYAN)
	surface.surface_label_centered_plain("MISS +%d HEAT" % int(state.get("wheel_read_heat_preview", 0)), Rect2(494, 385, 134, 10), 8, Salon.ROSE)


func _draw_spin_result(surface, state: Dictionary) -> void:
	var result := _dict_ref(state.get("last_result", {}))
	if result.is_empty() or str(state.get("phase", "")) == "spinning":
		return
	var number := str(result.get("winning_number", ""))
	var cell := _layout_rect_for_number(number)
	if number == "0" and int(_dict_ref(state.get("rules", {})).get("zero_count", 2)) == 1:
		cell = SINGLE_ZERO_RECT
	if cell.has_area() and (state.get("phase", "") == "payout" or _array_ref(state.get("roulette_bets", [])).is_empty()):
		surface.draw_rect(cell.grow(-1), Salon.GOLD, false, 2)
		# The croupier's brass dolly stands on the corner so the number stays legible.
		var base := cell.end - Vector2(4, 4)
		surface.draw_circle(base, 6, Salon.INK)
		surface.draw_circle(base, 5, Salon.BRASS)
		surface.draw_rect(Rect2(base - Vector2(2, 11), Vector2(4, 11)), Salon.GOLD)
		surface.draw_circle(base - Vector2(0, 11), 4, Salon.IVORY)
	var box := Rect2(8, 47, 58, 54)
	surface.draw_rect(box, Salon.INK)
	Salon.rim(surface, box, Salon.GOLD)
	surface.draw_circle(Vector2(37, 66), 16, _pocket_color(number))
	surface.surface_label_centered(number, Rect2(10, 50, 54, 32), 19, Salon.IVORY)
	surface.surface_label_centered_plain(str(result.get("winning_color", "")).to_upper(), Rect2(10, 84, 54, 14), 9, Salon.GOLD)


func _draw_rule_hover_overlay(surface, state: Dictionary) -> void:
	var targets := _array_ref(state.get("bet_targets", []))
	var hovered := int(surface.surface_hovered_index("roulette_bet")) if surface.has_method("surface_hovered_index") else -1
	var stack := int(surface.surface_hovered_index("roulette_remove")) if surface.has_method("surface_hovered_index") else -1
	var bets := _array_ref(state.get("roulette_bets", []))
	var text := "INSIDE   %s      •      OUTSIDE   %s" % [_roulette_surface_amount(state, int(state.get("inside_wager_total", 0))), _roulette_surface_amount(state, int(state.get("outside_wager_total", 0)))]
	if stack >= 0 and stack < bets.size() and bool(state.get("can_remove", false)):
		var bet: Dictionary = bets[stack]
		text = "%s    •    %s    •    CLICK TO LIFT A CHIP" % [str(bet.label).to_upper(), _roulette_surface_amount(state, int(bet.stake))]
	elif hovered >= 0 and hovered < targets.size() and bool(state.get("can_spin", false)):
		var target: Dictionary = targets[hovered]
		text = "%s    •    PAYS %d:1    •    %s" % [str(target.label).to_upper(), int(target.payout), _roulette_bet_coverage_summary(target)]
	surface.draw_rect(BET_INFORMATION_RECT, Salon.INK)
	surface.surface_label_centered_plain(text, BET_INFORMATION_RECT, 9, Salon.GOLD)


func _roulette_bet_coverage_summary(target: Dictionary) -> String:
	var numbers := _string_array(target.get("numbers", []))
	if numbers.is_empty():
		return str(target.get("type", "BET")).replace("_", " ").to_upper().left(24)
	if numbers.size() <= 6:
		return "COVERS %s" % ", ".join(numbers)
	return "COVERS %d NUMBERS" % numbers.size()


func _draw_payout_animation(surface, surface_state: Dictionary) -> void:
	if not surface.surface_animation_active(ROULETTE_PAYOUT_CHANNEL):
		return
	var progress: float = surface.surface_animation_progress(ROULETTE_PAYOUT_CHANNEL)
	var result := _dict_ref(surface_state.get("last_result", {}))
	var wins := _array_ref(result.get("bet_results", []))
	var start := DEALER_TRAY
	var index := 0
	for win in wins:
		if not bool(win.get("won", false)):
			continue
		var target := _current_placement(surface_state, win) + Vector2(6, -8)
		var local := smoothstep(0.26 + 0.035 * mini(index, 9), 0.97, progress)
		var pos := start.lerp(target, local) - Vector2(0, 37 * sin(local * PI))
		var profit := int(win.get("bankroll_delta", 0))
		Salon.chip(surface, pos, profit, 12, _chip_color(profit), true)
		index += 1


func _number_cell(number: int) -> Rect2:
	var row := int((number - 1) / 3)
	var col := int((number - 1) % 3)
	return Rect2(GRID_RECT.position.x + float(row) * CELL_W, GRID_RECT.position.y + float(2 - col) * CELL_H, CELL_W, CELL_H)


func _split_rect(a: int, b: int) -> Rect2:
	var ra := _number_cell(a)
	var rb := _number_cell(b)
	var min_x := minf(ra.position.x, rb.position.x)
	var min_y := minf(ra.position.y, rb.position.y)
	var max_y := maxf(ra.position.y + ra.size.y, rb.position.y + rb.size.y)
	if abs(a - b) == 1:
		return Rect2(min_x + 3, (ra.get_center().y + rb.get_center().y) * 0.5 - 5, ra.size.x - 6, 10)
	return Rect2((ra.get_center().x + rb.get_center().x) * 0.5 - 5, min_y + 3, 10, max_y - min_y - 6)


func _corner_rect(number: int) -> Rect2:
	var r := _number_cell(number)
	return Rect2(r.position.x + r.size.x - 6, r.position.y - 6, 12, 12)


func _layout_rect_for_number(number: String) -> Rect2:
	if number == "0":
		return ZERO_RECT
	if number == "00":
		return DOUBLE_ZERO_RECT
	var n := int(number)
	if n >= 1 and n <= 36:
		return _number_cell(n)
	return Rect2()


func _table_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var table: Dictionary = game_states.get(get_id(), {}) if typeof(game_states.get(get_id(), {})) == TYPE_DICTIONARY else {}
	if table.is_empty():
		table = _fallback_state(run_state, environment)
		game_states[get_id()] = table
		environment["game_states"] = game_states
	_apply_grand_casino_dealer_assignment(table, run_state, environment)
	if _table_state_is_current(table):
		return table
	return _normalize_table_state(table)


func _table_state_preview(run_state: RunState, environment: Dictionary) -> Dictionary:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var stored: Variant = game_states.get(get_id(), {})
	var table: Dictionary = (stored as Dictionary).duplicate(true) if typeof(stored) == TYPE_DICTIONARY and not (stored as Dictionary).is_empty() else _fallback_state(run_state, environment)
	_apply_grand_casino_dealer_assignment(table, run_state, environment, true)
	return table if _table_state_is_current(table) else _normalize_table_state(table)


func _apply_grand_casino_dealer_assignment(table: Dictionary, run_state: RunState, environment: Dictionary, observational: bool = false) -> void:
	if run_state == null:
		return
	var assignment := run_state.grand_casino_staff_member_for_game_preview(get_id(), environment) if observational else run_state.grand_casino_staff_member_for_game(get_id(), environment)
	var assignment_id := str(assignment.get("id", "")).strip_edges()
	if assignment_id.is_empty():
		return
	var assignment_day := maxi(1, int(assignment.get("day", run_state.game_day())))
	var previous_id := str(table.get("staff_assignment_id", "")).strip_edges()
	table["staff_assignment_day"] = assignment_day
	if previous_id == assignment_id:
		return
	var profile_rng := run_state.grand_casino_staff_profile_rng(get_id(), assignment_id, assignment_day)
	var profile := _generate_dealer_profile(profile_rng, int(table.get("dealer_catch_base", 12)))
	profile["name"] = str(assignment.get("name", "Croupier"))
	profile["identity_id"] = assignment_id
	profile["style_id"] = str(assignment.get("style_id", "vince"))
	table["dealer_name"] = str(assignment.get("name", "Croupier"))
	table["dealer_profile"] = profile
	table["staff_assignment_id"] = assignment_id


func _normalize_table_state(table: Dictionary) -> Dictionary:
	var normalized := table.duplicate(true)
	normalized["schema"] = str(normalized.get("schema", "roulette_table_state"))
	normalized["version"] = maxi(2, int(normalized.get("version", 1)))
	normalized["normalized_version"] = 2
	var variant := str(normalized.get("variant", "american_double_zero"))
	if not ["american_double_zero", "european_single_zero"].has(variant):
		variant = "american_double_zero"
	normalized["variant"] = variant
	if _string_array(normalized.get("wheel_sequence", [])).is_empty():
		normalized["wheel_sequence"] = EUROPEAN_SEQUENCE.duplicate(true) if variant == "european_single_zero" else AMERICAN_SEQUENCE.duplicate(true)
	normalized["red_numbers"] = RED_NUMBERS.duplicate(true)
	normalized["black_numbers"] = BLACK_NUMBERS.duplicate(true)
	if typeof(normalized.get("rules", {})) != TYPE_DICTIONARY:
		normalized["rules"] = {}
	var rules: Dictionary = normalized.get("rules", {})
	rules["zero_count"] = 1 if variant == "european_single_zero" else int(rules.get("zero_count", 2))
	if variant == "american_double_zero":
		rules["zero_count"] = 2
	rules["la_partage"] = bool(rules.get("la_partage", false))
	rules["en_prison"] = bool(rules.get("en_prison", false))
	rules["call_bets_enabled"] = bool(rules.get("call_bets_enabled", false))
	rules["late_bets_allowed"] = bool(rules.get("late_bets_allowed", false))
	rules["inside_min_total"] = maxi(1, int(rules.get("inside_min_total", 1)))
	rules["outside_min_each"] = maxi(1, int(rules.get("outside_min_each", 1)))
	rules["table_max"] = maxi(rules["outside_min_each"], int(rules.get("table_max", 100)))
	normalized["rules"] = rules
	normalized["physics_profile"] = _normalize_physics_profile(normalized.get("physics_profile", {}))
	normalized["wheel_bias"] = _normalize_wheel_bias(normalized.get("wheel_bias", {}), normalized)
	normalized["dealer_profile"] = _normalize_dealer_profile(normalized.get("dealer_profile", {}), normalized)
	normalized["patrons"] = _normalize_patrons(normalized.get("patrons", []), normalized)
	normalized["chip_denominations"] = _chip_denominations(normalized)
	normalized["spin_count"] = maxi(0, int(normalized.get("spin_count", 0)))
	normalized["last_results"] = _dictionary_array(normalized.get("last_results", []))
	normalized["last_result"] = _copy_dict(normalized.get("last_result", {}))
	normalized["last_bets"] = _bet_array(normalized.get("last_bets", []))
	normalized["bias_read"] = _copy_dict(normalized.get("bias_read", {}))
	normalized["bias_exploit_wins"] = clampi(int(normalized.get("bias_exploit_wins", 0)), 0, 1000000)
	normalized["table_barred"] = bool(normalized.get("table_barred", false))
	normalized["barred_reason"] = str(normalized.get("barred_reason", ""))
	normalized["table_round_timer_started_msec"] = int(normalized.get("table_round_timer_started_msec", 0))
	return normalized


func _table_state_is_current(table: Dictionary) -> bool:
	return str(table.get("schema", "")) == "roulette_table_state" and int(table.get("normalized_version", 0)) >= 2 and not _copy_dict(table.get("wheel_bias", {})).is_empty()


func _normalize_physics_profile(value: Variant) -> Dictionary:
	var profile: Dictionary = value if typeof(value) == TYPE_DICTIONARY else {}
	var result := {
		"preset": str(profile.get("preset", "standard_casino_wheel")),
		"wheel_radius_m": clampf(float(profile.get("wheel_radius_m", 0.36)), 0.2, 0.6),
		"rim_radius_m": clampf(float(profile.get("rim_radius_m", 0.42)), 0.2, 0.7),
		"ball_radius_m": clampf(float(profile.get("ball_radius_m", 0.0095)), 0.004, 0.03),
		"ball_mass_kg": clampf(float(profile.get("ball_mass_kg", 0.006)), 0.001, 0.03),
		"rotor_initial_omega_min": float(profile.get("rotor_initial_omega_min", -3.2)),
		"rotor_initial_omega_max": float(profile.get("rotor_initial_omega_max", -2.2)),
		"rotor_angular_decel": clampf(float(profile.get("rotor_angular_decel", 0.018)), 0.0, 0.2),
		"ball_initial_omega_min": clampf(float(profile.get("ball_initial_omega_min", 18.0)), 5.0, 40.0),
		"ball_initial_omega_max": clampf(float(profile.get("ball_initial_omega_max", 22.0)), 5.0, 45.0),
		"ball_angular_decel_min": clampf(float(profile.get("ball_angular_decel_min", 0.86)), 0.1, 4.0),
		"ball_angular_decel_max": clampf(float(profile.get("ball_angular_decel_max", 1.16)), 0.1, 4.0),
		"drop_omega_threshold": clampf(float(profile.get("drop_omega_threshold", 6.8)), 1.0, 16.0),
		"diamond_count": clampi(int(profile.get("diamond_count", 8)), 4, 16),
		"diamond_phase": fposmod(float(profile.get("diamond_phase", 0.0)), TAU),
		"diamond_restitution": clampf(float(profile.get("diamond_restitution", 0.42)), 0.05, 0.95),
		"diamond_scatter_degrees": clampf(float(profile.get("diamond_scatter_degrees", 24.0)), 0.0, 80.0),
		"pocket_depth": clampf(float(profile.get("pocket_depth", 0.62)), 0.1, 2.0),
		"pocket_rebound": clampf(float(profile.get("pocket_rebound", 0.18)), 0.0, 1.0),
		"tilt_degrees": clampf(float(profile.get("tilt_degrees", 0.0)), -4.0, 4.0),
		"tilt_angle": fposmod(float(profile.get("tilt_angle", 0.0)), TAU),
		"level_bias_strength": clampf(float(profile.get("level_bias_strength", 0.0)), -0.4, 0.4),
		"micro_scatter": clampf(float(profile.get("micro_scatter", 0.035)), 0.0, 0.4),
	}
	if float(result["rotor_initial_omega_min"]) > float(result["rotor_initial_omega_max"]):
		var rotor_min := float(result["rotor_initial_omega_min"])
		result["rotor_initial_omega_min"] = result["rotor_initial_omega_max"]
		result["rotor_initial_omega_max"] = rotor_min
	if float(result["ball_initial_omega_min"]) > float(result["ball_initial_omega_max"]):
		var ball_min := float(result["ball_initial_omega_min"])
		result["ball_initial_omega_min"] = result["ball_initial_omega_max"]
		result["ball_initial_omega_max"] = ball_min
	if float(result["ball_angular_decel_min"]) > float(result["ball_angular_decel_max"]):
		var decel_min := float(result["ball_angular_decel_min"])
		result["ball_angular_decel_min"] = result["ball_angular_decel_max"]
		result["ball_angular_decel_max"] = decel_min
	return result


func _normalized_session(_run_state: RunState, _environment: Dictionary, ui_state: Dictionary, table: Dictionary) -> Dictionary:
	var host_ledger: Dictionary = table.get("_blackjack_action_authority", {}) if typeof(table.get("_blackjack_action_authority", {})) == TYPE_DICTIONARY else {}
	var host_session_initialized := bool(host_ledger.get("initialized", false))
	var session: Dictionary = (host_ledger.get("session", {}) as Dictionary).duplicate(true) if host_session_initialized and typeof(host_ledger.get("session", {})) == TYPE_DICTIONARY else ui_state.duplicate(true)
	if host_session_initialized:
		if _roulette_session_is_committed_legacy_intent(host_ledger, table):
			session = _roulette_session_after_spin(session)
		for key in TABLE_GAME_HOST_TRANSIENT_UI_KEYS:
			if ui_state.has(key):
				session[key] = ui_state[key]
	var denoms := _chip_denominations(table)
	var selected_chip := int(session.get("selected_chip", session.get("selected_stake", denoms[0])))
	if not denoms.has(selected_chip):
		selected_chip = TableVisualsScript.closest_chip(selected_chip, denoms)
	session["selected_chip"] = selected_chip
	session["selected_stake"] = selected_chip
	session["roulette_bets"] = _bet_array(session.get("roulette_bets", []))
	session["roulette_rebet"] = _roulette_rebet_layout(session, table)
	session["locked_bets"] = _bet_array(session.get("locked_bets", []))
	if typeof(session.get("roulette_undo_stack", [])) != TYPE_ARRAY:
		session["roulette_undo_stack"] = []
	if typeof(session.get("cheats_used", {})) != TYPE_DICTIONARY:
		session["cheats_used"] = {}
	var cheats := _copy_dict(session.get("cheats_used", {}))
	cheats.erase(WHEEL_READ_ACTION_ID)
	cheats.erase("read_wheel_heat")
	session["cheats_used"] = cheats
	if _copy_dict(session.get("bias_read", {})).is_empty() and not _copy_dict(table.get("bias_read", {})).is_empty():
		session["bias_read"] = _copy_dict(table.get("bias_read", {}))
	var past_post_challenge := _normalized_past_post_challenge(session.get("past_post_challenge", {}))
	if past_post_challenge.is_empty():
		session.erase("past_post_challenge")
	else:
		session["past_post_challenge"] = past_post_challenge
	var wheel_read_challenge := _normalized_wheel_read_challenge(session.get("wheel_read_challenge", {}))
	if wheel_read_challenge.is_empty():
		session.erase("wheel_read_challenge")
	else:
		session["wheel_read_challenge"] = wheel_read_challenge
	return session


func _roulette_session_after_spin(session: Dictionary) -> Dictionary:
	var next := session.duplicate(true)
	var consumed := _bet_array(session.get("roulette_bets", []))
	if not consumed.is_empty():
		next["roulette_rebet"] = consumed
	next["roulette_bets"] = []
	next["locked_bets"] = []
	next["roulette_undo_stack"] = []
	next["roulette_focused_stack_id"] = ""
	next["roulette_spin_armed"] = false
	next["roulette_sit_out"] = true
	next.erase("roulette_live")
	next.erase("landing_spin_id")
	next.erase("landing_tap_msec")
	next.erase("landing_hold_msec")
	next.erase("landing_duration_msec")
	next.erase("roulette_nudge_ready")
	for key in ["wheel_nudge", "wheel_nudge_heat", "wheel_nudge_watched"]:
		next.get("cheats_used", {}).erase(key)
	return next


func _roulette_session_is_committed_legacy_intent(ledger: Dictionary, table: Dictionary) -> bool:
	# Recover only the matching committed session.
	if not _dict_ref(ledger.get("pending_delivery", {})).is_empty():
		return false
	var session := _dict_ref(ledger.get("session", {}))
	var order := _array_ref(ledger.get("request_order", []))
	if order.is_empty() or _array_ref(session.get("roulette_bets", [])).is_empty():
		return false
	var request := _dict_ref(_dict_ref(ledger.get("request_cache", {})).get(str(order.back()), {}))
	var response := _dict_ref(request.get("response", {}))
	if str(request.get("action_id", "")) != "spin_roulette" or response.has("ui_state") or response.has(ActionAuthorityScript.SURFACE_UI_STATE_KEY):
		return false
	if str(response.get("roulette_spin_id", "")).is_empty() or str(response.get("roulette_spin_id", "")) != str(_last_result_source(table).get("spin_id", "")):
		return false
	return RuntimeScript.canonical_fingerprint({"action_id": "spin_roulette", "session": session}) == str(request.get("intent_fingerprint", ""))


func _roulette_rebet_layout(session: Dictionary, table: Dictionary) -> Array:
	# A transient Clear does not erase the last settled layout.
	var table_bets := _bet_array(table.get("last_bets", []))
	if not table_bets.is_empty():
		return table_bets
	return _bet_array(session.get("roulette_rebet", []))


func _update_table_after_spin(table: Dictionary, bets: Array, bet_results: Array, spin: Dictionary, bankroll_delta: int, suspicion_delta: int, rng: RngStream, result_msec: int = 0) -> void:
	table["spin_count"] = int(table.get("spin_count", 0)) + 1
	GameModule.reset_table_round_timer(table)
	var summary := _roulette_result_message(str(spin.get("winning_number", "0")), spin, bet_results, bankroll_delta, "")
	var result_bets: Array = []
	var celebration_score := 0
	for result_value in bet_results:
		if typeof(result_value) != TYPE_DICTIONARY:
			continue
		var result: Dictionary = (result_value as Dictionary).duplicate(true)
		var matching := _bet_for_result_id(bets, str(result.get("id", "")))
		if not matching.is_empty():
			result["placement"] = _copy_dict(matching.get("placement", {}))
		celebration_score = maxi(celebration_score, int(result.get("celebration_score", 0)))
		result_bets.append(result)
	var last_result := {
		"spin_id": str(spin.get("spin_id", "")),
		"duration_msec": spin.physics.duration_msec,
		"nudged": not _dict_ref(spin.physics.get("nudge", {})).is_empty(),
		"nudge_result": spin.get("nudge_result", {}),
		"payout_animation_id": "roulette_payout_%s" % str(spin.get("spin_id", "")),
		"winning_number": str(spin.get("winning_number", "0")),
		"winning_color": str(spin.get("winning_color", "")),
		"winning_index": int(spin.get("winning_index", 0)),
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"celebration_score": celebration_score,
		"summary": summary,
		"bets": bets.duplicate(true),
		"bet_results": result_bets,
		"physics": _copy_dict(spin.get("physics", {})),
		"trajectory": spin.get("trajectory", []) if typeof(spin.get("trajectory", [])) == TYPE_ARRAY else [],
		"resolved_at_msec": maxi(0, result_msec),
		"rng_state": rng.snapshot() if rng != null else {},
		"presentation_patrons": _dictionary_array(table.get("patrons", [])),
	}
	table["last_result"] = last_result
	table["last_bets"] = bets.duplicate(true)
	var history := _dictionary_array(table.get("last_results", []))
	history.push_front({
		"winning_number": str(spin.get("winning_number", "0")),
		"winning_color": str(spin.get("winning_color", "")),
		"bankroll_delta": bankroll_delta,
		"celebration_score": celebration_score,
		"spin_id": str(spin.get("spin_id", "")),
	})
	while history.size() > HISTORY_LIMIT:
		history.pop_back()
	table["last_results"] = history
	_drift_physics_profile(table)


func _update_environment_table(environment: Dictionary, table: Dictionary) -> void:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	game_states[get_id()] = table
	environment["game_states"] = game_states


func _drift_physics_profile(table: Dictionary) -> void:
	var profile := _normalize_physics_profile(table.get("physics_profile", {}))
	var spin_count := int(table.get("spin_count", 0))
	if spin_count % 17 == 0:
		profile["diamond_phase"] = fposmod(float(profile.get("diamond_phase", 0.0)) + 0.012, TAU)
	table["physics_profile"] = profile


func _roulette_result_message(winning_number: String, spin: Dictionary, bet_results: Array, bankroll_delta: int, security_message: String) -> String:
	var wins := 0
	for result_value in bet_results:
		if typeof(result_value) == TYPE_DICTIONARY and bool((result_value as Dictionary).get("won", false)):
			wins += 1
	var base := "Roulette lands %s %s. %d winning bet%s. Bankroll %+d." % [
		winning_number,
		str(spin.get("winning_color", _roulette_color(winning_number))),
		wins,
		"" if wins == 1 else "s",
		bankroll_delta,
	]
	if not security_message.is_empty():
		base = "%s %s" % [base, security_message]
	return base


func _last_result_source(table: Dictionary) -> Dictionary:
	var value: Variant = table.get("last_result", {})
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return value


func _surface_last_result(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var source: Dictionary = value
	if source.is_empty():
		return {}
	var result: Dictionary = {}
	for key_value in source.keys():
		var key := str(key_value)
		if key == "trajectory" or key == "physics" or key == "rng_state":
			continue
		var entry: Variant = source.get(key_value)
		match typeof(entry):
			TYPE_DICTIONARY:
				result[key] = (entry as Dictionary).duplicate(true)
			TYPE_ARRAY:
				result[key] = (entry as Array).duplicate(true)
			_:
				result[key] = entry
	return result


func _roulette_recent_numbers_from_history(history_entries: Array) -> Array:
	var result: Array = []
	for history_value in history_entries:
		if typeof(history_value) != TYPE_DICTIONARY:
			continue
		var history: Dictionary = history_value
		var number := str(history.get("winning_number", ""))
		if number.is_empty():
			continue
		result.append({
			"number": number,
			"color": str(history.get("winning_color", _roulette_color(number))),
			"bankroll_delta": int(history.get("bankroll_delta", 0)),
			"celebration_score": clampi(int(history.get("celebration_score", 0)), 0, 100),
			"spin_id": str(history.get("spin_id", "")),
		})
		if result.size() >= HISTORY_LIMIT:
			break
	return result


func _roulette_visible_last_results(table: Dictionary, current_result: Dictionary, current_result_settled: bool) -> Array:
	var history := _dictionary_array(table.get("last_results", []))
	if current_result_settled or current_result.is_empty():
		return history
	var current_spin_id := str(current_result.get("spin_id", ""))
	if current_spin_id.is_empty():
		return history
	var visible: Array = []
	for history_value in history:
		var history_entry: Dictionary = history_value
		if str(history_entry.get("spin_id", "")) == current_spin_id:
			continue
		visible.append(history_entry)
	return visible


func _roulette_result_settled_for_surface(last_result: Dictionary, phase_status: Dictionary) -> bool:
	if last_result.is_empty():
		return true
	var elapsed_msec := int(phase_status.get("elapsed_msec", -1))
	return elapsed_msec >= _spin_duration(last_result) + PAYOUT_ANIMATION_DURATION_MSEC + ROULETTE_RESULT_REVEAL_MSEC


func _roulette_visible_bankroll(run_state: RunState, environment: Dictionary, last_result: Dictionary, result_settled: bool) -> int:
	if run_state == null:
		return 0
	var bankroll := run_state.wager_capacity_for_game(get_id(), environment)
	if result_settled or last_result.is_empty():
		return bankroll
	return bankroll - _roulette_pending_display_bankroll_delta(last_result) - _total_wager(_bet_array(last_result.get("bets", [])))


func _roulette_pending_display_bankroll_delta(last_result: Dictionary) -> int:
	var pending_delta := int(last_result.get("bankroll_delta", 0))
	if bool(last_result.get("past_post_resolved", false)):
		pending_delta += int(last_result.get("past_post_bankroll_delta", 0))
	return pending_delta


func _roulette_pressure_message(table: Dictionary, pit_boss_status: Dictionary) -> String:
	if bool(pit_boss_status.get("watched", false)):
		return "A patron at the rail turns as staff clock the wheel read."
	for patron_value in _dictionary_array(table.get("patrons", [])):
		var patron: Dictionary = patron_value
		if bool(patron.get("watching", false)):
			return "A patron follows the stare and looks toward staff."
	return ""


func _message_command(ui_state: Dictionary, message: String) -> Dictionary:
	return GameModule.surface_command({"handled": true, "ui_state": ui_state, "message": message})


func _table_animation_channels(last_result: Dictionary, spin_active: bool, payout_active: bool) -> Array:
	return [
		GameModule.surface_animation_channel(
			ROULETTE_SPIN_CHANNEL,
			str(last_result.get("spin_id", "")) if spin_active else "",
			_spin_duration(last_result) if spin_active else 0,
			int(last_result.get("resolved_at_msec", 0)),
			{
				"clock_source": "surface",
				"metadata": {"winning_number": str(last_result.get("winning_number", ""))},
			}
		),
		GameModule.surface_animation_channel(
			ROULETTE_PAYOUT_CHANNEL,
			str(last_result.get("payout_animation_id", "")) if payout_active else "",
			PAYOUT_ANIMATION_DURATION_MSEC if payout_active else 0,
			int(last_result.get("resolved_at_msec", 0)) + _spin_duration(last_result),
			{"clock_source": "surface"}
		),
	]


func _surface_action_blocks(blocked: bool, nudge_open: bool = false) -> Array:
	if not blocked:
		return []
	var actions := ["roulette_bet", "roulette_patron_focus", "roulette_patron_bet", "roulette_chip", "roulette_clear", "roulette_remove", "roulette_undo", "roulette_rebet", "roulette_double", "roulette_spin", "roulette_read_wheel", "roulette_nudge", "roulette_max_bet"]
	if nudge_open:
		actions.erase(NUDGE_ACTION)
	var result: Array = []
	for action in actions:
		result.append({"action": action, "reason": "No more bets while the wheel is moving."})
	return result


func _surface_locked(table: Dictionary, ui_state: Dictionary) -> bool:
	var now_msec := _surface_time_msec_for_result(ui_state, _last_result_source(table))
	return bool(_roulette_phase_status(table, now_msec).get("motion_active", false))


func _selected_surface_actions(session: Dictionary) -> Array:
	var result: Array = []
	if bool(session.get("roulette_spin_armed", false)) or (str(session.get("selected_action_id", "")) == "spin_roulette" and str(session.get("selected_action_kind", "")) == "legal"):
		result.append("roulette_spin")
	if bool(session.get("past_post_armed", false)) or (str(session.get("selected_action_id", "")) == PAST_POST_ACTION_ID and str(session.get("selected_action_kind", "")) == "cheat"):
		result.append("roulette_past_post")
	var wheel_read := _normalized_wheel_read_challenge(session.get("wheel_read_challenge", {}))
	if not wheel_read.is_empty() and str(wheel_read.get("skill_grade", "")).is_empty():
		result.append("roulette_read_wheel")
	if int(session.get("focused_patron_index", -1)) >= 0:
		result.append("roulette_patron_focus")
	return result


func _focused_patron_index(state: Dictionary, patrons: Array) -> int:
	var focused_index := int(state.get("focused_patron_index", -1))
	if focused_index < 0 or focused_index >= mini(patrons.size(), MAX_VISIBLE_PATRONS):
		return -1
	return focused_index


func _table_notice(table: Dictionary, session: Dictionary, last_result: Dictionary, spin_active: bool, payout_active: bool, round_timer: Dictionary = {}) -> String:
	if spin_active:
		return "Hold to charge. Release on gold when the table looks away." if _in_flight(last_result) and not last_result.get("nudged", false) else "No more bets. Watch the wheel."
	if payout_active:
		return "The croupier marks the number and pays the layout."
	var last_bias_exploitation := _copy_dict(last_result.get("bias_exploitation", {}))
	if int(last_bias_exploitation.get("heat", 0)) > 0:
		return str(last_result.get("summary", "The croupier notices your repeated skew wins."))
	if not _copy_dict(session.get("bias_read", {})).is_empty():
		return str(_copy_dict(session.get("bias_read", {})).get("message", "You have a read on the wheel."))
	if not last_result.is_empty():
		return str(last_result.get("summary", "The wheel is ready for the next spin."))
	var focused_index := _focused_patron_index(session, _dictionary_array(table.get("patrons", [])))
	if focused_index >= 0:
		var patrons := _dictionary_array(table.get("patrons", []))
		var patron: Dictionary = patrons[focused_index]
		return "%s is selected. Follow their wager or fade it." % str(patron.get("name", "That player"))
	var bets := _bet_array(session.get("roulette_bets", []))
	if bets.is_empty():
		var seconds := int(round_timer.get("remaining_seconds", 0))
		if seconds > 0:
			return "Place chips or sit out. Next spin in %ds." % seconds
		return "Place chips or sit out the next spin."
	return "$%d on %d roulette space%s." % [_total_wager(bets), bets.size(), "" if bets.size() == 1 else "s"]


func _table_rules(table: Dictionary) -> Dictionary:
	return _copy_dict(table.get("rules", {}))


func _wheel_sequence(table: Dictionary) -> Array:
	var sequence := _string_array(table.get("wheel_sequence", []))
	if sequence.is_empty():
		sequence = AMERICAN_SEQUENCE.duplicate(true)
	return sequence


func _roulette_color(number: String) -> String:
	if number == "0" or number == "00":
		return "green"
	if RED_NUMBERS.has(number):
		return "red"
	if BLACK_NUMBERS.has(number):
		return "black"
	return "green"


func _pocket_color(number: String) -> Color:
	match _roulette_color(number):
		"red":
			return Color("#8e1026")
		"black":
			return Color("#111922")
		_:
			return Color("#0b7b4e")


func _is_zero(number: String) -> bool:
	return number == "0" or number == "00"


func _canonical_bet_id(type: String, numbers: Array) -> String:
	return "%s:%s" % [type, "-".join(_string_array(numbers))]


func _default_smoke_bet(stake: int) -> Dictionary:
	return {
		"id": "straight:17",
		"type": "straight",
		"numbers": ["17"],
		"stake": maxi(1, stake),
		"payout": 35,
		"label": "17",
		"family": "inside",
		"origin": "smoke_default",
		"placement": _vector_to_dict(_number_cell(17).get_center()),
	}


func _total_wager(bets: Array) -> int:
	var total := 0
	for bet_value in bets:
		if typeof(bet_value) == TYPE_DICTIONARY:
			total += maxi(0, int((bet_value as Dictionary).get("stake", 0)))
	return total


func _wager_total_for_family(bets: Array, family: String) -> int:
	var total := 0
	for bet_value in bets:
		if typeof(bet_value) == TYPE_DICTIONARY and str((bet_value as Dictionary).get("family", "")) == family:
			total += maxi(0, int((bet_value as Dictionary).get("stake", 0)))
	return total


func _range_strings(first: int, last: int) -> Array:
	var result: Array = []
	for n in range(first, last + 1):
		result.append(str(n))
	return result


func _even_numbers() -> Array:
	var result: Array = []
	for n in range(2, 37, 2):
		result.append(str(n))
	return result


func _odd_numbers() -> Array:
	var result: Array = []
	for n in range(1, 36, 2):
		result.append(str(n))
	return result


func _column_numbers(col: int) -> Array:
	var result: Array = []
	for row in range(12):
		result.append(str(row * 3 + col + 1))
	return result


func _bet_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for bet_value in value:
		if typeof(bet_value) != TYPE_DICTIONARY:
			continue
		var bet: Dictionary = (bet_value as Dictionary).duplicate(true)
		bet["type"] = str(bet.get("type", "straight"))
		bet["numbers"] = _string_array(bet.get("numbers", []))
		bet["stake"] = maxi(0, int(bet.get("stake", 0)))
		bet["payout"] = maxi(0, int(bet.get("payout", 0)))
		bet["label"] = str(bet.get("label", ",".join(_string_array(bet.get("numbers", [])))))
		bet["family"] = str(bet.get("family", "inside"))
		if not bet.has("id"):
			bet["id"] = _canonical_bet_id(str(bet.get("type", "straight")), _string_array(bet.get("numbers", [])))
		if not bet.has("placement"):
			bet["placement"] = _vector_to_dict(Vector2(480, 190))
		result.append(bet)
	return result


func _push_undo_state(state: Dictionary) -> void:
	var stack := _copy_array(state.get("roulette_undo_stack", []))
	stack.append(_bet_array(state.get("roulette_bets", [])))
	while stack.size() > 8:
		stack.pop_front()
	state["roulette_undo_stack"] = stack


func _pop_undo_state(state: Dictionary) -> Array:
	var stack := _copy_array(state.get("roulette_undo_stack", []))
	if stack.is_empty():
		return _bet_array(state.get("roulette_bets", []))
	var previous := _bet_array(stack.pop_back())
	state["roulette_undo_stack"] = stack
	return previous


func _bet_for_result_id(bets: Array, id: String) -> Dictionary:
	for bet_value in bets:
		if typeof(bet_value) == TYPE_DICTIONARY and str((bet_value as Dictionary).get("id", "")) == id:
			return (bet_value as Dictionary).duplicate(true)
	return {}


func _generate_dealer_profile(rng: RngStream, catch_base: int) -> Dictionary:
	return {
		"posture": str(rng.pick(["upright", "relaxed", "formal", "sharp"], "formal")),
		"tell": str(rng.pick(["waits before no more bets", "fingers the dolly", "checks late hands", "watches the rotor"], "watches the rotor")),
		"attention_base": clampi(catch_base + rng.randi_range(4, 18), 8, 70),
		"spin_style": str(rng.pick(["clean snap", "slow rotor", "fast ball", "quiet launch"], "clean snap")),
		"call_style": str(rng.pick(["formal", "dry", "warm", "clipped"], "formal")),
		"uniform_accent": str(rng.pick(["gold pin", "cyan tie", "pink cuffs", "black vest"], "gold pin")),
		"blink_offset": rng.randi_range(0, 2600),
		"late_bet_scrutiny": rng.randi_range(8, 18),
	}


func _generate_table_patrons(rng: RngStream, _depth: int) -> Array:
	var names := ["Nix", "Sal", "Dove", "Milo", "Anika", "Trent", "June", "Vale"]
	var styles := ["outside_red", "columns", "favorite_17", "dozens", "chaotic_spread"]
	var colors := ["blue", "pink", "yellow", "teal"]
	var tells := ["tracks chips", "leans in", "side eye", "wheel stare", "soft nod"]
	var count := rng.randi_range(2, MAX_VISIBLE_PATRONS)
	var picked_names := rng.pick_many(names, count)
	var patrons: Array = []
	for i in range(count):
		var mood := str(rng.pick(["chatty", "quiet", "tilted", "hopeful"], "quiet"))
		var snitch_risk := rng.randi_range(6, 32)
		if mood == "tilted":
			snitch_risk += 8
		elif mood == "chatty":
			snitch_risk -= 4
		patrons.append({
			"id": "patron_%d" % i,
			"name": str(picked_names[i] if i < picked_names.size() else "Patron"),
			"seat": i,
			"mood": mood,
			"bet_style": str(rng.pick(styles, styles[0])),
			"cosmetic_bet": int(rng.pick([5, 10, 15, 20, 25], 10)),
			"rapport": rng.randi_range(42, 62),
			"chip_color": str(colors[i % colors.size()]),
			"snitch_risk": clampi(snitch_risk, 4, 50),
			"chip_stack": rng.randi_range(20, 120),
			"watching": rng.randi_range(0, 100) >= 45,
			"silhouette": str(rng.pick(["cap", "glasses", "coat", "rings"], "coat")),
			"tell": str(rng.pick(tells, tells[0])),
			"temper": str(rng.pick(["nosy", "careless", "loyal", "sharp"], "careless")),
			"seat_style": str(rng.pick(["vest", "jacket", "open"], "open")),
			"animation_offset": rng.randi_range(0, 3600),
			"snitch_threshold": rng.randi_range(18, 52),
		})
	return patrons


func _normalize_dealer_profile(value: Variant, table: Dictionary) -> Dictionary:
	var profile: Dictionary = value if typeof(value) == TYPE_DICTIONARY else {}
	if profile.is_empty():
		profile = _generate_dealer_profile(_default_table_rng(table, "dealer"), int(table.get("dealer_catch_base", 12)))
	profile["posture"] = str(profile.get("posture", "formal"))
	profile["tell"] = str(profile.get("tell", "watches the rotor"))
	profile["attention_base"] = clampi(int(profile.get("attention_base", 18)), 5, 80)
	profile["spin_style"] = str(profile.get("spin_style", "clean snap"))
	profile["call_style"] = str(profile.get("call_style", "formal"))
	profile["uniform_accent"] = str(profile.get("uniform_accent", "gold pin"))
	profile["blink_offset"] = maxi(0, int(profile.get("blink_offset", 0)))
	profile["late_bet_scrutiny"] = clampi(int(profile.get("late_bet_scrutiny", 10)), 0, 40)
	profile["read_style"] = str(profile.get("read_style", "slow sweep"))
	profile["gaze_speed"] = clampi(int(profile.get("gaze_speed", 95)), 45, 180)
	return profile


func _normalize_patrons(value: Variant, table: Dictionary) -> Array:
	var patrons := _dictionary_array(value)
	if patrons.is_empty() and not table.has("patrons"):
		patrons = _generate_table_patrons(_default_table_rng(table, "patrons"), 0)
	var result: Array = []
	for i in range(mini(patrons.size(), MAX_VISIBLE_PATRONS)):
		var patron: Dictionary = patrons[i]
		result.append({
			"id": str(patron.get("id", "patron_%d" % i)),
			"name": str(patron.get("name", "Patron")),
			"seat": int(patron.get("seat", i)),
			"mood": str(patron.get("mood", "quiet")),
			"bet_style": str(patron.get("bet_style", "outside_red")),
			"cosmetic_bet": maxi(1, int(patron.get("cosmetic_bet", maxi(1, int(patron.get("chip_stack", 40)) / 4)))),
			"rapport": clampi(int(patron.get("rapport", 50)), 0, 100),
			"chip_color": str(patron.get("chip_color", "blue")),
			"snitch_risk": clampi(int(patron.get("snitch_risk", 14)), 0, 60),
			"chip_stack": maxi(0, int(patron.get("chip_stack", 40))),
			"watching": bool(patron.get("watching", true)),
			"silhouette": str(patron.get("silhouette", "coat")),
			"tell": str(patron.get("tell", "leans in")),
			"temper": str(patron.get("temper", "careless")),
			"seat_style": str(patron.get("seat_style", "open")),
			"animation_offset": maxi(0, int(patron.get("animation_offset", i * 640))),
			"snitch_threshold": clampi(int(patron.get("snitch_threshold", 30)), 4, 70),
		})
	return result


func _patron_view(table: Dictionary, last: Dictionary, now: int, ui: Dictionary, nudge: Dictionary) -> Array:
	var patrons := GameModule.patrons_with_talk_focus(_patrons_for_surface(table, last, now), ui.get("focused_talk_speaker", {}))
	var eyes: Array = nudge.get("eyes", [])
	if eyes.is_empty() or not _in_flight(last):
		return patrons
	for i in range(mini(patrons.size(), eyes.size() - 1)):
		var looking := bool(eyes[i + 1])
		var guest: Dictionary = patrons[i]
		guest.watching_player = looking
		guest.covered = not looking
		guest.tell_active = looking
		guest.lean = 4.0 if looking else -2.0
		guest.behavior = "watching" if looking else "away"
	return patrons


func _patrons_for_surface(table: Dictionary, last_result: Dictionary, now_msec: int = -1) -> Array:
	var patrons := _dictionary_array(table.get("patrons", []))
	var now := now_msec if now_msec >= 0 else Time.get_ticks_msec()
	if bool(_roulette_phase_status_for_result(last_result, now).get("spin_active", false)):
		patrons = _dictionary_array(last_result.get("presentation_patrons", patrons))
		last_result = {}
	var visible_count := mini(patrons.size(), MAX_VISIBLE_PATRONS)
	var visible_patrons: Array = []
	for i in range(visible_count):
		var patron: Dictionary = patrons[i]
		var result_bonus := 0
		if not last_result.is_empty():
			var number := str(last_result.get("winning_number", ""))
			result_bonus = -4 if str(patron.get("bet_style", "")).find(number) >= 0 else 6
		var rapport_adjust := int((50 - clampi(int(patron.get("rapport", 50)), 0, 100)) / 5)
		var risk := clampi(int(patron.get("snitch_risk", 0)) + result_bonus + rapport_adjust, 0, 60)
		var phase := float((now + int(patron.get("animation_offset", 0))) % 2200) / 2200.0
		var watching := bool(patron.get("watching", true)) and risk > 0
		var threshold := int(patron.get("snitch_threshold", 30))
		var tell_active := watching and (risk >= threshold or (phase > 0.58 and phase < 0.82))
		patron["covered"] = false
		patron["watching_player"] = watching
		patron["active_snitch_risk"] = risk
		patron["behavior_phase"] = phase
		patron["tell_active"] = tell_active
		patron["lean"] = (float(risk) / 60.0) * 5.0
		patron["behavior"] = "snitch tell" if tell_active else _patron_behavior_label(patron, last_result)
		var wager := _patron_roulette_wager(patron, table, i)
		if not wager.is_empty():
			patron["visible_bet"] = {
				"id": str(wager.get("id", "")),
				"label": str(wager.get("label", "roulette")),
				"stake": int(wager.get("patron_stake", wager.get("stake", 1))),
			}
		visible_patrons.append(patron)
	return visible_patrons


func _patron_behavior_label(patron: Dictionary, last_result: Dictionary) -> String:
	if last_result.is_empty():
		return str(patron.get("bet_style", "watching")).replace("_", " ")
	var number := str(last_result.get("winning_number", ""))
	if str(patron.get("bet_style", "")).find(number) >= 0:
		return "grinning"
	return str(patron.get("mood", "watching"))


func _patron_snitch_pressure(patrons: Array) -> int:
	var total := 0
	for patron_value in patrons:
		if typeof(patron_value) != TYPE_DICTIONARY:
			continue
		var patron: Dictionary = patron_value
		if bool(patron.get("watching_player", false)):
			total += int(patron.get("active_snitch_risk", 0))
	return total


func _roulette_motion_active(table: Dictionary, now_msec: int) -> bool:
	return bool(_roulette_phase_status(table, now_msec).get("motion_active", false))


func _surface_time_msec_for_result(ui_state: Dictionary, last_result: Dictionary) -> int:
	if ui_state.has("surface_time_msec"):
		return maxi(0, int(ui_state.get("surface_time_msec", 0)))
	if not last_result.is_empty():
		return int(last_result.get("resolved_at_msec", 0)) + _spin_duration(last_result) + PAYOUT_ANIMATION_DURATION_MSEC + ROULETTE_RESULT_REVEAL_MSEC + 1
	return Time.get_ticks_msec()


func _roulette_phase_status(table: Dictionary, now_msec: int) -> Dictionary:
	return _roulette_phase_status_for_result(table.get("last_result", {}), now_msec)


func _roulette_ritual_phase(phase_status: Dictionary, barred: bool = false) -> String:
	if barred:
		return "betting"
	var elapsed_msec := int(phase_status.get("elapsed_msec", -1))
	if elapsed_msec < 0 or not bool(phase_status.get("motion_active", false)):
		return "betting"
	if elapsed_msec < ROULETTE_NO_MORE_BETS_MSEC:
		return "no_more_bets"
	if elapsed_msec < int(phase_status.duration_msec) - ROULETTE_BALL_SETTLE_MSEC:
		return "spin"
	if elapsed_msec < int(phase_status.duration_msec):
		return "ball_settle"
	return "croupier_settlement"


func _roulette_ritual_projection(ritual_phase: String, pending_bets: Array, last_result: Dictionary, phase_status: Dictionary, visible_bankroll: int, patrons: Array, suspicion: int) -> Dictionary:
	var settled_bets := _dictionary_array(last_result.get("bet_results", []))
	var locked_bets := _bet_array(last_result.get("bets", []))
	var pending_total := _total_wager(pending_bets)
	var at_risk_total := _total_wager(locked_bets) if ritual_phase != "betting" else 0
	var payout_elapsed := maxi(0, int(phase_status.get("elapsed_msec", -1)) - _spin_duration(last_result))
	var settlement_beat := "idle"
	if ritual_phase == "croupier_settlement":
		settlement_beat = "clear_losers" if payout_elapsed < ROULETTE_CLEARING_MSEC else "pay_winners" if bool(phase_status.get("payout_active", false)) else "place_dolly"
	var croupier_behavior: String = str({
		"betting": "accepting_bets",
		"no_more_bets": "waving_off_bets",
		"spin": "watching_wheel",
		"ball_settle": "calling_pocket",
		"croupier_settlement": settlement_beat,
	}.get(ritual_phase, "idle"))
	var neighbor_actors: Array = []
	for patron_index in range(patrons.size()):
		var patron: Dictionary = patrons[patron_index] if typeof(patrons[patron_index]) == TYPE_DICTIONARY else {}
		neighbor_actors.append({
			"id": "roulette.neighbor.%d" % patron_index,
			"role": "neighbor",
			"behavior": str(patron.get("reaction", "watching")),
			"wager": maxi(0, int(patron.get("cosmetic_bet", patron.get("chip_stack", 0)))),
			"player_money_authority": false,
		})
	var actors: Array = [{
		"id": "roulette.croupier",
		"role": "croupier",
		"behavior": croupier_behavior,
		"settlement_beat": settlement_beat,
	}]
	actors.append_array(neighbor_actors)
	if suspicion > 0:
		actors.append({
			"id": "roulette.security",
			"role": "security",
			"behavior": "present" if suspicion < 60 else "watching_player",
			"heat": suspicion,
		})
	var energy_tier := "quiet" if patrons.size() <= 1 else "busy" if patrons.size() <= 2 else "packed"
	return {
		"phase": ritual_phase,
		"available_funds": maxi(0, visible_bankroll - pending_total),
		"total_new_stake": pending_total,
		"at_risk_stake": at_risk_total,
		"per_bet_resolutions": settled_bets if ritual_phase == "croupier_settlement" else [],
		"late_input_policy": "reject_without_charge" if ritual_phase != "betting" else "accept",
		"actors": actors,
		"scene_objects": [
			{"id": "roulette.wheel", "visual_state": "moving" if ritual_phase in ["spin", "ball_settle"] else "still", "authoritative_outcome_source": false},
			{"id": "roulette.ball", "visual_state": "travel" if ritual_phase == "spin" else "bounce" if ritual_phase == "ball_settle" else "pocket" if ritual_phase == "croupier_settlement" else "rest"},
			{"id": "roulette.dolly", "visual_state": "on_winner" if settlement_beat == "place_dolly" else "ready"},
			{"id": "roulette.felt", "functional_state": "locked" if ritual_phase != "betting" else "open", "pending_stack_count": pending_bets.size(), "at_risk_stack_count": locked_bets.size()},
		],
		"energy": {"tier": energy_tier, "rail_space": "open" if energy_tier == "quiet" else "limited" if energy_tier == "busy" else "crowded", "croupier_attention": "table" if suspicion <= 0 else "player"},
	}


func _roulette_phase_status_for_result(last_result_value: Variant, now_msec: int) -> Dictionary:
	var elapsed_msec := -1
	var duration := _spin_duration(_dict_ref(last_result_value))
	var spin_active := false
	var payout_active := false
	var result_reveal_active := false
	if typeof(last_result_value) == TYPE_DICTIONARY and not (last_result_value as Dictionary).is_empty():
		var last_result: Dictionary = last_result_value as Dictionary
		# Use the visible input clock when host projection lags.
		elapsed_msec = maxi(0, now_msec - int(last_result.get("resolved_at_msec", 0)))
		if not completed_presentation_spin_id.is_empty() and str(last_result.get("spin_id", "")) == completed_presentation_spin_id:
			elapsed_msec = maxi(elapsed_msec, duration + PAYOUT_ANIMATION_DURATION_MSEC + ROULETTE_RESULT_REVEAL_MSEC)
		if _in_flight(last_result):
			elapsed_msec = mini(elapsed_msec, duration - 1)
		spin_active = elapsed_msec >= 0 and elapsed_msec < duration
		payout_active = elapsed_msec >= duration and elapsed_msec < duration + PAYOUT_ANIMATION_DURATION_MSEC
		result_reveal_active = _roulette_result_reveal_active(last_result, elapsed_msec)
	return {
		"elapsed_msec": elapsed_msec, "duration_msec": duration,
		"spin_active": spin_active,
		"payout_active": payout_active,
		"result_reveal_active": result_reveal_active,
		"motion_active": spin_active or payout_active or result_reveal_active,
	}


func _roulette_result_reveal_active(last_result: Dictionary, elapsed_msec: int) -> bool:
	if last_result.is_empty():
		return false
	var reveal_start := _spin_duration(last_result) + PAYOUT_ANIMATION_DURATION_MSEC
	return elapsed_msec >= reveal_start and elapsed_msec < reveal_start + ROULETTE_RESULT_REVEAL_MSEC


func _apply_nudged_spin(spin: Dictionary, table: Dictionary, age_msec: int, held_msec: int = 0) -> Dictionary:
	var sequence := _wheel_sequence(table)
	var original: Dictionary = spin.physics
	var launch: Dictionary = original.launch.duplicate(true)
	# Replay in the solver's original coordinate frame, then restore exactly
	# the same numbered rotor. Never consult the wager or draw another bias.
	launch.rotor_angle0 = original.unweighted_angle
	# Preserve taps from a saved spin made before charging was introduced.
	var strike := {"power": 0.5, "strength": 1.0, "grade": "steady", "heat": int(spin.get("nudge_heat", 0)), "witnesses": []}
	if spin.has("nudge_plan"):
		strike = Nudge.sample(spin.nudge_plan, age_msec, held_msec)
	var physics := Dynamics.new().solve(launch, original.profile, sequence.size(), age_msec, float(strike.strength))
	var updated := spin.duplicate(false)
	updated.physics = physics
	updated["nudged"] = true
	updated["tap_msec"] = age_msec
	updated["hold_msec"] = held_msec
	updated["nudge_result"] = strike
	updated["duration_msec"] = physics.duration_msec
	updated.trajectory = physics.trajectory
	physics.erase("trajectory")
	physics.profile = original.profile
	updated.winning_index = physics.capture.index
	updated.deflector_index = physics.deflector_index
	_rotate_rotor(updated, sequence, int(original.number_shift))
	return updated


# Every pocket has identical geometry. Rotating the initial rotor by N whole
# pitches leaves every contact invariant. Apply odds policies here before the
# first frame, never steer the ball, and never reroll the sealed action.
func _align_rotor(spin: Dictionary, table: Dictionary, target: String, reason: String) -> Dictionary:
	var sequence := _wheel_sequence(table)
	var index := sequence.find(target)
	if index < 0:
		return spin
	_rotate_rotor(spin, sequence, int(spin.winning_index) - index)
	spin.spin_id = "%s_%s_%s" % [spin.spin_id, reason, target]
	return spin


func _rotate_rotor(spin: Dictionary, sequence: Array, steps: int) -> void:
	var index := posmod(int(spin.winning_index) - steps, sequence.size())
	var target := str(sequence[index])
	var shift := steps * TAU / float(sequence.size())
	var physics: Dictionary = spin.physics
	physics.unweighted_angle = physics.launch.rotor_angle0
	physics.number_shift = steps
	var capture: Dictionary = physics.capture
	physics.launch.rotor_angle0 += shift
	physics.drop.rotor_angle += shift
	capture.final_rotor_angle += shift
	capture.relative_angle = fposmod(float(capture.final_ball_angle) - float(capture.final_rotor_angle), TAU)
	capture.index = index
	capture.number = target
	physics.relative_angle = capture.relative_angle
	physics.winning_index = index
	for frame in spin.trajectory:
		frame.wheel_angle += shift
	spin.winning_number = target
	spin.winning_index = index
	spin.winning_color = _roulette_color(target)


func _roulette_table_watch_status(table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var surface_patrons := _patrons_for_surface(table, {})
	var patron_pressure := _patron_snitch_pressure(surface_patrons)
	var profile := _copy_dict(table.get("dealer_profile", {}))
	var suspicion := run_state.suspicion_level() if run_state != null else 0
	var dealer_attention := clampi(int(table.get("dealer_catch_base", 12)) + int(profile.get("late_bet_scrutiny", 10)) + int(float(suspicion) * 0.35) + int(float(patron_pressure) * 0.25), 0, 100)
	var pit_status := run_state.pit_boss_watch_status(environment) if run_state != null else {}
	var watched := bool(pit_status.get("watched", false)) or patron_pressure >= 30 or dealer_attention >= 46
	var summary := ""
	if bool(pit_status.get("watched", false)):
		summary = str(pit_status.get("summary", "Staff attention is already on you."))
	elif patron_pressure >= 30:
		summary = "Patrons along the rail are tracking your hands."
	elif dealer_attention >= 46:
		summary = "The croupier is watching the wheel too closely."
	return {
		"watched": watched,
		"dealer_attention": dealer_attention,
		"patron_pressure": patron_pressure,
		"pit_boss_watched": bool(pit_status.get("watched", false)),
		"summary": summary,
	}


func _read_wheel_heat(_table: Dictionary, _run_state: RunState) -> int:
	return WHEEL_READ_FAILED_HEAT


func _chip_denominations(table: Dictionary) -> Array:
	var source: Array = table.get("chip_denominations", []) if typeof(table.get("chip_denominations", [])) == TYPE_ARRAY else []
	var values: Array = []
	for value in source:
		var chip := maxi(1, int(value))
		if not values.has(chip):
			values.append(chip)
	if values.is_empty():
		values = [1, 5, 10, 25]
	values.sort()
	return values


func _rng_float(rng: RngStream, min_value: float, max_value: float) -> float:
	if max_value < min_value:
		var old_min := min_value
		min_value = max_value
		max_value = old_min
	var raw := float(rng.randi_range(0, 1000000)) / 1000000.0
	return lerpf(min_value, max_value, raw)


func _default_table_rng(table: Dictionary, suffix: String) -> RngStream:
	var rng := RngStream.new()
	rng.configure(_stable_hash("%s:%s:%s" % [get_id(), str(table.get("table_name", "roulette")), suffix]))
	return rng


func _contact_times(source: Dictionary) -> Array:
	var moments := _copy_array(_dict_ref(source.get("physics", {})).get("impacts", []))
	for i in range(moments.size()):
		moments[i] = float(moments[i]) * float(source.get("physics", {}).get("duration_msec", Dynamics.SPIN_MSEC)) / 1000.0
	return moments


func _trajectory_keyframe(trajectory: Array, progress: float) -> Dictionary:
	if trajectory.is_empty():
		return {}
	# Time is sampled more densely around collisions. Legacy saves have
	# evenly spaced t values and radii in board coordinates.
	var low := 0
	var high := trajectory.size() - 1
	while high - low > 1:
		var mid := (low + high) >> 1
		if float(trajectory[mid].t) <= progress:
			low = mid
		else:
			high = mid
	var a: Dictionary = trajectory[low]
	var b: Dictionary = trajectory[high]
	var mix := clampf((progress - float(a.t)) / maxf(0.000001, float(b.t) - float(a.t)), 0.0, 1.0)
	return {
		"t": progress, "phase": str(b.get("phase", "rim")),
		"ball_angle": lerp_angle(float(a.ball_angle), float(b.ball_angle), mix),
		"wheel_angle": lerp_angle(float(a.wheel_angle), float(b.wheel_angle), mix),
		"radius_m": lerpf(float(a.get("radius_m", 0.0)), float(b.get("radius_m", 0.0)), mix),
		"height_m": lerpf(float(a.get("height_m", 0.0)), float(b.get("height_m", 0.0)), mix),
	}


func _surface_clock(surface) -> float:
	if surface != null and surface.has_method("surface_flicker"):
		return float(surface.surface_flicker())
	return float(Time.get_ticks_msec()) / 1000.0


func _draw_table_button(surface, rect: Rect2, label: String, action: String, index: int, accent: Color, enabled: bool = true, selected: bool = false) -> void:
	Salon.key(surface, rect, label, accent, enabled, selected, bool(surface.surface_region_hovered(action, index)))
	if enabled:
		surface.surface_add_exact_hit(rect, action, index)


func _chip_color(value: int) -> Color:
	if value >= 500:
		return Color("#b578e4")
	if value >= 250:
		return Color("#e38031")
	if value >= 100:
		return Color("#46506a")
	if value >= 50:
		return Color("#4787ed")
	if value >= 25:
		return Salon.RED
	if value >= 10:
		return Color("#b98831")
	if value >= 5:
		return Color("#08999b")
	return Color("#219364")


func _chip_color_name(name: String) -> Color:
	match name:
		"pink":
			return C_PINK
		"yellow":
			return C_YELLOW
		"teal":
			return C_TEAL
		"orange":
			return C_ORANGE
		"blue", "cyan":
			return C_CYAN
		_:
			return C_CYAN


func _patron_hair_color(patron: Dictionary) -> Color:
	match str(patron.get("silhouette", "coat")):
		"cap":
			return Color("#1b2338")
		"glasses":
			return Color("#2d1d32")
		"rings":
			return Color("#3a2430")
		_:
			return Color("#171022")


func _patron_jacket_color(patron: Dictionary) -> Color:
	match str(patron.get("seat_style", "open")):
		"vest":
			return Color("#172633")
		"jacket":
			return Color("#251930")
		_:
			return Color("#1c2230").lerp(_chip_color_name(str(patron.get("chip_color", "cyan"))), 0.22)


func _physics_summary(table: Dictionary) -> String:
	var profile := _normalize_physics_profile(table.get("physics_profile", {}))
	return "scatter %.0f deg, tilt %.1f" % [float(profile.get("diamond_scatter_degrees", 24.0)), float(profile.get("tilt_degrees", 0.0))]


func _rect_to_dict(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "w": rect.size.x, "h": rect.size.y}


func _rect_from_dict(value: Variant) -> Rect2:
	if typeof(value) != TYPE_DICTIONARY:
		return Rect2()
	var data: Dictionary = value
	return Rect2(float(data.get("x", 0.0)), float(data.get("y", 0.0)), float(data.get("w", 0.0)), float(data.get("h", 0.0)))


func _vector_to_dict(value: Vector2) -> Dictionary:
	return {"x": value.x, "y": value.y}


func _vector_from_dict(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if typeof(value) != TYPE_DICTIONARY:
		return fallback
	var data: Dictionary = value
	return Vector2(float(data.get("x", fallback.x)), float(data.get("y", fallback.y)))


func _array_ref(value: Variant) -> Array:
	return value as Array if typeof(value) == TYPE_ARRAY else []


func _dict_ref(value: Variant) -> Dictionary:
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}
