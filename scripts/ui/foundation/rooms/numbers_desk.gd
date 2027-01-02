extends RefCounted

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func open_surface(source_id: String) -> bool:
	if app.run_state == null or app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		return false
	_render_numbers_surface(source_id)
	return true


func _book_summary(message: String, source_id: String, venue: Dictionary, number: String) -> String:
	if not message.strip_edges().is_empty():
		return message
	if source_id == "silas":
		return "Silas keeps the exchange short and the paper out of sight."
	if source_id == "desk":
		return "Write a slip, take Lucky's route, or prepare crew paper."
	var is_open := bool(venue.get("open", false))
	if number.is_empty():
		return "Today's window is open." if is_open else "Today's window is closed."
	if bool(venue.get("post_source", false)):
		return "The posted board reads %s." % number
	return "The handle you carried here is %s. This window is still open." % number if is_open else "The handle you carried here is %s. This window is closed." % number


func _render_numbers_surface(source_id: String, result_message: String = "") -> void:
	if app.run_state == null or app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		return
	var status := app.run_state.numbers_status()
	var desk := app.run_state.numbers_desk_status() if source_id == "desk" else {}
	var silas := app.run_state.numbers_silas_status() if source_id == "silas" else {}
	var venue: Dictionary = {}
	var venue_id := str(app.run_state.current_environment.get("archetype_id", app.run_state.current_world_node_id()))
	for venue_value in FoundationMain.JsonCoerceScript._copy_array(status.get("venue_status", [])):
		if typeof(venue_value) == TYPE_DICTIONARY and str((venue_value as Dictionary).get("id", "")) == venue_id:
			venue = (venue_value as Dictionary).duplicate(true)
			break
	var title := "Silas Crow" if source_id == "silas" else "The Numbers Desk" if source_id == "desk" else "%s Numbers Book" % str(venue.get("label", "Local"))
	var summary := _book_summary(result_message, source_id, venue, str(status.get("published_number", "")))
	app.popup_choices.begin(title, summary, {
		"visible": true,
		"popup_type": "numbers_surface",
		"blocking": true,
		"dismissible": true,
		"source_id": source_id,
		"venue_id": venue_id,
		"book_open": bool(venue.get("open", false)),
		"desk": desk.duplicate(true),
		"silas": silas.duplicate(true),
		"reduce_motion": app.user_settings != null and app.user_settings.reduce_motion,
	})
	if source_id == "silas":
		_build_numbers_silas_controls(silas)
	else:
		_build_numbers_slip_history()
		_build_numbers_slip_controls(venue, source_id)
		if source_id == "desk":
			_build_numbers_desk_controls(desk)
	app._add_card_button(app.event_choice_popup_choices_list, "Back", app.popup_choices.hide_event_choice_popup)
	app.popup_choices.present_event_choice_popup()


func _build_numbers_slip_history() -> void:
	var history := app.run_state.numbers_recent_slips()
	if history.is_empty():
		return
	var section := VBoxContainer.new()
	section.name = "NumbersSlipHistory"
	section.add_theme_constant_override("separation", 4)
	app.event_choice_popup_choices_list.add_child(section)
	section.add_child(app._label("Recent slips (last 6)", 14))
	for slip_value in history:
		var slip: Dictionary = slip_value
		var result_text := "Waiting for draw"
		match str(slip.get("status", "")):
			"settled":
				result_text = "Settled: paid $%d" % int(slip.get("payout", 0))
			"confiscated":
				result_text = "Confiscated"
			"unknown":
				result_text = "Status unavailable"
		var play_type := "Box" if str(slip.get("play_type", "")) == "box" else "Straight"
		section.add_child(app._muted_label("Draw %d - %s\n%s %s - $%d - %s" % [
			int(slip.get("draw", 1)), str(slip.get("venue_label", "Local book")),
			str(slip.get("digits", "")), play_type, int(slip.get("stake", 0)), result_text,
		], 13))


func _build_numbers_slip_controls(venue: Dictionary, source_id: String) -> void:
	var form := VBoxContainer.new()
	form.name = "NumbersSlipForm"
	form.add_theme_constant_override("separation", 6)
	app.event_choice_popup_choices_list.add_child(form)
	form.add_child(app._label("Three-digit slip", 14))
	var digits_row := HBoxContainer.new()
	digits_row.add_theme_constant_override("separation", 8)
	form.add_child(digits_row)
	var digit_options: Array[OptionButton] = []
	for digit_index in range(3):
		var digit_option := OptionButton.new()
		digit_option.name = "NumbersDigit%d" % (digit_index + 1)
		digit_option.custom_minimum_size = Vector2(72, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
		for digit in range(10):
			digit_option.add_item(str(digit), digit)
		digit_option.select(0)
		digits_row.add_child(digit_option)
		digit_options.append(digit_option)
	var terms_row := HBoxContainer.new()
	terms_row.add_theme_constant_override("separation", 8)
	form.add_child(terms_row)
	var play_type_option := OptionButton.new()
	play_type_option.name = "NumbersPlayType"
	play_type_option.add_item("Straight")
	play_type_option.add_item("Box")
	play_type_option.custom_minimum_size = Vector2(150, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	play_type_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terms_row.add_child(play_type_option)
	var stake_input := SpinBox.new()
	stake_input.name = "NumbersStakeInput"
	stake_input.min_value = 1.0
	stake_input.max_value = 20.0
	stake_input.step = 1.0
	stake_input.rounded = true
	stake_input.value = 1.0
	stake_input.prefix = "$"
	stake_input.custom_minimum_size = Vector2(130, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	terms_row.add_child(stake_input)
	var book_open := bool(venue.get("open", false))
	var submit := _confirm_numbers_slip.bind(source_id, digit_options, play_type_option, stake_input)
	var slip_submit_button := app._add_card_button(form, "Write Slip", submit, not book_open, true)
	slip_submit_button.name = "NumbersSlipSubmit"
	if not book_open:
		form.add_child(app._muted_label("This clerk is no longer taking today's paper.", 12))


func _build_numbers_silas_controls(silas: Dictionary) -> void:
	var tip_button := app._add_card_button(app.event_choice_popup_choices_list, "Buy a quiet route tip - $12", buy_silas_tip.bind(false), app.run_state.bankroll < 12 or not bool(silas.get("tip_available", true)), true)
	tip_button.name = "NumbersSilasTip"
	if bool(silas.get("handle_available", false)):
		var handle_button := app._add_card_button(app.event_choice_popup_choices_list, "Buy today's handle - $24", buy_silas_tip.bind(true), app.run_state.bankroll < 24)
		handle_button.name = "NumbersSilasHandle"


func _build_numbers_desk_controls(desk: Dictionary) -> void:
	var runner_rank := str(desk.get("lucky_rank", "outsider")).capitalize()
	var runner_active := bool(desk.get("runner_active", false))
	var runner_button := app._add_card_button(app.event_choice_popup_choices_list, "Lucky's Collection Route" if not runner_active else "Lucky's Route Is Moving", _start_numbers_collection, not bool(desk.get("runner_available", false)))
	runner_button.name = "NumbersRunnerStart"
	if not bool(desk.get("runner_available", false)):
		app.event_choice_popup_choices_list.add_child(app._muted_label("Lucky rank: %s. Collection work opens at Associate and only while the streets are clear." % runner_rank, 12))
	var fix_stage := str(desk.get("fix_stage", "locked"))
	if fix_stage == "ready":
		var fix_button := app._add_card_button(app.event_choice_popup_choices_list, "Move the Fix Package", _start_numbers_fix, not bool(desk.get("fix_available", false)), true)
		fix_button.name = "NumbersFixStart"
		if not bool(desk.get("fix_available", false)):
			app.event_choice_popup_choices_list.add_child(app._muted_label("Finish the active streets work before moving the fix package.", 12))
	elif fix_stage == "camouflage":
		_build_numbers_allocation_controls(FoundationMain.JsonCoerceScript._copy_array(desk.get("venues", [])))
	elif fix_stage == "bribe_running":
		app.event_choice_popup_choices_list.add_child(app._muted_label("The fix package is moving through the streets.", 12))
	elif fix_stage == "payday":
		app.event_choice_popup_choices_list.add_child(app._muted_label("The crew paper is placed. The desk is waiting on the handle.", 12))
	else:
		app.event_choice_popup_choices_list.add_child(app._muted_label("The fix requires Lucky and Mags at Made rank. Lucky: %s. Mags: %s." % [runner_rank, str(desk.get("mags_rank", "outsider")).capitalize()], 12))


func _build_numbers_allocation_controls(venues: Array) -> void:
	var allocation_card := VBoxContainer.new()
	allocation_card.name = "NumbersAllocationForm"
	allocation_card.add_theme_constant_override("separation", 5)
	app.event_choice_popup_choices_list.add_child(allocation_card)
	allocation_card.add_child(app._label("Camouflage allocation", 14))
	allocation_card.add_child(app._muted_label("Choose up to $20 per book and fund at least three books from your bankroll. Concentrated paper draws heat.", 12))
	var allocation_inputs: Dictionary = {}
	for venue_value in venues:
		if typeof(venue_value) != TYPE_DICTIONARY:
			continue
		var venue: Dictionary = venue_value
		var venue_id := str(venue.get("id", ""))
		if venue_id.is_empty():
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var venue_label := app._label(str(venue.get("label", "Book")), 12)
		venue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(venue_label)
		var input := SpinBox.new()
		input.name = "NumbersAllocation_%s" % venue_id
		input.min_value = 0.0
		input.max_value = 20.0
		input.step = 1.0
		input.rounded = true
		input.value = 0.0
		input.custom_minimum_size = Vector2(120, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
		row.add_child(input)
		allocation_card.add_child(row)
		allocation_inputs[venue_id] = input
	var submit := _submit_numbers_allocation.bind(allocation_card, allocation_inputs)
	var allocation_submit_button := app._add_card_button(allocation_card, "Place the Crew Paper", submit, false, true)
	allocation_submit_button.name = "NumbersAllocationSubmit"


func _confirm_numbers_slip(source_id: String, digit_options: Array[OptionButton], play_type_option: OptionButton, stake_input: SpinBox) -> void:
	if app.run_state == null or not app.event_choice_popup_choices_list.is_ancestor_of(stake_input):
		return
	var digits := ""
	for option in digit_options:
		digits += str(option.get_selected_id())
	var play_type := play_type_option.get_item_text(play_type_option.selected).to_lower()
	var result := app.run_state.numbers_buy_slip(digits, int(stake_input.value), play_type)
	publish_numbers_result(result, "buy_slip", "numbers_book")
	if bool(result.get("ok", false)):
		app.autosaves.save_run("Numbers slip saved.")
		app._refresh_victory_report()
	_render_numbers_surface(source_id, str(result.get("message", "The clerk returns the pencil.")))


func buy_silas_tip(today_number: bool, from_dialogue: bool = false) -> void:
	if app.run_state == null:
		return
	var result := app.run_state.numbers_buy_silas_tip(today_number)
	var action_id := "buy_today_handle" if today_number else "buy_route_tip"
	# The counter posts its receipt before saving. Dialogue includes the day's handle.
	if not from_dialogue:
		publish_numbers_result(result, action_id, "silas")
	if bool(result.get("ok", false)):
		app.autosaves.save_run("Silas exchange saved.")
		app._refresh_victory_report()
	var message := str(result.get("message", "Silas folds the paper away."))
	if bool(result.get("ok", false)) and today_number and not str(result.get("number", "")).is_empty():
		message = "%s Today's handle: %s." % [message, str(result.get("number", ""))]
	if from_dialogue:
		result["message"] = message
		publish_numbers_result(result, action_id, "silas")
	else:
		_render_numbers_surface("silas", message)


func publish_numbers_result(result: Dictionary, action_id: String, source_id: String) -> void:
	var canonical := result.duplicate(true)
	canonical["type"] = "game_hook"
	canonical["source_id"] = source_id
	canonical["action_id"] = action_id
	var deltas_value: Variant = canonical.get("deltas", {})
	var deltas: Dictionary = deltas_value as Dictionary if typeof(deltas_value) == TYPE_DICTIONARY else {}
	canonical["bankroll_delta"] = int(canonical.get("bankroll_delta", deltas.get("bankroll_delta", 0)))
	canonical["deltas"] = deltas
	app.last_game_result = {}
	app.last_item_result = {}
	app.last_hook_result = canonical
	app._show_message(str(canonical.get("message", "The Numbers exchange is recorded.")))
	app.report_view.refresh_environment_result_feedback()
	app.surface_refresh.refresh_embedded_action_hud()
	app.inventory_ui.request_crystal_ball_refresh()


func _start_numbers_collection() -> void:
	if app.run_state == null:
		return
	var result := app.run_state.numbers_begin_collection_route()
	if not bool(result.get("ok", false)):
		_render_numbers_surface("desk", str(result.get("message", "Lucky keeps the bag.")))
		return
	app.popup_choices.hide_event_choice_popup()
	app.autosaves.save_run("Numbers route saved.")
	app._show_message("Lucky hands over a sealed collection bag.")
	app._refresh()


func _start_numbers_fix() -> void:
	if app.run_state == null:
		return
	var result := app.run_state.numbers_begin_fix_bribe()
	if not bool(result.get("ok", false)):
		_render_numbers_surface("desk", str(result.get("message", "Lucky leaves the envelope facedown.")))
		return
	app.popup_choices.hide_event_choice_popup()
	app.autosaves.save_run("Fix package saved.")
	app._show_message("The bribe package is live. Finish the streets run, then return to this desk.")
	app._refresh()


func _submit_numbers_allocation(form: VBoxContainer, allocation_inputs: Dictionary) -> void:
	if app.run_state == null or form.get_parent() != app.event_choice_popup_choices_list:
		return
	var allocations: Dictionary = {}
	for venue_value in allocation_inputs.keys():
		var venue_id := str(venue_value)
		var input: Variant = allocation_inputs.get(venue_value)
		if input is SpinBox and int((input as SpinBox).value) > 0:
			allocations[venue_id] = int((input as SpinBox).value)
	var result := app.run_state.numbers_fix_allocate(allocations)
	if bool(result.get("ok", false)):
		app.autosaves.save_run("Numbers allocation saved.")
		app._refresh_victory_report()
	_render_numbers_surface("desk", str(result.get("message", "The crew paper is placed." if bool(result.get("ok", false)) else "The desk rejects that spread.")))
