extends HBoxContainer

const Card := preload("res://scripts/ui/city/map_venue_card.gd")
const PAGE_SIZE := 3

signal destination_requested(id: String)
signal overview_requested(whole_city: bool)
signal page_changed

var destinations: Array[Button] = []
var routes := Button.new()
var full := Button.new()
var orbit := OrbitButton.new()
var closer := Button.new()
var farther := Button.new()
var more := Button.new()
var empty := Label.new()
var options: Array[Dictionary] = []
var page := 0
var city
var selected := ""
var drawn_angles := Vector2.INF


class Destination extends Button:
	var venue := ""
	var label := ""
	var quote := ""
	var symbol: Texture2D
	var active := false
	var emphasis := Card.surface(Color("#193b59"), Color("#7ac7ff"), 5, 0, 0)

	func bind(node: Dictionary, icon_texture: Texture2D, selected: String) -> void:
		venue = node.id
		label = node.get("label", venue)
		var method: String = {"bus": "Bus", "taxi": "Taxi"}.get(node.city_method, node.travel_method)
		quote = "%s  ·  %d min  ·  $%d" % [method, node.travel_minutes, node.cost]
		symbol = icon_texture
		active = venue == selected
		accessibility_name = "%s, %s" % [label, quote]
		tooltip_text = accessibility_name
		set_meta("node_id", venue)
		queue_redraw()

	func _draw() -> void:
		var accent := Color("#7ac7ff") if active else Color("#ffca73")
		if active:
			draw_style_box(emphasis, Rect2(Vector2.ONE * 2, size - Vector2.ONE * 4))
			draw_rect(Rect2(8, size.y - 5, size.x - 16, 3), accent)
		var font := get_theme_font("font")
		var left := 10.0
		var mid := size.y * 0.5
		var text_width := maxf(font.get_string_size(quote, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x,
				font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
		if symbol and size.x >= text_width + 65:
			var pin := Vector2(29, mid)
			draw_circle(pin, 19, Color("#0a1524"))
			draw_circle(pin, 18, accent, false, 2, true)
			draw_texture_rect(symbol, Rect2(pin - Vector2.ONE * 13, Vector2.ONE * 26), false)
			left = 56
		var width := size.x - left - 8
		var title_size := 17
		while title_size > 12 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > width:
			title_size -= 1
		draw_string(font, Vector2(left, mid - 3), label, HORIZONTAL_ALIGNMENT_LEFT, width, title_size, Card.PAPER)
		var quote_size := 14 if font.get_string_size(quote, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x <= width else 12
		draw_string(font, Vector2(left, mid + 17), quote, HORIZONTAL_ALIGNMENT_LEFT, width, quote_size, accent)


class OrbitButton extends Button:
	var map
	var origin := Vector2.ZERO
	var angles := Vector2.ZERO
	var turning := false
	var tracking := false

	func _init() -> void:
		custom_minimum_size = Vector2(104, 64)
		accessibility_name = "Rotate and tilt map. Activate to reset angle."
		tooltip_text = "Drag sideways to rotate and up or down to tilt. Tap to reset."
		button_down.connect(_begin)
		button_up.connect(_end)
		pressed.connect(_reset)
		visibility_changed.connect(_end)

	func _begin() -> void:
		tracking = true
		angles = map.view_angles()
		turning = false

	func _gui_input(event: InputEvent) -> void:
		# Touch also sends a captured left-button drag on this control.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			origin = event.position
		if event is InputEventMouseMotion and tracking and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var delta: Vector2 = event.position - origin
			if turning or delta.length() >= 4:
				turning = true
				map.orbit_from(angles, delta)
				accept_event()

	func _end() -> void:
		tracking = false
		if turning and is_instance_valid(map):
			map.finish_orbit()

	func _reset() -> void:
		if not turning:
			map.adjust_view(5)

	func _draw() -> void:
		if not is_instance_valid(map):
			return
		var center := Vector2(size.x * 0.5, 24)
		var axes: Basis = map.camera_axes().inverse()
		# Project the three visible cube faces in the same basis as the map.
		for i in 3:
			var normal := axes[i]
			if absf(normal.z) < 0.001:
				continue
			var points := PackedVector2Array()
			for corner: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
				var v: Vector3 = normal * signf(normal.z) + axes[(i+1)%3] * corner.x + axes[(i+2)%3] * corner.y
				points.append(center + Vector2(v.x,-v.y) * 11)
			draw_colored_polygon(points, [Color("#2b6596"), Color("#86d2ed"), Color("#405477")][i])
			points.append(points[0])
			draw_polyline(points, Card.PAPER, 1.1, true)
		var north := axes * Vector3.FORWARD
		var up := axes * Vector3.UP
		var tip := center + Vector2(up.x,-up.y)*11
		var direction := Vector2(north.x, -north.y)
		var right := Vector2(axes.x.x, -axes.x.y)
		draw_colored_polygon(PackedVector2Array([tip + direction * 10, tip - direction * 4 + right * 5,
				tip - direction * 4 - right * 5]), Card.INK)
		for side in [-1, 1]:
			var edge := center + Vector2(32 * side, 0)
			draw_polyline(PackedVector2Array([edge+Vector2(-5*side,-5), edge, edge+Vector2(-5*side,5)]), Card.BLUE, 2, true)
		draw_string(get_theme_font("font"), Vector2(0, size.y-8), "Drag to rotate", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Card.PAPER)


func _init() -> void:
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	for i in PAGE_SIZE:
		var button := Destination.new()
		Card.style_button(button)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 64)
		button.pressed.connect(_select.bind(button))
		add_child(button)
		destinations.append(button)
	empty.text = "No routes available"
	empty.size_flags_horizontal = SIZE_EXPAND_FILL
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.add_theme_color_override("font_color", Card.MUTED)
	add_child(empty)
	_configure(more, "›", "Show more destinations", _next_page)
	_configure(full, "Full city", "Zoom out to the whole city", overview_requested.emit.bind(true))
	_configure(routes, "Routes", "Fit your location and current travel options", overview_requested.emit.bind(false))
	for button: Button in [full, routes]:
		for state in ["normal", "pressed", "hover", "disabled"]:
			button.get_theme_stylebox(state).content_margin_top = 31
		button.draw.connect(_draw_view_icon.bind(button))
	add_child(orbit)
	Card.style_button(orbit)
	orbit.mouse_default_cursor_shape = CURSOR_DRAG
	var zoom := VBoxContainer.new()
	zoom.add_theme_constant_override("separation", 2)
	add_child(zoom)
	_configure(closer, "+", "Zoom in", _zoom.bind(1), zoom)
	_configure(farther, "−", "Zoom out", _zoom.bind(-1), zoom)


func _configure(button: Button, caption: String, hint: String, action: Callable, parent: Control = self) -> void:
	button.text = caption
	button.tooltip_text = hint
	button.accessibility_name = hint
	button.pressed.connect(action)
	parent.add_child(button)
	Card.style_button(button)
	if parent != self:
		button.add_theme_font_size_override("font_size", 19)
		button.custom_minimum_size.x = 44
		button.size_flags_vertical = SIZE_EXPAND_FILL


func _draw_view_icon(button: Button) -> void:
	var mid := Vector2(roundf(button.size.x * 0.5), 22)
	var ink := Card.BLUE
	if button == full:
		for corner: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
			var edge := mid + corner * Vector2(12,9)
			button.draw_polyline(PackedVector2Array([edge - Vector2(6*corner.x,0), edge, edge - Vector2(0,6*corner.y)]), ink, 2)
		button.draw_circle(mid, 3, ink, true, -1, true)
	else:
		var start := mid + Vector2(-10, 7)
		var end := mid - Vector2(-10, 7)
		button.draw_polyline(PackedVector2Array([start, start + Vector2(10,0), end - Vector2(10,0), end]), ink, 2)
		button.draw_circle(start, 4, Color("#69ffda"), true, -1, true)
		button.draw_circle(end, 4, Color("#ffca73"), true, -1, true)


func _zoom(step: int) -> void:
	city.zoom_map(step)


func _select(button: Destination) -> void:
	destination_requested.emit(button.venue)


func bind_map(layer: Control) -> void:
	city = layer
	if not layer.has_method("camera_axes"):
		# The flat map supports destinations and zoom, but has no 3D camera.
		orbit.hide()
		full.hide()
		routes.hide()
		return
	orbit.map = layer
	layer.layout_changed.connect(_sync_view)


func _sync_view() -> void:
	if not visible or orbit.map == null:
		return
	var angles := Vector2(city.tilt, city.bearing)
	if drawn_angles != angles:
		drawn_angles = angles
		orbit.queue_redraw()
	for button: Button in [routes, full]:
		var active: bool = city.overview_active if button == routes else city.whole_city_active
		if button.get_meta("active", false) != active:
			button.set_meta("active", active)
			button.add_theme_stylebox_override("normal", Card.surface(Color("#1e425b") if active else Color("#1b2b3c"),
					Card.BLUE if active else Card.EDGE, 5, 12, 5))
			button.get_theme_stylebox("normal").content_margin_top = 31


func refresh(snapshot: Dictionary) -> void:
	visible = snapshot.has("city_seed")
	if not visible:
		return
	var next: Array[Dictionary] = []
	for node: Dictionary in snapshot.nodes:
		if node.id == snapshot.current_node_id or not node.get("travel_enabled", false):
			continue
		next.append(node)
	var selection: String = snapshot.get("selected_node_id", "")
	if next != options:
		page = 0
	if selection != selected or next != options:
		for index in next.size():
			if next[index].id == selection:
				page = index / PAGE_SIZE
	options = next
	selected = selection
	_show_page()
	_sync_view()


func _next_page() -> void:
	page = 0 if (page + 1) * PAGE_SIZE >= options.size() else page + 1
	_show_page()
	page_changed.emit()


func _show_page() -> void:
	more.visible = options.size() > PAGE_SIZE
	empty.visible = options.is_empty()
	for i in PAGE_SIZE:
		var index := page * PAGE_SIZE + i
		var button: Destination = destinations[i]
		button.visible = index < options.size()
		if button.visible:
			var node := options[index]
			button.bind(node, city._texture_for_node(node), selected)


func focus_controls() -> Array[Control]:
	var result: Array[Control] = []
	if is_visible_in_tree():
		for button in destinations + [more, full, routes, orbit, closer, farther]:
			if button.visible:
				result.append(button)
	return result
