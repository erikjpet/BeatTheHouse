extends Control
## Rourke uses the event ticket and its native tabs. A scene or a playable
## board sits between them. Only a resolved choice changes the actual run.
const SideGame := preload("res://scripts/ui/rourke/side_game.gd")
const PanelUI := preload("res://scripts/ui/event_decision_panel.gd")
const Art := preload("res://scripts/ui/rourke/escort_art.gd")
const Model := preload("res://scripts/core/casino/grand_casino_showdown_model.gd")
const Deal := preload("res://scripts/core/casino/trick_deal.gd")
const HoldPeek := preload("res://scripts/ui/rourke/hold_peek.gd")
const EVENT := RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
const TRICKS := {
	"peek": [HoldPeek, "Blackjack   ·   Hold Peek", [4.8, 3.6, 3.0], "Retry Peek"],
	"count": [preload("res://scripts/ui/rourke/count_cards.gd"), "Blackjack   ·   Card counting", [5.0, 4.0, 3.5], "Count shown"],
	"swap": [preload("res://scripts/ui/rourke/holdout.gd"), "Video Poker   ·   Holdout", [4.0, 3.0, 2.0], "Swap marked"],
	"nudge": [preload("res://scripts/ui/rourke/coin_nudge.gd"), "Slots   ·   Coin nudge", [4.6, 3.8, 3.4], "Slow coin"],
	"die": [preload("res://scripts/ui/rourke/loaded_die.gd"), "Loaded die", [3.4, 3.1, 2.9], "Roll shown"],
	"ace": [preload("res://scripts/ui/rourke/marked_ace.gd"), "Marked ace", [4.0, 3.0, 2.0], "Ace marked"],
	"sweep": [preload("res://scripts/ui/rourke/chip_sweep.gd"), "Chip sweep", [4.4, 3.7, 3.1], "Path shown"],
	"tabs": [preload("res://scripts/ui/rourke/pull_rows.gd"), "Pull Tabs", [2.8, 2.1, 1.6], "Best row lit"],
}
const ROUNDS := Model.ROUNDS
const PRIMARY := Color("#20604e")
const WAIT := Color("#314e72")
const QUIET := Color("#3e414b")
const DANGER := Color("#793747")
const FRAME := Vector2(840, 528)
const VIEW := Vector2(720, 200)
const SOUNDS := ["blackjack_chip", "blackjack_deal", "blackjack_stand"]
const FINISH := 0.95
const RETRY := 0.75

var app: FoundationMain
var panel := PanelUI.new()
var actions := panel.actions
var title_label := panel.ticket.title
var prompt_label := panel.ticket.summary
var header := preload("res://scripts/ui/rourke/trick_header.gd").new()
var flash := preload("res://scripts/ui/rourke/trick_flash.gd").new()
var stage := Control.new()
var shot := Control.new()
var context := HBoxContainer.new()
var hint := Label.new()
var edit: PanelUI.Tab
var passing := false
var retrying := false
var retried := false
var kit := {}
var labels := {}
var skipping := false
var game: SideGame
var config: Dictionary
var phase := ""
var round_index := 0
var trick := ""
var item := ""
var selected_id := ""
var page := 0
var reduced := false
var clock := 0.0
var elapsed := 0.0
var result := ""
var score := 0


func _init(host: FoundationMain) -> void:
	app = host
	name = "RourkeEscort"
	# The first ticket is measured before the hidden overlay has its width.
	title_label.clip_text = true
	prompt_label.clip_text = true
	size = FRAME
	panel.size = FRAME
	add_child(panel)
	panel.stack.add_theme_constant_override("separation", 9)
	stage.custom_minimum_size = Vector2(800, 222)
	stage.clip_contents = true
	stage.texture_filter = TEXTURE_FILTER_NEAREST
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	panel.stack.add_child(stage)
	panel.stack.move_child(stage, 1)
	shot.size = VIEW
	shot.scale = Vector2(800, 222) / VIEW
	shot.draw.connect(_draw_scene)
	shot.mouse_filter = MOUSE_FILTER_IGNORE
	stage.add_child(shot)
	stage.add_child(flash)
	flash.hide()
	context.add_theme_constant_override("separation", PanelUI.GAP)
	panel.stack.add_child(context)
	panel.stack.move_child(context, 2)
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.custom_minimum_size.y = 30
	hint.add_theme_constant_override("line_spacing", 0)
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	hint.add_theme_color_override("font_color", PanelUI.Tab.CREAM)
	hint.add_theme_color_override("font_shadow_color", Color("#091715"))
	hint.add_theme_constant_override("shadow_offset_y", 2)
	context.add_child(hint)
	header.hide()
	panel.stack.add_child(header)
	panel.stack.move_child(header, 1)
	panel.custom_minimum_size = FRAME
	panel.minimum_size_changed.connect(_fit_contents)
	panel.place(Vector2.ZERO)


func _fit_contents() -> void:
	# Wrap the ticket around its content, including multi-line hints and
	# larger text. A previous, taller choice must not push the new one offscreen.
	panel.reset_size()
	size = panel.size
	fit()


func fit() -> void:
	var space := app.event_choice_popup_overlay.size
	var factor := minf(1.26, minf((space.x - 22.0) / size.x, (space.y - 22.0) / size.y))
	scale = Vector2.ONE * maxf(0.1, factor)
	position = ((space - size * scale) * 0.5).round()


static func lineup(run: RunState) -> Array:
	return Deal.lineup(run)


static func levels(run: RunState) -> Array:
	var rng := Deal.stream(run, "difficulty")
	return rng.shuffled([0, 1, 2, rng.pick([0, 1, 1, 2, 2]), rng.pick([1, 2, 2])])


func present(option: Dictionary, review: String) -> bool:
	var choices: Array = option.get("choices", [])
	if choices.is_empty():
		return false
	var first := phase.is_empty()
	var run := app.run_state
	var step := str(run.narrative_flags.get("grand_casino_showdown_step", ""))
	var previous := phase
	phase = {
		RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK: "walk",
		RunState.GRAND_CASINO_SHOWDOWN_STEP_PAT_DOWN: "search",
		RunState.GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION: "final",
	}.get(step, "call") if not app.input_policy.rourke_call_pending() else "call"
	if phase != previous:
		clock = 0.0
		page = 0
	_clear_game()
	_clear_buttons()
	config = app.library.event(EVENT).get("payload", {})
	reduced = app._reduce_motion_enabled()
	score = 0
	retrying = false
	retried = false
	kit = {}
	skipping = false
	trick = ""
	result = ""
	item = ""
	selected_id = ""
	passing = phase in ["search", "final"] and bool(run.narrative_flags.get("grand_casino_skip_cheats", false))
	panel.present(EVENT, "", "")
	title_label.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(26))
	prompt_label.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(17))
	match phase:
		"call":
			selected_id = "enter_back_room"
			title_label.text = "Rourke wants a game"
			prompt_label.text = "Five quick cheats. Then blackjack."
			hint.text = "Your gear can help before the search."
			_tab(selected_id, "Check my pockets", _commit.bind(0))
		"walk":
			skipping = not review.is_empty() and review != "play_challenge"
			if not skipping:
				_offer()
			else:
				# Only skipping takes the original route through the search.
				var choice := app._event_choice(option, review)
				if choice.is_empty() and choices.size() > 2:
					_inventory(choices)
				else:
					_review(app._event_choice(option, "keep_everything") if choice.is_empty() else choice, choices.size() > 2)
		"search", "final":
			round_index = Model.trick_index(run.narrative_flags)
			selected_id = str(choices[0].id)
			# Room popups can omit choice metadata. The saved counter also
			# covers older completed games and direct starts at the table.
			if round_index >= ROUNDS:
				passing = false
				title_label.text = "Your seat is ready"
				prompt_label.text = "Your earlier results are saved."
				hint.text = "Rourke is waiting at the blackjack table."
				_tab(selected_id, "Play blackjack", _commit.bind(0))
			elif passing:
				title_label.text = "Taking your seat"
				prompt_label.text = "Rourke is dealing blackjack."
				hint.text = "You skipped the cheats."
			else:
				_start()
	_render()
	app.popup_choices.begin(title_label.text, prompt_label.text, {
		"visible": true, "blocking": true, "popup_type": "interactable_event",
		"interaction_kind": "event", "dismissible": false, "rourke_call": phase == "call",
		"event_id": EVENT, "trigger_context": {}, "summary": prompt_label.text, "choices": choices,
	}, _preferred())
	app.popup_choices.present_event_choice_popup()
	if first:
		# The first layout runs while the overlay is still hidden. Re-measure
		# after the stack has its width so text can wrap at the chosen scale.
		_render.call_deferred()
		panel.play_in(reduced)
	return true


func _names(ids: Array) -> String:
	var names := PackedStringArray()
	for id in ids.slice(0, 2):
		names.append(str(app.library.item(str(id)).get("display_name", app._label_from_id(str(id)))))
	return " and ".join(names) if ids.size() <= 2 else "%s and %d more" % [names[0], ids.size() - 1]


func _preview(removed: String) -> Dictionary:
	var run := app.run_state
	var inventory := run.inventory.duplicate()
	if not removed.is_empty():
		var index := run.grand_casino_showdown_walk_item_index(removed)
		if index >= 0:
			inventory.remove_at(index)
	return Model.pat_down(inventory, config.pat_down, bool(run.narrative_flags.get("grand_casino_watched_cheat_evidence", false)))


func _search_summary(search: Dictionary) -> String:
	var seized: Array = search.confiscated_items
	if seized.is_empty():
		return "The guards won’t take anything."
	if search.tier == "blatant":
		if search.watched_escalation:
			return "Rourke saw you cheat. If the guards find %s, your run ends." % _names(seized)
		return "If the guards find %s, your run ends." % _names(seized)
	var cost := "The guards will take %s." % _names(seized)
	if search.tier == "serious":
		cost += " Start with %d fewer chips. Bet %d more per hand." % [search.handicap, config.duel_terms.get("serious_forced_ante", 5)]
	return cost


func _offer() -> void:
	selected_id = "play_challenge"
	page = 0
	var run := app.run_state
	kit = Deal.preview(run).tools
	labels.clear()
	var inventory := run.inventory.duplicate()
	var spent: Array[int] = []
	for key: String in kit:
		var id: String = kit[key]
		labels[id] = [_names([id]), TRICKS[key][3], app.library.item(id).get("asset_path", "")]
		spent.append(run.grand_casino_showdown_walk_item_index(id))
	spent.sort()
	spent.reverse()
	for index in spent:
		inventory.remove_at(index)
	var search := Model.pat_down(inventory, config.pat_down, bool(run.narrative_flags.get("grand_casino_watched_cheat_evidence", false)))
	title_label.text = "Five tricks before blackjack"
	prompt_label.text = "Win    +%d for you       ·       Miss    +%d for Rourke" % [Model.WIN_SCORE, -Model.LOSS_SCORE]
	hint.text = "Each tool helps once, then gets discarded." if not kit.is_empty() else "Beat the clock for extra chips." if not reduced else "Play for extra chips."
	if search.tier != "clean":
		hint.text += " " + _search_summary(search)
	var use := "Play 5 tricks"
	if not kit.is_empty():
		use += "\nUse %d tools" % kit.size() if kit.size() > 1 else "\nUse " + _names(kit.values())
	if search.tier == "blatant":
		use = "Play 5 tricks\nRun ends at search"
	_tab("play_challenge", use, _commit.bind(0), DANGER if search.tier == "blatant" else PRIMARY)
	_tab("pass_challenge", "Skip to search\nRourke gets %d chips" % (-Model.PASS_SCORE * ROUNDS), _show.bind("items"), QUIET)


func _inventory(choices: Array) -> void:
	var keep := _preview("")
	var items: Array = []
	var previews := {}
	for choice: Dictionary in choices:
		var id := str(choice.item_id)
		if id.is_empty() or previews.has(id):
			continue
		previews[id] = _preview(id)
		items.append(id)
	# Lead with the item that avoids the worst search outcome. The player
	# can still review every eligible item, even a safe one.
	if items.is_empty():
		_review(app._event_choice({"choices": choices}, "keep_everything"), false)
		return
	var tiers := ["clean", "minor", "serious", "blatant"]
	items.sort_custom(func(a, b):
		if (a in keep.confiscated_items) != (b in keep.confiscated_items):
			return a in keep.confiscated_items
		return tiers.find(previews[a].tier) < tiers.find(previews[b].tier))
	page = clampi(page, 0, items.size() - 1)
	item = str(items[page])
	title_label.text = _names([item])
	prompt_label.text = "The guards will take this." if item in keep.confiscated_items else "Safe to keep."
	hint.text = "You can leave one item behind." if keep.confiscated_items.is_empty() else "Without it    ·    " + _search_summary(previews[item])
	if page == items.size() - 1:
		_link("go_back", "Back to tricks", _show.bind(""))
	else:
		_link("next_items", "Next item  %d/%d" % [page + 1, items.size()], _next_page.bind(items.size()))
	var consequence := ""
	match keep.tier:
		"blatant": consequence = "Your run will end"
		"serious": consequence = "Lose items and %d chips" % keep.handicap
		"minor": consequence = "Lose " + _names(keep.confiscated_items)
	if keep.tier == "clean":
		_tab("keep_everything", "Keep everything", _show.bind("keep_everything"))
	for choice: Dictionary in choices:
		if choice.item_id != item:
			continue
		if choice.showdown_method == "crew":
			_tab(choice.id, "Give to Crew\nBack if you survive", _show.bind(choice.id))
		else:
			_tab(choice.id, "Throw away\nGone for good", _show.bind(choice.id), DANGER)
	if keep.tier != "clean":
		_tab("keep_everything", "Do nothing\n" + consequence, _show.bind("keep_everything"), QUIET if keep.tier != "blatant" else DANGER)


func _next_page(pages: int) -> void:
	page = (page + 1) % pages
	_show("items")


func _show(id: String) -> void:
	app._show_interactable_event_popup(EVENT, id)


func _review(choice: Dictionary, can_change: bool) -> void:
	item = str(choice.item_id)
	var method := str(choice.showdown_method)
	selected_id = str(choice.id)
	var search := _preview(item)
	hint.text = _search_summary(search)
	if search.tier == "blatant":
		title_label.text = "This search will end your run"
		prompt_label.text = "The guards will take %s." % _names(search.confiscated_items)
		if can_change:
			_tab("change_walk_choice", "Go back to items", _show.bind("items"))
		_tab(selected_id, "End my run", _commit.bind(0), DANGER)
		return
	if can_change:
		_link("change_walk_choice", "Change item" if method != "keep" else "Review items", _show.bind("items"))
	title_label.text = "Skip the five tricks?"
	match method:
		"crew":
			hint.text = "The Crew will hold %s. " % _names([item]) + hint.text
		"trash":
			hint.text = "Lose %s for good. Risk +%d Heat. " % [_names([item]), config.walk.get("trash_seen_heat", 4)] + hint.text
		_:
			if not can_change:
				hint.text = "Nothing to drop off. " + hint.text
	prompt_label.text = "Rourke starts with %d extra chips." % (-Model.PASS_SCORE * ROUNDS)
	_tab("go_back", "Back to tricks", _show.bind(""))
	_tab("pass_challenge", "Skip to blackjack", _commit.bind(Model.PASS_SCORE), QUIET)


func _start() -> void:
	if game != null or not result.is_empty():
		return
	_clear_buttons()
	shot.hide()
	trick = lineup(app.run_state)[round_index]
	header.show()
	panel.ticket.hide()
	game = TRICKS[trick][0].new()
	stage.custom_minimum_size.y = 267
	game.size = Vector2(720, 240)
	game.scale = stage.custom_minimum_size / game.size
	game.mouse_filter = MOUSE_FILTER_STOP
	game.paused = app.event_choice_resolution_pending
	stage.add_child(game)
	game.difficulty = levels(app.run_state)[round_index]
	game.assist = Deal.tool_for(app.run_state, trick)
	game.configure_seed(Deal.stream(app.run_state, trick).seed_value)
	if game.has_signal("sounded"):
		game.connect("sounded", _sound)
	stage.move_child(flash, -1)
	flash.show()
	_deal()
	game.changed.connect(_game_changed)
	game.finished.connect(_finish)
	_game_changed()


func _deal() -> void:
	game.start(reduced)
	var seconds := float(TRICKS[trick][2][game.difficulty])
	if not game.assist.is_empty() and trick != "peek":
		seconds += 1.0
	game.arm(0.0 if reduced else seconds)
	header.meter = 1.0
	flash.play(0, reduced)
	_sound(1)


func _sound(index: int) -> void:
	app._play_environment_audio_cue(SOUNDS[index], -6.0, "blackjack_table")


func _game_changed() -> void:
	if game == null or retrying or not result.is_empty():
		return
	title_label.text = game.prompt()
	prompt_label.text = TRICKS[trick][1]
	hint.text = ""
	var moves := game.choices()
	if moves.is_empty():
		hint.text = prompt_label.text
	if game is HoldPeek and not moves.is_empty():
		# Keep the native press alive while the gaze and caption change.
		var button := actions.get_child(0) as PanelUI.Tab if actions.get_child_count() else null
		if button != null:
			button.text = moves[0]
			button.accessibility_name = moves[0]
			button.dye = WAIT if game.holding and not game.safe else PRIMARY
			button.queue_redraw()
			_update_header()
			return
		button = _tab("move_0", moves[0], game.end_peek)
		button.button_down.connect(game.begin_peek)
		button.button_up.connect(game.cancel_peek, CONNECT_DEFERRED)
	elif trick == "count" and not moves.is_empty() and actions.get_child_count() == moves.size():
		# Keep keyboard focus on the last sign between consecutive cards.
		_update_header()
		return
	else:
		_clear_buttons()
		for i in moves.size():
			_tab("move_%d" % i, moves[i], game.play.bind(i))
	_refresh()


func _finish(won: bool) -> void:
	if retrying or not result.is_empty():
		return
	if not won and game.assist == "coolers_cufflinks" and not retried:
		retrying = true
		elapsed = 0.0
		game.paused = true
		_clear_buttons()
		title_label.text = "Try again!"
		hint.text = "Cooler’s Cufflinks"
		_sound(1)
		_refresh()
		return
	_commit(Model.WIN_SCORE if won else Model.LOSS_SCORE)


func _commit(points: int) -> void:
	if app.event_choice_resolution_pending or not result.is_empty():
		return
	if not app.events.activate_event_response_action("event_response:%s:%s" % [EVENT, selected_id], {}, points):
		_show("")
		return
	if game == null:
		return
	elapsed = 0.0
	score = points
	result = "hit" if score > 0 else "miss"
	game.mouse_filter = MOUSE_FILTER_IGNORE
	flash.play(score, reduced)
	_clear_buttons()
	title_label.text = "You +%d!" % score if score > 0 else "Rourke +%d" % -score
	prompt_label.text = game.prompt()
	hint.text = "Time’s up!" if game.expired else TRICKS[trick][1]
	if not game.assist.is_empty():
		hint.text += "    ·    %s discarded" % _names([game.assist])
	_sound(0 if score > 0 else 2)
	_refresh()


func playing_outcome() -> bool:
	return not result.is_empty() and elapsed < FINISH


func _preferred() -> String:
	if actions.get_child_count() == 0:
		return ""
	return str(actions.get_child(0).get_meta("choice_id", ""))


func _refresh() -> void:
	_render()
	app.popup_choices.focus_choice_id = _preferred()
	app.popup_choices.choices_changed.emit()
	app.popup_choices.focus_first_event_choice()


func _update_header() -> void:
	var flags := app.run_state.narrative_flags
	var boost := ""
	if not game.assist.is_empty():
		boost = "Last chance" if retried else str(TRICKS[trick][3])
	header.show_command(title_label.text, app.ui_style.accessible_font_size(41), round_index,
		Model.player_bonus(flags) + maxi(score, 0), Model.rourke_bonus(flags) + maxi(-score, 0), score, reduced, game.difficulty, boost)


func _render() -> void:
	if game == null:
		panel.ticket.section = "ITEM DROP-OFF" if skipping else "YOUR GEAR" if phase == "walk" else "THE BACK ROOM     /     BEFORE BLACKJACK"
		panel.ticket.measure(800, true)
	else:
		_update_header()
	context.visible = game == null or actions.get_child_count() == 0
	actions.visible = actions.get_child_count() > 0
	var width := (800.0 + PanelUI.GAP) / maxi(1, actions.get_child_count()) - PanelUI.GAP
	var action_height := 78.0 if result.is_empty() else 0.0
	for button: PanelUI.Tab in actions.get_children():
		button.custom_minimum_size.x = floorf(width)
		button.fit_height(width, action_height)
		action_height = maxf(action_height, button.custom_minimum_size.y)
	for button: PanelUI.Tab in actions.get_children():
		button.custom_minimum_size.y = action_height
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row_height := 34.0
	if edit != null:
		edit.custom_minimum_size.x = maxf(155, edit.unwrapped_width())
		edit.fit_height(edit.custom_minimum_size.x, 46)
		row_height = edit.custom_minimum_size.y
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var points := app.ui_style.accessible_font_size(17)
	if game != null and context.visible:
		points = app.ui_style.accessible_font_size(19)
		row_height = 78
	hint.add_theme_font_size_override("font_size", points)
	context.custom_minimum_size.y = row_height
	_fit_contents()
	shot.queue_redraw()


func _tab(id: String, text: String, callback: Callable, color := PRIMARY) -> PanelUI.Tab:
	var button := panel.add_tab(text) as PanelUI.Tab
	button.dye = color
	button.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(23 if game != null else 19))
	if text.contains("\n"):
		button.autowrap_mode = TextServer.AUTOWRAP_OFF
		button.detail_size = app.ui_style.accessible_font_size(16)
	app.popup_choices.connect_choice(button, _choose.bind(callback), EVENT, id)
	return button


func _link(id: String, text: String, callback: Callable) -> void:
	edit = _tab(id, text, callback, QUIET)
	edit.reparent(context, false)
	edit.size_flags_horizontal = SIZE_SHRINK_END
	edit.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(16))


func _choose(callback: Callable) -> void:
	if not app.event_choice_resolution_pending and result.is_empty() and callback.is_valid():
		callback.call()


func _clear_buttons() -> void:
	app.popup_choices.clear_event_choice_popup_button_press()
	if edit != null:
		context.remove_child(edit)
		edit.queue_free()
		edit = null
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()


func _clear_game() -> void:
	if game != null:
		stage.remove_child(game)
		game.queue_free()
		game = null
	stage.custom_minimum_size.y = 222
	shot.show()
	flash.hide()
	header.hide()
	panel.ticket.show()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or panel.leaving:
		return
	var paused := not app.input_policy.application_pause_owners.is_empty()
	if game != null:
		game.paused = paused or retrying or game.expired or (app.event_choice_resolution_pending and result.is_empty())
		if game.duration > 0:
			var before := header.meter * game.duration
			header.meter = game.remaining / game.duration
			if before > 1.0 and game.remaining <= 1.0 and result.is_empty() and not retrying:
				_sound(0)
		if paused and game is HoldPeek:
			game.cancel_peek()
	if paused:
		return
	if retrying:
		elapsed += delta
		if elapsed >= RETRY:
			retried = true
			game.paused = false
			_deal()
			retrying = false
			_game_changed()
		return
	# Let the previous response finish saving before advancing a skipped trick.
	if passing and not app.event_choice_resolution_pending:
		passing = false
		_commit(Model.PASS_SCORE)
		return
	clock += delta
	if not result.is_empty():
		elapsed += delta
		if not app.event_choice_resolution_pending:
			# The room rolled the action back. Reopen from the authoritative run.
			_show("")
			return
	if shot.visible:
		shot.queue_redraw()


func _draw_scene() -> void:
	if not kit.is_empty():
		Art.gear(shot, 0.0 if reduced else clock, labels)
	else:
		Art.draw(shot, 0.0 if reduced else clock, phase == "walk", item)


func close() -> void:
	if result.is_empty() or reduced or not is_visible_in_tree():
		queue_free()
		return
	# Leave a non-interactive ticket to animate out over the incoming table.
	reparent(app)
	mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	panel.tree_exited.connect(queue_free, CONNECT_ONE_SHOT)
	panel.play_out("result", reduced)
