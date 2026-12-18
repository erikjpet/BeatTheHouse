extends RefCounted

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func open_numbers_surface(source_id: String) -> bool:
	if app.run_state == null or app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		return false
	app.numbers_surface_source_id = source_id
	_render_numbers_surface()
	return true


func _render_numbers_surface(result_message: String = "") -> void:
	if app.run_state == null or app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		return
	var source_id := app.numbers_surface_source_id
	var status := app.run_state.numbers_status()
	var desk := app.run_state.numbers_desk_status() if source_id == "desk" else {}
	var silas := app.run_state.numbers_silas_status() if source_id == "silas" else {}
	var venue: Dictionary = {}
	var venue_id := str(app.run_state.current_environment.get("archetype_id", app.run_state.current_world_node_id()))
	for venue_value in FoundationMain.JsonCoerceScript._copy_array(status.get("venue_status", [])):
		if typeof(venue_value) == TYPE_DICTIONARY and str((venue_value as Dictionary).get("id", "")) == venue_id:
			venue = (venue_value as Dictionary).duplicate(true)
			break
	app.pending_event_choice_popup_event_id = ""
	app.pending_event_choice_popup_focus_choice_id = ""
	app.pending_event_choice_popup_snapshot = {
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
	}
	if app.event_choice_popup_title_label != null:
		app.event_choice_popup_title_label.text = "Silas Crow" if source_id == "silas" else "The Numbers Desk" if source_id == "desk" else "%s Numbers Book" % str(venue.get("label", "Local"))
	if app.event_choice_popup_summary_label != null:
		if not result_message.strip_edges().is_empty():
			app.event_choice_popup_summary_label.text = result_message
		elif source_id == "silas":
			app.event_choice_popup_summary_label.text = "Silas keeps the exchange short and the paper out of sight."
		elif source_id == "desk":
			app.event_choice_popup_summary_label.text = "Write a slip, take Lucky's route, or prepare crew paper."
		elif bool(venue.get("post_source", false)) and not str(status.get("published_number", "")).is_empty():
			app.event_choice_popup_summary_label.text = "The posted board reads %s." % str(status.get("published_number", ""))
		elif not str(status.get("published_number", "")).is_empty():
			app.event_choice_popup_summary_label.text = "The handle you carried here is %s. This window is still open." % str(status.get("published_number", "")) if bool(venue.get("open", false)) else "The handle you carried here is %s. This window is closed." % str(status.get("published_number", ""))
		else:
			app.event_choice_popup_summary_label.text = "Today's window is open." if bool(venue.get("open", false)) else "Today's window is closed."
	app._clear_event_choice_popup_choices()
	app.numbers_digit_options = []
	app.numbers_surface_allocation_inputs = {}
	app.numbers_stake_input = null
	app.numbers_play_type_option = null
	app.numbers_slip_submit_button = null
	app.numbers_runner_button = null
	app.numbers_fix_button = null
	app.numbers_allocation_submit_button = null
	if source_id == "silas":
		_build_numbers_silas_controls(silas)
	else:
		_build_numbers_slip_history()
		_build_numbers_slip_controls(venue)
		if source_id == "desk":
			_build_numbers_desk_controls(desk)
	app._add_card_button(app.event_choice_popup_choices_list, "Back", Callable(app, "_hide_event_choice_popup"))
	app._present_event_choice_popup()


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


func _build_numbers_slip_controls(venue: Dictionary) -> void:
	var form := VBoxContainer.new()
	form.name = "NumbersSlipForm"
	form.add_theme_constant_override("separation", 6)
	app.event_choice_popup_choices_list.add_child(form)
	form.add_child(app._label("Three-digit slip", 14))
	var digits_row := HBoxContainer.new()
	digits_row.add_theme_constant_override("separation", 8)
	form.add_child(digits_row)
	for digit_index in range(3):
		var digit_option := OptionButton.new()
		digit_option.name = "NumbersDigit%d" % (digit_index + 1)
		digit_option.custom_minimum_size = Vector2(72, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
		for digit in range(10):
			digit_option.add_item(str(digit), digit)
		digit_option.select(0)
		digits_row.add_child(digit_option)
		app.numbers_digit_options.append(digit_option)
	var terms_row := HBoxContainer.new()
	terms_row.add_theme_constant_override("separation", 8)
	form.add_child(terms_row)
	app.numbers_play_type_option = OptionButton.new()
	app.numbers_play_type_option.name = "NumbersPlayType"
	app.numbers_play_type_option.add_item("Straight")
	app.numbers_play_type_option.add_item("Box")
	app.numbers_play_type_option.custom_minimum_size = Vector2(150, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	app.numbers_play_type_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terms_row.add_child(app.numbers_play_type_option)
	app.numbers_stake_input = SpinBox.new()
	app.numbers_stake_input.name = "NumbersStakeInput"
	app.numbers_stake_input.min_value = 1.0
	app.numbers_stake_input.max_value = 20.0
	app.numbers_stake_input.step = 1.0
	app.numbers_stake_input.rounded = true
	app.numbers_stake_input.value = 1.0
	app.numbers_stake_input.prefix = "$"
	app.numbers_stake_input.custom_minimum_size = Vector2(130, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	terms_row.add_child(app.numbers_stake_input)
	var book_open := bool(venue.get("open", false))
	app.numbers_slip_submit_button = app._add_card_button(form, "Write Slip", Callable(app, "_confirm_numbers_slip"), not book_open, true)
	app.numbers_slip_submit_button.name = "NumbersSlipSubmit"
	if not book_open:
		form.add_child(app._muted_label("This clerk is no longer taking today's paper.", 12))


func _build_numbers_silas_controls(silas: Dictionary) -> void:
	var tip_button := app._add_card_button(app.event_choice_popup_choices_list, "Buy a quiet route tip - $12", Callable(app, "_buy_numbers_silas_tip").bind(false), app.run_state.bankroll < 12 or not bool(silas.get("tip_available", true)), true)
	tip_button.name = "NumbersSilasTip"
	if bool(silas.get("handle_available", false)):
		var handle_button := app._add_card_button(app.event_choice_popup_choices_list, "Buy today's handle - $24", Callable(app, "_buy_numbers_silas_tip").bind(true), app.run_state.bankroll < 24)
		handle_button.name = "NumbersSilasHandle"


func _build_numbers_desk_controls(desk: Dictionary) -> void:
	var runner_rank := str(desk.get("lucky_rank", "outsider")).capitalize()
	var runner_active := bool(desk.get("runner_active", false))
	app.numbers_runner_button = app._add_card_button(app.event_choice_popup_choices_list, "Lucky's Collection Route" if not runner_active else "Lucky's Route Is Moving", Callable(app, "_start_numbers_collection"), not bool(desk.get("runner_available", false)))
	app.numbers_runner_button.name = "NumbersRunnerStart"
	if not bool(desk.get("runner_available", false)):
		app.event_choice_popup_choices_list.add_child(app._muted_label("Lucky rank: %s. Collection work opens at Associate and only while the streets are clear." % runner_rank, 12))
	var fix_stage := str(desk.get("fix_stage", "locked"))
	if fix_stage == "ready":
		app.numbers_fix_button = app._add_card_button(app.event_choice_popup_choices_list, "Move the Fix Package", Callable(app, "_start_numbers_fix"), not bool(desk.get("fix_available", false)), true)
		app.numbers_fix_button.name = "NumbersFixStart"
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
		app.numbers_surface_allocation_inputs[venue_id] = input
	app.numbers_allocation_submit_button = app._add_card_button(allocation_card, "Place the Crew Paper", Callable(app, "_submit_numbers_allocation"), false, true)
	app.numbers_allocation_submit_button.name = "NumbersAllocationSubmit"


func confirm_numbers_slip() -> void:
	if app.run_state == null or app.numbers_digit_options.size() != 3 or app.numbers_stake_input == null or app.numbers_play_type_option == null:
		return
	var digits := ""
	for option_value in app.numbers_digit_options:
		if option_value is OptionButton:
			digits += str((option_value as OptionButton).get_selected_id())
	var play_type := app.numbers_play_type_option.get_item_text(app.numbers_play_type_option.selected).to_lower()
	var result := app.run_state.numbers_buy_slip(digits, int(app.numbers_stake_input.value), play_type)
	publish_numbers_result(result, "buy_slip", "numbers_book")
	if bool(result.get("ok", false)):
		app._autosave_foundation_run("Numbers slip saved.")
		app._refresh_world_header()
	_render_numbers_surface(str(result.get("message", "The clerk returns the pencil.")))


func buy_numbers_silas_tip(today_number: bool) -> void:
	if app.run_state == null:
		return
	var result := app.run_state.numbers_buy_silas_tip(today_number)
	publish_numbers_result(result, "buy_today_handle" if today_number else "buy_route_tip", "silas")
	if bool(result.get("ok", false)):
		app._autosave_foundation_run("Silas exchange saved.")
		app._refresh_world_header()
	var message := str(result.get("message", "Silas folds the paper away."))
	if bool(result.get("ok", false)) and today_number and not str(result.get("number", "")).is_empty():
		message = "%s Today's handle: %s." % [message, str(result.get("number", ""))]
	_render_numbers_surface(message)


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
	app._refresh_environment_result_feedback()
	app._refresh_embedded_action_hud()


func start_numbers_collection() -> void:
	if app.run_state == null:
		return
	var result := app.run_state.numbers_begin_collection_route()
	if not bool(result.get("ok", false)):
		_render_numbers_surface(str(result.get("message", "Lucky keeps the bag.")))
		return
	app._hide_event_choice_popup()
	app._autosave_foundation_run("Numbers route saved.")
	app._show_message("Lucky hands over a sealed collection bag.")
	app._refresh()


func start_numbers_fix() -> void:
	if app.run_state == null:
		return
	var result := app.run_state.numbers_begin_fix_bribe()
	if not bool(result.get("ok", false)):
		_render_numbers_surface(str(result.get("message", "Lucky leaves the envelope facedown.")))
		return
	app._hide_event_choice_popup()
	app._autosave_foundation_run("Fix package saved.")
	app._show_message("The bribe package is live. Finish the streets run, then return to this desk.")
	app._refresh()


func submit_numbers_allocation() -> void:
	if app.run_state == null:
		return
	var allocations: Dictionary = {}
	for venue_value in app.numbers_surface_allocation_inputs.keys():
		var venue_id := str(venue_value)
		var input: Variant = app.numbers_surface_allocation_inputs.get(venue_value)
		if input is SpinBox and int((input as SpinBox).value) > 0:
			allocations[venue_id] = int((input as SpinBox).value)
	var result := app.run_state.numbers_fix_allocate(allocations)
	if bool(result.get("ok", false)):
		app._autosave_foundation_run("Numbers allocation saved.")
		app._refresh_world_header()
	_render_numbers_surface(str(result.get("message", "The crew paper is placed." if bool(result.get("ok", false)) else "The desk rejects that spread.")))
