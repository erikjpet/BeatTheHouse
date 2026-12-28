@abstract
extends Control
## One board, clock and input surface shared by the story and practice.
## Each host owns its own scoring, navigation and lifetime.
const SideGame := preload("res://scripts/ui/rourke/side_game.gd")
const PanelUI := preload("res://scripts/ui/event_decision_panel.gd")
const HOLD_PEEK_PATH := "res://scripts/ui/rourke/hold_peek.gd"
const HoldPeek := preload(HOLD_PEEK_PATH)
const Special := preload("res://scripts/ui/rourke/special.gd")
# The title reaches this catalog through both hosts. Only load a board's table code when dealt.
const TRICKS := {
	"peek": [HOLD_PEEK_PATH, "Blackjack   ·   Hold Peek", [4.8, 3.6, 3.0], "Retry Peek"],
	"count": ["res://scripts/ui/rourke/count_cards.gd", "Blackjack   ·   Card counting", [5.0, 4.0, 3.5], "Count shown"],
	"swap": ["res://scripts/ui/rourke/holdout.gd", "Video Poker   ·   Holdout", [4.0, 3.0, 2.0], "Swap marked"],
	"nudge": ["res://scripts/ui/rourke/coin_nudge.gd", "Slots   ·   Coin nudge", [4.6, 3.8, 3.4], "Slow coin"],
	"die": ["res://scripts/ui/rourke/loaded_die.gd", "Loaded die", [3.4, 3.1, 2.9], "Roll shown"],
	"ace": ["res://scripts/ui/rourke/marked_ace.gd", "Marked ace", [4.0, 3.0, 2.0], "Ace marked"],
	"sweep": ["res://scripts/ui/rourke/chip_sweep.gd", "Chip sweep", [4.4, 3.7, 3.1], "Path shown"],
	"tabs": ["res://scripts/ui/rourke/pull_rows.gd", "Pull Tabs", [2.8, 2.1, 1.6], "Best row lit"],
	"edge": ["res://scripts/ui/rourke/edge_sort.gd", "Baccarat   ·   Edge Echo", [4.2, 3.7, 3.2], "Marks stay lit"],
	"post": ["res://scripts/ui/rourke/past_post.gd", "Roulette   ·   Late Money", [2.9, 2.0, 1.35], "Number lit"],
	"golden_grab": ["res://scripts/ui/rourke/golden_grab.gd", "Claw Machine   ·   Golden Grab", [5.7, 4.7, 4.0], "Wider grip"],
	"bell_skip": ["res://scripts/ui/rourke/bell_skip.gd", "Slots   ·   Bell Skip", [5.1, 4.7, 4.8], "Longer nudge"],
	"silver_lining": ["res://scripts/ui/rourke/silver_lining.gd", "Scratch Tickets   ·   Silver Lining", [4.3, 3.8, 3.3], "Thin foil"],
	"stone_face": ["res://scripts/ui/rourke/stone_face.gd", "Back-Room Hold’em   ·   Stone Face", [4.3, 4.7, 4.9], "Tell shown"],
	"plus_one": ["res://scripts/ui/rourke/plus_one.gd", "Blackjack   ·   Plus One", [4.9, 4.8, 4.7], "Low cards lit"],
	"shoe_runner": ["res://scripts/ui/rourke/shoe_runner.gd", "Baccarat   ·   Shoe Runner", [5.3, 5.1, 4.9], "Marks stay lit"],
	"slip_it_in": ["res://scripts/ui/rourke/slip_it_in.gd", "Video Poker   ·   Slip It In", [3.7, 3.1, 2.8], "Swap marked"],
	"top_heavy": ["res://scripts/ui/rourke/top_heavy.gd", "Quarter Falls   ·   Top Heavy", [4.6, 4.5, 4.5], "Softer tilt"],
	"bank_shot": ["res://scripts/ui/rourke/bank_shot.gd", "Craps   ·   Bank Shot", [4.1, 3.5, 3.0], "Wider ring"],
	"gold_rush": ["res://scripts/ui/rourke/gold_rush.gd", "Quarter Falls   ·   Gold Rush", [4.6, 4.0, 3.7], "Wider cup"],
	"cup_switch": ["res://scripts/ui/rourke/cup_switch.gd", "Craps   ·   Cup Switch", [3.7, 2.8, 2.1], "Star stays lit"],
	"rotor_read": ["res://scripts/ui/rourke/rotor_read.gd", "Roulette   ·   Rotor Read", [4.6, 4.1, 3.9], "Shorter trace"],
	"pop_tabs": ["res://scripts/ui/rourke/pop_tabs.gd", "Pull Tabs   ·   Pop the Tabs", [4.2, 3.7, 3.2], "Row marked"],
	"steady_five": ["res://scripts/ui/rourke/steady_five.gd", "Bar Dice   ·   Steady Five", [4.1, 3.7, 3.4], "Slower roll"],
}
const PRIMARY := Color("#20604e")
const WAIT := Color("#314e72")
const QUIET := Color("#3e414b")
const DANGER := Color("#793747")
const FRAME := Vector2(840, 528)
const VIEW := Vector2(720, 200)
const RushAudio := preload("res://scripts/ui/rourke/rush_audio.gd")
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
var _board_scripts: Dictionary[String, Script] = {}
var rush_audio := RushAudio.new()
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
	add_child(rush_audio)
	visibility_changed.connect(_sync_audio)
	tree_exiting.connect(_release_audio)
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
	if not _board_scripts.has(trick):
		_board_scripts[trick] = load(TRICKS[trick][0])
	game = _board_scripts[trick].new()
	stage.custom_minimum_size.y = 267
	game.size = Vector2(720, 240)
	game.scale = stage.custom_minimum_size / game.size
	game.mouse_filter = MOUSE_FILTER_STOP
	game.focus_mode = FOCUS_ALL
	game.paused = app.event_choice_resolution_pending
	stage.add_child(game)
	game.difficulty = level
	game.assist = tool
	game.configure_seed(board_seed)
	game.sounded.connect(rush_audio.cue)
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
	_sync_audio()


func _sync_audio() -> void:
	if game == null or not is_visible_in_tree():
		_release_audio()
	elif result.is_empty():
		app.game_audio.claim_rush_music(rush_audio)
		rush_audio.deal(game.difficulty, reduced, app.user_settings != null and app.user_settings.audio_calm)
		rush_audio.pause_all(game.paused)


func _release_audio() -> void:
	rush_audio.silence()
	app.game_audio.release_rush_music(rush_audio)


func _sound_result(won: bool) -> void:
	rush_audio.resolve(RushAudio.CLEAR if won else RushAudio.BUSTED)


func _game_changed() -> void:
	if game == null or retrying or not result.is_empty():
		return
	title_label.text = game.prompt()
	prompt_label.text = TRICKS[trick][1]
	hint.text = game.guide()
	game.accessibility_name = title_label.text + " " + hint.text
	_refresh()
	if game.is_visible_in_tree() and not game.has_focus():
		game.grab_focus()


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
		if paused and not game.paused and game is Special:
			game.cancel_contact()
		game.paused = paused or retrying or game.expired or (app.event_choice_resolution_pending and result.is_empty())
		rush_audio.pause_all(paused or (app.event_choice_resolution_pending and result.is_empty()))
		if game.duration > 0:
			var before := header.meter * game.duration
			header.meter = game.remaining / game.duration
			if before > 1.0 and game.remaining <= 1.0 and result.is_empty() and not retrying:
				rush_audio.cue(RushAudio.CLICK)
		if paused and game is HoldPeek:
			game.cancel_peek()
