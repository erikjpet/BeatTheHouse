extends RefCounted

const Counter := preload("res://scripts/ui/home/counter.gd")

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func start_conclusion_animation(result: Dictionary, popup_rect: Rect2) -> void:
	var animation_id := str(result.get("conclusion_animation", "")).strip_edges()
	if animation_id != "bankroll_transfer" or not bool(result.get("ok", false)):
		return
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	var bankroll_delta := int(result.get("bankroll_delta", deltas.get("bankroll_delta", 0)))
	if bankroll_delta <= 0:
		return
	finish_conclusion_animation()
	var reduce_motion := app._reduce_motion_enabled()
	var bill_count := clampi(5 + (bankroll_delta % 4), 5, 8)
	app.conclusion_animation_snapshot = {
		"kind": animation_id,
		"active": not reduce_motion,
		"reduce_motion": reduce_motion,
		"pulse": reduce_motion,
		"bill_count": 0 if reduce_motion else bill_count,
		"bankroll_delta": bankroll_delta,
		"duration_msec": 0 if reduce_motion else 900,
	}
	if reduce_motion or app.conclusion_animation_overlay == null:
		if app.conclusion_animation_overlay != null:
			app.conclusion_animation_overlay.visible = false
		return
	app._clear(app.conclusion_animation_overlay)
	app.conclusion_animation_overlay.visible = true
	app.conclusion_animation_overlay.move_to_front()
	var overlay_rect := app.conclusion_animation_overlay.get_global_rect()
	var start := popup_rect.get_center()
	if popup_rect.size == Vector2.ZERO:
		start = overlay_rect.get_center()
	var end := Vector2(96, 24)
	if app.status_label != null:
		end = app.status_label.get_global_rect().get_center()
	start -= overlay_rect.position
	end -= overlay_rect.position
	for index in range(bill_count):
		var bill := TextureRect.new()
		bill.texture = FoundationMain.UIArtScript.control_icon("cash_transfer")
		bill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bill.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bill.custom_minimum_size = Vector2(18, 18)
		bill.size = Vector2(18, 18)
		bill.position = start + Vector2(float(index % 3) * 5.0, float(index / 3) * 4.0)
		bill.modulate = Color("#69f0ae")
		app.conclusion_animation_overlay.add_child(bill)
		var tween := app.create_tween()
		app.conclusion_animation_tweens.append(tween)
		var delay := float(index) * 0.045
		var duration := 0.62 + float(index % 3) * 0.06
		tween.tween_property(bill, "position", end + Vector2(float(index % 2) * 3.0, 0.0), duration).set_delay(delay)
		tween.parallel().tween_property(bill, "modulate:a", 0.0, duration * 0.45).set_delay(delay + duration * 0.55)
	var cleanup := app.create_tween()
	app.conclusion_animation_tweens.append(cleanup)
	cleanup.tween_interval(0.94)
	cleanup.tween_callback(finish_conclusion_animation)


func finish_conclusion_animation() -> void:
	var active_tweens := app.conclusion_animation_tweens
	app.conclusion_animation_tweens = []
	for tween in active_tweens:
		if is_instance_valid(tween) and tween.is_valid():
			tween.kill()
	if app.conclusion_animation_overlay != null:
		app._clear(app.conclusion_animation_overlay)
		app.conclusion_animation_overlay.visible = false
	app.conclusion_animation_snapshot["active"] = false


func refresh_consequence_labels() -> void:
	var has_recent_consequence := false
	if app.consequence_panel != null:
		app.consequence_panel.visible = has_recent_consequence
		app.consequence_panel.custom_minimum_size = Vector2(0, 0)
	if app.consequence_heading_label != null:
		app.consequence_heading_label.visible = has_recent_consequence
	if app.message_label != null:
		app.message_label.visible = false
	if app.consequence_state_label != null:
		app.consequence_state_label.visible = false
	if app.consequence_result_label != null:
		app.consequence_result_label.visible = false
	if app.consequence_story_label != null:
		app.consequence_story_label.visible = false
	if app.consequence_cards_scroll != null:
		app.consequence_cards_scroll.visible = has_recent_consequence
	if app.consequence_cards_list != null and app.consequence_cards_list.get_child_count() > 0:
		app._clear(app.consequence_cards_list)


func victory_container_item_choices() -> Array:
	if app.run_state == null or app.library == null:
		return []
	return app.RunReportViewModelScript.carried_keepsake_choices(RunState.ItemGrants.CarryRules.prize_items(app.run_state), app.RunReportViewModelScript.catalog_by_id(app.library.items),
		app.run_state.challenge_modifiers().get("meta_collection_loadout", []))


func consequence_view_snapshot() -> Dictionary:
	if app.run_state == null:
		return {}
	var recent_result := recent_result_snapshot()
	var deltas: Dictionary = recent_result.get("deltas", {})
	var recent_message := app._player_facing_text(str(recent_result.get("message", "")))
	if recent_message.is_empty() and app.message_label != null:
		recent_message = app._player_facing_text(app.message_label.text)
	if app.presented_bankroll_hold_active:
		recent_message = "Result resolving."
	return app.TerminalConsequenceViewModelScript.consequence_snapshot(app.run_state, {
		"recent_result": recent_result,
		"recent_bankroll_delta": app._visible_recent_bankroll_delta(int(recent_result.get("bankroll_delta", deltas.get("bankroll_delta", 0)))),
		"recent_message": recent_message,
		"suspicion_cues": _suspicion_cue_view_list(),
		"security_cues": _security_cue_view_list(),
		"story_messages": _story_message_view_list(),
		"inventory_items": inventory_view_list(),
		"debt_items": debt_view_list(),
		"flag_labels": _flag_view_list(),
		"travel_choices": app._travel_choice_view_list(),
		"pressure": app._run_pressure_view(),
		"presented_bankroll": app._presented_bankroll(),
		"economy": economy_cue_text(),
		"current_game_active": app.current_game != null,
		"item_labeler": item_id_list_label,
		"travel_labeler": travel_id_list_label,
	})


func refresh_environment_result_feedback() -> void:
	if app.environment_result_panel == null:
		return
	if app._is_failure_screen() or app._is_victory_screen():
		app.environment_result_panel.visible = false
		return
	var view := environment_result_feedback_view()
	var visible := bool(view.get("visible", false))
	app.environment_result_panel.visible = visible
	if not visible:
		return
	var bankroll_delta := int(view.get("bankroll_delta", 0))
	var suspicion_delta := int(view.get("suspicion_delta", 0))
	var result: Dictionary = view.get("result", {})
	var accent := _environment_result_feedback_accent(result, bankroll_delta, suspicion_delta)
	var home := app._is_meta_session() or app.run_state.is_current_home_environment()
	if home or accent == VisualStyle.CYAN_2:
		accent = Counter.GOLD
	app.environment_result_panel.add_theme_stylebox_override("panel", Counter.plate(Counter.FELT, Counter.EDGE if accent == Counter.GOLD else accent, 5))
	if app.environment_result_title_label != null:
		app.environment_result_title_label.text = str(view.get("title", "Result")).left(28)
		app._set_control_font_color(app.environment_result_title_label, accent)
	if app.environment_result_body_label != null:
		app.environment_result_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		app.environment_result_body_label.text = str(view.get("text", ""))
		app._set_control_font_color(app.environment_result_body_label, Counter.CREAM)


func environment_result_feedback_view() -> Dictionary:
	if app.run_state == null:
		return {"visible": false}
	if app._current_game_embeds_result_feedback():
		return {"visible": false}
	var result := {} if not app.immediate_environment_acknowledgement.is_empty() else recent_result_snapshot()
	var deltas: Dictionary = result.get("deltas", {})
	var bankroll_delta := int(result.get("bankroll_delta", deltas.get("bankroll_delta", 0)))
	var outcome_delta: Variant = result.get("outcome_bankroll_delta", bankroll_delta)
	if _feedback_is_integer(outcome_delta):
		bankroll_delta = int(outcome_delta)
	var suspicion_delta := int(result.get("suspicion_delta", deltas.get("suspicion_delta", 0)))
	var message := app.immediate_environment_acknowledgement if not app.immediate_environment_acknowledgement.is_empty() else outcome_message(result)
	var currency_lead := _environment_result_currency_lead(result, suspicion_delta)
	var round_net_lead := _round_net_feedback_lead(result)
	if _recorded_result_game(result) != null and _recorded_result_game(result).uses_round_net_feedback() and round_net_lead.is_empty() and str(result.get("currency", "")) not in ["cash", "chips"]:
		bankroll_delta = int(result.get("bankroll_delta", deltas.get("bankroll_delta", 0)))
	if not currency_lead.is_empty():
		bankroll_delta = 0
		message = "%s\n%s" % [currency_lead, message]
	if not round_net_lead.is_empty():
		bankroll_delta = 0
		message = "%s\n%s" % [round_net_lead, message]
	if message.is_empty() and app.message_label != null:
		message = app._player_facing_text(app.message_label.text)
	if message.strip_edges().is_empty() and bankroll_delta == 0 and suspicion_delta == 0:
		return {"visible": false}
	return {
		"visible": true,
		"anchor": "environment_panel_top_right",
		"interaction_kind": "informational_result",
		"dismissible": true,
		"title": "Result",
		"text": _environment_result_feedback_text(message,
			0 if GameModule.travel_fare_covers_delta(result, bankroll_delta) else bankroll_delta,
			0 if not currency_lead.is_empty() else suspicion_delta),
		"message": message,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"object_id": outcome_object_id(result),
		"music_outcome_schedule": FoundationMain.JsonCoerceScript._copy_dict(result.get("music_outcome_schedule", app.last_music_outcome_schedule)),
		"result": result.duplicate(true),
	}


func _environment_result_feedback_text(message: String, bankroll_delta: int, suspicion_delta: int) -> String:
	var base := app._player_facing_text(message).strip_edges()
	if base.is_empty():
		base = "Outcome recorded."
	var delta_parts: Array[String] = []
	if bankroll_delta != 0:
		delta_parts.append("$%+d" % bankroll_delta)
	if suspicion_delta != 0:
		delta_parts.append("Heat %+d" % suspicion_delta)
	if delta_parts.is_empty():
		return base
	var suffix := "  %s" % " / ".join(delta_parts)
	return "%s%s" % [base, suffix]


func _environment_result_currency_lead(result: Dictionary, suspicion_delta: int) -> String:
	if bool(result.get("applied_currency_unknown", false)):
		var unknown_lead := "Chip loss unknown; penalty %d chips." % absi(int(result.get("nominal_bankroll_delta", 0)))
		return unknown_lead + (" Heat %+d" % suspicion_delta if suspicion_delta != 0 else "")
	var applied := GameModule.applied_currency_settlement(result)
	var settlement := FoundationMain.JsonCoerceScript._copy_dict(result.get("settlement", {}))
	if applied.is_empty():
		if str(result.get("currency", settlement.get("currency", ""))) != "chips" or not result.has("currency_delta") and not settlement.has("delta"):
			return ""
	var raw_delta: Variant = applied.get("delta", result.get("currency_delta", settlement.get("delta", null)))
	if typeof(raw_delta) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(raw_delta)) or float(raw_delta) != float(int(raw_delta)):
		return ""
	var delta := int(raw_delta)
	var lead := "Chip change: %+d chips." % delta
	if suspicion_delta != 0:
		lead += " Heat %+d" % suspicion_delta
	return lead


func _feedback_is_integer(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and float(value) == float(int(value))


func _environment_result_feedback_accent(result: Dictionary, bankroll_delta: int, suspicion_delta: int) -> Color:
	var tone := _outcome_card_tone(result, bankroll_delta, suspicion_delta)
	match tone:
		"risk":
			return VisualStyle.PINK_2
		"cost":
			return VisualStyle.ORANGE
		"positive":
			return VisualStyle.TEAL
		_:
			return VisualStyle.CYAN_2


func _outcome_card_tone(_result: Dictionary, bankroll_delta: int, suspicion_delta: int) -> String:
	if suspicion_delta > 0:
		return "risk"
	if bankroll_delta < 0:
		return "cost"
	if bankroll_delta > 0:
		return "positive"
	return "neutral"


func item_id_list_label(items: Array) -> String:
	var labels: Array = []
	for item in items:
		var item_id := str(item)
		var item_definition := app.library.item(item_id) if app.library != null else {}
		labels.append(str(item_definition.get("display_name", app._label_from_id(item_id))) if not item_definition.is_empty() else app._label_from_id(item_id))
	return ", ".join(labels)


func travel_id_list_label(items: Array) -> String:
	var labels: Array = []
	for item in items:
		var target_id := str(item)
		if target_id.is_empty():
			continue
		var route := app.library.route(target_id) if app.library != null else {}
		var archetype := app._environment_archetype(target_id)
		var label := str(route.get("label", archetype.get("display_name", "")))
		if label.is_empty():
			label = app._travel_label_from_archetype(archetype, target_id)
		labels.append(label)
	return ", ".join(labels)


func recent_result_snapshot() -> Dictionary:
	if not app.last_hook_result.is_empty():
		return app.last_hook_result.duplicate(true)
	if not app.last_item_result.is_empty():
		return app.last_item_result.duplicate(true)
	if not app.last_game_result.is_empty():
		return app.last_game_result.duplicate(true)
	if app.current_game == null and not app.last_environment_runtime_result.is_empty():
		return app.last_environment_runtime_result.duplicate(true)
	return _result_from_story_log(app.run_state.story_log)


func recent_result_readonly() -> Dictionary:
	if not app.last_hook_result.is_empty():
		return app.last_hook_result
	if not app.last_item_result.is_empty():
		return app.last_item_result
	if not app.last_game_result.is_empty():
		return app.last_game_result
	if app.current_game == null and not app.last_environment_runtime_result.is_empty():
		return app.last_environment_runtime_result
	return _result_from_story_log(app.run_state.story_log)


func _result_from_story_log(entries: Array) -> Dictionary:
	for index in range(entries.size() - 1, -1, -1):
		var entry: Variant = entries[index]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var story_entry := entry as Dictionary
		if _story_is_unwagered_game_observation(story_entry):
			continue
		var message := str(story_entry.get("message", ""))
		if message.is_empty():
			message = story_entry_label(story_entry)
		var restored := GameModule.build_action_result({
			"ok": true,
			"type": str(story_entry.get("type", "story_summary")),
			"source_id": str(story_entry.get("id", story_entry.get("game_id", story_entry.get("item_id", "")))),
			"game_id": str(story_entry.get("game_id", "")),
			"action_id": str(story_entry.get("action_id", "")),
			"won": bool(story_entry.get("won", false)),
			"bankroll_delta": int(story_entry.get("bankroll_delta", 0)),
			"suspicion_delta": int(story_entry.get("suspicion_delta", 0)),
			"deltas": {
				"bankroll_delta": int(story_entry.get("bankroll_delta", 0)),
				"suspicion_delta": int(story_entry.get("suspicion_delta", 0)),
				"messages": [message],
				"ended": bool(story_entry.get("ended", false)),
			},
			"message": message,
			"environment_id": str(story_entry.get("environment_id", "")),
		})
		var feedback_keys := ["currency", "currency_delta", "chips_delta", "settlement", "message_key", "message_params", "nominal_bankroll_delta", "route_cost"]
		var recorded_game := _recorded_result_game(story_entry)
		if recorded_game != null:
			feedback_keys.append_array(recorded_game.story_feedback_keys())
		for key in feedback_keys:
			if story_entry.has(key):
				var value: Variant = story_entry[key]
				restored[key] = value.duplicate(true) if typeof(value) in [TYPE_DICTIONARY, TYPE_ARRAY] else value
		if _recorded_game_uses_chips(story_entry):
			restored["currency"] = "chips"
			if not restored.has("currency_delta"):
				var recorded_settlement := FoundationMain.JsonCoerceScript._copy_dict(restored.get("settlement", {}))
				restored["currency_delta"] = int(recorded_settlement.get("delta", story_entry.get("chips_delta", story_entry.get("bankroll_delta", 0))))
		var applied := GameModule.applied_currency_settlement(story_entry)
		if not applied.is_empty():
			restored["applied_currency_settlement"] = applied
			restored["currency"] = "chips"
			restored["currency_delta"] = int(applied.delta)
			restored["chips_delta"] = int(applied.chips_delta)
			restored["bankroll_delta"] = int(applied.cash_delta)
			restored["deltas"]["bankroll_delta"] = int(applied.cash_delta)
			restored["deltas"]["chips_delta"] = int(applied.chips_delta)
		elif _story_is_unmeasured_game_penalty(story_entry):
			restored["currency"] = "chips"
			restored["applied_currency_unknown"] = true
			restored["nominal_bankroll_delta"] = int(story_entry.get("nominal_bankroll_delta", story_entry.get("bankroll_delta", 0)))
			restored.erase("currency_delta")
			restored.erase("chips_delta")
			restored.erase("settlement")
			restored["bankroll_delta"] = 0
			restored["deltas"]["bankroll_delta"] = 0
			restored["message"] = recorded_game.unmeasured_penalty_message(story_entry, int(restored.nominal_bankroll_delta))
			restored["messages"] = [restored.message]
			restored["deltas"]["messages"] = [restored.message]
		elif str(restored.get("currency", "")) == "chips":
			var chip_delta := int(restored.get("currency_delta", story_entry.get("bankroll_delta", 0)))
			restored["chips_delta"] = chip_delta
			restored["bankroll_delta"] = 0
			restored["deltas"]["bankroll_delta"] = 0
			restored["deltas"]["chips_delta"] = chip_delta
		if not restored.has("currency") and _round_net_feedback_delta(restored) != null:
			var recorded_archetype := str(story_entry.get("environment_archetype_id", ""))
			if not recorded_archetype.is_empty() and not RunState.GRAND_CASINO_ARCHETYPE_IDS.has(recorded_archetype) and not app._environment_archetype(recorded_archetype).is_empty():
				restored["currency"] = "cash"
		var round_net: Variant = _round_net_feedback_delta(restored)
		if round_net != null:
			restored["outcome_bankroll_delta"] = int(round_net)
			if str(story_entry.get("message", "")).is_empty():
				restored["message"] = recorded_game.settled_round_message()
				restored["messages"] = [restored.message]
				restored["deltas"]["messages"] = [restored.message]
		return restored
	return {}


func _recorded_game_uses_chips(entry: Dictionary) -> bool:
	var game_id := str(entry.get("game_id", ""))
	if app.run_state == null or str(entry.get("type", "")) != "game_action" or not RunState.GRAND_CASINO_CHIP_GAME_IDS.has(game_id):
		return false
	if entry.has("currency"):
		return str(entry.get("currency", "")) == "chips"
	var settlement := FoundationMain.JsonCoerceScript._copy_dict(entry.get("settlement", {}))
	if settlement.has("currency"):
		return str(settlement.get("currency", "")) == "chips"
	var recorded_archetype := str(entry.get("environment_archetype_id", "")).strip_edges()
	var recorded_id := str(entry.get("environment_id", "")).strip_edges()
	var recorded_environment := {}
	if not recorded_archetype.is_empty():
		recorded_environment["archetype_id"] = recorded_archetype
	elif RunState.GRAND_CASINO_ARCHETYPE_IDS.has(recorded_id):
		recorded_environment["archetype_id"] = recorded_id
	elif not recorded_id.is_empty():
		recorded_environment["id"] = recorded_id
	else:
		return false
	return GameModule.presentation_currency_for_game(app.run_state, game_id, recorded_environment) == "chips"


func _suspicion_cue_view_list() -> Array:
	var cues: Array = app.run_state.suspicion.get("cues", [])
	var result: Array = []
	for index in range(cues.size() - 1, -1, -1):
		var cue: Variant = cues[index]
		if typeof(cue) != TYPE_DICTIONARY:
			continue
		var cue_data := cue as Dictionary
		var amount := int(cue_data.get("amount", 0))
		var label := app._label_from_id(str(cue_data.get("id", "cue")).replace(":", " "))
		if amount > 0:
			result.append("%s notices you (%+d heat)" % [label.left(36), amount])
		elif amount < 0:
			result.append("%s eases pressure (%+d heat)" % [label.left(36), amount])
		else:
			result.append(label.left(44))
		if result.size() >= 2:
			break
	return result


func _security_cue_view_list() -> Array:
	var result: Array = []
	for cue in FoundationMain.JsonCoerceScript._copy_array(app.run_state.current_environment.get("suspicion_cues", [])):
		var label := str(cue)
		if not label.is_empty():
			result.append(label)
	return result


func economy_cue_text() -> String:
	if app.presented_bankroll_hold_active:
		return "Stake on table"
	match app.run_state.economy():
		"insolvent":
			return "Broke: get help fast"
		"distressed":
			return "Cash distressed: all-ins are dangerous"
		"volatile":
			return "Cash volatile: confirm all-ins"
		"growing":
			return "Bankroll growing: room to press"
		_:
			return "Cash stable: normal stakes"


func inventory_view_list() -> Array:
	var result: Array = []
	if app.run_state == null:
		return result
	for entry in app.run_state.inventory:
		var item_id := RunState._inventory_item_id(entry)
		if item_id.is_empty():
			continue
		if entry is Dictionary:
			var label := str(entry.get("display_name", "")).strip_edges()
			result.append(label if not label.is_empty() else inventory_item_label(item_id))
		else:
			result.append(inventory_item_label(item_id, true))
	return result


func inventory_item_label(item_id: String, use_run_label: bool = false) -> String:
	var fallback := item_id.replace("_", " ").capitalize()
	if app.library == null:
		return fallback
	var definition := app.library.item(item_id)
	if not definition.is_empty():
		return str(definition.get("display_name", app._label_from_id(item_id) if use_run_label else fallback))
	var detail := app._refresh_run_action_service().inventory_item_detail(item_id)
	return str(detail.get("display_name", fallback))


func debt_view_list() -> Array:
	var result: Array = []
	for debt_entry in FoundationMain.JsonCoerceScript._copy_array(app.run_state.debt):
		if typeof(debt_entry) != TYPE_DICTIONARY:
			continue
		var debt_data := debt_entry as Dictionary
		result.append(_debt_entry_view_line(debt_data))
	return result


func _debt_entry_view_line(debt_data: Dictionary) -> String:
	var label := app._label_from_id(str(debt_data.get("lender_id", debt_data.get("id", "debt"))))
	var balance := int(debt_data.get("balance", 0))
	var status := app._label_from_id(str(debt_data.get("status", "active")))
	var schedule := _debt_schedule_text(debt_data)
	var kind := str(debt_data.get("debt_kind", "cash"))
	if kind == "favor":
		return "%s wants %d favor%s, %s (%s)" % [label, balance, "" if balance == 1 else "s", schedule, status]
	if kind == "pawn":
		var item_name := str(debt_data.get("collateral_item_name", debt_data.get("collateral_item_id", "collateral")))
		var principal := maxi(0, int(debt_data.get("principal", balance)))
		return "%s holds %s; borrowed %d, buy-back %d, %s (%s)" % [label, item_name, principal, balance, schedule, status]
	return "%s balance %d, %s (%s)" % [label, balance, schedule, status]


func _debt_schedule_text(debt_data: Dictionary) -> String:
	var status := str(debt_data.get("status", "active"))
	if status == "favor_due":
		return "favor due now"
	if status == "overdue":
		var pressure := int(debt_data.get("next_pressure_turns", 0))
		return "next pressure in %d turn%s" % [pressure, "" if pressure == 1 else "s"] if pressure > 0 else "overdue now"
	var turns := int(debt_data.get("turns_remaining", debt_data.get("deadline_turns", 0)))
	if turns <= 0:
		return "due now"
	return "due in %d turn%s" % [turns, "" if turns == 1 else "s"]


func _flag_view_list() -> Array:
	var result: Array = []
	for key in app.run_state.narrative_flags.keys():
		if _flag_value_is_visible(app.run_state.narrative_flags[key]):
			result.append(app._label_from_id(str(key)))
	result.sort()
	return result


func _flag_value_is_visible(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT:
			return int(value) != 0
		TYPE_FLOAT:
			return not is_zero_approx(float(value))
		TYPE_STRING:
			return not str(value).strip_edges().is_empty()
		TYPE_ARRAY:
			return not (value as Array).is_empty()
		TYPE_DICTIONARY:
			return not (value as Dictionary).is_empty()
		_:
			return value != null


func _story_message_view_list() -> Array:
	var result: Array = []
	for index in range(app.run_state.story_log.size() - 1, -1, -1):
		var entry: Variant = app.run_state.story_log[index]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		result.append(story_entry_label(entry as Dictionary))
		if result.size() >= 3:
			break
	return result


func story_entry_label(entry: Dictionary) -> String:
	var message := app._player_facing_text(str(entry.get("message", "")))
	if not message.is_empty():
		return message
	var type := str(entry.get("type", "story"))
	match type:
		"game_action":
			return "%s %+d" % [app._game_display_name(str(entry.get("game_id", ""))), int(entry.get("bankroll_delta", 0))]
		"item_purchase":
			return "Bought %s" % str(entry.get("item_name", entry.get("item_id", "item")))
		"item_sale":
			return "Sold %s" % str(entry.get("item_name", entry.get("item_id", "item")))
		"travel":
			return "Traveled to %s" % str(entry.get("to_environment_name", entry.get("to_archetype_id", "destination")))
		"event":
			var event_id := str(entry.get("event_id", entry.get("id", "event")))
			var definition := app.library.event(event_id) if app.library != null else {}
			var title := str(definition.get("display_name", "")).strip_edges()
			return "Event: %s" % app._player_facing_text(title if not title.is_empty() else app._label_from_id(event_id))
		_:
			return app._label_from_id(type)


func outcome_object_id(result: Dictionary) -> String:
	return app.TerminalConsequenceViewModelScript.outcome_object_id(result)


func outcome_message(result: Dictionary) -> String:
	return app.TerminalConsequenceViewModelScript.outcome_message(result, Callable(app, "_player_facing_text"))


func saved_scenario_action_feedback_from_story_log(entries: Array) -> Dictionary:
	if entries.is_empty() or typeof(entries.back()) != TYPE_DICTIONARY:
		return {}
	var entry: Dictionary = entries.back()
	for key in ["type", "feedback_schema", "feedback_id", "scenario_id", "node_id", "environment_visit_id", "command_id", "command_receipt_id", "message"]:
		if typeof(entry.get(key)) != TYPE_STRING or str(entry.get(key)).strip_edges().is_empty():
			return {}
	if str(entry.type) != "scenario_action_feedback" or str(entry.feedback_schema) != "bth.scenario_action_feedback/v1":
		return {}
	var feedback_id := JSON.stringify([entry.scenario_id, entry.node_id, entry.environment_visit_id, entry.command_id, entry.command_receipt_id])
	if str(entry.feedback_id) != feedback_id:
		return {}
	for key in ["bankroll_delta", "chips_delta", "suspicion_delta"]:
		var delta: Variant = entry.get(key, 0)
		if typeof(delta) not in [TYPE_INT, TYPE_FLOAT] or float(delta) != 0.0:
			return {}
	var result := _result_from_story_log([{
		"type": "scenario_action_feedback", "id": feedback_id,
		"message": str(entry.message), "bankroll_delta": 0, "chips_delta": 0, "suspicion_delta": 0,
	}])
	result["type"] = "environment_feedback"
	result["display_name"] = "Saved room action"
	result["summary_source"] = "saved_scenario_action_feedback"
	result["feedback_id"] = feedback_id
	return result


func saved_world_sequence_feedback_from_story_log(entries: Array) -> Dictionary:
	if entries.is_empty() or typeof(entries.back()) != TYPE_DICTIONARY:
		return {}
	var entry: Dictionary = entries.back()
	if str(entry.get("type", "")) != "world_sequence_feedback" or str(entry.get("feedback_schema", "")) != "bth.world_sequence_feedback/v1":
		return {}
	if str(entry.get("channel_id", "")) != "delivery_handoff" or str(entry.get("feedback_id", "")).is_empty() or str(entry.get("owner_token", "")).is_empty() or str(entry.get("outcome_receipt_id", "")).is_empty() or str(entry.get("message", "")).strip_edges().is_empty():
		return {}
	if float(entry.get("bankroll_delta", 0)) != 0.0 or float(entry.get("suspicion_delta", 0)) != 0.0 or float(entry.get("chips_delta", 0)) != 0.0:
		return {}
	var result := _result_from_story_log([{
		"type": "world_sequence_feedback", "id": str(entry.feedback_id),
		"message": str(entry.message), "bankroll_delta": 0, "suspicion_delta": 0,
	}])
	result["type"] = "environment_feedback"
	result["display_name"] = "Saved delivery outcome"
	result["summary_source"] = "saved_world_sequence_feedback"
	result["feedback_id"] = str(entry.feedback_id)
	return result


func saved_players_card_comp_feedback_from_story_log(entries: Array) -> Dictionary:
	if entries.is_empty() or typeof(entries.back()) != TYPE_DICTIONARY:
		return {}
	var entry: Dictionary = entries.back()
	for key in ["type", "id", "feedback_schema", "feedback_id", "environment_id", "environment_archetype_id", "message"]:
		if typeof(entry.get(key)) != TYPE_STRING or str(entry.get(key)).strip_edges().is_empty():
			return {}
	if str(entry.type) != "service_hook" or str(entry.feedback_schema) != RunState.GrandCasinoRunFacadeScript.PLAYERS_CARD_COMP_FEEDBACK_SCHEMA \
			or str(entry.id) not in ["players_card_drink_comp", "players_card_suite_rest_comp"] \
			or str(entry.environment_archetype_id) not in RunState.GRAND_CASINO_ARCHETYPE_IDS:
		return {}
	for key in ["comp_uses_before", "comp_uses_after"]:
		var count: Variant = entry.get(key)
		if typeof(count) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(count)) \
				or float(count) < 0 or float(count) > 9007199254740991.0 or floor(float(count)) != float(count):
			return {}
	if int(entry.comp_uses_before) <= 0 or int(entry.comp_uses_after) != int(entry.comp_uses_before) - 1 \
			or str(entry.feedback_id) != RunState.GrandCasinoRunFacadeScript.players_card_comp_feedback_identity(entry):
		return {}
	var counter_flag := "grand_casino_comp_drink_tokens" if str(entry.id) == "players_card_drink_comp" else "grand_casino_comp_suite_rests"
	var current_uses: Variant = app.run_state.narrative_flags.get(counter_flag) if app.run_state != null else null
	if typeof(current_uses) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(current_uses)) \
			or float(current_uses) != float(entry.comp_uses_after):
		return {}
	for key in ["bankroll_delta", "cash_delta", "chips_delta", "currency_delta"]:
		var delta: Variant = entry.get(key, 0)
		if typeof(delta) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(delta)) or float(delta) != 0.0:
			return {}
	var result := _result_from_story_log([{
		"type": "service_hook", "id": str(entry.id), "message": str(entry.message),
		"bankroll_delta": 0, "chips_delta": 0, "suspicion_delta": 0,
	}])
	result["type"] = "environment_feedback"
	result["display_name"] = "Saved Players Card service"
	result["summary_source"] = "saved_players_card_comp_feedback"
	result["feedback_id"] = str(entry.feedback_id)
	return result


func game_result_from_story_log(entries: Array) -> Dictionary:
	for index in range(entries.size() - 1, -1, -1):
		if typeof(entries[index]) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entries[index]
		if str(entry.get("type", "")) != "game_action":
			continue
		if _story_is_unwagered_game_observation(entry):
			continue
		if entry.has("currency") or not GameModule.applied_currency_settlement(entry).is_empty() or _story_is_unmeasured_game_penalty(entry) or _recorded_game_uses_chips(entry) or _round_net_feedback_delta(entry) != null:
			var result := _result_from_story_log([entry])
			result["type"] = "game_action_summary"
			result["action_kind"] = "summary"
			result["display_name"] = "%s Saved Result" % app._game_display_name(str(entry.get("game_id", "")))
			result["summary_source"] = "saved_story_log"
			return result
		return app.TerminalConsequenceViewModelScript.game_result_from_story_log([entry], Callable(app, "_game_display_name"), Callable(app, "_label_from_id"))
	return {}


func _recorded_result_game(result: Dictionary) -> GameModule:
	var game_id := str(result.get("game_id", result.get("source_id", "")))
	if game_id == "slot" and not app.game_module_cache.has(game_id) and app.library != null \
			and str(app.library.game(game_id).get("module_path", "")) == "res://scripts/games/slot.gd":
		return null
	return app._game_module_for_id(game_id)


func _round_net_feedback_delta(result: Dictionary) -> Variant:
	var game := _recorded_result_game(result)
	return game.round_net_feedback_delta(result) if game != null else null


func _round_net_feedback_lead(result: Dictionary) -> String:
	var game := _recorded_result_game(result)
	return game.round_net_feedback_lead(result) if game != null else ""


func _story_is_unwagered_game_observation(entry: Dictionary) -> bool:
	var game := _recorded_result_game(entry)
	return game != null and game.story_is_unwagered_observation(entry)


func _story_is_unmeasured_game_penalty(entry: Dictionary) -> bool:
	var game := _recorded_result_game(entry)
	return game != null and game.story_is_unmeasured_penalty(entry)
