extends "res://scripts/ui/tickets/portable_scratch_mat.gd"

# At the counter the live cabinet owns the commands and animation clock.
# In inventory the same commands operate on the original venue's saved pile.
const Spec := preload("res://scripts/games/pull_tab_machine_spec.gd")
const Cabinet := preload("res://scripts/games/pull_tab_renderer.gd")
const PAGE_SIZE := 10
enum Filter { ALL, SEALED, OPENED, MARKED }
var filter := OptionButton.new()
var pages := OptionButton.new()
var previous := Button.new()
var following := Button.new()
var auto_open := Button.new()
var matches: Array[int] = []
var source: GameSurfaceCanvas
var revision := -1
var animating := false
var showing_stop := false
var grip_ticket := ""
var grip_start := 0.0
var peel_lead := 0.0
var sounding := ""
var last_peel := -1.0


func install(app) -> void:
	super.install(app)
	title = "Pull tabs"
	hand.quote_for_item = Callable()
	surface.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for label in ["All tickets", "Sealed", "Opened", "Marked"]:
		filter.add_item(label)
	filter.item_selected.connect(func(_index): _page(0))
	pages.item_selected.connect(_page)
	for control: Button in [filter, previous, pages, following]:
		MatStyle.button(control)
		picker.add_child(control)
		picker.move_child(control, put_away.get_index())
	previous.text = "‹"
	following.text = "›"
	previous.pressed.connect(_step.bind(-1))
	following.pressed.connect(_step.bind(1))
	MatStyle.button(auto_open)
	_button_tint(cash, Cabinet.Trim.GOLD, true)
	_button_tint(auto_open, Cabinet.Trim.MINT, false)
	primary_button.custom_minimum_size.x = 132
	auto_open.custom_minimum_size.x = 166
	cash.custom_minimum_size.x = 136
	footer.add_child(auto_open)
	footer.move_child(auto_open, primary_button.get_index())
	auto_open.pressed.connect(func(): _action(Spec.PULL_TAB_AUTO_OPEN_ACTION, 0, false))


func open_mat() -> void:
	source = host.game_surface_canvas
	game = host.current_game
	mat = host.run_state.current_environment
	_show_order()


func open_wallet(origin: String) -> void:
	if host.current_screen == host.SCREEN_GAME or host.run_state == null: return
	game = host._game_module_for_id("pull_tabs")
	if game == null: return
	mat = (game as PullTabsGame).wallet_environment(host.run_state, origin)
	if mat.is_empty(): return
	source = surface
	surface.set_game_module(game)
	ui = {"reduce_motion": host.user_settings.reduce_motion}
	_refresh_wallet()
	_show_order()


func _refresh_wallet() -> void:
	var view := game.surface_state(host.run_state, mat, ui)
	view.game_id = "pull_tabs"
	_display(view)


func _show_order() -> void:
	var state := source.realtime_surface_state()
	if state.get("game_id") != "pull_tabs" or state.get("pull_tab_stack_count", 0) == 0:
		return
	if source != surface: surface.set_game_module(game)
	revision = -1
	sounding = state.pull_tab_reveal_animation_id
	last_peel = Spec.PULL_TAB_REVEAL_TOTAL_MSEC
	_reset_lift()
	travel.clear()
	selected_copy = state.pull_tab_active_ticket_id
	filter.select(0)
	browsing_hand = state.pull_tab_stack_count > 1 and not state.pull_tab_auto_open_active
	if browsing_hand:
		_page(int(state.pull_tab_stack_cursor) / PAGE_SIZE)
	else:
		_render()
	_fit_window()
	# An embedded Window taking keyboard focus sends WM_FOCUS_OUT to the
	# cabinet. Balance only that transfer, so its Auto Open clock keeps
	# running. An existing pause or a later app focus loss still wins.
	var running: bool = source != surface and not host.input_policy.simulation_progression_paused()
	popup_centered(size)
	if running and is_embedded() and has_focus():
		host.set_application_pause_owner("focus_out", false)
	if browsing_hand:
		hand.grab_focus()
		hand.fan_out(host.user_settings.reduce_motion)
	else:
		primary_button.grab_focus()


func _process(_delta: float) -> void:
	if not visible: return
	var left_machine: bool = source != surface and (host.current_game != game or host.current_screen != host.SCREEN_GAME)
	if left_machine or host.run_state == null or host.run_state.is_terminal():
		hide()
		return
	_paper_sounds()
	if source == surface and ui.get("pull_tab_auto_open_active", false) and not _busy():
		if Time.get_ticks_msec() >= int(ui.get("pull_tab_auto_open_next_msec", 0)):
			_apply(game.surface_auto_action_command(ui, host.run_state, mat))
			_refresh_wallet()
	if source.surface_state_revision != revision or animating != _busy():
		_render()


func _busy() -> bool:
	return source.surface_animation_active(Spec.PULL_TAB_REVEAL_CHANNEL) or source.surface_animation_active(Spec.PULL_TAB_FILE_CHANNEL)


func _focus_frame() -> Rect2:
	var scale := minf(surface.size.x / Cabinet.MAT_DESIGN.x, surface.size.y / Cabinet.MAT_DESIGN.y)
	return Rect2((surface.size - Cabinet.MAT_DESIGN * scale) * 0.5 + Cabinet.TICKET.position * scale, Cabinet.TICKET.size * scale)


func _return_to_hand() -> void:
	if _busy() or source.state.pull_tab_auto_open_active: return
	if source.state.pull_tab_stack_count == 0:
		_put_away()
		return
	var origins := _placements()
	_reset_lift()
	browsing_hand = true
	_page(-1)
	travel.retreat(origins, hand.items.map(func(row): return row.id), host.user_settings.reduce_motion)
	hand.fan_out(host.user_settings.reduce_motion, origins)


func _page(requested: int) -> void:
	var tickets: Array = (game as PullTabsGame).mat_tickets(host.run_state, mat, ui if source == surface else host.game_surface_ui_state)
	matches.clear()
	var selected := 0
	var marked := 0
	for i in tickets.size():
		var ticket: Dictionary = tickets[i]
		var has_mark := not str(ticket.read_mark).is_empty()
		if has_mark: marked += 1
		match filter.selected:
			Filter.SEALED:
				if ticket.opened: continue
			Filter.OPENED:
				if not ticket.opened: continue
			Filter.MARKED:
				if not has_mark: continue
		if ticket.id == selected_copy: selected = matches.size()
		matches.append(i)
	filter.set_item_text(Filter.MARKED, "Marked (%d)" % marked)
	filter.set_item_disabled(Filter.MARKED, marked == 0)
	pages.clear()
	for first in range(0, matches.size(), PAGE_SIZE):
		pages.add_item("%d–%d of %d" % [first + 1, mini(first + PAGE_SIZE, matches.size()), matches.size()])
	var page := clampi(requested if requested >= 0 else selected / PAGE_SIZE, 0, maxi(0, pages.item_count - 1))
	if pages.item_count > 0: pages.select(page)
	var cards: Array[Dictionary] = []
	for position in range(page * PAGE_SIZE, mini((page + 1) * PAGE_SIZE, matches.size())):
		cards.append(tickets[matches[position]])
	hand_scroll.scroll_vertical = 0
	hand.present(cards, selected_copy)
	_render()
	hand.grab_focus()


func _step(direction: int) -> void:
	if browsing_hand:
		_page(pages.selected + direction)
		hand.fan_out(host.user_settings.reduce_motion)
	else:
		_action("pull_tab_prev" if direction < 0 else "pull_tab_next", 0, false)


func _select(index: int, origins := {}) -> void:
	if not browsing_hand or index < 0 or index >= hand.items.size(): return
	if origins.is_empty(): origins = _placements()
	var card: Dictionary = hand.items[index]
	selected_copy = card.id
	browsing_hand = false
	_action("pull_tab_select", card.stack_index, false)
	_lift_from(origins)
	primary_button.grab_focus()


# Commit through the same reveal action as a tap. Movement can only advance
# that ticket's animation. It never exposes a row on an uncommitted ticket.
func _pointer(action: String, _index: int, phase: String, position: Vector2) -> void:
	if action != "pull_tab_reveal_next" or browsing_hand or not visible: return
	if phase == "begin":
		if _busy() or source.state.pull_tab_auto_open_active: return
		grip_ticket = source.state.pull_tab_active_ticket_id
		grip_start = position.x
		return
	if grip_ticket.is_empty() or source.state.pull_tab_stack_count == 0: return
	if phase == "cancel" or grip_ticket != source.state.pull_tab_active_ticket_id:
		grip_ticket = ""
		return
	var distance := maxf(0.0, position.x - grip_start)
	if not source.state.pull_tab_stack.front().fully_revealed and (distance > 6 or phase == "end"):
		_action(action, 0, false)
	if phase == "end": grip_ticket = ""
	if distance <= 6 or not surface.surface_animation_active(Spec.PULL_TAB_REVEAL_CHANNEL): return
	var pulled := minf(1.0, distance / 240.0) * Spec.PULL_TAB_REVEAL_TOTAL_MSEC
	var advance := pulled - Spec.peel_time(surface, surface.state)
	if advance > 0:
		peel_lead += advance
		surface.apply_surface_state_patch({"pull_tab_peel_lead": peel_lead})


func _paper_sounds() -> void:
	var view := surface.state
	if browsing_hand or view.is_empty() or view.get("pull_tab_stack_count", 0) == 0: return
	var id := str(view.pull_tab_reveal_animation_id)
	if id.is_empty() or id != sounding or last_peel >= Spec.PULL_TAB_REVEAL_TOTAL_MSEC: return
	var ticket: Dictionary = view.pull_tab_stack.front()
	if ticket.id != view.pull_tab_reveal_animation_ticket_id: return
	var time := Spec.peel_time(surface, view)
	var tearing := false
	for row in range(3):
		var start := row * Spec.ROW_STEP_MSEC
		if last_peel < start and time >= start and time < start + Spec.PEEL_MSEC:
			materials.tap(materials.TOOTH, -13.0)
		var progress := Spec.row_progress(time, row)
		if progress > 0.03 and progress < 0.97: tearing = true
	if tearing:
		materials.stroke(materials.TEAR, clampf((time - last_peel) / 40.0, 0, 1), 1.0, -13.0)
	else:
		materials.lift()
	if int(ticket.payout) > 0 and last_peel < Spec.win_time(ticket) and time >= Spec.win_time(ticket):
		materials.tap(materials.FOIL_PRINT, -8.0)
		if ticket.payout > ticket.price: materials.play_return(ticket.payout - ticket.price, 0.08)
	elif last_peel < Spec.PULL_TAB_REVEAL_TOTAL_MSEC and time >= Spec.PULL_TAB_REVEAL_TOTAL_MSEC:
		materials.tap(materials.TAB_FREE, -12.0)
	last_peel = time


func _button_tint(button: Button, tint: Color, filled: bool) -> void:
	var ink := Color("#11131f")
	for mode: String in ["normal", "hover", "pressed"]:
		var light: bool = filled or mode != "normal"
		var fill := tint.darkened(0.12) if mode == "pressed" else tint.lightened(0.15) if mode == "hover" else tint if filled else ink.lerp(tint, 0.14)
		var style := VisualStyle.pixel_box(fill, tint, 2)
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		button.add_theme_stylebox_override(mode, style)
		button.add_theme_color_override("font_color" if mode == "normal" else "font_" + mode + "_color", ink if light else tint)
	button.add_theme_color_override("font_focus_color", ink if filled else tint)


func _action(action: String, index: int, confirm: bool) -> void:
	if not visible or (source != surface and host.current_game != game): return
	if action == "done":
		_put_away()
		return
	if action == "inspect":
		_select(hand.highlighted)
		return
	if action == Spec.PULL_TAB_AUTO_OPEN_ACTION:
		browsing_hand = false
	elif _busy() or source.state.pull_tab_auto_open_active:
		return
	if source == surface:
		if action not in ["pull_tab_select", "pull_tab_prev", "pull_tab_next", "pull_tab_reveal_next", Spec.PULL_TAB_FILE_TICKET_ACTION, Spec.PULL_TAB_AUTO_OPEN_ACTION]:
			return
		_apply(game.surface_action_command(action, index, confirm, ui, host.run_state, mat))
		_refresh_wallet()
	else:
		if action == "cash_in_tickets": _put_away()
		host._on_game_surface_action(action, index, confirm)
	if visible: _render()


func _put_away() -> void:
	if source != surface and host.current_game == game and host.game_surface_ui_state.get("pull_tab_auto_open_active", false):
		host._on_game_surface_action(Spec.PULL_TAB_AUTO_OPEN_ACTION, 0)
	hide()


func _visibility() -> void:
	if visible: return
	materials.silence()
	grip_ticket = ""
	peel_lead = 0.0
	_reset_lift()
	travel.clear()
	surface.stop_surface_audio()
	surface.clear_runtime_state()
	if game != null and host.run_state != null and (source == surface or host.current_game == game):
		game.checkpoint_surface_ui_state(ui if source == surface else host.game_surface_ui_state, host.run_state, mat)
		if source == surface:
			host.run_state.restore_portable_ticket_piles_to_environment(host.run_state.current_environment)
			host._refresh()
		host._autosave_foundation_run("Pull tabs saved.")
	mat = {}
	ui = {}
	hand.present([], "")


func _render() -> void:
	var state := source.realtime_surface_state()
	if state.get("game_id") != "pull_tabs": return
	revision = source.surface_state_revision
	animating = _busy()
	var count := int(state.pull_tab_stack_count)
	var cursor := int(state.pull_tab_stack_cursor)
	var auto := bool(state.pull_tab_auto_open_active)
	var winners := int(state.pull_tab_winner_count)
	var heat := int(state.pull_tab_cashout_heat)
	var locked := animating or auto
	if auto or count == 0: browsing_hand = false
	hand_scroll.visible = browsing_hand
	surface.visible = not browsing_hand
	show_hand.visible = not browsing_hand and count > 0
	show_hand.disabled = locked
	filter.visible = browsing_hand
	pages.visible = browsing_hand and pages.item_count > 1
	previous.visible = pages.visible or (not browsing_hand and count > 1)
	following.visible = previous.visible
	previous.disabled = locked or (pages.selected <= 0 if browsing_hand else cursor <= 0)
	following.disabled = locked or (pages.selected >= pages.item_count - 1 if browsing_hand else cursor >= count - 1)
	previous.tooltip_text = "Previous batch" if browsing_hand else "Previous ticket"
	following.tooltip_text = "Next batch" if browsing_hand else "Next ticket"
	var filed_count := winners + int(state.pull_tab_loser_count)
	filed.text = "%d ticket%s filed" % [filed_count, "" if filed_count == 1 else "s"]
	if winners > 0: filed.text += "  ·  %s ready" % state.pull_tab_pending_payout_text
	filed.visible = host.get_viewport_rect().size.x > 850
	cash.visible = source != surface and (winners > 0 or not host.run_state.is_tutorial_run())
	cash.disabled = locked or winners == 0
	cash.text = "Cash out " + str(state.pull_tab_pending_payout_text) if winners else "Cash out"
	if heat > 0: cash.text += "  +%d Heat" % heat
	cash.tooltip_text = "Redeem all filed winners at the counter" if winners else "File a winning ticket to cash out"
	auto_open.visible = (count > 1 or auto) and not host.run_state.is_tutorial_run()
	auto_open.disabled = animating and not auto
	auto_open.text = "Stop auto" if auto else "Auto open all (%d)" % count
	auto_open.tooltip_text = "Finish this step and stop" if auto else "Peel and file every ticket, oldest first. Cash out separately."
	if auto != showing_stop:
		showing_stop = auto
		_button_tint(auto_open, Cabinet.Trim.ROSE if auto else Cabinet.Trim.MINT, auto)
	# Keep Stop in the same position as Auto Open while the hand runs.
	primary_button.visible = true
	primary_button.disabled = locked
	if browsing_hand:
		heading.text = "Pull tabs  ·  %d" % count
		primary_button.text = "Inspect"
		primary_button.disabled = hand.items.is_empty()
		primary_action = "inspect"
		status.text = "Choose a ticket or auto open the whole hand, oldest first." if auto_open.visible else "Choose a ticket to inspect."
		if filter.selected == Filter.ALL and not filter.is_item_disabled(Filter.MARKED):
			status.text = "Choose Marked in the ticket list to find your winning pulls."
		if hand.items.is_empty(): status.text = "No tickets in this filter. Choose All tickets to see your hand."
		return
	selected_copy = str(state.pull_tab_active_ticket_id)
	if source != surface:
		var view := state.duplicate(false)
		# Reopening the mat must not restart a previous peel or filing animation.
		view.surface_animation_channels = source.surface_animation_channels.values()
		_display(view)
	var filing_now := source.surface_animation_active(Spec.PULL_TAB_FILE_CHANNEL)
	if count == 0:
		heading.text = "Pull tabs"
		status.text = "Cash out now or keep your winners for later." if winners else "No winners in the pile."
		if source == surface and winners: status.text = "Cash out at %s." % mat.display_name
		if locked: status.text = "Filing last ticket…"
		primary_action = "done"
		primary_button.text = "Done" if source == surface else "Back to machine"
		return
	var ticket: Dictionary = state.pull_tab_stack.front()
	var opened := bool(ticket.fully_revealed)
	heading.text = "Ticket %d of %d" % [cursor + 1, count]
	if auto:
		var total := maxi(count, int(state.pull_tab_auto_open_total))
		var current := total - count + (0 if filing_now else 1)
		heading.text = "Auto open  ·  %d of %d" % [current, total]
	primary_action = Spec.PULL_TAB_FILE_TICKET_ACTION if opened else "pull_tab_reveal_next"
	if animating:
		primary_button.text = "Filing…" if filing_now else "Peeling…"
		status.text = "Opening oldest first. Cash out separately." if auto else "Filing ticket…" if filing_now else "Match three symbols in one row."
	elif opened:
		var won := int(ticket.payout) > 0
		primary_button.text = "File " + Cabinet.Money.format_currency_amount(state.wager_currency, ticket.payout) + " win" if won else "File ticket"
		status.text = "File this winner to add it to your cash-out total." if won else "Tap the ticket to file it."
		if source == surface and won: status.text = "File this winner to redeem at %s." % mat.display_name
		if auto:
			primary_button.text = "Filing…"
			status.text = "Winner! Adding to your filed tickets…" if won else "Filing ticket…"
	else:
		primary_button.text = "Opening…" if auto else "Peel ticket"
		status.text = "Opening oldest first. Cash out separately." if auto else "Tap the ticket or drag right to peel all three rows."


func _display(view: Dictionary) -> void:
	if str(view.pull_tab_reveal_animation_id) != sounding:
		sounding = str(view.pull_tab_reveal_animation_id)
		last_peel = -1.0
		peel_lead = 0.0
	view.pull_tab_peel_lead = peel_lead
	view.pull_tab_mat = true
	view.room_focus_size = Cabinet.MAT_DESIGN
	view.surface_controls_native = false
	view.surface_parent_background = true
	view.surface_audio = {}
	surface.render_game_snapshot(view)
