extends "res://scripts/ui/rourke/trick_stage.gd"
## Standalone console cartridge. Never opens an event or creates a RunState.
signal leave

var streak := 0
var best := 0
var _rng := RngStream.new()
var _bag := []
var _levels := []
var _rule := Label.new()
var _exit := PanelUI.Tab.new("Console", 1)


func _init(host: FoundationMain) -> void:
	super(host)
	name = "EndlessRush"
	header.endless = true
	_exit.pressed.connect(leave.emit)
	_exit.custom_minimum_size = Vector2(156, 45)
	_exit.position = Vector2(684, -54)
	add_child(_exit)
	_rule.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rule.size = Vector2(650, 45)
	_rule.position = Vector2(6, -54)
	_rule.add_theme_font_override("font", PanelUI.Tab.DISPLAY)
	_rule.add_theme_font_size_override("font_size", app.ui_style.accessible_font_size(22))
	_rule.add_theme_color_override("font_color", PanelUI.Tab.CREAM)
	add_child(_rule)


func begin(seed_value: int, previous_best: int) -> void:
	best = previous_best
	_rng.configure(seed_value)
	reduced = app._reduce_motion_enabled()
	get_parent().resized.connect(fit)
	restart()


func fit() -> void:
	if not is_inside_tree():
		return
	var space := get_parent_control().size
	var total := size + Vector2(0, 54)
	var factor := minf(1.26, minf(space.x / total.x, space.y / total.y))
	scale = Vector2.ONE * maxf(0.1, factor)
	position = ((space - total * scale) / 2 + Vector2(0, 54) * scale).round()


func restart() -> void:
	_exit.show()
	_rule.text = "One miss ends the streak"
	streak = 0
	_bag.clear()
	_levels.clear()
	_next()


func _next() -> void:
	_clear_game()
	result = ""
	score = 0
	elapsed = 0.0
	if _bag.is_empty():
		_bag = _rng.shuffled(TRICKS.keys())
		if _bag.back() == trick:
			_bag.push_front(_bag.pop_back())
		# Ease in, then mix a few breathers into the faster circuits.
		# Keep the opening handful approachable as the pack grows.
		# Both piles pop from the back, so build the speed curve in reverse.
		for i in range(_bag.size() - 1, -1, -1):
			var win_count := streak + i
			if win_count < 3:
				_levels.append(win_count / 2)
			elif win_count < 9:
				_levels.append(_rng.pick([0, 1, 1, 2]))
			elif win_count < 24:
				_levels.append(_rng.pick([0, 1, 1, 2, 2]))
			else:
				_levels.append(_rng.pick([1, 2, 2, 2]))
	_play_board(_bag.pop_back(), _levels.pop_back(), "", _rng.randi_range(1, 2147483646))


func _bind_tab(button: Button, id: String, callback: Callable) -> void:
	button.set_meta("choice_id", id)
	button.pressed.connect(callback)


func _refresh() -> void:
	_render()
	if actions.get_child_count() > 0:
		actions.get_child(0).grab_focus()


func _update_header() -> void:
	header.show_command(title_label.text, app.ui_style.accessible_font_size(41), streak,
		streak, best, score, reduced, game.difficulty, "")


func _finish(won: bool) -> void:
	if not result.is_empty():
		return
	result = "hit" if won else "miss"
	score = 1 if won else -1
	game.mouse_filter = MOUSE_FILTER_IGNORE
	_clear_buttons()
	flash.play(score, reduced)
	_sound_result(won)
	if won:
		streak += 1
		best = maxi(best, streak)
		title_label.text = "Clear!"
	else:
		title_label.text = "Time’s up!" if game.expired else "Game over!"
	hint.text = TRICKS[trick][1]
	_refresh()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or game == null:
		return
	var paused := not app.input_policy.application_pause_owners.is_empty()
	_pause_and_meter(paused)
	if paused or result.is_empty() or actions.get_child_count() > 0:
		return
	elapsed += delta
	if elapsed < 0.72:
		return
	if result == "hit":
		_next()
	else:
		# Don't let the last button release immediately launch another run.
		_release_audio()
		_exit.hide()
		_rule.text = "1 trick cleared" if streak == 1 else "%d tricks cleared" % streak
		_tab("restart", "Play again", restart)
		_tab("leave", "Back to console", leave.emit, QUIET)
		_refresh()
