extends HBoxContainer
## The room tabs are local navigation. Only the front door changes the world node.
signal room_requested(room: String)

const Art := preload("res://scripts/ui/apartment_art.gd")
const ART_SIZE := Vector2(2320, 720)
const ORIGIN := Vector2(0, Art.ROOM_DROP)
const CENTERS := {"Bedroom": 300.0, "Bathroom": 805.0, "Living room": 1410.0, "Kitchen": 1960.0}
const DOORS := {"Bedroom": Rect2(403, 284, 151, 286), "Bathroom": Rect2(770, 284, 154, 286)}
const NAV_ICONS := [
	["...........", "...........", "x..........", "x.xx.......", "x.xx.xxxxx.", "xxxxxxxxxxx", "xxxxxxxxxxx", "x.........x", "x.........x"],
	["..xxx......", ".x...x.....", ".x..xxx....", ".x.........", ".x..x.x....", "xxxxxxxxxxx", ".xxxxxxxxx.", "..xxxxxxx..", "..x.....x.."],
	["...........", "..xxxxxxx..", ".xxxxxxxxx.", ".xxxxxxxxx.", "xx.......xx", "xx.xxxxx.xx", "xxxxxxxxxxx", ".xxxxxxxxx.", ".x.......x."],
	[".xxxxxxx...", ".x.....x...", ".x.x...x...", ".xxxxxxx...", ".x.....x...", ".x.x...x...", ".x.....x...", ".x.....x...", ".xxxxxxx..."]
]
const BED := "home_sleep:bed"
const FIXTURES := {
	BED: Rect2(168, 245, 204, 239),
	"home_storage:place": Art.STASH_HIT,
	"home_tenure:status": Rect2(1760, 350, 108, 58),
	"home_console:tv": Rect2(1444, 432, 238, 195),
	"travel:leave": Rect2(2170, 175, 145, 252),
}
const BATH := {
	"Shower": Rect2(604, 161, 163, 333),
	"Sink": Rect2(772, 163, 121, 271),
	"Toilet": Rect2(922, 339, 74, 123),
}

var viewport_art := SubViewport.new()
var art := Art.new()
var tabs := {}
var room_zoom := 1.0
var hovered_effect := ""


func _init() -> void:
	viewport_art.size = Vector2i(ART_SIZE / Art.pixel_size)
	viewport_art.disable_3d = true
	viewport_art.gui_disable_input = true
	viewport_art.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport_art)
	viewport_art.add_child(art)
	var group := ButtonGroup.new()
	for room: String in CENTERS:
		var button := Button.new()
		button.icon = _room_icon(NAV_ICONS[tabs.size()])
		button.accessibility_name = room
		button.tooltip_text = room
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_constant_override("h_separation", 8)
		_style(button, "normal", Color("171a2a"), Color("d7d8df"))
		_style(button, "hover", Color("272837"), Color("ffce8b"))
		_style(button, "pressed", Color("1c303b"), Color("81e1ce"))
		_style(button, "hover_pressed", Color("1c303b"), Color("81e1ce"))
		button.pressed.connect(room_requested.emit.bind(room))
		add_child(button)
		tabs[room] = button
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_top = 8
	get_parent().resized.connect(_fit_tabs)
	_fit_tabs()
	enter(art.active_space)


func _fit_tabs() -> void:
	var width: float = get_parent().size.x
	for room: String in tabs:
		var tab: Button = tabs[room]
		tab.text = room if width >= 540 else ""
		tab.custom_minimum_size = Vector2(clampf((width - 24) / 4.0, 46, 143), 42)
		tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if tab.text.is_empty() else HORIZONTAL_ALIGNMENT_LEFT


func _style(button: Button, state: String, base: Color, ink: Color) -> void:
	var surface := StyleBoxFlat.new()
	surface.bg_color = base
	surface.content_margin_left = 10
	surface.content_margin_right = 10
	surface.border_width_bottom = 3
	surface.border_color = ink if state != "normal" else Color("353342")
	button.add_theme_stylebox_override(state, surface)
	button.add_theme_color_override("font_" + state + "_color" if state != "normal" else "font_color", ink)
	button.add_theme_color_override("icon_" + state + "_color", ink)


func _room_icon(rows: Array) -> Texture2D:
	var pixels := Image.create(rows[0].length() * 2, rows.size() * 2, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "x":
				pixels.fill_rect(Rect2i(x * 2, y * 2, 2, 2), Color.WHITE)
	return ImageTexture.create_from_image(pixels)


func enter(room: String) -> void:
	if art.active_space != room:
		hovered_effect = ""
		art.routine = ""
	art.active_space = room
	tabs[room].button_pressed = true


func room_pan(room: String, visible_width: float) -> float:
	var span := ART_SIZE.x - visible_width
	if span <= 0.0:
		return 0.5
	return clampf((CENTERS[room] - visible_width * 0.5) / span, 0.0, 1.0)


static func board_rect(area: Rect2, board: Vector2) -> Rect2:
	var units := board / ART_SIZE
	return Rect2((area.position + ORIGIN) * units, area.size * units)


static func art_point(board_position: Vector2, board: Vector2) -> Vector2:
	return board_position * (ART_SIZE / board) - ORIGIN


func fixture_at(point: Vector2) -> String:
	for room: String in DOORS:
		if art.active_space != room and DOORS[room].has_point(point):
			return room
	if art.active_space == "Bathroom":
		for fixture: String in BATH:
			if BATH[fixture].has_point(point):
				return fixture
	if art.active_space == "Bedroom":
		if Rect2(371, 285, 53, 80).has_point(point):
			return "Bedside lamp"
		if Rect2(123, 530, 290, 130).has_point(point):
			return "Dresser"
	if Rect2(1492, 212, 91, 104).has_point(point):
		return "Floor lamp"
	if Rect2(1518, 325, 115, 105).has_point(point):
		return "Plant"
	if Rect2(1717, 286, 56, 62).has_point(point):
		return "Coffee maker"
	if Art.FRIDGE_HIT.has_point(point):
		return "Fridge"
	if Art.BIN_HIT.has_point(point):
		return "Bin"
	if Rect2(1725, 157, 318, 95).has_point(point):
		return "Cabinet"
	return ""


# Ambient reactions play once on entry. A stationary pointer must not restart them.
func update_pointer(point: Vector2) -> void:
	art.cursor = point
	var fixture := fixture_at(point) if point != Art.HIDDEN else ""
	if fixture in BATH and art.bath_reveal < 0.85:
		fixture = ""
	if fixture != hovered_effect:
		hovered_effect = fixture
		_react(fixture)


func _react(fixture: String) -> void:
	match fixture:
		"Coffee maker": art.coffee_time = 3.0
		"Shower": art.start_routine("shower")
		"Sink": art.start_routine("brush")
		"Toilet": art.start_routine("flush")


func interact(point: Vector2, touch: bool) -> bool:
	art.tap(point)
	var fixture := fixture_at(point)
	if touch:
		_react(fixture)
	match fixture:
		"Bedroom", "Bathroom":
			room_requested.emit(fixture)
		"Bedside lamp":
			art.night_lamp = not art.night_lamp
			art.bedside_velocity += 1.4
		"Floor lamp":
			art.corner_lamp = not art.corner_lamp
			art.chain_velocity += 4.0
		"Plant": art.sway = 1.6 if art.sway < 0.3 else -1.6
	return not fixture.is_empty()
