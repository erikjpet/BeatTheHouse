extends RefCounted

const TERMINAL_PERSISTENCE_RECEIPT_FLAG := "_terminal_persistence_receipt"
const TUTORIAL_PAL_DIALOGUE_ID := "tutorial_pal_guidance"
const TUTORIAL_HEAT_DIALOGUE_NODE := "heat_99"
const TUTORIAL_DRUNK_COFFEE_DIALOGUE_NODE := "drunk_coffee"
const TUTORIAL_DRUNK_COFFEE_REPEAT_DIALOGUE_NODE := "drunk_coffee_repeat"
const TUTORIAL_DRUNK_COFFEE_USED_DIALOGUE_NODE := "drunk_coffee_used"
const RunTerminalEvaluatorScript := preload("res://scripts/core/run_terminal_evaluator.gd")
const TERMINAL_GAME_RESULT_READ_MSEC := 1200

var app: FoundationMain
var _pending_all_in_result := false
var tutorial_meta_home_handoff_scheduled := false


func _init(scene: FoundationMain) -> void:
	app = scene


func render_run_report() -> void:
	if not app._rourke_resolution.is_empty() and int(app._rourke_resolution.get("step", -1)) <= 6 and app.run_state != null and app.run_state.is_terminal():
		app._rourke_resolution["terminal_presentation_pending"] = true
		return
	if app.run_report_screen == null:
		return
	var terminal := app._is_failure_screen() or app._is_victory_screen()
	var checkout := terminal and victory_checkout_active()
	var loss_pending := terminal and loss_closeout_pending()
	app.run_report_screen.visible = terminal and not checkout and not loss_pending
	if app.victory_checkout != null:
		if checkout:
			app.victory_checkout.show()
		elif app.victory_checkout.visible:
			app.victory_checkout.reset()
	if not terminal or app.run_state == null:
		return
	var bag_reward_key := JSON.stringify({
		"pending": app.run_state.pending_bag_markers(),
		"grants": app.run_state.narrative_flags.get(FoundationMain.CollectionDropServiceScript.GRANTS_FLAG, []),
		"selected": app.run_state.narrative_flags.get(CollectionDropService.SELECTED_FLAG, ""),
		"flushed": app.run_state.narrative_flags.get(FoundationMain.CollectionDropServiceScript.FLUSHED_FLAG, false),
		"take_home_item_extracted": app.run_state.narrative_flags.get(app.RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG, false),
		"take_home_item_id": app.run_state.narrative_flags.get(app.RunReportViewModelScript.TAKE_HOME_ITEM_ID_FLAG, ""),
		"inventory": app.run_state.inventory,
	})
	var key := "%s|%s|%s|%s|%d|%d|%d|%d|%d" % [app.run_state.seed_text, app.run_state.run_status, app.run_state.run_failure_reason, str(app.run_state.narrative_flags.get("demo_victory_route", "")), app.run_state.story_log_entry_count(), app.run_state.heat_history.size(), app.run_state.rng_state, app.run_state.bankroll, hash(bag_reward_key)]
	if key == app.run_report_model_key:
		return
	app.run_report_model_key = key
	var run_data: Dictionary = app.RunReportViewModelScript.snapshot_run(app.run_state)
	run_data["terminal_score"] = app.run_state.terminal_score_summary()
	app.run_report_model = app.RunReportViewModelScript.build(run_data, {
		"outcomes": app.RunReportViewModelScript.load_outcome_registry(),
		"items": app.RunReportViewModelScript.catalog_by_id(app.library.items if app.library != null else []),
		"games": app.RunReportViewModelScript.catalog_by_id(app.library.games if app.library != null else []),
	})
	if loss_pending:
		app.loss_closeout.present(app.run_report_model.outcome)
		return
	if checkout:
		var route := str(app.run_state.narrative_flags.get("demo_victory_route", ""))
		var prize_only := app.victory_prize_intro_run_id == app.run_state.get_instance_id()
		var reward: Dictionary = app.run_report_model.meta_reward
		if RunState.is_night_bus_victory(app.run_state.run_status, app.run_state.narrative_flags) or (prize_only and not reward.has("prize")):
			reward = _victory_prize_from_run(route)
		app.victory_checkout.present(app.run_state.get_instance_id(), route,
			reward, app.run_report_model.bag_reward.get("choices", []), app.run_report_model.take_home_item_reward.get("choices", []),
			app._reduce_motion_enabled(), not app.collection_drop_service.terminal_special_outcome_pending(app.run_state), prize_only)
		return
	app.run_report_screen.set_reduce_motion(app._reduce_motion_enabled())
	app.run_report_screen.set_small_screen_mode(app.ui_style.is_small_screen())
	app.run_report_screen.set_report(app.run_report_model)


func loss_closeout_pending() -> bool:
	return app._is_failure_screen() and app.loss_closeout != null and app.loss_closeout.covers_report(app.run_state.get_instance_id())


func victory_checkout_active() -> bool:
	if app.victory_checkout == null or app.run_state == null or app.run_state.run_status != RunState.RUN_STATUS_ENDED:
		return false
	var run_id := app.run_state.get_instance_id()
	return app._terminal_reward_selection_pending() or app.victory_prize_intro_run_id == run_id \
		or (app.victory_checkout.receipt_open and app.victory_checkout.run_id == run_id)


func _victory_prize_from_run(route: String) -> Dictionary:
	if route == RunState.GRAND_CASINO_SHOWDOWN_ROUTE:
		var flags := app.run_state.narrative_flags
		var cashed := int(flags.get("grand_casino_duel_cashed_chip_amount", 0))
		if cashed > 0:
			return {"prize": "%d Grand Casino chips" % cashed, "detail": "Cashed out by Linda at the Cage."}
		var uncashed := int(flags.get("grand_casino_uncashed_chip_amount", 0))
		if uncashed > 0:
			return {"prize": "%d Grand Casino chips" % uncashed, "detail": "Carried out uncashed through the service door."}
		var final_stack := int(app.run_state.grand_casino_duel_status().get("player_stack", 0))
		return {"prize": "%d duel chips" % final_stack, "detail": "Final stack at Rourke’s table."}
	return {"prize": "Gold Players Card", "detail": "Awarded by Linda at the Cage."}


func retry_victory_checkout() -> void:
	if not _process_terminal_meta_bag_drops():
		app.victory_checkout.show_error(app.save_status_message)
		return
	app.run_report_model_key = ""
	render_run_report()


func checkout_victory_keepsake(kind: String, id: String) -> void:
	if not app._terminal_reward_selection_pending() or not _process_terminal_meta_bag_drops():
		app.victory_checkout.show_error(app.save_status_message)
		return
	var result := persist_victory_bag_claim(id) if kind == "offer" else persist_victory_container_claim(id)
	if not result.get("ok", false) or app._terminal_reward_selection_pending():
		app.victory_checkout.show_error(str(result.get("message", "Choose your keepsake again.")))
		return
	var kept_id := str(app.run_state.narrative_flags.get(app.RunReportViewModelScript.TAKE_HOME_ITEM_ID_FLAG, ""))
	var kept := str(app.library.item(kept_id).get("display_name", kept_id)) if not kept_id.is_empty() else ""
	if kept.is_empty():
		var lines: Array = app.run_state.narrative_flags.get(CollectionDropService.GRANTS_FLAG, [])
		kept = str(lines.front()).trim_suffix(".") if not lines.is_empty() else str(app.victory_checkout.selected.get("title", ""))
	app.victory_checkout.show_receipt(kept)
	app.run_report_model_key = ""


func has_deferred_bankroll_zero_failure() -> bool:
	if all_in_result_terminal_check_is_pending():
		return true
	if app.run_state != null and not app.run_state.has_liquid_run_funds() and app.run_state.has_pending_paid_game_resolution():
		return true
	if app.run_state == null or app.library == null or app.run_state.has_liquid_run_funds() or app.run_state.current_environment.is_empty():
		return false
	for game_id in FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("game_ids", [])):
		var game := app.current_game if app.current_game != null and app.current_game.get_id() == game_id else app._room_game_source_for_id(game_id)
		if game == null:
			continue
		var runtime_state := game.environment_runtime_state(app.run_state, app.run_state.current_environment)
		if bool(runtime_state.get("bankroll_zero_failure_deferred", false)):
			return true
	return false


func evaluate_run_terminal_state(force: bool = false) -> Dictionary:
	if app.run_state == null:
		return {}
	_queue_pending_tutorial_heat_intervention()
	_queue_pending_tutorial_drunk_coffee_interventions()
	if all_in_result_terminal_check_is_pending() and not force and (not current_game_has_table_result_presentation() \
			or app.current_game.wager_activity_incomplete(app.run_state, app.run_state.current_environment, app._current_game_surface_ui_state())):
		return {
			"failed": false,
			"terminal": false,
			"reason": RunState.FAILURE_NONE,
			"message": "Your all-in wager result is still on the table.",
			"recovery_available": true,
			"bankroll_zero_deferred": true,
		}
	if force:
		_pending_all_in_result = false
	var result := _run_terminal_evaluator_evaluate_and_apply()
	if app.run_state.is_terminal() and _defer_terminal_game_result_presentation(result):
		return result
	route_ended_run_if_needed(result)
	route_failed_run_if_needed(result)
	return result


func current_game_has_table_result_presentation() -> bool:
	return app.current_game != null and app.current_game.get_id() in ["blackjack", "baccarat", "roulette", "craps", "bar_dice", "crew_draw_poker", "video_poker"]


func _defer_terminal_game_result_presentation(result: Dictionary) -> bool:
	if app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null or app.game_surface_canvas == null \
			or not current_game_has_table_result_presentation() or not app._current_game_embeds_result_feedback() \
			or not bool(app.last_game_result.get("ok", false)) or str(app.last_game_result.get("type", "")) != "game_action":
		return false
	if app.terminal_game_result_presentation.is_empty():
		app.terminal_game_result_presentation = {"result": result.duplicate(true)}
		app.terminal_game_result_ready_msec = -1
		if app._rourke_resolution_dispatch_active and int(app._rourke_resolution.get("step", -1)) == 5:
			app._rourke_resolution["terminal_profile_result"] = result.duplicate(true)
		app.room_catalog.render_foundation_snapshots()
	return true


func advance_terminal_game_result_presentation() -> void:
	if app.terminal_game_result_presentation.is_empty():
		return
	if app.run_state == null or not app.run_state.is_terminal() or app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null:
		app.terminal_game_result_presentation = {}
		app.terminal_game_result_ready_msec = -1
		return
	if app.game_surface_canvas != null and (app.game_surface_canvas.surface_finite_result_presentation_active() \
			or bool(app.game_surface_canvas.state.get("money_presentation_pending", false))):
		app.terminal_game_result_ready_msec = -1
		return
	var now_msec := app._environment_simulation_time_msec()
	if app.terminal_game_result_ready_msec < 0:
		app.terminal_game_result_ready_msec = now_msec + TERMINAL_GAME_RESULT_READ_MSEC
		return
	if now_msec < app.terminal_game_result_ready_msec:
		return
	var result: Dictionary = app.terminal_game_result_presentation.get("result", {})
	app.terminal_game_result_presentation = {}
	app.terminal_game_result_ready_msec = -1
	route_ended_run_if_needed(result)
	route_failed_run_if_needed(result)
	app._refresh()


func _queue_pending_tutorial_heat_intervention() -> void:
	if app.run_state == null or not app.run_state.is_tutorial_run():
		return
	var intervention := app.run_state.consume_tutorial_heat_intervention()
	if intervention.is_empty():
		return
	var serial := maxi(1, int(intervention.get("serial", 1)))
	app.conversations.enqueue_tutorial_dialogue_without_refresh(
		TUTORIAL_PAL_DIALOGUE_ID,
		TUTORIAL_HEAT_DIALOGUE_NODE,
		"tutorial_intervention:heat_99:%d" % serial,
		"tutorial_intervention"
	)


func _queue_pending_tutorial_drunk_coffee_interventions() -> void:
	if app.run_state == null or not app.run_state.is_tutorial_run():
		return
	for _index in range(16):
		var intervention := app.run_state.consume_tutorial_drunk_coffee_intervention()
		if intervention.is_empty():
			return
		var serial := maxi(1, int(intervention.get("serial", 1)))
		var dialogue_node := TUTORIAL_DRUNK_COFFEE_DIALOGUE_NODE if serial == 1 else TUTORIAL_DRUNK_COFFEE_REPEAT_DIALOGUE_NODE
		app.conversations.enqueue_tutorial_dialogue_without_refresh(
			TUTORIAL_PAL_DIALOGUE_ID,
			dialogue_node,
			"tutorial_intervention:drunk_coffee:%d" % serial,
			"tutorial_intervention"
		)


func queue_tutorial_coffee_use_acknowledgement(item_id: String) -> void:
	if app.run_state == null \
			or not app.run_state.is_tutorial_run() \
			or not _tutorial_coffee_item_ids().has(item_id) \
			or int(app.run_state.narrative_flags.get("tutorial_drunk_coffee_intervention_serial", 0)) <= 0 \
			or bool(app.run_state.narrative_flags.get("tutorial_drunk_coffee_use_acknowledged", false)):
		return
	app.run_state.narrative_flags["tutorial_drunk_coffee_use_acknowledged"] = true
	app.conversations.enqueue_tutorial_dialogue_without_refresh(
		TUTORIAL_PAL_DIALOGUE_ID,
		TUTORIAL_DRUNK_COFFEE_USED_DIALOGUE_NODE,
		"tutorial_intervention:drunk_coffee_used",
		"tutorial_intervention"
	)


func _tutorial_coffee_item_ids() -> Array:
	var result: Array = [RunState.TUTORIAL_DRUNK_COFFEE_ITEM_ID]
	if app.library == null:
		return result
	var primary := app.library.item(RunState.TUTORIAL_DRUNK_COFFEE_ITEM_ID)
	var effect: Dictionary = primary.get("effect", {}) if typeof(primary.get("effect", {})) == TYPE_DICTIONARY else {}
	for item_id_value in effect.get("inventory_add", []):
		var item_id := str(item_id_value).strip_edges()
		if not item_id.is_empty() and not result.has(item_id):
			result.append(item_id)
	return result


func _run_terminal_evaluator_evaluate_and_apply() -> Dictionary:
	return RunTerminalEvaluatorScript.evaluate_terminal_and_apply(app.run_state, app.library)


func clear_pending_all_in_result() -> void:
	_pending_all_in_result = false


func track_all_in_result(result: Dictionary, confirmed: bool, background: bool = false) -> void:
	var accepted := bool(result.get("ok", false))
	if not background and current_game_has_table_result_presentation():
		# A rejected follow-up cannot dismiss a loss still playing at the table.
		if not accepted:
			return
		confirmed = confirmed or _pending_all_in_result
	_pending_all_in_result = confirmed and accepted and app.run_state != null \
		and not app.run_state.has_liquid_run_funds() and not bool(result.get("won", false))


func all_in_result_terminal_check_is_pending() -> bool:
	return _pending_all_in_result \
		and app.run_state != null \
		and app.run_state.run_status != RunState.RUN_STATUS_FAILED \
		and app.run_state.run_status != RunState.RUN_STATUS_ENDED \
		and not app.run_state.has_liquid_run_funds()


func resolve_pending_all_in_terminal_result() -> bool:
	if not _pending_all_in_result:
		return false
	if not all_in_result_terminal_check_is_pending():
		_pending_all_in_result = false
		return false
	evaluate_run_terminal_state(true)
	app._refresh()
	return true


func _clear_terminal_interaction_state() -> void:
	_pending_all_in_result = false
	if app.run_state != null:
		app.run_state.retire_pending_talk_events()
	if app.talk_dock != null:
		app.talk_dock.clear_entry()
	app.item_found_talk_dock_suspended = false
	var preserve_surface := not app._rourke_resolution.is_empty() and int(app._rourke_resolution.get("step", -1)) <= 6
	app.surface_clock.reset_game_surface_runtime_state(true, preserve_surface)
	app.surface_clock.clear_active_game_binding()
	app.current_game = null
	app.game_surface_ui_state = {}
	app.input_policy.clear_input_guard_modal_state()
	app._clear_room_selections()
	app.hover_target_id = ""
	app.focus_target_id = ""
	app.selected_object_id = ""
	app.camera_focus_rect = Rect2()
	app.camera_focus_point = Vector2(0.5, 0.5)
	app.current_context_mode = FoundationMain.CONTEXT_MODE_ROOM
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_GAMES
	if app.environment_canvas != null:
		app.environment_canvas.set_selected_object("")


func route_ended_run_if_needed(terminal_result: Dictionary = {}, restoring := false) -> bool:
	if app.run_state == null or app.run_state.run_status != RunState.RUN_STATUS_ENDED:
		return false
	var route := str(app.run_state.narrative_flags.get("demo_victory_route", ""))
	if not restoring and app.current_screen != FoundationMain.SCREEN_VICTORY and not app._crt_practice_active() and not app.dev_game_test_mode \
			and not app.run_state.meta_collection_enabled_for_run() \
			and route in [RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID, RunState.GRAND_CASINO_SHOWDOWN_ROUTE]:
		app.victory_prize_intro_run_id = app.run_state.get_instance_id()
	var tutorial_exit := app.run_state.is_tutorial_run()
	var meta_outcome_saved := _process_terminal_meta_bag_drops()
	var tutorial_exit_saved := not tutorial_exit or (meta_outcome_saved and app.main_menu.complete_tutorial_profile())
	record_profile_run_result_once(terminal_result)
	if tutorial_exit and tutorial_exit_saved:
		tutorial_exit_saved = app.main_menu.clear_tutorial_resume_slot()
	_clear_terminal_interaction_state()
	app._set_current_screen(FoundationMain.SCREEN_VICTORY)
	_record_challenge_completion_if_needed()
	var terminal_checkpoint_saved := _save_terminal_resume_checkpoint()
	present_terminal_run_screen()
	var message := str(terminal_result.get("message", "")).strip_edges()
	if message.is_empty():
		message = str(app._run_report_outcome_snapshot().get("how", "The run is complete."))
	if not tutorial_exit_saved:
		message = "The lesson ended, but its profile completion could not be saved."
	elif not terminal_checkpoint_saved:
		message = "%s The completed run could not be saved to the Resume Slot." % message
	app._show_message(message)
	if _tutorial_bronze_home_handoff_ready() and not tutorial_meta_home_handoff_scheduled:
		tutorial_meta_home_handoff_scheduled = true
		app.call_deferred("_enter_tutorial_meta_home_handoff")
	return true


func _tutorial_bronze_home_handoff_ready() -> bool:
	return app.run_state != null \
		and app.collection_drop_service != null \
		and not app.collection_drop_service.terminal_special_outcome_pending(app.run_state) \
		and app.run_state.is_tutorial_run() \
		and app.run_state.run_status == RunState.RUN_STATUS_ENDED \
		and str(app.run_state.narrative_flags.get("demo_victory_route", "")) == "tutorial_bronze_card" \
		and app.profile_inventory != null \
		and app.profile_inventory.tutorial_completed \
		and app.coach_guidance.count_starter_cards() > 0


func enter_tutorial_meta_home_handoff() -> void:
	if not tutorial_meta_home_handoff_scheduled:
		return
	tutorial_meta_home_handoff_scheduled = false
	if not _tutorial_bronze_home_handoff_ready():
		return
	if app.save_service != null:
		var clear_error := app.save_service.clear_run(app.autosave_slot_id)
		if clear_error == OK:
			app.autosave_loadable_available = false
			app.pending_autosave = false
		else:
			app._show_message("The Players Card was saved, but the completed tutorial Resume Slot could not be cleared.")
	app.meta_items.enter_meta_location(FoundationMain.META_LOCATION_HOME, true)


func route_failed_run_if_needed(terminal_result: Dictionary = {}, restoring := false) -> bool:
	if app.run_state == null or app.run_state.run_status != RunState.RUN_STATUS_FAILED:
		return false
	if app.loss_closeout != null:
		if restoring:
			app.loss_closeout.reset()
		elif app.current_screen != FoundationMain.SCREEN_FAILURE and not app._reduce_motion_enabled() and app.RunReportViewModelScript.outcome_kind(
				app.run_state.run_status, app.run_state.run_failure_reason, false) == "loss":
			app.loss_closeout.arm(app.run_state.get_instance_id())
	var tutorial_exit := app.run_state.is_tutorial_run()
	var meta_outcome_saved := _process_terminal_meta_bag_drops()
	var tutorial_exit_saved := not tutorial_exit or (meta_outcome_saved and app.main_menu.complete_tutorial_profile())
	record_profile_run_result_once(terminal_result)
	if tutorial_exit and tutorial_exit_saved:
		tutorial_exit_saved = app.main_menu.clear_tutorial_resume_slot()
	_clear_terminal_interaction_state()
	app._set_current_screen(FoundationMain.SCREEN_FAILURE)
	var terminal_checkpoint_saved := _save_terminal_resume_checkpoint()
	present_terminal_run_screen()
	var message := app.run_state.run_failure_message
	if message.strip_edges().is_empty():
		message = str(terminal_result.get("message", "The run is over."))
	if not tutorial_exit_saved:
		message = "The lesson ended, but its profile completion could not be saved."
	elif not terminal_checkpoint_saved:
		message = "%s The completed run could not be saved to the Resume Slot." % message
	app._show_message(message)
	return true


func _save_terminal_resume_checkpoint() -> bool:
	if app.run_state == null or not app.run_state.is_terminal():
		return false
	if app.collection_drop_service != null and app.collection_drop_service.terminal_special_outcome_pending(app.run_state):
		return false
	if app.run_state.is_tutorial_run() or app.dev_game_test_mode or app._is_meta_session():
		return true
	if bool(app.run_state.narrative_flags.get(FoundationMain.TERMINAL_RESUME_CHECKPOINT_FLAG, false)):
		return true
	app.run_state.narrative_flags[FoundationMain.TERMINAL_RESUME_CHECKPOINT_FLAG] = true
	if terminal_checkpoint_uses_web_phases():
		app.autosaves.queue_save("Completed run saved.", 1, 0, 0)
		return true
	app.autosaves.mark_autosave_dirty()
	if app.autosaves.write_foundation_run_save("Completed run saved.", true):
		return true
	app.run_state.narrative_flags.erase(FoundationMain.TERMINAL_RESUME_CHECKPOINT_FLAG)
	return false


func terminal_checkpoint_uses_web_phases() -> bool:
	if app.run_state == null or not OS.has_feature("web") or not OS.has_feature("nothreads"):
		return false
	for game_id in app.run_state.current_environment.get("game_ids", []):
		var game := app._game_module_for_id(str(game_id))
		if game != null and game.terminal_checkpoint_uses_web_phases(app.run_state.current_environment):
			return true
	return false


func present_terminal_run_screen() -> void:
	if not app._rourke_resolution.is_empty() and int(app._rourke_resolution.get("step", -1)) <= 6 and app.run_state != null and app.run_state.is_terminal():
		app._rourke_resolution["terminal_presentation_pending"] = true
		return
	if app.run_state == null or not app.run_state.is_terminal():
		return
	app.start_screen.visible = false
	app.run_screen.visible = true
	app._invalidate_run_screen_layout()
	app._apply_focus_layout()
	app.surface_clock.clear_pending_rourke_terminal_surface()
	app.report_view.refresh_environment_result_feedback()
	render_run_report()


func settle_terminal_meta_outcome(target: RunState) -> bool:
	if app._crt_practice_active() or app.dev_game_test_mode:
		return true
	if target == null or not target.is_terminal():
		return true
	if app.meta_collection_service == null or app.collection_drop_service == null:
		app.meta_items.initialize_meta_collection()
	if target.meta_collection_enabled_for_run():
		var shelf: Dictionary = app.meta_collection_service.ticket_shelf()
		var changed := MetaCollectionService.ContainerCarry.settle(app.meta_collection_service, target)
		changed = MetaCollectionService.TicketCollection.merge_discoveries(shelf, target) or changed
		if MetaCollectionService.TicketCollection.settle(shelf, target) or changed:
			if app.meta_collection_service.save() != OK:
				app.meta_collection_service.load()
				app.save_status_message = "Could not save returning tickets. Reopen this run to retry."
				return false
			else:
				MetaCollectionService.TicketCollection.remove_returned_copies(app.meta_collection_service.ticket_shelf(), target)
	var sal_stock: Dictionary = app.collection_drop_service.stock_sal_after_success(target, app.meta_collection_service)
	if bool(sal_stock.get("stocked", false)) or bool(sal_stock.get("recovered", false)):
		app.run_report_model_key = ""
		app.save_status_message = "Sal's shelf updated."
		if app.save_service != null:
			var receipt_save_error := app.save_service.save_run(target, app.autosave_slot_id)
			if receipt_save_error != OK:
				app.save_status_message = "Sal stocked; terminal receipt save failed."
	if app.dev_game_test_mode or bool(target.narrative_flags.get("_meta_home_session", false)):
		return true
	if not app.collection_drop_service.terminal_special_outcome_pending(target):
		return true
	if app.save_service == null:
		app.save_status_message = "Run storage is unavailable. Collection changes remain pending."
		return false
	var prepared: Dictionary = app.collection_drop_service.prepare_terminal_special_outcome(target, app.meta_collection_service)
	if not bool(prepared.get("ok", false)):
		app.save_status_message = str(prepared.get("message", "Collection changes remain pending."))
		return false
	if not bool(target.narrative_flags.get(FoundationMain.CollectionDropServiceScript.SPECIAL_OUTCOME_PROCESSED_FLAG, false)):
		var prepare_error := app.save_service.save_run(target, app.autosave_slot_id)
		if prepare_error != OK:
			app.save_status_message = "Could not save the pending collection outcome. Choose Save to retry."
			return false
	var result: Dictionary = app.collection_drop_service.commit_terminal_special_outcome(target, app.meta_collection_service)
	if not bool(result.get("ok", false)):
		app.save_status_message = str(result.get("message", "Collection changes could not be saved. Choose Save to retry."))
		return false
	target.narrative_flags[FoundationMain.CollectionDropServiceScript.SPECIAL_OUTCOME_ACK_FLAG] = true
	target.narrative_flags[FoundationMain.TERMINAL_RESUME_CHECKPOINT_FLAG] = true
	var ack_error := app.save_service.save_run(target, app.autosave_slot_id)
	if ack_error != OK:
		target.narrative_flags[FoundationMain.CollectionDropServiceScript.SPECIAL_OUTCOME_ACK_FLAG] = false
		target.narrative_flags.erase(FoundationMain.TERMINAL_RESUME_CHECKPOINT_FLAG)
		app.save_status_message = "Collection saved; run acknowledgement could not be saved. Choose Save to retry."
		return false
	app.save_status_message = "Meta collection updated."
	app.run_report_model_key = ""
	return true


func settle_terminal_meta_before_replacement(replacing_run: bool = false) -> bool:
	if app.run_state != null and not app._is_meta_session():
		if settle_terminal_meta_outcome(app.run_state):
			if replacing_run and app._terminal_reward_selection_pending():
				route_ended_run_if_needed()
				return false
			return true
		app._show_message(app.save_status_message)
		return false
	if app.save_service != null:
		var saved: Variant = app.save_service.load_run(app.autosave_slot_id)
		if replacing_run and saved is RunState and victory_keepsake_unclaimed(saved):
			app.load_foundation_run()
			return false
		if saved is RunState and saved.is_terminal() and not settle_terminal_meta_outcome(saved):
			app._show_message(app.save_status_message)
			return false
	return true


func _process_terminal_meta_bag_drops() -> bool:
	if app._crt_practice_active():
		return true
	if app.run_state == null or not app.run_state.is_terminal():
		return true
	if app.meta_collection_service == null or app.collection_drop_service == null:
		app.meta_items.initialize_meta_collection()
	if not settle_terminal_meta_outcome(app.run_state):
		return false
	if not app.run_state.meta_collection_enabled_for_run():
		return true
	if app.run_state.run_status == RunState.RUN_STATUS_FAILED:
		return true
	if app.run_state.run_status == RunState.RUN_STATUS_ENDED:
		if app._terminal_reward_selection_pending():
			var prize := app.collection_drop_service.settle_missing_victory_prize(app.run_state, app.meta_collection_service)
			if not prize.get("ok", false):
				app.save_status_message = str(prize.get("message", "Your prize could not be stored. Try again."))
				return false
		app.collection_drop_service.ensure_run_end_pending_bags(app.run_state, app.profile_inventory)

	return true


func claim_victory_collection_bag(marker_id: String) -> void:
	if app.run_state == null or app.run_state.run_status != RunState.RUN_STATUS_ENDED:
		return
	var result := persist_victory_bag_claim(marker_id)
	app._show_message(str(result.get("message", "Collection choice updated.")))
	app.run_report_model_key = ""
	render_run_report()


func persist_victory_bag_claim(marker_id: String, recover_only: bool = false) -> Dictionary:
	if app._crt_practice_active():
		return {}
	if app.run_state == null or app.run_state.run_status != RunState.RUN_STATUS_ENDED:
		return {"ok": false, "message": "No completed reward is available."}
	if app.save_service == null:
		return {"ok": false, "message": "Run storage is unavailable. The reward remains pending."}
	if app.meta_collection_service == null or app.collection_drop_service == null:
		app.meta_items.initialize_meta_collection()
	if bool(app.run_state.narrative_flags.get(app.RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG, false)):
		return {"ok": true, "message": "Your carried item is already stored."}
	var legacy_receipt := str(app.run_state.narrative_flags.get(TERMINAL_PERSISTENCE_RECEIPT_FLAG, ""))
	var shared_receipt := str(app.run_state.narrative_flags.get(CollectionDropService.SAL_STOCK_RECEIPT_FLAG, ""))
	if not recover_only and (not app.meta_collection_service.terminal_container_claim(shared_receipt).is_empty()
			or not app.meta_collection_service.terminal_container_claim(legacy_receipt).is_empty()):
		return persist_victory_container_claim("", true)
	var before_flags := app.run_state.narrative_flags.duplicate(true)
	var before_pending := app.run_state.pending_bag_markers()
	var result: Dictionary = app.collection_drop_service.reconcile_terminal_bag_claim(app.run_state, app.meta_collection_service) if recover_only \
		else app.collection_drop_service.flush_selected_pending_bag(app.run_state, app.meta_collection_service, marker_id)
	if not bool(result.get("ok", false)) or not bool(result.get("resolved", false)):
		return result
	# Persist the reward before unlocking the report.
	var save_error := app.save_service.save_run(app.run_state, app.autosave_slot_id)
	if save_error != OK:
		app.run_state.narrative_flags = before_flags
		app.run_state.pending_bags = before_pending
		app.save_status_message = "Bag stored; run receipt save failed. Please retry."
		return {"ok": false, "save_error": save_error, "message": app.save_status_message}
	app.save_status_message = "Collection bag stored."
	return result


func claim_victory_container_item(item_id: String) -> void:
	if app._crt_practice_active() or app.run_state == null or app.run_state.run_status != RunState.RUN_STATUS_ENDED:
		return
	var result := persist_victory_container_claim(item_id)
	app._show_message(str(result.get("message", "Collection choice updated.")))
	app.run_report_model_key = ""
	render_run_report()


func persist_victory_container_claim(item_id: String, recover_only: bool = false) -> Dictionary:
	if app._crt_practice_active() or app.run_state == null or app.run_state.run_status != RunState.RUN_STATUS_ENDED:
		return {"ok": false}
	if not app.run_state.meta_collection_enabled_for_run():
		return {"ok": false, "message": "Items cannot be brought home from this run type."}
	var flags := app.run_state.narrative_flags
	if bool(flags.get(app.RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG, false)):
		return {"ok": true, "message": "Your item was already brought home."}
	if app.RunReportViewModelScript.has_kept_sealed_reward(flags):
		return {"ok": true, "message": "Your sealed reward is already stored."}
	var receipt := str(flags.get(CollectionDropService.SAL_STOCK_RECEIPT_FLAG, ""))
	var legacy_receipt := str(flags.get(TERMINAL_PERSISTENCE_RECEIPT_FLAG, ""))
	if receipt.is_empty():
		receipt = legacy_receipt
	if recover_only and receipt.is_empty():
		return {"ok": true}
	if app.save_service == null:
		return {"ok": false, "message": "Run storage is unavailable. Your item remains pending."}
	if app.meta_collection_service == null:
		app.meta_items.initialize_meta_collection()
	if not recover_only and not app.meta_collection_service.terminal_bag_claim(receipt).is_empty():
		return persist_victory_bag_claim("", true)
	var grant := app.meta_collection_service.terminal_container_claim(receipt)
	if grant.is_empty() and not legacy_receipt.is_empty():
		grant = app.meta_collection_service.terminal_container_claim(legacy_receipt)
	if recover_only and grant.is_empty():
		return {"ok": true}

	var selected_id := str(grant.get("item_id", item_id.strip_edges()))
	var selected := {}
	for choice: Dictionary in app.report_view.victory_container_item_choices():
		if str(choice.get("id", "")) == selected_id:
			selected = choice
			break
	if selected.is_empty():
		return {"ok": false, "message": "That item is no longer available."}

	if grant.is_empty():
		if receipt.is_empty():
			receipt = terminal_persistence_receipt()
		if receipt.is_empty() or app.save_service.save_run(app.run_state, app.autosave_slot_id) != OK:
			return {"ok": false, "message": "The reward could not be prepared. Choose the item to retry."}
		var committed := app.meta_collection_service.commit_terminal_container_claim(receipt, selected_id)
		if not bool(committed.get("ok", false)):
			return committed

	var display_name := str(selected.get("display_name", app._label_from_id(selected_id)))
	var summary := "Brought home %s." % display_name
	flags[app.RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG] = true
	flags[app.RunReportViewModelScript.TAKE_HOME_ITEM_ID_FLAG] = selected_id
	flags[app.RunReportViewModelScript.TAKE_HOME_ITEM_LINE_FLAG] = summary
	if app.save_service.save_run(app.run_state, app.autosave_slot_id) != OK:
		flags.erase(app.RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG)
		flags.erase(app.RunReportViewModelScript.TAKE_HOME_ITEM_ID_FLAG)
		flags.erase(app.RunReportViewModelScript.TAKE_HOME_ITEM_LINE_FLAG)
		app.save_status_message = "Item stored. Please retry to save the run receipt."
		return {"ok": false, "message": app.save_status_message}
	app.save_status_message = "Item stored at home."
	return {"ok": true, "resolved": true, "message": summary}


func terminal_persistence_receipt() -> String:
	var receipt := str(app.run_state.narrative_flags.get(TERMINAL_PERSISTENCE_RECEIPT_FLAG, ""))
	if receipt.is_empty():
		receipt = Crypto.new().generate_random_bytes(16).hex_encode()
		if not receipt.is_empty():
			app.run_state.narrative_flags[TERMINAL_PERSISTENCE_RECEIPT_FLAG] = receipt
	return receipt


func victory_keepsake_unclaimed(target: RunState) -> bool:
	if target == null or target.run_status != RunState.RUN_STATUS_ENDED or not target.meta_collection_enabled_for_run() or not bool(target.narrative_flags.get("demo_victory", false)):
		return false
	return not bool(target.narrative_flags.get(app.RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG, false)) \
		and not app.RunReportViewModelScript.has_kept_sealed_reward(target.narrative_flags)


func record_profile_run_result_once(terminal_result: Dictionary = {}) -> void:
	if app._crt_practice_active():
		return
	if app._rourke_resolution_dispatch_active and int(app._rourke_resolution.get("step", -1)) == 5:
		app._rourke_resolution["terminal_profile_result"] = terminal_result.duplicate(true)
		return
	if app.run_state == null or not app.run_state.is_terminal():
		return
	if app.run_state.excludes_profile_stats():
		return
	if bool(app.run_state.narrative_flags.get("profile_run_result_recorded", false)):
		return
	if app.profile_inventory == null:
		app.meta_items.initialize_profile_inventory()
	var receipt := terminal_persistence_receipt()
	if receipt.is_empty():
		return
	if not app.profile_inventory.has_recorded_run_receipt(receipt):
		if app.save_service == null or app.save_service.save_run(app.run_state, app.autosave_slot_id) != OK:
			app.save_status_message = "Career result pending. The completed run could not be saved."
			return
		var seam := app.run_state.act_two_seam_payload() if app.run_state.run_status == RunState.RUN_STATUS_ENDED else {}
		if app.profile_inventory.commit_run_result(receipt, _profile_run_result_snapshot(terminal_result), seam) != OK:
			app.save_status_message = "Career result pending. The profile could not be saved."
			return
	app.run_state.narrative_flags["profile_run_result_recorded"] = true
	if app.save_status_message.strip_edges().is_empty() or app.save_status_message == "Run not saved yet.":
		app.save_status_message = "Profile updated."


func _profile_run_result_snapshot(terminal_result: Dictionary = {}) -> Dictionary:
	if app.run_state == null:
		return {}
	var outcome := "victory" if app.run_state.run_status == RunState.RUN_STATUS_ENDED else "failure"
	var failure_reason := app.run_state.run_failure_reason if outcome == "failure" else ""
	var route := _profile_victory_route() if outcome == "victory" else failure_reason
	if route.strip_edges().is_empty():
		route = outcome
	var challenge_config := app.run_state.challenge_config.duplicate(true)
	var completion_now := Time.get_datetime_dict_from_system()
	var completion_date := "%04d-%02d-%02d" % [int(completion_now.get("year", 1970)), int(completion_now.get("month", 1)), int(completion_now.get("day", 1))]
	return {
		"seed": app.run_state.player_facing_seed_text(),
		"route": route,
		"outcome": outcome,
		"failure_reason": failure_reason,
		"final_bankroll": app.run_state.bankroll,
		"day_count": app.run_state.game_day(),
		"duration_actions": maxi(0, int(FoundationMain.JsonCoerceScript._copy_dict(app.run_state.event_cadence).get("action_index", 0))),
		"completed_date": completion_date,
		"completed_unix": int(Time.get_unix_time_from_system()),
		"challenge_mode": str(challenge_config.get("mode", "")),
		"challenge_id": str(challenge_config.get("id", "")),
		"daily_id": str(challenge_config.get("daily_id", "")),
		"score": app.run_state.terminal_score(),
		"bankroll_delta": app.run_state.bankroll - RunState.DEFAULT_BANKROLL,
		"bankroll_won": maxi(0, int(app.run_state.narrative_flags.get("profile_bankroll_won", maxi(0, app.run_state.bankroll - RunState.DEFAULT_BANKROLL)))),
		"bankroll_lost": maxi(0, int(app.run_state.narrative_flags.get("profile_bankroll_lost", maxi(0, RunState.DEFAULT_BANKROLL - app.run_state.bankroll)))),
		"biggest_single_win": maxi(0, int(app.run_state.narrative_flags.get("profile_biggest_single_win", 0))),
		"games_played": FoundationMain.JsonCoerceScript._copy_dict(app.run_state.narrative_flags.get("profile_games_played", {})),
		"release_0_6": app.RunReportViewModelScript.release_profile_snapshot(app.RunReportViewModelScript.snapshot_run(app.run_state)),
		"terminal_message": str(terminal_result.get("message", "")),
	}


func _profile_victory_route() -> String:
	if app.run_state == null:
		return "victory"
	var route := str(app.run_state.narrative_flags.get("demo_victory_route", "")).strip_edges()
	var profile_route := RunState.profile_victory_route_for_runtime(route)
	if not profile_route.is_empty():
		return profile_route
	return route if not route.is_empty() else "victory"


func _record_challenge_completion_if_needed() -> void:
	if app._crt_practice_active():
		return
	if app.run_state == null or app.run_state.run_status != RunState.RUN_STATUS_ENDED:
		return
	if app.run_state.excludes_profile_stats():
		return
	var completion_flag := app.run_state.challenge_completion_flag()
	if completion_flag.is_empty():
		return
	if app.profile_inventory == null:
		app.meta_items.initialize_profile_inventory()
	if app.profile_inventory.has_challenge_completion(completion_flag):
		return
	var challenge_id := str(app.run_state.challenge_config.get("id", "")).strip_edges()
	var challenge_title := str(app.run_state.challenge_config.get("title", challenge_id.capitalize())).strip_edges()
	app.profile_inventory.mark_challenge_completed(completion_flag, challenge_id, challenge_title)
	var error := app.profile_inventory.save()
	if error == OK:
		app.save_status_message = "Challenge complete."
