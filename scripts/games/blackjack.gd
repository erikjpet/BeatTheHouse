class_name BlackjackGame
extends GameModule

const DealerSight := preload("res://scripts/games/blackjack/dealer_sight.gd")
const Salon := preload("res://scripts/games/blackjack/salon.gd")
const DuelTable := preload("res://scripts/games/blackjack/duel_table.gd")
const BackRoom := preload("res://scripts/games/blackjack/back_room.gd")
const ChipSwap := preload("res://scripts/games/cheats/chip_swap.gd")
const Sleight := preload("res://scripts/games/cheats/sleight.gd")
const GazeSight := preload("res://scripts/games/cheats/sight.gd")
const CAP_ACTION_ID := "cap_bet"
const CAP_HEAT := 9
const Peek := preload("res://scripts/games/blackjack/peek.gd")
const Shuffle := preload("res://scripts/games/cheats/shuffle.gd")
const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const CardShoeScript := preload("res://scripts/core/card_shoe.gd")
const TableVisualsScript := preload("res://scripts/games/table_game_visuals.gd")
const ReplayScript := preload("res://scripts/games/sealed_action_replay.gd")
const ActionAuthorityScript := preload("res://scripts/core/blackjack_action_authority.gd")
const ShowdownDuelProjectionScript := preload("res://scripts/core/casino/grand_casino_duel_ritual_projection.gd")
const C_PINK := VisualStyleScript.PINK
const C_PINK_2 := VisualStyleScript.PINK_2
const C_CYAN := VisualStyleScript.CYAN
const C_TEAL := VisualStyleScript.TEAL
const C_YELLOW := VisualStyleScript.YELLOW
const C_AMBER := VisualStyleScript.AMBER
const C_ORANGE := VisualStyleScript.ORANGE
const C_WHITE := VisualStyleScript.WHITE
const C_SOFT := VisualStyleScript.SOFT

const RANK_ACE := 14
const DEAL_ANIMATION_CHANNEL := "blackjack_deal"
const BLACKJACK_SETTLE_ACTION := "blackjack_settle"
const ROURKE_TERMS_ACTION := "blackjack_boss_terms"
const ROURKE_HELP_ACTION := "blackjack_boss_help"
const ROURKE_TELLS := {
	"deck_stack": {"label": "Challenge the shoe", "caption": "Rourke squares the cards twice."},
	"hole_swap": {"label": "Challenge the hidden card", "caption": "Rourke's thumb stays under the card."},
}
const ATTENTION_ANIMATION_CHANNEL := "blackjack_attention"
const COUNT_ANIMATION_CHANNEL := "blackjack_count_rhythm"
const PAYOUT_ANIMATION_CHANNEL := "blackjack_payout"
const DEAL_CARD_DURATION_MSEC := 520
const DEAL_CARD_STAGGER_MSEC := 280
const DEAL_OPENING_FIRST_DELAY_MSEC := 120
const DEAL_HOLE_REVEAL_DELAY_MSEC := 180
const DEAL_HOLE_REVEAL_DURATION_MSEC := 520
const DEAL_CARD_SHOE_POS := Vector2(736, 126)
const DUEL_SHOE_POS := Vector2(498, 112)
const PAYOUT_ANIMATION_DURATION_MSEC := 1800
# Time to read the result before the cut card sends everything to the shuffle.
const SHUFFLE_PAUSE_MSEC := 900
const SHUFFLE_AREA := Rect2(292, 196, 316, 58)
const COUNT_ICON_DURATION_MSEC := 3000
const COUNT_ICON_STAGGER_MSEC := 520
const COUNT_ICON_FADE_MSEC := 420
const PATRON_DECISION_START_DELAY_MSEC := 680
const PATRON_DECISION_STEP_DELAY_MSEC := 220
const PATRON_HIT_CARD_DELAY_MSEC := 110
const PATRON_DECISION_HIGHLIGHT_MSEC := 840
const BLACKJACK_MAX_SIDE_BETS := 2
const BLACKJACK_PAYOUT_LABEL := "3:2"
const STRATEGY_DEVIATION_MAX_HEAT := 24
const STRATEGY_DEVIATION_MAX_WATCH := 45
const ORDINARY_STRATEGY_HEAT_MAX := 2
const COUNT_ADVANTAGE_BASE_HEAT := 8
const HOLE_CARD_ADVANTAGE_BASE_HEAT := 12
const COUNTER_SURVEILLANCE_SAMPLE_LIMIT := 24
const COUNTER_SURVEILLANCE_MIN_HANDS := 6
const COUNTER_SURVEILLANCE_CORRELATION_THRESHOLD := 0.58
const COUNTER_SURVEILLANCE_STRONG_CORRELATION := 0.76
const COUNTER_SURVEILLANCE_MAX_MISS_HEAT := 6
const COUNTER_SURVEILLANCE_CAUGHT_BONUS := 6
const COOLERS_CUFFLINKS_ITEM_ID := "coolers_cufflinks"
const BROKEN_CUFFLINKS_ITEM_ID := "broken_cufflinks"
const FAILED_PEEK_HEAT_ABSORB := "blackjack_failed_peek_heat_absorb"
const PLAYER_CARD_SCALE := 0.84
const DEALER_CARD_SCALE := DealerSight.DUEL_SCALE
const PATRON_CARD_SCALE := 0.43
const PATRON_SEAT_POSITIONS := [Vector2(80, 127), Vector2(213, 117), Vector2(614, 117), Vector2(829, 117)]
const BJ_CONSOLE_Y := 342.0
const BJ_CONSOLE_H := 84.0
const DRAW_DEAL_EVENTS_CACHE_KEY := "_blackjack_draw_deal_events"
const ROURKE_DUEL_VARIANT := "rourke_duel"
const BLACKJACK_RITUAL_ID := "blackjack.standard_table"
const BLACKJACK_RITUAL_CONTRACT := "game_ritual/1"
const BLACKJACK_RITUAL_HANDLER_ID := "blackjack_authority"
const BLACKJACK_CHARGED_DEAL_ACTION := "blackjack_place_bet"
const BLACKJACK_WAGER_PLACE_GESTURE := "blackjack_wager_place_gesture"
const BLACKJACK_CUT_GESTURE := "blackjack_cut_gesture"
const BLACKJACK_WAVE_GESTURE := "blackjack_wave_gesture"
const BLACKJACK_TAP_GESTURE := "blackjack_tap_gesture"
const BLACKJACK_HOST_LEDGER_KEY := "_blackjack_action_authority"
const BLACKJACK_HOST_TRANSIENT_UI_KEYS := [
	"surface_time_msec", "surface_presentation_time_msec", "drunk_scaled_surface_time_msec",
	"selected_action_id", "selected_action_kind", "selected_index",
	"blackjack_gesture_active", "blackjack_gesture_origin",
	"blackjack_gesture_index", "blackjack_gesture_pointer", "boss_table_detail",
]
const COMPATIBILITY_READ_ONLY_ACTIONS := ["play_basic", "blackjack_place_bet", "peek_hole_card", "count_cards"]
const BLACKJACK_GESTURE_ACTIONS := [
	BLACKJACK_WAGER_PLACE_GESTURE,
	BLACKJACK_CUT_GESTURE,
	BLACKJACK_WAVE_GESTURE,
	BLACKJACK_TAP_GESTURE,
]

var draw_deal_events_cache_id := ""
var draw_deal_events_cache: Array = []
const CHIP_RIM_GEOMETRY_CACHE_LIMIT := 128
const CHIP_MESH_CACHE_LIMIT := 48
const CHIP_CIRCLE_SEGMENTS := 64
var chip_mesh_cache: Dictionary = {}
var chip_rim_geometry_cache: Dictionary = {}
var draw_dealer_character_style: Dictionary = {}
# Where the dealer is looking on this frame, for the parts that follow it.
var drawn_focus: Dictionary = {}
# The last hand is off the felt because its cards went into the shuffle.
var drawn_swept := false
var rourke_miss_started_msec := -1
var draw_patron_character_style: Dictionary = {}


func uses_room_focus() -> bool:
	return true


func practice_variants() -> Dictionary:
	return {ROURKE_DUEL_VARIANT: "Rourke's Duel · Read the tells"}


func sealed_action_authority_script() -> Script:
	return ActionAuthorityScript


func defers_embedded_action_presentation_refresh(run_state: RunState, _environment: Dictionary) -> bool:
	# Publish settlement before returning control.
	return run_state != null and not run_state.is_tutorial_run()


func surface_action_uses_lightweight_ui_state(_surface_action: String) -> bool:
	return true


func surface_action_ui_state_keys() -> Array:
	return BLACKJACK_HOST_TRANSIENT_UI_KEYS


func checkpoint_surface_ui_state_for_save_requires_ui_state() -> bool:
	return false


func restored_surface_ui_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	if run_state == null or _is_rourke_duel(run_state, environment):
		return {}
	var table := _table_state_preview(run_state, environment)
	var state_key := transient_state_key_context()
	if state_key != get_id() and not state_key.begins_with("%s:" % get_id()):
		state_key = get_id()
	var binding := RunState.action_authority_table_binding(state_key, environment)
	var ledger := ActionAuthorityScript.validate_persisted_ledger_cow(table.get(BLACKJACK_HOST_LEDGER_KEY, {}), binding)
	if ledger.is_empty() or not bool(ledger.get("initialized", false)) or not _copy_dict(ledger.get("pending_delivery", {})).is_empty():
		return {}
	var session := _copy_dict(ledger.get("session", {}))
	if _has_dealt_hand(session):
		return {}
	var pending_wager := int(session.get("selected_stake", 0))
	return {"selected_stake": pending_wager} if pending_wager > 0 else {}


func embedded_action_view_patch(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var patch := surface_state(run_state, environment, ui_state)
	patch["surface_action_realtime_refresh_required"] = false
	return patch


func sealed_action_authority_contract() -> Dictionary:
	return {
		"resolve_proposal_method": ActionAuthorityScript.RESOLVE_PROPOSAL_METHOD,
		"wager_cost_proposal_method": ActionAuthorityScript.WAGER_COST_PROPOSAL_METHOD,
		"trusted_candidate_resolve_method": &"_blackjack_resolve_candidate",
		"trusted_candidate_wager_method": &"_blackjack_wager_cost_candidate",
		"compact_authority_evidence_method": &"_blackjack_authority_evidence",
		"compact_authority_evidence_predicate_method": &"_blackjack_compact_authority_allowed",
		"compact_authority_full_replay_predicate_method": &"_blackjack_proposal_needs_full_replay",
		"compact_authority_native_json_predicate_method": &"_blackjack_can_encode_compact_evidence_natively",
		"prepared_surface_direct_resolve_predicate_method": &"_blackjack_prepared_direct_resolve_allowed",
		"restore_recovery_session_method": &"_blackjack_restore_recovery_session",
		"trusted_candidate_structural_replay_match": true,
		# Ledger staging detaches mutable table data; shoe cards and history are immutable.
		"trusted_candidate_in_place_shallow_machine_detach": true,
		# Retain the current and previous response for retries.
		"active_replay_limit": 2,
		"in_place_nonrejecting_commit": true,
		"in_place_nonrejecting_commit_predicate_method": &"_blackjack_in_place_commit_allowed",
		"host_auto_tick_method": ActionAuthorityScript.HOST_AUTO_TICK_METHOD,
		"surface_intent_key": ActionAuthorityScript.SURFACE_INTENT_KEY,
		"surface_intent_index_key": ActionAuthorityScript.SURFACE_INTENT_INDEX_KEY,
		"automatic_pending_recovery": true,
		"retry_surface_actions": [],
		"cancel_surface_actions": [],
		"proposal_requires_apply_key": ActionAuthorityScript.PROPOSAL_REQUIRES_APPLY_KEY,
		"authoritative_result_marker": "",
		"place_bet_action": ActionAuthorityScript.PLACE_BET_ACTION,
		"host_pointer_intent": false,
		"in_place_session_intents": [
			"blackjack_count_icon", BLACKJACK_SETTLE_ACTION, "blackjack_hit", "blackjack_stand",
			"blackjack_double", "blackjack_split", "blackjack_surrender", "blackjack_distraction", "blackjack_peek",
			Peek.LIFT, Peek.FOLD, Peek.RELEASE,
		],
		"in_place_session_intent_predicate_method": &"_blackjack_in_place_session_intent_allowed",
		"in_place_session_intent_method": &"_blackjack_in_place_session_intent_command",
		"in_place_session_surface_patch_method": &"_blackjack_in_place_session_surface_patch",
		"skip_environment_turn_actions": ["count_cards", CAP_ACTION_ID],
	}


func blackjack_ritual_contract() -> Dictionary:
	var action_ids := [
		"blackjack_chip", "blackjack_correct_bet", "blackjack_remove_chip", "blackjack_undo_bet",
		"blackjack_clear_bet", "blackjack_max_bet", "blackjack_repeat_bet",
		"blackjack_rebet", "blackjack_side_bet", "blackjack_deal", BLACKJACK_SETTLE_ACTION, BLACKJACK_CHARGED_DEAL_ACTION,
		"blackjack_hit", "blackjack_stand", "blackjack_double",
		"blackjack_split", "blackjack_surrender", "play_basic",
	]
	var action_declarations: Array = []
	for action_id in action_ids:
		action_declarations.append({"action_id": action_id, "handler_id": BLACKJACK_RITUAL_HANDLER_ID, "parameters": {}})
	return {
		"contract": BLACKJACK_RITUAL_CONTRACT,
		"ritual_id": BLACKJACK_RITUAL_ID,
		"initial_phase": "wagering",
		"ritual_phases": [
			_blackjack_ritual_phase("wagering", ["blackjack_chip", "blackjack_correct_bet", "blackjack_remove_chip", "blackjack_undo_bet", "blackjack_clear_bet", "blackjack_max_bet", "blackjack_repeat_bet", "blackjack_rebet", "blackjack_side_bet", "blackjack_deal", BLACKJACK_CHARGED_DEAL_ACTION], [{"id": "confirm_to_deal", "condition": {"kind": "accepted_action", "action_id": BLACKJACK_CHARGED_DEAL_ACTION}, "next_phase": "initial_deal", "operations": []}]),
			_blackjack_ritual_phase("initial_deal", [], [{"id": "deal_to_player", "condition": {"kind": "public_state_equals", "key": "deal_staged", "value": true}, "next_phase": "player_turn", "operations": []}]),
			_blackjack_ritual_phase("player_turn", ["blackjack_hit", "blackjack_stand", "blackjack_double", "blackjack_split", "blackjack_surrender"], [{"id": "player_to_dealer", "condition": {"kind": "public_state_equals", "key": "hand_complete", "value": true}, "next_phase": "dealer_procedure", "operations": []}]),
			_blackjack_ritual_phase("dealer_procedure", ["play_basic"], [{"id": "dealer_to_settlement", "condition": {"kind": "authoritative_result_present"}, "next_phase": "settlement", "operations": []}]),
			_blackjack_ritual_phase("settlement", [BLACKJACK_SETTLE_ACTION], [{"id": "settlement_to_wagering", "condition": {"kind": "public_state_equals", "key": "payout_staged", "value": true}, "next_phase": "wagering", "operations": []}]),
		],
		"action_declarations": action_declarations,
		"staged_commitment": {
			"pending_collection": "pending_items",
			"working_collection": "working_items",
			"resolution_collection": "item_resolutions",
			"funds_authority": "game_rules",
			"actions": [
				{"id": "blackjack_chip", "effect": "add_or_increment_one"},
				{"id": "blackjack_correct_bet", "effect": "correct_one_pending_amount"},
				{"id": "blackjack_remove_chip", "effect": "remove_one_pending_item"},
				{"id": "blackjack_undo_bet", "effect": "reverse_last_pending_edit"},
				{"id": "blackjack_clear_bet", "effect": "remove_all_pending_items"},
				{"id": "blackjack_repeat_bet", "effect": "copy_last_eligible_commitment"},
				{"id": "blackjack_rebet", "effect": "copy_eligible_resolved_items"},
				{"id": BLACKJACK_CHARGED_DEAL_ACTION, "effect": "authorize_pending_set"},
			],
			"readable_totals": ["available_funds", "pending_total", "at_risk_total", "returned_stake", "payout", "net_change"],
		},
		"pointer_verbs": [
			_blackjack_gesture_contract("place", BLACKJACK_WAGER_PLACE_GESTURE, "blackjack_chip", "wagering", "return_to_source"),
			_blackjack_gesture_contract("hold", BLACKJACK_CUT_GESTURE, "blackjack_deal", "wagering", "restore_focus"),
			_blackjack_gesture_contract("drag", BLACKJACK_WAVE_GESTURE, "blackjack_stand", "player_turn", "restore_focus"),
			_blackjack_gesture_contract("hold", BLACKJACK_TAP_GESTURE, "blackjack_hit", "player_turn", "restore_focus"),
		],
		"actors": [
			_blackjack_actor_contract("dealer.primary", "dealer", "station.dealer", ["idle", "dealing", "watching", "drawing", "settling"], ["open", "working", "attentive", "paying"]),
			_blackjack_actor_contract("neighbour.0", "neighbour", "seat.0", ["seated", "leaning", "reacting"], ["idle", "playing", "watching"]),
			_blackjack_actor_contract("neighbour.1", "neighbour", "seat.1", ["seated", "leaning", "reacting"], ["idle", "playing", "watching"]),
			_blackjack_actor_contract("neighbour.2", "neighbour", "seat.2", ["seated", "leaning", "reacting"], ["idle", "playing", "watching"]),
			_blackjack_actor_contract("neighbour.3", "neighbour", "seat.3", ["seated", "leaning", "reacting"], ["idle", "playing", "watching"]),
			_blackjack_actor_contract("pit.primary", "pit", "pit.rail", ["absent", "rail", "close"], ["idle", "watching", "intervening"]),
		],
		"scene_objects": [
			_blackjack_object_contract("shoe.primary", "shoe.anchor", {"space": "design", "x": 686, "y": 92, "w": 92, "h": 92}, ["ready", "dealing", "cut_due"], ["enabled", "locked"]),
			_blackjack_object_contract("discard_rack.primary", "discard.anchor", {"space": "design", "x": 674, "y": 188, "w": 70, "h": 28}, ["empty", "used", "full"], ["passive"]),
			_blackjack_object_contract("wager.player", "wager.anchor", {"space": "design", "x": 414, "y": 276, "w": 76, "h": 62}, ["editable", "placed", "at_risk", "settled"], ["editable", "locked"]),
			_blackjack_object_contract("dealer.hole_card", "dealer_hand.anchor", {"space": "design", "x": 386, "y": 158, "w": 112, "h": 62}, ["concealed", "revealed"], ["read_only"]),
			_blackjack_object_contract("rail.open_space", "rail.open_space", {"space": "design", "x": 790, "y": 208, "w": 68, "h": 44}, ["open", "guarded", "narrow"], ["enabled", "blocked"]),
		],
		"energy": {
			"initial_tier": "quiet",
			"tiers": [
				{"id": "quiet", "actor_operations": [{"target": "dealer.primary", "behavior": "open"}], "object_operations": [{"target": "wager.player", "state": "editable"}], "interaction_operations": [], "audio_cues": []},
				{"id": "engaged", "actor_operations": [{"target": "dealer.primary", "behavior": "working"}], "object_operations": [{"target": "wager.player", "state": "at_risk"}], "interaction_operations": [], "audio_cues": []},
				{"id": "watched", "actor_operations": [{"target": "pit.primary", "behavior": "watching"}], "object_operations": [{"target": "wager.player", "state": "at_risk"}], "interaction_operations": [{"target": "peek.region", "state": "guarded"}], "audio_cues": []},
				{"id": "hot", "actor_operations": [{"target": "pit.primary", "behavior": "intervening"}], "object_operations": [{"target": "rail.open_space", "state": "narrow"}], "interaction_operations": [{"target": "peek.region", "state": "blocked"}], "audio_cues": []},
			],
		},
		"game_facts": [
			{"fact_type": "blackjack.commitment_accepted", "fact_version": 1, "boundary": "action", "visibility": "public", "payload": {"total_wager": "int"}},
			{"fact_type": "blackjack.hand_resolved", "fact_version": 1, "boundary": "action", "visibility": "public", "payload": {"net_change": "int", "outcomes": "string_array"}},
			{"fact_type": "blackjack.heat_changed", "fact_version": 1, "boundary": "action", "visibility": "public", "payload": {"heat": "int", "tier": "string"}},
		],
		"ritual_persistence": {
			"authoritative_serialized": ["table", "shoe", "session", "wager_debited", "phase_boundary", "last_result"],
			"derived_projection": ["actors", "scene_objects", "energy", "hit_regions", "readable_totals"],
			"transient_presentation": ["gesture_origin", "gesture_active", "animation_progress", "hover", "focus"],
			"one_shot_receipted": ["deal_audio", "reveal_audio", "settlement_audio", "payout_animation"],
			"save_boundaries": ["wagering", "initial_deal", "player_turn", "dealer_procedure", "settlement"],
			"restore_policy": "restore_legal_phase_without_replay",
		},
		"handler_registry": [{
			"handler_id": BLACKJACK_RITUAL_HANDLER_ID,
			"version": 1,
			"accepted_actions": action_ids,
			"accepted_operations": [],
			"inputs": {"phase_id": "string"},
			"outputs": {"public_projection": "qualified_id"},
			"authority": "blackjack_game_rules",
			"persisted_state": ["table", "session", "wager_debited", "last_result"],
			"transient_state": ["gesture_origin", "animation_progress"],
			"rng": {"owner": "blackjack_game_rules", "stream": "existing_action_stream", "consumption": "accepted_authoritative_action_only"},
			"emitted_facts": ["blackjack.commitment_accepted", "blackjack.hand_resolved", "blackjack.heat_changed"],
			"rejection": "side_effect_free",
		}],
		"declared_targets": {
			"anchors": ["station.dealer", "seat.0", "seat.1", "seat.2", "seat.3", "pit.rail", "shoe.anchor", "discard.anchor", "wager.anchor", "dealer_hand.anchor", "rail.open_space"],
			"regions": ["chip.rail", "wager.circle", "shoe.region", "player_hand.region", "player_wave.region", "peek.region"],
			"sealed_host_targets": [],
		},
	}


func _blackjack_ritual_phase(phase_id: String, permitted_actions: Array, transitions: Array) -> Dictionary:
	return {"id": phase_id, "entry_conditions": [], "permitted_actions": permitted_actions, "entry_operations": [], "transitions": transitions, "terminal": false}


func _blackjack_gesture_contract(verb: String, gesture_id: String, action_id: String, phase_id: String, return_policy: String) -> Dictionary:
	var equivalent_target_selection := "cycle" if gesture_id == BLACKJACK_WAGER_PLACE_GESTURE else "focus"
	return {
		"id": gesture_id,
		"verb": verb,
		"source_region": "chip.rail" if verb == "place" else "shoe.region" if gesture_id == BLACKJACK_CUT_GESTURE else "player_hand.region",
		"target_regions": ["wager.circle"] if verb == "place" else ["shoe.region"] if gesture_id == BLACKJACK_CUT_GESTURE else ["player_wave.region"] if gesture_id == BLACKJACK_WAVE_GESTURE else ["player_hand.region"],
		"bounds": {"space": "design", "min_distance": 22 if verb == "place" else 42 if gesture_id == BLACKJACK_WAVE_GESTURE else 0, "max_distance": 520},
		"phases": [phase_id],
		"accepted_action": action_id,
		"rejection": return_policy,
		"rejection_effects": [],
		"equivalents": {
			"keyboard": {"action_id": action_id, "target_selection": equivalent_target_selection},
			"controller": {"action_id": action_id, "target_selection": equivalent_target_selection},
			"reduced_motion": {"action_id": action_id, "target_selection": equivalent_target_selection, "staging": "instant"},
		},
	}


func _blackjack_actor_contract(actor_id: String, role: String, anchor: String, poses: Array, behaviors: Array) -> Dictionary:
	return {"id": actor_id, "role": role, "anchor": anchor, "poses": poses, "behavior_states": behaviors, "initial_pose": str(poses[0]), "initial_behavior": str(behaviors[0]), "fact_reactions": []}


func _blackjack_object_contract(object_id: String, anchor: String, bounds: Dictionary, visual_states: Array, functional_states: Array) -> Dictionary:
	return {"id": object_id, "anchor": anchor, "bounds": bounds, "z_layer": "gameplay", "visual_states": visual_states, "functional_states": functional_states, "initial_visual_state": str(visual_states[0]), "initial_functional_state": str(functional_states[0]), "hit_regions": [], "text_safety_regions": []}


func blackjack_ritual_deal_envelope(session: Dictionary, environment: Dictionary) -> Dictionary:
	var session_id := _blackjack_ritual_safe_id(str(session.get("session_id", "%s:%s:0" % [get_id(), str(environment.get("id", "table"))])))
	var ordinal := maxi(0, int(session.get("cards_consumed", 0)) + int(session.get("active_hand_index", 0)))
	var boundary_id := "blackjack:wagering:%d" % ordinal
	var command_id := "%s:deal:%d" % [session_id, ordinal]
	var request_key := "%s:request" % command_id
	var receipt_key := "%s:command" % command_id
	var operation_receipt_key := "%s:binding" % command_id
	var authenticated_action := {
		"origin_owner_id": BLACKJACK_RITUAL_ID,
		"stable_action_id": BLACKJACK_CHARGED_DEAL_ACTION,
		"operation_receipt_key": operation_receipt_key,
		"boundary_id": boundary_id,
		"fingerprint": ("%s|%s|%s|%s" % [BLACKJACK_RITUAL_ID, BLACKJACK_CHARGED_DEAL_ACTION, operation_receipt_key, boundary_id]).sha256_text(),
	}
	var boundary := {
		"boundary_id": boundary_id,
		"kind": "command",
		"ritual_id": BLACKJACK_RITUAL_ID,
		"session_id": session_id,
		"phase_id": "wagering",
		"ordinal": ordinal,
		"cause_receipt_key": receipt_key,
	}
	var envelope := {
		"envelope_version": 1,
		"ritual_id": BLACKJACK_RITUAL_ID,
		"session_id": session_id,
		"command_id": command_id,
		"request_key": request_key,
		"action_id": BLACKJACK_CHARGED_DEAL_ACTION,
		"expected_phase": "wagering",
		"source_id": "shoe.primary",
		"target_id": "wager.player",
		"parameters": {},
		"authenticated_action": authenticated_action,
		"boundary": boundary,
		"receipt_key": receipt_key,
		"content_fingerprint": "",
	}
	envelope["content_fingerprint"] = _blackjack_ritual_envelope_fingerprint(envelope)
	return envelope


func blackjack_ritual_deal_envelope_authorized(envelope: Dictionary, current_phase: String = "wagering") -> bool:
	var expected_keys := ["action_id", "authenticated_action", "boundary", "command_id", "content_fingerprint", "envelope_version", "expected_phase", "parameters", "receipt_key", "request_key", "ritual_id", "session_id", "source_id", "target_id"]
	var actual_keys := envelope.keys()
	actual_keys.sort()
	expected_keys.sort()
	if actual_keys != expected_keys or int(envelope.get("envelope_version", 0)) != 1:
		return false
	if str(envelope.get("ritual_id", "")) != BLACKJACK_RITUAL_ID or str(envelope.get("action_id", "")) != BLACKJACK_CHARGED_DEAL_ACTION:
		return false
	if str(envelope.get("expected_phase", "")) != current_phase or current_phase != "wagering":
		return false
	if str(envelope.get("source_id", "")) != "shoe.primary" or str(envelope.get("target_id", "")) != "wager.player":
		return false
	if typeof(envelope.get("parameters", null)) != TYPE_DICTIONARY or not (envelope.get("parameters", {}) as Dictionary).is_empty():
		return false
	for id_field in ["session_id", "command_id", "request_key", "receipt_key"]:
		if not _blackjack_ritual_id_is_safe(str(envelope.get(id_field, ""))):
			return false
	if str(envelope.get("content_fingerprint", "")) != _blackjack_ritual_envelope_fingerprint(envelope):
		return false
	var authenticated_action: Dictionary = envelope.get("authenticated_action", {}) if typeof(envelope.get("authenticated_action", {})) == TYPE_DICTIONARY else {}
	var expected_authenticated_keys := ["boundary_id", "fingerprint", "operation_receipt_key", "origin_owner_id", "stable_action_id"]
	var authenticated_keys := authenticated_action.keys()
	authenticated_keys.sort()
	expected_authenticated_keys.sort()
	if authenticated_keys != expected_authenticated_keys:
		return false
	if str(authenticated_action.get("origin_owner_id", "")) != BLACKJACK_RITUAL_ID or str(authenticated_action.get("stable_action_id", "")) != BLACKJACK_CHARGED_DEAL_ACTION:
		return false
	if not _blackjack_ritual_id_is_safe(str(authenticated_action.get("operation_receipt_key", ""))) or not _blackjack_ritual_sha256_is_valid(str(authenticated_action.get("fingerprint", ""))):
		return false
	var boundary: Dictionary = envelope.get("boundary", {}) if typeof(envelope.get("boundary", {})) == TYPE_DICTIONARY else {}
	var expected_boundary_keys := ["boundary_id", "cause_receipt_key", "kind", "ordinal", "phase_id", "ritual_id", "session_id"]
	var boundary_keys := boundary.keys()
	boundary_keys.sort()
	expected_boundary_keys.sort()
	if boundary_keys != expected_boundary_keys:
		return false
	if str(boundary.get("kind", "")) != "command" or str(boundary.get("phase_id", "")) != current_phase or int(boundary.get("ordinal", -1)) < 0:
		return false
	if str(boundary.get("ritual_id", "")) != BLACKJACK_RITUAL_ID or str(boundary.get("session_id", "")) != str(envelope.get("session_id", "")):
		return false
	if str(boundary.get("cause_receipt_key", "")) != str(envelope.get("receipt_key", "")) or str(boundary.get("boundary_id", "")) != str(authenticated_action.get("boundary_id", "")):
		return false
	var contract := blackjack_ritual_contract()
	var declared_handler := ""
	for declaration_value in contract.get("action_declarations", []):
		if typeof(declaration_value) == TYPE_DICTIONARY and str((declaration_value as Dictionary).get("action_id", "")) == BLACKJACK_CHARGED_DEAL_ACTION:
			declared_handler = str((declaration_value as Dictionary).get("handler_id", ""))
			break
	if declared_handler != BLACKJACK_RITUAL_HANDLER_ID:
		return false
	for handler_value in contract.get("handler_registry", []):
		if typeof(handler_value) == TYPE_DICTIONARY:
			var handler: Dictionary = handler_value
			if str(handler.get("handler_id", "")) == declared_handler:
				return (handler.get("accepted_actions", []) as Array).has(BLACKJACK_CHARGED_DEAL_ACTION)
	return false


func _blackjack_ritual_envelope_fingerprint(envelope: Dictionary) -> String:
	var fingerprint_source := envelope.duplicate(false)
	fingerprint_source.erase("content_fingerprint")
	return JSON.stringify(fingerprint_source, "", true).sha256_text()


func _blackjack_ritual_safe_id(value: String) -> String:
	var normalized := ""
	for character in value.to_lower():
		if character in "abcdefghijklmnopqrstuvwxyz0123456789_.:-":
			normalized += character
		else:
			normalized += "-"
	return normalized.left(192) if not normalized.is_empty() else "blackjack"


func _blackjack_ritual_id_is_safe(value: String) -> bool:
	return not value.is_empty() and value.length() <= 192 and value == _blackjack_ritual_safe_id(value)


func _blackjack_ritual_sha256_is_valid(value: String) -> bool:
	if value.length() != 64 or value != value.to_lower():
		return false
	for character in value:
		if not character in "0123456789abcdef":
			return false
	return true


func enter(run_state: RunState, environment: Dictionary) -> Dictionary:
	var result: Dictionary = super.enter(run_state, environment)
	var table: Dictionary = _table_state_preview(run_state, environment)
	if _is_rourke_duel(run_state, environment):
		result["message"] = ""
		return result
	if bool(table.get("barred", false)):
		result["message"] = str(table.get("barred_reason", "The dealer refuses to let you play this table after the cheating confrontation."))
		return result
	var side_bets: Array = _side_bet_labels(_available_side_bets(table))
	var rules: Dictionary = _table_rules(table)
	result["message"] = "%s watches the shoe. Side bets: %s. Blackjack pays %s; dealer %s soft 17; insurance opens on an ace." % [
		str(table.get("dealer_name", "The dealer")),
		", ".join(side_bets) if not side_bets.is_empty() else "none",
		BLACKJACK_PAYOUT_LABEL,
		"hits" if bool(rules.get("dealer_hits_soft_17", false)) else "stands on",
	]
	return result


func legal_actions(run_state: RunState, environment: Dictionary) -> Array:
	if bool(_table_state_preview(run_state, environment).get("barred", false)):
		return []
	return super.legal_actions(run_state, environment)


func cheat_actions(run_state: RunState, environment: Dictionary) -> Array:
	if bool(_table_state_preview(run_state, environment).get("barred", false)):
		return []
	return super.cheat_actions(run_state, environment)


func actions(run_state: RunState, environment: Dictionary) -> Dictionary:
	var result: Dictionary = super.actions(run_state, environment)
	result.merge(presentation_stake_view(run_state, environment), true)
	return result


func presentation_stake_view(run: RunState, environment: Dictionary) -> Dictionary:
	var ceiling := _surface_stake_ceiling(run, environment)
	return {
		"stake_floor": _surface_stake_floor(run, environment),
		"stake_ceiling": ceiling,
		"base_stake_ceiling": _blackjack_base_stake_ceiling(run, environment),
		"economy_stake_ceiling": ceiling,
		"economy_state": run.economy(),
		"economy_pressure_applied": false,
	}


func generate_environment_state(run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	# Short shoes, so a count or a cut card comes round while it still matters.
	var deck_count_options: Array = [2, 3, 4]
	var deck_count: int = int(rng.pick(deck_count_options, 4))
	var shoe: Array = _build_shoe(deck_count, rng)
	var cut_remaining := CardShoeScript.cut_card_remaining(deck_count)
	var rule_variants: Array = [
		{"dealer_hits_soft_17": false, "double_after_split": true, "split_aces_one_card": false, "max_split_hands": 4, "late_surrender": true},
		{"dealer_hits_soft_17": true, "double_after_split": true, "split_aces_one_card": false, "max_split_hands": 3, "late_surrender": false},
		{"dealer_hits_soft_17": false, "double_after_split": true, "split_aces_one_card": false, "max_split_hands": 4, "late_surrender": true},
	]
	var rules: Dictionary = (rng.pick(rule_variants, rule_variants[0]) as Dictionary).duplicate(true)
	var side_bet_min: int = 2
	var side_bet_max: int = BLACKJACK_MAX_SIDE_BETS
	var side_bet_count: int = rng.randi_range(side_bet_min, side_bet_max)
	var side_bets: Array = rng.pick_many(_side_bet_catalog(), side_bet_count)
	var security: Dictionary = environment.get("security_profile", {}) if typeof(environment.get("security_profile", {})) == TYPE_DICTIONARY else {}
	var strictness := str(security.get("strictness", "low"))
	var catch_base := 10
	match strictness:
		"high":
			catch_base = 18
		"boss":
			catch_base = 22
		"private", "uneven":
			catch_base = 14
		_:
			catch_base = 9
	var dealer_profile: Dictionary = _generate_dealer_profile(rng, catch_base)
	var patrons: Array = _generate_table_patrons(rng, int(environment.get("depth", 0)))
	var distractions: Array = _generate_table_distractions(rng)
	var table_limit := maxi(25, GameModule.stake_ceiling_for_game(environment, get_id(), run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else 25))
	var chip_denominations := [1, 5, 10, 25]
	if table_limit >= 60:
		chip_denominations.append(50)
	if table_limit >= 150:
		chip_denominations.append(100)
	var state := {
		"schema": "blackjack_table_state",
		"version": 2,
		"table_name": str(rng.pick(["Neon Felt", "Back Room 21", "Hot Shoe", "Midnight Double"], "Neon Felt")),
		"dealer_name": str(rng.pick(["Mara", "Lee", "Rook", "Vega", "June"], "Mara")),
		"deck_count": deck_count,
		"shoe": shoe,
		"shoe_cursor": 0,
		"cut_card_at": deck_count * CardShoeScript.CARDS_PER_DECK - cut_remaining,
		"cut_card_remaining": cut_remaining,
		"shoe_remaining": shoe.size(),
		"shoe_composition": CardShoeScript.remaining_composition(shoe),
		"shoe_label": CardShoeScript.shoe_label(deck_count),
		"count_efficiency": CardShoeScript.count_efficiency_label(deck_count),
		"hands_played": 0,
		"running_count": 0,
		"recorded_running_count": 0,
		"shoe_generation": 1,
		"recorded_count_shoe_generation": 0,
		"count_accuracy_streak": 0,
		"counter_observation_hands": 0,
		"counter_observation_samples": [],
		"counter_evidence_points": 0,
		"counter_miss_streak": 0,
		"counter_last_assessment": {},
		"rules": rules,
		"side_bets": side_bets,
		"dealer_profile": dealer_profile,
		"patrons": patrons,
		"distractions": distractions,
		"chip_denominations": chip_denominations,
		"table_layout": "immersive_blackjack",
		"dealer_catch_base": catch_base,
		"catch_heat": catch_base + 8,
		"strategy_deviation_strikes": 0,
		"strategy_watch_pressure": 0,
		"last_result": {},
		"table_round_timer_started_msec": 0,
	}
	return _configure_rourke_duel_table(state, run_state, environment)


func environment_state_generated(run_state: RunState, environment: Dictionary, generated_state: Dictionary) -> void:
	_apply_grand_casino_dealer_assignment(generated_state, run_state, environment)


func _configure_rourke_duel_table(table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if not _is_rourke_duel(run_state, environment):
		return table
	var duel := run_state.grand_casino_duel_status()
	var terms := run_state.grand_casino_duel_terms()
	var attempt := maxi(1, int(duel.get("attempt", run_state.narrative_flags.get("grand_casino_showdown_attempt", 1))))
	var table_rng := run_state.create_rng("grand_casino_duel").fork("attempt:%d:table" % attempt)
	var deck_count := 2
	var shoe := _build_shoe(deck_count, table_rng)
	table["boss_variant"] = ROURKE_DUEL_VARIANT
	table["table_name"] = "Rourke's House Table"
	table["dealer_name"] = "Rourke"
	table["deck_count"] = deck_count
	table["shoe"] = shoe
	table["shoe_cursor"] = 0
	table["shoe_remaining"] = shoe.size()
	table["shoe_composition"] = CardShoeScript.remaining_composition(shoe)
	table["shoe_label"] = CardShoeScript.shoe_label(deck_count)
	table["count_efficiency"] = CardShoeScript.count_efficiency_label(deck_count)
	table["cut_card_at"] = shoe.size()
	table["cut_card_remaining"] = 0
	table["rules"] = {
		"dealer_hits_soft_17": false,
		"double_after_split": false,
		"split_aces_one_card": true,
		"max_split_hands": 1,
		"late_surrender": false,
	}
	table["side_bets"] = []
	table["patrons"] = []
	table["distractions"] = []
	table["counting_enabled"] = false
	table["dealer_catch_base"] = clampi(
		int(_copy_dict(terms.get("rules", {})).get("player_cheat_detection_base", 55))
		+ int(terms.get("rourke_aggression", 1)) * 5,
		55,
		95
	)
	table["catch_heat"] = 0
	table["dealer_profile"] = {
		"style_id": "rourke",
		"tell": "His eyes stay on your hands.",
		"body_language": "Still shoulders; one thumb on the shoe.",
		"attention": 100,
		"blink_offset": int(table_rng.randi_range(0, 900)),
		"uniform_accent": "house_gold",
	}
	return table


func _is_rourke_duel(run_state: RunState, environment: Dictionary) -> bool:
	if run_state == null:
		return false
	var flags: Dictionary = environment.get("local_narrative_flags", {}) if typeof(environment.get("local_narrative_flags", {})) == TYPE_DICTIONARY else {}
	return str(flags.get("blackjack_boss_variant", "")) == ROURKE_DUEL_VARIANT \
		and (run_state.grand_casino_duel_active(environment) or run_state.is_rourke_practice())


func _show_rourke_table(run_state: RunState, environment: Dictionary) -> bool:
	# The last transfer closes the showdown before its cards and receipt are drawn.
	return _is_rourke_duel(run_state, environment) or (
		run_state != null and run_state.is_terminal()
		and run_state.narrative_flags.has("grand_casino_duel_outcome")
		and environment.get("local_narrative_flags", {}).get("blackjack_boss_variant") == ROURKE_DUEL_VARIANT
	)


func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var table: Dictionary = _surface_table_state(run_state, environment)
	var session: Dictionary = _normalized_session(run_state, environment, ui_state, table)
	var wager_currency := GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	var now_msec := int(ui_state.get("surface_time_msec", Time.get_ticks_msec()))
	session["surface_time_msec"] = now_msec
	var presentation_msec := _blackjack_presentation_time_msec(session, now_msec)
	session["surface_presentation_time_msec"] = presentation_msec
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	var last_result: Dictionary = _copy_dict(table.get("last_result", {}))
	var dealt := _has_dealt_hand(session)
	var barred := bool(table.get("barred", false))
	if not dealt and not last_result.is_empty():
		var result_patron_hands: Array = _hand_array(last_result.get("patron_hands", []))
		if not result_patron_hands.is_empty():
			session["patron_hands"] = result_patron_hands
	var showdown_dealer_cards: Array = _card_array(last_result.get("dealer_cards", []))
	var display_dealer_cards: Array = dealer_cards
	if display_dealer_cards.is_empty() and not showdown_dealer_cards.is_empty():
		display_dealer_cards = showdown_dealer_cards
	var dealer_view: Array = _dealer_view(display_dealer_cards, bool(session.get("dealer_hole_visible", false)) or dealer_cards.is_empty())
	var selected_stake: int = _effective_table_stake(_session_stake(int(ui_state.get("selected_stake", session.get("selected_stake", 1))), session), session, run_state, environment)
	var available_side_bets: Array = _available_side_bets_for_session(table, session)
	for i in range(available_side_bets.size()):
		var available_bet: Dictionary = available_side_bets[i]
		available_bet = _item_adjusted_side_bet_for_surface(available_bet, run_state)
		available_bet["surface_enabled"] = _side_bet_can_toggle_now(available_bet, session) and not barred
		available_side_bets[i] = available_bet
	var active_side_bets: Array = _valid_side_bet_ids_for_session(_string_array(session.get("blackjack_side_bets", [])), table, session)
	session["blackjack_side_bets"] = active_side_bets
	var side_bet_stakes: Dictionary = {}
	for side_bet in available_side_bets:
		var side_bet_id := str(side_bet.get("id", ""))
		side_bet_stakes[side_bet_id] = _side_bet_stake(int(session.get("bet_base", selected_stake)), side_bet, run_state)
	var patrons: Array = GameModule.patrons_with_talk_focus(_patrons_for_surface(table, session), ui_state.get("focused_talk_speaker", {}))
	var snitch_pressure := _patron_snitch_risk_from_patrons(patrons)
	var dealer_focus: Dictionary = _dealer_focus_state(table, session, run_state, snitch_pressure)
	var distraction_active: bool = bool(dealer_focus.get("peek_window_open", bool(dealer_focus.get("lookaway_active", false))))
	var ambient_event: Dictionary = _ambient_table_event(table, session)
	var motion := not bool(ui_state.get("reduce_motion", false))
	var timeline := _hand_timeline(session, table, last_result, run_state, environment, presentation_msec, motion, false)
	var deal_animation_active: bool = timeline.deal_active
	var payout_animation_active: bool = timeline.payout_active
	var table_notice := _table_notice_for_session(session)
	var timer_active := not dealt and not barred and not deal_animation_active and not payout_animation_active and (run_state == null or not run_state.is_tutorial_run())
	var round_timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next hand") if timer_active else {}
	if timer_active and bool(round_timer.get("active", false)) and table_notice == "Choose your bet, then press Deal. Side bets are optional.":
		var timer_seconds := int(round_timer.get("remaining_seconds", 0))
		if timer_seconds > 0:
			table_notice = "Choose your bet and press Deal. The next hand starts in %ds." % timer_seconds
		else:
			table_notice = "Choose your bet and press Deal, or watch the next hand."
	var chip_denominations: Array = _chip_denominations(table)
	if barred:
		table_notice = str(table.get("barred_reason", "The dealer has barred you from this blackjack table."))
	if not last_result.is_empty() and (not dealt or table_notice.is_empty()):
		table_notice = str(last_result.get("summary", ""))
	var persisted_recorded_count := int(table.get("recorded_running_count", 0))
	var live_recorded_count := _recorded_count_for_surface(table, session)
	var live_true_count := _true_count_for_surface(table, session)
	var between_hands := not dealt and not last_result.is_empty()
	var between_hands_count_visible := between_hands and bool(table.get("counting_enabled", false))
	var rules_for_surface: Dictionary = _table_rules(table)
	var effective_stake_ceiling := _max_table_stake_for_blackjack(session, table, run_state, environment)
	var effective_floor := _surface_stake_floor(run_state, environment)
	var wager_blocked := not dealt and not barred and not _is_rourke_duel(run_state, environment) and effective_stake_ceiling < effective_floor
	var wager_blocked_reason := "Minimum wager %s. %s available." % [
		PlayerTextScript.format_currency_amount(wager_currency, effective_floor),
		PlayerTextScript.format_currency_amount(wager_currency, maxi(0, effective_stake_ceiling)),
	] if wager_blocked else ""
	if wager_blocked and last_result.is_empty() and not deal_animation_active and not payout_animation_active:
		table_notice = wager_blocked_reason
	if not dealt and not bool(session.get("locked_stake", false)):
		selected_stake = effective_floor if effective_stake_ceiling < effective_floor else clampi(selected_stake, effective_floor, effective_stake_ceiling)
		session["selected_stake"] = selected_stake
	var main_wager_cost := _main_wager_cost(selected_stake, session)
	var total_wager_cost := _wager_cost_from_session(selected_stake, session, table, run_state)
	var shoe_remaining_value := _shoe_remaining(table)
	var shoe_label_value := str(table.get("shoe_label", CardShoeScript.shoe_label(int(table.get("deck_count", 6)))))
	var shoe_composition: Variant = table["shoe_composition"] if table.has("shoe_composition") \
			else CardShoeScript.remaining_composition(table.get("shoe", []))
	var fields := _hand_surface_fields(session, table, run_state, selected_stake, dealer_cards)
	fields.merge(timeline.fields)
	fields.merge({
		"surface_renderer": "blackjack",
		"surface_button_navigation": true,
		"room_focus_size": Vector2(VisualStyleScript.GAME_BOARD_SIZE),
		"venue_name": str(environment.get("display_name", "")),
		"wager_currency": wager_currency,
		"surface_renderer_opaque": true,
		"surface_time_msec": now_msec,
		"surface_life": "immersive_table",
		"surface_cast": "dealer_table",
		"surface_controls_native": true,
		"surface_stake_controls_required": true,
		"surface_embeds_outcomes": true,
		"surface_animates_idle": true,
		"surface_native_low_detail_idle": true,
		"surface_dynamic_overlay_channels": [DEAL_ANIMATION_CHANNEL, ATTENTION_ANIMATION_CHANNEL, COUNT_ANIMATION_CHANNEL, PAYOUT_ANIMATION_CHANNEL],
		"surface_realtime_state_refresh": false,
		"surface_ui_preference_keys": ["blackjack_side_bets"],
		"surface_action_blocks": [{
			"actions": ["blackjack_deal", BLACKJACK_SETTLE_ACTION, "blackjack_hit", "blackjack_stand", "blackjack_double", "blackjack_split", "blackjack_surrender", "blackjack_peek"],
			"while_animation": DEAL_ANIMATION_CHANNEL,
			"reason": "Let the cards finish moving before choosing the next play.",
		}],
		"surface_hover_ui_protected_regions": [
			_blackjack_ui_rect(236, 202, 428, 108, "blackjack_side_bet"),
		],
		"surface_state_labels": _surface_state_labels(table, session),
		"table_name": str(table.get("table_name", "Blackjack")),
		"dealer_name": str(table.get("dealer_name", "Dealer")),
		"dealer_profile": _copy_dict(table.get("dealer_profile", {})),
		"dealer_focus": dealer_focus,
		"ambient_table_event": ambient_event,
		"hands_played": int(table.get("hands_played", 0)),
		"patrons": patrons,
		"patron_wager_action": "blackjack_patron_bet",
		"last_result": last_result,
		"showdown_active": between_hands,
		"between_hands": between_hands,
		"shuffle": table.get("shuffle", {}) if between_hands else {},
		"between_hands_count_visible": between_hands_count_visible,
		"showdown_player_hands": _hand_array(last_result.get("player_hands", [])),
		"showdown_dealer_cards": showdown_dealer_cards,
		"result_message": str(last_result.get("summary", "")),
		"table_notice": table_notice,
		"table_round_timer": round_timer,
		"distractions": _dictionary_array(table.get("distractions", [])),
		"chip_denominations": chip_denominations,
		"minimum_wager": effective_floor,
		"wager_blocked": wager_blocked,
		"wager_blocked_reason": wager_blocked_reason,
		"stake_ceiling": effective_stake_ceiling,
		"economy_stake_ceiling": effective_stake_ceiling,
		"chip_stack": _chip_stack_for_stake(selected_stake, chip_denominations),
		"chip_view": _chip_view(table, session, run_state, environment, selected_stake, effective_stake_ceiling),
		"chip_verdict": _copy_dict(session.get("chip_verdict", {})),
		"cheat_beat": _copy_dict(session.get("cheat_beat", {})),
		"rules": rules_for_surface,
		"table_rules_text": _table_rules_text_from_values(rules_for_surface, total_wager_cost, shoe_label_value, shoe_remaining_value, wager_currency),
		"dealer": dealer_view,
		"dealer_cards": display_dealer_cards,
		"crew_play_status": run_state.crew_play_active_status(get_id(), environment) if run_state != null else [],
		"counting_enabled": bool(table.get("counting_enabled", false)),
		"table_modifier": _table_summary(table),
		"side_bets_available": available_side_bets,
		"side_bets_active": active_side_bets,
		"side_bet_stakes": side_bet_stakes,
		"main_wager_cost": main_wager_cost,
		"total_wager_cost": total_wager_cost,
		"can_deal": not dealt and not barred and not wager_blocked,
		"peek_window_open": distraction_active,
		"peek_dangerous": bool(fields.peek_available) and not distraction_active,
		"snitch_pressure": snitch_pressure,
		"strategy_watch_pressure": int(table.get("strategy_watch_pressure", 0)),
		"strategy_deviation_score": int(session.get("strategy_deviation_score", 0)),
		"strategy_confronted": bool(session.get("strategy_confronted", false)),
		"persisted_recorded_running_count": persisted_recorded_count,
		"recorded_running_count": live_recorded_count,
		"persisted_running_count": int(table.get("running_count", 0)),
		"running_count": live_true_count,
		"shoe_remaining": shoe_remaining_value,
		"shoe_label": shoe_label_value,
		"deck_count": int(table.get("deck_count", 6)),
		"cut_card_remaining": int(table.get("cut_card_remaining", CardShoeScript.cut_card_remaining(int(table.get("deck_count", 6))))),
		"count_efficiency": str(table.get("count_efficiency", CardShoeScript.count_efficiency_label(int(table.get("deck_count", 6))))),
		"shoe_composition": _copy_dict(shoe_composition),
		"native_selected_surface_actions": _selected_surface_actions(ui_state, session),
		"surface_action_bindings": {
			"legal": {"action": "blackjack_deal", "index": 0, "ritual_gesture_id": BLACKJACK_CUT_GESTURE, "target_selection": "focus", "target_id": "shoe.primary"},
			"cheat": {"action": "blackjack_count_toggle", "index": 0},
			"surface_stake_down": {"action": "blackjack_clear_bet", "index": 0},
			"surface_stake_up": {"action": "blackjack_chip", "index": 0, "ritual_gesture_id": BLACKJACK_WAGER_PLACE_GESTURE, "target_selection": "cycle", "target_id": "wager.player"},
			"surface_stake_max": {"action": "blackjack_max_bet", "index": 0},
		},
		"ritual_equivalent_bindings": {
			BLACKJACK_WAGER_PLACE_GESTURE: {"action": "blackjack_chip", "target_id": "wager.player", "target_selection": ["focus", "cycle"], "keyboard_binding": "surface_stake_up", "controller_binding": "surface_stake_up", "reduced_motion_staging": "instant"},
			BLACKJACK_CUT_GESTURE: {"action": "blackjack_deal", "target_id": "shoe.primary", "target_selection": ["focus"], "keyboard_binding": "legal", "controller_binding": "legal", "reduced_motion_staging": "instant"},
			BLACKJACK_TAP_GESTURE: {"action": "blackjack_hit", "target_id": "player_hand.region", "target_selection": ["focus", "cycle"], "keyboard_binding": "focused_surface_region", "controller_binding": "focused_surface_region", "reduced_motion_staging": "instant"},
			BLACKJACK_WAVE_GESTURE: {"action": "blackjack_stand", "target_id": "player_hand.region", "target_selection": ["focus", "cycle"], "keyboard_binding": "focused_surface_region", "controller_binding": "focused_surface_region", "reduced_motion_staging": "instant"},
		},
		"surface_audio": GameModule.surface_audio_spec({
			"profile_id": "blackjack_table",
			"selection_seed": run_state.seed_value if run_state != null else 1,
			"action_cues": {
				"blackjack_chip": "blackjack_chip",
				"blackjack_correct_bet": "blackjack_chip",
				"blackjack_remove_chip": "blackjack_chip",
				"blackjack_undo_bet": "blackjack_chip",
				"blackjack_repeat_bet": "blackjack_chip",
				"blackjack_rebet": "blackjack_chip",
				"blackjack_patron_bet": "blackjack_chip",
				"blackjack_clear_bet": "blackjack_chip",
				"blackjack_max_bet": "blackjack_chip",
				"surface_stake_up": "blackjack_chip",
				"surface_stake_down": "blackjack_chip",
				"surface_stake_max": "blackjack_chip",
				"blackjack_deal": "blackjack_deal",
				BLACKJACK_SETTLE_ACTION: "blackjack_deal",
				"blackjack_hit": "blackjack_hit",
				"blackjack_stand": "blackjack_stand",
				"blackjack_double": "blackjack_double",
				"blackjack_split": "blackjack_split",
				"blackjack_surrender": "blackjack_surrender",
				"blackjack_side_bet": "blackjack_side_bet",
				"blackjack_distraction": "blackjack_distraction",
				"blackjack_patron_cover": "blackjack_distraction",
				"blackjack_peek": "blackjack_peek",
				"blackjack_count": "blackjack_count",
				"blackjack_count_toggle": "blackjack_count_toggle",
				"blackjack_count_icon": "blackjack_count_icon",
			},
			"state_sync": {
				"method": "blackjack_table_state",
				"deal_animation_channel": DEAL_ANIMATION_CHANNEL,
				"payout_animation_channel": PAYOUT_ANIMATION_CHANNEL,
			},
		}),
	})
	var spec := GameModule.surface_spec(fields)
	if not _show_rourke_table(run_state, environment):
		spec["surface_back_rect"] = {"x": 802, "y": 14, "w": 86, "h": 34}
		spec["surface_action_blocks"].append({
			"actions": ["blackjack_deal", BLACKJACK_CUT_GESTURE],
			"while_animation": PAYOUT_ANIMATION_CHANNEL,
			"reason": "Let the previous hand finish paying before dealing again.",
		})
		spec["ritual_contract"] = BLACKJACK_RITUAL_CONTRACT
		spec["ritual_id"] = BLACKJACK_RITUAL_ID
		# Rebuild the projection once when the live controls unlock.
		spec["surface_refresh_after_animation"] = _ritual_refresh_channel(motion and deal_animation_active, motion and payout_animation_active)
		spec["ritual_projection"] = _blackjack_ritual_projection(
			run_state,
			environment,
			table,
			session,
			spec,
			motion and deal_animation_active,
			motion and payout_animation_active
		)
	return _rourke_duel_surface_state(spec, run_state, environment, session, table, deal_animation_active, payout_animation_active)


# Live actions patch the same hand fields used to open or restore a table.
func _hand_surface_fields(session: Dictionary, table: Dictionary, run_state: RunState, selected_stake: int, dealer_cards: Array) -> Dictionary:
	var hands := _hand_array(session.get("player_hands", []))
	var active_index := clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	var active_hand: Dictionary = hands[active_index] if active_index < hands.size() else {}
	var total_info := _hand_total_info(active_hand.get("cards", []))
	var dealt := _has_dealt_hand(session)
	var barred := bool(table.get("barred", false))
	var round_complete := dealt and _all_hands_complete(session)
	var dealer_blackjack_pending := dealt and _dealer_has_blackjack(dealer_cards)
	var hole_visible := bool(session.get("dealer_hole_visible", false))
	var peek_available := dealt and not round_complete and not dealer_blackjack_pending and not hole_visible and not barred
	return {
		"phase": "barred" if barred else "settling" if round_complete else "decision" if dealt else "betting",
		"table_barred": barred,
		"barred_reason": str(table.get("barred_reason", "")),
		"player_hands": hands,
		"peek": Peek.view(session),
		"active_hand_index": active_index,
		"blackjack_total": int(total_info.get("total", 0)),
		"blackjack_soft": bool(total_info.get("soft", false)),
		"basic_strategy_advice": _basic_strategy_advice(session, table, run_state),
		"count_hint": _count_hint(run_state, table, session),
		"active_hand_status": _active_hand_status_text(session),
		"round_complete": round_complete,
		"settle_available": round_complete or dealer_blackjack_pending,
		"dealer_blackjack_pending": dealer_blackjack_pending,
		"selected_stake": selected_stake,
		"can_hit": _can_hit(session) and not barred,
		"can_stand": _can_stand(session) and not barred,
		"can_double": _can_double(session, table, selected_stake, run_state) and not barred,
		"can_split": _can_split(session, table, selected_stake, run_state) and not barred,
		"can_surrender": _can_surrender(session, table) and not barred,
		"can_change_side_bets": _can_change_side_bets(session) and not barred,
		"dealer_hole_visible": hole_visible,
		"peek_available": peek_available,
		"patron_hands": _hand_array(session.get("patron_hands", [])),
		"between_hands_recorded_running_count": int(table.get("recorded_running_count", 0)),
		"suspicion_level": run_state.suspicion_level() if run_state != null else 0,
	}


func _hand_timeline(
		session: Dictionary, table: Dictionary, last_result: Dictionary,
		run_state: RunState, environment: Dictionary, presentation_msec: int,
		motion: bool, live_patch: bool) -> Dictionary:
	# A full refresh can replay the last hand. A live patch uses only current events.
	var dealt := _has_dealt_hand(session)
	var replay := {} if live_patch else table
	var deal_id := str(session.get("deal_animation_id", replay.get("last_deal_animation_id", "")))
	var deal_started_msec := int(session.get("deal_started_msec", replay.get("last_deal_started_msec", 0)))
	# The Back Room can be generated before the duel starts. Its stored table
	# may still have ordinary seats, but only these two hands are on the felt.
	var duel := _show_rourke_table(run_state, environment)
	var deal_events := _deal_animation_event_array(session.get("deal_animation_events", replay.get("last_deal_animation_events", [])), duel)
	var replay_patrons := not live_patch and not dealt
	var patron_events := _patron_action_event_array(table.get("last_patron_action_events", []) if replay_patrons else session.get("patron_action_events", []))
	if replay_patrons and patron_events.is_empty() and not last_result.is_empty():
		patron_events = _patron_action_event_array(last_result.get("patron_action_events", []))
	if not live_patch and deal_events.is_empty() and patron_events.is_empty():
		deal_id = ""
		deal_started_msec = 0
	var duration := maxi(_deal_animation_duration_msec(deal_events), _patron_action_animation_duration_msec(patron_events))
	var ordinary := _ordinary_blackjack_presentation(run_state, environment)
	var scale := run_state.drunk_time_scale() if ordinary and motion else 1.0
	# Only a live hand can start ahead of the canvas. Continue resets the clock.
	var deal_clock := maxi(presentation_msec, deal_started_msec) if dealt and not live_patch else presentation_msec
	var deal_active := not deal_id.is_empty() and _blackjack_animation_active(deal_clock, deal_started_msec, duration, scale)
	var previous_hand := (ordinary or duel) and dealt
	var payout_id := "" if previous_hand else str(last_result.get("payout_animation_id", ""))
	var payout_start := 0 if previous_hand else _blackjack_payout_started_msec(last_result, deal_started_msec, duration, scale)
	var payout_active := not payout_id.is_empty() and _blackjack_animation_active(presentation_msec, payout_start, PAYOUT_ANIMATION_DURATION_MSEC, scale)
	var attention_active_id := str(session.get("dealer_lookaway_id", ""))
	var attention_started_msec := int(session.get("dealer_lookaway_started_msec", 0))
	var attention_duration_msec := int(session.get("dealer_lookaway_duration_msec", 0))
	var count_challenge: Dictionary = _copy_dict(session.get("count_challenge", {}))
	var count_active := not count_challenge.is_empty() and not bool(session.get("count_answered", false))
	var dealer_focus_runtime: Dictionary = {
		"base_attention": int(table.get("dealer_catch_base", 10)) + 12,
		"dealer_lookaway_started_msec": attention_started_msec,
		"dealer_lookaway_duration_msec": attention_duration_msec,
		"dealer_turn_from": session.get("dealer_turn_from", {}),
		"patron_cover": session.get("patron_cover", {}),
		"dealer_distraction_id": str(session.get("dealer_distraction_id", "")),
		"dealer_distraction_noise": int(session.get("dealer_distraction_noise", 0)),
		"dealer_distraction_cover": int(session.get("dealer_distraction_cover", 0)),
		"count_active": count_active,
		"count_attention_risk": int(count_challenge.get("dealer_attention_risk", 0)),
		"strategy_attention_boost": int(session.get("strategy_attention_boost", 0)),
	}
	if not live_patch or duel:
		# Keep the hole card on this felt after the final transfer clears the session.
		dealer_focus_runtime["boss_duel_session"] = duel or bool(session.get("boss_duel_session", false))
	var channels := [
		GameModule.surface_animation_channel(DEAL_ANIMATION_CHANNEL, deal_id, duration, deal_started_msec, {
			"active": deal_active,
			"clock_source": "presentation",
			"metadata": {"event_count": deal_events.size()},
		}),
		GameModule.surface_animation_channel(
			ATTENTION_ANIMATION_CHANNEL, attention_active_id, attention_duration_msec,
			attention_started_msec, {"clock_source": "surface"}
		),
		GameModule.surface_animation_channel(
			COUNT_ANIMATION_CHANNEL, str(count_challenge.get("challenge_id", "")),
			0 if count_active else 2600, int(count_challenge.get("started_msec", 0)), {"clock_source": "surface"}
		),
		_payout_channel(payout_id, payout_start, payout_active, ordinary and deal_active),
	]
	var fields := {
		"surface_presentation_time_msec": presentation_msec,
		"money_presentation_animation_channel": DEAL_ANIMATION_CHANNEL,
		"surface_ui_protected_regions": _blackjack_ui_protected_regions(count_challenge),
		"surface_animation_channels": channels,
		"dealer_focus_runtime": dealer_focus_runtime,
		"patron_action_events": patron_events,
		"deal_animation_id": deal_id,
		"deal_started_msec": deal_started_msec,
		"deal_animation_events": deal_events,
		"deal_animation_duration_msec": duration,
		"payout_animation_id": payout_id,
		"payout_started_msec": payout_start,
		"count_challenge": count_challenge,
		"count_answered": bool(session.get("count_answered", false)),
		"count_correct": bool(session.get("count_correct", false)),
		"count_delta": int(session.get("count_delta", 0)),
		"count_hand_delta": int(session.get("count_delta", 0)),
		"count_declared_delta": int(session.get("count_declared_delta", 0)),
		"count_perfect": bool(session.get("count_perfect", false)),
	}
	return {"deal_active": deal_active, "payout_active": payout_active, "fields": fields}


func _payout_channel(payout_id: String, start: int, active: bool, after_deal: bool) -> Dictionary:
	var scheduled := after_deal and not payout_id.is_empty() and start > 0
	return GameModule.surface_animation_channel(
		PAYOUT_ANIMATION_CHANNEL, payout_id, PAYOUT_ANIMATION_DURATION_MSEC if not payout_id.is_empty() else 0, start,
		{"active": active or scheduled, "clock_source": "presentation", "metadata": {"scheduled": scheduled}}
	)


func _ritual_refresh_channel(deal_active: bool, payout_active: bool) -> String:
	if deal_active:
		return DEAL_ANIMATION_CHANNEL
	return PAYOUT_ANIMATION_CHANNEL if payout_active else ""


func _blackjack_ritual_projection(run_state: RunState, environment: Dictionary, table: Dictionary, session: Dictionary, spec: Dictionary, deal_animation_active: bool, payout_animation_active: bool) -> Dictionary:
	var dealt := _has_dealt_hand(session)
	var phase_id := "wagering"
	if deal_animation_active:
		phase_id = "initial_deal"
	elif bool(spec.settle_available):
		phase_id = "dealer_procedure"
	elif dealt:
		phase_id = "player_turn"
	elif payout_animation_active:
		phase_id = "settlement"
	var available_funds := maxi(0, run_state.wager_balance_for_game(get_id(), environment)) if run_state != null else 0
	var selected_stake := maxi(0, int(spec.get("selected_stake", 0)))
	var pending_items: Array = []
	if phase_id == "wagering" and selected_stake > 0:
		pending_items.append(_blackjack_commitment_item("wager.main", "wager.player", selected_stake, "Main wager", "selected_chip", int(session.get("wager_edit_ordinal", 0)), true, ""))
		var side_stakes := _copy_dict(spec.get("side_bet_stakes", {}))
		for side_id in _string_array(spec.get("side_bets_active", [])):
			var side_amount := maxi(0, int(side_stakes.get(side_id, 0)))
			if side_amount > 0:
				pending_items.append(_blackjack_commitment_item("wager.side.%s" % side_id, "wager.side.%s" % side_id, side_amount, str(side_id).replace("_", " ").capitalize(), "selected_side_wager", int(session.get("wager_edit_ordinal", 0)), true, ""))
	var working_items: Array = []
	if dealt:
		var hands: Array = spec.player_hands
		for hand_index in range(hands.size()):
			var hand: Dictionary = hands[hand_index]
			var hand_amount := selected_stake * maxi(1, int(hand.get("wager_multiplier", 1)))
			working_items.append(_blackjack_commitment_item("hand.%d" % hand_index, "player_hand.%d" % hand_index, hand_amount, "Hand %d" % (hand_index + 1), "accepted_main_wager", hand_index, false, "Decision locked to this hand"))
		for side_id in _string_array(session.get("blackjack_side_bets", [])):
			var side_definition := _side_bet_definition(side_id)
			var side_amount := _side_bet_stake(selected_stake, side_definition, run_state)
			working_items.append(_blackjack_commitment_item("wager.side.%s" % side_id, "wager.side.%s" % side_id, side_amount, str(side_definition.get("label", side_id)), "accepted_side_wager", 0, false, "Resolves with this hand"))
	var last_result: Dictionary = spec.last_result
	var item_resolutions := _blackjack_item_resolutions(last_result)
	var settlement_totals := _blackjack_settlement_totals(item_resolutions, last_result)
	var heat := run_state.suspicion_level_for_environment_id(str(environment.get("id", ""))) if run_state != null else 0
	var energy_tier := "hot" if heat >= 70 else "watched" if heat >= 40 else "engaged" if dealt or payout_animation_active else "quiet"
	var dealer_behavior := "paying" if phase_id == "settlement" else "drawing" if phase_id == "dealer_procedure" else "dealing" if phase_id == "initial_deal" else "watching" if heat >= 40 else "idle"
	var actors: Array = [{
		"id": "dealer.primary",
		"role": "dealer",
		"pose": dealer_behavior,
		"behavior": dealer_behavior,
		"anchor": "station.dealer",
		"visible": true,
		"authority": "game_rules",
	}]
	var patrons := _dictionary_array(spec.get("patrons", []))
	for patron_index in range(patrons.size()):
		var patron: Dictionary = patrons[patron_index]
		actors.append({
			"id": "neighbour.%d" % patron_index,
			"role": "neighbour",
			"pose": "leaning" if energy_tier in ["watched", "hot"] else "seated",
			"behavior": "playing" if dealt else "watching" if heat >= 40 else "idle",
			"anchor": "seat.%d" % patron_index,
			"visible": true,
			"authority": "none",
			"source_patron_id": str(patron.get("id", "seat_%d" % patron_index)),
		})
	actors.append({
		"id": "pit.primary",
		"role": "pit",
		"pose": "close" if energy_tier == "hot" else "rail" if energy_tier == "watched" else "absent",
		"behavior": "intervening" if energy_tier == "hot" else "watching" if energy_tier == "watched" else "idle",
		"anchor": "pit.rail",
		"visible": energy_tier in ["watched", "hot"],
		"authority": "heat_projection",
	})
	var shoe_remaining := maxi(0, int(spec.get("shoe_remaining", 0)))
	var cut_remaining := maxi(0, int(spec.get("cut_card_remaining", 0)))
	var shoe_state := "cut_due" if shoe_remaining <= cut_remaining else "dealing" if phase_id in ["initial_deal", "dealer_procedure"] else "ready"
	var at_risk_total := _blackjack_commitment_total(working_items)
	if dealt:
		at_risk_total = maxi(at_risk_total, _session_debited_wager(session))
	return {
		"contract": BLACKJACK_RITUAL_CONTRACT,
		"ritual_id": BLACKJACK_RITUAL_ID,
		"phase_id": phase_id,
		"boundary_id": _blackjack_ritual_boundary_id(phase_id, session, last_result),
		"pending_items": pending_items,
		"working_items": working_items,
		"item_resolutions": item_resolutions,
		"readable_totals": {
			"available_funds": available_funds,
			"pending_total": _blackjack_commitment_total(pending_items),
			"at_risk_total": at_risk_total,
			"returned_stake": int(settlement_totals.get("returned_stake", 0)),
			"payout": int(settlement_totals.get("payout", 0)),
			"net_change": int(last_result.get("round_net_delta", last_result.get("bankroll_delta", 0))),
		},
		"actors": actors,
		"scene_objects": [
			{"id": "shoe.primary", "visual": shoe_state, "functional": "locked" if phase_id == "settlement" else "enabled", "visible": true, "enabled": phase_id != "settlement"},
			{"id": "discard_rack.primary", "visual": "empty" if shoe_remaining >= int(table.get("deck_count", 1)) * CardShoeScript.CARDS_PER_DECK else "full" if shoe_remaining <= cut_remaining else "used", "functional": "passive", "visible": true, "enabled": false},
			{"id": "wager.player", "visual": "settled" if phase_id == "settlement" else "at_risk" if dealt else "placed", "functional": "locked" if dealt else "editable", "visible": true, "enabled": not dealt},
			{"id": "dealer.hole_card", "visual": "revealed" if bool(session.get("dealer_hole_visible", false)) else "concealed", "functional": "read_only", "visible": dealt, "enabled": false},
			{"id": "rail.open_space", "visual": "narrow" if energy_tier == "hot" else "guarded" if energy_tier == "watched" else "open", "functional": "blocked" if energy_tier == "hot" else "enabled", "visible": true, "enabled": energy_tier != "hot"},
		],
		"energy_tier": energy_tier,
		"heat": heat,
		"action_states": _blackjack_ritual_action_states(spec, phase_id),
		"gesture_actions": BLACKJACK_GESTURE_ACTIONS.duplicate(),
	}


func _blackjack_commitment_item(item_id: String, target_id: String, amount: int, label: String, source: String, edit_ordinal: int, eligible: bool, disabled_reason: String) -> Dictionary:
	var safe_amount := maxi(0, amount)
	return {
		"item_id": item_id,
		"target_id": target_id,
		"denomination": safe_amount,
		"amount": safe_amount,
		"source": source,
		"edit_ordinal": maxi(0, edit_ordinal),
		"eligibility": eligible,
		"disabled_reason": disabled_reason,
		"label": label,
		"editable": eligible,
	}


func _blackjack_commitment_total(items: Array) -> int:
	var total := 0
	for item_value in items:
		if typeof(item_value) == TYPE_DICTIONARY:
			total += maxi(0, int((item_value as Dictionary).get("amount", 0)))
	return total


func _blackjack_item_resolutions(last_result: Dictionary) -> Array:
	var resolutions: Array = []
	var hand_results := _dictionary_array(last_result.get("hand_results", []))
	for hand_index in range(hand_results.size()):
		var hand: Dictionary = hand_results[hand_index]
		var wager := maxi(0, int(hand.get("wager", 0)))
		var delta := int(hand.get("bankroll_delta", 0))
		var outcome := str(hand.get("outcome", "push"))
		var returned_stake := _blackjack_returned_stake(wager, delta, outcome)
		resolutions.append({
			"item_id": "hand.%d" % hand_index,
			"authoritative_result_id": _blackjack_authoritative_result_id(last_result, "hand.%d" % hand_index),
			"stake_disposition": _blackjack_stake_disposition(outcome),
			"outcome": outcome,
			"stake": wager,
			"returned_stake": returned_stake,
			"payout": maxi(0, delta),
			"net_change": delta,
			"public_explanation": _blackjack_resolution_reason(outcome),
			"reason": _blackjack_resolution_reason(outcome),
		})
	for side_value in _dictionary_array(last_result.get("side_bet_results", [])):
		var side: Dictionary = side_value
		var wager := maxi(0, int(side.get("stake", 0)))
		var delta := int(side.get("bankroll_delta", 0))
		var won := bool(side.get("won", false))
		resolutions.append({
			"item_id": "wager.side.%s" % str(side.get("id", "unknown")),
			"authoritative_result_id": _blackjack_authoritative_result_id(last_result, "wager.side.%s" % str(side.get("id", "unknown"))),
			"stake_disposition": "returned_with_profit" if won else "collected",
			"outcome": "win" if won else "lose",
			"stake": wager,
			"returned_stake": wager if won else 0,
			"payout": maxi(0, delta),
			"net_change": delta,
			"public_explanation": str(side.get("detail", "Side wager settled")),
			"reason": str(side.get("detail", "Side wager settled")),
		})
	return resolutions


func _blackjack_authoritative_result_id(last_result: Dictionary, item_id: String) -> String:
	var stored_result_id := _blackjack_ritual_safe_id(str(last_result.get("payout_animation_id", last_result.get("result_id", ""))))
	if not stored_result_id.is_empty() and stored_result_id != "blackjack":
		return "%s:%s" % [stored_result_id, item_id]
	var result_ordinal := maxi(0, int(last_result.get("resolved_at_msec", last_result.get("timestamp_msec", 0))))
	return "blackjack.result.%d:%s" % [result_ordinal, item_id]


func _blackjack_stake_disposition(outcome: String) -> String:
	if outcome == "surrender":
		return "partially_returned"
	if outcome == "push":
		return "returned"
	if outcome in ["blackjack", "dealer_bust", "win"]:
		return "returned_with_profit"
	return "collected"


func _blackjack_returned_stake(wager: int, delta: int, outcome: String) -> int:
	if outcome == "surrender":
		return maxi(0, wager + delta)
	if outcome in ["push", "blackjack", "dealer_bust", "win"]:
		return wager
	return 0


func _blackjack_resolution_reason(outcome: String) -> String:
	match outcome:
		"blackjack": return "Natural blackjack pays 3:2."
		"dealer_blackjack": return "Dealer natural takes the wager."
		"dealer_bust": return "Dealer bust returns stake and pays even money."
		"win": return "Player total beats dealer; stake returns with even-money payout."
		"lose": return "Dealer total beats player; wager is collected."
		"bust": return "Player bust; wager is collected before dealer draw."
		"surrender": return "Late surrender returns the unlost half of the stake."
		_: return "Equal totals push and return the stake."


func _blackjack_settlement_totals(resolutions: Array, last_result: Dictionary) -> Dictionary:
	var returned_stake := 0
	var payout := 0
	for resolution_value in resolutions:
		if typeof(resolution_value) != TYPE_DICTIONARY:
			continue
		var resolution: Dictionary = resolution_value
		returned_stake += maxi(0, int(resolution.get("returned_stake", 0)))
		payout += maxi(0, int(resolution.get("payout", 0)))
	return {
		"returned_stake": returned_stake,
		"payout": payout,
		"settlement_return_delta": int(last_result.get("bankroll_delta", 0)),
	}


func _blackjack_ritual_boundary_id(phase_id: String, session: Dictionary, last_result: Dictionary) -> String:
	var ordinal := int(session.get("cards_consumed", 0)) + int(session.get("active_hand_index", 0))
	if phase_id == "settlement":
		ordinal = int(last_result.get("resolved_at_msec", last_result.get("timestamp_msec", ordinal)))
	return "blackjack:%s:%d" % [phase_id, maxi(0, ordinal)]


func _blackjack_ritual_action_states(spec: Dictionary, phase_id: String) -> Dictionary:
	return {
		"blackjack_deal": _blackjack_ritual_action_state(bool(spec.get("can_deal", false)) and phase_id == "wagering", "Deal is available only after legal chips are staged."),
		BLACKJACK_SETTLE_ACTION: _blackjack_ritual_action_state(bool(spec.get("settle_available", false)), "Settle is available only after the hand is complete."),
		"blackjack_hit": _blackjack_ritual_action_state(bool(spec.get("can_hit", false)) and phase_id == "player_turn", "Hit is available only on the active unfinished hand."),
		"blackjack_stand": _blackjack_ritual_action_state(bool(spec.get("can_stand", false)) and phase_id == "player_turn", "Stand is available only on the active unfinished hand."),
		"blackjack_double": _blackjack_ritual_action_state(bool(spec.get("can_double", false)) and phase_id == "player_turn", "Double requires an eligible two-card hand and enough funds."),
		"blackjack_split": _blackjack_ritual_action_state(bool(spec.get("can_split", false)) and phase_id == "player_turn", "Split requires an eligible pair, hand capacity, and enough funds."),
		"blackjack_surrender": _blackjack_ritual_action_state(bool(spec.get("can_surrender", false)) and phase_id == "player_turn", "Late surrender is unavailable on this hand or table."),
	}


func _blackjack_ritual_action_state(enabled: bool, disabled_reason: String) -> Dictionary:
	return {"enabled": enabled, "disabled_reason": "" if enabled else disabled_reason}


func _rourke_duel_surface_state(spec: Dictionary, run_state: RunState, environment: Dictionary, session: Dictionary, table: Dictionary, deal_animation_active: bool, payout_animation_active: bool) -> Dictionary:
	spec["boss_questioning"] = run_state != null and run_state.has_active_back_room_showdown() \
		and run_state.narrative_flags.get("grand_casino_showdown_step") == RunState.GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION
	spec["surface_extends_to_stage"] = spec.boss_questioning
	if not _show_rourke_table(run_state, environment):
		return spec
	spec["surface_extends_to_stage"] = true
	spec["surface_back_rect"] = _blackjack_ui_rect(783, 13, 86, 34)
	var duel := run_state.grand_casino_duel_status()
	var terms := run_state.grand_casino_duel_terms()
	var edge := run_state.grand_casino_duel_current_edge()
	var callouts: Array = []
	for edge_value in _dictionary_array(terms.get("edge_catalog", [])):
		var edge_entry: Dictionary = edge_value
		var edge_id := str(edge_entry.get("id", ""))
		var tell := _draw_dict_view(ROURKE_TELLS.get(edge_id, {}))
		callouts.append({"id": edge_id, "label": str(tell.get("label", edge_entry.get("label", "Challenge Rourke")))})
	var ante := maxi(1, int(duel.get("ante", 20)))
	spec["boss_variant"] = ROURKE_DUEL_VARIANT
	spec["boss_duel_active"] = true
	var practice_over: bool = duel.get("status") == "complete" and run_state.is_rourke_practice()
	spec["boss_practice_over"] = practice_over
	if duel.get("status") == "complete":
		spec["can_deal"] = practice_over
	spec["dealer_name"] = "Rourke"
	spec["boss_character"] = library.character("rourke_pit_boss").get("model", {}) if library != null else {}
	spec["boss_player_stack"] = maxi(0, int(duel.get("player_stack", 0)))
	spec["boss_rourke_stack"] = maxi(0, int(duel.get("rourke_stack", 0)))
	spec["boss_hand_number"] = mini(int(duel.get("hand_index", 0)) + 1, int(duel.get("hand_limit", 5)))
	spec["boss_hand_limit"] = int(duel.get("hand_limit", 5))
	spec["boss_bark"] = str(duel.get("last_bark", "Rourke waits for the cut."))
	var window_open := not practice_over and _rourke_challenge_window(session)
	var tell_id := _rourke_visible_tell_id(run_state, environment, session, edge)
	var visible_tell := _draw_dict_view(ROURKE_TELLS.get(tell_id, {}))
	spec["boss_tell"] = str(visible_tell.get("caption", edge.get("tell", "") if not tell_id.is_empty() else ""))
	spec["boss_tell_id"] = tell_id
	spec["boss_callouts"] = callouts
	spec["boss_callout_used"] = bool(edge.get("called", false))
	spec["boss_can_challenge"] = window_open and not bool(spec["boss_callout_used"])
	spec["boss_call_result"] = "" if not bool(spec["boss_callout_used"]) else _rourke_call_feedback(edge)
	spec["boss_evidence"] = _rourke_evidence(session, str(edge.id)) if window_open and edge.get("correct_call", false) else []
	if edge.get("called", false) and not edge.get("correct_call", false) and rourke_miss_started_msec > 0:
		spec["boss_miss_started_msec"] = rourke_miss_started_msec
		spec["boss_miss_cost"] = absi(int(edge.get("stack_swing", 0)))
		# An accusation can empty the stack before a hand settles.
		spec.surface_animation_channels.append(GameModule.surface_animation_channel(
			"rourke_penalty", "miss:%d" % rourke_miss_started_msec, PAYOUT_ANIMATION_DURATION_MSEC,
			rourke_miss_started_msec, {"clock_source": "surface"}))
	spec["boss_table_detail"] = str(session.get("boss_table_detail", ""))
	spec["boss_margin"] = int(spec["boss_player_stack"]) - int(spec["boss_rourke_stack"])
	var player_hand := _active_hand(session)
	var wager := ante * maxi(1, int(player_hand.get("wager_multiplier", 1)))
	var player_stack := int(spec["boss_player_stack"])
	var rourke_stack := int(spec["boss_rourke_stack"])
	spec["boss_at_stake"] = wager if _has_dealt_hand(session) else 0
	spec["boss_double_stake"] = ante * 2
	spec["boss_ante"] = ante
	spec["boss_bet_payouts"] = {
		"win": mini(wager, rourke_stack),
		"loss": mini(wager, player_stack),
		"blackjack": mini(_blackjack_natural_profit(ante), rourke_stack),
	}
	spec["boss_finish_bands"] = _copy_dict(terms.get("margin_thresholds", {}))
	spec["boss_search_penalties"] = _copy_dict(terms.get("handicaps", {}))
	spec["boss_player_bonus"] = int(terms.get("player_bonus", terms.get("timing_bonus", 0)))
	spec["boss_rourke_bonus"] = int(terms.get("rourke_bonus", 0))
	spec["boss_challenge_rules"] = _copy_dict(terms.get("rules", {}))
	spec["wager_currency"] = "chips"
	spec["boss_primary_action"] = BLACKJACK_SETTLE_ACTION if bool(spec.get("settle_available", false)) else "blackjack_deal" if bool(spec.get("can_deal", false)) else "blackjack_stand"
	spec["selected_stake"] = ante
	spec["main_wager_cost"] = ante
	spec["total_wager_cost"] = ante
	spec["surface_stake_controls_required"] = false
	spec["surface_ui_preference_keys"] = []
	spec["side_bets_available"] = []
	spec["side_bets_active"] = []
	spec["distractions"] = []
	spec["patrons"] = []
	spec["can_split"] = false
	spec["can_surrender"] = false
	spec["can_double"] = _can_double(session, table, ante, run_state)
	spec["table_rules_text"] = "Up to %d hands. Tap either stack for the finish bands." % int(spec["boss_hand_limit"])
	var notice := str(session.get("table_notice", ""))
	# Older saved hands can still have a spoken line in the message slot.
	spec["table_notice"] = "" if terms.get("barks", {}).values().has(notice) else notice
	if practice_over:
		spec["table_notice"] = _practice_result(duel)
		spec["table_round_timer"] = {}
		spec["settle_available"] = false
		spec["boss_primary_action"] = "blackjack_deal"
		spec["boss_call_result"] = ""
	spec["surface_ui_protected_regions"] = _rourke_duel_ui_protected_regions()
	var blackjack_projection := _blackjack_ritual_projection(run_state, environment, table, session, spec, deal_animation_active, payout_animation_active)
	var duel_fingerprint: String = ShowdownDuelProjectionScript.public_duel_fingerprint(duel)
	var hands := _dictionary_array(duel.get("hands", []))
	var duel_authority := {
		"duel_id": "grand_casino_showdown",
		"route_id": "pit_boss_showdown",
		"attempt": maxi(0, int(duel.get("attempt", 0))),
		"result_serial": hands.size(),
		"authoritative_result_ref": "duel:%d:hand:%d:%s" % [maxi(0, int(duel.get("attempt", 0))), hands.size(), str(duel.get("status", "active"))],
		"duel_content_fingerprint": duel_fingerprint,
		"current_edge": edge,
	}
	var showdown_projection: Dictionary = ShowdownDuelProjectionScript.sealed_product_projection(
		duel,
		str(blackjack_projection.get("phase_id", "")),
		duel_authority
	)
	if ShowdownDuelProjectionScript.verify_product_projection(showdown_projection, duel, str(blackjack_projection.get("phase_id", "")), duel_authority):
		spec["showdown_duel_projection"] = showdown_projection
		spec["boss_crew"] = _duel_door_crew(showdown_projection, spec.get("crew_play_status", []))
		spec["ritual_actors"] = [showdown_projection.get("rourke_actor", {})]
		spec["ritual_scene_objects"] = _showdown_duel_scene_objects(showdown_projection)
	return spec


func _practice_result(duel: Dictionary) -> String:
	return "Practice over · %s. Deal to play again." % str(duel.outcome).capitalize()


func _rourke_evidence(session: Dictionary, edge_id: String) -> Array:
	# A successful challenge restores the shoe. Include any straight draws already
	# taken so a later hit cannot change which cards Rourke had planted.
	var restored := _card_array(_active_hand(session).get("cards", [])).slice(2)
	restored.append_array(_draw_array_view(session.get("shoe", [])))
	if restored.is_empty():
		return []
	var evidence := [restored[_rourke_shoe_card_index(restored, true)]]
	if edge_id == "deck_stack":
		evidence.append(restored[_rourke_shoe_card_index(restored, false)])
	return evidence


func _duel_door_crew(projection: Dictionary, plays: Array) -> Array:
	var actors := _dictionary_array(projection.get("public_crew_actors", []))
	# Some projections omit the rail. Only show helpers publicly active at this table.
	if actors.is_empty():
		for play in plays:
			for member_id in _string_array(play.get("member_ids", [])):
				actors.append({"member_id": member_id})
	for actor in actors:
		var member_id := str(actor.get("member_id", ""))
		actor["model"] = library.character(member_id).get("model", {}) if library != null else {}
	return actors


func _rourke_visible_tell_id(run_state: RunState, environment: Dictionary, session: Dictionary, edge: Dictionary = {}) -> String:
	if not _rourke_challenge_window(session) or not _is_rourke_duel(run_state, environment):
		return ""
	if edge.is_empty():
		edge = run_state.grand_casino_duel_current_edge()
	if not bool(edge.get("active", false)) or bool(edge.get("stripped", false)):
		return ""
	return str(edge.get("id", ""))


func _rourke_challenge_window(session: Dictionary) -> bool:
	return _has_dealt_hand(session) and not bool(session.get("settlement_pending", false))


func _rourke_call_feedback(edge: Dictionary) -> String:
	if not edge.has("stack_swing"):
		return "Challenge used."
	var swing := int(edge["stack_swing"])
	return "Edge stopped · %+d chips" % swing if bool(edge.get("correct_call", false)) else "Missed challenge · %+d chips" % swing


func _surface_table_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var stored := _peek_table_state(environment)
	if stored.is_empty() \
			or str(stored.get("schema", "")) != "blackjack_table_state" \
			or int(stored.get("version", 0)) < 2 \
			or (run_state != null and run_state.is_tutorial_run()):
		return _table_state_preview(run_state, environment)
	if run_state != null and not _show_rourke_table(run_state, environment):
		var assignment := run_state.grand_casino_staff_member_for_game_preview(get_id(), environment)
		var assignment_id := str(assignment.get("id", "")).strip_edges()
		if not assignment_id.is_empty() and (
				str(stored.get("staff_assignment_id", "")) != assignment_id
				or int(stored.get("staff_assignment_day", 0)) != maxi(1, int(assignment.get("day", run_state.game_day())))
		):
			return _table_state_preview(run_state, environment)
	return stored


func table_approach_talk_snapshot(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var table := _surface_table_state(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	return {
		"patrons": GameModule.patrons_with_talk_focus(_patrons_for_surface(table, session), ui_state.get("focused_talk_speaker", {})),
		"hands_played": int(table.get("hands_played", 0)),
	}


func _showdown_duel_scene_objects(projection: Dictionary) -> Array:
	var room := _copy_dict(projection.get("room_state", {}))
	if room.is_empty(): return []
	return [
		{"id":"showdown.table","visual":str(room.get("table_state", "active")),"functional":"locked","visible":true,"enabled":false},
		{"id":"showdown.rail","visual":str(room.get("rail_state", "open")),"functional":"projection","visible":true,"enabled":false},
		{"id":"showdown.exit","visual":str(room.get("exit_state", "blocked")),"functional":"locked","visible":true,"enabled":false},
	]


func _rourke_duel_ui_protected_regions() -> Array:
	return [
		_blackjack_ui_rect(18, 10, 860, 78),
		_blackjack_ui_rect(18, BJ_CONSOLE_Y + 4.0, 860, BJ_CONSOLE_H - 8.0),
		_blackjack_ui_rect(18, 382, 560, 42),
	]


func wager_activity_incomplete(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> bool:
	var table := _table_state_preview(run_state, environment)
	return _has_dealt_hand(_normalized_session(run_state, environment, ui_state, table))


func _blackjack_ui_protected_regions(count_challenge: Dictionary) -> Array:
	var regions := [
		_blackjack_ui_rect(12, 7, 263, 48),
		_blackjack_ui_rect(625, 7, 263, 48),
		_blackjack_ui_rect(10, 348, 880, 74),
		_blackjack_ui_rect(686, 236, 199, 75),
		_blackjack_ui_rect(12, 258, 205, 52),
	]
	if not count_challenge.is_empty():
		regions.append(_blackjack_ui_rect(661, 61, 145, 28))
	return regions


func _blackjack_ui_rect(x: float, y: float, width: float, height: float, hover_action: String = "", hover_index: int = -1) -> Dictionary:
	var rect := {
		"x": x,
		"y": y,
		"w": width,
		"h": height,
	}
	if not hover_action.is_empty():
		rect["action"] = hover_action
		if hover_index >= 0:
			rect["index"] = hover_index
	return rect


func draw_surface(surface, surface_state: Dictionary, _render_context: Dictionary = {}) -> bool:
	if str(surface_state.get("surface_renderer", "")) != "blackjack":
		return false
	if surface.surface_animation_active(DEAL_ANIMATION_CHANNEL):
		_prepare_draw_deal_events_cache(surface_state)
	surface.surface_begin_design_space(surface.surface_board_size())
	# A summons can arrive while another blackjack table is still on screen.
	if surface_state.get("boss_questioning", false):
		surface.surface_still("duel room", _draw_duel_room.bind(surface, surface_state, 0.0, "", 0.0))
		return true
	var focus := _dealer_focus_for_surface_state(surface, surface_state)
	drawn_focus = focus
	var unwatched := bool(focus.get("peek_window_open", false))
	if bool(surface_state.get("boss_duel_active", false)):
		var door := _door_hand_amount(surface, surface_state)
		var closing := surface_state.has("boss_outcome_started_msec")
		var selected := str(surface_state.get("showdown_duel_projection", {}).get("selected_ending", ""))
		var practice_over := bool(surface_state.get("boss_practice_over", false))
		var ending := selected if closing or practice_over else ""
		var progress := _rourke_outcome_progress(surface, surface_state) if closing else 0.0
		if practice_over:
			var elapsed := float(surface.surface_presentation_time_msec()) - float(surface_state.get("payout_started_msec", 0))
			progress = 1.0 if surface.reduce_motion else clampf(minf(elapsed, _rourke_miss_elapsed(surface, surface_state)) / 2000.0, 0.0, 1.0)
		surface.surface_still("duel room", _draw_duel_room.bind(surface, surface_state, door, ending, progress), [door, ending, progress])
		surface.surface_still("dealer", _draw_dealer_station.bind(surface, surface_state, ending, progress), [unwatched, ending, progress])
		surface.surface_still("player", _draw_player_station.bind(surface, surface_state))
		surface.surface_still("duel hud", _draw_rourke_duel_hud.bind(surface, surface_state))
		surface.surface_still("voice", DuelTable.voice.bind(surface, str(BackRoom.OUTRO.get(ending, surface_state.get("boss_bark", "")))), ending)
		if closing or practice_over:
			_draw_rourke_outcome(surface, ending, progress)
		if closing:
			DuelTable.finish(surface, ending, int(surface_state.boss_margin))
			return true
		surface.surface_still("notice", _draw_blackjack_table_notice.bind(surface, surface_state))
		_draw_blackjack_round_timer(surface, surface_state)
		if door > 0.0:
			BackRoom.door_card(surface, door)
		_draw_challenge_result(surface, surface_state)
		if selected.is_empty() or practice_over:
			surface.surface_still("actions", _draw_rourke_duel_actions.bind(surface, surface_state, focus), unwatched)
			_draw_basic_strategy_advice(surface, surface_state)
	else:
		surface.surface_still("room", Salon.room.bind(surface))
		surface.surface_still("ritual", _draw_blackjack_ritual_layer.bind(surface, surface_state))
		var show := _shuffle_show(surface, surface_state)
		drawn_swept = not show.is_empty()
		_draw_table_patrons(surface, surface_state)
		surface.surface_still("dealer", _draw_dealer_station.bind(surface, surface_state), [unwatched, drawn_swept])
		surface.surface_still("hands", _draw_salon_hands.bind(surface, surface_state), drawn_swept)
		if drawn_swept and not surface.reduce_motion:
			surface.live(_draw_shuffle.bind(surface, surface_state, show))
		if surface_state.has("chip_view") and not surface_state.get("wager_blocked", false):
			var fx: Dictionary = surface_state.chip_view.get("fx", {})
			var lit := DealerSight.on_wager(focus.get("spotlight", {}))
			surface.surface_still("bet stack", _draw_bet_stack.bind(surface, surface_state, lit), [lit, ChipSwap.age(surface, fx)])
		var snitch := int(focus.get("snitch_pressure", surface_state.get("snitch_pressure", 0)))
		var ambient := _ambient_table_event_for_surface(surface, surface_state)
		surface.surface_still("header", _draw_salon_header.bind(surface, surface_state, snitch, ambient), [snitch, ambient])
		surface.surface_still("notice", _draw_blackjack_table_notice.bind(surface, surface_state))
		surface.surface_still("chips", _draw_chip_rack.bind(surface, surface_state))
		surface.surface_still("count board", _draw_count_board.bind(surface, surface_state))
		surface.surface_still("side bets", _draw_side_bet_felt.bind(surface, surface_state))
		surface.surface_still("actions", _draw_table_actions.bind(surface, surface_state, focus), unwatched)
	_draw_deal_animation(surface, surface_state)
	_draw_chip_payout_animation(surface, surface_state)
	var verdict: Dictionary = surface_state.get("chip_verdict", {})
	if not verdict.is_empty():
		GazeSight.stamp(surface, verdict, Salon.WAGER - Vector2(0, 66), int(surface.surface_simulation_time_msec()) - int(verdict.at), 26)
	_draw_count_challenge(surface, surface_state)
	surface.surface_still("crew plays", _draw_crew_play_status.bind(surface, surface_state))
	if bool(surface_state.get("boss_duel_active", false)):
		surface.surface_still("duel detail", _draw_rourke_table_detail.bind(surface, surface_state))
	else:
		surface.surface_still("side bet rules", _draw_side_bet_rule_overlay.bind(surface, surface_state))
		_draw_carried_chip(surface, surface_state)
	return true


func _draw_carried_chip(surface, state: Dictionary) -> void:
	if surface.captured_surface_action != BLACKJACK_WAGER_PLACE_GESTURE:
		return
	var chips: Array = state.get("chip_denominations", [])
	var index := int(surface.captured_surface_index)
	if index < 0 or index >= chips.size():
		return
	var pointer: Vector2 = surface.captured_surface_board_position
	var over_bet := Rect2(414, 276, 76, 62).has_point(pointer)
	if over_bet:
		Salon.wager(surface, true)
	var value := int(chips[index])
	surface.draw_circle(pointer + Vector2(3, 6), 16, Salon.SHADOW)
	Salon.chip(surface, pointer - Vector2(0, 8), value, 15, _chip_color(value), over_bet)


func _draw_blackjack_ritual_layer(surface, surface_state: Dictionary) -> void:
	var projection := _draw_dict_view(surface_state.get("ritual_projection", {}))
	if projection.is_empty():
		return
	var phase_id := str(projection.get("phase_id", "wagering"))
	var energy_tier := str(projection.get("energy_tier", "quiet"))
	var accent := Salon.ROSE if energy_tier == "hot" else Salon.GOLD
	var pit_actor: Dictionary = {}
	for actor_value in _draw_array_view(projection.get("actors", [])):
		var actor: Dictionary = actor_value
		if str(actor.get("id", "")) == "pit.primary":
			pit_actor = actor
			break
	if bool(pit_actor.get("visible", false)):
		surface.live(_draw_pit_boss.bind(surface, accent))
	if surface.surface_animation_active(DEAL_ANIMATION_CHANNEL):
		return
	if phase_id == "wagering" and surface_state.get("can_deal", false) and not surface.surface_action_is_blocked("blackjack_deal"):
		surface.surface_add_hold_hit(Rect2(686, 92, 92, 92), BLACKJACK_CUT_GESTURE, 0)
	elif phase_id == "player_turn":
		if surface_state.get("can_hit", false):
			surface.surface_add_hold_hit(Rect2(318, 214, 270, 58), BLACKJACK_TAP_GESTURE, 0)
		if surface_state.get("can_stand", false):
			surface.surface_add_drag_hit(Rect2(318, 274, 270, 34), BLACKJACK_WAVE_GESTURE, 0)


func _draw_pit_boss(surface, accent: Color) -> void:
	var pit_clock := TableVisualsScript._surface_clock(surface) + 1.7
	var pit_motion := _blackjack_between_hand_character_motion(pit_clock, 0.64)
	var pit_pos := Vector2(535, 109)
	var pit_style := {
		"name": "PIT", "role": "pit_boss",
		"skin": Color("#c49371"),
		"hair": Color("#171022"),
		"jacket": Color("#261827"),
		"accent": accent,
		"pose": ["wrist_check", "arms_folded", "lookaround"][int(pit_motion.get("gesture_index", 0))],
		"eye_offset": -2.0,
		"body_bob": float(pit_motion.get("body_bob", 0.0)),
		"head_x": float(pit_motion.get("head_x", 0.0)),
		"head_y": float(pit_motion.get("head_y", 0.0)),
		"gesture_amount": float(pit_motion.get("gesture_amount", 0.0)),
		"gesture_side": int(pit_motion.get("gesture_side", 0)),
	}
	TableVisualsScript._draw_table_character(surface, pit_style, pit_pos, 0.70, pit_clock)


func _prepare_draw_deal_events_cache(surface_state: Dictionary) -> void:
	var deal_active_id := str(surface_state.get("deal_animation_id", ""))
	if deal_active_id.is_empty():
		draw_deal_events_cache_id = ""
		draw_deal_events_cache = []
		return
	if draw_deal_events_cache_id == deal_active_id:
		return
	draw_deal_events_cache_id = deal_active_id
	draw_deal_events_cache = _deal_animation_event_array(surface_state.get("deal_animation_events", []))


func surface_uses_auto_tick() -> bool:
	return true


func surface_needs_auto_tick(ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> bool:
	var table: Dictionary = _peek_table_state(environment)
	if table.is_empty():
		return false
	return _blackjack_auto_tick_predicate(ui_state, run_state, environment, table, _surface_time_for_count(ui_state), bool(ui_state.get("reduce_motion", false)))


func _blackjack_host_needs_auto_tick(surface_time_msec: int, run_state: RunState, environment: Dictionary, reduce_motion: bool = false, presentation_msec: int = -1) -> bool:
	var table: Dictionary = _peek_table_state(environment)
	if table.is_empty():
		return false
	var ledger_value: Variant = table.get(BLACKJACK_HOST_LEDGER_KEY, null)
	if typeof(ledger_value) != TYPE_DICTIONARY:
		# A restored timer may lack its original session.
		if table.has(BLACKJACK_HOST_LEDGER_KEY):
			return false
		var last_result: Variant = table.get("last_result", null)
		if typeof(last_result) != TYPE_DICTIONARY or (last_result as Dictionary).is_empty():
			return false
		var timer := GameModule.table_round_timer_status_peek(table, surface_time_msec, "Next hand")
		return bool(timer.get("active", false)) and _blackjack_auto_tick_predicate({}, run_state, environment, table, surface_time_msec, reduce_motion, presentation_msec)
	var ledger: Dictionary = ledger_value as Dictionary
	var pending_value: Variant = ledger.get("pending_delivery", null)
	if typeof(pending_value) == TYPE_DICTIONARY and not (pending_value as Dictionary).is_empty():
		return false
	var session_value: Variant = ledger.get("session", null)
	if typeof(session_value) != TYPE_DICTIONARY:
		return false
	return _blackjack_auto_tick_predicate(session_value as Dictionary, run_state, environment, table, surface_time_msec, reduce_motion, presentation_msec)


## This runs every frame, and surface_auto_action_command() only when it says
## so. Both have to read the cards' own clock, or the table prepares a whole
## action each frame that the command then turns down.
func _blackjack_auto_tick_predicate(session: Dictionary, run_state: RunState, environment: Dictionary, table: Dictionary, now_msec: int, reduce_motion: bool = false, presentation_msec: int = -1) -> bool:
	presentation_msec = _blackjack_presentation_time_msec(session, maxi(now_msec, presentation_msec))
	var follow_visual_timing := not reduce_motion and _ordinary_blackjack_presentation(run_state, environment)
	var animation_scale := run_state.drunk_time_scale() if follow_visual_timing else 1.0
	var raw_challenge: Variant = session.get("count_challenge", {})
	if typeof(raw_challenge) == TYPE_DICTIONARY and not (raw_challenge as Dictionary).is_empty() and not bool(session.get("count_answered", false)):
		var challenge: Dictionary = raw_challenge as Dictionary
		if _count_has_new_misses(challenge, now_msec):
			return true
	var dealt := _has_dealt_hand(session)
	var dealer_cards_value: Variant = session.get("dealer_cards", [])
	var dealer_cards: Array = dealer_cards_value as Array if typeof(dealer_cards_value) == TYPE_ARRAY else []
	if dealt and (_all_hands_complete(session) or _dealer_has_blackjack(dealer_cards)):
		if _tutorial_grand_casino_manual_settlement(run_state, environment):
			return false
		if bool(session.get("presentation_timing_enforced", false)):
			if _deal_presentation_active(session, presentation_msec, animation_scale, follow_visual_timing):
				return false
			if _count_settlement_bubbles_pending(session, now_msec):
				return false
		return true
	if dealt or bool(table.get("barred", false)):
		return false
	if run_state != null and (run_state.is_tutorial_run() or run_state.is_rourke_practice()):
		return false
	if _blackjack_table_motion_active(table, presentation_msec if follow_visual_timing else now_msec, animation_scale):
		return false
	var timer := GameModule.table_round_timer_status_peek(table, now_msec, "Next hand")
	if bool(timer.get("active", false)):
		return bool(timer.get("due", false))
	var last_result_value: Variant = table.get("last_result", null)
	return typeof(last_result_value) == TYPE_DICTIONARY and not (last_result_value as Dictionary).is_empty()


func surface_auto_tick_state_keys() -> Array:
	return [
		"player_hands",
		"blackjack_hands",
		"dealer_cards",
		"dealer",
		"blackjack_sit_out",
		"count_challenge",
		"count_answered",
		"counting_enabled",
		"deal_animation_id",
		"deal_started_msec",
		"deal_animation_events",
		"settlement_count_revealed",
		"settlement_pending",
		"presentation_timing_enforced",
	]


func surface_auto_action_command(ui_state: Dictionary, run_state: RunState, environment: Dictionary, surface_status: Dictionary = {}) -> Dictionary:
	var table: Dictionary = _table_state(run_state, environment)
	var reduce_motion := bool(surface_status.get("reduce_motion", ui_state.get("reduce_motion", false)))
	var follow_visual_timing := not reduce_motion and _ordinary_blackjack_presentation(run_state, environment)
	var animation_scale := run_state.drunk_time_scale() if follow_visual_timing else 1.0
	var next_state: Dictionary = _normalized_session(run_state, environment, ui_state, table)
	var notice: String = _update_live_count_state(next_state, table, run_state, true)
	if not notice.is_empty():
		return _message_command(next_state, notice)
	if _has_dealt_hand(next_state) and (_all_hands_complete(next_state) or _dealer_has_blackjack(_card_array(next_state.get("dealer_cards", [])))):
		if _tutorial_grand_casino_manual_settlement(run_state, environment):
			return {"handled": false}
		if bool(next_state.get("presentation_timing_enforced", false)):
			var now_msec := _surface_time_for_count(next_state)
			if _deal_presentation_active(next_state, -1, animation_scale, follow_visual_timing) or _count_settlement_bubbles_pending(next_state, now_msec):
				return {"handled": false}
		return _settle_completed_round_command(next_state, int(next_state.get("active_hand_index", 0)), _terminal_round_message(next_state), table, run_state)
	if _has_dealt_hand(next_state) or bool(table.get("barred", false)):
		return {"handled": false}
	if run_state != null and (run_state.is_tutorial_run() or run_state.is_rourke_practice()):
		return {"handled": false}
	var now_msec := int(ui_state.get("surface_time_msec", Time.get_ticks_msec()))
	var presentation_msec := _blackjack_presentation_time_msec(next_state, now_msec) if follow_visual_timing else now_msec
	if _blackjack_table_motion_active(table, presentation_msec, animation_scale):
		return {"handled": false}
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
	next_state["blackjack_sit_out"] = true
	next_state["blackjack_side_bets"] = []
	next_state["selected_stake"] = 1
	GameModule.reset_table_round_timer(table)
	_update_environment_table(environment, table)
	return GameModule.surface_command({
		"handled": true,
		"ui_state": _compact_session_for_ui(next_state),
		"action_id": "play_basic",
		"action_kind": "legal",
		"direct_resolve": true,
		"skip_stake_validation": true,
		"preserve_surface_ui_state": false,
		"message": "The dealer deals the next hand; you watch without wagering.",
	})


func _tutorial_grand_casino_manual_settlement(run_state: RunState, environment: Dictionary) -> bool:
	return run_state != null \
		and run_state.is_tutorial_run() \
		and str(environment.get("archetype_id", "")) == RunState.GRAND_CASINO_ARCHETYPE_ID \
		and not _is_rourke_duel(run_state, environment)


func _blackjack_table_motion_active(table: Dictionary, now_msec: int, animation_scale: float = 1.0) -> bool:
	var result_value: Variant = table.get("last_result", {})
	var last_result: Dictionary = result_value if result_value is Dictionary else {}
	var deal_started := int(table.get("last_deal_started_msec", 0))
	var deal_duration := maxi(
		_deal_animation_duration_msec(table.get("last_deal_animation_events", [])),
		_patron_action_animation_duration_msec(table.get("last_patron_action_events", []))
	)
	if _blackjack_animation_active(now_msec, deal_started, deal_duration, animation_scale):
		return true
	var payout_started := _blackjack_payout_started_msec(last_result, deal_started, deal_duration, animation_scale)
	return _blackjack_animation_active(now_msec, payout_started, PAYOUT_ANIMATION_DURATION_MSEC, animation_scale)


# The bet stack is only a cheat once the cards are out. Rourke's showdown is
# fought with tricks, so his duel keeps its Peek.
func is_cheat_control(action: String, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> bool:
	if _is_rourke_duel(run_state, environment):
		return false
	return action in ["blackjack_peek", Peek.LIFT, Peek.RELEASE, "blackjack_count", "blackjack_count_toggle"] \
		or action == "blackjack_stack" and _has_dealt_hand(ui_state)


func surface_action_command(surface_action: String, index: int, confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if _is_rourke_duel(run_state, environment):
		return _rourke_duel_surface_action_command(surface_action, index, confirm_requested, ui_state, run_state, environment)
	return _blackjack_surface_action_command(surface_action, index, confirm_requested, ui_state, run_state, environment)


func surface_pointer_command(surface_action: String, index: int, pointer_phase: String, board_position: Vector2, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if surface_action == "blackjack_peek":
		return Peek.intent(pointer_phase, board_position, _is_rourke_duel(run_state, environment))
	if not surface_action in BLACKJACK_GESTURE_ACTIONS or _is_rourke_duel(run_state, environment):
		return {"handled": false}
	var next_state := ui_state.duplicate(false)
	var active_key := "blackjack_gesture_active"
	var origin_key := "blackjack_gesture_origin"
	var index_key := "blackjack_gesture_index"
	if pointer_phase == "begin":
		next_state[active_key] = surface_action
		next_state[origin_key] = board_position
		next_state[index_key] = index
		return GameModule.surface_command({"handled": true, "ui_state": next_state, "preserve_surface_ui_state": true}, true)
	if pointer_phase == "cancel":
		_blackjack_clear_gesture_state(next_state)
		return GameModule.surface_command({"handled": true, "ui_state": next_state, "preserve_surface_ui_state": true, "message": "Gesture cancelled; no chips or cards moved."}, true)
	if str(next_state.get(active_key, "")) != surface_action:
		return GameModule.surface_command({"handled": true, "ui_state": next_state, "preserve_surface_ui_state": true, "message": "That gesture did not begin on an available Blackjack object."}, true)
	if pointer_phase == "move":
		next_state["blackjack_gesture_pointer"] = board_position
		return GameModule.surface_command({"handled": true, "ui_state": next_state, "preserve_surface_ui_state": true}, true)
	if pointer_phase != "end":
		return GameModule.surface_command({"handled": true, "ui_state": next_state, "preserve_surface_ui_state": true}, true)
	var origin: Vector2 = next_state.get(origin_key, board_position)
	var gesture_index := int(next_state.get(index_key, index))
	var phase_id := str(_copy_dict(surface_state(run_state, environment, next_state).get("ritual_projection", {})).get("phase_id", "wagering"))
	var valid := false
	var semantic_action := ""
	var invalid_message := "Incomplete gesture; nothing changed."
	match surface_action:
		BLACKJACK_WAGER_PLACE_GESTURE:
			var travel_distance := origin.distance_to(board_position)
			var tapped_chip := travel_distance <= 12.0
			var dragged_to_wager := travel_distance >= 22.0 and Rect2(414, 276, 76, 62).has_point(board_position)
			valid = phase_id == "wagering" and (tapped_chip or dragged_to_wager)
			semantic_action = "blackjack_chip"
			invalid_message = "Return the chip to the rail or place it inside your wager circle."
		BLACKJACK_CUT_GESTURE:
			valid = phase_id == "wagering" and Rect2(686, 92, 92, 92).has_point(board_position)
			semantic_action = "blackjack_deal"
			invalid_message = "Hold and release on the shoe to offer the cut; no wager was charged."
		BLACKJACK_WAVE_GESTURE:
			valid = phase_id == "player_turn" and origin.distance_to(board_position) >= 54.0 and absf(board_position.x - origin.x) >= 42.0
			semantic_action = "blackjack_stand"
			invalid_message = "Wave clearly across the active hand to stand; the hand remains live."
		BLACKJACK_TAP_GESTURE:
			valid = phase_id == "player_turn" and Rect2(318, 214, 270, 96).has_point(board_position)
			semantic_action = "blackjack_hit"
			invalid_message = "Tap and release inside the active hand to request a card."
	_blackjack_clear_gesture_state(next_state)
	if not valid:
		return GameModule.surface_command({"handled": true, "ui_state": next_state, "preserve_surface_ui_state": true, "message": invalid_message}, true)
	var semantic_command := _blackjack_surface_action_command(semantic_action, gesture_index, false, next_state, run_state, environment)
	semantic_command["blackjack_surface_intent"] = semantic_action
	semantic_command["blackjack_surface_intent_index"] = gesture_index
	return semantic_command


func _blackjack_clear_gesture_state(ui_state: Dictionary) -> void:
	ui_state.erase("blackjack_gesture_active")
	ui_state.erase("blackjack_gesture_origin")
	ui_state.erase("blackjack_gesture_index")
	ui_state.erase("blackjack_gesture_pointer")


func coach_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var count_challenge: Dictionary = ui_state.get("count_challenge", {}) if typeof(ui_state.get("count_challenge", {})) == TYPE_DICTIONARY else {}
	var cheats: Dictionary = ui_state.get("cheats_used", {}) if typeof(ui_state.get("cheats_used", {})) == TYPE_DICTIONARY else {}
	var count_icons: Array = count_challenge.get("icons", []) if typeof(count_challenge.get("icons", [])) == TYPE_ARRAY else []
	var clicked_icons: Array = count_challenge.get("clicked_icons", []) if typeof(count_challenge.get("clicked_icons", [])) == TYPE_ARRAY else []
	var surface_action_anchors: Array = []
	var table := _table_state_preview(run_state, environment)
	# Continue restores a dealt hand into the table session, not the surface UI state.
	var hand_active := _has_dealt_hand(_normalized_session(run_state, environment, ui_state, table))
	var hands_played := int(table.get("hands_played", 0))
	var previous_wager := int(_copy_dict(table.get("last_result", {})).get("main_stake", 0))
	var pending_wager := _effective_table_stake(int(ui_state.get("selected_stake", 1)), ui_state, run_state, environment)
	var distractions: Array = _dictionary_array(table.get("distractions", []))
	for index in range(mini(distractions.size(), 3)):
		var distraction: Dictionary = distractions[index]
		var distraction_id := str(distraction.get("id", "")).strip_edges()
		if not distraction_id.is_empty():
			surface_action_anchors.append({
				"id": "blackjack_distraction:%s" % distraction_id,
				"action": "blackjack_distraction",
				"index": index,
			})
	return {
		"hands_played": hands_played,
		"hand_active": hand_active,
		"boss_duel_active": _is_rourke_duel(run_state, environment),
		"boss_tell_visible": not _rourke_visible_tell_id(run_state, environment, ui_state).is_empty(),
		"between_hands": not hand_active and not _copy_dict(table.get("last_result", {})).is_empty(),
		"wager_raised": not hand_active and previous_wager > 0 and pending_wager > previous_wager,
		"counting_enabled": bool(ui_state.get("counting_enabled", table.get("counting_enabled", false))),
		"count_started": not count_challenge.is_empty(),
		"count_all_selected": not count_icons.is_empty() and clicked_icons.size() >= count_icons.size(),
		"count_answered": bool(ui_state.get("count_answered", table.get("tutorial_count_completed", false))),
		"count_perfect": bool(ui_state.get("count_perfect", table.get("tutorial_count_perfect", false))),
		"tutorial_count_completed": bool(table.get("tutorial_count_completed", false)),
		"lookaway_started": not str(ui_state.get("dealer_lookaway_id", "")).is_empty(),
		"peek_used": bool(cheats.get("peek_hole_card", false)),
		"surface_action_anchors": surface_action_anchors,
	}


func _blackjack_surface_action_command(surface_action: String, index: int, confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var table: Dictionary = _table_state_preview(run_state, environment)
	var next_state: Dictionary = _normalized_session(run_state, environment, ui_state, table)
	var selected_stake: int = _effective_table_stake(_session_stake(int(ui_state.get("selected_stake", next_state.get("selected_stake", 1))), next_state), next_state, run_state, environment)
	if not _has_dealt_hand(next_state) and not bool(next_state.get("locked_stake", false)):
		var effective_floor := _surface_stake_floor(run_state, environment)
		var effective_ceiling := _max_table_stake_for_blackjack(next_state, table, run_state, environment)
		selected_stake = effective_floor if effective_ceiling < effective_floor else clampi(selected_stake, effective_floor, effective_ceiling)
		next_state["selected_stake"] = selected_stake
	_update_live_count_state(next_state, table, run_state, true)
	if bool(table.get("barred", false)):
		return _message_command(next_state, str(table.get("barred_reason", "The dealer refuses to let you play this blackjack table.")))
	# A press belongs to this hand only. Another action interrupts the lift.
	var lift_started := int(next_state.get("peek_lift_msec", -1))
	next_state.erase("peek_lift_msec")
	match surface_action:
		Peek.LIFT:
			# The live hold region already follows the visible deal, including
			# reduced motion. A lift never exposes the card or commits a cheat.
			if _has_dealt_hand(next_state) and not bool(next_state.get("dealer_hole_visible", false)):
				next_state["peek_lift_msec"] = _session_time_msec(next_state)
			return _message_command(next_state, "")
		Peek.FOLD:
			return _message_command(next_state, "")
		"blackjack_chip":
			return _chip_bet_command(index, next_state, table, run_state, environment, selected_stake)
		"blackjack_correct_bet":
			return _correct_chip_bet_command(index, next_state, table, run_state, environment)
		"blackjack_remove_chip":
			return _remove_chip_bet_command(index, next_state, table, run_state, environment, selected_stake)
		"blackjack_undo_bet":
			return _undo_blackjack_wager_command(index, next_state, table, run_state, environment)
		"blackjack_repeat_bet", "blackjack_rebet":
			return _repeat_blackjack_wager_command(index, next_state, table, run_state, environment, surface_action == "blackjack_rebet")
		"blackjack_patron_bet":
			return _patron_bet_command(index, next_state, table, run_state, environment)
		"blackjack_clear_bet":
			if _has_dealt_hand(next_state):
				return _message_command(next_state, "Main bets are locked until the hand settles.")
			_blackjack_push_wager_edit(next_state)
			var min_bet := _surface_stake_floor(run_state, environment)
			next_state["selected_stake"] = min_bet
			next_state["blackjack_side_bets"] = []
			next_state.erase("table_social_alignment")
			return _wager_edit_command(next_state, index, min_bet, "Bet cleared to the table minimum.")
		"blackjack_max_bet":
			if _has_dealt_hand(next_state):
				return _message_command(next_state, "Main bets are locked until the hand settles.")
			_blackjack_push_wager_edit(next_state)
			var max_bet := _max_table_stake_for_blackjack(next_state, table, run_state, environment)
			next_state["selected_stake"] = max_bet
			next_state.erase("table_social_alignment")
			return _wager_edit_command(next_state, index, max_bet, "Maximum bet %s." % _wager_amount(run_state, environment, max_bet))
		"blackjack_deal":
			if _has_dealt_hand(next_state):
				if not _all_hands_complete(next_state) and not _dealer_has_blackjack(_card_array(next_state.get("dealer_cards", []))):
					if _count_settlement_preview_required(next_state):
						_stand_all_hands(next_state)
						return _settle_completed_round_command(next_state, index, "You wave off the hand. Dealer reveals and settles.", table, run_state)
					if str(next_state.get("selected_action_id", "")) == "play_basic" and str(next_state.get("selected_action_kind", "")) == "legal":
						_stand_all_hands(next_state)
						return _settle_completed_round_command(next_state, index, "You wave off the hand. Dealer reveals and settles.", table, run_state)
					return _action_command("play_basic", "legal", confirm_requested, next_state, index, "Basic play selected. Click again to stand and settle, or use the live hand buttons.", true)
				return _settle_completed_round_command(next_state, index, _terminal_round_message(next_state), table, run_state)
			var ritual_envelope := blackjack_ritual_deal_envelope(next_state, environment)
			if not blackjack_ritual_deal_envelope_authorized(ritual_envelope, "wagering"):
				return _message_command(next_state, "The dealer cannot authenticate that wager boundary; no wager was charged.")
			var dealt_state := next_state.duplicate(true)
			_start_initial_hand(dealt_state, table, selected_stake, run_state)
			var projected_cost: int = _wager_cost_from_session(selected_stake, dealt_state, table, run_state)
			var wager_capacity := maxi(0, run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else projected_cost)
			if projected_cost > wager_capacity:
				return _message_command(next_state, "You need %s to cover the main bet and side bets." % _wager_amount(run_state, environment, projected_cost))
			if run_state != null and projected_cost >= wager_capacity:
				return GameModule.surface_command({
					"handled": true,
					"ui_state": _compact_session_for_ui(next_state),
					"action_id": BLACKJACK_CHARGED_DEAL_ACTION,
					"action_kind": "legal",
					"ritual_command": ritual_envelope,
					"ritual_handler_id": BLACKJACK_RITUAL_HANDLER_ID,
					"direct_resolve": true,
					"preserve_surface_ui_state": true,
					"selected_index": index,
					"message": "Confirm the all-in blackjack wager.",
				})
			var command := _opening_deal_command(dealt_state, index, _opening_deal_notice(dealt_state))
			command["action_id"] = BLACKJACK_CHARGED_DEAL_ACTION
			command["action_kind"] = "legal"
			command["ritual_command"] = ritual_envelope
			command["ritual_handler_id"] = BLACKJACK_RITUAL_HANDLER_ID
			command["direct_resolve"] = true
			command["preserve_surface_ui_state"] = true
			return GameModule.surface_command(command)
		BLACKJACK_SETTLE_ACTION:
			if not _has_dealt_hand(next_state):
				return _message_command(next_state, "There is no active hand to settle.")
			if not _all_hands_complete(next_state) and not _dealer_has_blackjack(_card_array(next_state.get("dealer_cards", []))):
				return _message_command(next_state, "Finish the active hand before settlement.")
			return _settle_completed_round_command(next_state, index, _terminal_round_message(next_state), table, run_state)
		"blackjack_distraction":
			return _start_distraction_command(index, next_state, table, run_state)
		"blackjack_patron_cover":
			return _cover_patron_command(index, next_state, table)
		"blackjack_count_toggle":
			return _toggle_counting_command(index, next_state, table, environment, run_state)
		"blackjack_hit":
			if _dealer_has_blackjack(_card_array(next_state.get("dealer_cards", []))):
				return _settle_completed_round_command(next_state, index, "Dealer reveals blackjack before another card can leave the shoe.", table, run_state)
			if not _can_hit(next_state):
				return _message_command(next_state, "That hand cannot take another card.")
			var hit_hand_index := int(next_state.get("active_hand_index", 0))
			var hit_strategy_notice := _record_strategy_deviation(next_state, table, run_state, "hit")
			_deal_to_active_hand(next_state, table)
			_autoadvance_finished_hands(next_state)
			_sync_count_challenge_icons(next_state, run_state)
			if _all_hands_complete(next_state):
				var terminal_hit_message := _terminal_round_message(next_state)
				if not hit_strategy_notice.is_empty():
					terminal_hit_message = "%s %s" % [terminal_hit_message, hit_strategy_notice]
				return _settle_completed_round_command(next_state, index, terminal_hit_message, table, run_state)
			return _message_command(next_state, _append_strategy_notice(_post_hand_action_message(next_state, hit_hand_index, "Hit"), hit_strategy_notice))
		"blackjack_stand":
			if not _has_dealt_hand(next_state):
				return _message_command(next_state, "Place your chips and press Deal first.")
			if _dealer_has_blackjack(_card_array(next_state.get("dealer_cards", []))):
				return _settle_completed_round_command(next_state, index, "Dealer reveals blackjack before play continues.", table, run_state)
			if _all_hands_complete(next_state):
				return _settle_completed_round_command(next_state, index, _terminal_round_message(next_state), table, run_state)
			var stood_hand_index := int(next_state.get("active_hand_index", 0))
			var stand_strategy_notice := _record_strategy_deviation(next_state, table, run_state, "stand")
			if _can_stand(next_state):
				_stand_active_hand(next_state)
			if _all_hands_complete(next_state):
				var terminal_stand_message := _terminal_round_message(next_state)
				if not stand_strategy_notice.is_empty():
					terminal_stand_message = "%s %s" % [terminal_stand_message, stand_strategy_notice]
				return _settle_completed_round_command(next_state, index, terminal_stand_message, table, run_state)
			return _message_command(next_state, _append_strategy_notice(_post_hand_action_message(next_state, stood_hand_index, "Stand"), stand_strategy_notice))
		"blackjack_double":
			if _dealer_has_blackjack(_card_array(next_state.get("dealer_cards", []))):
				return _settle_completed_round_command(next_state, index, "Dealer reveals blackjack before the double can play.", table, run_state)
			if not _can_double(next_state, table, selected_stake, run_state):
				return _message_command(next_state, "Double is not available on this hand.")
			var doubled_hand_index := int(next_state.get("active_hand_index", 0))
			var double_strategy_notice := _record_strategy_deviation(next_state, table, run_state, "double")
			_double_active_hand(next_state, table)
			_autoadvance_finished_hands(next_state)
			_sync_count_challenge_icons(next_state, run_state)
			var double_message := _append_strategy_notice(_post_hand_action_message(next_state, doubled_hand_index, "Double"), double_strategy_notice)
			if bool(next_state.get("boss_duel_session", false)):
				return _settle_completed_round_command(next_state, index, double_message, table, run_state)
			return _additional_hand_wager_command(next_state, index, double_message)
		"blackjack_split":
			if _dealer_has_blackjack(_card_array(next_state.get("dealer_cards", []))):
				return _settle_completed_round_command(next_state, index, "Dealer reveals blackjack before the split can play.", table, run_state)
			if not _can_split(next_state, table, selected_stake, run_state):
				return _message_command(next_state, "Split is not available on this hand.")
			var split_strategy_notice := _record_strategy_deviation(next_state, table, run_state, "split")
			_split_active_hand(next_state, table)
			_sync_count_challenge_icons(next_state, run_state)
			return _additional_hand_wager_command(next_state, index, _append_strategy_notice("Pair split. Each hand gets its own decision.", split_strategy_notice))
		"blackjack_surrender":
			if _dealer_has_blackjack(_card_array(next_state.get("dealer_cards", []))):
				return _settle_completed_round_command(next_state, index, "Dealer has blackjack; surrender is not available.", table, run_state)
			if not _can_surrender(next_state, table):
				return _message_command(next_state, "Late surrender is not available on this hand.")
			var surrendered_hand_index := int(next_state.get("active_hand_index", 0))
			var surrender_strategy_notice := _record_strategy_deviation(next_state, table, run_state, "surrender")
			_surrender_active_hand(next_state)
			return _settle_completed_round_command(next_state, index, _append_strategy_notice(_post_hand_action_message(next_state, surrendered_hand_index, "Surrender"), surrender_strategy_notice), table, run_state)
		"blackjack_stack":
			return _chip_stack_command(index, next_state, table, run_state, environment, selected_stake)
		"blackjack_count_bet":
			return _count_bet_command(index, next_state, table, run_state, environment)
		"blackjack_side_bet":
			return _toggle_side_bet_command(index, next_state, table, run_state, environment, ui_state)
		"blackjack_peek", Peek.RELEASE:
			if not _has_dealt_hand(next_state):
				return _message_command(next_state, "Place your chips and deal before trying to read the hole card.")
			if bool(next_state.get("dealer_hole_visible", false)):
				return _message_command(next_state, "Hole card already exposed.")
			var now := _session_time_msec(next_state)
			var duel := _is_rourke_duel(run_state, environment)
			if surface_action == Peek.RELEASE:
				if lift_started < 0 or now - lift_started < Peek.LIFT_MSEC:
					return _message_command(next_state, "Hold Peek to lift the corner. Release when the eye closes.")
				if not duel:
					next_state["peek_linger_heat"] = Peek.extra_heat(now - lift_started)
			var peek_window_open := _dealer_peek_window_open(table, next_state, run_state)
			if duel and not peek_window_open:
				return _message_command(next_state, "Rourke guards the card. Try again when he looks toward the shoe.")
			var cheats: Dictionary = _copy_dict(next_state.get("cheats_used", {}))
			next_state["peek_had_window"] = peek_window_open
			next_state["peek_snitch_risk"] = _patron_snitch_risk(table, next_state)
			cheats["peek_hole_card"] = true
			next_state["cheats_used"] = cheats
			if not peek_window_open:
				next_state["peek_caught_watching"] = true
				next_state["dealer_hole_visible"] = false
				var caught := _action_command("peek_hole_card", "cheat", true, next_state, index, "The hole card was in the light. The dealer caught you peeking.", true, run_state != null and run_state.is_tutorial_run(), true)
				# The stake is already on the table. A penalty is not a new wager.
				caught["skip_stake_validation"] = true
				return caught
			next_state["dealer_hole_visible"] = true
			next_state["peek_turned_msec"] = now
			_sync_count_challenge_icons(next_state, run_state)
			if duel:
				# The duel keeps its own seeded detection roll and chip penalty.
				return _message_command(next_state, "Card read. Rourke can still catch the move when the hand settles.")
			# A peek reveals information without settling the hand.
			var linger := int(next_state.get("peek_linger_heat", 0))
			var note := "Card read. Patrons can still report you and unusual plays draw Heat."
			if linger > 0:
				note = "Card read. Lingering adds %d Heat. Patrons and unusual plays can draw more." % linger
			return _action_command("peek_hole_card", "cheat", confirm_requested, next_state, index, note, false, true)
		"blackjack_count":
			return _toggle_counting_command(index, next_state, table, environment, run_state)
		"blackjack_count_icon":
			return _hit_count_icon(index, next_state, table, run_state)
	return {"handled": false}


func _blackjack_in_place_session_intent_command(surface_action: String, index: int, _confirm_requested: bool, session: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if surface_action == "blackjack_distraction":
		var table := _peek_table_state(environment)
		return _start_distraction_command(index, session, table, run_state)
	if surface_action == "blackjack_count_icon":
		var table := _peek_table_state(environment)
		if table.is_empty():
			return _message_command(session, "The count pulse is no longer available.")
		return _hit_count_icon(index, session, table, run_state)
	if not surface_action in [BLACKJACK_SETTLE_ACTION, "blackjack_hit", "blackjack_stand", "blackjack_double", "blackjack_split", "blackjack_surrender", "blackjack_peek", Peek.LIFT, Peek.RELEASE, Peek.FOLD]:
		return {"handled": false}
	return _blackjack_surface_action_command(surface_action, index, _confirm_requested if surface_action == "blackjack_peek" else false, session, run_state, environment)


func _blackjack_in_place_session_surface_patch(session: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var table := _peek_table_state(environment)
	if table.is_empty():
		return {}
	var now_msec := int(session.get("surface_time_msec", Time.get_ticks_msec()))
	var presentation_msec := _blackjack_presentation_time_msec(session, now_msec)
	var dealer_cards := _card_array(session.get("dealer_cards", []))
	var dealt := _has_dealt_hand(session)
	var last_result := _copy_dict(table.get("last_result", {}))
	var between_hands := not dealt and not last_result.is_empty()
	var counting_enabled := bool(session.get("counting_enabled", table.get("counting_enabled", false)))
	var motion := not bool(session.get("reduce_motion", false))
	var timeline := _hand_timeline(session, table, last_result, run_state, environment, presentation_msec, motion, true)
	var selected_stake := _effective_table_stake(_session_stake(int(session.get("selected_stake", 1)), session), session, run_state, environment)
	var patch := _hand_surface_fields(session, table, run_state, selected_stake, dealer_cards)
	patch.merge(timeline.fields)
	patch.merge({
		"snitch_pressure": _patron_snitch_risk(table, session),
		"surface_time_msec": now_msec,
		"surface_refresh_after_animation": _ritual_refresh_channel(motion and timeline.deal_active, motion and timeline.payout_active),
		"between_hands": between_hands,
		"shuffle": table.get("shuffle", {}) if between_hands else {},
		"between_hands_count_visible": between_hands and counting_enabled,
		"dealer": _dealer_view(dealer_cards, bool(session.get("dealer_hole_visible", false))),
		"dealer_cards": dealer_cards,
		"table_notice": _table_notice_for_session(session),
		"can_deal": not dealt and not bool(patch.table_barred),
		"counting_enabled": counting_enabled,
		"native_selected_surface_actions": _selected_surface_actions(session, session),
	})
	return patch


func _blackjack_in_place_session_intent_allowed(surface_action: String, run_state: RunState, environment: Dictionary) -> bool:
	if run_state == null or _is_rourke_duel(run_state, environment):
		return false
	if surface_action in ["blackjack_split", "blackjack_double"]:
		return false
	var table := _peek_table_state(environment)
	var ledger_value: Variant = table.get(BLACKJACK_HOST_LEDGER_KEY, null)
	if typeof(ledger_value) != TYPE_DICTIONARY:
		return true
	var session_value: Variant = (ledger_value as Dictionary).get("session", null)
	if typeof(session_value) != TYPE_DICTIONARY:
		return true
	var session := session_value as Dictionary
	if surface_action != BLACKJACK_SETTLE_ACTION:
		if _blackjack_decision_will_settle(surface_action, session, table, run_state):
			return false
		return true
	if not _has_dealt_hand(session) or (not _all_hands_complete(session) and not _dealer_has_blackjack(_card_array(session.get("dealer_cards", [])))):
		return true
	if bool(session.get("presentation_timing_enforced", false)) and _deal_presentation_active(session):
		return true
	return _count_settlement_preview_required(session)


func _blackjack_decision_will_settle(surface_action: String, session: Dictionary, table: Dictionary, run_state: RunState) -> bool:
	if not _has_dealt_hand(session):
		return false
	if _dealer_has_blackjack(_card_array(session.get("dealer_cards", []))):
		return surface_action in ["blackjack_hit", "blackjack_stand", "blackjack_double", "blackjack_split"]
	if surface_action == "blackjack_surrender":
		return _can_surrender(session, table)
	if not surface_action in ["blackjack_stand", "blackjack_double"]:
		return false
	var active_index := int(session.get("active_hand_index", 0))
	var hands_value: Variant = session.get("player_hands", [])
	if typeof(hands_value) != TYPE_ARRAY:
		return false
	var hands := hands_value as Array
	if active_index < 0 or active_index >= hands.size():
		return false
	for hand_index in range(hands.size()):
		if hand_index == active_index:
			continue
		var hand_value: Variant = hands[hand_index]
		if typeof(hand_value) != TYPE_DICTIONARY:
			return false
		var hand := hand_value as Dictionary
		if not bool(hand.get("stood", false)) and _hand_total(_card_array(hand.get("cards", []))) < 21:
			return false
	var stake := maxi(1, int(session.get("locked_stake", session.get("selected_stake", 1))))
	return _can_stand(session) if surface_action == "blackjack_stand" else _can_double(session, table, stake, run_state)


func _rourke_duel_surface_action_command(surface_action: String, index: int, confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if surface_action in [ROURKE_TERMS_ACTION, ROURKE_HELP_ACTION]:
		var detail := "terms" if surface_action == ROURKE_TERMS_ACTION else "challenges"
		var presented := ui_state.duplicate()
		presented["boss_table_detail"] = "" if str(ui_state.get("boss_table_detail", "")) == detail else detail
		return _message_command(presented, "")
	var duel := run_state.grand_casino_duel_status()
	if run_state.is_rourke_practice() and duel.status == "complete":
		if surface_action != "blackjack_deal":
			return _message_command({}, _practice_result(duel))
		RunState.CasinoShowdown.begin_practice_duel(run_state)
		duel = run_state.grand_casino_duel_status()
		_update_environment_table(environment, _fallback_state(run_state, environment))
		ui_state = {"surface_time_msec": ui_state.get("surface_time_msec", run_state.simulation_time_msec())}
	var table := _table_state(run_state, environment)
	var next_state := _normalized_session(run_state, environment, ui_state, table)
	var ante := maxi(1, int(duel.get("ante", 20)))
	next_state["boss_duel_session"] = true
	next_state["selected_stake"] = ante
	next_state["locked_stake"] = ante
	var command: Dictionary
	match surface_action:
		"blackjack_deal":
			if _has_dealt_hand(next_state):
				if not _all_hands_complete(next_state):
					_stand_all_hands(next_state)
				command = _settle_completed_round_command(next_state, index, "Rourke turns the hole card and settles the hand.", table, run_state)
			else:
				var deal_time_msec := int(next_state.get("surface_time_msec", run_state.grand_casino_duel_action_time_msec()))
				_start_initial_hand(next_state, table, ante, run_state, deal_time_msec)
				next_state.erase("table_notice")
				command = _opening_deal_command(next_state, index, "")
		BLACKJACK_SETTLE_ACTION:
			if not _has_dealt_hand(next_state):
				command = _message_command(next_state, "There is no active hand to settle.")
			elif not _all_hands_complete(next_state) and not _dealer_has_blackjack(_card_array(next_state.get("dealer_cards", []))):
				command = _message_command(next_state, "Finish the active hand before settlement.")
			else:
				command = _settle_completed_round_command(next_state, index, "Rourke turns the hole card and settles the hand.", table, run_state)
		"blackjack_boss_callout":
			if not _rourke_challenge_window(next_state):
				command = _message_command(next_state, "Challenge after the deal and before the hand settles.")
			else:
				var catalog := _dictionary_array(run_state.grand_casino_duel_terms().get("edge_catalog", []))
				if index < 0 or index >= catalog.size():
					command = _message_command(next_state, "That call is not available.")
				else:
					var call := run_state.grand_casino_duel_call_out(str((catalog[index] as Dictionary).get("id", "")))
					if call.get("ok", false) and not call.get("correct", false):
						rourke_miss_started_msec = int(next_state.get("surface_time_msec", -1))
					if run_state.is_rourke_practice() and call.get("state", {}).get("status") == "complete":
						return _message_command({}, _practice_result(call.state))
					if bool(call.get("correct", false)):
						_restore_rourke_edge_session(next_state)
						if bool(next_state.get("counting_enabled", false)):
							_start_count_challenge(next_state, table, run_state, int(next_state.get("surface_time_msec", 0)))
					var message := str(call.get("message", "Rourke marks the challenge."))
					if bool(call.get("ok", false)):
						message = _rourke_call_feedback(_draw_dict_view(call.get("edge", {})))
					command = _message_command(next_state, message)
		_:
			command = _blackjack_surface_action_command(surface_action, index, confirm_requested, next_state, run_state, environment)
	# Rourke owns the duel session across room changes.
	var command_ui: Dictionary = _copy_dict(command.get("ui_state", {}))
	if bool(command.get("handled", false)) and _has_dealt_hand(command_ui):
		run_state.persist_grand_casino_duel_session(command_ui)
	return command


func resolve(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	return _blackjack_compatibility_simulation(action_id, stake, run_state, environment, rng, {})


func resolve_with_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	return _blackjack_compatibility_simulation(action_id, stake, run_state, environment, rng, ui_state)


func _blackjack_compatibility_simulation(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary) -> Dictionary:
	if run_state == null or rng == null:
		return _empty_result(action_id, stake, environment, "Blackjack simulation requires serialized run and RNG inputs.")
	var simulation_run_state := run_state
	var simulation_environment := _blackjack_compatibility_environment_snapshot(run_state.current_environment)
	var read_only_core := _blackjack_compatibility_read_only_core_allowed(action_id, run_state)
	if not read_only_core:
		var candidate := RunState.new()
		candidate.from_dict(run_state.to_save_snapshot())
		simulation_run_state = candidate
		simulation_environment = candidate.current_environment
	var simulation_rng := RngStream.new()
	simulation_rng.restore(rng.snapshot())
	var resolution_ui_state := ui_state.duplicate(true)
	if not resolution_ui_state.has("surface_time_msec"):
		resolution_ui_state["surface_time_msec"] = GameModule.deterministic_time_msec(simulation_run_state, {})
	var result := _resolve_blackjack_proposal_core(action_id, stake, simulation_run_state, simulation_environment, simulation_rng, resolution_ui_state, read_only_core, read_only_core)
	result.erase("blackjack_proposal_requires_apply")
	result.erase("blackjack_host_apply_receipt")
	result.erase("blackjack_host_content_fingerprint")
	result["blackjack_compatibility_simulation"] = true
	result["blackjack_authoritative"] = false
	return result


func _blackjack_compatibility_environment_snapshot(environment: Dictionary) -> Dictionary:
	var snapshot := environment.duplicate(false)
	var source_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var detached_states := source_states.duplicate(false)
	var table_value: Variant = source_states.get(get_id(), {})
	if typeof(table_value) == TYPE_DICTIONARY:
		detached_states[get_id()] = _duplicate_table_with_immutable_authority(table_value as Dictionary)
	snapshot["game_states"] = detached_states
	return snapshot


func _blackjack_compatibility_read_only_core_allowed(action_id: String, run_state: RunState) -> bool:
	if run_state == null or not COMPATIBILITY_READ_ONLY_ACTIONS.has(action_id):
		return false
	return not _is_rourke_duel(run_state, run_state.current_environment)


func _blackjack_resolve_proposal(action_id: String, stake: int, run_snapshot: Dictionary, rng_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var input_fingerprint := ReplayScript.input_fingerprint(action_id, stake, run_snapshot, rng_snapshot, ui_state)
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot)
	var rng := RngStream.new()
	rng.restore(rng_snapshot)
	var result := _blackjack_resolve_candidate(action_id, stake, candidate, rng, ui_state, false)
	return ReplayScript.resolution(input_fingerprint, result.duplicate(true), candidate, rng)


func _blackjack_compact_authority_allowed(candidate: RunState, action_id: String, _stake: int, _ui_state: Dictionary = {}) -> bool:
	if candidate == null:
		return false
	if action_id == "peek_hole_card" \
			and candidate.blackjack_tutorial_peek_reprieve_eligible(action_id, candidate.current_environment):
		return false
	return not _blackjack_proposal_needs_full_replay(candidate, action_id) or not candidate.scenario_sequence_present()


func _blackjack_proposal_needs_full_replay(candidate: RunState, action_id: String) -> bool:
	return action_id.begins_with("crew_play:") or _blackjack_full_authority_replay_required(candidate)


func _blackjack_full_authority_replay_required(candidate: RunState) -> bool:
	if candidate == null:
		return false
	var flags := _copy_dict(candidate.current_environment.get("local_narrative_flags", {}))
	return str(flags.get("blackjack_boss_variant", "")) == ROURKE_DUEL_VARIANT


func _blackjack_can_encode_compact_evidence_natively(candidate: RunState) -> bool:
	return candidate != null


func _blackjack_prepared_direct_resolve_allowed(candidate: RunState, action_id: String) -> bool:
	return action_id == "play_basic" and _blackjack_full_authority_replay_required(candidate) and not candidate.is_tutorial_run() \
		and _blackjack_compact_authority_allowed(candidate, action_id, 0)


func _blackjack_restore_recovery_session(candidate: RunState, session: Dictionary) -> void:
	if _blackjack_full_authority_replay_required(candidate):
		candidate.persist_grand_casino_duel_session(session)


func _blackjack_in_place_commit_allowed(action_id: String, run_state: RunState, environment: Dictionary) -> bool:
	if run_state == null or _is_rourke_duel(run_state, environment):
		return false
	var table := _peek_table_state(environment)
	var ledger_value: Variant = table.get(BLACKJACK_HOST_LEDGER_KEY, null)
	if typeof(ledger_value) != TYPE_DICTIONARY or not bool((ledger_value as Dictionary).get("initialized", false)):
		return false
	return action_id in [
		"blackjack_deal", BLACKJACK_SETTLE_ACTION, "blackjack_hit", "blackjack_stand",
		"blackjack_double", "blackjack_split", "blackjack_surrender",
		BLACKJACK_CHARGED_DEAL_ACTION, "play_basic",
	]


func _blackjack_authority_evidence(candidate: RunState, action_id: String, stake: int, ui_state: Dictionary = {}) -> Dictionary:
	if not _blackjack_compact_authority_allowed(candidate, action_id, stake, ui_state):
		return {}
	if _blackjack_proposal_needs_full_replay(candidate, action_id):
		var legacy_context := action_id.is_empty()
		var snapshot := candidate.to_action_snapshot_without_world(not legacy_context)
		snapshot.erase("music_tempo_state")
		snapshot.erase("music_choreography_state")
		var crew: Dictionary = snapshot.get("crew_state", {}).duplicate(false)
		crew.erase("a")
		crew.erase("z")
		snapshot["crew_state"] = crew
		var environment: Dictionary = snapshot.get("current_environment", {}).duplicate(false)
		environment.erase("environment_runtime_revision")
		var states: Dictionary = environment.get("game_states", {}).duplicate(false)
		var state_key := transient_state_key_context().strip_edges()
		if state_key.is_empty(): state_key = get_id()
		var table := ReplayScript.table_state(states.get(state_key, {}))
		if not legacy_context:
			states = {}
			if state_key != get_id() and environment.get("game_states", {}).has(get_id()):
				states[get_id()] = ReplayScript.table_state(environment["game_states"][get_id()])
		states[state_key] = table
		environment["game_states"] = states
		snapshot["current_environment"] = environment
		var reputation: Dictionary = {}
		if candidate.town_state != null and candidate.town_state.living_world != null:
			var network := candidate.town_state.living_world
			reputation = {
				"action_index": network.action_index,
				"node_metadata": network.node_metadata,
				"edges": network.edges,
				"reputation_type_registry": network.reputation_type_registry,
				"reputation_incidents": network.reputation_incidents,
				"reputation_sequence": network.reputation_sequence,
				"current_node_id": candidate.current_world_node_id(),
			}
		return {"rourke_run_state" if legacy_context else "live_proposal_state": snapshot,
			"room_context": _blackjack_authority_room_context(candidate), "town_reputation": reputation}
	var environment := candidate.current_environment
	var stored_table := _peek_table_state(environment)
	var table := ReplayScript.table_state(stored_table if not stored_table.is_empty() else _table_state_preview(candidate, environment))
	var environment_evidence := {
		"id": environment.get("id", ""),
		"archetype_id": environment.get("archetype_id", ""),
		"depth": environment.get("depth", 0),
		"turns": environment.get("turns", 0),
		"economic_profile": environment.get("economic_profile", {}),
		"security_profile": environment.get("security_profile", {}),
		"local_narrative_flags": environment.get("local_narrative_flags", {}),
		"game_states": {get_id(): table},
	}
	var evidence := {"version": 1, "game_id": get_id()}
	ReplayScript.append_run_evidence(evidence, candidate, environment_evidence, _blackjack_authority_room_context(candidate))
	return evidence


func foreground_blocks_environment_runtime(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> bool:
	var session: Dictionary = ui_state
	if _is_rourke_duel(run_state, environment):
		session = run_state.grand_casino_duel_session_readonly()
	else:
		var states_value: Variant = environment.get("game_states", {})
		if typeof(states_value) == TYPE_DICTIONARY:
			var table_value: Variant = (states_value as Dictionary).get(get_id(), {})
			if typeof(table_value) == TYPE_DICTIONARY:
				var ledger_value: Variant = (table_value as Dictionary).get(BLACKJACK_HOST_LEDGER_KEY, {})
				if typeof(ledger_value) == TYPE_DICTIONARY and bool((ledger_value as Dictionary).get("initialized", false)):
					var session_value: Variant = (ledger_value as Dictionary).get("session", {})
					if typeof(session_value) == TYPE_DICTIONARY:
						session = session_value as Dictionary
	var hands_value: Variant = session.get("player_hands", [])
	var dealer_value: Variant = session.get("dealer_cards", [])
	if typeof(hands_value) != TYPE_ARRAY or (hands_value as Array).is_empty() \
			or typeof(dealer_value) != TYPE_ARRAY or (dealer_value as Array).is_empty():
		return false
	return not _all_hands_complete(session)


func _blackjack_authority_room_context(candidate: RunState) -> Dictionary:
	var context: Dictionary = {}
	for room_id_value in candidate.grand_casino_room_states.keys():
		var room_value: Variant = candidate.grand_casino_room_states.get(room_id_value)
		if typeof(room_value) != TYPE_DICTIONARY:
			continue
		var room := room_value as Dictionary
		context[str(room_id_value)] = {
			"id": room.get("id", ""),
			"archetype_id": room.get("archetype_id", ""),
			"local_narrative_flags": room.get("local_narrative_flags", {}),
		}
	return context


func _blackjack_resolve_candidate(action_id: String, stake: int, candidate: RunState, rng: RngStream, ui_state: Dictionary = {}, external_rollback: bool = true) -> Dictionary:
	var resolution_ui_state := ui_state.duplicate(true)
	if not resolution_ui_state.has("surface_time_msec"):
		resolution_ui_state["surface_time_msec"] = GameModule.deterministic_time_msec(candidate, {})
	# Each replay owns a detached table.
	var result: Dictionary
	if external_rollback and action_id.begins_with("crew_play:"):
		result = candidate.crew_play_activate_with_external_rollback(action_id.trim_prefix("crew_play:"), get_id())
	else:
		result = _resolve_blackjack_proposal_core(
			action_id,
			stake,
			candidate,
			candidate.current_environment,
			rng,
			resolution_ui_state,
			false,
			action_id == "play_basic"
		)
	var clean_duel_cashout := bool(result.get("blackjack_boss_duel", false)) \
		and str(result.get("grand_casino_duel_outcome", "")) == "walk_out_clean" \
		and candidate.is_terminal() \
		and int(candidate.narrative_flags.get("grand_casino_duel_cashed_chip_amount", 0)) > 0
	if bool(result.get("ok", false)) and (action_id.begins_with("crew_play:") or clean_duel_cashout):
		_rebind_pending_authority_checkpoint(candidate)
	return result


func _rebind_pending_authority_checkpoint(run_state: RunState) -> void:
	if run_state == null:
		return
	var environment := run_state.current_environment
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var table: Dictionary = game_states.get(get_id(), {}) if typeof(game_states.get(get_id(), {})) == TYPE_DICTIONARY else {}
	var binding := "%s:%s:%s" % [get_id(), str(environment.get("id", "unknown")), str(environment.get("archetype_id", "unknown"))]
	var ledger := ActionAuthorityScript.validate_persisted_ledger(table.get(BLACKJACK_HOST_LEDGER_KEY, {}), binding)
	if ledger.is_empty() or (ledger.get("pending_delivery", {}) as Dictionary).is_empty():
		return
	ledger["checkpoint_fingerprint"] = run_state.action_authority_checkpoint_fingerprint()
	table[BLACKJACK_HOST_LEDGER_KEY] = ledger
	_update_environment_table(environment, table)


func _resolve_blackjack_proposal_core(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}, read_only_run_state: bool = false, owns_table_state: bool = false) -> Dictionary:
	if read_only_run_state and (not _blackjack_compatibility_read_only_core_allowed(action_id, run_state) or _is_rourke_duel(run_state, environment)):
		return _empty_result(action_id, stake, environment, "That blackjack action requires a detached authoritative candidate.")
	if action_id.begins_with("crew_play:"):
		return super.resolve_with_context(action_id, stake, run_state, environment, rng, ui_state)
	if _is_rourke_duel(run_state, environment):
		return _resolve_rourke_duel_hand(action_id, run_state, environment, ui_state)
	if action_id == "blackjack_place_bet":
		return _resolve_place_bet(stake, run_state, environment, rng, ui_state, read_only_run_state)
	if action_id == CAP_ACTION_ID:
		return _resolve_chip_swap(run_state, environment, rng, ui_state, read_only_run_state)
	if action_id == "peek_hole_card" or action_id == "count_cards":
		return _resolve_cheat_only(action_id, run_state, environment, rng, ui_state, read_only_run_state)
	if action_id != "play_basic":
		return _empty_result(action_id, stake, environment, "That blackjack action is not available.")
	var result_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var presentation_msec := _blackjack_presentation_time_msec(ui_state, result_msec)
	var table: Dictionary = _table_state(run_state, environment, read_only_run_state, owns_table_state)
	if bool(table.get("barred", false)):
		return _empty_result(action_id, stake, environment, str(table.get("barred_reason", "The dealer refuses to let you play this blackjack table.")))
	var session: Dictionary = _normalized_session(run_state, environment, ui_state, table)
	var sit_out := bool(session.get("blackjack_sit_out", false))
	if sit_out:
		session["blackjack_side_bets"] = []
	if not _has_dealt_hand(session):
		_start_initial_hand(session, table, maxi(1, stake), run_state, result_msec)
	if not _all_hands_complete(session):
		_stand_all_hands(session)
	var table_stake := 0 if sit_out else _session_stake(stake, session)
	var total_wager: int = 0 if sit_out else _wager_cost_from_session(table_stake, session, table, run_state)
	if total_wager > maxi(0, run_state.wager_balance_for_game(get_id(), environment)):
		var debited_wager := _session_debited_wager(session)
		if total_wager - debited_wager > maxi(0, run_state.wager_balance_for_game(get_id(), environment)):
			return _empty_result(action_id, stake, environment, "This play requires %s." % _wager_amount(run_state, environment, total_wager - debited_wager))

	session["dealer_hole_visible"] = true
	var dealer_cards: Array = _dealer_final_cards(session, table)
	var patron_hands: Array = _hand_array(session.get("patron_hands", []))
	var hands: Array = _hand_array(session.get("player_hands", []))
	var hand_results := _settle_player_hands(hands, dealer_cards, table_stake, sit_out)
	var main_delta := _net_result(hand_results)
	var side_results: Array = [] if sit_out else _settle_side_bets(session, table, dealer_cards, table_stake, run_state)
	var side_delta := _net_result(side_results)

	if not bool(session.get("count_answered", false)) and not _copy_dict(session.get("count_challenge", {})).is_empty():
		_sync_count_challenge_icons(session, run_state, result_msec)
		_finalize_count_challenge(session, run_state, result_msec)
	_persist_tutorial_count_lesson_result(table, session, run_state, environment)
	var cheat: Dictionary = {} if sit_out else _cheat_detection_for_hand(session, table, run_state, environment, rng, table_stake)
	var failed_peek := _failed_peek(action_id, cheat)
	var cufflinks_broke := failed_peek and run_state.inventory.has(COOLERS_CUFFLINKS_ITEM_ID)
	var raw_suspicion_delta: int = int(cheat.get("suspicion_delta", 0))
	var collectible_absorb := 0
	if cufflinks_broke:
		raw_suspicion_delta = 0
	elif failed_peek:
		collectible_absorb = _collectible_peek_heat_absorption(raw_suspicion_delta, run_state)
		raw_suspicion_delta -= collectible_absorb
	var suspicion_delta: int = run_state.alcohol_adjusted_suspicion_delta(raw_suspicion_delta) if raw_suspicion_delta > 0 else raw_suspicion_delta
	suspicion_delta = run_state.blackjack_suspicion_delta_before_backoff(suspicion_delta) if suspicion_delta > 0 else suspicion_delta
	var security_pressure: Dictionary = run_state.security_action_pressure("cheat", stake, run_state.suspicion_level() + suspicion_delta) if suspicion_delta > 0 and bool(cheat.get("advantage_play", false)) else {}
	var security_bankroll_delta: int = int(security_pressure.get("bankroll_delta", 0))
	var security_message := str(security_pressure.get("message", ""))

	var item_adjustment: Dictionary = {} if sit_out else _blackjack_item_adjustment(main_delta, side_delta, session, run_state, table_stake)
	main_delta += int(item_adjustment.get("main_delta", 0))
	side_delta += int(item_adjustment.get("side_delta", 0))
	var debited_wager_total := 0 if sit_out else _session_debited_wager(session)
	var settlement_return_delta := main_delta + side_delta + debited_wager_total
	var bankroll_delta: int = settlement_return_delta + security_bankroll_delta
	var round_net_delta := main_delta + side_delta + security_bankroll_delta

	var used_cards: Array = _cards_used_for_counting(hands, dealer_cards, patron_hands)
	var patron_action_events: Array = _patron_action_event_array(session.get("patron_action_events", []))
	var actual_count_delta: int = _count_cards_delta(used_cards)
	var count_record_delta: int = actual_count_delta if bool(session.get("count_answered", false)) else 0
	var message := _blackjack_result_message(hand_results, side_results, main_delta, side_delta, cheat, item_adjustment, security_message, GameModule.presentation_currency_for_game(run_state, get_id(), environment))
	if suspicion_delta > 0 and run_state.is_grand_casino_environment(environment) and bool(cheat.get("pit_boss_watched", false)) \
			and message.find("Rourke") == -1 and message.find("Security") == -1 and message.find("staff") == -1:
		message = "%s Rourke's floor staff marks the play." % message
	if cufflinks_broke:
		message = "%s Cooler's Cufflinks absorb the peek heat and break." % message
	elif collectible_absorb > 0:
		message = "%s Your packed Cooler's Cufflinks absorb some of the peek Heat." % message
	if sit_out:
		message = "You watch the blackjack hand without wagering. %s" % message
	var result_action_kind := "legal"
	if bool(cheat.get("used_peek", false)) or bool(cheat.get("used_count", false)):
		result_action_kind = "cheat"
	elif bool(cheat.get("advantage_play", false)):
		result_action_kind = "risky"
	_update_table_after_hand(table, session, dealer_cards, actual_count_delta, count_record_delta, rng, presentation_msec, cheat)
	if not sit_out:
		_apply_patron_rapport_after_blackjack(table, session, table_stake, round_net_delta)
	table["last_result"] = _blackjack_last_result_payload(FunctionOptions.BlackjackResultOptions.from({
		"message": message, "hand_results": hand_results, "side_results": side_results,
		"main_delta": main_delta, "side_delta": side_delta, "bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta, "dealer_cards": dealer_cards, "player_hands": hands,
		"patron_hands": patron_hands, "patron_action_events": patron_action_events, "cheat": cheat,
		"result_msec": presentation_msec, "round_net_delta_value": round_net_delta,
	}))
	(table["last_result"] as Dictionary)["main_stake"] = int(session.get("bet_base", table_stake))
	if session.has("count_unit"):
		table["count_unit"] = int(session["count_unit"])
	(table["last_result"] as Dictionary)["side_bet_ids"] = _string_array(session.get("blackjack_side_bets", []))
	(table["last_result"] as Dictionary)["total_wager"] = total_wager
	if not owns_table_state:
		_update_environment_table(environment, table)

	var story_entry := {
		"type": "game_action",
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": result_action_kind,
		"stake": table_stake,
		"total_wager": total_wager,
		"wager_debited": debited_wager_total,
		"settlement_return_delta": settlement_return_delta,
		"sat_out": sit_out,
		"bankroll_delta": bankroll_delta,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"round_net_delta": round_net_delta,
		"outcome_bankroll_delta": round_net_delta,
		"main_delta": main_delta,
		"side_delta": side_delta,
		"suspicion_delta": suspicion_delta,
		"dealer_caught_cheat": bool(cheat.get("caught", false)),
		"coolers_cufflinks_broke": cufflinks_broke,
		"dealer_strategy_confronted": bool(cheat.get("strategy_confronted", false)),
		"strategy_deviation_count": (_dictionary_array(cheat.get("strategy_deviation_events", []))).size(),
		"dealer_total": int(_hand_total_info(dealer_cards).get("total", 0)),
		"hand_results": hand_results,
		"side_bet_results": side_results,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"pit_boss_watched": bool(cheat.get("pit_boss_watched", false)),
		"pit_boss_heat_bonus": int(cheat.get("pit_boss_heat_bonus", 0)),
		"security_message": security_message,
	}
	var result := _table_action_result(environment, story_entry, {
		"action_id": action_id,
		"action_kind": result_action_kind,
		"stake": table_stake,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": raw_suspicion_delta,
		"won": round_net_delta > 0,
		"message": message,
		"ended": bool(security_pressure.get("ended", false)),
	}, cufflinks_broke)
	result["hold_money_for_presentation"] = true
	if session.has("bet_base"):
		result["next_stake"] = int(session["bet_base"])
	result["blackjack_player_hands"] = hands
	result["blackjack_dealer"] = dealer_cards
	result["blackjack_patron_hands"] = patron_hands
	result["blackjack_patron_action_events"] = patron_action_events
	result["blackjack_hand_results"] = hand_results
	result["blackjack_side_bet_results"] = side_results
	result["blackjack_main_delta"] = main_delta
	result["blackjack_side_bet_delta"] = side_delta
	result["blackjack_wager_debited"] = debited_wager_total
	result["blackjack_settlement_return_delta"] = settlement_return_delta
	result["blackjack_round_net_delta"] = round_net_delta
	result["outcome_bankroll_delta"] = round_net_delta
	result["blackjack_sat_out"] = sit_out
	result["blackjack_cheat_caught"] = bool(cheat.get("caught", false))
	result["blackjack_coolers_cufflinks_broke"] = cufflinks_broke
	result["blackjack_strategy_deviation_events"] = _dictionary_array(cheat.get("strategy_deviation_events", []))
	result["blackjack_strategy_confronted"] = bool(cheat.get("strategy_confronted", false))
	result["blackjack_pit_boss_watched"] = bool(cheat.get("pit_boss_watched", false))
	result["blackjack_pit_boss_heat_bonus"] = int(cheat.get("pit_boss_heat_bonus", 0))
	result["blackjack_running_count"] = int(table.get("running_count", 0))
	result["blackjack_recorded_count"] = int(table.get("recorded_running_count", 0))
	result["blackjack_counter_surveillance"] = _copy_dict(cheat.get("counter_surveillance", {}))
	_apply_blackjack_authority_result(run_state, result, rng)
	return result


func _resolve_rourke_duel_hand(action_id: String, run_state: RunState, environment: Dictionary, ui_state: Dictionary) -> Dictionary:
	if action_id != "play_basic":
		return _empty_result(action_id, 0, environment, "Rourke is waiting for the hand to settle.")
	var table := _table_state(run_state, environment)
	var session := _normalized_session(run_state, environment, ui_state, table)
	var presentation_msec := _blackjack_presentation_time_msec(ui_state, run_state.grand_casino_duel_action_time_msec())
	if not _has_dealt_hand(session):
		return _empty_result(action_id, 0, environment, "Deal a hand before settling Rourke's table.")
	if not _all_hands_complete(session):
		_stand_all_hands(session)
	session["dealer_hole_visible"] = true
	var dealer_cards := _dealer_final_cards(session, table)
	var hands := _hand_array(session.get("player_hands", []))
	var duel := run_state.grand_casino_duel_status()
	var terms := run_state.grand_casino_duel_terms()
	var ante := maxi(1, int(duel.get("ante", 20)))
	var hand_results := _settle_player_hands(hands, dealer_cards, ante)
	var transfer := _net_result(hand_results)
	if not bool(session.get("count_answered", false)) and not _copy_dict(session.get("count_challenge", {})).is_empty():
		var action_msec := run_state.grand_casino_duel_action_time_msec()
		_sync_count_challenge_icons(session, run_state, action_msec)
		_finalize_count_challenge(session, run_state, action_msec)
	var cheats := _copy_dict(session.get("cheats_used", {}))
	var used_player_cheat := (
		bool(cheats.get("peek_hole_card", false))
		or bool(cheats.get("count_cards", false))
		or bool(session.get("count_attempted", false))
		or bool(session.get("count_answered", false))
	)
	var caught := false
	var catch_chance := 0
	if used_player_cheat:
		var rules := _copy_dict(terms.get("rules", {}))
		catch_chance = clampi(
			int(rules.get("player_cheat_detection_base", 55))
			+ int(terms.get("rourke_aggression", 1)) * int(rules.get("player_cheat_detection_per_aggression", 5))
			+ int(terms.get("rourke_cheat_level", 0)) * int(rules.get("player_cheat_detection_per_cheat_level", 5)),
			2,
			95
		)
		catch_chance = run_state.crew_play_adjust_detection_chance(catch_chance, environment)
		var attempt := maxi(1, int(duel.get("attempt", 1)))
		var hand_index := maxi(0, int(duel.get("hand_index", 0)))
		var detection_rng := run_state.create_rng("grand_casino_duel").fork("attempt:%d:hand:%d:player_cheat_detection" % [attempt, hand_index])
		caught = detection_rng.randi_range(1, 100) <= catch_chance
	var caught_penalty := maxi(0, int(_copy_dict(terms.get("rules", {})).get("player_cheat_caught_penalty", 18))) if caught else 0
	var net_transfer := clampi(transfer - caught_penalty, -maxi(0, int(duel.get("player_stack", 0))), maxi(0, int(duel.get("rourke_stack", 0))))
	var short_stack := net_transfer != transfer - caught_penalty
	var outcome_word := "wins" if transfer > 0 else "loses" if transfer < 0 else "pushes"
	var message := "The hand %s %d duel chips." % [outcome_word, absi(transfer)]
	if caught:
		message = "%s Rourke catches the move and takes %d more." % [message, caught_penalty]
	if short_stack:
		outcome_word = "wins" if net_transfer > 0 else "loses" if net_transfer < 0 else "pushes"
		message = "The hand %s %d duel chips in total." % [outcome_word, absi(net_transfer)]
		if caught:
			message += " Rourke catches the move; the available stack limits the total."
	var hand_index_for_rng := maxi(0, int(duel.get("hand_index", 0)))
	var settlement_rng := run_state.create_rng("grand_casino_duel").fork("attempt:%d:hand:%d:settlement" % [maxi(1, int(duel.get("attempt", 1))), hand_index_for_rng])
	var used_cards := _cards_used_for_counting(hands, dealer_cards, [])
	var actual_count_delta := _count_cards_delta(used_cards)
	_update_table_after_hand(table, session, dealer_cards, actual_count_delta, actual_count_delta if bool(session.get("count_answered", false)) else 0, settlement_rng, presentation_msec)
	table["last_result"] = _blackjack_last_result_payload(FunctionOptions.BlackjackResultOptions.from({
		"message": message, "hand_results": hand_results, "side_results": [], "main_delta": net_transfer if short_stack else transfer,
		"side_delta": 0, "bankroll_delta": net_transfer, "suspicion_delta": 0,
		"dealer_cards": dealer_cards, "player_hands": hands, "patron_hands": [],
		"patron_action_events": [], "cheat": {"caught": caught}, "result_msec": presentation_msec,
		"round_net_delta_value": net_transfer,
	}))
	_update_environment_table(environment, table)
	var applied := run_state.apply_grand_casino_duel_hand({
		"transfer": transfer,
		"caught_penalty": caught_penalty,
		"player_cheat_used": used_player_cheat,
		"player_cheat_caught": caught,
		"catch_chance": catch_chance,
		"hand_results": hand_results,
		"dealer_total": int(_hand_total_info(dealer_cards).get("total", 0)),
		"message": message,
	})
	var next_duel := _copy_dict(applied.get("state", run_state.grand_casino_duel_status()))
	if run_state.is_rourke_practice() and next_duel.get("status") == "complete":
		message = _practice_result(next_duel)
	var result_deltas := GameModule.empty_result_deltas()
	result_deltas["ended"] = run_state.is_terminal()
	result_deltas["messages"] = [message]
	var result := GameModule.build_action_result({
		"ok": bool(applied.get("ok", false)),
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "cheat" if used_player_cheat else "legal",
		"stake": ante,
		"bankroll_delta": 0,
		"suspicion_delta": 0,
		"deltas": result_deltas,
		"won": transfer - caught_penalty > 0,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
		"ended": run_state.is_terminal(),
	})
	result["blackjack_boss_duel"] = true
	result["blackjack_player_hands"] = hands
	result["blackjack_dealer"] = dealer_cards
	result["blackjack_hand_results"] = hand_results
	result["blackjack_cheat_caught"] = caught
	result["grand_casino_duel_status"] = next_duel
	if not run_state.is_rourke_practice():
		result["grand_casino_duel_outcome"] = str(next_duel.get("outcome", ""))
	result["preserve_surface_ui_state"] = false
	if run_state.is_terminal():
		result["state"] = GameModule.RESULT_ENDED
	return result


func wager_cost_for_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> int:
	return 0


func _blackjack_wager_cost_proposal(action_id: String, stake: int, run_snapshot: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var candidate := RunState.new()
	candidate.from_dict(run_snapshot)
	var cost := _blackjack_wager_cost_candidate(action_id, stake, candidate, ui_state)
	return ReplayScript.wager_proposal(cost, action_id, stake, run_snapshot, ui_state)


func _blackjack_wager_cost_candidate(action_id: String, stake: int, candidate: RunState, ui_state: Dictionary = {}) -> int:
	var environment := candidate.current_environment
	if action_id != "play_basic" and action_id != "blackjack_place_bet":
		return 0
	if _is_rourke_duel(candidate, environment):
		return 0
	var table: Dictionary = _table_state_preview(candidate, environment)
	if bool(table.get("barred", false)):
		return 0
	var session: Dictionary = _normalized_session(candidate, environment, ui_state, table)
	if bool(session.get("blackjack_sit_out", false)):
		return 0
	var total_wager := _wager_cost_from_session(_session_stake(stake, session), session, table, candidate)
	return maxi(0, total_wager - _session_debited_wager(session))


func _resolve_place_bet(stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary, read_only_run_state: bool = false) -> Dictionary:
	var result_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var table: Dictionary = _table_state(run_state, environment, read_only_run_state)
	if bool(table.get("barred", false)):
		return _empty_result("blackjack_place_bet", stake, environment, str(table.get("barred_reason", "The dealer refuses to let you play this blackjack table.")))
	var session: Dictionary = _normalized_session(run_state, environment, ui_state, table)
	var incremental := bool(session.get("incremental_hand_wager", false)) and _has_dealt_hand(session) and _session_debited_wager(session) > 0
	session.erase("incremental_hand_wager")
	if not _has_dealt_hand(session):
		_start_initial_hand(session, table, maxi(1, stake), run_state, result_msec)
	if bool(session.get("blackjack_sit_out", false)):
		session["bankroll_wager_debited"] = true
		session["wager_debited"] = 0
		return _place_bet_result(run_state, environment, rng, session, 0, "You watch this blackjack hand without wagering.", incremental)
	var table_stake := _session_stake(stake, session)
	var total_wager := _wager_cost_from_session(table_stake, session, table, run_state)
	var already_debited := _session_debited_wager(session)
	var debit := maxi(0, total_wager - already_debited)
	if debit <= 0:
		session["bankroll_wager_debited"] = true
		session["wager_debited"] = maxi(already_debited, total_wager)
		return _place_bet_result(run_state, environment, rng, session, 0, "Blackjack wager is already on the felt.", incremental)
	if debit > maxi(0, run_state.wager_balance_for_game(get_id(), environment) if run_state != null else debit):
		return _empty_result("blackjack_place_bet", stake, environment, "This play requires %s." % _wager_amount(run_state, environment, debit))
	session["bankroll_wager_debited"] = true
	session["wager_debited"] = already_debited + debit
	var message := "You have %s on the felt." % _wager_amount(run_state, environment, int(session.get("wager_debited", debit)))
	return _place_bet_result(run_state, environment, rng, session, -debit, message, incremental)


# Cash actions share one set of deltas. Rourke settles against duel stacks separately.
func _table_action_result(environment: Dictionary, story_entry: Dictionary, action: Dictionary, cufflinks_broke: bool = false) -> Dictionary:
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = action.bankroll_delta
	deltas["suspicion_delta"] = int(action.get("suspicion_delta", 0))
	deltas["messages"] = [action.message]
	deltas["story_log"] = [story_entry]
	deltas["ended"] = bool(action.get("ended", false))
	if cufflinks_broke:
		deltas["inventory_remove"] = [COOLERS_CUFFLINKS_ITEM_ID]
		deltas["inventory_add"] = [BROKEN_CUFFLINKS_ITEM_ID]
	action["source_id"] = get_id()
	action["game_id"] = get_id()
	action["environment_id"] = environment.get("id", "")
	action["environment_archetype_id"] = environment.get("archetype_id", "")
	action["deltas"] = deltas
	return GameModule.build_action_result(action)


func _place_bet_result(run_state: RunState, environment: Dictionary, rng: RngStream, session: Dictionary, bankroll_delta: int, message: String, incremental: bool = false) -> Dictionary:
	var story_entry := {
		"type": "game_action",
		"game_id": get_id(),
		"action_id": "blackjack_place_bet",
		"action_kind": "legal",
		"stake": int(session.get("locked_stake", session.get("selected_stake", 0))),
		"total_wager": int(session.get("wager_debited", 0)),
		"bankroll_delta": bankroll_delta,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
	}
	var result := _table_action_result(environment, story_entry, {
		"action_id": "blackjack_place_bet",
		"action_kind": "legal",
		"stake": int(session.get("locked_stake", session.get("selected_stake", 0))),
		"bankroll_delta": bankroll_delta,
		"message": message,
	})
	result["blackjack_incremental_hand_wager"] = incremental
	result["ui_state"] = _compact_session_for_ui(session.duplicate(true))
	result["preserve_surface_ui_state"] = true
	result["surface_embeds_outcomes"] = true
	result["blackjack_wager_debited"] = int(session.get("wager_debited", 0))
	if run_state != null and run_state.wager_balance_for_game(get_id(), environment) + bankroll_delta <= 0 and _has_dealt_hand(session):
		result["defer_bankroll_zero_failure"] = true
	_apply_blackjack_authority_result(run_state, result, rng)
	return result


# A counter bets one unit on a flat shoe and one more for each step above it.
func _bet_units(running: int, cards_left: int) -> int:
	return clampi(floori(_true_count(running, cards_left)), 1, 5)


func _true_count(running: int, cards_left: int) -> float:
	return float(running) / maxf(0.5, cards_left / 52.0)


# What the player's own count says the bet should be.
func _count_advice(table: Dictionary, session: Dictionary, run_state: RunState, environment: Dictionary, amount: int) -> Dictionary:
	var recorded := _recorded_count_for_surface(table, session)
	var left := _shoe_remaining(table)
	var floor_stake := _surface_stake_floor(run_state, environment)
	var unit := maxi(floor_stake, int(session.get("count_unit", table.get("count_unit", amount))))
	var units := _bet_units(recorded, left)
	return {
		"count": recorded, "true": _true_count(recorded, left), "units": units, "unit": unit,
		"target": clampi(unit * units, floor_stake, maxi(floor_stake, _max_table_stake_for_blackjack({}, table, run_state, environment))),
	}


func _wager_amount(run_state: RunState, environment: Dictionary, amount: int) -> String:
	return PlayerTextScript.format_currency_amount(GameModule.presentation_currency_for_game(run_state, get_id(), environment), amount)


func _count_bet_command(index: int, session: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if _has_dealt_hand(session):
		return _message_command(session, "The bet is locked. Move chips when the light is off them.")
	var advice := _count_advice(table, session, run_state, environment, int(session.get("selected_stake", 1)))
	_blackjack_push_wager_edit(session)
	session["selected_stake"] = int(advice.target)
	session.erase("table_social_alignment")
	return _wager_edit_command(session, index, int(advice.target), "The count says %d unit%s. Bet %s." % [advice.units, "" if int(advice.units) == 1 else "s", _wager_amount(run_state, environment, advice.target)])


# One stack, two jobs. Before the deal it is a bet. After it, it is a cheat.
func _chip_stack_command(direction: int, session: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary, stake: int) -> Dictionary:
	if not _has_dealt_hand(session):
		var chips := _chip_denominations(table)
		var step := _stack_step(chips, stake, _surface_stake_floor(run_state, environment), direction)
		var next := clampi(stake + step * signi(direction), _surface_stake_floor(run_state, environment), _max_table_stake_for_blackjack(session, table, run_state, environment))
		if next == stake:
			return _message_command(session, "The bet cannot go %s." % ("higher" if direction > 0 else "lower"))
		_blackjack_push_wager_edit(session)
		session["selected_stake"] = next
		session.erase("table_social_alignment")
		return _wager_edit_command(session, 0, next, "Bet %s." % _wager_amount(run_state, environment, next))
	if not _chip_swap_open(session, run_state, environment):
		return _message_command(session, "This hand is finished. The chips stay where they are.")
	session["chip_move"] = {"direction": signi(direction), "at": _session_time_msec(session)}
	var command := _action_command(CAP_ACTION_ID, "cheat", true, session, 0, "", true, true, true)
	command["direct_resolve"] = true
	command["skip_stake_validation"] = true
	return command


func _stack_step(chips: Array, stake: int, floor_stake: int, direction: int) -> int:
	var step := floor_stake
	for chip in chips:
		if int(chip) <= maxi(floor_stake, (stake - (1 if direction < 0 else 0)) / 2):
			step = maxi(step, int(chip))
	return step


func _chip_swap_open(session: Dictionary, run_state: RunState, environment: Dictionary) -> bool:
	return _has_dealt_hand(session) and not _all_hands_complete(session) and not bool(session.get("blackjack_sit_out", false)) \
		and not _is_rourke_duel(run_state, environment) and _session_debited_wager(session) > 0


# The dealer's own light decides. A hand on the chips inside it is caught.
func _judge_chips(table: Dictionary, session: Dictionary, run_state: RunState, at: int) -> Dictionary:
	var probe := session.duplicate()
	var name := str(table.get("dealer_name", "The dealer"))
	for moment in range(at, at + ChipSwap.SLIDE_MSEC + ChipSwap.TAIL_MSEC + 1, 40):
		probe["surface_time_msec"] = moment
		if DealerSight.on_wager(_dealer_focus_state(table, probe, run_state).get("spotlight", {})):
			return {"grade": GazeSight.CAUGHT if moment <= at + ChipSwap.SLIDE_MSEC else GazeSight.NOTICED, "by": name, "at": moment}
	return {"grade": GazeSight.CLEAN, "by": "", "at": at + ChipSwap.SLIDE_MSEC}


func _resolve_chip_swap(run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary, read_only: bool) -> Dictionary:
	var table := _table_state(run_state, environment, read_only)
	var session := _normalized_session(run_state, environment, ui_state, table)
	var move := _copy_dict(session.get("chip_move", {}))
	if move.is_empty() or not _chip_swap_open(session, run_state, environment):
		return _empty_result(CAP_ACTION_ID, 0, environment, "Those chips are locked.")
	var before := _session_stake(1, session)
	var base := maxi(1, int(session.get("bet_base", before)))
	var next := ChipSwap.after(base, before, int(move.get("direction", 1)))
	if next == before:
		return _empty_result(CAP_ACTION_ID, 0, environment, "The stack looks wrong already. Leave it.")
	var verdict := _judge_chips(table, session, run_state, int(move.get("at", 0)))
	var caught: bool = verdict.grade == GazeSight.CAUGHT
	var money := 0
	if not caught:
		var paid := _session_debited_wager(session)
		var cost := _wager_cost_from_session(next, session.merged({"bet_base": base}, true), table, run_state)
		if cost - paid > run_state.wager_balance_for_game(get_id(), environment):
			return _empty_result(CAP_ACTION_ID, 0, environment, "You have no chips left to slip on.")
		money = paid - cost
		session["bet_base"] = base
		session["locked_stake"] = next
		session["selected_stake"] = next
		session["wager_debited"] = cost
	var text := "%s puts the stack back the way it was." % verdict.by if caught else "Your bet is now %s." % _wager_amount(run_state, environment, next)
	var result := Sleight.result(self, run_state, environment, CAP_ACTION_ID, 0, CAP_HEAT, verdict, text,
		{"bankroll_delta": money, "story": {"bet_before": before, "bet_after": before if caught else next}})
	session.erase("chip_move")
	session["chip_fx"] = {"from": before, "to": next, "at": int(move.at), "caught": caught}
	session["chip_verdict"] = Sleight.show_verdict(verdict, result)
	session["cheat_beat"] = Sleight.beat("blackjack:chips:%d" % int(move.at), "cheat_" + str(verdict.grade))
	session["table_notice"] = str(result.message)
	result["ui_state"] = _compact_session_for_ui(session.duplicate(true))
	result["preserve_surface_ui_state"] = true
	result["surface_embeds_outcomes"] = true
	if run_state.wager_balance_for_game(get_id(), environment) + int(result.bankroll_delta) <= 0:
		result["defer_bankroll_zero_failure"] = true
	_apply_blackjack_authority_result(run_state, result, rng)
	return result


# Everything the stack, its arrows and the count board show.
func _chip_view(table: Dictionary, session: Dictionary, run_state: RunState, environment: Dictionary, stake: int, ceiling: int) -> Dictionary:
	var live := _chip_swap_open(session, run_state, environment)
	var dealt := _has_dealt_hand(session)
	var floor_stake := _surface_stake_floor(run_state, environment)
	var up := stake
	var down := stake
	if live:
		var base := maxi(1, int(session.get("bet_base", stake)))
		up = ChipSwap.after(base, stake, 1)
		down = ChipSwap.after(base, stake, -1)
	elif not dealt and ceiling >= floor_stake:
		var chips := _chip_denominations(table)
		up = clampi(stake + _stack_step(chips, stake, floor_stake, 1), floor_stake, ceiling)
		down = clampi(stake - _stack_step(chips, stake, floor_stake, -1), floor_stake, ceiling)
	var advice := _count_advice(table, session, run_state, environment, stake) if bool(table.get("counting_enabled", false)) else {}
	return {
		"amount": stake, "up": up, "down": down, "live": live,
		"heat": Sleight.quote(self, run_state, environment, CAP_HEAT),
		"target": int(advice.get("target", 0)), "advice": advice,
		"fx": _copy_dict(session.get("chip_fx", {})),
	}


func environment_object_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var table: Dictionary = _table_state_preview(run_state, environment)
	if table.is_empty():
		return {}
	var shoe_remaining: int = _shoe_remaining(table)
	var side_bets: Array = _side_bet_labels(_available_side_bets(table))
	var patrons: Array = _dictionary_array(table.get("patrons", []))
	var barred := bool(table.get("barred", false))
	var heat_text := "barred" if barred else "watched" if run_state != null and run_state.suspicion_level() >= 50 else "open"
	var shoe_label := str(table.get("shoe_label", CardShoeScript.shoe_label(int(table.get("deck_count", 6)))))
	var efficiency := str(table.get("count_efficiency", CardShoeScript.count_efficiency_label(int(table.get("deck_count", 6)))))
	var status_summary := str(table.get("barred_reason", "Blackjack table barred for cheating.")) if barred else "%s: %d cards; %d patrons; count %+d." % [shoe_label.capitalize(), shoe_remaining, patrons.size(), int(table.get("recorded_running_count", 0))]
	var effect_summary := "Blackjack barred. Other games in the room remain available, but staff suspicion is near max." if barred else "Dealer %s. Count efficiency %s. Side bets: %s." % [str(table.get("dealer_name", "Dealer")), efficiency, ", ".join(side_bets) if not side_bets.is_empty() else "none"]
	var badge := "BARRED" if barred else "COUNT %+d" % int(table.get("recorded_running_count", 0))
	return {
		"runtime_state": {
			"can_play": not barred,
			"hands_played": int(table.get("hands_played", 0)),
			"shoe_remaining": shoe_remaining,
			"deck_count": int(table.get("deck_count", 6)),
			"cut_card_remaining": int(table.get("cut_card_remaining", CardShoeScript.cut_card_remaining(int(table.get("deck_count", 6))))),
			"recorded_running_count": int(table.get("recorded_running_count", 0)),
			"patron_count": patrons.size(),
		},
		"visual_state": {
			"status": heat_text,
			"side_bets": side_bets,
			"shoe_remaining": shoe_remaining,
			"shoe_label": shoe_label,
			"count_efficiency": efficiency,
			"patrons": patrons.size(),
			"dealer": str(table.get("dealer_name", "Dealer")),
		},
		"status_summary": status_summary,
		"effect_summary": effect_summary,
		"state_badge": badge,
	}


func _resolve_cheat_only(action_id: String, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary, read_only_run_state: bool = false) -> Dictionary:
	var table: Dictionary = _table_state(run_state, environment, read_only_run_state)
	if bool(table.get("barred", false)):
		return _empty_result(action_id, 0, environment, str(table.get("barred_reason", "The dealer refuses to let you play this blackjack table.")))
	var session: Dictionary = _normalized_session(run_state, environment, ui_state, table)
	var result_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	if action_id == "peek_hole_card":
		var cheats: Dictionary = _copy_dict(session.get("cheats_used", {}))
		cheats["peek_hole_card"] = true
		session["peek_had_window"] = bool(session.get("peek_had_window", false)) or _dealer_peek_window_open(table, session, run_state)
		session["peek_snitch_risk"] = _patron_snitch_risk(table, session)
		session["cheats_used"] = cheats
		if bool(session.get("peek_caught_watching", false)) or not bool(session.get("peek_had_window", false)):
			return _resolve_watched_peek_confrontation(table, session, run_state, environment, rng, result_msec)
	elif action_id == "count_cards":
		if _copy_dict(session.get("count_challenge", {})).is_empty():
			_start_count_challenge(session, table, run_state, result_msec)
		if not bool(session.get("count_answered", false)):
			_finalize_count_challenge(session, run_state, result_msec)
		_persist_tutorial_count_lesson_result(table, session, run_state, environment)
		_update_environment_table(environment, table)
	var cheat: Dictionary = {
		"suspicion_delta": 0,
		"caught": false,
		"message": "The count is recorded; the hand still has to play out.",
		"used_peek": false,
		"used_count": action_id == "count_cards",
		"counter_surveillance": {},
	} if action_id == "count_cards" else _cheat_detection_for_hand(session, table, run_state, environment, rng, _session_stake(maxi(1, int(ui_state.get("selected_stake", 1))), session))
	var failed_peek := _failed_peek(action_id, cheat)
	var cufflinks_broke := failed_peek and run_state != null and run_state.inventory.has(COOLERS_CUFFLINKS_ITEM_ID)
	var raw_suspicion_delta: int = maxi(1, int(cheat.get("suspicion_delta", 0))) if action_id == "peek_hole_card" else maxi(0, int(cheat.get("suspicion_delta", 0)))
	var collectible_absorb := 0
	if cufflinks_broke:
		raw_suspicion_delta = 0
	elif failed_peek:
		collectible_absorb = _collectible_peek_heat_absorption(raw_suspicion_delta, run_state)
		raw_suspicion_delta -= collectible_absorb
	var pit_boss_status := run_state.pit_boss_watch_status(environment) if run_state != null else {}
	var pit_boss_watched := bool(cheat.get("pit_boss_watched", pit_boss_status.get("watched", false)))
	var pit_boss_heat_bonus := int(cheat.get("pit_boss_heat_bonus", pit_boss_status.get("cheat_heat_bonus", 0)))
	var suspicion_delta: int = run_state.alcohol_adjusted_suspicion_delta(raw_suspicion_delta) if raw_suspicion_delta > 0 else raw_suspicion_delta
	suspicion_delta = run_state.blackjack_suspicion_delta_before_backoff(suspicion_delta) if suspicion_delta > 0 else suspicion_delta
	var security_pressure: Dictionary = run_state.security_action_pressure("cheat", maxi(1, int(ui_state.get("selected_stake", 1))), run_state.suspicion_level() + suspicion_delta) if suspicion_delta > 0 else {}
	var bankroll_delta := int(security_pressure.get("bankroll_delta", 0))
	var security_message := str(security_pressure.get("message", ""))
	var message := str(cheat.get("message", "The dealer narrows their eyes."))
	if cufflinks_broke:
		message = "%s Cooler's Cufflinks take the heat, then snap." % message
	elif collectible_absorb > 0:
		message = "%s Your packed Cooler's Cufflinks absorb some of the peek Heat." % message
	if not security_message.is_empty():
		message = "%s %s" % [message, security_message]
	var story_entry := {
		"type": "game_action",
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "cheat",
		"bankroll_delta": bankroll_delta,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"base_suspicion_delta": raw_suspicion_delta,
		"dealer_caught_cheat": bool(cheat.get("caught", false)),
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"pit_boss_watched": pit_boss_watched,
		"pit_boss_heat_bonus": pit_boss_heat_bonus,
		"coolers_cufflinks_broke": cufflinks_broke,
		"security_message": security_message,
	}
	var result := _table_action_result(environment, story_entry, {
		"action_id": action_id,
		"action_kind": "cheat",
		"stake": 0,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": raw_suspicion_delta,
		"message": message,
		"pit_boss_watched": pit_boss_watched,
		"pit_boss_heat_bonus": pit_boss_heat_bonus,
		"base_suspicion_delta": raw_suspicion_delta,
		"ended": bool(security_pressure.get("ended", false)),
	}, cufflinks_broke)
	if action_id == "count_cards":
		result["blackjack_count_answered"] = bool(session.get("count_answered", false))
		result["blackjack_count_delta"] = int(session.get("count_delta", 0))
	if action_id in ["count_cards", "peek_hole_card"]:
		result["preserve_surface_ui_state"] = true
		result["blackjack_surface_ui_state"] = session.duplicate(true)
	result["blackjack_pit_boss_watched"] = pit_boss_watched
	result["blackjack_pit_boss_heat_bonus"] = pit_boss_heat_bonus
	result["blackjack_coolers_cufflinks_broke"] = cufflinks_broke
	_apply_blackjack_authority_result(run_state, result, rng)
	return result


func _resolve_watched_peek_confrontation(table: Dictionary, session: Dictionary, run_state: RunState, environment: Dictionary, rng: RngStream, result_msec: int = 0) -> Dictionary:
	var table_stake := _session_stake(maxi(1, int(session.get("selected_stake", session.get("locked_stake", 1)))), session)
	var tutorial_practice_protected := run_state != null \
		and run_state.blackjack_tutorial_peek_reprieve_eligible("peek_hole_card", environment)
	var first_tutorial_warning := tutorial_practice_protected \
		and not bool(run_state.narrative_flags.get("tutorial_blackjack_peek_reprieve_used", false))
	var confiscated_bet := 0 if tutorial_practice_protected else maxi(1, _wager_cost_from_session(table_stake, session, table, run_state))
	if run_state != null and not run_state.grand_casino_game_uses_chips(get_id(), environment):
		confiscated_bet = mini(confiscated_bet, maxi(0, run_state.bankroll))
	var current_heat := run_state.suspicion_level_for_environment_id(str(environment.get("id", ""))) if run_state != null else 0
	var raw_heat := rng.randi_range(60, 80) if rng != null else 70
	var desired_applied_heat := maxi(0, mini(raw_heat, RunState.BLACKJACK_BACKOFF_HEAT - current_heat))
	var heat_delta := _base_suspicion_for_applied_cap(desired_applied_heat, run_state)
	var pit_boss_status := run_state.pit_boss_watch_status(environment) if run_state != null else {}
	var pit_boss_watched := bool(pit_boss_status.get("watched", false))
	var pit_boss_heat_bonus := int(pit_boss_status.get("cheat_heat_bonus", 0)) if bool(pit_boss_status.get("active", false)) else 0
	var dealer_name := str(table.get("dealer_name", "The dealer"))
	var message := "%s catches the peek cold, sweeps your bet, and tells you the blackjack table is closed to you for cheating." % dealer_name
	if tutorial_practice_protected:
		message = "%s catches the bad peek, but leaves this practice hand and the table open so you can finish learning." % dealer_name
	var pit_boss_summary := str(pit_boss_status.get("summary", "")) if bool(pit_boss_status.get("active", false)) else ""
	if not pit_boss_summary.is_empty():
		message = "%s %s" % [message, pit_boss_summary]
	var cufflinks_broke := run_state != null and run_state.inventory.has(COOLERS_CUFFLINKS_ITEM_ID)
	if cufflinks_broke:
		heat_delta = 0
		message = "%s Cooler's Cufflinks catch the heat, then snap into useless metal." % message
	else:
		var collectible_absorb := _collectible_peek_heat_absorption(heat_delta, run_state)
		heat_delta -= collectible_absorb
		if collectible_absorb > 0:
			message = "%s Your packed Cooler's Cufflinks absorb some of the peek Heat." % message
	var applied_heat_preview := run_state.alcohol_adjusted_suspicion_delta(heat_delta) if run_state != null else heat_delta
	table["barred"] = not tutorial_practice_protected
	if tutorial_practice_protected:
		table.erase("barred_reason")
		table.erase("barred_at_hand")
		table.erase("barred_confiscated_bet")
		table.erase("barred_scope")
		table.erase("barred_heat_delta")
		if first_tutorial_warning:
			run_state.narrative_flags["tutorial_blackjack_peek_reprieve_used"] = true
	else:
		table["barred_reason"] = "%s will not deal to you again after the caught hole-card peek." % dealer_name
		table["barred_at_hand"] = int(table.get("hands_played", 0))
		table["barred_confiscated_bet"] = confiscated_bet
		table["barred_scope"] = "blackjack_table"
		table["barred_heat_delta"] = applied_heat_preview
	table["last_patron_action_events"] = []
	table["last_result"] = {
		"headline": "REPRIEVED" if tutorial_practice_protected else "BARRED",
		"summary": message,
		"bankroll_delta": -confiscated_bet,
		"suspicion_delta": applied_heat_preview,
		"dealer_cards": _card_array(session.get("dealer_cards", [])),
		"player_hands": _hand_array(session.get("player_hands", [])),
		"hand_results": [],
		"side_bet_results": [],
		"caught": true,
		"watched_peek": true,
		"confiscated_bet": confiscated_bet,
		"resolved_at_msec": result_msec,
	}
	_update_environment_table(environment, table)
	var story_entry := {
		"type": "game_action",
		"game_id": get_id(),
		"action_id": "peek_hole_card",
		"stake": table_stake,
		"total_wager": confiscated_bet,
		"bankroll_delta": -confiscated_bet,
		"currency": GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": -confiscated_bet,
		"suspicion_delta": applied_heat_preview,
		"base_suspicion_delta": heat_delta,
		"dealer_caught_cheat": true,
		"blackjack_table_barred": not tutorial_practice_protected,
		"blackjack_tutorial_peek_reprieve": tutorial_practice_protected,
		"coolers_cufflinks_broke": cufflinks_broke,
		"pit_boss_watched": pit_boss_watched,
		"pit_boss_heat_bonus": pit_boss_heat_bonus,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
	}
	var result := _table_action_result(environment, story_entry, {
		"action_id": "peek_hole_card",
		"action_kind": "cheat",
		"stake": table_stake,
		"bankroll_delta": -confiscated_bet,
		"suspicion_delta": heat_delta,
		"message": message,
		"pit_boss_watched": pit_boss_watched,
		"pit_boss_heat_bonus": pit_boss_heat_bonus,
		"base_suspicion_delta": heat_delta,
	}, cufflinks_broke)
	result["blackjack_table_barred"] = not tutorial_practice_protected
	result["blackjack_tutorial_peek_reprieve"] = tutorial_practice_protected
	result["blackjack_dealer_name"] = dealer_name
	if first_tutorial_warning:
		result["tutorial_dialogue_request"] = {
			"dialogue_id": "tutorial_blackjack_dealer_reprieve",
			"node_id": "warning",
			"queue_key": "tutorial_intervention:peek_reprieve",
			"source_kind": "tutorial_intervention",
			"speaker": dealer_name,
		}
	result["blackjack_watched_peek"] = true
	result["blackjack_confiscated_bet"] = confiscated_bet
	result["blackjack_coolers_cufflinks_broke"] = cufflinks_broke
	result["blackjack_pit_boss_watched"] = pit_boss_watched
	result["blackjack_pit_boss_heat_bonus"] = pit_boss_heat_bonus
	result["dealer_caught_cheat"] = true
	result["defer_bankroll_zero_failure"] = true
	if tutorial_practice_protected:
		result["preserve_surface_ui_state"] = true
		result["blackjack_surface_ui_state"] = session.duplicate(true)
	else:
		result["blackjack_surface_ui_state"] = {}
	_apply_blackjack_authority_result(run_state, result, rng)
	return result


func _apply_blackjack_authority_result(run_state: RunState, result: Dictionary, rng: RngStream) -> void:
	result["blackjack_proposal_requires_apply"] = true


func _base_suspicion_for_applied_cap(desired_applied_heat: int, run_state: RunState) -> int:
	desired_applied_heat = maxi(0, desired_applied_heat)
	if run_state == null or desired_applied_heat <= 0:
		return desired_applied_heat
	for candidate in range(desired_applied_heat, -1, -1):
		if run_state.alcohol_adjusted_suspicion_delta(candidate) <= desired_applied_heat:
			return candidate
	return 0


func _blackjack_shoe_status_text(surface_state: Dictionary) -> String:
	var shoe_status := "shoe %d" % int(surface_state.get("shoe_remaining", 0))
	if bool(surface_state.get("between_hands_count_visible", false)):
		shoe_status += "   YOUR COUNT %+d" % int(surface_state.get("between_hands_recorded_running_count", 0))
	elif bool(surface_state.get("counting_enabled", false)):
		shoe_status += "   YOUR COUNT %+d" % int(surface_state.get("recorded_running_count", 0))
	return shoe_status


func _draw_bet_stack(surface, state: Dictionary, lit: bool) -> void:
	var view: Dictionary = state.chip_view.duplicate()
	view.lit = lit
	ChipSwap.draw(surface, view, Salon.WAGER, "blackjack_stack", state.get("chip_denominations", []), _chip_color)
	surface.surface_label("BET  %d" % int(view.amount), Salon.WAGER + Vector2(92, 3), 11, Salon.GOLD)
	if view.live:
		surface.surface_label_centered("LIGHT ON YOUR CHIPS" if lit else "MOVE CHIPS  +%d HEAT" % int(view.heat), Rect2(Salon.WAGER + Vector2(-214, -10), Vector2(124, 16)), 9, Salon.ROSE if lit else Salon.MINT)


# The count, how rich the shoe is, and the bet that goes with it.
func _draw_count_board(surface, state: Dictionary) -> void:
	var view: Dictionary = state.get("chip_view", {})
	var advice: Dictionary = view.get("advice", {})
	if advice.is_empty():
		return
	var box := Rect2(772, 118, 116, 112)
	Salon.panel(surface, box)
	var rich := float(advice["true"])
	var paint := Salon.GOLD if rich >= 1.0 else Salon.GLASS if rich <= -1.0 else Salon.IVORY
	surface.surface_label_centered("YOUR COUNT", Rect2(box.position + Vector2(0, 5), Vector2(116, 14)), 9, Salon.MINT)
	surface.surface_label_centered("0" if int(advice.count) == 0 else "%+d" % int(advice.count), Rect2(box.position + Vector2(0, 16), Vector2(116, 32)), 26, paint)
	# Five lamps. One lights for each unit the shoe is worth.
	for i in 5:
		var lamp := box.position + Vector2(22 + i * 18, 56)
		surface.draw_circle(lamp, 6.0, Salon.INK, true, -1.0, true)
		surface.draw_circle(lamp, 4.4, Salon.GOLD if i < int(advice.units) else Color("#3a2c3a"), true, -1.0, true)
		if i < int(advice.units):
			surface.draw_circle(lamp, 9.0, Color(Salon.GOLD, 0.16), true, -1.0, true)
	surface.surface_label_centered("Per deck  %+.1f" % rich, Rect2(box.position + Vector2(0, 65), Vector2(116, 14)), 9, Salon.IVORY)
	var gap := int(advice.target) - int(view.amount)
	var key := Rect2(box.position + Vector2(7, 81), Vector2(102, 25))
	if view.live:
		var cue := "SLIP CHIPS ON" if gap > 0 and int(view.up) != int(view.amount) else "SHAVE THE BET" if gap < 0 and int(view.down) != int(view.amount) else "BET IS RIGHT"
		surface.surface_label_centered(cue, key, 11, Salon.GOLD if gap > 0 else Salon.GLASS if gap < 0 else Salon.IVORY)
	elif state.get("can_deal", false):
		_salon_key(surface, key, "BET  %d" % int(advice.target) if gap != 0 else "BET IS RIGHT", "blackjack_count_bet", gap != 0, Salon.GOLD, 0, gap != 0)


func _draw_dealer_station(surface, surface_state: Dictionary, ending: String = "", progress: float = 0.0) -> void:
	var boss := bool(surface_state.get("boss_duel_active", false))
	var dealing := bool(surface.surface_animation_active(DEAL_ANIMATION_CHANNEL))
	var live := bool(surface_state.get("peek_available", false)) and not dealing
	if boss:
		DuelTable.chair(surface)
		DuelTable.shoe(surface, DUEL_SHOE_POS, int(surface_state.get("shoe_remaining", 0)))
	surface.live(_draw_dealer.bind(surface, surface_state, dealing, live, ending, progress))
	var cards := _draw_array_view(surface_state.get("dealer", []))
	if boss:
		_draw_card_row_for_table(surface, surface_state, cards, DealerSight.DUEL_ROW, "dealer", 0, DEALER_CARD_SCALE)
		if not dealing:
			surface.live(_draw_rourke_tell.bind(surface, surface_state))
			var turn := Peek.turn_progress(surface_state, Peek.now(surface, surface_state), surface.reduce_motion)
			if turn >= 1.0 and cards.size() >= 2 and not cards.any(func(c): return c.get("hidden", false)):
				var total := _hand_total(cards)
				var score := "BUST  %d" % total if total > 21 else "ROURKE  %d" % total
				# After a Peek the original tell can still be held on the right.
				var slot := Rect2(465, 167, 82, 24) if cards.size() == 2 else Rect2(603, 185, 112, 24)
				surface.surface_label_centered(score, slot, 13, Salon.IVORY)
	else:
		Salon.tray(surface)
		Salon.shoe(surface, surface_state, surface_state.get("can_deal", false) and not surface.surface_action_is_blocked("blackjack_deal"))
		_draw_salon_row(surface, surface_state, "dealer", 0, [] if drawn_swept else cards)
	if live:
		surface.live(func() -> void: Salon.hole_sight(surface, surface_state, drawn_focus))


func _draw_dealer(surface, surface_state: Dictionary, dealing: bool, live: bool, ending: String, progress: float) -> void:
	var focus := drawn_focus
	var profile: Dictionary = surface_state.get("dealer_profile", {}) if typeof(surface_state.get("dealer_profile", {})) == TYPE_DICTIONARY else {}
	var blink := bool(focus.get("blink", false))
	var eye_offset := float(focus.get("eye_offset", 0.0))
	var idle := TableVisualsScript._surface_clock(surface) + float(int(profile.get("blink_offset", 0))) / 1000.0
	var boss := bool(surface_state.get("boss_duel_active", false))
	Salon.spotlight(surface, focus, live)
	draw_dealer_character_style.clear()
	var dealer_scale := 1.06
	if boss:
		var model := _draw_dict_view(surface_state.get("boss_character", {}))
		_apply_duel_model(draw_dealer_character_style, model)
		draw_dealer_character_style["identity"] = "rourke_pit_boss"
		draw_dealer_character_style["role"] = "pit_boss"
		# Keep his hair below the stack strip and his hands above the cards.
		var rise := smoothstep(0.0, 0.42, progress) if ending == "walk_out_clean" else 0.0
		dealer_scale = 1.14 + 0.06 * rise
	else:
		draw_dealer_character_style["name"] = str(surface_state.get("dealer_name", "Dealer"))
		draw_dealer_character_style["skin"] = Color("#d8b18a")
		draw_dealer_character_style["hair"] = Color("#2a1a25")
		draw_dealer_character_style["jacket"] = Color("#1b2230")
		draw_dealer_character_style["accent"] = Salon.GOLD.lerp(Salon.MINT, smoothstep(0.95, 1.65, absf(eye_offset)))
		draw_dealer_character_style["role"] = "dealer"
	var dealer_pose := "watching"
	if _blackjack_between_hand_cast_active(surface_state) and not boss:
		var dealer_motion := _blackjack_between_hand_character_motion(idle, float(int(profile.get("blink_offset", 0))) / 3700.0)
		dealer_pose = ["counter_tap", "card_check", "wrist_check"][int(dealer_motion.get("gesture_index", 0))]
		draw_dealer_character_style["body_bob"] = float(dealer_motion.get("body_bob", 0.0))
		draw_dealer_character_style["head_x"] = float(dealer_motion.get("head_x", 0.0))
		draw_dealer_character_style["head_y"] = float(dealer_motion.get("head_y", 0.0))
		draw_dealer_character_style["gesture_amount"] = float(dealer_motion.get("gesture_amount", 0.0))
		draw_dealer_character_style["gesture_side"] = int(dealer_motion.get("gesture_side", 0))
	draw_dealer_character_style["pose"] = dealer_pose
	draw_dealer_character_style["eye_offset"] = eye_offset
	draw_dealer_character_style["blink"] = blink
	draw_dealer_character_style["holding_card"] = dealing and not boss
	draw_dealer_character_style["uniform_accent"] = str(profile.get("uniform_accent", ""))
	draw_dealer_character_style["formal"] = not boss
	draw_dealer_character_style["head_x"] = float(draw_dealer_character_style.get("head_x", 0.0)) + eye_offset
	draw_dealer_character_style["sway_amount"] = 0.8
	var foot := Vector2(450 + eye_offset, 156 if boss else 120)
	if boss:
		var style := draw_dealer_character_style
		if not ending.is_empty():
			BackRoom.closing_pose(style, ending, progress)
		elif not dealing and surface_state.get("can_deal", false) and surface_state.get("boss_at_stake") == 0 \
				and not surface_state.get("boss_can_challenge", false) and not surface.reduce_motion:
			BackRoom.habit_pose(style, _blackjack_between_hand_character_motion(idle), foot, dealer_scale)
		else:
			_rourke_reach(surface, surface_state, dealing, style)
	TableVisualsScript._draw_table_character(surface, draw_dealer_character_style, foot, dealer_scale, idle)
	if boss:
		BackRoom.habit_prop(surface, draw_dealer_character_style)


func _apply_duel_model(style: Dictionary, model: Dictionary) -> void:
	for key in ["skin", "hair", "jacket", "accent"]:
		if model.has(key + "_color"):
			style[key] = Color(model[key + "_color"])
	style["silhouette"] = model.get("silhouette", "coat")


func _draw_table_patrons(surface, surface_state: Dictionary) -> void:
	var patrons: Array = surface_state.get("patrons", []) if typeof(surface_state.get("patrons", [])) == TYPE_ARRAY else []
	for i in range(patrons.size()):
		if typeof(patrons[i]) == TYPE_DICTIONARY:
			var tell_active := _patron_tell_active(surface, patrons[i])
			surface.surface_still("patron %d" % i, _draw_table_patron.bind(surface, surface_state, i, patrons[i], tell_active), [tell_active, drawn_swept])


func _patron_phase(surface, patron: Dictionary) -> float:
	var patron_clock := TableVisualsScript._surface_clock(surface) + float(int(patron.get("animation_offset", 0))) / 1000.0
	return fmod(patron_clock / 2.2, 1.0)


func _patron_tell_active(surface, patron: Dictionary) -> bool:
	if not bool(patron.get("watching_player", false)):
		return false
	var phase := _patron_phase(surface, patron)
	return int(patron.get("active_snitch_risk", 0)) >= int(patron.get("snitch_threshold", 30)) or (phase > 0.58 and phase < 0.82)


func _draw_table_patron(surface, surface_state: Dictionary, i: int, patron: Dictionary, tell_active: bool) -> void:
	surface.live(_draw_patron_character.bind(surface, surface_state, i, patron))
	var base_pos := _patron_seat_position(i)
	var watching := bool(patron.get("watching_player", false))
	var covered := bool(patron.get("covered", false))
	var accent := C_PINK if watching else C_TEAL if covered else C_SOFT
	Salon.guest(surface, surface_state, patron, i, base_pos, accent, tell_active)
	var cards: Array = [] if drawn_swept else patron.get("cards", [])
	_draw_salon_row(surface, surface_state, "patron", i, cards)
	var event := _patron_active_action_event(surface, surface_state, i)
	if not event.is_empty():
		_draw_patron_move_badge(surface, base_pos + Vector2(-33, 61), patron, event)
	elif not cards.is_empty() and _hand_cards_revealed_for_deal(surface, surface_state, "patron", i, cards):
		var total := _hand_total(cards)
		var label := "%d  %s" % [total, str(patron.get("hand_action_label", "")).to_upper().left(10)]
		surface.surface_label_centered(label, Rect2(base_pos + Vector2(-48, 61), Vector2(96, 18)), 10, Salon.ROSE if total > 21 else Salon.IVORY)


func _draw_patron_character(surface, surface_state: Dictionary, i: int, patron: Dictionary) -> void:
	var clock := TableVisualsScript._surface_clock(surface)
	var base_pos := _patron_seat_position(i)
	var patron_clock := clock + float(int(patron.get("animation_offset", 0))) / 1000.0
	var phase := fmod(patron_clock / 2.2, 1.0)
	var bob := sin(phase * PI * 2.0) * (2.0 if bool(patron.get("watching_player", false)) else 1.0)
	var lean := float(patron.get("lean", 0.0))
	var pos := base_pos + Vector2(lean, bob)
	var watching := bool(patron.get("watching_player", false))
	var covered := bool(patron.get("covered", false))
	var tell_active := _patron_tell_active(surface, patron)
	var accent := C_PINK if watching else C_TEAL if covered else C_SOFT
	draw_patron_character_style.clear()
	draw_patron_character_style["name"] = str(patron.get("name", "Seat"))
	draw_patron_character_style["skin"] = Color("#c49371")
	draw_patron_character_style["hair"] = TableVisualsScript._patron_hair_color(patron)
	draw_patron_character_style["jacket"] = TableVisualsScript._patron_jacket_color(patron)
	draw_patron_character_style["accent"] = accent
	draw_patron_character_style["role"] = "patron"
	draw_patron_character_style["seat_style"] = str(patron.get("seat_style", ""))
	var patron_pose := "covered" if covered else "snitch" if tell_active else "idle"
	if _blackjack_between_hand_cast_active(surface_state) and not covered and not tell_active:
		var patron_motion := _blackjack_between_hand_character_motion(patron_clock, float(i) * 0.37)
		patron_pose = ["chin_touch", "adjust_cuff", "rub_hands"][int(patron_motion.get("gesture_index", 0))]
		draw_patron_character_style["body_bob"] = float(patron_motion.get("body_bob", 0.0))
		draw_patron_character_style["head_x"] = float(patron_motion.get("head_x", 0.0))
		draw_patron_character_style["head_y"] = float(patron_motion.get("head_y", 0.0))
		draw_patron_character_style["gesture_amount"] = float(patron_motion.get("gesture_amount", 0.0))
		draw_patron_character_style["gesture_side"] = int(patron_motion.get("gesture_side", 0))
	draw_patron_character_style["pose"] = patron_pose
	draw_patron_character_style["eye_offset"] = -2.0 if covered else 2.0 if watching else 0.0
	draw_patron_character_style["blink"] = phase > 0.92
	draw_patron_character_style["holding_card"] = false
	draw_patron_character_style["silhouette"] = str(patron.get("silhouette", "coat"))
	draw_patron_character_style["identity"] = draw_patron_character_style["name"]
	draw_patron_character_style["name"] = ""
	draw_patron_character_style["formal"] = true
	TableVisualsScript._draw_table_character(surface, draw_patron_character_style, pos, 0.78, patron_clock)


func _blackjack_between_hand_cast_active(surface_state: Dictionary) -> bool:
	return bool(surface_state.get("between_hands", false)) or str(surface_state.get("phase", "")) == "betting"


func _blackjack_between_hand_character_motion(clock: float, phase_offset: float = 0.0) -> Dictionary:
	var gesture_clock := maxf(0.0, clock) / 2.8 + phase_offset
	var gesture_phase := fposmod(gesture_clock, 1.0)
	var breath_clock := maxf(0.0, clock) * 2.15 + phase_offset * TAU
	return {
		"body_bob": sin(breath_clock) * 1.35,
		"head_x": sin(breath_clock * 0.47) * 0.8,
		"head_y": sin(breath_clock + 0.72) * 0.9,
		"gesture_amount": sin(gesture_phase * PI),
		"gesture_index": posmod(int(floor(gesture_clock)), 3),
		"gesture_side": -1 if posmod(int(floor(gesture_clock)), 2) == 0 else 1,
	}


func surface_motion_signature(surface, surface_state: Dictionary) -> Dictionary:
	var clock := TableVisualsScript._surface_clock(surface)
	var dealer_motion := _blackjack_between_hand_character_motion(clock)
	var patron_signatures: Array = []
	var patrons: Array = surface_state.get("patrons", []) if typeof(surface_state.get("patrons", [])) == TYPE_ARRAY else []
	for patron_index in range(patrons.size()):
		if typeof(patrons[patron_index]) != TYPE_DICTIONARY:
			continue
		var patron: Dictionary = patrons[patron_index]
		var patron_clock := clock + float(int(patron.get("animation_offset", 0))) / 1000.0
		var motion := _blackjack_between_hand_character_motion(patron_clock, float(patron_index) * 0.37)
		patron_signatures.append([
			int(round(float(motion.get("body_bob", 0.0)) * 1000.0)),
			int(round(float(motion.get("head_x", 0.0)) * 1000.0)),
			int(round(float(motion.get("gesture_amount", 0.0)) * 1000.0)),
		])
	return {
		"between_hand_cast_active": _blackjack_between_hand_cast_active(surface_state),
		"dealer_motion": [
			int(round(float(dealer_motion.get("body_bob", 0.0)) * 1000.0)),
			int(round(float(dealer_motion.get("head_x", 0.0)) * 1000.0)),
			int(round(float(dealer_motion.get("gesture_amount", 0.0)) * 1000.0)),
		],
		"patron_motion": patron_signatures,
	}


func _patron_active_action_event(surface, surface_state: Dictionary, patron_index: int) -> Dictionary:
	if not surface.surface_animation_active(DEAL_ANIMATION_CHANNEL):
		return {}
	# _hand_timeline normalizes the events once for all seats, including replays.
	for event_value in _draw_array_view(surface_state.get("patron_action_events", [])):
		if event_value is not Dictionary:
			continue
		var event: Dictionary = event_value
		if int(event.get("patron_index", -1)) != patron_index:
			continue
		var start := float(event.get("delay_msec", 0))
		var duration := float(event.get("duration_msec", PATRON_DECISION_HIGHLIGHT_MSEC))
		if surface.surface_passed(DEAL_ANIMATION_CHANNEL, start) and not surface.surface_passed(DEAL_ANIMATION_CHANNEL, start + duration, true):
			var elapsed_msec := float(surface.surface_elapsed(DEAL_ANIMATION_CHANNEL)) * 1000.0
			var progress := clampf((elapsed_msec - start) / maxf(1.0, duration), 0.0, 1.0)
			return event.merged({"progress": progress}, true)
	return {}


func _draw_patron_move_badge(surface, pos: Vector2, patron: Dictionary, active_event: Dictionary) -> void:
	var label := str(active_event.get("label", patron.get("hand_action_label", "")))
	if label.is_empty():
		return
	var reason := str(active_event.get("reason", patron.get("hand_action_reason", "")))
	var action := str(active_event.get("action", patron.get("hand_action", "")))
	var peek_informed := bool(active_event.get("peek_informed", patron.get("hand_peek_informed", false)))
	var active := not active_event.is_empty()
	var accent := C_YELLOW if peek_informed else C_TEAL if action == "hit" else C_CYAN
	var pulse := 0.26 + absf(sin(TableVisualsScript._surface_clock(surface) * 5.2)) * 0.12 if active else 0.10
	var rect_width := 76.0 if peek_informed else 58.0
	var rect := Rect2(pos, Vector2(rect_width, 18))
	TableVisualsScript._draw_neon_panel(surface, rect, accent, pulse)
	surface.surface_label(label.left(10), rect.position + Vector2(6, 12), 8, accent)
	if active and not reason.is_empty():
		surface.surface_label(reason.left(17), rect.position + Vector2(4, -4), 7, C_SOFT)


func _draw_player_station(surface, state: Dictionary) -> void:
	DuelTable.rack(surface, int(state.boss_player_stack), true)
	DuelTable.rack(surface, int(state.boss_rourke_stack), false)
	var stake := int(state.boss_at_stake)
	if stake > 0:
		_draw_chip_stack(surface, Vector2(268, 261), _chip_stack_for_stake(stake, _chip_denominations({})), 0.8)
		surface.surface_label_centered("BET  %d" % stake, Rect2(222, 279, 92, 18), 12, Salon.GOLD)
	var hands := _salon_hands(state)
	if hands.is_empty():
		surface.surface_label_centered("B L A C K J A C K", Rect2(308, 251, 284, 23), 15, Salon.GOLD)
		surface.surface_label_centered("P R I V A T E    T A B L E", Rect2(308, 275, 284, 18), 10, Salon.IVORY)
		return
	# Splits are unavailable at this table. Use the settled hand until Deal.
	var hand: Dictionary = hands[0]
	var cards := _draw_array_view(hand.get("cards", []))
	_draw_card_row_for_table(surface, state, cards, _player_hand_base_position(0), "player", 0, PLAYER_CARD_SCALE)
	if not _hand_cards_revealed_for_deal(surface, state, "player", 0, cards):
		return
	var info := _hand_total_info(cards)
	var value := str(info.total)
	if int(info.total) > 21:
		value = "BUST  " + value
	elif int(info.total) == 21 and cards.size() == 2:
		value = "BLACKJACK"
	elif info.soft:
		value = "SOFT  " + value
	var title := "DOUBLED" if hand.get("doubled", false) else "YOUR HAND"
	var paint := Salon.ROSE if int(info.total) > 21 else Salon.MINT
	if state.player_hands.is_empty() and not _settlement_reveal_waiting(surface, state):
		var delta := int(state.last_result.get("round_net_delta", 0))
		title = "LAST HAND  ·  " + value
		value = "%+d CHIPS" % delta if delta != 0 else "EVEN"
		paint = Salon.MINT if delta > 0 else Salon.ROSE if delta < 0 else Salon.GOLD
	DuelTable.hand_score(surface, title, value, paint)


func _draw_blackjack_table_notice(surface, surface_state: Dictionary) -> void:
	var notice := str(surface_state.get("table_notice", ""))
	if _settlement_reveal_waiting(surface, surface_state):
		notice = "The dealer is finishing the hand."
	elif not str(surface_state.get("deal_animation_id", "")).is_empty() \
			and not _deal_animation_event_array(surface_state.get("deal_animation_events", [])).is_empty() \
			and surface.surface_animation_active(DEAL_ANIMATION_CHANNEL):
		notice = "Let the cards finish moving before choosing the next play."
	if not surface_state.get("boss_duel_active", false):
		if notice.is_empty():
			notice = str(surface_state.get("active_hand_status", ""))
		if not notice.is_empty():
			var hint := "" if surface.surface_animation_active(DEAL_ANIMATION_CHANNEL) else Salon.control_hint(surface, surface_state)
			surface.surface_label_centered(notice.left(106) if hint.is_empty() else hint, Rect2(18, 318, 864, 21), 11, Salon.IVORY if hint.is_empty() else Salon.GOLD)
		return
	if notice == surface_state.get("boss_call_result", ""):
		notice = ""
	if Peek.held(surface_state, Peek.now(surface, surface_state)) >= 0:
		notice = "Release when the eye closes. Back cancels." if surface.captured_surface_keyboard else "Release when the eye closes. Drag off to cancel."
	elif notice.is_empty():
		if surface_state.get("can_deal", false):
			notice = str(surface_state.get("last_result", {}).get("summary", ""))
			if notice.is_empty():
				notice = "Tap either stack to see how the final margin decides your fate."
		elif surface_state.get("settle_available", false):
			notice = "Settle to compare hands."
		else:
			notice = "Hit for a card or Stand to finish your hand."
	surface.surface_label_centered(notice, DuelTable.NOTICE, 12, Salon.IVORY)


func _draw_blackjack_round_timer(surface, surface_state: Dictionary) -> void:
	TableVisualsScript.draw_round_timer_panel(surface, surface_state.get("table_round_timer", {}), Rect2(745, 315, 112, 25), Salon.GOLD)


func _draw_side_bet_felt(surface, surface_state: Dictionary) -> void:
	var side_bets: Array = _draw_array_view(surface_state.get("side_bets_available", []))
	var active: Array = _draw_array_view(surface_state.get("side_bets_active", []))
	var stakes: Dictionary = _draw_dict_view(surface_state.get("side_bet_stakes", {}))
	if surface_state.get("boss_duel_active", false):
		return
	var counting := bool(surface_state.get("counting_enabled", false))
	surface.surface_label("OPTIONAL BETS", Vector2(308, 367), 11, Salon.GOLD)
	_salon_key(surface, Rect2(458, 353, 99, 20), "COUNT ON" if counting else "COUNT OFF", "blackjack_count_toggle", true, Salon.MINT, 0, counting)
	var count := mini(side_bets.size(), BLACKJACK_MAX_SIDE_BETS + 1)
	if count == 0:
		surface.surface_label_centered("No side bets at this table", Rect2(302, 380, 259, 30), 11, Salon.IVORY)
		return
	var width := 256.0 / count
	for i in range(count):
		var bet: Dictionary = side_bets[i]
		var id := str(bet.get("id", ""))
		var selected := active.has(id)
		var enabled := bool(bet.get("surface_enabled", surface_state.get("can_change_side_bets", false)))
		var box := Rect2(306 + i * width, 379, width - 6, 36)
		var label := str(bet.get("label", id)).left(11 if count == 3 else 16)
		var ink := Salon.GOLD if selected else Salon.IVORY
		var hover := bool(surface.surface_region_hovered("blackjack_side_bet", i)) or bool(surface.surface_has_button_focus("blackjack_side_bet", i))
		Salon.key(surface, box, "", ink, enabled, selected, hover)
		var text_ink := Salon.INK if enabled and (selected or hover) else ink
		surface.surface_label_centered_plain(label, Rect2(box.position, Vector2(box.size.x, 21)), 10, text_ink)
		var stake := PlayerTextScript.format_currency_amount(_blackjack_surface_currency(surface_state), int(stakes.get(id, 1)), true)
		surface.surface_label_centered_plain(("* " if selected else "") + stake, Rect2(box.position + Vector2(0, 18), Vector2(box.size.x, 15)), 9, text_ink)
		if enabled:
			surface.surface_add_focusable_hit(box, "blackjack_side_bet", i)


func _draw_side_bet_rule_overlay(surface, surface_state: Dictionary) -> void:
	var side_bets: Array = _draw_array_view(surface_state.get("side_bets_available", []))
	if side_bets.is_empty():
		return
	var target_index := -1
	for i in range(mini(side_bets.size(), BLACKJACK_MAX_SIDE_BETS + 1)):
		if bool(surface.surface_region_hovered("blackjack_side_bet", i)):
			target_index = i
			break
	if target_index < 0 or target_index >= side_bets.size():
		return
	var target: Dictionary = side_bets[target_index]
	var bet_id := str(target.get("id", ""))
	var active: Array = _draw_array_view(surface_state.get("side_bets_active", []))
	var selected := active.has(bet_id)
	var accent := Salon.GOLD if selected else Salon.MINT
	var rect := Rect2(236, 202, 428, 108)
	Salon.panel(surface, rect)
	surface.draw_rect(rect.grow(1), Color(0.0, 0.0, 0.0, 0.22), false, 1)
	surface.surface_label("SIDE BET RULES", rect.position + Vector2(12, 15), 9, C_SOFT)
	surface.surface_label(str(target.get("label", bet_id)).to_upper().left(28), rect.position + Vector2(12, 31), 14, accent)
	surface.surface_label(str(target.get("summary", "")).left(54), rect.position + Vector2(12, 47), 8, C_SOFT)
	var rules: Array = _draw_array_view(target.get("rules", _side_bet_definition(bet_id).get("rules", [])))
	var payouts: Array = _draw_array_view(target.get("payouts", _side_bet_definition(bet_id).get("payouts", [])))
	var y := rect.position.y + 64.0
	for i in range(mini(rules.size(), 2)):
		surface.surface_label("- %s" % str(rules[i]).left(58), Vector2(rect.position.x + 14.0, y), 8, C_WHITE)
		y += 12.0
	var payout_text := ", ".join(payouts).left(72)
	if not payout_text.is_empty():
		surface.surface_label("PAYS: %s" % payout_text, Vector2(rect.position.x + 14.0, rect.position.y + rect.size.y - 10.0), 8, C_YELLOW)


func _draw_chip_rack(s, state: Dictionary) -> void:
	var blocked := bool(state.get("wager_blocked", false))
	var enabled := (blocked or bool(state.get("can_deal", false))) and not bool(s.surface_action_is_blocked("blackjack_deal"))
	var currency := _blackjack_surface_currency(state)
	var amount := int(state.get("minimum_wager", 1)) if blocked else int(state.get("selected_stake", 1))
	if not enabled:
		# Slipped chips change the bet on this hand, not the table's chosen stake.
		amount = int(state.get("chip_view", {}).get("amount", amount))
	s.surface_label("YOUR BET" if enabled else "IN PLAY", Vector2(20, 363), 10, Salon.GOLD)
	s.surface_label(("MIN   " if blocked else "") + PlayerTextScript.format_currency_amount(currency, amount, true), Vector2(84, 363), 11, Salon.IVORY)
	var chips: Array = state.get("chip_denominations", [])
	var spacing := minf(41.0, 142.0 / maxi(1, chips.size() - 1))
	for i in range(chips.size()):
		var p := Vector2(32 + spacing * i, 387)
		var value := int(chips[i])
		var hot := bool(s.surface_region_hovered(BLACKJACK_WAGER_PLACE_GESTURE, i))
		Salon.chip(s, p, value, minf(14, spacing * 0.41), _chip_color(value), hot and enabled)
		if enabled and not blocked:
			s.surface_add_drag_hit(Rect2(p - Vector2(13, 16), Vector2(26, 30)), BLACKJACK_WAGER_PLACE_GESTURE, i)
		_salon_key(s, Rect2(p + Vector2(-10, 16), Vector2(20, 14)), "-", "blackjack_remove_chip", enabled, Salon.IVORY, i)
	_salon_key(s, Rect2(193, 355, 45, 26), "CLEAR", "blackjack_clear_bet", enabled)
	_salon_key(s, Rect2(242, 355, 40, 26), "MAX", "blackjack_max_bet", enabled, Salon.GOLD)
	_salon_key(s, Rect2(193, 388, 45, 26), "UNDO", "blackjack_undo_bet", enabled)
	var previous := int(state.get("last_result", {}).get("main_stake", 0)) > 0
	_salon_key(s, Rect2(242, 388, 40, 26), "REBET", "blackjack_repeat_bet", enabled and previous, Salon.MINT)


func _salon_key(s, box: Rect2, label: String, action: String, enabled: bool, ink: Color = Salon.IVORY, i: int = 0, selected: bool = false) -> void:
	var hover := bool(s.surface_region_hovered(action, i)) or bool(s.surface_has_button_focus(action, i))
	Salon.key(s, box, label, ink, enabled, selected, hover)
	if enabled:
		s.surface_add_focusable_hit(box, action, i)


func _draw_table_actions(s, state: Dictionary, focus: Dictionary) -> void:
	if bool(state.get("table_barred", false)):
		s.surface_label("TABLE CLOSED", Vector2(600, 373), 15, Salon.ROSE)
		s.draw_multiline_string(s.get_theme_default_font(), Vector2(600, 388), str(state.get("barred_reason", "")), HORIZONTAL_ALIGNMENT_LEFT, 278, 10, 3, Salon.IVORY)
		return
	var ready := not bool(s.surface_animation_active(DEAL_ANIMATION_CHANNEL))
	var default_action := "blackjack_deal" if state.get("can_deal", false) else BLACKJACK_SETTLE_ACTION if state.get("settle_available", false) else "blackjack_stand"
	s.surface_set_button_focus_default(default_action)
	Salon.peek_controls(s, state, focus, ready)
	var distractions: Array = state.get("distractions", [])
	for i in range(mini(3, distractions.size())):
		var label := str(distractions[i].get("label", "Distract"))
		var width := 205.0 / mini(3, distractions.size())
		_salon_key(s, Rect2(682 + i * width, 282, width - 4, 25), label, "blackjack_distraction", true, Salon.MINT, i)
	if state.get("can_deal", false) or state.get("wager_blocked", false):
		var enable := bool(state.get("can_deal", false)) and not bool(s.surface_action_is_blocked("blackjack_deal"))
		var amount := PlayerTextScript.format_currency_amount(_blackjack_surface_currency(state), int(state.get("total_wager_cost", 0)), true)
		var label := "DEAL    " + amount if enable else "BELOW MINIMUM" if state.get("wager_blocked", false) else "SETTLING"
		_salon_key(s, Rect2(586, 358, 292, 53), label, "blackjack_deal", enable, Salon.GOLD, 0, enable)
		return
	_salon_key(s, Rect2(583, 356, 96, 29), "HIT", "blackjack_hit", ready and state.get("can_hit", false), Salon.MINT)
	_salon_key(s, Rect2(686, 356, 110, 29), "STAND", "blackjack_stand", ready and state.get("can_stand", false), Salon.IVORY)
	_salon_key(s, Rect2(803, 356, 79, 29), "DOUBLE", "blackjack_double", ready and state.get("can_double", false), Salon.GOLD)
	_salon_key(s, Rect2(583, 391, 96, 29), "SPLIT", "blackjack_split", ready and state.get("can_split", false), Salon.GOLD)
	if not ready or not state.get("peek_available", false):
		Salon.key(s, Peek.BUTTON, "READ" if state.get("dealer_hole_visible", false) else "PEEK", Salon.MINT, false, false, false)
	if state.get("settle_available", false):
		_salon_key(s, Rect2(803, 391, 79, 29), "SETTLE", BLACKJACK_SETTLE_ACTION, ready, Salon.GOLD)
	else:
		_salon_key(s, Rect2(803, 391, 79, 29), "SURRENDER", "blackjack_surrender", ready and state.get("can_surrender", false), Salon.ROSE)


func _door_hand_amount(surface, state: Dictionary) -> float:
	if state.boss_hand_number != state.boss_hand_limit or state.get("boss_outcome_started_msec") != null or state.get("boss_practice_over", false):
		return 0.0
	if state.get("can_deal", false):
		if surface.reduce_motion:
			return 1.0
		var elapsed := float(surface.surface_presentation_time_msec()) - float(state.get("payout_started_msec", 0))
		return smoothstep(0.0, 480.0, elapsed)
	if not surface.reduce_motion and str(state.get("deal_animation_id", "")).contains(":initial:"):
		return 1.0 - smoothstep(0.0, 0.26, float(surface.surface_elapsed(DEAL_ANIMATION_CHANNEL)))
	return 0.0


func _rourke_outcome_progress(surface, state: Dictionary) -> float:
	if surface.reduce_motion:
		return 1.0
	return clampf((float(surface.surface_simulation_time_msec()) - float(state.boss_outcome_started_msec)) / 2000.0, 0.0, 1.0)


func _draw_rourke_outcome(surface, ending: String, progress: float) -> void:
	if ending == "walk_out_clean":
		BackRoom.brass_key(surface, progress)
	elif ending == "shown_the_door":
		var pull := smoothstep(0.18, 0.78, progress)
		for i in range(8):
			var start := Vector2(285 + 20 * (i % 4), 203 + 24 * floori(i / 4.0))
			var finish := Vector2(307 + 20 * i, 158)
			var chip := start.lerp(finish, pull) if i < 4 else start
			_draw_casino_chip(surface, chip, 5, 10.0, 1.0, false)


func _rourke_miss_elapsed(surface, state: Dictionary) -> float:
	var started := int(state.get("boss_miss_started_msec", -1))
	return maxf(0.0, float(surface.surface_simulation_time_msec()) - started) if started >= 0 else INF


func _draw_challenge_result(surface, state: Dictionary) -> void:
	var cards := _draw_array_view(state.get("boss_evidence", []))
	for i in range(cards.size()):
		Salon.card(surface, cards[i], DUEL_SHOE_POS + Vector2(89 + 22 * i, 40), 0.52)
	if state.has("boss_miss_started_msec") and not surface.reduce_motion:
		var elapsed := _rourke_miss_elapsed(surface, state)
		if elapsed < PAYOUT_ANIMATION_DURATION_MSEC:
			_draw_payout_chips(surface, -int(state.boss_miss_cost), elapsed, true)


func _draw_rourke_duel_hud(surface, state: Dictionary) -> void:
	match str(state.boss_table_detail):
		"terms":
			surface.surface_set_button_focus_default(ROURKE_TERMS_ACTION, 1 if surface.surface_has_button_focus(ROURKE_TERMS_ACTION, 1) else 0)
		"challenges":
			surface.surface_set_button_focus_default(ROURKE_HELP_ACTION)
		_:
			surface.surface_set_button_focus_default(str(state.boss_primary_action))
	DuelTable.header(surface, state, _settlement_reveal_waiting(surface, state), ROURKE_TERMS_ACTION)


func _rourke_reach(surface, state: Dictionary, dealing: bool, style: Dictionary) -> void:
	var packet := DUEL_SHOE_POS + Vector2(15, 13)
	var corner := DealerSight.DUEL_HOLE.end - Vector2(1, 7)
	var amount := 1.0
	var target := packet
	if dealing:
		var elapsed := float(surface.surface_elapsed(DEAL_ANIMATION_CHANNEL)) * 1000.0
		amount = 0.0
		for event: Dictionary in _surface_deal_animation_events(state):
			var age := elapsed - float(event.delay_msec)
			var flip: bool = event.label == "hole reveal"
			var release := float(event.duration_msec) * (0.65 if flip else 0.05)
			var reach := smoothstep(-125.0, 0.0, age) * (1.0 - smoothstep(release, float(event.duration_msec), age))
			if reach > amount or surface.reduce_motion:
				amount = 1.0 if surface.reduce_motion else reach
				target = corner if flip else packet
				if surface.reduce_motion:
					break
	elif not surface.reduce_motion and _rourke_miss_elapsed(surface, state) < 650:
		style["tapping"] = true
		var seconds := _rourke_miss_elapsed(surface, state) * 0.001
		amount = maxf(0.0, 1.0 - absf(seconds - 0.18) * 7.0) + maxf(0.0, 1.0 - absf(seconds - 0.50) * 7.0)
		target = Vector2(489, 163)
	elif state.get("boss_tell_id") == "deck_stack":
		var beat := fmod(TableVisualsScript._surface_clock(surface), 2.6)
		var press := maxf(0.0, 1.0 - absf(beat - 0.30) * 10.0) + maxf(0.0, 1.0 - absf(beat - 0.66) * 10.0)
		target.y += 5.0 if surface.reduce_motion else press * 6.0
	elif state.get("boss_tell_id") == "hole_swap":
		target = corner
	elif surface.reduce_motion and int(state.get("boss_at_stake", 0)) > 0:
		target = DUEL_SHOE_POS + Vector2(0, 32)
	else:
		return
	style["gesture_amount"] = amount
	style["gesture_side"] = 1
	style["gesture_target"] = target


func _draw_rourke_tell(surface, state: Dictionary) -> void:
	var caption := str(state.get("boss_tell", ""))
	if caption.is_empty():
		return
	var stacked: bool = state.get("boss_tell_id") == "deck_stack"
	var origin := DUEL_SHOE_POS + Vector2(55, 46) if stacked else DealerSight.DUEL_HOLE.end
	DuelTable.tell(surface, caption, origin, stacked)
	if draw_dealer_character_style.get("tapping", false):
		return
	match str(state.get("boss_tell_id", "")):
		"deck_stack":
			var hand: Vector2 = draw_dealer_character_style.gesture_target
			surface.draw_rect(Rect2(hand - Vector2(2, 2), Vector2(15, 5)), draw_dealer_character_style.skin)
		"hole_swap":
			var ring := DealerSight.DUEL_HOLE.end - Vector2(3, 2)
			surface.draw_rect(Rect2(ring - Vector2(10, 4), Vector2(15, 6)), draw_dealer_character_style.skin)
			surface.draw_rect(Rect2(ring - Vector2(2, 4), Vector2(4, 7)), C_YELLOW)
			var glint := Color("#ff466d")
			surface.draw_line(ring - Vector2(5, 0), ring + Vector2(5, 0), glint, 2)
			surface.draw_line(ring - Vector2(0, 4), ring + Vector2(0, 4), glint, 2)


func _draw_duel_room(surface, surface_state: Dictionary, door_hand: float, ending: String, outcome_progress: float) -> void:
	BackRoom.walls(surface, BJ_CONSOLE_Y)
	DuelTable.furniture(surface)
	surface.live(_draw_showdown_duel_room_staging.bind(surface, surface_state, door_hand, ending, outcome_progress))


func _draw_showdown_duel_room_staging(surface, surface_state: Dictionary, door_hand: float = 0.0, ending: String = "", outcome_progress: float = 0.0) -> void:
	var projection := _draw_dict_view(surface_state.get("showdown_duel_projection", {}))
	var room := _draw_dict_view(projection.get("room_state", {}))
	var clock := 0.0 if surface.reduce_motion else TableVisualsScript._surface_clock(surface)
	var progress := 1.0 if surface.reduce_motion else outcome_progress
	BackRoom.monitors(surface, str(room.get("crowd_state", "full")), clock)
	BackRoom.lamp(surface, clock, door_hand, ending != "taken_out_back" or progress < 0.3)
	BackRoom.ashtray(surface, clock)
	var crew := _draw_array_view(surface_state.get("boss_crew", []))
	for i in range(crew.size()):
		var actor: Dictionary = crew[i]
		var model := _draw_dict_view(actor.get("model", {}))
		var style := {
			"identity": actor.get("member_id", ""), "role": "crew", "seat_style": "jacket",
			"pose": actor.get("pose", "arms_folded"), "eye_offset": -1.5,
		}
		_apply_duel_model(style, model)
		var foot := Vector2(720 - (i % 3) * 31, 141 + floori(i / 3.0) * 14)
		TableVisualsScript._draw_table_character(surface, style, foot, 0.43 * float(model.get("scale", 1.0)), clock + i)
	BackRoom.doorway(surface, str(room.get("security_state", "low")), clock, door_hand, ending, progress)


func _draw_rourke_duel_actions(s, state: Dictionary, focus: Dictionary) -> void:
	for panel in [Rect2(12, 347, 552, 76), Rect2(576, 347, 312, 76)]:
		Salon.wash(s, panel, Color("#301926"), Salon.INK)
		Salon.rim(s, panel, Salon.BRASS)
	var ready := not bool(s.surface_animation_active(DEAL_ANIMATION_CHANNEL))
	var can_deal := bool(state.can_deal)
	var replay := bool(state.boss_practice_over)
	var settle := bool(state.settle_available)
	if not replay:
		var counting := bool(state.get("counting_enabled", false))
		DuelTable.action(s, Rect2(792, 350, 88, 26), "Count on" if counting else "Count off", "blackjack_count_toggle", Salon.MINT if counting else Salon.IVORY)
	if not can_deal:
		Salon.peek_controls(s, state, focus, ready)
	var title := "Play again" if replay else "Fixed bet" if can_deal else "Compare hands" if settle else "Your move"
	s.surface_label_centered(title, Rect2(581, 351, 105, 23), 12, Salon.GOLD)
	if can_deal:
		DuelTable.action(s, Rect2(584, 381, 296, 35), "Deal · Bet %d chips" % int(state.boss_ante), "blackjack_deal", Salon.GOLD, ready)
	elif settle:
		DuelTable.action(s, Rect2(584, 381, 296, 35), "Settle", BLACKJACK_SETTLE_ACTION, Salon.GOLD, ready)
	else:
		DuelTable.action(s, Rect2(584, 381, 68, 35), "Hit", "blackjack_hit", Salon.MINT, ready and state.can_hit)
		DuelTable.action(s, Rect2(659, 381, 68, 35), "Stand", "blackjack_stand", Salon.MINT, ready and state.can_stand)
		var double_label := "Double to %d chips" % int(state.boss_double_stake) if state.can_double else "Double unavailable"
		DuelTable.action(s, Rect2(734, 381, 146, 35), double_label, "blackjack_double", Salon.GOLD, ready and state.can_double)

	var feedback := str(state.boss_call_result)
	var help_open: bool = state.boss_table_detail == "challenges"
	if not feedback.is_empty():
		s.surface_label_centered("CHALLENGE USED", Rect2(22, 353, 370, 23), 11, Salon.GOLD)
		s.surface_label_centered(feedback, Rect2(22, 377, 370, 35), 16, Salon.IVORY)
	elif state.boss_can_challenge and ready:
		var rules := _draw_dict_view(state.boss_challenge_rules)
		var gain := mini(int(rules.get("correct_call_swing", 8)), int(state.boss_rourke_stack))
		var cost := mini(int(rules.get("false_call_cost", 6)), int(state.boss_player_stack))
		s.surface_label_centered("Saw something? You can challenge once this hand.", Rect2(19, 350, 297, 25), 11, Salon.GOLD)
		s.surface_label_centered("Correct +%d   ·   Miss −%d chips" % [gain, cost], Rect2(319, 350, 237, 25), 12, Salon.IVORY)
		var callouts := _draw_array_view(state.boss_callouts)
		for i in range(mini(callouts.size(), 2)):
			DuelTable.action(s, Rect2(21 + i * 185, 378, 179, 38), str(callouts[i].label), "blackjack_boss_callout", Salon.ROSE, true, i)
	else:
		s.surface_label_centered("READ ROURKE", Rect2(22, 356, 370, 23), 13, Salon.GOLD)
		s.surface_label_centered("Watch his hands at the shoe and the hidden card.", Rect2(22, 381, 370, 23), 12, Salon.IVORY)
	DuelTable.action(s, Rect2(397, 378, 159, 38), "Close help" if help_open else "How challenges work", ROURKE_HELP_ACTION, Salon.IVORY)


func _draw_rourke_table_detail(s, state: Dictionary) -> void:
	var detail := str(state.boss_table_detail)
	if detail.is_empty():
		return
	var help := detail == "challenges"
	var card := Rect2(17, 143 if help else 130, 303, 156 if help else 181)
	s.draw_rect(Rect2(card.position + Vector2(4, 6), card.size), Salon.SHADOW)
	Salon.wash(s, card, Color("#40202b"), Salon.INK)
	Salon.rim(s, card, Salon.GOLD)
	s.draw_rect(card.grow(-4), Salon.BRASS, false, 1)
	var heading := "READ ROURKE" if help else "BETS AND FINISH    ·    MARGIN %+d" % int(state.boss_margin)
	s.surface_label_centered(heading, Rect2(card.position + Vector2(10, 7), Vector2(283, 22)), 13, Salon.GOLD)
	s.draw_rect(Rect2(card.position + Vector2(15, 31), Vector2(273, 1)), Salon.BRASS)
	var lines: Array
	if help:
		var rules := _draw_dict_view(state.boss_challenge_rules)
		lines = [
			"Shoe · He squares the cards twice.",
			"Hidden card · His thumb lingers underneath.",
			"A right call stops the edge and wins up to %d chips." % int(rules.get("correct_call_swing", 8)),
			"A wrong call costs up to %d chips." % int(rules.get("false_call_cost", 6)),
			"You can keep playing without a challenge.",
		]
	else:
		var bands := _draw_dict_view(state.boss_finish_bands)
		var clean := int(bands.get("walk_out_clean_min", 12))
		var door := int(bands.get("shown_the_door_min", -8))
		var search := _draw_dict_view(state.boss_search_penalties)
		var search_chips := int(search.get("player", 0))
		var search_ante := int(search.get("forced_ante", 0))
		lines = [
			"Deal bets %d chips. Hit and Stand keep the bet." % int(state.boss_ante),
			"Double adds %d chips and draws one last card." % int(state.boss_ante),
			"Blackjack +%d. Payouts are stack-capped." % int(state.boss_bet_payouts.blackjack),
			"%+d or better · Cash out" % clean,
			"%+d to %+d · Leave with an uncashed rack" % [door, clean - 1],
			"Below %+d · Rourke wins" % door,
			"An empty stack ends the duel early.",
		]
		if search_chips > 0 or search_ante > 0:
			lines.append("Search · −%d starting chips and +%d per bet" % [search_chips, search_ante])
		var player_bonus := int(state.get("boss_player_bonus", 0))
		var rourke_bonus := int(state.get("boss_rourke_bonus", 0))
		if player_bonus > 0 or rourke_bonus > 0:
			lines.append("Opening bonus · You +%d · Rourke +%d" % [player_bonus, rourke_bonus])
	var line_height := 15 if lines.size() > 8 else 17
	for i in lines.size():
		var line := Rect2(card.position + Vector2(10, 34 + (22 if help else line_height) * i), Vector2(283, line_height))
		s.surface_label_centered(lines[i], line, 12, Salon.GOLD if not help and i in [3, 4, 5] else Salon.IVORY)


func _draw_basic_strategy_advice(surface, surface_state: Dictionary) -> void:
	var advice: Dictionary = _draw_dict_view(surface_state.get("basic_strategy_advice", {}))
	if not bool(advice.get("visible", false)):
		return
	var rect := Rect2(85, 149, 222, 55)
	Salon.wash(surface, rect, DuelTable.WINE, Salon.INK)
	Salon.rim(surface, rect, Salon.BRASS)
	surface.surface_label_centered("BASIC STRATEGY", Rect2(90, 151, 212, 14), 10, Salon.GOLD)
	surface.surface_label_centered(str(advice.get("label", "")).to_upper(), Rect2(90, 165, 212, 20), 15, Salon.MINT)
	surface.surface_label_centered(str(advice.get("summary", "")), Rect2(90, 185, 212, 16), 10, Salon.IVORY)


func _salon_hands(state: Dictionary) -> Array:
	var hands: Array = state.get("player_hands", [])
	return hands if not hands.is_empty() else state.get("last_result", {}).get("player_hands", [])


# The shuffle as it stands on the presentation clock, or nothing before it starts.
func _shuffle_show(surface, state: Dictionary) -> Dictionary:
	var show: Dictionary = state.get("shuffle", {})
	if show.is_empty():
		return {}
	show = show.merged({"at": int(state.get("payout_started_msec", 0)) + int(show.pause)}, true)
	return show if int(surface.surface_presentation_time_msec()) >= int(show.at) else {}


func _draw_shuffle(surface, state: Dictionary, show: Dictionary) -> void:
	var now := int(surface.surface_presentation_time_msec())
	if not Shuffle.active(show, now):
		return
	var hands := _salon_hands(state).size()
	var from := [Salon.position("dealer", 0, 0, 2, 1)]
	for i in hands:
		from.append(Salon.position("player", i, 0, 2, hands))
	for i in state.get("patrons", []).size():
		from.append(Salon.position("patron", i, 0, 2, 1, _patron_seat_position(i)))
	Shuffle.draw(surface, show, now, SHUFFLE_AREA, from, Vector2(716, 134), false)
	surface.surface_label_centered("NEW SHOE", Rect2(SHUFFLE_AREA.position + Vector2(0, 66), Vector2(SHUFFLE_AREA.size.x, 18)), 12, Salon.GOLD)


func _draw_salon_hands(surface, state: Dictionary) -> void:
	if drawn_swept:
		return
	var hands := _salon_hands(state)
	var settling := _settlement_reveal_waiting(surface, state)
	var results: Array = state.get("last_result", {}).get("hand_results", [])
	var waiting := bool(state.get("between_hands", false))
	for i in range(hands.size()):
		var hand: Dictionary = hands[i]
		var cards: Array = hand.get("cards", [])
		var active := not waiting and i == int(state.get("active_hand_index", 0))
		var center := Salon.position("player", i, 0, 2, hands.size()) + Vector2(41, -13)
		if active and hands.size() > 1:
			surface.draw_line(center + Vector2(-47, 11), center + Vector2(47, 11), Salon.MINT, 2)
		_draw_salon_row(surface, state, "player", i, cards)
		if not _hand_cards_revealed_for_deal(surface, state, "player", i, cards):
			continue
		var info := _hand_total_info(cards)
		var total := int(info.total)
		var label := "SOFT %d" % total if info.soft and total < 21 else str(total)
		if waiting and not settling and i < results.size():
			label += "  " + str(results[i].get("outcome", "")).replace("_", " ").to_upper()
		elif hand.get("surrendered", false):
			label += "  SURRENDER"
		elif total > 21:
			label += "  BUST"
		elif _is_natural_blackjack(hand):
			label += "  BLACKJACK"
		elif hand.get("doubled", false):
			label += "  DOUBLE"
		elif hand.get("stood", false):
			label += "  STAND"
		elif active:
			label = "YOU   " + label
		var ink := Salon.ROSE if total > 21 else Salon.GOLD if total == 21 else Salon.MINT if active else Salon.IVORY
		surface.surface_label_centered(label, Rect2(center - Vector2(55, 10), Vector2(110, 20)), 11 if label.length() > 10 else 14, ink)
	if hands.is_empty():
		var prompt := "Place your bet"
		if bool(state.get("wager_blocked", false)):
			prompt = "Minimum " + PlayerTextScript.format_currency_amount(_blackjack_surface_currency(state), int(state.get("minimum_wager", 1)), true)
		surface.surface_label_centered(prompt, Rect2(300, 225, 300, 28), 19, Salon.IVORY)
		surface.surface_label_centered("Tap a chip to add it, then press Deal", Rect2(298, 255, 304, 20), 11, Salon.GOLD)
	Salon.wager(surface, surface.surface_region_hovered(BLACKJACK_WAGER_PLACE_GESTURE))


func _draw_salon_row(s, state: Dictionary, zone: String, hand: int, cards: Array) -> void:
	if cards.is_empty():
		return
	var hands := _salon_hands(state).size()
	var seat := _patron_seat_position(hand)
	var scale := 0.91 if zone == "player" else DealerSight.DEALER_SCALE if zone == "dealer" else PATRON_CARD_SCALE
	var slide := func() -> float:
		return 1.0 if s.surface_passed(DEAL_ANIMATION_CHANNEL, 300) else smoothstep(0, 300, float(s.surface_elapsed(DEAL_ANIMATION_CHANNEL)) * 1000)
	var events: Array = _surface_deal_animation_events(state) if s.surface_animation_active(DEAL_ANIMATION_CHANNEL) else []
	var split := -1
	var added := -1
	for event in events:
		if event.label == "split slide":
			split = int(event.hand_index)
		if event.zone == zone and event.hand_index == hand and event.label == "hit card":
			added = int(event.card_index)
	for i in range(cards.size()):
		var at := Salon.position(zone, hand, i, cards.size(), hands, seat)
		if _card_waiting_for_deal_animation(s, state, zone, hand, i):
			# A hidden card stays on the cloth during the dealer's pause.
			if zone == "dealer" and i == 1:
				for event in events:
					if event.label == "hole reveal" and not s.surface_passed(DEAL_ANIMATION_CHANNEL, int(event.delay_msec)):
						Salon.card(s, {"hidden": true}, at, scale)
			continue
		if zone == "player" and split >= 0 and hand != split:
			var old_hand := hand if hand < split else hand - 1
			var old := Salon.position(zone, old_hand, i, cards.size(), hands - 1)
			at = old.lerp(at, slide.call())
		elif added > 0 and i < added:
			var old := Salon.position(zone, hand, i, added, hands, seat)
			at = old.lerp(at, slide.call())
		if zone == "dealer" and i == 1 and cards.size() == 2:
			s.live(func() -> void: Salon.hole_card(s, state, drawn_focus, cards[i]))
			continue
		Salon.card(s, cards[i], at, scale)
	if zone == "dealer" and _hand_cards_revealed_for_deal(s, state, zone, hand, cards):
		var hidden := cards.size() > 1 and bool(cards[1].get("hidden", false))
		if Peek.turn_progress(state, Peek.now(s, state), s.reduce_motion) < 1.0:
			return
		var total := _hand_total([cards[0]] if hidden else cards)
		s.surface_label_centered("%d + ?" % total if hidden else str(total), Rect2(328, 165, 70, 22), 14, Salon.GOLD)


func _salon_flight(s, state: Dictionary, event: Dictionary, t: float) -> void:
	var zone := str(event.zone)
	var hand := int(event.hand_index)
	var index := int(event.card_index)
	var hands := _salon_hands(state)
	var rows: Array = state.get("patrons", []) if zone == "patron" else hands
	var cards: Array = state.get("dealer", []) if zone == "dealer" else rows[hand].get("cards", []) if hand < rows.size() else []
	var target := Salon.position(zone, hand, index, cards.size(), hands.size(), _patron_seat_position(hand))
	var start := Salon.position("player", hand - 1, 1, 2, hands.size() - 1) if event.label == "split slide" else Vector2(716, 110)
	Salon.flight(s, event, target, start, t, 0.91 if zone == "player" else DealerSight.DEALER_SCALE if zone == "dealer" else PATRON_CARD_SCALE)


func _draw_deal_animation(surface, surface_state: Dictionary) -> void:
	if not surface.surface_animation_active(DEAL_ANIMATION_CHANNEL):
		return
	var events: Array = _surface_deal_animation_events(surface_state)
	if events.is_empty():
		var shoe := DUEL_SHOE_POS if surface_state.get("boss_duel_active", false) else DEAL_CARD_SHOE_POS
		events.append(_deal_animation_event({"rank": 2, "suit": 0, "hidden": true}, "player", 0, 0, shoe, _player_hand_card_target(0, 0), 0, PLAYER_CARD_SCALE, "card"))
	var elapsed_msec := float(surface.surface_elapsed(DEAL_ANIMATION_CHANNEL)) * 1000.0
	for event_value in events:
		var event: Dictionary = event_value
		var delay := float(event.get("delay_msec", 0))
		var duration := maxf(1.0, float(event.get("duration_msec", DEAL_CARD_DURATION_MSEC)))
		if surface_state.get("boss_duel_active", false) and event.label == "hole reveal":
			if elapsed_msec < delay + duration:
				Salon.flight(surface, event, DealerSight.DUEL_HOLE.position, DealerSight.DUEL_HOLE.position, maxf(0.0, (elapsed_msec - delay) / duration), DEALER_CARD_SCALE)
			continue
		if elapsed_msec < delay or elapsed_msec > delay + duration:
			continue
		var t := clampf((elapsed_msec - delay) / duration, 0.0, 1.0)
		if not surface_state.get("boss_duel_active", false):
			if t < 1.0:
				_salon_flight(surface, surface_state, event, t)
			continue
		var start := TableVisualsScript.event_vector(event.get("from", []), DUEL_SHOE_POS)
		var target := TableVisualsScript.event_vector(event.get("to", []), Vector2(454, 224))
		Salon.flight(surface, event, target, start, t, float(event.get("scale", 0.62)))


func _draw_chip_payout_animation(surface, surface_state: Dictionary) -> void:
	var result: Dictionary = _draw_dict_view(surface_state.get("last_result", {}))
	if result.is_empty():
		return
	if _settlement_reveal_waiting(surface, surface_state):
		return
	if not surface.surface_animation_active(PAYOUT_ANIMATION_CHANNEL):
		return
	var elapsed_msec := float(surface.surface_elapsed(PAYOUT_ANIMATION_CHANNEL)) * 1000.0
	var settlement_delta := int(result.get("bankroll_delta", 0))
	var delta := int(result.get("round_net_delta", settlement_delta))
	var boss := bool(surface_state.get("boss_duel_active", false))
	if boss and delta == 0:
		return
	var main_delta := int(result.get("main_delta", delta))
	var side_delta := int(result.get("side_delta", 0))
	_draw_payout_chips(surface, delta, elapsed_msec, boss)
	if not boss:
		return
	var label_rect := Rect2(583, 210, 242, 27)
	var accent := Salon.MINT if delta > 0 else Salon.ROSE
	surface.draw_rect(label_rect, Salon.INK)
	Salon.rim(surface, label_rect, accent)
	var wager_currency := _blackjack_surface_currency(surface_state, result)
	var label := "%d CHIPS TO %s" % [absi(delta), "YOU" if delta > 0 else "ROURKE"]
	if side_delta != 0:
		label += " / SIDE %s" % _blackjack_signed_currency_amount(wager_currency, side_delta)
	elif main_delta != delta:
		label += " / MAIN %s" % _blackjack_signed_currency_amount(wager_currency, main_delta)
	if settlement_delta != delta:
		label += " / RETURN %s" % _blackjack_signed_currency_amount(wager_currency, settlement_delta)
	surface.surface_label_centered(label.left(42), label_rect.grow(-5), 12, accent)


func _draw_payout_chips(surface, delta: int, elapsed_msec: float, boss: bool) -> void:
	var source := Vector2(622, 116)
	var target := Vector2(206, BJ_CONSOLE_Y + 58.0)
	if delta < 0:
		source = Vector2(450, 306)
		target = Vector2(622, 116)
	elif delta == 0:
		source = Vector2(450, 306)
		target = Vector2(450, 306)
	if boss:
		var player := DuelTable.YOU.get_center() + Vector2(0, 15)
		var rourke := DuelTable.HOUSE.get_center() + Vector2(0, 15)
		source = rourke if delta > 0 else player
		target = player if delta > 0 else rourke
	var chip_values: Array = _chip_denominations({})
	var stack: Array = _chip_stack_for_stake(maxi(1, abs(delta)), chip_values)
	var draw_count := 0
	for entry_value in stack:
		var entry: Dictionary = entry_value
		var value := int(entry.get("value", 1))
		var count := clampi(int(entry.get("count", 1)), 1, 6)
		for i in range(count):
			if draw_count >= 7:
				break
			var delay := float(draw_count) * 110.0
			var local_t := clampf((elapsed_msec - delay) / 820.0, 0.0, 1.0)
			if not boss:
				Salon.payout_chip(surface, local_t, draw_count, delta, value, _chip_color(value))
				draw_count += 1
				continue
			var local_eased := 1.0 - pow(1.0 - local_t, 3.0)
			var arc := -34.0 * sin(local_t * PI)
			var jitter := Vector2(float((draw_count % 3) - 1) * 8.0, float(draw_count % 2) * 5.0)
			var pos := source.lerp(target + jitter, local_eased) + Vector2(0, arc)
			_draw_casino_chip(surface, pos, value, 13.0, clampf(0.18 + local_t, 0.18, 1.0), false)
			draw_count += 1
		if draw_count >= 7:
			break


func _draw_card_row_for_table(surface, surface_state: Dictionary, cards: Array, start: Vector2, zone: String, hand_index: int = 0, scale: float = 1.0) -> void:
	var spacing := 54.0 * scale
	if cards.size() > 1:
		if zone == "player":
			spacing = minf(spacing, 86.0 / float(cards.size() - 1))
		elif zone == "dealer":
			spacing = minf(spacing, 176.0 / float(cards.size() - 1))
	for i in range(cards.size()):
		if _card_waiting_for_deal_animation(surface, surface_state, zone, hand_index, i):
			continue
		if zone == "dealer" and i == 1 and cards.size() == 2:
			surface.live(func() -> void: Salon.hole_card(surface, surface_state, drawn_focus, cards[i]))
			continue
		Salon.card(surface, cards[i], start + Vector2(float(i) * spacing, 0), scale)


func _hand_cards_revealed_for_deal(surface, surface_state: Dictionary, zone: String, hand_index: int, cards: Array) -> bool:
	for i in range(cards.size()):
		if _card_waiting_for_deal_animation(surface, surface_state, zone, hand_index, i):
			return false
	return true


func _settlement_reveal_waiting(surface, surface_state: Dictionary) -> bool:
	if surface_state.get("boss_duel_active", false) and not _draw_array_view(surface_state.get("player_hands", [])).is_empty():
		return false
	if _draw_dict_view(surface_state.get("last_result", {})).is_empty():
		return false
	if not surface.surface_animation_active(DEAL_ANIMATION_CHANNEL):
		return false
	return not _surface_deal_animation_events(surface_state).is_empty()


func _card_waiting_for_deal_animation(surface, surface_state: Dictionary, zone: String, hand_index: int, card_index: int) -> bool:
	if not surface.surface_animation_active(DEAL_ANIMATION_CHANNEL):
		return false
	for event_value in _surface_deal_animation_events(surface_state):
		var event: Dictionary = event_value
		if str(event.get("zone", "")) != zone:
			continue
		if int(event.get("hand_index", -1)) != hand_index:
			continue
		if int(event.get("card_index", -1)) != card_index:
			continue
		var reveal_at := float(event.get("delay_msec", 0)) + float(event.get("duration_msec", DEAL_CARD_DURATION_MSEC))
		return not surface.surface_passed(DEAL_ANIMATION_CHANNEL, reveal_at)
	return false


func _dealer_focus_for_surface_state(surface, surface_state: Dictionary) -> Dictionary:
	var runtime: Dictionary = surface_state.get("dealer_focus_runtime", {}) if typeof(surface_state.get("dealer_focus_runtime", {})) == TYPE_DICTIONARY else {}
	if runtime.is_empty():
		return surface_state.get("dealer_focus", {}) if typeof(surface_state.get("dealer_focus", {})) == TYPE_DICTIONARY else {}
	var profile: Dictionary = surface_state.get("dealer_profile", {}) if typeof(surface_state.get("dealer_profile", {})) == TYPE_DICTIONARY else {}
	var base_attention: int = int(profile.get("attention_base", runtime.get("base_attention", 24)))
	var heat: int = int(surface_state.get("suspicion_level", 0))
	var now := int(surface.call("surface_simulation_time_msec")) if surface != null and surface.has_method("surface_simulation_time_msec") else int(surface_state.get("surface_time_msec", Time.get_ticks_msec()))
	var count_pressure := 0 if not bool(runtime.get("count_active", false)) else int(float(int(runtime.get("count_attention_risk", 0))) / 4.0)
	var strategy_pressure := clampi(int(surface_state.get("strategy_watch_pressure", 0)) + int(runtime.get("strategy_attention_boost", 0)), 0, STRATEGY_DEVIATION_MAX_WATCH)
	var focus_snapshot: Dictionary = surface_state.get("dealer_focus", {}) if typeof(surface_state.get("dealer_focus", {})) == TYPE_DICTIONARY else {}
	var peek_window_percent := clampi(int(focus_snapshot.get("peek_window_percent", 100)), 10, 100)
	var pressure := int(surface_state.get("snitch_pressure", 0))
	# The rail can sit untouched after a distraction. Expired cover must
	# stop narrowing the visible beam on the same clock as the release.
	var cover: Dictionary = runtime.get("patron_cover", {})
	var start := int(runtime.get("dealer_lookaway_started_msec", 0))
	if start > 0 or not cover.is_empty():
		var active := start > 0 and now >= start and now <= start + int(runtime.get("dealer_lookaway_duration_msec", 0))
		var distraction := int(runtime.get("dealer_distraction_cover", 0)) if active else 0
		pressure = _watching_patron_risk(surface_state.get("patrons", []), cover, now, distraction)
	return _sample_dealer_focus(profile, runtime, now, base_attention, heat, count_pressure, strategy_pressure, peek_window_percent, pressure)


func _ambient_table_event_for_surface(surface, surface_state: Dictionary) -> Dictionary:
	if str(surface_state.get("phase", "")) == "betting":
		return {}
	var now_msec := int(TableVisualsScript._surface_clock(surface) * 1000.0)
	return _ambient_table_event_at(surface_state, now_msec)


func _draw_salon_header(s, state: Dictionary, snitch: int, event: Dictionary) -> void:
	var dealing := bool(s.surface_animation_active(DEAL_ANIMATION_CHANNEL))
	var reveal := _settlement_reveal_waiting(s, state)
	var currency := _blackjack_surface_currency(state)
	var result: Dictionary = state.get("last_result", {})
	var totals: Dictionary = state.get("ritual_projection", {}).get("readable_totals", {})
	var funds := int(totals.get("available_funds", 0))
	var settled := bool(state.get("between_hands", false))
	if settled and reveal:
		funds -= int(result.get("bankroll_delta", 0))
	Salon.panel(s, Rect2(12, 7, 263, 48))
	var venue := str(state.get("venue_name", ""))
	if venue.is_empty():
		venue = str(state.get("table_name", "Blackjack"))
	s.surface_label(venue.to_upper().left(28), Vector2(22, 27), 14, Salon.GOLD)
	var rules: Dictionary = state.get("rules", {})
	var policy := "hits" if rules.get("dealer_hits_soft_17", false) else "stands on"
	var payout := str(rules.get("blackjack_payout", BLACKJACK_PAYOUT_LABEL))
	s.surface_label("Pays %s    Dealer %s soft 17" % [payout, policy], Vector2(22, 45), 10, Salon.IVORY)
	var status := Vector2(525, 7)
	Salon.panel(s, Rect2(status, Vector2(263, 48)))
	var heat := int(state.get("suspicion_level", 0))
	if settled and not reveal:
		var delta := int(result.get("round_net_delta", result.get("bankroll_delta", 0)))
		var accent := Salon.MINT if delta > 0 else Salon.ROSE if delta < 0 else Salon.GOLD
		var title := str(result.get("headline", "Result")).to_upper().left(18)
		s.surface_label(title, status + Vector2(11, 19), 13, accent)
		s.surface_label(_blackjack_signed_currency_amount(currency, delta), status + Vector2(182, 19), 13, accent)
		var detail := _side_bet_result_line(result.get("side_bet_results", []))
		if detail.is_empty():
			detail = "Return %s" % PlayerTextScript.format_currency_amount(currency, int(result.get("bankroll_delta", 0)), true)
		s.surface_label(detail.left(29), status + Vector2(11, 37), 10, Salon.IVORY)
		s.surface_label("Heat %+d" % int(result.get("suspicion_delta", 0)), status + Vector2(192, 37), 10, Salon.GOLD)
	else:
		s.surface_label(_blackjack_shoe_status_text(state).to_upper(), status + Vector2(11, 19), 12, Salon.IVORY)
		s.surface_label("HEAT  %d" % heat, status + Vector2(11, 37), 10, Salon.ROSE if heat > 40 else Salon.GOLD)
		s.surface_label("SNITCH RISK  %d" % snitch, status + Vector2(115, 37), 10, Salon.ROSE if snitch > 0 else Salon.MINT)
	var advice: Dictionary = state.get("basic_strategy_advice", {})
	if not advice.is_empty() and not dealing:
		s.surface_label("BOOK   " + str(advice.get("label", "")).to_upper().left(15), Vector2(21, 273), 12, Salon.GOLD)
		s.surface_label(str(advice.get("reason", "")).left(30), Vector2(21, 287), 9, Salon.IVORY)
	elif not event.is_empty():
		s.surface_label(str(event.get("label", "")).to_upper().left(23), Vector2(21, 273), 11, Salon.GOLD)
		s.surface_label(str(event.get("detail", "")).left(31), Vector2(21, 287), 9, Salon.IVORY)
	elif bool(state.get("can_deal", false)):
		TableVisualsScript.draw_round_timer_panel(s, state.get("table_round_timer", {}), Rect2(20, 258, 156, 30), Salon.GOLD)
	else:
		s.surface_label("Hit draws another card", Vector2(21, 272), 11, Salon.IVORY)
		s.surface_label("Stand keeps your total", Vector2(21, 287), 11, Salon.GOLD)
	if state.get("crew_play_status", []).is_empty():
		s.surface_label("AVAILABLE   %s" % PlayerTextScript.format_currency_amount(currency, maxi(0, funds), true), Vector2(21, 306), 11, Salon.IVORY)


func _blackjack_surface_currency(surface_state: Dictionary, result: Dictionary = {}) -> String:
	var settlement := _draw_dict_view(result.get("settlement", {}))
	var currency := str(settlement.get("currency", result.get("currency", surface_state.get("wager_currency", "cash")))).strip_edges().to_lower()
	return "chips" if currency == "chips" else "cash"


func _blackjack_signed_currency_amount(currency: String, amount: int) -> String:
	if currency.strip_edges().to_lower() == "chips":
		var noun := "CHIP" if absi(amount) == 1 else "CHIPS"
		return "%+d %s" % [amount, noun]
	return "$%+d" % amount


func _side_bet_result_line(side_results: Array) -> String:
	if side_results.is_empty():
		return ""
	var parts: Array = []
	var net_delta := 0
	for side_value in side_results:
		if typeof(side_value) != TYPE_DICTIONARY:
			continue
		var side: Dictionary = side_value
		var label := str(side.get("label", side.get("id", "Side"))).left(12)
		var delta := int(side.get("bankroll_delta", 0))
		net_delta += delta
		var detail := str(side.get("detail", "miss")).replace("_", " ").left(12)
		parts.append("%s %s %+d" % [label, detail, delta])
	if parts.is_empty():
		return ""
	return "Side %+d: %s" % [net_delta, " / ".join(parts).left(25)]


func _draw_chip_stack(surface, pos: Vector2, stack_value: Variant, scale: float = 1.0) -> void:
	var stack: Array = stack_value if typeof(stack_value) == TYPE_ARRAY else []
	var y := 0.0
	for entry_value in stack:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var value := int(entry.get("value", 1))
		var count := clampi(int(entry.get("count", 1)), 1, 8)
		for i in range(count):
			var chip_pos := pos + Vector2(0, y - float(i) * 3.0 * scale)
			_draw_casino_chip(surface, chip_pos, value, 11.0 * scale, 0.92, false)
		y -= float(count + 1) * 3.0 * scale


func _draw_casino_chip(surface, center: Vector2, value: int, radius: float, alpha: float = 1.0, selected: bool = false) -> void:
	if surface is CanvasItem and (alpha == 1.0 or alpha == 0.92 or alpha == 0.35):
		var mesh := _chip_mesh(radius, value, alpha, selected)
		surface.draw_mesh(mesh, null, Transform2D(0.0, center))
	else:
		var rim := C_WHITE if selected else Color("#f7f1d0")
		_draw_chip_geometry(surface, center, radius, _chip_color(value), rim, alpha)
	if radius >= 8.0:
		var label_size := clampi(int(radius * 0.58), 6, 11)
		surface.surface_label_centered(str(value), Rect2(center - Vector2(radius * 0.62, radius * 0.34), Vector2(radius * 1.24, radius * 0.68)), label_size, C_WHITE)


func _draw_chip_geometry(surface, center: Vector2, radius: float, color: Color, rim: Color, alpha: float) -> void:
	surface.draw_circle(center + Vector2(2, 3), radius, Color(0, 0, 0, 0.28 * alpha))
	surface.draw_circle(center, radius, Color(color.r, color.g, color.b, 0.95 * alpha))
	surface.draw_circle(center, radius * 0.78, Color(rim.r, rim.g, rim.b, 0.86 * alpha), false, maxf(1.0, radius * 0.12))
	var rim_points := _cached_chip_rim_geometry(center, radius)
	var rim_color := Color(rim.r, rim.g, rim.b, 0.88 * alpha)
	var rim_width := maxf(1.0, radius * 0.10)
	if surface.has_method("draw_multiline"):
		surface.draw_multiline(rim_points, rim_color, rim_width)
	else:
		for point_index in range(0, rim_points.size(), 2):
			surface.draw_line(rim_points[point_index], rim_points[point_index + 1], rim_color, rim_width)
	surface.draw_circle(center, radius * 0.50, Color("#101018"))
	surface.draw_circle(center, radius * 0.50, Color(color.r, color.g, color.b, 0.42 * alpha), false, maxf(1.0, radius * 0.08))


func _chip_mesh(radius: float, value: int, alpha: float, selected: bool) -> ArrayMesh:
	var denomination := 25 if value >= 25 else 10 if value >= 10 else 5 if value >= 5 else 1
	var key := Vector4(radius, float(denomination), alpha, 1.0 if selected else 0.0)
	var cached: ArrayMesh = chip_mesh_cache.get(key)
	if cached != null:
		return cached
	var color := _chip_color(denomination)
	var rim := C_WHITE if selected else Color("#f7f1d0")
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	_append_chip_disc(points, colors, Vector2(2, 3), radius, 0.0, Color(0, 0, 0, 0.28 * alpha))
	_append_chip_disc(points, colors, Vector2.ZERO, radius, 0.0, Color(color, 0.95 * alpha))
	_append_chip_disc(points, colors, Vector2.ZERO, radius * 0.78, maxf(1.0, radius * 0.12), Color(rim, 0.86 * alpha))
	var rim_color := Color(rim, 0.88 * alpha)
	for index in range(12):
		var direction := Vector2.from_angle(float(index) * TAU / 12.0)
		var inner := direction * radius * 0.70
		var outer := direction * radius * 0.98
		var stroke := direction.orthogonal() * maxf(1.0, radius * 0.10) * 0.5
		_append_chip_quad(points, colors, inner + stroke, outer + stroke, outer - stroke, inner - stroke, rim_color)
	_append_chip_disc(points, colors, Vector2.ZERO, radius * 0.50, 0.0, Color("#101018"))
	_append_chip_disc(points, colors, Vector2.ZERO, radius * 0.50, maxf(1.0, radius * 0.08), Color(color, 0.42 * alpha))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if chip_mesh_cache.size() < CHIP_MESH_CACHE_LIMIT:
		chip_mesh_cache[key] = mesh
	return mesh


func _append_chip_disc(points: PackedVector2Array, colors: PackedColorArray, center: Vector2, radius: float, width: float, color: Color) -> void:
	var outer_radius := radius + width * 0.5
	var inner_radius := radius - width * 0.5
	for index in range(CHIP_CIRCLE_SEGMENTS):
		var first := Vector2.from_angle(float(index) * TAU / CHIP_CIRCLE_SEGMENTS)
		var second := Vector2.from_angle(float(index + 1) * TAU / CHIP_CIRCLE_SEGMENTS)
		var a := center + first * outer_radius
		var b := center + second * outer_radius
		if width > 0.0:
			_append_chip_quad(points, colors, a, b, center + second * inner_radius, center + first * inner_radius, color)
		else:
			points.append(center)
			points.append(a)
			points.append(b)
			for vertex in range(3):
				colors.append(color)


func _append_chip_quad(points: PackedVector2Array, colors: PackedColorArray, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	points.append(a)
	points.append(b)
	points.append(c)
	points.append(a)
	points.append(c)
	points.append(d)
	for vertex in range(6):
		colors.append(color)


func _chip_color(value: int) -> Color:
	if value >= 25:
		return C_PINK_2
	if value >= 10:
		return C_TEAL
	if value >= 5:
		return C_YELLOW
	return C_WHITE


func _patron_seat_position(index: int) -> Vector2:
	return PATRON_SEAT_POSITIONS[clampi(index, 0, PATRON_SEAT_POSITIONS.size() - 1)]


func _draw_count_challenge(surface, surface_state: Dictionary) -> void:
	var challenge_value: Variant = surface_state.get("count_challenge", {})
	if typeof(challenge_value) != TYPE_DICTIONARY or (challenge_value as Dictionary).is_empty():
		return
	var challenge: Dictionary = challenge_value as Dictionary
	var now_msec := int(surface.call("surface_simulation_time_msec")) if surface != null and surface.has_method("surface_simulation_time_msec") else _surface_time_for_count(surface_state)
	var icons_value: Variant = challenge.get("icons", [])
	var icons: Array = icons_value as Array if typeof(icons_value) == TYPE_ARRAY else []
	var clicked_value: Variant = challenge.get("clicked_icons", [])
	var clicked: Array = clicked_value as Array if typeof(clicked_value) == TYPE_ARRAY else []
	var missed_value: Variant = challenge.get("missed_icons", [])
	var missed: Array = missed_value as Array if typeof(missed_value) == TYPE_ARRAY else []
	var resolved_times_value: Variant = challenge.get("resolved_icon_msec", {})
	var resolved_times: Dictionary = resolved_times_value as Dictionary if typeof(resolved_times_value) == TYPE_DICTIONARY else {}
	var visual_miss_count := missed.size()
	for icon_value in icons:
		if typeof(icon_value) != TYPE_DICTIONARY:
			continue
		var icon: Dictionary = icon_value as Dictionary
		var icon_id := str(icon.get("id", ""))
		if icon_id.is_empty() or clicked.has(icon_id) or missed.has(icon_id):
			continue
		var spawn := int(icon.get("spawn_msec", now_msec))
		var duration := int(icon.get("duration_msec", COUNT_ICON_DURATION_MSEC))
		if now_msec > spawn + duration:
			visual_miss_count += 1
	var hand_delta := int(surface_state.get("count_delta", int(challenge.get("recorded_delta", 0))))
	var current_count := int(surface_state.get(
		"recorded_running_count",
		int(challenge.get("recorded_running_count_start", 0)) + hand_delta
	))
	var badge := Rect2(15, 85, 154, 32) if surface_state.get("boss_duel_active", false) else Rect2(604, 176, 145, 28)
	if surface_state.get("boss_duel_active", false):
		surface.draw_rect(badge, Color(0.02, 0.025, 0.045, 0.72))
		surface.draw_rect(badge, Color(C_PINK_2.r, C_PINK_2.g, C_PINK_2.b, 0.34), false, 1)
		surface.surface_label("COUNT %+d" % current_count, badge.position + Vector2(12, 20), 14, C_YELLOW)
	if visual_miss_count > 0 or int(challenge.get("bad_hits", 0)) > 0:
		surface.surface_label("MISS %d / BAD %d" % [visual_miss_count, int(challenge.get("bad_hits", 0))], badge.position + Vector2(90, 19), 8, C_ORANGE)
	for i in range(icons.size()):
		if typeof(icons[i]) != TYPE_DICTIONARY:
			continue
		var icon: Dictionary = icons[i] as Dictionary
		var icon_id := str(icon.get("id", "icon_%d" % i))
		var spawn := int(icon.get("spawn_msec", int(challenge.get("started_msec", now_msec))))
		var duration := int(icon.get("duration_msec", COUNT_ICON_DURATION_MSEC))
		var age := now_msec - spawn
		var clicked_icon := clicked.has(icon_id)
		var missed_icon := missed.has(icon_id) or (not clicked_icon and age > duration)
		var active := age >= 0 and age <= duration and not clicked_icon and not missed_icon and not bool(surface_state.get("count_answered", false))
		var preview := age < 0 and age >= -360
		var fade_elapsed := -1
		if clicked_icon or missed_icon:
			fade_elapsed = now_msec - int(resolved_times.get(icon_id, spawn + duration))
		var fading := (clicked_icon or missed_icon) and fade_elapsed >= 0 and fade_elapsed <= COUNT_ICON_FADE_MSEC
		if not active and not fading and not preview:
			continue
		var phase := clampf(float(age) / float(maxi(1, duration)), 0.0, 1.0)
		var pos := Vector2(float(icon.get("x", 320.0)), float(icon.get("y", 164.0)))
		pos += Vector2(0, sin((float(now_msec - spawn) / 360.0) + float(i)) * 4.0)
		var value := int(icon.get("count_value", 0))
		var accent := C_TEAL if value > 0 else C_PINK_2 if value < 0 else C_SOFT
		var alpha := 0.28 if preview else 0.95 - phase * 0.42
		if clicked_icon:
			accent = C_YELLOW
			alpha = 0.86 * (1.0 - float(fade_elapsed) / float(COUNT_ICON_FADE_MSEC))
		elif missed_icon:
			accent = C_ORANGE
			alpha = 0.62 * (1.0 - float(fade_elapsed) / float(COUNT_ICON_FADE_MSEC))
		_draw_count_pulse_icon(surface, pos, value, accent, alpha, clicked_icon, missed_icon)
		if active:
			surface.surface_add_exact_hover_hit(Rect2(pos - Vector2(22, 22), Vector2(44, 44)), "blackjack_count_icon", i)


func _draw_count_pulse_icon(surface, center: Vector2, value: int, accent: Color, alpha: float, clicked: bool, missed: bool) -> void:
	var radius := 18.0
	surface.draw_circle(center + Vector2(2, 3), radius + 2.0, Color(0, 0, 0, 0.28 * alpha))
	surface.draw_circle(center, radius, Color(accent.r, accent.g, accent.b, 0.26 * alpha))
	surface.draw_circle(center, radius, Color(accent.r, accent.g, accent.b, 0.88 * alpha), false, 2)
	var label := "+1" if value > 0 else "-1" if value < 0 else "0"
	surface.surface_label_centered(label, Rect2(center - Vector2(17, 9), Vector2(34, 18)), 13, C_WHITE)
	if clicked:
		surface.surface_label_centered("HIT", Rect2(center - Vector2(18, 22), Vector2(36, 10)), 7, C_YELLOW)
	elif missed:
		surface.surface_label_centered("MISS", Rect2(center - Vector2(20, 22), Vector2(40, 10)), 7, C_ORANGE)


func _table_state(run_state: RunState, environment: Dictionary, observational: bool = false, owns_table_state: bool = false) -> Dictionary:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var table: Dictionary = game_states.get(get_id(), {}) if typeof(game_states.get(get_id(), {})) == TYPE_DICTIONARY else {}
	if table.is_empty():
		table = _fallback_state(run_state, environment)
		game_states[get_id()] = table
		environment["game_states"] = game_states
	_apply_grand_casino_dealer_assignment(table, run_state, environment, observational)
	var normalized := _normalize_table_state(table, owns_table_state)
	if _ensure_tutorial_peek_distractions(normalized, run_state, environment):
		_update_environment_table(environment, normalized)
	return normalized


func _table_state_preview(run_state: RunState, environment: Dictionary) -> Dictionary:
	return _presentation_value("table", run_state, environment, _build_table_state_preview.bind(run_state, environment))


func _build_table_state_preview(run_state: RunState, environment: Dictionary) -> Dictionary:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var stored: Variant = game_states.get(get_id(), {})
	var table: Dictionary = _duplicate_table_with_immutable_authority(stored as Dictionary) if typeof(stored) == TYPE_DICTIONARY and not (stored as Dictionary).is_empty() else _fallback_state(run_state, environment)
	_apply_grand_casino_dealer_assignment(table, run_state, environment, true)
	var normalized := _normalize_table_state(table, true)
	_ensure_tutorial_peek_distractions(normalized, run_state, environment)
	return normalized


func _apply_grand_casino_dealer_assignment(table: Dictionary, run_state: RunState, environment: Dictionary, observational: bool = false) -> void:
	if run_state == null:
		return
	if _is_rourke_duel(run_state, environment):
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
	var profile := _generate_dealer_profile(profile_rng, int(table.get("dealer_catch_base", 10)))
	profile["name"] = str(assignment.get("name", "Dealer"))
	profile["identity_id"] = assignment_id
	profile["style_id"] = str(assignment.get("style_id", "mara"))
	table["dealer_name"] = str(assignment.get("name", "Dealer"))
	table["dealer_profile"] = profile
	table["staff_assignment_id"] = assignment_id
	if not previous_id.is_empty():
		table["strategy_deviation_strikes"] = 0
		table["strategy_watch_pressure"] = 0
		table["strategy_last_notice"] = ""


func _generate_dealer_profile(rng: RngStream, catch_base: int) -> Dictionary:
	var tells: Array = [
		"checks the discard tray",
		"watches hands more than faces",
		"glances at the pit boss",
		"protects the hole card with one thumb",
	]
	var read_styles: Array = ["slow sweep", "sharp eye flick", "tray check", "chip count", "pit glance"]
	return {
		"posture": str(rng.pick(["upright", "leaning", "quiet", "sharp"], "upright")),
		"tell": str(rng.pick(tells, tells[0])),
		"attention_base": clampi(catch_base + rng.randi_range(4, 18), 10, 60),
		"patience": rng.randi_range(2, 5),
		"uniform_accent": str(rng.pick(["cyan tie", "pink cuffs", "gold pin", "black vest"], "cyan tie")),
		"read_style": str(rng.pick(read_styles, read_styles[0])),
		"gaze_speed": rng.randi_range(70, 135),
		"blink_offset": rng.randi_range(0, 2600),
		"strategy_scrutiny": rng.randi_range(8, 16),
		"strategy_threshold": rng.randi_range(3, 5),
		"strategy_response": str(rng.pick(["watch", "heat", "both"], "watch")),
	}


func _generate_table_patrons(rng: RngStream, depth: int) -> Array:
	var names: Array = ["Nix", "Sal", "Dove", "Milo", "Anika", "Trent", "June", "Vale"]
	var moods: Array = ["chatty", "quiet", "suspicious", "tilted", "friendly"]
	var styles: Array = ["flat_main", "side_action", "big_stack", "minimum"]
	var chip_colors: Array = ["cyan", "teal", "yellow", "pink", "orange"]
	var tells: Array = ["leans in", "side eye", "chip stare", "phone glance", "drink sip", "soft nod"]
	var count: int = rng.randi_range(1, clampi(2 + depth, 2, 4))
	var picked_names: Array = rng.pick_many(names, count)
	var patrons: Array = []
	for i in range(count):
		var mood := str(rng.pick(moods, "quiet"))
		var snitch_risk := rng.randi_range(8, 28)
		if mood == "suspicious":
			snitch_risk += 14
		elif mood == "friendly" or mood == "chatty":
			snitch_risk -= 5
		patrons.append({
			"id": "patron_%d" % i,
			"name": str(picked_names[i] if i < picked_names.size() else "Patron"),
			"seat": i,
			"mood": mood,
			"bet_style": str(rng.pick(styles, styles[0])),
			"cosmetic_bet": int(rng.pick([5, 10, 15, 25, 40], 10)),
			"rapport": rng.randi_range(42, 62),
			"chip_color": str(chip_colors[i % chip_colors.size()]),
			"snitch_risk": clampi(snitch_risk, 4, 46),
			"chip_stack": rng.randi_range(12, 90),
			"watching": rng.randi_range(0, 100) >= 32,
			"silhouette": str(rng.pick(["cap", "glasses", "coat", "rings"], "coat")),
			"tell": str(rng.pick(tells, tells[0])),
			"temper": str(rng.pick(["nosy", "careless", "loyal", "sharp"], "careless")),
			"seat_style": str(rng.pick(["vest", "jacket", "open"], "open")),
			"animation_offset": rng.randi_range(0, 3600),
			"snitch_threshold": rng.randi_range(18, 52),
		})
	return patrons


func _generate_table_distractions(rng: RngStream) -> Array:
	var catalog := _table_distraction_catalog()
	return rng.pick_many(catalog, rng.randi_range(2, 3))


func _table_distraction_catalog() -> Array:
	return [
		{"id": "chip_spill", "label": "Chip Spill", "summary": "short window; patrons look down", "duration_msec": 2600, "cover": 10, "noise": 7},
		{"id": "payout_question", "label": "Payout Ask", "summary": "medium window; dealer checks felt", "duration_msec": 3400, "cover": 6, "noise": 4},
		{"id": "pit_glance", "label": "Pit Glance", "summary": "long window; higher table heat", "duration_msec": 4200, "cover": 4, "noise": 10},
		{"id": "drink_pass", "label": "Drink Pass", "summary": "covers patrons; brief dealer gap", "duration_msec": 3000, "cover": 16, "noise": 6},
	]


func _ensure_tutorial_peek_distractions(table: Dictionary, run_state: RunState, environment: Dictionary) -> bool:
	if run_state == null \
			or not run_state.is_tutorial_run() \
			or str(environment.get("archetype_id", "")) != "small_underground_casino":
		return false
	var distractions := _dictionary_array(table.get("distractions", []))
	var existing_ids: Array[String] = []
	for distraction_value in distractions:
		var distraction: Dictionary = distraction_value
		var distraction_id := str(distraction.get("id", "")).strip_edges()
		if not distraction_id.is_empty() and not existing_ids.has(distraction_id):
			existing_ids.append(distraction_id)
	var required_ids := ["drink_pass", "chip_spill"]
	if existing_ids.size() >= 2 and existing_ids[0] == required_ids[0] and existing_ids[1] == required_ids[1]:
		return false
	var by_id := {}
	for distraction_value in _table_distraction_catalog():
		var distraction: Dictionary = distraction_value
		by_id[str(distraction.get("id", ""))] = distraction.duplicate(true)
	for distraction_value in distractions:
		var distraction: Dictionary = distraction_value
		var distraction_id := str(distraction.get("id", "")).strip_edges()
		if not distraction_id.is_empty():
			by_id[distraction_id] = distraction.duplicate(true)
	var repaired: Array = []
	for required_id in required_ids:
		repaired.append((by_id.get(required_id, {}) as Dictionary).duplicate(true))
	for distraction_value in distractions:
		var distraction: Dictionary = distraction_value
		if repaired.size() >= 3:
			break
		var distraction_id := str(distraction.get("id", "")).strip_edges()
		if required_ids.has(distraction_id):
			continue
		repaired.append(distraction.duplicate(true))
	table["distractions"] = repaired
	table["tutorial_peek_distractions_repaired"] = true
	return true


func _default_table_rng(table: Dictionary, suffix: String) -> RngStream:
	var rng := RngStream.new()
	rng.configure(JsonCoerceScript._stable_hash("%s:%s:%s" % [get_id(), str(table.get("table_name", "blackjack")), suffix]))
	return rng


func _normalize_dealer_profile(value: Variant, table: Dictionary) -> Dictionary:
	var profile: Dictionary = value if typeof(value) == TYPE_DICTIONARY else {}
	if profile.is_empty():
		profile = _generate_dealer_profile(_default_table_rng(table, "dealer"), int(table.get("dealer_catch_base", 10)))
	profile["posture"] = str(profile.get("posture", "upright"))
	profile["tell"] = str(profile.get("tell", "watches hands more than faces"))
	profile["attention_base"] = clampi(int(profile.get("attention_base", int(table.get("dealer_catch_base", 10)) + 12)), 8, 70)
	profile["patience"] = clampi(int(profile.get("patience", 3)), 1, 6)
	profile["uniform_accent"] = str(profile.get("uniform_accent", "cyan tie"))
	profile["read_style"] = str(profile.get("read_style", "slow sweep"))
	profile["gaze_speed"] = clampi(int(profile.get("gaze_speed", 95)), 45, 180)
	profile["blink_offset"] = maxi(0, int(profile.get("blink_offset", 0)))
	profile["strategy_scrutiny"] = clampi(int(profile.get("strategy_scrutiny", 10)), 0, 30)
	profile["strategy_threshold"] = clampi(int(profile.get("strategy_threshold", 4)), 1, 8)
	var strategy_response := str(profile.get("strategy_response", "watch"))
	if not ["watch", "heat", "both"].has(strategy_response):
		strategy_response = "watch"
	profile["strategy_response"] = strategy_response
	return profile


func _normalize_distractions(value: Variant, table: Dictionary) -> Array:
	var distractions: Array = _dictionary_array(value)
	if distractions.is_empty():
		distractions = _generate_table_distractions(_default_table_rng(table, "distractions"))
	var result: Array = []
	for distraction_value in distractions:
		var distraction: Dictionary = distraction_value
		var id := str(distraction.get("id", "distraction_%d" % result.size()))
		result.append({
			"id": id,
			"label": str(distraction.get("label", id.replace("_", " ").capitalize())),
			"summary": str(distraction.get("summary", "opens a peek window")),
			"duration_msec": clampi(int(distraction.get("duration_msec", 3000)), 1200, 6000),
			"cover": clampi(int(distraction.get("cover", 8)), 0, 30),
			"noise": clampi(int(distraction.get("noise", 5)), 0, 30),
		})
	return result


func _normalize_patrons(value: Variant, table: Dictionary) -> Array:
	var patrons: Array = _dictionary_array(value)
	if patrons.is_empty() and not table.has("patrons"):
		patrons = _generate_table_patrons(_default_table_rng(table, "patrons"), 0)
	var result: Array = []
	for i in range(patrons.size()):
		var patron: Dictionary = patrons[i]
		var id := str(patron.get("id", "patron_%d" % i))
		result.append({
			"id": id,
			"name": str(patron.get("name", "Patron")),
			"seat": int(patron.get("seat", i)),
			"mood": str(patron.get("mood", "quiet")),
			"bet_style": str(patron.get("bet_style", "flat_main")),
			"cosmetic_bet": maxi(1, int(patron.get("cosmetic_bet", maxi(1, int(patron.get("chip_stack", 20)) / 3)))),
			"rapport": clampi(int(patron.get("rapport", 50)), 0, 100),
			"chip_color": str(patron.get("chip_color", "cyan")),
			"snitch_risk": clampi(int(patron.get("snitch_risk", 18)), 0, 60),
			"chip_stack": maxi(0, int(patron.get("chip_stack", 20))),
			"watching": bool(patron.get("watching", true)),
			"silhouette": str(patron.get("silhouette", "coat")),
			"tell": str(patron.get("tell", "leans in")),
			"temper": str(patron.get("temper", "careless")),
			"seat_style": str(patron.get("seat_style", "open")),
			"animation_offset": maxi(0, int(patron.get("animation_offset", i * 620))),
			"snitch_threshold": clampi(int(patron.get("snitch_threshold", 30)), 4, 70),
		})
	return result


func _chip_denominations(table: Dictionary) -> Array:
	var values: Array = []
	var source: Array = table.get("chip_denominations", []) if typeof(table.get("chip_denominations", [])) == TYPE_ARRAY else []
	for value in source:
		var chip_value := maxi(1, int(value))
		if not values.has(chip_value):
			values.append(chip_value)
	if values.is_empty():
		values = [1, 5, 10, 25]
	values.sort()
	return values


func _normalize_table_state(table: Dictionary, owns_table_state: bool = false) -> Dictionary:
	var normalized := table if owns_table_state else _duplicate_table_with_immutable_authority(table)
	normalized["schema"] = str(normalized.get("schema", "blackjack_table_state"))
	normalized["version"] = maxi(2, int(normalized.get("version", 2)))
	normalized["deck_count"] = clampi(int(normalized.get("deck_count", 6)), 1, 8)
	var deck_count := int(normalized.get("deck_count", 6))
	var shoe: Array = []
	var shoe_value: Variant = normalized.get("shoe", [])
	if typeof(shoe_value) == TYPE_ARRAY:
		shoe = shoe_value as Array
	if shoe.is_empty():
		var rng := RngStream.new()
		rng.configure(JsonCoerceScript._stable_hash(str(normalized.get("table_name", "blackjack"))))
		shoe = _build_shoe(deck_count, rng)
	normalized["shoe"] = shoe
	normalized["shoe_cursor"] = 0
	var total_cards := deck_count * CardShoeScript.CARDS_PER_DECK
	var default_cut_remaining := CardShoeScript.cut_card_remaining(deck_count)
	if not normalized.has("cut_card_remaining"):
		var cut_card_at := int(normalized.get("cut_card_at", total_cards - default_cut_remaining))
		normalized["cut_card_remaining"] = clampi(total_cards - cut_card_at, 1, total_cards)
	else:
		normalized["cut_card_remaining"] = clampi(int(normalized.get("cut_card_remaining", default_cut_remaining)), 1, total_cards)
	normalized["cut_card_at"] = total_cards - int(normalized.get("cut_card_remaining", default_cut_remaining))
	normalized["shoe_remaining"] = shoe.size()
	var composition: Dictionary = normalized.get("shoe_composition", {}) if typeof(normalized.get("shoe_composition", {})) == TYPE_DICTIONARY else {}
	if composition.is_empty() or int(composition.get("total", -1)) != shoe.size():
		composition = CardShoeScript.remaining_composition(shoe)
	normalized["shoe_composition"] = composition
	normalized["shoe_label"] = CardShoeScript.shoe_label(deck_count)
	normalized["count_efficiency"] = CardShoeScript.count_efficiency_label(deck_count)
	if typeof(normalized.get("rules", {})) != TYPE_DICTIONARY:
		normalized["rules"] = {}
	normalized["side_bets"] = _normalize_side_bets(normalized.get("side_bets", []))
	normalized["dealer_profile"] = _normalize_dealer_profile(normalized.get("dealer_profile", {}), normalized)
	normalized["patrons"] = _normalize_patrons(normalized.get("patrons", []), normalized)
	normalized["distractions"] = _normalize_distractions(normalized.get("distractions", []), normalized)
	normalized["chip_denominations"] = _chip_denominations(normalized)
	normalized["table_layout"] = str(normalized.get("table_layout", "immersive_blackjack"))
	normalized["running_count"] = int(normalized.get("running_count", 0))
	normalized["recorded_running_count"] = int(normalized.get("recorded_running_count", 0))
	normalized["shoe_generation"] = maxi(1, int(normalized.get("shoe_generation", 1)))
	normalized["recorded_count_shoe_generation"] = maxi(0, int(normalized.get("recorded_count_shoe_generation", 0)))
	normalized["counting_enabled"] = bool(normalized.get("counting_enabled", false))
	normalized["counter_observation_hands"] = maxi(0, int(normalized.get("counter_observation_hands", 0)))
	normalized["counter_observation_samples"] = _counter_observation_samples(normalized.get("counter_observation_samples", []))
	normalized["counter_evidence_points"] = clampi(int(normalized.get("counter_evidence_points", 0)), 0, 100)
	normalized["counter_miss_streak"] = maxi(0, int(normalized.get("counter_miss_streak", 0)))
	normalized["counter_last_assessment"] = _copy_dict(normalized.get("counter_last_assessment", {}))
	normalized["barred"] = bool(normalized.get("barred", false))
	normalized["barred_reason"] = str(normalized.get("barred_reason", ""))
	normalized["strategy_deviation_strikes"] = maxi(0, int(normalized.get("strategy_deviation_strikes", 0)))
	normalized["strategy_watch_pressure"] = clampi(int(normalized.get("strategy_watch_pressure", 0)), 0, STRATEGY_DEVIATION_MAX_WATCH)
	normalized["strategy_last_notice"] = str(normalized.get("strategy_last_notice", ""))
	normalized["table_round_timer_started_msec"] = int(normalized.get("table_round_timer_started_msec", 0))
	return normalized


func _normalized_session(run_state: RunState, environment: Dictionary, ui_state: Dictionary, table: Dictionary) -> Dictionary:
	var host_ledger: Dictionary = table.get(BLACKJACK_HOST_LEDGER_KEY, {}) if typeof(table.get(BLACKJACK_HOST_LEDGER_KEY, {})) == TYPE_DICTIONARY else {}
	var host_session_initialized := bool(host_ledger.get("initialized", false))
	var session: Dictionary = run_state.grand_casino_duel_session() if _is_rourke_duel(run_state, environment) else (host_ledger.get("session", {}) as Dictionary).duplicate(true) if host_session_initialized and typeof(host_ledger.get("session", {})) == TYPE_DICTIONARY else {}
	for key in ui_state.keys():
		if not host_session_initialized or _is_rourke_duel(run_state, environment) or BLACKJACK_HOST_TRANSIENT_UI_KEYS.has(str(key)):
			session[str(key)] = ui_state[key]
	if _is_rourke_duel(run_state, environment):
		var duel := run_state.grand_casino_duel_status()
		session["boss_duel_session"] = true
		session["selected_stake"] = maxi(1, int(duel.get("ante", 20)))
		session["locked_stake"] = maxi(1, int(duel.get("ante", 20)))
		session["blackjack_side_bets"] = []
	var hands: Array = _hand_array(session.get("player_hands", session.get("blackjack_hands", [])))
	var dealer_cards: Array = _card_array(session.get("dealer_cards", session.get("dealer", [])))
	var patron_hands: Array = _hand_array(session.get("patron_hands", []))
	var cards_consumed: int = int(session.get("cards_consumed", 0))
	var session_shoe: Array = []
	if typeof(session.get("shoe", [])) == TYPE_ARRAY:
		session_shoe = _card_array(session.get("shoe", []))
	session["player_hands"] = hands
	session["dealer_cards"] = dealer_cards
	session["patron_hands"] = patron_hands
	session["cards_consumed"] = cards_consumed
	if session_shoe.is_empty() and not bool(session.get("shoe_refilled_during_hand", false)):
		session.erase("shoe")
		session["shoe_remaining"] = _shoe_remaining_for_cursor(table, cards_consumed)
	else:
		session["shoe"] = session_shoe
		session["shoe_remaining"] = session_shoe.size()
	session["active_hand_index"] = clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	session["dealer_hole_visible"] = bool(session.get("dealer_hole_visible", false))
	var initial_player_cards: Array = _card_array(session.get("initial_player_cards", []))
	if initial_player_cards.is_empty() and not hands.is_empty():
		var opening_hand: Dictionary = hands[0]
		initial_player_cards = _first_cards(_card_array(opening_hand.get("cards", [])), 2)
	var initial_dealer_cards: Array = _card_array(session.get("initial_dealer_cards", []))
	if initial_dealer_cards.is_empty():
		initial_dealer_cards = _first_cards(dealer_cards, 2)
	session["initial_player_cards"] = initial_player_cards
	session["initial_dealer_cards"] = initial_dealer_cards
	session["blackjack_side_bets"] = _valid_side_bet_ids_for_session(_string_array(session.get("blackjack_side_bets", session.get("side_bets", []))), table, session)
	if typeof(session.get("cheats_used", {})) != TYPE_DICTIONARY:
		session["cheats_used"] = {}
	if typeof(session.get("count_challenge", {})) != TYPE_DICTIONARY:
		session["count_challenge"] = {}
	if typeof(session.get("strategy_deviation_events", [])) != TYPE_ARRAY:
		session["strategy_deviation_events"] = []
	session["strategy_deviation_score"] = maxi(0, int(session.get("strategy_deviation_score", 0)))
	session["strategy_attention_boost"] = clampi(int(session.get("strategy_attention_boost", 0)), 0, STRATEGY_DEVIATION_MAX_WATCH)
	session["strategy_confronted"] = bool(session.get("strategy_confronted", false))
	session["strategy_confrontation_heat"] = maxi(0, int(session.get("strategy_confrontation_heat", 0)))
	session["counting_enabled"] = bool(session.get("counting_enabled", table.get("counting_enabled", false)))
	if typeof(session.get("patron_cover", {})) != TYPE_DICTIONARY:
		session["patron_cover"] = {}
	session["dealer_lookaway_started_msec"] = int(session.get("dealer_lookaway_started_msec", 0))
	session["dealer_lookaway_duration_msec"] = int(session.get("dealer_lookaway_duration_msec", 0))
	session["dealer_lookaway_id"] = str(session.get("dealer_lookaway_id", ""))
	session["dealer_distraction_id"] = str(session.get("dealer_distraction_id", ""))
	session["dealer_distraction_noise"] = int(session.get("dealer_distraction_noise", 0))
	session["blackjack_sit_out"] = bool(session.get("blackjack_sit_out", false))
	if session.has("locked_stake"):
		session["locked_stake"] = maxi(1, int(session.get("locked_stake", 1)))
	if session.has("selected_stake"):
		session["selected_stake"] = maxi(1, int(session.get("selected_stake", 1)))
	if not session.has("session_id"):
		session["session_id"] = "%s:%s:%d" % [get_id(), str(environment.get("id", "")), int(table.get("hands_played", 0))]
	return session


func _initial_deal(session: Dictionary, table: Dictionary) -> Dictionary:
	var sit_out := bool(session.get("blackjack_sit_out", false))
	var player_cards: Array = []
	var dealer_cards: Array = []
	if sit_out:
		dealer_cards = _draw_cards_from_session(session, table, 2)
		while dealer_cards.size() < 2:
			dealer_cards.append({"rank": 2, "suit": dealer_cards.size() % 4, "deck": 0})
	else:
		var opening_cards: Array = _draw_cards_from_session(session, table, 4)
		while opening_cards.size() < 4:
			opening_cards.append({"rank": 2, "suit": opening_cards.size() % 4, "deck": 0})
		player_cards = [opening_cards[0], opening_cards[2]]
		dealer_cards = [opening_cards[1], opening_cards[3]]
	var patron_hands: Array = []
	var patrons: Array = _dictionary_array(table.get("patrons", []))
	for i in range(patrons.size()):
		var patron: Dictionary = patrons[i]
		var cards: Array = _draw_cards_from_session(session, table, 2)
		patron_hands.append({
			"patron_id": str(patron.get("id", "patron_%d" % i)),
			"name": str(patron.get("name", "Patron")),
			"seat": int(patron.get("seat", i)),
			"temper": str(patron.get("temper", "careless")),
			"cards": cards,
			"wager_multiplier": 1,
			"stood": false,
			"doubled": false,
			"split": false,
			"blackjack_eligible": false,
			"terminal_reason": "",
		})
	var player_hands: Array = []
	if not sit_out:
		player_hands.append({
			"cards": player_cards,
			"wager_multiplier": 1,
			"stood": false,
			"doubled": false,
			"split": false,
			"blackjack_eligible": true,
		})
	return {
		"player_hands": player_hands,
		"dealer_cards": dealer_cards,
		"patron_hands": patron_hands,
		"cards_consumed": int(session.get("cards_consumed", 0)),
	}


func _has_dealt_hand(session: Dictionary) -> bool:
	var dealer_cards_value: Variant = session.get("dealer_cards", [])
	if typeof(dealer_cards_value) != TYPE_ARRAY or (dealer_cards_value as Array).is_empty():
		return false
	var player_hands_value: Variant = session.get("player_hands", [])
	return (typeof(player_hands_value) == TYPE_ARRAY and not (player_hands_value as Array).is_empty()) or bool(session.get("blackjack_sit_out", false))


func _start_initial_hand(session: Dictionary, table: Dictionary, stake: int = 1, run_state: RunState = null, result_msec: int = -1) -> void:
	if _has_dealt_hand(session):
		return
	var boss_duel := bool(session.get("boss_duel_session", false)) and run_state != null
	if boss_duel:
		var duel := run_state.grand_casino_duel_status()
		var hand_rng := run_state.create_rng("grand_casino_duel").fork("attempt:%d:hand:%d:draws" % [
			maxi(1, int(duel.get("attempt", 1))),
			maxi(0, int(duel.get("hand_index", 0))),
		])
		session["shoe"] = _build_shoe(int(table.get("deck_count", 2)), hand_rng)
		session["shoe_refilled_during_hand"] = true
	else:
		session.erase("shoe")
	session["cards_consumed"] = 0
	session["shoe_emergency_shuffle_count"] = 0
	if not boss_duel:
		session["shoe_refilled_during_hand"] = false
	var initial: Dictionary = _initial_deal(session, table)
	var hands: Array = _hand_array(initial.get("player_hands", []))
	var dealer_cards: Array = _card_array(initial.get("dealer_cards", []))
	var patron_hands: Array = _hand_array(initial.get("patron_hands", []))
	_stabilize_tutorial_peek_opening(hands, dealer_cards, table, run_state)
	session["player_hands"] = hands
	session["dealer_cards"] = dealer_cards
	session["patron_hands"] = patron_hands
	session["patron_action_events"] = []
	session["settlement_deal_animation_events"] = []
	session["cards_consumed"] = int(initial.get("cards_consumed", 4))
	if not boss_duel:
		session.erase("shoe")
		session["shoe_remaining"] = _shoe_remaining_for_cursor(table, int(session.get("cards_consumed", 0)))
	else:
		session["shoe_remaining"] = _card_array(session.get("shoe", [])).size()
	session["active_hand_index"] = 0
	session["moves_made"] = false
	session["locked_stake"] = maxi(1, stake)
	session["selected_stake"] = maxi(1, stake)
	for key in ["bet_base", "chip_move", "chip_fx", "chip_verdict"]:
		session.erase(key)
	if _bet_units(int(table.get("recorded_running_count", 0)), _shoe_remaining(table)) <= 1:
		session["count_unit"] = maxi(1, stake)
	if not hands.is_empty():
		var opening_hand: Dictionary = hands[0]
		session["initial_player_cards"] = _first_cards(_card_array(opening_hand.get("cards", [])), 2)
	else:
		session["initial_player_cards"] = []
	session["initial_dealer_cards"] = _first_cards(dealer_cards, 2)
	if boss_duel:
		_apply_rourke_edge_to_session(session, run_state.grand_casino_duel_current_edge())
		hands = _hand_array(session.get("player_hands", []))
		dealer_cards = _card_array(session.get("dealer_cards", []))
		if not hands.is_empty():
			session["initial_player_cards"] = _first_cards(_card_array((hands[0] as Dictionary).get("cards", [])), 2)
		session["initial_dealer_cards"] = _first_cards(dealer_cards, 2)
	_mark_deal_animation(session, "initial", _initial_deal_animation_events(hands, dealer_cards, patron_hands), result_msec)
	if bool(table.get("counting_enabled", false)):
		_start_count_challenge(session, table, run_state)


func _stabilize_tutorial_peek_opening(hands: Array, dealer_cards: Array, table: Dictionary, run_state: RunState) -> void:
	if run_state == null \
			or not run_state.is_tutorial_run() \
			or str(run_state.current_environment.get("archetype_id", "")) != "small_underground_casino" \
			or int(table.get("hands_played", 0)) < 1:
		return
	var completed: Dictionary = run_state.narrative_flags.get("tutorial_lessons_completed", {}) if typeof(run_state.narrative_flags.get("tutorial_lessons_completed", {})) == TYPE_DICTIONARY else {}
	if bool(completed.get("tutorial_blackjack_peek", false)) or hands.is_empty() or dealer_cards.size() < 2:
		return
	var player_hand: Dictionary = hands[0]
	var player_cards: Array = _card_array(player_hand.get("cards", []))
	if player_cards.size() < 2 or (not _is_natural_blackjack(player_hand) and not _dealer_has_blackjack(dealer_cards)):
		return
	var opening_cards: Array = [player_cards[0], player_cards[1], dealer_cards[0], dealer_cards[1]]
	for first_index in range(opening_cards.size()):
		for second_index in range(first_index + 1, opening_cards.size()):
			var candidate_player := [opening_cards[first_index], opening_cards[second_index]]
			var candidate_dealer: Array = []
			for card_index in range(opening_cards.size()):
				if card_index != first_index and card_index != second_index:
					candidate_dealer.append(opening_cards[card_index])
			var candidate_hand := player_hand.duplicate(true)
			candidate_hand["cards"] = candidate_player
			if _is_natural_blackjack(candidate_hand) or _dealer_has_blackjack(candidate_dealer):
				continue
			player_hand["cards"] = candidate_player
			hands[0] = player_hand
			dealer_cards.assign(candidate_dealer)
			return


func _draw_card_from_session(session: Dictionary, table: Dictionary) -> Dictionary:
	var cards: Array = _draw_cards_from_session(session, table, 1)
	if cards.is_empty():
		return {"rank": 2, "suit": 0, "deck": 0}
	return (cards[0] as Dictionary).duplicate(true)


func _draw_cards_from_session(session: Dictionary, table: Dictionary, count: int) -> Array:
	var drawn: Array = []
	var target_count := maxi(0, count)
	if _draw_cards_from_table_cursor(session, table, target_count, drawn):
		return drawn
	while drawn.size() < target_count:
		var shoe: Array = _card_array(session.get("shoe", []))
		if shoe.is_empty():
			_refill_session_shoe(session, table)
			shoe = _card_array(session.get("shoe", []))
			if shoe.is_empty():
				break
		var draw_result: Dictionary = CardShoeScript.draw_cards(shoe, target_count - drawn.size())
		var draw_cards: Array = _card_array(draw_result.get("cards", []))
		drawn.append_array(draw_cards)
		session["shoe"] = _card_array(draw_result.get("shoe", []))
		session["cards_consumed"] = int(session.get("cards_consumed", 0)) + draw_cards.size()
		session["shoe_remaining"] = CardShoeScript.remaining_count(session.get("shoe", []))
		if draw_cards.is_empty():
			break
	return drawn


func _draw_cards_from_table_cursor(session: Dictionary, table: Dictionary, target_count: int, drawn: Array) -> bool:
	if bool(session.get("shoe_refilled_during_hand", false)):
		return false
	if typeof(session.get("shoe", [])) == TYPE_ARRAY and not (session.get("shoe", []) as Array).is_empty():
		return false
	var table_shoe_value: Variant = table.get("shoe", [])
	if typeof(table_shoe_value) != TYPE_ARRAY:
		return false
	var table_shoe: Array = table_shoe_value as Array
	var cursor: int = clampi(int(session.get("cards_consumed", 0)), 0, table_shoe.size())
	while drawn.size() < target_count and cursor < table_shoe.size():
		var card_value: Variant = table_shoe[cursor]
		cursor += 1
		if typeof(card_value) == TYPE_DICTIONARY:
			drawn.append((card_value as Dictionary).duplicate(true))
	session["cards_consumed"] = cursor
	session["shoe_remaining"] = maxi(0, table_shoe.size() - cursor)
	return drawn.size() >= target_count


func _refill_session_shoe(session: Dictionary, table: Dictionary) -> void:
	var refill_index := int(session.get("shoe_emergency_shuffle_count", 0)) + 1
	var rng := RngStream.new()
	rng.configure(JsonCoerceScript._stable_hash("%s:%s:%d:%d" % [
		str(table.get("table_name", "blackjack")),
		str(session.get("session_id", "")),
		int(table.get("hands_played", 0)),
		refill_index,
	]))
	session["shoe"] = _build_shoe(int(table.get("deck_count", 6)), rng)
	session["shoe_remaining"] = CardShoeScript.remaining_count(session.get("shoe", []))
	session["shoe_emergency_shuffle_count"] = refill_index
	session["shoe_refilled_during_hand"] = true


func _shoe_remaining_for_cursor(table: Dictionary, cards_consumed: int) -> int:
	var table_shoe_value: Variant = table.get("shoe", [])
	if typeof(table_shoe_value) != TYPE_ARRAY:
		return 0
	var table_shoe: Array = table_shoe_value as Array
	return maxi(0, table_shoe.size() - clampi(cards_consumed, 0, table_shoe.size()))


func _remaining_shoe_after_session(table: Dictionary, session: Dictionary) -> Array:
	var session_shoe: Array = _card_array(session.get("shoe", []))
	if not session_shoe.is_empty() or bool(session.get("shoe_refilled_during_hand", false)):
		return session_shoe
	var table_shoe_value: Variant = table.get("shoe", [])
	var remaining: Array = []
	if typeof(table_shoe_value) != TYPE_ARRAY:
		return remaining
	var table_shoe: Array = table_shoe_value as Array
	var cursor: int = clampi(int(session.get("cards_consumed", 0)), 0, table_shoe.size())
	for i in range(cursor, table_shoe.size()):
		var card_value: Variant = table_shoe[i]
		if typeof(card_value) == TYPE_DICTIONARY:
			remaining.append((card_value as Dictionary).duplicate(true))
	return remaining


func _compact_session_for_ui(ui_state: Dictionary) -> Dictionary:
	if not bool(ui_state.get("shoe_refilled_during_hand", false)) and not bool(ui_state.get("boss_duel_session", false)):
		ui_state.erase("shoe")
		if ui_state.has("cards_consumed"):
			ui_state["shoe_remaining"] = maxi(0, int(ui_state.get("shoe_remaining", 0)))
	return ui_state


func _apply_rourke_edge_to_session(session: Dictionary, edge: Dictionary) -> void:
	if not bool(edge.get("active", false)) or bool(edge.get("stripped", false)):
		return
	var hands := _hand_array(session.get("player_hands", []))
	var dealer := _card_array(session.get("dealer_cards", []))
	var shoe := _card_array(session.get("shoe", []))
	if hands.is_empty() or dealer.size() < 2 or shoe.is_empty():
		return
	session["boss_edge_original"] = {
		"player_hands": hands.duplicate(true),
		"dealer_cards": dealer.duplicate(true),
		"shoe": shoe.duplicate(true),
	}
	var high_index := _rourke_shoe_card_index(shoe, true)
	var low_index := _rourke_shoe_card_index(shoe, false)
	match str(edge.get("id", "")):
		"deck_stack":
			var player_hand: Dictionary = hands[0]
			var player_cards := _card_array(player_hand.get("cards", []))
			if not player_cards.is_empty() and low_index >= 0:
				var replaced_player: Dictionary = player_cards[0]
				player_cards[0] = shoe[low_index]
				shoe[low_index] = replaced_player
				player_hand["cards"] = player_cards
				hands[0] = player_hand
			if high_index >= 0:
				var replaced_upcard: Dictionary = dealer[0]
				dealer[0] = shoe[high_index]
				shoe[high_index] = replaced_upcard
		"hole_swap":
			if high_index >= 0:
				var replaced_hole: Dictionary = dealer[1]
				dealer[1] = shoe[high_index]
				shoe[high_index] = replaced_hole
	session["player_hands"] = hands
	session["dealer_cards"] = dealer
	session["shoe"] = shoe
	session["boss_edge_applied"] = str(edge.get("id", ""))


func _restore_rourke_edge_session(session: Dictionary) -> void:
	var original := _copy_dict(session.get("boss_edge_original", {}))
	if original.is_empty():
		return
	var hands := _hand_array(session.get("player_hands", []))
	var opening_hands := _hand_array(original.get("player_hands", []))
	var original_shoe := _card_array(original.get("shoe", []))
	if not hands.is_empty() and not opening_hands.is_empty():
		var hand: Dictionary = hands[0]
		var opening_hand: Dictionary = opening_hands[0]
		var cards := _card_array(hand.get("cards", []))
		var straight_cards := _card_array(opening_hand.get("cards", []))
		var player_draws := maxi(0, cards.size() - straight_cards.size())
		straight_cards.append_array(original_shoe.slice(0, player_draws))
		if straight_cards.size() == cards.size():
			hand["cards"] = straight_cards
			session["player_hands"] = hands
			session["shoe"] = original_shoe.slice(player_draws)
			session["shoe_remaining"] = (session["shoe"] as Array).size()
			session["initial_player_cards"] = _first_cards(straight_cards, 2)
	session["dealer_cards"] = _card_array(original.get("dealer_cards", []))
	session["initial_dealer_cards"] = _first_cards(_card_array(session.get("dealer_cards", [])), 2)
	session["count_challenge"] = {}
	session["count_answered"] = false
	session.erase("boss_edge_original")
	session.erase("boss_edge_applied")


func _rourke_shoe_card_index(shoe: Array, highest: bool) -> int:
	var best_index := -1
	var best_value := -1 if highest else 99
	for i in range(shoe.size()):
		if typeof(shoe[i]) != TYPE_DICTIONARY:
			continue
		var value := mini(10, int((shoe[i] as Dictionary).get("rank", 2)))
		if (highest and value > best_value) or (not highest and value < best_value):
			best_value = value
			best_index = i
	return best_index


func _first_cards(cards: Array, count: int) -> Array:
	var result: Array = []
	var limit: int = mini(maxi(0, count), cards.size())
	for i in range(limit):
		if typeof(cards[i]) == TYPE_DICTIONARY:
			result.append((cards[i] as Dictionary).duplicate(true))
	return result


func _build_shoe(deck_count: int, rng: RngStream) -> Array:
	return CardShoeScript.build_shoe(deck_count, rng)


func _deal_animation_event_array(value: Variant, duel: bool = false) -> Array:
	var events: Array = []
	for event_value in _dictionary_array(value):
		var event: Dictionary = event_value
		event["zone"] = str(event.get("zone", "player"))
		if duel and event.zone == "patron":
			continue
		event["hand_index"] = int(event.get("hand_index", 0))
		event["card_index"] = int(event.get("card_index", 0))
		event["delay_msec"] = maxi(0, int(event.get("delay_msec", 0)))
		event["duration_msec"] = maxi(80, int(event.get("duration_msec", DEAL_CARD_DURATION_MSEC)))
		event["scale"] = maxf(0.35, float(event.get("scale", 0.62)))
		event["card"] = _copy_dict(event.get("card", {}))
		# Rebase only the presentation copy, including replays from older saves.
		var origin := TableVisualsScript.event_vector(event.get("from", []), DEAL_CARD_SHOE_POS)
		if duel and event.get("label") != "hole reveal":
			origin = DUEL_SHOE_POS
		event["from"] = TableVisualsScript.event_point(origin)
		var target := TableVisualsScript.event_vector(event.get("to", []), Vector2(454, 224))
		if duel and event.zone == "player":
			target.x = minf(target.x, _player_hand_base_position(event.hand_index).x + 86.0)
		elif duel and event.zone == "dealer":
			target.x = minf(target.x, DealerSight.DUEL_ROW.x + 176.0)
		event["to"] = TableVisualsScript.event_point(target)
		event["label"] = str(event.get("label", "card"))
		events.append(event)
	return events


func _surface_deal_animation_events(surface_state: Dictionary) -> Array:
	if str(surface_state.get("deal_animation_id", "")) == draw_deal_events_cache_id:
		return draw_deal_events_cache
	if surface_state.has(DRAW_DEAL_EVENTS_CACHE_KEY):
		var cached_value: Variant = surface_state.get(DRAW_DEAL_EVENTS_CACHE_KEY, [])
		if typeof(cached_value) != TYPE_ARRAY:
			return []
		var cached_events: Array = cached_value as Array
		return cached_events
	return _deal_animation_event_array(surface_state.get("deal_animation_events", []))


func _deal_animation_duration_msec(events: Variant) -> int:
	if events is not Array:
		return 0
	var duration := 0
	for event_value in events:
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		duration = maxi(duration, maxi(0, int(event.get("delay_msec", 0))) + maxi(80, int(event.get("duration_msec", DEAL_CARD_DURATION_MSEC))) + 120)
	return duration


func _deal_presentation_active(session: Dictionary, now_msec: int = -1, animation_scale: float = 1.0, include_patron_motion: bool = false) -> bool:
	var animation_id := str(session.get("deal_animation_id", ""))
	if animation_id.is_empty():
		return false
	var started_msec := int(session.get("deal_started_msec", 0))
	if started_msec <= 0:
		return false
	now_msec = _blackjack_presentation_time_msec(session, now_msec)
	var duration_msec := _deal_animation_duration_msec(session.get("deal_animation_events", []))
	if include_patron_motion:
		duration_msec = maxi(duration_msec, _patron_action_animation_duration_msec(session.get("patron_action_events", [])))
	return _blackjack_animation_active(now_msec, started_msec, duration_msec, animation_scale)


func _count_settlement_bubbles_pending(session: Dictionary, now_msec: int = -1) -> bool:
	if not bool(session.get("settlement_count_revealed", false)) or bool(session.get("count_answered", false)):
		return false
	var challenge_value: Variant = session.get("count_challenge", {})
	if typeof(challenge_value) != TYPE_DICTIONARY:
		return false
	var challenge: Dictionary = challenge_value as Dictionary
	if challenge.is_empty():
		return false
	now_msec = _surface_time_for_count(session, now_msec)
	var clicked := _string_array(challenge.get("clicked_icons", []))
	var missed := _string_array(challenge.get("missed_icons", []))
	for icon_value in _dictionary_array(challenge.get("icons", [])):
		var icon: Dictionary = icon_value
		var icon_id := str(icon.get("id", ""))
		if icon_id.is_empty() or clicked.has(icon_id) or missed.has(icon_id):
			continue
		var spawn_msec := int(icon.get("spawn_msec", now_msec))
		var duration_msec := int(icon.get("duration_msec", COUNT_ICON_DURATION_MSEC))
		if now_msec <= spawn_msec + duration_msec:
			return true
	return false


func _patron_action_event_array(value: Variant) -> Array:
	var events: Array = []
	for event_value in _dictionary_array(value):
		var event: Dictionary = event_value
		var action := str(event.get("action", "stand"))
		if not ["hit", "stand"].has(action):
			action = "stand"
		events.append({
			"patron_index": maxi(0, int(event.get("patron_index", 0))),
			"patron_id": str(event.get("patron_id", "")),
			"name": str(event.get("name", "Patron")),
			"action": action,
			"label": str(event.get("label", action.to_upper())),
			"reason": str(event.get("reason", "")),
			"total_before": maxi(0, int(event.get("total_before", 0))),
			"total_after": maxi(0, int(event.get("total_after", event.get("total_before", 0)))),
			"dealer_known_total": maxi(0, int(event.get("dealer_known_total", 0))),
			"peek_informed": bool(event.get("peek_informed", false)),
			"delay_msec": maxi(0, int(event.get("delay_msec", 0))),
			"duration_msec": maxi(120, int(event.get("duration_msec", PATRON_DECISION_HIGHLIGHT_MSEC))),
		})
	return events


func _patron_action_animation_duration_msec(events: Variant) -> int:
	if events is not Array:
		return 0
	var duration := 0
	for event_value in events:
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		duration = maxi(duration, maxi(0, int(event.get("delay_msec", 0))) + maxi(120, int(event.get("duration_msec", PATRON_DECISION_HIGHLIGHT_MSEC))) + 120)
	return duration


func _settlement_next_deal_delay_msec(session: Dictionary, deal_events: Array) -> int:
	var delay := 0
	for event_value in deal_events:
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		delay = maxi(delay, int(event.get("delay_msec", 0)) + int(event.get("duration_msec", DEAL_CARD_DURATION_MSEC)))
	for event_value in _patron_action_event_array(session.get("patron_action_events", [])):
		var action_event: Dictionary = event_value
		delay = maxi(delay, int(action_event.get("delay_msec", 0)) + int(action_event.get("duration_msec", PATRON_DECISION_HIGHLIGHT_MSEC)))
	return delay + (PATRON_DECISION_STEP_DELAY_MSEC if delay > 0 else 0)


func _deal_animation_event(card_value: Variant, zone: String, hand_index: int, card_index: int, from_pos: Vector2, to_pos: Vector2, delay_msec: int, scale: float, label: String, duration_msec: int = DEAL_CARD_DURATION_MSEC) -> Dictionary:
	var card: Dictionary = _copy_dict(card_value)
	if card.is_empty():
		card = {"rank": 2, "suit": 0, "hidden": true}
	return {
		"zone": zone,
		"hand_index": hand_index,
		"card_index": card_index,
		"card": card,
		"from": TableVisualsScript.event_point(from_pos),
		"to": TableVisualsScript.event_point(to_pos),
		"delay_msec": maxi(0, delay_msec),
		"duration_msec": maxi(80, duration_msec),
		"scale": scale,
		"label": label,
	}


func _player_hand_base_position(hand_index: int) -> Vector2:
	var base_positions: Array = [Vector2(338, 248), Vector2(458, 248), Vector2(248, 282), Vector2(568, 282)]
	return base_positions[clampi(hand_index, 0, base_positions.size() - 1)]


func _player_hand_card_target(hand_index: int, card_index: int) -> Vector2:
	return _player_hand_base_position(hand_index) + Vector2(float(card_index) * 54.0 * PLAYER_CARD_SCALE, 0)


func _dealer_card_target(card_index: int) -> Vector2:
	return DealerSight.DUEL_ROW + Vector2(float(card_index) * 54.0 * DEALER_CARD_SCALE, 0)


func _patron_hand_card_target(patron_index: int, card_index: int) -> Vector2:
	return _patron_hand_base_position(patron_index) + Vector2(float(card_index) * 54.0 * PATRON_CARD_SCALE, 0)


func _patron_hand_base_position(patron_index: int) -> Vector2:
	var base := _patron_seat_position(patron_index)
	return base + Vector2(-28, 26)


func _initial_deal_animation_events(hands: Array, dealer_cards: Array, patron_hands: Array = []) -> Array:
	var events: Array = []
	var cards: Array = []
	if not hands.is_empty():
		var first_hand: Dictionary = hands[0]
		cards = _card_array(first_hand.get("cards", []))
	if cards.size() > 0:
		events.append(_deal_animation_event(cards[0], "player", 0, 0, DEAL_CARD_SHOE_POS, _player_hand_card_target(0, 0), DEAL_OPENING_FIRST_DELAY_MSEC, PLAYER_CARD_SCALE, "player first"))
	var dealer_delay := DEAL_OPENING_FIRST_DELAY_MSEC + DEAL_CARD_STAGGER_MSEC
	if cards.is_empty():
		dealer_delay = DEAL_OPENING_FIRST_DELAY_MSEC
	if dealer_cards.size() > 0:
		events.append(_deal_animation_event(dealer_cards[0], "dealer", 0, 0, DEAL_CARD_SHOE_POS, _dealer_card_target(0), dealer_delay, DEALER_CARD_SCALE, "dealer upcard"))
	if cards.size() > 1:
		events.append(_deal_animation_event(cards[1], "player", 0, 1, DEAL_CARD_SHOE_POS, _player_hand_card_target(0, 1), DEAL_OPENING_FIRST_DELAY_MSEC + DEAL_CARD_STAGGER_MSEC * 2, PLAYER_CARD_SCALE, "player second"))
	var hole_delay := DEAL_OPENING_FIRST_DELAY_MSEC + DEAL_CARD_STAGGER_MSEC * 3
	if cards.is_empty():
		hole_delay = DEAL_OPENING_FIRST_DELAY_MSEC + DEAL_CARD_STAGGER_MSEC
	if dealer_cards.size() > 1:
		var hole: Dictionary = (dealer_cards[1] as Dictionary).duplicate(true)
		hole["hidden"] = true
		events.append(_deal_animation_event(hole, "dealer", 0, 1, DEAL_CARD_SHOE_POS, _dealer_card_target(1), hole_delay, DEALER_CARD_SCALE, "hole card"))
	var delay := DEAL_OPENING_FIRST_DELAY_MSEC + DEAL_CARD_STAGGER_MSEC * 4
	if cards.is_empty():
		delay = DEAL_OPENING_FIRST_DELAY_MSEC + DEAL_CARD_STAGGER_MSEC * 2
	for patron_index in range(patron_hands.size()):
		var patron_hand: Dictionary = patron_hands[patron_index]
		var patron_cards: Array = _card_array(patron_hand.get("cards", []))
		for card_index in range(mini(patron_cards.size(), 2)):
			events.append(_deal_animation_event(patron_cards[card_index], "patron", patron_index, card_index, DEAL_CARD_SHOE_POS, _patron_hand_card_target(patron_index, card_index), delay, PATRON_CARD_SCALE, "patron card"))
			delay += int(float(DEAL_CARD_STAGGER_MSEC) * 0.72)
	return events


func _mark_deal_animation(session: Dictionary, suffix: String, events: Array = [], result_msec: int = -1) -> void:
	var started_msec := _blackjack_presentation_time_msec(session, result_msec)
	session["deal_animation_id"] = "%s:%s:%d" % [get_id(), suffix, started_msec]
	session["deal_started_msec"] = started_msec
	session["deal_animation_events"] = _deal_animation_event_array(events)


func _deal_to_active_hand(session: Dictionary, table: Dictionary) -> void:
	var hands: Array = _hand_array(session.get("player_hands", []))
	var active_index: int = clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	if active_index < 0 or active_index >= hands.size():
		return
	var hand: Dictionary = hands[active_index]
	var cards: Array = _card_array(hand.get("cards", []))
	cards.append(_draw_card_from_session(session, table))
	var new_card_index := cards.size() - 1
	var new_card: Dictionary = (cards[new_card_index] as Dictionary).duplicate(true)
	hand["cards"] = cards
	hand["blackjack_eligible"] = false
	_mark_deal_animation(session, "hand_%d_card_%d" % [active_index, cards.size()], [
		_deal_animation_event(new_card, "player", active_index, new_card_index, DEAL_CARD_SHOE_POS, _player_hand_card_target(active_index, new_card_index), 0, PLAYER_CARD_SCALE, "hit card")
	])
	var total := _hand_total(cards)
	if _is_bust(cards):
		hand["stood"] = true
		hand["terminal_reason"] = "bust"
	elif total == 21:
		hand["stood"] = true
		hand["terminal_reason"] = "21"
	hands[active_index] = hand
	session["player_hands"] = hands
	session["moves_made"] = true


func _stand_active_hand(session: Dictionary) -> void:
	var hands: Array = _hand_array(session.get("player_hands", []))
	var active_index: int = clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	if active_index >= 0 and active_index < hands.size():
		var hand: Dictionary = hands[active_index]
		hand["stood"] = true
		if str(hand.get("terminal_reason", "")).is_empty():
			hand["terminal_reason"] = "stand"
		hands[active_index] = hand
	session["player_hands"] = hands
	session["moves_made"] = true
	_advance_active_hand(session)


func _surrender_active_hand(session: Dictionary) -> void:
	var hands: Array = _hand_array(session.get("player_hands", []))
	var active_index: int = clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	if active_index >= 0 and active_index < hands.size():
		var hand: Dictionary = hands[active_index]
		hand["stood"] = true
		hand["surrendered"] = true
		hand["terminal_reason"] = "surrender"
		hands[active_index] = hand
	session["player_hands"] = hands
	session["moves_made"] = true
	_advance_active_hand(session)


func _double_active_hand(session: Dictionary, table: Dictionary) -> void:
	var hands: Array = _hand_array(session.get("player_hands", []))
	var active_index: int = clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	if active_index < 0 or active_index >= hands.size():
		return
	var hand: Dictionary = hands[active_index]
	hand["wager_multiplier"] = 2
	hand["doubled"] = true
	hands[active_index] = hand
	session["player_hands"] = hands
	_deal_to_active_hand(session, table)
	hands = _hand_array(session.get("player_hands", []))
	if active_index >= 0 and active_index < hands.size():
		hand = hands[active_index]
		hand["stood"] = true
		if str(hand.get("terminal_reason", "")).is_empty():
			hand["terminal_reason"] = "double"
		hands[active_index] = hand
	session["player_hands"] = hands
	session["moves_made"] = true
	_advance_active_hand(session)


func _split_active_hand(session: Dictionary, table: Dictionary) -> void:
	var hands: Array = _hand_array(session.get("player_hands", []))
	var active_index: int = clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	if active_index < 0 or active_index >= hands.size():
		return
	var hand: Dictionary = hands[active_index]
	var cards: Array = _card_array(hand.get("cards", []))
	if cards.size() != 2:
		return
	var first_draw: Dictionary = _draw_card_from_session(session, table)
	var second_draw: Dictionary = _draw_card_from_session(session, table)
	var first_hand := {
		"cards": [cards[0], first_draw],
		"wager_multiplier": 1,
		"stood": false,
		"doubled": false,
		"split": true,
		"blackjack_eligible": _card_rank_value(cards[0]) == RANK_ACE,
	}
	var second_hand := {
		"cards": [cards[1], second_draw],
		"wager_multiplier": 1,
		"stood": false,
		"doubled": false,
		"split": true,
		"blackjack_eligible": _card_rank_value(cards[1]) == RANK_ACE,
	}
	hands.remove_at(active_index)
	hands.insert(active_index, second_hand)
	hands.insert(active_index, first_hand)
	session["player_hands"] = hands
	session["active_hand_index"] = active_index
	session["split_count"] = int(session.get("split_count", 0)) + 1
	var first_cards: Array = _card_array(first_hand.get("cards", []))
	var second_cards: Array = _card_array(second_hand.get("cards", []))
	var split_events: Array = [
		_deal_animation_event(cards[1], "player", active_index + 1, 0, _player_hand_card_target(active_index, 1), _player_hand_card_target(active_index + 1, 0), 0, PLAYER_CARD_SCALE, "split slide", 300),
	]
	if first_cards.size() > 1:
		split_events.append(_deal_animation_event(first_cards[1], "player", active_index, 1, DEAL_CARD_SHOE_POS, _player_hand_card_target(active_index, 1), 130, PLAYER_CARD_SCALE, "split first draw"))
	if second_cards.size() > 1:
		split_events.append(_deal_animation_event(second_cards[1], "player", active_index + 1, 1, DEAL_CARD_SHOE_POS, _player_hand_card_target(active_index + 1, 1), 315, PLAYER_CARD_SCALE, "split second draw"))
	_mark_deal_animation(session, "split_%d_%d" % [active_index, int(session.get("split_count", 0))], split_events)
	session["moves_made"] = true
	_autoadvance_finished_hands(session)


func _autoadvance_finished_hands(session: Dictionary) -> void:
	var hands: Array = _hand_array(session.get("player_hands", []))
	var active_index: int = int(session.get("active_hand_index", 0))
	if active_index >= 0 and active_index < hands.size():
		var active: Dictionary = hands[active_index]
		var total := _hand_total(_card_array(active.get("cards", [])))
		if bool(active.get("stood", false)) or total >= 21:
			active["stood"] = true
			if str(active.get("terminal_reason", "")).is_empty():
				active["terminal_reason"] = "bust" if total > 21 else "21" if total == 21 else "stand"
			hands[active_index] = active
			session["player_hands"] = hands
			_advance_active_hand(session)


func _advance_active_hand(session: Dictionary) -> void:
	var hands: Array = _hand_array(session.get("player_hands", []))
	for i in range(hands.size()):
		var hand: Dictionary = hands[i]
		if not bool(hand.get("stood", false)) and not _is_bust(_card_array(hand.get("cards", []))):
			session["active_hand_index"] = i
			return
	session["active_hand_index"] = maxi(0, hands.size() - 1)


func _stand_all_hands(session: Dictionary) -> void:
	var hands: Array = _hand_array(session.get("player_hands", []))
	for i in range(hands.size()):
		var hand: Dictionary = hands[i]
		hand["stood"] = true
		if str(hand.get("terminal_reason", "")).is_empty():
			hand["terminal_reason"] = "stand"
		hands[i] = hand
	session["player_hands"] = hands
	session["active_hand_index"] = maxi(0, hands.size() - 1)


func _dealer_final_cards(session: Dictionary, table: Dictionary) -> Array:
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	if bool(session.get("settlement_preview_complete", false)):
		session["settlement_deal_animation_events"] = []
		return dealer_cards
	var rules: Dictionary = _table_rules(table)
	var settlement_events: Array = [] if session.has("peek_turned_msec") else _dealer_hole_reveal_animation_events(dealer_cards)
	if _dealer_has_blackjack(dealer_cards):
		session["settlement_deal_animation_events"] = settlement_events
		session["dealer_cards"] = dealer_cards
		return dealer_cards
	settlement_events.append_array(_play_patron_hands_for_settlement(session, table))
	var dealer_draw_needed := false
	for hand_value in _hand_array(session.get("player_hands", [])):
		var hand: Dictionary = hand_value
		if not bool(hand.get("surrendered", false)) and not _is_natural_blackjack(hand):
			dealer_draw_needed = true
			break
	if not dealer_draw_needed:
		for patron_hand_value in _hand_array(session.get("patron_hands", [])):
			var patron_hand: Dictionary = patron_hand_value
			if not bool(patron_hand.get("surrendered", false)) and not _is_natural_blackjack(patron_hand):
				dealer_draw_needed = true
				break
	if not dealer_draw_needed:
		session["settlement_deal_animation_events"] = settlement_events
		session["dealer_cards"] = dealer_cards
		return dealer_cards
	var dealer_draw_base_delay := _settlement_next_deal_delay_msec(session, settlement_events)
	var dealer_draw_index := 0
	while true:
		var info: Dictionary = _hand_total_info(dealer_cards)
		var total: int = int(info.get("total", 0))
		var soft: bool = bool(info.get("soft", false))
		var should_hit := total < 17 or (total == 17 and soft and bool(rules.get("dealer_hits_soft_17", false)))
		if not should_hit:
			break
		dealer_cards.append(_draw_card_from_session(session, table))
		var new_card_index := dealer_cards.size() - 1
		var new_card: Dictionary = (dealer_cards[new_card_index] as Dictionary).duplicate(true)
		settlement_events.append(_deal_animation_event(new_card, "dealer", 0, new_card_index, DEAL_CARD_SHOE_POS, _dealer_card_target(new_card_index), dealer_draw_base_delay + dealer_draw_index * 145, DEALER_CARD_SCALE, "dealer draw"))
		dealer_draw_index += 1
	session["settlement_deal_animation_events"] = settlement_events
	session["dealer_cards"] = dealer_cards
	return dealer_cards


func _dealer_hole_reveal_animation_events(dealer_cards: Array) -> Array:
	if dealer_cards.size() < 2 or typeof(dealer_cards[1]) != TYPE_DICTIONARY:
		return []
	var hole_card: Dictionary = (dealer_cards[1] as Dictionary).duplicate(true)
	hole_card.erase("hidden")
	return [
		_deal_animation_event(
			hole_card,
			"dealer",
			0,
			1,
			_dealer_card_target(1),
			_dealer_card_target(1),
			DEAL_HOLE_REVEAL_DELAY_MSEC,
			DEALER_CARD_SCALE,
			"hole reveal",
			DEAL_HOLE_REVEAL_DURATION_MSEC
		)
	]


func _play_patron_hands_for_settlement(session: Dictionary, table: Dictionary) -> Array:
	var events: Array = []
	var action_events: Array = []
	var patron_hands: Array = _hand_array(session.get("patron_hands", []))
	session["patron_action_events"] = []
	if patron_hands.is_empty():
		return events
	var decision_delay := PATRON_DECISION_START_DELAY_MSEC
	for patron_index in range(patron_hands.size()):
		var hand: Dictionary = patron_hands[patron_index]
		var cards: Array = _card_array(hand.get("cards", []))
		while not cards.is_empty() and not _is_bust(cards):
			var decision: Dictionary = _patron_decision_for_hand(cards, hand, patron_index, session)
			var action := str(decision.get("action", "stand"))
			var total_before := _hand_total(cards)
			action_events.append(_patron_action_event(hand, patron_index, action, total_before, total_before, decision, decision_delay))
			decision_delay += PATRON_DECISION_STEP_DELAY_MSEC
			if action != "hit":
				break
			cards.append(_draw_card_from_session(session, table))
			var new_card_index := cards.size() - 1
			var new_card: Dictionary = (cards[new_card_index] as Dictionary).duplicate(true)
			var total_after := _hand_total(cards)
			var hit_event: Dictionary = action_events[action_events.size() - 1]
			hit_event["total_after"] = total_after
			action_events[action_events.size() - 1] = hit_event
			var card_delay := maxi(0, decision_delay - PATRON_DECISION_STEP_DELAY_MSEC + PATRON_HIT_CARD_DELAY_MSEC)
			events.append(_deal_animation_event(new_card, "patron", patron_index, new_card_index, DEAL_CARD_SHOE_POS, _patron_hand_card_target(patron_index, new_card_index), card_delay, PATRON_CARD_SCALE, "patron hit"))
			decision_delay = maxi(decision_delay, card_delay + DEAL_CARD_DURATION_MSEC + 120)
			if total_after >= 21:
				break
		hand["cards"] = cards
		hand["stood"] = true
		var total := _hand_total(cards)
		if total > 21:
			hand["terminal_reason"] = "bust"
		elif total == 21:
			hand["terminal_reason"] = "21"
		elif str(hand.get("terminal_reason", "")).is_empty():
			hand["terminal_reason"] = "stand"
		hand["last_action"] = "hit" if _patron_hand_hit_count(action_events, patron_index) > 0 else "stand"
		hand["last_action_label"] = str(_latest_patron_action_event(action_events, patron_index).get("label", str(hand.get("last_action", "stand")).to_upper()))
		hand["last_decision_reason"] = str(_latest_patron_action_event(action_events, patron_index).get("reason", ""))
		hand["peek_informed"] = bool(_latest_patron_action_event(action_events, patron_index).get("peek_informed", false))
		patron_hands[patron_index] = hand
	session["patron_hands"] = patron_hands
	session["patron_action_events"] = _patron_action_event_array(action_events)
	return events


func _patron_decision_for_hand(cards: Array, hand: Dictionary, patron_index: int, session: Dictionary) -> Dictionary:
	var baseline_hit := _patron_should_hit(cards, hand, patron_index)
	var total := _hand_total(cards)
	if cards.is_empty() or total > 21:
		return {"action": "stand", "reason": "locked", "peek_informed": false}
	if not _strategy_hole_card_advantage_active(session):
		return {
			"action": "hit" if baseline_hit else "stand",
			"reason": _patron_baseline_reason(hand, patron_index),
			"peek_informed": false,
		}
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	if dealer_cards.size() < 2:
		return {
			"action": "hit" if baseline_hit else "stand",
			"reason": _patron_baseline_reason(hand, patron_index),
			"peek_informed": false,
		}
	var dealer_total := _hand_total(_first_cards(dealer_cards, 2))
	if dealer_total >= 17 and dealer_total <= 21 and total < dealer_total:
		if total <= _patron_peek_chase_limit(hand, patron_index):
			return {
				"action": "hit",
				"reason": "known dealer %d beats %d" % [dealer_total, total],
				"peek_informed": true,
				"dealer_known_total": dealer_total,
			}
		return {
			"action": "stand",
			"reason": "won't chase dealer %d" % dealer_total,
			"peek_informed": true,
			"dealer_known_total": dealer_total,
		}
	if dealer_total >= 12 and dealer_total <= 16 and total >= 12:
		return {
			"action": "stand",
			"reason": "dealer stiff %d" % dealer_total,
			"peek_informed": true,
			"dealer_known_total": dealer_total,
		}
	return {
		"action": "hit" if baseline_hit else "stand",
		"reason": _patron_baseline_reason(hand, patron_index),
		"peek_informed": false,
		"dealer_known_total": dealer_total,
	}


func _patron_action_event(hand: Dictionary, patron_index: int, action: String, total_before: int, total_after: int, decision: Dictionary, delay_msec: int) -> Dictionary:
	var label := "HIT" if action == "hit" else "STAND"
	if bool(decision.get("peek_informed", false)):
		label = "PEEK %s" % label
	return {
		"patron_index": patron_index,
		"patron_id": str(hand.get("patron_id", "patron_%d" % patron_index)),
		"name": str(hand.get("name", "Patron")),
		"action": action,
		"label": label,
		"reason": str(decision.get("reason", "")),
		"total_before": total_before,
		"total_after": total_after,
		"dealer_known_total": int(decision.get("dealer_known_total", 0)),
		"peek_informed": bool(decision.get("peek_informed", false)),
		"delay_msec": delay_msec,
		"duration_msec": PATRON_DECISION_HIGHLIGHT_MSEC,
	}


func _latest_patron_action_event(events: Array, patron_index: int) -> Dictionary:
	for i in range(events.size() - 1, -1, -1):
		if typeof(events[i]) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = events[i]
		if int(event.get("patron_index", -1)) == patron_index:
			return event
	return {}


func _patron_hand_hit_count(events: Array, patron_index: int) -> int:
	var hits := 0
	for event_value in events:
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		if int(event.get("patron_index", -1)) == patron_index and str(event.get("action", "")) == "hit":
			hits += 1
	return hits


func _patron_baseline_reason(hand: Dictionary, patron_index: int) -> String:
	var temper := str(hand.get("temper", "careless"))
	if temper == "sharp" or patron_index % 3 == 1:
		return "sharp table read"
	if temper == "nosy":
		return "nosy table read"
	return "table habit"


func _patron_peek_chase_limit(hand: Dictionary, patron_index: int) -> int:
	var temper := str(hand.get("temper", "careless"))
	if temper == "sharp" or patron_index % 3 == 1:
		return 18
	if temper == "nosy":
		return 17
	return 16


func _patron_should_hit(cards: Array, hand: Dictionary, patron_index: int) -> bool:
	if cards.is_empty() or _is_bust(cards):
		return false
	var total := _hand_total(cards)
	if total <= 11:
		return true
	if total >= 17:
		return false
	var temper := str(hand.get("temper", "careless"))
	var stand_total := 16
	if temper == "sharp" or patron_index % 3 == 1:
		stand_total = 17
	elif temper == "nosy":
		stand_total = 15
	return total < stand_total


func _blackjack_natural_profit(wager: int) -> int:
	return maxi(1, int(floor(float(wager) * 1.5)))


func _settle_player_hands(hands: Array, dealer_cards: Array, stake: int, sit_out: bool = false) -> Array:
	var results: Array = []
	var dealer_total := _hand_total(dealer_cards)
	var dealer_blackjack := _dealer_has_blackjack(dealer_cards)
	for hand: Dictionary in hands:
		var settled := _settle_hand(hand, dealer_total, dealer_blackjack, stake)
		if sit_out:
			settled["bankroll_delta"] = 0
			settled["wager"] = 0
			settled["sat_out"] = true
		results.append(settled)
	return results


func _net_result(results: Array) -> int:
	var delta := 0
	for result: Dictionary in results:
		delta += int(result.get("bankroll_delta", 0))
	return delta


func _settle_hand(hand: Dictionary, dealer_total: int, dealer_blackjack: bool, base_stake: int) -> Dictionary:
	var cards: Array = _card_array(hand.get("cards", []))
	var wager: int = maxi(1, base_stake) * maxi(1, int(hand.get("wager_multiplier", 1)))
	var player_total: int = _hand_total(cards)
	var player_blackjack: bool = _is_natural_blackjack(hand)
	var dealer_bust: bool = dealer_total > 21
	var outcome := "push"
	var delta := 0
	if bool(hand.get("surrendered", false)):
		outcome = "surrender"
		delta = -int(ceil(float(wager) * 0.5))
	elif player_blackjack and dealer_blackjack:
		outcome = "push"
	elif player_blackjack:
		outcome = "blackjack"
		delta = _blackjack_natural_profit(wager)
	elif dealer_blackjack:
		outcome = "dealer_blackjack"
		delta = -wager
	elif player_total > 21:
		outcome = "bust"
		delta = -wager
	elif dealer_bust:
		outcome = "dealer_bust"
		delta = wager
	elif player_total > dealer_total:
		outcome = "win"
		delta = wager
	elif player_total < dealer_total:
		outcome = "lose"
		delta = -wager
	return {
		"outcome": outcome,
		"bankroll_delta": delta,
		"wager": wager,
		"player_total": player_total,
		"dealer_total": dealer_total,
		"doubled": bool(hand.get("doubled", false)),
		"split": bool(hand.get("split", false)),
		"surrendered": bool(hand.get("surrendered", false)),
		"blackjack": player_blackjack,
	}


func _settle_side_bets(session: Dictionary, table: Dictionary, dealer_cards: Array, stake: int, run_state: RunState) -> Array:
	var results: Array = []
	var active_ids: Array = _string_array(session.get("blackjack_side_bets", []))
	if active_ids.is_empty():
		return results
	var hands: Array = _hand_array(session.get("player_hands", []))
	if hands.is_empty():
		return results
	var first_hand: Dictionary = hands[0]
	var initial_player_cards: Array = _card_array(session.get("initial_player_cards", []))
	if initial_player_cards.is_empty():
		initial_player_cards = _first_cards(_card_array(first_hand.get("cards", [])), 2)
	var initial_dealer_cards: Array = _card_array(session.get("initial_dealer_cards", []))
	if initial_dealer_cards.is_empty():
		initial_dealer_cards = _first_cards(dealer_cards, 2)
	var available: Array = _available_side_bets_for_session(table, session)
	for bet in available:
		var bet_id := str(bet.get("id", ""))
		if not active_ids.has(bet_id):
			continue
		var bet_stake: int = _side_bet_stake(int(session.get("bet_base", stake)), bet, run_state)
		var dealer_cards_for_bet: Array = dealer_cards if bet_id == "buster" else initial_dealer_cards
		var settled: Dictionary = _side_bet_result(bet, initial_player_cards, dealer_cards_for_bet, bet_stake, run_state)
		results.append(settled)
	return results


func _side_bet_result(bet: Dictionary, player_cards: Array, dealer_cards: Array, bet_stake: int, run_state: RunState) -> Dictionary:
	var bet_id := str(bet.get("id", ""))
	var payout_mult := 0
	var detail := "miss"
	match bet_id:
		"perfect_pairs":
			var pair: Dictionary = _perfect_pairs_payout(player_cards)
			payout_mult = int(pair.get("payout", 0))
			detail = str(pair.get("detail", "miss"))
		"twenty_one_three":
			var combo: Dictionary = _twenty_one_three_payout(player_cards, dealer_cards)
			payout_mult = int(combo.get("payout", 0))
			detail = str(combo.get("detail", "miss"))
		"lucky_ladies":
			var ladies: Dictionary = _lucky_ladies_payout(player_cards, dealer_cards)
			payout_mult = int(ladies.get("payout", 0))
			detail = str(ladies.get("detail", "miss"))
		"royal_match":
			var royal: Dictionary = _royal_match_payout(player_cards)
			payout_mult = int(royal.get("payout", 0))
			detail = str(royal.get("detail", "miss"))
		"insurance":
			var insurance: Dictionary = _insurance_payout(dealer_cards)
			payout_mult = int(insurance.get("payout", 0))
			detail = str(insurance.get("detail", "miss"))
		"buster":
			var buster: Dictionary = _buster_payout(dealer_cards)
			payout_mult = int(buster.get("payout", 0))
			detail = str(buster.get("detail", "miss"))
	var payout_multiplier := 1
	if bet_id == "lucky_ladies":
		payout_multiplier = maxi(1, _item_effect_total("blackjack_lucky_ladies_payout_multiplier", run_state))
		if payout_mult > 0 and payout_multiplier > 1:
			payout_mult *= payout_multiplier
			detail = "%s, compact doubled" % detail
	var bonus_mult: int = _item_effect_total("blackjack_side_bet_bonus", run_state)
	if payout_mult > 0:
		payout_mult += bonus_mult
	var loss_reduction: int = _item_effect_total("blackjack_side_bet_loss_reduction", run_state)
	var delta := (bet_stake * payout_mult) if payout_mult > 0 else -maxi(0, bet_stake - loss_reduction)
	return {
		"id": bet_id,
		"label": str(bet.get("label", bet_id)),
		"stake": bet_stake,
		"payout_mult": payout_mult,
		"item_payout_multiplier": payout_multiplier,
		"bankroll_delta": delta,
		"won": payout_mult > 0,
		"detail": detail,
	}


func _counter_observation_samples(value: Variant) -> Array:
	var samples: Array = []
	if typeof(value) != TYPE_ARRAY:
		return samples
	for sample_value in value as Array:
		if typeof(sample_value) != TYPE_DICTIONARY:
			continue
		var sample := sample_value as Dictionary
		var bet := maxi(1, int(sample.get("bet", 1)))
		samples.append({
			"count": clampi(int(sample.get("count", 0)), -52, 52),
			"bet": bet,
		})
	while samples.size() > COUNTER_SURVEILLANCE_SAMPLE_LIMIT:
		samples.pop_front()
	return samples


func _counter_bet_count_correlation(samples: Array) -> float:
	if samples.size() < 3:
		return 0.0
	var count_mean := 0.0
	var bet_mean := 0.0
	for sample_value in samples:
		var sample: Dictionary = sample_value
		count_mean += float(sample.get("count", 0))
		bet_mean += float(sample.get("bet", 1))
	count_mean /= float(samples.size())
	bet_mean /= float(samples.size())
	var covariance := 0.0
	var count_variance := 0.0
	var bet_variance := 0.0
	for sample_value in samples:
		var sample: Dictionary = sample_value
		var count_offset := float(sample.get("count", 0)) - count_mean
		var bet_offset := float(sample.get("bet", 1)) - bet_mean
		covariance += count_offset * bet_offset
		count_variance += count_offset * count_offset
		bet_variance += bet_offset * bet_offset
	if count_variance <= 0.0001 or bet_variance <= 0.0001:
		return 0.0
	return clampf(covariance / sqrt(count_variance * bet_variance), -1.0, 1.0)


func _counter_surveillance_for_hand(session: Dictionary, table: Dictionary, stake: int) -> Dictionary:
	var challenge: Dictionary = _copy_dict(session.get("count_challenge", {}))
	var missed_count := (_string_array(challenge.get("missed_icons", []))).size()
	var bad_hits := maxi(0, int(challenge.get("bad_hits", 0)))
	var target_delta := int(challenge.get("target_delta", 0))
	var declared_delta := int(session.get("count_delta", challenge.get("recorded_delta", 0)))
	var count_distance: int = absi(target_delta - declared_delta)
	var error_units := clampi(maxi(missed_count + bad_hits, count_distance), 0, 8)
	if not bool(session.get("count_correct", false)) and error_units == 0:
		error_units = 1

	var samples := _counter_observation_samples(table.get("counter_observation_samples", []))
	var previous: Dictionary = samples[-1] if not samples.is_empty() else {}
	var true_count := clampi(int(table.get("running_count", 0)), -52, 52)
	var wager := maxi(1, stake)
	samples.append({"count": true_count, "bet": wager})
	while samples.size() > COUNTER_SURVEILLANCE_SAMPLE_LIMIT:
		samples.pop_front()
	var observed_hands := maxi(0, int(table.get("counter_observation_hands", 0))) + 1
	var previous_bet := maxi(1, int(previous.get("bet", wager)))
	var previous_count := int(previous.get("count", true_count))
	var bet_delta := wager - previous_bet
	var bet_signal_heat := 0
	var signal_reasons: Array[String] = []
	if not previous.is_empty():
		var meaningful_increase := bet_delta >= maxi(2, int(ceil(float(previous_bet) * 0.50)))
		var meaningful_decrease := -bet_delta >= maxi(2, int(ceil(float(previous_bet) * 0.40)))
		if true_count >= 2 and meaningful_increase:
			bet_signal_heat = 2 + mini(2, int(floor(float(true_count) / 2.0)))
			if wager >= previous_bet * 2:
				bet_signal_heat += 1
			signal_reasons.append("the wager rose with a favorable shoe")
		elif previous_count >= 2 and true_count <= 0 and meaningful_decrease:
			bet_signal_heat = 2
			signal_reasons.append("the wager fell as the shoe cooled")
		elif true_count - previous_count >= 2 and meaningful_increase:
			bet_signal_heat = 1
			signal_reasons.append("the wager tracked a rising count")

	var min_bet := wager
	var max_bet := wager
	for sample_value in samples:
		var sample: Dictionary = sample_value
		var sample_bet := maxi(1, int(sample.get("bet", 1)))
		min_bet = mini(min_bet, sample_bet)
		max_bet = maxi(max_bet, sample_bet)
	var bet_spread := float(max_bet) / float(maxi(1, min_bet))
	var correlation := _counter_bet_count_correlation(samples)
	var correlation_heat := 0
	if bet_delta != 0 and observed_hands >= COUNTER_SURVEILLANCE_MIN_HANDS and samples.size() >= COUNTER_SURVEILLANCE_MIN_HANDS and bet_spread >= 2.0:
		if correlation >= COUNTER_SURVEILLANCE_STRONG_CORRELATION and bet_spread >= 3.0:
			correlation_heat = 3
			signal_reasons.append("surveillance confirms a strong count-to-bet pattern")
		elif correlation >= COUNTER_SURVEILLANCE_CORRELATION_THRESHOLD:
			correlation_heat = 1
			signal_reasons.append("surveillance sees a developing count-to-bet pattern")

	var prior_miss_streak := maxi(0, int(table.get("counter_miss_streak", 0)))
	var miss_streak := prior_miss_streak + 1 if error_units > 0 else 0
	var miss_heat := 0
	if error_units > 0:
		miss_heat = mini(COUNTER_SURVEILLANCE_MAX_MISS_HEAT, 1 + maxi(0, error_units - 1) * 2 + mini(2, prior_miss_streak))
		signal_reasons.append("visible count errors draw dealer attention")

	var evidence_add := bet_signal_heat + correlation_heat + (2 if miss_streak >= 2 else 1 if error_units > 0 else 0)
	var evidence_points := clampi(int(table.get("counter_evidence_points", 0)) + evidence_add, 0, 100)
	var significant_pattern := bet_signal_heat >= 3 or correlation_heat >= 3 or (miss_streak >= 2 and miss_heat >= 3)
	var catch_chance := 0
	if observed_hands >= COUNTER_SURVEILLANCE_MIN_HANDS and (bet_signal_heat > 0 or correlation_heat > 0):
		catch_chance = clampi(4 + evidence_points / 2 + bet_signal_heat * 3 + correlation_heat * 4, 0, 58)
	elif miss_streak >= 3:
		catch_chance = clampi(3 + evidence_points / 3, 0, 24)
	var heat := clampi(bet_signal_heat + correlation_heat + miss_heat, 0, 10)
	return {
		"observed_hands": observed_hands,
		"samples": samples,
		"true_count_at_bet": true_count,
		"current_bet": wager,
		"previous_bet": previous_bet,
		"bet_delta": bet_delta,
		"bet_spread": bet_spread,
		"correlation": correlation,
		"bet_signal_heat": bet_signal_heat,
		"correlation_heat": correlation_heat,
		"miss_heat": miss_heat,
		"error_units": error_units,
		"missed_icons": missed_count,
		"bad_hits": bad_hits,
		"miss_streak": miss_streak,
		"evidence_add": evidence_add,
		"evidence_points": evidence_points,
		"heat": heat,
		"catch_chance": catch_chance,
		"significant_pattern": significant_pattern,
		"signal_reasons": signal_reasons,
	}


func _cheat_detection_for_hand(session: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary, rng: RngStream, stake: int) -> Dictionary:
	var cheats: Dictionary = _copy_dict(session.get("cheats_used", {}))
	var used_peek: bool = bool(cheats.get("peek_hole_card", false))
	var used_count: bool = bool(cheats.get("count_cards", false)) or bool(session.get("count_attempted", false)) or bool(session.get("count_answered", false))
	var strategy_events: Array = _dictionary_array(session.get("strategy_deviation_events", []))
	var used_strategy := not strategy_events.is_empty()
	if not used_peek and not used_count and not used_strategy:
		return {"suspicion_delta": 0, "caught": false, "message": ""}
	var base_heat := 0
	var catch_chance := 0
	var ordinary_strategy_count := 0
	var count_advantage_score := 0
	var hole_card_advantage_score := 0
	var counter_surveillance: Dictionary = {}
	for event_value in strategy_events:
		var event: Dictionary = event_value
		var information_source := str(event.get("information_source", "ordinary"))
		var event_score := maxi(1, int(event.get("score", 1)))
		match information_source:
			"count":
				count_advantage_score += event_score
			"hole_card":
				hole_card_advantage_score += event_score
			_:
				ordinary_strategy_count += 1
	var advantage_strategy_score := count_advantage_score + hole_card_advantage_score
	if used_peek:
		catch_chance = maxi(catch_chance, int(table.get("dealer_catch_base", 10)))
		var snitch_risk: int = _patron_snitch_risk(table, session)
		var dealer_focus: Dictionary = _dealer_focus_state(table, session, run_state, snitch_risk)
		base_heat += 5 + clampi(int(session.get("peek_linger_heat", 0)), 0, 6)
		catch_chance += 8
		if bool(session.get("peek_had_window", false)):
			catch_chance -= 10
			base_heat = maxi(1, base_heat - 3)
		else:
			base_heat += 14
			catch_chance += 28
		catch_chance += int(float(int(dealer_focus.get("attention_meter", 0))) / 8.0)
		if snitch_risk > 0:
			base_heat += int(ceil(float(snitch_risk) / 12.0))
			catch_chance += int(ceil(float(snitch_risk) / 4.0))
	if used_count:
		counter_surveillance = _counter_surveillance_for_hand(session, table, stake)
		base_heat += int(counter_surveillance.get("heat", 0))
		catch_chance = maxi(catch_chance, int(counter_surveillance.get("catch_chance", 0)))
		if int(counter_surveillance.get("heat", 0)) > 0:
			base_heat += _item_effect_total("blackjack_count_heat_delta", run_state)
	if used_strategy:
		var profile: Dictionary = _copy_dict(table.get("dealer_profile", {}))
		var response := str(profile.get("strategy_response", "watch"))
		var scrutiny := clampi(int(profile.get("strategy_scrutiny", 10)), 0, 30)
		if ordinary_strategy_count > 0:
			base_heat += mini(ORDINARY_STRATEGY_HEAT_MAX, ordinary_strategy_count)
			catch_chance += mini(6, ordinary_strategy_count * 2 + int(float(scrutiny) / 12.0))
		if count_advantage_score > 0:
			base_heat += COUNT_ADVANTAGE_BASE_HEAT + count_advantage_score * 3
			catch_chance = maxi(catch_chance, int(table.get("dealer_catch_base", 10)))
			catch_chance += 14 + count_advantage_score * 8 + int(float(scrutiny) / 3.0)
		if hole_card_advantage_score > 0:
			base_heat += HOLE_CARD_ADVANTAGE_BASE_HEAT + hole_card_advantage_score * 4
			catch_chance = maxi(catch_chance, int(table.get("dealer_catch_base", 10)))
			catch_chance += 20 + hole_card_advantage_score * 9 + int(float(scrutiny) / 2.0)
		if advantage_strategy_score > 0 and response == "heat":
			base_heat += 5
		elif advantage_strategy_score > 0 and response == "both":
			base_heat += 3
		if bool(session.get("strategy_confronted", false)):
			base_heat += clampi(int(session.get("strategy_confrontation_heat", 0)), 0, STRATEGY_DEVIATION_MAX_HEAT)
			catch_chance += 20 if advantage_strategy_score > 0 else 4
	var count_pattern_exposed := bool(counter_surveillance.get("significant_pattern", false))
	var blatant_advantage_play := used_peek or count_pattern_exposed or advantage_strategy_score > 0
	if blatant_advantage_play:
		base_heat += run_state.security_risk_bonus("cheat")
		catch_chance += run_state.security_risk_bonus("cheat") * 2
	var pit_boss: Dictionary = run_state.pit_boss_watch_status(environment)
	var pit_boss_heat_bonus := 0
	if blatant_advantage_play and bool(pit_boss.get("active", false)):
		pit_boss_heat_bonus = int(pit_boss.get("cheat_heat_bonus", 0))
		catch_chance += pit_boss_heat_bonus
		base_heat += pit_boss_heat_bonus
	if base_heat > 0:
		base_heat += _item_effect_total("cheat_suspicion_delta", run_state)
	if used_peek:
		base_heat += _item_effect_total("blackjack_peek_heat_delta", run_state)
	catch_chance += _item_effect_total("blackjack_dealer_catch_chance", run_state)
	catch_chance = run_state.crew_play_adjust_detection_chance(clampi(catch_chance, 0, 95), environment)
	var strategy_confronted := bool(session.get("strategy_confronted", false))
	var caught := strategy_confronted or rng.randi_range(1, 100) <= catch_chance
	var heat := maxi(0, base_heat)
	if caught:
		var catch_heat_bonus := maxi(6, int(table.get("catch_heat", 18)))
		if used_count and not used_peek and hole_card_advantage_score <= 0:
			catch_heat_bonus = COUNTER_SURVEILLANCE_CAUGHT_BONUS + mini(3, int(counter_surveillance.get("evidence_points", 0)) / 20)
		if not blatant_advantage_play:
			catch_heat_bonus = 1
		heat += catch_heat_bonus
	heat = run_state.crew_play_adjust_suspicion(heat, get_id(), environment)
	var message := "The dealer confronts the off-book line." if strategy_confronted else "The dealer clocks the move." if caught else "The risky move slides by."
	if used_count and not caught and int(counter_surveillance.get("heat", 0)) == 0 and advantage_strategy_score == 0 and not used_peek:
		message = "The count stays mental; the dealer sees an ordinary wager."
	elif used_count and bool(session.get("count_correct", false)) and advantage_strategy_score > 0:
		message = "%s The count lands clean, but the information-driven play gives it away." % message
	elif used_count and bool(session.get("count_correct", false)):
		message = "%s The count lands clean." % message
	elif used_count:
		message = "%s The count drifts." % message
	if used_strategy and not strategy_confronted:
		message = "%s The odd strategy line is noted." % message
	return {
		"suspicion_delta": heat,
		"caught": caught,
		"catch_chance": catch_chance,
		"message": message,
		"used_peek": used_peek,
		"used_count": used_count,
		"used_strategy_deviation": used_strategy,
		"ordinary_strategy_count": ordinary_strategy_count,
		"count_advantage_score": count_advantage_score,
		"hole_card_advantage_score": hole_card_advantage_score,
		"advantage_play": blatant_advantage_play,
		"strategy_confronted": strategy_confronted,
		"strategy_deviation_events": strategy_events,
		"counter_surveillance": counter_surveillance,
		"pit_boss_watched": bool(pit_boss.get("watched", false)),
		"pit_boss_heat_bonus": pit_boss_heat_bonus,
		"stake": stake,
	}


func _blackjack_item_adjustment(main_delta: int, side_delta: int, session: Dictionary, run_state: RunState, stake: int) -> Dictionary:
	var main_adjust := 0
	var side_adjust := 0
	var cheats: Dictionary = _copy_dict(session.get("cheats_used", {}))
	if main_delta > 0:
		main_adjust += run_state.luck_payout_bonus(stake, true) if run_state != null else 0
		main_adjust += _item_effect_total("win_bonus", run_state)
		main_adjust += _item_effect_total("blackjack_win_bonus", run_state)
		if bool(session.get("count_correct", false)):
			main_adjust += _item_effect_total("blackjack_count_edge_bonus", run_state)
	elif main_delta < 0:
		main_adjust += mini(-main_delta, _item_effect_total("loss_reduction", run_state))
		main_adjust += mini(maxi(0, -main_delta - main_adjust), _item_effect_total("blackjack_loss_reduction", run_state))
		if bool(cheats.get("peek_hole_card", false)):
			main_adjust += mini(maxi(0, -main_delta - main_adjust), _item_effect_total("blackjack_peek_loss_reduction", run_state))
	if side_delta > 0:
		side_adjust += _item_effect_total("blackjack_side_bet_flat_bonus", run_state)
	return {
		"main_delta": main_adjust,
		"side_delta": side_adjust,
		"summary": "Blackjack gear adjusted the result." if main_adjust != 0 or side_adjust != 0 else "",
		"stake": stake,
	}


func _persist_counter_surveillance(table: Dictionary, cheat: Dictionary) -> void:
	var assessment_value: Variant = cheat.get("counter_surveillance", {})
	if typeof(assessment_value) != TYPE_DICTIONARY or (assessment_value as Dictionary).is_empty():
		return
	var assessment := assessment_value as Dictionary
	table["counter_observation_hands"] = maxi(0, int(assessment.get("observed_hands", table.get("counter_observation_hands", 0))))
	table["counter_observation_samples"] = _counter_observation_samples(assessment.get("samples", []))
	table["counter_evidence_points"] = clampi(int(assessment.get("evidence_points", table.get("counter_evidence_points", 0))), 0, 100)
	table["counter_miss_streak"] = maxi(0, int(assessment.get("miss_streak", 0)))
	table["counter_last_assessment"] = {
		"true_count_at_bet": int(assessment.get("true_count_at_bet", 0)),
		"current_bet": int(assessment.get("current_bet", 0)),
		"previous_bet": int(assessment.get("previous_bet", 0)),
		"bet_delta": int(assessment.get("bet_delta", 0)),
		"bet_spread": float(assessment.get("bet_spread", 1.0)),
		"correlation": float(assessment.get("correlation", 0.0)),
		"error_units": int(assessment.get("error_units", 0)),
		"heat": int(assessment.get("heat", 0)),
		"catch_chance": int(assessment.get("catch_chance", 0)),
		"evidence_points": int(assessment.get("evidence_points", 0)),
		"significant_pattern": bool(assessment.get("significant_pattern", false)),
	}


func _update_table_after_hand(table: Dictionary, session: Dictionary, dealer_cards: Array, actual_count_delta: int, count_record_delta: int, rng: RngStream, result_msec: int = 0, cheat: Dictionary = {}) -> void:
	var deck_count := int(table.get("deck_count", 6))
	var cut_card_remaining := int(table.get("cut_card_remaining", CardShoeScript.cut_card_remaining(deck_count)))
	var remaining_shoe: Array = _remaining_shoe_after_session(table, session)
	table["hands_played"] = int(table.get("hands_played", 0)) + 1
	GameModule.reset_table_round_timer(table)
	table["running_count"] = int(table.get("running_count", 0)) + actual_count_delta
	_persist_counter_surveillance(table, cheat)
	if bool(session.get("count_answered", false)):
		table["recorded_running_count"] = int(table.get("recorded_running_count", 0)) + count_record_delta
		table["recorded_count_shoe_generation"] = maxi(1, int(table.get("shoe_generation", 1)))
	if bool(session.get("count_correct", false)):
		table["count_accuracy_streak"] = int(table.get("count_accuracy_streak", 0)) + 1
	elif bool(session.get("count_answered", false)):
		table["count_accuracy_streak"] = 0
	var strategy_events: Array = _dictionary_array(session.get("strategy_deviation_events", []))
	var strategy_score := maxi(0, int(session.get("strategy_deviation_score", 0)))
	var profile: Dictionary = _copy_dict(table.get("dealer_profile", {}))
	var advantage_strategy_score := 0
	for event_value in strategy_events:
		var event: Dictionary = event_value
		if str(event.get("information_source", "ordinary")) != "ordinary":
			advantage_strategy_score += maxi(1, int(event.get("score", 1)))
	if strategy_score > 0:
		table["strategy_deviation_strikes"] = maxi(0, int(table.get("strategy_deviation_strikes", 0))) + advantage_strategy_score
		var response := str(profile.get("strategy_response", "watch"))
		var watch_add := clampi(int(session.get("strategy_attention_boost", 0)), 0, STRATEGY_DEVIATION_MAX_WATCH) if advantage_strategy_score > 0 else 0
		if response == "heat":
			watch_add = int(ceil(float(watch_add) * 0.45))
		elif response == "both":
			watch_add = int(ceil(float(watch_add) * 0.70))
		table["strategy_watch_pressure"] = clampi(int(table.get("strategy_watch_pressure", 0)) + watch_add, 0, STRATEGY_DEVIATION_MAX_WATCH)
		table["strategy_last_notice"] = "Dealer questioned %d information-driven play%s." % [strategy_events.size(), "" if strategy_events.size() == 1 else "s"] if advantage_strategy_score > 0 else "Dealer noted an ordinary off-book play."
		if bool(session.get("strategy_confronted", false)):
			profile["attention_base"] = clampi(int(profile.get("attention_base", 12)) + 3, 8, 70)
			table["dealer_profile"] = profile
	else:
		table["strategy_watch_pressure"] = clampi(int(table.get("strategy_watch_pressure", 0)) - 2, 0, STRATEGY_DEVIATION_MAX_WATCH)
	if remaining_shoe.is_empty() or remaining_shoe.size() <= cut_card_remaining:
		var shuffle_rng := rng.fork("blackjack_shuffle:%d" % int(table.get("hands_played", 0)))
		remaining_shoe = _build_shoe(deck_count, shuffle_rng)
		table["shuffle"] = Shuffle.plan("blackjack:%d" % int(table.get("hands_played", 0)), 0, [], [], shuffle_rng, 3)
		table.shuffle.pause = PAYOUT_ANIMATION_DURATION_MSEC + SHUFFLE_PAUSE_MSEC
		table["shoe_cursor"] = 0
		table["running_count"] = 0
		table["recorded_running_count"] = 0
		table["shoe_generation"] = maxi(1, int(table.get("shoe_generation", 1))) + 1
		table["recorded_count_shoe_generation"] = 0
		table["last_shuffle_hand"] = int(table.get("hands_played", 0))
		table["last_result"] = {"summary": "Shoe shuffled.", "dealer_cards": dealer_cards}
	else:
		table["shoe_cursor"] = 0
		table["shuffle"] = {}
		table["last_result"] = {"summary": "Hand settled.", "dealer_cards": dealer_cards}
	table["shoe"] = remaining_shoe
	table["shoe_remaining"] = CardShoeScript.remaining_count(remaining_shoe)
	table["shoe_composition"] = CardShoeScript.remaining_composition(remaining_shoe)
	table["cut_card_remaining"] = clampi(cut_card_remaining, 1, deck_count * CardShoeScript.CARDS_PER_DECK)
	table["cut_card_at"] = deck_count * CardShoeScript.CARDS_PER_DECK - int(table.get("cut_card_remaining", cut_card_remaining))
	table["shoe_label"] = CardShoeScript.shoe_label(deck_count)
	table["count_efficiency"] = CardShoeScript.count_efficiency_label(deck_count)
	table["last_deal_animation_id"] = "%s:%d" % [get_id(), int(table.get("hands_played", 0))]
	table["last_deal_started_msec"] = maxi(0, result_msec)
	table["last_deal_animation_events"] = _deal_animation_event_array(session.get("settlement_deal_animation_events", []))
	table["last_patron_action_events"] = _patron_action_event_array(session.get("patron_action_events", []))


func _update_environment_table(environment: Dictionary, table: Dictionary) -> void:
	_publish_owned_sealed_action_table(environment, _duplicate_table_with_immutable_authority(table))


# The sealed host's default _table_state call hands over an already detached table.
func _publish_owned_sealed_action_table(environment: Dictionary, table: Dictionary) -> void:
	var game_states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	game_states[get_id()] = table
	environment["game_states"] = game_states


# Treat cached records as immutable.
func _duplicate_table_with_immutable_authority(table: Dictionary) -> Dictionary:
	var source := table.duplicate(false)
	var authority_value: Variant = source.get(BLACKJACK_HOST_LEDGER_KEY, null)
	source.erase(BLACKJACK_HOST_LEDGER_KEY)
	var shoe: Variant = source.get("shoe")
	source.erase("shoe")
	var copy := source.duplicate(true)
	if typeof(shoe) == TYPE_ARRAY:
		copy["shoe"] = (shoe as Array).duplicate(false)
	if typeof(authority_value) == TYPE_DICTIONARY:
		copy[BLACKJACK_HOST_LEDGER_KEY] = (authority_value as Dictionary).duplicate(false)
	return copy


func _action_command(action_id: String, action_kind: String, confirm_requested: bool, ui_state: Dictionary, index: int, message: String, resolve_when_selected: bool, preserve_surface_ui_state: bool = false, force_resolve: bool = false) -> Dictionary:
	var already_selected := str(ui_state.get("selected_action_id", "")) == action_id and str(ui_state.get("selected_action_kind", "")) == action_kind
	if not message.is_empty():
		ui_state["table_notice"] = message
	var compact_state: Dictionary = _compact_session_for_ui(ui_state)
	return GameModule.surface_command({
		"handled": true,
		"ui_state": compact_state,
		"action_id": action_id,
		"action_kind": action_kind,
		"resolve": force_resolve or confirm_requested or (already_selected and resolve_when_selected),
		"direct_resolve": action_id == "peek_hole_card" and (force_resolve or confirm_requested or (already_selected and resolve_when_selected)),
		"preserve_surface_ui_state": preserve_surface_ui_state,
		"selected_index": index,
		"message": message,
	})


func _additional_hand_wager_command(session: Dictionary, index: int, message: String) -> Dictionary:
	session["incremental_hand_wager"] = true
	var command := _action_command(BLACKJACK_CHARGED_DEAL_ACTION, "legal", true, session, index, message, true, true, true)
	command["direct_resolve"] = true
	command["skip_stake_validation"] = true
	return command


func _opening_deal_command(ui_state: Dictionary, index: int, message: String) -> Dictionary:
	if not message.is_empty():
		ui_state["table_notice"] = message
	ui_state["presentation_timing_enforced"] = ui_state.has("surface_time_msec")
	var compact_state: Dictionary = _compact_session_for_ui(ui_state)
	return GameModule.surface_command({
		"handled": true,
		"ui_state": compact_state,
		"selected_index": index,
		"message": message,
	})


func _message_command(ui_state: Dictionary, message: String) -> Dictionary:
	if not message.is_empty():
		ui_state["table_notice"] = message
	var compact_state: Dictionary = _compact_session_for_ui(ui_state)
	return GameModule.surface_command({
		"handled": true,
		"ui_state": compact_state,
		"selected_index": int(ui_state.get("active_hand_index", 0)),
		"message": message,
	})


func _wager_edit_command(ui_state: Dictionary, index: int, stake: int, message: String) -> Dictionary:
	ui_state["table_notice"] = message
	return GameModule.surface_command({
		"handled": true,
		"ui_state": ui_state,
		"set_stake": stake,
		"selected_index": index,
		"message": message,
	})


func _settle_completed_round_command(ui_state: Dictionary, index: int, message: String, table: Dictionary, run_state: RunState) -> Dictionary:
	if bool(ui_state.get("presentation_timing_enforced", false)) and _deal_presentation_active(ui_state):
		ui_state["round_terminal"] = true
		ui_state["settlement_pending"] = true
		var reveal_message := "%s Cards finish moving before the payout." % message
		ui_state["table_notice"] = reveal_message
		return _message_command(ui_state, reveal_message)
	if _count_settlement_preview_required(ui_state):
		_prepare_count_settlement_preview(ui_state, table, run_state)
		var preview_message := "Dealer reveals the table. Count every exposed card, then settle."
		ui_state["table_notice"] = preview_message
		return _message_command(ui_state, preview_message)
	ui_state["dealer_hole_visible"] = true
	ui_state["round_terminal"] = true
	ui_state["settlement_pending"] = true
	ui_state["table_notice"] = message
	var command := _action_command("play_basic", "legal", true, ui_state, index, message, true, false, true)
	command["skip_stake_validation"] = true
	return command


func _count_settlement_preview_required(ui_state: Dictionary) -> bool:
	if bool(ui_state.get("count_answered", false)) or bool(ui_state.get("settlement_count_revealed", false)):
		return false
	if _copy_dict(ui_state.get("count_challenge", {})).is_empty():
		return false
	return bool(ui_state.get("counting_enabled", false)) or bool(ui_state.get("count_attempted", false))


func _prepare_count_settlement_preview(ui_state: Dictionary, table: Dictionary, run_state: RunState) -> void:
	var now_msec := _surface_time_for_count(ui_state)
	var presentation_msec := _blackjack_presentation_time_msec(ui_state, now_msec)
	var challenge_before: Dictionary = _copy_dict(ui_state.get("count_challenge", {}))
	var existing_icon_ids: Array = []
	for icon_value in _dictionary_array(challenge_before.get("icons", [])):
		var existing_icon: Dictionary = icon_value
		existing_icon_ids.append(str(existing_icon.get("id", "")))
	ui_state["dealer_hole_visible"] = true
	ui_state["round_terminal"] = true
	ui_state["settlement_pending"] = true
	ui_state["settlement_count_revealed"] = true
	_dealer_final_cards(ui_state, table)
	var settlement_events := _deal_animation_event_array(ui_state.get("settlement_deal_animation_events", []))
	var reveal_duration_msec := _deal_animation_duration_msec(settlement_events)
	if not settlement_events.is_empty():
		_mark_deal_animation(ui_state, "count_settlement_preview", settlement_events, presentation_msec)
	_sync_count_challenge_icons(ui_state, run_state, now_msec)
	var challenge: Dictionary = _copy_dict(ui_state.get("count_challenge", {}))
	var icons := _dictionary_array(challenge.get("icons", []))
	var terminal_icon_index := 0
	for i in range(icons.size()):
		var icon: Dictionary = icons[i]
		if existing_icon_ids.has(str(icon.get("id", ""))):
			continue
		icon["spawn_msec"] = now_msec + reveal_duration_msec + 120 + terminal_icon_index * COUNT_ICON_STAGGER_MSEC
		icons[i] = icon
		terminal_icon_index += 1
	challenge["icons"] = icons
	ui_state["count_challenge"] = challenge
	ui_state["settlement_preview_complete"] = true


func _toggle_counting_command(index: int, ui_state: Dictionary, table: Dictionary, environment: Dictionary, run_state: RunState) -> Dictionary:
	var enabled := not bool(table.get("counting_enabled", false))
	table["counting_enabled"] = enabled
	ui_state["counting_enabled"] = enabled
	if enabled:
		if _has_dealt_hand(ui_state) and _copy_dict(ui_state.get("count_challenge", {})).is_empty() and not bool(ui_state.get("count_answered", false)):
			_start_count_challenge(ui_state, table, run_state)
		_update_environment_table(environment, table)
		var challenge: Dictionary = _copy_dict(ui_state.get("count_challenge", {}))
		var message := "Counting armed for this table. Symbols appear only for +1 and -1 cards."
		if _has_dealt_hand(ui_state) and (_dictionary_array(challenge.get("icons", []))).is_empty():
			message = "Counting armed. Neutral cards are tracked; symbols appear when countable cards reveal."
		return GameModule.surface_command({
			"handled": true,
			"ui_state": _compact_session_for_ui(ui_state),
			"selected_index": index,
			"message": message,
		})
	ui_state["count_challenge"] = {}
	ui_state["count_answered"] = false
	ui_state["count_correct"] = false
	ui_state["count_perfect"] = false
	ui_state["count_delta"] = 0
	ui_state["count_declared_delta"] = 0
	table["recorded_running_count"] = 0
	table["recorded_count_shoe_generation"] = 0
	_update_environment_table(environment, table)
	return GameModule.surface_command({
		"handled": true,
		"ui_state": _compact_session_for_ui(ui_state),
		"selected_index": index,
		"message": "Counting disarmed for this table.",
	})


func _session_stake(stake: int, session: Dictionary) -> int:
	return maxi(1, int(session.get("locked_stake", stake)))


func _opening_deal_notice(session: Dictionary) -> String:
	if bool(session.get("blackjack_sit_out", false)):
		return "You sit out this hand. The dealer deals the table without your wager."
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	var hand: Dictionary = _active_hand(session)
	if _dealer_has_blackjack(dealer_cards):
		if not dealer_cards.is_empty() and _card_rank_value(dealer_cards[0]) == RANK_ACE:
			return "Dealer shows an ace. Insurance is open; settle before any hit."
		return "Dealer checks the hole card. Blackjack is pending; settle the hand."
	if _is_natural_blackjack(hand):
		return "BLACKJACK. Settle to reveal the dealer and pay 3:2."
	return "Beat the dealer without going over 21. Hit draws a card. Stand keeps your total."


func _table_notice_for_session(session: Dictionary) -> String:
	var notice := str(session.get("table_notice", ""))
	var count_notice := str(session.get("count_live_notice", ""))
	if not notice.is_empty() and not count_notice.is_empty() and notice != count_notice:
		return "%s %s" % [count_notice, notice]
	if not notice.is_empty():
		return notice
	if not count_notice.is_empty():
		return count_notice
	if not _has_dealt_hand(session):
		return "Choose your bet, then press Deal. Side bets are optional."
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	if _dealer_has_blackjack(dealer_cards):
		return _opening_deal_notice(session)
	if _all_hands_complete(session):
		return _terminal_round_message(session)
	return _active_hand_status_text(session)


func _active_hand_status_text(session: Dictionary) -> String:
	if not _has_dealt_hand(session):
		return "No hand in play."
	var hands: Array = _hand_array(session.get("player_hands", []))
	if hands.is_empty():
		return "No hand in play."
	var active_index: int = clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	if _all_hands_complete(session):
		return _terminal_round_message(session)
	var hand: Dictionary = hands[active_index]
	var cards: Array = _card_array(hand.get("cards", []))
	var total := _hand_total(cards)
	var soft := bool(_hand_total_info(cards).get("soft", false))
	if bool(hand.get("surrendered", false)):
		return "Hand %d surrendered." % (active_index + 1)
	if total > 21:
		return "BUST: Hand %d totals %d." % [active_index + 1, total]
	if total == 21:
		return "Hand %d is locked at 21." % (active_index + 1)
	if bool(hand.get("stood", false)):
		return "Hand %d stands on %d." % [active_index + 1, total]
	return "Hand %d live: %s%d." % [active_index + 1, "soft " if soft else "", total]


func _terminal_round_message(session: Dictionary) -> String:
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	if bool(session.get("blackjack_sit_out", false)) and _hand_array(session.get("player_hands", [])).is_empty():
		return "You sat out. Dealer reveals and settles the table."
	if _dealer_has_blackjack(dealer_cards):
		return "Dealer reveals blackjack. The hand settles immediately."
	var hands: Array = _hand_array(session.get("player_hands", []))
	if hands.size() == 1:
		var hand: Dictionary = hands[0]
		var total := _hand_total(_card_array(hand.get("cards", [])))
		if bool(hand.get("surrendered", false)):
			return "SURRENDER: half the wager is returned; the hand settles now."
		if _is_natural_blackjack(hand):
			return "BLACKJACK. Dealer reveals the hole card and pays 3:2 unless they also have it."
		if total > 21:
			return "BUST: your hand totals %d. Dealer takes the wager now." % total
		if total == 21:
			return "21 locked. Dealer reveals and settles now."
	if _all_player_hands_busted(session):
		return "All player hands busted. Dealer takes the completed wagers."
	return "All player hands are complete. Dealer reveals and settles now."


func _post_hand_action_message(session: Dictionary, hand_index: int, action_label: String) -> String:
	var hands: Array = _hand_array(session.get("player_hands", []))
	var safe_index := clampi(hand_index, 0, maxi(0, hands.size() - 1))
	var hand: Dictionary = hands[safe_index] if safe_index >= 0 and safe_index < hands.size() else {}
	var total := _hand_total(_card_array(hand.get("cards", [])))
	var prefix := "%s: Hand %d" % [action_label, safe_index + 1]
	if bool(hand.get("surrendered", false)):
		prefix = "SURRENDER: Hand %d gives up half the wager." % (safe_index + 1)
	elif total > 21:
		prefix = "BUST: Hand %d totals %d." % [safe_index + 1, total]
	elif total == 21:
		prefix = "Hand %d reaches 21." % (safe_index + 1)
	elif bool(hand.get("stood", false)):
		prefix = "%s stands on %d." % [prefix, total]
	else:
		prefix = "%s totals %d." % [prefix, total]
	var active_index := int(session.get("active_hand_index", 0))
	if active_index != safe_index and active_index >= 0 and active_index < hands.size():
		prefix += " Hand %d is live." % (active_index + 1)
	return prefix


func _append_strategy_notice(message: String, strategy_notice: String) -> String:
	if strategy_notice.is_empty():
		return message
	if message.is_empty():
		return strategy_notice
	return "%s %s" % [message, strategy_notice]


func _record_strategy_deviation(session: Dictionary, table: Dictionary, run_state: RunState, chosen_action: String) -> String:
	var event: Dictionary = _strategy_deviation_for_action(session, table, run_state, chosen_action)
	if event.is_empty():
		return ""
	var events: Array = _dictionary_array(session.get("strategy_deviation_events", []))
	events.append(event)
	session["strategy_deviation_events"] = events
	var score := maxi(1, int(event.get("score", 1)))
	session["strategy_deviation_score"] = maxi(0, int(session.get("strategy_deviation_score", 0))) + score
	var information_source := str(event.get("information_source", "ordinary"))
	var profile: Dictionary = _copy_dict(table.get("dealer_profile", {}))
	var scrutiny := clampi(int(profile.get("strategy_scrutiny", 10)), 0, 30)
	var attention_add := 1 if information_source == "ordinary" else clampi(score * 4 + int(ceil(float(scrutiny) / 5.0)), 4, 20)
	session["strategy_attention_boost"] = clampi(int(session.get("strategy_attention_boost", 0)) + attention_add, 0, STRATEGY_DEVIATION_MAX_WATCH)
	var threshold := clampi(int(profile.get("strategy_threshold", 4)), 1, 8)
	var current_advantage_score := 0
	for recorded_value in events:
		var recorded: Dictionary = recorded_value
		if str(recorded.get("information_source", "ordinary")) != "ordinary":
			current_advantage_score += maxi(1, int(recorded.get("score", 1)))
	var cumulative_score := maxi(0, int(table.get("strategy_deviation_strikes", 0))) + current_advantage_score
	if cumulative_score >= threshold and not bool(session.get("strategy_confronted", false)):
		session["strategy_confronted"] = true
		var response := str(profile.get("strategy_response", "watch"))
		var heat := 4 + score + int(ceil(float(scrutiny) / 8.0))
		if response == "heat":
			heat += 8 + score * 2
		elif response == "both":
			heat += 5 + score
		session["strategy_confrontation_heat"] = clampi(int(session.get("strategy_confrontation_heat", 0)) + heat, 0, STRATEGY_DEVIATION_MAX_HEAT)
		return "The dealer pauses on the %s: \"That call was too cute. I'm watching you.\"" % str(event.get("chosen", chosen_action))
	if information_source == "count":
		return "The dealer notes how precisely the %s tracks the shoe." % str(event.get("chosen", chosen_action))
	if information_source == "hole_card":
		return "The dealer notes how precisely the %s tracks the down card." % str(event.get("chosen", chosen_action))
	return "The dealer briefly notes the off-book %s." % str(event.get("chosen", chosen_action))


func _strategy_deviation_for_action(session: Dictionary, table: Dictionary, run_state: RunState, chosen_action: String) -> Dictionary:
	var hands: Array = _hand_array(session.get("player_hands", []))
	var active_index: int = clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	if active_index < 0 or active_index >= hands.size():
		return {}
	var hand: Dictionary = hands[active_index]
	var cards: Array = _card_array(hand.get("cards", []))
	if cards.is_empty() or _is_bust(cards):
		return {}
	var recommended := _basic_strategy_action(session, table, run_state)
	if recommended.is_empty() or recommended == chosen_action:
		return {}
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	var information_source := "ordinary"
	var benefit: Dictionary = {}
	if _strategy_hole_card_advantage_active(session):
		benefit = _strategy_deviation_benefit(chosen_action, recommended, cards, dealer_cards)
		if not benefit.is_empty():
			information_source = "hole_card"
	if benefit.is_empty() and _strategy_count_advantage_active(session, table):
		benefit = _strategy_count_deviation_benefit(chosen_action, recommended, cards, dealer_cards, _recorded_count_for_surface(table, session))
		if not benefit.is_empty():
			information_source = "count"
	if benefit.is_empty():
		benefit = {"score": 1, "reason": "ordinary departure from basic strategy"}
	return {
		"hand_index": active_index,
		"chosen": chosen_action,
		"recommended": recommended,
		"score": int(benefit.get("score", 1)),
		"reason": str(benefit.get("reason", "")),
		"information_source": information_source,
		"player_total": _hand_total(cards),
		"dealer_known_total": _hand_total(dealer_cards),
		"timestamp_msec": GameModule.deterministic_time_msec(run_state, session),
	}


func _strategy_hole_card_advantage_active(session: Dictionary) -> bool:
	var cheats: Dictionary = _copy_dict(session.get("cheats_used", {}))
	return bool(cheats.get("peek_hole_card", false)) and bool(session.get("dealer_hole_visible", false)) and not bool(session.get("peek_caught_watching", false))


func _strategy_count_advantage_active(session: Dictionary, table: Dictionary) -> bool:
	if not bool(session.get("counting_enabled", false)) and not bool(session.get("count_attempted", false)):
		return false
	var challenge: Dictionary = _copy_dict(session.get("count_challenge", {}))
	if challenge.is_empty() or int(challenge.get("bad_hits", 0)) > 0 or not _string_array(challenge.get("missed_icons", [])).is_empty():
		return false
	var icons: Array = _dictionary_array(challenge.get("icons", []))
	var clicked: Array = _string_array(challenge.get("clicked_icons", []))
	if icons.is_empty() or clicked.size() < icons.size():
		return false
	var tolerance := maxi(0, int(challenge.get("tolerance", 0)))
	var recorded_delta := int(challenge.get("recorded_delta", session.get("count_delta", 0)))
	if abs(recorded_delta - int(challenge.get("target_delta", 0))) > tolerance:
		return false
	return abs(_recorded_count_for_surface(table, session)) >= 2


func _strategy_count_deviation_benefit(chosen_action: String, recommended: String, player_cards: Array, dealer_cards: Array, running_count: int) -> Dictionary:
	if dealer_cards.is_empty():
		return {}
	var player_total := int(_hand_total_info(player_cards).get("total", 0))
	var dealer_value := _dealer_strategy_value(dealer_cards[0] as Dictionary)
	if running_count >= 2:
		if chosen_action == "stand" and ["hit", "surrender"].has(recommended) and player_total >= 12 and player_total <= 16:
			return {"score": 2 if running_count >= 4 else 1, "reason": "a high count supports standing into the dealer upcard"}
		if chosen_action == "double" and recommended == "hit" and player_total >= 9 and player_total <= 11:
			return {"score": 2 if running_count >= 4 else 1, "reason": "a high count supports an otherwise aggressive double"}
		if chosen_action == "split" and recommended != "split" and player_total >= 16:
			return {"score": 2, "reason": "a high count supports an otherwise unusual split"}
	elif running_count <= -2:
		if chosen_action == "hit" and recommended == "stand" and player_total >= 12 and player_total <= 16 and dealer_value >= 2 and dealer_value <= 6:
			return {"score": 2 if running_count <= -4 else 1, "reason": "a low count supports drawing against a weak dealer card"}
	return {}


func _strategy_deviation_benefit(chosen_action: String, recommended: String, player_cards: Array, dealer_cards: Array) -> Dictionary:
	if dealer_cards.size() < 2:
		return {}
	var player_info: Dictionary = _hand_total_info(player_cards)
	var player_total := int(player_info.get("total", 0))
	var dealer_total := _hand_total(_first_cards(dealer_cards, 2))
	if player_total > 21 or dealer_total > 21:
		return {}
	var card_chase := ["hit", "double", "split"].has(chosen_action)
	var standing_loses := dealer_total >= 17 and dealer_total <= 21 and player_total < dealer_total
	var standing_pushes := dealer_total >= 17 and dealer_total <= 21 and player_total == dealer_total
	var dealer_weak_known := dealer_total >= 12 and dealer_total <= 16
	var score := 1
	var reason := ""
	if card_chase and ["stand", "surrender"].has(recommended) and standing_loses:
		score = 2 if player_total >= 17 else 1
		reason = "known dealer total beats the standing hand"
	elif chosen_action == "surrender" and recommended != "surrender" and standing_loses:
		score = 1
		reason = "known dealer total makes surrender unusually attractive"
	elif chosen_action == "stand" and ["hit", "double", "surrender"].has(recommended) and dealer_weak_known and player_total >= 12 and player_total <= 16:
		score = 1
		reason = "known dealer hole card turns a visible strong upcard into a stiff hand"
	elif chosen_action == "double" and recommended == "hit" and dealer_weak_known and player_total >= 9 and player_total <= 11:
		score = 1
		reason = "known dealer hole card exposes a weak made hand"
	elif chosen_action == "split" and recommended != "split" and dealer_weak_known:
		score = 1
		reason = "known dealer weakness makes an odd split look too precise"
	elif card_chase and recommended == "stand" and standing_pushes and player_total >= 17:
		score = 1
		reason = "known push invites an otherwise strange draw"
	if reason.is_empty():
		return {}
	return {"score": score, "reason": reason}


func _basic_strategy_action(session: Dictionary, table: Dictionary, run_state: RunState) -> String:
	var hand: Dictionary = _active_hand(session)
	var cards: Array = _card_array(hand.get("cards", []))
	if cards.is_empty():
		return ""
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	if dealer_cards.is_empty():
		return ""
	var dealer_value := _dealer_strategy_value(dealer_cards[0] as Dictionary)
	var selected_stake := _session_stake(maxi(1, int(session.get("selected_stake", session.get("locked_stake", 1)))), session)
	if _can_surrender(session, table) and not bool(_hand_total_info(cards).get("soft", false)):
		var hard_total := _hand_total(cards)
		if hard_total == 16 and dealer_value >= 9:
			return "surrender"
		if hard_total == 15 and dealer_value == 10:
			return "surrender"
	if _can_split(session, table, selected_stake, run_state):
		var split_action := _pair_strategy_action(cards, dealer_value, table)
		if not split_action.is_empty():
			return split_action
	var info: Dictionary = _hand_total_info(cards)
	if bool(info.get("soft", false)) and cards.size() <= 3:
		return _soft_strategy_action(int(info.get("total", 0)), dealer_value, _can_double(session, table, selected_stake, run_state))
	return _hard_strategy_action(int(info.get("total", 0)), dealer_value, _can_double(session, table, selected_stake, run_state))


func _basic_strategy_advice(session: Dictionary, table: Dictionary, run_state: RunState) -> Dictionary:
	if run_state == null or _item_effect_total("blackjack_basic_strategy_card", run_state) <= 0:
		return {"visible": false}
	var action := _basic_strategy_action(session, table, run_state)
	if action.is_empty():
		return {"visible": false}
	var hand: Dictionary = _active_hand(session)
	var cards: Array = _card_array(hand.get("cards", []))
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	var total_info: Dictionary = _hand_total_info(cards)
	var dealer_label := "dealer ?"
	if not dealer_cards.is_empty():
		dealer_label = "dealer %s" % _card_rank_label(_card_rank_value(dealer_cards[0]))
	var total_label := "soft %d" % int(total_info.get("total", 0)) if bool(total_info.get("soft", false)) else "%d" % int(total_info.get("total", 0))
	return {
		"visible": true,
		"action": action,
		"label": _book_action_label(action),
		"summary": "%s vs %s" % [total_label, dealer_label],
	}


func _book_action_label(action: String) -> String:
	match action:
		"hit":
			return "Hit"
		"stand":
			return "Stand"
		"double":
			return "Double"
		"split":
			return "Split"
		"surrender":
			return "Surrender"
		_:
			return action.capitalize()


func _card_rank_label(rank: int) -> String:
	match rank:
		RANK_ACE:
			return "A"
		13:
			return "K"
		12:
			return "Q"
		11:
			return "J"
		_:
			return "%d" % mini(rank, 10)


func _pair_strategy_action(cards: Array, dealer_value: int, table: Dictionary) -> String:
	if cards.size() != 2:
		return ""
	var first_rank := _card_rank_value(cards[0])
	var second_rank := _card_rank_value(cards[1])
	if first_rank != second_rank:
		return ""
	var rules: Dictionary = _table_rules(table)
	var das := bool(rules.get("double_after_split", true))
	var pair_value := 11 if first_rank == RANK_ACE else mini(first_rank, 10)
	if pair_value == 11 or pair_value == 8:
		return "split"
	if pair_value == 10:
		return "stand"
	if pair_value == 9:
		return "split" if [2, 3, 4, 5, 6, 8, 9].has(dealer_value) else "stand"
	if pair_value == 7:
		return "split" if dealer_value >= 2 and dealer_value <= 7 else "hit"
	if pair_value == 6:
		return "split" if dealer_value >= 2 and dealer_value <= 6 else "hit"
	if pair_value == 5:
		return "double" if dealer_value >= 2 and dealer_value <= 9 else "hit"
	if pair_value == 4:
		return "split" if das and dealer_value >= 5 and dealer_value <= 6 else "hit"
	if pair_value == 2 or pair_value == 3:
		return "split" if dealer_value >= 2 and dealer_value <= 7 else "hit"
	return ""


func _soft_strategy_action(total: int, dealer_value: int, double_available: bool) -> String:
	if total >= 19:
		return "stand"
	if total == 18:
		if dealer_value >= 3 and dealer_value <= 6:
			return "double" if double_available else "stand"
		if dealer_value == 2 or dealer_value == 7 or dealer_value == 8:
			return "stand"
		return "hit"
	if total == 17:
		return "double" if double_available and dealer_value >= 3 and dealer_value <= 6 else "hit"
	if total == 15 or total == 16:
		return "double" if double_available and dealer_value >= 4 and dealer_value <= 6 else "hit"
	if total == 13 or total == 14:
		return "double" if double_available and dealer_value >= 5 and dealer_value <= 6 else "hit"
	return "hit"


func _hard_strategy_action(total: int, dealer_value: int, double_available: bool) -> String:
	if total >= 17:
		return "stand"
	if total >= 13 and total <= 16:
		return "stand" if dealer_value >= 2 and dealer_value <= 6 else "hit"
	if total == 12:
		return "stand" if dealer_value >= 4 and dealer_value <= 6 else "hit"
	if total == 11:
		return "double" if double_available else "hit"
	if total == 10:
		return "double" if double_available and dealer_value >= 2 and dealer_value <= 9 else "hit"
	if total == 9:
		return "double" if double_available and dealer_value >= 3 and dealer_value <= 6 else "hit"
	return "hit"


func _dealer_strategy_value(card: Dictionary) -> int:
	var rank := _card_rank_value(card)
	if rank == RANK_ACE:
		return 11
	return mini(rank, 10)


func _all_player_hands_busted(session: Dictionary) -> bool:
	var hands: Array = _hand_array(session.get("player_hands", []))
	if hands.is_empty():
		return false
	for hand_value in hands:
		var hand: Dictionary = hand_value
		if not _is_bust(_card_array(hand.get("cards", []))):
			return false
	return true


func _chip_bet_command(index: int, ui_state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary, selected_stake: int) -> Dictionary:
	if _has_dealt_hand(ui_state):
		return _message_command(ui_state, "Main bets are locked until the hand settles.")
	var chips: Array = _chip_denominations(table)
	if index < 0 or index >= chips.size():
		return _message_command(ui_state, "That chip is not in your rack.")
	var chip_value: int = int(chips[index])
	var min_bet := _surface_stake_floor(run_state, environment)
	var max_stake: int = _max_table_stake_for_blackjack(ui_state, table, run_state, environment)
	var next_stake: int = min_bet if max_stake < min_bet else clampi(maxi(min_bet, selected_stake) + chip_value, min_bet, max_stake)
	_blackjack_push_wager_edit(ui_state)
	ui_state["selected_stake"] = next_stake
	ui_state.erase("table_social_alignment")
	return _wager_edit_command(ui_state, index, next_stake, "Added %s. Bet %s." % [_wager_amount(run_state, environment, chip_value), _wager_amount(run_state, environment, next_stake)])


func _correct_chip_bet_command(index: int, ui_state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if _has_dealt_hand(ui_state):
		return _message_command(ui_state, "Main bets are locked until the hand settles.")
	var chips := _chip_denominations(table)
	if index < 0 or index >= chips.size():
		return _message_command(ui_state, "That chip is not in your rack.")
	var min_bet := _surface_stake_floor(run_state, environment)
	var max_bet := _max_table_stake_for_blackjack(ui_state, table, run_state, environment)
	var corrected_stake := clampi(int(chips[index]), min_bet, maxi(min_bet, max_bet))
	if corrected_stake == int(ui_state.get("selected_stake", min_bet)):
		return _message_command(ui_state, "That exact main wager is already staged.")
	_blackjack_push_wager_edit(ui_state)
	ui_state["selected_stake"] = corrected_stake
	ui_state.erase("table_social_alignment")
	return _wager_edit_command(ui_state, index, corrected_stake, "Main wager corrected to %s." % _wager_amount(run_state, environment, corrected_stake))


func _remove_chip_bet_command(index: int, ui_state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary, selected_stake: int) -> Dictionary:
	if _has_dealt_hand(ui_state):
		return _message_command(ui_state, "Main bets are locked until the hand settles.")
	var chips := _chip_denominations(table)
	if index < 0 or index >= chips.size():
		return _message_command(ui_state, "That chip is not in your rack.")
	var chip_value := int(chips[index])
	var min_bet := _surface_stake_floor(run_state, environment)
	var next_stake := maxi(min_bet, selected_stake - chip_value)
	if next_stake == selected_stake:
		return _message_command(ui_state, "The main wager is already at the table minimum.")
	_blackjack_push_wager_edit(ui_state)
	ui_state["selected_stake"] = next_stake
	ui_state.erase("table_social_alignment")
	return _wager_edit_command(ui_state, index, next_stake, "Removed %s. Bet %s." % [_wager_amount(run_state, environment, chip_value), _wager_amount(run_state, environment, next_stake)])


func _blackjack_push_wager_edit(ui_state: Dictionary) -> void:
	var history: Array = ui_state.get("blackjack_wager_history", []).duplicate(true) if typeof(ui_state.get("blackjack_wager_history", [])) == TYPE_ARRAY else []
	history.append({
		"selected_stake": maxi(1, int(ui_state.get("selected_stake", 1))),
		"side_bets": _string_array(ui_state.get("blackjack_side_bets", [])),
	})
	while history.size() > 12:
		history.pop_front()
	ui_state["blackjack_wager_history"] = history


func _undo_blackjack_wager_command(index: int, ui_state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if _has_dealt_hand(ui_state):
		return _message_command(ui_state, "Wager edits are locked until the hand settles.")
	var history: Array = ui_state.get("blackjack_wager_history", []).duplicate(true) if typeof(ui_state.get("blackjack_wager_history", [])) == TYPE_ARRAY else []
	if history.is_empty():
		return _message_command(ui_state, "There is no pending wager edit to undo.")
	var previous: Dictionary = history.pop_back() if typeof(history.back()) == TYPE_DICTIONARY else {}
	var min_bet := _surface_stake_floor(run_state, environment)
	var max_bet := _max_table_stake_for_blackjack(ui_state, table, run_state, environment)
	var restored_stake := clampi(int(previous.get("selected_stake", min_bet)), min_bet, maxi(min_bet, max_bet))
	ui_state["selected_stake"] = restored_stake
	ui_state["blackjack_side_bets"] = _valid_side_bet_ids_for_session(_string_array(previous.get("side_bets", [])), table, ui_state)
	ui_state["blackjack_wager_history"] = history
	ui_state.erase("table_social_alignment")
	return _wager_edit_command(ui_state, index, restored_stake, "Last change undone. Bet %s." % _wager_amount(run_state, environment, restored_stake))


func _repeat_blackjack_wager_command(index: int, ui_state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary, rebet: bool) -> Dictionary:
	if _has_dealt_hand(ui_state):
		return _message_command(ui_state, "Repeat and re-bet are available between hands.")
	var last_result := _copy_dict(table.get("last_result", {}))
	if last_result.is_empty() or int(last_result.get("main_stake", 0)) <= 0:
		return _message_command(ui_state, "No resolved Blackjack wager is available to repeat.")
	_blackjack_push_wager_edit(ui_state)
	var min_bet := _surface_stake_floor(run_state, environment)
	var max_bet := _max_table_stake_for_blackjack(ui_state, table, run_state, environment)
	var repeated_stake := clampi(int(last_result.get("main_stake", min_bet)), min_bet, maxi(min_bet, max_bet))
	ui_state["selected_stake"] = repeated_stake
	ui_state["blackjack_side_bets"] = _valid_side_bet_ids_for_session(_string_array(last_result.get("side_bet_ids", [])), table, ui_state)
	var repeated_cost := _wager_cost_from_session(repeated_stake, ui_state, table, run_state)
	var capacity := run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else repeated_cost
	if repeated_cost > capacity:
		ui_state["blackjack_side_bets"] = []
		repeated_cost = _wager_cost_from_session(repeated_stake, ui_state, table, run_state)
	if repeated_cost > capacity:
		return _undo_blackjack_wager_command(index, ui_state, table, run_state, environment)
	ui_state.erase("table_social_alignment")
	return _wager_edit_command(ui_state, index, repeated_stake, "%s wager ready. Total risk %s. Press Deal to confirm." % ["Resolved" if rebet else "Previous", _wager_amount(run_state, environment, repeated_cost)])


func _patron_bet_command(index: int, ui_state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if _has_dealt_hand(ui_state):
		return _message_command(ui_state, "Patron chip calls are only available before the deal.")
	var fade := index >= 100
	var patron_index := index % 100
	var patrons := _dictionary_array(table.get("patrons", []))
	if patron_index < 0 or patron_index >= patrons.size():
		return _message_command(ui_state, "That blackjack seat is empty.")
	var patron: Dictionary = patrons[patron_index]
	var wager := _blackjack_patron_wager(patron, table)
	_blackjack_push_wager_edit(ui_state)
	var min_bet := _surface_stake_floor(run_state, environment)
	var max_bet := _max_table_stake_for_blackjack(ui_state, table, run_state, environment)
	var target_stake := int(wager.get("stake", min_bet))
	var active_side_bets := _string_array(ui_state.get("blackjack_side_bets", []))
	var available_side_bets := _available_side_bets_for_session(table, ui_state)
	var side_id := str(wager.get("side_bet_id", ""))
	if fade:
		match str(wager.get("style", "")):
			"side_action", "big_stack":
				target_stake = min_bet
				active_side_bets = []
			"minimum":
				target_stake = maxi(min_bet, target_stake * 3)
				if not available_side_bets.is_empty():
					active_side_bets = [str((available_side_bets[0] as Dictionary).get("id", ""))]
			_:
				target_stake = maxi(min_bet, target_stake * 2)
	else:
		if str(wager.get("style", "")) == "side_action" and not side_id.is_empty():
			if not active_side_bets.has(side_id):
				active_side_bets.append(side_id)
		elif str(wager.get("style", "")) != "side_action" and not side_id.is_empty():
			if not active_side_bets.has(side_id):
				active_side_bets.append(side_id)
	target_stake = clampi(target_stake, min_bet, max_bet)
	ui_state["selected_stake"] = target_stake
	ui_state["blackjack_side_bets"] = _valid_side_bet_ids_for_session(active_side_bets, table, ui_state)
	var total_cost := _wager_cost_from_session(target_stake, ui_state, table, run_state)
	if run_state != null and total_cost > run_state.wager_capacity_for_game(get_id(), environment):
		ui_state["blackjack_side_bets"] = []
		target_stake = clampi(min_bet, 1, max_bet)
		ui_state["selected_stake"] = target_stake
		total_cost = _wager_cost_from_session(target_stake, ui_state, table, run_state)
		if total_cost > run_state.wager_capacity_for_game(get_id(), environment):
			return _message_command(ui_state, "You need %s for that bet." % _wager_amount(run_state, environment, total_cost))
	ui_state["table_social_alignment"] = {
		"game": "blackjack",
		"patron_id": str(patron.get("id", "patron_%d" % patron_index)),
		"patron_name": str(patron.get("name", "Patron")),
		"stance": "against" if fade else "with",
		"style": str(wager.get("style", "")),
		"stake": target_stake,
		"side_bets": ui_state["blackjack_side_bets"],
	}
	return _wager_edit_command(ui_state, patron_index, target_stake, "%s %s's blackjack posture. Main %s, total risk %s." % ["Fading" if fade else "Following", str(patron.get("name", "Patron")), _wager_amount(run_state, environment, target_stake), _wager_amount(run_state, environment, total_cost)])


func _blackjack_patron_wager(patron: Dictionary, table: Dictionary) -> Dictionary:
	var style := str(patron.get("bet_style", "flat_main"))
	var base_stake := maxi(1, int(patron.get("cosmetic_bet", maxi(1, int(patron.get("chip_stack", 20)) / 3))))
	var side_bets := _available_side_bets(table)
	var side_id := ""
	if not side_bets.is_empty():
		side_id = str((side_bets[0] as Dictionary).get("id", ""))
	var label := "MAIN"
	match style:
		"side_action":
			label = "SIDE"
		"big_stack":
			label = "PRESS"
			base_stake = maxi(base_stake, int(patron.get("chip_stack", 20)))
		"minimum":
			label = "MIN"
			base_stake = maxi(1, int(ceil(float(base_stake) * 0.5)))
		_:
			label = "MAIN"
	return {
		"id": style,
		"label": label,
		"stake": base_stake,
		"style": style,
		"side_bet_id": side_id if style == "side_action" else "",
	}


func _apply_patron_rapport_after_blackjack(table: Dictionary, session: Dictionary, table_stake: int, bankroll_delta: int) -> void:
	var patrons := _dictionary_array(table.get("patrons", []))
	if patrons.is_empty():
		return
	var alignment := _copy_dict(session.get("table_social_alignment", {}))
	var active_side_bets := _string_array(session.get("blackjack_side_bets", []))
	for i in range(patrons.size()):
		var patron: Dictionary = patrons[i]
		var wager := _blackjack_patron_wager(patron, table)
		var style := str(wager.get("style", "flat_main"))
		var patron_stake := maxi(1, int(wager.get("stake", 1)))
		var same := false
		var against := false
		match style:
			"side_action":
				same = not active_side_bets.is_empty()
				against = active_side_bets.is_empty()
			"big_stack":
				same = table_stake >= int(ceil(float(patron_stake) * 0.75))
				against = table_stake <= maxi(1, int(floor(float(patron_stake) * 0.4)))
			"minimum":
				same = table_stake <= maxi(1, patron_stake)
				against = table_stake >= patron_stake * 2
			_:
				same = abs(table_stake - patron_stake) <= maxi(2, int(ceil(float(patron_stake) * 0.25)))
				against = abs(table_stake - patron_stake) >= maxi(5, patron_stake)
		var delta := 0
		if same:
			delta += 2
		if against:
			delta -= 2
		if str(alignment.get("patron_id", "")) == str(patron.get("id", "patron_%d" % i)):
			delta += 4 if str(alignment.get("stance", "")) == "with" else -4
		if delta != 0:
			if bankroll_delta > 0 and same:
				delta += 1
			if bankroll_delta > 0 and against:
				delta -= 1
			patron["rapport"] = clampi(int(patron.get("rapport", 50)) + delta, 0, 100)
			patron["last_social_delta"] = delta
			patron["last_social_stance"] = "with" if delta > 0 else "against"
		else:
			patron["last_social_delta"] = 0
			patron["last_social_stance"] = "neutral"
		patrons[i] = patron
	table["patrons"] = patrons


func _max_table_stake_for_blackjack(session: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary = {}) -> int:
	var bankroll: int = _surface_stake_ceiling(run_state, environment)
	# The stake changes during the search, but the hand and its eligible bets stay fixed.
	var bets := _active_side_bets(table, session)
	var low := 1
	var high := bankroll
	var best := 1
	while low <= high:
		var stake := int(floor(float(low + high) * 0.5))
		if _wager_cost_with_side_bets(stake, session, bets, run_state) <= bankroll:
			best = stake
			low = stake + 1
		else:
			high = stake - 1
	return best


func _effective_table_stake(stake: int, session: Dictionary, run_state: RunState, environment: Dictionary) -> int:
	if session.has("locked_stake"):
		return _session_stake(stake, session)
	var min_bet := _surface_stake_floor(run_state, environment)
	var max_bet := _surface_stake_ceiling(run_state, environment)
	if max_bet < min_bet:
		return min_bet
	return clampi(maxi(1, stake), min_bet, max_bet)


func _blackjack_original_stake_ceiling(run_state: RunState, environment: Dictionary) -> int:
	if run_state == null:
		return 1
	return maxi(1, GameModule.stake_ceiling_for_game(environment, get_id(), run_state.wager_capacity_for_game(get_id(), environment)))


func _blackjack_base_stake_ceiling(run_state: RunState, environment: Dictionary) -> int:
	var base_ceiling := _blackjack_original_stake_ceiling(run_state, environment)
	var multiplier := maxi(1, _item_effect_total("blackjack_table_limit_multiplier", run_state))
	return maxi(1, base_ceiling * multiplier)


func _surface_stake_ceiling(run_state: RunState, environment: Dictionary) -> int:
	if run_state == null:
		return 1
	var base_ceiling: int = _blackjack_base_stake_ceiling(run_state, environment)
	var wager_ceiling: int = run_state.wager_stake_ceiling(base_ceiling)
	return maxi(1, mini(wager_ceiling, run_state.wager_capacity_for_game(get_id(), environment)))


func _surface_stake_floor(run_state: RunState, environment: Dictionary) -> int:
	if run_state == null:
		return 1
	var profile: Dictionary = environment.get("economic_profile", {}) if typeof(environment.get("economic_profile", {})) == TYPE_DICTIONARY else {}
	var floor := maxi(1, GameModule.stake_floor_for_game(environment, get_id(), int(profile.get("stake_floor", 1))))
	if _item_effect_total("blackjack_table_minimum_to_previous_max", run_state) > 0:
		floor = maxi(floor, _blackjack_original_stake_ceiling(run_state, environment))
	return floor


func _start_distraction_command(index: int, ui_state: Dictionary, table: Dictionary, run_state: RunState = null) -> Dictionary:
	var distractions: Array = _dictionary_array(table.get("distractions", []))
	if index < 0 or index >= distractions.size():
		return _message_command(ui_state, "That distraction is not available at this table.")
	var distraction: Dictionary = distractions[index]
	var now := _session_time_msec(ui_state)
	var distraction_id := str(distraction.get("id", "distraction"))
	ui_state["dealer_turn_from"] = _dealer_focus_state(table, ui_state, run_state).spotlight
	ui_state["dealer_lookaway_started_msec"] = now
	var duration_msec := int(distraction.get("duration_msec", 2800))
	if run_state != null and run_state.is_tutorial_run():
		duration_msec = maxi(duration_msec, 15000)
	ui_state["dealer_lookaway_duration_msec"] = duration_msec
	ui_state["dealer_lookaway_id"] = "%s:%s:%d" % [get_id(), distraction_id, now]
	ui_state["dealer_distraction_id"] = distraction_id
	ui_state["dealer_distraction_noise"] = int(distraction.get("noise", 0))
	ui_state["dealer_distraction_cover"] = int(distraction.get("cover", 0))
	return _message_command(ui_state, "%s draws the dealer away. Hold Peek and release when the eye closes." % str(distraction.get("label", "Distraction")))


func _cover_patron_command(index: int, ui_state: Dictionary, table: Dictionary) -> Dictionary:
	var patrons: Array = _dictionary_array(table.get("patrons", []))
	if index < 0 or index >= patrons.size():
		return _message_command(ui_state, "That seat is empty.")
	var patron: Dictionary = patrons[index]
	var patron_id := str(patron.get("id", "patron_%d" % index))
	var cover: Dictionary = _copy_dict(ui_state.get("patron_cover", {}))
	cover[patron_id] = {
		"started_msec": _session_time_msec(ui_state),
		"duration_msec": 5200,
		"cover": 22,
	}
	ui_state["patron_cover"] = cover
	return _message_command(ui_state, "%s is busy watching your table talk." % str(patron.get("name", "Patron")))


func _toggle_side_bet_command(index: int, ui_state: Dictionary, table: Dictionary, run_state: RunState, environment: Dictionary, source_state: Dictionary) -> Dictionary:
	var available: Array = _available_side_bets_for_session(table, ui_state)
	if index < 0 or index >= available.size():
		return _message_command(ui_state, "That side bet is not on this table.")
	var bet: Dictionary = available[index]
	if not _side_bet_can_toggle_now(bet, ui_state):
		return _message_command(ui_state, "That side bet is locked for this hand.")
	var bet_id := str(bet.get("id", ""))
	var active: Array = _string_array(ui_state.get("blackjack_side_bets", []))
	if active.has(bet_id):
		active.erase(bet_id)
	else:
		active.append(bet_id)
	var proposed := ui_state.duplicate(false)
	proposed["blackjack_side_bets"] = active
	var cost: int = _wager_cost_from_session(_session_stake(int(source_state.get("selected_stake", ui_state.get("selected_stake", 1))), ui_state), proposed, table, run_state)
	var confirm_insurance := false
	if bet_id == "insurance" and _has_dealt_hand(ui_state) and _session_debited_wager(ui_state) > 0:
		var extra := cost - _session_debited_wager(ui_state)
		var available_funds := run_state.wager_capacity_for_game(get_id())
		if extra < 0:
			return _message_command(ui_state, "Insurance has already been paid.")
		if extra > available_funds:
			return _message_command(ui_state, "Not enough funds for insurance.")
		confirm_insurance = extra > 0 and extra == available_funds
	_blackjack_push_wager_edit(ui_state)
	ui_state["blackjack_side_bets"] = active
	ui_state.erase("table_social_alignment")
	if confirm_insurance:
		return _additional_hand_wager_command(ui_state, index, "Insure this hand.")
	return _message_command(ui_state, "%s %s. Total risk %s." % [str(bet.get("label", bet_id)), "removed" if not active.has(bet_id) else "added", _wager_amount(run_state, environment, cost)])


func _count_icon_duration_msec(run_state: RunState) -> int:
	var duration_msec := clampi(COUNT_ICON_DURATION_MSEC + _item_effect_total("blackjack_count_window_msec", run_state), 1800, 4600)
	if run_state != null and run_state.is_tutorial_run():
		return maxi(duration_msec, 30000)
	return duration_msec


func _start_count_challenge(ui_state: Dictionary, table: Dictionary, run_state: RunState, now_msec: int = -1) -> void:
	var cards: Array = _visible_count_challenge_cards(ui_state)
	var icons: Array = []
	var now := _surface_time_for_count(ui_state, now_msec)
	var icon_duration := _count_icon_duration_msec(run_state)
	var challenge_id := "%s:count:%d" % [get_id(), now]
	var icon_serial := 0
	for i in range(cards.size()):
		var card_value: Variant = cards[i]
		var card: Dictionary = card_value
		card["_count_tracking_key"] = _count_icon_card_key(card)
		var count_value := _count_value_for_card(card)
		if count_value == 0:
			continue
		var seed: int = abs(JsonCoerceScript._stable_hash("%s:%s:%d" % [challenge_id, _count_icon_card_key(card), i]))
		var icon_pos := _count_icon_position_for_card(card, seed, ui_state)
		icons.append({
			"id": "%s:%d" % [challenge_id, icon_serial],
			"card": card.duplicate(true),
			"count_value": count_value,
			"spawn_msec": now + 420 + icons.size() * COUNT_ICON_STAGGER_MSEC,
			"duration_msec": icon_duration,
			"x": icon_pos.x,
			"y": icon_pos.y,
		})
		icon_serial += 1
	var target_delta: int = _count_cards_delta(cards)
	var tracked_keys: Array = []
	for tracked_card_value in cards:
		if typeof(tracked_card_value) == TYPE_DICTIONARY:
			tracked_keys.append(_count_icon_card_key(tracked_card_value as Dictionary))
	ui_state["count_challenge"] = {
		"challenge_id": challenge_id,
		"cards": cards,
		"icons": icons,
		"tracked_card_keys": tracked_keys,
		"icon_serial": icon_serial,
		"clicked_icons": [],
		"missed_icons": [],
		"resolved_icon_msec": {},
		"bad_hits": 0,
		"correct_hits": 0,
		"target_delta": target_delta,
		"tolerance": maxi(0, _item_effect_total("blackjack_count_tolerance", run_state)) \
			+ (run_state.crew_play_effect_int("spotter", "blackjack_count_tolerance", 0) if run_state != null else 0),
		"dealer_attention_risk": clampi(18 + icons.size() * 5 - _item_effect_total("blackjack_count_cover", run_state), 4, 78),
		"recorded_delta": 0,
		"recorded_running_count_start": int(table.get("recorded_running_count", 0)),
		"running_count_start": int(table.get("running_count", 0)),
		"started_msec": now,
	}
	var cheats: Dictionary = _copy_dict(ui_state.get("cheats_used", {}))
	cheats["count_cards"] = true
	ui_state["cheats_used"] = cheats
	ui_state["count_attempted"] = true
	ui_state["count_answered"] = false
	ui_state["count_correct"] = false
	ui_state["count_perfect"] = false
	ui_state["count_delta"] = 0
	ui_state["count_declared_delta"] = 0


func _visible_count_challenge_cards(session: Dictionary) -> Array:
	var cards: Array = []
	var dealer_cards: Array = _card_array(session.get("dealer_cards", []))
	if not dealer_cards.is_empty():
		var dealer_up: Dictionary = (dealer_cards[0] as Dictionary).duplicate(true)
		dealer_up["_count_identity_key"] = _raw_count_icon_card_key(dealer_up)
		dealer_up["_count_source_key"] = "dealer:0:%s" % _raw_count_icon_card_key(dealer_up)
		cards.append(dealer_up)
	var hands: Array = _hand_array(session.get("player_hands", []))
	for hand_index in range(hands.size()):
		var hand_value: Variant = hands[hand_index]
		var hand: Dictionary = hand_value
		var hand_cards: Array = _card_array(hand.get("cards", []))
		for card_index in range(hand_cards.size()):
			var card_value: Variant = hand_cards[card_index]
			if typeof(card_value) == TYPE_DICTIONARY:
				var player_card: Dictionary = (card_value as Dictionary).duplicate(true)
				player_card["_count_identity_key"] = _raw_count_icon_card_key(player_card)
				player_card["_count_source_key"] = "player:%d:%d:%s" % [hand_index, card_index, _raw_count_icon_card_key(player_card)]
				cards.append(player_card)
	var patron_hands: Array = _hand_array(session.get("patron_hands", []))
	for patron_index in range(patron_hands.size()):
		var patron_hand: Dictionary = patron_hands[patron_index]
		var patron_cards: Array = _card_array(patron_hand.get("cards", []))
		for card_index in range(patron_cards.size()):
			var card_value: Variant = patron_cards[card_index]
			if typeof(card_value) == TYPE_DICTIONARY:
				var patron_card: Dictionary = (card_value as Dictionary).duplicate(true)
				patron_card["_count_identity_key"] = _raw_count_icon_card_key(patron_card)
				patron_card["_count_source_key"] = "patron:%d:%d:%s" % [patron_index, card_index, _raw_count_icon_card_key(patron_card)]
				cards.append(patron_card)
	if bool(session.get("dealer_hole_visible", false)) and dealer_cards.size() > 1:
		for dealer_index in range(1, dealer_cards.size()):
			var dealer_reveal: Dictionary = (dealer_cards[dealer_index] as Dictionary).duplicate(true)
			dealer_reveal["_count_identity_key"] = _raw_count_icon_card_key(dealer_reveal)
			dealer_reveal["_count_source_key"] = "dealer:%d:%s" % [dealer_index, _raw_count_icon_card_key(dealer_reveal)]
			cards.append(dealer_reveal)
	return cards


func _hit_count_icon(index: int, ui_state: Dictionary, table: Dictionary, _run_state: RunState) -> Dictionary:
	_sync_count_challenge_icons(ui_state, _run_state)
	var challenge: Dictionary = _copy_dict(ui_state.get("count_challenge", {}))
	if challenge.is_empty():
		return _message_command(ui_state, "Start the count first.")
	if bool(ui_state.get("count_answered", false)):
		return _message_command(ui_state, "Count already recorded.")
	var now_msec := _surface_time_for_count(ui_state)
	challenge = _refresh_count_challenge_misses(challenge, now_msec)
	var icons: Array = _dictionary_array(challenge.get("icons", []))
	if index < 0 or index >= icons.size():
		challenge["bad_hits"] = int(challenge.get("bad_hits", 0)) + 1
		challenge["dealer_attention_risk"] = clampi(int(challenge.get("dealer_attention_risk", 24)) + 10, 0, 100)
		ui_state["count_challenge"] = challenge
		return _message_command(ui_state, "You reach for a count marker that is not there.")
	var icon: Dictionary = icons[index]
	var icon_id := str(icon.get("id", "icon_%d" % index))
	var clicked: Array = _string_array(challenge.get("clicked_icons", []))
	var missed: Array = _string_array(challenge.get("missed_icons", []))
	var resolved_times: Dictionary = _copy_dict(challenge.get("resolved_icon_msec", {}))
	if clicked.has(icon_id):
		ui_state["count_challenge"] = challenge
		return _message_command(ui_state, "That count pulse is already locked.")
	if missed.has(icon_id):
		challenge["bad_hits"] = int(challenge.get("bad_hits", 0)) + 1
		challenge["dealer_attention_risk"] = clampi(int(challenge.get("dealer_attention_risk", 24)) + 8, 0, 100)
		ui_state["count_challenge"] = challenge
		return _message_command(ui_state, "Too late. That card already slipped the count.")
	var spawn := int(icon.get("spawn_msec", now_msec))
	var duration := int(icon.get("duration_msec", COUNT_ICON_DURATION_MSEC))
	if now_msec < spawn or now_msec > spawn + duration:
		challenge["bad_hits"] = int(challenge.get("bad_hits", 0)) + 1
		challenge["dealer_attention_risk"] = clampi(int(challenge.get("dealer_attention_risk", 24)) + 8, 0, 100)
		ui_state["count_challenge"] = challenge
		return _message_command(ui_state, "The timing is off. The dealer's eyes flick to your hands.")
	clicked.append(icon_id)
	var delta := int(ui_state.get("count_delta", int(challenge.get("recorded_delta", 0)))) + int(icon.get("count_value", 0))
	challenge["clicked_icons"] = clicked
	resolved_times[icon_id] = now_msec
	challenge["resolved_icon_msec"] = resolved_times
	challenge["recorded_delta"] = delta
	challenge["correct_hits"] = int(challenge.get("correct_hits", 0)) + 1
	ui_state["count_delta"] = delta
	ui_state["count_declared_delta"] = delta
	ui_state["count_challenge"] = challenge
	var command := _message_command(ui_state, "Count pulse %+d locked. Hand delta %+d; shoe count %+d." % [
		int(icon.get("count_value", 0)),
		delta,
		int(table.get("recorded_running_count", 0)) + delta,
	])
	command["surface_state_patch"] = {
		"count_challenge": challenge.duplicate(true),
		"count_delta": delta,
		"count_declared_delta": delta,
	}
	return command


func _refresh_count_challenge_misses(challenge: Dictionary, now_msec: int, include_live: bool = false) -> Dictionary:
	var next_challenge := challenge.duplicate(true)
	var clicked: Array = _string_array(next_challenge.get("clicked_icons", []))
	var missed: Array = _string_array(next_challenge.get("missed_icons", []))
	var resolved_times: Dictionary = _copy_dict(next_challenge.get("resolved_icon_msec", {}))
	var added := 0
	for icon_value in _dictionary_array(next_challenge.get("icons", [])):
		var icon: Dictionary = icon_value
		var icon_id := str(icon.get("id", ""))
		if icon_id.is_empty() or clicked.has(icon_id) or missed.has(icon_id):
			continue
		if not include_live:
			var spawn := int(icon.get("spawn_msec", now_msec))
			var duration := int(icon.get("duration_msec", COUNT_ICON_DURATION_MSEC))
			if now_msec <= spawn + duration:
				continue
		missed.append(icon_id)
		resolved_times[icon_id] = now_msec
		added += 1
	if added > 0:
		next_challenge["missed_icons"] = missed
		next_challenge["resolved_icon_msec"] = resolved_times
		next_challenge["misses"] = int(next_challenge.get("misses", 0)) + added
		next_challenge["dealer_attention_risk"] = clampi(int(next_challenge.get("dealer_attention_risk", 24)) + added * 8, 0, 100)
	return next_challenge


func _count_missed_nonzero_icons(challenge: Dictionary) -> int:
	var missed: Array = _string_array(challenge.get("missed_icons", []))
	if missed.is_empty():
		return 0
	var count := 0
	for icon_value in _dictionary_array(challenge.get("icons", [])):
		var icon: Dictionary = icon_value
		if missed.has(str(icon.get("id", ""))) and int(icon.get("count_value", 0)) != 0:
			count += 1
	return count


func _sync_count_challenge_icons(ui_state: Dictionary, run_state: RunState, now_msec: int = -1) -> int:
	var challenge: Dictionary = _copy_dict(ui_state.get("count_challenge", {}))
	if challenge.is_empty() or bool(ui_state.get("count_answered", false)):
		return 0
	var cards: Array = _dictionary_array(challenge.get("cards", []))
	var icons: Array = _dictionary_array(challenge.get("icons", []))
	var tracked_keys: Array = _string_array(challenge.get("tracked_card_keys", []))
	var available_keys_by_identity: Dictionary = {}
	for card_value in cards:
		if typeof(card_value) != TYPE_DICTIONARY:
			continue
		var tracked_card: Dictionary = card_value as Dictionary
		var tracked_key := _count_icon_card_key(tracked_card)
		if not tracked_keys.has(tracked_key):
			tracked_keys.append(tracked_key)
		var identity_key := _count_icon_identity_key(tracked_card)
		var identity_keys: Array = available_keys_by_identity.get(identity_key, [])
		identity_keys.append(tracked_key)
		available_keys_by_identity[identity_key] = identity_keys
	now_msec = _surface_time_for_count(ui_state, now_msec)
	var icon_duration := _count_icon_duration_msec(run_state)
	var challenge_id := str(challenge.get("challenge_id", "%s:count:%d" % [get_id(), now_msec]))
	var serial := int(challenge.get("icon_serial", icons.size()))
	var added := 0
	var claimed_existing_keys: Dictionary = {}
	for card_value in _visible_count_challenge_cards(ui_state):
		if typeof(card_value) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = (card_value as Dictionary).duplicate(true)
		var source_key := str(card.get("_count_source_key", _count_icon_card_key(card)))
		var key := ""
		var identity_keys: Array = available_keys_by_identity.get(_count_icon_identity_key(card), [])
		for candidate_value in identity_keys:
			var candidate := str(candidate_value)
			if candidate == source_key and not claimed_existing_keys.has(candidate):
				key = candidate
				break
		if key.is_empty():
			for candidate_value in identity_keys:
				var candidate := str(candidate_value)
				if not claimed_existing_keys.has(candidate):
					key = candidate
					break
		if not key.is_empty():
			claimed_existing_keys[key] = true
		else:
			key = source_key
			var disambiguator := 2
			while tracked_keys.has(key):
				key = "%s#%d" % [source_key, disambiguator]
				disambiguator += 1
		card["_count_tracking_key"] = key
		if tracked_keys.has(key):
			continue
		tracked_keys.append(key)
		cards.append(card.duplicate(true))
		var count_value := _count_value_for_card(card)
		if count_value == 0:
			continue
		while _count_icon_id_is_used(icons, "%s:%d" % [challenge_id, serial]):
			serial += 1
		var seed: int = abs(JsonCoerceScript._stable_hash("%s:%s:%d" % [challenge_id, key, serial]))
		var icon_pos := _count_icon_position_for_card(card, seed, ui_state)
		icons.append({
			"id": "%s:%d" % [challenge_id, serial],
			"card": card.duplicate(true),
			"count_value": count_value,
			"spawn_msec": now_msec + 240 + added * COUNT_ICON_STAGGER_MSEC,
			"duration_msec": icon_duration,
			"x": icon_pos.x,
			"y": icon_pos.y,
		})
		serial += 1
		added += 1
	challenge["cards"] = cards
	challenge["icons"] = icons
	challenge["tracked_card_keys"] = tracked_keys
	challenge["icon_serial"] = serial
	challenge["target_delta"] = _count_cards_delta(cards)
	ui_state["count_challenge"] = challenge
	return added


func _count_has_new_misses(challenge: Dictionary, now_msec: int) -> bool:
	if challenge.is_empty():
		return false
	var icons_value: Variant = challenge.get("icons", [])
	if typeof(icons_value) != TYPE_ARRAY:
		return false
	var clicked_value: Variant = challenge.get("clicked_icons", [])
	var clicked: Array = clicked_value as Array if typeof(clicked_value) == TYPE_ARRAY else []
	var missed_value: Variant = challenge.get("missed_icons", [])
	var missed: Array = missed_value as Array if typeof(missed_value) == TYPE_ARRAY else []
	for icon_value in icons_value as Array:
		if typeof(icon_value) != TYPE_DICTIONARY:
			continue
		var icon: Dictionary = icon_value as Dictionary
		var icon_id := str(icon.get("id", ""))
		if icon_id.is_empty() or clicked.has(icon_id) or missed.has(icon_id):
			continue
		var spawn := int(icon.get("spawn_msec", now_msec))
		var duration := int(icon.get("duration_msec", COUNT_ICON_DURATION_MSEC))
		if now_msec > spawn + duration:
			return true
	return false


func _update_live_count_state(ui_state: Dictionary, _table: Dictionary, run_state: RunState, announce: bool = true) -> String:
	var challenge: Dictionary = _copy_dict(ui_state.get("count_challenge", {}))
	if challenge.is_empty() or bool(ui_state.get("count_answered", false)):
		ui_state.erase("count_live_notice")
		return ""
	_sync_count_challenge_icons(ui_state, run_state)
	challenge = _copy_dict(ui_state.get("count_challenge", {}))
	var missed_before: int = (_string_array(challenge.get("missed_icons", []))).size()
	var now_msec := _surface_time_for_count(ui_state)
	challenge = _refresh_count_challenge_misses(challenge, now_msec)
	var missed_after: int = (_string_array(challenge.get("missed_icons", []))).size()
	ui_state["count_challenge"] = challenge
	if missed_after <= missed_before:
		ui_state.erase("count_live_notice")
		return ""
	var new_misses: int = missed_after - missed_before
	var notice := "A count symbol slips by. Dealer attention rises." if new_misses == 1 else "%d count symbols slip by. Dealer attention rises." % new_misses
	if announce:
		ui_state["count_live_notice"] = notice
		ui_state["table_notice"] = notice
	return notice


func _finalize_count_challenge(ui_state: Dictionary, run_state: RunState, now_msec: int = -1) -> void:
	now_msec = _surface_time_for_count(ui_state, now_msec)
	_sync_count_challenge_icons(ui_state, run_state, now_msec)
	var challenge: Dictionary = _copy_dict(ui_state.get("count_challenge", {}))
	if challenge.is_empty():
		return
	# Preserve miss order: expired icons first, then those still live.
	challenge = _refresh_count_challenge_misses(challenge, now_msec)
	challenge = _refresh_count_challenge_misses(challenge, now_msec, true)
	var target := int(challenge.get("target_delta", 0))
	var declared := int(ui_state.get("count_delta", int(challenge.get("recorded_delta", 0))))
	var clicked: Array = _string_array(challenge.get("clicked_icons", []))
	var icons: Array = _dictionary_array(challenge.get("icons", []))
	var tolerance := maxi(0, int(challenge.get("tolerance", 0)))
	var bad_hits := int(challenge.get("bad_hits", 0))
	var missed_value_count := _count_missed_nonzero_icons(challenge)
	var correct: bool = abs(declared - target) <= tolerance and missed_value_count == 0 and bad_hits == 0
	var perfect: bool = correct and clicked.size() == icons.size()
	challenge["finalized_msec"] = now_msec
	challenge["final_delta"] = declared
	challenge["correct"] = correct
	challenge["perfect"] = perfect
	ui_state["count_challenge"] = challenge
	ui_state["count_answered"] = true
	ui_state["count_correct"] = correct
	ui_state["count_perfect"] = perfect
	ui_state["count_delta"] = declared
	ui_state["count_declared_delta"] = declared


func _persist_tutorial_count_lesson_result(table: Dictionary, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> void:
	if run_state == null \
			or not run_state.is_tutorial_run() \
			or str(environment.get("archetype_id", "")) != "small_underground_casino" \
			or int(table.get("hands_played", 0)) < 2 \
			or not bool(ui_state.get("count_answered", false)):
		return
	table["tutorial_count_completed"] = true
	table["tutorial_count_perfect"] = bool(ui_state.get("count_perfect", false))


func _surface_time_for_count(ui_state: Dictionary, now_msec: int = -1) -> int:
	if now_msec >= 0:
		return now_msec
	if ui_state.has("surface_time_msec"):
		return maxi(0, int(ui_state.get("surface_time_msec", 0)))
	return Time.get_ticks_msec()


func _blackjack_presentation_time_msec(ui_state: Dictionary, fallback_msec: int = -1) -> int:
	if ui_state.has("surface_presentation_time_msec"):
		return maxi(1, maxi(int(ui_state.get("surface_presentation_time_msec", 0)), fallback_msec))
	if fallback_msec >= 0:
		return maxi(1, fallback_msec)
	if ui_state.has("surface_time_msec"):
		return maxi(1, int(ui_state.get("surface_time_msec", 0)))
	return Time.get_ticks_msec()


func _ordinary_blackjack_presentation(run_state: RunState, environment: Dictionary) -> bool:
	return run_state != null and not run_state.is_tutorial_run() and not _is_rourke_duel(run_state, environment)


func _blackjack_animation_active(now_msec: int, started_msec: int, duration_msec: int, animation_scale: float) -> bool:
	var elapsed_msec := now_msec - started_msec
	return started_msec > 0 and elapsed_msec >= 0 and float(elapsed_msec) * animation_scale < float(duration_msec)


func _blackjack_payout_started_msec(last_result: Dictionary, deal_started_msec: int, deal_duration_msec: int, animation_scale: float = 1.0) -> int:
	if last_result.is_empty():
		return 0
	var resolved_msec := int(last_result.get("resolved_at_msec", last_result.get("timestamp_msec", 0)))
	if deal_started_msec <= 0 or deal_duration_msec <= 0:
		return resolved_msec
	# Channel durations are animation time. Its successor starts on the raw clock.
	return maxi(resolved_msec, deal_started_msec + ceili(float(deal_duration_msec) / animation_scale))


func _count_icon_card_key(card: Dictionary) -> String:
	var tracking_key := str(card.get("_count_tracking_key", ""))
	if not tracking_key.is_empty():
		return tracking_key
	var source_key := str(card.get("_count_source_key", ""))
	if not source_key.is_empty():
		return source_key
	return _count_icon_identity_key(card)


func _count_icon_identity_key(card: Dictionary) -> String:
	var identity_key := str(card.get("_count_identity_key", ""))
	if not identity_key.is_empty():
		return identity_key
	return _raw_count_icon_card_key(card)


func _count_icon_id_is_used(icons: Array, icon_id: String) -> bool:
	for icon_value in icons:
		if typeof(icon_value) == TYPE_DICTIONARY and str((icon_value as Dictionary).get("id", "")) == icon_id:
			return true
	return false


func _count_icon_position_for_card(card: Dictionary, seed: int, session: Dictionary) -> Vector2:
	var source_key := str(card.get("_count_source_key", ""))
	var parts := source_key.split(":")
	if not session.get("boss_duel_session", false) and parts.size() >= 3:
		var zone := str(parts[0])
		var rows: Array = session.get("patron_hands" if zone == "patron" else "player_hands", [])
		var index := 0 if zone == "dealer" else int(parts[1])
		var cards: Array = session.get("dealer_cards", []) if zone == "dealer" else rows[index].get("cards", []) if index < rows.size() else []
		var slot := int(parts[1] if zone == "dealer" else parts[2])
		var pos := Salon.position(zone, index, slot, cards.size(), rows.size(), _patron_seat_position(index))
		return pos + (Vector2(9, -10) if zone == "patron" else Vector2(18, -17))
	if parts.size() >= 2:
		match str(parts[0]):
			"dealer":
				return _dealer_card_target(int(parts[1])) + Vector2(18, -20)
			"player":
				if parts.size() >= 3:
					return _player_hand_card_target(int(parts[1]), int(parts[2])) + Vector2(20, -18)
			"patron":
				if parts.size() >= 3:
					return _patron_hand_card_target(int(parts[1]), int(parts[2])) + Vector2(10, -13)
	return Vector2(190.0 + float(seed % 500), 118.0 + float((int(seed / 17) % 128)))


func _raw_count_icon_card_key(card: Dictionary) -> String:
	return "%d:%d:%d" % [int(card.get("rank", 2)), int(card.get("suit", 0)), int(card.get("deck", 0))]


func _count_value_for_card(card: Dictionary) -> int:
	var rank: int = _card_rank_value(card)
	if rank >= 2 and rank <= 6:
		return 1
	if rank == 10 or rank == 11 or rank == 12 or rank == 13 or rank == RANK_ACE:
		return -1
	return 0


func _selected_surface_actions(ui_state: Dictionary, session: Dictionary) -> Array:
	var selected: Array = []
	var action_id := str(ui_state.get("selected_action_id", ""))
	var action_kind := str(ui_state.get("selected_action_kind", ""))
	if action_id == "play_basic" and action_kind == "legal":
		selected.append("blackjack_deal")
		if _has_dealt_hand(session):
			selected.append("blackjack_stand")
	if action_id == "peek_hole_card" and action_kind == "cheat":
		selected.append("blackjack_peek")
	if bool(session.get("counting_enabled", false)):
		selected.append("blackjack_count_toggle")
	if bool(session.get("dealer_hole_visible", false)):
		selected.append("blackjack_peek")
	return selected


func _can_hit(session: Dictionary) -> bool:
	var hand: Dictionary = _active_hand(session)
	if hand.is_empty() or bool(hand.get("stood", false)) or bool(hand.get("doubled", false)):
		return false
	var cards: Array = _card_array(hand.get("cards", []))
	return _hand_total(cards) < 21


func _can_stand(session: Dictionary) -> bool:
	var hand: Dictionary = _active_hand(session)
	if hand.is_empty() or bool(hand.get("stood", false)) or bool(hand.get("doubled", false)):
		return false
	var cards: Array = _card_array(hand.get("cards", []))
	var total := _hand_total(cards)
	return total > 0 and total < 21


func _can_double(session: Dictionary, table: Dictionary, stake: int = 1, run_state: RunState = null) -> bool:
	var hand: Dictionary = _active_hand(session)
	if hand.is_empty() or bool(hand.get("stood", false)) or bool(hand.get("doubled", false)):
		return false
	var cards: Array = _card_array(hand.get("cards", []))
	if cards.size() != 2:
		return false
	if bool(hand.get("split", false)) and not bool(_table_rules(table).get("double_after_split", true)):
		return false
	if not _can_afford_extra_main_wager(session, table, run_state, stake, 1):
		return false
	return _hand_total(cards) < 21


func _can_split(session: Dictionary, table: Dictionary, stake: int = 1, run_state: RunState = null) -> bool:
	var hands: Array = _hand_array(session.get("player_hands", []))
	if hands.size() >= int(_table_rules(table).get("max_split_hands", 4)):
		return false
	var hand: Dictionary = _active_hand(session)
	if hand.is_empty() or bool(hand.get("stood", false)):
		return false
	var cards: Array = _card_array(hand.get("cards", []))
	return cards.size() == 2 and _card_split_value(cards[0]) == _card_split_value(cards[1]) and _can_afford_extra_main_wager(session, table, run_state, stake, 1)


func _can_surrender(session: Dictionary, table: Dictionary) -> bool:
	if not bool(_table_rules(table).get("late_surrender", true)):
		return false
	if bool(session.get("moves_made", false)) or int(session.get("split_count", 0)) > 0:
		return false
	var hands: Array = _hand_array(session.get("player_hands", []))
	if hands.size() != 1:
		return false
	var hand: Dictionary = _active_hand(session)
	if hand.is_empty() or bool(hand.get("stood", false)) or bool(hand.get("doubled", false)) or bool(hand.get("split", false)):
		return false
	if _dealer_has_blackjack(_card_array(session.get("dealer_cards", []))):
		return false
	return _card_array(hand.get("cards", [])).size() == 2


func _can_afford_extra_main_wager(session: Dictionary, table: Dictionary, run_state: RunState, stake: int, extra_units: int) -> bool:
	if bool(session.get("boss_duel_session", false)):
		return true
	if run_state == null:
		return true
	var projected_cost: int = _wager_cost_from_session(stake, session, table, run_state) + maxi(1, stake) * maxi(0, extra_units)
	var additional_cost := maxi(0, projected_cost - _session_debited_wager(session))
	return additional_cost <= maxi(0, run_state.wager_capacity_for_game(get_id()))


func _can_change_side_bets(session: Dictionary) -> bool:
	return not bool(session.get("moves_made", false)) and int(session.get("split_count", 0)) <= 0


func _side_bet_can_toggle_now(bet: Dictionary, session: Dictionary) -> bool:
	if not _can_change_side_bets(session):
		return false
	if not _has_dealt_hand(session):
		return true
	return str(bet.get("id", "")) == "insurance"


func _all_hands_complete(session: Dictionary) -> bool:
	var hands_value: Variant = session.get("player_hands", [])
	var hands: Array = hands_value as Array if typeof(hands_value) == TYPE_ARRAY else []
	if hands.is_empty():
		var dealer_cards_value: Variant = session.get("dealer_cards", [])
		return bool(session.get("blackjack_sit_out", false)) and typeof(dealer_cards_value) == TYPE_ARRAY and not (dealer_cards_value as Array).is_empty()
	for hand_value in hands:
		if typeof(hand_value) != TYPE_DICTIONARY:
			return false
		var hand: Dictionary = hand_value as Dictionary
		if bool(hand.get("stood", false)):
			continue
		var cards_value: Variant = hand.get("cards", [])
		var cards: Array = cards_value as Array if typeof(cards_value) == TYPE_ARRAY else []
		if _hand_total(cards) >= 21:
			continue
		return false
	return true


func _active_hand(session: Dictionary) -> Dictionary:
	var hands: Array = _hand_array(session.get("player_hands", []))
	var active_index: int = clampi(int(session.get("active_hand_index", 0)), 0, maxi(0, hands.size() - 1))
	if active_index < 0 or active_index >= hands.size():
		return {}
	return (hands[active_index] as Dictionary).duplicate(true)


func _main_wager_cost(stake: int, session: Dictionary) -> int:
	if bool(session.get("blackjack_sit_out", false)):
		return 0
	var cost := 0
	var hands: Variant = session.get("player_hands", [])
	var base_stake := maxi(1, stake)
	var has_hand := false
	if typeof(hands) == TYPE_ARRAY:
		for hand_value in hands as Array:
			if typeof(hand_value) == TYPE_DICTIONARY:
				has_hand = true
				cost += base_stake * maxi(1, int((hand_value as Dictionary).get("wager_multiplier", 1)))
	return cost if has_hand else base_stake


func _wager_cost_from_session(stake: int, session: Dictionary, table: Dictionary, run_state: RunState) -> int:
	return _wager_cost_with_side_bets(stake, session, _active_side_bets(table, session), run_state)


func _active_side_bets(table: Dictionary, session: Dictionary) -> Array:
	var active_ids := _string_array(session.get("blackjack_side_bets", []))
	var bets := []
	if not active_ids.is_empty():
		for bet in _available_side_bets_for_session(table, session):
			if active_ids.has(str(bet.get("id", ""))):
				bets.append(bet)
	return bets


func _wager_cost_with_side_bets(stake: int, session: Dictionary, bets: Array, run_state: RunState) -> int:
	var cost := _main_wager_cost(stake, session)
	for bet in bets:
		var side_stake := _side_bet_stake(int(session.get("bet_base", stake)), bet, run_state)
		var reduction := _item_effect_total("blackjack_side_bet_loss_reduction", run_state)
		cost += maxi(0, side_stake - reduction)
	return cost


func _session_debited_wager(session: Dictionary) -> int:
	if not bool(session.get("bankroll_wager_debited", false)):
		return 0
	return maxi(0, int(session.get("wager_debited", 0)))


func _side_bet_stake(stake: int, bet: Dictionary, run_state: RunState) -> int:
	var bet_id := str(bet.get("id", ""))
	if bet_id == "insurance":
		return maxi(1, int(ceil(float(maxi(1, stake)) * 0.5)))
	var base_stake := maxi(1, int(ceil(float(maxi(1, stake)) * 0.25)))
	if bet_id == "lucky_ladies":
		base_stake *= maxi(1, _item_effect_total("blackjack_lucky_ladies_stake_multiplier", run_state))
	return base_stake


const SIDE_BET_CATALOG := [
		{"id": "perfect_pairs", "label": "Perfect Pairs", "summary": "Pair first two cards; suited pair pays big", "rules": ["Your first two cards must share a rank.", "Result is checked from the original deal only."], "payouts": ["mixed pair 5:1", "colored pair 10:1", "perfect pair 25:1"]},
		{"id": "twenty_one_three", "label": "21+3", "summary": "Your two plus dealer upcard as poker hand", "rules": ["Your first two cards plus dealer upcard form a 3-card poker hand.", "Only the opening upcard is used."], "payouts": ["flush 5:1", "straight 10:1", "trips 30:1", "straight flush 40:1", "suited trips 100:1"]},
		{"id": "lucky_ladies", "label": "Lucky Ladies", "summary": "First two cards total 20; queens pay more", "rules": ["Your first two cards must total 20.", "Queen bonuses use the opening two cards."], "payouts": ["twenty 4:1", "suited twenty 10:1", "suited queens 125:1", "queen hearts plus dealer blackjack 200:1"]},
		{"id": "royal_match", "label": "Royal Match", "summary": "Suited first two; suited KQ pays big", "rules": ["Your first two cards must share a suit.", "King-queen suited upgrades the win."], "payouts": ["suited match 3:1", "royal match 25:1"]},
		{"id": "insurance", "label": "Insurance", "summary": "Dealer blackjack pays 2:1", "rules": ["Only offered when dealer upcard is an ace.", "Costs half the main wager."], "payouts": ["dealer blackjack 2:1", "dealer safe loses"]},
		{"id": "buster", "label": "Buster", "summary": "Dealer busts; more dealer cards pay more", "rules": ["Wins only if the dealer busts.", "Payout improves with longer dealer bust hands."], "payouts": ["dealer bust 2:1", "5-card bust 8:1", "6-card bust 25:1", "7-card bust 100:1"]},
]


func _side_bet_catalog() -> Array:
	return SIDE_BET_CATALOG.duplicate(true)


func _normalize_side_bets(value: Variant) -> Array:
	var source: Array = _dictionary_array(value)
	if source.is_empty():
		source = _side_bet_catalog().slice(0, BLACKJACK_MAX_SIDE_BETS)
	var result: Array = []
	for bet_value in source:
		if result.size() >= BLACKJACK_MAX_SIDE_BETS:
			break
		var bet: Dictionary = bet_value
		var bet_id := str(bet.get("id", ""))
		if bet_id.is_empty() or _side_bet_index_in_list(result, bet_id) >= 0:
			continue
		var normalized: Dictionary = _side_bet_definition(bet_id)
		var default_rules: Array = normalized["rules"]
		var default_payouts: Array = normalized["payouts"]
		for key in bet.keys():
			normalized[str(key)] = bet[key]
		if _string_array(normalized.get("rules", [])).is_empty():
			normalized["rules"] = default_rules
		if _string_array(normalized.get("payouts", [])).is_empty():
			normalized["payouts"] = default_payouts
		result.append(normalized)
	if result.is_empty():
		result = _side_bet_catalog().slice(0, BLACKJACK_MAX_SIDE_BETS)
	return result


func _side_bet_definition(bet_id: String) -> Dictionary:
	for bet: Dictionary in SIDE_BET_CATALOG:
		if str(bet["id"]) == bet_id:
			return bet.duplicate(true)
	return {"id": bet_id, "label": bet_id.replace("_", " ").capitalize(), "summary": "Opening side bet", "rules": ["Settles from blackjack table state."], "payouts": ["see table result"]}


func _side_bet_index_in_list(side_bets: Array, bet_id: String) -> int:
	for i in range(side_bets.size()):
		if typeof(side_bets[i]) == TYPE_DICTIONARY and str((side_bets[i] as Dictionary).get("id", "")) == bet_id:
			return i
	return -1


func _available_side_bets(table: Dictionary) -> Array:
	return _normalize_side_bets(table.get("side_bets", []))


func _available_side_bets_for_session(table: Dictionary, session: Dictionary) -> Array:
	var result: Array = []
	for bet_value in _available_side_bets(table):
		var bet: Dictionary = bet_value
		if _side_bet_currently_available(bet, session):
			result.append(bet)
	if _insurance_offer_available(session) and _side_bet_index_in_list(result, "insurance") < 0:
		result.append(_side_bet_definition("insurance"))
	return result


func _item_adjusted_side_bet_for_surface(bet: Dictionary, run_state: RunState) -> Dictionary:
	var adjusted := bet.duplicate(true)
	if str(adjusted.get("id", "")) != "lucky_ladies":
		return adjusted
	var stake_multiplier := maxi(1, _item_effect_total("blackjack_lucky_ladies_stake_multiplier", run_state))
	var payout_multiplier := maxi(1, _item_effect_total("blackjack_lucky_ladies_payout_multiplier", run_state))
	if stake_multiplier <= 1 and payout_multiplier <= 1:
		return adjusted
	adjusted["item_boosted"] = true
	adjusted["summary"] = "Compact active: double stake, double listed payouts"
	adjusted["rules"] = ["Costs twice the normal side bet.", "Wins pay double Lucky Ladies odds."]
	adjusted["payouts"] = ["twenty 8:1", "suited twenty 20:1", "suited queens 250:1", "queen hearts plus dealer blackjack 400:1"]
	return adjusted


func _side_bet_currently_available(bet: Dictionary, session: Dictionary) -> bool:
	var bet_id := str(bet.get("id", ""))
	if bet_id == "insurance":
		return _insurance_offer_available(session)
	return true


func _insurance_offer_available(session: Dictionary) -> bool:
	var dealer_cards: Array = _card_array(session.get("initial_dealer_cards", session.get("dealer_cards", [])))
	return not dealer_cards.is_empty() and _card_rank_value(dealer_cards[0]) == RANK_ACE


func _valid_side_bet_ids_for_session(ids: Array, table: Dictionary, session: Dictionary) -> Array:
	if ids.is_empty():
		return []
	var valid := {}
	for bet in _available_side_bets_for_session(table, session):
		valid[str((bet as Dictionary).get("id", ""))] = true
	var result: Array = []
	for id_value in ids:
		var id := str(id_value)
		if valid.has(id) and not result.has(id):
			result.append(id)
	return result


func _perfect_pairs_payout(player_cards: Array) -> Dictionary:
	if player_cards.size() < 2 or _card_rank_value(player_cards[0]) != _card_rank_value(player_cards[1]):
		return {"payout": 0, "detail": "miss"}
	var suit_a := _card_suit_value(player_cards[0])
	var suit_b := _card_suit_value(player_cards[1])
	var suit_a_red := suit_a == 1 or suit_a == 2
	var suit_b_red := suit_b == 1 or suit_b == 2
	var same_color := suit_a_red == suit_b_red
	if suit_a == suit_b:
		return {"payout": 25, "detail": "perfect pair"}
	if same_color:
		return {"payout": 10, "detail": "colored pair"}
	return {"payout": 5, "detail": "mixed pair"}


func _twenty_one_three_payout(player_cards: Array, dealer_cards: Array) -> Dictionary:
	if player_cards.size() < 2 or dealer_cards.is_empty():
		return {"payout": 0, "detail": "miss"}
	var cards: Array = [player_cards[0], player_cards[1], dealer_cards[0]]
	var flush := _same_suit(cards)
	var trips := _same_rank(cards)
	var straight := _three_card_straight(cards)
	if trips and flush:
		return {"payout": 100, "detail": "suited trips"}
	if straight and flush:
		return {"payout": 40, "detail": "straight flush"}
	if trips:
		return {"payout": 30, "detail": "three of a kind"}
	if straight:
		return {"payout": 10, "detail": "straight"}
	if flush:
		return {"payout": 5, "detail": "flush"}
	return {"payout": 0, "detail": "miss"}


func _lucky_ladies_payout(player_cards: Array, dealer_cards: Array) -> Dictionary:
	if player_cards.size() < 2 or _card_blackjack_value(player_cards[0]) + _card_blackjack_value(player_cards[1]) != 20:
		return {"payout": 0, "detail": "miss"}
	var both_queens := _card_rank_value(player_cards[0]) == 12 and _card_rank_value(player_cards[1]) == 12
	var suited := _card_suit_value(player_cards[0]) == _card_suit_value(player_cards[1])
	if both_queens and _card_suit_value(player_cards[0]) == 1 and _card_suit_value(player_cards[1]) == 1 and _dealer_has_blackjack(dealer_cards):
		return {"payout": 200, "detail": "queen hearts with dealer blackjack"}
	if both_queens and suited:
		return {"payout": 125, "detail": "suited queens"}
	if suited:
		return {"payout": 10, "detail": "suited twenty"}
	return {"payout": 4, "detail": "twenty"}


func _royal_match_payout(player_cards: Array) -> Dictionary:
	if player_cards.size() < 2 or _card_suit_value(player_cards[0]) != _card_suit_value(player_cards[1]):
		return {"payout": 0, "detail": "miss"}
	var ranks: Array = [_card_rank_value(player_cards[0]), _card_rank_value(player_cards[1])]
	if ranks.has(13) and ranks.has(12):
		return {"payout": 25, "detail": "royal match"}
	return {"payout": 3, "detail": "suited match"}


func _insurance_payout(dealer_cards: Array) -> Dictionary:
	if dealer_cards.is_empty() or _card_rank_value(dealer_cards[0]) != RANK_ACE:
		return {"payout": 0, "detail": "dealer upcard not ace"}
	return {"payout": 2 if _dealer_has_blackjack(dealer_cards) else 0, "detail": "dealer blackjack" if _dealer_has_blackjack(dealer_cards) else "dealer safe"}


func _buster_payout(dealer_cards: Array) -> Dictionary:
	if _hand_total(dealer_cards) <= 21:
		return {"payout": 0, "detail": "dealer did not bust"}
	var count := dealer_cards.size()
	if count >= 7:
		return {"payout": 100, "detail": "seven-card dealer bust"}
	if count == 6:
		return {"payout": 25, "detail": "six-card dealer bust"}
	if count == 5:
		return {"payout": 8, "detail": "five-card dealer bust"}
	return {"payout": 2, "detail": "dealer bust"}


func _table_rules(table: Dictionary) -> Dictionary:
	var rules: Dictionary = table.get("rules", {}) if typeof(table.get("rules", {})) == TYPE_DICTIONARY else {}
	return {
		"dealer_hits_soft_17": bool(rules.get("dealer_hits_soft_17", false)),
		"double_after_split": bool(rules.get("double_after_split", false)) if int(rules.get("max_split_hands", 4)) == 1 else true,
		"split_aces_one_card": bool(rules.get("split_aces_one_card", false)),
		"max_split_hands": clampi(int(rules.get("max_split_hands", 4)), 2, 4),
		"late_surrender": bool(rules.get("late_surrender", true)),
		"blackjack_payout": BLACKJACK_PAYOUT_LABEL,
		"insurance_policy": "offered_on_dealer_ace",
	}


func _table_summary(table: Dictionary) -> String:
	var rules: Dictionary = _table_rules(table)
	return "%s blackjack, %s, count %s, %s, split to %d, dealer %s soft 17%s, insurance on ace." % [
		BLACKJACK_PAYOUT_LABEL,
		str(table.get("shoe_label", CardShoeScript.shoe_label(int(table.get("deck_count", 6))))),
		str(table.get("count_efficiency", CardShoeScript.count_efficiency_label(int(table.get("deck_count", 6))))),
		"DAS" if bool(rules.get("double_after_split", true)) else "no DAS",
		int(rules.get("max_split_hands", 4)),
		"hits" if bool(rules.get("dealer_hits_soft_17", false)) else "stands on",
		", surrender" if bool(rules.get("late_surrender", true)) else "",
	]


func _table_rules_text(surface_state: Dictionary) -> String:
	var rules: Dictionary = surface_state.get("rules", {}) if typeof(surface_state.get("rules", {})) == TYPE_DICTIONARY else {}
	return _table_rules_text_from_values(
		rules,
		int(surface_state.get("total_wager_cost", 0)),
		str(surface_state.get("shoe_label", "shoe")),
		int(surface_state.get("shoe_remaining", 0)),
		_blackjack_surface_currency(surface_state)
	)


func _table_rules_text_from_values(rules: Dictionary, total_wager_cost: int, shoe_label: String, shoe_remaining: int, currency: String) -> String:
	return "%s %s %s split%d%s Ins / Risk %s / %s %d" % [
		str(rules.get("blackjack_payout", BLACKJACK_PAYOUT_LABEL)),
		"H17" if bool(rules.get("dealer_hits_soft_17", false)) else "S17",
		"DAS" if bool(rules.get("double_after_split", true)) else "noDAS",
		int(rules.get("max_split_hands", 4)),
		" / LS" if bool(rules.get("late_surrender", true)) else "",
		PlayerTextScript.format_currency_amount(currency, total_wager_cost),
		shoe_label,
		shoe_remaining,
	]


func _session_time_msec(session: Dictionary) -> int:
	if session.has("surface_time_msec"):
		return maxi(0, int(session.get("surface_time_msec", 0)))
	return Time.get_ticks_msec()


func _dealer_lookaway_active(session: Dictionary) -> bool:
	var started := int(session.get("dealer_lookaway_started_msec", 0))
	var duration := int(session.get("dealer_lookaway_duration_msec", 0))
	if started <= 0 or duration <= 0:
		return false
	var now := _session_time_msec(session)
	return now >= started and now <= started + duration


func _dealer_peek_window_open(table: Dictionary, session: Dictionary, run_state: RunState) -> bool:
	return bool(_dealer_focus_state(table, session, run_state).get("peek_window_open", false))


func _dealer_focus_state(table: Dictionary, session: Dictionary, run_state: RunState, patron_snitch_risk: int = -1) -> Dictionary:
	var profile: Dictionary = _copy_dict(table.get("dealer_profile", {}))
	var base_attention: int = int(profile.get("attention_base", int(table.get("dealer_catch_base", 10)) + 12))
	var heat: int = run_state.suspicion_level() if run_state != null else 0
	var challenge: Dictionary = _copy_dict(session.get("count_challenge", {}))
	var count_pressure := 0 if challenge.is_empty() or bool(session.get("count_answered", false)) else int(float(int(challenge.get("dealer_attention_risk", 0))) / 4.0)
	var strategy_pressure := clampi(int(table.get("strategy_watch_pressure", 0)) + int(session.get("strategy_attention_boost", 0)), 0, STRATEGY_DEVIATION_MAX_WATCH)
	var peek_window_percent := 100
	var peek_window_effect := _item_effect_total("blackjack_peek_window_percent", run_state)
	if peek_window_effect > 0:
		peek_window_percent = clampi(peek_window_effect, 10, 100)
	var snitch_risk := patron_snitch_risk if patron_snitch_risk >= 0 else _patron_snitch_risk(table, session)
	return _sample_dealer_focus(profile, session, _session_time_msec(session), base_attention, heat, count_pressure, strategy_pressure, peek_window_percent, snitch_risk)


# The live indicator and the decision to expose the down card must agree.
func _sample_dealer_focus(profile: Dictionary, session: Dictionary, now: int, base_attention: int, heat: int, count_pressure: int, strategy_pressure: int, peek_window_percent: int, snitch_risk: int) -> Dictionary:
	var started := int(session.get("dealer_lookaway_started_msec", 0))
	var duration := int(session.get("dealer_lookaway_duration_msec", 0))
	var active := started > 0 and duration > 0 and now >= started and now <= started + duration
	var remaining := maxi(0, started + duration - now) if active else 0
	var cycle_msec := maxi(900, int(320000 / maxi(45, int(profile.get("gaze_speed", 95)))))
	var phase := float((now + int(profile.get("blink_offset", 0))) % cycle_msec) / float(cycle_msec)
	var sweep := sin(phase * PI * 2.0)
	var scan_attention := int((0.5 + 0.5 * sweep) * 18.0)
	var attention := clampi(base_attention + int(float(heat) * 0.35) + scan_attention + count_pressure + strategy_pressure + int(session.get("dealer_distraction_noise", 0)), 0, 100)
	if active:
		attention = clampi(attention - 44 - int(session.get("dealer_distraction_cover", 0)), 0, 100)
	var blink := phase > 0.94 and phase < 0.985
	var peek_danger := clampi(attention + (0 if active else int(abs(sweep) * 16.0)) + int(snitch_risk / 4.0), 0, 100)
	var beam := DealerSight.project(phase, attention, peek_danger, peek_window_percent, session, now)
	var peek_window_open := not DealerSight.covers(beam, DealerSight.hole(beam))
	var watching_player := DealerSight.covers(beam, Rect2(416, 233, 72, 50))
	var toward_shoe := float(beam.left) + float(beam.right) > 0.0
	var glance := "checking shoe" if toward_shoe else "checking tray"
	var gaze_phase := glance if peek_window_open else "watching you" if watching_player else "guarding card"
	var body_language := "shoulder turned" if active and peek_window_open else glance if peek_window_open else "eyes on your chips" if watching_player else "tracks the felt"
	return {
		"lookaway_active": active,
		"lookaway_remaining_msec": remaining,
		"attention_meter": attention,
		"status": "looking away" if peek_window_open else "locked on" if attention >= 70 else "watching",
		"tell": str(profile.get("tell", "watches hands more than faces")),
		"distraction_id": str(session.get("dealer_distraction_id", "")),
		"gaze_phase": gaze_phase,
		"body_language": body_language,
		"spotlight": beam,
		"snitch_pressure": snitch_risk,
		"read_window": peek_window_open,
		"watching_player": watching_player,
		"peek_window_open": peek_window_open,
		"scan_phase": phase,
		"count_pressure": count_pressure,
		"strategy_pressure": strategy_pressure,
		"peek_danger": peek_danger,
		"peek_window_percent": peek_window_percent,
		"eye_offset": clampf(float(beam.left) + float(beam.right), -2.0, 2.0),
		"blink": blink,
	}


func _ambient_table_event(table: Dictionary, session: Dictionary) -> Dictionary:
	if not _has_dealt_hand(session):
		return {}
	var now := _session_time_msec(session)
	return _ambient_table_event_at(table, now)


func _ambient_table_event_at(table: Dictionary, now: int) -> Dictionary:
	var cycle_msec := 4200
	var phase := float(now % cycle_msec) / float(cycle_msec)
	if phase > 0.42:
		return {}
	var catalog: Array = [
		{"label": "chip shuffle", "detail": "seat stack clicks", "accent": "yellow"},
		{"label": "pit glance", "detail": "security looks over", "accent": "pink"},
		{"label": "shoe tap", "detail": "dealer checks tray", "accent": "teal"},
		{"label": "patron tell", "detail": "someone leans in", "accent": "orange"},
		{"label": "felt chatter", "detail": "table noise rises", "accent": "cyan"},
	]
	var table_key: String = "%s:%d:%d" % [str(table.get("table_name", "blackjack")), int(table.get("hands_played", 0)), int(now / cycle_msec)]
	var event_seed: int = abs(JsonCoerceScript._stable_hash(table_key))
	var index: int = event_seed % catalog.size()
	var event: Dictionary = (catalog[index] as Dictionary).duplicate(true)
	event["phase"] = phase
	event["intensity"] = sin(clampf(phase / 0.42, 0.0, 1.0) * PI)
	return event


func _active_distraction_cover(session: Dictionary) -> int:
	if not _dealer_lookaway_active(session):
		return 0
	return maxi(0, int(session.get("dealer_distraction_cover", 0)))


func _patron_cover_active(session: Dictionary, patron_id: String) -> bool:
	var cover: Dictionary = _copy_dict(session.get("patron_cover", {}))
	var entry: Dictionary = _copy_dict(cover.get(patron_id, {}))
	return _cover_active_at(entry, _session_time_msec(session))


func _cover_active_at(entry: Dictionary, now: int) -> bool:
	var started := int(entry.get("started_msec", 0))
	var duration := int(entry.get("duration_msec", 0))
	return started > 0 and duration > 0 and now <= started + duration


func _uncovered_patron_risk(patron: Dictionary, distraction: int) -> int:
	var rapport_adjust := int((50 - clampi(int(patron.get("rapport", 50)), 0, 100)) / 5)
	return maxi(0, int(patron.get("snitch_risk", 0)) + rapport_adjust - distraction)


func _patron_cover_amount(session: Dictionary, patron_id: String) -> int:
	if not _patron_cover_active(session, patron_id):
		return 0
	var cover: Dictionary = _copy_dict(session.get("patron_cover", {}))
	var entry: Dictionary = _copy_dict(cover.get(patron_id, {}))
	return maxi(0, int(entry.get("cover", 0)))


func _patrons_for_surface(table: Dictionary, session: Dictionary) -> Array:
	var patrons: Array = []
	var distraction_cover: int = _active_distraction_cover(session)
	var now := _session_time_msec(session)
	var patron_hands: Array = _hand_array(session.get("patron_hands", []))
	var source_patrons: Array = _dictionary_array(table.get("patrons", []))
	for patron_index in range(source_patrons.size()):
		var patron_value: Variant = source_patrons[patron_index]
		var patron: Dictionary = patron_value
		var patron_id := str(patron.get("id", ""))
		var covered := _patron_cover_active(session, patron_id)
		var risk := _uncovered_patron_risk(patron, distraction_cover + _patron_cover_amount(session, patron_id))
		var phase := float((now + int(patron.get("animation_offset", 0))) % 2200) / 2200.0
		var watching := bool(patron.get("watching", true)) and risk > 0 and not covered
		var threshold := int(patron.get("snitch_threshold", 30))
		var tell_active := watching and (risk >= threshold or (phase > 0.58 and phase < 0.82))
		var lean := (float(risk) / 60.0) * 5.0
		if covered:
			lean = -4.0
		var behavior := "covered" if covered else "snitch tell" if tell_active else "watching" if watching else str(patron.get("mood", "quiet"))
		patron["covered"] = covered
		patron["watching_player"] = watching
		patron["active_snitch_risk"] = risk
		patron["behavior_phase"] = phase
		patron["tell_active"] = tell_active
		patron["lean"] = lean
		patron["behavior"] = behavior
		patron["visible_bet"] = _blackjack_patron_wager(patron, table)
		var hand: Dictionary = _patron_hand_for_id(patron_hands, patron_id, patron_index)
		if not hand.is_empty():
			patron["cards"] = _card_array(hand.get("cards", []))
			patron["hand_total"] = _hand_total(_card_array(hand.get("cards", [])))
			patron["hand_status"] = str(hand.get("terminal_reason", ""))
			patron["hand_action"] = str(hand.get("last_action", ""))
			patron["hand_action_label"] = str(hand.get("last_action_label", ""))
			patron["hand_action_reason"] = str(hand.get("last_decision_reason", ""))
			patron["hand_peek_informed"] = bool(hand.get("peek_informed", false))
		patrons.append(patron)
	return patrons


func _patron_hand_for_id(patron_hands: Array, patron_id: String, fallback_index: int) -> Dictionary:
	for hand_value in patron_hands:
		if typeof(hand_value) != TYPE_DICTIONARY:
			continue
		var hand: Dictionary = hand_value
		if str(hand.get("patron_id", "")) == patron_id:
			return hand.duplicate(true)
	if fallback_index >= 0 and fallback_index < patron_hands.size() and typeof(patron_hands[fallback_index]) == TYPE_DICTIONARY:
		return (patron_hands[fallback_index] as Dictionary).duplicate(true)
	return {}


func _patron_snitch_risk_from_patrons(patrons: Array) -> int:
	var total := 0
	for patron_value in patrons:
		if typeof(patron_value) != TYPE_DICTIONARY:
			continue
		var patron: Dictionary = patron_value
		if bool(patron.get("watching_player", false)):
			total += int(patron.get("active_snitch_risk", 0))
	return total


func _patron_snitch_risk(table: Dictionary, session: Dictionary) -> int:
	var patrons := _draw_array_view(table.get("patrons", []))
	var cover := _draw_dict_view(session.get("patron_cover", {}))
	var distraction := _active_distraction_cover(session)
	return _watching_patron_risk(patrons, cover, _session_time_msec(session), distraction)


# The beam and the verdict need the same pressure at each sample. Covered
# patrons contribute nothing, regardless of the risk shown on their card.
func _watching_patron_risk(patrons: Array, cover: Dictionary, now: int, distraction: int) -> int:
	var total := 0
	for patron in patrons:
		if patron is not Dictionary or not bool(patron.get("watching", true)):
			continue
		var entry := _draw_dict_view(cover.get(str(patron.get("id", "")), {}))
		if not _cover_active_at(entry, now):
			total += _uncovered_patron_risk(patron, distraction)
	return total


func _chip_stack_for_stake(stake: int, chip_values: Array) -> Array:
	var sorted_values: Array = chip_values.duplicate()
	sorted_values.sort()
	sorted_values.reverse()
	var remaining := maxi(0, stake)
	var stack: Array = []
	for value in sorted_values:
		var chip_value := maxi(1, int(value))
		var count := int(floor(float(remaining) / float(chip_value)))
		if count <= 0:
			continue
		stack.append({"value": chip_value, "count": count})
		remaining -= count * chip_value
	return stack


func _surface_state_labels(table: Dictionary, session: Dictionary) -> Array:
	return [
		{"label": "Shoe", "value": "%s %d" % [str(table.get("shoe_label", CardShoeScript.shoe_label(int(table.get("deck_count", 6))))), _shoe_remaining(table)]},
		{"label": "Count", "value": "%+d" % _recorded_count_for_surface(table, session)},
		{"label": "Side bets", "value": str((_string_array(session.get("blackjack_side_bets", []))).size())},
	]


func _count_hint(run_state: RunState, table: Dictionary, session: Dictionary) -> String:
	var recorded := _recorded_count_for_surface(table, session)
	var spotter_line := ""
	if run_state != null and run_state.crew_play_active("spotter"):
		spotter_line = " Switch signals confidence within one."
	if bool(session.get("count_correct", false)):
		return ("Recorded count %+d." % recorded) + spotter_line
	if bool(session.get("count_answered", false)):
		return ("Recorded dirty count %+d; true shoe may disagree." % recorded) + spotter_line
	if not _copy_dict(session.get("count_challenge", {})).is_empty():
		return ("Live hand delta %+d; shoe count %+d." % [int(session.get("count_delta", 0)), recorded]) + spotter_line
	if run_state != null and run_state.suspicion_level() >= 65:
		return "The dealer is tracking your eyes."
	if recorded >= 4:
		return "High recorded count. Big cards remain."
	if recorded <= -4:
		return "Low recorded count. Shoe runs small."
	return "Count is neutral unless you can track it."


func _draw_crew_play_status(surface, state: Dictionary) -> void:
	var statuses := _draw_array_view(state.get("crew_play_status", []))
	if statuses.is_empty():
		return
	var labels: Array = []
	for status in statuses:
		labels.append("%s · %d" % [str(status.get("display_name", "PLAY")).to_upper(), int(status.get("remaining_boundaries", 0))])
	if state.get("boss_duel_active", false):
		surface.surface_label_centered("  ".join(labels), Rect2(9, 315, 178, 23), 10, Salon.MINT)
		return
	var rect := Rect2(12, 292, 205, 18)
	surface.draw_rect(rect, Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.16))
	surface.draw_rect(rect, C_CYAN, false, 1)
	surface.surface_label_centered("  ".join(labels), rect.grow(-2), 8, C_CYAN)


func _recorded_count_for_surface(table: Dictionary, session: Dictionary) -> int:
	return int(table.get("recorded_running_count", 0)) + int(session.get("count_delta", 0))


func _true_count_for_surface(table: Dictionary, session: Dictionary) -> int:
	var challenge: Dictionary = _copy_dict(session.get("count_challenge", {}))
	var live_delta := int(challenge.get("target_delta", 0)) if not challenge.is_empty() else 0
	return int(table.get("running_count", 0)) + live_delta


func _blackjack_result_message(hand_results: Array, side_results: Array, main_delta: int, side_delta: int, cheat: Dictionary, item_adjustment: Dictionary, security_message: String, currency: String) -> String:
	var hand_details: Array = []
	var dealer_total := 0
	for hand_value in hand_results:
		var hand: Dictionary = hand_value
		dealer_total = int(hand.get("dealer_total", dealer_total))
		hand_details.append(_blackjack_hand_result_detail(hand, hand_details.size(), currency))
	var side_details: Array = []
	for side_value in side_results:
		var side: Dictionary = side_value
		side_details.append(_blackjack_side_result_detail(side))
	var message := "No player wager. Main %+d" % main_delta
	if not hand_details.is_empty():
		message = "Dealer %d. %s. Main %+d" % [dealer_total, "; ".join(hand_details), main_delta]
	if side_delta != 0:
		message += ". Side %+d" % side_delta
	if not side_details.is_empty():
		message += " (%s)" % "; ".join(side_details).left(96)
	if bool(cheat.get("strategy_confronted", false)):
		message += ". Dealer challenges the off-book line."
	elif bool(cheat.get("caught", false)) and int(cheat.get("ordinary_strategy_count", 0)) > 0 and not bool(cheat.get("used_peek", false)) and not bool(cheat.get("used_count", false)) and not bool(cheat.get("advantage_play", false)):
		message += ". Your play draws scrutiny; heat rises."
	elif bool(cheat.get("caught", false)):
		message += ". Caught cheating; heat spikes."
	elif int(cheat.get("suspicion_delta", 0)) > 0:
		message += ". Risky play adds heat."
	var gear := str(item_adjustment.get("summary", ""))
	if not gear.is_empty():
		message += " %s" % gear
	if not security_message.is_empty():
		message += " %s" % security_message
	return message


func _blackjack_hand_result_detail(hand: Dictionary, hand_index: int, currency: String) -> String:
	var outcome := str(hand.get("outcome", "push"))
	var player_total := int(hand.get("player_total", 0))
	var dealer_total := int(hand.get("dealer_total", 0))
	var wager := maxi(1, int(hand.get("wager", 1)))
	var delta := int(hand.get("bankroll_delta", 0))
	var prefix := "H%d" % (hand_index + 1)
	match outcome:
		"blackjack":
			return "%s blackjack pays %s on %s (%+d)" % [prefix, BLACKJACK_PAYOUT_LABEL, PlayerTextScript.format_currency_amount(currency, wager), delta]
		"dealer_blackjack":
			return "%s dealer blackjack beats %d (%+d)" % [prefix, player_total, delta]
		"bust":
			return "%s busts at %d (%+d)" % [prefix, player_total, delta]
		"dealer_bust":
			return "%s dealer bust pays %d (%+d)" % [prefix, player_total, delta]
		"win":
			return "%s %d beats %d (%+d)" % [prefix, player_total, dealer_total, delta]
		"lose":
			return "%s %d loses to %d (%+d)" % [prefix, player_total, dealer_total, delta]
		"surrender":
			return "%s late surrender returns half of %s (%+d)" % [prefix, PlayerTextScript.format_currency_amount(currency, wager), delta]
		_:
			return "%s push %d-%d (%+d)" % [prefix, player_total, dealer_total, delta]


func _blackjack_side_result_detail(side: Dictionary) -> String:
	var label := str(side.get("label", side.get("id", "Side bet")))
	var detail := str(side.get("detail", "settled"))
	var delta := int(side.get("bankroll_delta", 0))
	return "%s %s %+d" % [label, detail, delta]


func _blackjack_last_result_payload(options: FunctionOptions.BlackjackResultOptions) -> Dictionary:
	var message := str(options.values.get("message", ""))
	var hand_results: Array = options.values.get("hand_results", [])
	var side_results: Array = options.values.get("side_results", [])
	var main_delta := int(options.values.get("main_delta", 0))
	var side_delta := int(options.values.get("side_delta", 0))
	var bankroll_delta := int(options.values.get("bankroll_delta", 0))
	var suspicion_delta := int(options.values.get("suspicion_delta", 0))
	var dealer_cards: Array = options.values.get("dealer_cards", [])
	var player_hands: Array = options.values.get("player_hands", [])
	var patron_hands: Array = options.values.get("patron_hands", [])
	var patron_action_events: Array = options.values.get("patron_action_events", [])
	var cheat: Dictionary = options.values.get("cheat", {})
	var result_msec := int(options.values.get("result_msec", 0))
	var round_net_delta_value: Variant = options.values.get("round_net_delta_value", null)
	var resolved_at := maxi(0, result_msec)
	var round_net_delta := main_delta + side_delta if round_net_delta_value == null else int(round_net_delta_value)
	var headline := "PUSH"
	if round_net_delta > 0:
		headline = "PLAYER PAID"
	elif round_net_delta < 0:
		headline = "HOUSE TAKES"
	if bool(cheat.get("caught", false)):
		headline = "HEAT SPIKE"
	var outcome_labels: Array = []
	for hand_value in hand_results:
		if typeof(hand_value) == TYPE_DICTIONARY:
			outcome_labels.append(str((hand_value as Dictionary).get("outcome", "push")).replace("_", " "))
	var side_wins: Array = []
	for side_value in side_results:
		if typeof(side_value) == TYPE_DICTIONARY and bool((side_value as Dictionary).get("won", false)):
			side_wins.append(str((side_value as Dictionary).get("label", "")))
	return {
		"summary": message,
		"headline": headline,
		"main_delta": main_delta,
		"side_delta": side_delta,
		"bankroll_delta": bankroll_delta,
		"round_net_delta": round_net_delta,
		"suspicion_delta": suspicion_delta,
		"dealer_total": int(_hand_total_info(dealer_cards).get("total", 0)),
		"dealer_cards": _card_array(dealer_cards),
		"player_hands": _hand_array(player_hands),
		"patron_hands": _hand_array(patron_hands),
		"patron_action_events": _patron_action_event_array(patron_action_events),
		"hand_results": _dictionary_array(hand_results),
		"side_bet_results": _dictionary_array(side_results),
		"outcomes": outcome_labels,
		"side_wins": side_wins,
		"caught": bool(cheat.get("caught", false)),
		"catch_chance": int(cheat.get("catch_chance", 0)),
		"strategy_confronted": bool(cheat.get("strategy_confronted", false)),
		"strategy_deviation_events": _dictionary_array(cheat.get("strategy_deviation_events", [])),
		"resolved_at_msec": resolved_at,
		"timestamp_msec": resolved_at,
		"payout_animation_id": "%s:payout:%d:%d" % [get_id(), resolved_at, round_net_delta],
	}


func _cards_used_for_counting(hands: Array, dealer_cards: Array, patron_hands: Array = []) -> Array:
	var used: Array = []
	for hand_value in hands:
		var hand: Dictionary = hand_value
		for card in _card_array(hand.get("cards", [])):
			used.append(card)
	for patron_hand_value in patron_hands:
		var patron_hand: Dictionary = patron_hand_value
		for card in _card_array(patron_hand.get("cards", [])):
			used.append(card)
	for card in dealer_cards:
		if typeof(card) == TYPE_DICTIONARY:
			used.append((card as Dictionary).duplicate(true))
	return used


func _count_cards_delta(cards: Array) -> int:
	var delta := 0
	for card_value in cards:
		if typeof(card_value) != TYPE_DICTIONARY:
			continue
		var rank: int = _card_rank_value(card_value)
		if rank >= 2 and rank <= 6:
			delta += 1
		elif rank == 10 or rank == 11 or rank == 12 or rank == 13 or rank == RANK_ACE:
			delta -= 1
	return delta


func _hand_total(cards: Array) -> int:
	return int(_hand_total_info(cards).get("total", 0))


func _hand_total_info(cards: Array) -> Dictionary:
	var total := 0
	var aces := 0
	for card_value in cards:
		if typeof(card_value) != TYPE_DICTIONARY:
			continue
		var rank: int = _card_rank_value(card_value)
		if rank == RANK_ACE:
			total += 11
			aces += 1
		else:
			total += mini(rank, 10)
	var soft := aces > 0
	while total > 21 and aces > 0:
		total -= 10
		aces -= 1
	soft = aces > 0
	return {"total": total, "soft": soft}


func _is_bust(cards: Array) -> bool:
	return _hand_total(cards) > 21


func _is_natural_blackjack(hand: Dictionary) -> bool:
	var cards := _card_array(hand.get("cards", []))
	if cards.size() != 2 or _hand_total(cards) != 21:
		return false
	var split_ace := bool(hand.get("split", false)) and _card_rank_value(cards[0]) == RANK_ACE \
		and not bool(hand.get("doubled", false)) and not bool(hand.get("surrendered", false))
	return bool(hand.get("blackjack_eligible", false)) or split_ace


func _dealer_has_blackjack(dealer_cards: Array) -> bool:
	return dealer_cards.size() == 2 and _hand_total(dealer_cards) == 21


func _dealer_view(dealer_cards: Array, reveal_hole: bool) -> Array:
	var dealer_view: Array = []
	for i in range(dealer_cards.size()):
		var card: Dictionary = (dealer_cards[i] as Dictionary).duplicate(true)
		if i == 1 and not reveal_hole:
			card["hidden"] = true
		dealer_view.append(card)
	return dealer_view


func _same_suit(cards: Array) -> bool:
	if cards.is_empty():
		return false
	var suit: int = _card_suit_value(cards[0])
	for card in cards:
		if _card_suit_value(card) != suit:
			return false
	return true


func _same_rank(cards: Array) -> bool:
	if cards.is_empty():
		return false
	var rank: int = _card_rank_value(cards[0])
	for card in cards:
		if _card_rank_value(card) != rank:
			return false
	return true


func _three_card_straight(cards: Array) -> bool:
	var ranks: Array = []
	for card in cards:
		var rank: int = _card_rank_value(card)
		ranks.append(1 if rank == RANK_ACE else rank)
		if rank == RANK_ACE:
			ranks.append(14)
	ranks.sort()
	for i in range(ranks.size() - 2):
		var a: int = int(ranks[i])
		var b: int = int(ranks[i + 1])
		var c: int = int(ranks[i + 2])
		if a + 1 == b and b + 1 == c:
			return true
	return false


func _card_rank_value(card_value: Variant) -> int:
	if typeof(card_value) != TYPE_DICTIONARY:
		return 2
	return int((card_value as Dictionary).get("rank", 2))


func _card_suit_value(card_value: Variant) -> int:
	if typeof(card_value) != TYPE_DICTIONARY:
		return 0
	return int((card_value as Dictionary).get("suit", 0))


func _card_blackjack_value(card_value: Variant) -> int:
	var rank: int = _card_rank_value(card_value)
	return 11 if rank == RANK_ACE else mini(rank, 10)


func _card_split_value(card_value: Variant) -> int:
	var rank: int = _card_rank_value(card_value)
	return RANK_ACE if rank == RANK_ACE else mini(rank, 10)


func _shoe_remaining(table: Dictionary) -> int:
	return CardShoeScript.remaining_count(table.get("shoe", []))


func _side_bet_labels(side_bets: Array) -> Array:
	var labels: Array = []
	for value in side_bets:
		if typeof(value) == TYPE_DICTIONARY:
			labels.append(str((value as Dictionary).get("label", (value as Dictionary).get("id", ""))))
	return labels


func _item_effect_total(key: String, run_state: RunState) -> int:
	if library == null or run_state == null:
		return 0
	var total := 0
	for inventory_entry in run_state.inventory:
		var item_id := _inventory_item_id(inventory_entry)
		if item_id.is_empty():
			continue
		var item := library.item(item_id)
		if item.is_empty():
			continue
		var effect: Dictionary = item.get("effect", {}) if typeof(item.get("effect", {})) == TYPE_DICTIONARY else {}
		total += int(effect.get(key, 0))
		var families: Dictionary = effect.get("families", {}) if typeof(effect.get("families", {})) == TYPE_DICTIONARY else {}
		var family_effect: Dictionary = families.get(get_family(), {}) if typeof(families.get(get_family(), {})) == TYPE_DICTIONARY else {}
		total += int(family_effect.get(key, 0))
	return total


func _failed_peek(action_id: String, cheat: Dictionary) -> bool:
	return action_id in ["peek_hole_card", "play_basic"] and bool(cheat.get("used_peek", false)) and bool(cheat.get("caught", false))


func _collectible_peek_heat_absorption(base_heat: int, run_state: RunState) -> int:
	if run_state == null or base_heat <= 0:
		return 0
	return mini(base_heat, maxi(0, run_state.item_effect_total(FAILED_PEEK_HEAT_ABSORB, get_family())))


func _hand_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry in value:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var hand: Dictionary = (entry as Dictionary).duplicate(true)
		hand["cards"] = _card_array(hand.get("cards", []))
		hand["wager_multiplier"] = maxi(1, int(hand.get("wager_multiplier", 1)))
		hand["stood"] = bool(hand.get("stood", false))
		hand["doubled"] = bool(hand.get("doubled", false))
		hand["split"] = bool(hand.get("split", false))
		hand["surrendered"] = bool(hand.get("surrendered", false))
		hand["blackjack_eligible"] = bool(hand.get("blackjack_eligible", not bool(hand.get("split", false))))
		hand["terminal_reason"] = str(hand.get("terminal_reason", ""))
		result.append(hand)
	return result


func _card_array(value: Variant) -> Array:
	return _dictionary_array(value)


# Keep draw access read-only.
static func _draw_dict_view(value: Variant) -> Dictionary:
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


static func _draw_array_view(value: Variant) -> Array:
	return value as Array if typeof(value) == TYPE_ARRAY else []


func round_net_feedback_delta(result: Dictionary) -> Variant:
	if str(result.get("game_id", result.get("source_id", ""))) != "blackjack" \
			or bool(result.get("applied_currency_unknown", false)) \
			or not GameModule.applied_currency_settlement(result).is_empty():
		return null
	for key in ["outcome_bankroll_delta", "round_net_delta", "blackjack_round_net_delta"]:
		if result.has(key):
			var value: Variant = result[key]
			return int(value) if _feedback_value_is_integer(value) else null
	return null


func round_net_feedback_lead(result: Dictionary) -> String:
	var net: Variant = round_net_feedback_delta(result)
	if net == null:
		return ""
	var currency := str(result.get("currency", ""))
	if currency == "chips":
		return "Blackjack net: %+d chips." % int(net)
	if currency == "cash":
		return "Blackjack net: $%+d." % int(net)
	return ""


func story_is_unwagered_observation(entry: Dictionary) -> bool:
	if str(entry.get("type", "")) != "game_action" or str(entry.get("game_id", "")) != "blackjack" or not bool(entry.get("sat_out", false)):
		return false
	if bool(entry.get("ended", false)) or bool(entry.get("dealer_caught_cheat", false)) \
			or not str(entry.get("security_message", "")).is_empty() or entry.has("applied_currency_settlement"):
		return false
	for key in ["bankroll_delta", "currency_delta", "chips_delta", "cash_delta", "round_net_delta", "outcome_bankroll_delta", "blackjack_round_net_delta", "suspicion_delta", "stake", "wager_debited", "total_wager", "settlement_return_delta", "main_delta", "side_delta", "nominal_bankroll_delta"]:
		if entry.has(key) and (not _feedback_value_is_integer(entry[key]) or int(entry[key]) != 0):
			return false
	var settlement := JsonCoerceScript._copy_dict(entry.get("settlement", {}))
	if settlement.has("delta") and (not _feedback_value_is_integer(settlement.delta) or int(settlement.delta) != 0):
		return false
	return true


func story_is_unmeasured_penalty(entry: Dictionary) -> bool:
	var room := str(entry.get("environment_archetype_id", entry.get("environment_id", "")))
	return str(entry.get("game_id", "")) == "blackjack" and int(entry.get("bankroll_delta", 0)) <= 0 \
			and bool(entry.get("dealer_caught_cheat", false)) \
			and (room == "grand_casino" or room.begins_with("grand_casino_"))


func _feedback_value_is_integer(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and float(value) == float(int(value))


func restored_surface_stake(ui_state: Dictionary) -> int:
	return int(ui_state.get("selected_stake", 0))


func uses_round_net_feedback() -> bool:
	return true


func story_feedback_keys() -> Array:
	return ["round_net_delta", "outcome_bankroll_delta", "blackjack_round_net_delta"]


func unmeasured_penalty_message(entry: Dictionary, nominal: int) -> String:
	var label := "Caught peeking" if str(entry.get("action_id", "")) == "peek_hole_card" else "Blackjack penalty"
	return "%s. Recorded penalty: %d chips. The actual applied loss was not recorded in this older save." % [label, absi(nominal)]


func settled_round_message() -> String:
	return "Blackjack hand settled."


func terminal_checkpoint_uses_web_phases(environment: Dictionary) -> bool:
	var flags := JsonCoerceScript._copy_dict(environment.get("local_narrative_flags", {}))
	return str(flags.get("blackjack_boss_variant", "")) == "rourke_duel"


func _cached_chip_rim_geometry(center: Vector2, radius: float) -> PackedVector2Array:
	var key := Vector3(center.x, center.y, radius)
	if chip_rim_geometry_cache.has(key):
		return chip_rim_geometry_cache[key]
	var points := PackedVector2Array()
	for index in range(12):
		var angle := (float(index) / 12.0) * PI * 2.0
		var direction := Vector2(cos(angle), sin(angle))
		points.append(center + direction * radius * 0.70)
		points.append(center + direction * radius * 0.98)
	if chip_rim_geometry_cache.size() >= CHIP_RIM_GEOMETRY_CACHE_LIMIT:
		chip_rim_geometry_cache.erase(chip_rim_geometry_cache.keys()[0])
	chip_rim_geometry_cache[key] = points
	return points
