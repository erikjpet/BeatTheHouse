class_name BaccaratGame
extends GameModule


const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const CardShoeScript := preload("res://scripts/core/card_shoe.gd")
const TableVisualsScript := preload("res://scripts/games/table_game_visuals.gd")
const Read := preload("res://scripts/games/baccarat/shoe_read.gd")
const Tricks := preload("res://scripts/games/baccarat/tricks.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Sleight := preload("res://scripts/games/cheats/sleight.gd")
const Marks := preload("res://scripts/games/cheats/card_marks.gd")
const Shuffle := preload("res://scripts/games/cheats/shuffle.gd")
const Salon := preload("res://scripts/games/baccarat/salon.gd")
const ReplayScript := preload("res://scripts/games/sealed_action_replay.gd")
const ActionAuthorityScript := preload("res://scripts/core/blackjack_action_authority.gd")

const BACCARAT_DEAL_CHANNEL := "baccarat_deal"
const BACCARAT_PAYOUT_CHANNEL := "baccarat_payout"
const DEAL_ANIMATION_DURATION_MSEC := 4200
const PAYOUT_ANIMATION_DURATION_MSEC := 1600
const BACCARAT_SHOE_PHASE_MSEC := 400
const BACCARAT_DEAL_PHASE_MSEC := 1800
const BACCARAT_SQUEEZE_PHASE_MSEC := 2400
const BACCARAT_THIRD_CARD_PHASE_MSEC := 3600
const BACCARAT_RITUAL_PHASES := ["betting", "shoe", "deal", "squeeze_reveal", "third_card_rule", "settlement"]
const BACCARAT_SQUEEZE_ACTION := "baccarat_squeeze"
const TABLE_GAME_HOST_TRANSIENT_UI_KEYS := [
	"surface_time_msec", "drunk_scaled_surface_time_msec", "reduce_motion",
	"selected_action_id", "selected_action_kind", "selected_index",
	"focused_talk_speaker",
]
const HISTORY_LIMIT := 72
const BACCARAT_ROAD_ROWS := 6
const BACCARAT_ROAD_COLUMNS := 12
const CARD_SHOE_POS := Salon.SHOE_POS
const BACCARAT_SQUEEZE_REGION := Salon.SQUEEZE
const BACCARAT_SURFACE_BACK_RECT := Rect2(800, 12, 86, 34)

const BET_TARGETS := [
	{"id": "player_pair", "label": "PLAYER PAIR", "short": "P PAIR", "type": "pair", "family": "side", "payout_key": "player_pair_payout", "rect": Rect2(170, 218, 68, 68)},
	{"id": "banker_pair", "label": "BANKER PAIR", "short": "B PAIR", "type": "pair", "family": "side", "payout_key": "banker_pair_payout", "rect": Rect2(612, 218, 68, 68)},
	{"id": "player", "label": "PLAYER", "short": "PLAYER", "type": "main", "family": "main", "payout_key": "player_payout", "rect": Rect2(243, 224, 123, 73)},
	{"id": "tie", "label": "TIE", "short": "TIE", "type": "main", "family": "main", "payout_key": "tie_payout", "rect": Rect2(374, 227, 102, 78)},
	{"id": "banker", "label": "BANKER", "short": "BANKER", "type": "main", "family": "main", "payout_key": "banker_payout", "rect": Rect2(484, 224, 123, 73)},
]

const DECKS := 2
# The table settles for a moment before the croupier gathers the cards.
const SHUFFLE_PAUSE_MSEC := 450

var completed_presentation_hand_id := ""


func uses_room_focus() -> bool:
	return true


func sealed_action_authority_script() -> Script:
	return ActionAuthorityScript


func sealed_action_authority_contract() -> Dictionary:
	return {
		"resolve_proposal_method": &"_table_game_resolve_proposal",
		"wager_cost_proposal_method": &"_table_game_wager_cost_proposal",
		# Publish the full detached Baccarat candidate.
		"trusted_candidate_resolve_method": &"_table_game_resolve_candidate",
		"trusted_candidate_wager_method": &"_table_game_wager_cost_candidate",
		"trusted_candidate_first_proposal_owns_transaction": true,
		"compact_authority_evidence_method": &"_table_game_authority_evidence",
		"trusted_candidate_structural_replay_match": true,
		"host_auto_tick_method": &"_table_game_host_needs_auto_tick",
		"automatic_pending_recovery": true,
		"restore_recovery_session_method": &"_restore_baccarat_betting",
		"surface_intent_key": "",
		"surface_intent_index_key": "",
		"retry_surface_actions": ["table_game_retry_pending", "baccarat_retry_pending"],
		"cancel_surface_actions": ["table_game_cancel_pending", "baccarat_cancel_pending"],
		"proposal_requires_apply_key": "table_game_proposal_requires_apply",
		"authoritative_result_marker": "table_game_authoritative",
		"place_bet_action": "",
		"host_pointer_intent": true,
	}


func _restore_baccarat_betting(candidate: RunState, _session: Dictionary) -> void:
	# Give the player time to change restored bets even if the old countdown expired.
	var table := _table_state(candidate, candidate.current_environment)
	GameModule.reset_table_round_timer(table)


func enter(run_state: RunState, environment: Dictionary) -> Dictionary:
	var result: Dictionary = super.enter(run_state, environment)
	var table := _table_state_preview(run_state, environment)
	# The host's wallet hold is transient and must not be restarted by reopening this table.
	completed_presentation_hand_id = str(_draw_dict_view(table.get("last_result", {})).get("hand_id", ""))
	var rules := _table_rules(table)
	result["message"] = "%s steadies the shoe at %s. Table minimum %s; Banker commission %.0f%%." % [
		str(table.get("dealer_name", "The croupier")),
		str(table.get("table_name", "Baccarat")),
		PlayerTextScript.format_currency_amount(GameModule.presentation_currency_for_game(run_state, get_id(), environment), int(table.get("table_minimum", 20))),
		float(rules.get("banker_commission_rate", 0.05)) * 100.0,
	]
	return result


func generate_environment_state(_run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	var security: Dictionary = environment.get("security_profile", {}) if typeof(environment.get("security_profile", {})) == TYPE_DICTIONARY else {}
	var strictness := str(security.get("strictness", "boss"))
	var catch_base := 16
	match strictness:
		"boss":
			catch_base = 30
		"high":
			catch_base = 24
		"private", "uneven":
			catch_base = 20
		_:
			catch_base = 14
	var economic: Dictionary = environment.get("economic_profile", {}) if typeof(environment.get("economic_profile", {})) == TYPE_DICTIONARY else {}
	var table_min := maxi(20, int(economic.get("stake_floor", 10)))
	var table_max := maxi(table_min * 8, int(economic.get("stake_ceiling", table_min * 10)) * 10)
	var deck_count := DECKS
	var rules := _default_rules(deck_count)
	var shoe_state := _fresh_shoe_state(deck_count, rules, rng)
	var names := ["Salon Punto", "Velvet Shoe", "Golden Banker", "Lotus Table", "Midnight Baccarat"]
	var table := {
		"schema": "baccarat_table_state",
		"version": 1,
		"table_name": str(rng.pick(names, names[0])),
		"dealer_name": str(rng.pick(["Marisol", "Anika", "Vega", "June", "Sato"], "Marisol")),
		"variant": "mini_baccarat",
		"deck_count": deck_count,
		"rules": rules,
		"side_bets": [
			{"id": "player_pair", "label": "Player Pair", "payout": int(rules.get("player_pair_payout", 11))},
			{"id": "banker_pair", "label": "Banker Pair", "payout": int(rules.get("banker_pair_payout", 11))},
		],
		"dealer_profile": _generate_dealer_profile(rng, catch_base),
		"patrons": _generate_table_patrons(rng, int(environment.get("depth", 3))),
		"chip_denominations": [5, 10, 20, 25, 50, 100],
		"table_minimum": table_min,
		"table_maximum": table_max,
		"table_layout": "immersive_baccarat",
		"shoe_profile": _standard_shoe_profile(),
		"deal_profile": _standard_deal_profile(),
		"hands_played": 0,
		"reshuffle_count": 0,
		"commission_owed": 0,
		"last_bets": {},
		"last_result": {},
		"last_hand": {},
		"hand_history": [],
		"shoe_history": [],
		"dealer_catch_base": catch_base,
		"table_round_timer_started_msec": 0,
		"normalized_version": 1,
	}
	table.merge(shoe_state, true)
	return table


func environment_state_generated(run_state: RunState, environment: Dictionary, generated_state: Dictionary) -> void:
	_apply_grand_casino_dealer_assignment(generated_state, run_state, environment)


func surface_realtime_patch_preserves_host_state() -> bool:
	# Action commits refresh the complete surface.
	return true


func surface_realtime_uses_lightweight_ui_state() -> bool:
	return true


func surface_realtime_ui_state_keys() -> Array:
	# Borrow wagers and undo history from the sealed session.
	return TABLE_GAME_HOST_TRANSIENT_UI_KEYS


func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var table := _table_state_preview(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	var wager_currency := GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	var bets := _bet_dict(session.get("baccarat_bets", {}))
	var rebet := _bet_dict(session.get("baccarat_rebet", table.get("last_bets", {})))
	var chip_denominations := _chip_denominations(table)
	var selected_chip := int(session.get("selected_chip", chip_denominations[0]))
	var total_wager := _total_wager(bets)
	var last_result := _copy_dict(table.get("last_result", {}))
	var now_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var elapsed_msec := _baccarat_elapsed_msec(last_result, now_msec)
	var deal_active := not last_result.is_empty() and elapsed_msec >= 0 and elapsed_msec < DEAL_ANIMATION_DURATION_MSEC
	var payout_active := not last_result.is_empty() and elapsed_msec >= DEAL_ANIMATION_DURATION_MSEC and elapsed_msec < DEAL_ANIMATION_DURATION_MSEC + PAYOUT_ANIMATION_DURATION_MSEC
	var table_minimum := int(table.get("table_minimum", 20))
	var min_ready := total_wager >= table_minimum
	var can_deal := (total_wager <= 0 or min_ready) and not deal_active and not payout_active
	var timer_active := not deal_active and not payout_active
	var round_timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next hand") if timer_active else {}
	var table_notice := _table_notice(table, session, last_result, deal_active, payout_active, round_timer, wager_currency)
	var rules := _table_rules(table)
	var targets := _baccarat_bet_targets(table)
	var surface_patrons := GameModule.patrons_with_talk_focus(_patrons_for_surface(table, {} if deal_active else last_result, now_msec), ui_state.get("focused_talk_speaker", {}))
	var hand_explainer := _baccarat_hand_explainer(session, last_result, deal_active, payout_active, round_timer, wager_currency, can_deal, table_minimum)
	var tricks := _trick_state(table, session, run_state, environment, now_msec, deal_active, payout_active)
	var presented_history := _baccarat_presented_history(table, last_result, deal_active)
	var road_state := _baccarat_road_state(presented_history)
	var shoe_penetration := _baccarat_shoe_penetration(table)
	var squeeze_state := _baccarat_squeeze_state(last_result)
	var ritual_phase := _baccarat_ritual_phase(last_result, elapsed_msec)
	var visible_bankroll := run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else 0
	var crew_status := run_state.crew_play_active_status(get_id(), environment) if run_state != null else []
	var ritual_projection := _baccarat_ritual_projection(ritual_phase, bets, last_result, table, surface_patrons, crew_status, visible_bankroll, run_state.suspicion_level() if run_state != null else 0)
	var squeeze_progress := 1.0 if bool(ui_state.get("reduce_motion", false)) else clampf(float(session.get("baccarat_squeeze_progress", 0.0)), 0.0, 1.0)
	var authority_ledger: Dictionary = table.get("_blackjack_action_authority", {}) if typeof(table.get("_blackjack_action_authority", {})) == TYPE_DICTIONARY else {}
	var pending_delivery: Dictionary = authority_ledger.get("pending_delivery", {}) if typeof(authority_ledger.get("pending_delivery", {})) == TYPE_DICTIONARY else {}
	var spec := GameModule.surface_spec({
		"surface_renderer": "baccarat",
		"room_focus_size": Vector2(VisualStyleScript.GAME_BOARD_SIZE),
		"surface_button_navigation": true,
		"reduce_motion": bool(ui_state.get("reduce_motion", false)),
		"hands_played": int(table.get("hands_played", 0)),
		"guest_seat": int(session.get("guest_seat", -1)),
		"shuffle_next": _needs_new_shoe(table),
		"wager_currency": wager_currency,
		"surface_renderer_opaque": true,
		"surface_life": "immersive_table",
		"surface_cast": "dealer_table",
		"surface_controls_native": true,
		"surface_stake_controls_required": true,
		"surface_embeds_outcomes": true,
		"surface_suppresses_game_result_burst": true,
		"surface_animates_idle": true,
		"surface_dynamic_overlay_channels": [BACCARAT_DEAL_CHANNEL, BACCARAT_PAYOUT_CHANNEL],
		"surface_realtime_state_refresh": deal_active or payout_active or tricks.shuffle_busy,
		"money_presentation_pending": deal_active,
		"hand_elapsed_msec": elapsed_msec,
		"surface_state_labels": [
			{"label": "Wager", "value": PlayerTextScript.format_currency_amount(wager_currency, total_wager, true)},
			{"label": "Shoe", "value": str(table.get("shoe_label", "8-deck shoe"))},
		],
		"surface_animation_channels": _table_animation_channels(last_result, deal_active, payout_active),
		"surface_action_blocks": _surface_action_blocks(),
		"phase": "dealing" if deal_active else "payout" if payout_active else "betting",
		"ritual_contract": "game_ritual/1",
		"ritual_id": "baccarat.table.v1",
		"ritual_phase": ritual_phase,
		"ritual_phase_sequence": BACCARAT_RITUAL_PHASES.duplicate(),
		"ritual_projection": ritual_projection,
		"available_funds": int(ritual_projection.get("available_funds", 0)),
		"total_new_stake": int(ritual_projection.get("total_new_stake", 0)),
		"at_risk_stake": int(ritual_projection.get("at_risk_stake", 0)),
		"per_bet_resolutions": _dictionary_array(ritual_projection.get("per_bet_resolutions", [])),
		"ritual_actors": _dictionary_array(ritual_projection.get("actors", [])),
		"ritual_scene_objects": _dictionary_array(ritual_projection.get("scene_objects", [])),
		"ritual_energy": _copy_dict(ritual_projection.get("energy", {})),
		"third_card_procedure": _baccarat_third_card_procedure(_copy_dict(last_result.get("hand", {}))),
		"table_name": str(table.get("table_name", "Baccarat")),
		"dealer_name": str(table.get("dealer_name", "Croupier")),
		"dealer_profile": _copy_dict(table.get("dealer_profile", {})),
		"patrons": surface_patrons,
		"patron_wager_action": "baccarat_patron_bet",
		"snitch_pressure": _patron_snitch_pressure(surface_patrons),
		"suspicion_level": run_state.suspicion_level() if run_state != null else 0,
		"crew_play_status": crew_status,
		"dealer_attention_pressure": 10 if deal_active else 6 if payout_active else 0,
		"rules": rules,
		"bet_targets": targets,
		"baccarat_bets": bets,
		"baccarat_rebet": rebet,
		"selected_chip": selected_chip,
		"selected_stake": selected_chip,
		"chip_denominations": chip_denominations,
		"chip_stack": TableVisualsScript.chip_stack_for_stake(total_wager, chip_denominations),
		"total_wager_cost": total_wager,
		"table_minimum": int(table.get("table_minimum", 20)),
		"table_maximum": int(table.get("table_maximum", 500)),
		"can_deal": can_deal,
		"can_clear": not bets.is_empty() and not deal_active and not payout_active,
		"can_undo": not (_copy_array(session.get("baccarat_undo_stack", [])).is_empty()) and not deal_active and not payout_active,
		"can_rebet": not rebet.is_empty() and not deal_active and not payout_active,
		"commission_owed": int(table.get("commission_owed", 0)) - (int(last_result.get("commission", 0)) if deal_active else 0),
		"shoe_remaining": int(table.get("shoe_remaining", 0)),
		"shoe_label": str(table.get("shoe_label", "")),
		"cut_card_remaining": int(table.get("cut_card_remaining", 0)),
		"shoe_penetration": shoe_penetration,
		"reshuffle_pending": bool(table.get("reshuffle_pending", false)),
		"last_result": last_result,
		"last_hand": _copy_dict(table.get("last_hand", {})),
		"hand_history": presented_history,
		"baccarat_road": road_state,
		"baccarat_scoreboard": road_state,
		"baccarat_squeeze_reveal": squeeze_state,
		"baccarat_squeeze_progress": squeeze_progress,
		"baccarat_squeeze_available": ritual_phase == "squeeze_reveal" and not squeeze_state.is_empty(),
		"commission_this_hand": 0 if deal_active else int(last_result.get("commission", 0)),
		"commission_running_total": int(table.get("commission_owed", 0)) - (int(last_result.get("commission", 0)) if deal_active else 0),
		"deal_animation_events": _dictionary_array(last_result.get("animation_events", [])),
		"baccarat_explainer": hand_explainer,
		"result_message": str(last_result.get("summary", "")) if not deal_active else "",
		"surface_back_rect": {"x": BACCARAT_SURFACE_BACK_RECT.position.x, "y": BACCARAT_SURFACE_BACK_RECT.position.y, "w": BACCARAT_SURFACE_BACK_RECT.size.x, "h": BACCARAT_SURFACE_BACK_RECT.size.y},
		"table_notice": table_notice,
		"table_round_timer": round_timer,
		"native_selected_surface_actions": _selected_surface_actions(bets),
		"surface_action_bindings": {
			"legal": {"action": "baccarat_deal", "index": 0},
			"cheat": {"action": "baccarat_mark", "index": -1},
			"surface_stake_down": {"action": "baccarat_clear", "index": 0},
			"surface_stake_up": {"action": "baccarat_chip", "index": 0},
			"surface_stake_max": {"action": "baccarat_max_bet", "index": 0},
		},
		"surface_audio": GameModule.surface_audio_spec({
			"profile_id": "baccarat_table",
			"selection_seed": run_state.seed_value if run_state != null else 1,
			"action_cues": {
				"baccarat_chip": "baccarat_chip",
				"baccarat_bet": "baccarat_chip",
				"baccarat_patron_bet": "baccarat_chip",
				"baccarat_clear": "baccarat_chip",
				"baccarat_undo": "baccarat_chip",
				"baccarat_rebet": "baccarat_chip",
				"baccarat_deal": "baccarat_deal",
				"baccarat_guest": "baccarat_chip",
				"baccarat_follow": "baccarat_chip",
				"baccarat_mark": "cheat_lift",
				"baccarat_cut": "cheat_square",
				"surface_stake_up": "baccarat_chip",
				"surface_stake_down": "baccarat_chip",
				"surface_stake_max": "baccarat_chip",
			},
			"state_sync": {
				"method": "baccarat_table_state",
				"deal_animation_channel": BACCARAT_DEAL_CHANNEL,
				"payout_animation_channel": BACCARAT_PAYOUT_CHANNEL,
			},
		}),
	})
	spec.merge(tricks, true)
	if not pending_delivery.is_empty():
		spec["table_game_host_pending_delivery"] = pending_delivery.duplicate(true)
		spec["table_game_host_retry_available"] = true
		spec["table_game_host_cancel_available"] = true
		spec["table_notice"] = "A sealed action is waiting. Retry it or cancel back to the prior table ceremony."
		spec["can_deal"] = false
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


func surface_realtime_state_patch(run_state: RunState, environment: Dictionary, ui_state: Dictionary, current_surface_state: Dictionary = {}) -> Dictionary:
	var table := _peek_table_state(environment)
	if table.is_empty():
		return {}
	var session := _realtime_session_view(table, ui_state, current_surface_state)
	var wager_currency := str(current_surface_state.get("wager_currency", GameModule.presentation_currency_for_game(run_state, get_id(), environment))).strip_edges().to_lower()
	if wager_currency != "chips":
		wager_currency = "cash"
	var bets := _bet_dict(session.get("baccarat_bets", current_surface_state.get("baccarat_bets", {})))
	var total_wager := _total_wager(bets)
	# Stored results are immutable between sealed actions.
	var last_result := _draw_dict_view(table.get("last_result", current_surface_state.get("last_result", {})))
	var now_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var elapsed_msec := _baccarat_elapsed_msec(last_result, now_msec)
	var deal_active := not last_result.is_empty() and elapsed_msec >= 0 and elapsed_msec < DEAL_ANIMATION_DURATION_MSEC
	var payout_active := not last_result.is_empty() and elapsed_msec >= DEAL_ANIMATION_DURATION_MSEC and elapsed_msec < DEAL_ANIMATION_DURATION_MSEC + PAYOUT_ANIMATION_DURATION_MSEC
	var table_minimum := int(table.get("table_minimum", current_surface_state.get("table_minimum", 20)))
	var min_ready := total_wager >= table_minimum
	var can_deal := (total_wager <= 0 or min_ready) and not deal_active and not payout_active
	var timer_active := not deal_active and not payout_active
	var round_timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next hand") if timer_active else {}
	var table_notice := _table_notice(table, session, last_result, deal_active, payout_active, round_timer, wager_currency)
	var hand_explainer := _baccarat_hand_explainer(session, last_result, deal_active, payout_active, round_timer, wager_currency, can_deal, table_minimum)
	var tricks := _trick_state(table, session, run_state, environment, now_msec, deal_active, payout_active)
	var ritual_phase := _baccarat_ritual_phase(last_result, elapsed_msec)
	var patch := {
		"surface_realtime_state_refresh": deal_active or payout_active or tricks.shuffle_busy,
		"money_presentation_pending": deal_active,
		"hand_elapsed_msec": elapsed_msec,
		"wager_currency": wager_currency,
		"surface_time_msec": now_msec,
		"surface_animation_channels": _table_animation_channels(last_result, deal_active, payout_active),
		"surface_action_blocks": _surface_action_blocks(),
		"phase": "dealing" if deal_active else "payout" if payout_active else "betting",
		"ritual_phase": ritual_phase,
		"baccarat_squeeze_progress": 1.0 if bool(ui_state.get("reduce_motion", false)) else clampf(float(session.get("baccarat_squeeze_progress", current_surface_state.get("baccarat_squeeze_progress", 0.0))), 0.0, 1.0),
		"baccarat_squeeze_available": ritual_phase == "squeeze_reveal" and not _baccarat_squeeze_state(last_result).is_empty(),
		"dealer_attention_pressure": 10 if deal_active else 6 if payout_active else 0,
		"can_deal": can_deal,
		"can_clear": not bets.is_empty() and not deal_active and not payout_active,
		"can_undo": not (_copy_array(session.get("baccarat_undo_stack", [])).is_empty()) and not deal_active and not payout_active,
		"can_rebet": not _bet_dict(session.get("baccarat_rebet", table.get("last_bets", {}))).is_empty() and not deal_active and not payout_active,
		"baccarat_explainer": hand_explainer,
		"result_message": str(last_result.get("summary", "")) if not deal_active else "",
		"table_notice": table_notice,
		"table_round_timer": round_timer,
		"native_selected_surface_actions": _selected_surface_actions(bets),
	}
	patch.merge(tricks)
	if deal_active != (str(current_surface_state.get("phase", "")) == "dealing"):
		var history := _baccarat_presented_history(table, last_result, deal_active)
		var road := _baccarat_road_state(history)
		patch["hand_history"] = history
		patch["baccarat_road"] = road
		patch["baccarat_scoreboard"] = road
		patch["commission_this_hand"] = 0 if deal_active else int(last_result.get("commission", 0))
		patch["commission_owed"] = int(table.get("commission_owed", 0)) - (int(last_result.get("commission", 0)) if deal_active else 0)
		patch["commission_running_total"] = patch["commission_owed"]
		patch["patrons"] = GameModule.patrons_with_talk_focus(_patrons_for_surface(table, {} if deal_active else last_result, now_msec), ui_state.get("focused_talk_speaker", {}))
	return patch


# Everything the table shows about marks, the shuffle and who is looking.
func _trick_state(table: Dictionary, session: Dictionary, run_state: RunState, environment: Dictionary, now: int, deal_active: bool, payout_active: bool) -> Dictionary:
	var shuffle: Dictionary = table.get("shuffle", {})
	var marks: Array = table.get("marks", [])
	var waiting := not shuffle.is_empty() and now < int(shuffle.at)
	var shuffling := not deal_active and not payout_active and Shuffle.active(shuffle, now)
	var at_rest := not deal_active and not payout_active and not shuffling and not waiting
	var played := int(table.get("hands_played", 0)) - int(table.get("calls_from", 0))
	var remaining := int(table.get("shoe_remaining", 0))
	if shuffling or waiting:
		remaining = 0 if shuffling else int(table.last_hand.get("shoe_remaining_after", 0))
	return {
		"eyes": Tricks.eyes(table, session, run_state, environment),
		"nick": session.get("nick", {}) if at_rest else {},
		"nick_green": Marks.green(self, run_state),
		"mark_targets": Tricks.targets(table) if at_rest else [],
		"marks": marks,
		"mark_heat": Sleight.quote(self, run_state, environment, _trick_heat(Tricks.MARK, run_state)),
		# The first four cards out go Player, Banker, Player, Banker.
		"next_marks": Marks.flags(marks, table.get("shoe", []).slice(0, 4)) if at_rest and not marks.is_empty() else [],
		"follow": bool(session.get("follow", false)),
		"slug_heat": Sleight.quote(self, run_state, environment, _trick_heat(Tricks.SLUG, run_state)),
		"shuffle": shuffle if shuffling else {},
		"shuffling": shuffling,
		"shuffle_busy": waiting or (shuffling and (int(shuffle.get("cut", -1)) >= 0 or Shuffle.stage(shuffle, now).name != "cut")),
		"calls": table.get("calls", []).slice(maxi(0, played)) if not deal_active and not shuffling else [],
		"trick_verdict": session.get("trick_verdict", {}),
		"mark_fx": session.get("mark_fx", {}),
		"cheat_beat": Shuffle.beat(shuffle, now) if shuffling else session.get("cheat_beat", {}),
		"shoe_remaining": remaining,
	}


func _baccarat_presented_history(table: Dictionary, last_result: Dictionary, deal_active: bool) -> Array:
	var history := _draw_array_view(table.get("hand_history", []))
	if deal_active and not history.is_empty() and str(_draw_dict_view(history[0]).get("hand_id", "")) == str(last_result.get("hand_id", "")):
		return history.slice(1)
	return history


func _baccarat_elapsed_msec(last_result: Dictionary, now_msec: int) -> int:
	# The input frame may be ahead of the next world tick. Keep the new
	# hand face down until that tick catches up instead of showing the result.
	var elapsed := maxi(0, now_msec - int(last_result.get("resolved_at_msec", 0)))
	if not completed_presentation_hand_id.is_empty() and str(last_result.get("hand_id", "")) == completed_presentation_hand_id:
		return maxi(elapsed, DEAL_ANIMATION_DURATION_MSEC + PAYOUT_ANIMATION_DURATION_MSEC)
	return elapsed


func _realtime_session_view(table: Dictionary, ui_state: Dictionary, current_surface_state: Dictionary) -> Dictionary:
	# Copy the ceremony envelope and borrow nested collections read-only.
	var host_ledger: Dictionary = table.get("_blackjack_action_authority", {}) if typeof(table.get("_blackjack_action_authority", {})) == TYPE_DICTIONARY else {}
	var stored_value: Variant = host_ledger.get("session", {}) if bool(host_ledger.get("initialized", false)) else current_surface_state
	var session: Dictionary = (stored_value as Dictionary).duplicate(false) if typeof(stored_value) == TYPE_DICTIONARY else current_surface_state.duplicate(false)
	for key in TABLE_GAME_HOST_TRANSIENT_UI_KEYS:
		if ui_state.has(key):
			session[key] = ui_state[key]
	return session


func draw_surface(surface, surface_state: Dictionary, _render_context: Dictionary = {}) -> bool:
	if str(surface_state.get("surface_renderer", "")) != "baccarat":
		return false
	surface.surface_begin_design_space(surface.surface_board_size())
	Salon.draw(surface, surface_state)
	surface.surface_end_design_space()
	return true


func surface_uses_auto_tick() -> bool:
	return true


func surface_needs_auto_tick(ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> bool:
	# Stored state is already normalized by every mutation path.
	var table := _peek_table_state(environment)
	if table.is_empty():
		return false
	var now_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var last_result: Variant = table.get("last_result", {})
	if typeof(last_result) == TYPE_DICTIONARY and not (last_result as Dictionary).is_empty():
		var elapsed_msec := _baccarat_elapsed_msec(last_result as Dictionary, now_msec)
		if elapsed_msec >= 0 and elapsed_msec < DEAL_ANIMATION_DURATION_MSEC + PAYOUT_ANIMATION_DURATION_MSEC:
			return false
	var timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next hand")
	if bool(timer.get("active", false)):
		return bool(timer.get("due", false))
	return typeof(last_result) == TYPE_DICTIONARY and not (last_result as Dictionary).is_empty()


func _table_game_host_needs_auto_tick(surface_time_msec: int, _run_state: RunState, environment: Dictionary) -> bool:
	var states_value: Variant = environment.get("game_states")
	if typeof(states_value) != TYPE_DICTIONARY:
		return false
	var table_value: Variant = (states_value as Dictionary).get("baccarat")
	if typeof(table_value) != TYPE_DICTIONARY:
		return false
	var table: Dictionary = table_value
	if str(table.get("schema")) != "baccarat_table_state":
		return false
	var last_result_value: Variant = table.get("last_result")
	if typeof(last_result_value) != TYPE_DICTIONARY or (last_result_value as Dictionary).is_empty():
		return false
	var elapsed_msec := _baccarat_elapsed_msec(last_result_value as Dictionary, surface_time_msec)
	if elapsed_msec >= 0 and elapsed_msec < DEAL_ANIMATION_DURATION_MSEC + PAYOUT_ANIMATION_DURATION_MSEC:
		return false
	var timer_started_msec := int(table.get("table_round_timer_started_msec", 0))
	if timer_started_msec == 0:
		return true
	return maxi(0, surface_time_msec - timer_started_msec) >= GameModule.TABLE_ROUND_START_DELAY_MSEC


func _peek_table_state(environment: Dictionary) -> Dictionary:
	# Callers must not mutate it or hold it across writes.
	var states: Variant = environment.get("game_states", {})
	if typeof(states) != TYPE_DICTIONARY:
		return {}
	var table: Variant = (states as Dictionary).get(get_id(), (states as Dictionary).get("baccarat", {}))
	if typeof(table) != TYPE_DICTIONARY or str((table as Dictionary).get("schema", "")) != "baccarat_table_state":
		return {}
	return table as Dictionary


func surface_auto_action_command(ui_state: Dictionary, run_state: RunState, environment: Dictionary, _surface_status: Dictionary = {}) -> Dictionary:
	var table := _table_state(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	if _surface_locked(table, session, run_state):
		return {"handled": false}
	var now_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next hand")
	if not bool(timer.get("active", false)):
		var last_result: Dictionary = _copy_dict(table.get("last_result", {}))
		if last_result.is_empty():
			return {"handled": false}
		timer = GameModule.table_round_timer_status(table, now_msec, "Next hand")
		_update_environment_table(environment, table)
		return {"handled": false}
	if not bool(timer.get("due", false)):
		return {"handled": false}
	session["baccarat_sit_out"] = _bet_dict(session.get("baccarat_bets", {})).is_empty()
	# Reuse manual Deal validation before the host can publish a delivery.
	var command := surface_action_command("baccarat_deal", 0, false, session, run_state, environment)
	GameModule.reset_table_round_timer(table)
	_update_environment_table(environment, table)
	if not bool(command.get("resolve", false)):
		return command
	command.erase("resolve")
	command["direct_resolve"] = true
	command["message"] = "The croupier deals; you sit this hand out." if bool(session.get("baccarat_sit_out", false)) else "The croupier deals the working baccarat bets."
	return command


func is_cheat_control(action: String, _ui_state: Dictionary, _run_state: RunState, _environment: Dictionary) -> bool:
	return action in ["baccarat_mark", "baccarat_follow", "baccarat_cut"]


func surface_action_command(surface_action: String, index: int, confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var table := _table_state(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	if surface_action == BACCARAT_SQUEEZE_ACTION:
		return _squeeze_command(session, table, run_state, confirm_requested)
	if _surface_locked(table, session, run_state):
		return _message_command(session, "No more bets while the hand is being dealt.")
	if surface_action != "baccarat_guest":
		session.erase("guest_seat")
	match surface_action:
		"baccarat_guest":
			if index >= -1 and index < table.patrons.size():
				session["guest_seat"] = -1 if session.get("guest_seat", -1) == index else index
			return GameModule.surface_command({"handled": true, "ui_state": session})
		"baccarat_chip":
			return _chip_command(index, session, table, GameModule.presentation_currency_for_game(run_state, get_id(), environment))
		"baccarat_bet":
			return _place_bet_command(index, session, run_state, table)
		"baccarat_patron_bet":
			return _patron_bet_command(index, session, run_state, table)
		"baccarat_clear":
			session["baccarat_undo_stack"] = _copy_array(session.get("baccarat_undo_stack", [])) + [_bet_dict(session.get("baccarat_bets", {}))]
			session["baccarat_bets"] = {}
			session.erase("table_social_alignment")
			session["table_notice"] = "Bets cleared."
			return GameModule.surface_command({"handled": true, "ui_state": session})
		"baccarat_undo":
			return _undo_command(session)
		"baccarat_rebet":
			return _rebet_command(session, run_state, table)
		"baccarat_max_bet":
			return _max_bet_command(session, run_state, table)
		"baccarat_deal":
			session.erase("baccarat_squeeze_origin")
			session.erase("baccarat_squeeze_progress")
			for key in ["nick", "trick_verdict", "mark_fx"]:
				session.erase(key)
			var total := _total_wager(_bet_dict(session.get("baccarat_bets", {})))
			if total <= 0:
				session["baccarat_sit_out"] = true
			elif total < int(table.get("table_minimum", 20)):
				return _message_command(session, "Baccarat table minimum is %s." % PlayerTextScript.format_currency_amount(GameModule.presentation_currency_for_game(run_state, get_id(), environment), int(table.get("table_minimum", 20))))
			if run_state != null and total > 0:
				var funding := run_state.preview_grand_casino_wager_funding(get_id(), total, environment)
				if not bool(funding.get("ok", false)):
					return _message_command(session, str(funding["message"]))
			if total > 0:
				session.erase("baccarat_sit_out")
				session["baccarat_rebet"] = session.baccarat_bets.duplicate()
			return GameModule.surface_command({
				"handled": true,
				"ui_state": session,
				"action_id": "deal_baccarat",
				"action_kind": "legal",
				"resolve": true,
				"skip_stake_validation": true,
				"preserve_surface_ui_state": false,
			})
		"baccarat_mark":
			return _mark_command(index, session, table, run_state)
		"baccarat_follow":
			session["follow"] = not bool(session.get("follow", false))
			return _message_command(session, "Watch the glowing pack when the croupier splits the deck. Cut there and those hands come back." if session.follow else "You stop following the cards.")
		"baccarat_cut":
			return _cut_command(index, session, table, run_state, environment)
		_:
			return {"handled": false}


func surface_pointer_uses_lightweight_ui_state(surface_action: String) -> bool:
	return surface_action == BACCARAT_SQUEEZE_ACTION


func surface_pointer_command(surface_action: String, _index: int, phase: String, board_position: Vector2, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if surface_action != BACCARAT_SQUEEZE_ACTION:
		return {"handled": false}
	var session := ui_state.duplicate(true)
	var table := _table_state_preview(run_state, environment)
	var last_result := _copy_dict(table.get("last_result", {}))
	var elapsed := _baccarat_elapsed_msec(last_result, GameModule.deterministic_time_msec(run_state, session))
	if _baccarat_ritual_phase(last_result, elapsed) != "squeeze_reveal" or _baccarat_squeeze_state(last_result).is_empty():
		return _message_command(session, "The card is not in the squeeze window; nothing changes.")
	if phase == "begin":
		if not BACCARAT_SQUEEZE_REGION.has_point(board_position):
			return _message_command(session, "Begin the squeeze on the raised card edge.")
		session["baccarat_squeeze_origin"] = board_position
		session["baccarat_squeeze_progress"] = 0.0
		return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true}, true)
	if phase == "cancel":
		session.erase("baccarat_squeeze_origin")
		return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true, "message": "The croupier squares the card; its value is unchanged."}, true)
	if phase in ["move", "end"] and session.has("baccarat_squeeze_origin"):
		var origin: Vector2 = session.get("baccarat_squeeze_origin", board_position)
		var distance := origin.distance_to(board_position)
		var prior_progress := clampf(float(session.get("baccarat_squeeze_progress", 0.0)), 0.0, 1.0)
		var next_progress := maxf(prior_progress, clampf(distance / 96.0, 0.0, 1.0))
		if phase == "end" and next_progress >= 0.85:
			next_progress = 1.0
		session["baccarat_squeeze_progress"] = next_progress
		if phase == "end":
			session.erase("baccarat_squeeze_origin")
		return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true, "message": "Card revealed." if next_progress >= 1.0 else "Drag again to finish the turn." if phase == "end" else ""}, true)
	return _message_command(session, "The croupier squares the incomplete squeeze; nothing changes.")


func wager_cost_for_context(action_id: String, _stake: int, _run_state: RunState, _environment: Dictionary, ui_state: Dictionary = {}) -> int:
	return _baccarat_wager_cost(action_id, ui_state)


func _baccarat_wager_cost(action_id: String, ui_state: Dictionary) -> int:
	if action_id == "deal_baccarat":
		return _total_wager(_bet_dict(ui_state.get("baccarat_bets", {})))
	return 0


func resolve_with_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	return _table_game_compatibility_simulation(action_id, stake, run_state, environment, rng, ui_state)


func _table_game_compatibility_simulation(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary) -> Dictionary:
	# Compatibility replay detaches only the table and RNG.
	if run_state == null or rng == null:
		return _empty_baccarat_result(action_id, stake, environment, "Baccarat simulation requires serialized run and RNG inputs.")
	# Copy only the active table.
	var simulation_environment := environment.duplicate(false)
	var source_game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var simulation_game_states := source_game_states.duplicate(false)
	var table_key := get_id() if source_game_states.has(get_id()) else "baccarat" if source_game_states.has("baccarat") else ""
	if not table_key.is_empty() and typeof(source_game_states.get(table_key, {})) == TYPE_DICTIONARY:
		simulation_game_states[table_key] = _detached_table_for_simulation(source_game_states.get(table_key, {}) as Dictionary)
	simulation_environment["game_states"] = simulation_game_states
	var simulation_rng := RngStream.new()
	simulation_rng.restore(rng.snapshot())
	var run_rng_seed := run_state.rng_seed
	var run_rng_state := run_state.rng_state
	var staffing_before := run_state.grand_casino_staffing.duplicate(true)
	var result := _resolve_baccarat_proposal_core(action_id, stake, run_state, simulation_environment, simulation_rng, ui_state.duplicate(true))
	run_state.rng_seed = run_rng_seed
	run_state.rng_state = run_rng_state
	run_state.grand_casino_staffing = staffing_before
	result.erase("table_game_proposal_requires_apply")
	result.erase("blackjack_host_apply_receipt")
	result.erase("blackjack_host_content_fingerprint")
	result["table_game_compatibility_simulation"] = true
	result["table_game_authoritative"] = false
	return result


func _detached_table_for_simulation(source: Dictionary) -> Dictionary:
	# Detach the shoe array before drawing.
	var table := source.duplicate(false)
	for key in ["shoe", "discard", "burn_cards", "hand_history", "shoe_history"]:
		var value: Variant = source.get(key, [])
		if typeof(value) == TYPE_ARRAY:
			table[key] = (value as Array).duplicate(false)
	for key in ["patrons", "shuffle", "marks", "calls", "card_log", "dealer_profile"]:
		var value: Variant = source.get(key, null)
		if typeof(value) == TYPE_ARRAY:
			table[key] = (value as Array).duplicate(true)
		elif typeof(value) == TYPE_DICTIONARY:
			table[key] = (value as Dictionary).duplicate(true)
	return table


func _table_game_resolve_proposal(action_id: String, stake: int, run_snapshot: Dictionary, rng_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot)
	var proposal_rng := RngStream.new()
	proposal_rng.restore(rng_snapshot)
	var result := _resolve_baccarat_proposal_core(action_id, stake, candidate, candidate.current_environment, proposal_rng, ui_state.duplicate(true))
	var input_fingerprint := ReplayScript.input_fingerprint(action_id, stake, run_snapshot, rng_snapshot, ui_state)
	return ReplayScript.resolution(input_fingerprint, result, candidate, proposal_rng)


func _table_game_resolve_candidate(action_id: String, stake: int, candidate: RunState, proposal_rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	if candidate == null or proposal_rng == null:
		return _empty_baccarat_result(action_id, stake, {}, "Baccarat resolution requires an isolated run and RNG candidate.")
	var result := _resolve_baccarat_proposal_core(
		action_id,
		stake,
		candidate,
		candidate.current_environment,
		proposal_rng,
		ui_state.duplicate(true)
	)
	# Commit Crew transfers inside the isolated candidate.
	if bool(result.get("ok", false)) and action_id.begins_with("crew_play:"):
		var table := _table_state_preview(candidate, candidate.current_environment).duplicate(false)
		var ledger: Dictionary = (table.get(ActionAuthorityScript.LEDGER_KEY, {}) as Dictionary).duplicate(false) if typeof(table.get(ActionAuthorityScript.LEDGER_KEY, {})) == TYPE_DICTIONARY else {}
		if not ledger.is_empty():
			ledger["checkpoint_fingerprint"] = candidate.action_authority_checkpoint_fingerprint()
			table[ActionAuthorityScript.LEDGER_KEY] = ledger
			_update_environment_table(candidate.current_environment, table)
	return result


func _table_game_wager_cost_proposal(action_id: String, stake: int, run_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var cost := _baccarat_wager_cost(action_id, ui_state)
	return ReplayScript.wager_proposal(cost, action_id, stake, run_snapshot, ui_state)


func _table_game_wager_cost_candidate(action_id: String, _stake: int, _candidate: RunState, ui_state: Dictionary = {}) -> int:
	return maxi(0, _baccarat_wager_cost(action_id, ui_state))


func _table_game_authority_evidence(candidate: RunState, action_id: String, stake: int, ui_state: Dictionary = {}) -> Dictionary:
	if candidate == null:
		return {}
	var table := _table_state_preview(candidate, candidate.current_environment)
	var evidence := ReplayScript.table_evidence(candidate, get_id(), table, action_id, stake, ui_state)
	# Baccarat v1 omits these fields from the persisted replay fingerprint.
	evidence.erase("run_status")
	evidence.erase("economic_state")
	evidence.erase("crew_play_state")
	return evidence


func _resolve_baccarat_proposal_core(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	if action_id == Tricks.MARK:
		return _resolve_mark(run_state, environment, ui_state)
	if action_id == Tricks.SLUG:
		return _resolve_slug(run_state, environment, ui_state)
	if action_id != "deal_baccarat":
		return super.resolve_with_context(action_id, stake, run_state, environment, rng, ui_state)
	var result_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var table := _table_state(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	var bets := _bet_dict(session.get("baccarat_bets", {}))
	var sit_out := bool(session.get("baccarat_sit_out", false)) and bets.is_empty()
	if bets.is_empty() and not sit_out:
		bets = _default_smoke_bets(maxi(stake, int(table.get("table_minimum", 20))))
	var total_wager := _total_wager(bets)
	if total_wager <= 0 and not sit_out:
		return _empty_baccarat_result(action_id, stake, environment, "Place a baccarat bet first.")
	if run_state != null and total_wager > run_state.wager_balance_for_game(get_id(), environment):
		return _empty_baccarat_result(action_id, total_wager, environment, "You do not have enough bankroll for those baccarat chips.")
	var min_total := int(table.get("table_minimum", 20))
	if total_wager > 0 and total_wager < min_total:
		return _empty_baccarat_result(action_id, total_wager, environment, "Baccarat table minimum is %s." % PlayerTextScript.format_currency_amount(GameModule.presentation_currency_for_game(run_state, get_id(), environment), min_total))

	var marks: Array = table.get("marks", [])
	var called := _pending_call(table)
	var rules := _table_rules(table)
	var hand := _resolve_baccarat_hand(table, rng, result_msec, rules)
	var settlement := _settle_baccarat_bets(bets, hand, rules)
	var bankroll_delta := int(settlement.get("bankroll_delta", 0))
	var message := _baccarat_result_message(hand, settlement, bankroll_delta)
	if sit_out:
		message = "You sit out the baccarat hand. %s" % message
	_update_table_after_hand(table, bets, hand, settlement, bankroll_delta, rng, result_msec)
	_prepare_next_shoe(table, rng, result_msec, run_state)
	_apply_patron_rapport_after_baccarat(table, session, bets, str(hand.get("winner", "")))
	_update_environment_table(environment, table)
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = bankroll_delta
	deltas["messages"] = [message]
	deltas["story_log"] = [{
		"type": "game_action",
		"game_id": get_id(),
		"action_id": action_id,
		"won": bankroll_delta > 0,
		"stake_cost": total_wager,
		"sat_out": sit_out,
		"bankroll_delta": bankroll_delta,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"suspicion_delta": 0,
		"environment_id": environment.get("id", ""),
		"baccarat_winner": str(hand.get("winner", "")),
	}]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "legal",
		"stake": total_wager,
		"bankroll_delta": bankroll_delta,
		"deltas": deltas,
		"won": bankroll_delta > 0,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
	})
	result["baccarat_winner"] = str(hand.get("winner", ""))
	result["hold_money_for_presentation"] = true
	result["baccarat_hand"] = hand
	result["baccarat_bets"] = bets.duplicate(true)
	result["baccarat_bet_results"] = _dictionary_array(settlement.get("bet_results", []))
	result["baccarat_total_wager"] = total_wager
	result["baccarat_sat_out"] = sit_out
	result["baccarat_commission"] = int(settlement.get("commission", 0))
	result["baccarat_animation_events"] = _dictionary_array(hand.get("animation_events", []))
	# A bet that follows a mark or a stacked cut is not an honest one.
	result["baccarat_edge_used"] = total_wager > 0 and (not called.is_empty() or Marks.flags(marks, (hand.player_cards + hand.banker_cards).slice(0, 4)).has(true))
	result["baccarat_road"] = _baccarat_road_state(table.get("hand_history", []))
	result["baccarat_shoe_penetration"] = _baccarat_shoe_penetration(table)
	result["table_game_proposal_requires_apply"] = true
	return result


func environment_object_state(_run_state: RunState, environment: Dictionary) -> Dictionary:
	var table := _table_state_preview(null, environment)
	var last_result := _copy_dict(table.get("last_result", {}))
	var winner := str(last_result.get("winner", "")).capitalize()
	return {
		"runtime_state": {
			"active": true,
			"status_label": "BAC %s" % (winner.left(6) if not winner.is_empty() else "OPEN"),
			"hands_played": int(table.get("hands_played", 0)),
			"shoe_remaining": int(table.get("shoe_remaining", 0)),
			"patron_count": _dictionary_array(table.get("patrons", [])).size(),
		},
		"visual_state": {
			"prop": "baccarat_table",
			"badge": "BAC",
			"summary": "Croupier, shoe, patrons, Player/Banker/Tie felt.",
		},
	}


func _resolve_baccarat_hand(table: Dictionary, rng: RngStream, result_msec: int = 0, prepared_rules: Dictionary = {}) -> Dictionary:
	var rules := prepared_rules if not prepared_rules.is_empty() else _table_rules(table)
	var pending: Dictionary = table.get("shuffle", {})
	if not pending.is_empty():
		# Nobody took the red card, so the croupier cuts.
		if int(pending.cut) < 0:
			table["shoe"] = Shuffle.cut_cards(table.shoe, int(pending.dealer_cut))
		table["shuffle"] = {}
	if _needs_new_shoe(table):
		var fresh := _fresh_shoe_state(int(table.get("deck_count", 8)), rules, rng)
		for key in fresh.keys():
			table[key] = fresh[key]
		table["shuffle"] = {}
		table["reshuffle_count"] = int(table.get("reshuffle_count", 0)) + 1
	var shoe: Array = table.get("shoe", []) if typeof(table.get("shoe", [])) == TYPE_ARRAY else []
	var player: Array = []
	var banker: Array = []
	player.append(_draw_one(shoe))
	banker.append(_draw_one(shoe))
	player.append(_draw_one(shoe))
	banker.append(_draw_one(shoe))
	var player_initial := _hand_total(player)
	var banker_initial := _hand_total(banker)
	var natural := player_initial >= 8 or banker_initial >= 8
	var player_third_card := {}
	var banker_third_card := {}
	var player_third_value := -1
	var player_drew := false
	var banker_drew := false
	if not natural:
		if Read.player_draws(player_initial):
			player_third_card = _draw_one(shoe)
			player.append(player_third_card)
			player_third_value = _baccarat_card_value(player_third_card)
			player_drew = true
		var banker_total_after_player := _hand_total(banker)
		if Read.banker_draws(banker_total_after_player, player_third_value):
			banker_third_card = _draw_one(shoe)
			banker.append(banker_third_card)
			banker_drew = true
	var player_total := _hand_total(player)
	var banker_total := _hand_total(banker)
	var winner := "tie"
	if player_total > banker_total:
		winner = "player"
	elif banker_total > player_total:
		winner = "banker"
	var used_cards: Array = []
	used_cards.append_array(_card_array(player))
	used_cards.append_array(_card_array(banker))
	var discard: Array = table.get("discard", []) if typeof(table.get("discard", [])) == TYPE_ARRAY else []
	discard.append_array(used_cards)
	table["shoe"] = shoe
	table["discard"] = discard
	table["shoe_remaining"] = shoe.size()
	table["shoe_composition_count"] = -1
	table["reshuffle_pending"] = shoe.size() <= int(table.get("cut_card_remaining", 84))
	return {
		"hand_id": "baccarat_%d_%d" % [int(table.get("hands_played", 0)) + 1, maxi(0, result_msec)],
		"player_cards": _card_array(player),
		"banker_cards": _card_array(banker),
		"player_initial_total": player_initial,
		"banker_initial_total": banker_initial,
		"player_total": player_total,
		"banker_total": banker_total,
		"winner": winner,
		"natural": natural,
		"player_drew": player_drew,
		"banker_drew": banker_drew,
		"player_third_value": player_third_value,
		"player_pair": _same_rank(player.slice(0, 2)),
		"banker_pair": _same_rank(banker.slice(0, 2)),
		"cards_used": used_cards.size(),
		"shoe_remaining_after": shoe.size(),
		"reshuffle_pending": bool(table.get("reshuffle_pending", false)),
		"animation_events": _baccarat_deal_events(player, banker, natural, player_drew, banker_drew, winner),
	}


func _settle_baccarat_bets(bets_value: Variant, hand: Dictionary, rules: Dictionary = {}) -> Dictionary:
	var bets := _bet_dict(bets_value)
	var bet_results: Array = []
	var bankroll_delta := 0
	var commission_total := 0
	for bet_id in bets.keys():
		var stake := maxi(0, int(bets.get(bet_id, 0)))
		if stake <= 0:
			continue
		var won := false
		var push := false
		var payout := 0
		var commission := 0
		match str(bet_id):
			"player":
				if str(hand.get("winner", "")) == "player":
					won = true
					payout = stake * int(rules.get("player_payout", 1))
				elif str(hand.get("winner", "")) == "tie":
					push = true
			"banker":
				if str(hand.get("winner", "")) == "banker":
					won = true
					payout = stake * int(rules.get("banker_payout", 1))
					commission = _banker_commission(stake, rules)
					payout = maxi(0, payout - commission)
				elif str(hand.get("winner", "")) == "tie":
					push = true
			"tie":
				if str(hand.get("winner", "")) == "tie":
					won = true
					payout = stake * int(rules.get("tie_payout", 8))
			"player_pair":
				if bool(hand.get("player_pair", false)):
					won = true
					payout = stake * int(rules.get("player_pair_payout", 11))
			"banker_pair":
				if bool(hand.get("banker_pair", false)):
					won = true
					payout = stake * int(rules.get("banker_pair_payout", 11))
			_:
				pass
		# Return winning and pushed stakes exactly once.
		var stake_return := stake if won or push else 0
		var gross_return := stake_return + (payout if won else 0)
		var net := gross_return - stake
		bankroll_delta += net
		commission_total += commission
		bet_results.append({
			"id": str(bet_id),
			"stake": stake,
			"won": won,
			"push": push,
			"payout": payout,
			"stake_return": stake_return,
			"gross_return": gross_return,
			"commission": commission,
			"net": net,
			"label": _target_label(str(bet_id)),
		})
	return {
		"bankroll_delta": bankroll_delta,
		"commission": commission_total,
		"bet_results": bet_results,
	}


func _update_table_after_hand(table: Dictionary, bets: Dictionary, hand: Dictionary, settlement: Dictionary, bankroll_delta: int, rng: RngStream, result_msec: int = 0) -> void:
	table["hands_played"] = int(table.get("hands_played", 0)) + 1
	GameModule.reset_table_round_timer(table)
	var stored_bets := bets.duplicate(true)
	var stored_hand := hand.duplicate(true)
	var stored_bet_results := _dictionary_array(settlement.get("bet_results", []))
	table["last_bets"] = stored_bets
	table["last_hand"] = stored_hand
	table["commission_owed"] = int(table.get("commission_owed", 0)) + int(settlement.get("commission", 0))
	var summary := _baccarat_result_message(hand, settlement, bankroll_delta)
	var result := {
		"hand_id": str(hand.get("hand_id", "")),
		"deal_animation_id": "baccarat_deal_%s" % str(hand.get("hand_id", "")),
		"payout_animation_id": "baccarat_payout_%s" % str(hand.get("hand_id", "")),
		"winner": str(hand.get("winner", "")),
		"player_total": int(hand.get("player_total", 0)),
		"banker_total": int(hand.get("banker_total", 0)),
		"natural": bool(hand.get("natural", false)),
		"bankroll_delta": bankroll_delta,
		"commission": int(settlement.get("commission", 0)),
		"summary": summary,
		"bets": stored_bets,
		"bet_results": stored_bet_results,
		"hand": stored_hand,
		"animation_events": stored_hand.get("animation_events", []),
		"resolved_at_msec": maxi(0, result_msec),
		"rng_state": rng.snapshot() if rng != null else {},
	}
	table["last_result"] = result
	var history: Array = table.get("hand_history", []) if typeof(table.get("hand_history", [])) == TYPE_ARRAY else []
	history.push_front({
		"hand_id": str(hand.get("hand_id", "")),
		"winner": str(hand.get("winner", "")),
		"player_total": int(hand.get("player_total", 0)),
		"banker_total": int(hand.get("banker_total", 0)),
		"natural": bool(hand.get("natural", false)),
		"bankroll_delta": bankroll_delta,
	})
	while history.size() > HISTORY_LIMIT:
		history.pop_back()
	table["hand_history"] = history
	var shoe_history: Array = table.get("shoe_history", []) if typeof(table.get("shoe_history", [])) == TYPE_ARRAY else []
	shoe_history.push_front({
		"hand_id": str(hand.get("hand_id", "")),
		"shoe_remaining": int(hand.get("shoe_remaining_after", 0)),
		"reshuffle_pending": bool(hand.get("reshuffle_pending", false)),
	})
	while shoe_history.size() > HISTORY_LIMIT:
		shoe_history.pop_back()
	table["shoe_history"] = shoe_history


func _baccarat_deal_events(player_cards: Array, banker_cards: Array, natural: bool, player_drew: bool, banker_drew: bool, winner: String) -> Array:
	var events: Array = []
	var order: Array = [
		{"zone": "player", "card": player_cards[0], "to": _player_card_target(0), "delay": 0, "label": "Player first"},
		{"zone": "banker", "card": banker_cards[0], "to": _banker_card_target(0), "delay": 520, "label": "Banker first"},
		{"zone": "player", "card": player_cards[1], "to": _player_card_target(1), "delay": 1040, "label": "Player second"},
		{"zone": "banker", "card": banker_cards[1], "to": _banker_card_target(1), "delay": 1560, "label": "Banker second"},
	]
	if player_cards.size() >= 3:
		order.append({"zone": "player", "card": player_cards[2], "to": _player_card_target(2), "delay": 2460, "label": "Player draw"})
	if banker_cards.size() >= 3:
		order.append({"zone": "banker", "card": banker_cards[2], "to": _banker_card_target(2), "delay": 3020, "label": "Banker draw"})
	var zone_slots := {"player": 0, "banker": 0}
	for i in range(order.size()):
		var entry: Dictionary = order[i]
		var zone := str(entry.get("zone", ""))
		var zone_card_slot := int(zone_slots.get(zone, 0))
		zone_slots[zone] = zone_card_slot + 1
		events.append({
			"type": "card",
			"zone": zone,
			"card_index": i,
			"zone_card_slot": zone_card_slot,
			"card": _copy_dict(entry.get("card", {})),
			"from": TableVisualsScript.event_point(CARD_SHOE_POS),
			"to": TableVisualsScript.event_point(entry.get("to", Vector2.ZERO)),
			"delay_msec": int(entry.get("delay", 0)),
			"duration_msec": 520,
			"label": str(entry.get("label", "")),
		})
	var player_total := _hand_total(player_cards)
	var banker_total := _hand_total(banker_cards)
	var player_initial_total := _hand_total(player_cards.slice(0, 2))
	var banker_initial_total := _hand_total(banker_cards.slice(0, 2))
	var marker_delay := 3600
	if _hand_needs_squeeze(natural, player_total, banker_total):
		events.append({
			"type": "squeeze",
			"label": "Squeeze reveal",
			"target_zone": "player" if player_initial_total <= banker_initial_total else "banker",
			"card_slot": 1,
			"player_drew": player_drew,
			"banker_drew": banker_drew,
			"delay_msec": BACCARAT_DEAL_PHASE_MSEC,
			"duration_msec": BACCARAT_SQUEEZE_PHASE_MSEC - BACCARAT_DEAL_PHASE_MSEC,
		})
		marker_delay = 3880
	events.append({
		"type": "marker",
		"marker": "natural" if natural else "third-card" if player_drew or banker_drew else "stand",
		"winner": winner,
		"delay_msec": marker_delay,
		"duration_msec": 500,
	})
	return events


func _hand_needs_squeeze(natural: bool, player_total: int, banker_total: int) -> bool:
	return not natural and abs(player_total - banker_total) <= 1


func _baccarat_squeeze_state(last_result: Dictionary) -> Dictionary:
	for event_value in _draw_array_view(last_result.get("animation_events", [])):
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		if str(event.get("type", "")) == "squeeze":
			return {
				"active": true,
				"label": str(event.get("label", "Squeeze reveal")),
				"target_zone": str(event.get("target_zone", "player")),
				"card_slot": int(event.get("card_slot", 1)),
				"delay_msec": int(event.get("delay_msec", 0)),
				"duration_msec": int(event.get("duration_msec", 0)),
			}
	return {}


func _squeeze_command(session: Dictionary, table: Dictionary, run_state: RunState, complete: bool = false) -> Dictionary:
	var last_result := _copy_dict(table.get("last_result", {}))
	var elapsed_msec := _baccarat_elapsed_msec(last_result, GameModule.deterministic_time_msec(run_state, session))
	if _baccarat_ritual_phase(last_result, elapsed_msec) != "squeeze_reveal" or _baccarat_squeeze_state(last_result).is_empty():
		return _message_command(session, "The card is not in the squeeze window; no card or wager changes.")
	var progress := 1.0 if complete or bool(session.get("reduce_motion", false)) else clampf(float(session.get("baccarat_squeeze_progress", 0.0)) + 0.25, 0.0, 1.0)
	session["baccarat_squeeze_progress"] = progress
	return GameModule.surface_command({
		"ui_state": session,
		"preserve_surface_ui_state": true,
		"message": "Card turned %d%%." % int(round(progress * 100.0)),
		"surface_audio_cue": "baccarat_chip",
	})


func _baccarat_ritual_phase(last_result: Dictionary, elapsed_msec: int) -> String:
	if last_result.is_empty() or elapsed_msec < 0 or elapsed_msec >= DEAL_ANIMATION_DURATION_MSEC + PAYOUT_ANIMATION_DURATION_MSEC:
		return "betting"
	if elapsed_msec < BACCARAT_SHOE_PHASE_MSEC:
		return "shoe"
	if elapsed_msec < BACCARAT_DEAL_PHASE_MSEC:
		return "deal"
	if elapsed_msec < BACCARAT_SQUEEZE_PHASE_MSEC:
		return "squeeze_reveal"
	if elapsed_msec < BACCARAT_THIRD_CARD_PHASE_MSEC:
		return "third_card_rule"
	return "settlement"


func _baccarat_third_card_procedure(hand: Dictionary) -> Dictionary:
	if hand.is_empty():
		return {}
	var natural := bool(hand.get("natural", false))
	var player_initial := int(hand.get("player_initial_total", 0))
	var banker_initial := int(hand.get("banker_initial_total", 0))
	var player_drew := bool(hand.get("player_drew", false))
	var banker_drew := bool(hand.get("banker_drew", false))
	var player_third := int(hand.get("player_third_value", -1))
	var steps: Array = []
	if natural:
		steps.append({"actor": "caller", "rule": "natural_8_or_9", "decision": "both_stand", "observed_total": maxi(player_initial, banker_initial)})
	else:
		steps.append({"actor": "player", "rule": "draw_0_to_5_stand_6_to_7", "observed_total": player_initial, "decision": "draw" if player_drew else "stand"})
		steps.append({"actor": "banker", "rule": "banker_table_uses_player_third_card", "observed_total": banker_initial, "player_third_value": player_third, "decision": "draw" if banker_drew else "stand"})
	return {"natural": natural, "steps": steps, "player_drew": player_drew, "banker_drew": banker_drew}


func _baccarat_ritual_projection(ritual_phase: String, pending_bets: Dictionary, last_result: Dictionary, table: Dictionary, patrons: Array, crew_status: Array, visible_bankroll: int, suspicion: int) -> Dictionary:
	var pending_total := _total_wager(pending_bets)
	var locked_bets := _bet_dict(last_result.get("bets", {}))
	var at_risk := _total_wager(locked_bets) if ritual_phase != "betting" else 0
	var dealer_behavior: String = str({
		"betting": "idle",
		"shoe": "drawing_from_shoe",
		"deal": "dealing",
		"squeeze_reveal": "offering_squeeze",
		"third_card_rule": "following_tableau",
		"settlement": "sweep_then_pay",
	}.get(ritual_phase, "idle"))
	var actors: Array = [
		{"id": "baccarat.dealer", "role": "dealer", "behavior": dealer_behavior},
		{"id": "baccarat.caller", "role": "caller", "behavior": "calling_rule" if ritual_phase == "third_card_rule" else "calling_result" if ritual_phase == "settlement" else "idle"},
	]
	for patron_index in range(patrons.size()):
		var patron: Dictionary = patrons[patron_index] if typeof(patrons[patron_index]) == TYPE_DICTIONARY else {}
		actors.append({"id": "baccarat.neighbor.%d" % patron_index, "role": "neighbor", "behavior": str(patron.get("last_reaction", "watching")), "wager": maxi(0, int(patron.get("cosmetic_bet", patron.get("chip_stack", 0)))), "player_money_authority": false})
	for crew_index in range(crew_status.size()):
		var crew: Dictionary = crew_status[crew_index] if typeof(crew_status[crew_index]) == TYPE_DICTIONARY else {}
		actors.append({"id": "baccarat.crew.%d" % crew_index, "role": "crew", "behavior": str(crew.get("state", crew.get("status", "present"))), "cost": int(crew.get("cost", 0)), "window": str(crew.get("window", ""))})
	if suspicion > 0:
		actors.append({"id": "baccarat.security", "role": "security", "behavior": "present" if suspicion < 60 else "watching_player", "heat": suspicion})
	var energy_tier := "quiet" if patrons.size() <= 1 else "busy" if patrons.size() <= 2 else "packed"
	return {
		"phase": ritual_phase,
		"available_funds": maxi(0, visible_bankroll - pending_total),
		"total_new_stake": pending_total,
		"at_risk_stake": at_risk,
		"per_bet_resolutions": _dictionary_array(last_result.get("bet_results", [])) if ritual_phase == "settlement" else [],
		"commission": {"this_hand": int(last_result.get("commission", 0)), "running_total": int(table.get("commission_owed", 0)), "collection_phase": "settlement"},
		"actors": actors,
		"scene_objects": [
			{"id": "baccarat.shoe", "visual_state": "in_use" if ritual_phase in ["shoe", "deal"] else "rest", "remaining": int(table.get("shoe_remaining", 0)), "reshuffle_pending": bool(table.get("reshuffle_pending", false))},
			{"id": "baccarat.road_boards", "visual_state": "updating" if ritual_phase == "settlement" else "readable", "history_count": _copy_array(table.get("hand_history", [])).size(), "predictive_authority": false},
			{"id": "baccarat.discard_tray", "visual_state": "receiving" if ritual_phase == "settlement" else "stacked", "card_count": _copy_array(table.get("discard", [])).size()},
			{"id": "baccarat.felt", "functional_state": "open" if ritual_phase == "betting" else "locked", "pending_space_count": pending_bets.size(), "at_risk_space_count": locked_bets.size()},
		],
		"energy": {"tier": energy_tier, "rail_space": "open" if energy_tier == "quiet" else "limited" if energy_tier == "busy" else "crowded", "dealer_attention": "player" if suspicion > 0 else "table", "security_presence": suspicion > 0},
	}


func _baccarat_road_state(history_value: Variant) -> Dictionary:
	var history: Array = history_value as Array if typeof(history_value) == TYPE_ARRAY else []
	var max_beads := BACCARAT_ROAD_ROWS * BACCARAT_ROAD_COLUMNS
	var beads: Array = []
	var counts := {"player": 0, "banker": 0, "tie": 0}
	for i in range(mini(history.size(), max_beads) - 1, -1, -1):
		if typeof(history[i]) != TYPE_DICTIONARY:
			continue
		var hand: Dictionary = history[i]
		var winner := str(hand.get("winner", ""))
		if not counts.has(winner):
			continue
		counts[winner] = int(counts.get(winner, 0)) + 1
		var bead_index := beads.size()
		beads.append({
			"row": bead_index % BACCARAT_ROAD_ROWS,
			"column": int(bead_index / BACCARAT_ROAD_ROWS),
			"winner": winner,
			"player_total": int(hand.get("player_total", 0)),
			"banker_total": int(hand.get("banker_total", 0)),
			"natural": bool(hand.get("natural", false)),
			"hand_id": str(hand.get("hand_id", "")),
		})
	return {
		"type": "bead_plate",
		"rows": BACCARAT_ROAD_ROWS,
		"columns": BACCARAT_ROAD_COLUMNS,
		"beads": beads,
		"history_count": history.size(),
		"visible_count": beads.size(),
		"player_count": int(counts.get("player", 0)),
		"banker_count": int(counts.get("banker", 0)),
		"tie_count": int(counts.get("tie", 0)),
		"summary": "P%d B%d T%d" % [int(counts.get("player", 0)), int(counts.get("banker", 0)), int(counts.get("tie", 0))],
	}


func _baccarat_shoe_penetration(table: Dictionary) -> Dictionary:
	var deck_count := maxi(1, int(table.get("deck_count", 8)))
	var total_cards := deck_count * CardShoeScript.CARDS_PER_DECK
	var shoe: Array = table.get("shoe", []) if typeof(table.get("shoe", [])) == TYPE_ARRAY else []
	var remaining := clampi(int(table.get("shoe_remaining", shoe.size())), 0, total_cards)
	var used := clampi(total_cards - remaining, 0, total_cards)
	var cut_card_remaining := int(table.get("cut_card_remaining", -1))
	if cut_card_remaining < 0:
		cut_card_remaining = CardShoeScript.cut_card_remaining(deck_count, float(_table_rules(table).get("cut_card_penetration", 0.72)))
	cut_card_remaining = clampi(cut_card_remaining, 0, total_cards)
	var discard: Array = table.get("discard", []) if typeof(table.get("discard", [])) == TYPE_ARRAY else []
	var burn_cards: Array = table.get("burn_cards", []) if typeof(table.get("burn_cards", [])) == TYPE_ARRAY else []
	var penetration_percent := int(round((float(used) / float(total_cards)) * 100.0))
	return {
		"total_cards": total_cards,
		"remaining": remaining,
		"used": used,
		"discard_count": discard.size(),
		"burn_count": burn_cards.size(),
		"cut_card_remaining": cut_card_remaining,
		"penetration_percent": penetration_percent,
		"reshuffle_pending": bool(table.get("reshuffle_pending", false)),
	}


func _player_card_target(index: int) -> Vector2:
	return Salon.seat("player", index)


func _banker_card_target(index: int) -> Vector2:
	return Salon.seat("banker", index)


# `kept` cards stay together. They start a pack of their own in the new shoe.
func _fresh_shoe_state(deck_count: int, rules: Dictionary, rng: RngStream, kept: Array = []) -> Dictionary:
	var shoe := CardShoeScript.build_shoe(deck_count, rng)
	if not kept.is_empty():
		var held := kept.map(Marks.key)
		shoe = shoe.filter(func(card: Dictionary) -> bool: return Marks.key(card) not in held)
	var burn_cards: Array = []
	if bool(rules.get("burn_card_on_new_shoe", true)) and not shoe.is_empty():
		var first := _draw_one(shoe)
		burn_cards.append(first)
		var burn_count := _baccarat_burn_value(first)
		for _i in range(maxi(0, burn_count - 1)):
			if shoe.is_empty():
				break
			burn_cards.append(_draw_one(shoe))
	var slug_pack := -1
	if not kept.is_empty():
		slug_pack = rng.randi_range(1, Shuffle.PACKS - 2)
		var at := slug_pack * Shuffle.pack_size(shoe.size() + kept.size())
		shoe = shoe.slice(0, at) + kept + shoe.slice(at)
	var shoe_id := _shoe_state_id(deck_count, shoe, burn_cards)
	return {
		"shoe_id": shoe_id,
		"shoe": shoe,
		"discard": [],
		"burn_cards": burn_cards,
		"cut_card_remaining": CardShoeScript.cut_card_remaining(deck_count, float(rules.get("cut_card_penetration", 0.72))),
		"cut_card_at": maxi(0, deck_count * CardShoeScript.CARDS_PER_DECK - CardShoeScript.cut_card_remaining(deck_count, float(rules.get("cut_card_penetration", 0.72)))),
		"shoe_remaining": shoe.size(),
		"shoe_composition": CardShoeScript.remaining_composition(shoe),
		"shoe_composition_count": shoe.size(),
		"shoe_label": CardShoeScript.shoe_label(deck_count),
		"reshuffle_pending": false,
		"slug_pack": slug_pack,
		"card_log": [],
		"calls": [],
	}


# When the cut card comes out the croupier shuffles for the next hand at once,
# so the player can watch where the cards go.
func _prepare_next_shoe(table: Dictionary, rng: RngStream, result_msec: int, run_state: RunState) -> void:
	var hand: Dictionary = table.last_hand
	var dealt := []
	for i in 3:
		for side in ["player_cards", "banker_cards"]:
			if hand[side].size() > i:
				dealt.append(hand[side][i])
	var log: Array = table.get("card_log", [])
	log.append({"cards": dealt, "winner": hand.winner})
	table["card_log"] = log.slice(-5)
	if not _needs_new_shoe(table):
		return
	var decks := int(table.deck_count)
	var slug := Tricks.slug(table.card_log, Shuffle.pack_size(decks * CardShoeScript.CARDS_PER_DECK - 10))
	var fresh := _fresh_shoe_state(decks, _table_rules(table), rng, slug.cards)
	table.merge(fresh, true)
	table["slug_calls"] = slug.calls
	table["reshuffle_count"] = int(table.get("reshuffle_count", 0)) + 1
	var at := result_msec + DEAL_ANIMATION_DURATION_MSEC + PAYOUT_ANIMATION_DURATION_MSEC + SHUFFLE_PAUSE_MSEC
	table["shuffle"] = Shuffle.plan(str(fresh.shoe_id), at, table.shoe, table.get("marks", []), rng, Tricks.moves(self, run_state), int(fresh.slug_pack), false)


func _pending_call(table: Dictionary) -> String:
	var at := int(table.get("hands_played", 0)) - int(table.get("calls_from", 0))
	var calls: Array = table.get("calls", [])
	return str(calls[at]) if at >= 0 and at < calls.size() else ""


func _trick_heat(action_id: String, run_state: RunState) -> int:
	return maxi(1, int(_action(action_id).get("suspicion_delta", 4)) + _item_effect_total("baccarat_edge_sort_heat_delta", run_state))


# One press puts the thumbnail to the corner. The next lifts it.
func _mark_command(index: int, session: Dictionary, table: Dictionary, run_state: RunState) -> Dictionary:
	var now := GameModule.deterministic_time_msec(run_state, session)
	if Shuffle.active(table.get("shuffle", {}), now):
		return _message_command(session, "The cards are in the shuffle.")
	var nick := Tricks.normalized_nick(session.get("nick", {}))
	if nick.is_empty():
		var found := Tricks.targets(table)
		if found.is_empty():
			return _message_command(session, "Eights and nines are worth a mark. None are lying face up.")
		var pick: Dictionary = found[0]
		for target: Dictionary in found:
			if int(target.index) == index:
				pick = target
		session["nick"] = {"side": pick.side, "slot": pick.slot, "card": pick.card, "at": now}
		session.erase("trick_verdict")
		return _message_command(session, "Press. Lift while the nail is in the green.")
	if Marks.depth(nick, now) < Marks.green(self, run_state).x:
		session.erase("nick")
		return _message_command(session, "Too light. You would never find it again.")
	nick.lifted = now
	session["nick"] = nick
	return _trick_command(session, Tricks.MARK)


func _cut_command(pack: int, session: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var now := GameModule.deterministic_time_msec(run_state, session)
	var show: Dictionary = table.get("shuffle", {})
	if Shuffle.stage(show, now).name != "cut" or int(show.cut) >= 0 or pack < 0 or pack >= Shuffle.PACKS:
		return _message_command(session, "Wait for the red card.")
	if session.get("follow", false) and pack == int(show.slug):
		session["slug_cut"] = {"pack": pack, "at": now}
		return _trick_command(session, Tricks.SLUG)
	_cut_shoe(table, pack, now)
	_update_environment_table(environment, table)
	return _message_command(session, "Wrong pack. Your hands are buried in the shoe." if session.get("follow", false) else "You cut the shoe.")


func _trick_command(session: Dictionary, action_id: String) -> Dictionary:
	return GameModule.surface_command({
		"handled": true, "ui_state": session, "action_id": action_id, "action_kind": "cheat",
		"resolve": true, "skip_stake_validation": true, "preserve_surface_ui_state": true,
	})


func _cut_shoe(table: Dictionary, pack: int, now: int) -> void:
	table["shoe"] = Shuffle.cut_cards(table.shoe, pack)
	table["shoe_composition_count"] = -1
	table.shuffle.cut = pack
	table.shuffle.cut_at = now


func _resolve_mark(run_state: RunState, environment: Dictionary, ui_state: Dictionary) -> Dictionary:
	var table := _table_state(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	var nick := Tricks.normalized_nick(session.get("nick", {}))
	var card: Dictionary = nick.get("card", {})
	if not nick.has("lifted") or not Tricks.targets(table).any(func(target: Dictionary) -> bool: return target.side == nick.side and target.slot == nick.slot):
		return _empty_baccarat_result(Tricks.MARK, 0, environment, "Pick an eight or a nine that is lying face up.")
	var rect := Rect2(Tricks.seat(nick.side, nick.slot), Tricks.SEAT_SIZE)
	var eyes := Tricks.eyes(table, session, run_state, environment)
	var verdict := Marks.judge(eyes, nick, int(nick.lifted), rect, Marks.green(self, run_state))
	var name := "the %s" % ["eight", "nine"][int(card.rank) - 8]
	var text := "A clean nick. You will know %s from the back." % name
	var kept: Array = table.get("marks", [])
	if verdict.grade == Sight.CAUGHT:
		kept = []
		text = "%s holds the card to the light and changes every marked one." % (table.dealer_name if verdict.by == "The camera" else verdict.by)
	elif verdict.cut == Marks.TORN:
		verdict.by = verdict.by if verdict.by != "" else str(table.dealer_name)
		text = "Too deep. %s throws the torn card out." % table.dealer_name
	else:
		kept.append(Marks.key(card))
	table["marks"] = kept
	session.erase("nick")
	session["mark_fx"] = {"side": nick.side, "slot": nick.slot, "at": int(nick.lifted), "took": verdict.cut == "nick" and verdict.grade != Sight.CAUGHT}
	var cue := "cheat_nick" if session.mark_fx.took and verdict.grade == Sight.CLEAN else "cheat_nick_deep" if verdict.cut == Marks.TORN and verdict.grade != Sight.CAUGHT else ""
	return _trick_result(run_state, environment, table, session, Tricks.MARK, verdict, text, int(nick.lifted), rect.get_center(), eyes, cue, {"rank": int(card.rank)})


func _resolve_slug(run_state: RunState, environment: Dictionary, ui_state: Dictionary) -> Dictionary:
	var table := _table_state(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	var show: Dictionary = table.get("shuffle", {})
	var cut: Dictionary = session.get("slug_cut", {})
	session.erase("slug_cut")
	if show.is_empty() or int(show.cut) >= 0 or cut.is_empty() or int(cut.pack) != int(show.slug):
		return _empty_baccarat_result(Tricks.SLUG, 0, environment, "Wait for the red card.")
	var at := int(cut.at)
	var rect := Shuffle.pack_rect(Tricks.FELT, int(cut.pack))
	var eyes := Tricks.eyes(table, session, run_state, environment)
	var verdict := Sight.judge(eyes, at, at + 160, rect, Marks.TAIL_MSEC)
	var text := "The last %d hands go to the front. They will come out the same way." % table.slug_calls.size()
	if verdict.grade == Sight.CAUGHT:
		_cut_shoe(table, int(show.dealer_cut), at)
		text = "%s takes the red card back and cuts it again." % table.dealer_name
	else:
		_cut_shoe(table, int(cut.pack), at)
		table["calls"] = table.slug_calls
		table["calls_from"] = int(table.hands_played)
	return _trick_result(run_state, environment, table, session, Tricks.SLUG, verdict, text, at, rect.get_center(), eyes, "", {"calls": table.get("calls", []).size()})


func _trick_result(run_state: RunState, environment: Dictionary, table: Dictionary, session: Dictionary, action_id: String, verdict: Dictionary, text: String, at: int, place: Vector2, eyes: Array, cue: String, story: Dictionary) -> Dictionary:
	table["eyes_alert"] = clampi(int(table.get("eyes_alert", 0)) + {Sight.CLEAN: 0, Sight.NOTICED: 1, Sight.CAUGHT: 3}[verdict.grade], 0, 6)
	_update_environment_table(environment, table)
	var result := Sleight.result(self, run_state, environment, action_id, 0, _trick_heat(action_id, run_state), verdict, text, {"story": story})
	session.erase("bac_sweep")
	session["bac_sweep"] = Sight.carry(eyes, Tricks.eyes(table, session, run_state, environment), at)
	session["trick_verdict"] = Sleight.show_verdict(verdict, result)
	session.trick_verdict.place = place
	session.trick_verdict.at = at
	session["cheat_beat"] = Sleight.beat("baccarat:%s:%d" % [action_id, at], cue if cue != "" else "cheat_" + str(verdict.grade))
	session["table_notice"] = text
	result["ui_state"] = session
	result["preserve_surface_ui_state"] = true
	result["table_game_proposal_requires_apply"] = true
	result[ActionAuthorityScript.SKIP_ENVIRONMENT_TURN_KEY] = true
	return result


func _needs_new_shoe(table: Dictionary) -> bool:
	var shoe: Array = table.get("shoe", []) if typeof(table.get("shoe", [])) == TYPE_ARRAY else []
	var shoe_size := shoe.size()
	if shoe_size < 12:
		return true
	return bool(table.get("reshuffle_pending", false)) and int(table.get("hands_played", 0)) > 0


func _draw_one(shoe: Array) -> Dictionary:
	if shoe.is_empty():
		return {"rank": 2, "suit": 0, "deck": -1}
	var card_value: Variant = shoe.pop_front()
	return _copy_dict(card_value)


func _baccarat_card_value(card_value: Variant) -> int:
	if typeof(card_value) != TYPE_DICTIONARY:
		return 0
	var card: Dictionary = card_value
	return Read.points(int(card.get("rank", 2)))


func _baccarat_burn_value(card_value: Variant) -> int:
	if typeof(card_value) != TYPE_DICTIONARY:
		return 0
	var card: Dictionary = card_value
	var rank := int(card.get("rank", 2))
	if rank == 14:
		return 1
	if rank >= 2 and rank <= 9:
		return rank
	return 10


func _hand_total(cards: Array) -> int:
	var total := 0
	for card in cards:
		total += _baccarat_card_value(card)
	return total % 10


func _banker_commission(stake: int, rules: Dictionary) -> int:
	var rate := float(rules.get("banker_commission_rate", 0.05))
	if rate <= 0.0:
		return 0
	return maxi(1, int(ceil(float(stake) * rate)))


func _same_rank(cards: Array) -> bool:
	if cards.size() < 2:
		return false
	if typeof(cards[0]) != TYPE_DICTIONARY or typeof(cards[1]) != TYPE_DICTIONARY:
		return false
	var first: Dictionary = cards[0]
	var second: Dictionary = cards[1]
	return int(first.get("rank", -1)) == int(second.get("rank", -2))


func _default_rules(deck_count: int) -> Dictionary:
	return {
		"variant": "mini_baccarat",
		"deck_count": deck_count,
		"player_payout": 1,
		"banker_payout": 1,
		"banker_commission_rate": 0.05,
		"banker_commission_rounding": "ceil_whole_unit",
		"tie_payout": 8,
		"player_pair_payout": 11,
		"banker_pair_payout": 11,
		"pair_payout_mode": "to_one",
		"allow_opposing_main_bets": false,
		"allow_tie_with_main_bet": true,
		"allow_pair_without_main_bet": true,
		"burn_card_on_new_shoe": true,
		"burn_card_count_mode": "first_card_value",
		"cut_card_penetration": 0.72,
		"reshuffle_after_cut_card": true,
		"optional_side_bet_hooks": ["either_pair", "perfect_pair", "big", "small", "tiger_pair", "small_tiger", "big_tiger", "tiger_tie"],
	}


func _standard_shoe_profile() -> Dictionary:
	return {
		"shoe_speed": 1.0,
		"card_slide_friction": 0.78,
		"squeeze_reveal_bias": 0.18,
		"shuffle_chunk_size": 32,
		"cut_card_penetration": 0.72,
	}


func _standard_deal_profile() -> Dictionary:
	return {
		"deal_stagger_msec": 520,
		"card_slide_duration_msec": 520,
		"natural_pause_msec": 420,
		"third_card_pause_msec": 520,
		"payout_duration_msec": PAYOUT_ANIMATION_DURATION_MSEC,
	}


func _baccarat_bet_targets(table: Dictionary) -> Array:
	var rules := _table_rules(table)
	var result: Array = []
	for target_value in BET_TARGETS:
		var target: Dictionary = (target_value as Dictionary).duplicate(true)
		var payout_key := str(target.get("payout_key", ""))
		target["payout"] = int(rules.get(payout_key, 1))
		var rect: Rect2 = target.get("rect", Rect2())
		target["center"] = _vector_to_dict(rect.get_center())
		result.append(target)
	return result


func _chip_command(index: int, session: Dictionary, table: Dictionary, wager_currency: String = "cash") -> Dictionary:
	var denoms := _chip_denominations(table)
	var current := int(session.get("selected_chip", denoms[0]))
	var next_index := denoms.find(current)
	if index >= 0 and index < denoms.size():
		next_index = index
	else:
		next_index = (next_index + 1) % denoms.size()
	session["selected_chip"] = int(denoms[next_index])
	session["selected_stake"] = int(denoms[next_index])
	session["table_notice"] = "%s selected." % PlayerTextScript.format_currency_amount(wager_currency, int(denoms[next_index]))
	return GameModule.surface_command({"handled": true, "ui_state": session})


func _place_bet_command(index: int, session: Dictionary, run_state: RunState, table: Dictionary) -> Dictionary:
	var targets := _baccarat_bet_targets(table)
	if index < 0 or index >= targets.size():
		return _message_command(session, "That baccarat betting space is not available.")
	var target: Dictionary = targets[index]
	var bet_id := str(target.get("id", ""))
	var bets := _bet_dict(session.get("baccarat_bets", {}))
	var chip := int(session.get("selected_chip", _chip_denominations(table)[0]))
	var bankroll := run_state.wager_capacity_for_game(get_id()) if run_state != null else 0
	if _total_wager(bets) + chip > bankroll:
		return _message_command(session, "Those chips exceed your bankroll.")
	if int(bets.get(bet_id, 0)) + chip > int(table.get("table_maximum", 500)):
		return _message_command(session, "That bet is above the table maximum.")
	if not bool(_table_rules(table).get("allow_opposing_main_bets", false)):
		if bet_id == "player" and int(bets.get("banker", 0)) > 0:
			return _message_command(session, "You cannot bet Player and Banker together at this table.")
		if bet_id == "banker" and int(bets.get("player", 0)) > 0:
			return _message_command(session, "You cannot bet Banker and Player together at this table.")
	session["baccarat_undo_stack"] = _copy_array(session.get("baccarat_undo_stack", [])) + [bets.duplicate(true)]
	bets[bet_id] = int(bets.get(bet_id, 0)) + chip
	session["baccarat_bets"] = bets
	session.erase("table_social_alignment")
	session["table_notice"] = "%s on %s." % [PlayerTextScript.format_currency_amount(GameModule.presentation_currency_for_game(run_state, get_id()), chip), str(target.get("label", bet_id))]
	return GameModule.surface_command({"handled": true, "ui_state": session})


func _patron_bet_command(index: int, session: Dictionary, run_state: RunState, table: Dictionary) -> Dictionary:
	var fade := index >= 100
	var patron_index := index % 100
	var patrons := _dictionary_array(table.get("patrons", []))
	if patron_index < 0 or patron_index >= patrons.size():
		return _message_command(session, "That player is not at the table anymore.")
	var patron: Dictionary = patrons[patron_index]
	var source_bet := str(patron.get("preferred_bet", "banker"))
	var bet_id := _opposing_baccarat_bet(source_bet) if fade else source_bet
	var wager := maxi(1, int(patron.get("cosmetic_bet", patron.get("chip_stack", int(table.get("table_minimum", 20))))))
	var bets := _bet_dict(session.get("baccarat_bets", {}))
	var bankroll := run_state.wager_capacity_for_game(get_id()) if run_state != null else wager
	var available := maxi(0, bankroll - _total_wager(bets))
	var table_room := maxi(0, int(table.get("table_maximum", 500)) - int(bets.get(bet_id, 0)))
	var chip := mini(wager, mini(available, table_room))
	if chip <= 0:
		return _message_command(session, "No bankroll left to mirror that baccarat action.")
	if not bool(_table_rules(table).get("allow_opposing_main_bets", false)):
		if bet_id == "player" and int(bets.get("banker", 0)) > 0:
			bets.erase("banker")
		elif bet_id == "banker" and int(bets.get("player", 0)) > 0:
			bets.erase("player")
	session["baccarat_undo_stack"] = _copy_array(session.get("baccarat_undo_stack", [])) + [_bet_dict(session.get("baccarat_bets", {}))]
	bets[bet_id] = int(bets.get(bet_id, 0)) + chip
	session["baccarat_bets"] = bets
	session["table_social_alignment"] = {
		"game": "baccarat",
		"patron_id": str(patron.get("id", "patron_%d" % patron_index)),
		"patron_name": str(patron.get("name", "Guest")),
		"stance": "against" if fade else "with",
		"source_bet": source_bet,
		"bet_id": bet_id,
		"stake": chip,
	}
	session["table_notice"] = "%s %s %s: %s on %s." % [
		"Fading" if fade else "Following",
		str(patron.get("name", "Guest")),
		"against" if fade else "with",
		PlayerTextScript.format_currency_amount(GameModule.presentation_currency_for_game(run_state, get_id()), chip),
		_target_label(bet_id),
	]
	return GameModule.surface_command({"handled": true, "ui_state": session})


func _baccarat_patron_wager(patron: Dictionary) -> Dictionary:
	var bet_id := str(patron.get("preferred_bet", "banker"))
	return {
		"id": bet_id,
		"label": _target_label(bet_id),
		"opposite": _opposing_baccarat_bet(bet_id),
		"stake": maxi(1, int(patron.get("cosmetic_bet", patron.get("chip_stack", 25)))),
	}


func _opposing_baccarat_bet(bet_id: String) -> String:
	match bet_id:
		"player":
			return "banker"
		"banker":
			return "player"
		"player_pair":
			return "banker_pair"
		"banker_pair":
			return "player_pair"
		"tie":
			return "banker"
		_:
			return "banker"


func _apply_patron_rapport_after_baccarat(table: Dictionary, session: Dictionary, bets: Dictionary, winner: String) -> void:
	var patrons: Array = table.get("patrons", []) if typeof(table.get("patrons", [])) == TYPE_ARRAY else []
	if patrons.is_empty():
		return
	var alignment := _copy_dict(session.get("table_social_alignment", {}))
	for i in range(patrons.size()):
		var patron: Dictionary = patrons[i]
		var preferred := str(patron.get("preferred_bet", "banker"))
		var opposite := _opposing_baccarat_bet(preferred)
		var same := int(bets.get(preferred, 0)) > 0
		var fade := int(bets.get(opposite, 0)) > 0
		var delta := 0
		if same:
			delta += 2
		if fade:
			delta -= 2
		if str(alignment.get("patron_id", "")) == str(patron.get("id", "patron_%d" % i)):
			delta += 4 if str(alignment.get("stance", "")) == "with" else -4
		if delta != 0:
			if preferred == winner and same:
				delta += 1
			if preferred == winner and fade:
				delta -= 1
			patron["rapport"] = clampi(int(patron.get("rapport", 50)) + delta, 0, 100)
			patron["last_social_delta"] = delta
			patron["last_social_stance"] = "with" if delta > 0 else "against"
		else:
			patron["last_social_delta"] = 0
			patron["last_social_stance"] = "neutral"
		patrons[i] = patron
	table["patrons"] = patrons


func _undo_command(session: Dictionary) -> Dictionary:
	var stack := _copy_array(session.get("baccarat_undo_stack", []))
	if stack.is_empty():
		return _message_command(session, "No baccarat bet to undo.")
	var previous := _bet_dict(stack.pop_back())
	session["baccarat_undo_stack"] = stack
	session["baccarat_bets"] = previous
	session.erase("table_social_alignment")
	session["table_notice"] = "Last chip placement undone."
	return GameModule.surface_command({"handled": true, "ui_state": session})


func _rebet_command(session: Dictionary, run_state: RunState, table: Dictionary) -> Dictionary:
	var rebet := _bet_dict(session.get("baccarat_rebet", table.get("last_bets", {})))
	if rebet.is_empty():
		return _message_command(session, "No previous baccarat bet to repeat.")
	if run_state != null and _total_wager(rebet) > run_state.wager_capacity_for_game(get_id()):
		return _message_command(session, "You do not have enough bankroll to repeat that bet.")
	session["baccarat_undo_stack"] = _copy_array(session.get("baccarat_undo_stack", [])) + [_bet_dict(session.get("baccarat_bets", {}))]
	session["baccarat_bets"] = rebet
	session.erase("table_social_alignment")
	session["table_notice"] = "Previous baccarat layout repeated."
	return GameModule.surface_command({"handled": true, "ui_state": session})


func _max_bet_command(session: Dictionary, run_state: RunState, table: Dictionary) -> Dictionary:
	var bets := _bet_dict(session.get("baccarat_bets", {}))
	var chip := maxi(int(table.get("table_minimum", 20)), int(session.get("selected_chip", 20)))
	var bankroll := run_state.wager_capacity_for_game(get_id()) if run_state != null else chip
	var allowed := mini(chip, maxi(0, bankroll - _total_wager(bets)))
	if allowed <= 0:
		return _message_command(session, "No bankroll left for another baccarat chip.")
	session["selected_chip"] = allowed
	session["selected_stake"] = allowed
	return GameModule.surface_command({"handled": true, "ui_state": session, "message": "%s selected." % PlayerTextScript.format_currency_amount(GameModule.presentation_currency_for_game(run_state, get_id()), allowed)})


func _edge_sort_card_cue(card: Dictionary) -> String:
	var rank := int(card.get("rank", 2))
	if rank == 14 or rank >= 10:
		return "high"
	if rank <= 6:
		return "low"
	return "neutral"


func _shoe_state_id(deck_count: int, shoe_value: Variant, burn_value: Variant) -> String:
	var shoe := CardShoeScript.card_array(shoe_value)
	var burns := _card_array(burn_value)
	var sample: Array = []
	for i in range(mini(12, shoe.size())):
		sample.append(_copy_dict(shoe[i]))
	var fingerprint := JSON.stringify({"shoe": sample, "burn": burns})
	return "shoe_%d_%d_%d" % [deck_count, shoe.size(), _stable_hash(fingerprint)]


func _message_command(ui_state: Dictionary, message: String) -> Dictionary:
	return GameModule.surface_command({"handled": true, "ui_state": ui_state, "message": message})


func _table_animation_channels(last_result: Dictionary, deal_active: bool, payout_active: bool) -> Array:
	return [
		GameModule.surface_animation_channel(
			BACCARAT_DEAL_CHANNEL,
			str(last_result.get("deal_animation_id", "")) if deal_active else "",
			DEAL_ANIMATION_DURATION_MSEC if deal_active else 0,
			int(last_result.get("resolved_at_msec", 0)),
			{"clock_source": "surface", "metadata": {"winner": str(last_result.get("winner", ""))}}
		),
		GameModule.surface_animation_channel(
			BACCARAT_PAYOUT_CHANNEL,
			str(last_result.get("payout_animation_id", "")) if payout_active else "",
			PAYOUT_ANIMATION_DURATION_MSEC if payout_active else 0,
			int(last_result.get("resolved_at_msec", 0)) + DEAL_ANIMATION_DURATION_MSEC,
			{"clock_source": "surface"}
		),
	]


func _surface_action_blocks() -> Array:
	var actions := ["baccarat_guest", "baccarat_follow", "baccarat_mark", "baccarat_cut", "baccarat_bet", "baccarat_patron_bet", "baccarat_chip", "baccarat_clear", "baccarat_undo", "baccarat_rebet", "baccarat_deal"]
	return [
		{"actions": actions, "while_animation": BACCARAT_DEAL_CHANNEL, "reason": "No more bets while the hand is being dealt."},
		{"actions": actions, "while_animation": BACCARAT_PAYOUT_CHANNEL, "reason": "The croupier is settling the hand."},
	]


func _surface_locked(table: Dictionary, session: Dictionary, run_state: RunState = null) -> bool:
	var last_result := _copy_dict(table.get("last_result", {}))
	if last_result.is_empty():
		return false
	var now_msec := GameModule.deterministic_time_msec(run_state, session)
	var elapsed_msec := _baccarat_elapsed_msec(last_result, now_msec)
	return elapsed_msec >= 0 and elapsed_msec < DEAL_ANIMATION_DURATION_MSEC + PAYOUT_ANIMATION_DURATION_MSEC


func _selected_surface_actions(bets: Dictionary) -> Array:
	var result: Array = ["baccarat_deal"] if not bets.is_empty() else []
	return result


func _table_notice(table: Dictionary, session: Dictionary, last_result: Dictionary, deal_active: bool, payout_active: bool, round_timer: Dictionary = {}, wager_currency: String = "cash") -> String:
	if deal_active:
		return "No more bets. Cards are sliding from the shoe."
	if payout_active:
		var winner_text := _winner_display(str(last_result.get("winner", "")))
		return "%s is settling. Winning chips are marked." % winner_text if not winner_text.is_empty() else "The croupier marks winners and collects commission."
	if not str(session.get("table_notice", "")).is_empty():
		return _stored_table_notice_for_currency(str(session.get("table_notice", "")), wager_currency)
	var bets := _bet_dict(session.get("baccarat_bets", {}))
	if bets.is_empty():
		if bool(table.get("reshuffle_pending", false)):
			return "The cut card is out; the croupier will shuffle before the next hand."
		var seconds := int(round_timer.get("remaining_seconds", 0))
		if seconds > 0:
			return "Place chips or sit out; next hand in %ds." % seconds
		return "Place chips or sit out the next hand."
	if _total_wager(bets) < int(table.get("table_minimum", 20)):
		var account_noun := "chips" if wager_currency == "chips" else "cash"
		return "Add %s to reach the %s table minimum." % [account_noun, PlayerTextScript.format_currency_amount(wager_currency, int(table.get("table_minimum", 20)))]
	if not last_result.is_empty():
		return str(last_result.get("summary", "The shoe is ready."))
	return "%s working across %d baccarat space%s." % [PlayerTextScript.format_currency_amount(wager_currency, _total_wager(bets)), bets.size(), "" if bets.size() == 1 else "s"]


func _stored_table_notice_for_currency(notice: String, wager_currency: String) -> String:
	if wager_currency != "chips" or not notice.contains("$"):
		return notice
	# Display recorded amounts in the table’s denomination.
	var suffix := ""
	var display_suffix := ""
	for selected_suffix in [" chip selected.", " selected."]:
		if notice.begins_with("$") and notice.ends_with(selected_suffix):
			suffix = selected_suffix
			display_suffix = " selected."
			break
	if suffix.is_empty():
		for target in BET_TARGETS:
			var target_suffix := " on %s." % str(target.get("label", ""))
			if notice.ends_with(target_suffix):
				suffix = target_suffix
				display_suffix = target_suffix
				break
	if suffix.is_empty():
		return notice
	var amount_start := notice.rfind("$")
	var prefix := notice.left(amount_start)
	if not prefix.is_empty() and not (
			(prefix.begins_with("Following ") and prefix.ends_with(" with: "))
			or (prefix.begins_with("Fading ") and prefix.ends_with(" against: "))):
		return notice
	var recorded_amount := notice.substr(amount_start + 1, notice.length() - amount_start - 1 - suffix.length())
	if not recorded_amount.is_valid_int():
		return notice
	if recorded_amount.length() > 19 or (recorded_amount.length() == 19 and recorded_amount > "9223372036854775807"):
		return notice
	var amount := recorded_amount.to_int()
	if amount < 0 or str(amount) != recorded_amount:
		return notice
	return prefix + PlayerTextScript.format_currency_amount(wager_currency, amount) + display_suffix


func _baccarat_hand_explainer(session: Dictionary, last_result: Dictionary, deal_active: bool, payout_active: bool, round_timer: Dictionary = {}, wager_currency: String = "cash", can_deal: bool = true, table_minimum: int = 0) -> Dictionary:
	var bets := _bet_dict(session.get("baccarat_bets", {}))
	if deal_active:
		return {
			"mode": "dealing",
			"title": "HAND IN PROGRESS",
			"primary": "Cards deal Player, Banker, Player, Banker.",
			"secondary": "Closest to 9 wins; only the final digit counts.",
			"bet_summary": "Totals appear when the hand is complete.",
			"winner": "",
			"player_total": -1,
			"banker_total": -1,
			"net": 0,
		}
	if not last_result.is_empty():
		var winner := str(last_result.get("winner", "tie"))
		var player_total := int(last_result.get("player_total", 0))
		var banker_total := int(last_result.get("banker_total", 0))
		var net := int(last_result.get("bankroll_delta", 0))
		var natural := bool(last_result.get("natural", false))
		var result_currency := _baccarat_result_currency(last_result, wager_currency)
		return {
			"mode": "payout" if payout_active else "last_hand",
			"title": _winner_title(winner),
			"primary": "Player %d  Banker %d" % [player_total, banker_total],
			"secondary": _baccarat_winner_reason(winner, player_total, banker_total, natural),
			"bet_summary": _baccarat_settlement_summary(_dictionary_array(last_result.get("bet_results", [])), net, result_currency),
			"winner": winner,
			"player_total": player_total,
			"banker_total": banker_total,
			"net": net,
			"natural": natural,
		}
	if bets.is_empty():
		var seconds := int(round_timer.get("remaining_seconds", 0))
		return {
			"mode": "guide",
			"title": "HOW BACCARAT WORKS",
			"primary": "Bet Player, Banker, or Tie before the hand.",
			"secondary": "Closest to 9 wins. Face cards count 0; aces count 1.",
			"bet_summary": "Player and Banker bets push when the hand ties." if seconds <= 0 else "Next hand in %ds; you may sit out." % seconds,
			"winner": "",
			"player_total": -1,
			"banker_total": -1,
			"net": 0,
		}
	return {
		"mode": "betting",
		"title": "READY TO DEAL" if can_deal else "MINIMUM NOT MET",
		"primary": "%s placed on %s." % [PlayerTextScript.format_currency_amount(wager_currency, _total_wager(bets)), _bets_display(bets, wager_currency)],
		"secondary": "Player and Banker compare final totals." if can_deal else "Table minimum: %s." % PlayerTextScript.format_currency_amount(wager_currency, table_minimum),
		"bet_summary": "Pair side bets need matching first two cards.",
		"winner": "",
		"player_total": -1,
		"banker_total": -1,
		"net": 0,
	}


func _baccarat_result_message(hand: Dictionary, settlement: Dictionary, bankroll_delta: int) -> String:
	var winner := str(hand.get("winner", "tie"))
	var player_total := int(hand.get("player_total", 0))
	var banker_total := int(hand.get("banker_total", 0))
	var commission := int(settlement.get("commission", 0))
	var wins := 0
	var losses := 0
	var pushes := 0
	for result_value in _dictionary_array(settlement.get("bet_results", [])):
		var bet_result: Dictionary = result_value
		if bool(bet_result.get("won", false)):
			wins += 1
		elif bool(bet_result.get("push", false)):
			pushes += 1
		else:
			losses += 1
	var bet_text := "No player chips settled." if wins + losses + pushes <= 0 else "%s, %s, %s." % [PlayerTextScript.count_text("bet_won", wins), PlayerTextScript.count_text("bet_lost", losses), PlayerTextScript.count_text("bet_pushed", pushes)]
	return PlayerTextScript.join_sentences([
		"Baccarat: %s Player %d, Banker %d." % [_winner_sentence(winner), player_total, banker_total],
		"Natural hand." if bool(hand.get("natural", false)) else "",
		bet_text,
		"Net %+d." % bankroll_delta,
		"Commission $%d." % commission if commission > 0 else "",
	])


func _winner_title(winner: String) -> String:
	if winner == "tie":
		return "TIE HAND"
	return "%s WINS" % _winner_display(winner).to_upper()


func _winner_sentence(winner: String) -> String:
	if winner == "tie":
		return "Tie hand."
	return "%s wins." % _winner_display(winner)


func _winner_display(winner: String) -> String:
	match winner:
		"player":
			return "Player"
		"banker":
			return "Banker"
		"tie":
			return "Tie"
		_:
			return ""


func _baccarat_winner_reason(winner: String, player_total: int, banker_total: int, natural: bool) -> String:
	if winner == "tie":
		return "Both sides finished at %d; Player/Banker bets push." % player_total
	var trailing_total := banker_total if winner == "player" else player_total
	var natural_text := " Natural 8/9." if natural else ""
	return "%s is closer to 9 than %d.%s" % [_winner_display(winner), trailing_total, natural_text]


func _baccarat_result_currency(last_result: Dictionary, fallback: String = "cash") -> String:
	var settlement := _draw_dict_view(last_result.get("settlement", {}))
	var currency := str(settlement.get("currency", last_result.get("currency", fallback))).strip_edges().to_lower()
	return "chips" if currency == "chips" else "cash"


func _baccarat_settlement_summary(bet_results: Array, net: int, wager_currency: String = "cash") -> String:
	if bet_results.is_empty():
		return PlayerTextScript.join_sentences(["You sat out.", PlayerTextScript.format_settlement_delta(wager_currency, 0)])
	var won: Array = []
	var lost: Array = []
	var pushed: Array = []
	for result_value in bet_results:
		var bet_result: Dictionary = result_value
		var label := str(bet_result.get("label", bet_result.get("id", "bet")))
		if bool(bet_result.get("push", false)):
			pushed.append("%s push" % label)
		elif bool(bet_result.get("won", false)):
			won.append("%s +%s" % [label, PlayerTextScript.format_currency_amount(wager_currency, int(bet_result.get("payout", 0)))])
		else:
			lost.append("%s -%s" % [label, PlayerTextScript.format_currency_amount(wager_currency, int(bet_result.get("stake", 0)))])
	var parts: Array = []
	if not won.is_empty():
		parts.append("Won %s" % _join_limited(won, 2))
	if not lost.is_empty():
		parts.append("Lost %s" % _join_limited(lost, 2))
	if not pushed.is_empty():
		parts.append(_join_limited(pushed, 2))
	return PlayerTextScript.join_sentences(["%s." % "; ".join(parts), PlayerTextScript.format_settlement_delta(wager_currency, net)])


func _bets_display(bets: Dictionary, wager_currency: String = "cash") -> String:
	var labels: Array = []
	for bet_id in bets.keys():
		var amount := int(bets.get(bet_id, 0))
		if amount > 0:
			labels.append("%s %s" % [_target_label(str(bet_id)), PlayerTextScript.format_currency_amount(wager_currency, amount)])
	return _join_limited(labels, 3)


func _join_limited(values: Array, limit: int) -> String:
	var clean: Array = []
	for value in values:
		var text := str(value)
		if not text.is_empty():
			clean.append(text)
	var shown: Array = []
	for i in range(mini(clean.size(), maxi(1, limit))):
		shown.append(str(clean[i]))
	if clean.size() > shown.size():
		shown.append("+%d more" % (clean.size() - shown.size()))
	return ", ".join(shown)


func _default_smoke_bets(stake: int) -> Dictionary:
	return {"player": maxi(1, stake)}


func _empty_baccarat_result(action_id: String, stake: int, environment: Dictionary, text: String) -> Dictionary:
	return GameModule.build_action_result({
		"ok": false,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "unknown",
		"stake": stake,
		"won": false,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": text,
	})


func _table_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	if states.has(get_id()) and typeof(states.get(get_id(), {})) == TYPE_DICTIONARY:
		var table := _stored_table_state(states, get_id(), environment)
		_apply_grand_casino_dealer_assignment(table, run_state, environment)
		return table
	if states.has("baccarat") and typeof(states.get("baccarat", {})) == TYPE_DICTIONARY:
		var legacy_table := _stored_table_state(states, "baccarat", environment)
		_apply_grand_casino_dealer_assignment(legacy_table, run_state, environment)
		return legacy_table
	var rng := run_state.create_rng("baccarat_table_fallback") if run_state != null else _default_table_rng({}, "fallback")
	var generated := generate_environment_state(run_state, environment, rng)
	_apply_grand_casino_dealer_assignment(generated, run_state, environment)
	_update_environment_table(environment, generated)
	return generated


func _table_state_preview(run_state: RunState, environment: Dictionary) -> Dictionary:
	var states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	if states.has(get_id()) and typeof(states.get(get_id(), {})) == TYPE_DICTIONARY:
		var table := _normalize_table_state(states.get(get_id(), {}), environment)
		_apply_grand_casino_dealer_assignment(table, run_state, environment, true)
		return table
	if states.has("baccarat") and typeof(states.get("baccarat", {})) == TYPE_DICTIONARY:
		var legacy_table := _normalize_table_state(states.get("baccarat", {}), environment)
		_apply_grand_casino_dealer_assignment(legacy_table, run_state, environment, true)
		return legacy_table
	var rng := run_state.create_rng("baccarat_table_preview") if run_state != null else _default_table_rng({}, "preview")
	var generated := generate_environment_state(run_state, environment, rng)
	_apply_grand_casino_dealer_assignment(generated, run_state, environment, true)
	return generated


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
	var profile := _generate_dealer_profile(profile_rng, int(table.get("dealer_catch_base", 18)))
	profile["name"] = str(assignment.get("name", "Croupier"))
	profile["identity_id"] = assignment_id
	profile["style_id"] = str(assignment.get("style_id", "sable"))
	table["dealer_name"] = str(assignment.get("name", "Croupier"))
	table["dealer_profile"] = profile
	table["staff_assignment_id"] = assignment_id


func _stored_table_state(states: Dictionary, key: String, environment: Dictionary) -> Dictionary:
	var table_value: Variant = states.get(key, {})
	if typeof(table_value) != TYPE_DICTIONARY:
		return {}
	var table: Dictionary = table_value
	if _table_state_is_current(table):
		if int(table.get("storage_version", 0)) >= 1:
			_refresh_shoe_remaining_metadata(table)
			return table
		var stored := table.duplicate(true)
		stored["storage_version"] = 1
		_refresh_shoe_remaining_metadata(stored)
		states[key] = stored
		environment["game_states"] = states
		return stored
	var normalized := _normalize_table_state(table, environment)
	states[key] = normalized
	environment["game_states"] = states
	return normalized


func _table_state_is_current(table: Dictionary) -> bool:
	return str(table.get("schema", "")) == "baccarat_table_state" and int(table.get("normalized_version", 0)) >= 1


func _normalize_table_state(value: Variant, environment: Dictionary) -> Dictionary:
	var table := _copy_dict(value)
	if table.is_empty() or str(table.get("schema", "")) != "baccarat_table_state":
		var rng := _default_table_rng({}, "normalize")
		table = generate_environment_state(null, environment, rng)
	table["schema"] = "baccarat_table_state"
	table["deck_count"] = maxi(1, int(table.get("deck_count", 8)))
	table["rules"] = _copy_dict(table.get("rules", _default_rules(int(table.get("deck_count", 8)))))
	table["shoe"] = CardShoeScript.card_array(table.get("shoe", []))
	table["discard"] = _card_array(table.get("discard", []))
	table["burn_cards"] = _card_array(table.get("burn_cards", []))
	_refresh_shoe_cached_metadata(table)
	table["shoe_label"] = str(table.get("shoe_label", CardShoeScript.shoe_label(int(table.get("deck_count", 8)))))
	table["shoe_id"] = str(table.get("shoe_id", ""))
	if str(table.get("shoe_id", "")).is_empty():
		table["shoe_id"] = _shoe_state_id(int(table.get("deck_count", 8)), table.get("shoe", []), table.get("burn_cards", []))
	table["cut_card_remaining"] = maxi(8, int(table.get("cut_card_remaining", CardShoeScript.cut_card_remaining(int(table.get("deck_count", 8)), float(_table_rules(table).get("cut_card_penetration", 0.72))))))
	table["dealer_profile"] = _normalize_dealer_profile(table.get("dealer_profile", {}), table)
	table["patrons"] = _normalize_patrons(table.get("patrons", []), table)
	table["chip_denominations"] = _int_array(table.get("chip_denominations", [5, 10, 20, 25, 50, 100]))
	table["table_minimum"] = maxi(1, int(table.get("table_minimum", 20)))
	table["table_maximum"] = maxi(int(table.get("table_minimum", 20)), int(table.get("table_maximum", 500)))
	table["last_bets"] = _bet_dict(table.get("last_bets", {}))
	table["last_result"] = _copy_dict(table.get("last_result", {}))
	table["last_hand"] = _copy_dict(table.get("last_hand", {}))
	table["hand_history"] = _dictionary_array(table.get("hand_history", []))
	table["shoe_history"] = _dictionary_array(table.get("shoe_history", []))
	table["marks"] = Marks.normalized(table.get("marks", []))
	table["card_log"] = _dictionary_array(table.get("card_log", []))
	table["shuffle"] = _copy_dict(table.get("shuffle", {}))
	table["calls"] = _string_array(table.get("calls", []))
	table["slug_calls"] = _string_array(table.get("slug_calls", []))
	for key in ["edge_sort_challenge", "edge_sort_edge"]:
		table.erase(key)
	table["table_round_timer_started_msec"] = int(table.get("table_round_timer_started_msec", 0))
	table["normalized_version"] = 1
	table["storage_version"] = 1
	return table


func _refresh_shoe_cached_metadata(table: Dictionary) -> void:
	var shoe: Array = table.get("shoe", []) if typeof(table.get("shoe", [])) == TYPE_ARRAY else []
	var remaining := shoe.size()
	table["shoe_remaining"] = remaining
	var composition_value: Variant = table.get("shoe_composition", {})
	var cached_count := int(table.get("shoe_composition_count", -1))
	if typeof(composition_value) != TYPE_DICTIONARY or cached_count != remaining:
		table["shoe_composition"] = CardShoeScript.remaining_composition(shoe)
		table["shoe_composition_count"] = remaining


func _refresh_shoe_remaining_metadata(table: Dictionary) -> void:
	var shoe: Array = table.get("shoe", []) if typeof(table.get("shoe", [])) == TYPE_ARRAY else []
	table["shoe_remaining"] = shoe.size()


func _normalized_session(_run_state: RunState, _environment: Dictionary, ui_state: Dictionary, table: Dictionary) -> Dictionary:
	var host_ledger: Dictionary = table.get("_blackjack_action_authority", {}) if typeof(table.get("_blackjack_action_authority", {})) == TYPE_DICTIONARY else {}
	var host_session_initialized := bool(host_ledger.get("initialized", false))
	# Copy the session shell and replace mutable bets, undo, answers, and challenge records.
	var session: Dictionary = (host_ledger.get("session", {}) as Dictionary).duplicate(false) if host_session_initialized and typeof(host_ledger.get("session", {})) == TYPE_DICTIONARY else ui_state.duplicate(false)
	if host_session_initialized:
		for key in TABLE_GAME_HOST_TRANSIENT_UI_KEYS:
			if ui_state.has(key):
				session[key] = ui_state[key]
	var denoms := _chip_denominations(table)
	var selected_chip := int(session.get("selected_chip", session.get("selected_stake", denoms[0])))
	if not denoms.has(selected_chip):
		selected_chip = TableVisualsScript.closest_chip(selected_chip, denoms)
	session["selected_chip"] = selected_chip
	session["selected_stake"] = selected_chip
	session["baccarat_bets"] = _bet_dict(session.get("baccarat_bets", {}))
	session["baccarat_rebet"] = _bet_dict(session.get("baccarat_rebet", table.get("last_bets", {})))
	if typeof(session.get("baccarat_undo_stack", [])) != TYPE_ARRAY:
		session["baccarat_undo_stack"] = []
	for key in ["edge_sort_answers", "edge_sort_challenge", "shoe_read_challenge", "shoe_read", "cheat_guide", "cheat_feedback"]:
		session.erase(key)
	var nick := Tricks.normalized_nick(session.get("nick", {}))
	if nick.is_empty():
		session.erase("nick")
	else:
		session["nick"] = nick
	return session


func _update_environment_table(environment: Dictionary, table: Dictionary) -> void:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	table["normalized_version"] = 1
	table["storage_version"] = 1
	_refresh_shoe_remaining_metadata(table)
	game_states[get_id()] = table
	environment["game_states"] = game_states


func _table_rules(table: Dictionary) -> Dictionary:
	var value: Variant = table.get("rules", null)
	if typeof(value) == TYPE_DICTIONARY:
		return value as Dictionary
	return _default_rules(int(table.get("deck_count", 8)))


func _chip_denominations(table: Dictionary) -> Array:
	var denoms := _int_array(table.get("chip_denominations", [5, 10, 20, 25, 50, 100]))
	if denoms.is_empty():
		denoms = [5, 10, 20, 25, 50, 100]
	denoms.sort()
	return denoms


func _generate_dealer_profile(rng: RngStream, catch_base: int) -> Dictionary:
	return {
		"name": str(rng.pick(["Marisol", "Anika", "Vega", "June", "Sato"], "Marisol")),
		"role": "baccarat_croupier",
		"portrait_seed": rng.randi_range(1000, 9999),
		"style": "grand_casino",
		"mood": str(rng.pick(["composed", "precise", "quiet", "formal"], "composed")),
		"catch_base": catch_base,
		"accent": _color_name(rng.pick(["cyan", "teal", "yellow", "pink"], "cyan")),
		"callouts": ["No more bets.", "Player draws.", "Banker stands.", "Natural nine.", "Commission marked."],
	}


func _generate_table_patrons(rng: RngStream, depth: int) -> Array:
	var names := ["Lena", "Miles", "Theo", "Nadia", "Rin", "Cole", "Iris", "Sol"]
	var bets := ["player", "banker", "tie", "player_pair", "banker_pair"]
	var tells := ["tracks chips", "leans in", "side eye", "shoe stare", "soft nod"]
	var result: Array = []
	var count := clampi(2 + depth % 3, 2, 4)
	for i in range(count):
		var mood := str(rng.pick(["calm", "watchful", "pleased", "tense"], "calm"))
		var snitch_risk := rng.randi_range(8, 30)
		if mood == "watchful" or mood == "tense":
			snitch_risk += 8
		result.append({
			"id": "patron_%d" % i,
			"name": str(rng.pick(names, names[0])),
			"seat": i,
			"mood": mood,
			"preferred_bet": str(rng.pick(bets, "banker")),
			"cosmetic_bet": int(rng.pick([20, 25, 40, 50, 100], 25)),
			"rapport": rng.randi_range(42, 62),
			"snitch_risk": clampi(snitch_risk, 4, 50),
			"chip_stack": rng.randi_range(20, 120),
			"chip_color": str(rng.pick(["cyan", "teal", "yellow", "pink", "orange"], "cyan")),
			"watching": rng.randi_range(0, 100) >= 36,
			"silhouette": str(rng.pick(["cap", "glasses", "coat", "rings"], "coat")),
			"tell": str(rng.pick(tells, tells[0])),
			"temper": str(rng.pick(["nosy", "careless", "loyal", "sharp"], "careless")),
			"seat_style": str(rng.pick(["vest", "jacket", "open"], "open")),
			"animation_offset": rng.randi_range(0, 3600),
			"snitch_threshold": rng.randi_range(18, 52),
			"last_reaction": "neutral",
			"accent": _color_name(rng.pick(["cyan", "teal", "yellow", "pink", "orange"], "cyan")),
		})
	return result


func _normalize_dealer_profile(value: Variant, table: Dictionary) -> Dictionary:
	var dealer := _copy_dict(value)
	if dealer.is_empty():
		dealer = _generate_dealer_profile(_default_table_rng(table, "dealer"), int(table.get("dealer_catch_base", 18)))
	if str(dealer.get("name", "")).is_empty():
		dealer["name"] = str(table.get("dealer_name", "Croupier"))
	if str(dealer.get("role", "")).is_empty():
		dealer["role"] = "baccarat_croupier"
	if not dealer.has("accent"):
		dealer["accent"] = _color_name("cyan")
	dealer["attention_base"] = clampi(int(dealer.get("attention_base", int(table.get("dealer_catch_base", 18)) + 12)), 8, 70)
	dealer["tell"] = str(dealer.get("tell", "watches hands more than faces"))
	dealer["uniform_accent"] = str(dealer.get("uniform_accent", "cyan tie"))
	dealer["read_style"] = str(dealer.get("read_style", "slow sweep"))
	dealer["gaze_speed"] = clampi(int(dealer.get("gaze_speed", 95)), 45, 180)
	dealer["blink_offset"] = maxi(0, int(dealer.get("blink_offset", 0)))
	return dealer


func _normalize_patrons(value: Variant, table: Dictionary) -> Array:
	var patrons := _dictionary_array(value)
	if patrons.is_empty():
		return _generate_table_patrons(_default_table_rng(table, "patrons"), 2)
	for i in range(patrons.size()):
		var patron: Dictionary = patrons[i]
		patron["id"] = str(patron.get("id", "patron_%d" % i))
		if str(patron.get("name", "")).is_empty():
			patron["name"] = "Guest %d" % (i + 1)
		patron["seat"] = int(patron.get("seat", i))
		patron["mood"] = str(patron.get("mood", "calm"))
		if str(patron.get("preferred_bet", "")).is_empty():
			patron["preferred_bet"] = "banker"
		patron["cosmetic_bet"] = maxi(1, int(patron.get("cosmetic_bet", 25)))
		patron["rapport"] = clampi(int(patron.get("rapport", 50)), 0, 100)
		if not patron.has("accent"):
			patron["accent"] = _color_name("cyan")
		patron["chip_color"] = str(patron.get("chip_color", str(_copy_dict(patron.get("accent", {})).get("name", "cyan"))))
		patron["snitch_risk"] = clampi(int(patron.get("snitch_risk", 18)), 0, 60)
		patron["chip_stack"] = maxi(0, int(patron.get("chip_stack", int(patron.get("cosmetic_bet", 25)))))
		patron["watching"] = bool(patron.get("watching", true))
		patron["silhouette"] = str(patron.get("silhouette", "coat"))
		patron["tell"] = str(patron.get("tell", "leans in"))
		patron["temper"] = str(patron.get("temper", "careless"))
		patron["seat_style"] = str(patron.get("seat_style", "open"))
		patron["animation_offset"] = maxi(0, int(patron.get("animation_offset", i * 620)))
		patron["snitch_threshold"] = clampi(int(patron.get("snitch_threshold", 30)), 4, 70)
		patrons[i] = patron
	return patrons


func _patrons_for_surface(table: Dictionary, last_result: Dictionary, now_msec: int) -> Array:
	var patrons := _dictionary_array(table.get("patrons", []))
	var winner := str(last_result.get("winner", ""))
	for i in range(patrons.size()):
		var patron: Dictionary = patrons[i]
		var reaction_bonus := 0
		if winner.is_empty():
			patron["last_reaction"] = "neutral"
		elif str(patron.get("preferred_bet", "")) == winner:
			patron["last_reaction"] = "won"
			reaction_bonus = -4
		else:
			patron["last_reaction"] = "lost" if winner != "tie" else "push"
			reaction_bonus = 8 if winner != "tie" else 2
		var rapport_adjust := int((50 - clampi(int(patron.get("rapport", 50)), 0, 100)) / 5)
		var risk := clampi(int(patron.get("snitch_risk", 0)) + reaction_bonus + rapport_adjust, 0, 60)
		var phase := float((now_msec + int(patron.get("animation_offset", 0))) % 2200) / 2200.0
		var watching := bool(patron.get("watching", true)) and risk > 0
		var threshold := int(patron.get("snitch_threshold", 30))
		var tell_active := watching and (risk >= threshold or (phase > 0.58 and phase < 0.82))
		patron["covered"] = false
		patron["watching_player"] = watching
		patron["active_snitch_risk"] = risk
		patron["behavior_phase"] = phase
		patron["tell_active"] = tell_active
		patron["lean"] = (float(risk) / 60.0) * 5.0
		patron["behavior"] = "snitch tell" if tell_active else "watching" if watching else str(patron.get("mood", "calm"))
		patron["visible_bet"] = _baccarat_patron_wager(patron)
		patrons[i] = patron
	return patrons


func _patron_snitch_pressure(patrons: Array) -> int:
	var total := 0
	for patron_value in patrons:
		if typeof(patron_value) != TYPE_DICTIONARY:
			continue
		var patron: Dictionary = patron_value
		if bool(patron.get("watching_player", false)):
			total += int(patron.get("active_snitch_risk", 0))
	return total


func _color_name(name: Variant) -> Dictionary:
	return {"name": str(name)}


func _default_table_rng(table: Dictionary, suffix: String) -> RngStream:
	var rng := RngStream.new()
	rng.configure(_stable_hash("%s:%s:%s" % [get_id(), str(table.get("table_name", "baccarat")), suffix]))
	return rng


static func _draw_dict_view(value: Variant) -> Dictionary:
	# Borrow normalized state for rendering only.
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


static func _draw_array_view(value: Variant) -> Array:
	return value as Array if typeof(value) == TYPE_ARRAY else []


func _target_label(target_id: String) -> String:
	for target_value in BET_TARGETS:
		var target: Dictionary = target_value
		if str(target.get("id", "")) == target_id:
			return str(target.get("label", target_id))
	return target_id.capitalize()


func _vector_to_dict(value: Vector2) -> Dictionary:
	return {"x": value.x, "y": value.y}


func _total_wager(bets: Dictionary) -> int:
	var total := 0
	for key in bets.keys():
		total += maxi(0, int(bets.get(key, 0)))
	return total


func _bet_dict(value: Variant) -> Dictionary:
	var result := {}
	if typeof(value) == TYPE_DICTIONARY:
		for key in (value as Dictionary).keys():
			var amount := maxi(0, int((value as Dictionary).get(key, 0)))
			if amount > 0:
				result[str(key)] = amount
	elif typeof(value) == TYPE_ARRAY:
		for entry in value:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var bet: Dictionary = entry
			var bet_id := str(bet.get("id", bet.get("target", "")))
			var amount := maxi(0, int(bet.get("stake", 0)))
			if not bet_id.is_empty() and amount > 0:
				result[bet_id] = int(result.get(bet_id, 0)) + amount
	return result


func _card_array(value: Variant) -> Array:
	return _dictionary_array(value)
