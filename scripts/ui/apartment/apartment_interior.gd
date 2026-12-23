extends HBoxContainer
## The room tabs are local navigation. Only the front door changes the world node.
signal room_requested(room: String)

const Art := preload("res://scripts/ui/apartment/apartment_art.gd")
const ART_SIZE := Vector2(2320, 720)
const ORIGIN := Vector2(0, Art.ROOM_DROP)
const CENTERS := {"Bedroom": 300.0, "Bathroom": 805.0, "Living room": 1410.0, "Kitchen": 1960.0}
const DOORS := {"Bedroom": Rect2(403, 248, 151, 322), "Bathroom": Rect2(770, 248, 154, 322)}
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
	"home_tenure:status": Art.RENT_HIT,
	"home_console:tv": Rect2(1444, 432, 238, 195),
	"travel:leave": Rect2(2170, 139, 145, 288),
}
const BATH := {
	"Shower": Rect2(604, 161, 163, 333),
	"Sink": Rect2(772, 163, 121, 271),
	"Toilet": Rect2(922, 339, 74, 123),
}

const BEDROOM_PROPS := {
	"Bedside lamp": Rect2(371, 285, 53, 80),
	"Dresser": Art.DRESSER_HIT,
}
const PROPS := {
	"Floor lamp": Rect2(1492, 212, 91, 104),
	"Plant": Rect2(1518, 325, 115, 105),
	"Coffee maker": Rect2(1717, 286, 56, 62),
	"Fridge": Art.FRIDGE_HIT,
	"Bin": Art.BIN_HIT,
	"Cabinet": Rect2(1725, 157, 318, 95),
}


# Coordinates in Luke's room, before ROOM_DROP. Reuse the lit viewport as the
# foreground so a visitor behind the furniture never covers a moving tabletop.
static var island := PackedVector2Array([
	Vector2(1743, 365), Vector2(1955, 365), Vector2(1991, 391), Vector2(1991, 402),
	Vector2(1985, 402), Vector2(1985, 500), Vector2(1770, 500), Vector2(1750, 474),
	Vector2(1750, 384), Vector2(1743, 376)
])
static var tv_stand := PackedVector2Array([
	Vector2(1462, 438), Vector2(1568, 438), Vector2(1592, 462), Vector2(1592, 553),
	Vector2(1610, 570), Vector2(1610, 619), Vector2(1476, 619), Vector2(1450, 594),
	Vector2(1450, 545), Vector2(1462, 545)
])

var viewport_art := SubViewport.new()
var art := Art.new()
var tabs := {}
var room_zoom := 1.0
var hovered_fixture := ""
## Whether something opaque covers the room.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			_sync_drawing()


func _init() -> void:
	viewport_art.size = Vector2i(ART_SIZE / Art.pixel_size)
	viewport_art.disable_3d = true
	viewport_art.gui_disable_input = true
	viewport_art.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport_art)
	viewport_art.add_child(art)
	add_theme_constant_override("separation", 2)
	var group := ButtonGroup.new()
	for room: String in CENTERS:
		var button := Button.new()
		button.icon = _room_icon(NAV_ICONS[tabs.size()])
		button.accessibility_name = room
		if DOORS.has(room):
			art.door_icons.append(button.icon)
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_constant_override("h_separation", 6)
		_style(button, "normal", Color("151d2b"), Color("d0c5b6"))
		_style(button, "hover", Color("302837"), Color("ffcf88"))
		_style(button, "pressed", Color("123236"), Color("83f2dd"))
		_style(button, "hover_pressed", Color("123236"), Color("83f2dd"))
		button.pressed.connect(room_requested.emit.bind(room))
		add_child(button)
		tabs[room] = button
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_top = 6
	get_parent().resized.connect(_fit_tabs)
	get_parent().visibility_changed.connect(_sync_drawing)
	_fit_tabs()
	enter(art.active_space)


## The room keeps its clock and moving parts running, but only draws in view.
func _sync_drawing() -> void:
	art.in_view = get_parent().is_visible_in_tree() and not covered
	viewport_art.render_target_update_mode = SubViewport.UPDATE_ALWAYS if art.in_view else SubViewport.UPDATE_DISABLED
	if art.in_view:
		art.queue_redraw()


func _fit_tabs() -> void:
	var width: float = get_parent().size.x
	for room: String in tabs:
		var tab: Button = tabs[room]
		tab.text = room if width >= 504 else ""
		tab.tooltip_text = room if tab.text.is_empty() else ""
		tab.custom_minimum_size = Vector2(clampf((width - 24) / 4.0, 44, 126), 42)
		tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if tab.text.is_empty() else HORIZONTAL_ALIGNMENT_LEFT


func _style(button: Button, state: String, base: Color, ink: Color) -> void:
	var surface := StyleBoxFlat.new()
	# A short metal rail leaves the rest of the ceiling clear. Keep the full hit area.
	surface.bg_color = base
	surface.content_margin_left = 9
	surface.content_margin_right = 6
	surface.set_border_width_all(1)
	surface.border_width_bottom = 2
	surface.border_color = ink.darkened(0.25) if state != "normal" else Color("49414a")
	surface.shadow_color = Color("0a0e19")
	surface.shadow_offset = Vector2(0, 3)
	surface.shadow_size = 1
	button.add_theme_stylebox_override(state, surface)
	button.add_theme_color_override("font_" + state + "_color" if state != "normal" else "font_color", ink)
	button.add_theme_color_override("icon_" + state + "_color", ink if state != "normal" else Color("b8926b"))


func _room_icon(rows: Array) -> Texture2D:
	var pixels := Image.create(rows[0].length() * 2, rows.size() * 2, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "x":
				pixels.fill_rect(Rect2i(x * 2, y * 2, 2, 2), Color.WHITE)
	return ImageTexture.create_from_image(pixels)


func enter(room: String) -> void:
	if art.active_space != room:
		hovered_fixture = ""
		art.door_hint = ""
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


static func _covers(area: Rect2, body: Rect2, behind: bool) -> bool:
	# Leave objects standing in front or resting entirely on a surface visible.
	return area.intersects(body) and (behind or (body.end.y <= area.end.y and body.position.y < area.position.y))


func furniture_cover(model: Rect2, board: Vector2, behind: bool) -> PackedVector2Array:
	var body := Rect2(art_point(model.position, board), model.size * (ART_SIZE / board))
	if _covers(Rect2(1743, 365, 248, 135), body, behind):
		return island
	if _covers(Rect2(1450, 438, 160, 181), body, behind):
		return tv_stand
	var y := 451.0 - art.lid_height()
	if not _covers(Rect2(1210, y, 200, 556 - y), body, behind):
		return PackedVector2Array()
	return PackedVector2Array([
		Vector2(1220, y), Vector2(1400, y), Vector2(1410, y + 35), Vector2(1410, 523),
		Vector2(1403, 523), Vector2(1403, 556), Vector2(1395, 556), Vector2(1395, 523),
		Vector2(1223, 523), Vector2(1223, 556), Vector2(1215, 556), Vector2(1215, 523),
		Vector2(1210, 523), Vector2(1210, y + 35)
	])


func draw_cover(canvas, face: PackedVector2Array, board: Vector2) -> void:
	var uvs := PackedVector2Array()
	var points := PackedVector2Array()
	for vertex in face:
		var uv := (vertex + ORIGIN) / ART_SIZE
		uvs.append(uv)
		points.append(uv * board)
	canvas.draw_colored_polygon(points, Color.WHITE, uvs, viewport_art.get_texture())


func fixture_at(point: Vector2) -> String:
	for room: String in DOORS:
		if art.active_space != room and DOORS[room].has_point(point):
			return room
	if art.active_space == "Bathroom":
		for fixture: String in BATH:
			if BATH[fixture].has_point(point):
				return fixture
	if art.active_space == "Bedroom":
		for fixture: String in BEDROOM_PROPS:
			if BEDROOM_PROPS[fixture].has_point(point):
				return fixture
	for prop: String in PROPS:
		if PROPS[prop].has_point(point):
			return prop
	return ""


# Ambient reactions play once on entry. A stationary pointer must not restart them.
func update_pointer(point: Vector2) -> void:
	art.cursor = point
	var fixture := fixture_at(point) if point != Art.HIDDEN else ""
	if fixture in BATH and art.bath_reveal < 0.85:
		fixture = ""
	if fixture != hovered_fixture:
		hovered_fixture = fixture
		art.door_hint = fixture if DOORS.has(fixture) else ""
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
