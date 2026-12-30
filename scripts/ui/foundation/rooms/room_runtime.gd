extends RefCounted

signal views_refreshing

const ScratchVendorTermsScript := preload("res://scripts/core/scratch_vendor_terms.gd")
const WEB_STORED_GRAND_CASINO_RUNTIME_INTERVAL_MSEC := 1500
const ENVIRONMENT_RUNTIME_STATE_KEY_CACHE_LIMIT := 64

var app: FoundationMain
var scheduler := EnvironmentRuntimeScheduler.new()
var _state_key_cache: Dictionary = {}
var _scratch_keys: Dictionary = {}
var environment_runtime_quiet_frames := 0


func _init(scene: FoundationMain) -> void:
	app = scene


func reset_for_run() -> void:
	_state_key_cache.clear()
	_scratch_keys.clear()
	scheduler.clear()


# A partial heat update can finish here. Other changes need a room refresh after the clock advances.
func advance_ticket_line(machine: Dictionary, delta: float) -> bool:
	var game := app._game_module_for_id("scratch_tickets")
	if game == null:
		return false
	var at_cabinet := app.current_screen == FoundationMain.SCREEN_GAME and app.current_game != null and app.current_game.get_id() == "scratch_tickets"
	var collected := int(machine.get("scalper_cleared_count", 0))
	var deliveries := int(machine.get("restock_event_count", 0))
	var line := str(machine.get("line", ""))
	var heat := app.run_state.suspicion_level()
	var now: int = app._current_game_surface_input_time_msec() if at_cabinet else 0
	var update: Dictionary = game.call("advance_line_update", app.run_state, app.run_state.current_environment, delta, at_cabinet, now)
	if update.is_empty():
		return false
	var milestone := at_cabinet and floori(heat / 5.0) != floori(app.run_state.suspicion_level() / 5.0)
	if collected != int(machine.get("scalper_cleared_count", 0)) or deliveries != int(machine.get("restock_event_count", 0)) \
			or line != str(machine.get("line", "")) or milestone:
		app.autosaves.save_run("Ticket machine saved.")
	if at_cabinet and not milestone and update.has("queue_heat") and not app.run_state.is_tutorial_run():
		app._refresh_foundation(0, false, update)
		return false
	if not at_cabinet and app.current_screen != FoundationMain.SCREEN_ENVIRONMENT:
		return false
	app._refresh_run_boundary()
	return true


func ticket_counter() -> GameModule:
	if not OS.has_feature("web") or app.game_module_script_cache.has(FoundationMain.SCRATCH_TICKETS_MODULE_PATH) or app.game_module_cache.has("scratch_tickets"):
		return app._game_module_for_id("scratch_tickets")
	var script := app.script_prewarm_terminal_results.get(FoundationMain.SCRATCH_COUNTER_PATH) as Script
	if script == null:
		script = app.script_loader.load_and_publish_script_prewarm_path(FoundationMain.SCRATCH_COUNTER_PATH)
	if script == null:
		return app._game_module_for_id("scratch_tickets")
	var source := app.room_game_source_cache.get("scratch_tickets") as GameModule
	if source == null or source.get_script() != script:
		var definition := app.library.game("scratch_tickets") if app.library != null else {}
		if definition.get("module_path") != FoundationMain.SCRATCH_TICKETS_MODULE_PATH:
			return app._game_module_for_id("scratch_tickets")
		source = GameModuleRegistry.create_from_script(script, definition, app.library)
		app.room_game_source_cache["scratch_tickets"] = source
	return source


func advance_stored_ticket_lines(active: Dictionary, seconds: float) -> void:
	var game: GameModule
	for node: Dictionary in app.run_state.world_map.get("nodes", []):
		var stored: Dictionary = node.get("environment", {})
		var has_machine: bool = stored.get("game_states", {}).has("scratch_tickets")
		if not has_machine:
			if node.get("id") != ScratchVendorTermsScript.GAS or active.get("archetype_id") == ScratchVendorTermsScript.GAS \
					or not ScratchVendorTermsScript.needs_unvisited_gas_tick(app.run_state):
				continue
		elif stored.get("id", "") == active.get("id", ""):
			continue
		if game == null:
			game = ticket_counter()
			if game == null:
				return
		if has_machine:
			game.call("advance_line", app.run_state, stored, seconds, false, 0)
		else:
			game.call("advance_unvisited_gas", app.run_state, seconds)


func advance() -> void:
	if app.foreground_game_action_runtime_quiet_pending:
		app.foreground_game_action_runtime_quiet_pending = false
		return
	if environment_runtime_quiet_frames > 0:
		environment_runtime_quiet_frames -= 1
		return
	if app.game_surface_auto_resolving or app.run_state == null or app.library == null or app.run_state.is_terminal():
		return
	if (app.current_screen != FoundationMain.SCREEN_ENVIRONMENT and app.current_screen != FoundationMain.SCREEN_GAME) or app.meta_session_active:
		return
	if _foreground_game_blocks_environment_runtime():
		return
	if app.input_policy.simulation_progression_paused():
		return
	var now_msec := app._environment_simulation_time_msec()
	var scanned := _advance_environment_game_runtime_for_environment(app.run_state.current_environment, now_msec)
	if app.run_state.is_terminal() or app.input_policy.simulation_progression_paused():
		return
	if not scanned:
		scanned = _advance_grand_casino_stored_main_floor_slot_runtime(now_msec)
	if scanned:
		environment_runtime_quiet_frames = 1


func _advance_environment_game_runtime_for_environment(environment_data: Dictionary, now_msec: int, game_ids_override: Array = []) -> bool:
	var game_ids_value: Variant = game_ids_override if not game_ids_override.is_empty() else environment_data.get("game_ids", [])
	if typeof(game_ids_value) != TYPE_ARRAY or (game_ids_value as Array).is_empty():
		return false
	var current_environment_id := str(app.run_state.current_environment.get("id", ""))
	var environment_id := str(environment_data.get("id", ""))
	var same_environment := current_environment_id == environment_id
	if environment_id.is_empty():
		return false
	if scheduler.needs_reconcile(environment_id, now_msec, int(environment_data.get("environment_runtime_revision", 0))):
		_rebuild_environment_runtime_schedule(environment_data, game_ids_value as Array, now_msec, same_environment)
	var due: Dictionary = scheduler.take_due(environment_id, now_msec)
	if due.is_empty():
		return false
	var game_id := str(due.get("game_id", ""))
	var state_key := str(due.get("state_key", ""))
	var game := app._game_module_for_id(game_id)
	if game == null or not game.environment_runtime_enabled():
		return false
	if _environment_runtime_state_is_foreground(environment_data, game_id, state_key, same_environment):
		return false
	var previous_state_key_context := game.transient_state_key_context()
	game.set_transient_state_key_context(state_key)
	var compact_action_rollback := game.host_action_rollback_snapshot("spin", app.run_state, environment_data) if same_environment else {}
	var uses_compact_action_rollback := bool(compact_action_rollback.get("supported", false))
	var boundary_rollback_run := app.run_state.capture_runtime_rollback() if same_environment and not uses_compact_action_rollback else {}
	var original_keys: Variant = environment_data.get("active_game_state_keys")
	var using_scratch_active_keys := typeof(original_keys) != TYPE_DICTIONARY
	var active_keys := _active_keys_for_tick(environment_data, original_keys)
	var had_active_key := active_keys.has(game_id)
	var previous_active_key: Variant = active_keys.get(game_id)
	active_keys[game_id] = state_key
	var runtime_wager_cost := maxi(0, game.wager_cost_for_context("spin", 0, app.run_state, environment_data, {}))
	if app.wager_gate.wager_needs_final_bankroll_confirmation(game, "spin", 0, runtime_wager_cost, {}, environment_data):
		app.wager_gate.pause_repeating_action(game, environment_data, {}, "Autoplay paused for confirmation.")
		_reschedule_environment_runtime_fixture(environment_data, game, game_id, state_key, now_msec)
		var wager := FoundationMain.WagerGate.PendingWager.new("spin", runtime_wager_cost, runtime_wager_cost, true)
		wager.source_game_id = game_id
		wager.source_game_state_key = state_key
		app.popup_choices.confirm_wager(wager)
		app._show_message("%s autoplay needs your approval before risking your last cash." % game.get_display_name())
		_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
		game.set_transient_state_key_context(previous_state_key_context)
		refresh_runtime_environment_views()
		return true
	var rng := app.run_state.create_rng()
	var command := game.environment_runtime_tick(app.run_state, environment_data, rng, now_msec)
	_reschedule_environment_runtime_fixture(environment_data, game, game_id, state_key, now_msec)
	var handled := bool(command.get("handled", false))
	if not handled or not same_environment:
		_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
		game.set_transient_state_key_context(previous_state_key_context)
		if handled:
			_commit_offscreen_environment_runtime_command(command, rng)
		return true
	var audio_cue := str(command.get("audio_cue", ""))
	if not audio_cue.is_empty():
		app.game_audio.play_environment_cue(audio_cue, float(command.get("audio_cue_volume_db", -1.0)))
	var result: Dictionary = command.get("result", {})
	if not result.is_empty():
		if bool(result.get("ok", false)):
			if not app._advance_environment_turns_checked(1):
				if uses_compact_action_rollback:
					if not game.restore_host_action_rollback(compact_action_rollback, app.run_state, environment_data):
						push_error("Game module failed to restore its background runtime rollback token.")
				else:
					app.run_state.restore_runtime_rollback(boundary_rollback_run)
				_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
				game.set_transient_state_key_context(previous_state_key_context)
				refresh_runtime_environment_views()
				return false
			if bool(result.get("host_apply_result", false)):
				GameModule.apply_result(app.run_state, result, rng)
			app.run_ending.evaluate_run_terminal_state()
			if app.run_state.is_terminal():
				_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
				game.set_transient_state_key_context(previous_state_key_context)
				app._render_environment_screen()
				return true
		var receipt := _environment_runtime_result_receipt(result)
		app.last_environment_runtime_result = receipt
		if app.current_game == null:
			app.status_hud.publish_game_result(receipt)
			app.last_item_result = {}
			app.last_hook_result = {}
			app._show_message(str(result.get("message", "")))
		elif bool(command.get("attention", false)) or bool(result.get("slot_pending_feature", false)):
			app._show_message(str(result.get("message", command.get("message", ""))))
		_patch_environment_game_runtime_presentation(game, state_key)
		_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
		game.set_transient_state_key_context(previous_state_key_context)
		advance_alcohol_absorption()
		if app.current_game != null:
			if not app.current_game.foundation_save_ready(app.run_state, app.run_state.current_environment):
				app.autosaves.save_run("Autosaved.")
			else:
				app.autosaves.prepare_foundation_run_save()
				app.autosaves.queue_environment_runtime_autosave()
		else:
			app.autosaves.queue_environment_runtime_autosave()
	elif command.has("message"):
		app._show_message(str(command.get("message", "")))
		refresh_runtime_environment_views()
	_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
	game.set_transient_state_key_context(previous_state_key_context)
	return true


func _patch_environment_game_runtime_presentation(game: GameModule, state_key: String) -> void:
	if game == null or app.run_state == null or app.environment_canvas == null:
		return
	var state_value: Variant
	if game.has_method("environment_object_state_for_state_key"):
		state_value = game.call("environment_object_state_for_state_key", app.run_state, app.run_state.current_environment, state_key)
	else:
		state_value = game.environment_object_state(app.run_state, app.run_state.current_environment)
	if typeof(state_value) != TYPE_DICTIONARY:
		return
	var object_state := state_value as Dictionary
	if object_state.is_empty():
		return
	var object_id := "game:%s" % state_key
	if app.interactable_object_catalog_cache_valid:
		for index in range(app.interactable_object_catalog_cache.size()):
			var object_value: Variant = app.interactable_object_catalog_cache[index]
			if typeof(object_value) != TYPE_DICTIONARY or str(object_value.get("object_id", "")) != object_id:
				continue
			var object_record := (object_value as Dictionary).duplicate(false)
			object_record["status_summary"] = str(object_state.get("status_summary", ""))
			object_record["state_badge"] = str(object_state.get("state_badge", ""))
			object_record["runtime_state"] = FoundationMain.JsonCoerceScript._copy_dict(object_state.get("runtime_state", {}))
			object_record["visual_state"] = FoundationMain.JsonCoerceScript._copy_dict(object_state.get("visual_state", {}))
			app.interactable_object_catalog_cache = app.interactable_object_catalog_cache.duplicate()
			app.interactable_object_catalog_cache[index] = object_record
			app.interactable_object_view_cache_valid = false
			break
	app.environment_canvas.apply_interactable_object_state_patch(object_id, object_state)
	if app.structured_hud != null:
		app.structured_hud.render_bankroll(app._presented_bankroll())
		app.structured_hud.render_clock(app.FoundationHudViewModelScript.clock_model(app.run_state))
	app._refresh_character_offer_visibility()


func _rebuild_environment_runtime_schedule(environment_data: Dictionary, game_ids: Array, now_msec: int, same_environment: bool) -> void:
	var environment_id := str(environment_data.get("id", ""))
	var entries: Array = []
	var original_keys: Variant = environment_data.get("active_game_state_keys")
	var using_scratch_active_keys := typeof(original_keys) != TYPE_DICTIONARY
	var active_keys := _active_keys_for_tick(environment_data, original_keys)
	var order_index := 0
	for game_id_value in game_ids:
		var game_id := str(game_id_value)
		var game := app._room_game_source_for_id(game_id)
		if game == null or not game.environment_runtime_enabled():
			continue
		var previous_state_key_context := game.transient_state_key_context()
		var had_active_key := active_keys.has(game_id)
		var previous_active_key: Variant = active_keys.get(game_id)
		for state_key_value in _environment_runtime_state_keys(environment_data, game_id):
			var state_key := str(state_key_value)
			if _environment_runtime_state_is_foreground(environment_data, game_id, state_key, same_environment):
				continue
			game.set_transient_state_key_context(state_key)
			active_keys[game_id] = state_key
			var due_msec := game.environment_runtime_next_due_msec(app.run_state, environment_data, now_msec)
			if due_msec >= 0:
				entries.append({
					"game_id": game_id,
					"state_key": state_key,
					"due_msec": due_msec,
					"tie_key": "%04d|%s|%s" % [order_index, game_id, state_key],
				})
			order_index += 1
		_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, false)
		game.set_transient_state_key_context(previous_state_key_context)
	if using_scratch_active_keys:
		environment_data.erase("active_game_state_keys")
		_scratch_keys.clear()
	scheduler.replace(environment_id, entries, now_msec, int(environment_data.get("environment_runtime_revision", 0)))


func _reschedule_environment_runtime_fixture(environment_data: Dictionary, game: GameModule, game_id: String, state_key: String, now_msec: int) -> void:
	var environment_id := str(environment_data.get("id", ""))
	if environment_id.is_empty() or game == null:
		return
	var due_msec := game.environment_runtime_next_due_msec(app.run_state, environment_data, now_msec)
	scheduler.upsert(environment_id, {
		"game_id": game_id,
		"state_key": state_key,
		"due_msec": due_msec,
		"tie_key": "%s|%s" % [game_id, state_key],
	}, int(environment_data.get("environment_runtime_revision", 0)))


func invalidate_schedule(environment_data: Dictionary = {}) -> void:
	var source := environment_data if not environment_data.is_empty() else (app.run_state.current_environment if app.run_state != null else {})
	var environment_id := str(source.get("id", ""))
	if not environment_id.is_empty():
		scheduler.invalidate(environment_id)


func _environment_runtime_result_receipt(result: Dictionary) -> Dictionary:
	var receipt := result.duplicate(false)
	for key in [
		"slot_animation_plan",
		"slot_reel_timeline",
		"slot_reel_stop_times",
		"slot_grid",
		"slot_reel_stops",
		"slot_active_bonus",
		"slot_bonus_step",
	]:
		receipt.erase(key)
	if receipt.has("deltas") and typeof(receipt.get("deltas")) == TYPE_DICTIONARY:
		receipt["deltas"] = (receipt.get("deltas") as Dictionary).duplicate(true)
	return receipt


func _advance_grand_casino_stored_main_floor_slot_runtime(now_msec: int) -> bool:
	var current_archetype_id := str(app.run_state.current_environment.get("archetype_id", "")).strip_edges()
	if not [
		RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID,
		RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID,
	].has(current_archetype_id):
		return false
	if OS.has_feature("web") and now_msec - app.stored_grand_casino_runtime_last_msec < WEB_STORED_GRAND_CASINO_RUNTIME_INTERVAL_MSEC:
		return false
	var main_floor := app.run_state.peek_grand_casino_room_environment(RunState.GRAND_CASINO_ARCHETYPE_ID)
	var main_floor_slot_id := _main_floor_slot_game_id()
	if main_floor_slot_id.is_empty() or main_floor.is_empty() or not FoundationMain.JsonCoerceScript._raw_string_array(main_floor.get("game_ids", [])).has(main_floor_slot_id):
		return false
	app.stored_grand_casino_runtime_last_msec = now_msec
	var scanned := _advance_environment_game_runtime_for_environment(main_floor, now_msec, [main_floor_slot_id])
	if scanned:
		app.run_state.store_grand_casino_room_environment(main_floor)
	return scanned


func _commit_offscreen_environment_runtime_command(command: Dictionary, rng: RngStream) -> void:
	var result_value: Variant = command.get("result", {})
	var result: Dictionary = result_value as Dictionary if typeof(result_value) == TYPE_DICTIONARY else {}
	if result.is_empty():
		return
	if bool(result.get("ok", false)):
		_apply_background_game_result(result, rng)
		app.run_ending.evaluate_run_terminal_state()
	if bool(command.get("attention", false)) or bool(result.get("slot_pending_feature", false)):
		app.last_environment_runtime_result = _environment_runtime_result_receipt(result)
	app.autosaves.queue_environment_runtime_autosave()


func _apply_background_game_result(result: Dictionary, rng: RngStream) -> void:
	var deltas_value: Variant = result.get("deltas", {})
	var deltas: Dictionary = (deltas_value as Dictionary).duplicate(false) if typeof(deltas_value) == TYPE_DICTIONARY else {}
	deltas = app.run_state.route_grand_casino_game_currency(result, deltas)
	var bankroll_delta := int(deltas.get("bankroll_delta", 0))
	if bankroll_delta != 0:
		app.run_state.change_bankroll(bankroll_delta)
	var chips_delta := int(deltas.get("chips_delta", 0))
	if chips_delta != 0:
		app.run_state.change_grand_casino_chips(chips_delta)
	if rng != null:
		app.run_state.save_rng(rng)
	app.run_state.record_background_game_result(result)
	if bool(result.get("slot_feature_triggered", false)):
		var story_value: Variant = deltas.get("story_log", [])
		if typeof(story_value) == TYPE_ARRAY:
			for entry_value in story_value as Array:
				if typeof(entry_value) == TYPE_DICTIONARY:
					app.run_state.log_story(entry_value as Dictionary)


func _main_floor_slot_game_id() -> String:
	if app.library == null:
		return ""
	for game_value in app.library.games:
		if typeof(game_value) != TYPE_DICTIONARY:
			continue
		var game_def := game_value as Dictionary
		if str(game_def.get("module_path", "")).ends_with("scripts/games/slot.gd"):
			return str(game_def.get("id", "")).strip_edges()
	return ""


func _environment_runtime_state_keys(environment_data: Dictionary, game_id: String) -> Array:
	var environment_id := str(environment_data.get("id", ""))
	var environment_cache_value: Variant = _state_key_cache.get(environment_id)
	if typeof(environment_cache_value) == TYPE_DICTIONARY:
		var environment_cache: Dictionary = environment_cache_value
		var cached_value: Variant = environment_cache.get(game_id)
		if typeof(cached_value) == TYPE_ARRAY:
			return cached_value as Array
	var result: Array = [game_id]
	var layout_value: Variant = environment_data.get("layout", {})
	var layout: Dictionary = layout_value as Dictionary if typeof(layout_value) == TYPE_DICTIONARY else {}
	var fixture_counts_value: Variant = layout.get("game_fixture_counts", {})
	var fixture_counts: Dictionary = fixture_counts_value as Dictionary if typeof(fixture_counts_value) == TYPE_DICTIONARY else {}
	var fixture_count := maxi(1, int(fixture_counts.get(game_id, 1)))
	for fixture_index in range(1, fixture_count):
		result.append("%s:%d" % [game_id, fixture_index + 1])
	var game_states_value: Variant = environment_data.get("game_states", {})
	var game_states: Dictionary = game_states_value as Dictionary if typeof(game_states_value) == TYPE_DICTIONARY else {}
	for key_value in game_states:
		var key := str(key_value)
		if key.begins_with("%s:" % game_id) and not result.has(key):
			result.append(key)
	if _state_key_cache.size() >= ENVIRONMENT_RUNTIME_STATE_KEY_CACHE_LIMIT and not _state_key_cache.has(environment_id):
		_state_key_cache.clear()
	if not _state_key_cache.has(environment_id):
		_state_key_cache[environment_id] = {}
	(_state_key_cache[environment_id] as Dictionary)[game_id] = result
	return result


func _active_keys_for_tick(environment_data: Dictionary, original: Variant) -> Dictionary:
	if original is Dictionary:
		return original
	_scratch_keys.clear()
	environment_data["active_game_state_keys"] = _scratch_keys
	return _scratch_keys


func _restore_environment_runtime_active_key(environment_data: Dictionary, active_keys: Dictionary, game_id: String, had_active_key: bool, previous_active_key: Variant, using_scratch_active_keys: bool) -> void:
	if had_active_key:
		active_keys[game_id] = previous_active_key
	else:
		active_keys.erase(game_id)
	if using_scratch_active_keys:
		environment_data.erase("active_game_state_keys")
		_scratch_keys.clear()


func set_environment_active_game_state_key(environment_data: Dictionary, game_id: String, state_key: String) -> void:
	var active_keys := FoundationMain.JsonCoerceScript._copy_dict(environment_data.get("active_game_state_keys", {}))
	active_keys[game_id] = state_key
	environment_data["active_game_state_keys"] = active_keys


func environment_active_game_state_key(environment_data: Dictionary, game_id: String) -> String:
	var clean_game_id := game_id.strip_edges()
	var active_keys := FoundationMain.JsonCoerceScript._copy_dict(environment_data.get("active_game_state_keys", {}))
	var state_key := str(active_keys.get(clean_game_id, clean_game_id)).strip_edges()
	return state_key if not state_key.is_empty() else clean_game_id


func _environment_runtime_state_is_foreground(environment_data: Dictionary, game_id: String, state_key: String, same_environment: bool) -> bool:
	if not same_environment or app.current_game == null:
		return false
	if game_id != app.current_game.get_id():
		return false
	var foreground_state_key := app.current_game_state_key.strip_edges()
	if foreground_state_key.is_empty():
		foreground_state_key = environment_active_game_state_key(environment_data, game_id)
	return state_key == foreground_state_key


func restore_environment_active_game_state_keys(environment_data: Dictionary, active_keys: Dictionary) -> void:
	if active_keys.is_empty():
		environment_data.erase("active_game_state_keys")
	else:
		environment_data["active_game_state_keys"] = active_keys.duplicate(true)


func _foreground_game_blocks_environment_runtime() -> bool:
	if app.current_game == null:
		return false
	if app.current_game.foreground_blocks_environment_runtime_during_surface_presentation() and app.status_hud.game_surface_presentation_active():
		return true
	return app.current_game.foreground_blocks_environment_runtime(app.run_state, app.run_state.current_environment, app.game_surface_ui_state)


func advance_alcohol_absorption() -> void:
	if app.run_state == null or app.run_state.is_terminal():
		return
	var progress := app.run_state.update_drunk_absorption()
	if int(progress.get("applied", 0)) <= 0:
		return
	refresh_runtime_environment_views()


func refresh_runtime_environment_views() -> void:
	views_refreshing.emit()
	app.run_ending.evaluate_run_terminal_state()
	var keep_room_view := app._is_game_focus_mode() and app.room_catalog.room_view_is_current()
	if not keep_room_view:
		app._prepare_room_presentation_at_boundary()
	app._refresh_world_header()
	if app.status_label != null:
		app.status_label.text = app.status_hud.hud_status_text()
	if app.objective_label != null:
		app.objective_label.text = app.status_hud.objective_hud_text()
	if app.save_status_label != null:
		app.save_status_label.text = app.autosaves.save_status_text()
	app._style_hud_for_recent_consequence()
	app.report_view.refresh_environment_result_feedback()
	app.run_ending.render_run_report()
	app._render_result_panel()
	app.room_catalog.render_foundation_snapshots({}, null, keep_room_view)
