extends RefCounted

signal choices_changed

const EVENT_CHOICE_TEXT_MIN_HEIGHT := 34.0
const ROURKE_CALL_POPUP_WIDTH := 620.0

const DecisionPanel := preload("res://scripts/ui/event_decision_panel.gd")

var offer: PanelContainer
var decision: DecisionPanel
var shade: ColorRect
var retiring: DecisionPanel
var receipt: Label
var app: FoundationMain
var focus_choice_id := ""
var pending_snapshot: Dictionary = {}
var _activation_serial := 0
var event_choice_popup_pressed_button: Button
var event_choice_popup_pressed_callback := Callable()
var event_choice_popup_press_position := Vector2.ZERO
var event_choice_popup_press_activation_serial := 0


func _init(scene: FoundationMain) -> void:
	app = scene


func build_decision_panel() -> void:
	offer = app.event_choice_popup_panel
	shade = ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.event_choice_popup_overlay.add_child(shade)
	shade.hide()
	_add_fresh_panel()


func _add_fresh_panel() -> void:
	decision = DecisionPanel.new()
	decision.hide()
	app.event_choice_popup_overlay.add_child(decision)
	app.ui_style.apply_accessibility_to_node(decision, app.ui_style.accessibility_font_scale(), app.ui_style.accessibility_control_scale())


func decision_active() -> bool:
	return decision != null and decision.visible


func _select_panel(illustrated: bool) -> void:
	offer.visible = not illustrated
	shade.visible = illustrated
	decision.visible = illustrated
	app.event_choice_popup_panel = decision if illustrated else offer


func animate_decision_exit(choice_id: String) -> void:
	if not decision_active() or app._reduce_motion_enabled() or not app.is_inside_tree():
		return
	# Retire the actual ticket with its selection. Its buttons become inert
	# immediately so the next decision can own input during the transition.
	clear_event_choice_popup_button_press()
	if is_instance_valid(retiring):
		retiring.queue_free()
	retiring = decision
	_select_panel(false)
	retiring.reparent(app, false)
	retiring.show()
	retiring.play_out(choice_id, false)
	_add_fresh_panel()


func show_event_decision(entry: Dictionary) -> void:
	var event_id := str(entry["event_id"])
	var prompt := str(entry.get("summary", ""))
	var actions: Array = []
	clear_event_choice_popup_choices()
	_select_panel(true)
	focus_choice_id = ""
	pending_snapshot = {
		"visible": true, "blocking": true, "dismissible": false,
		"popup_type": "triggered_event", "interaction_kind": "event",
		"event_id": event_id, "trigger_context": entry.get("trigger_context", {}),
		"summary": prompt, "choices": actions,
	}
	decision.present(event_id, str(entry.get("display_name", event_id)), prompt)
	# Only actions go on the ticket. The actual consequences belong in the result.
	for choice: Dictionary in entry.get("choices", []):
		var id := str(choice["id"])
		var label := str(choice.get("label", id))
		var callback := app.resolve_event_choice.bind(event_id, id)
		var enabled := bool(choice.get("enabled", true)) and not bool(choice.get("disabled", false))
		if event_id == "eye_in_the_sky":
			if app.current_game == null:
				label = "Step out of view" if id == "change_table" else "Stay put"
			elif id == "change_table":
				if app.current_game.get_id() in FoundationMain.MACHINE_GAME_IDS:
					label = "Switch games"
				enabled = enabled and not app._table_change_targets().is_empty()
				callback = choose_table_destination.bind(id)
		if event_id == "lights_out_move" and id == "slip_away" and not app.events.blackout_can_leave_game():
			label = "Blend into the crowd" if app.current_game == null else "Duck out of sight"
		actions.append({"id": id, "label": label, "enabled": enabled})
		_add_tab(event_id, id, label, callback, enabled)
	present_event_choice_popup()


func choose_table_destination(choice_id: String) -> void:
	if not app._event_choice_popup_is_visible() or pending_snapshot.get("event_id") != "eye_in_the_sky" or app.current_game == null:
		return
	if pending_snapshot.get("choosing_table", false):
		if choice_id == "back":
			animate_decision_exit("back")
			app.talk_queue._show_triggered_event_popup(app.run_state.active_triggered_event)
		elif choice_id.begins_with("game:"):
			app.resolve_event_choice("eye_in_the_sky", choice_id)
		return
	if choice_id != "change_table":
		return
	var targets := app._table_change_targets()
	if targets.size() <= 1:
		app.resolve_event_choice("eye_in_the_sky", choice_id)
		return
	animate_decision_exit("change_table")
	clear_event_choice_popup_choices()
	_select_panel(true)
	var title := "Switch games" if app.current_game.get_id() in FoundationMain.MACHINE_GAME_IDS else "Change tables"
	var prompt := "Where do you want to play?"
	decision.present("eye_in_the_sky_destination", title, prompt)
	var actions := targets.values()
	actions.append({"id": "back", "label": "Back", "enabled": true})
	for action: Dictionary in actions:
		var id := str(action["id"])
		_add_tab("eye_in_the_sky", id, str(action["label"]), choose_table_destination.bind(id), true)
	focus_choice_id = ""
	pending_snapshot["choosing_table"] = true
	pending_snapshot["summary"] = prompt
	pending_snapshot["choices"] = actions
	present_event_choice_popup()


func _add_tab(event_id: String, choice_id: String, label: String, callback: Callable, enabled: bool) -> void:
	var button := decision.add_tab(label)
	button.disabled = not enabled
	button.pressed.connect(_activate_choice.bind(callback))
	_bind_button(button, callback, event_id, choice_id)
	app.ui_style.apply_accessibility_to_node(button, app.ui_style.accessibility_font_scale(), app.ui_style.accessibility_control_scale())


func clear_receipt() -> void:
	if is_instance_valid(receipt):
		receipt.queue_free()
	receipt = null


# Embedded games own the normal result panel. Show what actually changed
# without pausing the next hand or swallowing the player's next click.
func show_receipt(result: Dictionary) -> void:
	clear_receipt()
	var line := str(result.get("post_resolution_message", "")).strip_edges()
	if line.is_empty() or app.run_state == null or app.run_state.is_terminal():
		return
	var destination := str(result.get("table_destination_label", ""))
	if not destination.is_empty():
		line = destination + "   /   " + line
	receipt = Label.new()
	receipt.name = "EventReceipt"
	receipt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	receipt.text = app._player_facing_text(line)
	receipt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	receipt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#f3dfb5")
	paper.border_color = Color("#876131")
	paper.set_border_width_all(2)
	paper.shadow_color = Color("#130d0c", 0.38)
	paper.shadow_size = 4
	paper.shadow_offset = Vector2(0, 3)
	paper.content_margin_top = 7
	paper.content_margin_bottom = 7
	paper.content_margin_left = 14
	paper.content_margin_right = 14
	receipt.add_theme_stylebox_override("normal", paper)
	receipt.add_theme_font_override("font", DecisionPanel.Ticket.DISPLAY)
	receipt.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(16))
	receipt.add_theme_color_override("font_color", DecisionPanel.Ticket.INK)
	receipt.add_theme_constant_override("outline_size", 0)
	app.add_child(receipt)
	receipt.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var width := minf(app.size.x - 24, 600 * app.ui_style.accessibility_font_scale())
	receipt.offset_left = -width * 0.5
	receipt.offset_right = width * 0.5
	receipt.offset_top = minf(88, app.size.y * 0.17)
	receipt.offset_bottom = receipt.offset_top
	var tween := receipt.create_tween()
	if not app._reduce_motion_enabled():
		tween.tween_property(receipt, "modulate:a", 1.0, 0.14).from(0.0)
	tween.tween_interval(3.6)
	if not app._reduce_motion_enabled():
		tween.tween_property(receipt, "modulate:a", 0.0, 0.25)
	tween.tween_callback(receipt.queue_free)


func capture_pending() -> Dictionary:
	return {"focus": focus_choice_id, "snapshot": pending_snapshot.duplicate(true)}


func restore_pending(state: Dictionary) -> void:
	focus_choice_id = state["focus"]
	pending_snapshot = state["snapshot"].duplicate(true)


func begin(title: String, summary: String, snapshot: Dictionary, initial_focus: String = "") -> void:
	focus_choice_id = initial_focus
	pending_snapshot = snapshot
	if app.event_choice_popup_title_label != null:
		app.event_choice_popup_title_label.text = title
	if app.event_choice_popup_summary_label != null:
		app.event_choice_popup_summary_label.text = summary
	clear_event_choice_popup_choices()


func show_meta_popup(title: String, summary: String, popup_type: String) -> void:
	if app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		return
	begin(title, summary, {
		"visible": true,
		"blocking": false,
		"popup_type": popup_type,
		"interaction_kind": popup_type,
		"dismissible": true,
		"summary": summary,
		"choices": [],
	})
	present_event_choice_popup()


func add_meta_close_card() -> void:
	add_meta_action_card("Back", "Return to the room.", hide_event_choice_popup, "Back", false)


func add_meta_action_card(title: String, text: String, callback: Callable, button_text: String, primary: bool) -> void:
	var button := add_card(title, text, callback, primary)
	if button != null:
		button.text = button_text


func confirm_wager(wager: FoundationMain.WagerGate.PendingWager) -> void:
	if app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		app._show_message("This bet risks your last cash. Click again to confirm.")
		return
	var action_label := _wager_confirmation_action_label(wager.action_id, wager.source_game_id)
	app.wager_gate.pending = wager
	var wager_cost := wager.cost
	# Baccarat can have multiple bets and a different chip selected on the rack.
	var stake := wager_cost if wager.action_id == "deal_baccarat" else wager.stake
	var summary := "Betting $%d risks your last cash. If this play loses, the run ends after the result finishes resolving." % wager_cost
	var choices := [
		{"id": "confirm", "label": "Confirm Bet", "text": "Resolve %s at stake %d." % [action_label, stake], "consequence_summary": "Loss can end the run."},
		{"id": "cancel", "label": "Change Stake", "text": "Return to the game surface.", "consequence_summary": "No wager placed."},
	]
	begin("All-in wager", summary, {
		"visible": true,
		"blocking": true,
		"popup_type": "wager_confirmation",
		"interaction_kind": "blocking_decision",
		"dismissible": false,
		"summary": summary,
		"action_id": wager.action_id,
		"action_label": action_label,
		"stake": stake,
		"wager_cost": wager_cost,
		"choices": choices,
	})
	for choice: Dictionary in choices:
		var primary: bool = choice["id"] == "confirm"
		var callback := app.confirm_pending_wager_action if primary else app.cancel_pending_wager_confirmation
		add_card(choice["label"], choice["text"], callback, primary)
	present_event_choice_popup()


func _wager_confirmation_action_label(action_id: String, source_game_id: String = "") -> String:
	if not source_game_id.is_empty():
		var source_game := app._game_module_for_id(source_game_id)
		if source_game != null:
			return "%s autoplay spin" % source_game.get_display_name()
	var action := app._available_game_action(action_id, app.selected_action_kind)
	if action.is_empty():
		action = app._available_game_action(action_id, "legal")
	if action.is_empty():
		action = app._available_game_action(action_id, "cheat")
	return app._action_label(action) if not action.is_empty() else action_id


func choice_button(label: String, callback: Callable, event_id: String, choice_id: String) -> Button:
	var button := app._button(label, _activate_choice.bind(callback))
	_bind_button(button, callback, event_id, choice_id)
	return button


func _bind_button(button: Button, callback: Callable, event_id: String, choice_id: String) -> void:
	if not event_id.is_empty() and not choice_id.is_empty():
		button.set_meta("event_id", event_id)
		button.set_meta("choice_id", choice_id)
	button.button_down.connect(capture_event_choice_popup_button_press.bind(button, callback))
	button.button_up.connect(_defer_press_recovery)


func _activate_choice(callback: Callable) -> void:
	_activation_serial += 1
	clear_event_choice_popup_button_press()
	if callback.is_valid():
		callback.call()


func _defer_press_recovery() -> void:
	finish_event_choice_popup_button_press.call_deferred()


func event_choice_action_detail(choice_data: Dictionary) -> String:
	var choice_text := str(choice_data.get("text", "")).strip_edges()
	return choice_text if not choice_text.is_empty() else "Resolve this response."


func add_card(label: String, text: String, callback: Callable, primary: bool, badges_value: Variant = [], rendered_event_id: String = "", rendered_choice_id: String = "", full_text: bool = false) -> Button:
	if app.event_choice_popup_choices_list == null:
		return null
	var border := VisualStyle.YELLOW if primary else VisualStyle.CYAN_2
	var card := app._panel_container(VisualStyle.DARK_2, border)
	if not rendered_event_id.is_empty() and not rendered_choice_id.is_empty():
		card.set_meta("event_id", rendered_event_id)
		card.set_meta("choice_id", rendered_choice_id)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.event_choice_popup_choices_list.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(stack)
	var heading := app._label(label, 16)
	app._set_control_font_color(heading, border)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.max_lines_visible = 1
	heading.clip_text = true
	stack.add_child(heading)
	var body := app._label(text, 13)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.max_lines_visible = -1 if full_text else FoundationMain.EVENT_CHOICE_TEXT_MAX_LINES
	body.clip_text = not (full_text and rendered_event_id in ["crew_planning_table", RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID])
	body.custom_minimum_size.y = EVENT_CHOICE_TEXT_MIN_HEIGHT
	stack.add_child(body)
	FoundationMain.AttributeBadgeRowScript.add_to(stack, badges_value)
	var button := choice_button(label, callback, rendered_event_id, rendered_choice_id)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.clip_text = true
	if primary:
		app._style_selected_button(button)
	stack.add_child(button)
	app.ui_style.apply_accessibility_to_node(card, app.ui_style.accessibility_font_scale(), app.ui_style.accessibility_control_scale())
	if app._event_choice_popup_is_visible():
		app.call_deferred("_position_event_choice_popup")
		app.call_deferred("_focus_first_event_choice")
	return button


func capture_event_choice_popup_button_press(button: Button, callback: Callable) -> void:
	if button == null or button.disabled or not callback.is_valid():
		return
	event_choice_popup_pressed_button = button
	event_choice_popup_pressed_callback = callback
	event_choice_popup_press_position = app.get_viewport().get_mouse_position() if app.get_viewport() != null else Vector2.ZERO
	event_choice_popup_press_activation_serial = _activation_serial


func present_event_choice_popup() -> void:
	clear_receipt()
	if app.structured_hud != null:
		app.structured_hud.close_details()
	if app.event_choice_popup_overlay == null:
		return
	if not app.event_choice_popup_overlay.visible:
		var popup_viewport := app.get_viewport()
		app.event_choice_popup_previous_focus_owner = popup_viewport.gui_get_focus_owner() if popup_viewport != null else null
	var summons := bool(pending_snapshot.get("rourke_call", false))
	var showdown := str(pending_snapshot.get("event_id", "")) == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
	app.rourke_call_scrim.visible = summons
	if decision_active():
		var dark := decision.event_id in ["lights_out", "lights_out_move"]
		shade.color = Color("#040718", 0.96) if dark else Color("#100e12", 0.70)
	else:
		app._set_control_font_size(app.event_choice_popup_title_label, 26 if showdown else VisualStyle.TYPE_HEADING)
		app._set_control_font_size(app.event_choice_popup_summary_label, 16 if showdown else 12)
		app.event_choice_popup_summary_label.max_lines_visible = -1 if showdown else FoundationMain.EVENT_CHOICE_SUMMARY_MAX_LINES
		app.event_choice_popup_summary_label.clip_text = not showdown
		app.event_choice_popup_scroll.follow_focus = showdown
		app.event_choice_popup_summary_label.custom_minimum_size.y = 66.0 if showdown else FoundationMain.EVENT_CHOICE_SUMMARY_MIN_HEIGHT
	app.event_choice_popup_overlay.visible = true
	choices_changed.emit()
	app.event_choice_popup_overlay.move_to_front()
	if summons:
		focus_first_event_choice()
	app.coach_guidance.sync_coach_focus_visibility()
	position_event_choice_popup()
	if decision_active():
		decision.play_in(app._reduce_motion_enabled())
	app.call_deferred("_position_event_choice_popup")
	app.call_deferred("_focus_first_event_choice")


func event_choice_focus_controls() -> Array[Control]:
	var controls: Array[Control] = []
	if app.event_choice_popup_choices_list == null:
		return controls
	for node in app.event_choice_popup_choices_list.find_children("*", "Control", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or control.focus_mode == Control.FOCUS_NONE:
			continue
		if control is BaseButton and (control as BaseButton).disabled:
			continue
		controls.append(control)
	return controls


func focus_first_event_choice() -> void:
	if not app._event_choice_popup_is_visible():
		return
	var controls := event_choice_focus_controls()
	if controls.is_empty():
		return
	var preferred: Control = null
	for control in controls:
		if str(control.get_meta("choice_id", "")) == focus_choice_id:
			preferred = control
			break
	(preferred if preferred != null else controls[0]).grab_focus()


func trap_event_choice_popup_focus(event: InputEvent) -> bool:
	var forward := event.is_action_pressed("ui_focus_next")
	var backward := event.is_action_pressed("ui_focus_prev")
	if decision_active() or str(pending_snapshot.get("event_id", "")) == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID:
		forward = forward or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down")
		backward = backward or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up")
	if not forward and not backward:
		return false
	var controls := event_choice_focus_controls()
	if controls.is_empty():
		return true
	var current := app.get_viewport().gui_get_focus_owner()
	var index := controls.find(current)
	var direction := -1 if backward else 1
	if decision_active() and decision.columns == 2 and controls.size() > 3 \
			and (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")):
		var next := index + direction * 2
		if next >= controls.size() and index < controls.size() - 1 or next < 0:
			next = controls.size() - 1
		controls[posmod(next, controls.size())].grab_focus()
		return true
	controls[posmod(index + direction, controls.size())].grab_focus()
	return true


func rourke_call_notice_visible() -> bool:
	return bool(pending_snapshot.get("rourke_call", false)) and app._event_choice_popup_is_visible()


func on_event_choice_popup_overlay_gui_input(event: InputEvent) -> void:
	if rourke_call_notice_visible() and event.is_pressed():
		focus_first_event_choice()
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and not mouse_event.pressed:
			_defer_press_recovery()
	elif event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed:
		_defer_press_recovery()


func finish_event_choice_popup_button_press() -> bool:
	if not is_instance_valid(app):
		return false
	if event_choice_popup_pressed_button == null or not event_choice_popup_pressed_callback.is_valid():
		return false
	var button := event_choice_popup_pressed_button
	var callback := event_choice_popup_pressed_callback
	var press_position := event_choice_popup_press_position
	var activation_serial := event_choice_popup_press_activation_serial
	clear_event_choice_popup_button_press()
	if _activation_serial != activation_serial:
		return false
	if not app._event_choice_popup_is_visible() or not is_instance_valid(button) or button.disabled or not button.is_visible_in_tree():
		return false
	var release_position := app.get_viewport().get_mouse_position() if app.get_viewport() != null else press_position
	if press_position.distance_to(release_position) > 10.0:
		return false
	_activation_serial += 1
	callback.call()
	return true


func clear_event_choice_popup_button_press() -> void:
	event_choice_popup_pressed_button = null
	event_choice_popup_pressed_callback = Callable()
	event_choice_popup_press_position = Vector2.ZERO
	event_choice_popup_press_activation_serial = _activation_serial


func position_event_choice_popup() -> void:
	if app.event_choice_popup_overlay == null or app.event_choice_popup_panel == null or app.event_choice_popup_scroll == null or app.event_choice_popup_content_stack == null:
		return
	var overlay_rect := app.event_choice_popup_overlay.get_global_rect()
	if overlay_rect.size.x <= 0.0 or overlay_rect.size.y <= 0.0:
		return
	var margin := float(VisualStyle.SPACE_5)
	var available_width := maxf(1.0, overlay_rect.size.x - margin * 2.0)
	var available_height := maxf(1.0, overlay_rect.size.y - margin * 2.0)
	var showdown := str(pending_snapshot.get("event_id", "")) == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
	if decision_active():
		decision.fit(Vector2(available_width, available_height), app.ui_style.accessibility_font_scale(), app.ui_style.accessibility_control_scale())
		decision.place(((overlay_rect.size - decision.size) * 0.5).floor())
		return
	var preferred_width := minf(ROURKE_CALL_POPUP_WIDTH if showdown else FoundationMain.EVENT_CHOICE_POPUP_BASE_SIZE.x, available_width)
	app.event_choice_popup_panel.custom_minimum_size = Vector2(preferred_width, VisualStyle.FLEXIBLE_SIZE)
	if app.event_choice_popup_choices_list != null:
		app.event_choice_popup_choices_list.custom_minimum_size.x = maxf(
			VisualStyle.FLEXIBLE_SIZE,
			preferred_width - float(VisualStyle.SPACE_6 * 2)
		)

	var popup_content_minimum_height := app.event_choice_popup_content_stack.get_combined_minimum_size().y
	app.event_choice_popup_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	app.event_choice_popup_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	app.event_choice_popup_scroll.custom_minimum_size = Vector2(VisualStyle.FLEXIBLE_SIZE, popup_content_minimum_height)
	var expanded_content_minimum := app.event_choice_popup_panel.get_combined_minimum_size()
	var scroll_required := expanded_content_minimum.y > available_height
	var popup_height := expanded_content_minimum.y
	if scroll_required:
		app.event_choice_popup_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		app.event_choice_popup_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		app.event_choice_popup_scroll.custom_minimum_size = Vector2.ZERO
		popup_height = available_height
	var popup_size := Vector2(preferred_width, minf(popup_height, available_height))
	var global_position := Vector2(
		overlay_rect.position.x + (overlay_rect.size.x - popup_size.x) * 0.5,
		overlay_rect.position.y + (overlay_rect.size.y - popup_size.y) * 0.5
	)
	global_position.x = clampf(global_position.x, overlay_rect.position.x + margin, overlay_rect.position.x + overlay_rect.size.x - popup_size.x - margin)
	global_position.y = clampf(global_position.y, overlay_rect.position.y + margin, overlay_rect.position.y + overlay_rect.size.y - popup_size.y - margin)
	app.event_choice_popup_panel.position = global_position - overlay_rect.position
	app.event_choice_popup_panel.size = popup_size


func reject_offer(message: String = "The ride could not reach its destination safely. Nothing was spent.") -> Dictionary:
	hide_event_choice_popup()
	app._show_message(message)
	app._refresh()
	return {"ok": false, "errors": [message], "messages": [message]}


func hide_event_choice_popup(clear_snapshot: bool = true) -> void:
	if app.event_choice_popup_overlay != null:
		app.event_choice_popup_overlay.visible = false
	app.coach_guidance.sync_coach_focus_visibility()
	clear_event_choice_popup_choices()
	if decision_active():
		_select_panel(false)
	if app.event_choice_popup_panel != null:
		app.event_choice_popup_panel.position = Vector2.ZERO
		app.event_choice_popup_panel.size = app.event_choice_popup_panel.custom_minimum_size
	focus_choice_id = ""
	app.pending_active_item_id = ""
	if clear_snapshot:
		pending_snapshot = {}
	app.wager_gate.clear_pending_wager_confirmation()
	choices_changed.emit()
	app.call_deferred("_restore_event_choice_popup_focus")


func clear_event_choice_popup_choices() -> void:
	clear_event_choice_popup_button_press()
	if app.event_choice_popup_choices_list != null:
		for child in app.event_choice_popup_choices_list.get_children():
			app.event_choice_popup_choices_list.remove_child(child)
			child.queue_free()
	if app.event_choice_popup_scroll != null:
		app.event_choice_popup_scroll.scroll_vertical = 0
