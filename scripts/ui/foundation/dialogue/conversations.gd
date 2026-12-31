extends RefCounted

const TUTORIAL_HOST_DIALOGUE_ID := "tutorial_host_guidance"
const NORMAL_GRAND_HOST_DIALOGUE_ID := "normal_grand_host_greeting"
const NORMAL_GRAND_HOST_TALK_EVENT_ID := "dialogue:normal_grand_host_greeting"
const NORMAL_GRAND_HOST_SOURCE := "grand_casino_entry"
const NORMAL_GRAND_HOST_SOURCE_OBJECT_ID := "casino_fixture:host_desk"
const TUTORIAL_LINDA_BUY_CHIPS_REMINDER_NODE := "buy_chips_reminder"
const TUTORIAL_LINDA_CLAIM_CARD_REMINDER_NODE := "claim_card_reminder"
const TUTORIAL_LINDA_COLLECT_CARD_REMINDER_NODE := "collect_card_reminder"

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func pending_talk_event_entry(event_id: String) -> Dictionary:
	if app.run_state == null:
		return {}
	return app.run_state.pending_talk_event(event_id)


func start_dialogue(dialogue_id: String, source_data: Dictionary = {}, manual_room_request: bool = false) -> bool:
	if app.run_state == null or app.library == null:
		return false
	var clean_id := dialogue_id.strip_edges()
	var dialogue := app.library.dialogue(clean_id)
	if dialogue.is_empty():
		app._show_message("Dialogue is not available.")
		app._refresh()
		return false
	app._clear_recent_result_feedback()
	var event_id := str(source_data.get("event_id", "")).strip_edges()
	if event_id.is_empty():
		event_id = "dialogue:%s" % clean_id
	if not app.run_state.pending_talk_event(event_id).is_empty():
		app.talk_queue.refresh_talk_dock()
		app._show_message("Conversation is already open.")
		app._refresh()
		return true
	var context := {
		"trigger": "dialogue",
		"type": "dialogue",
		"dialogue_id": clean_id,
		"source": str(source_data.get("source", "dialogue")),
		"source_object_id": str(source_data.get("object_id", source_data.get("source_object_id", ""))),
		"environment_snapshot": RunState.environment_context_snapshot(app.run_state.current_environment),
	}
	var tutorial_lesson_id := str(source_data.get("tutorial_lesson_id", "")).strip_edges()
	if not tutorial_lesson_id.is_empty():
		context["tutorial_lesson_id"] = tutorial_lesson_id
	var source_event_id := str(source_data.get("source_event_id", source_data.get("event_id", ""))).strip_edges()
	if not source_event_id.is_empty():
		context["source_event_id"] = source_event_id
	var summary_override := str(source_data.get("dialogue_summary", "")).strip_edges()
	if not summary_override.is_empty():
		context["summary_override"] = summary_override
	var speaker := FoundationMain.JsonCoerceScript._copy_dict(dialogue.get("speaker", {}))
	var speaker_override := FoundationMain.JsonCoerceScript._copy_dict(source_data.get("dialogue_speaker_override", {}))
	for override_key in speaker_override.keys():
		speaker[override_key] = speaker_override[override_key]
	speaker = app._resolve_character_speaker(app.talk_queue.normalized_talk_speaker(speaker), clean_id, str(speaker.get("voice_line_key", "")))
	var start_node := str(source_data.get("start_node", dialogue.get("start", ""))).strip_edges()
	# Room dialogue only queues speech. The scalper can also change the machine.
	var room_revision := 0
	if manual_room_request and source_data.get("object_type") == FoundationMain.CONTEXT_MODE_DIALOGUE \
			and clean_id != "scratch_ticket_scalper_knows" \
			and not app.inventory_ui.read_only_room_stamp(app.current_screen).is_empty() \
			and not app.room_catalog.environment_canvas_snapshot_is_stale():
		room_revision = app.run_state.room_presentation_revision()
	var queue_source := "event_object" if manual_room_request else "dialogue"
	if not app.run_state.enqueue_dialogue(clean_id, event_id, speaker, start_node, queue_source, context):
		app._show_message("Conversation is already queued.")
		app._refresh()
		return false
	if clean_id == "scratch_ticket_scalper_knows":
		var scratch := _scratch_scalper_game_module()
		if scratch != null:
			var machine: Dictionary = scratch.call("_ensure_machine_state", app.run_state, app.run_state.current_environment, true)
			if machine.get("scalper_knows_schedule", false):
				scratch.call("learn_schedule", app.run_state, app.run_state.current_environment, machine)
	app.talk_queue.refresh_talk_dock()
	app._show_message("Talking to %s." % str(speaker.get("name", dialogue.get("display_name", "the room"))))
	app.autosaves.save_run("Autosaved.")
	# Pal speaks as soon as Home is ready. The talk dock already reserves its
	# space on the canvas. Keep the room if nothing else changed.
	if not tutorial_lesson_id.is_empty() and app.run_state.is_tutorial_run() \
			and app.current_screen == FoundationMain.SCREEN_ENVIRONMENT and not app._is_meta_session() \
			and app.run_state.is_current_home_environment() and app.selected_object_id.is_empty() \
			and not app.input_policy.world_map_overlay_is_visible() \
			and not app.room_catalog.environment_canvas_snapshot_is_stale():
		app._refresh_over_room()
	else:
		app._refresh_foundation(room_revision)
	return true


func enqueue_tutorial_dialogue_without_refresh(dialogue_id: String, node_id: String, event_id: String, source: String, speaker_name: String = "", advance_existing: bool = false) -> bool:
	if app.run_state == null or app.library == null or not app.run_state.is_tutorial_run():
		return false
	var pending_event := app.run_state.pending_talk_event(event_id)
	if advance_existing and not pending_event.is_empty():
		if str(pending_event.get("dialogue_id", "")) != dialogue_id:
			return false
		return app.run_state.update_pending_talk_dialogue_node(event_id, node_id)
	var dialogue := app.library.dialogue(dialogue_id)
	if dialogue.is_empty() or not pending_event.is_empty():
		return false
	var speaker: Dictionary = dialogue.get("speaker", {}) if typeof(dialogue.get("speaker", {})) == TYPE_DICTIONARY else {}
	speaker = app._resolve_character_speaker(app.talk_queue.normalized_talk_speaker(speaker), dialogue_id, str(speaker.get("voice_line_key", "")))
	if not speaker_name.strip_edges().is_empty():
		speaker["name"] = speaker_name.strip_edges()
	var context := {
		"trigger": source,
		"type": "dialogue",
		"dialogue_id": dialogue_id,
		"source": source,
		"source_object_id": "guide:runtime_intervention",
		"environment_snapshot": RunState.environment_context_snapshot(app.run_state.current_environment),
	}
	return app.run_state.enqueue_dialogue(dialogue_id, event_id, speaker, node_id, source, context)


func enqueue_action_dialogue(result: Dictionary) -> void:
	var tutorial := FoundationMain.JsonCoerceScript._copy_dict(result.get("tutorial_dialogue_request", {}))
	if not tutorial.is_empty():
		var queue_key := str(tutorial.get("queue_key", ""))
		if bool(tutorial.get("clear_existing", false)):
			app.run_state.complete_talk_event_resolution(queue_key)
		else:
			enqueue_tutorial_dialogue_without_refresh(
				str(tutorial.get("dialogue_id", "")),
				str(tutorial.get("node_id", "")),
				queue_key,
				str(tutorial.get("source_kind", "tutorial_intervention")),
				str(tutorial.get("speaker", "Dealer")),
				bool(tutorial.get("advance_existing", false))
			)
	if not bool(result.get("ok", false)):
		return
	_enqueue_table_talk(result.get("crew_poker_table_talk_request"), "crew_poker_table_talk")
	_enqueue_table_talk(result.get("craps_table_talk_request"), "craps_table_talk")


func _enqueue_table_talk(request: Variant, dialogue_id: String) -> void:
	if typeof(request) != TYPE_DICTIONARY or request.is_empty():
		return
	if app.run_state == null or app.library == null or app.current_game == null:
		return
	var request_game_id := str(request.get("game_id", "")).strip_edges()
	if request_game_id.is_empty() or app.current_game.get_id() != request_game_id:
		return
	var event_id := str(request.get("event_id", "")).strip_edges()
	if event_id.is_empty() or not app.run_state.pending_talk_event(event_id).is_empty():
		return
	if app.library.dialogue(dialogue_id).is_empty():
		return
	var speaker: Dictionary
	var node_id: String
	var details: Dictionary
	if dialogue_id == "crew_poker_table_talk":
		var member_id := str(request.get("member_id", "")).strip_edges()
		var line_key := str(request.get("line_key", "")).strip_edges()
		if member_id.is_empty() or line_key.is_empty():
			return
		node_id = str(request.get("node_id", "big_pot")).strip_edges()
		speaker = app.talk_queue.normalized_talk_speaker({
			"role": "patron",
			"name": str(request.get("member_name", "Crew")),
			"character_id": member_id,
			"character_identity_key": event_id,
			"voice_line_key": line_key,
			"mood": "competitive",
			"behavior": "playing a live Hold'em hand",
			"bind": "none",
			"patron_index": int(request.get("seat_index", -1)),
			"environment_actor": false,
		})
		speaker = app._resolve_character_speaker(speaker, event_id, line_key)
		speaker["role"] = "patron"
		details = {
			"speaker_seat_count": int(request.get("seat_count", 3)),
			"phase": str(request.get("phase", "")),
			"action": str(request.get("action", "")),
			"pot": int(request.get("pot", 0)),
			"hand_number": int(request.get("hand_number", 0)),
			"heads_up": bool(request.get("heads_up", false)),
		}
	else:
		var patron_id := str(request.get("patron_id", "")).strip_edges()
		var voice_line := str(request.get("voice_line", "")).strip_edges()
		if patron_id.is_empty() or voice_line.is_empty():
			return
		node_id = str(request.get("node_id", "number")).strip_edges()
		speaker = app.talk_queue.normalized_talk_speaker({
			"role": "patron",
			"name": str(request.get("patron_name", "Table player")),
			"character_identity_key": patron_id,
			"voice_line": voice_line,
			"mood": str(request.get("mood", request.get("reaction", "animated"))),
			"behavior": "reacting at a live craps table",
			"silhouette": str(request.get("silhouette", "coat")),
			"tell": str(request.get("tell", "watches the dice")),
			"bind": "none",
			"patron_index": int(request.get("seat_index", -1)),
			"environment_actor": false,
		})
		details = {
			"craps_variant_id": str(request.get("variant_id", "casino_craps")),
			"reaction": str(request.get("reaction", "number")),
			"roll_total": int(request.get("roll_total", 0)),
			"shooter_id": str(request.get("shooter_id", "")),
			"address": str(request.get("address", "table")),
		}
	var context := {
		"trigger": "game_action",
		"type": "dialogue",
		"dialogue_id": dialogue_id,
		"source": dialogue_id,
		"source_object_id": "game:%s" % request_game_id,
		"environment_snapshot": RunState.environment_context_snapshot(app.run_state.current_environment),
		"ignore_penalty_heat": 0,
		"speaker_seat_index": int(request.get("seat_index", -1)),
	}
	context.merge(details)
	if app.run_state.enqueue_dialogue(dialogue_id, event_id, speaker, node_id, "game_action", context):
		app.talk_queue.refresh_talk_dock()


func start_event_dialogue(event_id: String) -> bool:
	if app.library == null:
		return false
	var event_definition := app.library.event(event_id)
	var dialogue_id := str(event_definition.get("dialogue_id", "")).strip_edges()
	if dialogue_id.is_empty():
		return false
	var event_option := app._eligible_event_option(event_id)
	if event_option.is_empty():
		app._show_message("Nothing is happening here right now.")
		app._refresh()
		return false
	return start_dialogue(dialogue_id, {
		"event_id": event_id,
		"source_event_id": event_id,
		"source": "event_object",
		"source_object_id": "event:%s" % event_id,
	})


func event_is_person_conversation(event_id: String, inspect_live_object: bool = false) -> bool:
	if app.library == null:
		return false
	var event_definition := app.library.event(event_id)
	if event_definition.is_empty():
		return false
	if EventModule.is_person_conversation_definition(event_definition):
		return true
	if inspect_live_object:
		var object_data := app._interactable_object("event:%s" % event_id)
		return str(object_data.get("visual_type", "")) == "character"
	return false


func event_summary_tracks_live_conditions(event_id: String) -> bool:
	if app.library == null:
		return false
	var event_payload := FoundationMain.JsonCoerceScript._copy_dict(app.library.event(event_id).get("payload", {}))
	return not str(event_payload.get("active_count_missing_line", "")).strip_edges().is_empty()


func start_person_event_conversation(event_id: String) -> bool:
	if app.run_state == null or app.library == null:
		return false
	var event_definition := app.library.event(event_id)
	if event_definition.is_empty():
		return false
	var dialogue_id := str(event_definition.get("dialogue_id", "")).strip_edges()
	if not dialogue_id.is_empty():
		return start_event_dialogue(event_id)
	var event_option := app._eligible_event_option(event_id)
	if event_option.is_empty():
		app._show_message("Nothing is happening here right now.")
		app._refresh()
		return false
	if not app.run_state.pending_talk_event(event_id).is_empty():
		app.talk_queue.refresh_talk_dock()
		app._show_message("Conversation is already open.")
		app._refresh()
		return true
	app._clear_recent_result_feedback()
	var speaker: Dictionary = event_option.get("speaker", {}) if typeof(event_option.get("speaker", {})) == TYPE_DICTIONARY else {}
	if speaker.is_empty() and typeof(event_definition.get("speaker", {})) == TYPE_DICTIONARY:
		speaker = (event_definition.get("speaker", {}) as Dictionary).duplicate(true)
	if speaker.is_empty():
		speaker = {
			"role": "stranger",
			"name": str(event_option.get("display_name", event_id)),
			"bind": "none",
		}
	speaker = app._resolve_character_speaker(
		app.talk_queue.normalized_talk_speaker(speaker),
		event_id,
		str(speaker.get("voice_line_key", ""))
	)
	var context := {
		"trigger": "event_object",
		"type": "event_conversation",
		"source": "event_object",
		"source_object_id": "event:%s" % event_id,
		"environment_snapshot": RunState.environment_context_snapshot(app.run_state.current_environment),
		"summary_override": str(event_option.get("summary", "")).strip_edges(),
		"summary_tracks_live_conditions": event_summary_tracks_live_conditions(event_id),
	}
	if not app.run_state.enqueue_triggered_event(event_id, "event_object", context, {
		"presentation": "talk",
		"speaker": speaker,
	}):
		app._show_message("Conversation is already queued.")
		app._refresh()
		return false
	app.talk_queue.refresh_talk_dock()
	app._show_message("Talking to %s." % str(speaker.get("name", event_option.get("display_name", "the room"))))
	app.autosaves.save_run("Autosaved.")
	app._refresh()
	return true


func dialogue_option_for_entry(entry: Dictionary) -> Dictionary:
	if app.library == null:
		return {}
	var dialogue_id := str(entry.get("dialogue_id", "")).strip_edges()
	if dialogue_id.is_empty():
		return {}
	var dialogue := app.library.dialogue(dialogue_id)
	if dialogue.is_empty():
		return {}
	var node_id := str(entry.get("current_node", "")).strip_edges()
	if node_id.is_empty():
		node_id = str(dialogue.get("start", "")).strip_edges()
	var node := dialogue_node(dialogue, node_id)
	if node.is_empty():
		return {}
	var choices := _dialogue_choice_views(dialogue_id, node)
	if choices.is_empty():
		choices.append({
			"id": "continue",
			"label": "...",
			"text": "Continue.",
			"consequences": {},
			"event_type": "social",
			"consequence_summary": "No immediate cost",
			"requires_confirm": false,
			"enabled": true,
			"attribute_badges": [],
		})
	var summary := str(node.get("tutorial_text", node.get("text", ""))) if app.run_state != null and app.run_state.is_tutorial_run() else str(node.get("text", ""))
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var summary_override := str(context.get("summary_override", "")).strip_edges()
	if not summary_override.is_empty():
		summary = summary_override
	if dialogue_id == "linda_cage_services" and (app.run_state == null or not app.run_state.is_tutorial_run()):
		summary = app.CageCounterViewModelScript.service_summary(app.run_state, node_id)
	elif dialogue_id == "sal_starter_offer":
		summary = _sal_starter_offer_summary()
	elif dialogue_id == "sal_starter_mocking_relist" and app.meta_collection_service != null:
		for row_value in app.meta_collection_service.sal_shelf_rows():
			var row := FoundationMain.JsonCoerceScript._copy_dict(row_value)
			if str(row.get("listing_mode", "")) != FoundationMain.MetaCollectionServiceScript.LISTING_MODE_MOCKING_RELIST:
				continue
			var relist_quote := FoundationMain.JsonCoerceScript._copy_dict(row.get("quote_basis", {}))
			summary = "Same exact item. Pawn quote %d gold; asking price ceil(%d × 10) = %d gold." % [int(relist_quote.get("pawn_quote", 0)), int(relist_quote.get("pawn_quote", 0)), int(row.get("asking_price", 0))]
			break
	return {
		"id": str(entry.get("event_id", "dialogue:%s" % dialogue_id)),
		"dialogue_id": dialogue_id,
		"display_name": str(dialogue.get("display_name", dialogue_id.replace("_", " ").capitalize())),
		"type": "dialogue",
		"interaction_mode": "triggered",
		"authored_guide_dialogue": bool(dialogue.get("authored_guide_dialogue", false)),
		"summary": summary,
		"choices": choices,
	}


func dialogue_node(dialogue: Dictionary, node_id: String) -> Dictionary:
	var nodes: Variant = dialogue.get("nodes")
	if nodes is Dictionary:
		return FoundationMain.JsonCoerceScript._copy_dict(nodes.get(node_id))
	if nodes is Array and not node_id.is_empty():
		# A later definition wins when a list repeats a node ID.
		for index in range(nodes.size() - 1, -1, -1):
			var node: Variant = nodes[index]
			if node is Dictionary and str(node.get("id", "")).strip_edges() == node_id:
				return node.duplicate(true)
	return {}


func _dialogue_choice_views(dialogue_id: String, node: Dictionary) -> Array:
	var result: Array = []
	var choices: Array = node.get("choices", []) if typeof(node.get("choices", [])) == TYPE_ARRAY else []
	for choice_value in choices:
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choice_value
		var choice_id := str(choice.get("id", "")).strip_edges()
		if choice_id.is_empty():
			continue
		var requirement := _dialogue_choice_requirement(choice)
		if dialogue_id == "sal_shop_talk" and choice_id == "sal_redeem_tickets":
			if not app.meta_session_active or app.meta_session_location_id != app._meta_pawn_location_id():
				continue
		if dialogue_id in ["scratch_ticket_scalper_knows", "scratch_ticket_scalper_oblivious"] and choice_id == "give_unscratched_ticket":
			var gift_status := _scratch_scalper_gift_status()
			requirement = {
				"enabled": bool(gift_status.get("available", false)),
				"reason": str(gift_status.get("reason", "That ticket trade is unavailable.")),
			}
		elif dialogue_id == "silas_crow_numbers" and choice_id in ["silas_buy_route_tip", "silas_buy_today_handle"]:
			requirement = _silas_dialogue_choice_status(choice_id == "silas_buy_today_handle")
		if not bool(requirement.get("enabled", true)) and bool(choice.get("hide_when_unmet", false)):
			continue
		var effects := dialogue_choice_effects(choice)
		var option_choice := {
			"id": choice_id,
			"label": str(choice.get("label", choice_id)),
			"text": str(choice.get("text", "")),
			"event_type": "social",
			"dialogue_id": dialogue_id,
			"consequences": effects,
			"check": FoundationMain.JsonCoerceScript._copy_dict(effects.get("check", {})),
			"effects_hidden": bool(choice.get("effects_hidden", false)),
			"consequence_summary": "Hidden" if bool(choice.get("effects_hidden", false)) else app._event_choice_consequence_summary({"consequences": effects}),
			"requires_confirm": app._event_choice_requires_confirmation({"consequences": effects}),
			"enabled": bool(requirement.get("enabled", true)),
			"disabled_reason": str(requirement.get("reason", "")),
		}
		if dialogue_id == "linda_cage_services":
			var service_status := _linda_cage_choice_status(choice_id)
			if not service_status.is_empty():
				option_choice["enabled"] = bool(service_status.get("enabled", true))
				option_choice["disabled_reason"] = str(service_status.get("reason", ""))
				if not bool(option_choice.get("enabled", true)) and bool(choice.get("hide_when_unmet", false)):
					continue
		elif dialogue_id == "sal_starter_offer" and choice_id == "sal_starter_sell_back":
			var pending_offer := app.meta_collection_service.pending_starter_buyback() if app.meta_collection_service != null else {}
			option_choice["label"] = "Sell it back · %d gold" % int(pending_offer.get("offer_price", 0))
			option_choice["consequence_summary"] = "Exact one-time buyback"
		elif dialogue_id == "sal_starter_offer" and choice_id == "sal_starter_keep":
			option_choice["consequence_summary"] = "Keep the exact item"
		elif dialogue_id == "silas_crow_numbers" and choice_id in ["silas_buy_route_tip", "silas_buy_today_handle"]:
			option_choice["consequence_summary"] = "Spend $24 for today's handle" if choice_id == "silas_buy_today_handle" else "Spend $12 for a route tip"
		option_choice["attribute_badges"] = [] if bool(choice.get("effects_hidden", false)) else FoundationMain.AttributeBadgesScript.for_event_choice(option_choice)
		result.append(option_choice)
	return result


func _silas_dialogue_choice_status(today_number: bool) -> Dictionary:
	if app.run_state == null or not app.run_state.numbers_silas_is_here():
		return {"enabled": false, "reason": "Silas is drinking somewhere else."}
	var status := app.run_state.numbers_silas_status()
	if not today_number and not bool(status.get("tip_available", false)):
		return {"enabled": false, "reason": "Silas already sold you that route."}
	if today_number and not bool(status.get("handle_available", false)):
		return {"enabled": false, "reason": "Silas has no handle for you."}
	var price := 24 if today_number else 12
	if app.run_state.bankroll < price:
		return {"enabled": false, "reason": "Silas does not extend credit."}
	return {"enabled": true, "reason": ""}


func _dialogue_choice_requirement(choice: Dictionary) -> Dictionary:
	if app.run_state == null:
		return {"enabled": false, "reason": "No active run."}
	var requires: Dictionary = choice.get("requires", choice.get("conditions", {})) if typeof(choice.get("requires", choice.get("conditions", {}))) == TYPE_DICTIONARY else {}
	if requires.is_empty():
		return {"enabled": true, "reason": ""}
	var story_flags: Dictionary = requires.get("story_flags", requires.get("requires_story_flags", {})) if typeof(requires.get("story_flags", requires.get("requires_story_flags", {}))) == TYPE_DICTIONARY else {}
	for key in story_flags.keys():
		if _dialogue_story_flag_value(str(key)) != story_flags[key]:
			return {"enabled": false, "reason": "Requires story lead."}
	if requires.has("min_bankroll") and app.run_state.bankroll < int(requires.get("min_bankroll", 0)):
		return {"enabled": false, "reason": "Needs $%d." % int(requires.get("min_bankroll", 0))}
	if requires.has("max_bankroll") and app.run_state.bankroll > int(requires.get("max_bankroll", 0)):
		return {"enabled": false, "reason": "Too much cash showing."}
	var heat := app.run_state.suspicion_level()
	if requires.has("min_heat") and heat < int(requires.get("min_heat", 0)):
		return {"enabled": false, "reason": "Heat is too low."}
	if requires.has("max_heat") and heat > int(requires.get("max_heat", 0)):
		return {"enabled": false, "reason": "Heat is too high."}
	return {"enabled": true, "reason": ""}


func _dialogue_story_flag_value(flag_id: String) -> Variant:
	if app.run_state == null:
		return null
	if app.run_state.story_flags.has(flag_id):
		return app.run_state.story_flags.get(flag_id)
	return app.run_state.narrative_flags.get(flag_id, null)


func dialogue_choice_effects(choice: Dictionary) -> Dictionary:
	var effects_value: Variant = choice.get("effects", choice.get("consequences", {}))
	if typeof(effects_value) != TYPE_DICTIONARY:
		return {}
	return (effects_value as Dictionary).duplicate(true)


func resolve_dialogue_choice(entry: Dictionary, choice_id: String) -> void:
	if app.travel_transition_active or app.travel_presentation_active:
		app.scene_overlays.show_blocking_message("Travel is already in progress.")
		return
	if str(entry.get("dialogue_id", "")) == "linda_cage_services" and choice_id.begins_with("cage_"):
		_resolve_linda_cage_service_choice(entry, choice_id)
		return
	if str(entry.get("dialogue_id", "")) == "sal_starter_offer" and choice_id in ["sal_starter_sell_back", "sal_starter_keep"]:
		_resolve_sal_starter_dialogue_choice(entry, choice_id)
		return
	if str(entry.get("dialogue_id", "")) in ["scratch_ticket_scalper_knows", "scratch_ticket_scalper_oblivious"] and choice_id == "give_unscratched_ticket":
		_resolve_scratch_scalper_gift(entry)
		return
	if str(entry.get("dialogue_id", "")) == "silas_crow_numbers" and choice_id in ["silas_buy_route_tip", "silas_buy_today_handle"]:
		if app.run_state == null:
			app._show_message("Silas is not here.")
			return
		app.numbers_desk.buy_silas_tip(choice_id == "silas_buy_today_handle", true)
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		return
	var option := dialogue_option_for_entry(entry)
	var option_choice := app._event_choice(option, choice_id)
	if option_choice.is_empty():
		app._show_message("Dialogue choice is not available.")
		return
	if not bool(option_choice.get("enabled", true)):
		app._show_message(str(option_choice.get("disabled_reason", "Dialogue choice is locked.")))
		return
	var dialogue_id := str(entry.get("dialogue_id", "")).strip_edges()
	var dialogue := app.library.dialogue(dialogue_id)
	var node_id := str(entry.get("current_node", dialogue.get("start", ""))).strip_edges()
	var node := dialogue_node(dialogue, node_id)
	var choice_definition := dialogue_choice_definition(node, choice_id)
	if choice_definition.is_empty() and choice_id == "continue":
		choice_definition = {"id": "continue", "label": "...", "effects": {}, "end": true}
	if choice_definition.is_empty():
		app._show_message("Dialogue choice is not available.")
		return
	var effects := dialogue_choice_effects(choice_definition)
	if effects.is_empty() and (choice_definition.has("goto") or bool(choice_definition.get("end", false))):
		var goto_id := str(choice_definition.get("goto", "")).strip_edges()
		if not goto_id.is_empty():
			if not app.run_state.update_pending_talk_dialogue_node(str(entry.get("event_id", "")), goto_id):
				app._show_message("Dialogue page is unavailable.")
			else:
				app._show_message("")
			app.talk_queue.refresh_talk_dock()
			app._refresh()
			return
		var source_context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
		var source_event_id := str(source_context.get("source_event_id", "")).strip_edges()
		if not source_event_id.is_empty():
			app.run_state.resolve_event(source_event_id)
		app.run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
		if (dialogue_id == "linda_cage_services" and choice_id == "leave_counter") \
				or (dialogue_id == "tutorial_linda_bronze_finish" and choice_id == "walk_away_card"):
			queue_tutorial_linda_exit_guardrail()
		_notify_tutorial_guide_dialogue_finished(entry, choice_definition, true)
		app._show_message("")
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		if dialogue_id == "sal_shop_talk" and choice_id == "sal_redeem_tickets":
			app.ticket_desk.open_sal_ticket_counter()
		return
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var event_environment := app.talk_queue.event_environment_for_context(context)
	var event_module := EventModule.new()
	event_module.setup(_dialogue_choice_event_definition(entry, option, choice_definition, effects), app.library)
	var inventory_before := app.inventory_ui.run_inventory_id_set()
	var result := event_module.resolve(app.run_state, event_environment, choice_id)
	app.inventory_ui.show_item_found_popups(result, inventory_before)
	app.report_view.start_conclusion_animation(result, app.talk_queue.talk_dock_panel_rect())
	app.game_audio.play_result_drink_audio_cue(result)
	if bool(result.get("ok", false)):
		var goto_id := str(choice_definition.get("goto", "")).strip_edges()
		if not goto_id.is_empty():
			app.run_state.update_pending_talk_dialogue_node(str(entry.get("event_id", "")), goto_id)
		else:
			var source_event_id := str(context.get("source_event_id", "")).strip_edges()
			if not source_event_id.is_empty():
				app.run_state.resolve_event(source_event_id)
			app.run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
			_notify_tutorial_guide_dialogue_finished(entry, choice_definition, true)
	app._show_message(str(result.get("message", "")))
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	app.talk_queue.refresh_talk_dock()
	if bool(result.get("ok", false)):
		app._apply_post_action_environment_interrupt("dialogue")
	app._refresh()


func _scratch_scalper_gift_status() -> Dictionary:
	if app.run_state == null:
		return {"available": false, "reason": "No active run."}
	var game := _scratch_scalper_game_module()
	if game == null or not game.has_method("scalper_gift_status"):
		return {"available": false, "reason": "That ticket trade is unavailable."}
	return game.call("scalper_gift_status", app.run_state, app.run_state.current_environment)


func _scratch_scalper_game_module() -> GameModule:
	if app.library == null:
		return null
	for definition_value in app.library.games:
		if typeof(definition_value) != TYPE_DICTIONARY:
			continue
		var game_definition: Dictionary = definition_value
		if str(game_definition.get("module_path", "")).ends_with("/scratch_tickets.gd"):
			return app._game_module_for_id(str(game_definition.get("id", "")))
	return null


func _resolve_scratch_scalper_gift(entry: Dictionary) -> void:
	if app.run_state == null:
		app._show_message("No active run.")
		return
	var game := _scratch_scalper_game_module()
	var gift_status := _scratch_scalper_gift_status()
	if game == null or not game.has_method("resolve_scalper_gift") or not bool(gift_status.get("available", false)):
		app._show_message(str(gift_status.get("reason", "That ticket trade is unavailable.")))
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		return
	var rollback_run := app.run_state.capture_runtime_rollback()
	var inventory_before := app.inventory_ui.run_inventory_id_set()
	var rng := app.run_state.create_rng()
	var result: Dictionary = game.call("resolve_scalper_gift", app.run_state, app.run_state.current_environment, rng)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("message", "That ticket trade is unavailable.")))
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		return
	if not app._advance_environment_turns_checked(1):
		app.run_state.restore_runtime_rollback(rollback_run)
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		return
	GameModule.apply_result(app.run_state, result, rng)
	app.last_hook_result = result.duplicate(true)
	app.last_game_result = {}
	app.inventory_ui.show_item_found_popups(result, inventory_before)
	app.report_view.start_conclusion_animation(result, app.talk_queue.talk_dock_panel_rect())
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var source_event_id := str(context.get("source_event_id", "")).strip_edges()
	if not source_event_id.is_empty():
		app.run_state.resolve_event(source_event_id)
	app.run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
	app._show_message(str(result.get("message", "")))
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	app.talk_queue.refresh_talk_dock()
	app._apply_post_action_environment_interrupt("dialogue")
	app._refresh()


func _notify_tutorial_guide_dialogue_finished(entry: Dictionary, choice_definition: Dictionary, ok: bool) -> void:
	if not ok or not bool(choice_definition.get("end", false)) or app.coach_overlay == null:
		return
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var lesson_id := str(context.get("tutorial_lesson_id", "")).strip_edges()
	if lesson_id.is_empty():
		return
	app.coach_overlay.notify_dialogue_completed(lesson_id)


func _sal_starter_offer_summary() -> String:
	if app.meta_collection_service == null:
		return "Sal's offer is unavailable."
	var pending := app.meta_collection_service.pending_starter_buyback()
	if pending.is_empty():
		return "Sal has already closed the offer."
	var channel := str(pending.get("rare_channel", "edge")).replace("_", " ").capitalize()
	return "Sal taps the %s reading: %.2f%%. ‘Edge sample. I'll pay %d gold right now. Sell it back?’" % [
		channel,
		float(pending.get("rare_value", 0.0)) * 100.0,
		int(pending.get("offer_price", 0)),
	]


func sal_starter_offer_is_pending() -> bool:
	return app.meta_collection_service != null and not app.meta_collection_service.pending_starter_buyback().is_empty()


func resume_sal_starter_offer(manual_room_request: bool = false) -> bool:
	if not sal_starter_offer_is_pending():
		return false
	app.popup_choices.hide_event_choice_popup()
	return start_dialogue("sal_starter_offer", {
		"event_id": "dialogue:sal_starter_offer",
		"source": "sal_resale_tutorial",
		"source_object_id": "meta_sal:talk",
	}, manual_room_request)


func talk_to_sal() -> bool:
	if sal_starter_offer_is_pending():
		return resume_sal_starter_offer(true)
	return start_dialogue("sal_shop_talk", {
		"source": "sal_pawn_shop",
		"source_object_id": "meta_sal:talk",
	}, true)


func start_sal_routine_dialogue(kind: String) -> bool:
	if app.meta_collection_service == null:
		return false
	var snapshot := app.meta_collection_service.presentation_snapshot()
	var pool: Array[String] = ["sal_purchase_1", "sal_purchase_2"]
	var history: Variant
	if kind == "sale":
		pool = ["sal_sale_1", "sal_sale_2"]
		history = snapshot.get("sale_history")
	else:
		var resale: Variant = snapshot.get("sal_resale")
		if resale is Dictionary:
			history = resale.get("purchase_history")
	var count: int = history.size() if history is Array else 0
	var index := posmod(maxi(0, count - 1), pool.size())
	return start_dialogue(pool[index], {
		"source": "sal_%s" % kind,
		"source_object_id": "meta_sal:talk",
	})


func _resolve_sal_starter_dialogue_choice(entry: Dictionary, choice_id: String) -> void:
	var choice := "sell_back" if choice_id == "sal_starter_sell_back" else "keep"
	var result: Dictionary = app.meta_collection_service.resolve_starter_buyback(choice)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("message", "Sal's offer could not be resolved.")))
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		return
	var save_error := app.meta_collection_service.save()
	if save_error != OK:
		app.meta_collection_service.load()
		app._show_message("Sal's offer could not be saved, so nothing changed.")
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		return
	var environment_applied := app.meta_items.apply_meta_environment(app.meta_session_location_id)
	if not bool(environment_applied.get("ok", false)):
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		return
	app.run_state.complete_talk_event_resolution(str(entry.get("event_id", "dialogue:sal_starter_offer")))
	app.meta_items.refresh_meta_item_interaction()
	app.talk_queue.refresh_talk_dock()
	app._show_message(str(result.get("message", "Sal's offer is closed.")))
	var continuation := "sal_starter_mocking_relist" if choice == "sell_back" else "sal_starter_kept"
	start_dialogue(continuation, {
		"source": "sal_resale_tutorial",
		"source_object_id": "meta_sal:talk",
	})
	app._refresh()


func tutorial_acknowledgement(entry: Dictionary) -> Dictionary:
	var dialogue := app.library.dialogue(str(entry.get("dialogue_id", "")).strip_edges())
	var node_id := str(entry.get("current_node", dialogue.get("start", ""))).strip_edges()
	var node := dialogue_node(dialogue, node_id)
	var choices: Variant = node.get("choices")
	if not choices is Array or choices.size() != 1 or not choices[0] is Dictionary:
		return {}
	var choice: Dictionary = choices[0]
	if not bool(choice.get("end", false)) or not dialogue_choice_effects(choice).is_empty():
		return {}
	return choice


func dialogue_choice_definition(node: Dictionary, choice_id: String) -> Dictionary:
	var choices: Array = node.get("choices", []) if typeof(node.get("choices", [])) == TYPE_ARRAY else []
	for choice_value in choices:
		if typeof(choice_value) == TYPE_DICTIONARY and str((choice_value as Dictionary).get("id", "")) == choice_id:
			return (choice_value as Dictionary).duplicate(true)
	return {}


func _dialogue_choice_event_definition(entry: Dictionary, option: Dictionary, choice: Dictionary, effects: Dictionary) -> Dictionary:
	var choice_id := str(choice.get("id", "")).strip_edges()
	return {
		"id": str(entry.get("event_id", "dialogue")),
		"display_name": str(option.get("display_name", "Talk")),
		"type": "social",
		"interaction_mode": "triggered",
		"scopes": ["any"],
		"trigger": {"type": "manual"},
		"payload": {
			"summary": str(option.get("summary", "")),
			"choices": [{
				"id": choice_id,
				"label": str(choice.get("label", choice_id)),
				"text": str(choice.get("text", choice.get("label", choice_id))),
				"consequences": effects,
			}],
		},
	}


func queue_normal_grand_host_greeting(previous_environment: Dictionary) -> void:
	if app.run_state == null or app.run_state.is_tutorial_run():
		return
	if str(app.run_state.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_ARCHETYPE_ID:
		return
	if app.run_state.is_grand_casino_environment(previous_environment):
		return
	if bool(app.run_state.narrative_flags.get("grand_host_greeting_seen", false)):
		return
	if _enqueue_normal_grand_host_greeting_without_refresh(true):
		app.run_state.narrative_flags["grand_host_greeting_seen"] = true


func _enqueue_normal_grand_host_greeting_without_refresh(preserve_recent_result_feedback: bool = false) -> bool:
	if app.run_state == null or app.library == null or app.run_state.is_terminal():
		return false
	var dialogue := app.library.dialogue(NORMAL_GRAND_HOST_DIALOGUE_ID)
	if dialogue.is_empty():
		return false
	var pending := app.run_state.pending_talk_event(NORMAL_GRAND_HOST_TALK_EVENT_ID)
	if not pending.is_empty():
		var pending_speaker: Dictionary = pending.get("speaker", {}) if typeof(pending.get("speaker", {})) == TYPE_DICTIONARY else {}
		var pending_context: Dictionary = pending.get("context", {}) if typeof(pending.get("context", {})) == TYPE_DICTIONARY else {}
		if str(pending.get("dialogue_id", "")) != NORMAL_GRAND_HOST_DIALOGUE_ID \
				or str(pending.get("source", "")) != "dialogue" \
				or str(pending_context.get("source", "")) != NORMAL_GRAND_HOST_SOURCE \
				or str(pending_context.get("source_object_id", "")) != NORMAL_GRAND_HOST_SOURCE_OBJECT_ID \
				or str(pending_speaker.get("character_id", "")) != "vivienne_grand_host":
			return false
		app.talk_queue.refresh_talk_dock()
		app._show_message("Conversation is already open.")
		return true
	if not preserve_recent_result_feedback:
		app._clear_recent_result_feedback()
	var speaker: Dictionary = dialogue.get("speaker", {}) if typeof(dialogue.get("speaker", {})) == TYPE_DICTIONARY else {}
	speaker = app._resolve_character_speaker(app.talk_queue.normalized_talk_speaker(speaker), NORMAL_GRAND_HOST_DIALOGUE_ID, str(speaker.get("voice_line_key", "")))
	var start_node := str(dialogue.get("start", "")).strip_edges()
	var scenario_transition_message := app.scenario_actions.consume_scenario_transitions()
	if not scenario_transition_message.is_empty():
		app._show_message(scenario_transition_message)
		app.autosaves.save_run("Room presentation saved.")
	var context := {
		"trigger": "dialogue",
		"type": "dialogue",
		"dialogue_id": NORMAL_GRAND_HOST_DIALOGUE_ID,
		"source": NORMAL_GRAND_HOST_SOURCE,
		"source_object_id": NORMAL_GRAND_HOST_SOURCE_OBJECT_ID,
		"environment_snapshot": RunState.environment_context_snapshot(app.run_state.current_environment),
	}
	if not app.run_state.enqueue_dialogue(NORMAL_GRAND_HOST_DIALOGUE_ID, NORMAL_GRAND_HOST_TALK_EVENT_ID, speaker, start_node, "dialogue", context):
		return false
	app.talk_queue.refresh_talk_dock()
	app._show_message("Talking to %s." % str(speaker.get("name", dialogue.get("display_name", "the room"))))
	return true


func _linda_cage_choice_status(choice_id: String) -> Dictionary:
	if app.run_state == null:
		return {"enabled": false, "reason": "No active run."}
	var model: Dictionary = app.CageCounterViewModelScript.build(app.run_state)
	var balance: Dictionary = model.get("balance", {}) if typeof(model.get("balance", {})) == TYPE_DICTIONARY else {}
	var card: Dictionary = model.get("card", {}) if typeof(model.get("card", {})) == TYPE_DICTIONARY else {}
	match choice_id:
		"cage_buy_25":
			var cost_25 := 25 * maxi(1, int(balance.get("rate", 1)))
			return {"enabled": app.run_state.bankroll >= cost_25, "reason": "Needs $%d cash." % cost_25}
		"cage_buy_50":
			var cost_50 := 50 * maxi(1, int(balance.get("rate", 1)))
			return {"enabled": app.run_state.bankroll >= cost_50, "reason": "Needs $%d cash." % cost_50}
		"cage_cashout_all":
			return {"enabled": app.run_state.grand_casino_chips > 0, "reason": "No chips to redeem."}
		"cage_claim_card":
			return {"enabled": bool(card.get("can_claim", false)), "reason": str(card.get("review_detail", "No tier is ready."))}
		"cage_finish_tutorial_card":
			var can_finish := app.run_state.is_tutorial_run() \
				and str(app.run_state.demo_objective_status().get("players_card_tier", "")) == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE \
				and not bool(app.run_state.narrative_flags.get("demo_victory", false))
			return {"enabled": can_finish, "reason": "Linda has not issued a tutorial card to collect."}
		"cage_comp_drink":
			var drink_status := app.run_state.grand_casino_players_card_comp_result("drink")
			return {"enabled": bool(drink_status.get("ok", false)), "reason": str(drink_status.get("message", "No drink comp is ready."))}
		"cage_comp_suite":
			var suite_status := app.run_state.grand_casino_players_card_comp_result("suite_rest")
			return {"enabled": bool(suite_status.get("ok", false)), "reason": str(suite_status.get("message", "No suite rest is ready."))}
		"cage_comp_look_away":
			return {"enabled": bool(app.run_state.narrative_flags.get("grand_casino_linda_look_away_available", false)), "reason": "Linda has no look-away ready."}
	return {}


func _resolve_linda_cage_service_choice(entry: Dictionary, choice_id: String) -> void:
	var status := _linda_cage_choice_status(choice_id)
	if not bool(status.get("enabled", true)):
		app._show_message(str(status.get("reason", "That counter action is unavailable.")))
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		return
	match choice_id:
		"cage_buy_25":
			if buy_cage_chips(25) and app.run_state.is_tutorial_run():
				app.run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
		"cage_buy_50":
			buy_cage_chips(50)
		"cage_cashout_all":
			_cash_out_cage_chips()
		"cage_claim_card":
			app.run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
			app.talk_queue.refresh_talk_dock()
			complete_cage_players_card_review()
		"cage_finish_tutorial_card":
			app.run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
			app.talk_queue.refresh_talk_dock()
			_resume_tutorial_linda_bronze_finish(true)
		"cage_comp_drink":
			_use_cage_players_card_comp("drink")
		"cage_comp_suite":
			_use_cage_players_card_comp("suite_rest")
		"cage_comp_look_away":
			app._show_message("Linda will look away automatically from the next small heat gain. It is ready now.")
		"cage_ambient":
			app.run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
			app.talk_queue.refresh_talk_dock()
			_start_linda_ambient_dialogue({"object_id": "casino_fixture:cage_counter"})
	app.talk_queue.refresh_talk_dock()
	app._refresh()


func _resume_tutorial_linda_bronze_finish(manual_room_request: bool = false) -> bool:
	if app.run_state == null or not app.run_state.is_tutorial_run() \
			or bool(app.run_state.narrative_flags.get("demo_victory", false)) \
			or str(app.run_state.demo_objective_status().get("players_card_tier", "")) != RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE:
		return false
	return start_dialogue("tutorial_linda_bronze_finish", {
		"event_id": "dialogue:tutorial_linda_bronze_finish",
		"source": "tutorial_bronze_review_resume",
		"source_object_id": "casino_fixture:cage_counter",
	}, manual_room_request)


func queue_tutorial_linda_exit_guardrail() -> bool:
	var node_id := _tutorial_linda_exit_guardrail_node()
	if node_id.is_empty():
		return false
	var serial := maxi(0, int(app.run_state.narrative_flags.get("tutorial_linda_exit_guardrail_serial", 0))) + 1
	var queued := enqueue_tutorial_dialogue_without_refresh(
		TUTORIAL_HOST_DIALOGUE_ID,
		node_id,
		"tutorial_intervention:linda_exit:%d" % serial,
		"tutorial_linda_exit_guardrail"
	)
	if queued:
		app.run_state.narrative_flags["tutorial_linda_exit_guardrail_serial"] = serial
	return queued


func _tutorial_linda_exit_guardrail_node() -> String:
	if app.run_state == null or not app.run_state.is_tutorial_run():
		return ""
	var completed: Dictionary = app.run_state.narrative_flags.get("tutorial_lessons_completed", {}) if typeof(app.run_state.narrative_flags.get("tutorial_lessons_completed", {})) == TYPE_DICTIONARY else {}
	var objective := app.run_state.demo_objective_status()
	if str(objective.get("players_card_tier", "")) == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE \
			and not bool(app.run_state.narrative_flags.get("demo_victory", false)):
		return TUTORIAL_LINDA_COLLECT_CARD_REMINDER_NODE
	if bool(completed.get("tutorial_reopen_linda", false)) \
			and not bool(completed.get("tutorial_claim_bronze", false)) \
			and bool(objective.get("players_card_ready_to_claim", false)):
		return TUTORIAL_LINDA_CLAIM_CARD_REMINDER_NODE
	if bool(completed.get("tutorial_open_linda", false)) \
			and not bool(completed.get("tutorial_buy_cage_chips", false)) \
			and app.run_state.grand_casino_chips <= 0:
		return TUTORIAL_LINDA_BUY_CHIPS_REMINDER_NODE
	return ""


func start_lender_conversation(lender_id: String, mode: String, manual_request: bool = false) -> bool:
	if not app.room_catalog.room_action_authority_available():
		return false
	if app.run_state == null or app.library == null:
		return false
	var clean_id := lender_id.strip_edges()
	var clean_mode := mode.strip_edges().to_lower()
	if clean_id.is_empty() or not ["borrow", "repay", "pawn"].has(clean_mode):
		return false
	var definition := app.library.lender(clean_id)
	if definition.is_empty():
		app._show_message("That lender is not available.")
		return false
	var event_id := "lender_conversation:%s:%s" % [clean_mode, clean_id]
	if not app.run_state.pending_talk_event(event_id).is_empty():
		app.talk_queue.refresh_talk_dock()
		app._show_message("Conversation is already open.")
		app._refresh()
		return true
	var speaker: Dictionary = definition.get("speaker", {}) if typeof(definition.get("speaker", {})) == TYPE_DICTIONARY else {}
	if speaker.is_empty():
		speaker = {
			"role": "lender",
			"name": str(definition.get("display_name", "Unknown")),
			"presentation": "faceless_silhouette",
			"portrait_count": 1,
			"face_layers": [],
			"bind": "none",
		}
	var context := {
		"trigger": "lender_conversation",
		"type": "lender_conversation",
		"lender_id": clean_id,
		"lender_mode": clean_mode,
		"source_object_id": "lender:%s" % clean_id,
	}
	if manual_request:
		context["source"] = "event_object"
	var lender_line_key := "loan_offer" if clean_mode == "borrow" else "loan_repayment" if clean_mode == "repay" else "pawn_offer"
	speaker = app._resolve_character_speaker(app.talk_queue.normalized_talk_speaker(speaker), clean_id, lender_line_key)
	if not app.run_state.enqueue_triggered_event(event_id, "lender", context, {
		"presentation": "talk",
		"speaker": speaker,
	}):
		app._show_message("Conversation is already queued.")
		app._refresh()
		return false
	app.talk_queue.refresh_talk_dock()
	app._show_message("Talking to %s." % str(speaker.get("name", definition.get("display_name", "Unknown"))))
	app.autosaves.queue_save("Autosaved.", 1)
	app._refresh_after_environment_selection()
	return true


func is_lender_conversation_entry(entry: Dictionary) -> bool:
	if entry.is_empty():
		return false
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	return str(context.get("type", "")) == "lender_conversation"


func lender_conversation_option(entry: Dictionary) -> Dictionary:
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var lender_id := str(context.get("lender_id", "")).strip_edges()
	var mode := str(context.get("lender_mode", "borrow")).strip_edges().to_lower()
	if lender_id.is_empty() or app.library == null:
		return {}
	var definition := app.library.lender(lender_id)
	if definition.is_empty():
		return {}
	var display_name := str(definition.get("display_name", lender_id.replace("_", " ").capitalize()))
	var topic := "Loan Offer"
	var summary := str(definition.get("description", "They want to discuss a loan."))
	var accept_label := "Accept Offer"
	var consequence_summary := "Take the offered loan and its debt."
	var loan_terms := {}
	var enabled := true
	var disabled_reason := ""
	if mode == "repay":
		var repayment := app.run_state.lender_repayment_status(lender_id) if app.run_state != null else {}
		var payoff := maxi(0, int(repayment.get("payoff_amount", 0)))
		topic = "Loan Repayment"
		summary = "%s addresses the $%d payoff on your active loan." % [display_name, payoff]
		accept_label = "Pay $%d" % payoff
		consequence_summary = "Pay off this lender debt."
		enabled = bool(repayment.get("available", false)) and bool(repayment.get("enabled", false))
		disabled_reason = str(repayment.get("disabled_reason", "This loan cannot be repaid right now."))
	elif mode == "pawn":
		topic = "Pawn Services"
		summary = "%s addresses collateral, cash, and any open pawn tickets." % display_name
		accept_label = "Review Collateral"
		consequence_summary = "Open the pawn counter."
	else:
		var lender_option := app.transactions.lender_hook(lender_id)
		if lender_option.is_empty():
			return {}
		var terms_summary := str(lender_option.get("terms_summary", "")).strip_edges()
		loan_terms = FoundationMain.JsonCoerceScript._copy_dict(lender_option.get("loan_terms", {}))
		summary = str(lender_option.get("summary", definition.get("description", "They make a loan offer."))).strip_edges()
		consequence_summary = terms_summary if not terms_summary.is_empty() else "Accepting creates an active obligation."
		enabled = bool(lender_option.get("enabled", true))
		disabled_reason = str(lender_option.get("disabled_reason", "This offer is not available right now."))
	return {
		"id": str(entry.get("event_id", "lender_conversation:%s:%s" % [mode, lender_id])),
		"display_name": topic,
		"type": "lender_conversation",
		"interaction_mode": "triggered",
		"summary": summary.strip_edges(),
		"choices": [
			{
				"id": "accept",
				"label": accept_label,
				"text": summary.strip_edges(),
				"consequence_summary": consequence_summary,
				"loan_terms": loan_terms,
				"enabled": enabled,
				"disabled_reason": "" if enabled else disabled_reason,
				"requires_confirm": mode == "borrow",
			},
			{
				"id": "decline",
				"label": "Not Now",
				"text": "End the conversation without making a deal.",
				"consequence_summary": "Leave the conversation.",
				"enabled": true,
				"requires_confirm": false,
			},
		],
	}


func resolve_lender_conversation_choice(entry: Dictionary, choice_id: String) -> void:
	if app.run_state == null:
		return
	var event_id := str(entry.get("event_id", ""))
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var lender_id := str(context.get("lender_id", "")).strip_edges()
	var mode := str(context.get("lender_mode", "borrow")).strip_edges().to_lower()
	if choice_id == "decline":
		app.run_state.complete_talk_event_resolution(event_id)
		app._show_message("You leave the offer on the table.")
		app.autosaves.save_run("Autosaved.")
		app.talk_queue.refresh_talk_dock()
		app._refresh()
		return
	if choice_id != "accept" or lender_id.is_empty():
		app._show_message("That conversation option is not available.")
		return
	var option := lender_conversation_option(entry)
	var choice := app._event_choice(option, choice_id)
	if choice.is_empty() or not bool(choice.get("enabled", true)):
		app._show_message(str(choice.get("disabled_reason", "That option is no longer available.")))
		app._refresh()
		return
	if mode == "repay":
		if app.transactions.execute_lender_repayment(lender_id):
			app.run_state.complete_talk_event_resolution(event_id)
			app.talk_queue.refresh_talk_dock()
	elif mode == "pawn":
		app.run_state.complete_talk_event_resolution(event_id)
		app.talk_queue.refresh_talk_dock()
		app.open_pawn_counter(lender_id)
	else:
		app.transactions.use_lender_hook_after_input_guard(lender_id, event_id)


func start_linda_cage_services(object_data: Dictionary) -> bool:
	if app.run_state == null or str(app.run_state.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
		app._show_message("Linda serves the account from the walkable Cage room.")
		app._refresh()
		return false
	return start_dialogue("linda_cage_services", {
		"source": "casino_cage_counter",
		"source_object_id": str(object_data.get("object_id", "casino_fixture:cage_counter")),
	}, true)  # Inspection counts as deliberate room input.


func buy_cage_chips(amount: int) -> bool:
	if app.run_state == null:
		return false
	var rollback_run := app.run_state.capture_runtime_rollback()
	var result := app.run_state.buy_grand_casino_chips(amount, app.run_state.grand_casino_chip_exchange_rate())
	if bool(result.get("ok", false)):
		if not app._advance_environment_turns_checked(1):
			app.run_state.restore_runtime_rollback(rollback_run)
			app.room_runtime.refresh_runtime_environment_views()
			return false
		if app.coach_overlay != null: app.coach_overlay.notify_action("cage:buy_chips")
		app.autosaves.save_run("Autosaved.")
	app._show_message(str(result.get("message", "The Cage could not complete that buy-in.")))
	app.talk_queue.refresh_talk_dock()
	app.room_runtime.refresh_runtime_environment_views()
	return bool(result.get("ok", false))


func _cash_out_cage_chips() -> void:
	if app.run_state == null:
		return
	var rollback_run := app.run_state.capture_runtime_rollback()
	var result := app.run_state.cash_out_grand_casino_chips(-1, app.run_state.grand_casino_chip_exchange_rate())
	if bool(result.get("ok", false)):
		if not app._advance_environment_turns_checked(1):
			app.run_state.restore_runtime_rollback(rollback_run)
			app.room_runtime.refresh_runtime_environment_views()
			return
		if app.coach_overlay != null: app.coach_overlay.notify_action("cage:cash_out")
		app.autosaves.save_run("Autosaved.")
	app._show_message(str(result.get("message", "The Cage could not complete that cash-out.")))
	app.talk_queue.refresh_talk_dock()
	app.room_runtime.refresh_runtime_environment_views()


func complete_cage_players_card_review() -> void:
	if app.run_state == null or app.library == null:
		return
	var rollback_run := app.run_state.capture_runtime_rollback()
	var claim_result := app.run_state.claim_grand_casino_players_card_tier()
	if not bool(claim_result.get("ok", false)):
		app._show_message(str(claim_result.get("message", "The Players Card tier is not ready.")))
		app.talk_queue.refresh_talk_dock()
		return
	if not bool(claim_result.get("review_required", false)):
		if not app._advance_environment_turns_checked(1):
			app.run_state.restore_runtime_rollback(rollback_run)
			app.room_runtime.refresh_runtime_environment_views()
			return
		if app.coach_overlay != null: app.coach_overlay.notify_action("cage:review")
		app.autosaves.save_run("Autosaved.")
		app._show_message(str(claim_result.get("message", "Linda issues the next Players Card tier.")))
		if app.run_state.is_tutorial_run() and str(claim_result.get("tier", "")) == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE:
			start_dialogue("tutorial_linda_bronze_finish", {
				"event_id": "dialogue:tutorial_linda_bronze_finish",
				"source": "tutorial_bronze_review",
				"source_object_id": "casino_fixture:cage_counter",
			})
		app.talk_queue.refresh_talk_dock()
		app.room_runtime.refresh_runtime_environment_views()
		return
	if app.coach_overlay != null: app.coach_overlay.notify_action("cage:review")
	var dialogue_id := "tutorial_linda_gold_review" if app.run_state.is_tutorial_run() else "linda_gold_review"
	if not start_dialogue(dialogue_id, {"source": "cage_gold_review", "source_object_id": "casino_fixture:cage_counter"}, true):
		app._show_message("Linda's Gold review is unavailable.")


func _use_cage_players_card_comp(comp_id: String) -> void:
	if app.run_state == null:
		return
	var rollback_run := app.run_state.capture_runtime_rollback()
	var result := app.run_state.grand_casino_players_card_comp_result(comp_id)
	if bool(result.get("ok", false)):
		GameModule.apply_result(app.run_state, result)
		app.game_audio.play_result_drink_audio_cue(result)
		var duration_minutes := maxi(0, int(result.get("duration_minutes", 0)))
		if duration_minutes > 0:
			var clock_result := app.run_state.advance_game_clock_minutes(duration_minutes)
			if not bool(clock_result.get("ok", false)):
				app.run_state.restore_runtime_rollback(rollback_run)
				app._show_message(str(FoundationMain.JsonCoerceScript._copy_array(clock_result.get("errors", []))[0]) if not FoundationMain.JsonCoerceScript._copy_array(clock_result.get("errors", [])).is_empty() else "Time could not advance safely.")
				app.room_runtime.refresh_runtime_environment_views()
				return
		else:
			if not app._advance_environment_turns_checked(1):
				app.run_state.restore_runtime_rollback(rollback_run)
				app.room_runtime.refresh_runtime_environment_views()
				return
		app.last_hook_result = result.duplicate(true)
		app.room_runtime.advance_alcohol_absorption()
		app.autosaves.save_run("Autosaved.")
	app._show_message(str(result.get("message", "Linda cannot use that comp right now.")))
	app.talk_queue.refresh_talk_dock()
	app.room_runtime.refresh_runtime_environment_views()


func _start_linda_ambient_dialogue(object_data: Dictionary) -> bool:
	if app.run_state == null:
		return false
	var status := app.run_state.demo_objective_status()
	var tier_id := str(status.get("players_card_tier", RunState.GRAND_CASINO_PLAYERS_CARD_TIER_NONE))
	if not bool(status.get("players_card_eligible", false)) or RunState.GRAND_CASINO_PLAYERS_CARD_TIERS.find(tier_id) < RunState.GRAND_CASINO_PLAYERS_CARD_TIERS.find(RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE):
		app._show_message("Linda keeps the account formal until Bronze recognition.")
		app._refresh()
		return true
	var ambient_ids := ["linda_main_floor_ambient_1", "linda_main_floor_ambient_2", "linda_main_floor_ambient_3"]
	var encounter_index := maxi(0, int(app.run_state.narrative_flags.get("grand_casino_linda_ambient_count", 0)))
	var dialogue_id := str(ambient_ids[encounter_index % ambient_ids.size()])
	app.run_state.narrative_flags["grand_casino_linda_ambient_count"] = encounter_index + 1
	return start_dialogue(dialogue_id, {
		"source": "casino_host_desk",
		"source_object_id": str(object_data.get("object_id", "casino_fixture:host_desk")),
	})
