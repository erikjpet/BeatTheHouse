@abstract
extends Control
## One board, clock and input surface shared by the story and practice.
## Each host owns its own scoring, navigation and lifetime.
const SideGame := preload("res://scripts/ui/rourke/side_game.gd")
const PanelUI := preload("res://scripts/ui/event_decision_panel.gd")
const HoldPeek := preload("res://scripts/ui/rourke/hold_peek.gd")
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
const PRIMARY := Color("#20604e")
const WAIT := Color("#314e72")
const QUIET := Color("#3e414b")
const DANGER := Color("#793747")
const FRAME := Vector2(840, 528)
const VIEW := Vector2(720, 200)
const SOUNDS := ["blackjack_chip", "blackjack_deal", "blackjack_stand"]
const FINISH := 0.95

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
var game: SideGame
var trick := ""
var reduced := false
var elapsed := 0.0
var result := ""
var score := 0
var retrying := false


@abstract func fit() -> void
@abstract func _refresh() -> void
@abstract func _finish(won: bool) -> void
@abstract func _update_header() -> void
@abstract func _bind_tab(button: Button, id: String, callback: Callable) -> void


func _init(host: FoundationMain) -> void:
	app = host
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


func _fit_inside(space: Vector2) -> void:
	var factor := minf(1.26, minf((space.x - 22.0) / size.x, (space.y - 22.0) / size.y))
	scale = Vector2.ONE * maxf(0.1, factor)
	position = ((space - size * scale) * 0.5).round()


func _play_board(key: String, level: int, tool: String, board_seed: int) -> void:
	if game != null or not result.is_empty():
		return
	_clear_buttons()
	shot.hide()
	trick = key
	header.show()
	panel.ticket.hide()
	game = TRICKS[trick][0].new()
	stage.custom_minimum_size.y = 267
	game.size = Vector2(720, 240)
	game.scale = stage.custom_minimum_size / game.size
	game.mouse_filter = MOUSE_FILTER_STOP
	game.paused = app.event_choice_resolution_pending
	stage.add_child(game)
	game.difficulty = level
	game.assist = tool
	game.configure_seed(board_seed)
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


func _render() -> void:
	if game != null:
		_update_header()
	context.visible = game == null or actions.get_child_count() == 0
	actions.visible = actions.get_child_count() > 0
	var width := (800.0 + PanelUI.GAP) / maxi(1, actions.get_child_count()) - PanelUI.GAP
	var action_height := 78.0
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
	_bind_tab(button, id, callback)
	return button


func _clear_buttons() -> void:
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


func _pause_and_meter(paused: bool) -> void:
	if game != null:
		game.paused = paused or retrying or game.expired or (app.event_choice_resolution_pending and result.is_empty())
		if game.duration > 0:
			var before := header.meter * game.duration
			header.meter = game.remaining / game.duration
			if before > 1.0 and game.remaining <= 1.0 and result.is_empty() and not retrying:
				_sound(0)
		if paused and game is HoldPeek:
			game.cancel_peek()
