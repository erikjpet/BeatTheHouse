extends Control
## The title screen stages the game's live Bar illustration with menu-only fixtures.

signal pool_practice_visibility_changed

const BarArt := preload("res://scripts/ui/bar_interior_art.gd")
const PoolView := preload("res://scripts/ui/bar_pool_view.gd")
const RoomGuide := preload("res://scripts/ui/room_object_guide.gd")
const Logo := preload("res://assets/art/ui/beat_the_house_logo.png")

const ENVIRONMENT_ID := "bar"
const FRAME_SIZE := Vector2(1935, 915)
const MENU_FRAMING := Vector2(1448, 800)
const LOGO_SIZE := Vector2(454, 138)
const EDGE_BOX_SIZE := Vector2(172, 57)
const EDGE_GAP := 8.0
const ROOM_OFFSET := Vector2(0, 112)
const REDRAW_INTERVAL := 1.0 / 30.0

# Art-space bounds follow the actual fixtures. Table and ledger use their
# silhouettes so the space around them cannot activate an action.
const DOOR_DRAWING := Rect2(103, 101, 275, 329)
const START_DOOR := Rect2(82, 52, 301, 378)
const LEDGER := [Vector2(480, 319), Vector2(646, 319), Vector2(661, 358), Vector2(462, 358)]
const FIXTURES := {
	"play": START_DOOR,
	"daily": Rect2(960, 263, 112, 66),
	"setup": Rect2(462, 319, 199, 39),
	"lessons": Rect2(1350, 508, 290, 76),
	"pool": Rect2(1265, 368, 350, 107),
	"home": Rect2(1192, 246, 80, 126),
	"inventory": Rect2(1090, 505, 127, 86),
	"career": Rect2(1373, 102, 181, 96),
	"settings": Rect2(1704, 145, 74, 80),
	"games": Rect2(1672, 237, 107, 183),
	"environments": Rect2(418, 75, 212, 24),
}

var stage := Control.new()
var navigation := Control.new()
var logo_mount := VBoxContainer.new()
var logo := TextureRect.new()
var room := BarArt.new()
var _furniture := Node2D.new()
var _menu_fixtures := Node2D.new()
var _actions: Dictionary = {}
var _edge_actions: Dictionary = {}
var _left_edges := VBoxContainer.new()
var _right_edges := VBoxContainer.new()
var _pool_view: PoolView
var _pan_tween: Tween
var _pan := 0.0
var _last_focus: Button
var _start_inscription := "START RUN"
var _start_hint := "Begin a new run"
var _font_scale := 1.0
var _portrait := false
var _reduce_motion := false
var _redraw_elapsed := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	stage.size = FRAME_SIZE
	add_child(stage)
	stage.add_child(room)
	room.fit_room(Rect2(ROOM_OFFSET, BarArt.ART_SIZE))
	stage.add_child(_furniture)
	_furniture.draw.connect(_draw_furniture)
	_menu_fixtures.position = ROOM_OFFSET
	stage.add_child(_menu_fixtures)
	_menu_fixtures.draw.connect(_draw_menu_fixtures)
	stage.add_child(logo_mount)
	logo_mount.position = Vector2(36, 5)
	logo_mount.mouse_filter = MOUSE_FILTER_IGNORE
	logo.texture = Logo
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = LOGO_SIZE
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	logo_mount.add_child(logo)
	navigation.mouse_filter = MOUSE_FILTER_IGNORE
	navigation.size = FRAME_SIZE
	stage.add_child(navigation)
	for sidebar in [_left_edges, _right_edges]:
		sidebar.mouse_filter = MOUSE_FILTER_IGNORE
		sidebar.add_theme_constant_override("separation", int(EDGE_GAP))
		add_child(sidebar)
	navigation.visibility_changed.connect(_refresh_edge_previews)
	resized.connect(_fit_stage)
	_fit_stage()


func _fit_stage() -> void:
	var fit := minf(size.x / MENU_FRAMING.x, size.y / MENU_FRAMING.y)
	if _portrait:
		fit = maxf(size.x / 1100.0, size.y / (FRAME_SIZE.y + 180.0))
	stage.scale = Vector2.ONE * maxf(0.01, fit)
	_pan = clampf(_pan, 0.0, _pan_span())
	_position_stage()


func _pan_span() -> float:
	return maxf(0.0, FRAME_SIZE.x - size.x / stage.scale.x)


func _position_stage() -> void:
	var stage_width := FRAME_SIZE.x * stage.scale.x
	var x := maxf(0.0, (size.x - stage_width) * 0.5) - _pan * stage.scale.x
	if _portrait:
		x = (size.x - stage_width) * 0.5
	stage.position = Vector2(x, (size.y - FRAME_SIZE.y * stage.scale.y) * 0.5).round()
	if logo_mount.get_parent() == stage:
		logo_mount.position = (Vector2(28, 12) - stage.position) / stage.scale
		logo_mount.scale = Vector2.ONE * 0.79 / stage.scale.x
	_refresh_edge_previews()
	queue_redraw()


func _move_camera_to(value: float) -> void:
	_pan = clampf(value, 0.0, _pan_span())
	_position_stage()


func _reveal_fixture(id: String) -> void:
	var button: FixtureButton = _actions[id]
	var center := button.position.x + button.size.x * 0.5
	var target := clampf(center - size.x * 0.5 / stage.scale.x, 0.0, _pan_span())
	if _pan_tween != null:
		_pan_tween.kill()
	if _reduce_motion or is_equal_approx(_pan, target):
		_move_camera_to(target)
		button.grab_focus()
		return
	_pan_tween = create_tween()
	_pan_tween.tween_method(_move_camera_to, _pan, target, 0.27).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pan_tween.tween_callback(func() -> void:
		if button.is_visible_in_tree():
			button.grab_focus()
	)


func return_to_entrance() -> void:
	if _pan_tween != null:
		_pan_tween.kill()
	_move_camera_to(0.0)


func _refresh_edge_previews() -> void:
	var show_edges := navigation.visible and not _portrait and not pool_practice_open()
	_left_edges.visible = show_edges
	_right_edges.visible = show_edges
	if _portrait or size.x <= 0:
		return
	var left_count := 0
	var right_count := 0
	for id: String in _edge_actions:
		var button: FixtureButton = _actions[id]
		var edge: EdgePreview = _edge_actions[id]
		var left := stage.position.x + button.position.x * stage.scale.x
		var width := button.size.x * stage.scale.x
		var covered := maxf(0.0, minf(size.x, left + width) - maxf(0.0, left))
		var offscreen := covered < width * 0.65
		button.visible = not offscreen
		if not offscreen:
			edge.hide()
			continue
		var on_left := left + width * 0.5 < size.x * 0.5
		var side := _left_edges if on_left else _right_edges
		if edge.get_parent() != side:
			edge.reparent(side, false)
		edge.points_left = on_left
		edge.show()
		edge.queue_redraw()
		if on_left:
			left_count += 1
		else:
			right_count += 1
	_place_edge_column(_left_edges, left_count, 12.0)
	_place_edge_column(_right_edges, right_count, size.x - EDGE_BOX_SIZE.x - 12.0)


func _place_edge_column(column: VBoxContainer, count: int, at_x: float) -> void:
	var height := count * EDGE_BOX_SIZE.y + maxi(0, count - 1) * EDGE_GAP
	column.position = Vector2(at_x, maxf(82.0, (size.y - height) * 0.5)).round()
	column.size = Vector2(EDGE_BOX_SIZE.x, height)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#171a25"))
	var floor_y := stage.position.y + (ROOM_OFFSET.y + BarArt.ART_SIZE.y) * stage.scale.y
	if floor_y < size.y:
		draw_rect(Rect2(0, maxf(0.0, floor_y), size.x, size.y - maxf(0.0, floor_y)), Color("#30252b"))


func _draw_furniture() -> void:
	for plane in [BarArt.FurnitureDepth.COUNTER, BarArt.FurnitureDepth.POOL, BarArt.FurnitureDepth.CARDS]:
		room.draw_furniture(_furniture, plane)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if room.advance_pool(delta):
		_furniture.queue_redraw()
		if _pool_view != null:
			_pool_view.refresh()
	if _reduce_motion:
		return
	var pointer := BarArt.NO_POINTER
	var exit_button: Button = _actions.get("exit")
	if not _portrait and exit_button != null and exit_button.is_visible_in_tree() and exit_button.is_hovered():
		pointer = ROOM_OFFSET + BarArt.ART_ORIGIN + BarArt.exit_door_bounds().get_center()
	room.advance(delta, pointer, false)
	_redraw_elapsed += delta
	if _redraw_elapsed >= REDRAW_INTERVAL:
		_redraw_elapsed = fmod(_redraw_elapsed, REDRAW_INTERVAL)
		room.moving_art.queue_redraw()
		_furniture.queue_redraw()


func _draw_menu_fixtures() -> void:
	_draw_start_door(_menu_fixtures)
	_draw_ledger(_menu_fixtures)
	_draw_phone(_menu_fixtures)
	_draw_travel_bag(_menu_fixtures)
	_draw_records_board(_menu_fixtures)


func _draw_start_door(art: CanvasItem, transform := Transform2D.IDENTITY) -> void:
	var axes := START_DOOR.size / DOOR_DRAWING.size
	var scale_door := Transform2D(0.0, axes, 0.0, START_DOOR.position - DOOR_DRAWING.position * axes)
	art.draw_set_transform_matrix(transform * scale_door)
	var frame := DOOR_DRAWING
	var x := frame.position.x
	var y := frame.position.y
	var w := frame.size.x
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 5, 428), Vector2(x + w - 3, 428), Vector2(x + w + 2, 470), Vector2(x - 20, 470),
	]), Color("#9a6243", 0.29))
	art.draw_rect(frame, Color("#1b1b29"))
	art.draw_rect(frame.grow(-5), Color("#503639"))
	art.draw_rect(Rect2(x + 10, y + 7, w - 20, 5), Color("#a47663"))
	art.draw_rect(Rect2(x + 16, y + 91, w - 32, 228), Color("#886056"))
	art.draw_rect(Rect2(x + 25, y + 94, w - 50, 221), Color("#241b25"))
	# A warm corridor, a partly open door, and a threshold extend the room in depth.
	art.draw_rect(Rect2(x + 172, y + 111, 66, 190), Color("#a06549"))
	art.draw_rect(Rect2(x + 178, y + 122, 42, 162), Color("#472f36"))
	art.draw_rect(Rect2(x + 186, y + 137, 21, 39), Color("#d49958"))
	art.draw_rect(Rect2(x + 190, y + 142, 13, 26), Color("#ffcd83"))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 87, y + 314), Vector2(x + w - 27, y + 314),
		Vector2(x + 215, y + 265), Vector2(x + 181, y + 265),
	]), Color("#93624d"))
	for step in range(4):
		var step_y := y + 275.0 + step * 11.0
		art.draw_line(Vector2(x + 126 - step * 12, step_y), Vector2(x + 224 + step * 5, step_y), Color("#c28a64"), 2.0)
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 26, y + 100), Vector2(x + 111, y + 117),
		Vector2(x + 111, y + 295), Vector2(x + 26, y + 315),
	]), Color("#74464a"))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 37, y + 117), Vector2(x + 98, y + 129),
		Vector2(x + 98, y + 234), Vector2(x + 37, y + 242),
	]), Color("#422c3a"))
	art.draw_rect(Rect2(x + 91, y + 247, 10, 5), Color("#e9ac68"))
	art.draw_rect(Rect2(x + 15, y + 318, w - 30, 8), Color("#b48268"))
	var marquee := Rect2(x + 13, y + 20, w - 26.0, 65)
	art.draw_rect(marquee, Color("#a16d54"))
	art.draw_rect(marquee.grow(-3), Color("#3b272c"))
	_draw_centered_art_text(art, _start_inscription, Rect2(marquee.position, Vector2(marquee.size.x, 46)), 48, Color("#ffdfa6"))
	_draw_centered_art_text(art, _start_hint, Rect2(marquee.position + Vector2(0, 43), Vector2(marquee.size.x, 20)), 20, Color("#f1d6b8"))
	art.draw_set_transform_matrix(transform)


func _draw_ledger(art: CanvasItem) -> void:
	art.draw_colored_polygon(PackedVector2Array(LEDGER), Color("#704d58"))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(487, 321), Vector2(550, 323), Vector2(548, 351), Vector2(472, 352),
	]), Color("#e6d1a7"))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(555, 323), Vector2(640, 321), Vector2(651, 352), Vector2(552, 351),
	]), Color("#eddbb9"))
	_draw_centered_art_text(art, "RUN SETUP", Rect2(551, 324, 93, 27), 13, Color("#5a3c36"))
	for row in range(3):
		var at := Vector2(486 - row * 3, 331 + row * 7)
		art.draw_line(at, at + Vector2(46 + row * 3, 0), Color("#967364"), 1.0)


func _draw_phone(art: CanvasItem) -> void:
	var bounds: Rect2 = FIXTURES["home"]
	art.draw_rect(bounds.grow(3), Color("#1c1c29"))
	art.draw_rect(bounds, Color("#68505a"))
	art.draw_rect(bounds.grow(-5), Color("#363542"))
	art.draw_rect(Rect2(1208, 255, 47, 22), Color("#b8946e"))
	_draw_centered_art_text(art, "CAB", Rect2(1208, 255, 47, 22), 15, Color("#2b2831"))
	art.draw_rect(Rect2(1205, 286, 14, 56), Color("#191b25"))
	for y: int in [284, 327]:
		art.draw_rect(Rect2(1202, y, 20, 16), Color("#4d4854"))
	art.draw_circle(Vector2(1243, 310), 14, Color("#b18d69"))
	art.draw_circle(Vector2(1243, 310), 8, Color("#2f2a37"))
	art.draw_polyline(PackedVector2Array([
		Vector2(1209, 338), Vector2(1212, 355), Vector2(1226, 359), Vector2(1239, 343),
	]), Color("#9f8080"), 2.0)


func _draw_travel_bag(art: CanvasItem) -> void:
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(1090, 578), Vector2(1192, 577), Vector2(1223, 596), Vector2(1110, 601),
	]), Color("#181824", 0.68))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(1102, 532), Vector2(1131, 515), Vector2(1196, 519), Vector2(1214, 547),
		Vector2(1214, 585), Vector2(1095, 585), Vector2(1095, 547),
	]), Color("#563745"))
	art.draw_rect(Rect2(1096, 547, 117, 31), Color("#87545b"))
	art.draw_rect(Rect2(1133, 507, 39, 11), Color("#96706a"))
	for x: float in [1118, 1181]:
		art.draw_rect(Rect2(x, 528, 8, 54), Color("#63414a"))
		art.draw_rect(Rect2(x - 2, 554, 12, 9), Color("#ca9a68"))


func _draw_records_board(art: CanvasItem) -> void:
	var bounds: Rect2 = FIXTURES["career"]
	art.draw_rect(bounds.grow(3), Color("#1a1b29"))
	art.draw_rect(bounds, Color("#845e58"))
	art.draw_rect(bounds.grow(-5), Color("#263a3b"))
	_draw_centered_art_text(art, "HOUSE RECORDS", Rect2(1380, 109, 166, 32), 18, Color("#ddc9a4"))
	for line in range(3):
		var y := 151.0 + line * 13.0
		art.draw_line(Vector2(1394, y), Vector2(1470 - line * 8, y), Color("#8b9b8d"), 2.0)
		art.draw_line(Vector2(1498, y), Vector2(1535, y), Color("#bd9f7a"), 2.0)


func _draw_centered_art_text(art: CanvasItem, value: String, bounds: Rect2, point_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var font_size := roundi(point_size * minf(_font_scale, 1.18))
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if width > bounds.size.x - 8.0:
		font_size = maxi(10, floori(font_size * (bounds.size.x - 8.0) / width))
	var baseline := bounds.get_center().y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	art.draw_string(font, Vector2(bounds.position.x, baseline), value,
		HORIZONTAL_ALIGNMENT_CENTER, bounds.size.x, font_size, color)


func _draw_edge_fixture(canvas: CanvasItem, target: Rect2, id: String) -> void:
	var bounds: Rect2 = FIXTURES.get(id, Rect2(0, 112, 55, 292))
	match id:
		"play", "setup", "home", "inventory", "career":
			var fit := minf(target.size.x / bounds.size.x, target.size.y / bounds.size.y)
			var transform := Transform2D(0.0, Vector2.ONE * fit, 0.0, target.get_center() - bounds.get_center() * fit)
			canvas.draw_set_transform_matrix(transform)
			match id:
				"play":
					_draw_start_door(canvas, transform)
				"setup":
					_draw_ledger(canvas)
				"home":
					_draw_phone(canvas)
				"inventory":
					_draw_travel_bag(canvas)
				"career":
					_draw_records_board(canvas)
			canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
		_:
			var region := _atlas_preview_region(id, bounds)
			var fit := minf(target.size.x / region.size.x, target.size.y / region.size.y)
			var preview_size := region.size * fit
			canvas.draw_texture_rect_region(room.atlas, Rect2(target.get_center() - preview_size * 0.5, preview_size), region)


func _atlas_preview_region(id: String, backdrop: Rect2) -> Rect2:
	match id:
		"daily":
			return Rect2(1435, 935, 125, 78)
		"lessons":
			return Rect2(1245, 729, 328, 182)
		"pool":
			return BarArt.POOL
	return backdrop


func pool_practice_open() -> bool:
	return _pool_view != null and _pool_view.visible


func open_pool_practice() -> void:
	if _pool_view == null:
		_pool_view = PoolView.new()
		_pool_view.hide()
		add_child(_pool_view)
		_pool_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_pool_view.closed.connect(_on_pool_closed)
	_pool_view.open(room.pool, room.ball_art, _reduce_motion)
	pool_practice_visibility_changed.emit()


func close_pool_practice() -> bool:
	if not pool_practice_open():
		return false
	_pool_view.back()
	return true


func _on_pool_closed() -> void:
	pool_practice_visibility_changed.emit()
	var button: FixtureButton = _actions["pool"]
	if button.is_visible_in_tree():
		button.grab_focus()


func add_action(id: String, title: String, description: String, callback: Callable) -> Button:
	var button := FixtureButton.new()
	button.name = id.to_pascal_case()
	button.primary = id == "play"
	button.set_destination(title, description)
	button.pressed.connect(callback)
	button.focus_entered.connect(func() -> void:
		_last_focus = button
		_schedule_fixture_guides()
	)
	button.focus_exited.connect(_schedule_fixture_guides)
	button.mouse_entered.connect(_schedule_fixture_guides)
	button.mouse_exited.connect(_schedule_fixture_guides)
	navigation.add_child(button)
	_actions[id] = button
	_place_action(id, button)
	var edge := EdgePreview.new()
	edge.fixture_name = title
	edge.accessibility_name = "Show %s in the bar" % title
	edge.paint_fixture = _draw_edge_fixture.bind(id)
	edge.pressed.connect(_reveal_fixture.bind(id))
	edge.hide()
	_right_edges.add_child(edge)
	_edge_actions[id] = edge
	_refresh_edge_previews()
	return button


func _place_action(id: String, button: FixtureButton) -> void:
	var bounds: Rect2 = FIXTURES.get(id, Rect2())
	var outline := PackedVector2Array()
	match id:
		"exit":
			bounds = BarArt.exit_door_bounds()
			bounds.position += BarArt.ART_ORIGIN
			bounds = bounds.intersection(Rect2(Vector2.ZERO, BarArt.ART_SIZE))
		"pool":
			for point: Vector2 in BarArt.POOL_FRONT:
				outline.append(point + BarArt.ART_ORIGIN)
		"lessons":
			for point: Vector2 in BarArt.CARD_FRONT:
				outline.append(point + BarArt.ART_ORIGIN + BarArt.CARD_OFFSET)
		"setup":
			outline = PackedVector2Array(LEDGER)
	bounds.position += ROOM_OFFSET
	button.place(bounds, outline)


func _schedule_fixture_guides() -> void:
	_refresh_fixture_guides.call_deferred()


func _refresh_fixture_guides() -> void:
	var active := get_viewport().gui_get_focus_owner() as FixtureButton
	for button: FixtureButton in _actions.values():
		if button.is_hovered():
			active = button
			break
	for button: FixtureButton in _actions.values():
		button.emphasized = button == active
		button.queue_redraw()


func set_primary_destination(title: String, description: String) -> void:
	var button: FixtureButton = _actions.get("play")
	if button != null:
		_start_inscription = "CONTINUE RUN" if title == "Continue" else "START RUN"
		_start_hint = description
		var display_name := "Continue Run" if title == "Continue" else "Start Run"
		button.set_destination(title, description, display_name)
		var edge: EdgePreview = _edge_actions["play"]
		edge.fixture_name = display_name
		edge.accessibility_name = "Show %s in the bar" % display_name
		edge.queue_redraw()
		_menu_fixtures.queue_redraw()


func set_portrait(enabled: bool, portrait_actions: VBoxContainer) -> void:
	if _portrait == enabled:
		return
	_portrait = enabled
	if enabled:
		logo_mount.scale = Vector2.ONE
	for id: String in _actions:
		var button: FixtureButton = _actions[id]
		button.portrait = enabled
		button.show()
		button.reparent(portrait_actions if enabled else navigation, false)
		button.custom_minimum_size.y = 62.0 if enabled else 0.0
		button.queue_redraw()
		if not enabled:
			_place_action(id, button)
	_fit_stage()


func restore_focus() -> void:
	if not is_visible_in_tree() or get_viewport().gui_get_focus_owner() != null:
		return
	var button: Button = _last_focus
	if button == null or not button.is_visible_in_tree() or button.disabled:
		button = _actions.get("play")
	if button != null and button.is_visible_in_tree() and not button.disabled:
		button.grab_focus()


func set_accessibility(reduce_motion: bool, high_contrast: bool, font_scale: float) -> void:
	_reduce_motion = reduce_motion
	_font_scale = font_scale
	_menu_fixtures.queue_redraw()
	for button: FixtureButton in _actions.values():
		button.high_contrast = high_contrast
		button.text_scale = font_scale
		button.queue_redraw()


class FixtureButton extends Button:
	var primary := false
	var emphasized := false
	var portrait := false
	var high_contrast := false
	var text_scale := 1.0
	var _title := ""
	var _description := ""
	var _outline := PackedVector2Array()

	func _ready() -> void:
		clip_text = true
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for style in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())
		for color in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
			add_theme_color_override(color, Color.TRANSPARENT)

	func set_destination(title: String, description: String, inscription := "") -> void:
		_title = title if inscription.is_empty() else inscription
		_description = description
		text = title.to_upper()
		accessibility_name = _title
		accessibility_description = description
		queue_redraw()

	func place(bounds: Rect2, outline: PackedVector2Array) -> void:
		position = bounds.position
		size = bounds.size
		_outline = PackedVector2Array()
		for point: Vector2 in outline:
			_outline.append(point + ROOM_OFFSET - position)
		queue_redraw()

	func _has_point(point: Vector2) -> bool:
		if portrait or _outline.is_empty():
			return Rect2(Vector2.ZERO, size).has_point(point)
		return Geometry2D.is_point_in_polygon(point, _outline)

	func _draw() -> void:
		if size.x <= 0.0 or size.y <= 0.0:
			return
		var accent := RoomGuide.tint(not disabled, emphasized, high_contrast)
		if portrait:
			var panel := Rect2(Vector2.ZERO, size)
			RoomGuide.draw_plate(self, panel, accent, 1.0 if emphasized else 0.18)
			_draw_caption(panel.grow(-10), 25 if primary else 21, 15, accent)
			return
		if primary:
			if emphasized:
				draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color("#e9ad71", 0.86), false, 2.0)
			return
		# Match the game's jade interaction marker. Only the inspected fixture
		# shows a caption, and the caption itself is outside the hit target.
		var marker := RoomGuide.place(Rect2(Vector2.ZERO, size), [], [], 28.0)
		if not _outline.is_empty():
			marker = Rect2(size * 0.5 - Vector2(14, 14), Vector2(28, 28))
		RoomGuide.draw(self, marker, not disabled, emphasized, high_contrast)
		if not emphasized:
			return
		var width := 274.0
		var caption := Rect2(-width * 0.5 + size.x * 0.5, -68.0, width, 60.0)
		var viewport_right := (get_viewport_rect().size.x - get_global_position().x) / get_global_transform().get_scale().x
		var viewport_left := -get_global_position().x / get_global_transform().get_scale().x
		caption.position.x = clampf(caption.position.x, viewport_left + 8.0, viewport_right - width - 8.0)
		RoomGuide.draw_plate(self, caption, accent, 0.72)
		_draw_caption(caption.grow(-9), 22, 18, accent)

	func _draw_caption(rect: Rect2, title_size: int, detail_size: int, accent: Color) -> void:
		_draw_line(_title, rect, rect.get_center().y - 9.0, title_size, Color.WHITE)
		_draw_line(_description, rect, rect.get_center().y + 12.0, detail_size, accent)

	func _draw_line(value: String, rect: Rect2, middle: float, base_size: int, color: Color) -> void:
		var font := get_theme_font("font")
		var font_size := roundi(float(base_size) * minf(text_scale, 1.22))
		var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if width > rect.size.x:
			font_size = maxi(10, floori(float(font_size) * rect.size.x / width))
		var baseline := middle + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		draw_string(font, Vector2(rect.position.x, roundf(baseline)), value,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, color)


class EdgePreview extends Button:
	var fixture_name := ""
	var paint_fixture: Callable
	var points_left := false

	func _ready() -> void:
		custom_minimum_size = EDGE_BOX_SIZE
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for style in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())

	func _draw() -> void:
		var emphasis := has_focus() or is_hovered()
		var accent := RoomGuide.tint(true, emphasis, VisualStyle.high_contrast_enabled)
		RoomGuide.draw_plate(self, Rect2(Vector2.ZERO, size), accent, 0.85 if emphasis else 0.42)
		var photo := Rect2(8, 6, 45, 45)
		draw_rect(photo, Color("#111822"))
		if paint_fixture.is_valid():
			paint_fixture.call(self, photo.grow(-2))
		var font := get_theme_font("font")
		var title_size := 15
		var title_width := size.x - 80.0
		var measured := font.get_string_size(fixture_name, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
		if measured > title_width:
			title_size = maxi(11, floori(title_size * title_width / measured))
		var baseline := size.y * 0.5 + (font.get_ascent(title_size) - font.get_descent(title_size)) * 0.5
		draw_string(font, Vector2(61, baseline), fixture_name, HORIZONTAL_ALIGNMENT_LEFT, title_width, title_size, Color.WHITE)
		var x := size.x - 12.0
		var direction := -1.0 if points_left else 1.0
		draw_polyline(PackedVector2Array([
			Vector2(x - 4.0 * direction, size.y * 0.5 - 5.0), Vector2(x + direction, size.y * 0.5),
			Vector2(x - 4.0 * direction, size.y * 0.5 + 5.0),
		]), accent, 2.0)
