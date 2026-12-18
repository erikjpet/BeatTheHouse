extends RefCounted

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func rebuild_actions(focused_object_override: Dictionary = {}) -> void:
	app._clear(app.actions_list)
	_render_focused_context_panel(focused_object_override)


func _render_focused_context_panel(focused_object_override: Dictionary = {}) -> void:
	var object_data := focused_object_override
	if object_data.is_empty() or str(object_data.get("object_id", "")) != app.selected_object_id:
		object_data = app._interactable_object(app.selected_object_id)
	if app.current_game != null and (object_data.is_empty() or str(object_data.get("object_type", "")) == FoundationMain.CONTEXT_MODE_GAME):
		return
	if object_data.is_empty():
		_render_empty_context_panel()
		return
	_render_selected_object_context(object_data)


func _render_empty_context_panel() -> void:
	var card := app._begin_action_card("Look around", VisualStyle.CYAN_2)
	card.add_child(app._label("Click something to inspect. Double-click to act.", 14))
	card.add_child(app._muted_label("Bright props can act. Dim or locked props explain what is missing.", 12))
	var objects := app._interactable_object_view_list()
	if objects.is_empty():
		card.add_child(app._muted_label("This room is quiet for now. Open travel, check the clock, or return home.", 12))
		return
	card.add_child(app._label("Visible things nearby", 13))
	var shown := 0
	for object_data in objects:
		if typeof(object_data) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = object_data
		var label := str(data.get("label", "Something"))
		var object_id := str(data.get("object_id", ""))
		if object_id.is_empty():
			continue
		if shown >= 5:
			break
		var button := app._button(label, Callable(app, "focus_interactable_object_from_view").bind(data.duplicate(true)))
		var enabled := bool(data.get("enabled", true))
		if not enabled:
			button.text = "%s - locked" % label
			button.modulate = Color(1.0, 0.80, 0.55, 0.86)
		card.add_child(button)
		if not enabled:
			var disabled_reason := str(data.get("disabled_reason", "Not available right now."))
			if not disabled_reason.strip_edges().is_empty():
				var reason_label := app._muted_label(disabled_reason, 11)
				reason_label.max_lines_visible = 1
				card.add_child(reason_label)
		shown += 1


func _render_selected_object_context(object_data: Dictionary) -> void:
	var object_type := str(object_data.get("object_type", "info"))
	var title := str(object_data.get("label", "Something here"))
	var enabled := bool(object_data.get("enabled", true))
	var character_actor: Dictionary = object_data.get("character_actor", {}) if typeof(object_data.get("character_actor", {})) == TYPE_DICTIONARY else {}
	var is_character := not character_actor.is_empty()
	var card := app._begin_action_card(title, _context_border_color(object_type, enabled))
	app._add_detail_row(card, "Type", "Character" if is_character else _context_type_label(object_type))
	var description := str(object_data.get("short_description", ""))
	if not description.is_empty():
		app._add_detail_row(card, "Description" if is_character else "Does", description)
	add_attribute_badge_row(card, object_data.get("attribute_badges", []), 16)
	var cost := str(object_data.get("cost_summary", ""))
	if not cost.is_empty() and object_type != FoundationMain.CONTEXT_MODE_TRAVEL:
		app._add_detail_row(card, "Cost", cost.replace("Cost:", "").strip_edges())
	var risk := str(object_data.get("risk_summary", ""))
	if not risk.is_empty() and object_type != FoundationMain.CONTEXT_MODE_TRAVEL:
		app._add_detail_row(card, "Risk", risk)
	if object_type == FoundationMain.CONTEXT_MODE_TRAVEL:
		for preview_line in FoundationMain.JsonCoerceScript._copy_array(object_data.get("preview_lines", [])).slice(0, 4):
			var preview_text := str(preview_line).strip_edges()
			if not preview_text.is_empty():
				app._add_detail_row(card, "Route", preview_text, true)
		var unlock_lines := FoundationMain.JsonCoerceScript._copy_array(object_data.get("unlock_conditions", []))
		if not unlock_lines.is_empty():
			app._add_detail_row(card, "Unlock", "; ".join(unlock_lines.slice(0, 2)), true)
	var status := str(object_data.get("status_summary", ""))
	if not status.is_empty():
		app._add_detail_row(card, "Bio" if is_character else "Status", status, true)
	if object_type == FoundationMain.CONTEXT_MODE_GAME:
		_add_game_object_context_details(card, str(object_data.get("source_id", "")))
	var action_summary := str(object_data.get("action_summary", ""))
	var disabled_reason := str(object_data.get("disabled_reason", "Not available right now.")) if not enabled else ""
	if not enabled and action_summary == disabled_reason:
		action_summary = ""
	if not action_summary.is_empty():
		app._add_detail_row(card, "Action", action_summary, not enabled)
	if not enabled:
		if disabled_reason.strip_edges().is_empty():
			disabled_reason = "Not available right now."
		app._add_detail_row(card, "Locked", disabled_reason, true)
	_add_context_object_actions(card, object_data)
	app._add_card_button(card, "Back to room", Callable(app, "clear_interaction_focus"))


func add_attribute_badge_row(parent: BoxContainer, badges_value: Variant, glyph_size: int = 16) -> void:
	var badges := FoundationMain.JsonCoerceScript._copy_array(badges_value)
	if badges.is_empty():
		return
	var safe_glyph_size := clampi(glyph_size, 12, 18)
	FoundationMain.AttributeBadgeRowScript.warm_cache(badges, safe_glyph_size)
	var row := FoundationMain.AttributeBadgeRowScript.control_row(badges, safe_glyph_size)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)


func _add_context_object_actions(card: VBoxContainer, object_data: Dictionary) -> void:
	_add_context_attached_room_actions(card, object_data)
	if not bool(object_data.get("enabled", true)):
		return
	var object_type := str(object_data.get("object_type", "info"))
	var source_id := str(object_data.get("source_id", ""))
	match object_type:
		FoundationMain.CONTEXT_MODE_GAME:
			card.add_child(app._muted_label("Double-click the machine to enter.", 13))
		FoundationMain.CONTEXT_MODE_EVENT:
			if not _add_context_event_inline_actions(card, source_id, object_data.get("inline_actions", [])):
				_add_context_event_actions(card, source_id)
		FoundationMain.CONTEXT_MODE_ITEM:
			_add_context_item_actions(card, source_id)
		FoundationMain.CONTEXT_MODE_SHOPKEEPER:
			_add_context_shopkeeper_actions(card)
		FoundationMain.CONTEXT_MODE_GAME_HOOK:
			_add_context_game_hook_actions(card, object_data)
		FoundationMain.CONTEXT_MODE_DIALOGUE:
			app._add_card_button(card, "Talk", Callable(app, "start_dialogue").bind(source_id, object_data, true), false, true)
		FoundationMain.CONTEXT_MODE_CASINO_FIXTURE:
			app._add_card_button(card, "Inspect", app.room_interaction.inspect_casino_fixture.bind(object_data), false, true)
		FoundationMain.CONTEXT_MODE_NUMBERS:
			app._add_card_button(card, "Talk Business" if source_id == "silas" else "Work the Desk" if source_id == "desk" else "Open Book", app.numbers_desk.open_surface.bind(source_id), false, true)
		FoundationMain.CONTEXT_MODE_DELIVERY:
			var delivery_actions := FoundationMain.JsonCoerceScript._copy_array(object_data.get("delivery_actions", []))
			if delivery_actions.is_empty():
				app._add_card_button(card, "Retrieve The Package" if source_id == "retrieve" else "Take The Package", app.room_interaction.activate_delivery_physical_action.bind(source_id), false, true)
			else:
				for delivery_action_value in delivery_actions:
					var delivery_action := FoundationMain.JsonCoerceScript._copy_dict(delivery_action_value)
					var delivery_verb := str(delivery_action.get("verb", "")).strip_edges()
					if delivery_verb.is_empty():
						continue
					app._add_card_button(card, str(delivery_action.get("label", delivery_verb.replace("_", " ").capitalize())), app.room_interaction.activate_delivery_physical_action.bind(delivery_verb), false, true)
		FoundationMain.CONTEXT_MODE_HOME_TENURE:
			app._add_card_button(card, str(object_data.get("label", "Pay")), Callable(app, "confirm_home_tenure_action"), false, true)
		FoundationMain.CONTEXT_MODE_HOME_CONSOLE:
			app._add_card_button(card, "Play Games", Callable(app, "open_practice_console"), false, true)
		FoundationMain.CONTEXT_MODE_HOME_SLEEP:
			app._add_card_button(card, "Sleep", Callable(app, "confirm_home_sleep_action"), false, true)
		FoundationMain.CONTEXT_MODE_HOME_STORAGE:
			app._add_card_button(card, "Place container", app.inventory_ui.show_place_container_popup, false, true)
		FoundationMain.CONTEXT_MODE_HOME_CONTAINER:
			if app._is_meta_session():
				app._add_card_button(card, "Open contents", Callable(app, "open_meta_container").bind(source_id), false, true)
			else:
				app._add_card_button(card, "Open storage", Callable(app, "activate_interactable_object").bind(str(object_data.get("object_id", ""))), false, true)
		FoundationMain.CONTEXT_MODE_ENVIRONMENT_LAYER:
			app._add_card_button(card, "Enter Room", Callable(app, "_enter_environment_layer").bind(source_id), false, true)
		FoundationMain.CONTEXT_MODE_META_BAG:
			app._add_card_button(card, "Open bag", Callable(app, "open_meta_bag").bind(int(source_id)), false, true)
		FoundationMain.CONTEXT_MODE_META_UPGRADE:
			app._add_card_button(card, "Buy upgrade", Callable(app, "buy_meta_home_upgrade"), false, true)
		FoundationMain.CONTEXT_MODE_META_TRADE_UP:
			app._add_card_button(card, "Review trades", Callable(app, "open_meta_trade_up"), false, true)
		FoundationMain.CONTEXT_MODE_META_PAWN_COUNTER:
			app._add_card_button(card, "Sell", Callable(app, "open_meta_sell_counter"), false, true)
		"sal_trade_table", "sal_ticket_machine":
			app._add_card_button(card, "Browse", app.ticket_desk.open_sal_shop.bind(source_id), false, true)
		FoundationMain.CONTEXT_MODE_META_SAL_SHELF:
			app._add_card_button(card, "Inspect", Callable(app, "open_meta_sal_shelf").bind(int(source_id)), false, true)
		FoundationMain.CONTEXT_MODE_META_SAL_TALK:
			app._add_card_button(card, "Talk", app.conversations.talk_to_sal, false, true)
			app._add_card_button(card, "Sell", Callable(app, "open_meta_sell_counter"), false, true)
		FoundationMain.CONTEXT_MODE_TRAVEL:
			_add_context_travel_actions(card, source_id)
		FoundationMain.CONTEXT_MODE_SERVICE:
			_add_context_service_actions(card, source_id)
		FoundationMain.CONTEXT_MODE_LENDER:
			_add_context_lender_actions(card, source_id)
		FoundationMain.CONTEXT_MODE_SCENARIO:
			_add_context_scenario_actions(card, object_data)
		FoundationMain.CONTEXT_MODE_SCENARIO_SEQUENCE:
			_add_context_scenario_sequence_actions(card, object_data)
		"scenario_scene_object", "scenario_actor", "character":
			if FoundationMain.JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", [])).is_empty():
				card.add_child(app._muted_label("Read-only room detail", 13))
			else:
				_add_context_scenario_sequence_actions(card, object_data)
	if object_type not in [FoundationMain.CONTEXT_MODE_SCENARIO_SEQUENCE, "scenario_scene_object", "scenario_actor", "character"] \
			and not FoundationMain.JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", [])).is_empty():
		_add_context_scenario_sequence_actions(card, object_data)
	if bool(object_data.get("delivery_handoff_direct", false)):
		app._add_card_button(card, "Hand Over The Package", app.room_interaction.complete_delivery_handoff.bind(str(object_data.get("delivery_handoff_node_id", ""))), false, true)
	if not FoundationMain.JsonCoerceScript._copy_array(object_data.get("scenario_augmented_inline_actions", [])).is_empty():
		_add_context_scenario_actions(card, {"inline_actions": object_data.get("scenario_augmented_inline_actions", [])})


func _add_context_attached_room_actions(card: VBoxContainer, object_data: Dictionary) -> void:
	var object_id := str(object_data.get("object_id", ""))
	for value in FoundationMain.JsonCoerceScript._copy_array(object_data.get("attached_room_actions", [])):
		var descriptor := FoundationMain.JsonCoerceScript._copy_dict(value)
		var key := str(descriptor.get("key", "")).strip_edges()
		if key.is_empty():
			continue
		var label := str(descriptor.get("label", "Room action")).strip_edges()
		var disabled := not bool(descriptor.get("enabled", false))
		if disabled:
			var reason := str(descriptor.get("disabled_reason", "Unavailable.")).strip_edges()
			if not reason.is_empty():
				label = "%s - %s" % [label, reason]
		var button := app._add_card_button(card, label, Callable(app, "_activate_attached_room_action").bind(object_id, key), disabled, false)
		button.custom_minimum_size = Vector2(0, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)


func _add_context_scenario_actions(card: VBoxContainer, object_data: Dictionary) -> void:
	for action_value in FoundationMain.JsonCoerceScript._copy_array(object_data.get("inline_actions", [])):
		var action := FoundationMain.JsonCoerceScript._copy_dict(action_value)
		if action.is_empty():
			continue
		var command_id := str(action.get("scenario_command_id", action.get("id", ""))).strip_edges()
		if command_id.is_empty():
			continue
		var label := str(action.get("label", command_id.replace("_", " ").capitalize()))
		var cost := maxi(0, int(action.get("cost", 0)))
		if cost > 0:
			label = "%s ($%d)" % [label, cost]
		var button := app._add_card_button(card, label, app.scenario_actions.activate_scenario_action.bind(
			str(action.get("scenario_owner_namespace", object_data.get("scenario_owner_namespace", "scenario"))),
			str(action.get("scenario_stable_object_id", object_data.get("scenario_stable_object_id", ""))),
			command_id,
			str(action.get("scenario_idempotency_key", "")),
			str(action.get("action_origin_owner_namespace", "")),
			str(action.get("action_origin_stable_object_id", "")),
			str(action.get("action_origin_receipt_key", "")),
			str(action.get("action_origin_boundary_id", "")),
			str(action.get("action_origin_fingerprint", ""))
		), not bool(action.get("enabled", true)), true)
		button.custom_minimum_size = Vector2(0, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)


func _add_context_scenario_sequence_actions(card: VBoxContainer, object_data: Dictionary) -> void:
	for action_value in FoundationMain.JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", [])):
		if typeof(action_value) != TYPE_DICTIONARY: continue
		var action := action_value as Dictionary
		var action_id := str(action.get("id", ""))
		if action_id.is_empty(): continue
		app._add_card_button(card, str(action.get("label", action_id.replace("_", " ").capitalize())), app.scenario_actions.activate_scenario_sequence_action.bind(object_data, action), false, action_id == str(object_data.get("confirm_action_id", "")))


func _add_game_object_context_details(card: VBoxContainer, game_id: String) -> void:
	var preview := app._game_entry_preview(game_id)
	if preview.is_empty() or not bool(preview.get("ok", false)):
		card.add_child(app._muted_label("This game is not ready to play here.", 13))
		return
	if bool(preview.get("has_valid_stake", false)):
		card.add_child(app._label("Stake: %d-%d" % [int(preview.get("stake_min", 1)), int(preview.get("stake_max", 1))], 13))
	else:
		card.add_child(app._muted_label("No valid stake is available right now.", 13))
	card.add_child(app._label("Legal plays: %d" % int(preview.get("legal_count", 0)), 13))
	card.add_child(app._label("Risky plays: %d" % int(preview.get("cheat_count", 0)), 13))
	var risk_cue := str(preview.get("risk_cue", ""))
	if not risk_cue.is_empty():
		card.add_child(app._label(risk_cue, 13))


func _add_context_event_actions(card: VBoxContainer, event_id: String) -> void:
	var event_option := app._eligible_event_option(event_id)
	if event_option.is_empty():
		card.add_child(app._muted_label("Nothing is happening here right now.", 13))
		return
	var event_definition := app.library.event(event_id) if app.library != null else {}
	if app.conversations.event_is_person_conversation(event_id):
		app._add_card_button(card, "Talk", app.conversations.start_person_event_conversation.bind(event_id), false, true)
		return
	if not str(event_definition.get("dialogue_id", "")).strip_edges().is_empty():
		app._add_card_button(card, "Talk", app.conversations.start_event_dialogue.bind(event_id), false, true)
		return
	if app._event_uses_canonical_popup_choice_surface(event_id):
		app._add_card_button(card, "Open Responses", Callable(app, "_activate_event_object").bind(event_id), false, true)
		return
	for choice in event_option.get("choices", []):
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		var choice_data: Dictionary = choice
		var choice_id := str(choice_data.get("id", ""))
		if choice_id.is_empty():
			continue
		_add_event_choice_action_option(card, event_id, choice_data)


func _add_context_event_inline_actions(card: VBoxContainer, event_id: String, inline_actions_value: Variant) -> bool:
	if typeof(inline_actions_value) != TYPE_ARRAY:
		return false
	var inline_actions := inline_actions_value as Array
	var rendered := false
	for action_value in inline_actions:
		if typeof(action_value) != TYPE_DICTIONARY:
			continue
		var action_data: Dictionary = action_value
		var emit_id := str(action_data.get("emit_object_id", action_data.get("id", ""))).strip_edges()
		var separator := emit_id.rfind(":")
		var choice_id := emit_id.substr(separator + 1) if separator > 0 and separator < emit_id.length() - 1 else ""
		if choice_id.is_empty():
			continue
		var label := str(action_data.get("label", choice_id))
		var selected := bool(action_data.get("selected", false))
		var button := app._add_card_button(card, label, app.events.activate_event_response_action.bind(emit_id), false, selected)
		button.custom_minimum_size = Vector2(0, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
		app._set_control_font_size(button, 16)
		var detail := str(action_data.get("text", "")).strip_edges()
		if not detail.is_empty():
			var detail_label := app._muted_label(detail, 11)
			app._set_control_font_color(detail_label, VisualStyle.SOFT)
			detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detail_label.max_lines_visible = FoundationMain.EVENT_CHOICE_TEXT_MAX_LINES
			detail_label.clip_text = true
			card.add_child(detail_label)
		add_attribute_badge_row(card, action_data.get("attribute_badges", []), 16)
		rendered = true
	return rendered


func _add_event_choice_action_option(stack: VBoxContainer, event_id: String, choice_data: Dictionary) -> void:
	var choice_id := str(choice_data.get("id", ""))
	if choice_id.is_empty():
		return
	var selected := event_id == app.selected_event_id and choice_id == app.selected_event_choice_id
	var label := str(choice_data.get("label", choice_id))
	var button := app._add_card_button(stack, label, Callable(app, "activate_event_choice_action").bind(event_id, choice_id), false, selected)
	button.custom_minimum_size = Vector2(0, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	app._set_control_font_size(button, 16)
	var detail := event_choice_action_detail(choice_data)
	if not detail.is_empty():
		var detail_label := app._muted_label(detail, 11)
		app._set_control_font_color(detail_label, VisualStyle.SOFT)
		detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail_label.max_lines_visible = FoundationMain.EVENT_CHOICE_TEXT_MAX_LINES
		detail_label.clip_text = true
		stack.add_child(detail_label)
	add_attribute_badge_row(stack, choice_data.get("attribute_badges", []), 16)


func event_choice_action_detail(choice_data: Dictionary) -> String:
	var choice_text := str(choice_data.get("text", "")).strip_edges()
	return choice_text if not choice_text.is_empty() else "Resolve this response."


func event_inline_response_actions(event_id: String, choices: Array) -> Array:
	if app.conversations.event_is_person_conversation(event_id):
		return []
	if app._event_uses_canonical_popup_choice_surface(event_id):
		return []
	var actions: Array = []
	for choice in choices:
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		var choice_data: Dictionary = choice
		var choice_id := str(choice_data.get("id", "")).strip_edges()
		if choice_id.is_empty():
			continue
		var label := str(choice_data.get("label", choice_id)).strip_edges()
		if label.is_empty():
			label = choice_id
		var impact := str(choice_data.get("impact_summary", choice_data.get("consequence_summary", ""))).strip_edges()
		var emit_object_id := "event_response:%s:%s" % [event_id, choice_id]
		actions.append({
			"id": emit_object_id,
			"emit_object_id": emit_object_id,
			"label": label,
			"text": event_choice_action_detail(choice_data),
			"impact_summary": impact,
			"attribute_badges": FoundationMain.JsonCoerceScript._copy_array(choice_data.get("attribute_badges", [])),
			"selected": event_id == app.selected_event_id and choice_id == app.selected_event_choice_id,
		})
	return actions


func _add_context_item_actions(card: VBoxContainer, item_id: String) -> void:
	var offer := app._item_offer(item_id)
	if offer.is_empty():
		card.add_child(app._muted_label("That offer is no longer available.", 13))
		return
	var action_label := str(offer.get("action_label", "Buy"))
	if app.selected_item_offer_id == item_id:
		app._add_card_button(card, action_label, Callable(app, "confirm_selected_item_offer"), false, true)
	else:
		app._add_card_button(card, "Select item", Callable(app, "select_item_offer").bind(item_id))


func _add_context_shopkeeper_actions(card: VBoxContainer) -> void:
	card.add_child(app._label(app._shop_description(), 13))
	app._add_card_button(card, "Sell items", Callable(app, "open_shopkeeper_sale_page"), false, true)


func _add_context_game_hook_actions(card: VBoxContainer, object_data: Dictionary) -> void:
	var game_id := str(object_data.get("parent_id", ""))
	var hook_id := str(object_data.get("source_id", ""))
	var action_id := str(object_data.get("confirm_action_id", ""))
	var label := "Use"
	var actions := FoundationMain.JsonCoerceScript._copy_array(object_data.get("available_actions", []))
	var rendered := false
	for action_value in actions:
		if typeof(action_value) != TYPE_DICTIONARY:
			continue
		var action_data: Dictionary = action_value
		var action_label := str(action_data.get("label", label))
		var action_game_id := str(action_data.get("parent_id", game_id))
		var action_hook_id := str(action_data.get("source_id", action_data.get("hook_id", hook_id)))
		var action_action_id := str(action_data.get("id", action_id))
		if action_game_id.is_empty() or action_hook_id.is_empty() or action_action_id.is_empty():
			continue
		app._add_card_button(card, action_label, Callable(app, "use_game_environment_hook").bind(action_game_id, action_hook_id, action_action_id), false, action_action_id == action_id and action_game_id == game_id and action_hook_id == hook_id)
		rendered = true
	if rendered:
		return
	if not actions.is_empty() and typeof(actions[0]) == TYPE_DICTIONARY:
		label = str((actions[0] as Dictionary).get("label", label))
		if action_id.is_empty():
			action_id = str((actions[0] as Dictionary).get("id", ""))
	app._add_card_button(card, label, Callable(app, "use_game_environment_hook").bind(game_id, hook_id, action_id), false, true)


func _add_context_travel_actions(card: VBoxContainer, target_id: String) -> void:
	if target_id == "leave":
		var sweep_wait := app.run_state.sweep_wait_action_status() if app.run_state != null else {}
		if bool(sweep_wait.get("visible", false)):
			var wait_remaining := int(sweep_wait.get("remaining_actions", 0))
			card.add_child(app._muted_label("Cruisers hold the block for %d more action%s." % [wait_remaining, "" if wait_remaining == 1 else "s"], 13))
			app._add_card_button(card, str(sweep_wait.get("label", "Wait out the sweep")), Callable(app, "wait_out_police_sweep"), false, true)
		var choices := app._travel_choice_view_list()
		for choice_value in choices.slice(0, 4):
			if typeof(choice_value) != TYPE_DICTIONARY:
				continue
			var choice: Dictionary = choice_value
			var line := str(choice.get("label", choice.get("id", "Route")))
			if not bool(choice.get("enabled", true)):
				line += " (locked)"
			card.add_child(app._muted_label(line, 12))
			add_attribute_badge_row(card, choice.get("attribute_badges", []), 16)
		if not app.selected_travel_target_id.is_empty():
			app._add_card_button(card, "Travel to %s" % app.selected_travel_label, Callable(app, "confirm_selected_travel"), false, true)
			app._add_card_button(card, "Open Map", Callable(app, "open_world_map"))
			return
		var direct_room_exit := app._local_parent_home_door_travel_choice(app._parent_home_parent_target_id())
		if not direct_room_exit.is_empty():
			for preview_line in FoundationMain.JsonCoerceScript._copy_array(direct_room_exit.get("preview_lines", [])):
				var preview_text := str(preview_line).strip_edges()
				if not preview_text.is_empty():
					card.add_child(app._muted_label(preview_text, 12))
			add_attribute_badge_row(card, direct_room_exit.get("attribute_badges", []), 16)
			if not bool(direct_room_exit.get("enabled", true)):
				card.add_child(app._muted_label(str(direct_room_exit.get("disabled_reason", "That door is not available right now.")), 13))
				return
			app._add_card_button(card, "Enter Lobby", Callable(app, "_travel_to").bind(str(direct_room_exit.get("id", "")), str(direct_room_exit.get("label", "Lobby")), direct_room_exit), false, true)
			return
		app._add_card_button(card, "Open Map", Callable(app, "open_world_map"), app.selected_travel_target_id.is_empty(), app.selected_travel_target_id.is_empty())
		return
	var local_door_choice := app._local_parent_home_door_travel_choice(target_id)
	if not local_door_choice.is_empty():
		for preview_line in FoundationMain.JsonCoerceScript._copy_array(local_door_choice.get("preview_lines", [])):
			var preview_text := str(preview_line).strip_edges()
			if not preview_text.is_empty():
				card.add_child(app._muted_label(preview_text, 12))
		add_attribute_badge_row(card, local_door_choice.get("attribute_badges", []), 16)
		if not bool(local_door_choice.get("enabled", true)):
			card.add_child(app._muted_label(str(local_door_choice.get("disabled_reason", "That door is not available right now.")), 13))
			return
		app._add_card_button(card, "Enter Room", Callable(app, "_travel_to").bind(str(local_door_choice.get("id", "")), str(local_door_choice.get("label", "Room")), local_door_choice), false, true)
		return
	var choice := app.city_travel.route_choice(target_id)
	if choice.is_empty():
		card.add_child(app._muted_label("That route is no longer available.", 13))
		return
	for preview_line in FoundationMain.JsonCoerceScript._copy_array(choice.get("preview_lines", [])).slice(0, 4):
		var preview_text := str(preview_line).strip_edges()
		if not preview_text.is_empty():
			card.add_child(app._muted_label(preview_text, 12))
	add_attribute_badge_row(card, choice.get("attribute_badges", []), 16)
	var unlock_lines := FoundationMain.JsonCoerceScript._copy_array(choice.get("unlock_conditions", []))
	if not unlock_lines.is_empty():
		card.add_child(app._muted_label("Unlock: %s" % "; ".join(unlock_lines.slice(0, 2)), 12))
	if not bool(choice.get("enabled", true)):
		card.add_child(app._muted_label(str(choice.get("disabled_reason", "Route closed. Check hours or pick another stop.")), 13))
		return
	if app.selected_travel_target_id == target_id:
		app._add_card_button(card, "Travel to %s" % app.selected_travel_label, Callable(app, "confirm_selected_travel"), false, true)
	else:
		app._add_card_button(card, "Choose route", Callable(app, "select_travel_option").bind(target_id))


func _add_context_service_actions(card: VBoxContainer, service_id: String) -> void:
	var option := app.transactions.service_hook(service_id)
	if option.is_empty() or not bool(option.get("mutation_supported", false)):
		card.add_child(app._muted_label(str(option.get("status", "Not usable yet.")), 13))
		return
	if not bool(option.get("enabled", true)):
		card.add_child(app._muted_label(str(option.get("disabled_reason", "Service cannot be used right now.")), 13))
		return
	if app.selected_service_hook_id == service_id:
		app._add_card_button(card, "Use %s" % app.selected_service_hook_label, Callable(app, "confirm_selected_service_hook"), false, true)
	else:
		app._add_card_button(card, "Select service", Callable(app, "select_service_hook").bind(service_id))


func _add_context_lender_actions(card: VBoxContainer, lender_id: String) -> void:
	var option := app.transactions.lender_hook(lender_id)
	if option.is_empty() or not bool(option.get("mutation_supported", false)):
		card.add_child(app._muted_label(str(option.get("status", "Not usable yet.")), 13))
		return
	if app.transactions.lender_is_pawn_counter(lender_id):
		var quotes := app.run_action_service.pawn_quote_options(lender_id)
		var tickets := app.run_state.pawn_tickets_for_lender(lender_id) if app.run_state != null else []
		if quotes.is_empty() and tickets.is_empty():
			card.add_child(app._muted_label(str(option.get("disabled_reason", "Sal needs a sellable item as collateral.")), 13))
		else:
			card.add_child(app._muted_label("%d item%s to pawn, %d ticket%s open." % [quotes.size(), "" if quotes.size() == 1 else "s", tickets.size(), "" if tickets.size() == 1 else "s"], 13))
		app._add_card_button(card, "Talk to Sal", app.conversations.start_lender_conversation.bind(lender_id, "pawn", true), false, true)
		return
	if not bool(option.get("enabled", true)):
		if app.run_state != null:
			var repayment := app.run_state.lender_repayment_status(lender_id)
			if bool(repayment.get("available", false)):
				card.add_child(app._muted_label(str(option.get("disabled_reason", "Lender cannot be used right now.")), 13))
				var payoff := maxi(0, int(repayment.get("payoff_amount", 0)))
				var disabled := not bool(repayment.get("enabled", false))
				app._add_card_button(card, "Pay $%d" % payoff, Callable(app, "repay_lender_debt").bind(lender_id), disabled, not disabled)
				if disabled:
					card.add_child(app._muted_label(str(repayment.get("disabled_reason", "Not enough bankroll to repay this loan.")), 13))
				return
		card.add_child(app._muted_label(str(option.get("disabled_reason", "Lender cannot be used right now.")), 13))
		return
	if app.selected_lender_hook_id == lender_id:
		app._add_card_button(card, "Use %s" % app.selected_lender_hook_label, Callable(app, "confirm_selected_lender_hook"), false, true)
	else:
		app._add_card_button(card, "Select lender", Callable(app, "select_lender_hook").bind(lender_id))


func _context_border_color(object_type: String, enabled: bool) -> Color:
	return app.EnvironmentInteractionViewModelScript.context_border_color(object_type, enabled)


func _context_type_label(object_type: String) -> String:
	return app.EnvironmentInteractionViewModelScript.context_type_label(object_type)
