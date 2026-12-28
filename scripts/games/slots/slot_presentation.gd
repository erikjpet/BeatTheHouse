class_name SlotPresentation
extends RefCounted


const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

const StateScript := preload("res://scripts/games/slots/slot_machine_state.gd")
const BonusRecoveryScript := preload("res://scripts/games/slots/slot_bonus_recovery.gd")
const CatalogScript := preload("res://scripts/games/slots/slot_catalog.gd")
const PinballFeatureScript := preload("res://scripts/games/slots/pinball/pinball_feature.gd")
const Token := preload("res://scripts/games/slots/slot_token.gd")
const Tray := preload("res://scripts/games/slots/slot_tray.gd")
const BUFFALO_GRAND_BASE_MULTIPLIER := 50
const BUFFALO_BONUS_MAX_ANIMATION_MSEC := 10000
const PINBALL_BONUS_ALERT_DURATION_MSEC := 2000
const PINBALL_BONUS_ALERT_VOLUME_DB := -21.0
const PINBALL_BONUS_ALERT_STINGER_VOLUME_DB := -8.5

var catalog


func _init() -> void:
	catalog = CatalogScript.new()


func surface_state(machine: Dictionary, run_state: RunState, definition: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	machine = BonusRecoveryScript.machine_view(machine, definition)
	if BonusRecoveryScript.recovery_required(machine, definition):
		return _bonus_recovery_surface_state(machine, ui_state)
	machine = _surface_machine_view(machine)
	var stored_active_bonus: Dictionary = machine.get("active_bonus", {}) if typeof(machine.get("active_bonus", {})) == TYPE_DICTIONARY else {}
	var surface_time_msec := maxi(0, int(ui_state.get("drunk_scaled_surface_time_msec", ui_state.get("surface_time_msec", 0))))
	var animation_id := str(machine.get("slot_animation_id", ""))
	var spin_elapsed_msec := _surface_spin_elapsed_msec(ui_state, animation_id, 0)
	var trigger_reveal_msec := _trigger_bonus_reveal_msec(machine)
	var trigger_reveal_pending := _trigger_bonus_reveal_pending(machine, stored_active_bonus, spin_elapsed_msec, trigger_reveal_msec)
	# The revealed pinball board owns the surface until completion.
	if str(stored_active_bonus.get("family", "")) == "pinball" and bool(stored_active_bonus.get("active", false)) and not bool(stored_active_bonus.get("complete", false)) and not trigger_reveal_pending:
		return _pinball_active_surface_state(machine, stored_active_bonus, run_state, surface_time_msec, ui_state)
	var selected_bet: Dictionary = StateScript.selected_bet(machine)
	var animation_duration := maxi(0, int(machine.get("slot_animation_duration_msec", 0)))
	var active_bonus: Dictionary = _display_active_bonus(machine, stored_active_bonus, surface_time_msec, trigger_reveal_pending, spin_elapsed_msec)
	active_bonus = _with_pinball_alert_metadata(active_bonus, machine)
	var spin_channel := GameModule.surface_animation_channel(
		"slot_spin",
		animation_id,
		maxi(animation_duration, trigger_reveal_msec),
		int(machine.get("slot_animation_started_msec", 0)),
		{
			"elapsed_offset_msec": maxi(0, int(machine.get("slot_animation_resume_offset_msec", 0))),
			"metadata": {"classification": str(machine.get("last_classification", "idle"))},
		}
	)
	var feature_active := _bonus_visible_on_surface(active_bonus)
	var feature_active_id := ""
	if feature_active:
		feature_active_id = "%s:%s:%d" % [str(active_bonus.get("family", "")), str(active_bonus.get("mode", "")), int(machine.get("spin_count", 0))]
		if bool(active_bonus.get("visual_replay", false)):
			feature_active_id = "%s:replay:%s" % [feature_active_id, animation_id]
	var feature_channel := GameModule.surface_animation_channel(
		"slot_feature",
		feature_active_id,
		_feature_channel_duration_msec(machine, active_bonus),
		0,
		{"metadata": {"mode": str(active_bonus.get("mode", ""))}}
	)
	var skin: Dictionary = catalog.skin_for_machine(machine, definition)
	var timeline: Array = _reel_timeline(machine)
	var landings := _token_landings(machine, timeline, active_bonus)
	var result_message := _surface_message(machine, active_bonus)
	if str(active_bonus.get("family", "")) == "pinball" and bool(active_bonus.get("active", false)):
		active_bonus["pinball_launch_meter"] = _pinball_launch_meter(active_bonus, surface_time_msec)
	var bet_options: Array = _bet_options(selected_bet)
	var trigger_bonus_armed := _bonus_visible_on_surface(stored_active_bonus)
	return _slot_surface_spec({
		"surface_renderer": "slot_machine",
		"surface_life": "reel_machine",
		"surface_cast": "machine",
		"surface_controls_native": true,
		"surface_fixed_price_actions": true,
		"surface_stake_controls_required": false,
		# Publish bounded idle presentation while mechanics keep running.
		"surface_animates_idle": true,
		"surface_realtime_state_refresh": true,
		"slot_bonus_recovery_required": false,
		"slot_bonus_recovery_message": "",
		"surface_embeds_outcomes": true,
		"surface_suppresses_game_result_burst": true,
		"surface_action_bindings": {
			"legal": {"action": "slot_spin", "index": 0},
		},
		"native_selected_surface_actions": _selected_actions(ui_state),
		"surface_animation_channels": [spin_channel, feature_channel],
		"surface_action_blocks": [
			{"actions": ["slot_bet"], "while_animation": "slot_spin"},
		],
		"surface_audio": GameModule.surface_audio_spec({
			"profile_id": "slot_machine:%s" % str(machine.get("machine_key", "")),
			"selection_seed": run_state.seed_value if run_state != null else 1,
			"action_cues": {
				"slot_spin": "machine_button",
				"slot_fast_stop": "machine_button",
				"slot_nudge": "machine_button",
				"slot_plug": "machine_button",
				"slot_auto_toggle": "machine_button",
				"slot_bonus_left": "machine_button",
				"slot_bonus_launch": "machine_button",
				"slot_bonus_right": "machine_button",
				"slot_bonus_power_down": "machine_button",
				"slot_bonus_power_up": "machine_button",
				"slot_bonus_both": "machine_button",
			},
			"state_sync": {
				"method": "reel_machine_state",
				"animation_channel": "slot_spin",
				"feature_animation_channel": "slot_feature",
			},
		}),
		"machine_key": str(machine.get("machine_key", "")),
		"slot_skin": skin,
		"slot_format_id": str(machine.get("format_id", "")),
		"slot_type_id": str(machine.get("type_id", "")),
		"slot_math_variant_id": str(machine.get("math_variant_id", "")),
		"slot_bonus_variant_id": str(machine.get("bonus_variant_id", "")),
		"slot_cabinet_variant_id": str(machine.get("cabinet_variant_id", "")),
		"slot_cabinet_identity": str(skin.get("cabinet_identity", "")),
		"slot_cabinet_title": str(skin.get("cabinet_title", "")),
		"slot_cabinet_signature": "%s:%s:%s:%s" % [
			str(skin.get("cabinet_identity", "")),
			str(skin.get("topper_style", "")),
			str(skin.get("material", "")),
			str(skin.get("motion_style", "")),
		],
		"slot_reel_count": int(machine.get("reel_count", 3)),
		"slot_row_count": int(machine.get("row_count", 1)),
		"slot_grid": JsonCoerceScript._copy_array(machine.get("last_grid", [])),
		"slot_previous_grid": JsonCoerceScript._copy_array(machine.get("last_previous_grid", [])),
		"slot_reel_stops": JsonCoerceScript._copy_array(machine.get("reel_stops", [])),
		# Borrow the shared surface array read-only.
		"slot_reel_strips": machine.get("reel_strips", []),
		"slot_reel_stop_times": _reel_stop_times(machine),
		"slot_reel_timeline": timeline,
		"slot_token_landings": landings,
		"slot_animation_plan": JsonCoerceScript._copy_dict(machine.get("slot_animation_plan", {})),
		"slot_animation_id": animation_id,
		"slot_animation_duration_msec": animation_duration,
		"slot_visual_time_msec": surface_time_msec,
		"slot_attract_phase": _attract_phase(surface_time_msec, skin),
		"slot_bonus_start_time": _bonus_start_time(machine),
		"slot_bonus_trigger_reveal_msec": trigger_reveal_msec,
		"slot_bonus_trigger_reveal_pending": trigger_reveal_pending,
		"slot_bonus_trigger_armed": trigger_bonus_armed,
		"slot_spin_elapsed_msec": spin_elapsed_msec,
		"slot_audio_cues": _audio_cues(machine, landings),
		"slot_feature_scene": _feature_scene(active_bonus),
		"slot_bonus_steps": _surface_bonus_steps(active_bonus),
		"slot_bonus_total": int(active_bonus.get("feature_total", active_bonus.get("pending_award", machine.get("last_bonus_total", 0)))),
		"slot_payout": int(machine.get("last_payout", 0)),
		"slot_stake_cost": int(machine.get("last_stake_cost", 0)),
		"slot_net": int(machine.get("last_net", 0)),
		"slot_classification": str(machine.get("last_classification", "idle")),
		"slot_outcome_id": str(machine.get("last_outcome_id", "")),
		"slot_previous_payout": int(machine.get("previous_result_payout", 0)),
		"slot_previous_net": int(machine.get("previous_result_net", 0)),
		"slot_previous_classification": str(machine.get("previous_result_classification", "idle")),
		"slot_previous_reason": str(machine.get("previous_result_reason", "")),
		"slot_previous_result_message": _previous_surface_message(machine),
		"spin_count": int(machine.get("spin_count", 0)),
		"slot_spin_count": int(machine.get("spin_count", 0)),
		"slot_win_cells": JsonCoerceScript._copy_array(machine.get("slot_win_cells", [])),
		"slot_win_symbol": str(machine.get("slot_win_symbol", "")),
		"slot_win_count": int(machine.get("slot_win_count", 0)),
		"slot_win_kind": str(machine.get("slot_win_kind", "none")),
		"slot_win_line_index": int(machine.get("slot_win_line_index", -1)),
		"slot_win_multiplier": int(machine.get("slot_win_multiplier", 1)),
		"slot_win_amount": int(machine.get("slot_win_amount", machine.get("last_payout", 0))),
		"slot_win_reason": str(machine.get("slot_win_reason", "")),
		"slot_celebration_tier": str(machine.get("slot_celebration_tier", "none")),
		"slot_tease_events": JsonCoerceScript._copy_array(machine.get("last_tease_events", [])),
		"slot_bonus_limit": SlotFamilyBuffalo.spins_left(machine) if machine.type_id == "buffalo" else 0,
		"slot_jackpot_won": str(machine.get("slot_celebration_tier", "")) in ["jackpot", "grand"],
		"slot_autoplay_active": StateScript.auto_enabled(machine),
		"slot_free_spins": int(machine.get("free_spins", 0)),
		"slot_active_bonus": active_bonus.duplicate(true),
		"slot_active_bonus_active": feature_active,
		"slot_buffalo_grand_prize": _buffalo_grand_prize(machine, active_bonus, selected_bet),
		"slot_fixed_bet_ladder": true,
		"bet_options": bet_options.duplicate(true),
		"selected_bet_id": str(selected_bet.get("id", "bet_2")),
		"selected_bet_total_credits": int(selected_bet.get("total_credits", 2)),
		"slot_bet_options": bet_options.duplicate(true),
		"slot_selected_bet_id": str(selected_bet.get("id", "bet_2")),
		"slot_selected_bet": int(selected_bet.get("total_credits", 2)),
		"selected_stake": int(selected_bet.get("total_credits", 2)),
		"bankroll": run_state.wager_capacity_for_game("slot") if run_state != null else 0,
		"suspicion_level": run_state.suspicion_level() if run_state != null else 0,
		"result_message": result_message,
		"outcome_message": result_message,
		"has_recent_outcome": str(machine.get("last_classification", "idle")) != "idle",
	})


func realtime_state_patch(machine: Dictionary, run_state: RunState, ui_state: Dictionary, current_surface_state: Dictionary = {}, definition: Dictionary = {}) -> Dictionary:
	machine = BonusRecoveryScript.machine_view(machine, definition)
	if BonusRecoveryScript.recovery_required(machine, definition):
		return _bonus_recovery_surface_state(machine, ui_state)
	var surface_time_msec := maxi(0, int(ui_state.get("drunk_scaled_surface_time_msec", ui_state.get("surface_time_msec", 0))))
	var stored_active_bonus: Dictionary = machine.get("active_bonus", {}) if typeof(machine.get("active_bonus", {})) == TYPE_DICTIONARY else {}
	var animation_id := str(machine.get("slot_animation_id", ""))
	var spin_elapsed_msec := _surface_spin_elapsed_msec(ui_state, animation_id, 0)
	var trigger_reveal_msec := _trigger_bonus_reveal_msec(machine)
	var trigger_reveal_pending := _trigger_bonus_reveal_pending(machine, stored_active_bonus, spin_elapsed_msec, trigger_reveal_msec)
	# Pinball entry replaces surface structure and hit targets.
	if str(stored_active_bonus.get("family", "")) == "pinball" and bool(stored_active_bonus.get("active", false)) and not bool(stored_active_bonus.get("complete", false)) and not trigger_reveal_pending:
		return _pinball_active_surface_state(machine, stored_active_bonus, run_state, surface_time_msec, ui_state, current_surface_state)
	var active_bonus := _display_active_bonus(machine, stored_active_bonus, surface_time_msec, trigger_reveal_pending, spin_elapsed_msec)
	active_bonus = _with_pinball_alert_metadata(active_bonus, machine)
	if str(active_bonus.get("family", "")) == "pinball" and bool(active_bonus.get("active", false)):
		active_bonus["pinball_launch_meter"] = _pinball_launch_meter(active_bonus, surface_time_msec)
	var feature_active := _bonus_visible_on_surface(active_bonus)
	var skin: Dictionary = current_surface_state.get("slot_skin", {}) if typeof(current_surface_state.get("slot_skin", {})) == TYPE_DICTIONARY else {}
	return {
		"surface_realtime_state_refresh": true,
		"slot_bonus_recovery_required": false,
		"slot_bonus_recovery_message": "",
		# The canvas scheduler owns the 60 Hz draw cadence.
		"surface_defer_patch_redraw": true,
		"slot_visual_time_msec": surface_time_msec,
		"slot_attract_phase": _attract_phase(surface_time_msec, skin),
		"slot_bonus_trigger_reveal_pending": trigger_reveal_pending,
		"slot_spin_elapsed_msec": spin_elapsed_msec,
		"slot_feature_scene": _feature_scene(active_bonus),
		"slot_bonus_total": int(active_bonus.get("feature_total", active_bonus.get("pending_award", machine.get("last_bonus_total", 0)))),
		"slot_active_bonus": active_bonus,
		"slot_active_bonus_active": feature_active,
		"slot_autoplay_active": StateScript.auto_enabled(machine),
		"slot_free_spins": int(machine.get("free_spins", 0)),
		# Only action commits replace host money and pressure.
		"bankroll": int(current_surface_state.get("bankroll", 0)),
		"suspicion_level": int(current_surface_state.get("suspicion_level", 0)),
	}


func _pinball_active_surface_state(machine: Dictionary, active_bonus: Dictionary, run_state: RunState, surface_time_msec: int, ui_state: Dictionary, current_surface_state: Dictionary = {}) -> Dictionary:
	var live: Dictionary = PinballFeatureScript.surface_refresh(active_bonus, surface_time_msec)
	live = _with_pinball_alert_metadata(live, machine)
	live["pinball_launch_meter"] = _pinball_launch_meter(live, surface_time_msec)
	var pinball_scene: Dictionary = _feature_scene(live)
	var pinball_cues: Array = []
	var pinball_cues_value: Variant = pinball_scene.get("audio_cues", [])
	if typeof(pinball_cues_value) == TYPE_ARRAY:
		pinball_cues = pinball_cues_value as Array
	# The first reveal must replace the reel cabinet atomically.
	if str(current_surface_state.get("slot_cabinet_identity", "")) == "pinball":
		var surface_audio: Dictionary = current_surface_state.get("surface_audio", {}) if typeof(current_surface_state.get("surface_audio", {})) == TYPE_DICTIONARY else {}
		var realtime_audio := surface_audio.duplicate(false)
		realtime_audio["feature_cues"] = pinball_cues
		var realtime_message := "Bonus active: %s." % str(live.get("mode", "feature")).replace("_", " ").capitalize()
		return {
			"surface_realtime_state_refresh": true,
			"slot_bonus_recovery_required": false,
			"slot_bonus_recovery_message": "",
			# Use the scheduled redraw instead of queuing a duplicate.
			"surface_defer_patch_redraw": true,
			"slot_visual_time_msec": surface_time_msec,
			"slot_bonus_trigger_reveal_pending": false,
			"slot_bonus_trigger_revealed": true,
			"slot_feature_scene": pinball_scene,
			"slot_bonus_total": int(live.get("feature_total", live.get("pending_award", 0))),
			"slot_active_bonus": live,
			"slot_active_bonus_active": true,
			"surface_audio": realtime_audio,
			"result_message": realtime_message,
			"outcome_message": realtime_message,
			"has_recent_outcome": true,
			"bankroll": int(current_surface_state.get("bankroll", 0)),
			"suspicion_level": int(current_surface_state.get("suspicion_level", 0)),
		}
	var animation_id := str(machine.get("slot_animation_id", "pinball:live"))
	var feature_channel := {
		"id": "slot_feature",
		"active_id": "%s:%s:%d" % [str(live.get("family", "")), str(live.get("mode", "")), int(machine.get("spin_count", 0))],
		"duration_msec": 0,
		"started_msec": 0,
		"active": true,
		"restart_on_active_id_change": true,
		"metadata": {"mode": str(live.get("mode", ""))},
	}
	var skin := {
		"cabinet_identity": "pinball",
		"cabinet_title": "Pinball Bonus",
		"topper_style": "pinball",
		"material": "neon",
		"motion_style": "live",
		"palette": {
			"primary": "#24112f",
			"secondary": "#090b13",
			"accent": "#ff4fb3",
			"light": "#35e0ff",
			"trim": "#f7c845",
			"glass": "#9bd5ff",
			"shadow": "#020308",
		},
	}
	var result_message := "Bonus active: %s." % str(live.get("mode", "feature")).replace("_", " ").capitalize()
	var bet_ladder: Dictionary = machine.get("bet_ladder", {}) if typeof(machine.get("bet_ladder", {})) == TYPE_DICTIONARY else {}
	var selected_bet: Dictionary = machine.get("selected_bet", {}) if typeof(machine.get("selected_bet", {})) == TYPE_DICTIONARY else {}
	var selected_bet_id := str(selected_bet.get("id", bet_ladder.get("selected_id", "bet_2")))
	var selected_bet_total := int(selected_bet.get("total_credits", 2))
	return {
		"surface_renderer": "slot_machine",
		"surface_life": "reel_machine",
		"surface_cast": "machine",
		"surface_controls_native": true,
		"surface_fixed_price_actions": true,
		"surface_stake_controls_required": false,
		"surface_animates_idle": true,
		"surface_realtime_state_refresh": true,
		"slot_bonus_recovery_required": false,
		"slot_bonus_recovery_message": "",
		"surface_embeds_outcomes": true,
		"surface_suppresses_game_result_burst": true,
		"surface_action_bindings": {
			"legal": {"action": "slot_bonus_launch", "index": 0},
		},
		"native_selected_surface_actions": _selected_actions(ui_state),
		"surface_animation_channels": [feature_channel],
		"surface_action_blocks": [],
		"surface_audio": {
			"profile_id": "slot_machine:%s" % str(machine.get("machine_key", "")),
			"action_cues": {
				"slot_bonus_left": "machine_button",
				"slot_bonus_launch": "machine_button",
				"slot_bonus_right": "machine_button",
				"slot_bonus_both": "machine_button",
			},
			"feature_cues": pinball_cues,
			"channels": {
				"feature": "slot_feature",
				"feature_animation_channel": "slot_feature",
			},
			"state_sync": {
				"method": "reel_machine_state",
				"feature_animation_channel": "slot_feature",
			},
		},
		"machine_key": str(machine.get("machine_key", "")),
		"slot_skin": skin,
		"slot_format_id": str(machine.get("format_id", "")),
		"slot_type_id": str(machine.get("type_id", "pinball")),
		"slot_cabinet_identity": str(skin.get("cabinet_identity", "")),
		"slot_cabinet_title": str(skin.get("cabinet_title", "")),
		"slot_cabinet_signature": "pinball:pinball:neon:live",
		"slot_reel_count": int(machine.get("reel_count", 3)),
		"slot_row_count": int(machine.get("row_count", 1)),
		"slot_grid": [],
		"slot_previous_grid": [],
		"slot_reel_stops": [],
		"slot_reel_strips": [],
		"slot_reel_stop_times": [],
		"slot_reel_timeline": [],
		"slot_animation_plan": {},
		"slot_animation_id": animation_id,
		"slot_animation_duration_msec": int(machine.get("slot_animation_duration_msec", 0)),
		"slot_visual_time_msec": surface_time_msec,
		"slot_bonus_trigger_reveal_pending": false,
		"slot_bonus_trigger_revealed": true,
		"slot_attract_phase": 0.0,
		"slot_bonus_start_time": 0,
		"slot_audio_cues": [],
		"slot_feature_scene": pinball_scene,
		"slot_bonus_steps": [],
		"slot_bonus_total": int(live.get("feature_total", live.get("pending_award", 0))),
		"slot_payout": int(machine.get("last_payout", 0)),
		"slot_stake_cost": int(machine.get("last_stake_cost", 0)),
		"slot_net": int(machine.get("last_net", 0)),
		"slot_classification": str(machine.get("last_classification", "bonus")),
		"slot_active_bonus": live,
		"slot_active_bonus_active": true,
		"slot_fixed_bet_ladder": true,
		"bet_options": [],
		"slot_bet_options": [],
		"selected_bet_id": selected_bet_id,
		"selected_bet_total_credits": selected_bet_total,
		"slot_selected_bet_id": selected_bet_id,
		"selected_stake": selected_bet_total,
		"slot_selected_bet": selected_bet_total,
		"bankroll": run_state.wager_capacity_for_game("slot") if run_state != null else 0,
		"suspicion_level": run_state.suspicion_level() if run_state != null else 0,
		"result_message": result_message,
		"outcome_message": result_message,
		"has_recent_outcome": true,
	}


func _bonus_recovery_surface_state(machine: Dictionary, ui_state: Dictionary) -> Dictionary:
	return _slot_surface_spec({
		"surface_renderer": "slot_machine", "surface_life": "reel_machine", "surface_cast": "machine",
		"surface_controls_native": true, "surface_fixed_price_actions": true,
		"surface_stake_controls_required": false, "surface_animates_idle": true,
		"surface_realtime_state_refresh": true, "surface_embeds_outcomes": true,
		"surface_suppresses_game_result_burst": true, "surface_action_bindings": {},
		"surface_animation_channels": [], "surface_action_blocks": [],
		"surface_audio": {}, "native_selected_surface_actions": {},
		"slot_cabinet_identity": "slot_bonus_recovery", "slot_cabinet_signature": "slot_bonus_recovery",
		"slot_cabinet_title": "Saved Bonus", "has_recent_outcome": false,
		"slot_bonus_recovery_required": true,
		"slot_bonus_recovery_message": BonusRecoveryScript.recovery_message(),
		"slot_visual_time_msec": maxi(0, int(ui_state.get("drunk_scaled_surface_time_msec", ui_state.get("surface_time_msec", 0)))),
		"machine_key": str(machine.get("machine_key", "")),
		"slot_type_id": str(machine.get("type_id", "")), "slot_format_id": str(machine.get("format_id", "")),
		"slot_skin": {}, "slot_active_bonus": machine.get("active_bonus", {}).duplicate(true),
		"slot_active_bonus_active": false, "slot_feature_scene": {},
		"slot_animation_id": "", "slot_reel_timeline": [], "slot_grid": [], "slot_previous_grid": [],
		"slot_audio_cues": [], "slot_bet_options": [],
		"result_message": BonusRecoveryScript.recovery_message(),
	})


func _surface_message(machine: Dictionary, active_bonus: Dictionary) -> String:
	if bool(active_bonus.get("visual_replay", false)):
		return "Bonus pays $%d." % int(active_bonus.get("awarded", active_bonus.get("feature_total", 0)))
	if bool(active_bonus.get("active", false)) and not bool(active_bonus.get("complete", false)):
		return "Bonus active: %s." % str(active_bonus.get("mode", "feature")).replace("_", " ").capitalize()
	return _result_message(
		str(machine.get("last_classification", "idle")),
		int(machine.get("last_payout", 0)),
		int(machine.get("last_net", 0)),
		str(machine.get("slot_win_reason", ""))
	)


func _previous_surface_message(machine: Dictionary) -> String:
	return _result_message(
		str(machine.get("previous_result_classification", "idle")),
		int(machine.get("previous_result_payout", 0)),
		int(machine.get("previous_result_net", 0)),
		str(machine.get("previous_result_reason", ""))
	)


func _result_message(classification: String, payout: int, net: int, reason: String) -> String:
	if classification == "idle":
		return "Pick a bet and spin."
	if not reason.is_empty():
		if classification == "near_miss":
			return reason
		if payout > 0:
			return "WIN $%d - %s" % [payout, reason]
		return reason
	if classification == "near_miss":
		return "Near miss."
	if payout > 0:
		return "%s paid $%d, net %+d." % [classification.replace("_", " ").capitalize(), payout, net]
	return "%s, net %+d." % [classification.replace("_", " ").capitalize(), net]


# Call out the award once the trigger has landed. Never announce a pending
# natural bonus while an early or late nudge can still lose it.
static func bonus_event(active: Dictionary) -> String:
	if not active.get("active", false) or active.get("complete", false):
		return ""
	if active.get("family") == "pinball":
		return "pinball" if int(active.get("launches_used", 0)) == 0 and int(active.get("active_ball_count", 0)) == 0 else ""
	if int(active.get("step_index", 0)) == 0:
		return str(active.get("mode", ""))
	if int(active.get("last_retrigger_grant", 0)) > 0:
		return "retrigger"
	if not active.get("last_lock_events", []).is_empty():
		return "reset"
	return ""


func _display_active_bonus(machine: Dictionary, active_bonus: Dictionary, surface_time_msec: int, trigger_reveal_pending: bool, spin_elapsed_msec: int) -> Dictionary:
	var live: Dictionary = _copy_dict_shallow(active_bonus)
	if trigger_reveal_pending and bool(live.get("active", false)) and not bool(live.get("complete", false)):
		live["active"] = false
		live["trigger_reveal_pending"] = true
		return live
	if bool(live.get("active", false)) and not bool(live.get("complete", false)):
		return _pinball_display_bonus(live, surface_time_msec)
	if not str(machine.get("slot_animation_id", "")).begins_with("bonus:"):
		return _pinball_display_bonus(live, surface_time_msec)
	var replay: Dictionary = _copy_dict_shallow(machine.get("last_bonus_replay", {}))
	if replay.is_empty() or not ["pinball", "buffalo"].has(str(replay.get("family", ""))):
		return _pinball_display_bonus(live, surface_time_msec)
	var plan := _animation_plan(machine)
	var plan_duration := maxi(0, int(plan.get("feature_duration_msec", 0)))
	if plan_duration <= 0:
		return _pinball_display_bonus(live, surface_time_msec)
	# Buffalo's final reel spin and coin count share the same channel.
	var elapsed := surface_time_msec
	if replay.get("family") == "buffalo":
		plan_duration = maxi(plan_duration, int(plan.get("duration_msec", 0)))
		elapsed = spin_elapsed_msec
	if elapsed >= plan_duration:
		return _pinball_display_bonus(live, surface_time_msec)
	replay["active"] = true
	replay["complete"] = true
	replay["visual_replay"] = true
	var replay_duration := maxi(int(replay.get("animation_duration_msec", 0)), plan_duration)
	if str(replay.get("family", "")) == "buffalo":
		replay_duration = mini(replay_duration, BUFFALO_BONUS_MAX_ANIMATION_MSEC)
	replay["animation_duration_msec"] = replay_duration
	return _pinball_display_bonus(replay, surface_time_msec)


func _pinball_display_bonus(active_bonus: Dictionary, surface_time_msec: int) -> Dictionary:
	if str(active_bonus.get("family", "")) != "pinball":
		return active_bonus
	return PinballFeatureScript.surface_refresh(active_bonus, surface_time_msec)


func _bonus_visible_on_surface(active_bonus: Dictionary) -> bool:
	if bool(active_bonus.get("visual_replay", false)):
		return true
	return bool(active_bonus.get("active", false)) and not bool(active_bonus.get("complete", false))


func _trigger_bonus_reveal_pending(machine: Dictionary, active_bonus: Dictionary, spin_elapsed_msec: int, reveal_msec: int) -> bool:
	if not _bonus_visible_on_surface(active_bonus):
		return false
	if bool(machine.get("slot_bonus_trigger_revealed", false)):
		return false
	if reveal_msec <= 0:
		return false
	var animation_id := str(machine.get("slot_animation_id", ""))
	if animation_id.is_empty() or animation_id.begins_with("bonus:") or animation_id.begins_with("bonus-step:"):
		return false
	return spin_elapsed_msec < reveal_msec


func _trigger_bonus_reveal_msec(machine: Dictionary) -> int:
	var plan := _animation_plan(machine)
	var timeline: Variant = plan.get("reel_timeline", machine.get("slot_reel_timeline", []))
	return StateScript.spin_reveal_msec(timeline) if timeline is Array else 0


func _surface_spin_elapsed_msec(ui_state: Dictionary, expected_active_id: String = "", missing_value: int = -1) -> int:
	var spin := _surface_animation_status_view(ui_state, "slot_spin")
	if spin.is_empty():
		return missing_value
	# The action boundary snapshot is built before the canvas installs the new channel.
	if not expected_active_id.is_empty() and str(spin.get("active_id", "")) != expected_active_id:
		return missing_value
	return maxi(0, int(round(float(spin.get("elapsed", 0.0)) * 1000.0)))


func _selected_actions(ui_state: Dictionary) -> Array:
	var action_id := str(ui_state.get("selected_action_id", ""))
	if action_id == "spin":
		return ["slot_spin"]
	if action_id == "counterfeit":
		return ["slot_nudge"]
	return []


func _surface_spin_active(ui_state: Dictionary) -> bool:
	var spin := _surface_animation_status_view(ui_state, "slot_spin")
	return bool(spin.get("active", false))


func _surface_animation_status_view(ui_state: Dictionary, channel_id: String) -> Dictionary:
	var runtime_value: Variant = ui_state.get("surface_runtime_status", {})
	if typeof(runtime_value) != TYPE_DICTIONARY:
		return {}
	var animations_value: Variant = (runtime_value as Dictionary).get("surface_animations", {})
	if typeof(animations_value) != TYPE_DICTIONARY:
		return {}
	var channel_value: Variant = (animations_value as Dictionary).get(channel_id, {})
	return channel_value if typeof(channel_value) == TYPE_DICTIONARY else {}


func _bet_options(selected_bet: Dictionary) -> Array:
	var selected_id := str(selected_bet.get("id", "bet_2"))
	var result: Array = []
	for option_value in StateScript.BET_OPTIONS:
		var option: Dictionary = (option_value as Dictionary).duplicate(true)
		option["display_tier"] = str(option.get("label", "bet")).to_lower()
		option["selected"] = str(option.get("id", "")) == selected_id
		option["enabled"] = true
		result.append(option)
	return result


# Timing readers borrow the installed plan. Surface snapshots still own their copies.
func _animation_plan(machine: Dictionary) -> Dictionary:
	var plan: Variant = machine.get("slot_animation_plan", {})
	return plan if plan is Dictionary else {}


func _reel_stop_times(machine: Dictionary) -> Array:
	var stored: Array = JsonCoerceScript._copy_array(machine.get("slot_reel_stop_times", []))
	if not stored.is_empty():
		return stored
	var plan := _animation_plan(machine)
	var plan_stops: Array = JsonCoerceScript._copy_array(plan.get("reel_stop_times", []))
	if not plan_stops.is_empty():
		return plan_stops
	var count := maxi(1, int(machine.get("reel_count", 3)))
	var duration := float(maxi(1, int(machine.get("slot_animation_duration_msec", 2200)))) / 1000.0
	var result: Array = []
	for index in range(count):
		result.append(minf(duration - 0.20, 0.50 + float(index) * 0.22))
	return result


func _reel_timeline(machine: Dictionary) -> Array:
	var stored: Array = JsonCoerceScript._copy_array(machine.get("slot_reel_timeline", []))
	if not stored.is_empty():
		return stored
	var plan := _animation_plan(machine)
	var plan_timeline: Array = JsonCoerceScript._copy_array(plan.get("reel_timeline", []))
	if not plan_timeline.is_empty():
		return plan_timeline
	var count := maxi(1, int(machine.get("reel_count", 3)))
	var stops: Array = _reel_stop_times(machine)
	var result: Array = []
	for index in range(count):
		var stop_time := float(stops[index]) if index < stops.size() else 0.8 + float(index) * 0.25
		var settle_end := stop_time + 0.22
		result.append({
			"reel": index,
			"spin_up_start": 0.0,
			"spin_up_end": maxf(0.08, stop_time - 0.54),
			"decel_start": maxf(0.12, stop_time - 0.32),
			"stop_time": stop_time,
			"settle_end": settle_end,
			"phase_order": ["spin_up", "decel", "settle"],
		})
	return result


func _attract_phase(surface_time_msec: int, skin: Dictionary) -> Dictionary:
	var loop_msec := 3600
	var phase := float(posmod(surface_time_msec, loop_msec)) / float(loop_msec)
	var chase_index := int(floor(phase * 18.0))
	return {
		"phase": phase,
		"chase_index": chase_index,
		"topper_frame": "%s:%02d" % [str(skin.get("topper_style", "")), chase_index],
		"motion_style": str(skin.get("motion_style", "")),
	}


func _bonus_start_time(machine: Dictionary) -> float:
	if machine.has("slot_bonus_start_time"):
		return float(machine.get("slot_bonus_start_time", 0.0))
	var plan := _animation_plan(machine)
	if plan.has("bonus_start_time"):
		return float(plan.get("bonus_start_time", 0.0))
	var stops: Array = _reel_stop_times(machine)
	if stops.is_empty():
		return 0.90
	return float(stops[stops.size() - 1]) + 0.40


func _feature_channel_duration_msec(machine: Dictionary, active_bonus: Dictionary) -> int:
	if str(active_bonus.get("family", "")) == "pinball" and bool(active_bonus.get("active", false)) and not bool(active_bonus.get("complete", false)):
		return 0
	var active_duration := maxi(0, int(active_bonus.get("animation_duration_msec", 0)))
	if active_duration > 0:
		return _cap_buffalo_feature_duration(active_bonus, active_duration)
	var plan := _animation_plan(machine)
	var plan_duration := maxi(0, int(plan.get("feature_duration_msec", 0)))
	if plan_duration > 0:
		return _cap_buffalo_feature_duration(active_bonus, plan_duration)
	var steps := maxi(0, int(active_bonus.get("total_steps", active_bonus.get("remaining_steps", 0))))
	if steps > 0:
		return _cap_buffalo_feature_duration(active_bonus, int(round(float(steps) * 720.0 + 900.0)))
	return _cap_buffalo_feature_duration(active_bonus, maxi(900, int(machine.get("slot_animation_duration_msec", 900))))


func _cap_buffalo_feature_duration(active_bonus: Dictionary, duration_msec: int) -> int:
	if str(active_bonus.get("family", "")) == "buffalo":
		return mini(maxi(0, duration_msec), BUFFALO_BONUS_MAX_ANIMATION_MSEC)
	return duration_msec


func _buffalo_grand_prize(machine: Dictionary, active_bonus: Dictionary, selected_bet: Dictionary) -> int:
	if str(machine.get("type_id", "")) != "buffalo" and str(active_bonus.get("family", "")) != "buffalo":
		return 0
	var awarded := maxi(0, int(active_bonus.get("grand_prize_awarded", 0)))
	if awarded > 0:
		return awarded
	var active_grand := maxi(0, int(active_bonus.get("grand_prize", 0)))
	if active_grand > 0:
		return active_grand
	var bonus_state: Dictionary = JsonCoerceScript._copy_dict(machine.get("bonus_state", {}))
	var buckets: Dictionary = JsonCoerceScript._copy_dict(bonus_state.get("per_bet", {}))
	var bet_id := str(selected_bet.get("id", active_bonus.get("bet_id", "bet_2")))
	var bucket: Dictionary = JsonCoerceScript._copy_dict(buckets.get(bet_id, {}))
	var stored := maxi(0, int(bucket.get("buffalo_grand_prize", 0)))
	if stored > 0:
		return stored
	var ladder: Dictionary = JsonCoerceScript._copy_dict(active_bonus.get("jackpot_ladder", {}))
	for tier_value in JsonCoerceScript._copy_array(ladder.get("tiers", [])):
		var tier: Dictionary = JsonCoerceScript._copy_dict(tier_value)
		if str(tier.get("id", "")) == "grand":
			var ladder_award := maxi(0, int(tier.get("award", 0)))
			if ladder_award > 0:
				return ladder_award
	return maxi(1, int(selected_bet.get("total_credits", 2))) * BUFFALO_GRAND_BASE_MULTIPLIER


# One impact per stop, even when several symbols come down together.
# Both the lamps and the thud follow the visible stops, never the passing strip.
func _token_landings(machine: Dictionary, timeline: Array, bonus: Dictionary) -> Dictionary:
	var plan := _animation_plan(machine)
	var grid: Array = machine.get("last_grid", [])
	var landings := {}
	if timeline.is_empty() or plan.get("reel_timeline", []).is_empty():
		return landings
	if bonus.get("mode") == "hold_and_spin" and int(bonus.get("step_index", 0)) > 0:
		# Old locks stay on the glass while the drums behind them spin.
		for lock: Dictionary in bonus.get("last_lock_events", []):
			var at := int(lock.reveal_start_msec)
			landings.get_or_add(at, []).append(Vector2i(lock.reel, lock.row))
		return landings
	var hit: Dictionary = plan.get("nudge", {})
	if not hit.is_empty() and (hit.again or hit.skill_outcome != "perfect"):
		return landings
	var token := "GOLD_TOKEN" if machine.get("type_id") == "buffalo" else "PINBALL"
	var last := timeline.size() - 1
	var peek: bool = plan.has("spring") or not hit.is_empty()
	for reel in mini(grid.size(), timeline.size()):
		var column: Array = grid[reel]
		for row in column.size():
			if column[row] != token:
				continue
			var seated := reel < last and row == column.size() / 2
			if not hit.is_empty() and seated:
				continue
			# Extra locks stay hidden until the third symbol actually lands.
			var stop: Dictionary = timeline[last if peek and not seated else reel]
			var at := roundi(float(stop.stop_time) * 1000)
			landings.get_or_add(at, []).append(Vector2i(reel, row))
	return landings


func _audio_cues(machine: Dictionary, landings: Dictionary) -> Array:
	var stops: Array = _reel_stop_times(machine)
	var digital: bool = machine.get("format_id", "") == "video_feature"
	var family := "digital" if digital else str(machine.get("type_id", "pinball"))
	var plan := _animation_plan(machine)
	var hit: Dictionary = plan.get("nudge", {})
	var impacts := []
	for at: int in landings:
		var time := at * 0.001
		impacts.append({"phase": "token_land", "cue_id": "slot_token_thud", "time_sec": time,
			"expires_sec": time + 0.16, "marker": "token_%d" % at, "volume_db": -2.0,
			"pitch": 0.94 if machine.get("type_id") == "buffalo" else 1.06})
	if not hit.is_empty():
		var strike := "slot_nudge_catch" if hit.skill_outcome=="perfect" else "slot_nudge_miss"
		var struck: Array = [
			{"phase":"spin_start", "cue_id":strike, "marker":"strike", "volume_db":-2.0, "pitch":1.0},
			{"phase":"reel_stop", "cue_id":"reel_stop_" + family, "time_sec":Token.SNAP_SEC, "marker":"stop", "volume_db":-7.5},
		]
		var encore: Dictionary = plan.get("spring", {})
		if encore.has("bell"):
			struck.append({"phase":"nudge_bell", "cue_id":"slot_nudge_bell", "time_sec":float(encore.bell)*0.001,
				"expires_sec":(int(encore.end)-Token.SLIP_MSEC)*0.001, "marker":"nudge_bell", "volume_db":0.0, "pitch":1.12})
		return struck + impacts
	var cues: Array = [
		{"phase": "spin_start", "cue_id": "lever" if family == "pinball" else "lever_" + family, "time_sec": 0.0, "marker": "spin_start"},
		{"phase": "spin_loop", "cue_id": "reel_loop_" + family, "time_sec": 0.0, "marker": "spin_loop"},
	]
	for index in range(stops.size()):
		cues.append({"phase": "reel_stop", "cue_id": "reel_stop_" + family, "time_sec": float(stops[index]), "reel_index": index, "marker": "reel_stop_%d" % index})
	cues.append_array(impacts)
	var spring: Dictionary = plan.get("spring", {})
	if spring.has("bell"):
		# Leave a beat of silence before the bell. Skip the windup on a late resume.
		cues.append({"phase": "nudge_windup", "cue_id": "slot_nudge_windup", "time_sec": (int(spring.bell) - 380) * 0.001,
			"expires_sec": (int(spring.bell) - 285) * 0.001, "marker": "windup", "volume_db": -1.5, "pitch": 1.0})
		cues.append({"phase":"nudge_bell", "cue_id":"slot_nudge_bell", "time_sec":float(spring.bell)*0.001,
			"expires_sec":(int(spring.end)-Token.SLIP_MSEC)*0.001, "marker":"nudge_bell", "volume_db":0.0, "pitch":1.0})
		return cues
	var tease_coin_count := int(plan.get("tease_coin_count", 0))
	if tease_coin_count > 0:
		var first_reel := clampi(int(plan.get("tease_first_coin_reel", 0)), 0, maxi(0, stops.size() - 1))
		var first_time := float(stops[first_reel]) if first_reel >= 0 and first_reel < stops.size() else 0.45
		cues.append({"phase": "gold_coin_tease", "cue_id": "gold_coin_tease", "time_sec": first_time, "marker": "gold_coin_tease", "volume_db": 1.5, "pitch": 0.96})
		cues.append({"phase": "tease_slow_roll", "cue_id": "slot_tease_slow_roll", "time_sec": first_time + 0.10, "marker": "tease_slow_roll", "volume_db": -1.5})
		if tease_coin_count >= 2:
			var second_reel := clampi(int(plan.get("tease_second_coin_reel", first_reel + 1)), 0, maxi(0, stops.size() - 1))
			var second_time := float(stops[second_reel]) if second_reel >= 0 and second_reel < stops.size() else first_time + 0.42
			cues.append({"phase": "double_gold_coin_tease", "cue_id": "double_gold_coin_tease", "time_sec": second_time, "marker": "double_gold_coin_tease", "volume_db": 2.0, "pitch": 1.03})
	var classification := str(machine.get("last_classification", ""))
	var final_time := (float(stops[stops.size() - 1]) if not stops.is_empty() else 0.8) + 0.30
	if classification == "near_miss":
		cues.append({"phase": "near_miss", "cue_id": "slot_tease_resolve", "time_sec": maxf(0.0, final_time - 0.34), "marker": "near_miss"})
	elif int(machine.get("last_payout", 0)) > 0:
		cues.append({"phase": "true_win", "cue_id": "jackpot_" + family if machine.get("slot_celebration_tier", "") == "jackpot" else "payout_digital" if digital else "payout", "time_sec": final_time, "marker": "payout"})
		if Tray.pours(str(plan.get("celebration_tier", ""))):
			cues.append({"phase": "coin_flood", "cue_id": "coin_flood" if plan.celebration_tier == "big" else "coin_flood_big",
				"time_sec": int(plan.celebration_start_msec) * 0.001 + 0.15, "marker": "coin_flood", "volume_db": -1.0})
	else:
		cues.append({"phase": "final_loss", "cue_id": "lose", "time_sec": final_time, "marker": "loss"})
	return cues


func _feature_scene(active_bonus: Dictionary) -> Dictionary:
	if active_bonus.is_empty() or not bool(active_bonus.get("active", false)):
		return {"active": false}
	var scene: Dictionary = {
		"active": not bool(active_bonus.get("complete", false)),
		"scene_id": "%s:%s" % [str(active_bonus.get("family", "")), str(active_bonus.get("mode", ""))],
		"mode": str(active_bonus.get("mode", "")),
		"step_index": int(active_bonus.get("step_index", 0)),
		"remaining_steps": int(active_bonus.get("remaining_steps", 0)),
		"pending_award": int(active_bonus.get("pending_award", 0)),
		"feature_total": int(active_bonus.get("feature_total", active_bonus.get("pending_award", 0))),
		"display_mode": str(active_bonus.get("display_mode", active_bonus.get("mode", ""))),
		"choices": JsonCoerceScript._copy_array(active_bonus.get("choices", [])),
		"history": [] if str(active_bonus.get("family", "")) == "pinball" else JsonCoerceScript._copy_array(active_bonus.get("history", [])),
		"audio_cues": [
			{"phase": "feature_transition", "cue_id": "slot_bonus_transition", "time_sec": 0.1, "marker": "feature_transition"},
		],
	}
	if str(active_bonus.get("family", "")) == "buffalo":
		var buffalo_scene: Dictionary = _buffalo_feature_scene(active_bonus)
		for key_value in buffalo_scene.keys():
			scene[key_value] = buffalo_scene[key_value]
	elif str(active_bonus.get("family", "")) == "pinball":
		var pinball_scene: Dictionary = _pinball_feature_scene(active_bonus)
		for key_value in pinball_scene.keys():
			scene[key_value] = pinball_scene[key_value]
	return scene


func _pinball_feature_scene(active_bonus: Dictionary) -> Dictionary:
	var total_steps := maxi(1, int(active_bonus.get("total_steps", active_bonus.get("remaining_steps", 1))))
	var step_index := maxi(0, int(active_bonus.get("step_index", 0)))
	var alert_active := _pinball_bonus_alert_active(active_bonus)
	var phase := "launch"
	if bool(active_bonus.get("complete", false)):
		phase = "celebration"
	elif bool(active_bonus.get("launch_in_progress", false)):
		phase = "play"
	var feature_music: Dictionary = {}
	if alert_active:
		feature_music = {
			"cue_id": "bonus_music_pinball",
			"loop": true,
			"style": "kinetic_plinko_feature",
			"volume_db": PINBALL_BONUS_ALERT_VOLUME_DB,
			"pitch": 1.0 + clampf(float(step_index) / float(total_steps + 2), 0.0, 0.10),
		}
	return {
		"feature_phase": phase,
		"feature_music": feature_music,
		"launch_meter": _copy_dict_shallow(active_bonus.get("pinball_launch_meter", {})),
		"audio_cues": _pinball_feature_audio_cues(active_bonus, phase, alert_active),
	}


func _pinball_feature_audio_cues(active_bonus: Dictionary, phase: String, alert_active: bool) -> Array:
	var cues: Array = []
	if alert_active:
		cues.append({"phase": "feature_transition", "cue_id": "pinball_feature_intro", "time_sec": 0.08, "marker": "pinball_feature_intro", "volume_db": PINBALL_BONUS_ALERT_STINGER_VOLUME_DB})
		if phase == "launch":
			cues.append({"phase": "plunger_charge", "cue_id": "pinball_plunger_charge", "time_sec": 0.22, "marker": "pinball_plunger_charge", "volume_db": PINBALL_BONUS_ALERT_STINGER_VOLUME_DB})
		else:
			cues.append({"phase": "table_music", "cue_id": "pinball_shot_counter", "time_sec": 0.38, "marker": "pinball_shot_counter", "volume_db": PINBALL_BONUS_ALERT_STINGER_VOLUME_DB})
	var recent: Array = _pinball_recent_audio_events(active_bonus)
	for index in range(mini(recent.size(), 6)):
		var event: Dictionary = _copy_dict_shallow(recent[index])
		var event_type := str(event.get("element_type", ""))
		var cue_id := _pinball_event_cue_id(event_type)
		var award := maxi(0, int(event.get("award", 0)))
		var volume := -4.0 + minf(5.0, float(award) * 0.08)
		var event_marker := "%s_%s_%s_%d" % [event_type, str(event.get("element_id", "")), str(event.get("time", index)), award]
		var event_time := 0.54 + float(index) * 0.075
		cues.append({"phase": "pinball_hit", "cue_id": cue_id, "time_sec": event_time, "marker": "pinball_hit_%s" % event_marker, "pitch": 0.92 + float(index) * 0.025 + minf(0.18, float(award) * 0.004), "volume_db": volume})
		if award > 0:
			cues.append({"phase": "pinball_money", "cue_id": "pinball_money_ding", "time_sec": event_time + 0.018, "marker": "pinball_money_%s" % event_marker, "pitch": 0.98 + minf(0.18, float(award) * 0.004), "volume_db": -4.5 + minf(2.5, float(award) * 0.04)})
	return cues


func _with_pinball_alert_metadata(active_bonus: Dictionary, machine: Dictionary) -> Dictionary:
	if str(active_bonus.get("family", "")) != "pinball":
		return active_bonus
	var result: Dictionary = active_bonus.duplicate(false)
	result["slot_pending_feature_alert"] = bool(machine.get("slot_pending_feature_alert", false))
	result["slot_pending_feature_alert_msec"] = maxi(0, int(machine.get("slot_pending_feature_alert_msec", 0)))
	return result


func _pinball_bonus_alert_active(active_bonus: Dictionary) -> bool:
	if not bool(active_bonus.get("slot_pending_feature_alert", false)):
		return false
	var alert_msec := maxi(0, int(active_bonus.get("slot_pending_feature_alert_msec", 0)))
	if alert_msec <= 0:
		return false
	var age_msec := maxi(0, Time.get_ticks_msec() - alert_msec)
	return age_msec <= PINBALL_BONUS_ALERT_DURATION_MSEC


func _pinball_recent_audio_events(active_bonus: Dictionary) -> Array:
	var source: Array = []
	var display_value: Variant = active_bonus.get("display_event_log", [])
	if typeof(display_value) == TYPE_ARRAY and not (display_value as Array).is_empty():
		source = display_value as Array
	else:
		var event_value: Variant = active_bonus.get("event_log", [])
		if typeof(event_value) == TYPE_ARRAY:
			source = event_value as Array
	var result: Array = []
	var start_index := maxi(0, source.size() - 6)
	for index in range(start_index, source.size()):
		if typeof(source[index]) == TYPE_DICTIONARY:
			result.append(source[index])
	return result


func _pinball_event_cue_id(event_type: String) -> String:
	match event_type:
		"peg":
			return "pinball_peg_tick"
		"bumper", "slingshot":
			return "pinball_bumper_pop"
		"launcher", "spawner":
			return "pinball_launcher_fire"
		"target":
			return "pinball_target_hit"
		"gate", "multiplier":
			return "pinball_gate_chime"
		"pocket":
			return "pinball_cup_hit"
		"jackpot":
			return "pinball_jackpot_lane"
		"super_jackpot":
			return "pinball_super_jackpot"
		"drain":
			return "pinball_drain"
		"flipper":
			return "pinball_flipper"
		_:
			return "pinball_shot_counter"


func _pinball_launch_meter(active_bonus: Dictionary, surface_time_msec: int) -> Dictionary:
	var meter: Dictionary = PinballFeatureScript.launch_meter_snapshot(active_bonus, surface_time_msec, false)
	meter["sampled_power"] = int(meter.get("power", active_bonus.get("launch_power", 70)))
	meter["lane"] = str(active_bonus.get("selected_lane", "center"))
	meter["angle_degrees"] = clampi(int(active_bonus.get("launch_angle_degrees", 0)), -60, 60)
	return meter


func _buffalo_feature_scene(active_bonus: Dictionary) -> Dictionary:
	var mode := str(active_bonus.get("mode", ""))
	var total_steps := maxi(1, int(active_bonus.get("total_steps", active_bonus.get("remaining_steps", 1))))
	var step_index := maxi(0, int(active_bonus.get("step_index", 0)))
	var phase := str(active_bonus.get("feature_phase", "transition"))
	if bool(active_bonus.get("complete", false)):
		phase = "celebration"
	elif step_index > 0:
		phase = "play"
	var phases: Array = [
		{"id": "transition", "start_msec": 0, "duration_msec": 900},
		{"id": "play", "start_msec": 900, "duration_msec": maxi(720, total_steps * 720)},
		{"id": "celebration", "start_msec": 900 + maxi(720, total_steps * 720), "duration_msec": 900},
	]
	var collection_meter: Dictionary = JsonCoerceScript._copy_dict(active_bonus.get("collection_meter", {}))
	if collection_meter.is_empty():
		var cycle := maxi(0, int(active_bonus.get("coins_since_retrigger", 0)))
		collection_meter = {"value": cycle, "threshold": 3, "cycle": cycle, "total": maxi(0, int(active_bonus.get("coins_collected", 0))), "coin_total": maxi(0, int(active_bonus.get("coin_total", 0)))}
	var fill_meter: Dictionary = JsonCoerceScript._copy_dict(active_bonus.get("fill_meter", {}))
	if fill_meter.is_empty():
		var locks: Array = JsonCoerceScript._copy_array(active_bonus.get("locks", []))
		var max_cells := maxi(1, int(active_bonus.get("max_cells", maxi(1, locks.size()))))
		fill_meter = {"locked": locks.size(), "max": max_cells, "ratio": float(locks.size()) / float(max_cells)}
	return {
		"feature_phase": phase,
		"phases": phases,
		"feature_music": {
			"cue_id": "bonus_music_buffalo",
			"loop": true,
			"style": "stampede_bonus",
			"volume_db": -5.0,
			"priority": "feature",
			"duck_background_music": true,
			"pitch": 1.0 + clampf(float(step_index) / float(total_steps + 1), 0.0, 0.12),
		},
		"stampede": {"active": true, "intensity": clampf(float(step_index + 1) / float(total_steps + 1), 0.0, 1.0)},
		"jackpot_ladder": JsonCoerceScript._copy_dict(active_bonus.get("jackpot_ladder", {})),
		"trophy_pick": {
			"active": bool(active_bonus.get("trophy_pick_active", false)),
			"choices": JsonCoerceScript._copy_array(active_bonus.get("trophy_choices", active_bonus.get("choices", []))),
			"reveals": JsonCoerceScript._copy_array(active_bonus.get("trophy_reveals", [])),
			"selected_path": str(active_bonus.get("trophy_selected_path", active_bonus.get("selected_path", ""))),
		},
		"collection_meter": collection_meter,
		"fill_meter": fill_meter,
		"collected_coins": JsonCoerceScript._copy_array(active_bonus.get("collected_coins", [])),
		"last_collected_coins": JsonCoerceScript._copy_array(active_bonus.get("last_collected_coins", [])),
		"coins_collected": maxi(0, int(active_bonus.get("coins_collected", 0))),
		"coins_since_retrigger": maxi(0, int(active_bonus.get("coins_since_retrigger", 0))),
		"coin_total": maxi(0, int(active_bonus.get("coin_total", 0))),
		"coin_collect_total": maxi(0, int(active_bonus.get("coin_collect_total", 0))),
		"coin_collect_awarded": bool(active_bonus.get("coin_collect_awarded", false)),
		"last_retrigger_grant": maxi(0, int(active_bonus.get("last_retrigger_grant", 0))),
		"spin_win_total": maxi(0, int(active_bonus.get("spin_win_total", active_bonus.get("feature_total", 0)))),
		"last_lock_events": JsonCoerceScript._copy_array(active_bonus.get("last_lock_events", [])),
		"audio_cues": _buffalo_feature_audio_cues(active_bonus, mode, phases),
	}


func _buffalo_feature_audio_cues(active_bonus: Dictionary, mode: String, phases: Array) -> Array:
	var cues: Array = [
		{"phase": "feature_transition", "cue_id": "bonus_start_buffalo", "time_sec": 0.10, "marker": "buffalo_stampede"},
		{"phase": "buffalo_drums", "cue_id": "bonus_step_buffalo", "time_sec": 0.72, "marker": "buffalo_drums"},
	]
	if mode == "hold_and_spin":
		var locks: Array = JsonCoerceScript._copy_array(active_bonus.get("locks", []))
		for index in range(mini(locks.size(), 8)):
			cues.append({"phase": "coin_slam", "cue_id": "bonus_step_buffalo", "time_sec": 0.95 + float(index) * 0.10, "marker": "coin_slam_%d" % index, "pitch": 0.88 + float(index) * 0.025})
		if _buffalo_fill_ratio(active_bonus) >= 1.0:
			cues.append({"phase": "grand_roar", "cue_id": "jackpot_buffalo", "time_sec": 1.34, "marker": "grand_roar"})
	elif mode == "free_games":
		for index in range(mini(JsonCoerceScript._copy_array(active_bonus.get("last_collected_coins", [])).size(), 8)):
			cues.append({"phase": "coin_collect", "cue_id": "bonus_step_buffalo", "time_sec": 0.95 + float(index) * 0.08, "marker": "free_coin_%d" % index, "pitch": 1.0 + float(index) * 0.025})
		if int(active_bonus.get("last_retrigger_grant", 0)) > 0:
			cues.append({"phase": "retrigger", "cue_id": "bonus_total_buffalo", "time_sec": 1.18, "marker": "free_games_retrigger"})
	elif mode == "wheel":
		cues.append({"phase": "trophy_reveal", "cue_id": "jackpot_hit_buffalo", "time_sec": 1.18, "marker": "trophy_reveal"})
		if str(active_bonus.get("selected_path", "")).contains("jackpot"):
			cues.append({"phase": "jackpot", "cue_id": "jackpot_buffalo", "time_sec": 1.55, "marker": "trophy_jackpot"})
	var play_start := 0.90
	if phases.size() > 1 and typeof(phases[1]) == TYPE_DICTIONARY:
		play_start = float((phases[1] as Dictionary).get("start_msec", 900)) / 1000.0
	cues.append({"phase": "buffalo_play", "cue_id": "bonus_step_buffalo", "time_sec": play_start, "marker": "buffalo_play"})
	return cues


func _buffalo_fill_ratio(active_bonus: Dictionary) -> float:
	var meter: Dictionary = JsonCoerceScript._copy_dict(active_bonus.get("fill_meter", {}))
	if not meter.is_empty():
		return clampf(float(meter.get("ratio", 0.0)), 0.0, 1.0)
	var locks: Array = JsonCoerceScript._copy_array(active_bonus.get("locks", []))
	var max_cells := maxi(1, int(active_bonus.get("max_cells", maxi(1, locks.size()))))
	return clampf(float(locks.size()) / float(max_cells), 0.0, 1.0)


func _surface_machine_view(machine: Dictionary) -> Dictionary:
	return machine.duplicate(false)


func _slot_surface_spec(payload: Dictionary = {}) -> Dictionary:
	var spec := payload.duplicate(false)
	spec["surface_renderer"] = str(spec.get("surface_renderer", spec.get("renderer", "result")))
	spec["room_focus_size"] = Vector2(960, 540)
	spec["surface_renderer_opaque"] = bool(spec.get("surface_renderer_opaque", true))
	spec["surface_life"] = str(spec.get("surface_life", spec.get("surface_renderer", "result")))
	spec["surface_cast"] = str(spec.get("surface_cast", "none"))
	spec["surface_controls_native"] = bool(spec.get("surface_controls_native", false))
	spec["surface_fixed_price_actions"] = bool(spec.get("surface_fixed_price_actions", false))
	spec["surface_stake_controls_required"] = bool(spec.get("surface_stake_controls_required", true))
	spec["surface_animates_idle"] = bool(spec.get("surface_animates_idle", false))
	spec["surface_realtime_state_refresh"] = bool(spec.get("surface_realtime_state_refresh", false))
	spec["surface_embeds_outcomes"] = bool(spec.get("surface_embeds_outcomes", false))
	spec["surface_suppresses_game_result_burst"] = bool(spec.get("surface_suppresses_game_result_burst", false))
	spec["surface_action_bindings"] = JsonCoerceScript._copy_dict(spec.get("surface_action_bindings", {}))
	spec["native_selected_surface_actions"] = JsonCoerceScript._copy_array(spec.get("native_selected_surface_actions", []))
	if bool(spec.get("surface_animation_channels_normalized", false)):
		spec["surface_animation_channels"] = _copy_array_shallow(spec.get("surface_animation_channels", []))
	else:
		spec["surface_animation_channels"] = GameModule._normalize_surface_animation_channels(spec.get("surface_animation_channels", []))
	spec.erase("surface_animation_channels_normalized")
	spec["surface_audio"] = _copy_dict_shallow(spec.get("surface_audio", {}))
	spec["surface_action_blocks"] = JsonCoerceScript._copy_array(spec.get("surface_action_blocks", []))
	spec["surface_state_labels"] = JsonCoerceScript._copy_array(spec.get("surface_state_labels", []))
	spec["surface_result_display"] = JsonCoerceScript._copy_dict(spec.get("surface_result_display", {}))
	return spec


func _surface_bonus_steps(active_bonus: Dictionary) -> Array:
	if str(active_bonus.get("family", "")) == "pinball":
		return []
	return JsonCoerceScript._copy_array(active_bonus.get("history", []))


func _copy_dict_shallow(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return (value as Dictionary).duplicate(false)


func _copy_array_shallow(value: Variant) -> Array:
	if typeof(value) != TYPE_ARRAY:
		return []
	return (value as Array).duplicate(false)
