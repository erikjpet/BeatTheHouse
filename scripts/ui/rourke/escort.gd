extends Control
## One continuous shot window for the summons, walk, search and ledger.
## Only the normal event transaction can commit a choice or a timing reward.

const Art := preload("res://scripts/ui/rourke/escort_art.gd")
const Ledger := preload("res://scripts/ui/rourke/ledger_copy.gd")
const Model := preload("res://scripts/core/casino/grand_casino_showdown_model.gd")
const EVENT := RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
const FRAME := Vector2(840, 502)
const SHOT := Rect2(20, 57, 800, 222)
const TARGET := 0.145
const REACTION := 0.86
const INK := Color("#080817")

var app: FoundationMain
var title_label: Label
var prompt_label: Label
var actions := Control.new()
var shot := Control.new()
var winnings := Control.new()
var hint: Label
var cue: Label
var reward: Label
var bank: Label
var more: Button
var phase := ""
var beat := 0
var item := ""
var method := ""
var clock := 0.0
var elapsed := 0.0
var duration := 2.1
var timed := false
var reduced := false
var outcome := ""
var bonus := 0
var page := 0
var page_count := 1
var config: Dictionary
var fatal := false
var pressed_id := ""
var pressed_on_cue := false


func _init(host: FoundationMain) -> void:
	app = host
	name = "RourkeEscort"
	size = FRAME
	clip_contents = true
	shot.position = SHOT.position
	shot.size = SHOT.size
	shot.clip_contents = true
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shot.draw.connect(_draw_scene)
	add_child(shot)
	title_label = _line(Rect2(24, 7, 314, 43), 24, VisualStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	bank = _line(Rect2(521, 7, 294, 43), 17, VisualStyle.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT)
	prompt_label = _line(Rect2(20, 282, 800, 36), 19, VisualStyle.WHITE)
	hint = _line(Rect2(20, 317, 800, 30), 16, VisualStyle.SOFT)
	cue = _line(Rect2(30, 354, 106, 42), 19, VisualStyle.CYAN)
	reward = _line(Rect2(520, 354, 290, 42), 16, VisualStyle.SOFT)
	actions.position = Vector2(20, 411)
	actions.size = Vector2(800, 70)
	add_child(actions)
	more = app._button("", _next_page)
	_style_button(more)
	more.position = Vector2(632, 307)
	more.size = Vector2(188, 48)
	add_child(more)
	winnings.size = FRAME
	winnings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	winnings.draw.connect(_draw_winnings)
	add_child(winnings)


func _line(box: Rect2, points: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := app._label("", points)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.position = box.position
	label.size = box.size
	app._set_control_font_color(label, color)
	add_child(label)
	return label


func fit() -> void:
	var space := app.event_choice_popup_overlay.size
	var factor := minf(1.3, minf((space.x - 24.0) / FRAME.x, (space.y - 24.0) / FRAME.y))
	scale = Vector2.ONE * maxf(0.1, factor)
	position = ((space - FRAME * scale) * 0.5).round()


func present(option: Dictionary, review: String) -> bool:
	var run := app.run_state
	var choices: Array = option.get("choices", [])
	if choices.is_empty():
		return false
	var step := str(run.narrative_flags.get("grand_casino_showdown_step", ""))
	if phase != "walk":
		page = 0
	phase = {
		RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK: "walk",
		RunState.GRAND_CASINO_SHOWDOWN_STEP_PAT_DOWN: "search",
		RunState.GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION: "ledger",
	}.get(step, "call") if not app.input_policy.rourke_call_pending() else "call"
	config = app.library.event(EVENT).get("payload", {})
	beat = 0
	elapsed = 0.0
	outcome = ""
	item = ""
	method = ""
	pressed_id = ""
	reduced = app._reduce_motion_enabled()
	bonus = Model.timing_bonus(run.narrative_flags)
	fatal = false
	timed = phase != "call"
	duration = 2.1
	more.hide()
	_clear_buttons()
	hint.size.x = 800
	app._set_control_font_color(hint, VisualStyle.SOFT)
	var focus := ""
	match phase:
		"call":
			title_label.text = "The House Calls"
			prompt_label.text = "“Walk with me. We’ll settle this at my table.”"
			hint.text = "On the way in, press when you see NOW for %d chips per hit." % Model.TIMING_CHIPS
			_add(choices[0], "Follow Rourke")
		"walk":
			title_label.text = "The Walk"
			var selected := app._event_choice(option, review)
			if selected.is_empty() and choices.size() > 1:
				timed = false
				_inventory(choices)
			else:
				if selected.is_empty():
					selected = choices[0]
				focus = str(selected.id)
				_review(selected, choices.size() > 1)
				if fatal and choices.size() > 1:
					focus = "change_walk_choice"
		"search":
			title_label.text = "The Search"
			var result: Dictionary = run.narrative_flags.get("grand_casino_showdown_pat_down", {})
			var seized: Array = result.get("confiscated_items", [])
			if seized.is_empty():
				prompt_label.text = "The tray is clear. Stay still as the scanner passes."
			else:
				item = str(seized[0])
				prompt_label.text = "Guards seized " + _names(seized) + "."
			hint.text = _cost(result)
			if run.narrative_flags.get("grand_casino_showdown_trash_seen", false):
				hint.text += "   ·   Spotted  +%d Heat" % int(config.walk.get("trash_seen_heat", 4))
			duration = 1.95
			_add(choices[0], "Hold still")
		"ledger":
			var status := run.grand_casino_showdown_interrogation_status(config)
			beat = int(status.beat_index)
			title_label.text = "Rourke’s Ledger   %d / %d" % [beat + 1, status.beat_count]
			prompt_label.text = Ledger.question(run, status)
			hint.text = "Your average leverage adds chips. Cheating helps Rourke."
			duration = 2.2 - 0.22 * beat
			for choice: Dictionary in choices:
				_add(choice, Ledger.answer(choice))
	_fit_line(prompt_label)
	_fit_line(hint)
	_arrange()
	_refresh_cue()
	app.popup_choices.begin(title_label.text, prompt_label.text, {
		"visible": true, "blocking": true, "popup_type": "interactable_event",
		"interaction_kind": "event", "dismissible": false, "rourke_call": phase == "call",
		"event_id": EVENT, "trigger_context": {}, "summary": prompt_label.text, "choices": choices,
	}, focus)
	app.popup_choices.present_event_choice_popup()
	return true


func _fit_line(label: Label) -> void:
	app._set_control_font_size(label, 19 if label == prompt_label else 16)
	var font := label.get_theme_font("font")
	var points := label.get_theme_font_size("font_size")
	var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	if width > label.size.x:
		label.add_theme_font_size_override("font_size", floori(points * label.size.x / width))


func _names(ids: Array) -> String:
	var names := PackedStringArray()
	for id in ids.slice(0, 2):
		names.append(str(app.library.item(str(id)).get("display_name", app._label_from_id(str(id)))))
	var text := " and ".join(names)
	return text if ids.size() <= 2 else "%s and %d more" % [names[0], ids.size() - 1]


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
	var search := _preview("")
	var seized: Array = search.confiscated_items
	prompt_label.text = "Move one item before the guards search you, or keep walking."
	if not seized.is_empty():
		hint.text = "At risk   ·   " + _names(seized)
		app._set_control_font_color(hint, VisualStyle.AMBER)
	else:
		hint.text = "Nothing in your pockets will set off the scanner."
	var keep: Dictionary
	var options: Array = []
	var safe: Array = []
	for choice: Dictionary in choices:
		if choice.showdown_method == "keep":
			keep = choice
		elif choice.item_id in seized:
			options.append(choice)
		else:
			safe.append(choice)
	options.append_array(safe)
	page_count = maxi(1, ceili(options.size() / 3.0))
	page = clampi(page, 0, page_count - 1)
	if page_count > 1:
		more.show()
		more.text = "More items   %d / %d" % [page + 1, page_count]
		hint.size.x = 598
	for choice: Dictionary in options.slice(page * 3, page * 3 + 3):
		_add(choice, str(choice.label), true)
	_add(keep, "Keep everything", true)


func _next_page() -> void:
	page = (page + 1) % page_count
	app._show_interactable_event_popup(EVENT)


func _review(choice: Dictionary, can_change: bool) -> void:
	item = str(choice.item_id)
	method = str(choice.showdown_method)
	var search := _preview(item)
	fatal = search.tier == "blatant"
	timed = not fatal
	hint.text = _cost(search)
	var action := "Walk past"
	match method:
		"crew":
			prompt_label.text = "Pass %s to the Crew. Win to get it back." % _names([item])
			action = "Pass it"
		"trash":
			prompt_label.text = "Ditch %s for good. Drop it unseen to avoid Heat." % _names([item])
			action = "Drop it"
		_:
			prompt_label.text = "Slip past as the guard looks away."
	if not search.confiscated_items.is_empty() and not fatal:
		hint.text = "Guards will seize %s." % _names(search.confiscated_items)
		if search.tier == "serious":
			hint.text += "   −%d chips   ·   +%d per bet" % [search.handicap, config.duel_terms.get("serious_forced_ante", 5)]
	if fatal:
		app._set_control_font_color(hint, VisualStyle.PINK_2)
		action = "Accept defeat"
	_add(choice, action)
	if can_change:
		_add({"id": "change_walk_choice"}, "Choose again", true)


func _clear_buttons() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()


func _add(choice: Dictionary, caption: String, preview := false) -> void:
	var id := str(choice.id)
	var callback := _activate.bind(id)
	if preview:
		callback = app._show_interactable_event_popup.bind(EVENT, "" if id == "change_walk_choice" else id)
	var button := app.popup_choices.choice_button(caption, callback, EVENT, id)
	_style_button(button)
	button.disabled = not choice.get("enabled", true)
	if not preview:
		button.button_down.connect(_sample.bind(id))
	elif not str(choice.get("item_id", "")).is_empty():
		var path := "res://assets/art/items/%s.png" % choice.item_id
		if ResourceLoader.exists(path):
			button.icon = load(path)
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 32)
			button.add_theme_constant_override("h_separation", 10)
	actions.add_child(button)


func _style_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(0, 48)
	app._set_control_font_size(button, 16)
	for state in ["normal", "hover", "focus", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#0d3142") if state in ["pressed", "hover"] else Color("#101629")
		box.draw_center = state != "focus"
		box.border_color = VisualStyle.YELLOW if state in ["focus", "pressed"] else VisualStyle.CYAN
		if state == "disabled":
			box.border_color = VisualStyle.CYAN_2
		box.set_border_width_all(2 if state != "normal" else 1)
		box.content_margin_left = 10
		box.content_margin_right = 10
		button.add_theme_stylebox_override(state, box)


func _arrange() -> void:
	var count := actions.get_child_count()
	var grid := not timed and phase == "walk" and not fatal
	var columns := mini(count, 2 if grid else 3)
	var width := 460 if count == 1 else floori(812.0 / columns) - 12
	var rows := ceili(float(count) / columns)
	var height := 56 if rows == 2 else 70
	actions.size.y = rows * (height + 10) - 10
	actions.position.y = 481 - actions.size.y if timed or rows == 2 else 379
	for i in count:
		var button := actions.get_child(i) as Button
		var row := floori(float(i) / columns)
		var last := mini(count - row * columns, columns)
		var offset := (812 - last * (width + 12)) * 0.5
		button.position = Vector2(offset + (i % columns) * (width + 12), row * (height + 10))
		button.size = Vector2(width, height)


# Sample the cue the player actually saw on press. Release outside cancels
# normally. Keyboard, controller and pointer all use the same Button signals.
func _sample(id: String) -> void:
	pressed_id = id
	pressed_on_cue = _on_cue()


func _activate(id: String) -> void:
	if app.event_choice_resolution_pending or not outcome.is_empty():
		return
	var hit := timed and (pressed_on_cue if pressed_id == id else _on_cue())
	if not app.events.activate_event_response_action("event_response:%s:%s" % [EVENT, id], {}, hit):
		return
	if not timed:
		return
	outcome = "hit" if hit else "miss"
	elapsed = 0.0
	for button in actions.get_children():
		button.disabled = true
		if button.get_meta("choice_id") == id:
			button.add_theme_color_override("font_disabled_color", VisualStyle.WHITE)
			button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("hover"))
	app._play_environment_audio_cue("blackjack_chip" if hit else "blackjack_stand", -6.0, "blackjack_table")
	_refresh_cue()


func playing_outcome() -> bool:
	return not outcome.is_empty() and elapsed < REACTION


func _marker() -> float:
	var progress := pingpong(elapsed / duration, 1.0)
	return 1.0 - progress if phase == "search" or beat == 1 else progress


func _on_cue() -> bool:
	return absf(_marker() - 0.5) <= (0.23 if reduced else TARGET)


func _refresh_cue() -> void:
	cue.visible = timed
	reward.visible = timed
	var earned := Model.TIMING_CHIPS if outcome == "hit" else 0
	bank.text = "+%d opening chips" % (bonus + earned)
	if phase == "call":
		bank.text = "Earn up to %d chips" % (Model.TIMING_CHIPS * Model.TIMING_STEPS.size())
	winnings.queue_redraw()
	if timed:
		var active := _on_cue() if outcome.is_empty() else earned > 0
		app._set_control_font_color(cue, VisualStyle.TEAL if active else VisualStyle.AMBER)
		if not outcome.is_empty():
			cue.text = "HIT" if active else "MISS"
			reward.text = "+%d opening chips" % earned if active else "No bonus this time"
		else:
			cue.text = "NOW" if active else "WAIT"
			reward.text = "Time it for NOW   ·   +%d chips" % Model.TIMING_CHIPS
	shot.queue_redraw()
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not app.input_policy.application_pause_owners.is_empty():
		return
	var was_ready := _on_cue()
	clock += delta
	elapsed += delta
	if not outcome.is_empty() and not app.event_choice_resolution_pending:
		# Rebuild from the authoritative run if the action rolled back.
		app._show_interactable_event_popup(EVENT)
		return
	if outcome == "hit" and not reduced:
		winnings.queue_redraw()
	if timed and outcome.is_empty() and was_ready != _on_cue():
		_refresh_cue()
	shot.queue_redraw()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, FRAME), INK)
	var gold := VisualStyle.AMBER
	draw_rect(Rect2(Vector2.ONE, FRAME - Vector2(2, 2)), gold, false, 1)
	var step: int = {"call": 0, "walk": 1, "search": 2, "ledger": 3 + beat}.get(phase, 0)
	for i in 6:
		var p := Vector2(355 + i * 26, 29)
		var tint := gold if i == step else VisualStyle.TEAL if i < step else Color("#464467")
		draw_colored_polygon(PackedVector2Array([p + Vector2.UP * 6, p + Vector2.RIGHT * 6, p + Vector2.DOWN * 6, p + Vector2.LEFT * 6]), tint)
		if i == step:
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), INK)
	if timed:
		_draw_meter()


func _draw_scene() -> void:
	var progress := _marker() if timed else 0.0
	if reduced:
		progress = 0.5 if timed and _on_cue() else 0.0
	if not outcome.is_empty():
		progress = 1.0 if reduced else minf(1.0, elapsed / REACTION)
	shot.draw_set_transform(Vector2.ZERO, 0.0, SHOT.size / Vector2(720, 200))
	Art.draw(shot, phase, 0.0 if reduced else clock, progress, outcome, beat, item, method)
	shot.draw_set_transform(Vector2.ZERO, 0.0)
	for x in [1.0, SHOT.size.x - 1]:
		for y in [1.0, SHOT.size.y - 1]:
			var corner := Vector2(x, y)
			shot.draw_line(corner, corner + Vector2(18 if x < 400 else -18, 0), VisualStyle.AMBER, 3)
			shot.draw_line(corner, corner + Vector2(0, 12 if y < 200 else -12), VisualStyle.AMBER, 3)


func _draw_winnings() -> void:
	if reduced or outcome != "hit":
		return
	# The four chips leave the cue and land beside the running total.
	for i in Model.TIMING_CHIPS:
		var progress := clampf((elapsed - i * 0.065) / 0.62, 0.0, 1.0)
		if progress <= 0.0 or progress >= 1.0:
			continue
		var p := Vector2(485, 375).lerp(Vector2(597, 30), smoothstep(0, 1, progress))
		p += Vector2(188, -45) * sin(progress * PI)
		winnings.draw_circle(p, 12, INK)
		winnings.draw_circle(p, 10, VisualStyle.AMBER)
		winnings.draw_circle(p, 7, Color("#813d23"))
		winnings.draw_circle(p, 5, VisualStyle.YELLOW)
		for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			winnings.draw_rect(Rect2(p + direction * 8 - Vector2(2, 2), Vector2(4, 4)), VisualStyle.WHITE)


func _draw_meter() -> void:
	var track := Rect2(143, 369, 360, 12)
	var center := track.get_center()
	var ready := _on_cue() if outcome.is_empty() else outcome == "hit"
	var tint := VisualStyle.TEAL if ready else VisualStyle.AMBER
	draw_rect(Rect2(20, 351, 800, 48), Color("#14162b"))
	draw_rect(track, Color("#353959"))
	if reduced or not outcome.is_empty():
		draw_rect(track, Color(tint, 0.8 if ready else 0.32))
		return
	var target := track.size.x * TARGET
	draw_rect(Rect2(center.x - target, 364, target * 2, 22), Color(VisualStyle.TEAL, 0.50 if ready else 0.2))
	for side in [-1, 1]:
		draw_rect(Rect2(center.x + target * side - 2, 362, 4, 26), VisualStyle.TEAL)
	var marker := track.position.x + track.size.x * _marker()
	draw_rect(Rect2(marker - 5, 358, 10, 34), INK)
	draw_rect(Rect2(marker - 3, 359, 6, 32), VisualStyle.WHITE if ready else tint)
