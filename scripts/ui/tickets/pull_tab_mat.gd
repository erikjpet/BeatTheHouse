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
	popup_centered(size)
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
	filed.text = "%d won  ·  %d missed" % [winners, state.pull_tab_loser_count]
	filed.visible = host.get_viewport_rect().size.x > 850 and not animating
	cash.visible = winners > 0 and source != surface
	cash.disabled = locked
	cash.text = "Cash in " + str(state.pull_tab_pending_payout_text) + ("  +%d Heat" % heat if heat else "")
	auto_open.visible = (count > 1 or auto) and not host.run_state.is_tutorial_run()
	auto_open.disabled = animating and not auto
	auto_open.text = "Stop auto" if auto else "Auto open all"
	auto_open.tooltip_text = "Stop after this step" if auto else "Peel and file every ticket, oldest first"
	primary_button.visible = not auto
	primary_button.disabled = animating
	if browsing_hand:
		heading.text = "Pull tabs  ·  %d" % count
		primary_button.text = "Inspect"
		primary_button.disabled = hand.items.is_empty()
		primary_action = "inspect"
		status.text = "Oldest first. Swipe or use the arrow keys to browse. Choose a ticket to inspect."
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
	if count == 0:
		heading.text = "Pull tabs"
		status.text = "Filing…" if animating else "Cash in here or at the counter." if winners else "All tickets filed."
		primary_action = "done"
		primary_button.text = "Done" if source == surface else "Back to machine"
		if source == surface and winners: status.text = "Redeem winners at %s." % mat.display_name
		return
	var ticket: Dictionary = state.pull_tab_stack.front()
	var opened := bool(ticket.fully_revealed)
	heading.text = "Ticket %d of %d" % [cursor + 1, count]
	primary_action = Spec.PULL_TAB_FILE_TICKET_ACTION if opened else "pull_tab_reveal_next"
	primary_button.text = "File ticket" if opened else "Peel ticket"
	if auto:
		status.text = "Opening every ticket in purchase order."
	elif animating:
		status.text = "Filing…" if source.surface_animation_active(Spec.PULL_TAB_FILE_CHANNEL) else "Peeling…"
	else:
		status.text = "Tap the ticket to file it and move on." if opened else "Tap the ticket to peel all three rows."
		if opened and int(ticket.payout) > 0: primary_button.text = "File winner"


func _display(view: Dictionary) -> void:
	view.pull_tab_mat = true
	view.room_focus_size = Cabinet.MAT_DESIGN
	view.surface_controls_native = false
	view.surface_parent_background = true
	view.surface_audio = {}
	surface.render_game_snapshot(view)
