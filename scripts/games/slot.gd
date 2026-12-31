class_name SlotGame
extends "res://scripts/games/slots/slot_wagers.gd"


const RendererScript := preload("res://scripts/games/slots/slot_renderer.gd")
const RuntimeScript := preload("res://scripts/core/game_ritual_runtime.gd")
const SELECT_BET_PREFIX := "select_bet_option:"
const SLOT_BONUS_WATCHDOG_ACTION := "slot_bonus_watchdog"
const SLOT_BONUS_WATCHDOG_GRACE_MSEC := 2200
const QUICK_FINISH_MSEC := 220
const SLOT_RITUAL_CONTRACT := "game_ritual/1"
const SLOT_RITUAL_ID := "slot.machine_session"
const SLOT_HANDLE_PULL_GESTURE := "slot_handle_pull_gesture"
const SLOT_HANDLE_MIN_PULL := 36.0

var presentation
var renderer


func setup(p_definition: Dictionary, p_library: ContentLibrary = null) -> void:
	super.setup(p_definition, p_library)
	presentation = PresentationScript.new()
	renderer = RendererScript.new()


func enter(run_state: RunState, environment: Dictionary) -> Dictionary:
	_ensure_machine_state(run_state, environment, run_state.create_rng("slot_enter") if run_state != null else null)
	var result: Dictionary = super.enter(run_state, environment)
	var machine: Dictionary = _read_machine(environment)
	if str(machine.get("type_id", "pinball")) == "pinball":
		renderer.prepare_pinball()
		# Use the same board modifiers as a spin, including explicit zero totals.
		var effects := run_state.item_effect_totals(SLOT_LEGAL_ITEM_EFFECT_KEYS, get_family(), "legal") if run_state != null else {}
		GameModuleRegistry.pinball_family.feature_script.prewarm_board_template(machine, effects)
	result["message"] = "%s %s machine waits." % [
		str(machine.get("type_id", "pinball")).capitalize(),
		str(machine.get("format_id", "classic_3_reel")).replace("_", " "),
	]
	return result


func checkpoint_surface_ui_state(ui_state: Dictionary, _run_state: RunState, environment: Dictionary) -> void:
	_checkpoint_slot(ui_state, environment, false)


func checkpoint_surface_ui_state_for_save(ui_state: Dictionary, _run_state: RunState, environment: Dictionary) -> void:
	_checkpoint_slot(ui_state, environment, true)


func _checkpoint_slot(ui_state: Dictionary, environment: Dictionary, for_save: bool) -> void:
	var stored := _peek_machine(environment)
	var has_animation := not str(stored.get("slot_animation_id", "")).is_empty()
	var save_bonus := for_save and StateScript.active_bonus_incomplete(stored)
	if not has_animation and not save_bonus:
		return
	if _tag_loss_has_pending_authority(stored) or _bonus_recovery_required(stored):
		return
	if has_animation:
		_checkpoint_animation(ui_state, environment, definition_cache.owned_runtime_machine(stored))
	if save_bonus:
		_checkpoint_bonus(environment)


func _checkpoint_animation(ui_state: Dictionary, environment: Dictionary, machine: Dictionary) -> void:
	var runtime_value: Variant = ui_state.get("surface_runtime_status", {})
	var runtime: Dictionary = runtime_value as Dictionary if typeof(runtime_value) == TYPE_DICTIONARY else {}
	var animations_value: Variant = runtime.get("surface_animations", {})
	var animations: Dictionary = animations_value as Dictionary if typeof(animations_value) == TYPE_DICTIONARY else {}
	var spin_value: Variant = animations.get("slot_spin", {})
	var spin: Dictionary = spin_value as Dictionary if typeof(spin_value) == TYPE_DICTIONARY else {}
	var duration_msec := maxi(0, int(machine.get("slot_animation_duration_msec", 0)))
	if str(spin.get("active_id", "")) != str(machine.get("slot_animation_id", "")):
		if machine.has("slot_animation_resume_elapsed_msec") \
				and int(machine.get("slot_animation_resume_elapsed_msec", 0)) >= duration_msec \
				and not StateScript.active_bonus_incomplete(machine) \
				and not str(machine.get("slot_animation_id", "")).begins_with("bonus:"):
			_settle_completed_presentation(machine)
			_write_machine(environment, machine, false)
		return
	var elapsed_msec := maxi(0, int(round(float(spin.get("elapsed", 0.0)) * 1000.0)))
	if bool(spin.get("active", false)) and elapsed_msec < duration_msec:
		machine["slot_animation_resume_elapsed_msec"] = elapsed_msec
	elif StateScript.active_bonus_incomplete(machine) or str(machine.get("slot_animation_id", "")).begins_with("bonus:"):
		# Mark completed finite channels so re-entry cannot restart them.
		machine["slot_animation_resume_elapsed_msec"] = duration_msec
	else:
		_settle_completed_presentation(machine)
	_write_machine(environment, machine, false)


func _checkpoint_bonus(environment: Dictionary) -> void:
	# Animation progress may have replaced the stored machine.
	var machine: Dictionary = _read_machine(environment)
	var projected := BonusRecoveryScript.machine_view(machine, definition)
	var active: Dictionary = projected.get("active_bonus", {}) if typeof(projected.get("active_bonus", {})) == TYPE_DICTIONARY else {}
	if str(active.get("family", "")) != "pinball" or not bool(active.get("active", false)) or bool(active.get("complete", false)):
		return
	var durable: Dictionary = GameModuleRegistry.pinball_family.feature_script.durable_runtime_checkpoint(active)
	if durable.is_empty():
		return
	var saved_active: Dictionary = (machine["active_bonus"] as Dictionary).duplicate(false)
	saved_active[GameModuleRegistry.pinball_family.feature_script.DURABLE_RUNTIME_KEY] = durable
	machine["active_bonus"] = saved_active
	_write_machine(environment, machine, false)


func _settle_completed_presentation(machine: Dictionary) -> void:
	# Feature state, replay data, final grid, classification, and offers remain durable.
	machine.erase("slot_animation_resume_elapsed_msec")
	machine["slot_animation_id"] = ""
	machine["slot_animation_duration_msec"] = 0
	machine["slot_animation_started_msec"] = 0
	machine["slot_animation_plan"] = {}
	machine["last_previous_grid"] = []


func _tag_loss_has_pending_authority(machine: Dictionary) -> bool:
	var active_value: Variant = machine.get("active_bonus", null)
	if typeof(active_value) != TYPE_DICTIONARY or not str((active_value as Dictionary).get("family", "")).is_empty():
		return false
	var projected := BonusRecoveryScript.machine_view(machine, definition)
	var active: Dictionary = projected.get("active_bonus", {}) if typeof(projected.get("active_bonus", {})) == TYPE_DICTIONARY else {}
	if str(active.get("family", "")) != "pinball" or not bool(active.get("active", false)) or bool(active.get("complete", false)):
		return false
	# Preserve the sealed machine context until acceptance.
	var ledger: Dictionary = machine.get(ActionAuthorityScript.LEDGER_KEY, {}) if typeof(machine.get(ActionAuthorityScript.LEDGER_KEY, {})) == TYPE_DICTIONARY else {}
	for key in ["pending_delivery", "pending_recovery_session"]:
		if typeof(ledger.get(key, {})) == TYPE_DICTIONARY and not (ledger.get(key, {}) as Dictionary).is_empty():
			return true
	return machine.has(ActionAuthorityScript.PENDING_APPLY_RECEIPT_KEY)


func surface_realtime_patch_preserves_host_state() -> bool:
	# Presentation may reveal pinball but cannot settle money.
	return true


func foreground_blocks_environment_runtime_during_surface_presentation() -> bool:
	return true


func surface_realtime_uses_lightweight_ui_state() -> bool:
	return true


func surface_realtime_ui_state_keys() -> Array:
	return ["surface_runtime_status"]


func uses_room_focus() -> bool:
	return true


func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var machine: Dictionary = _read_machine(environment)
	if machine.is_empty():
		machine = _ensure_machine_state(run_state, environment, run_state.create_rng("slot_surface") if run_state != null else null)
	var presentation_machine := _saved_checkpoint_presentation_view(machine)
	var surface: Dictionary = presentation.surface_state(presentation_machine, run_state, definition, ui_state)
	if bool(surface.get("slot_bonus_trigger_revealed", false)):
		_commit_bonus_trigger_reveal(environment, machine)
	surface["wager_currency"] = GameModule.presentation_currency_for_game(run_state,get_id(),environment)
	surface["slot_handle_distance"] = float(ui_state.get("slot_handle_distance",0.0))
	var allowed := run_state == null or not run_state.challenge_cheat_actions_disabled()
	if allowed and machine.get("slot_animation_plan", {}).get("spring", {}).has("bell"):
		var effects := _slot_token_heat_effects(run_state, machine)
		surface["slot_nudge_heat"] = HeatScript.preview_token_heat(machine, run_state, definition, environment, effects, false).suspicion_delta
		surface["slot_nudge_miss_heat"] = HeatScript.preview_token_heat(machine, run_state, definition, environment, effects).suspicion_delta
		surface["surface_action_bindings"]["cheat"] = {"action": "slot_nudge", "index": 0}
	surface["slot_eyes"] = Token.eyes(run_state, environment)
	_show_plug(surface, machine, run_state, environment, ui_state)
	surface["ritual_contract"] = SLOT_RITUAL_CONTRACT
	surface["ritual_id"] = SLOT_RITUAL_ID
	surface["ritual_projection"] = _slot_live_ritual_projection(machine, surface, run_state)
	return surface


func embedded_action_view_patch(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var machine := _peek_machine(environment)
	if machine.is_empty():
		return {}
	var patch := surface_state(run_state, environment, ui_state)
	# Build the full surface after sealed replay commits.
	patch["surface_action_realtime_refresh_required"] = true
	patch["surface_action_catalog_key"] = RuntimeScript.canonical_fingerprint({
		"state_key": _machine_state_key(environment),
		"challenge_cheats_disabled": run_state.challenge_cheat_actions_disabled() if run_state != null else false,
		"security_risk_bonus": run_state.security_risk_bonus("cheat") if run_state != null else 0,
		"security_pressure": run_state.security_pressure_label() if run_state != null else "",
		"pit_boss_watch": run_state.pit_boss_watch_status(environment) if run_state != null else {},
		"crew_actions": run_state.crew_play_actions(get_id(), environment) if run_state != null else [],
	})
	var ceiling := run_state.wager_stake_ceiling(maxi(20, run_state.wager_capacity_for_game(get_id(), environment))) if run_state != null else 20
	patch["surface_action_stake_view"] = {
		"stake_floor": 2,
		"stake_ceiling": maxi(2, ceiling),
		"base_stake_ceiling": maxi(2, ceiling),
		"economy_stake_ceiling": maxi(2, ceiling),
		"selected_stake": StateScript.selected_credits(machine),
	}
	return patch


func _slot_live_ritual_projection(machine: Dictionary, surface: Dictionary, run_state: RunState) -> Dictionary:
	var animation_id := str(machine.get("slot_animation_id", ""))
	var feature_active := StateScript.active_bonus_incomplete(machine)
	var phase_id := "bankroll"
	if feature_active:
		phase_id = "feature"
	elif not animation_id.is_empty():
		phase_id = "outcome_staging"
	elif str(machine.get("last_classification", "idle")) != "idle":
		phase_id = "payout_or_handpay"
	var suspicion := run_state.suspicion_level() if run_state != null else 0
	var celebration := str(surface.get("slot_celebration_tier", "none"))
	var result_id := _slot_handpay_result_id(machine)
	var handpay := celebration in ["jackpot", "grand"] and not result_id.is_empty() and str(machine.get("ritual_acknowledged_result_id", "")) != result_id
	var energy_tier := "lockup" if handpay or suspicion >= 70 else "feature" if feature_active or celebration not in ["", "none"] else "engaged" if not animation_id.is_empty() else "quiet"
	var tower_state := "handpay" if handpay else "security" if suspicion >= 50 else "feature" if feature_active else "off"
	var selected_bet := int(surface.get("selected_bet_total_credits", 0))
	var actor_states := {
		"attendant_primary": {"visible": handpay or suspicion >= 50, "behavior": "handpay" if handpay else "security"},
		"neighbour_seats": {"visible": true, "behavior": "reacting" if celebration not in ["", "none"] else "playing", "authority": "none"},
	}
	var object_states := {
		"cabinet_body": {"visual_state": "lockup" if handpay else "feature" if feature_active else "play" if not animation_id.is_empty() else "idle"},
		"cabinet_reels": {"visual_state": "feature" if feature_active else "spinning" if not animation_id.is_empty() else "stopped"},
		"cabinet_button_deck": {"visual_state": "locked" if handpay or feature_active else "pressed" if not animation_id.is_empty() else "ready", "functional_state": "locked" if handpay or feature_active else "enabled"},
		"cabinet_credit_meter": {"visual_state": "ready", "cash_balance": int(surface.get("bankroll", 0)), "machine_credit_ledger": "unavailable"},
		"cabinet_tower_light": {"visual_state": tower_state},
		"cabinet_money_path": {"visual_state": "idle", "functional_state": "locked"},
	}
	return {
		"phase_id": phase_id,
		"cabinet_state": "lockup" if handpay else "feature" if feature_active else "play" if not animation_id.is_empty() else "idle",
		"energy_tier": energy_tier,
		"cash_balance": int(surface.get("bankroll", 0)),
		"machine_credit_ledger_available": false,
		"currency_representability_gap": "W0 direct-bankroll play is authoritative; no machine-credit ledger or conversion boundary exists.",
		"denomination_label": "$%d BET" % selected_bet,
		"tower_state": tower_state,
		"validator_state": "locked" if handpay or not animation_id.is_empty() else "ready",
		"button_state": "locked" if handpay or feature_active else "pressed" if not animation_id.is_empty() else "ready",
		"result_stage": "feature" if feature_active else "reel_stops" if not animation_id.is_empty() else "readout" if phase_id == "payout_or_handpay" else "idle",
		"payout": int(surface.get("slot_payout", 0)),
		"result_id": result_id,
		"acknowledgement_available": handpay and run_state != null,
		"actors": actor_states,
		"scene_objects": object_states,
	}


func _saved_checkpoint_presentation_view(machine: Dictionary) -> Dictionary:
	if not machine.has("slot_animation_resume_elapsed_msec"):
		return machine
	var view := machine.duplicate(true)
	var duration_msec := maxi(0, int(view.get("slot_animation_duration_msec", 0)))
	var elapsed_msec := clampi(int(view.get("slot_animation_resume_elapsed_msec", 0)), 0, duration_msec)
	if elapsed_msec >= duration_msec \
			and not StateScript.active_bonus_incomplete(view) \
			and not str(view.get("slot_animation_id", "")).begins_with("bonus:"):
		_settle_completed_presentation(view)
		return view
	view["slot_animation_resume_offset_msec"] = elapsed_msec
	return view


func surface_realtime_state_patch(run_state: RunState, environment: Dictionary, ui_state: Dictionary, current_surface_state: Dictionary = {}) -> Dictionary:
	# Reuse the immutable machine definition while the reels animate.
	var machine := _peek_machine(environment)
	var patch: Dictionary = presentation.realtime_state_patch(machine, run_state, ui_state, current_surface_state, definition)
	if bool(patch.get("slot_bonus_trigger_revealed", false)):
		_commit_bonus_trigger_reveal(environment, machine)
	var plug := Plug.live(machine)
	if not plug.is_empty():
		patch["cheat_beat"] = Plug.cue(plug, GameModule.deterministic_time_msec(run_state, ui_state))
	return patch


# What the player can do with a Payday Plug, and what the last one shook loose.
func _show_plug(surface: Dictionary, machine: Dictionary, run_state: RunState, environment: Dictionary, ui_state: Dictionary) -> void:
	var plug := Plug.live(machine)
	var held: bool = run_state != null and run_state.inventory.has(Plug.ID)
	surface["slot_plug"] = plug
	# Keep the key on the cabinet so Pacifist can explain the refusal beside it.
	surface["slot_plug_ready"] = held and _plug_machine_block(machine).is_empty()
	surface["slot_plug_pays"] = Plug.pays(StateScript.selected_credits(machine))
	surface["slot_plug_heat"] = Sleight.quote(self, run_state, environment, Plug.HEAT[0]) if held or not plug.is_empty() else 0
	var done: Dictionary = _copy_dict(machine.get("slot_item_state", {})).get("plug_done", {})
	surface["slot_plug_done"] = done
	if not plug.is_empty():
		surface["cheat_beat"] = Plug.cue(plug, GameModule.deterministic_time_msec(run_state, ui_state))
		surface["surface_action_bindings"]["cheat"] = {"action": "slot_plug", "index": 0}
		surface["surface_action_bindings"]["legal"] = {"action": "slot_plug", "index": 0}
	elif not done.is_empty():
		surface["cheat_beat"] = done.beat


func _commit_bonus_trigger_reveal(environment: Dictionary, machine: Dictionary) -> void:
	if bool(machine.get("slot_bonus_trigger_revealed", false)):
		return
	if _tag_loss_has_pending_authority(machine):
		return
	var projected := BonusRecoveryScript.machine_view(machine, definition)
	var active: Dictionary = projected.get("active_bonus", {}) if typeof(projected.get("active_bonus", {})) == TYPE_DICTIONARY else {}
	if str(active.get("family", "")) != "pinball" or not bool(active.get("active", false)) or bool(active.get("complete", false)):
		return
	# This mutation happens exactly once per triggered feature.
	var committed := _read_machine(environment)
	if committed.is_empty():
		return
	committed["slot_bonus_trigger_revealed"] = true
	_write_machine(environment, committed, false)


func draw_surface(surface_canvas, surface_state: Dictionary, _render_context: Dictionary = {}) -> bool:
	return bool(renderer.draw(surface_canvas, surface_state, definition))


func surface_pointer_command(surface_action: String, index: int, phase: String, board_position: Vector2, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if surface_action != SLOT_HANDLE_PULL_GESTURE:
		return {"handled": false}
	var next := ui_state
	if phase == "begin":
		next["slot_handle_active"] = true
		next["slot_handle_origin"] = board_position
		next["slot_handle_distance"] = 0.0
		return GameModule.surface_command({"handled": true, "ui_state": next, "preserve_surface_ui_state": true})
	if phase == "move" and bool(next.get("slot_handle_active", false)):
		var origin: Vector2 = next.get("slot_handle_origin", board_position)
		next["slot_handle_distance"] = maxf(0.0, board_position.y - origin.y)
		return GameModule.surface_command({"handled": true, "ui_state": next, "preserve_surface_ui_state": true})
	if phase in ["cancel", "end"]:
		var end_origin: Vector2 = next.get("slot_handle_origin", board_position)
		var pull_distance := maxf(float(next.get("slot_handle_distance", 0.0)), board_position.y - end_origin.y)
		var pulled := pull_distance >= SLOT_HANDLE_MIN_PULL
		next.erase("slot_handle_active")
		next.erase("slot_handle_origin")
		next.erase("slot_handle_distance")
		if phase == "end" and pulled:
			var command := surface_action_command("slot_spin", index, false, next, run_state, environment)
			command["ui_state"] = next
			command["preserve_surface_ui_state"] = true
			return command
		return GameModule.surface_command({"handled": true, "ui_state": next, "preserve_surface_ui_state": true, "message": "Pull the handle through its full travel to spin."})
	return GameModule.surface_command({"handled": true, "ui_state": next, "preserve_surface_ui_state": true})


func is_cheat_control(action: String, _ui_state: Dictionary, _run_state: RunState, _environment: Dictionary) -> bool:
	return action in ["slot_plug", "slot_nudge", Plug.ID]


func surface_action_command(surface_action: String, index: int, confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if _bonus_recovery_required(_peek_machine(environment)):
		return GameModule.surface_command({"handled": true, "message": BonusRecoveryScript.recovery_message()})
	var machine: Dictionary = _ensure_machine_state(run_state, environment, run_state.create_rng("slot_surface_action") if run_state != null else null)
	if surface_action == "slot_plug":
		var block := "" if not Plug.live(machine).is_empty() else _plug_block(machine, run_state)
		if not block.is_empty():
			return GameModule.surface_command({"handled": true, "message": block})
		return GameModule.surface_command({
			"handled": true, "action_id": Plug.ID, "action_kind": "cheat",
			"direct_resolve": true, "skip_stake_validation": true, "ui_state": ui_state,
			"set_stake": StateScript.selected_credits(machine),
		})
	if not Plug.live(machine).is_empty():
		return GameModule.surface_command({"handled": true, "message": "Trip the plug first."})
	if surface_action in ["slot_spin", "spin", "slot_bonus_launch", "launch", "slot_fast_stop"]:
		var finish := _finish_spin(machine, ui_state, environment)
		if not finish.is_empty():
			return finish
		if surface_action == "slot_fast_stop":
			return GameModule.surface_command({"handled": true})
		if StateScript.buffalo_reels_active(machine):
			surface_action = "slot_bonus_launch"
		elif surface_action in ["launch", "slot_bonus_launch"] and not StateScript.active_bonus_incomplete(machine):
			return GameModule.surface_command({"handled": true})
	if surface_action == "slot_nudge":
		if not Token.can_press(machine, ui_state) or (run_state != null and run_state.challenge_cheat_actions_disabled()):
			return GameModule.surface_command({"handled": true, "message": "Wait for the reel tease."})
		return GameModule.surface_command({
			"handled": true, "action_id": Token.ACTION, "action_kind": "cheat",
			"direct_resolve": true, "skip_stake_validation": true, "ui_state": ui_state,
			"set_stake": int(machine.last_stake_cost),
		})
	if surface_action in ["slot_counterfeit", "counterfeit", "slot_token_drop", "slot_token_cancel"]:
		return GameModule.surface_command({"handled": true})
	if surface_action == "slot_bet" or surface_action.begins_with(SELECT_BET_PREFIX):
		if surface_action == "slot_bet":
			machine = StateScript.set_selected_bet_by_index(machine, index)
		else:
			machine = StateScript.set_selected_bet(machine, surface_action.substr(SELECT_BET_PREFIX.length()))
		_write_machine(environment, machine)
		var stake := StateScript.selected_credits(machine)
		return GameModule.surface_command({
			"handled": true,
			"environment_changed": true,
			"selected_index": index,
			"set_stake": stake,
			"message": "Bet set to $%d." % stake,
		})
	if _is_pinball_direct_bonus_action(surface_action):
		return _surface_bonus_input_command(surface_action, index, ui_state, machine)
	match surface_action:
		"slot_handpay_acknowledge":
			return GameModule.surface_command({
				"handled": true,
				"action_id": "slot_handpay_acknowledge",
				"action_kind": "legal",
				"direct_resolve": true,
				"skip_stake_validation": true,
				"set_stake": 0,
				"message": "Calling the attendant to acknowledge the sealed jackpot result.",
			})
		"spin", "slot_spin":
			return GameModule.surface_command({
				"handled": true,
				"action_id": "spin",
				"action_kind": "legal",
				"resolve": true,
				"selected_index": index,
				"set_stake": StateScript.selected_credits(machine),
				"message": "Spin.",
			})
		"slot_auto_toggle":
			if StateScript.buffalo_reels_active(machine):
				_stop_paid_auto(machine)
				machine["slot_bonus_auto_paused"] = StateScript.auto_enabled(machine)
				_schedule_bonus_auto(machine, ui_state, run_state)
			elif StateScript.auto_enabled(machine):
				_stop_paid_auto(machine)
			elif not StateScript.active_bonus_incomplete(machine):
				machine["slot_autoplay_active"] = true
				machine["slot_autoplay_next_msec"] = _slot_autoplay_next_msec(machine, ui_state, run_state)
			_write_machine(environment, machine, false)
			return GameModule.surface_command({
				"handled": true,
				"environment_changed": true,
				"message": "Autoplay on." if StateScript.auto_enabled(machine) else "Autoplay off.",
			})
		"launch", "left", "right", "soft", "hard", "power_down", "power_up", "both", "slot_bonus_launch", "slot_bonus_left", "slot_bonus_right", "slot_bonus_power_down", "slot_bonus_power_up", "slot_bonus_soft", "slot_bonus_hard", "slot_bonus_both":
			return _surface_bonus_input_command(_normalize_bonus_action(surface_action), index, ui_state, machine)
	return {"handled": false}


func _finish_spin(machine: Dictionary, ui_state: Dictionary, environment: Dictionary) -> Dictionary:
	var spin: Dictionary = ui_state.get("surface_runtime_status", {}).get("surface_animations", {}).get("slot_spin", {})
	var id := str(machine.get("slot_animation_id", ""))
	if id.is_empty() or spin.get("active_id") != id:
		return {}
	var target := _slot_spin_reveal_msec(machine.get("slot_animation_plan", {}))
	if id.begins_with("bonus:") and machine.get("type_id") == "buffalo":
		target = int(machine.get("slot_animation_duration_msec", 0))
	var remaining := target - roundi(float(spin.get("elapsed", 0.0)) * 1000.0)
	if remaining <= 0:
		return {}
	var duration := mini(QUICK_FINISH_MSEC, remaining)
	var timer := "slot_bonus_auto_next_msec" if StateScript.buffalo_reels_active(machine) else "slot_autoplay_next_msec"
	var deadline := int(machine.get(timer, 0))
	if deadline > 0 and StateScript.auto_enabled(machine):
		var hold := _bonus_readout_msec(machine, SLOT_AUTOPLAY_LOSS_HOLD_MSEC)
		machine[timer] = mini(deadline, _surface_timing_msec(ui_state) + duration + hold)
		_write_machine(environment, machine, false)
	# No resolution or second wager. Advance the original animation, including
	# its sound cues, checkpoints and any pending feature handoff.
	return GameModule.surface_command({
		"handled": true,
		"surface_state_patch": {"surface_finish_animation": {
			"id": "slot_spin", "active_id": id, "target_msec": target, "duration_msec": duration,
		}},
	})


func _surface_bonus_input_command(action_id: String, index: int, ui_state: Dictionary, machine: Dictionary) -> Dictionary:
	var active: Variant = BonusRecoveryScript.machine_view(machine, definition).get("active_bonus")
	return GameModule.surface_command({
		"handled": true,
		"action_id": action_id,
		"action_kind": "bonus",
		"direct_resolve": true,
		"skip_stake_validation": true,
		"preserve_surface_ui_state": true,
		"selected_index": index,
		# Use the host’s frame clock for realtime physics.
		"ui_state": ui_state if active is Dictionary and str(active.get("family", "")) == "pinball" else {},
		"message": "Bonus input.",
	})


func surface_moving_state() -> PackedStringArray:
	return ["slot_active_bonus", "slot_feature_scene", "slot_bonus_total", "surface_audio"]


func surface_uses_auto_tick() -> bool:
	return true


func surface_needs_auto_tick(ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> bool:
	var machine := _peek_machine(environment)
	# Only a live bonus can need an automatic step with paid autoplay off.
	if not bool(machine.get("slot_autoplay_active", false)) and not StateScript.active_bonus_incomplete(machine):
		return false
	machine = BonusRecoveryScript.machine_view(machine, definition)
	if BonusRecoveryScript.recovery_required(machine, definition):
		return false
	var buffalo_bonus_action := _buffalo_bonus_auto_action(machine)
	if not buffalo_bonus_action.is_empty():
		var bonus_surface_time := _surface_timing_msec(ui_state)
		var next_msec := int(machine.get("slot_bonus_auto_next_msec", 0))
		return bonus_surface_time <= 0 or next_msec <= 0 or bonus_surface_time >= next_msec
	var watchdog: Dictionary = _slot_bonus_watchdog_status(machine, ui_state)
	if bool(watchdog.get("needs_tick", false)):
		return true
	var surface_time := _surface_timing_msec(ui_state)
	if machine.is_empty() or not bool(machine.get("slot_autoplay_active", false)):
		return false
	var next_msec := int(machine.get("slot_autoplay_next_msec", 0))
	return surface_time <= 0 or next_msec <= 0 or surface_time >= next_msec


func surface_auto_action_uses_lightweight_ui_state() -> bool:
	return true


func surface_auto_action_command(ui_state: Dictionary, _run_state: RunState, environment: Dictionary, _surface_status: Dictionary = {}) -> Dictionary:
	var machine := BonusRecoveryScript.machine_view(_query_machine(_run_state, environment, "slot_auto_action"), definition)
	if BonusRecoveryScript.recovery_required(machine, definition):
		return {"handled": false}
	if machine.is_empty():
		return {"handled": false}
	var surface_time := _surface_timing_msec(ui_state)
	var buffalo_bonus_action := _buffalo_bonus_auto_action(machine)
	if not buffalo_bonus_action.is_empty():
		if surface_time <= 0:
			surface_time = Time.get_ticks_msec()
		var next_msec := int(machine.get("slot_bonus_auto_next_msec", 0))
		if next_msec <= 0:
			machine = _read_machine(environment)
			machine["slot_bonus_auto_next_msec"] = surface_time + _slot_bonus_auto_delay_msec(machine)
			_write_machine(environment, machine)
			return GameModule.surface_command({
				"handled": true,
				"environment_changed": true,
				"message": "Buffalo feature reels are winding up.",
			})
		if surface_time < next_msec:
			return {"handled": false}
		return GameModule.surface_command({
			"handled": true,
			"action_id": buffalo_bonus_action,
			"action_kind": "bonus",
			"direct_resolve": true,
			"skip_stake_validation": true,
			"preserve_surface_ui_state": true,
			"ui_state": {
				"surface_time_msec": int(ui_state.get("surface_time_msec", surface_time)),
				"drunk_scaled_surface_time_msec": surface_time,
			},
			"message": "Buffalo feature auto spin.",
		})
	var watchdog: Dictionary = _slot_bonus_watchdog_status(machine, ui_state)
	if bool(watchdog.get("needs_seed", false)):
		if surface_time <= 0:
			surface_time = Time.get_ticks_msec()
		machine = _read_machine(environment)
		machine["slot_bonus_watchdog_since_msec"] = surface_time
		_write_machine(environment, machine)
		return GameModule.surface_command({
			"handled": true,
			"environment_changed": true,
			"message": "Bonus recovery check armed.",
		})
	if bool(watchdog.get("due", false)):
		if surface_time <= 0:
			surface_time = Time.get_ticks_msec()
		return GameModule.surface_command({
			"handled": true,
			"action_id": SLOT_BONUS_WATCHDOG_ACTION,
			"action_kind": "bonus",
			"direct_resolve": true,
			"skip_stake_validation": true,
			"preserve_surface_ui_state": true,
			"ui_state": {
				"surface_time_msec": int(ui_state.get("surface_time_msec", surface_time)),
				"drunk_scaled_surface_time_msec": surface_time,
			},
			"message": "Bonus recovery tick.",
		})
	if StateScript.active_bonus_incomplete(machine):
		if not bool(machine.get("slot_autoplay_active", false)):
			return {"handled": false}
		var paused_family := _slot_active_bonus_family(machine)
		machine = _read_machine(environment)
		machine["slot_autoplay_active"] = false
		machine["slot_autoplay_next_msec"] = 0
		_write_machine(environment, machine)
		return GameModule.surface_command({
			"handled": true,
			"environment_changed": true,
			"message": "Autoplay paused for %s bonus." % paused_family.capitalize(),
		})
	# Recheck the timer so stale callers cannot batch spins.
	if not bool(machine.get("slot_autoplay_active", false)):
		return {"handled": false}
	if surface_time <= 0:
		surface_time = Time.get_ticks_msec()
	var autoplay_next_msec := int(machine.get("slot_autoplay_next_msec", 0))
	if autoplay_next_msec <= 0:
		machine = _read_machine(environment)
		machine["slot_autoplay_next_msec"] = surface_time + _slot_autoplay_delay_msec(machine)
		_write_machine(environment, machine)
		return GameModule.surface_command({
			"handled": true,
			"environment_changed": true,
			"message": "Autoplay reels are winding up.",
		})
	if surface_time < autoplay_next_msec:
		return {"handled": false}
	# Stop unaffordable Auto before sealing a spin.
	var wager_cost := wager_cost_for_context("spin", 0, _run_state, environment, ui_state)
	var capacity := _run_state.wager_capacity_for_game(get_id(), environment) if _run_state != null else 0
	var guaranteed_return := minimum_wager_return_for_context("spin", 0, wager_cost, _run_state, environment, ui_state) if wager_cost == capacity else 0
	if wager_cost > 0 and (wager_cost > capacity or capacity - wager_cost + guaranteed_return <= 0):
		machine = _read_machine(environment)
		machine["slot_autoplay_active"] = false
		machine["slot_autoplay_next_msec"] = 0
		_write_machine(environment, machine)
		return GameModule.surface_command({
			"handled": true,
			"environment_changed": true,
			"request_wager_confirmation": wager_cost <= capacity,
			"wager_confirmation_action_id": "spin",
			"wager_confirmation_stake": StateScript.selected_credits(machine),
			"message": "Autoplay paused for all-in confirmation." if wager_cost <= capacity else "Autoplay paused. Choose a smaller bet to keep playing.",
		})
	return GameModule.surface_command({
		"handled": true,
		"action_id": "spin",
		"action_kind": "legal",
		"direct_resolve": true,
		"ui_state": {
			"surface_time_msec": int(ui_state.get("surface_time_msec", surface_time)),
			"drunk_scaled_surface_time_msec": surface_time,
		},
		"set_stake": StateScript.selected_credits(machine),
		"message": "Autoplay spin.",
	})


func surface_pause_repeating_action_for_confirmation(_ui_state: Dictionary, _run_state: RunState, environment: Dictionary) -> Dictionary:
	var machine: Dictionary = _read_machine(environment)
	if machine.is_empty() or not bool(machine.get("slot_autoplay_active", false)):
		return {"handled": false}
	machine["slot_autoplay_active"] = false
	machine["slot_autoplay_next_msec"] = 0
	_write_machine(environment, machine)
	return GameModule.surface_command({
		"handled": true,
		"environment_changed": true,
		"message": "Autoplay paused for all-in confirmation.",
	})


func _normalize_bonus_action(action_id: String) -> String:
	match action_id:
		"launch":
			return "slot_bonus_launch"
		"left":
			return "slot_bonus_left"
		"right":
			return "slot_bonus_right"
		"power_down", "soft", "slot_bonus_soft":
			return "slot_bonus_power_down"
		"power_up", "hard", "slot_bonus_hard":
			return "slot_bonus_power_up"
		"both":
			return "slot_bonus_both"
		_:
			return action_id


func _is_pinball_direct_bonus_action(action_id: String) -> bool:
	return action_id.begins_with("slot_bonus_aim_") or action_id.begins_with("slot_bonus_start_") or action_id.begins_with("slot_bonus_power_")


func _slot_bonus_watchdog_status(machine: Dictionary, ui_state: Dictionary) -> Dictionary:
	var active: Dictionary = machine.get("active_bonus", {})
	var status := {
		"eligible": false,
		"needs_seed": false,
		"due": false,
		"needs_tick": false,
	}
	if active.is_empty() or not bool(active.get("active", false)) or bool(active.get("complete", false)):
		return status
	if not _slot_bonus_has_no_live_work(active, ui_state):
		return status
	if _slot_bonus_completion_animation_pending(machine, ui_state):
		return status
	status["eligible"] = true
	if str(active.get("family", "")) == "pinball":
		status["due"] = true
		status["needs_tick"] = true
		return status
	var surface_time := _surface_timing_msec(ui_state)
	var since_msec := maxi(0, int(machine.get("slot_bonus_watchdog_since_msec", 0)))
	if surface_time <= 0 or since_msec <= 0 or surface_time < since_msec:
		status["needs_seed"] = true
		status["needs_tick"] = true
		return status
	if surface_time - since_msec >= SLOT_BONUS_WATCHDOG_GRACE_MSEC:
		status["due"] = true
		status["needs_tick"] = true
	return status


func _slot_bonus_completion_animation_pending(machine: Dictionary, ui_state: Dictionary) -> bool:
	if not str(machine.get("slot_animation_id", "")).begins_with("bonus:"):
		return false
	var surface_time := _surface_timing_msec(ui_state)
	if surface_time <= 0:
		return false
	var plan: Dictionary = _copy_dict(machine.get("slot_animation_plan", {}))
	var duration := maxi(maxi(0, int(machine.get("slot_animation_duration_msec", 0))), int(plan.get("duration_msec", 0)))
	duration = maxi(duration, int(plan.get("feature_duration_msec", 0)))
	return surface_time <= duration
