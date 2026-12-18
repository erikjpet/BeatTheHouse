extends RefCounted

const TICKET_CASHIERS := {
	"pull_tabs": {"hook_id": "ticket_redeemer", "action_id": "redeem_pull_tab_winners"},
	"scratch_tickets": {"hook_id": "scratch_ticket_clerk", "action_id": "redeem_scratch_winners"},
}

var app: FoundationMain
var _rourke_resolution_generation := 0


func _init(scene: FoundationMain) -> void:
	app = scene


func select_game_action(action_id: String, action_kind: String, input_route_guarded: bool = false, refresh_presentation: bool = true) -> void:
	if app.current_game == null:
		app._show_message("Enter a game before choosing an action.")
		return
	if app._deferred_embedded_refresh_blocks_current_surface_input():
		app.deferred_embedded_refresh_blocked_surface_input_count += 1
		return
	if not input_route_guarded and app.input_policy.guard_player_input_route(false, "game_action:%s" % action_id):
		return
	var action := app._available_game_action(action_id, action_kind)
	if action.is_empty():
		app._show_message("That move is closed from here. Pick a lit action on the table.")
		return
	app.selected_action_id = str(action.get("id", ""))
	app.selected_action_kind = action_kind
	app.selected_action_label = app._action_label(action)
	app._set_current_screen(FoundationMain.SCREEN_GAME)
	app._show_message("Selected %s action: %s." % [_action_kind_label(action_kind), app.selected_action_label])
	if refresh_presentation:
		app._refresh_after_game_selection()


func on_game_surface_action(action: String, index: int, confirm_requested: bool = false) -> void:
	if app.current_game != null and app.current_game.get_id()=="scratch_tickets" and action in ["open_inventory_scratch","scratch_wait"]:
		if app.input_policy.guard_blocking_decision_or_transition(): return
		if action=="open_inventory_scratch": app.ticket_desk.open_inventory(false)
		else: app.cabinet_entry.back_to_environment()
		return
	if app.current_game == null:
		app._show_message("Choose a game first.")
		app._refresh()
		return
	if action != "surface_back" and app._deferred_embedded_refresh_blocks_current_surface_input():
		app.deferred_embedded_refresh_blocked_surface_input_count += 1
		return
	if action == "cash_in_tickets":
		var game_id := app.current_game.get_id()
		if app.current_screen == FoundationMain.SCREEN_GAME and TICKET_CASHIERS.has(game_id):
			var cashier: Dictionary = TICKET_CASHIERS[game_id]
			var action_id := "cash_cabinet_winners" if game_id == "scratch_tickets" else str(cashier.action_id)
			app.transactions.use_game_environment_hook(game_id, cashier.hook_id, action_id, true)
		return
	if app.input_policy.guard_player_input_route(false, action):
		return
	if action == "surface_back":
		app.cabinet_entry.back_to_environment()
		return
	if _surface_action_uses_game_binding(action):
		var bound_action := _current_game_bound_surface_action(action, index)
		if str(bound_action.get("action", action)) != action or int(bound_action.get("index", index)) != index:
			if handle_module_surface_action(str(bound_action.get("action", action)), int(bound_action.get("index", index)), confirm_requested, true):
				return
	match action:
		"surface_stake_down":
			_adjust_surface_stake(-1, true)
			return
		"surface_stake_up":
			_adjust_surface_stake(1, true)
			return
		"surface_stake_max":
			_set_surface_stake_to_bound("max", true)
			return
	if handle_module_surface_action(action, index, confirm_requested, true):
		return
	match action:
		"surface_legal":
			if _select_or_resolve_surface_game_action("legal", index, confirm_requested, true):
				return
		"surface_cheat":
			if _select_or_resolve_surface_game_action("cheat", index, confirm_requested, true):
				return
	if app.game_surface_canvas != null:
		app.game_surface_canvas.set_selected_index(index)
	app._show_message("That part of the game is only visual right now.")
	app._refresh()


func _surface_action_uses_game_binding(action: String) -> bool:
	return action == "surface_legal" \
		or action == "surface_cheat" \
		or action == "surface_stake_down" \
		or action == "surface_stake_up" \
		or action == "surface_stake_max"


func _current_game_bound_surface_action(action: String, index: int) -> Dictionary:
	if app.current_game == null or app.run_state == null:
		return {"action": action, "index": index}
	var surface_state: Dictionary = {}
	if app.game_surface_canvas != null:
		var rendered_state: Dictionary = app.game_surface_canvas.realtime_surface_state()
		if str(rendered_state.get("game_id", "")) == app.current_game.get_id():
			surface_state = rendered_state
	if surface_state.is_empty():
		surface_state = app.current_game.surface_state(app.run_state, app.run_state.current_environment, app._current_game_surface_ui_state())
	var bindings: Dictionary = surface_state.get("surface_action_bindings", {}) if typeof(surface_state.get("surface_action_bindings", {})) == TYPE_DICTIONARY else {}
	var binding_value: Variant = bindings.get(action, {})
	if typeof(binding_value) != TYPE_DICTIONARY or (binding_value as Dictionary).is_empty():
		return {"action": action, "index": index}
	var binding: Dictionary = binding_value
	var resolved_action := str(binding.get("action", action))
	if resolved_action.is_empty():
		resolved_action = action
	return {
		"action": resolved_action,
		"index": int(binding.get("index", index)),
	}


func on_game_surface_pointer_action(action: String, index: int, phase: String, board_position: Vector2) -> void:
	var notify_coach := phase != "move"
	if app._deferred_embedded_refresh_blocks_current_surface_input():
		app.deferred_embedded_refresh_blocked_surface_input_count += 1
		return
	if app.current_game == null or app.input_policy.guard_player_input_route(false, action, notify_coach):
		return
	var lightweight_state := app.current_game.surface_pointer_uses_lightweight_ui_state(action)
	var ui_state := app.game_surface_ui_state.duplicate(false) if lightweight_state else app._current_game_surface_ui_state()
	ui_state["selected_action_id"] = app.selected_action_id
	ui_state["selected_action_kind"] = app.selected_action_kind
	ui_state["selected_stake"] = int(app.game_surface_ui_state.get("selected_stake", app.selected_stake)) if lightweight_state else app._current_selected_stake()
	var provider_contract: Dictionary = app.action_authority_contract if app._current_game_uses_action_authority() else {}
	var command: Dictionary
	if bool(provider_contract.get("host_pointer_intent", false)):
		command = app._sealed_action_host_pointer_intent(action, index, phase, board_position, ui_state)
	else:
		command = app.current_game.surface_pointer_command(action, index, phase, board_position, ui_state, app.run_state, app.run_state.current_environment)
	var surface_intent_key := str(provider_contract.get("surface_intent_key", ""))
	var surface_intent_index_key := str(provider_contract.get("surface_intent_index_key", ""))
	if not surface_intent_key.is_empty() and command.has(surface_intent_key):
		command = app._sealed_action_host_surface_intent(
			str(command.get(surface_intent_key, "")),
			int(command.get(surface_intent_index_key, index)),
			false,
			app._current_game_surface_input_time_msec()
		)
	command["_resolved_surface_ui_state"] = ui_state
	apply_surface_command(command, index, false, notify_coach, true)


func handle_module_surface_action(action: String, index: int, confirm_requested: bool, input_route_guarded: bool = false) -> bool:
	if app.current_game == null:
		return false
	var debug_coin_pusher_outer := bool(app.game_surface_ui_state.get("coin_pusher_debug_profile_stages", false))
	var debug_outer_started_usec := Time.get_ticks_usec() if debug_coin_pusher_outer else 0
	var debug_outer_stage_started_usec := debug_outer_started_usec
	var ui_state: Dictionary = {}
	if app.current_game.surface_action_uses_lightweight_ui_state(action):
		for key_value in app.current_game.surface_action_ui_state_keys():
			var key := str(key_value)
			if not key.is_empty() and app.game_surface_ui_state.has(key):
				ui_state[key] = app.game_surface_ui_state[key]
	else:
		ui_state = app._current_game_surface_ui_state()
	var debug_outer_ui_state_usec := Time.get_ticks_usec() - debug_outer_stage_started_usec if debug_coin_pusher_outer else 0
	ui_state["selected_action_id"] = app.selected_action_id
	ui_state["selected_action_kind"] = app.selected_action_kind
	ui_state["selected_stake"] = app._current_selected_stake()
	debug_outer_stage_started_usec = Time.get_ticks_usec() if debug_coin_pusher_outer else 0
	var preflight_actions_value: Variant = app.action_authority_contract.get("player_wager_preflight_actions", {})
	if typeof(preflight_actions_value) == TYPE_DICTIONARY:
		var preflight_action_id := str((preflight_actions_value as Dictionary).get(action, ""))
		if not preflight_action_id.is_empty():
			var preflight_cost := app.current_game.wager_cost_for_context(preflight_action_id, app._current_selected_stake(), app.run_state, app.run_state.current_environment, ui_state)
			var player_funding_preview := app.run_state.preview_grand_casino_wager_funding(app.current_game.get_id(), preflight_cost, app.run_state.current_environment)
			if not bool(player_funding_preview.get("ok", false)):
				app._show_message(str(player_funding_preview.get("message", "You do not have enough bankroll for that wager.")))
				app._refresh()
				return true
	var command: Dictionary
	if app._current_game_uses_action_authority():
		command = app._sealed_action_host_surface_intent(action, index, confirm_requested, app._current_game_surface_input_time_msec())
	else:
		command = app.current_game.surface_action_command(action, index, confirm_requested, ui_state, app.run_state, app.run_state.current_environment)
	var debug_outer_command_usec := Time.get_ticks_usec() - debug_outer_stage_started_usec if debug_coin_pusher_outer else 0
	command["_resolved_surface_ui_state"] = ui_state
	debug_outer_stage_started_usec = Time.get_ticks_usec() if debug_coin_pusher_outer else 0
	var handled := apply_surface_command(command, index, confirm_requested, true, input_route_guarded)
	if debug_coin_pusher_outer and typeof(app.last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY:
		var debug_host_timing: Dictionary = app.last_game_result.get("coin_pusher_debug_host_timing_usec", {})
		debug_host_timing["outer_ui_state"] = debug_outer_ui_state_usec
		debug_host_timing["outer_surface_command"] = debug_outer_command_usec
		debug_host_timing["outer_apply_command"] = Time.get_ticks_usec() - debug_outer_stage_started_usec
		debug_host_timing["outer_total"] = Time.get_ticks_usec() - debug_outer_started_usec
	return handled


func apply_surface_command(command: Dictionary, index: int = -1, confirm_requested: bool = false, notify_coach: bool = true, input_route_guarded: bool = false) -> bool:
	if command.is_empty() or not bool(command.get("handled", false)):
		return false
	if app._deferred_embedded_refresh_blocks_current_surface_input():
		app.deferred_embedded_refresh_blocked_surface_input_count += 1
		return true
	if not app.game_surface_auto_resolving and not input_route_guarded and app.input_policy.guard_player_input_route(false, "ui:any", notify_coach):
		return true
	if not app._rourke_resolution_dispatch_active and _rourke_resolution_uses_frames(command):
		_begin_rourke_resolution(command, index, confirm_requested, notify_coach)
		return true
	var preference_patch_value: Variant = command.get("surface_ui_preference_patch", {})
	if command.has("surface_ui_preference_patch") and typeof(preference_patch_value) == TYPE_DICTIONARY:
		var merged_preferences := app.game_surface_ui_state.duplicate(false)
		for preference_key in (preference_patch_value as Dictionary).keys():
			merged_preferences[preference_key] = (preference_patch_value as Dictionary)[preference_key]
		app._store_current_game_surface_ui_state(merged_preferences, false)
	elif command.has("ui_state") and typeof(command.get("ui_state")) == TYPE_DICTIONARY:
		var command_ui_state: Dictionary = command.get("ui_state", {})
		if not command_ui_state.is_empty():
			app._store_current_game_surface_ui_state(command_ui_state, not bool(command.get("surface_transient", false)))
	if command.has("selected_index") and app.game_surface_canvas != null:
		app.game_surface_canvas.set_selected_index(int(command.get("selected_index", index)))
	var direct_resolve := bool(command.get("direct_resolve", false))
	var skip_stake_validation := bool(command.get("skip_stake_validation", false))
	var direct_stake_override := int(command.get("set_stake", 0)) if direct_resolve and command.has("set_stake") else 0
	if command.has("stake_multiplier"):
		var multiplied_stake := app._current_selected_stake() * int(command.get("stake_multiplier", 1))
		set_selected_stake(multiplied_stake, true)
	if command.has("set_stake") and not direct_resolve:
		set_selected_stake(int(command.get("set_stake", 0)), true)
	_play_surface_command_audio(command, index)
	var environment_changed := bool(command.get("environment_changed", false))
	if bool(command.get("request_wager_confirmation", false)):
		var confirmation_action_id := str(command.get("wager_confirmation_action_id", ""))
		var confirmation_stake := int(command.get("wager_confirmation_stake", 0))
		var confirmation_cost := app.wager_gate.wager_cost_for_action(confirmation_action_id, confirmation_stake)
		if environment_changed:
			app.autosaves.save_run("Autosaved.")
		app._refresh()
		if app.wager_gate.wager_needs_final_bankroll_confirmation(app.current_game, confirmation_action_id, confirmation_stake, confirmation_cost):
			app.wager_gate.show_wager_confirmation_popup(confirmation_action_id, confirmation_stake, confirmation_cost, false, false)
			app.pending_slot_auto_wager_context = {
				"run": app.run_state, "game": app.current_game,
				"environment_id": str(app.run_state.current_environment.get("id", "")),
				"state_key": app.current_game_state_key, "session": app.game_surface_session_generation,
				"bankroll": app.run_state.bankroll, "cost": confirmation_cost,
			}
		return true
	var action_id := str(command.get("action_id", ""))
	var action_kind := str(command.get("action_kind", ""))
	var resolved_surface_ui_state := _surface_command_resolution_ui_state(command)
	var authority_delivery: Dictionary = (command.get("_sealed_action_host_delivery", {}) as Dictionary).duplicate(true)
	var authority_prepared: Dictionary = (command.get("_sealed_action_host_prepared", {}) as Dictionary).duplicate(false) if typeof(command.get("_sealed_action_host_prepared", {})) == TYPE_DICTIONARY else {}
	if direct_resolve and not action_id.is_empty():
		resolve_game_action(action_id, skip_stake_validation, bool(command.get("preserve_surface_ui_state", false)), false, resolved_surface_ui_state, true, direct_stake_override, authority_delivery, authority_prepared)
		return true
	if not action_id.is_empty() and not action_kind.is_empty():
		var already_selected := app.selected_action_id == action_id and app.selected_action_kind == action_kind
		var resolves_now := bool(command.get("resolve", false)) or confirm_requested or already_selected
		if not already_selected:
			var selection_patch: Variant = command.get("surface_state_patch", {})
			var has_selection_patch := typeof(selection_patch) == TYPE_DICTIONARY and not (selection_patch as Dictionary).is_empty()
			var prepared_settlement := resolves_now and skip_stake_validation \
				and action_id != "deal_baccarat" and not authority_prepared.is_empty() and not authority_delivery.is_empty() \
				and app.run_state != null and not app.run_state.is_tutorial_run()
			select_game_action(action_id, action_kind, true, not has_selection_patch and not prepared_settlement)
		if resolves_now:
			resolve_game_action(action_id, skip_stake_validation, bool(command.get("preserve_surface_ui_state", false)), false, resolved_surface_ui_state, true, 0, authority_delivery, authority_prepared)
			return true
	elif command.has("message"):
		app._show_message(str(command.get("message", "")))
	var surface_patch_value: Variant = command.get("surface_state_patch", {})
	if typeof(surface_patch_value) == TYPE_DICTIONARY and not (surface_patch_value as Dictionary).is_empty() and app.game_surface_canvas != null:
		app.game_surface_canvas.apply_surface_state_patch(surface_patch_value as Dictionary)
		if app.run_state != null and app.run_state.is_tutorial_run():
			app.coach_guidance.defer_boundary_refresh()
		return true
	if environment_changed:
		app.autosaves.save_run("Autosaved.")
	app._refresh()
	return true


func _rourke_resolution_uses_frames(command: Dictionary) -> bool:
	if app.current_game == null or not app.is_inside_tree():
		return false
	var predicate := StringName(app.action_authority_contract.get("prepared_surface_direct_resolve_predicate_method", &""))
	return bool(command.get("direct_resolve", false)) and command.has("_sealed_action_host_prepared") \
		and not predicate.is_empty() and app.current_game.has_method(predicate) \
		and bool(app.current_game.call(predicate, app.run_state, str(command.get("action_id", ""))))


func _begin_rourke_resolution(command: Dictionary, index: int, confirm_requested: bool, notify_coach: bool) -> void:
	if not app._rourke_resolution.is_empty():
		return
	_rourke_resolution_generation += 1
	app._rourke_resolution = {"step": 0, "generation": _rourke_resolution_generation,
		"last_step_frame": Engine.get_process_frames(), "command": command.duplicate(false),
		"run": app.run_state, "game": app.current_game, "state_key": app.current_game_state_key,
		"index": index, "confirm": confirm_requested, "notify_coach": notify_coach}
	app._show_message("Settling hand...")
	app.get_tree().process_frame.connect(Callable(app, "_advance_rourke_resolution").bind(true, _rourke_resolution_generation), CONNECT_ONE_SHOT)


func advance_rourke_resolution(schedule_next: bool = true, generation: int = -1) -> void:
	if app._rourke_resolution.is_empty() or (generation >= 0 and generation != int(app._rourke_resolution.get("generation", -1))):
		return
	var transaction := app._rourke_resolution
	var step := int(transaction["step"])
	if transaction.get("run") != app.run_state or (step <= 5 and (transaction.get("game") != app.current_game or str(transaction.get("state_key", "")) != app.current_game_state_key)):
		_end_rourke_resolution()
		return
	if schedule_next and int(transaction.get("last_step_frame", -1)) == Engine.get_process_frames():
		app.get_tree().process_frame.connect(Callable(app, "_advance_rourke_resolution").bind(true, int(transaction["generation"])), CONNECT_ONE_SHOT)
		return
	transaction["last_step_frame"] = Engine.get_process_frames()
	app._rourke_resolution_dispatch_active = true
	match step:
		0:
			var command: Dictionary = transaction["command"]
			var delivery: Dictionary = command.get("_sealed_action_host_delivery", {})
			var authority: Dictionary = app._sealed_action_host.begin_rourke_owned_resolution(str(command.get("action_id", "")),
				int(delivery.get("stake", 0)), delivery, command.get("_sealed_action_host_prepared", {}))
			if not authority.has("owned_step"):
				transaction["result"] = authority
				transaction["step"] = 5
			else:
				transaction["authority"] = authority
				transaction["step"] = 1
		1, 2, 3:
			var result: Dictionary = app._sealed_action_host.advance_rourke_owned_resolution(transaction["authority"])
			if result.is_empty(): transaction["step"] = step + 1
			else:
				transaction["result"] = result
				transaction["step"] = 5
		4:
			var command: Dictionary = transaction["command"]
			var delivery: Dictionary = command.get("_sealed_action_host_delivery", {})
			var context: Dictionary = app._sealed_action_host._sealed_action_host_trusted_context(app.run_state, int(delivery.get("stake", 0)), str(command.get("action_id", "")))
			if FoundationMain.GameRitualRuntimeScript.canonical_fingerprint(context) != str(delivery.get("trusted_context_fingerprint", "")):
				transaction["result"] = app._sealed_action_host_rejection("stale_boundary", "Rourke state changed while the hand was pending.")
			else:
				transaction["result"] = app._sealed_action_host_resolve_intent(str(command.get("action_id", "")), int(delivery.get("stake", 0)), delivery, command.get("_sealed_action_host_prepared", {}))
			transaction["step"] = 5
		5:
			apply_surface_command(transaction["command"], int(transaction["index"]), bool(transaction["confirm"]), bool(transaction["notify_coach"]), true)
			transaction["step"] = 6
		6:
			if transaction.has("terminal_profile_result"):
				app.run_ending.record_profile_run_result_once(transaction["terminal_profile_result"])
			transaction["step"] = 7
		7:
			if bool(transaction.get("terminal_presentation_pending", false)):
				if app.terminal_game_result_presentation.is_empty():
					app.run_ending.present_terminal_run_screen()
			elif bool(transaction.get("refresh_requested", false)):
				app._finish_foundation_refresh()
			transaction["step"] = 8
		8:
			_end_rourke_resolution()
			return
	app._rourke_resolution_dispatch_active = false
	if schedule_next:
		app.get_tree().process_frame.connect(Callable(app, "_advance_rourke_resolution").bind(true, int(transaction["generation"])), CONNECT_ONE_SHOT)


func _end_rourke_resolution() -> void:
	clear_pending_rourke_terminal_surface()
	app._rourke_resolution = {}
	app._rourke_resolution_dispatch_active = false
	app.input_policy.sync_simulation_pause_owners()
	app.inventory_ui.request_crystal_ball_refresh()


func clear_pending_rourke_terminal_surface() -> void:
	if not bool(app._rourke_resolution.get("terminal_surface_cleanup_pending", false)):
		return
	app._rourke_resolution.erase("terminal_surface_cleanup_pending")
	if app.game_surface_canvas != null:
		app.game_surface_canvas.clear_runtime_state()


func drain_rourke_resolution() -> void:
	if app._rourke_resolution_dispatch_active:
		return
	for _step in range(9):
		if app._rourke_resolution.is_empty():
			return
		advance_rourke_resolution(false)


func cancel_rourke_resolution(refresh_view: bool = true) -> bool:
	if app._rourke_resolution.is_empty():
		return true
	if bool(app._rourke_resolution.get("result", {}).get(app.ActionAuthorityScript.HOST_COMMITTED_KEY, false)):
		if refresh_view: drain_rourke_resolution()
		else: _end_rourke_resolution()
		return false
	if app._rourke_resolution.get("run") != app.run_state or app._rourke_resolution.get("game") != app.current_game:
		_end_rourke_resolution()
		return true
	var recovered := app._sealed_action_host_rollback_pending_delivery()
	if not bool(recovered.get("ok", false)):
		return false
	if typeof(recovered.get("ui_state")) == TYPE_DICTIONARY:
		app._store_current_game_surface_ui_state(recovered["ui_state"])
	_end_rourke_resolution()
	if refresh_view: app._refresh()
	return true


func _surface_command_resolution_ui_state(command: Dictionary) -> Dictionary:
	var resolved_state: Dictionary = command.get("_resolved_surface_ui_state", {}) if typeof(command.get("_resolved_surface_ui_state", {})) == TYPE_DICTIONARY else {}
	var command_state: Dictionary = command.get("ui_state", {}) if typeof(command.get("ui_state", {})) == TYPE_DICTIONARY else {}
	if command_state.is_empty():
		return resolved_state
	if resolved_state.is_empty():
		return command_state
	var merged_state := resolved_state.duplicate(false)
	for key in command_state:
		merged_state[key] = command_state[key]
	return merged_state


func _play_surface_command_audio(command: Dictionary, fallback_index: int) -> void:
	if app.game_surface_canvas == null:
		return
	app.game_audio.bind_game_surface_audio_authority()
	if app.current_game != null and app.current_game.get_id() == "scratch_tickets":
		if app.game_surface_canvas.play_scratch_material(command,app._game_surface_audio_authority): return
	var loop_stop := str(command.get("surface_audio_loop_stop", "")).strip_edges()
	if not loop_stop.is_empty():
		app.game_surface_canvas.surface_stop_audio_loop(loop_stop, app._game_surface_audio_authority)
	var loop_start := str(command.get("surface_audio_loop_start", "")).strip_edges()
	if not loop_start.is_empty():
		app.game_surface_canvas.surface_start_audio_loop(loop_start, float(command.get("surface_audio_loop_volume_db", -10.0)), float(command.get("surface_audio_loop_pitch", 1.0)), app._game_surface_audio_authority)
	var cue_id := str(command.get("surface_audio_cue", "")).strip_edges()
	if cue_id.is_empty():
		return
	var context: Dictionary = command.get("surface_audio_context", {}) if typeof(command.get("surface_audio_context", {})) == TYPE_DICTIONARY else {}
	context = context.duplicate(true)
	if not context.has("index"):
		context["index"] = int(command.get("selected_index", fallback_index))
	if not context.has("action"):
		context["action"] = str(command.get("surface_audio_action", ""))
	app.game_surface_canvas.surface_play_audio_cue(cue_id, context, app._game_surface_audio_authority)


func _select_or_resolve_surface_game_action(action_kind: String, index: int, confirm_requested: bool, input_route_guarded: bool = false) -> bool:
	var actions := app._game_action_view_list(action_kind)
	if index < 0 or index >= actions.size():
		app._show_message("That table spot is only scenery. Pick a lit action.")
		return false
	var action: Dictionary = actions[index]
	var action_id := str(action.get("id", ""))
	if action_id.is_empty():
		app._show_message("That table spot is only scenery. Pick a lit action.")
		return false
	if app.game_surface_canvas != null:
		app.game_surface_canvas.set_selected_index(index)
	var already_selected := app.selected_action_id == action_id and app.selected_action_kind == action_kind
	if already_selected or confirm_requested:
		if not already_selected:
			select_game_action(action_id, action_kind, input_route_guarded, false)
		resolve_game_action(action_id, false, false, false, {}, input_route_guarded)
		return true
	select_game_action(action_id, action_kind, input_route_guarded)
	return true


func _adjust_surface_stake(delta: int, input_route_guarded: bool = false) -> bool:
	var current_stake := app._current_selected_stake()
	var changed := set_selected_stake(current_stake + delta, input_route_guarded)
	app._refresh()
	return changed


func _set_surface_stake_to_bound(bound_name: String, input_route_guarded: bool = false) -> bool:
	var range := app._stake_range()
	if not bool(range.get("has_valid", false)):
		app._show_message("No valid stake is available.")
		app._refresh()
		return false
	var stake := int(range.get(bound_name, range.get("default", 1)))
	var changed := set_selected_stake(stake, input_route_guarded)
	app._refresh()
	return changed


func resolve_selected_game_action() -> void:
	if app.selected_action_id.is_empty():
		app._show_message("Select a game action first.")
		return
	if app.input_policy.guard_player_input_route(false, "game_action:%s" % app.selected_action_id):
		return
	resolve_game_action(app.selected_action_id, false, false, false, {}, true)


func set_selected_stake(stake: int, input_route_guarded: bool = false) -> bool:
	if not input_route_guarded and app.input_policy.guard_player_input_route():
		return false
	var range := app._stake_range()
	if not bool(range.get("has_valid", false)):
		app._show_message("No valid stake is available.")
		return false
	var min_stake := int(range.get("min", 1))
	var max_stake := int(range.get("max", min_stake))
	if stake < min_stake or stake > max_stake:
		app._show_message("Stake must be between %d and %d." % [min_stake, max_stake])
		return false
	app.selected_stake = stake
	app._show_message("Stake set to %d." % app.selected_stake)
	return true


func resolve_game_action(action_id: String, skip_stake_validation: bool = false, preserve_surface_ui_state: bool = false, wager_confirmed: bool = false, resolved_surface_ui_state: Dictionary = {}, input_route_guarded: bool = false, stake_override: int = 0, authority_delivery: Dictionary = {}, authority_prepared: Dictionary = {}) -> void:
	if action_id.is_empty() or app.current_game == null:
		return
	var current_action_uses_authority := app._current_game_uses_action_authority()
	var resolved_action_authority_script: Script = app.ActionAuthorityScript if current_action_uses_authority else null
	if app._deferred_embedded_refresh_blocks_current_surface_input():
		app.deferred_embedded_refresh_blocked_surface_input_count += 1
		return
	if not wager_confirmed and not input_route_guarded and app.input_policy.guard_player_input_route():
		return
	if current_action_uses_authority and not authority_delivery.is_empty():
		if str(authority_delivery.get("action_id", "")) != action_id:
			app._sealed_action_host_rollback_pending_delivery()
			var mismatch_message := FoundationMain.PlayerTextScript.resolve("sealed_action.stale") if bool(app.action_authority_contract.get("automatic_pending_recovery", false)) else FoundationMain.PlayerTextScript.resolve("sealed_action.mismatch", {
				"provider_label": app.current_game.get_display_name(),
			})
			app._show_message(mismatch_message)
			app._refresh()
			return
		if authority_prepared.is_empty():
			var early_replay := app._sealed_action_host_cached_replay(authority_delivery)
			if not early_replay.is_empty():
				if early_replay.has(resolved_action_authority_script.HOST_REPLAY_KEY) and app._sealed_action_host_present_cached_replay(early_replay):
					return
				app._sealed_action_host_rollback_pending_delivery()
				app._show_message(str(early_replay.get("message", FoundationMain.PlayerTextScript.resolve("sealed_action.failed_closed"))))
				app._refresh()
				return
	var debug_coin_pusher_host := bool(resolved_surface_ui_state.get("coin_pusher_debug_profile_stages", false))
	var debug_host_started_usec := Time.get_ticks_usec() if debug_coin_pusher_host else 0
	var debug_host_stage_started_usec := debug_host_started_usec
	var debug_host_timing: Dictionary = {}
	var rendered_stake_view: Dictionary = {}
	var rendered_action_state: Dictionary = {}
	if app.game_surface_canvas != null:
		rendered_action_state = app.game_surface_canvas.realtime_surface_state()
		var rendered_stake_value: Variant = rendered_action_state.get("surface_action_stake_view", {})
		if str(rendered_action_state.get("game_id", "")) == app.current_game.get_id() \
				and typeof(rendered_stake_value) == TYPE_DICTIONARY:
			rendered_stake_view = rendered_stake_value
	var current_stake_range := app._stake_range(rendered_stake_view)
	var has_sealed_delivery_stake := current_action_uses_authority \
			and not authority_delivery.is_empty() \
			and authority_delivery.has("stake")
	var stake := maxi(0, int(authority_delivery.get("stake", 0))) if has_sealed_delivery_stake else (stake_override if stake_override > 0 else (app._selected_stake_for_range(current_stake_range) if bool(current_stake_range.get("has_valid", false)) else app.selected_stake))
	if stake <= 0 and not has_sealed_delivery_stake:
		stake = app._default_stake()
	var stake_is_valid := bool(current_stake_range.get("has_valid", false)) \
			and stake >= int(current_stake_range.get("min", 1)) \
			and stake <= int(current_stake_range.get("max", 1))
	if not skip_stake_validation and not stake_is_valid:
		app._show_message("Stake must be between %d and %d." % [int(current_stake_range.get("min", 1)), int(current_stake_range.get("max", 1))])
		return
	if bool(current_stake_range.get("has_valid", false)):
		app.selected_stake = stake
	var action_surface_ui_state := resolved_surface_ui_state if not resolved_surface_ui_state.is_empty() else app._current_game_surface_ui_state()
	if not rendered_action_state.is_empty() and rendered_action_state.has("surface_action_bindings"):
		action_surface_ui_state = action_surface_ui_state.duplicate(false)
		action_surface_ui_state["surface_action_bindings"] = rendered_action_state.get("surface_action_bindings", {})
	var sealed_skip_preview := current_action_uses_authority and skip_stake_validation \
			and not authority_delivery.is_empty() and action_id != "deal_baccarat"
	var wager_cost := 0 if sealed_skip_preview else app.wager_gate.wager_cost_for_action(action_id, stake, action_surface_ui_state)
	if not wager_confirmed and app.wager_gate.wager_needs_final_bankroll_confirmation(app.current_game, action_id, stake, wager_cost, action_surface_ui_state):
		app.wager_gate.pause_repeating_surface_action_for_wager_confirmation()
		app.wager_gate.show_wager_confirmation_popup(action_id, stake, wager_cost, skip_stake_validation, preserve_surface_ui_state)
		return
	var debug_rollback_started_usec := Time.get_ticks_usec() if debug_coin_pusher_host else 0
	var compact_action_rollback := app.current_game.host_action_rollback_snapshot(action_id, app.run_state, app.run_state.current_environment)
	var uses_compact_action_rollback := bool(compact_action_rollback.get("supported", false))
	# Publish only validated action candidates.
	var authority_owns_action_rollback := current_action_uses_authority
	var boundary_rollback_run := {} if authority_owns_action_rollback else app.run_state.capture_runtime_rollback()
	if debug_coin_pusher_host:
		debug_host_timing["host_rollback_snapshot"] = Time.get_ticks_usec() - debug_rollback_started_usec
	var boundary_rollback_deferred_failure := app.run_state.defer_next_bankroll_zero_failure
	var confirmed_all_in_wager := wager_confirmed and app.wager_gate.wager_needs_final_bankroll_confirmation(app.current_game, action_id, stake, wager_cost, action_surface_ui_state)
	if confirmed_all_in_wager:
		app.run_state.begin_deferred_bankroll_zero_resolution()
	var bankroll_before_result := app.run_state.bankroll
	var rng: RngStream
	var result: Dictionary
	if debug_coin_pusher_host:
		debug_host_timing["host_pre_module"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if current_action_uses_authority:
		result = app._sealed_action_host_resolve_intent(action_id, stake, authority_delivery, authority_prepared)
	else:
		var wager_funding := app.run_state.fund_grand_casino_wager(app.current_game.get_id(), wager_cost, app.run_state.current_environment)
		if not bool(wager_funding.get("ok", false)):
			if confirmed_all_in_wager:
				app.run_state.clear_deferred_bankroll_zero_resolution()
			app._show_message(str(wager_funding.get("message", "You do not have enough cash or chips for that wager.")))
			app._refresh()
			return
		action_surface_ui_state = action_surface_ui_state.duplicate(false)
		action_surface_ui_state["_host_wager_funding"] = wager_funding.duplicate(false)
		bankroll_before_result = app.run_state.bankroll
		rng = app.run_state.create_rng()
		result = app.current_game.resolve_with_context(action_id, stake, app.run_state, app.run_state.current_environment, rng, action_surface_ui_state)
	if debug_coin_pusher_host:
		debug_host_timing["host_module_resolve"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if current_action_uses_authority and not bool(result.get("ok", false)):
		var automatic_recovery := app._sealed_action_host_rollback_pending_delivery()
		if not bool(automatic_recovery.get("ok", false)):
			push_error("Blackjack could not restore its prior table state after a rejected action: %s" % str(automatic_recovery.get("diagnostic_detail", automatic_recovery.get("error_code", "unknown"))))
		elif bool(automatic_recovery.get("handled", false)):
			result["ui_state"] = automatic_recovery.get("ui_state", {})
			result["preserve_surface_ui_state"] = true
	if resolved_action_authority_script != null and result.has(resolved_action_authority_script.HOST_REPLAY_KEY):
		if not app._sealed_action_host_present_cached_replay(result):
			result = app._sealed_action_host_rejection("invalid_cache", "Sealed action replay did not match the canonical committed response.", str(result.get(resolved_action_authority_script.HOST_REQUEST_KEY, "")))
		else:
			return
	if bool(result.get("ok", false)):
		app.foreground_game_action_runtime_quiet_pending = true
		app.autosaves.note_web_blackjack_presentation_work()
	if bool(result.get("ok", false)):
		if result.get("game_id") == "scratch_tickets" and result.get("action_id") == "buy_scratch_ticket":
			var new_prints := app.meta_items.save_new_print_discoveries(result.get("scratch_purchased_tickets", []))
			if app.ticket_desk != null: app.ticket_desk.announce_discoveries(new_prints)
		var scratch_completion: Dictionary = app.meta_items.record_scratch_ticket_discovery(str(result.get("scratch_discovered_type_id", "")))
		if not scratch_completion.is_empty():
			var completion_message := str(scratch_completion.get("message", "")).strip_edges()
			if not completion_message.is_empty():
				var original_message := str(result.get("message", "")).strip_edges()
				result["message"] = completion_message if original_message.is_empty() else "%s %s" % [original_message, completion_message]
				var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
				deltas = deltas.duplicate(true)
				var messages := FoundationMain.JsonCoerceScript._copy_array(deltas.get("messages", []))
				messages.append(completion_message)
				deltas["messages"] = messages
				result["deltas"] = deltas
	if confirmed_all_in_wager:
		result["defer_bankroll_zero_failure"] = true
	var result_updates_surface_ui := result.has("ui_state") and typeof(result.get("ui_state")) == TYPE_DICTIONARY
	if result_updates_surface_ui:
		app._store_current_game_surface_ui_state(result.get("ui_state", {}) as Dictionary)
		preserve_surface_ui_state = bool(result.get("preserve_surface_ui_state", true))
	if debug_coin_pusher_host:
		debug_host_timing["host_result_preapply"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if bool(result.get("ok", false)) and (resolved_action_authority_script == null or not bool(result.get(resolved_action_authority_script.HOST_COMMITTED_KEY, false))):
		var debug_turn_started_usec := Time.get_ticks_usec() if debug_coin_pusher_host else 0
		if not result.get("continues_paid_attempt", false) and not app._advance_environment_turns_checked(1, debug_host_timing if debug_coin_pusher_host else {}):
			if uses_compact_action_rollback:
				if not app.current_game.restore_host_action_rollback(compact_action_rollback, app.run_state, app.run_state.current_environment):
					app.run_state.restore_runtime_rollback(boundary_rollback_run)
					var rollback_failure: Dictionary = app.current_game.call("host_action_rollback_failure_payload") as Dictionary if app.current_game.has_method("host_action_rollback_failure_payload") else {}
					push_error("Game module failed to restore its declared compact host-action rollback token; full fallback applied: %s" % JSON.stringify(rollback_failure))
			elif not authority_owns_action_rollback:
				app.run_state.restore_runtime_rollback(boundary_rollback_run)
			app.run_state.defer_next_bankroll_zero_failure = boundary_rollback_deferred_failure
			app.room_runtime.refresh_runtime_environment_views()
			return
		if debug_coin_pusher_host:
			debug_host_timing["host_advance_turn"] = Time.get_ticks_usec() - debug_turn_started_usec
		if bool(result.get("host_apply_result", false)):
			var debug_apply_started_usec := Time.get_ticks_usec() if debug_coin_pusher_host else 0
			GameModule.apply_result(app.run_state, result, rng)
			if debug_coin_pusher_host:
				debug_host_timing["host_apply_result"] = Time.get_ticks_usec() - debug_apply_started_usec
	elif confirmed_all_in_wager:
		app.run_state.clear_deferred_bankroll_zero_resolution()
	if debug_coin_pusher_host:
		debug_host_timing["host_turn_and_apply"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if confirmed_all_in_wager and app.run_state.defer_next_bankroll_zero_failure:
		app.run_state.clear_deferred_bankroll_zero_resolution()
	var tutorial_dialogue_request := FoundationMain.JsonCoerceScript._copy_dict(result.get("tutorial_dialogue_request", {}))
	if not tutorial_dialogue_request.is_empty():
		var tutorial_dialogue_queue_key := str(tutorial_dialogue_request.get("queue_key", ""))
		if bool(tutorial_dialogue_request.get("clear_existing", false)):
			app.run_state.complete_talk_event_resolution(tutorial_dialogue_queue_key)
		else:
			app.conversations.enqueue_tutorial_dialogue_without_refresh(
				str(tutorial_dialogue_request.get("dialogue_id", "")),
				str(tutorial_dialogue_request.get("node_id", "")),
				tutorial_dialogue_queue_key,
				str(tutorial_dialogue_request.get("source_kind", "tutorial_intervention")),
				str(tutorial_dialogue_request.get("speaker", "Dealer")),
				bool(tutorial_dialogue_request.get("advance_existing", false))
			)
	var poker_table_talk_request := FoundationMain.JsonCoerceScript._copy_dict(result.get("crew_poker_table_talk_request", {}))
	if bool(result.get("ok", false)) and not poker_table_talk_request.is_empty():
		app.conversations.enqueue_crew_poker_table_talk(poker_table_talk_request)
	var craps_table_talk_request := FoundationMain.JsonCoerceScript._copy_dict(result.get("craps_table_talk_request", {}))
	if bool(result.get("ok", false)) and not craps_table_talk_request.is_empty():
		app.conversations.enqueue_craps_table_talk(craps_table_talk_request)
	var embeds_result_feedback := app._current_game_embeds_result_feedback()
	if bool(result.get("ok", false)) and embeds_result_feedback:
		app.status_hud.begin_presented_bankroll_hold(result, bankroll_before_result, wager_cost)
	app.last_game_result = app.FoundationActionViewModelScript.stored_game_result_snapshot(result)
	app.status_hud.queue_settled_push_feedback(result)
	if bool(result.get("ok", false)):
		var outcome_schedule := app.game_audio.schedule_game_result_music_outcome(result, action_id)
		if not outcome_schedule.is_empty():
			app.last_game_result["music_outcome_schedule"] = outcome_schedule
	app.game_audio.play_result_surface_audio_cue(result)
	app.game_audio.play_result_drink_audio_cue(result)
	if app.run_ending.current_game_has_table_result_presentation() and bool(result.get("ok", false)):
		app.pending_all_in_result_terminal_check = (confirmed_all_in_wager or app.pending_all_in_result_terminal_check) and app.run_state != null and not app.run_state.has_liquid_run_funds() and not bool(result.get("won", false))
	elif not app.run_ending.current_game_has_table_result_presentation():
		app.pending_all_in_result_terminal_check = confirmed_all_in_wager and bool(result.get("ok", false)) and app.run_state != null and not app.run_state.has_liquid_run_funds() and not bool(result.get("won", false))
	if not preserve_surface_ui_state:
		app.game_surface_ui_state = app._preserved_game_surface_preference_state(app.game_surface_ui_state)
	app._clear_selected_game_action()
	if embeds_result_feedback:
		app._set_current_screen(FoundationMain.SCREEN_GAME)
	else:
		app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app._show_message(str(result.get("message", "")))
	if debug_coin_pusher_host:
		debug_host_timing["host_result_routing"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if bool(result.get("ok", false)) and not result.get("continues_paid_attempt", false):
		app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	if debug_coin_pusher_host:
		debug_host_timing["host_autosave_prepare"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
		app.last_game_result["coin_pusher_debug_host_timing_usec"] = debug_host_timing
	if bool(result.get("ok", false)) \
			and (not result.get("continues_paid_attempt", false) or result.get("action_kind") == "cheat") \
			and _handle_game_action_interruption():
		return
	if debug_coin_pusher_host:
		debug_host_timing["host_post_action_checks"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if action_id == "claw_forfeit" and result.get("ok", false) and not app.run_state.is_terminal():
		app.cabinet_entry.complete_back_to_environment()
		return
	if embeds_result_feedback and app.current_screen == FoundationMain.SCREEN_GAME and app.current_game != null:
		if app.game_surface_auto_resolving:
			app.call_deferred("_refresh_after_embedded_autoplay_action", true)
		elif app.current_game.defers_embedded_action_presentation_refresh(app.run_state, app.run_state.current_environment):
			var preflight_run_state := app.run_state
			var preflight_game := app.current_game
			var preflight_environment := app.run_state.current_environment
			var preflight_session_generation := app.game_surface_session_generation
			app.run_ending.evaluate_run_terminal_state()
			app.talk_queue.clear_completed_tutorial_action_acknowledgements()
			if app.run_state != preflight_run_state or app.current_game != preflight_game \
					or app.current_screen != FoundationMain.SCREEN_GAME \
					or not is_same(app.run_state.current_environment, preflight_environment) \
					or app.game_surface_session_generation != preflight_session_generation:
				app._refresh()
			else:
				app.surface_refresh.schedule_deferred_embedded_action_refresh(true)
		else:
			app.surface_refresh.refresh_after_embedded_game_action(true)
	else:
		app._refresh()
	if debug_coin_pusher_host:
		debug_host_timing["host_embedded_refresh"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_timing["host_total"] = Time.get_ticks_usec() - debug_host_started_usec


func _handle_game_action_interruption() -> bool:
	var interrupted_run := app.run_state
	var interrupted_room := app.run_state.current_environment
	var interrupted_session := app.game_surface_session_generation
	var room_manifest := str(interrupted_room.get("object_manifest_digest", ""))
	if not app._apply_post_action_environment_interrupt("game_action"):
		return false
	if app.current_screen != FoundationMain.SCREEN_GAME:
		app.status_hud.sync_presented_bankroll_to_actual()
	if app.run_state == interrupted_run \
			and is_same(app.run_state.current_environment, interrupted_room) \
			and str(interrupted_room.get("object_manifest_digest", "")) == room_manifest \
			and app.game_surface_session_generation == interrupted_session \
			and app.status_hud.can_reuse_blackjack_room_presentation():
		app._refresh_foundation(0, true)
	else:
		app._refresh()
	return true


func result_presentation_message(result: Dictionary) -> String:
	var post_message := str(result.get("post_resolution_message", "")).strip_edges()
	if not post_message.is_empty():
		return post_message
	return str(result.get("message", ""))


func result_consumed_alcohol(result: Dictionary) -> bool:
	if result.is_empty() or not bool(result.get("ok", false)):
		return false
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	return int(deltas.get("alcohol_intake", result.get("alcohol_intake", 0))) > 0


func reset_selected_stake() -> void:
	app.selected_stake = app._default_stake()


func _action_kind_label(action_kind: String) -> String:
	return app.FoundationActionViewModelScript.action_kind_label(app, action_kind)
