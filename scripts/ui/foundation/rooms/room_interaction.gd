extends RefCounted

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func activate_interactable_object(object_id: String, from_room_input: bool = false) -> bool:
	if not app.room_catalog.room_action_authority_available():
		return false
	if object_id.begins_with("event_response:"):
		return app.events.activate_event_response_action(object_id)
	# Only departures and the cage door can restore the room from this checkpoint.
	# All other actions still protect the coach's attention animation.
	var can_restore_room := object_id.begins_with("travel:") or object_id == "casino_fixture:cage"
	var caller_rollback := app.ui_recovery.capture() if can_restore_room else app.ui_recovery.coach_boundary_snapshot()
	app.ui_recovery.protect_coach_attention(caller_rollback)
	var action_ok := _activate_room_object(object_id, caller_rollback, from_room_input)
	if not action_ok or (app._player_map_travel_thread == null and not app._player_map_travel_staged):
		app.ui_recovery.commit_coach_attention(caller_rollback)
	return action_ok


func _activate_room_object(object_id: String, caller_rollback: Dictionary, from_room_input: bool) -> bool:
	if app.scene_overlays.guard_player_input_route(false, object_id):
		return false
	if object_id == "travel:leave" and app._is_environment_test_session():
		app.room_catalog.focus_interactable_object(object_id)
		app.room_workshop.open_environment_test_menu()
		return true
	if app._is_meta_session():
		var meta_action_ok := activate_meta_interactable_object(object_id)
		if not meta_action_ok and object_id == "travel:leave":
			app.ui_recovery.restore(caller_rollback)
		return meta_action_ok
	if object_id.begins_with("scenario_action:"):
		return app.scenario_actions.activate_scenario_action_token(object_id)
	if object_id == "travel:leave":
		return _leave_room(caller_rollback)
	if object_id.begins_with("cage_atm_action:"):
		return app.transactions.activate_cage_atm_action(object_id)
	if app.service_hook_resolution_locked and object_id.begins_with("service:"):
		return false
	var object_data := _focus_available_object(object_id)
	if object_data.is_empty():
		return false
	if _home_action(object_data):
		return true
	var pawn_lender := _attached_pawn_lender_id(object_data)
	if not pawn_lender.is_empty():
		return app.transactions.open_pawn_counter_after_input_guard(pawn_lender)
	if bool(object_data.get("delivery_handoff_direct", false)):
		var node_id := str(object_data.get("delivery_handoff_node_id", "")).strip_edges()
		return not node_id.is_empty() and complete_delivery_handoff(node_id)
	var object_type := str(object_data.get("object_type", FoundationMain.CONTEXT_MODE_ROOM))
	var source_id := str(object_data.get("source_id", ""))
	match object_type:
		FoundationMain.CONTEXT_MODE_GAME:
			var state_key := app.room_catalog.game_state_key_from_object_id(object_id, source_id)
			return app.cabinet_entry.enter_game_after_input_guard(source_id.strip_edges(), state_key, object_id, from_room_input)
		FoundationMain.CONTEXT_MODE_SHOPKEEPER:
			return app.talk_to_shopkeeper()
		FoundationMain.CONTEXT_MODE_DIALOGUE:
			return app.conversations.start_dialogue(source_id, object_data, true)
		FoundationMain.CONTEXT_MODE_CASINO_FIXTURE:
			var fixture_ok := inspect_casino_fixture(object_data)
			if not fixture_ok and source_id.strip_edges() == "cage":
				app.ui_recovery.restore(caller_rollback)
			return fixture_ok
		FoundationMain.CONTEXT_MODE_NUMBERS:
			return app.numbers_desk.open_surface(source_id)
		FoundationMain.CONTEXT_MODE_DELIVERY:
			if str(object_data.get("confirm_action_id", "")) == "delivery_physical_action":
				return activate_delivery_physical_action(source_id)
			return complete_delivery_handoff(source_id)
		FoundationMain.CONTEXT_MODE_HOME_TENURE:
			return app.inventory_ui.confirm_home_tenure_action()
		FoundationMain.CONTEXT_MODE_HOME_CONSOLE:
			return app.open_practice_console()
		FoundationMain.CONTEXT_MODE_HOME_SLEEP:
			return app.inventory_ui.confirm_home_sleep_action()
		FoundationMain.CONTEXT_MODE_HOME_STORAGE:
			return app.inventory_ui.show_place_container_popup()
		FoundationMain.CONTEXT_MODE_HOME_CONTAINER:
			return app.inventory_ui.show_home_container_popup(source_id)
		FoundationMain.CONTEXT_MODE_ENVIRONMENT_LAYER:
			return enter_environment_layer(source_id)
		FoundationMain.CONTEXT_MODE_TRAVEL:
			if source_id == "leave":
				return _leave_room(caller_rollback, true, from_room_input)
			if app.city_travel.select_travel_option(source_id):
				return app.city_travel.confirm_selected_travel(not from_room_input, caller_rollback)
			app.ui_recovery.restore(caller_rollback)
			return false
		FoundationMain.CONTEXT_MODE_SCENARIO:
			var command := str(object_data.get("scenario_command_id", object_data.get("confirm_action_id", "")))
			return app.scenario_actions.activate_record_command(object_data, command)
		FoundationMain.CONTEXT_MODE_SCENARIO_SEQUENCE, "scenario_scene_object", "scenario_actor", "character":
			var actions := FoundationMain.JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", []))
			if not actions.is_empty() and actions[0] is Dictionary:
				return app.scenario_actions.activate_scenario_sequence_action(object_data, actions[0])
			if object_type == FoundationMain.CONTEXT_MODE_SCENARIO_SEQUENCE:
				return false
			app._show_message(str(object_data.get("short_description", "This room detail is here to be read.")))
			app._refresh()
			return true
	return _activate_room_service(object_type, source_id, object_data)


func _focus_available_object(object_id: String, meta: bool = false) -> Dictionary:
	if not app.room_catalog.focus_interactable_object(object_id):
		return {}
	var data := app._interactable_object(object_id)
	if data.is_empty():
		return {}
	var enabled := bool(data.get("enabled", true))
	var interactive := bool(data.get("interactive", enabled))
	if enabled and interactive:
		return data
	var fallback := "Not available right now." if interactive else "Nothing to do here right now."
	var reason := str(data.get("disabled_reason", fallback))
	app._show_message(fallback if not meta and reason.strip_edges().is_empty() else reason)
	app._refresh()
	return {}


func _leave_room(rollback: Dictionary, already_focused: bool = false, from_room_input: bool = false) -> bool:
	var door := app._local_parent_home_door_travel_choice(app._parent_home_parent_target_id())
	var exit_object := door
	if door.is_empty() and not already_focused:
		exit_object = app._interactable_object("travel:leave")
	if not bool(exit_object.get("enabled", true)):
		var reason := "Not available right now." if door.is_empty() else "That door is not available right now."
		app._show_message(str(exit_object.get("disabled_reason", reason)))
		app._refresh()
		app.ui_recovery.restore(rollback)
		return false
	if not already_focused:
		if exit_object.is_empty():
			if app._travel_choice_view_list().is_empty() or app._run_failed_without_recovery():
				app.ui_recovery.restore(rollback)
				return false
			app.room_catalog.focus_unlisted_exit()
		else:
			app.room_catalog.focus_interactable_object("travel:leave")
	if not door.is_empty():
		var result: Dictionary = app.travel_arrival.travel_to_with_lifecycle_snapshot(
			str(door.get("id", "")), str(door.get("label", "Lobby")), door, true, rollback,
			already_focused and from_room_input and app.is_inside_tree())
		return bool(result.get("ok", false))
	if app.open_world_map():
		return true
	app.ui_recovery.restore(rollback)
	return false


func activate_attached_room_action(target_object_id: String, action_key: String) -> bool:
	if not app.room_catalog.room_action_authority_available():
		return false
	var target := app._interactable_object(target_object_id)
	if target.is_empty() or action_key.is_empty():
		return false
	for descriptor in _attached_room_actions(target):
		if descriptor is Dictionary and str(descriptor.get("key", "")) == action_key:
			return bool(descriptor.get("enabled", false)) and _activate_attachment(descriptor)
	return false


func _attached_room_actions(target: Dictionary) -> Array:
	var actions: Variant = target.get("attached_room_actions")
	return actions if actions is Array else []


func _activate_attachment(descriptor: Dictionary) -> bool:
	var record := FoundationMain.JsonCoerceScript._copy_dict(descriptor.get("record", {}))
	var action := FoundationMain.JsonCoerceScript._copy_dict(descriptor.get("action", {}))
	var object_type := str(record.get("object_type", FoundationMain.CONTEXT_MODE_ROOM)).strip_edges()
	var source_id := _attached_source_id(record, action)
	var source := str(action.get("_attached_source", ""))
	if source == "scenario_sequence_actions" \
			or object_type in [FoundationMain.CONTEXT_MODE_SCENARIO_SEQUENCE, "scenario_scene_object", "scenario_actor", "character"]:
		return app.scenario_actions.activate_scenario_sequence_action(record, action)
	var scenario_command_id := str(action.get("scenario_command_id", record.get("scenario_command_id", ""))).strip_edges()
	if object_type == FoundationMain.CONTEXT_MODE_SCENARIO or not scenario_command_id.is_empty():
		if scenario_command_id.is_empty():
			scenario_command_id = str(action.get("id", ""))
		return app.scenario_actions.activate_record_command(action, scenario_command_id, record)
	match object_type:
		"character_offer":
			return app.offers.review_character_offer(source_id)
		FoundationMain.CONTEXT_MODE_DIALOGUE:
			var dialogue_action_id := str(record.get("object_id", "dialogue:%s" % source_id)).strip_edges()
			if app.scene_overlays.guard_player_input_route(false, dialogue_action_id):
				return false
			return app.conversations.start_dialogue(source_id, record, true)
		FoundationMain.CONTEXT_MODE_GAME:
			return app.cabinet_entry.enter_game(source_id, "", true)
		FoundationMain.CONTEXT_MODE_SHOPKEEPER:
			return app.inventory_ui.open_shopkeeper_sale_page()
		FoundationMain.CONTEXT_MODE_TRAVEL:
			return app.city_travel.select_travel_option(source_id) and app.city_travel.confirm_selected_travel()
	return _activate_room_service(object_type, source_id, record, action, true)


func _activate_room_service(object_type: String, source_id: String, record: Dictionary, action: Dictionary = {}, attached: bool = false) -> bool:
	var action_id := str(action.get("id", record.get("confirm_action_id", "")))
	match object_type:
		FoundationMain.CONTEXT_MODE_GAME_HOOK:
			var parent_id := str(action.get("parent_id", record.get("parent_id", "")))
			return app.transactions.use_game_environment_hook(parent_id, source_id, action_id)
		FoundationMain.CONTEXT_MODE_EVENT:
			return app.events.activate_event_object(source_id)
		FoundationMain.CONTEXT_MODE_ITEM:
			return app.inventory_ui.select_item_offer_after_input_guard(source_id) and app.inventory_ui.apply_item_offer_after_input_guard(source_id)
		FoundationMain.CONTEXT_MODE_SERVICE:
			return app.transactions.select_service_hook(source_id) and app.confirm_selected_service_hook()
		FoundationMain.CONTEXT_MODE_LENDER:
			if app.transactions.lender_is_pawn_counter(source_id):
				return app.open_pawn_counter(source_id) if attached else app.transactions.open_pawn_counter_after_input_guard(source_id)
			if action_id == "repay_lender_debt":
				return app.transactions.repay_lender_debt(source_id)
			return app.transactions.select_lender_hook(source_id) and app.transactions.confirm_selected_lender_hook()
	if attached:
		var emit_object_id := str(action.get("emit_object_id", "")).strip_edges()
		return not emit_object_id.is_empty() and activate_interactable_object(emit_object_id)
	app._show_message("Inspect this first.")
	app._refresh()
	return false


func _attached_source_id(record: Dictionary, action: Dictionary) -> String:
	return str(action.get("source_id", action.get("hook_id", record.get("source_id", "")))).strip_edges()


func _attached_pawn_lender_id(object_data: Dictionary) -> String:
	if str(object_data.get("object_id", "")).strip_edges() != "staff:pawn_counter_sal":
		return ""
	for descriptor in _attached_room_actions(object_data):
		if not descriptor is Dictionary:
			continue
		var record: Variant = descriptor.get("record")
		if not record is Dictionary or str(record.get("object_type", "")).strip_edges() != FoundationMain.CONTEXT_MODE_LENDER:
			continue
		var action: Variant = descriptor.get("action")
		var lender_id := _attached_source_id(record, action if action is Dictionary else {})
		if not lender_id.is_empty() and app.transactions.lender_is_pawn_counter(lender_id):
			return lender_id
	var action_ids: Variant = object_data.get("action_ids", object_data.get("manifest_action_ids", []))
	if not action_ids is Array:
		return ""
	for action_id_value in action_ids:
		var action_id := str(action_id_value).strip_edges()
		if not action_id.begins_with("lender:"):
			continue
		var lender_id := action_id.trim_prefix("lender:")
		if app.transactions.lender_is_pawn_counter(lender_id):
			return lender_id
	return ""


func complete_delivery_handoff(node_id: String) -> bool:
	if app.run_state == null:
		return false
	var owner_token := app.run_state.world_sequence_mounted_owner_for_channel("delivery_handoff", node_id)
	if not owner_token.is_empty():
		for object_value in app._interactable_object_view_list():
			var object_data := FoundationMain.JsonCoerceScript._copy_dict(object_value)
			if str(object_data.get("world_sequence_owner_token", "")) != owner_token: continue
			var actions := FoundationMain.JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", []))
			if actions.is_empty() or typeof(actions[0]) != TYPE_DICTIONARY: continue
			return app.scenario_actions.activate_world_sequence_action(owner_token, object_data, actions[0] as Dictionary)
	var result := app.run_state.delivery_complete_handoff(node_id, app.library)
	return _finish_delivery(result, "The package changes hands.", "This is not the marked handoff.")


func activate_delivery_physical_action(verb: String) -> bool:
	if not app.room_catalog.room_action_authority_available():
		return false
	if app.run_state == null:
		return false
	var delivery := app.run_state.delivery_snapshot()
	var physical := FoundationMain.JsonCoerceScript._copy_dict(delivery.get("physical", {}))
	var receipt_key := "ui:%s:%s:%d" % [str(delivery.get("run_id", "delivery")), verb, int(physical.get("command_sequence", 0)) + 1]
	var result := app.run_state.delivery_apply_physical_action(verb, receipt_key)
	return _finish_delivery(result, "The route changes here.", "That street action is no longer available.")


func _finish_delivery(result: Dictionary, success: String, failure: String) -> bool:
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("message", failure)))
		app._refresh()
		return false
	app.room_catalog.clear_interaction_focus()
	app._show_message(str(result.get("message", success)))
	app.autosaves.save_run("Delivery saved.")
	app._refresh()
	return true


func enter_environment_layer(layer_id: String) -> bool:
	if app.run_state == null or app.generator == null:
		return false
	var result := app.generator.enter_environment_layer(app.run_state, layer_id, true)
	if not bool(result.get("ok", false)):
		app._show_environment_action_acknowledgement(str(result.get("message", "The door stays shut.")))
		app._refresh()
		return false
	app.room_catalog.clear_interaction_focus()
	app.room_catalog.queue_room_publication_check()
	app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
	app._show_environment_action_acknowledgement(str(result.get("message", "You pass through the interior door.")))
	app.autosaves.save_run("Autosaved.")
	app._refresh()
	return true


func inspect_casino_fixture(object_data: Dictionary) -> bool:
	var fixture_id := str(object_data.get("source_id", "")).strip_edges()
	if fixture_id == "cage":
		var caller_rollback := app.ui_recovery.capture()
		if app.run_state != null and str(app.run_state.current_environment.get("archetype_id", "")) == RunState.GRAND_CASINO_ARCHETYPE_ID:
			var cage_choice: Dictionary = app.FoundationTravelViewModelScript.travel_choice(app, RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)
			if not cage_choice.is_empty() and app.city_travel.select_travel_option(RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID):
				var cage_travel: Dictionary = app.travel_arrival.travel_to_with_lifecycle_snapshot(
					str(cage_choice.get("id", RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)),
					str(cage_choice.get("label", RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)),
					cage_choice,
					true,
					caller_rollback
				)
				return bool(cage_travel.get("ok", false))
			app.ui_recovery.restore(caller_rollback)
		return app.conversations.start_linda_cage_services(object_data)
	if fixture_id == "cage_counter":
		return app.conversations.start_linda_cage_services(object_data)
	if fixture_id == "cage_atm":
		var atm: Dictionary = app.CageAtmViewModelScript.build(app.run_state)
		app._show_message(str(atm.get("summary", "The ATM shows the house marker account.")))
		if not app.inventory_ui.read_only_room_stamp(FoundationMain.SCREEN_ENVIRONMENT).is_empty() \
				and not app.room_catalog.environment_canvas_snapshot_is_stale() \
				and object_data.get("inline_actions") == app._cage_atm_inline_actions():
			app._refresh_over_room()
		else:
			app._refresh()
		return true
	if fixture_id == "host_desk":
		app._show_environment_action_acknowledgement("The host desk points you toward Linda's barred counter in the Cage.")
		app._refresh()
		return true
	var message := str(object_data.get("interaction_message", object_data.get("short_description", "The casino staff acknowledge you."))).strip_edges()
	if message.is_empty():
		message = "The casino staff acknowledge you."
	app._show_message(message)
	app._refresh()
	return true


func _home_action(data: Dictionary) -> bool:
	if str(data.object_type).begins_with("home_") or data.object_type in ["meta_bag", "meta_trade_up"]:
		app.game_audio.play_environment_cue("crt_move", -9.0, "crt_practice_console")
		if app.environment_canvas.interior != null: app.environment_canvas.interior.react(data.object_id)
	match data.get("confirm_action_id", ""):
		"open_home_storage", "open_home_container":
			if app._is_meta_session():
				app.open_meta_container()
			elif app.run_state.is_tutorial_run():
				return app.inventory_ui.show_home_container_popup(data.source_id)
			else:
				app.meta_items.open_meta_item_interaction("meta_container")
		"moving_letter":
			if app._is_meta_session():
				app.meta_items.show_letter()
			else:
				app.meta_items.show_letter(true)
		"last_night":
			app.meta_items.last_night()
		"look_tickets":
			app.ticket_desk.open()
		"make_coffee":
			if app._is_meta_session(): app._show_message("Fresh coffee. Take a moment.")
			else:
				var cup := RunState.HomeManagement.coffee(app.run_state)
				if cup.ok: app.autosaves.save_run("Autosaved.")
				app._show_message(cup.message)
				app._refresh()
		"show_item":
			var id := int(data.visual_state.get("instance_id", 0))
			if app._is_meta_session():
				app.meta_items.open_meta_item_interaction("meta_container", "meta:item:%d" % id if id > 0 else "", int(data.source_id))
			else:
				var item := app.meta_collection_service._owned_instance(id)
				app._show_message("Put an item here after the night." if item.is_empty() else str(CollectionItemResolver.new().resolve_run_item(item).display_name))
		"look_trophies":
			var trophies: Array = app.meta_collection_service.ticket_shelf().trophies.values()
			app.meta_items._show_meta_notice("Trophy wall", "Finish a ticket set to earn your first trophy." if trophies.is_empty() else "\n".join(trophies), "home_trophies")
		_:
			return false
	return true


func activate_meta_interactable_object(object_id: String) -> bool:
	if app.conversations.sal_starter_offer_is_pending() and (app.run_state == null \
			or not app.run_state.neutral_talk_dismissed_at_current_boundary("dialogue:sal_starter_offer")):
		app.conversations.resume_sal_starter_offer()
		return true
	if object_id == "meta_sal:containers":
		app.meta_items.containers_for_sale()
		return true
	if object_id == "meta_sal:history":
		app.meta_items.gold_history()
		return true
	var sell_requested := object_id == "meta_sal:sell"
	if sell_requested:
		object_id = "meta_sal:talk"
	if object_id == "travel:leave":
		app.room_catalog.focus_interactable_object(object_id)
		if app.meta_session_location_id == FoundationMain.META_LOCATION_HOME:
			app.meta_items.front_door()
			return true
		return app.open_world_map()
	var object_data := _focus_available_object(object_id, true)
	if object_data.is_empty():
		return false
	if _home_action(object_data):
		return true
	var object_type := str(object_data.get("object_type", ""))
	var source_id := str(object_data.get("source_id", ""))
	match object_type:
		FoundationMain.CONTEXT_MODE_HOME_CONSOLE:
			return app.open_practice_console()
		FoundationMain.CONTEXT_MODE_HOME_CONTAINER:
			app.open_meta_container()
			return true
		FoundationMain.CONTEXT_MODE_META_BAG:
			app.open_meta_bag(int(source_id))
			return true
		FoundationMain.CONTEXT_MODE_META_TRADE_UP:
			app.open_meta_trade_up()
			return true
		FoundationMain.CONTEXT_MODE_META_PAWN_COUNTER:
			app.open_meta_sell_counter()
			return true
		"sal_trade_table", "sal_ticket_machine":
			app.ticket_desk.open_sal_shop(source_id)
			return true
		FoundationMain.CONTEXT_MODE_META_SAL_SHELF:
			app.meta_items.open_meta_sal_shelf(int(source_id))
			return true
		FoundationMain.CONTEXT_MODE_META_SAL_TALK:
			if sell_requested:
				app.open_meta_sell_counter()
				return true
			return app.conversations.talk_to_sal()
		FoundationMain.CONTEXT_MODE_TRAVEL:
			return app.open_world_map()
	app._show_message("Inspect this first.")
	app._refresh()
	return false


func on_environment_object_focused(object_id: String) -> void:
	if app.scene_overlays.rourke_call_captures_room_input():
		return
	if not app.pending_post_purchase_affinity_result.is_empty():
		app.pending_post_purchase_affinity_result = {}
		if app.current_screen == FoundationMain.SCREEN_RESULT:
			app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
	var rendered_object := app.environment_canvas.interactable_object_view(object_id) if app.environment_canvas != null else {}
	var focused := app.focus_interactable_object_from_view(rendered_object) if not rendered_object.is_empty() else app.room_catalog.focus_interactable_object(object_id)
	if not focused:
		return
	app.coach_guidance.sync_coach_environment_anchor_geometry()
	if object_id == "travel:leave" and app.coach_overlay != null and app.coach_overlay.active_anchor_kind() == "interactable_object" and app.coach_overlay.active_anchor_id() == object_id:
		app.call_deferred("_activate_tutorial_map_object", object_id, app.coach_overlay.active_lesson_id())


func on_environment_object_activated(object_id: String) -> void:
	if app.scene_overlays.rourke_call_captures_room_input():
		return
	if object_id.begins_with("room_action:"):
		var parts := object_id.split(":")
		if parts.size() == 3:
			activate_attached_room_action(parts[1].uri_decode(), parts[2].uri_decode())
		return
	activate_interactable_object(object_id, true)


func invite_to_pool_night(key: String) -> void:
	var state := FoundationMain.BarPoolNight.view(app.run_state)
	if state.get("key") != key or state.invited or state.phase != "open" or app.current_screen != FoundationMain.SCREEN_ENVIRONMENT:
		return
	var dialogue := app.library.dialogue("bar_pool_night_invite")
	var context := {"trigger": "pool_night", "type": "dialogue", "dialogue_id": "bar_pool_night_invite",
		"source": "pool_night", "environment_snapshot": RunState.environment_context_snapshot(app.run_state.current_environment)}
	if app.run_state.enqueue_dialogue("bar_pool_night_invite", FoundationMain.BarPoolNight.invite_event_id(key),
			app.talk_queue.normalized_talk_speaker(dialogue.speaker), dialogue.start, "pool_night", context):
		FoundationMain.BarPoolNight.mark_invited(app.run_state, key)
		app.talk_queue.refresh_talk_dock()
		if not app.dev_game_test_mode:
			app.autosaves.queue_environment_runtime_autosave()


func on_bar_pool_round_requested(key: String, phase: String) -> void:
	var invite_id := FoundationMain.BarPoolNight.invite_event_id(key) if phase == "open" else ""
	if app.current_screen != FoundationMain.SCREEN_ENVIRONMENT or app.input_policy.modal_contract_blocks_player_input(invite_id):
		return
	if FoundationMain.BarPoolNight.enter_round(app.run_state, key, phase):
		if not invite_id.is_empty() and app.run_state.dismiss_talk_event_without_effect(invite_id):
			app.talk_queue.refresh_talk_dock()
		app.environment_canvas.set_pool_night(FoundationMain.BarPoolNight.view(app.run_state))
		if not app.dev_game_test_mode:
			app.autosaves.queue_environment_runtime_autosave()


func on_bar_pool_bid_requested(key: String, action: String, quote: int) -> void:
	if app.current_screen != FoundationMain.SCREEN_ENVIRONMENT or app.input_policy.modal_contract_blocks_player_input():
		return
	if FoundationMain.BarPoolNight.Wager.negotiate(app.run_state, key, action, quote):
		app.environment_canvas.set_pool_night(FoundationMain.BarPoolNight.table_view(app.run_state))
		if action == "accept":
			app.call_deferred("_refresh")
		if not app.dev_game_test_mode:
			app.autosaves.queue_environment_runtime_autosave()


func on_bar_pool_match_boundary(key: String, phase: String) -> void:
	var table = app.environment_canvas.bar_interior.pool
	var recorded := FoundationMain.BarPoolNight.Wager.record_table(app.run_state, key, table) if phase == "cash_rack" else FoundationMain.BarPoolNight.record_table(app.run_state, key, phase, table)
	if not recorded:
		return
	if table.match_state.winner >= 0:
		var state := FoundationMain.BarPoolNight.table_view(app.run_state)
		app.environment_canvas.set_pool_night(state)
		if state.get("phase") == "champion":
			app._show_message("Pool Night champion! The Champ Trophy is yours.")
		app.call_deferred("_refresh")
	if not app.dev_game_test_mode:
		app.autosaves.queue_environment_runtime_autosave()


func on_bar_bottles_dropped(count: int) -> void:
	if app.run_state == null or app._is_meta_session() or app.run_state.is_terminal():
		return
	if app.run_state.current_environment.get("archetype_id") != "bar" or app.input_policy.modal_contract_blocks_player_input():
		return
	if app.run_state.record_bar_bottle_drops(count) <= 0:
		return
	if not app.dev_game_test_mode:
		app.autosaves.queue_environment_runtime_autosave()
	app.call_deferred("_refresh")
