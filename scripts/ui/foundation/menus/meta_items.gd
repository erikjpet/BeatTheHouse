extends RefCounted

const FirstVisit := preload("res://scripts/ui/home/first_visit.gd")
var guide: FirstVisit

const StorageModel := preload("res://scripts/ui/home/storage_model.gd")
var display_slot := -1
var storage_message := ""

const ItemText := preload("res://scripts/core/items/item_text.gd")

const TUTORIAL_META_HOME_CHALLENGE_ID := "tutorial_meta_home_handoff"
const ProfileInventoryScript := preload("res://scripts/core/collection/profile_inventory.gd")
const CollectionItemResolverScript := preload("res://scripts/core/collection/collection_item_resolver.gd")
const STORE_SAVE_PENDING_MESSAGE := "Not saved yet. Keep this game open; saving will retry."
const META_STORE_RETRY_SECONDS := 3.0


# Failed collection changes retry in the live session. Profile and settings writes
# retry on their next change and only log once per failure.
class StoreSaves:
	signal collection_saved

	var _app: FoundationMain
	var _pending: Dictionary[Object, String] = {}
	var _retry_scheduled := false

	func _init(scene: FoundationMain) -> void:
		_app = scene

	func ensure_profile_inventory() -> void:
		if _app.profile_inventory == null:
			initialize_profile_inventory()

	func initialize_profile_inventory() -> void:
		_app.profile_inventory = ProfileInventoryScript.new()
		_app.profile_inventory.load()

	func ensure_meta_collection(require_drop_service := false) -> void:
		if _app.meta_collection_service != null and (not require_drop_service or _app.collection_drop_service != null):
			return
		_app.meta_collection_service = FoundationMain.MetaCollectionServiceScript.new()
		_app.meta_collection_service.load()
		_app.meta_collection_service.gold_delta_applied.connect(_app.status_hud.on_meta_gold_delta_applied)
		surface_durable_load_outcome("Collection progress", _app.meta_collection_service.last_load_result())
		_app.meta_session_controller = MetaSessionController.new()
		_app.meta_session()
		_app.collection_drop_service = FoundationMain.CollectionDropServiceScript.new()

	func save(store: Object, context: String, player_warning: bool = false) -> bool:
		if store == null or (_app._crt_practice_active() and (store == _app.profile_inventory or store == _app.meta_collection_service)):
			return false
		var error := int(store.call("save"))
		if error == OK:
			if _pending.erase(store) and store == _app.meta_collection_service:
				collection_saved.emit()
			return true
		if not _pending.has(store):
			print("BTH support: %s save failed (%d); retry pending." % [context, error])
			if player_warning:
				_app._show_message(STORE_SAVE_PENDING_MESSAGE)
		_pending[store] = context
		if player_warning:
			schedule_collection_retry()
		return false

	func save_collection_or_reload() -> bool:
		if _app.meta_collection_service.save() == OK:
			return true
		_app.meta_collection_service.load()
		return false

	func collection_pending() -> bool:
		return _app.meta_collection_service != null and _pending.has(_app.meta_collection_service)

	func schedule_collection_retry() -> void:
		if _retry_scheduled or not collection_pending() or not _app.is_inside_tree():
			return
		_retry_scheduled = true
		_app.get_tree().create_timer(META_STORE_RETRY_SECONDS, true, false, true).timeout.connect(_retry_collection)

	func _retry_collection() -> void:
		_retry_scheduled = false
		if _app._crt_practice_active() or not collection_pending() or _app.is_queued_for_deletion():
			return
		if not _app._event_response_transaction.is_empty() or not _app._rourke_resolution.is_empty():
			schedule_collection_retry()
			return
		save(_app.meta_collection_service, _pending[_app.meta_collection_service], true)

	func surface_durable_load_outcome(store_label: String, outcome: Dictionary) -> void:
		if str(outcome.get("outcome", "")) == "loaded-backup":
			_app._show_message("%s was recovered from the last good backup." % store_label)


var app: FoundationMain
var meta_item_interaction_mode := ""


func _init(scene: FoundationMain) -> void:
	app = scene
	app.store_saves.collection_saved.connect(_meta_store_save_recovered)


func _sync_scratch_ticket_discovery_to_run() -> void:
	if app.run_state == null or app.profile_inventory == null:
		return
	app.run_state.narrative_flags["scratch_ticket_types_discovered"] = app.profile_inventory.scratch_ticket_types_discovered.duplicate()


func _meta_store_save_recovered() -> void:
	app.meta_last_panel_message = app.meta_last_panel_message.replace("\n" + STORE_SAVE_PENDING_MESSAGE, "")
	if app.message_label != null and app.message_label.text.contains(STORE_SAVE_PENDING_MESSAGE):
		app._show_message("Collection changes saved.")
	if str(app.pending_event_choice_popup_snapshot.get("popup_type", "")) == "meta_upgrade":
		var summary := str(app.pending_event_choice_popup_snapshot.get("summary", "")).replace("\n" + STORE_SAVE_PENDING_MESSAGE, "")
		app.pending_event_choice_popup_snapshot["summary"] = summary
		if app.popup_choices.decision != null:
			app.popup_choices.decision.ticket.summary.text = summary
			app.popup_choices.position_event_choice_popup()
	refresh_meta_item_interaction()
	app.report_view.refresh_environment_result_feedback()


func apply_scratch_discoveries(result: Dictionary) -> void:
	if result.get("game_id") == "scratch_tickets" and result.get("action_id") == "buy_scratch_ticket":
		var new_prints := save_new_print_discoveries(result.get("scratch_purchased_tickets", []))
		if app.ticket_desk != null:
			app.ticket_desk.announce_discoveries(new_prints)
	if not result.has("scratch_discovered_type_id"):
		return
	var completion := record_scratch_ticket_discovery(str(result["scratch_discovered_type_id"]))
	var message := str(completion.get("message", "")).strip_edges()
	if message.is_empty():
		return
	var original := str(result.get("message", "")).strip_edges()
	result["message"] = message if original.is_empty() else "%s %s" % [original, message]
	var deltas := FoundationMain.JsonCoerceScript._copy_dict(result.get("deltas"))
	var messages: Array = deltas.get("messages") if typeof(deltas.get("messages")) == TYPE_ARRAY else []
	messages.append(message)
	deltas["messages"] = messages
	result["deltas"] = deltas


func save_new_print_discoveries(acquired: Array) -> Array:
	if app.run_state == null or not app.run_state.meta_collection_enabled_for_run() or app.meta_collection_service == null:
		return []
	var discoveries := []
	if not MetaCollectionService.TicketCollection.merge_discoveries(app.meta_collection_service.ticket_shelf(), app.run_state, discoveries):
		return []
	if not app.store_saves.save_collection_or_reload():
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
		app.store_saves.save(app.profile_inventory, "Scratch collection")
	_sync_scratch_ticket_discovery_to_run()
	return completion_event


func on_settings_booster_box_requested(series: String) -> void:
	if FoundationMain.PersistencePathsScript.distribution_build():
		return
	if app._crt_practice_active():
		app.settings_menu.set_support_status("Leave practice to add a box to your home shelf.")
		return
	app.store_saves.ensure_meta_collection()
	var result := app.meta_collection_service.grant_developer_booster(series)
	app.settings_menu.set_support_status(str(result.message))
	if result.ok and app._is_meta_session():
		app.room_catalog.render_foundation_snapshots()
		refresh_meta_item_interaction()


func build_meta_item_interaction_overlay() -> void:
	app.meta_item_interaction_screen = app.MetaItemInteractionScreenScript.new()
	app.meta_item_interaction_screen.configure(Callable(app, "_run_item_texture_for_asset_path"), app.modal_focus_scope)
	app.meta_item_interaction_screen.close_requested.connect(Callable(app, "close_meta_item_interaction"))
	app.meta_item_interaction_screen.selection_changed.connect(Callable(app, "_on_meta_item_selection_changed"))
	app.meta_item_interaction_screen.action_requested.connect(Callable(app, "_on_meta_item_action_requested"))
	app.add_child(app.meta_item_interaction_screen)
	app.bag_open_reel = app.BagOpenReelScript.new()
	app.bag_open_reel.configure(Callable(app, "_run_item_texture_for_asset_path"), app.modal_focus_scope)
	app.bag_open_reel.close_requested.connect(Callable(app, "_close_bag_open_reel"))
	app.add_child(app.bag_open_reel)


func _ensure_collection_controls() -> bool:
	if app.meta_item_interaction_screen != null:
		return true
	if not app.run_ui_built or not app.script_loader.ensure_scripts(["MetaItemInteractionScreenScript", "BagOpenReelScript"]):
		return false
	build_meta_item_interaction_overlay()
	for view in [app.meta_item_interaction_screen, app.bag_open_reel]:
		app.move_child(view, app.run_journal_overlay.get_index())
		view.set_reduced_motion(app._reduce_motion_enabled())
		view.set_small_screen_mode(app.ui_style.is_small_screen())
	return true


func enter_meta_location(location_id: String, tutorial_handoff: bool = false) -> Dictionary:
	if not FoundationMain.FoundationScreenBuilderScript.ensure_run_ui_built(app) or not _ensure_collection_controls():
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
	app.store_saves.ensure_meta_collection()
	_refresh_item_leases()
	if tutorial_handoff:
		app.meta_collection_service.start_home_guide()
		app.store_saves.save(app.meta_collection_service, "First night", true)
	if guide == null:
		guide = FirstVisit.new()
		guide.setup(app)
	guide.resume_visit()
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
	app.surface_clock.release_game_surface()
	app.last_game_result = {}
	app.last_item_result = {}
	app.last_hook_result = {}
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_TRAVEL if clean_location == pawn_location else FoundationMain.ACTION_CATEGORY_ITEMS
	app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
	app.close_content_group_config()
	app.close_challenge_selection()
	app.settings.close_settings_menu()
	app.run_configuration.set_title_controls_visible(false)
	if app.game_test_menu != null:
		app.game_test_menu.visible = false
	if app.coach_overlay != null:
		app.coach_overlay.suspend()
	app.coach_guidance.configure_coach_for_run()
	app._clear_room_selections()
	app.room_catalog.clear_interaction_focus()
	app._show_message("Home is ready." if clean_location == FoundationMain.META_LOCATION_HOME else "Sal's Pawn Shop is open.")
	app._refresh()
	if tutorial_handoff:
		app.coach_guidance.defer_boundary_refresh()
	elif clean_location == FoundationMain.META_LOCATION_HOME and app.meta_collection_service.take_packing_notice():
		app.store_saves.save(app.meta_collection_service, "Storage", true)
		_show_meta_notice("Packing has changed", "You now carry four items plus one container. Your biggest is ready. The rest of your things are safe in storage.", "packing")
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
	app.surface_clock.release_game_surface()
	app.run_state = null
	app.coach_guidance.clear_run_guidance_for_start_screen()
	app.meta_session_active = false
	app.meta_session_location_id = ""
	app.meta_last_panel_message = ""
	app.run_configuration.show_start_screen()
	if app.game_test_menu != null:
		app.game_test_menu.visible = false
	app.run_configuration.restore_main_menu_surface_visibility()
	app.game_audio.stop_procedural_music()
	app.run_configuration.refresh_start_screen()


func apply_meta_environment(location_id: String) -> Dictionary:
	if app.run_state == null:
		return {"ok": false, "errors": ["That location requires an active session."]}
	var rollback := app.ui_recovery.capture()
	var built := app.meta_session().build_environment_result(location_id, app.run_state)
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
	app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)
	app._refresh_run_action_service()
	return {"ok": true, "errors": [], "environment": app.run_state.current_environment.duplicate(true)}


func last_night() -> void:
	var history := app.profile_inventory.recent_run_history(1)
	var text := "You haven’t had a night out yet."
	if not history.is_empty():
		var last: Dictionary = history[0]
		text = "%s  ·  Day %d  ·  $%d left" % ["You won" if last.outcome == "victory" else "The house won", last.day_count, last.final_bankroll]
	app.popup_choices.home_ticket("Last night", text, "last_night")
	app.popup_choices.home_action("Open ledger", _ledger)
	app.popup_choices.finish_home_ticket()


func _ledger() -> void:
	app.popup_choices.hide_event_choice_popup()
	app.inventory_ui.open_home_ledger()


func front_door() -> void:
	if guide != null: guide.advance("leave")
	var service := app.meta_collection_service
	var counts := {}
	for item in service.normal_run_start_modifiers().meta_collection_loadout:
		var name := ItemText.display_name(item)
		counts[name] = int(counts.get(name, 0)) + 1
	var names := []
	for name in counts: names.append(name if counts[name] == 1 else "%d × %s" % [counts[name], name])
	var tickets: int = service.ticket_shelf().packed.size()
	if tickets: names.append("%d ticket%s" % [tickets, "" if tickets == 1 else "s"])
	var wrappers: int = service.ticket_shelf().container_packed.size()
	if wrappers: names.append("%d sealed" % wrappers)
	var containers := service.containers()
	var bag_name := "Pockets" if containers.is_empty() else str(containers[0].item_id).capitalize()
	var text := "%s   ·   %d of %d slots\n%s" % [bag_name, service.carried_count(), service.carry_capacity(), ", ".join(names) if not names.is_empty() else "Nothing packed."]
	app.popup_choices.home_ticket("Front door", text, "home_door")
	app.popup_choices.home_action("Start a night", _new_night)
	app.popup_choices.home_action("Change loadout", _pack_at_door, "", 1)
	app.popup_choices.home_action("Visit Sal", enter_meta_location.bind(app.meta_session().pawn_location_id()), "", 1)
	app.popup_choices.finish_home_ticket()
	# Both starting a night and visiting Sal need the full catalog.
	app.run_start.start_content_worker()


func _pack_at_door() -> void:
	app.popup_choices.hide_event_choice_popup()
	app.open_meta_container()


func _new_night() -> void:
	app.popup_choices.hide_event_choice_popup()
	app.start_meta_quick_run()


func show_letter(read_only := false) -> void:
	var service := app.meta_collection_service
	var upgrade := service.next_housing_upgrade()
	if upgrade.is_empty():
		_show_meta_notice("Deed", "You own this home.", "meta_upgrade")
		return
	var current := service.housing_definition()
	var summary := "%s  ·  %d gold  ·  You have %d\nStorage   %d to %d slots\nOn display   %d to %d items" % [
		upgrade.display_name, upgrade.price, service.presentation_snapshot().gold_balance,
		current.storage_slots, upgrade.storage_slots, current.display_slots, upgrade.display_slots]
	summary += "\nWaiting items   %d to %d" % [current.waiting_items, upgrade.waiting_items]
	if upgrade.bed and not current.bed: summary += "\nIncludes a bed, coffee and TV."
	if upgrade.trade_up and not current.trade_up: summary += "\nIncludes a trade-up bench."
	if upgrade.trophy_wall: summary += "\nIncludes a trophy wall."
	if read_only: summary += "\nYou can move after the night."
	app.popup_choices.home_ticket("A new home", summary, "meta_upgrade")
	if upgrade.affordable and not read_only:
		app.popup_choices.home_action("Buy for %d gold" % upgrade.price, buy_meta_home_upgrade, "Take everything with you.")
	app.popup_choices.finish_home_ticket()


func buy_meta_home_upgrade() -> void:
	var result: Dictionary = app.meta_collection_service.purchase_housing_upgrade()
	if bool(result.get("ok", false)):
		app.store_saves.save(app.meta_collection_service, "Home upgrade", true)
		if not bool(apply_meta_environment(FoundationMain.META_LOCATION_HOME).get("ok", false)):
			app._refresh()
			return
		app.meta_last_panel_message = str(result.get("message", "Home upgraded."))
	var message := str(result.get("message", "Upgrade unavailable."))
	if app.store_saves.collection_pending():
		message += "\n" + STORE_SAVE_PENDING_MESSAGE
		app.meta_last_panel_message = message
	if result.ok:
		app.popup_choices.hide_event_choice_popup()
		var additions := {"motel_room": "You have a bed, coffee, a TV and a place to put an item on show.", "apartment": "Try the trade-up bench under the ticket wall. You have two more display spaces.", "house": "Your trophy wall and three more display spaces are ready."}
		app._show_message(str(additions.get(result.housing_tier, message)))
	else:
		_show_meta_notice("Moving", message, "meta_upgrade")
	app._refresh()


func _show_meta_notice(title: String, message: String, popup_type: String) -> void:
	app.popup_choices.home_ticket(title, message, popup_type)
	app.popup_choices.finish_home_ticket()


func _finish_counter_transaction(result: Dictionary, title: String, popup_type: String, action: String) -> bool:
	if not bool(result.get("ok", false)):
		_show_meta_notice(title, str(result.get("message", "%s unavailable." % action)), popup_type)
	elif not app.store_saves.save_collection_or_reload():
		_show_meta_notice(title, "The %s could not be saved, so nothing changed." % action.to_lower(), popup_type)
	elif bool(apply_meta_environment(app.meta_session_location_id).get("ok", false)):
		app.meta_last_panel_message = str(result.get("message", "%s complete." % action))
		return true
	app._refresh()
	return false


func open_meta_sal_shelf(slot_index: int) -> void:
	if app.conversations.sal_starter_offer_is_pending():
		app.conversations.resume_sal_starter_offer()
		return
	var rows := app.meta_session().sal_shelf_rows()
	if slot_index < 0 or slot_index >= rows.size():
		_show_meta_notice("Sal's Shelf", "That shelf spot does not exist.", "meta_sal_shelf")
		return
	var row := FoundationMain.JsonCoerceScript._copy_dict(rows[slot_index])
	if not bool(row.get("occupied", false)):
		_show_meta_notice("Empty Shelf", "This locked shelf spot is empty. A later victory may restock it.", "meta_sal_shelf")
		return
	var item := FoundationMain.JsonCoerceScript._copy_dict(row.get("item", {}))
	var words := ItemText.describe(row)
	var price := int(row.asking_price)
	var wear := roundi((1.0 - float(item.get("usage", 1.0))) * 100)
	var balance := int(row.gold_balance)
	var room := app.meta_collection_service.can_accept_owned_instance()
	var terms := "%d gold left after purchase" % (balance - price)
	if balance < price:
		terms = "%d gold   ·   You need %d more" % [price, price - balance]
	elif not room:
		terms = "%d gold   ·   Make room in Home storage first" % price
	var summary := "%s\n%s   ·   %s   ·   %d%% worn" % [terms, row.collection_display_name, str(row.tier).capitalize(), wear]
	app.popup_choices.home_ticket(str(words.name), summary + "\n" + "\n".join(words.lines), "meta_sal_shelf")
	if room and balance >= price:
		app.popup_choices.home_action("Buy for %d gold" % price, show_meta_sal_purchase_confirm.bind(slot_index))
	app.popup_choices.finish_home_ticket()


func containers_for_sale() -> void:
	if not app._is_meta_session(): return
	var service := app.meta_collection_service
	app.popup_choices.home_ticket("Sal’s luggage", "You have %d gold. Loans are available during a night." % service.presentation_snapshot().gold_balance, "containers")
	for id in MetaCollectionService.Carry.config().container_prices:
		var price := int(MetaCollectionService.Carry.config().container_prices[id])
		var count := MetaCollectionService.Carry.size_of(id)
		app.popup_choices.home_action("%s  ·  %d gold" % [str(id).capitalize(), price], _buy_container.bind(id), "Buy  ·  Holds %d more items" % count)
	for row in service.containers():
		var quote := service.sale_quote("container", row.instance_id)
		if quote.ok:
			app.popup_choices.home_action("Sell %s  ·  %d gold" % [row.item_id.capitalize(), quote.price], _show_meta_sale_confirm.bind("container", row.instance_id), quote.reason, 2)
	app.popup_choices.finish_home_ticket()


func _buy_container(id: String) -> void:
	if not app._is_meta_session(): return
	var result := app.meta_collection_service.buy_container(id)
	if _finish_counter_transaction(result, "Sal’s luggage", "containers", "Purchase"):
		containers_for_sale()
		app._refresh()


func gold_history(page := 0) -> void:
	var snapshot := app.meta_collection_service.presentation_snapshot()
	var history: Array = snapshot.gold_history
	var lines := []
	for entry in history.slice(page, page + 6):
		lines.append("%+d    %s    ·    %d left" % [entry.amount, entry.reason, entry.balance])
	app.popup_choices.home_ticket("%d gold" % snapshot.gold_balance, "\n".join(lines) if not lines.is_empty() else "No gold has changed hands yet.", "gold_history")
	if page > 0: app.popup_choices.home_action("Newer", gold_history.bind(page - 6))
	if page + 6 < history.size(): app.popup_choices.home_action("Older", gold_history.bind(page + 6))
	app.popup_choices.finish_home_ticket()


func _repair(id: int) -> void:
	if not app._is_meta_session(): return
	_refresh_item_leases()
	var result := app.meta_collection_service.repair(id)
	if _finish_counter_transaction(result, "Repairs", "meta_pawn_counter", "Repair"):
		app._show_message(result.message)
		refresh_meta_item_interaction()
		app._refresh()


func show_meta_sal_purchase_confirm(slot_index: int) -> void:
	var quote: Dictionary = app.meta_collection_service.arm_sal_shelf_purchase(slot_index)
	if not bool(quote.get("ok", false)):
		_show_meta_notice("Sal's Shelf", str(quote.get("message", "Purchase unavailable.")), "meta_sal_shelf")
		return
	app.popup_choices.home_ticket(
		"Confirm Purchase",
		"Buy %s for %d gold? It will leave Sal’s shelf." % [str(quote.get("display_name", "collection item")), int(quote.get("asking_price", 0))],
		"meta_sal_shelf"
	)
	app.popup_choices.home_action("Confirm purchase", confirm_meta_sal_purchase.bind(str(quote.get("token", ""))))
	app.popup_choices.finish_home_ticket()


func confirm_meta_sal_purchase(token: String) -> void:
	var result: Dictionary = app.meta_collection_service.confirm_sal_shelf_purchase(token)
	if not _finish_counter_transaction(result, "Sal's Shelf", "meta_sal_shelf", "Purchase"):
		return
	app.popup_choices.hide_event_choice_popup()
	var purchased_item := FoundationMain.JsonCoerceScript._copy_dict(result.get("item", {}))
	app.selected_meta_item_key = "meta:item:%d" % int(purchased_item.get("instance_id", 0))
	open_meta_item_interaction(app.MetaItemInteractionViewModelScript.MODE_CONTAINER, app.selected_meta_item_key)
	# Opening Sal's dialogue already refreshes the room and the new shelf.
	if not FoundationMain.JsonCoerceScript._copy_dict(result.get("starter_offer", {})).is_empty():
		if app.conversations.resume_sal_starter_offer():
			return
	elif app.conversations.start_sal_routine_dialogue("purchase"):
		return
	app._refresh()


func _toggle_meta_item_pack(instance_id: int, should_pack: bool) -> void:
	var result: Dictionary = app.meta_collection_service.pack_instance(instance_id) if should_pack else app.meta_collection_service.unpack_instance(instance_id)
	if bool(result.get("ok", false)):
		app.store_saves.save(app.meta_collection_service, "Packing", true)
		if not bool(apply_meta_environment(app.meta_session_location_id).get("ok", false)):
			app._refresh()
			return
	app.meta_last_panel_message = str(result.get("message", "Packing unchanged."))
	if app.store_saves.collection_pending():
		app.meta_last_panel_message += "\n" + STORE_SAVE_PENDING_MESSAGE
	app.selected_meta_item_key = "meta:item:%d" % instance_id
	refresh_meta_item_interaction()
	app._refresh()


func open_meta_item_interaction(mode: String, focus_key: String = "", container_id: String = "", display := -1) -> void:
	if app.meta_collection_service == null or not _ensure_collection_controls():
		return
	app.popup_choices.hide_event_choice_popup()
	close_meta_item_interaction()
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	app.city_travel.hide_world_map_overlay()
	meta_item_interaction_mode = mode
	display_slot = display
	storage_message = ""
	if mode == "meta_container" and guide != null and guide.stage == "pack":
		storage_message = "Your reward is at Home. Choose Take to pack it."
	if not focus_key.strip_edges().is_empty():
		app.selected_meta_item_key = focus_key.strip_edges()
	var model: Dictionary = _meta_item_model()
	model["focus_explicit"] = not focus_key.strip_edges().is_empty()
	if not container_id.strip_edges().is_empty():
		var container_focus := _first_meta_selection_in_container(model, container_id)
		if not container_focus.is_empty():
			app.selected_meta_item_key = container_focus
			model = _meta_item_model()
			model["focus_explicit"] = true
	_sync_meta_item_selection(model)
	app.meta_item_interaction_screen.open(model)


func refresh_meta_item_interaction() -> void:
	if app.meta_item_interaction_screen == null or not app.meta_item_interaction_screen.is_open() or meta_item_interaction_mode.is_empty():
		return
	var model: Dictionary = _meta_item_model()
	_sync_meta_item_selection(model)
	app.meta_item_interaction_screen.update_model(model)


func _meta_item_model() -> Dictionary:
	if meta_item_interaction_mode == "meta_container":
		return StorageModel.build(app, app.selected_meta_item_key, display_slot, storage_message)
	return app.MetaItemInteractionViewModelScript.build(app.meta_collection_service, meta_item_interaction_mode, app.selected_meta_item_key, app.meta_trade_selected_instance_ids)


func _sync_meta_item_selection(model: Dictionary) -> void:
	if app.store_saves.collection_pending():
		model["summary"] = str(model.get("summary", "")) + "\n" + STORE_SAVE_PENDING_MESSAGE
	app.selected_meta_item_key = str(model.get("selected_key", ""))
	app.meta_trade_selected_instance_ids = FoundationMain.JsonCoerceScript._copy_array(model.get("trade_selected_ids", []))


func close_meta_item_interaction() -> void:
	app._close_bag_open_reel()
	if app.meta_item_interaction_screen != null:
		app.meta_item_interaction_screen.close()
	meta_item_interaction_mode = ""
	app.selected_meta_item_key = ""
	app.meta_trade_selected_instance_ids.clear()


func on_meta_item_action_requested(action_id: String, payload: Dictionary) -> void:
	if action_id in ["move", "display", "night", "legacy", "choose", "swap"]:
		_storage_action(action_id, payload)
		return
	match action_id:
		"pack":
			_toggle_meta_item_pack(int(payload.get("instance_id", 0)), true)
		"unpack":
			_toggle_meta_item_pack(int(payload.get("instance_id", 0)), false)
		"open_bag":
			open_selected_meta_bag(int(payload.get("instance_id", 0)))
		"repair":
			_repair(payload.instance_id)
		"luggage":
			containers_for_sale()
		"history":
			gold_history()
		"arm_sale":
			_show_meta_sale_confirm(str(payload.get("kind", "")), int(payload.get("instance_id", 0)))
		"toggle_trade":
			_toggle_meta_trade_selection(int(payload.get("instance_id", 0)))
		"arm_trade":
			_arm_meta_trade_up(FoundationMain.JsonCoerceScript._copy_array(payload.get("instance_ids", [])))


func _storage_action(action: String, args: Dictionary) -> void:
	var service := app.meta_collection_service
	var result := {}
	if app._is_meta_session():
		_refresh_item_leases()
		match action:
			"choose": result = service.choose_container(args.id)
			"display": result = service.put_on_show(args.slot, args.id)
			"move": result = service.pack_instance(args.id) if args.taking else service.unpack_instance(args.id)
			_: return
		if result.ok:
			if not app.store_saves.save_collection_or_reload():
				result.ok = false
				result.message = "Couldn’t save. Your things stayed where they were."
			apply_meta_environment(FoundationMain.META_LOCATION_HOME)
	else:
		match action:
			"night": result = RunState.HomeManagement.transfer(app.run_state, service, args.index, args.taking)
			"swap": result = RunState.ItemGrants.CarryRules.swap(app.run_state, args.index)
			"legacy": result = RunState.HomeManagement.retrieve_item(app.run_state, args.container, args.id)
			_: return
		if result.ok:
			app.selected_meta_item_key = ""
			app.autosaves.save_run("Autosaved.")
	if result.ok and action == "move" and args.taking and guide != null: guide.advance("packed")
	storage_message = result.message
	app._show_message(result.message)
	refresh_meta_item_interaction()
	app._refresh()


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
	if not app.store_saves.save_collection_or_reload():
		app.meta_last_panel_message = "The bag could not be saved, so nothing changed."
		app._show_message(app.meta_last_panel_message)
		refresh_meta_item_interaction()
		return
	if guide != null: guide.advance("opened")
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
	if not _ensure_collection_controls():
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
		_show_meta_notice("Trade-Up Station", str(result.get("message", "Trade-up unavailable.")), "meta_trade_up")
		return
	var options := CollectionItemResolver.new().item_definitions_for_collection_tier(result.collection_id, result.next_tier)
	var names := options.map(func(item): return str(item.display_name))
	app.popup_choices.home_ticket("Trade five items?", str(result.message) + "\nYou could get " + ", ".join(names) + ".\nYou’ll give up all five items.", "meta_trade_up")
	app.popup_choices.home_action("Trade all five", confirm_meta_trade_up.bind(str(result.get("token", ""))), "", 2)
	app.popup_choices.finish_home_ticket()


func confirm_meta_trade_up(token: String) -> void:
	_refresh_item_leases()
	var result: Dictionary = app.meta_collection_service.confirm_trade_up(token)
	if not _finish_counter_transaction(result, "Trade-Up Station", "meta_trade_up", "Trade-up"):
		return
	var granted := FoundationMain.JsonCoerceScript._copy_dict(result.get("item", {}))
	app.selected_meta_item_key = "meta:item:%d" % int(granted.get("instance_id", 0))
	app.meta_trade_selected_instance_ids.clear()
	app.popup_choices.hide_event_choice_popup()
	open_meta_item_interaction(app.MetaItemInteractionViewModelScript.MODE_TRADE, app.selected_meta_item_key)
	app._show_message(app.meta_last_panel_message)
	app._refresh()


func _show_meta_sale_confirm(kind: String, instance_id: int) -> void:
	var quote: Dictionary = app.meta_collection_service.arm_sale(kind, instance_id)
	if not bool(quote.get("ok", false)):
		_show_meta_notice("Sell Counter", str(quote.get("message", "Sale unavailable.")), "meta_pawn_counter")
		return
	var label := str(quote.get("display_name", "Item"))
	app.popup_choices.home_ticket("Confirm Sale", "Sell %s for %d gold? %s\nThis sale is final. You can’t buy it back." % [label, int(quote.get("price", 0)), quote.get("reason", "")], "meta_pawn_counter")
	app.popup_choices.home_action("Sell for %d gold" % int(quote.get("price", 0)), confirm_meta_sale.bind(str(quote.get("token", ""))), "", 2)
	app.popup_choices.finish_home_ticket()


func _refresh_item_leases() -> void:
	if app.save_service != null:
		app.meta_collection_service.bind_saved_gear(app.save_service.load_home_gear(app.autosave_slot_id))


func confirm_meta_sale(token: String) -> void:
	_refresh_item_leases()
	var result: Dictionary = app.meta_collection_service.confirm_sale(token)
	if not _finish_counter_transaction(result, "Sell Counter", "meta_pawn_counter", "Sale"):
		return
	app.popup_choices.hide_event_choice_popup()
	refresh_meta_item_interaction()
	if not app.conversations.start_sal_routine_dialogue("sale"):
		app._refresh()


func open_career_stats_screen() -> void:
	app._ensure_career_stats_screen_built()
	if app.career_stats_screen == null:
		return
	app.close_content_group_config()
	app.close_challenge_selection()
	app.run_configuration.hide_title_for_overlay()
	_refresh_career_stats_screen()
	app.career_stats_screen.visible = true


func close_career_stats_screen() -> void:
	if app.career_stats_screen != null:
		app.career_stats_screen.visible = false
	app.run_configuration.restore_after_overlay()


func _refresh_career_stats_screen() -> void:
	if app.career_stats_screen == null:
		return
	app.store_saves.ensure_profile_inventory()
	app.career_stats_screen.set_small_screen_mode(app.ui_style.is_small_screen())
	app.career_stats_screen.set_reduce_motion(app._reduce_motion_enabled())
	app.career_stats_screen.set_profile(app.profile_inventory)
