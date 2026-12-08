extends Control

signal claim_requested(kind: String, id: String)
signal report_requested
signal retry_requested

const INK := Color("#102421")
const FELT := Color("#163b34")
const BRASS := Color("#e6ba70")
const PAPER := Color("#fff0cf")
const MINT := Color("#b3d5c6")
const WINE := Color("#a6444c")

var run_id := 0
var receipt_open := false
var reduced := false
var route := ""
var prize := ""
var selected: Dictionary = {}
var buttons: Array[Button] = []
var layout := VBoxContainer.new()
var header := HBoxContainer.new()
var engraving := Control.new()
var heading := Label.new()
var prize_label := Label.new()
var detail := Label.new()
var prompt := Label.new()
var scroller := ScrollContainer.new()
var options := GridContainer.new()
var slip := Label.new()
var action := Button.new()
var motion: Tween
var reveal := 1.0
var stamp := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	layout.add_child(header)
	header.add_theme_constant_override("separation", 15)
	header.add_child(engraving)
	engraving.draw.connect(_draw_engraving)
	var caption := VBoxContainer.new()
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(caption)
	_label(caption, heading, 22, PAPER)
	_label(caption, prize_label, 18, BRASS)
	_label(caption, detail, 13, MINT)
	_label(layout, prompt, 16, PAPER)
	layout.add_child(scroller)
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.follow_focus = true
	scroller.add_child(options)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("h_separation", 8)
	options.add_theme_constant_override("v_separation", 6)
	_label(layout, slip, 14, PAPER)
	layout.add_child(action)
	action.custom_minimum_size.y = 35
	action.add_theme_stylebox_override("normal", _box(Color("#344f40"), BRASS))
	action.pressed.connect(_activate)
	resized.connect(_arrange)
	_arrange()


func _label(parent: Control, label: Label, point_size: int, ink: Color) -> void:
	parent.add_child(label)
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", ink)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	return box


func _arrange() -> void:
	var side := maxf(12.0, (size.x - 860.0) * 0.5)
	layout.offset_left = side
	layout.offset_right = -side
	layout.offset_top = 10 if size.y < 420 else 20
	layout.offset_bottom = -layout.offset_top
	options.columns = 2 if size.x >= 610 else 1
	engraving.custom_minimum_size = Vector2(94, 64) if size.x < 500 or size.y < 420 else Vector2(168, 98)
	engraving.queue_redraw()
	queue_redraw()


func present(owner_id: int, ending: String, reward: Dictionary, offered: Array, carried: Array, reduce_motion: bool, ready_to_claim: bool) -> void:
	var fresh := run_id != owner_id
	run_id = owner_id
	route = ending
	reduced = reduce_motion
	match route:
		RunState.CREW_HEIST_ROUTE: heading.text = "The crew made it out"
		RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID: heading.text = "Linda signed your card"
		RunState.GRAND_CASINO_SHOWDOWN_ROUTE: heading.text = "You walked out of Rourke’s room"
		_: heading.text = "You beat the House"
	prize = str(reward.get("title", "")).trim_prefix("CHIPS KEPT · ").trim_prefix("CARD MINTED · ")
	if reward.get("kind") == "players_card_minted":
		prize = "Gold Players Card"
	prize_label.text = "Ending prize   •   " + prize if not prize.is_empty() else "Victory"
	detail.text = str(reward.get("detail", ""))
	if fresh:
		receipt_open = false
		selected = {}
		_animate(false)
	if receipt_open:
		return
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	buttons.clear()
	prompt.text = "Choose one keepsake to take home"
	for row: Dictionary in offered:
		_add_option("offer", str(row.marker_id), str(row.display_name), "%s · %s" % [row.collection_name, row.tier_label], str(row.get("icon_path", "")), str(row.get("contents", "")))
	for row: Dictionary in carried:
		_add_option("hand", str(row.id), str(row.display_name), "From your hand", str(row.icon_path), str(row.detail))
	scroller.show()
	var available := ready_to_claim and not buttons.is_empty()
	action.text = "Bring this home" if available else "Retry settlement"
	action.disabled = available and selected.is_empty()
	slip.text = _slip_text() if available else "Your rewards are waiting for the completed run to save."
	if fresh and visible:
		var first := buttons.front() as Button if available else action
		first.grab_focus.call_deferred()


func _add_option(kind: String, id: String, title: String, source: String, icon_path: String, description: String) -> void:
	var button := Button.new()
	button.toggle_mode = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = title + "\n" + source
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = title + "\n" + source + "\n" + description
	button.add_theme_font_size_override("font_size", 14)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 50
	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		button.icon = load(icon_path)
		button.add_theme_constant_override("icon_max_width", 42)
	button.add_theme_stylebox_override("normal", _box(INK, Color("#497365")))
	button.add_theme_stylebox_override("pressed", _box(Color("#375543"), BRASS))
	button.add_theme_stylebox_override("hover", _box(Color("#234d42"), MINT))
	button.set_pressed_no_signal(selected.get("kind") == kind and selected.get("id") == id)
	button.pressed.connect(func():
		selected = {"kind": kind, "id": id, "title": title}
		for candidate in buttons:
			candidate.set_pressed_no_signal(candidate == button)
		slip.text = _slip_text()
		if action.text != "Retry settlement":
			action.disabled = false)
	options.add_child(button)
	buttons.append(button)


func _slip_text() -> String:
	var kept := str(selected.get("title", "Choose a keepsake"))
	return "Going home   •   " + (prize + "  +  " + kept if not prize.is_empty() else kept)


func _activate() -> void:
	if receipt_open:
		report_requested.emit()
	elif action.text == "Retry settlement":
		retry_requested.emit()
	elif not selected.is_empty():
		action.disabled = true
		claim_requested.emit(str(selected.kind), str(selected.id))


func show_error(message: String) -> void:
	slip.text = message
	action.disabled = false


func show_receipt(kept: String) -> void:
	receipt_open = true
	selected["title"] = kept
	scroller.hide()
	prompt.text = "Stored at home"
	slip.text = _slip_text()
	action.text = "Open run report"
	action.disabled = false
	action.grab_focus()
	_animate(true)


func reset() -> void:
	run_id = 0
	receipt_open = false
	scroller.show()
	if motion: motion.kill()
	hide()


func _animate(sealing: bool) -> void:
	if motion: motion.kill()
	reveal = 1.0 if reduced or sealing else 0.0
	stamp = 1.0 if reduced and sealing else 0.0
	engraving.queue_redraw()
	if reduced: return
	motion = create_tween()
	motion.tween_method(func(t: float):
		if sealing: stamp = t
		else: reveal = t
		engraving.queue_redraw(), 0.0, 1.0, 0.65 if sealing else 1.15)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FELT)
	draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color("#91764d"), false, 2)
	for x in [8.0, size.x - 8.0]:
		for y in [8.0, size.y - 8.0]:
			draw_circle(Vector2(x, y), 2, BRASS)


func _draw_engraving() -> void:
	var scale_factor := minf(engraving.size.x / 156.0, engraving.size.y / 88.0)
	if scale_factor <= 0: return
	engraving.draw_set_transform((engraving.size - Vector2(156, 88) * scale_factor) * 0.5, 0, Vector2.ONE * scale_factor)
	engraving.draw_rect(Rect2(1, 1, 154, 86), INK)
	engraving.draw_rect(Rect2(3, 3, 150, 82), BRASS, false, 1)
	match route:
		RunState.CREW_HEIST_ROUTE:
			# The vault wheel turns and the brass door slides off the bullion.
			for i in 3:
				var x := 44 + (i % 2) * 31 + (15 if i == 2 else 0)
				var y := 50 - (17 if i == 2 else 0)
				engraving.draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+6,y-12),Vector2(x+25,y-12),Vector2(x+30,y)]), BRASS)
				engraving.draw_line(Vector2(x+7,y-11),Vector2(x+24,y-11), PAPER, 2)
			var hub := Vector2(77 - 60 * smoothstep(0.22, 0.95, reveal), 42)
			engraving.draw_circle(hub, 26, Color("#3e5550"))
			engraving.draw_arc(hub, 24, 0, TAU, 32, MINT, 2)
			for i in 5:
				var spoke := Vector2.RIGHT.rotated(TAU * i / 5.0 + reveal * 2.5)
				engraving.draw_line(hub + spoke * 4, hub + spoke * 17, BRASS, 3)
		RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID:
			# Edge-on lacquer turns into a signed player's card.
			var width := lerpf(5, 93, absf(cos(reveal * PI)))
			var card := Rect2(78-width/2, 20 - sin(reveal*PI)*8, width, 46)
			engraving.draw_rect(card, BRASS if reveal >= 0.5 else WINE)
			if width > 38:
				engraving.draw_rect(card.grow(-4), INK, false, 1)
				engraving.draw_string(ThemeDB.fallback_font, card.position+Vector2(9,19), "GRAND", HORIZONTAL_ALIGNMENT_LEFT,-1,11,INK)
				var pen := card.position+Vector2(12,32)
				for i in 7:
					engraving.draw_line(pen+Vector2(i*4,sin(i*2.0)*3),pen+Vector2((i+1)*4,sin((i+1)*2.0)*3),INK,1.5)
		_:
			# Three columns slide across the felt and stack at the rail.
			for i in 12:
				var land := smoothstep(float(i)*0.042, 0.52+float(i)*0.042, reveal)
				var at := Vector2(42 + (i%3)*34 + 30*(1-land), 65-floori(i/3.0)*7 - (1-land)*48)
				var color := WINE if i%3 == 1 else Color("#438e83")
				engraving.draw_rect(Rect2(at-Vector2(13,5),Vector2(26,7)), color)
				engraving.draw_line(at-Vector2(11,5), at+Vector2(11,-5), PAPER, 2)
				for notch in [-8, 0, 8]:
					engraving.draw_rect(Rect2(at+Vector2(notch,-3),Vector2(3,4)), BRASS)
	if stamp > 0:
		var center := Vector2(115, lerpf(-14, 59, ease(minf(1,stamp*1.8), 2)))
		engraving.draw_circle(center, 17, WINE)
		engraving.draw_arc(center, 14, 0, TAU, 24, PAPER, 1.5)
		engraving.draw_polyline(PackedVector2Array([center+Vector2(-7,0), center+Vector2(-2,5), center+Vector2(8,-6)]), PAPER, 3)
