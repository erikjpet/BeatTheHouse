extends RefCounted

const TUTORIAL_META_HOME_CHALLENGE_ID := "tutorial_meta_home_handoff"
const ProfileInventoryScript := preload("res://scripts/core/profile_inventory.gd")
const CollectionItemResolverScript := preload("res://scripts/core/collection_item_resolver.gd")
const MetaSessionControllerScript := preload("res://scripts/ui/meta_session_controller.gd")
const STORE_SAVE_PENDING_MESSAGE := "Not saved yet. Keep this game open; saving will retry."
const META_STORE_RETRY_SECONDS := 3.0

var app: FoundationMain
var _pending_store_saves: Dictionary = {}
var _meta_store_retry_scheduled := false
var meta_item_interaction_mode := ""


func _init(scene: FoundationMain) -> void:
	app = scene


func initialize_profile_inventory() -> void:
	app.profile_inventory = ProfileInventoryScript.new()
	app.profile_inventory.load()


func _sync_scratch_ticket_discovery_to_run() -> void:
	if app.run_state == null or app.profile_inventory == null:
		return
	app.run_state.narrative_flags["scratch_ticket_types_discovered"] = app.profile_inventory.scratch_ticket_types_discovered.duplicate()


func persist_or_warn(store: Object, context: String, player_warning: bool = false) -> bool:
	if app._crt_practice_active() and (store == app.profile_inventory or store == app.meta_collection_service):
		return false
	if store == null:
		return false
	var identity := store.get_instance_id()
	var error: Error = int(store.call("save"))
	if error == OK:
		var was_pending := _pending_store_saves.has(identity)
		_pending_store_saves.erase(identity)
		if was_pending and store == app.meta_collection_service:
			_meta_store_save_recovered()
		return true
	var first_failure := not _pending_store_saves.has(identity)
	_pending_store_saves[identity] = {"store": store, "context": context, "error": error}
	if first_failure:
		_log_store_save_failure(context, error)
	if player_warning:
		if first_failure:
			app._show_message(STORE_SAVE_PENDING_MESSAGE)
		schedule_meta_store_retry()
	return false


func _log_store_save_failure(context: String, error: Error) -> void:
	print("BTH support: %s save failed (%d); retry pending." % [context, int(error)])


func meta_store_save_pending() -> bool:
	return app.meta_collection_service != null and _pending_store_saves.has(app.meta_collection_service.get_instance_id())


func schedule_meta_store_retry() -> void:
	if _meta_store_retry_scheduled or not app.is_inside_tree():
		return
	_meta_store_retry_scheduled = true
	app.get_tree().create_timer(META_STORE_RETRY_SECONDS, true, false, true).timeout.connect(_retry_pending_meta_store)


func _retry_pending_meta_store() -> void:
	_meta_store_retry_scheduled = false
	if app._crt_practice_active():
		return
	if not meta_store_save_pending() or app.is_queued_for_deletion():
		return
	if not app._event_response_transaction.is_empty() or not app._rourke_resolution.is_empty():
		schedule_meta_store_retry()
		return
	var pending: Dictionary = _pending_store_saves[app.meta_collection_service.get_instance_id()]
	persist_or_warn(app.meta_collection_service, str(pending.get("context", "Collection")), true)


func _meta_store_save_recovered() -> void:
	app.meta_last_panel_message = app.meta_last_panel_message.replace("\n" + STORE_SAVE_PENDING_MESSAGE, "")
	if app.message_label != null and app.message_label.text.contains(STORE_SAVE_PENDING_MESSAGE):
		app._show_message("Collection changes saved.")
	if str(app.pending_event_choice_popup_snapshot.get("popup_type", "")) == "meta_upgrade":
		var summary := str(app.pending_event_choice_popup_snapshot.get("summary", "")).replace("\n" + STORE_SAVE_PENDING_MESSAGE, "")
		app.pending_event_choice_popup_snapshot["summary"] = summary
		if app.event_choice_popup_summary_label != null:
			app.event_choice_popup_summary_label.text = summary
	refresh_meta_item_interaction()
	app.report_view.refresh_environment_result_feedback()


func save_new_print_discoveries(acquired: Array) -> Array:
	if app.run_state == null or not app.run_state.meta_collection_enabled_for_run() or app.meta_collection_service == null:
		return []
	var discoveries := []
	if not MetaCollectionService.TicketCollection.merge_discoveries(app.meta_collection_service.ticket_shelf(), app.run_state, discoveries):
		return []
	if app.meta_collection_service.save() != OK:
		app.meta_collection_service.load()
		app.save_status_message = "Print discoveries will retry at the end of the run."
		return []
	var new_variants := {}
	for copy: Dictionary in discoveries:
		new_variants[MetaCollectionService.TicketCollection.Trade.variant_key(copy)] = true
	var new_prints := []
	for ticket: Dictionary in acquired:
		if new_variants.erase(MetaCollectionService.TicketCollection.Trade.variant_key(ticket)):
			new_prints.append(ticket)
	return new_prints


func record_scratch_ticket_discovery(type_id: String) -> Dictionary:
	if app._crt_practice_active():
		return {}
	var normalized := type_id.strip_edges()
	if normalized.is_empty() or app.profile_inventory == null:
		return {}
	var completion_event: Dictionary = {}
	var already_complete := app.profile_inventory.scratch_ticket_collection_complete()
	if app.profile_inventory.discover_scratch_ticket_type(normalized):
		if not already_complete and app.profile_inventory.scratch_ticket_collection_complete() and app.profile_inventory.mark_scratch_ticket_collection_acknowledged():
			completion_event = {
				"type": "scratch_collection_complete",
				"message": "The clerk taps the cabinet glass: full print set found. Every scratcher in the rack has been seen.",
				"collection_count": app.profile_inventory.scratch_ticket_discovery_count(),
				"collection_total": ProfileInventoryScript.ACTIVE_SCRATCH_TICKET_IDS.size(),
			}
			if app.run_state != null:
				app.run_state.narrative_flags["scratch_ticket_collection_completed"] = true
				var source_game_id := app.current_game.get_id() if app.current_game != null else ""
				app.run_state.log_story({
					"type": "scratch_collection_complete",
					"game_id": source_game_id,
					"ticket_type": normalized,
					"message": str(completion_event.get("message", "")),
					"collection_count": int(completion_event.get("collection_count", 0)),
					"collection_total": int(completion_event.get("collection_total", 0)),
				})
		persist_or_warn(app.profile_inventory, "Scratch collection")
	_sync_scratch_ticket_discovery_to_run()
	return completion_event


func initialize_meta_collection() -> void:
	app.meta_collection_service = FoundationMain.MetaCollectionServiceScript.new()
	app.meta_collection_service.load()
	app.meta_collection_service.gold_delta_applied.connect(app.status_hud.on_meta_gold_delta_applied)
	app.settings.surface_durable_load_outcome("Collection progress", app.meta_collection_service.last_load_result())
	app.meta_session_controller = MetaSessionControllerScript.new()
	app.meta_session_controller.configure(app.library, app.meta_collection_service)
	app.collection_drop_service = FoundationMain.CollectionDropServiceScript.new()


func build_meta_item_interaction_overlay() -> void:
	app.meta_item_interaction_screen = app.MetaItemInteractionScreenScript.new()
	app.meta_item_interaction_screen.configure(Callable(app, "_run_item_texture_for_asset_path"), app.modal_focus_scope)
	app.meta_item_interaction_screen.close_requested.connect(Callable(app, "close_meta_item_interaction"))
	app.meta_item_interaction_screen.selection_changed.connect(Callable(app, "_on_meta_item_selection_changed"))
	app.meta_item_interaction_screen.action_requested.connect(Callable(app, "_on_meta_item_action_requested"))
	app.add_child(app.meta_item_interaction_screen)
	app.bag_open_reel = app.BagOpenReelScript.new()
	app.bag_open_reel.configure(Callable(app, "_run_item_texture_for_asset_path"))
	app.bag_open_reel.close_requested.connect(Callable(app, "_close_bag_open_reel"))
	app.add_child(app.bag_open_reel)


func enter_meta_location(location_id: String, tutorial_handoff: bool = false) -> Dictionary:
	if not app.script_loader.ensure_run_ui_built():
		return {"ok": false, "errors": [FoundationMain.RUN_UI_UNAVAILABLE_MESSAGE]}
	if not app.run_ending.settle_terminal_meta_before_replacement():
		return {"ok": false, "errors": [app.save_status_message]}
	var clean_location := location_id.strip_edges()
	if clean_location == FoundationMain.META_LOCATION_START_RUN:
		if not app.start_meta_quick_run():
			return {"ok": false, "errors": [FoundationMain.RUN_UI_UNAVAILABLE_MESSAGE]}
		return {"ok": true, "errors": []}
	var pawn_location := app._meta_pawn_location_id()
	if clean_location != pawn_location:
		clean_location = FoundationMain.META_LOCATION_HOME
	if app.library == null:
		app.run_start.initialize_foundation()
	if clean_location == pawn_location:
		app.run_start.ensure_full_content_library_loaded()
	if app.meta_collection_service == null:
		initialize_meta_collection()
	var rollback := app.ui_recovery.capture()
	if app.run_state == null or not app._is_meta_session():
		app.run_state = RunState.new()
		var meta_challenge := {
			"id": TUTORIAL_META_HOME_CHALLENGE_ID,
			"mode": "tutorial",
			"tutorial": true,
			"display_name": "First Night Home Handoff",
		} if tutorial_handoff else {}
		app.run_state.start_new("META-HOME", meta_challenge)
		app.run_state.begin_act(1)
		app.run_state.narrative_flags["_meta_home_session"] = true
		app.run_state.narrative_flags["tutorial_meta_home_handoff"] = true if tutorial_handoff else false
		if tutorial_handoff and app.library != null:
			var completed_home_handoff_lessons := {}
			for lesson_value in app.library.tutorial_lessons:
				if typeof(lesson_value) != TYPE_DICTIONARY:
					continue
				var lesson_id := str((lesson_value as Dictionary).get("id", "")).strip_edges()
				if str((lesson_value as Dictionary).get("scope", "")) == "tutorial_run" \
						and not lesson_id.is_empty() \
						and lesson_id != FoundationMain.TUTORIAL_META_HOME_CARD_LESSON_ID:
					completed_home_handoff_lessons[lesson_id] = true
			app.run_state.narrative_flags["tutorial_lessons_completed"] = completed_home_handoff_lessons
	app.meta_session_active = true
	app.meta_session_location_id = clean_location
	app.run_state.narrative_flags["_meta_home_session"] = true
	app.run_state.run_status = RunState.RUN_STATUS_ACTIVE
	var applied := apply_meta_environment(clean_location)
	if not bool(applied.get("ok", false)):
		app.ui_recovery.restore(rollback)
		return applied
	app.popup_choices.hide_event_choice_popup()
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	app.city_travel.hide_world_map_overlay()
	app._hide_travel_transition()
	app.travel_transition.cancel_travel_presentation()
	app.surface_clock.reset_game_surface_runtime_state()
	app.cabinet_entry.set_active_game_binding()
	app.current_game = null
	app.last_game_result = {}
	app.last_item_result = {}
	app.last_hook_result = {}
	app.game_surface_ui_state = {}
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_TRAVEL if clean_location == pawn_location else FoundationMain.ACTION_CATEGORY_ITEMS
	app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
	app.close_content_group_config()
	app.close_challenge_selection()
	app.settings.close_settings_menu()
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = false
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = false
	if app.game_test_menu != null:
		app.game_test_menu.visible = false
	if app.coach_overlay != null:
		app.coach_overlay.suspend()
	app.coach_guidance.configure_coach_for_run()
	app._clear_room_selections()
	app.room_interaction.clear_interaction_focus()
	app._show_message("Home is ready." if clean_location == FoundationMain.META_LOCATION_HOME else "Sal's Pawn Shop is open.")
	app._refresh()
	if tutorial_handoff:
		app.coach_guidance.defer_boundary_refresh()
	if clean_location == pawn_location and app.conversations.sal_starter_offer_is_pending():
		app.conversations.resume_sal_starter_offer()
	return applied


func exit_meta_session() -> void:
	app.status_hud.hide_run_menu()
	app.popup_choices.hide_event_choice_popup()
	app.run_configuration.close_run_configuration()
	close_meta_item_interaction()
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	app.city_travel.hide_world_map_overlay()
	app._hide_travel_transition()
	app.travel_transition.cancel_travel_presentation()
	app.report_view.finish_conclusion_animation()
	app.surface_clock.reset_game_surface_runtime_state()
	app.cabinet_entry.set_active_game_binding()
	app.current_game = null
	app.run_state = null
	app.coach_guidance.clear_run_guidance_for_start_screen()
	app.meta_session_active = false
	app.meta_session_location_id = ""
	app.meta_last_panel_message = ""
	app._set_current_screen(FoundationMain.SCREEN_START)
	if app.run_screen != null:
		app.run_screen.visible = false
	if app.start_screen != null:
		app.start_screen.visible = true
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = true
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = true
	if app.game_test_menu != null:
		app.game_test_menu.visible = false
	app.main_menu.restore_main_menu_surface_visibility()
	app.game_audio.stop_procedural_music()
	app.main_menu.refresh_start_screen()


func apply_meta_environment(location_id: String) -> Dictionary:
	if app.run_state == null:
		return {"ok": false, "errors": ["That location requires an active session."]}
	var rollback := app.ui_recovery.capture()
	var built := _meta_environment_result(location_id)
	var environment: Dictionary = (built.get("environment", {}) as Dictionary).duplicate(true) if typeof(built.get("environment", {})) == TYPE_DICTIONARY else {}
	if environment.is_empty():
		app.ui_recovery.restore(rollback)
		var build_error := "That location could not be prepared safely."
		app._show_message(build_error)
		return {"ok": false, "errors": [build_error]}
	var installed := app.ui_recovery.install_lifecycle_environment(environment)
	if not bool(installed.get("ok", false)):
		app.ui_recovery.restore(rollback)
		var install_errors := FoundationMain.JsonCoerceScript._copy_array(installed.get("errors", []))
		var install_error := str(install_errors[0]) if not install_errors.is_empty() else "That location could not be entered safely."
		app._show_message(install_error)
		return {"ok": false, "errors": [install_error]}
	if typeof(built.get("home_state", {})) == TYPE_DICTIONARY and not (built.get("home_state", {}) as Dictionary).is_empty():
		app.run_state.home_state = (built.get("home_state", {}) as Dictionary).duplicate(true)
	app.city_travel.invalidate_travel_view_cache()
	app._refresh_run_action_service()
	return {"ok": true, "errors": [], "environment": app.run_state.current_environment.duplicate(true)}


func ensure_meta_session_controller() -> void:
	if app.meta_session_controller == null:
		app.meta_session_controller = MetaSessionControllerScript.new()
	app.meta_session_controller.configure(app.library, app.meta_collection_service)


func _meta_environment_result(location_id: String) -> Dictionary:
	ensure_meta_session_controller()
	return app.meta_session_controller.build_environment_result(location_id, app.run_state)


func meta_home_summary_view() -> Dictionary:
	ensure_meta_session_controller()
	return app.meta_session_controller.home_summary_view()


func buy_meta_home_upgrade() -> void:
	var result: Dictionary = app.meta_collection_service.purchase_housing_upgrade()
	if bool(result.get("ok", false)):
		persist_or_warn(app.meta_collection_service, "Home upgrade", true)
		if not bool(apply_meta_environment(FoundationMain.META_LOCATION_HOME).get("ok", false)):
			app._refresh()
			return
		app.meta_last_panel_message = str(result.get("message", "Home upgraded."))
	var message := str(result.get("message", "Upgrade unavailable."))
	if meta_store_save_pending():
		message += "\n" + STORE_SAVE_PENDING_MESSAGE
		app.meta_last_panel_message = message
	show_meta_popup("Upgrade Home", message, "meta_upgrade")
	add_meta_close_card()
	app._refresh()


func open_meta_sal_shelf(slot_index: int) -> void:
	if app.conversations.sal_starter_offer_is_pending():
		app.conversations.resume_sal_starter_offer()
		return
	ensure_meta_session_controller()
	var rows := app.meta_session_controller.sal_shelf_rows()
	if slot_index < 0 or slot_index >= rows.size():
		show_meta_popup("Sal's Shelf", "That shelf spot does not exist.", "meta_sal_shelf")
		add_meta_close_card()
		return
	var row := FoundationMain.JsonCoerceScript._copy_dict(rows[slot_index])
	if not bool(row.get("occupied", false)):
		show_meta_popup("Empty Shelf", "This locked shelf spot is empty. A later victory may restock it.", "meta_sal_shelf")
		add_meta_close_card()
		return
	var item := FoundationMain.JsonCoerceScript._copy_dict(row.get("item", {}))
	var quote := FoundationMain.JsonCoerceScript._copy_dict(row.get("quote_basis", {}))
	var floats := FoundationMain.JsonCoerceScript._copy_dict(quote.get("clamped_floats", {}))
	var contributions := FoundationMain.JsonCoerceScript._copy_dict(quote.get("rarity_contributions", {}))
	var mode := str(row.get("listing_mode", "normal"))
	var policy := "Normal shelf: ceil(max(quote + 1, quote × 1.5))."
	if mode == FoundationMain.MetaCollectionServiceScript.LISTING_MODE_STARTER_DISCOUNT:
		policy = "Starter discount: max(1, round(quote × 0.75))."
	elif mode == FoundationMain.MetaCollectionServiceScript.LISTING_MODE_MOCKING_RELIST:
		policy = "Sal's relist: ceil(quote × 10)."
	var summary := "%s · %s · %s\nPotency %.2f%% · Condition %.2f%% · Resonance %.2f%% · Usage %.2f%%\nRarity contributions P %.4f · C %.4f · R %.4f · U %.4f\nRarity multiplier %.6fx · Pawn quote %d gold\n%s\nAsking price %d gold · You have %d gold" % [
		str(row.get("display_name", "Collection Item")),
		str(row.get("collection_display_name", "Collection")),
		str(row.get("tier", "")).capitalize(),
		float(floats.get("potency", item.get("potency", 0.0))) * 100.0,
		float(floats.get("condition", item.get("condition", 0.0))) * 100.0,
		float(floats.get("resonance", item.get("resonance", 0.0))) * 100.0,
		float(floats.get("usage", item.get("usage", 0.0))) * 100.0,
		float(contributions.get("potency", 0.0)),
		float(contributions.get("condition", 0.0)),
		float(contributions.get("resonance", 0.0)),
		float(contributions.get("usage", 0.0)),
		float(quote.get("rarity_multiplier", 1.0)),
		int(quote.get("pawn_quote", 0)),
		policy,
		int(row.get("asking_price", 0)),
		int(row.get("gold_balance", 0)),
	]
	show_meta_popup("Sal's Shelf · Slot %d" % (slot_index + 1), summary, "meta_sal_shelf")
	_add_meta_action_card(
		"Buy exact item",
		"Transfer instance %d with all four displayed values unchanged." % int(item.get("instance_id", 0)),
		"Costs %d gold." % int(row.get("asking_price", 0)),
		Callable(app, "_show_meta_sal_purchase_confirm").bind(slot_index),
		"Buy",
		true
	)
	add_meta_close_card()


func show_meta_sal_purchase_confirm(slot_index: int) -> void:
	var quote: Dictionary = app.meta_collection_service.arm_sal_shelf_purchase(slot_index)
	if not bool(quote.get("ok", false)):
		show_meta_popup("Sal's Shelf", str(quote.get("message", "Purchase unavailable.")), "meta_sal_shelf")
		add_meta_close_card()
		return
	show_meta_popup(
		"Confirm Purchase",
		"Buy %s for %d gold? The exact saved instance moves to your collection." % [str(quote.get("display_name", "collection item")), int(quote.get("asking_price", 0))],
		"meta_sal_shelf"
	)
	_add_meta_action_card("Confirm Purchase", "The listing leaves Sal's shelf.", "Permanent", Callable(app, "_confirm_meta_sal_purchase").bind(str(quote.get("token", ""))), "Confirm", true)
	add_meta_close_card()


func confirm_meta_sal_purchase(token: String) -> void:
	var result: Dictionary = app.meta_collection_service.confirm_sal_shelf_purchase(token)
	if not bool(result.get("ok", false)):
		show_meta_popup("Sal's Shelf", str(result.get("message", "Purchase unavailable.")), "meta_sal_shelf")
		add_meta_close_card()
		app._refresh()
		return
	var save_error := app.meta_collection_service.save()
	if save_error != OK:
		app.meta_collection_service.load()
		show_meta_popup("Sal's Shelf", "The purchase could not be saved, so nothing changed.", "meta_sal_shelf")
		add_meta_close_card()
		app._refresh()
		return
	if not bool(apply_meta_environment(app.meta_session_location_id).get("ok", false)):
		app._refresh()
		return
	app.meta_last_panel_message = str(result.get("message", "Purchase complete."))
	app.popup_choices.hide_event_choice_popup()
	var purchased_item := FoundationMain.JsonCoerceScript._copy_dict(result.get("item", {}))
	app.selected_meta_item_key = "meta:item:%d" % int(purchased_item.get("instance_id", 0))
	open_meta_item_interaction(app.MetaItemInteractionViewModelScript.MODE_CONTAINER, app.selected_meta_item_key)
	if not FoundationMain.JsonCoerceScript._copy_dict(result.get("starter_offer", {})).is_empty():
		app.conversations.resume_sal_starter_offer()
	else:
		app.conversations.start_sal_routine_dialogue("purchase")
	app._refresh()


func _toggle_meta_item_pack(instance_id: int, should_pack: bool) -> void:
	var result: Dictionary = app.meta_collection_service.pack_instance(instance_id) if should_pack else app.meta_collection_service.unpack_instance(instance_id)
	if bool(result.get("ok", false)):
		persist_or_warn(app.meta_collection_service, "Packing", true)
		if not bool(apply_meta_environment(app.meta_session_location_id).get("ok", false)):
			app._refresh()
			return
	app.meta_last_panel_message = str(result.get("message", "Packing unchanged."))
	if meta_store_save_pending():
		app.meta_last_panel_message += "\n" + STORE_SAVE_PENDING_MESSAGE
	app.selected_meta_item_key = "meta:item:%d" % instance_id
	refresh_meta_item_interaction()
	app._refresh()


func open_meta_item_interaction(mode: String, focus_key: String = "", container_id: String = "") -> void:
	if app.meta_item_interaction_screen == null or app.meta_collection_service == null:
		return
	app.popup_choices.hide_event_choice_popup()
	close_meta_item_interaction()
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	app.city_travel.hide_world_map_overlay()
	meta_item_interaction_mode = mode
	if not focus_key.strip_edges().is_empty():
		app.selected_meta_item_key = focus_key.strip_edges()
	var model: Dictionary = app.MetaItemInteractionViewModelScript.build(app.meta_collection_service, mode, app.selected_meta_item_key, app.meta_trade_selected_instance_ids)
	model["focus_explicit"] = not focus_key.strip_edges().is_empty()
	if not container_id.strip_edges().is_empty():
		var container_focus := _first_meta_selection_in_container(model, container_id)
		if not container_focus.is_empty():
			app.selected_meta_item_key = container_focus
			model = app.MetaItemInteractionViewModelScript.build(app.meta_collection_service, mode, app.selected_meta_item_key, app.meta_trade_selected_instance_ids)
			model["focus_explicit"] = true
	if meta_store_save_pending():
		model["summary"] = str(model.get("summary", "")) + "\n" + STORE_SAVE_PENDING_MESSAGE
	app.selected_meta_item_key = str(model.get("selected_key", ""))
	app.meta_trade_selected_instance_ids = FoundationMain.JsonCoerceScript._copy_array(model.get("trade_selected_ids", []))
	app.meta_item_interaction_screen.open(model)


func refresh_meta_item_interaction() -> void:
	if app.meta_item_interaction_screen == null or not app.meta_item_interaction_screen.is_open() or meta_item_interaction_mode.is_empty():
		return
	var model: Dictionary = app.MetaItemInteractionViewModelScript.build(app.meta_collection_service, meta_item_interaction_mode, app.selected_meta_item_key, app.meta_trade_selected_instance_ids)
	if meta_store_save_pending():
		model["summary"] = str(model.get("summary", "")) + "\n" + STORE_SAVE_PENDING_MESSAGE
	app.selected_meta_item_key = str(model.get("selected_key", ""))
	app.meta_trade_selected_instance_ids = FoundationMain.JsonCoerceScript._copy_array(model.get("trade_selected_ids", []))
	app.meta_item_interaction_screen.update_model(model)


func close_meta_item_interaction() -> void:
	app._close_bag_open_reel()
	if app.meta_item_interaction_screen != null:
		app.meta_item_interaction_screen.close()
	meta_item_interaction_mode = ""
	app.selected_meta_item_key = ""
	app.meta_trade_selected_instance_ids.clear()


func meta_item_interaction_is_visible() -> bool:
	return app.meta_item_interaction_screen != null and app.meta_item_interaction_screen.is_open()


func on_meta_item_action_requested(action_id: String, payload: Dictionary) -> void:
	match action_id:
		"pack":
			_toggle_meta_item_pack(int(payload.get("instance_id", 0)), true)
		"unpack":
			_toggle_meta_item_pack(int(payload.get("instance_id", 0)), false)
		"open_bag":
			open_selected_meta_bag(int(payload.get("instance_id", 0)))
		"arm_sale":
			_show_meta_sale_confirm(str(payload.get("kind", "")), int(payload.get("instance_id", 0)))
		"toggle_trade":
			_toggle_meta_trade_selection(int(payload.get("instance_id", 0)))
		"arm_trade":
			_arm_meta_trade_up(FoundationMain.JsonCoerceScript._copy_array(payload.get("instance_ids", [])))


func _toggle_meta_trade_selection(instance_id: int) -> void:
	if instance_id <= 0:
		return
	var existing_index := app.meta_trade_selected_instance_ids.find(instance_id)
	if existing_index >= 0:
		app.meta_trade_selected_instance_ids.remove_at(existing_index)
	elif app.meta_trade_selected_instance_ids.size() < 5:
		app.meta_trade_selected_instance_ids.append(instance_id)
	app.selected_meta_item_key = "meta:item:%d" % instance_id
	refresh_meta_item_interaction()


func open_selected_meta_bag(instance_id: int) -> void:
	if instance_id <= 0:
		app._show_message("Bag is not available.")
		return
	var bag := app.meta_collection_service.sealed_container(instance_id)
	if MetaCollectionService.TicketCollection.PRODUCTS.has(bag.get("product","")):
		if app.meta_session_active and not app.meta_collection_service.set_home_hand(str(instance_id),true,true):
			app._show_message("That wrapper could not be moved to your hand.")
			return
		app.ticket_desk.open_inventory(false)
		if app.ticket_desk.mat != null and app.ticket_desk.mat.wrappers.has(str(instance_id)):
			app.ticket_desk.mat.prepare_wrapper(str(instance_id))
		else:
			app._show_message("That wrapper is unavailable.")
		return
	var result: Dictionary = app.meta_collection_service.open_bag(instance_id)
	if not bool(result.get("ok", false)):
		app.meta_last_panel_message = str(result.get("message", "Bag could not be opened."))
		app._show_message(app.meta_last_panel_message)
		refresh_meta_item_interaction()
		return
	var save_error := app.meta_collection_service.save()
	if save_error != OK:
		app.meta_collection_service.load()
		app.meta_last_panel_message = "The bag could not be saved, so nothing changed."
		app._show_message(app.meta_last_panel_message)
		refresh_meta_item_interaction()
		return
	var revealed_item := FoundationMain.JsonCoerceScript._copy_dict(result.get("item", {}))
	if not bool(apply_meta_environment(app.meta_session_location_id).get("ok", false)):
		app._refresh()
		return
	app.selected_meta_item_key = "meta:item:%d" % int(revealed_item.get("instance_id", 0))
	app.meta_trade_selected_instance_ids.clear()
	app.meta_last_panel_message = str(result.message) if result.get("bag", {}).has("product") else app._collection_reveal_text(result)
	open_meta_item_interaction(app.MetaItemInteractionViewModelScript.MODE_CONTAINER, app.selected_meta_item_key)
	_open_bag_reel(result)
	app._show_message(app.meta_last_panel_message)
	app._refresh()


func _open_bag_reel(open_result: Dictionary) -> void:
	if app.bag_open_reel == null:
		return
	var resolver: Variant = CollectionItemResolverScript.new()
	var bag := FoundationMain.JsonCoerceScript._copy_dict(open_result.get(app.BagOpenReelViewModelScript.RESULT_BAG_KEY, {}))
	var possible_contents: Array = resolver.bag_item_options_for_bag(int(bag.get("bagdef_id", -1)))
	var model: Dictionary = app.BagOpenReelViewModelScript.build(open_result, possible_contents, app._reduce_motion_enabled())
	app.bag_open_reel.open(model)


func _first_meta_selection_in_container(model: Dictionary, container_id: String) -> String:
	var clean_id := container_id.strip_edges()
	for container_value in FoundationMain.JsonCoerceScript._copy_array(model.get("containers", [])):
		var container := FoundationMain.JsonCoerceScript._copy_dict(container_value)
		if str(container.get("container_type", "")) != clean_id and str(container.get("key", "")) != clean_id:
			continue
		for slot_value in FoundationMain.JsonCoerceScript._copy_array(container.get("slots", [])):
			var key := str(FoundationMain.JsonCoerceScript._copy_dict(slot_value).get("selection_key", ""))
			if not key.is_empty():
				return key
	return ""


func _arm_meta_trade_up(instance_ids: Array) -> void:
	var result: Dictionary = app.meta_collection_service.arm_trade_up(instance_ids)
	if not bool(result.get("ok", false)):
		show_meta_popup("Trade-Up Station", str(result.get("message", "Trade-up unavailable.")), "meta_trade_up")
		add_meta_close_card()
		return
	show_meta_popup("Confirm Trade-Up", str(result.get("message", "Confirm trade-up.")), "meta_trade_up")
	_add_meta_action_card("Confirm", "This consumes the five listed items.", "Permanent", Callable(app, "_confirm_meta_trade_up").bind(str(result.get("token", ""))), "Confirm", true)
	add_meta_close_card()


func confirm_meta_trade_up(token: String) -> void:
	var result: Dictionary = app.meta_collection_service.confirm_trade_up(token)
	if not bool(result.get("ok", false)):
		show_meta_popup("Trade-Up Station", str(result.get("message", "Trade-up unavailable.")), "meta_trade_up")
		add_meta_close_card()
		app._refresh()
		return
	var save_error := app.meta_collection_service.save()
	if save_error != OK:
		app.meta_collection_service.load()
		show_meta_popup("Trade-Up Station", "The trade-up could not be saved, so nothing changed.", "meta_trade_up")
		add_meta_close_card()
		app._refresh()
		return
	var granted := FoundationMain.JsonCoerceScript._copy_dict(result.get("item", {}))
	if not bool(apply_meta_environment(app.meta_session_location_id).get("ok", false)):
		app._refresh()
		return
	app.selected_meta_item_key = "meta:item:%d" % int(granted.get("instance_id", 0))
	app.meta_trade_selected_instance_ids.clear()
	app.meta_last_panel_message = str(result.get("message", "Trade-up complete."))
	app.popup_choices.hide_event_choice_popup()
	open_meta_item_interaction(app.MetaItemInteractionViewModelScript.MODE_TRADE, app.selected_meta_item_key)
	app._show_message(app.meta_last_panel_message)
	app._refresh()


func _show_meta_sale_confirm(kind: String, instance_id: int) -> void:
	var quote: Dictionary = app.meta_collection_service.arm_sale(kind, instance_id)
	if not bool(quote.get("ok", false)):
		show_meta_popup("Sell Counter", str(quote.get("message", "Sale unavailable.")), "meta_pawn_counter")
		add_meta_close_card()
		return
	var label := str(quote.get("display_name", "Item"))
	show_meta_popup("Confirm Sale", "Sell %s for %d gold?" % [label, int(quote.get("price", 0))], "meta_pawn_counter")
	_add_meta_action_card("Confirm Sale", "The sold item leaves your collection.", "Permanent", Callable(app, "_confirm_meta_sale").bind(str(quote.get("token", ""))), "Confirm", true)
	add_meta_close_card()


func confirm_meta_sale(token: String) -> void:
	var result: Dictionary = app.meta_collection_service.confirm_sale(token)
	if not bool(result.get("ok", false)):
		show_meta_popup("Sell Counter", str(result.get("message", "Sale unavailable.")), "meta_pawn_counter")
		add_meta_close_card()
		app._refresh()
		return
	var save_error := app.meta_collection_service.save()
	if save_error != OK:
		app.meta_collection_service.load()
		show_meta_popup("Sell Counter", "The sale could not be saved, so nothing changed.", "meta_pawn_counter")
		add_meta_close_card()
		app._refresh()
		return
	if not bool(apply_meta_environment(app.meta_session_location_id).get("ok", false)):
		app._refresh()
		return
	app.meta_last_panel_message = str(result.get("message", "Sale complete."))
	app._refresh()
	app.popup_choices.hide_event_choice_popup()
	refresh_meta_item_interaction()
	app.conversations.start_sal_routine_dialogue("sale")


func show_meta_popup(title: String, summary: String, popup_type: String) -> void:
	if app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		return
	app.pending_event_choice_popup_event_id = ""
	app.pending_event_choice_popup_focus_choice_id = ""
	app.pending_event_choice_popup_snapshot = {
		"visible": true,
		"blocking": false,
		"popup_type": popup_type,
		"interaction_kind": popup_type,
		"dismissible": true,
		"summary": summary,
		"choices": [],
	}
	if app.event_choice_popup_title_label != null:
		app.event_choice_popup_title_label.text = title
	if app.event_choice_popup_summary_label != null:
		app.event_choice_popup_summary_label.text = summary
	app.popup_choices.clear_event_choice_popup_choices()
	app.popup_choices.present_event_choice_popup()


func _add_meta_action_card(title: String, text: String, impact: String, callback: Callable, button_text: String, primary: bool) -> void:
	app.wager_gate.add_wager_confirmation_card(title, text, impact, callback, primary)
	if app.event_choice_popup_choices_list == null or app.event_choice_popup_choices_list.get_child_count() <= 0:
		return
	var card := app.event_choice_popup_choices_list.get_child(app.event_choice_popup_choices_list.get_child_count() - 1)
	var stack := card.get_child(0) as VBoxContainer if card.get_child_count() > 0 else null
	if stack == null or stack.get_child_count() <= 0:
		return
	var button := stack.get_child(stack.get_child_count() - 1) as Button
	if button != null:
		button.text = button_text


func add_meta_close_card() -> void:
	_add_meta_action_card("Back", "Return to the room.", "No change.", Callable(app, "_hide_event_choice_popup"), "Back", false)


func open_career_stats_screen() -> void:
	app._ensure_career_stats_screen_built()
	if app.career_stats_screen == null:
		return
	app.close_content_group_config()
	app.close_challenge_selection()
	if app.settings_menu != null:
		app.settings_menu.visible = false
	if app.career_stats_screen != null:
		app.career_stats_screen.visible = false
	if app.game_test_menu != null:
		app.game_test_menu.visible = false
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = false
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = false
	_refresh_career_stats_screen()
	app.career_stats_screen.visible = true


func close_career_stats_screen() -> void:
	if app.career_stats_screen != null:
		app.career_stats_screen.visible = false
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = true
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = true
	app.main_menu.refresh_start_screen()


func _refresh_career_stats_screen() -> void:
	if app.career_stats_screen == null:
		return
	if app.profile_inventory == null:
		initialize_profile_inventory()
	app.career_stats_screen.set_small_screen_mode(app.ui_style.is_small_screen())
	app.career_stats_screen.set_reduce_motion(app._reduce_motion_enabled())
	app.career_stats_screen.set_profile(app.profile_inventory)
