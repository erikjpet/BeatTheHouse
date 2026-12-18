extends RefCounted

const EVENT_CHOICE_TEXT_MIN_HEIGHT := 34.0
const ROURKE_CALL_POPUP_WIDTH := 620.0

var app: FoundationMain
var _activation_serial := 0
var event_choice_popup_pressed_button: Button
var event_choice_popup_pressed_callback := Callable()
var event_choice_popup_press_position := Vector2.ZERO
var event_choice_popup_press_activation_serial := 0


func _init(scene: FoundationMain) -> void:
	app = scene


func begin(title: String, summary: String, snapshot: Dictionary, focus_choice_id: String = "") -> void:
	app.pending_event_choice_popup_focus_choice_id = focus_choice_id
	app.pending_event_choice_popup_snapshot = snapshot
	if app.event_choice_popup_title_label != null:
		app.event_choice_popup_title_label.text = title
	if app.event_choice_popup_summary_label != null:
		app.event_choice_popup_summary_label.text = summary
	clear_event_choice_popup_choices()


func choice_button(label: String, callback: Callable, event_id: String, choice_id: String) -> Button:
	var button := app._button(label, _activate_choice.bind(callback))
	if not event_id.is_empty() and not choice_id.is_empty():
		button.set_meta("event_id", event_id)
		button.set_meta("choice_id", choice_id)
	button.button_down.connect(capture_event_choice_popup_button_press.bind(button, callback))
	button.button_up.connect(_defer_press_recovery)
	return button


func _activate_choice(callback: Callable) -> void:
	_activation_serial += 1
	clear_event_choice_popup_button_press()
	if callback.is_valid():
		callback.call()


func _defer_press_recovery() -> void:
	finish_event_choice_popup_button_press.call_deferred()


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
	app.object_panel.add_attribute_badge_row(stack, badges_value, 16)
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
	if app.structured_hud != null:
		app.structured_hud.close_details()
	if app.event_choice_popup_overlay == null:
		return
	if not app.event_choice_popup_overlay.visible:
		var popup_viewport := app.get_viewport()
		app.event_choice_popup_previous_focus_owner = popup_viewport.gui_get_focus_owner() if popup_viewport != null else null
	var summons := bool(app.pending_event_choice_popup_snapshot.get("rourke_call", false))
	var showdown := str(app.pending_event_choice_popup_snapshot.get("event_id", "")) == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
	app.rourke_call_scrim.visible = summons
	app._set_control_font_size(app.event_choice_popup_title_label, 26 if showdown else VisualStyle.TYPE_HEADING)
	app._set_control_font_size(app.event_choice_popup_summary_label, 16 if showdown else 12)
	app.event_choice_popup_summary_label.max_lines_visible = -1 if showdown else FoundationMain.EVENT_CHOICE_SUMMARY_MAX_LINES
	app.event_choice_popup_summary_label.clip_text = not showdown
	app.event_choice_popup_scroll.follow_focus = showdown
	app.event_choice_popup_summary_label.custom_minimum_size.y = 66.0 if showdown else FoundationMain.EVENT_CHOICE_SUMMARY_MIN_HEIGHT
	app.event_choice_popup_overlay.visible = true
	app.inventory_ui.request_crystal_ball_refresh()
	app.event_choice_popup_overlay.move_to_front()
	if summons:
		focus_first_event_choice()
	app.coach_guidance.sync_coach_focus_visibility()
	position_event_choice_popup()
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
		if str(control.get_meta("choice_id", "")) == app.pending_event_choice_popup_focus_choice_id:
			preferred = control
			break
	(preferred if preferred != null else controls[0]).grab_focus()


func trap_event_choice_popup_focus(event: InputEvent) -> bool:
	var forward := event.is_action_pressed("ui_focus_next")
	var backward := event.is_action_pressed("ui_focus_prev")
	if str(app.pending_event_choice_popup_snapshot.get("event_id", "")) == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID:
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
	controls[posmod(index + direction, controls.size())].grab_focus()
	return true


func route_topmost_modal_cancel() -> bool:
	if app._crt_practice_active() and app.current_screen == FoundationMain.SCREEN_CRT:
		app.practice.close_game_test_menu()
		return true
	if app._web_manual_save_pending:
		return true
	if app.input_policy.hud_details_is_visible():
		app.structured_hud.close_details()
		return true
	if app._event_choice_popup_is_visible():
		if app.input_policy.rourke_call_notice_visible():
			focus_first_event_choice()
			return true
		if bool(app.pending_event_choice_popup_snapshot.get("dismissible", false)):
			if str(app.pending_event_choice_popup_snapshot.get("popup_type", "")) == "interactable_event":
				app.events.dismiss_interactable_event_popup()
			else:
				hide_event_choice_popup()
		return true
	if app.settings_overlay != null and app.settings_overlay.visible:
		app.settings.close_settings_menu()
		return true
	if app.current_screen == FoundationMain.SCREEN_START and app.main_menu_background != null:
		if app.main_menu_background.close_pool_practice() or app.main_menu_background.close_room_focus():
			return true
	if app.meta_items.meta_item_interaction_is_visible():
		app.meta_items.close_meta_item_interaction()
		return true
	if app._run_inventory_popup_is_visible():
		app.inventory_ui.close_run_inventory()
		return true
	if app.inventory_ui.run_journal_popup_is_visible():
		app.close_run_journal()
		return true
	if app.input_policy.world_map_overlay_is_visible():
		app.city_travel.close_world_map()
		return true
	if app._run_menu_is_visible():
		app.close_run_menu()
		return true
	if app.environment_canvas != null and app.environment_canvas.close_bar_pool():
		return true
	if app.ticket_desk != null and app.ticket_desk.sal_machine != null and app.ticket_desk.sal_machine.visible:
		app.ticket_desk.sal_machine.close_counter()
		return true
	if app.run_state != null and app.ticket_desk != null and app.ticket_desk.table_open():
		var offer := app.run_state.pending_talk_event("vince_swap_offer")
		if offer.is_empty(): app.ticket_desk.step_back()
		elif app.talk_dock.visible and app.talk_dock.option.get("id","")=="vince_swap_offer": app.ticket_desk.resolve_haggle(offer,"leave")
		else: return false
		return true
	if app.current_screen == FoundationMain.SCREEN_START and app.run_config_panel != null and app.run_config_panel.is_visible_in_tree():
		if app.content_group_panel != null and app.content_group_panel.visible:
			app.close_content_group_config()
			app.content_group_config_button.grab_focus()
		elif app.challenge_panel != null and app.challenge_panel.visible:
			app.close_challenge_selection()
			app.challenge_select_button.grab_focus()
		else:
			app.run_configuration.close_run_configuration()
		return true
	return false


func on_event_choice_popup_overlay_gui_input(event: InputEvent) -> void:
	if app.input_policy.rourke_call_notice_visible() and event.is_pressed():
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
	var showdown := str(app.pending_event_choice_popup_snapshot.get("event_id", "")) == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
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


func hide_event_choice_popup(clear_snapshot: bool = true) -> void:
	if app.event_choice_popup_overlay != null:
		app.event_choice_popup_overlay.visible = false
	app.coach_guidance.sync_coach_focus_visibility()
	clear_event_choice_popup_choices()
	if app.event_choice_popup_panel != null:
		app.event_choice_popup_panel.position = Vector2.ZERO
		app.event_choice_popup_panel.size = app.event_choice_popup_panel.custom_minimum_size
	app.pending_event_choice_popup_focus_choice_id = ""
	app.pending_active_item_id = ""
	app.numbers_surface_source_id = ""
	app.numbers_digit_options = []
	app.numbers_surface_allocation_inputs = {}
	app.numbers_stake_input = null
	app.numbers_play_type_option = null
	app.numbers_slip_submit_button = null
	app.numbers_runner_button = null
	app.numbers_fix_button = null
	app.numbers_allocation_submit_button = null
	if clear_snapshot:
		app.pending_event_choice_popup_snapshot = {}
	app.wager_gate.clear_pending_wager_confirmation()
	app.inventory_ui.request_crystal_ball_refresh()
	app.call_deferred("_restore_event_choice_popup_focus")


func clear_event_choice_popup_choices() -> void:
	clear_event_choice_popup_button_press()
	if app.event_choice_popup_choices_list != null:
		for child in app.event_choice_popup_choices_list.get_children():
			app.event_choice_popup_choices_list.remove_child(child)
			child.queue_free()
	if app.event_choice_popup_scroll != null:
		app.event_choice_popup_scroll.scroll_vertical = 0
