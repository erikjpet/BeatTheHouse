extends RefCounted

const TICKET_CASHIERS := {
	"pull_tabs": {"hook_id": "ticket_redeemer", "action_id": "redeem_pull_tab_winners"},
	"scratch_tickets": {"hook_id": "scratch_ticket_clerk", "action_id": "cash_cabinet_winners"},
}

# A wager owns its rollback until the turn commits. Sealed games own theirs.
class Settlement:
	var run: RunState
	var game: GameModule
	var authority: Script
	var all_in: bool
	var rng: RngStream
	var result: Dictionary
	var blackjack_checkpoint := ""
	var _compact: Dictionary
	var _fallback: Dictionary
	var _deferred_failure: bool

	func _init(state: RunState, module: GameModule, action_id: String = "", provider: Script = null) -> void:
		run = state
		game = module
		authority = provider
		if not action_id.is_empty():
			_compact = game.host_action_rollback_snapshot(action_id, run, run.current_environment)
		if authority == null:
			_fallback = run.capture_runtime_rollback()
		_deferred_failure = run.defer_next_bankroll_zero_failure

	func begin(risks_last_cash: bool) -> void:
		if game.get_id() != "blackjack" and run._blackjack_authority_has_unsettled_wager():
			blackjack_checkpoint = run._blackjack_checkpoint_before_external_event()
		all_in = risks_last_cash
		if all_in:
			run.begin_deferred_bankroll_zero_resolution()

	func fund_and_resolve(action_id: String, stake: int, cost: int, state: Dictionary) -> bool:
		var funding := run.fund_grand_casino_wager(game.get_id(), cost, run.current_environment)
		if not bool(funding.get("ok", false)):
			result = funding
			finish()
			return false
		var funded_state := state.duplicate(false)
		funded_state["_host_wager_funding"] = funding.duplicate(false)
		resolve_local(action_id, stake, funded_state)
		return true

	func resolve_local(action_id: String, stake: int, state: Dictionary) -> void:
		rng = run.create_rng()
		result = game.resolve_with_context(action_id, stake, run, run.current_environment, rng, state)

	func rollback() -> void:
		if bool(_compact.get("supported", false)):
			if not game.restore_host_action_rollback(_compact, run, run.current_environment):
				run.restore_runtime_rollback(_fallback)
				var failure: Dictionary = game.call("host_action_rollback_failure_payload") as Dictionary if game.has_method("host_action_rollback_failure_payload") else {}
				push_error("Game module failed to restore its declared compact host-action rollback token; full fallback applied: %s" % JSON.stringify(failure))
		elif authority == null:
			run.restore_runtime_rollback(_fallback)
		run.defer_next_bankroll_zero_failure = _deferred_failure

	func finish() -> void:
		if all_in and run.defer_next_bankroll_zero_failure:
			run.clear_deferred_bankroll_zero_resolution()


var app: FoundationMain
var _rourke_resolution_generation := 0
signal spin_step
var spin_pending := false


func advance_settlement() -> void:
	# Batch cheap steps together, but give the next expensive one a fresh frame.
	var started := Time.get_ticks_usec()
	while spin_pending:
		spin_step.emit()
		if Time.get_ticks_usec() - started >= 5000:
			break


func drain_spin() -> void:
	while spin_pending:
		spin_step.emit()


func _init(scene: FoundationMain) -> void:
	app = scene


func _input_waits_for_refresh() -> bool:
	if spin_pending:
		return true
	if not app._deferred_embedded_refresh_blocks_current_surface_input():
		return false
	app.deferred_embedded_refresh_blocked_surface_input_count += 1
	return true


func select_game_action(action_id: String, action_kind: String, input_route_guarded: bool = false, refresh_presentation: bool = true) -> void:
	if app.current_game == null:
		app._show_message("Enter a game before choosing an action.")
		return
	if _input_waits_for_refresh():
		return
	if not input_route_guarded and app.scene_overlays.guard_player_input_route(false, "game_action:%s" % action_id):
		return
	var action := app._available_game_action(action_id, action_kind)
	if action.is_empty():
		app._show_message("That move is closed from here. Pick a lit action on the table.")
		return
	app.selected_action_id = str(action.get("id", ""))
	app.selected_action_kind = action_kind
	app.selected_action_label = app._action_label(action)
	app._set_current_screen(FoundationMain.SCREEN_GAME)
	var kind_label: String = app.FoundationActionViewModelScript.action_kind_label(app, action_kind)
	app._show_message("Selected %s action: %s." % [kind_label, app.selected_action_label])
	if refresh_presentation:
		app._refresh_after_game_selection()


func on_game_surface_action(action: String, index: int, confirm_requested: bool = false) -> void:
	if app.current_game != null and app.current_game.get_id() == "scratch_tickets" and action in ["open_inventory_scratch", "scratch_wait"]:
		if app.scene_overlays.guard_blocking_decision_or_transition():
			return
		if action == "open_inventory_scratch":
			app.ticket_desk.open_inventory(false)
		else:
			back_to_environment()
		return
	if app.current_game == null:
		app._show_message("Choose a game first.")
		app._refresh()
		return
	if action != "surface_back" and _input_waits_for_refresh():
		return
	if action == "cash_in_tickets":
		var game_id := app.current_game.get_id()
		if app.current_screen == FoundationMain.SCREEN_GAME and TICKET_CASHIERS.has(game_id):
			var cashier: Dictionary = TICKET_CASHIERS[game_id]
			app.transactions.use_game_environment_hook(game_id, cashier.hook_id, cashier.action_id, true)
		return
	if app.scene_overlays.guard_player_input_route(false, action):
		return
	if action == "open_pull_tab_mat" and app.current_game.get_id() == "pull_tabs":
		app.ticket_desk.open_pull_tabs()
		return
	if action == "surface_back":
		back_to_environment()
		return
	var stake_action := action in ["surface_stake_down", "surface_stake_up", "surface_stake_max"]
	var table_action := action in ["surface_legal", "surface_cheat"]
	if stake_action or table_action:
		var bound_action := _current_game_bound_surface_action(action, index)
		if bound_action.action != action or bound_action.index != index:
			if handle_module_surface_action(bound_action.action, bound_action.index, confirm_requested, true):
				return
	if stake_action:
		var limits := app._stake_range()
		var stake := int(limits.get("max", limits.get("default", 1)))
		if action != "surface_stake_max":
			stake = app._selected_stake_for_range(limits) + (1 if action == "surface_stake_up" else -1)
		_set_stake_in_range(stake, limits)
		app._refresh_table()
		return
	if handle_module_surface_action(action, index, confirm_requested, true):
		if action == "pull_tab_collect_tray":
			app.ticket_desk.call_deferred("open_pull_tabs")
		return
	if table_action:
		var kind := "legal" if action == "surface_legal" else "cheat"
		if _select_or_resolve_surface_game_action(kind, index, confirm_requested):
			return
	if app.game_surface_canvas != null:
		app.game_surface_canvas.set_selected_index(index)
	app._show_message("That part of the game is only visual right now.")
	app._refresh()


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
	if _input_waits_for_refresh():
		return
	if app.current_game == null or app.scene_overlays.guard_player_input_route(false, action, notify_coach):
		return
	if _refuse_cheat(action, index):
		return
	var lightweight_state := app.current_game.surface_pointer_uses_lightweight_ui_state(action)
	var ui_state: Dictionary
	if action == "claw_stick" and app.current_game.get_id() == "claw_machine":
		# Steering only advances the hook. Use the same simulation clock as the full table.
		ui_state = app._apply_game_surface_time_fields({})
	else:
		ui_state = app.game_surface_ui_state.duplicate(false) if lightweight_state else app._current_game_surface_ui_state()
	if lightweight_state or ui_state.is_empty():
		ui_state["selected_action_id"] = app.selected_action_id
		ui_state["selected_action_kind"] = app.selected_action_kind
		ui_state["selected_stake"] = int(app.game_surface_ui_state.get("selected_stake", app.selected_stake)) if lightweight_state else app._current_selected_stake()
	var provider_contract: Dictionary = app.action_authority_contract if app._current_game_uses_action_authority() else {}
	var command: Dictionary
	if bool(provider_contract.get("host_pointer_intent", false)):
		command = app._sealed_action_host._sealed_action_host_pointer_intent(action, index, phase, board_position, ui_state)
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


# Every table answers a cheat the same way when the challenge forbids it.
func _refuse_cheat(action: String, index: int) -> bool:
	if app.run_state == null or not app.run_state.challenge_cheat_actions_disabled() \
			or not app.current_game.is_cheat_control(action, app._current_game_surface_ui_state(), app.run_state, app.run_state.current_environment):
		return false
	app.game_surface_canvas.show_refusal("Cheats are off here.", action, index)
	return true


func handle_module_surface_action(action: String, index: int, confirm_requested: bool, input_route_guarded: bool = false) -> bool:
	if app.current_game == null:
		return false
	if _refuse_cheat(action, index):
		return true
	var debug_coin_pusher_outer := bool(app.game_surface_ui_state.get("coin_pusher_debug_profile_stages", false))
	var debug_outer_started_usec := Time.get_ticks_usec() if debug_coin_pusher_outer else 0
	var debug_outer_stage_started_usec := debug_outer_started_usec
	var ui_state: Dictionary = {}
	var lightweight_state := app.current_game.surface_action_uses_lightweight_ui_state(action)
	if lightweight_state:
		for key_value in app.current_game.surface_action_ui_state_keys():
			var key := str(key_value)
			if not key.is_empty() and app.game_surface_ui_state.has(key):
				ui_state[key] = app.game_surface_ui_state[key]
	else:
		ui_state = app._current_game_surface_ui_state()
	var debug_outer_ui_state_usec := Time.get_ticks_usec() - debug_outer_stage_started_usec if debug_coin_pusher_outer else 0
	if lightweight_state or ui_state.is_empty():
		ui_state["selected_action_id"] = app.selected_action_id
		ui_state["selected_action_kind"] = app.selected_action_kind
		ui_state["selected_stake"] = app._current_selected_stake()
	debug_outer_stage_started_usec = Time.get_ticks_usec() if debug_coin_pusher_outer else 0
	var preflight_actions_value: Variant = app.action_authority_contract.get("player_wager_preflight_actions", {})
	if typeof(preflight_actions_value) == TYPE_DICTIONARY:
		var preflight_action_id := str((preflight_actions_value as Dictionary).get(action, ""))
		if not preflight_action_id.is_empty():
			var preflight_cost := app.current_game.wager_cost_for_context(preflight_action_id, ui_state["selected_stake"], app.run_state, app.run_state.current_environment, ui_state)
			var player_funding_preview := app.run_state.preview_grand_casino_wager_funding(app.current_game.get_id(), preflight_cost, app.run_state.current_environment)
			if not bool(player_funding_preview.get("ok", false)):
				app._show_message(str(player_funding_preview.get("message", "You do not have enough bankroll for that wager.")))
				app._refresh()
				return true
	var command: Dictionary
	if app._current_game_uses_action_authority():
		if OS.has_feature("web") and OS.has_feature("nothreads") and app.is_inside_tree() \
				and (action == "roulette_spin" or (action == "slot_spin" and not app.game_surface_canvas.surface_animation_active("slot_spin"))):
			_start_spin(action, index, confirm_requested, ui_state, input_route_guarded)
			return true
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


# Sample the press once. Keep a second press on already moving reels
# synchronous so fast stop still uses the displayed animation.
func _start_spin(action: String, index: int, confirm_requested: bool, ui_state: Dictionary, guarded: bool) -> void:
	var pressed_at := app._current_game_surface_input_time_msec()
	spin_pending = true
	await spin_step
	var command: Dictionary = await app._sealed_action_host.surface_intent_in_steps(action, index, confirm_requested, pressed_at, spin_step)
	await spin_step
	spin_pending = false
	command["_resolved_surface_ui_state"] = ui_state
	apply_surface_command(command, index, confirm_requested, true, guarded)


func apply_surface_command(command: Dictionary, index: int = -1, confirm_requested: bool = false, notify_coach: bool = true, input_route_guarded: bool = false) -> bool:
	if command.is_empty() or not bool(command.get("handled", false)):
		return false
	if _input_waits_for_refresh():
		return true
	if not app.game_surface_auto_resolving and not input_route_guarded and app.scene_overlays.guard_player_input_route(false, "ui:any", notify_coach):
		return true
	if not app._rourke_resolution_dispatch_active and _rourke_resolution_uses_frames(command):
		_begin_rourke_resolution(command, index, confirm_requested, notify_coach)
		return true
	var preference_patch_value: Variant = command.get("surface_ui_preference_patch", {})
	if command.has("surface_ui_preference_patch") and typeof(preference_patch_value) == TYPE_DICTIONARY:
		var merged_preferences := app.game_surface_ui_state.merged(preference_patch_value as Dictionary, true)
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
	app.game_audio.play_surface_command_audio(command, index)
	var environment_changed := bool(command.get("environment_changed", false))
	if bool(command.get("request_wager_confirmation", false)):
		_request_slot_auto_confirmation(command, environment_changed)
		return true
	var action_id := str(command.get("action_id", ""))
	var action_kind := str(command.get("action_kind", ""))
	var resolved_surface_ui_state := _surface_command_resolution_ui_state(command)
	var authority_delivery: Dictionary = (command.get("_sealed_action_host_delivery", {}) as Dictionary).duplicate(true)
	var authority_prepared: Dictionary = (command.get("_sealed_action_host_prepared", {}) as Dictionary).duplicate(false) if typeof(command.get("_sealed_action_host_prepared", {})) == TYPE_DICTIONARY else {}
	var resolves_now := direct_resolve and not action_id.is_empty()
	if not direct_resolve and not action_id.is_empty() and not action_kind.is_empty():
		var already_selected := app.selected_action_id == action_id and app.selected_action_kind == action_kind
		resolves_now = bool(command.get("resolve", false)) or confirm_requested or already_selected
		if not already_selected:
			var selection_patch: Variant = command.get("surface_state_patch", {})
			var has_selection_patch := typeof(selection_patch) == TYPE_DICTIONARY and not (selection_patch as Dictionary).is_empty()
			# A prepared deal still has a pending delivery. Present the result after settlement.
			var prepared_settlement := resolves_now and skip_stake_validation \
				and not authority_prepared.is_empty() and not authority_delivery.is_empty() \
				and app.run_state != null and not app.run_state.is_tutorial_run()
			select_game_action(action_id, action_kind, true, not has_selection_patch and not prepared_settlement)
	elif not resolves_now and command.has("message"):
		app._show_message(str(command.get("message", "")))
	if resolves_now:
		resolve_game_action(action_id, skip_stake_validation, bool(command.get("preserve_surface_ui_state", false)),
			false, resolved_surface_ui_state, true, direct_stake_override, authority_delivery, authority_prepared)
		return true
	var surface_patch_value: Variant = command.get("surface_state_patch", {})
	if typeof(surface_patch_value) == TYPE_DICTIONARY and not (surface_patch_value as Dictionary).is_empty() and app.game_surface_canvas != null:
		app.game_surface_canvas.apply_surface_state_patch(surface_patch_value as Dictionary)
		if app.run_state != null and app.run_state.is_tutorial_run():
			app.coach_guidance.defer_boundary_refresh()
		return true
	if environment_changed:
		app.autosaves.save_run("Autosaved.")
		if app.current_screen == FoundationMain.SCREEN_GAME and app.current_game != null \
				and app.current_game.get_id() == "slot" and action_id.is_empty() and int(command.get("set_stake", 0)) > 0 \
				and not app.room_catalog.travel_destination_preparation_is_current() and not app.travel_destination_reuse_on_refresh:
			app._refresh_over_room(int(command.set_stake))
		else:
			app._refresh()
	else:
		app._refresh_table()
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
				transaction["result"] = app._sealed_action_host._sealed_action_host_rejection("stale_boundary", "Rourke state changed while the hand was pending.")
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
	app.surface_clock.clear_pending_rourke_terminal_surface()
	app._rourke_resolution = {}
	app._rourke_resolution_dispatch_active = false
	app.input_policy.sync_simulation_pause_owners()
	app.inventory_ui.request_crystal_ball_refresh()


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
	return resolved_state.merged(command_state, true)


func _select_or_resolve_surface_game_action(action_kind: String, index: int, confirm_requested: bool) -> bool:
	var actions := app._game_action_view_list(action_kind)
	var action: Dictionary = actions[index] if index >= 0 and index < actions.size() else {}
	var action_id := str(action.get("id", ""))
	if action_id.is_empty():
		app._show_message("That table spot is only scenery. Pick a lit action.")
		return false
	if app.game_surface_canvas != null:
		app.game_surface_canvas.set_selected_index(index)
	var already_selected := app.selected_action_id == action_id and app.selected_action_kind == action_kind
	if not already_selected:
		select_game_action(action_id, action_kind, true, not confirm_requested)
	if already_selected or confirm_requested:
		resolve_game_action(action_id, false, false, false, {}, true)
	return true


func _request_slot_auto_confirmation(command: Dictionary, environment_changed: bool) -> void:
	var action_id := str(command.get("wager_confirmation_action_id", ""))
	var stake := int(command.get("wager_confirmation_stake", 0))
	var cost := app.wager_gate.wager_cost_for_action(action_id, stake)
	if environment_changed:
		app.autosaves.save_run("Autosaved.")
	app._refresh()
	var wager := app.wager_gate.autoplay_confirmation(action_id, stake, cost)
	if wager != null:
		app.popup_choices.confirm_wager(wager)


func back_to_environment() -> void:
	drain_spin()
	if not app.terminal_game_result_presentation.is_empty():
		return
	drain_rourke_resolution()
	if app.wager_gate.has_pending_autoplay():
		cancel_pending_wager_confirmation()
	if app.run_ending.resolve_pending_all_in_terminal_result():
		return
	if app.run_state != null and app.current_game != null and app.run_state.grand_casino_duel_active(app.run_state.current_environment) \
			and not app.run_state.is_rourke_practice():
		app._show_message("Rourke keeps the Back Room door shut until the duel ends.")
		app._refresh()
		return
	if app.scene_overlays.guard_blocking_decision_or_transition():
		return
	app.cabinet_entry.request_exit()


func confirm_pending_wager_action() -> void:
	var wager := app.wager_gate.pending
	if wager == null or wager.action_id.is_empty():
		app.popup_choices.hide_event_choice_popup()
		return
	if not app.wager_gate.pending_wager_is_current():
		app.popup_choices.hide_event_choice_popup()
		app._show_message("The bet or bankroll changed. Choose your bet again.")
		app._refresh()
		return
	app.wager_gate.clear_pending_wager_confirmation()
	app.popup_choices.hide_event_choice_popup()
	if not wager.source_game_id.is_empty() and not _is_foreground_game(wager.source_game_id, wager.source_game_state_key):
		_resolve_environment_runtime_wager_action(wager.source_game_id, wager.action_id, wager.source_game_state_key)
		return
	# Confirmation must match the original deal. The stake selector can clamp a
	# Baccarat chip to the remaining balance even though the bets haven't changed.
	var stake := wager.stake if wager.action_id in ["blackjack_place_bet", "deal_baccarat"] or not wager.autoplay.is_empty() else 0
	resolve_game_action(wager.action_id, wager.skip_stake_validation, wager.preserve_surface_ui_state, true, {}, false, stake)


func _is_foreground_game(game_id: String, state_key: String) -> bool:
	if app.current_game == null or app.current_game.get_id() != game_id:
		return false
	var foreground_key := app.current_game_state_key.strip_edges()
	if foreground_key.is_empty():
		foreground_key = app.room_runtime.environment_active_game_state_key(app.run_state.current_environment, game_id)
	return state_key.strip_edges().is_empty() or state_key == foreground_key


func cancel_pending_wager_confirmation() -> void:
	var command := app.wager_gate.pending_wager_cancel_command()
	if not command.is_empty() and not bool(command.get("handled", false)):
		app._show_message(str(command.get("message", "The pending wager could not be canceled safely.")))
		return
	app.popup_choices.hide_event_choice_popup()
	if command.is_empty():
		app._show_message("All-in wager canceled. Choose a smaller stake or another action.")
		app._refresh()
	else:
		apply_surface_command(command, -1, false, false, true)


func resolve_selected_game_action() -> void:
	if app.selected_action_id.is_empty():
		app._show_message("Select a game action first.")
		return
	if app.scene_overlays.guard_player_input_route(false, "game_action:%s" % app.selected_action_id):
		return
	resolve_game_action(app.selected_action_id, false, false, false, {}, true)


func set_selected_stake(stake: int, input_route_guarded: bool = false) -> bool:
	if not input_route_guarded and app.scene_overlays.guard_player_input_route():
		return false
	return _set_stake_in_range(stake, app._stake_range())


func _set_stake_in_range(stake: int, limits: Dictionary) -> bool:
	if not bool(limits.get("has_valid", false)):
		app._show_message("No valid stake is available.")
		return false
	var min_stake := int(limits.get("min", 1))
	var max_stake := int(limits.get("max", min_stake))
	if stake < min_stake or stake > max_stake:
		app._show_message("Stake must be between %d and %d." % [min_stake, max_stake])
		return false
	app.selected_stake = stake
	app._show_message("Stake set to %d." % app.selected_stake)
	return true


func resolve_game_action(action_id: String, skip_stake_validation: bool = false, preserve_surface_ui_state: bool = false, wager_confirmed: bool = false, resolved_surface_ui_state: Dictionary = {}, input_route_guarded: bool = false, stake_override: int = 0, authority_delivery: Dictionary = {}, authority_prepared: Dictionary = {}) -> void:
	if action_id.is_empty() or app.current_game == null:
		return
	var authority: Script = app.ActionAuthorityScript if app._current_game_uses_action_authority() else null
	if _input_waits_for_refresh():
		return
	if not wager_confirmed and not input_route_guarded and app.scene_overlays.guard_player_input_route():
		return
	if authority != null and _delivery_handled(authority, action_id, authority_delivery, authority_prepared):
		return

	var started := Time.get_ticks_usec() if bool(resolved_surface_ui_state.get("coin_pusher_debug_profile_stages", false)) else 0
	var timing := {}
	var wager := app.wager_gate.quote(action_id, skip_stake_validation, stake_override,
		resolved_surface_ui_state, authority_delivery if authority != null else {})
	if wager == null:
		return
	if not wager_confirmed and app.wager_gate.risks_last_cash(action_id, wager):
		app.wager_gate.pause_repeating_action(app.current_game, app.run_state.current_environment,
			app._current_game_surface_ui_state(), "Repeating play paused for confirmation.")
		app.popup_choices.confirm_wager(FoundationMain.WagerGate.PendingWager.new(
			action_id, wager.stake, wager.cost, skip_stake_validation, preserve_surface_ui_state))
		return

	var rollback_started := Time.get_ticks_usec() if started != 0 else 0
	var settlement := Settlement.new(app.run_state, app.current_game, action_id, authority)
	_record_stage(timing, "host_rollback_snapshot", rollback_started)
	settlement.begin(wager_confirmed and app.wager_gate.risks_last_cash(action_id, wager))
	var stage := _record_stage(timing, "host_pre_module", started)
	if authority != null:
		var game_id := app.current_game.get_id()
		if OS.has_feature("web") and OS.has_feature("nothreads") and app.is_inside_tree() \
				and ((game_id == "slot" and action_id == "spin") or (game_id == "roulette" and action_id == "spin_roulette")):
			# Keep ownership through independent replay. The cabinet can draw
			# between phases, but no new input or save may see a partial wager.
			spin_pending = true
			await spin_step
			settlement.result = await app._sealed_action_host.resolve_intent_in_steps(
				action_id, wager.stake, authority_delivery, authority_prepared, spin_step)
			await spin_step
			spin_pending = false
		else:
			settlement.result = app._sealed_action_host_resolve_intent(action_id, wager.stake, authority_delivery, authority_prepared)
	elif not settlement.fund_and_resolve(action_id, wager.stake, wager.cost, wager.ui_state):
		app._show_message(str(settlement.result.get("message", "You do not have enough cash or chips for that wager.")))
		app._refresh()
		return
	stage = _record_stage(timing, "host_module_resolve", stage)
	if authority != null:
		if not bool(settlement.result.get("ok", false)):
			_recover_rejected_delivery(settlement.result)
		if settlement.result.has(authority.HOST_REPLAY_KEY):
			if app._sealed_action_host._sealed_action_host_present_cached_replay(settlement.result):
				return
			settlement.result = app._sealed_action_host._sealed_action_host_rejection(
				"invalid_cache", "Sealed action replay did not match the canonical committed response.",
				str(settlement.result.get(authority.HOST_REQUEST_KEY, "")))

	var result := settlement.result
	preserve_surface_ui_state = _stage_result(result, preserve_surface_ui_state)
	stage = _record_stage(timing, "host_result_preapply", stage)
	if not await _commit(settlement, false, timing):
		app.room_runtime.refresh_runtime_environment_views()
		return
	if action_id in ["buy_tab", "buy_tab_set", "buy_scratch_ticket"] and result.get("ok", false):
		app.script_loader.queue_ticket_mat(settlement.game.get_id())
	stage = _record_stage(timing, "host_turn_and_apply", stage)

	var embedded := app.surface_refresh.present_action_result(result, action_id, wager.cost, settlement.all_in, preserve_surface_ui_state)
	stage = _record_stage(timing, "host_result_routing", stage)
	if bool(result.get("ok", false)) and not result.get("continues_paid_attempt", false):
		app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	stage = _record_stage(timing, "host_autosave_prepare", stage)
	if started != 0:
		app.last_game_result["coin_pusher_debug_host_timing_usec"] = timing
	if bool(result.get("ok", false)) \
			and (not result.get("continues_paid_attempt", false) or result.get("action_kind") == "cheat") \
			and _handle_game_action_interruption():
		return
	stage = _record_stage(timing, "host_post_action_checks", stage)
	if action_id == "claw_forfeit" and result.get("ok", false) and not app.run_state.is_terminal():
		app.cabinet_entry.complete_back_to_environment()
		return
	app.surface_refresh.refresh_after_result(embedded)
	_record_stage(timing, "host_embedded_refresh", stage)
	_record_stage(timing, "host_total", started)


func _delivery_handled(authority: Script, action_id: String, delivery: Dictionary, prepared: Dictionary) -> bool:
	if delivery.is_empty():
		return false
	if str(delivery.get("action_id", "")) != action_id:
		app._sealed_action_host_rollback_pending_delivery()
		if bool(app.action_authority_contract.get("automatic_pending_recovery", false)):
			app._show_message(FoundationMain.PlayerTextScript.resolve("sealed_action.stale"))
		else:
			app._show_message(FoundationMain.PlayerTextScript.resolve("sealed_action.mismatch", {
				"provider_label": app.current_game.get_display_name(),
			}))
		app._refresh()
		return true
	if not prepared.is_empty():
		return false
	var replay: Dictionary = app._sealed_action_host._sealed_action_host_cached_replay(delivery)
	if replay.is_empty():
		return false
	if replay.has(authority.HOST_REPLAY_KEY) and app._sealed_action_host._sealed_action_host_present_cached_replay(replay):
		return true
	app._sealed_action_host_rollback_pending_delivery()
	app._show_message(str(replay.get("message", FoundationMain.PlayerTextScript.resolve("sealed_action.failed_closed"))))
	app._refresh()
	return true


func _recover_rejected_delivery(result: Dictionary) -> void:
	var recovery := app._sealed_action_host_rollback_pending_delivery()
	if not bool(recovery.get("ok", false)):
		push_error("Blackjack could not restore its prior table state after a rejected action: %s" % str(recovery.get("diagnostic_detail", recovery.get("error_code", "unknown"))))
	elif bool(recovery.get("handled", false)):
		result["ui_state"] = recovery.get("ui_state", {})
		result["preserve_surface_ui_state"] = true


func _stage_result(result: Dictionary, preserve_ui: bool) -> bool:
	if bool(result.get("ok", false)):
		app.foreground_game_action_runtime_quiet_pending = true
		app.autosaves.note_web_blackjack_presentation_work()
		app.meta_items.apply_scratch_discoveries(result)
	if result.get("ui_state") is Dictionary:
		app._store_current_game_surface_ui_state(result["ui_state"])
		return bool(result.get("preserve_surface_ui_state", true))
	return preserve_ui


func _commit(settlement: Settlement, background: bool, timing: Dictionary = {}) -> bool:
	var result := settlement.result
	if settlement.all_in:
		result["defer_bankroll_zero_failure"] = true
	var authority := settlement.authority
	var accepted := bool(result.get("ok", false))
	if accepted and (authority == null or not bool(result.get(authority.HOST_COMMITTED_KEY, false))):
		var started := Time.get_ticks_usec() if not timing.is_empty() else 0
		# Local wagers already own a full pre-funding rollback. A compact
		# token covers only the cabinet, so keep its detached turn path.
		var owns_turn: bool = authority == null and not settlement._fallback.is_empty() and not settlement._compact.get("supported", false)
		if background or not result.get("continues_paid_attempt", false):
			var advanced: bool
			if owns_turn and not background and settlement.game.get_id() == "craps" \
					and not app.dev_game_test_mode and app.is_inside_tree():
				spin_pending = true
				await spin_step
				var turn := await settlement.run.advance_owned_turn_in_steps(1, spin_step)
				await spin_step
				spin_pending = false
				advanced = app._check_environment_turn_result(turn, timing)
			else:
				advanced = app._advance_environment_turns_checked(1, timing, owns_turn)
			if not advanced:
				settlement.rollback()
				if owns_turn:
					app.room_runtime.refresh_runtime_environment_views()
				return false
		_record_stage(timing, "host_advance_turn", started)
		if bool(result.get("host_apply_result", false)):
			var applying := Time.get_ticks_usec() if started != 0 else 0
			GameModule.apply_result(settlement.run, result, settlement.rng)
			_record_stage(timing, "host_apply_result", applying)
	if accepted and not settlement.blackjack_checkpoint.is_empty():
		settlement.run._rebind_blackjack_checkpoint_after_external_event(settlement.blackjack_checkpoint)
	settlement.finish()
	return true


static func _record_stage(timing: Dictionary, key: String, started_usec: int) -> int:
	if started_usec == 0:
		return 0
	timing[key] = Time.get_ticks_usec() - started_usec
	return Time.get_ticks_usec()


func _resolve_environment_runtime_wager_action(game_id: String, action_id: String, state_key: String) -> void:
	if app.run_state == null or app.library == null or game_id.is_empty():
		return
	var game := app._game_module_for_id(game_id)
	if game == null:
		app._show_message("That background game is no longer available.")
		app._refresh()
		return
	var settlement := Settlement.new(app.run_state, game)
	var original_active_game_state_keys := FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("active_game_state_keys", {}))
	var previous_state_key_context := game.transient_state_key_context()
	if not state_key.strip_edges().is_empty():
		game.set_transient_state_key_context(state_key)
		app.room_runtime.set_environment_active_game_state_key(app.run_state.current_environment, game_id, state_key)
	var wager_cost := maxi(0, game.wager_cost_for_context(action_id, 0, app.run_state, app.run_state.current_environment, {}))
	settlement.begin(app.wager_gate.wager_needs_final_bankroll_confirmation(game, action_id, 0, wager_cost))
	settlement.resolve_local(action_id, 0, {})
	var result := settlement.result
	if not _commit.call(settlement, true):
		game.set_transient_state_key_context(previous_state_key_context)
		app.room_runtime.refresh_runtime_environment_views()
		return
	app.surface_refresh.present_background_result(game, result, settlement.all_in)
	game.set_transient_state_key_context(previous_state_key_context)
	app.room_runtime.restore_environment_active_game_state_keys(app.run_state.current_environment, original_active_game_state_keys)
	if bool(result.get("ok", false)):
		app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	if bool(result.get("ok", false)):
		app._apply_post_action_environment_interrupt("environment_game")
	app.room_runtime.refresh_runtime_environment_views()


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
