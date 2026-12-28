extends RefCounted

const Counter := preload("res://scripts/ui/home/counter.gd")

const CrystalBallRevealScript := preload("res://scripts/ui/hud/crystal_ball_reveal.gd")
const ItemEffectScript := preload("res://scripts/core/item_effect.gd")

var app: FoundationMain
var _inventory_inspection_room_stamp := PackedInt64Array()
var home_ledger: CareerStatsScreen
var run_journal_header: Control
var run_journal_close_button: Button
var run_journal_summary_label: Label
var _crystal_ball_presented_tip := false


func _init(scene: FoundationMain) -> void:
	app = scene


func build_crystal_ball_reveal() -> void:
	app.crystal_ball_reveal = CrystalBallRevealScript.new()
	app.add_child(app.crystal_ball_reveal)
	app.crystal_ball_reveal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.crystal_ball_reveal.configure(FoundationMain.CrystalBallServiceScript.data("config").get("reveal", {}))
	app.crystal_ball_reveal.closed.connect(on_crystal_ball_closed)
	app.popup_choices.choices_changed.connect(request_crystal_ball_refresh)
	app.crystal_ball_reveal.ask_again_requested.connect(on_crystal_ball_ask_again)
	app.get_window().size_changed.connect(app._render_crystal_ball_chip)
	app.structured_hud.crystal_ball_chip.pressed.connect(app._on_portrait_hud_button_pressed.bind(app._open_crystal_ball))


func select_item_offer_after_input_guard(item_id: String) -> bool:
	var offer := app._item_offer(item_id)
	if offer.is_empty():
		app._show_message("Item offer is not available.")
		return false
	app.selected_item_offer_id = item_id
	app.selected_item_offer_label = str(offer.get("display_name", item_id))
	app.selected_item_offer_price = int(offer.get("price", 0))
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_ITEMS
	app._set_current_screen(FoundationMain.SCREEN_ITEMS)
	app.room_catalog.focus_interactable_object(str(offer.get("object_id", "item:%s" % app.selected_item_offer_id)))
	app._show_message("Selected item: %s." % app.selected_item_offer_label)
	app._refresh_after_environment_selection()
	return true


func apply_item_offer_after_input_guard(item_id: String) -> bool:
	var resolved := app._refresh_run_action_service().buy_item_offer(item_id)
	if not bool(resolved.get("ok", false)):
		app._show_message(str(resolved.get("message", "Item offer is not available.")))
		return false
	var result: Dictionary = resolved.get("result", {})
	_present_item_purchase_result(result)
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	if app._apply_post_action_environment_interrupt("item_purchase"):
		app._refresh()
		return true
	app._refresh()
	return true


func _present_item_purchase_result(result: Dictionary) -> void:
	app.last_item_result = result.duplicate(true)
	app.game_audio.play_result_drink_audio_cue(result)
	app.last_game_result = {}
	app.last_hook_result = {}
	app.transactions.clear_selected_item_offer()
	app.room_catalog.clear_interaction_focus(false, false)
	app.pending_post_purchase_affinity_result = result.duplicate(false)
	app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app._show_message(str(result.get("message", "")))


func focus_post_purchase_affinity(result: Dictionary) -> void:
	var game_id := str(result.get("highlight_game_id", "")).strip_edges()
	if game_id.is_empty():
		return
	var object_id := "game:%s" % game_id
	if app.room_catalog.focus_interactable_object(object_id):
		return
	var fixture_prefix := "%s:" % object_id
	for object_value in app._interactable_object_view_list():
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object: Dictionary = object_value
		var candidate_id := str(object.get("object_id", ""))
		if candidate_id == object_id or candidate_id.begins_with(fixture_prefix):
			app.room_catalog.focus_interactable_object(candidate_id)
			return


func confirm_home_tenure_action() -> bool:
	if app.scene_overlays.guard_player_input_route():
		return false
	if app.run_state == null:
		app._show_message("No active home.")
		return false
	var result := app.run_state.pay_home_tenure()
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("message", "Home payment is not available.")))
		app._refresh()
		return false
	app.last_item_result = {
		"ok": true,
		"type": "home_tenure",
		"message": str(result.get("message", "")),
		"bankroll_delta": int(result.get("bankroll_delta", 0)),
	}
	app._show_message(str(result.get("message", "Home payment complete.")))
	app.autosaves.save_run("Autosaved.")
	app._refresh()
	return true


func confirm_home_sleep_action() -> bool:
	if app.scene_overlays.guard_player_input_route():
		return false
	if app.run_state == null:
		app._show_message("No active home.")
		return false
	var result := app.run_state.sleep_at_home()
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("message", "Sleep is not available.")))
		app._refresh()
		return false
	app.last_item_result = result.duplicate(true)
	app.last_game_result = {}
	app.last_hook_result = {}
	app._show_message(str(result.get("message", "You wake up rested.")))
	app.autosaves.save_run("Autosaved.")
	if app._apply_post_action_environment_interrupt("home_sleep"):
		app._refresh()
		return true
	app._refresh()
	return true


func show_place_container_popup() -> bool:
	if app.run_state == null:
		return false
	var options := held_container_item_options()
	if options.is_empty():
		app._show_message("Carry a container before placing home storage.")
		app._refresh()
		return false
	app.popup_choices.hide_event_choice_popup()
	hide_run_journal_popup()
	open_run_inventory_popup("place_container")
	return true


func place_home_container_from_popup(item_id: String) -> void:
	var option := FoundationMain.RunActionServiceScript.container_item_option(app.library, item_id)
	var result: Dictionary = app.run_state.place_home_container(item_id, str(option.get("display_name", item_id.replace("_", " ").capitalize())), int(option.get("capacity", 0))) if app.run_state != null else {"ok": false, "message": "No active home."}
	app._show_message(str(result.get("message", "Container placement failed.")))
	app.autosaves.save_run("Autosaved.")
	if bool(result.get("ok", false)):
		open_run_inventory_popup("home_container", str(result.get("container_id", "")))
		return
	if app._run_inventory_popup_is_visible():
		open_run_inventory_popup("place_container")
	app._refresh()


func show_home_container_popup(container_id: String) -> bool:
	if app.run_state == null:
		return false
	var container := FoundationMain.RunActionServiceScript.home_container_by_id(app.run_state, container_id)
	if container.is_empty():
		app._show_message("Container is no longer available.")
		app._refresh()
		return false
	app.popup_choices.hide_event_choice_popup()
	hide_run_journal_popup()
	open_run_inventory_popup("home_container", container_id)
	return true


func store_home_container_item_from_popup(container_id: String, item_id: String) -> void:
	var result: Dictionary = app.run_state.transfer_item_to_home_container(container_id, item_id) if app.run_state != null else {"ok": false, "message": "No active home."}
	app._show_message(str(result.get("message", "Transfer failed.")))
	app.autosaves.save_run("Autosaved.")
	if app._run_inventory_popup_is_visible():
		open_run_inventory_popup("home_container", container_id)
		return
	app._refresh()


func take_home_container_item_from_popup(container_id: String, item_id: String) -> void:
	var result: Dictionary = app.run_state.transfer_item_from_home_container(container_id, item_id) if app.run_state != null else {"ok": false, "message": "No active home."}
	app._show_message(str(result.get("message", "Transfer failed.")))
	app.autosaves.save_run("Autosaved.")
	if app._run_inventory_popup_is_visible():
		open_run_inventory_popup("home_container", container_id)
		return
	app._refresh()


func transfer_home_container_item_from_popup(from_container_id: String, to_container_id: String, item_id: String) -> void:
	var result: Dictionary = app.run_state.transfer_item_between_home_containers(from_container_id, to_container_id, item_id) if app.run_state != null else {"ok": false, "message": "No active home."}
	app._show_message(str(result.get("message", "Transfer failed.")))
	app.autosaves.save_run("Autosaved.")
	if app._run_inventory_popup_is_visible():
		open_run_inventory_popup("home_container", str(result.get("to_container_id", to_container_id)) if bool(result.get("ok", false)) else from_container_id)
		return
	app._refresh()


func open_run_inventory() -> void:
	if app.run_state == null:
		app._show_message("No active run to inspect.")
		return
	if app.scene_overlays.guard_player_input_route(false, "inventory"):
		return
	# Keep the current roll or draw playable when the bag closes.
	if app.current_game != null and app.current_game.get_id() in ["bar_dice", "video_poker"] and app.wager_gate.current_wager_activity_incomplete():
		app.surface_clock.checkpoint_current_game_surface_ui_state()
	else:
		app.surface_clock.reset_game_surface_runtime_state()
	hide_run_journal_popup()
	open_run_inventory_popup("inspect")
	app.talk_queue.refresh_talk_dock()
	_inventory_inspection_room_stamp = read_only_room_stamp(FoundationMain.SCREEN_ENVIRONMENT)


func close_run_inventory() -> void:
	if not app._is_meta_session() and app.meta_items.meta_item_interaction_mode == "meta_container":
		app.close_meta_item_interaction()
	var previous_room := _inventory_inspection_room_stamp
	var reuse_room := not previous_room.is_empty() and previous_room == read_only_room_stamp(FoundationMain.SCREEN_ENVIRONMENT) \
		and app.run_inventory_popup_mode == "inspect" and app._run_inventory_popup_is_visible()
	hide_run_inventory_popup()
	if reuse_room and settle_read_only_room_return(previous_room):
		app.talk_queue.refresh_talk_dock()
		app._finish_run_refresh_controls()
		return
	app._refresh()


func read_only_room_stamp(expected_screen: String) -> PackedInt64Array:
	if app.run_state == null or app.current_screen != expected_screen or app.current_game != null or app.environment_canvas == null \
			or app.run_state.is_terminal() or app.run_state.is_tutorial_run() or app._is_meta_session() \
			or app._room_catalog_publication.is_empty() or app._room_catalog_owner != app.room_catalog.current_room_catalog_owner() \
			or not app._event_response_transaction.is_empty() or not app._rourke_resolution.is_empty() \
			or app.environment_canvas.developer_placement_mode or app.environment_canvas.developer_slot_placement_mode:
		return PackedInt64Array()
	return PackedInt64Array([
		app.run_state.get_instance_id(), app.run_state.room_presentation_revision(), app.run_state.inventory_presentation_revision(),
		app.run_state.money_revision(), app.run_state.game_clock_minutes, app.run_state.suspicion_level(),
	])


func settle_read_only_room_return(previous_room: PackedInt64Array) -> bool:
	return app._refresh_run_boundary() and previous_room == read_only_room_stamp(FoundationMain.SCREEN_ENVIRONMENT) \
		and not app.room_catalog.environment_canvas_snapshot_is_stale()


func open_run_journal() -> void:
	if app._web_manual_save_pending:
		return
	if app.run_state == null:
		app._show_message("No active run to review.")
		return
	if app.scene_overlays.guard_run_panel(true):
		return
	hide_run_inventory_popup()
	_open_run_journal_popup()
	app.coach_guidance.sync_coach_focus_visibility()


func use_active_item_slot() -> bool:
	if app.run_state == null:
		app._show_message("No active run.")
		return false
	if app.scene_overlays.guard_player_input_route():
		return false
	var item := app._refresh_run_action_service().active_item_detail()
	if item.is_empty():
		app._show_message("No active item equipped. Open inventory to choose one.")
		open_run_inventory_popup("inspect")
		return false
	_show_active_item_confirmation_popup(item)
	return true


func select_active_inventory_item(item_id: String) -> bool:
	var resolved := app._refresh_run_action_service().set_active_item(item_id)
	if not bool(resolved.get("ok", false)):
		app._show_message(str(resolved.get("message", "That item cannot be equipped.")))
		app._refresh()
		return false
	app._show_message(str(resolved.get("message", "Active item equipped.")))
	app.autosaves.save_run("Autosaved.")
	refresh_active_item_slot()
	if app._run_inventory_popup_is_visible():
		render_run_inventory_popup_contents()
	return true


func confirm_pending_active_item_use() -> void:
	if app.pending_active_item_id.is_empty():
		app.popup_choices.hide_event_choice_popup()
		return
	var item_id := app.pending_active_item_id
	app.pending_active_item_id = ""
	app.popup_choices.hide_event_choice_popup()
	_use_active_item(item_id)


func _use_active_item(item_id: String) -> bool:
	if app.run_state == null:
		app._show_message("No active run.")
		return false
	var detail := app._refresh_run_action_service().inventory_item_detail(item_id)
	if detail.is_empty() or not bool(detail.get("active_item", false)):
		app._show_message("That active item is no longer available.")
		app._refresh()
		return false
	var active_target := str(detail.get("active_target", ""))
	if active_target == "global" or active_target == "run":
		return use_global_active_item(item_id, detail)
	if app.current_game == null:
		app._show_environment_action_acknowledgement("That active item needs a game surface.")
		app.report_view.refresh_environment_result_feedback()
		return false
	if app.table_commands._refuse_cheat(item_id, 0):
		return false
	var boundary_rollback_run := app.run_state.capture_runtime_rollback()
	var command: Dictionary = app.current_game.active_item_command(item_id, app.run_state, app.run_state.current_environment, app.run_state.create_rng("active_item:%s" % item_id))
	if not bool(command.get("handled", false)):
		app._show_message("%s has no use here." % str(detail.get("display_name", item_id)))
		app._refresh()
		return false
	var result: Dictionary = command.get("result", {})
	if not result.is_empty():
		if bool(result.get("ok", false)):
			if not app._advance_environment_turns_checked(1):
				app.run_state.restore_runtime_rollback(boundary_rollback_run)
				app.room_runtime.refresh_runtime_environment_views()
				return false
		GameModule.apply_result(app.run_state, result, app.run_state.create_rng("active_item_apply:%s" % item_id))
		app.game_audio.play_result_drink_audio_cue(result)
		app.last_item_result = result.duplicate(true)
		app.last_game_result = {}
		app.last_hook_result = {}
	if bool(command.get("environment_changed", false)) or not result.is_empty():
		app.room_runtime.advance_alcohol_absorption()
		app.autosaves.save_run("Autosaved.")
	var message := str(command.get("message", result.get("message", "Active item used.")))
	if not message.is_empty():
		app._show_message(message)
	app._set_current_screen(FoundationMain.SCREEN_GAME)
	app._apply_post_action_environment_interrupt("active_item")
	app._refresh()
	return true


func use_global_active_item(item_id: String, detail: Dictionary) -> bool:
	var definition := app.library.item(item_id) if app.library != null else {}
	if definition.is_empty():
		app._show_message("Item definition is missing.")
		app._refresh()
		return false
	if not app._advance_environment_turns_checked(1): return false
	var item_effect := ItemEffectScript.new()
	item_effect.setup(definition)
	var result := item_effect.apply({
		"domain": str(definition.get("domain", "global")),
		"domains": [str(definition.get("domain", "global")), "global"],
		"environment_id": str(app.run_state.current_environment.get("id", "")),
		"action_id": "use_active_item",
		"action_kind": "item",
	}, app.run_state)
	app.game_audio.play_result_drink_audio_cue(result)
	app.last_item_result = result.duplicate(true)
	app.last_game_result = {}
	app.last_hook_result = {}
	_select_first_active_item_from_result(result)
	var display_name := str(detail.get("display_name", item_id))
	var message := str(result.get("message", ""))
	if message.is_empty():
		var messages := FoundationMain.JsonCoerceScript._copy_array(result.get("messages", result.get("deltas", {}).get("messages", [])))
		message = str(messages[0]) if not messages.is_empty() else "%s used." % display_name
	if bool(item_effect.effect_data().get("crystal_hint", false)):
		request_crystal_ball_refresh()
		if app.crystal_ball_service != null:
			message = str(app.crystal_ball_service.refresh_now().get("cookie", message))
	app._show_message(message)
	app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app.room_runtime.advance_alcohol_absorption()
	app.run_ending.queue_tutorial_coffee_use_acknowledgement(item_id)
	app.autosaves.save_run("Autosaved.")
	app._apply_post_action_environment_interrupt("active_item")
	app._refresh()
	return true


func _select_first_active_item_from_result(result: Dictionary) -> void:
	if app.run_state == null or app.run_action_service == null:
		return
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	for item_id in FoundationMain.JsonCoerceScript._raw_string_array(deltas.get("inventory_add", [])):
		var detail := app.run_action_service.inventory_item_detail(item_id)
		if not detail.is_empty() and bool(detail.get("active_item", false)):
			app.run_state.set_active_item(item_id)
			return


func _show_active_item_confirmation_popup(item: Dictionary) -> void:
	if app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		_use_active_item(str(item.get("id", "")))
		return
	var item_id := str(item.get("id", ""))
	app.pending_active_item_id = item_id
	app.wager_gate.clear_pending_wager_confirmation()
	var display_name := str(item.get("display_name", item_id))
	var target := str(item.get("active_target", ""))
	var description := str(item.get("description", ""))
	var summary := description
	if not target.is_empty():
		summary = "%s Target: %s." % [summary, target.replace("_", " ").capitalize()] if not summary.is_empty() else "Target: %s." % target.replace("_", " ").capitalize()
	app.popup_choices.begin("Use %s" % display_name, summary, {
		"visible": true,
		"blocking": true,
		"popup_type": "active_item_confirmation",
		"interaction_kind": "blocking_decision",
		"dismissible": false,
		"item_id": item_id,
		"item_label": display_name,
		"summary": summary,
	})
	app.popup_choices.add_card("Use Item", "Activate %s now." % display_name, Callable(app, "confirm_pending_active_item_use"), true)
	app.popup_choices.add_card("Cancel", "Keep the item ready.", Callable(app, "cancel_pending_active_item_use"), false)
	app.popup_choices.present_event_choice_popup()


func open_shopkeeper_sale_page() -> bool:
	if not app._shopkeeper_available():
		app._show_message("You need a merchant to sell items.")
		app._refresh()
		return false
	open_run_inventory_popup("merchant_sale")
	return true


func sell_inventory_item(item_id: String) -> bool:
	if app.run_state == null or app.library == null:
		return false
	var resolved := app._refresh_run_action_service().sell_inventory_item(item_id)
	if not bool(resolved.get("ok", false)):
		app._show_message(str(resolved.get("message", "You need a merchant to sell items.")))
		app._refresh()
		return false
	return _present_merchant_item_result(resolved.get("result", {}))


func repair_inventory_item(item_id: String) -> bool:
	if app.run_state == null or app.library == null:
		return false
	var resolved := app._refresh_run_action_service().repair_inventory_item(item_id)
	if not bool(resolved.get("ok", false)):
		app._show_message(str(resolved.get("message", "That item cannot be repaired.")))
		app._refresh()
		return false
	return _present_merchant_item_result(resolved.get("result", {}))


func _present_merchant_item_result(result: Dictionary) -> bool:
	app.last_item_result = result.duplicate(true)
	app.last_game_result = {}
	app.last_hook_result = {}
	app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app._show_message(str(result.get("message", "")))
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	app._refresh()
	if app._run_inventory_popup_is_visible():
		open_run_inventory_popup("merchant_sale")
	return true


func request_crystal_ball_refresh() -> void:
	if app.crystal_ball_reveal == null:
		return
	if not app._crystal_ball_session_active(app.run_state):
		app.crystal_ball_service = null
		_crystal_ball_presented_tip = false
		app._par_reading.clear()
		render_crystal_ball_chip()
		return
	if app.crystal_ball_service == null or not app.crystal_ball_service.owns(app.run_state):
		app.crystal_ball_service = FoundationMain.CrystalBallServiceScript.new(app, app.run_state)
		app.crystal_ball_service.tip_changed.connect(_on_crystal_ball_tip_changed)
		_crystal_ball_presented_tip = false
	render_crystal_ball_chip()
	app.crystal_ball_service.request_refresh()


func crystal_ball_surface_stamp() -> Array:
	var phase := str(app.game_surface_canvas.view_data.get("phase", "")) if app.current_screen == FoundationMain.SCREEN_GAME and is_instance_valid(app.game_surface_canvas) else ""
	var talk_id := str(app.talk_dock.entry.get("event_id", "")) if app.talk_dock != null and app.talk_dock.conversation_active else ""
	var reading := talk_id == FoundationMain.PAR_READING_EVENT_ID or str(app.pending_event_choice_popup_snapshot.get("offer_id", "")) == "par_reading"
	# Advice memory is part of the run snapshot used to validate a pending action.
	var hold_advice := reading or not app._rourke_resolution.is_empty() or not app._event_response_transaction.is_empty() \
		or (app.current_screen == FoundationMain.SCREEN_GAME and app.wager_gate.current_wager_activity_incomplete())
	var talk_state := [] if talk_id.is_empty() else [
		talk_id, str(app.talk_dock.entry.get("current_node", "")), app.talk_dock.visible, app.talk_dock.expanded, app.talk_dock.typewriter_active,
	]
	var coach_state: Dictionary = app.coach_overlay.current_solver_snapshot() if app.coach_overlay != null else {}
	return [app.current_screen, hold_advice, phase, app.input_policy.world_map_overlay_is_visible(), app._run_inventory_popup_is_visible(),
		str(app.pending_event_choice_popup_snapshot.get("event_id", app.pending_event_choice_popup_snapshot.get("offer_id", app.pending_event_choice_popup_snapshot.get("popup_type", "")))),
		talk_state, app.travel_choice_cache_key, coach_state, app.selected_world_map_node_id]


func crystal_ball_step() -> String:
	if app.crystal_ball_service == null or not app.crystal_ball_service.owns(app.run_state):
		return ""
	return str(app.crystal_ball_service.current().get("step_hud", ""))


func _crystal_ball_can_gaze() -> bool:
	return app._crystal_ball_session_active(app.run_state) and app.run_state.carries_item("crystal_ball") \
		and app.current_screen in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT, FoundationMain.SCREEN_GAME] \
		and not app.input_policy.modal_contract_blocks_player_input()


func render_crystal_ball_chip() -> void:
	if app.structured_hud == null or app.structured_hud.crystal_ball_chip == null:
		return
	var chip = app.structured_hud.crystal_ball_chip
	var carried := app._crystal_ball_session_active(app.run_state) and app.run_state.carries_item("crystal_ball")
	chip.visible = carried
	if not carried:
		_crystal_ball_presented_tip = false
	chip.disabled = not carried or not _crystal_ball_can_gaze()
	chip.set_reduce_motion(app._reduce_motion_enabled())
	var hud_config: Dictionary = FoundationMain.CrystalBallServiceScript.data("config").get("hud", {})
	var visible_width := minf(app.size.x, FoundationMain.MobileViewportPolicyScript.presentation_size(app.get_window(), app.size).x)
	chip.set_icon_only(visible_width < float(hud_config.get("icon_only_below_width", 520)))
	if app.crystal_ball_reveal.is_open() and (not carried or app.travel_presentation_active or app.travel_transition_active or app._event_choice_popup_is_visible()):
		app.crystal_ball_reveal.close()


func _on_crystal_ball_tip_changed(lines: Dictionary) -> void:
	var hud_config: Dictionary = FoundationMain.CrystalBallServiceScript.data("config").get("hud", {})
	var carried := bool(lines.carried)
	var cue: bool = carried and _crystal_ball_presented_tip \
		and app.structured_hud.crystal_ball_chip.current_snapshot().get("tip", "") != lines.step_hud
	app.structured_hud.crystal_ball_chip.set_tip(str(lines.step_hud), cue and bool(hud_config.get("pulse_on_change", true)))
	if cue:
		app.game_audio.play_environment_cue("crystal_ball_tip", -20.0)
		if not app.run_state.is_tutorial_run():
			var change: Dictionary = lines.route_change
			if not change.is_empty():
				var reason: String = change.reason if not change.reason.is_empty() else lines.playstyle
				app._show_message("Crystal Ball · New road: %s. %s" % [change.title, reason])
			elif not lines.just_done.is_empty():
				app._show_message("Crystal Ball · Done: %s. Next: %s" % [lines.just_done.back(), lines.step_hud])
	_crystal_ball_presented_tip = carried
	if app.objective_label != null and bool(lines.carried) and not str(lines.step_hud).is_empty():
		# The rest of the objective summary already belongs to this HUD refresh.
		var next_field := app.objective_label.text.rfind(" | Next: ")
		if next_field >= 0:
			app.objective_label.text = app.objective_label.text.left(next_field) + " | Next: " + str(lines.step_hud)
		else:
			app.objective_label.text = "Next: " + str(lines.step_hud)
	if app.crystal_ball_reveal.is_open():
		app.crystal_ball_reveal.update_model(_crystal_ball_reveal_model(lines))


func _crystal_ball_reveal_model(lines: Dictionary) -> Dictionary:
	var model := {
		"ball_text": lines.get("ball", ""), "rows": lines.get("rows", []),
		"completion_path": lines.get("completion_path", ""), "playstyle": lines.get("playstyle", ""),
	}
	var path_title := str(lines.get("path_title", ""))
	if not path_title.is_empty():
		model["title"] = path_title
	if app.user_settings != null and app.user_settings.crystal_ball_debug:
		model["debug"] = "Goal: %s %s\nDecision: %s %s\nMemory: %s" % [
			lines.get("goal", ""), lines.get("scores", {}), lines.get("intent", ""),
			lines.get("command", ""), app.run_state.crystal_ball_memory.keys()]
	return model


func _gaze_at_inventory_ball(item_id: String) -> void:
	if item_id == "crystal_ball":
		close_run_inventory()
		open_crystal_ball()


func open_crystal_ball() -> void:
	if not _crystal_ball_can_gaze() or app.scene_overlays.guard_player_input_route(true, "crystal_ball", false):
		return
	if app.coach_overlay != null and app.coach_overlay.visible and not app.coach_overlay.active_lesson_id().is_empty() \
			and app.coach_overlay.active_lesson_id() != "tutorial_crystal_ball_intro" and app.run_state.is_tutorial_run():
		return
	request_crystal_ball_refresh()
	if app.coach_overlay != null:
		app.coach_overlay.notify_action("crystal_ball")
	var lines: Dictionary = app.crystal_ball_service.refresh_now()
	if not lines.is_empty():
		if app.coach_overlay != null:
			app.coach_overlay.set_presentation_suspended(true)
		app.crystal_ball_reveal.open(_crystal_ball_reveal_model(lines), app._reduce_motion_enabled())


func on_crystal_ball_closed() -> void:
	if app.coach_overlay != null:
		app.coach_overlay.set_presentation_suspended(false)
	if app.environment_canvas != null and app.environment_canvas.is_visible_in_tree():
		app.environment_canvas.grab_focus()
	app.coach_guidance.refresh_at_boundary()


func on_crystal_ball_ask_again() -> void:
	if app.crystal_ball_service == null or not app.crystal_ball_service.cycle_completion_path():
		app.crystal_ball_reveal.replay()


func build_run_inventory_overlay() -> void:
	app.run_inventory_screen = app.RunInventoryScreenScript.new()
	app.run_inventory_screen.configure(Callable(app, "_run_item_texture_for_asset_path"), app.modal_focus_scope)
	app.run_inventory_screen.scratch_requested.connect(func(merchant: bool):
		if app.ticket_desk != null: app.ticket_desk.open_inventory(merchant))
	app.run_inventory_screen.swap_container_requested.connect(swap_container)
	app.run_inventory_screen.close_requested.connect(Callable(app, "close_run_inventory"))
	app.run_inventory_screen.gaze_requested.connect(_gaze_at_inventory_ball)
	app.run_inventory_screen.item_selected.connect(Callable(app, "_on_run_inventory_screen_item_selected"))
	app.run_inventory_screen.set_active_requested.connect(Callable(app, "select_active_inventory_item"))
	app.run_inventory_screen.sell_requested.connect(Callable(app, "sell_inventory_item"))
	app.run_inventory_screen.repair_requested.connect(Callable(app, "repair_inventory_item"))
	app.run_inventory_screen.pawn_requested.connect(app.transactions.pawn_counter_pawn_item)
	app.run_inventory_screen.redeem_pawn_requested.connect(app.transactions.pawn_counter_redeem_ticket)
	app.run_inventory_screen.place_container_requested.connect(place_home_container_from_popup)
	app.run_inventory_screen.store_item_requested.connect(store_home_container_item_from_popup)
	app.run_inventory_screen.take_item_requested.connect(take_home_container_item_from_popup)
	app.run_inventory_screen.transfer_item_requested.connect(transfer_home_container_item_from_popup)
	app.add_child(app.run_inventory_screen)
	app.run_inventory_overlay = app.run_inventory_screen


func build_run_journal_overlay() -> void:
	app.run_journal_overlay = Control.new()
	app.run_journal_overlay.visible = false
	app.run_journal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.run_journal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	app.add_child(app.run_journal_overlay)

	var shade := Panel.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color("#03030a", 0.78), VisualStyle.CYAN_2, 1))
	app.run_journal_overlay.add_child(shade)

	var journal := Counter.new()
	app.run_journal_panel = journal
	app.run_journal_panel.custom_minimum_size = Vector2.ZERO
	app.run_journal_panel.clip_contents = true
	app.run_journal_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	app.run_journal_overlay.add_child(app.run_journal_panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.run_journal_panel.add_child(stack)

	run_journal_close_button = Counter.tab("Close", app.close_run_journal, 1)
	run_journal_close_button.custom_minimum_size.x = 100
	run_journal_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	run_journal_close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	run_journal_header = journal.heading(Counter.label("Run journal", 23, Counter.INK, true), null, run_journal_close_button)
	stack.add_child(run_journal_header)

	app.run_journal_scroll = ScrollContainer.new()
	app.run_journal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	app.run_journal_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	app.run_journal_scroll.follow_focus = true
	app.run_journal_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.run_journal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(app.run_journal_scroll)

	var scroll_stack := VBoxContainer.new()
	scroll_stack.add_theme_constant_override("separation", 8)
	scroll_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.run_journal_scroll.add_child(scroll_stack)

	run_journal_summary_label = app._label("", 12)
	app._set_control_font_color(run_journal_summary_label, Counter.CREAM)
	run_journal_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll_stack.add_child(run_journal_summary_label)

	app.run_journal_list = VBoxContainer.new()
	app.run_journal_list.add_theme_constant_override("separation", 8)
	app.run_journal_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_stack.add_child(app.run_journal_list)


func open_run_inventory_popup(mode: String = "inspect", container_id: String = "") -> void:
	if mode in ["home_container", "place_container"] and app.run_state != null and app.run_state.home_state.get("owned", false):
		app.meta_items.open_meta_item_interaction("meta_container")
		return
	_inventory_inspection_room_stamp = PackedInt64Array()
	if app.run_inventory_screen == null:
		if not app.run_ui_built or not app.script_loader.ensure_scripts(["RunInventoryScreenScript"]):
			return
		build_run_inventory_overlay()
		app.move_child(app.run_inventory_screen, app.run_journal_overlay.get_index())
		app.run_inventory_screen.set_reduced_motion(app._reduce_motion_enabled())
		app.run_inventory_screen.set_small_screen_mode(app.ui_style.is_small_screen())
	if mode != app.run_inventory_popup_mode or container_id != app.run_inventory_context_container_id:
		app.selected_run_inventory_item_id = ""
		app.selected_run_inventory_item_source = ""
	app.run_inventory_popup_mode = mode
	app.run_inventory_context_container_id = container_id
	app.run_inventory_screen.open(run_inventory_popup_model(mode, container_id))
	app.coach_guidance.sync_coach_focus_visibility()
	_sync_run_inventory_selection_from_screen()


func render_run_inventory_popup_contents() -> void:
	if app.run_inventory_screen == null:
		return
	app.run_inventory_screen.update_model(run_inventory_popup_model(app.run_inventory_popup_mode, app.run_inventory_context_container_id))
	_sync_run_inventory_selection_from_screen()


func _sync_run_inventory_selection_from_screen() -> void:
	if app.run_inventory_screen == null:
		return
	var selected: Dictionary = app.run_inventory_screen.selected_item_key()
	app.selected_run_inventory_item_id = str(selected.get("id", "")).strip_edges()
	app.selected_run_inventory_item_source = str(selected.get("source", "carried")).strip_edges()
	if app.selected_run_inventory_item_source.is_empty():
		app.selected_run_inventory_item_source = "carried"


func run_inventory_popup_model(mode: String, container_id: String) -> Dictionary:
	return app.RunInventoryViewModelScript.build(app.run_state, app._refresh_run_action_service(), mode, container_id, {
		"id": app.selected_run_inventory_item_id,
		"source": app.selected_run_inventory_item_source,
	})


func selected_inventory_popup_item(items: Array) -> Dictionary:
	for item_value in items:
		if typeof(item_value) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_value
		if str(item.get("id", "")) == app.selected_run_inventory_item_id and str(item.get("storage_source", "carried")) == app.selected_run_inventory_item_source:
			return item.duplicate(true)
	return {}


func position_run_inventory_popup() -> void:
	if app.run_inventory_screen != null:
		app.run_inventory_screen.refresh_layout()


func hide_run_inventory_popup() -> void:
	_inventory_inspection_room_stamp = PackedInt64Array()
	if app.run_inventory_screen != null:
		app.run_inventory_screen.close()
	app.coach_guidance.sync_coach_focus_visibility()
	app.run_inventory_popup_mode = ""
	app.run_inventory_context_container_id = ""
	app.selected_run_inventory_item_id = ""
	app.selected_run_inventory_item_source = ""


# Last night belongs to the room. Use the journal's existing modal input,
# cancel and focus handling, leaving the lobby ledger on the title screen.
func open_home_ledger() -> void:
	if app.run_journal_overlay == null or app.run_journal_overlay.visible:
		return
	home_ledger = CareerStatsScreen.new()
	home_ledger.close_requested.connect(app.close_run_journal)
	app.run_journal_overlay.add_child(home_ledger)
	home_ledger.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 30)
	home_ledger.set_small_screen_mode(app.ui_style.is_small_screen())
	home_ledger.set_reduce_motion(app._reduce_motion_enabled())
	home_ledger.set_profile(app.profile_inventory)
	app.run_journal_panel.hide()
	app.run_journal_overlay.show()
	app.run_journal_overlay.move_to_front()
	app.coach_guidance.sync_coach_focus_visibility()
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("push_scope", app.run_journal_overlay, home_ledger.close_button)


func _open_run_journal_popup() -> void:
	if app.run_journal_overlay == null or app.run_journal_list == null:
		return
	render_run_journal_contents()
	if app.run_journal_scroll != null:
		app.run_journal_scroll.scroll_vertical = 0
	app.run_journal_overlay.visible = true
	app.run_journal_overlay.move_to_front()
	app.coach_guidance.sync_coach_focus_visibility()
	app._position_run_journal_popup()
	(app.run_journal_panel as Counter).deal("gold_history", app._reduce_motion_enabled())
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("push_scope", app.run_journal_overlay, run_journal_close_button)
	app.call_deferred("_position_run_journal_popup")
	app.call_deferred("_reset_run_journal_scroll_position")


func render_run_journal_contents() -> void:
	if app.run_journal_list == null:
		return
	app._clear(app.run_journal_list)
	var entries := _run_journal_entry_view_list()
	if run_journal_summary_label != null:
		run_journal_summary_label.text = _run_journal_summary_text(entries)
	if entries.is_empty():
		app.run_journal_list.add_child(Counter.label("No journal entries yet.", 15, Counter.GOLD, true))
		return
	for entry_value in entries:
		if typeof(entry_value) == TYPE_DICTIONARY:
			_add_run_journal_card(entry_value as Dictionary)


func _add_run_journal_card(entry: Dictionary) -> void:
	if app.run_journal_list == null:
		return
	var category := str(entry.get("category", "story"))
	var border := _run_journal_category_color(category)
	var entry_index := int(entry.get("index", 0))
	var entry_title := str(entry.get("title", "Story"))
	var entry_body := str(entry.get("body", ""))
	var detail_lines := FoundationMain.JsonCoerceScript._copy_array(entry.get("detail_lines", []))
	var card := Counter.panel()
	card.name = "RunJournalEntry%d" % entry_index
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_ALL
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var accessible_parts := ["Journal entry %d: %s" % [entry_index, entry_title]]
	if not entry_body.strip_edges().is_empty():
		accessible_parts.append(entry_body.strip_edges())
	if not detail_lines.is_empty():
		accessible_parts.append("; ".join(detail_lines))
	card.accessibility_name = ". ".join(accessible_parts)
	card.tooltip_text = card.accessibility_name
	card.focus_entered.connect(on_run_journal_card_focus_changed.bind(card, border, true))
	card.focus_exited.connect(on_run_journal_card_focus_changed.bind(card, border, false))
	card.gui_input.connect(Callable(app, "_on_run_journal_card_gui_input").bind(card))
	app.run_journal_list.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(stack)

	var heading := Counter.label("%d   ·   %s" % [entry_index, entry_title], 16, Counter.GOLD, true)
	stack.add_child(heading)

	var body := Counter.label(entry_body, 14, Counter.CREAM)
	stack.add_child(body)

	if detail_lines.is_empty():
		return
	var details := Counter.label("  ·  ".join(detail_lines), 13, Counter.GOLD)
	stack.add_child(details)


func on_run_journal_card_focus_changed(card: PanelContainer, border: Color, focused: bool) -> void:
	if not is_instance_valid(card):
		return
	card.add_theme_stylebox_override("panel", Counter.plate(Counter.Ticket.GREEN if focused else Counter.FELT, border.lerp(Counter.CREAM, 0.6) if focused else Counter.EDGE))
	if focused and app.run_journal_scroll != null:
		app.run_journal_scroll.ensure_control_visible(card)


func hide_run_journal_popup() -> void:
	if app.run_journal_overlay != null:
		if app.run_journal_overlay.visible and app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.run_journal_overlay)
		app.run_journal_overlay.visible = false
	if home_ledger != null:
		home_ledger.hide()
		home_ledger.queue_free()
		home_ledger = null
		app.run_journal_panel.show()
	app.coach_guidance.sync_coach_focus_visibility()
	if app.run_journal_list != null:
		app._clear(app.run_journal_list)
	if app.run_journal_scroll != null:
		app.run_journal_scroll.scroll_vertical = 0
	if app.run_journal_panel != null:
		app.scene_overlays.layout_run_journal_panel()


func _run_journal_entry_view_list() -> Array:
	return app.RunJournalViewModelScript.entry_view_list(app.run_state, _run_journal_callbacks())


func _run_journal_summary_text(entries: Array) -> String:
	return app.RunJournalViewModelScript.summary_text(entries)


func _run_journal_category_color(category: String) -> Color:
	return app.RunJournalViewModelScript.category_color(category)


func _run_journal_callbacks() -> Dictionary:
	return {
		"label_from_id": Callable(app, "_label_from_id"),
		"story_entry_label": app.report_view.story_entry_label,
		"player_facing_text": Callable(app, "_player_facing_text"),
		"game_display_name": Callable(app, "_game_display_name"),
		"failure_summary_snapshot": Callable(app, "_run_report_outcome_snapshot"),
	}


func show_item_found_popups(result: Dictionary, inventory_before: Dictionary) -> void:
	if app.item_found_popup == null or app.library == null or app.run_state == null or not bool(result.get("ok", false)):
		return
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	var inventory_add: Array = deltas.get("inventory_add", []) if typeof(deltas.get("inventory_add", [])) == TYPE_ARRAY else []
	if inventory_add.is_empty():
		return
	var inventory_after := run_inventory_id_set()
	var shown := {}
	for item_value in inventory_add:
		var item_id := RunState._inventory_item_id(item_value)
		if item_id.is_empty() or shown.has(item_id) or inventory_before.has(item_id) or not inventory_after.has(item_id):
			continue
		shown[item_id] = true
		var definition := app.library.item(item_id)
		if definition.is_empty():
			definition = {
				"id": item_id,
				"display_name": item_id.replace("_", " ").capitalize(),
			}
		var asset_path := str(definition.get("asset_path", "")).strip_edges()
		definition = definition.duplicate()
		definition.offer_swap = RunState.ItemGrants.CarryRules.size_of(item_id) > RunState.ItemGrants.CarryRules.size_of(RunState.ItemGrants.CarryRules.chosen(app.run_state))
		app.item_found_popup.reduced_motion = app._reduce_motion_enabled()
		app.item_found_popup.show_item(definition, app._run_item_texture_for_asset_path(asset_path, item_id))


func swap_container(id: String) -> void:
	var run := app.run_state
	if run == null or run.is_terminal(): return
	var index := run.inventory.find_custom(func(item): return RunState._inventory_item_id(item) == id)
	var result := RunState.ItemGrants.CarryRules.swap(run, index)
	if result.ok: app.autosaves.save_run("Autosaved.")
	app._show_message(result.message)
	if app._run_inventory_popup_is_visible(): render_run_inventory_popup_contents()
	app._refresh()


func run_inventory_id_set() -> Dictionary:
	var result := {}
	if app.run_state == null:
		return result
	for item_value in app.run_state.inventory:
		var item_id := RunState._inventory_item_id(item_value)
		if not item_id.is_empty():
			result[item_id] = true
	return result


func held_container_item_options() -> Array:
	var result: Array = []
	if app.run_state == null or app.library == null:
		return result
	for item_value in app.run_state.inventory:
		var item_id := RunState._inventory_item_id(item_value)
		var option := FoundationMain.RunActionServiceScript.container_item_option(app.library, item_id)
		if not option.is_empty():
			result.append(option)
	return result


func home_container_contents_summary(container: Dictionary) -> String:
	var items := FoundationMain.JsonCoerceScript._raw_string_array(container.get("items", []))
	if items.is_empty():
		return "Empty."
	var labels: Array = []
	for item_id in items.slice(0, 3):
		labels.append(app.report_view.inventory_item_label(str(item_id)))
	if items.size() > labels.size():
		labels.append("+%d more" % (items.size() - labels.size()))
	return "Contains: %s" % ", ".join(labels)


func refresh_active_item_slot() -> void:
	if app.active_item_button == null:
		return
	if app.run_state == null:
		app.active_item_button.text = "Equip item"
		app.active_item_button.icon = Counter.Marquee.icon("diamond")
		app.active_item_button.tooltip_text = "No active run."
		return
	var item := app._refresh_run_action_service().active_item_detail()
	if item.is_empty():
		app.active_item_button.text = "Equip item"
		app.active_item_button.icon = Counter.Marquee.icon("diamond")
		app.active_item_button.tooltip_text = "Click to choose an active item from inventory."
		return
	var display_name := str(item.get("display_name", item.get("id", "Item")))
	var compact_name := display_name if display_name.length() <= 12 else "%s..." % display_name.left(9)
	app.active_item_button.text = "Use: %s" % compact_name
	app.active_item_button.tooltip_text = "%s\n%s\nClick to use this active item." % [display_name, str(item.get("description", "Use active item."))]
	app.active_item_button.icon = app._run_item_texture_for_asset_path(str(item.get("asset_path", "")), str(item.get("id", "")))


func shopkeeper_should_draw() -> bool:
	if app.run_state == null:
		return false
	if app._shopkeeper_available():
		return true
	if str(app.run_state.current_environment.get("kind", "")) == "shop":
		return true
	return object_fixture_declared("shopkeeper:merchant")


func object_fixture_declared(object_id: String) -> bool:
	if app.run_state == null or object_id.is_empty():
		return false
	for fixture_id in FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("object_fixtures", [])):
		if fixture_id == object_id:
			return true
	return false


func run_inventory_interaction_kind(mode: String) -> String:
	match mode:
		"merchant_sale":
			return "merchant_sale"
		"pawn_counter":
			return "pawn_counter"
		"place_container":
			return "home_storage"
		"home_container":
			return "home_container"
		_:
			return "inventory"
