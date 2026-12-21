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
const GOALS := [
	"Get past the cameras",
	"Find the hidden chip",
	"Bounce a chip into the gold pocket",
	"Make 21 in both hands",
	"Watch Rourke’s hands",
]
const RULES := [
	"Step on diamonds. Deliver to the person with your number.",
	"Watch the cups move, then pick the one with the chip.",
	"Aim at the top rail. You can miss once and still win.",
	"Put each card on the left or right. Don’t go over 21.",
	"Look for two taps or a thumb under a card. You can watch again.",
]
const TASKS := [
	["3 steps", "5 steps"], ["2 swaps", "4 swaps"], ["1 pocket", "2 pockets"],
	["3 cards", "5 cards"], ["1 deal", "2 deals"],
]
const PRIMARY := Color("#20604e")
const HARD := Color("#314e72")
const QUIET := Color("#3e414b")
const DANGER := Color("#793747")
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
var context := HBoxContainer.new()
var hint := Label.new()
var edit: PanelUI.Tab
var picking := false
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
	# Wrap the ticket around its content, including multi-line replies and
	# larger text. A previous, taller choice must not push the new one offscreen.
	panel.reset_size()
	size = panel.size
	fit()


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
	title_label.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(26))
	prompt_label.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(17))
	match phase:
		"call":
			title_label.text = "Rourke challenges you to blackjack"
			prompt_label.text = "First, play up to five mini-games for extra starting chips."
			hint.text = "Win and you get chips. Lose or skip a game and Rourke gets chips."
			selected_id = "enter_back_room"
			_tab(selected_id, "Follow Rourke", _commit.bind(0))
		"walk":
			challenge = 0
			var choice := app._event_choice(option, review)
			# Don't stop for an inventory decision if the guards would take nothing.
			if review.is_empty() and _preview("").confiscated_items.is_empty():
				choice = app._event_choice(option, "keep_everything")
			if choice.is_empty() and choices.size() > 1:
				_inventory(choices)
			else:
				_review(choices[0] if choice.is_empty() else choice, choices.size() > 1)
		"search":
			challenge = 1
			selected_id = "face_rourke"
			var search: Dictionary = run.narrative_flags.get("grand_casino_showdown_pat_down", {})
			if not search.confiscated_items.is_empty():
				item = str(search.confiscated_items[0])
			hint.text = _search_summary(search, true)
			if run.narrative_flags.get("grand_casino_showdown_trash_seen", false):
				hint.text += "   Spotted! +%d Heat." % int(config.walk.get("trash_seen_heat", 4))
			_offer()
		"ledger":
			var status := run.grand_casino_showdown_interrogation_status(config)
			beat = int(status.beat_index)
			challenge = beat + 2
			_dialogue(choices, status, review)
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


func _search_summary(search: Dictionary, past := false) -> String:
	var seized: Array = search.confiscated_items
	if seized.is_empty():
		return "The guards found nothing." if past else "The guards won’t take anything."
	if search.tier == "blatant":
		if search.watched_escalation:
			return "Rourke saw you cheat. If the guards find %s, your run ends." % _names(seized)
		return "If the guards find %s, your run ends." % _names(seized)
	var cost := "The guards %s %s." % ["took" if past else "will take", _names(seized)]
	if search.tier == "serious":
		cost += " Start with %d fewer chips. Bet %d more per hand." % [search.handicap, config.duel_terms.get("serious_forced_ante", 5)]
	return cost


func _inventory(choices: Array) -> void:
	picking = true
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
	# can still inspect every item and leave everything where it is.
	var tiers := ["clean", "minor", "serious", "blatant"]
	items.sort_custom(func(a, b):
		if (a in keep.confiscated_items) != (b in keep.confiscated_items):
			return a in keep.confiscated_items
		return tiers.find(previews[a].tier) < tiers.find(previews[b].tier))
	page = clampi(page, 0, items.size() - 1)
	item = str(items[page])
	title_label.text = "What will you do with %s?" % _names([item])
	if item in keep.confiscated_items:
		prompt_label.text = "Guards will take %s. You can remove one item." % _names(keep.confiscated_items)
	else:
		prompt_label.text = "The guards won’t take this item. You can keep it."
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
	method = str(choice.showdown_method)
	selected_id = str(choice.id)
	var search := _preview(item)
	hint.text = _search_summary(search)
	if search.tier == "blatant":
		picking = true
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
			hint.text = "%s will be gone for good. Win to avoid detection.\n" % _names([item]) + hint.text
	_offer()


func _dialogue(choices: Array, status: Dictionary, review: String) -> void:
	var replies := choices.duplicate()
	replies.sort_custom(func(a, b):
		if a.id == "take_the_edge" or b.id == "take_the_edge":
			return b.id == "take_the_edge" and a.id != b.id
		return a.strength > b.strength)
	var question := Ledger.question(app.run_state, status)
	var evidence := str(status.evidence_id)
	if review == "replies":
		picking = true
		title_label.text = "How will you answer Rourke?"
		prompt_label.text = question
		hint.text = "Estimated starting chips for each reply. Cheating makes Rourke more dangerous."
		for reply: Dictionary in replies:
			var terms := RunState.CasinoShowdown.preview_answer(app.run_state, reply, config)
			var stacks: Dictionary = terms.starting_stacks
			var caption := Ledger.reply(evidence, reply.id)
			caption += "\nYou %d    ·    Rourke %d" % [stacks.player, stacks.rourke]
			_tab(reply.id, caption, _show.bind(reply.id), DANGER if reply.id == "take_the_edge" else PRIMARY)
		return
	# Offer the strongest clean reply. Previewing another answer is free.
	selected_id = str(replies[0].id)
	for reply: Dictionary in replies:
		if reply.id == review:
			selected_id = review
	var response := Ledger.reply(evidence, selected_id)
	hint.text = "Rourke    %s\nYour reply    %s" % [question, response]
	if selected_id == "take_the_edge":
		hint.text = "Rourke    %s\nYou’ll cheat even if you skip this game." % question
	_link("change_answer", "Change reply", _show.bind("replies"))
	_offer()


func _offer() -> void:
	title_label.text = GOALS[challenge]
	prompt_label.text = RULES[challenge]
	for raised in [false, true]:
		var caption := "Play for %d chips" % Model.stakes(raised, true)
		caption += "\n%s   ·   %s" % ["Hard" if raised else "Normal", TASKS[challenge][int(raised)]]
		caption += "\nLose and Rourke gets %d" % -Model.stakes(raised, false)
		_tab("raise_stakes" if raised else "play_challenge", caption, _start.bind(raised), HARD if raised else PRIMARY)
	var next := "Go to blackjack" if challenge == GAMES.size() - 1 else "Go to game %d" % (challenge + 2)
	_tab("pass_challenge", "Skip this game\n%s\nRourke gets %d chip" % [next, -Model.PASS_SCORE], _commit.bind(Model.PASS_SCORE), QUIET)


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
	title_label.text = GOALS[challenge]
	prompt_label.text = game.prompt()
	hint.text = game.hint()
	var moves: Array = game.choices()
	for i in moves.size():
		var color := HARD
		if moves.size() == 1 or (challenge == 2 and i == 1):
			color = PRIMARY
		elif challenge in [1, 4] and i == 3:
			color = QUIET
		elif game.is_hazard(i):
			color = DANGER
		_tab("move_%d" % i, str(moves[i]), game.play.bind(i), color)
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
	_clear_buttons()
	if score > 0:
		title_label.text = "You won %d extra chips" % score
	elif game == null:
		title_label.text = "Rourke gets 1 extra chip"
	else:
		title_label.text = "Rourke gets %d extra chips" % -score
	if game != null:
		prompt_label.text = game.hint() if challenge == 3 else game.prompt()
	else:
		prompt_label.text = "You skipped %s." % TITLES[challenge]
	var next := str(TITLES[challenge + 1]) if challenge + 1 < GAMES.size() else "Blackjack against Rourke"
	var flags := app.run_state.narrative_flags
	hint.text = "Extra chips for blackjack     ·     You  %d       Rourke  %d\nNext up     ·     %s" % [
		Model.player_bonus(flags) + maxi(score, 0), Model.rourke_bonus(flags) + maxi(-score, 0), next,
	]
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
	var section := "THE BACK ROOM     /     BEFORE BLACKJACK"
	if phase != "call":
		section = "GAME %d OF %d     /     %s" % [challenge + 1, GAMES.size(), TITLES[challenge].to_upper()]
		if picking:
			section = "BEFORE THE SEARCH" if phase == "walk" else "CHOOSE YOUR REPLY"
		elif result.is_empty():
			var flags := app.run_state.narrative_flags
			section += "       /       BONUS CHIPS      YOU  %d      ROURKE  %d" % [Model.player_bonus(flags), Model.rourke_bonus(flags)]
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
	app.popup_choices.connect_choice(button, _choose.bind(id, callback), EVENT, id)
	return button


func _link(id: String, text: String, callback: Callable) -> void:
	edit = _tab(id, text, callback, QUIET)
	edit.reparent(context, false)
	edit.size_flags_horizontal = SIZE_SHRINK_END
	edit.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(16))


func _choose(id: String, callback: Callable) -> void:
	if not app.event_choice_resolution_pending and result.is_empty() and callback.is_valid():
		last_button = id
		callback.call()


func _clear_buttons() -> void:
	app.popup_choices.clear_event_choice_popup_button_press()
	picking = false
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
			_show("")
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
