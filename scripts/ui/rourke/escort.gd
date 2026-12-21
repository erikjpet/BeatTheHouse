extends Control
## Rourke uses the event ticket and its native tabs. A scene or a playable
## board sits between them. Only a resolved choice changes the actual run.
const SideGame := preload("res://scripts/ui/rourke/side_game.gd")
const PanelUI := preload("res://scripts/ui/event_decision_panel.gd")
const Art := preload("res://scripts/ui/rourke/escort_art.gd")
const Model := preload("res://scripts/core/casino/grand_casino_showdown_model.gd")
const HoldPeek := preload("res://scripts/ui/rourke/hold_peek.gd")
const EVENT := RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
const TRICKS := {
	"peek": [HoldPeek, "Hold Peek", "Blackjack", "Hold Peek and let go when the eye closes."],
	"count": [preload("res://scripts/ui/rourke/count_cards.gd"), "Count Cards", "Blackjack", "Turn on Count and tap the +1 and −1 markers."],
	"swap": [preload("res://scripts/ui/rourke/holdout.gd"), "Swap a card", "Video Poker", "Use Holdout to slip a spare card into your hand."],
	"nudge": [preload("res://scripts/ui/rourke/coin_nudge.gd"), "Coin Nudge", "Slots", "Use Nudge when a coin lines up."],
}
const ROUNDS := 3
const PRIMARY := Color("#20604e")
const WAIT := Color("#314e72")
const QUIET := Color("#3e414b")
const DANGER := Color("#793747")
const FRAME := Vector2(840, 528)
const VIEW := Vector2(720, 200)
const SOUNDS := ["blackjack_chip", "blackjack_deal", "blackjack_stand"]
const FINISH := 1.85

var app: FoundationMain
var panel := PanelUI.new()
var actions := panel.actions
var title_label := panel.ticket.title
var prompt_label := panel.ticket.summary
var stage := Control.new()
var shot := Control.new()
var context := HBoxContainer.new()
var hint := Label.new()
var edit: PanelUI.Tab
var passing := false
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


# A named fork reconstructs the same deal after Continue without touching
# the blackjack shoe. Include both core cheats and sample a third game.
static func lineup(run: RunState) -> Array:
	var rng := _stream(run, "lineup")
	return rng.shuffled(["peek", "count", rng.pick(["swap", "nudge"])])


static func _stream(run: RunState, key: String) -> RngStream:
	var attempt := int(run.narrative_flags.get("grand_casino_showdown_attempt", 1))
	# Entering the Back Room advances the main RNG between tricks.
	return run._create_seeded_run_rng("rourke_cheats:%d:%s" % [attempt, key])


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
	trick = ""
	result = ""
	item = ""
	selected_id = ""
	passing = phase != "call" and bool(run.narrative_flags.get("grand_casino_skip_cheats", false))
	panel.present(EVENT, "", "")
	title_label.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(26))
	prompt_label.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(17))
	match phase:
		"call":
			selected_id = "enter_back_room"
			title_label.text = "Rourke challenges you to blackjack"
			prompt_label.text = "Try three quick cheats to earn extra starting chips."
			if _preview("").confiscated_items.is_empty():
				hint.text = _stakes()
				_offer()
			else:
				hint.text = "The guards are about to search you. Check your pockets first."
				_tab("enter_back_room", "Check my pockets", _commit.bind(0))
		"walk":
			round_index = 0
			if _preview("").confiscated_items.is_empty():
				selected_id = "keep_everything"
				_next_trick()
			else:
				var choice := app._event_choice(option, review)
				if choice.is_empty() and choices.size() > 1:
					_inventory(choices)
				else:
					_review(choices[0] if choice.is_empty() else choice, choices.size() > 1)
		"search":
			round_index = 1
			selected_id = "face_rourke"
			_next_trick()
		"final":
			round_index = 2
			selected_id = "finish_escort"
			if choices[0].get("already_scored", false):
				passing = false
				title_label.text = "Your seat is ready"
				prompt_label.text = "Your earlier results are saved."
				hint.text = "Rourke is waiting at the blackjack table."
				_tab(selected_id, "Play blackjack", _commit.bind(0))
			else:
				_next_trick()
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


func _inventory(choices: Array) -> void:
	var keep := _preview("")
	var items: Array = []
	var previews := {}
	for choice: Dictionary in choices:
		var id := str(choice.item_id)
		if id not in keep.confiscated_items or previews.has(id):
			continue
		previews[id] = _preview(id)
		items.append(id)
	# Lead with the item that avoids the worst search outcome. The player
	# can still review each risky item or keep everything.
	if items.is_empty():
		_review(choices[0], false)
		return
	var tiers := ["clean", "minor", "serious", "blatant"]
	items.sort_custom(func(a, b):
		return tiers.find(previews[a].tier) < tiers.find(previews[b].tier))
	page = clampi(page, 0, items.size() - 1)
	item = str(items[page])
	title_label.text = "What will you do with %s?" % _names([item])
	prompt_label.text = "Guards will take %s. You can remove one item." % _names(keep.confiscated_items)
	hint.text = "Without it    ·    " + _search_summary(previews[item])
	if items.size() > 1:
		_link("next_items", "Next item  %d/%d" % [page + 1, items.size()], _next_page.bind(items.size()))
	for choice: Dictionary in choices:
		if choice.item_id != item:
			continue
		if choice.showdown_method == "crew":
			_tab(choice.id, "Give to the Crew\nGet it back if you survive", _show.bind(choice.id))
		else:
			_tab(choice.id, "Throw it away\nGone forever. Risk +%d Heat." % config.walk.get("trash_seen_heat", 4), _show.bind(choice.id), DANGER)
	var consequence := "Keep all your items"
	match keep.tier:
		"blatant": consequence = "Your run will end"
		"serious": consequence = "Lose items and %d chips" % keep.handicap
		"minor": consequence = "Lose " + _names(keep.confiscated_items)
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
	match method:
		"crew":
			hint.text = "The Crew will hold %s even if you skip.\n" % _names([item]) + hint.text
		"trash":
			hint.text = "%s will be gone for good. Win the first trick to avoid Heat.\n" % _names([item]) + hint.text
	title_label.text = "Earn extra chips for blackjack"
	prompt_label.text = _stakes()
	_offer()


func _stakes() -> String:
	return "Each win gives you %d chips. Each miss gives Rourke %d." % [Model.WIN_SCORE, -Model.LOSS_SCORE]


func _offer() -> void:
	if phase == "call":
		_tab(selected_id, "Try 3 cheats", _commit.bind(0))
	else:
		_tab("play_challenge", "Try 3 cheats", _start)
	_tab("pass_challenge", "Skip to blackjack\nRourke gets %d chips" % (-Model.PASS_SCORE * ROUNDS), _commit.bind(Model.PASS_SCORE), QUIET)


func _next_trick() -> void:
	if passing:
		title_label.text = "Taking your seat"
		prompt_label.text = "Rourke is dealing blackjack."
		hint.text = "You skipped the cheats. Rourke gets %d extra chips." % (-Model.PASS_SCORE * ROUNDS)
	else:
		_start()


func _start() -> void:
	if game != null or not result.is_empty():
		return
	_clear_buttons()
	shot.hide()
	trick = lineup(app.run_state)[round_index]
	game = TRICKS[trick][0].new()
	stage.custom_minimum_size.y = 267
	game.size = Vector2(720, 240)
	game.scale = stage.custom_minimum_size / game.size
	game.mouse_filter = MOUSE_FILTER_STOP
	game.paused = app.event_choice_resolution_pending
	stage.add_child(game)
	game.configure_seed(_stream(app.run_state, trick).seed_value)
	if game.has_signal("sounded"):
		game.connect("sounded", _sound)
	game.start(reduced)
	game.changed.connect(_game_changed)
	game.finished.connect(_finish)
	_game_changed()


func _sound(index: int) -> void:
	app._play_environment_audio_cue(SOUNDS[index], -6.0, "blackjack_table")


func _game_changed() -> void:
	if game == null or not result.is_empty():
		return
	title_label.text = TRICKS[trick][1]
	prompt_label.text = game.prompt()
	hint.text = game.hint()
	var moves := game.choices()
	if game is HoldPeek and not moves.is_empty():
		# Keep the native press alive while the gaze and caption change.
		var button := actions.get_child(0) as PanelUI.Tab if actions.get_child_count() else null
		if button != null:
			button.text = moves[0]
			button.accessibility_name = moves[0]
			button.dye = WAIT if game.holding and not game.safe else PRIMARY
			button.queue_redraw()
			return
		button = _tab("move_0", moves[0], game.end_peek)
		button.button_down.connect(game.begin_peek)
		button.button_up.connect(game.cancel_peek, CONNECT_DEFERRED)
	else:
		_clear_buttons()
		for i in moves.size():
			_tab("move_%d" % i, moves[i], game.play.bind(i))
	_refresh()


func _finish(won: bool) -> void:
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
	_clear_buttons()
	title_label.text = "You won %d extra chips" % score if score > 0 else "Rourke gets %d extra chips" % -score
	prompt_label.text = game.prompt()
	hint.text = "Try it in %s    ·    %s" % [TRICKS[trick][2], TRICKS[trick][3]]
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


func _render() -> void:
	var section := "THE BACK ROOM     /     BEFORE BLACKJACK"
	if not trick.is_empty():
		var flags := app.run_state.narrative_flags
		section = "TRICK %d OF %d     /     %s      /      EXTRA CHIPS     YOU  %d     ROURKE  %d" % [
			round_index + 1, ROUNDS, str(TRICKS[trick][2]).to_upper(),
			Model.player_bonus(flags) + maxi(score, 0), Model.rourke_bonus(flags) + maxi(-score, 0),
		]
	panel.ticket.section = section
	panel.ticket.measure(800, true)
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
	if not result.is_empty():
		points = app.ui_style.accessible_font_size(19)
		row_height = 108
	hint.add_theme_font_size_override("font_size", points)
	context.custom_minimum_size.y = row_height
	_fit_contents()
	shot.queue_redraw()


func _tab(id: String, text: String, callback: Callable, color := PRIMARY) -> PanelUI.Tab:
	var button := panel.add_tab(text) as PanelUI.Tab
	button.dye = color
	button.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(19))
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


func _process(delta: float) -> void:
	if not is_visible_in_tree() or panel.leaving:
		return
	var paused := not app.input_policy.application_pause_owners.is_empty()
	if game != null:
		game.paused = paused or app.event_choice_resolution_pending and result.is_empty()
		if paused and game is HoldPeek:
			game.cancel_peek()
	if paused:
		return
	# Let the previous response finish saving before advancing a skipped trick.
	if passing and not app.event_choice_resolution_pending:
		passing = false
		_commit(Model.PASS_SCORE)
		return
	clock += delta
	if not result.is_empty():
		elapsed += delta
		if not reduced and elapsed <= 0.65:
			panel.ticket.animate(minf(elapsed / 0.58, 1.0), "result")
		if not app.event_choice_resolution_pending:
			# The room rolled the action back. Reopen from the authoritative run.
			_show("")
			return
	if shot.visible:
		shot.queue_redraw()


func _draw_scene() -> void:
	Art.draw(shot, 0.0 if reduced else clock, phase == "walk" and not passing, item)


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
