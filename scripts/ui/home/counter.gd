extends PanelContainer

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

# The larger browsers keep their own focus scopes, but use the same counter,
# seals and action tabs as the short decisions.
const Decision := preload("res://scripts/ui/event_decision_panel.gd")
const Ticket := Decision.Ticket
const Tab := Decision.Tab
const FELT := Color("#112925")
const EDGE := Color("#90784f")
const GOLD := Tab.GOLD
const CREAM := Tab.CREAM
const PAPER := Ticket.PAPER
const INK := Ticket.INK
const DISPLAY := Ticket.DISPLAY
static var _button_plates := {}
var seal: Ticket.Seal
var motion: Tween


func _init() -> void:
	var inset := StyleBoxEmpty.new()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		inset.set_content_margin(side, Decision.EDGE)
	add_theme_stylebox_override("panel", inset)


func _draw() -> void:
	Decision.draw_mat(self, Rect2(Vector2.ZERO, size))


func heading(title: Label, summary: Label = null, action: Control = null) -> PanelContainer:
	var strip := PanelContainer.new()
	var inset := StyleBoxEmpty.new()
	inset.content_margin_left = 4
	inset.content_margin_right = 4
	inset.content_margin_top = 3
	inset.content_margin_bottom = 11
	strip.add_theme_stylebox_override("panel", inset)
	strip.draw.connect(_header_rule.bind(strip))
	title.add_theme_color_override("font_color", Marquee.TEXT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	strip.add_child(row)
	seal = Ticket.Seal.new()
	seal.custom_minimum_size = Vector2(50, 50)
	seal.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(seal)
	var captions := VBoxContainer.new()
	captions.alignment = BoxContainer.ALIGNMENT_CENTER
	captions.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(captions)
	captions.add_child(title)
	if summary != null:
		summary.add_theme_color_override("font_color", Marquee.QUIET)
		captions.add_child(summary)
	if action != null:
		row.add_child(action)
	return strip


func _header_rule(strip: Control) -> void:
	var y := strip.size.y - 2
	strip.draw_line(Vector2(0, y), Vector2(strip.size.x, y), Color(Marquee.BRASS, 0.55), 1)
	strip.draw_line(Vector2(0, y), Vector2(60, y), Marquee.MINT, 2)
	Marquee.lozenge(strip, Vector2(62, y), 3, Marquee.MINT)


func deal(id: String, reduced: bool) -> void:
	if motion != null:
		motion.kill()
	if seal != null:
		seal.set_event(id, Ticket.WINE if id in ["meta_trade", "meta_sale"] else Ticket.GREEN)
	if reduced:
		_pose(1)
		return
	_pose(0)
	motion = create_tween()
	motion.tween_method(_pose, 0.0, 1.0, 0.43)


func _pose(t: float) -> void:
	pivot_offset = size * 0.5
	scale = Vector2.ONE * lerpf(0.955, 1, ease(t, 0.32))
	modulate.a = smoothstep(0, 0.42, t)
	if seal != null:
		seal.animate(t, "")


static func tab(caption: String, callback: Callable, dye := 0, points := 16, height := 46) -> Tab:
	var button := Tab.new(caption, dye)
	button.add_theme_font_size_override("font_size", points)
	button.custom_minimum_size.y = height
	button.pressed.connect(callback)
	return button


static func plate(fill: Color, edge: Color, padding := 9) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, padding)
	return box


# Each open receipt keeps its own plain labels. Insert the next used
# line after this selection's headings and buttons, skipping blank copy.
static func receipt_line(box: VBoxContainer, lines: Array[Label], index: int, text: String) -> int:
	if text.strip_edges().is_empty():
		return index
	if index == lines.size():
		var line := label(text, 14, INK)
		lines.append(line)
		box.add_child(line)
	else:
		var line := lines[index]
		line.text = text
		box.move_child(line, -1)
		line.show()
	return index + 1


static func receipt() -> PanelContainer:
	var paper := panel(PAPER, 18)
	paper.draw.connect(_print_border.bind(paper))
	return paper


static func _print_border(paper: PanelContainer) -> void:
	var face := Rect2(Vector2(5, 5), paper.size - Vector2(10, 10))
	if face.size.x < 32 or face.size.y < 32: return
	paper.draw_rect(face, Ticket.RULE, false, 1)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := face.get_center() - (face.size / 2) * Vector2(x, y)
			paper.draw_line(corner + Vector2(0, y * 10), corner + Vector2(x * 10, 0), Ticket.RULE, 1)
			Marquee.lozenge(paper, corner + Vector2(x, y) * 3, 2, Ticket.GREEN)


static func panel(fill := FELT, padding := 9) -> PanelContainer:
	var host := PanelContainer.new()
	host.add_theme_stylebox_override("panel", plate(fill, EDGE, padding))
	return host


static func label(copy: String, points: int, color: Color, heading := false) -> Label:
	var text := Label.new()
	text.text = copy
	text.add_theme_font_size_override("font_size", points)
	if heading:
		text.add_theme_font_override("font", DISPLAY)
	text.add_theme_color_override("font_color", color)
	text.add_theme_constant_override("outline_size", 0)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	return text


# Native selectors and icon toggles keep their own arrows, text and icons.
static func dress(control: Button, points := 14) -> void:
	control.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	control.add_theme_font_size_override("font_size", points)
	control.add_theme_constant_override("outline_size", 0)
	control.add_theme_constant_override("h_separation", 8)
	if _button_plates.is_empty():
		_prepare_button_plates()
	for state: String in _button_plates:
		control.add_theme_stylebox_override(state, _button_plates[state])
		control.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", CREAM)


static func _prepare_button_plates() -> void:
	var colors := {"normal": Marquee.DECK, "hover": Marquee.FACE, "pressed": Color("#17413e"), "hover_pressed": Color("#225550")}
	for state: String in colors:
		var box := plate(colors[state], Marquee.LINE if state == "normal" else Marquee.MINT, 8)
		box.border_width_left = 4 if state.contains("pressed") else 1
		box.content_margin_left = 12
		box.corner_detail = 1
		box.set_corner_radius_all(5)
		_button_plates[state] = box
	var focus := plate(Color.TRANSPARENT, GOLD)
	focus.set_border_width_all(2)
	_button_plates["focus"] = focus


static func field(control: LineEdit) -> void:
	control.add_theme_font_size_override("font_size", 15)
	control.add_theme_stylebox_override("normal", plate(Marquee.NIGHT, Marquee.LINE))
	control.add_theme_stylebox_override("focus", plate(Marquee.DECK, Marquee.MINT))
	control.add_theme_color_override("font_color", CREAM)
	control.add_theme_color_override("font_placeholder_color", Color("#d6c9ab"))
	control.add_theme_color_override("caret_color", GOLD)


static func selector(control: OptionButton) -> void:
	dress(control)
	var popup := control.get_popup()
	popup.add_theme_stylebox_override("panel", plate(PAPER, EDGE))
	popup.add_theme_stylebox_override("hover", plate(Ticket.GREEN, GOLD))
	popup.add_theme_color_override("font_color", INK)
	popup.add_theme_color_override("font_hover_color", CREAM)
	popup.add_theme_constant_override("v_separation", 12)
	popup.max_size = Vector2i(400, 380)


static func slider(control: HSlider) -> void:
	control.add_theme_stylebox_override("slider", plate(FELT, EDGE, 3))
	control.add_theme_stylebox_override("grabber_area", plate(Ticket.GREEN, GOLD, 3))
	control.add_theme_stylebox_override("grabber_area_highlight", plate(Ticket.BLUE, CREAM, 3))


static func turn_page(page: Control, reduced: bool) -> void:
	if reduced or not page.is_visible_in_tree():
		return
	page.create_tween().tween_property(page, "modulate:a", 1.0, 0.18).from(0.45)
