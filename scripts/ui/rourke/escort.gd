extends Control
## Rourke uses the event ticket and its native tabs. A scene or a playable
## board sits between them. Only a resolved choice changes the actual run.
const SideGame := preload("res://scripts/ui/rourke/side_game.gd")
const PanelUI := preload("res://scripts/ui/event_decision_panel.gd")
const Art := preload("res://scripts/ui/rourke/escort_art.gd")
const Ledger := preload("res://scripts/ui/rourke/ledger_copy.gd")
const Model := preload("res://scripts/core/casino/grand_casino_showdown_model.gd")
const EVENT := RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
const BlindSpots := preload("res://scripts/ui/rourke/blind_spots.gd")
const GAMES := [
	BlindSpots,
	preload("res://scripts/ui/rourke/search_shuffle.gd"),
	preload("res://scripts/ui/rourke/bank_shot.gd"),
	preload("res://scripts/ui/rourke/split_twenty_one.gd"),
	preload("res://scripts/ui/rourke/read_deal.gd"),
]
const TITLES := ["Blind Spots", "Under Cover", "Bank Shot", "Two Hands", "Read the Deal"]
const RULES := [
	"Dodge the cameras. Deliver a note to the Crew.",
	"Follow the hidden chip through the shuffle.",
	"Bank a chip off the brass rail into the gold pocket.",
	"Split the cards to make two hands of 21.",
	"Spot a clean deal, a rigged shoe or a hidden card.",
]
const LENGTHS := ["3 or 5 steps and a handoff", "2 or 4 swaps", "1 or 2 pockets", "3 or 5 cards", "1 or 2 deals"]
const FRAME := Vector2(840, 528)
const VIEW := Vector2(720, 200)
const SOUNDS := ["blackjack_chip", "blackjack_deal", "blackjack_stand"]
const REVEAL := 0.8
const FINISH := 0.87

var app: FoundationMain
var panel := PanelUI.new()
var actions := panel.actions
var title_label := panel.ticket.title
var prompt_label := panel.ticket.summary
var stage := Control.new()
var shot := Control.new()
var hint := Label.new()
var game: SideGame
var config: Dictionary
var phase := ""
var beat := 0
var challenge := 0
var item := ""
var method := ""
var selected_id := ""
var page := 0
var high := false
var reduced := false
var clock := 0.0
var elapsed := 0.0
var result := ""
var score := 0
var last_button := ""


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
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.custom_minimum_size.y = 30
	hint.clip_text = true
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	hint.add_theme_color_override("font_color", PanelUI.Tab.CREAM)
	hint.add_theme_color_override("font_shadow_color", Color("#091715"))
	hint.add_theme_constant_override("shadow_offset_y", 2)
	panel.stack.add_child(hint)
	panel.stack.move_child(hint, 2)
	actions.custom_minimum_size.y = 74
	panel.place(Vector2.ZERO)


func fit() -> void:
	var space := app.event_choice_popup_overlay.size
	var factor := minf(1.26, minf((space.x - 22.0) / size.x, (space.y - 22.0) / size.y))
	scale = Vector2.ONE * maxf(0.1, factor)
	position = ((space - size * scale) * 0.5).round()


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
		RunState.GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION: "ledger",
	}.get(step, "call") if not app.input_policy.rourke_call_pending() else "call"
	if phase != previous:
		clock = 0.0
		page = 0
	_clear_game()
	_clear_buttons()
	config = app.library.event(EVENT).get("payload", {})
	reduced = app._reduce_motion_enabled()
	score = 0
	beat = 0
	result = ""
	item = ""
	method = ""
	selected_id = ""
	last_button = ""
	panel.present(EVENT, "", "")
	title_label.add_theme_font_size_override("font_size", 26)
	prompt_label.add_theme_font_size_override("font_size", 17)
	match phase:
		"call":
			title_label.text = "The House Calls"
			prompt_label.text = "“Walk with me. We’ll settle this at my table.”"
			hint.text = "Five games. Win chips for your stack. Miss and Rourke wins the chips you risk."
			_tab("enter_back_room", "Follow Rourke", _commit.bind(0))
			selected_id = "enter_back_room"
		"walk":
			challenge = 0
			var choice := app._event_choice(option, review)
			if choice.is_empty() and choices.size() > 1:
				_inventory(choices)
			else:
				_review(choices[0] if choice.is_empty() else choice, choices.size() > 1)
		"search":
			challenge = 1
			selected_id = "face_rourke"
			var search: Dictionary = run.narrative_flags.get("grand_casino_showdown_pat_down", {})
			var seized: Array = search.get("confiscated_items", [])
			var found := "Nothing seized."
			if not seized.is_empty():
				item = str(seized[0])
				found = "Seized %s." % _names(seized)
			title_label.text = "The Search   ·   Under Cover"
			prompt_label.text = found + " " + RULES[challenge]
			hint.text = _cost(search)
			if run.narrative_flags.get("grand_casino_showdown_trash_seen", false):
				hint.text += "   ·   Spotted  +%d Heat" % int(config.walk.get("trash_seen_heat", 4))
			_stakes()
		"ledger":
			var status := run.grand_casino_showdown_interrogation_status(config)
			beat = int(status.beat_index)
			challenge = beat + 2
			title_label.text = "Rourke’s Ledger   %d / %d" % [beat + 1, status.beat_count]
			prompt_label.text = Ledger.question(run, status)
			hint.text = "Average leverage changes your stack. Cheating makes Rourke tougher."
			for choice: Dictionary in choices:
				_tab(str(choice.id), Ledger.answer(choice), _answer.bind(choice))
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


func _cost(search: Dictionary) -> String:
	match str(search.tier):
		"blatant":
			if search.watched_escalation:
				return "Caught cheating with contraband. The search will end your run."
			return "Too much contraband. The search will end your run."
		"serious":
			return "Search penalty   −%d opening chips   ·   +%d per bet" % [search.handicap, config.duel_terms.get("serious_forced_ante", 5)]
		"minor":
			return "You lose the item. Your stack is safe."
	return "No search penalty."


func _inventory(choices: Array) -> void:
	title_label.text = "The Walk"
	prompt_label.text = "Move one item before the search, or keep walking."
	var seized: Array = _preview("").confiscated_items
	hint.text = "At risk   ·   " + _names(seized) if not seized.is_empty() else "Nothing in your pockets will set off the scanner."
	var options: Array = []
	var safe: Array = []
	for choice: Dictionary in choices:
		if choice.showdown_method == "keep":
			continue
		if choice.item_id in seized:
			options.append(choice)
		else:
			safe.append(choice)
	options.append_array(safe)
	var pages := ceili(options.size() / 2.0)
	page = clampi(page, 0, pages - 1)
	for choice: Dictionary in options.slice(page * 2, page * 2 + 2):
		var verb := "Hand off" if choice.showdown_method == "crew" else "Ditch"
		_tab(choice.id, verb + "\n" + _names([choice.item_id]), _review_item.bind(choice.id))
	_tab("keep_everything", "Keep everything", _review_item.bind("keep_everything"))
	if pages > 1:
		_tab("next_items", "More items\n%d / %d" % [page + 1, pages], _next_page.bind(pages))


func _next_page(pages: int) -> void:
	page = (page + 1) % pages
	_review_item("")


func _review_item(id: String) -> void:
	app._show_interactable_event_popup(EVENT, id)


func _review(choice: Dictionary, can_change: bool) -> void:
	item = str(choice.item_id)
	method = str(choice.showdown_method)
	selected_id = str(choice.id)
	var search := _preview(item)
	title_label.text = "The Walk   ·   Blind Spots"
	prompt_label.text = RULES[0]
	match method:
		"crew":
			prompt_label.text = "Get %s to the Crew. Survive to get it back." % _names([item])
		"trash":
			prompt_label.text = "Ditch %s for good. Pass the Crew a note unseen to avoid Heat." % _names([item])
	hint.text = _cost(search)
	if search.tier == "blatant":
		if can_change:
			_tab("change_walk_choice", "Choose again", _review_item.bind(""))
		_tab(selected_id, "Accept defeat", _commit.bind(0))
		return
	if not search.confiscated_items.is_empty():
		hint.text = "Guards will seize %s." % _names(search.confiscated_items)
		if search.tier == "serious":
			hint.text += "   −%d chips   ·   +%d per bet" % [search.handicap, config.duel_terms.get("serious_forced_ante", 5)]
	_stakes()
	if can_change:
		_tab("change_walk_choice", "Choose again", _review_item.bind(""))


func _answer(choice: Dictionary) -> void:
	selected_id = str(choice.id)
	title_label.text = TITLES[challenge]
	prompt_label.text = RULES[challenge]
	hint.text = Ledger.answer(choice).replace("\n", "   ") + "   ·   " + LENGTHS[challenge]
	_clear_buttons()
	_stakes()
	_tab("change_answer", "Change answer", _review_item.bind(""))
	_refresh()


func _stakes() -> void:
	for raised in [false, true]:
		var text := "High stakes" if raised else "Standard"
		text += "\nWin %d  ·  Risk %d" % [Model.stakes(raised, true), -Model.stakes(raised, false)]
		_tab("raise_stakes" if raised else selected_id, text, _start.bind(raised))
	_tab("pass_challenge", "Pass\nRourke +1", _commit.bind(Model.PASS_SCORE))


func _start(raised: bool) -> void:
	if game != null or not result.is_empty():
		return
	high = raised
	shot.hide()
	game = GAMES[challenge].new()
	game.size = VIEW
	game.scale = shot.scale
	game.mouse_filter = MOUSE_FILTER_STOP
	stage.add_child(game)
	var attempt := int(app.run_state.narrative_flags.get("grand_casino_showdown_attempt", 1))
	var rng := app.run_state.create_rng("rourke_side_games").fork("%d:%d:%s" % [attempt, challenge, high])
	game.configure_seed(rng.seed_value)
	if game is BlindSpots and method == "crew":
		game.set_parcel(item, _names([item]))
	if game.has_signal("sounded"):
		game.connect("sounded", _sound)
	game.start(high, reduced)
	game.changed.connect(_game_changed)
	game.finished.connect(_finish)
	_game_changed()


func _sound(index: int) -> void:
	app._play_environment_audio_cue(SOUNDS[index], -6.0, "blackjack_table")


func _game_changed() -> void:
	if game == null or not result.is_empty():
		return
	_clear_buttons()
	title_label.text = TITLES[challenge]
	prompt_label.text = game.prompt()
	hint.text = game.hint()
	var moves: Array = game.choices()
	for i in moves.size():
		_tab("move_%d" % i, str(moves[i]), game.play.bind(i))
	_refresh()


func _finish(won: bool) -> void:
	_commit(Model.stakes(high, won))


func _commit(points: int) -> void:
	if app.event_choice_resolution_pending or not result.is_empty():
		return
	if not app.events.activate_event_response_action("event_response:%s:%s" % [EVENT, selected_id], {}, points):
		return
	if points == 0:
		return
	elapsed = 0.0
	score = points
	result = "hit" if score > 0 else "miss"
	var recipient := "You" if score > 0 else "Rourke"
	hint.text = "%s   +%d opening chips" % [recipient, absi(score)]
	if game != null:
		prompt_label.text = game.prompt()
		if challenge in [2, 3]:
			prompt_label.text = game.hint()
		var detail: String = game.hint()
		if detail != prompt_label.text and not detail.is_empty() and detail.length() < 46:
			hint.text = detail + "     ·     " + hint.text
	else:
		prompt_label.text = "You pass. Rourke pockets a chip."
	_clear_buttons()
	var totals := "Opening bonuses     ·     You  +%d      /      Rourke  +%d" % [
		Model.player_bonus(app.run_state.narrative_flags) + maxi(score, 0),
		Model.rourke_bonus(app.run_state.narrative_flags) + maxi(-score, 0),
	]
	var button := _tab("result", totals, Callable())
	button.disabled = true
	(button as PanelUI.Tab).confirm = 1.0
	_sound(0 if score > 0 else 2)
	_refresh()


func playing_outcome() -> bool:
	return not result.is_empty() and elapsed < FINISH + (REVEAL if game != null else 0.0)


func _preferred() -> String:
	if actions.get_child_count() == 0:
		return ""
	return str(actions.get_child(0).get_meta("choice_id", ""))


func _refresh() -> void:
	_render()
	var focus := _preferred()
	for button in actions.get_children():
		if button.get_meta("choice_id") == last_button:
			focus = last_button
	app.popup_choices.focus_choice_id = focus
	app.popup_choices.choices_changed.emit()
	app.popup_choices.focus_first_event_choice()


func _render() -> void:
	var flags := app.run_state.narrative_flags
	var player := Model.player_bonus(flags) + maxi(0, score)
	var house := Model.rourke_bonus(flags) + maxi(0, -score)
	var section := "THE BACK ROOM     /     YOU +%d     ROURKE +%d" % [player, house]
	if game != null and result.is_empty():
		section += "     /     WIN +%d    MISS   ROURKE +%d" % [Model.stakes(high, true), -Model.stakes(high, false)]
	if game == null and result.is_empty() and actions.get_child_count() >= 3 and actions.get_child(1).get_meta("choice_id") == "raise_stakes":
		section += "     /     MISS PAYS ROURKE"
	panel.ticket.section = section
	var height := panel.ticket.measure(800, true)
	var width := (800.0 + PanelUI.GAP) / maxi(1, actions.get_child_count()) - PanelUI.GAP
	var action_height := 74.0
	for button: PanelUI.Tab in actions.get_children():
		button.custom_minimum_size.x = floorf(width)
		button.fit_height(width, 64)
		action_height = maxf(action_height, button.custom_minimum_size.y)
	var hint_font := hint.get_theme_font("font")
	var points := app.ui_style.accessible_font_size(17)
	while points > 13 and hint_font.get_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > 793:
		points -= 1
	hint.add_theme_font_size_override("font_size", points)
	size.y = maxf(FRAME.y, height + 222 + 30 + 27 + action_height + PanelUI.EDGE * 2)
	panel.size = size
	fit()
	shot.queue_redraw()


func _tab(id: String, text: String, callback: Callable) -> Button:
	var button := panel.add_tab(text)
	button.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(16))
	app.popup_choices.connect_choice(button, _choose.bind(id, callback), EVENT, id)
	return button


func _choose(id: String, callback: Callable) -> void:
	if not app.event_choice_resolution_pending and result.is_empty() and callback.is_valid():
		last_button = id
		callback.call()


func _clear_buttons() -> void:
	app.popup_choices.clear_event_choice_popup_button_press()
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()


func _clear_game() -> void:
	if game != null:
		stage.remove_child(game)
		game.queue_free()
		game = null
	shot.show()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or panel.leaving:
		return
	var paused := not app.input_policy.application_pause_owners.is_empty()
	if game != null:
		game.paused = paused
	if paused:
		return
	clock += delta
	if not result.is_empty():
		elapsed += delta
		if not reduced and elapsed <= 0.65:
			panel.ticket.animate(minf(elapsed / 0.58, 1.0), "result")
		if not app.event_choice_resolution_pending:
			# The room rolled the action back. Reopen from the authoritative run.
			_review_item("")
			return
		if game != null and elapsed >= REVEAL:
			game.hide()
			shot.show()
	if shot.visible:
		shot.queue_redraw()


func _draw_scene() -> void:
	var progress := 0.5 + 0.45 * cos(clock * 1.3)
	if reduced:
		progress = 0.0
	if not result.is_empty():
		progress = 1.0 if reduced else clampf((elapsed - (REVEAL if game != null else 0.0)) / FINISH, 0, 1)
	Art.draw(shot, phase, 0.0 if reduced else clock, progress, result, beat, item, method)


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
