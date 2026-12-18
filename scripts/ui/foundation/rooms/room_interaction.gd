extends RefCounted

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func hover_interactable_object(object_id: String) -> bool:
	if object_id.is_empty():
		app.hover_target_id = ""
		return true
	if app._interactable_object(object_id).is_empty():
		return false
	app.hover_target_id = object_id
	return true


func focus_interactable_object(object_id: String, refresh_stale_canvas: bool = true) -> bool:
	if object_id.is_empty():
		clear_interaction_focus(true)
		return true
	var object_data := app._interactable_object(object_id)
	var focus_object_id := object_id
	if object_data.is_empty():
		object_data = app.EnvironmentInteractionControllerScript.interactable_object_hosting_action(app, object_id)
		focus_object_id = str(object_data.get("object_id", ""))
	if object_data.is_empty():
		return false
	return focus_interactable_object_with_data(focus_object_id, object_data, refresh_stale_canvas)


func focus_interactable_object_with_data(object_id: String, object_data: Dictionary, refresh_stale_canvas: bool = true) -> bool:
	if object_data.is_empty() or str(object_data.get("object_id", "")) != object_id:
		return false
	if app.input_policy.rourke_call_captures_room_input():
		return false
	app.selected_object_id = object_id
	app.focus_target_id = object_id
	app.current_context_mode = str(object_data.get("object_type", FoundationMain.CONTEXT_MODE_ROOM))
	app.camera_focus_rect = app._rect_from_dict(object_data.get("focus_rect", {}))
	app.camera_focus_point = app._vector2_from_dict(object_data.get("focus_point", {}), Vector2(0.5, 0.5))
	if app.environment_canvas != null:
		if refresh_stale_canvas and app.room_catalog.environment_canvas_snapshot_is_stale():
			app.room_catalog.render_environment_canvas_snapshot()
		app.environment_canvas.set_selected_object(object_id)
		if app.run_state != null:
			app._refresh_world_header(object_data)
	if app.actions_list != null:
		app._schedule_action_panel_refresh(object_data)
	acknowledge_interactable_object_focus(object_id)
	return true


func acknowledge_interactable_object_focus(object_id: String) -> void:
	var coach_action_id := "focus:%s" % object_id
	app.coach_guidance.record_tutorial_action_if_authored(coach_action_id)
	if app.coach_overlay != null and app.coach_overlay.notify_action(coach_action_id):
		app.coach_guidance.consume_recorded_tutorial_action(coach_action_id)
	if app.coach_overlay != null and app.run_state != null and not app.run_state.is_tutorial_run():
		app.coach_guidance.defer_boundary_refresh()
	app.coach_guidance.sync_talk_dock_coach_avoid_rect()


func activate_interactable_object(object_id: String, from_room_input: bool = false) -> bool:
	if not app.room_catalog.room_action_authority_available():
		return false
	if object_id.begins_with("event_response:"):
		return app.events.activate_event_response_action(object_id)
	var presentation_only := object_id.begins_with("event:") or (from_room_input and object_id.begins_with("game:"))
	var caller_rollback := app.ui_recovery.coach_boundary_snapshot() if presentation_only else app.ui_recovery.capture()
	app.ui_recovery.protect_coach_attention(caller_rollback)
	var action_ok := _activate_interactable_object_with_lifecycle_snapshot(object_id, caller_rollback, from_room_input)
	if not action_ok or (app._player_map_travel_thread == null and not app._player_map_travel_staged):
		app.ui_recovery.commit_coach_attention(caller_rollback)
	return action_ok


func _activate_interactable_object_with_lifecycle_snapshot(object_id: String, caller_rollback: Dictionary, from_room_input: bool = false) -> bool:
	var visible_event_response := object_id.begins_with("event_response:") and app._event_choice_popup_is_visible()
	if not visible_event_response and app.input_policy.guard_player_input_route(false, object_id):
		return false
	if object_id == "travel:leave" and app._is_environment_test_session():
		focus_interactable_object(object_id)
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
		var direct_room_exit := app._local_parent_home_door_travel_choice(app._parent_home_parent_target_id())
		if not direct_room_exit.is_empty():
			if not bool(direct_room_exit.get("enabled", true)):
				app._show_message(str(direct_room_exit.get("disabled_reason", "That door is not available right now.")))
				app._refresh()
				app.ui_recovery.restore(caller_rollback)
				return false
			focus_interactable_object(object_id)
			var direct_exit_result := app.travel_arrival.travel_to_with_lifecycle_snapshot(str(direct_room_exit.get("id", "")), str(direct_room_exit.get("label", "Lobby")), direct_room_exit, true, caller_rollback)
			return bool(direct_exit_result.get("ok", false))
		var leave_object := app._interactable_object(object_id)
		if leave_object.is_empty():
			if not app._travel_choice_view_list().is_empty() and not app._run_failed_without_recovery():
				app.selected_object_id = object_id
				app.focus_target_id = object_id
				app.current_context_mode = FoundationMain.CONTEXT_MODE_TRAVEL
				var map_opened := app.city_travel.open_world_map()
				if not map_opened:
					app.ui_recovery.restore(caller_rollback)
				return map_opened
			app.ui_recovery.restore(caller_rollback)
			return false
		if not bool(leave_object.get("enabled", true)):
			var leave_disabled_reason := str(leave_object.get("disabled_reason", "Not available right now."))
			app._show_message(leave_disabled_reason)
			app._refresh()
			app.ui_recovery.restore(caller_rollback)
			return false
		focus_interactable_object(object_id)
		var map_opened := app.city_travel.open_world_map()
		if not map_opened:
			app.ui_recovery.restore(caller_rollback)
		return map_opened
	if object_id.begins_with("event_response:"):
		var event_action_ok := app.events.activate_event_response_action(object_id, caller_rollback)
		if not event_action_ok:
			app.ui_recovery.restore(caller_rollback)
		return event_action_ok
	if object_id.begins_with("cage_atm_action:"):
		return app.transactions.activate_cage_atm_action(object_id)
	if app.service_hook_resolution_locked and object_id.begins_with("service:"):
		return false
	if not focus_interactable_object(object_id):
		return false
	var object_data := app._interactable_object(object_id)
	if object_data.is_empty():
		return false
	if not bool(object_data.get("interactive", bool(object_data.get("enabled", true)))):
		var fixture_reason := str(object_data.get("disabled_reason", "Nothing to do here right now."))
		if fixture_reason.strip_edges().is_empty():
			fixture_reason = "Nothing to do here right now."
		app._show_message(fixture_reason)
		app._refresh()
		return false
	if not bool(object_data.get("enabled", true)):
		var disabled_reason := str(object_data.get("disabled_reason", "Not available right now."))
		if disabled_reason.strip_edges().is_empty():
			disabled_reason = "Not available right now."
		app._show_message(disabled_reason)
		app._refresh()
		return false
	var attached_pawn_lender_id := app.offers.attached_pawn_lender_id(object_data)
	if not attached_pawn_lender_id.is_empty():
		return app.transactions.open_pawn_counter_after_input_guard(attached_pawn_lender_id)
	if bool(object_data.get("delivery_handoff_direct", false)):
		var handoff_node_id := str(object_data.get("delivery_handoff_node_id", "")).strip_edges()
		if handoff_node_id.is_empty():
			return false
		return complete_delivery_handoff(handoff_node_id)
	var object_type := str(object_data.get("object_type", FoundationMain.CONTEXT_MODE_ROOM))
	var source_id := str(object_data.get("source_id", ""))
	match object_type:
		FoundationMain.CONTEXT_MODE_GAME:
			var state_key := app.room_catalog.game_state_key_from_object_id(object_id, source_id)
			return app.cabinet_entry.enter_game_after_input_guard(source_id.strip_edges(), state_key, object_id, from_room_input)
		FoundationMain.CONTEXT_MODE_EVENT:
			return app.events.activate_event_object(source_id)
		FoundationMain.CONTEXT_MODE_ITEM:
			if app.inventory_ui.select_item_offer_after_input_guard(source_id):
				return app.inventory_ui.apply_item_offer_after_input_guard(source_id)
			return false
		FoundationMain.CONTEXT_MODE_SHOPKEEPER:
			return app.talk_to_shopkeeper()
		FoundationMain.CONTEXT_MODE_GAME_HOOK:
			return app.transactions.use_game_environment_hook(str(object_data.get("parent_id", "")), source_id, str(object_data.get("confirm_action_id", "")))
		FoundationMain.CONTEXT_MODE_DIALOGUE:
			return app.conversations.start_dialogue(source_id, object_data, true)
		FoundationMain.CONTEXT_MODE_CASINO_FIXTURE:
			var fixture_ok := inspect_casino_fixture(object_data)
			if not fixture_ok and str(object_data.get("source_id", "")).strip_edges() == "cage":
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
				var direct_room_exit := app._local_parent_home_door_travel_choice(app._parent_home_parent_target_id())
				if not direct_room_exit.is_empty():
					if not bool(direct_room_exit.get("enabled", true)):
						app._show_message(str(direct_room_exit.get("disabled_reason", "That door is not available right now.")))
						app._refresh()
						app.ui_recovery.restore(caller_rollback)
						return false
					var direct_exit_result := app.travel_arrival.travel_to_with_lifecycle_snapshot(
						str(direct_room_exit.get("id", "")), str(direct_room_exit.get("label", "Lobby")),
						direct_room_exit, true, caller_rollback, from_room_input and app.is_inside_tree())
					return bool(direct_exit_result.get("ok", false))
				var map_opened := app.city_travel.open_world_map()
				if not map_opened:
					app.ui_recovery.restore(caller_rollback)
				return map_opened
			if app.city_travel.select_travel_option(source_id):
				return app.city_travel.confirm_selected_travel(not from_room_input, caller_rollback)
			app.ui_recovery.restore(caller_rollback)
			return false
		FoundationMain.CONTEXT_MODE_SERVICE:
			if app.transactions.select_service_hook(source_id):
				return app.confirm_selected_service_hook()
			return false
		FoundationMain.CONTEXT_MODE_LENDER:
			if app.transactions.lender_is_pawn_counter(source_id):
				return app.transactions.open_pawn_counter_after_input_guard(source_id)
			if str(object_data.get("confirm_action_id", "")) == "repay_lender_debt":
				return app.transactions.repay_lender_debt(source_id)
			if app.transactions.select_lender_hook(source_id):
				return app.transactions.confirm_selected_lender_hook()
			return false
		FoundationMain.CONTEXT_MODE_SCENARIO:
			return app.scenario_actions.activate_scenario_action(
				str(object_data.get("scenario_owner_namespace", "scenario")),
				str(object_data.get("scenario_stable_object_id", "")),
				str(object_data.get("scenario_command_id", object_data.get("confirm_action_id", ""))),
				str(object_data.get("scenario_idempotency_key", "")),
				str(object_data.get("action_origin_owner_namespace", "")),
				str(object_data.get("action_origin_stable_object_id", "")),
				str(object_data.get("action_origin_receipt_key", "")),
				str(object_data.get("action_origin_boundary_id", "")),
				str(object_data.get("action_origin_fingerprint", ""))
			)
		FoundationMain.CONTEXT_MODE_SCENARIO_SEQUENCE:
			var actions := FoundationMain.JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", []))
			if actions.is_empty() or typeof(actions[0]) != TYPE_DICTIONARY: return false
			return app.scenario_actions.activate_scenario_sequence_action(object_data, actions[0] as Dictionary)
		"scenario_scene_object", "scenario_actor", "character":
			var actions := FoundationMain.JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", []))
			if not actions.is_empty() and typeof(actions[0]) == TYPE_DICTIONARY:
				return app.scenario_actions.activate_scenario_sequence_action(object_data, actions[0] as Dictionary)
			app._show_message(str(object_data.get("short_description", "This room detail is here to be read.")))
			app._refresh()
			return true
	app._show_message("Inspect this first.")
	app._refresh()
	return false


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
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("message", "This is not the marked handoff.")))
		app._refresh()
		return false
	clear_interaction_focus()
	app._show_message(str(result.get("message", "The package changes hands.")))
	app.autosaves.save_run("Delivery saved.")
	app._refresh()
	return true


func activate_delivery_physical_action(verb: String) -> bool:
	if not app.room_catalog.room_action_authority_available():
		return false
	if app.run_state == null:
		return false
	var delivery := app.run_state.delivery_snapshot()
	var physical := FoundationMain.JsonCoerceScript._copy_dict(delivery.get("physical", {}))
	var receipt_key := "ui:%s:%s:%d" % [str(delivery.get("run_id", "delivery")), verb, int(physical.get("command_sequence", 0)) + 1]
	var result := app.run_state.delivery_apply_physical_action(verb, receipt_key)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("message", "That street action is no longer available.")))
		app._refresh()
		return false
	clear_interaction_focus()
	app._show_message(str(result.get("message", "The route changes here.")))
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
	clear_interaction_focus()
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
			var cage_choice := app.city_travel.route_choice(RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)
			if not cage_choice.is_empty() and app.city_travel.select_travel_option(RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID):
				var cage_travel := app.travel_arrival.travel_to_with_lifecycle_snapshot(
					str(cage_choice.get("id", RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)),
					str(cage_choice.get("label", RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)),
					cage_choice,
					true,
					caller_rollback
				)
				var travel_ok := bool(cage_travel.get("ok", false))
				return travel_ok
			app.ui_recovery.restore(caller_rollback)
		return app.conversations.start_linda_cage_services(object_data)
	if fixture_id == "cage_counter":
		return app.conversations.start_linda_cage_services(object_data)
	if fixture_id == "cage_atm":
		var atm: Dictionary = app.CageAtmViewModelScript.build(app.run_state)
		app._show_message(str(atm.get("summary", "The ATM shows the house marker account.")))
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


func activate_meta_interactable_object(object_id: String) -> bool:
	if app.conversations.sal_starter_offer_is_pending() and (app.run_state == null \
			or not app.run_state.neutral_talk_dismissed_at_current_boundary("dialogue:sal_starter_offer")):
		app.conversations.resume_sal_starter_offer()
		return true
	var sell_requested := object_id == "meta_sal:sell"
	if sell_requested:
		object_id = "meta_sal:talk"
	if object_id == "travel:leave":
		focus_interactable_object(object_id)
		return app.city_travel.open_world_map()
	if not focus_interactable_object(object_id):
		return false
	var object_data := app._interactable_object(object_id)
	if object_data.is_empty():
		return false
	if not bool(object_data.get("interactive", bool(object_data.get("enabled", true)))):
		app._show_message(str(object_data.get("disabled_reason", "Nothing to do here right now.")))
		app._refresh()
		return false
	if not bool(object_data.get("enabled", true)):
		app._show_message(str(object_data.get("disabled_reason", "Not available right now.")))
		app._refresh()
		return false
	var object_type := str(object_data.get("object_type", ""))
	var source_id := str(object_data.get("source_id", ""))
	match object_type:
		FoundationMain.CONTEXT_MODE_HOME_CONSOLE:
			return app.open_practice_console()
		FoundationMain.CONTEXT_MODE_HOME_CONTAINER:
			app.open_meta_container(source_id)
			return true
		FoundationMain.CONTEXT_MODE_META_BAG:
			app.open_meta_bag(int(source_id))
			return true
		FoundationMain.CONTEXT_MODE_META_UPGRADE:
			app.meta_items.buy_meta_home_upgrade()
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
			return app.city_travel.open_world_map()
	app._show_message("Inspect this first.")
	app._refresh()
	return false


func clear_interaction_focus(animate_camera_return: bool = false, refresh_presentation: bool = true) -> void:
	app.hover_target_id = ""
	app.focus_target_id = ""
	app.selected_object_id = ""
	app.camera_focus_rect = Rect2()
	app.camera_focus_point = Vector2(0.5, 0.5)
	app.current_context_mode = FoundationMain.CONTEXT_MODE_ROOM
	if refresh_presentation and app.environment_canvas != null:
		if app.room_catalog.environment_canvas_snapshot_is_stale():
			app.room_catalog.render_environment_canvas_snapshot()
		app.environment_canvas.set_selected_object("", not animate_camera_return)
		if app.run_state != null:
			app._refresh_world_header()
	if refresh_presentation and app.actions_list != null:
		app._schedule_action_panel_refresh()
	if refresh_presentation:
		app.coach_guidance.sync_talk_dock_coach_avoid_rect()


func on_environment_object_focused(object_id: String) -> void:
	if app.input_policy.rourke_call_captures_room_input():
		return
	if not app.pending_post_purchase_affinity_result.is_empty():
		app.pending_post_purchase_affinity_result = {}
		if app.current_screen == FoundationMain.SCREEN_RESULT:
			app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
	var rendered_object := app.environment_canvas.interactable_object_view(object_id) if app.environment_canvas != null else {}
	var focused := app.focus_interactable_object_from_view(rendered_object) if not rendered_object.is_empty() else focus_interactable_object(object_id)
	if not focused:
		return
	app.coach_guidance.sync_coach_environment_anchor_geometry()
	if object_id == "travel:leave" and app.coach_overlay != null and app.coach_overlay.active_anchor_kind() == "interactable_object" and app.coach_overlay.active_anchor_id() == object_id:
		app.call_deferred("_activate_tutorial_map_object", object_id, app.coach_overlay.active_lesson_id())


func on_environment_object_activated(object_id: String) -> void:
	if app.input_policy.rourke_call_captures_room_input():
		return
	if object_id.begins_with("room_action:"):
		var parts := object_id.split(":")
		if parts.size() == 3:
			app.offers.activate_attached_room_action(parts[1].uri_decode(), parts[2].uri_decode())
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
