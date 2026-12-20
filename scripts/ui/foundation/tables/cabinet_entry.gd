extends RefCounted

signal practice_exited

var app: FoundationMain
var _blackjack_surface_opened := false
var _abandoned_cabinet_art_paths: Array[String] = []
var _cabinet_loading_overlay: CenterContainer
var _cabinet_loading_label: Label


func _init(scene: FoundationMain) -> void:
	app = scene


func table_change_targets() -> Dictionary:
	if app.current_game == null or app.run_state == null or app.game_exit_settle_active or app.run_state.is_terminal() \
			or app.run_state.grand_casino_duel_active(app.run_state.current_environment) or app._closing_time_blocks_environment_actions() \
			or app.current_game.requires_chunked_exit_settle(app.run_state, app.run_state.current_environment):
		return {}
	var environment := app.run_state.current_environment
	var states: Dictionary = environment.get("game_states", {})
	var tables := {}
	var machines := {}
	# Use the same physical objects as the room. A barred table can still
	# be inspected on the floor, so check playability independently of focus.
	for object: Dictionary in app._interactable_object_view_list():
		if object.get("object_type") != FoundationMain.CONTEXT_MODE_GAME or not object.get("enabled", false) \
				or not object.get("interactive", true) or object.get("confirm_action_id") != "enter_game":
			continue
		var game_id := str(object["source_id"])
		var object_id := str(object["object_id"])
		var target_key := app.room_catalog.game_state_key_from_object_id(object_id, game_id)
		# Several cabinets can share one game module. Exclude the occupied
		# seat by its physical key, not every machine in the bank.
		if target_key == app.current_game_state_key or game_id not in environment.get("game_ids", []):
			continue
		var state: Dictionary = states.get(target_key, {})
		if not _table_can_take_wager(game_id, state):
			continue
		var targets := machines if game_id in FoundationMain.MACHINE_GAME_IDS else tables
		targets[object_id] = {"id": object_id, "game_id": game_id, "state_key": target_key, "label": str(object["label"]), "enabled": true}
	# Prefer another table for a direct, single-step response.
	tables.merge(machines)
	return tables


func _table_can_take_wager(game_id: String, state: Dictionary) -> bool:
	var game := app._game_module_for_id(game_id)
	if game == null or state.get("barred", false) or state.get("table_barred", false) \
			or state.get("street_dispersed", false) or state.get("locked_down", false):
		return false
	var environment := app.run_state.current_environment
	# Fixed-price machines can cost more than their generic one-credit floor.
	if game_id == "pull_tabs" and state.has("deals"):
		for deal: Dictionary in state["deals"]:
			var price := maxi(1, int(deal.get("price", 1)))
			if int(deal.get("remaining", 0)) > 0 and app.run_state.preview_grand_casino_wager_funding(game_id, price, environment).get("ok", false):
				return true
		return false
	if game_id == "video_poker" and state.has("coin_denominations"):
		var hands := maxi(1, int(state.get("multi_hand_count", 1)))
		for coin: Dictionary in state["coin_denominations"]:
			var bet := hands * maxi(1, int(coin.get("credits", 1)))
			if app.run_state.preview_grand_casino_wager_funding(game_id, bet, environment).get("ok", false):
				return true
		return false
	# Avoid slot.actions() here. It initializes a cabinet even on Back.
	var minimum := 2 if game_id == "slot" else int(game.actions(app.run_state, environment).get("stake_floor", 1))
	minimum = maxi(minimum, int(state.get("table_minimum", 1)))
	return bool(app.run_state.preview_grand_casino_wager_funding(game_id, minimum, environment).get("ok", false))


func enter_first_available_game() -> void:
	if app.run_state == null:
		return
	var game_ids := FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("game_ids", []))
	if game_ids.is_empty():
		app._show_message("No game is available in this environment.")
		return
	enter_game(game_ids[0])


func enter_game(game_id: String, state_key: String = "", from_room_input: bool = false) -> bool:
	if app.run_state != null and app.run_state.grand_casino_duel_active(app.run_state.current_environment):
		return enter_grand_casino_duel_surface()
	var clean_game_id := game_id.strip_edges()
	var clean_state_key := state_key.strip_edges()
	if clean_state_key.is_empty():
		clean_state_key = clean_game_id
	var object_id := "game:%s" % clean_state_key
	if app.scene_overlays.guard_player_input_route(false, object_id):
		return false
	return enter_game_after_input_guard(clean_game_id, clean_state_key, object_id, from_room_input)


func enter_game_after_input_guard(clean_game_id: String, clean_state_key: String, object_id: String, from_room_input: bool = false, prepared_room_revision: int = 0, stage_cabinet_presentation: bool = false) -> bool:
	var definition := app.library.game(clean_game_id)
	if definition.is_empty():
		app._show_message("Game definition is missing.")
		return false
	var load_paths: Array = FoundationMain.WEB_CABINET_LOAD_ORDER.get(clean_game_id, [])
	var module_path := str(definition.get("module_path", ""))
	if from_room_input and not load_paths.is_empty() and module_path == load_paths.back() \
			and app._should_stage_cabinet_open() and not app.game_module_cache.has(clean_game_id) \
			and _cabinet_is_available(clean_game_id, object_id):
		if ResourceLoader.has_cached(module_path):
			return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, [], app._game_display_name(clean_game_id))
		if not app.script_prewarm_terminal_results.has(module_path):
			return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, load_paths, app._game_display_name(clean_game_id))
	if from_room_input and clean_game_id == "blackjack" and not _blackjack_surface_opened \
			and _cabinet_is_available(clean_game_id, object_id):
		var script_paths := [] if ResourceLoader.has_cached(module_path) else load_paths
		return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, script_paths, app._game_display_name(clean_game_id))
	if from_room_input and clean_game_id == "scratch_tickets" \
			and _cabinet_is_available(clean_game_id, object_id):
		var scratch_module: GameModule = app.game_module_cache.get(clean_game_id)
		if scratch_module == null:
			var script_paths := [] if ResourceLoader.has_cached(module_path) else load_paths
			return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, script_paths, app._game_display_name(clean_game_id))
		var art_paths := _cold_scratch_cabinet_art_paths(scratch_module)
		if not art_paths.is_empty():
			return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, [], app._game_display_name(clean_game_id))
	var game_module := app._game_module_for_id(clean_game_id)
	if game_module == null:
		app._show_message("This game is not ready here.")
		return false
	app._clear_recent_result_feedback()
	_bind_game(game_module, clean_game_id, clean_state_key)
	var slot_wager_recovery := _recover_stranded_slot_wager_on_entry()
	if app._current_game_uses_action_authority() and bool(app.action_authority_contract.get("automatic_pending_recovery", false)):
		var entry_recovery := app._sealed_action_host_rollback_pending_delivery()
		if not bool(entry_recovery.get("ok", false)):
			push_error("Blackjack could not restore its prior table state on entry: %s" % str(entry_recovery.get("diagnostic_detail", entry_recovery.get("error_code", "unknown"))))
	app.room_runtime.invalidate_schedule(app.run_state.current_environment)
	var result := _enter_bound_game(object_id, false)
	app.selected_stake = app._default_stake()
	app._store_current_game_surface_ui_state(app.current_game.restored_surface_ui_state(app.run_state, app.run_state.current_environment))
	var restored_surface_wager := app.current_game.restored_surface_stake(app.game_surface_ui_state)
	if restored_surface_wager > 0:
		app.selected_stake = restored_surface_wager
	app._show_message(str(result.get("message", "")))
	if bool(slot_wager_recovery.get("handled", false)):
		app._show_message(str(slot_wager_recovery.get("message", "")))
		app.autosaves.save_run("Autosaved recovered wager.")
	if stage_cabinet_presentation:
		app._pending_cabinet_open = {
			"run": app.run_state, "environment": app.run_state.current_environment, "game": game_module,
			"simulation_msec": app._environment_simulation_time_msec(), "presentation_stage": 0,
			"prepared_room_revision": prepared_room_revision, "restored_stake": restored_surface_wager,
		}
		return true
	if prepared_room_revision != 0:
		app._refresh_foundation(prepared_room_revision)
	else:
		app._refresh()
	app._clear_selected_stake()
	if restored_surface_wager > 0:
		app.selected_stake = restored_surface_wager
	var opened := app.current_screen == FoundationMain.SCREEN_GAME and app.current_game == game_module
	if opened and clean_game_id == "blackjack":
		_blackjack_surface_opened = true
	return opened


func _bind_game(game: GameModule, game_id: String, state_key: String) -> void:
	app.surface_clock.reset_game_surface_runtime_state()
	app.surface_clock.set_active_game_binding(game_id)
	app.current_game = game
	app.current_game_state_key = state_key
	game.set_transient_state_key_context(state_key)


func _enter_bound_game(object_id: String, refresh_stale_canvas: bool) -> Dictionary:
	app.status_hud.sync_presented_bankroll_to_actual()
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_GAMES
	app._set_current_screen(FoundationMain.SCREEN_GAME)
	app.room_catalog.focus_interactable_object(object_id, refresh_stale_canvas)
	app._clear_selected_game_action()
	var result := app.current_game.enter(app.run_state, app.run_state.current_environment)
	app.status_hud.publish_game_result(result)
	return result


func _queue_cabinet_open(game_id: String, state_key: String, object_id: String, load_paths: Array, display_name: String) -> bool:
	if app.run_state == null or app.current_game != null or app.current_screen not in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT]:
		return false
	app._pending_cabinet_open = {
		"run": app.run_state, "environment": app.run_state.current_environment, "screen": app.current_screen,
		"game_id": game_id, "state_key": state_key, "object_id": object_id, "load_paths": load_paths, "step": 0,
		"first_frame": Engine.get_process_frames() + 2, "simulation_msec": app._environment_simulation_time_msec(),
	}
	if _cabinet_loading_overlay == null:
		_cabinet_loading_overlay = CenterContainer.new()
		_cabinet_loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_cabinet_loading_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var panel := app._panel_container(VisualStyle.DARK_2, VisualStyle.CYAN)
		_cabinet_loading_label = app._label("", VisualStyle.TYPE_BODY_LARGE)
		_cabinet_loading_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		panel.add_child(_cabinet_loading_label)
		_cabinet_loading_overlay.add_child(panel)
		app.add_child(_cabinet_loading_overlay)
	_cabinet_loading_label.text = "Opening %s…" % display_name
	_cabinet_loading_overlay.show()
	_cabinet_loading_overlay.move_to_front()
	return true


func advance_cabinet_open() -> void:
	var opening := app._pending_cabinet_open
	if opening.has("presentation_stage"):
		_advance_cabinet_open_presentation(opening)
		return
	if app.run_state == null or app.run_state != opening["run"] or app.current_screen != opening["screen"] \
			or app.current_game != null or not is_same(app.run_state.current_environment, opening["environment"]):
		clear_cabinet_open()
		return
	if Engine.get_process_frames() < int(opening["first_frame"]):
		return
	var step := int(opening["step"])
	var load_paths: Array = opening["load_paths"]
	if step < load_paths.size() and not app._should_stage_cabinet_open():
		var module_path: String = load_paths.back()
		if app.script_prewarm_thread != null:
			if app.script_prewarm_thread.is_alive():
				return
			app.script_loader.join_active_script_prewarm_worker()
		if not ResourceLoader.has_cached(module_path) and not app.script_prewarm_terminal_results.has(module_path):
			var pending_requests := app.game_module_script_prewarm_requests
			pending_requests.erase(module_path)
			app.game_module_script_prewarm_requests = {module_path: true}
			app.script_loader.start_next_script_prewarm_worker()
			app.game_module_script_prewarm_requests.merge(pending_requests)
			return
		step = load_paths.size() - 1
	while step < load_paths.size():
		var path: String = load_paths[step]
		var already_loaded := ResourceLoader.has_cached(path)
		var module_step := step == load_paths.size() - 1
		if app.script_loader.load_and_publish_script_prewarm_path(path, false, module_step) == null:
			clear_cabinet_open()
			app._show_message("This game is not ready here.")
			return
		step += 1
		opening["step"] = step
		if not already_loaded:
			return
	var object_id := str(opening["object_id"])
	var game_id := str(opening["game_id"])
	if game_id == "scratch_tickets" and not bool(opening.get("art_ready", false)):
		if _advance_scratch_cabinet_art(opening):
			opening["art_ready"] = true
		return
	if game_id in ["pull_tabs", "scratch_tickets", "video_poker"] and not opening.has("prepared_room_revision"):
		app._prepare_room_presentation_at_boundary()
		opening["prepared_room_revision"] = app.run_state.room_presentation_revision()
		return
	clear_cabinet_open()
	if not app.room_catalog.room_action_authority_available() or app.scene_overlays.guard_player_input_route(false, object_id, false):
		return
	if _cabinet_is_available(game_id, object_id):
		app._scratch_cabinet_entry_art = opening.get("art_resources", [])
		var stage_presentation := game_id == "scratch_tickets" or (game_id == "blackjack" and not _blackjack_surface_opened)
		if not enter_game_after_input_guard(game_id, str(opening["state_key"]), object_id, false, int(opening.get("prepared_room_revision", 0)), stage_presentation):
			app._scratch_cabinet_entry_art.clear()
		elif stage_presentation:
			_cabinet_loading_overlay.show()


func _advance_cabinet_open_presentation(opening: Dictionary) -> void:
	if app.current_game != opening["game"] or app.run_state != opening["run"] \
			or not is_same(app.run_state.current_environment, opening["environment"]):
		clear_cabinet_open()
		return
	var stage := int(opening["presentation_stage"])
	opening["presentation_stage"] = stage + 1
	match stage:
		0:
			app._invalidate_run_screen_layout()
			var room_unchanged := app._refresh_run_boundary()
			if not room_unchanged or app.run_state.room_presentation_revision() != int(opening["prepared_room_revision"]) \
					or app._room_catalog_publication.is_empty():
				app._prepare_room_presentation_at_boundary()
		1:
			app._render_prepared_environment_header()
			app._render_prepared_environment_details()
		2:
			opening["game_snapshot"] = app._game_view_snapshot(true)
		3:
			app.room_catalog.render_foundation_snapshots({}, opening["game_snapshot"])
			opening.erase("game_snapshot")
		4:
			app._render_prepared_environment_overlays()
			app._finish_run_refresh_controls()
			app._clear_selected_stake()
			if int(opening["restored_stake"]) > 0:
				app.selected_stake = int(opening["restored_stake"])
			if app.current_game.get_id() == "blackjack":
				_blackjack_surface_opened = true
			clear_cabinet_open()


func _cold_scratch_cabinet_art_paths(game: GameModule) -> PackedStringArray:
	var paths := PackedStringArray()
	for path: String in game.call("cabinet_art_paths", app.run_state, app.run_state.current_environment):
		if not ResourceLoader.has_cached(path):
			paths.append(path)
	return paths


func _advance_scratch_cabinet_art(opening: Dictionary) -> bool:
	if not _abandoned_cabinet_art_paths.is_empty():
		return false
	if not opening.has("art_paths"):
		var game := app._game_module_for_id("scratch_tickets")
		opening["art_paths"] = _cold_scratch_cabinet_art_paths(game) if game != null else PackedStringArray()
		opening["art_cursor"] = 0
		opening["art_resources"] = []
		var requested: Array[String] = []
		opening["art_requested"] = requested
		if not app._should_stage_cabinet_open():
			for path: String in opening["art_paths"]:
				if ResourceLoader.load_threaded_request(path) == OK:
					requested.append(path)
			return requested.is_empty()
	if not app._should_stage_cabinet_open():
		var requested: Array[String] = opening["art_requested"]
		_collect_cabinet_art(requested, opening["art_resources"])
		return requested.is_empty()
	var paths: PackedStringArray = opening["art_paths"]
	var cursor := int(opening["art_cursor"])
	if cursor >= paths.size():
		return true
	var path := paths[cursor]
	var loaded := ResourceLoader.load(path) if ResourceLoader.exists(path) else null
	if loaded != null:
		opening["art_resources"].append(loaded)
	opening["art_cursor"] = cursor + 1
	return false


func _cabinet_is_available(game_id: String, object_id: String) -> bool:
	var cabinet := app._interactable_object(object_id)
	return str(cabinet.get("object_type", "")) == FoundationMain.CONTEXT_MODE_GAME and str(cabinet.get("source_id", "")) == game_id \
		and bool(cabinet.get("enabled", true)) and bool(cabinet.get("interactive", true))


func poll_abandoned_cabinet_art() -> void:
	if not _abandoned_cabinet_art_paths.is_empty():
		_collect_cabinet_art(_abandoned_cabinet_art_paths, [])


func _collect_cabinet_art(requested: Array[String], resources: Array) -> void:
	for index in range(requested.size() - 1, -1, -1):
		var path := requested[index]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			var loaded := ResourceLoader.load_threaded_get(path)
			if loaded != null:
				resources.append(loaded)
		requested.remove_at(index)


func clear_cabinet_open() -> void:
	_abandoned_cabinet_art_paths.append_array(app._pending_cabinet_open.get("art_requested", []))
	if not app._pending_cabinet_open.is_empty() and app.run_state == app._pending_cabinet_open["run"] \
			and is_same(app.run_state.current_environment, app._pending_cabinet_open["environment"]):
		app.environment_clock_epoch_offset_msec += int(app._pending_cabinet_open["simulation_msec"]) - app._environment_simulation_time_msec()
	app._pending_cabinet_open = {}
	if is_instance_valid(_cabinet_loading_overlay):
		_cabinet_loading_overlay.hide()


func _recover_stranded_slot_wager_on_entry() -> Dictionary:
	if app.run_state == null or app.current_game == null or app.current_game.get_id() != "slot":
		return {}
	var ledger := app._sealed_action_host_ledger(app.run_state, false, true)
	if ledger.is_empty():
		return {}
	var pending: Dictionary = ledger.get("pending_delivery", {})
	if pending.is_empty() or str(pending.get("action_id", "")) != "spin":
		return {}
	var cost := app.current_game.wager_cost_for_context("spin", 0, app.run_state, app.run_state.current_environment)
	var capacity := app.run_state.wager_capacity_for_game("slot", app.run_state.current_environment)
	if cost <= 0 or int(pending.get("stake", 0)) != cost or capacity <= 0 or capacity > cost:
		return {}
	var request_key := str(pending.get("request_key", ""))
	if request_key.is_empty() or (ledger.get("request_cache", {}) as Dictionary).has(request_key):
		return {}
	for entry_value in ledger.get("journal", []):
		if typeof(entry_value) == TYPE_DICTIONARY and str((entry_value as Dictionary).get("request_key", "")) == request_key:
			return {}
	var canceled := app._sealed_action_host_surface_intent("slot_cancel_pending", 0, false, app._current_game_surface_input_time_msec())
	if not bool(canceled.get("handled", false)):
		return {}
	app.current_game.surface_pause_repeating_action_for_confirmation({}, app.run_state, app.run_state.current_environment)
	return {"handled": true, "message": "Unfinished Auto wager canceled. Choose a bet to continue."}


func enter_grand_casino_duel_surface() -> bool:
	if app.run_state == null or not app.run_state.grand_casino_duel_active(app.run_state.current_environment):
		return false
	var rollback := app.ui_recovery.capture()
	if str(app.run_state.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID:
		var room_result := app.generator.enter_grand_casino_room_result(app.run_state, RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID)
		if not bool(room_result.get("ok", false)):
			app.ui_recovery.restore(rollback)
			var room_errors := FoundationMain.JsonCoerceScript._copy_array(room_result.get("errors", []))
			app._show_message(str(room_errors[0]) if not room_errors.is_empty() else "The back room could not be entered safely.")
			app._refresh()
			return false
	var prepared_surface := prepare_grand_casino_duel_surface()
	if prepared_surface.is_empty():
		app.ui_recovery.restore(rollback)
		return false
	enter_prepared_grand_casino_duel_surface(prepared_surface)
	return true


func prepare_grand_casino_duel_surface() -> Dictionary:
	if app.run_state == null or not app.run_state.grand_casino_duel_active(app.run_state.current_environment):
		return {}
	var duel_game_ids := FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("game_ids", []))
	var local_flags := FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("local_narrative_flags", {}))
	var duel_game_id := str(local_flags.get("showdown_game_id", "")).strip_edges()
	if duel_game_id.is_empty() or not duel_game_ids.has(duel_game_id):
		return {}
	var game_module := app._game_module_for_id(duel_game_id)
	if game_module == null:
		return {}
	return {"game_id": duel_game_id, "module": game_module}


func enter_prepared_grand_casino_duel_surface(prepared_surface: Dictionary) -> void:
	var duel_game_id: String = prepared_surface["game_id"]
	var game_module: GameModule = prepared_surface["module"]
	_bind_game(game_module, duel_game_id, duel_game_id)
	var result := _enter_bound_game("game:%s" % duel_game_id, true)
	var duel := app.run_state.grand_casino_duel_status()
	app.selected_stake = maxi(1, int(duel.get("ante", 20)))
	app._show_message(str(result.get("message", "Rourke cuts the cards.")))
	app.autosaves.save_run("Duel autosaved.")
	if app.game_surface_canvas != null:
		app.game_surface_canvas.call_deferred("grab_focus")
	app._refresh()


func request_exit() -> void:
	if app.game_exit_settle_active:
		return
	if app.current_game != null and app.current_game.has_method("request_exit") and not app.current_game.call("request_exit", app.run_state.current_environment):
		app._refresh()
		return
	if app.current_game != null and app.run_state != null and app.current_game.requires_chunked_exit_settle(app.run_state, app.run_state.current_environment):
		app.surface_refresh.invalidate_deferred_embedded_action_refresh()
		app.game_exit_settle_active = true
		app._show_message("Leaving...")
		app.last_game_exit_final_projection_rendered = false
		var begin := app.current_game.begin_chunked_exit_settle(app.run_state, app.run_state.current_environment)
		if not bool(begin.get("done", false)):
			app.call_deferred("_finish_chunked_game_exit")
			return
		app.game_exit_settle_active = false
	complete_back_to_environment()


func complete_back_to_environment() -> void:
	if app.current_game != null and app.current_game.get_id() == "scratch_tickets" and app.run_state != null:
		var machine: Dictionary = app.run_state.current_environment.get("game_states", {}).get("scratch_tickets", {})
		machine["line"] = ""
		machine["player_pickup_priority"] = false
		if not machine.get("tray_stack", []).is_empty():
			machine["deliver_to_wallet"] = true
	var glide_back := app.current_game != null and app.current_game.uses_room_focus()
	if app._crt_practice_active():
		practice_exited.emit()
		return
	app.status_hud.sync_presented_bankroll_to_actual()
	app.surface_clock.release_game_surface()
	app.room_runtime.invalidate_schedule(app.run_state.current_environment if app.run_state != null else {})
	app._clear_recent_result_feedback()
	app.room_catalog.queue_room_publication_check()
	app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
	app.scene_overlays.clear_input_guard_modal_state()
	app._clear_selected_game_action()
	app._clear_selected_stake()
	app.room_catalog.clear_interaction_focus(glide_back, false)
	if app.environment_canvas != null:
		app.environment_canvas.set_selected_object("", not glide_back)
	if not app.pending_post_purchase_affinity_result.is_empty():
		app.inventory_ui.focus_post_purchase_affinity(app.pending_post_purchase_affinity_result)
		app.pending_post_purchase_affinity_result = {}
	app._show_message("Choose a game, answer trouble, buy gear, or move on.")
	app._refresh()
