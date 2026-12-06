extends VBoxContainer

signal stop_selected(index: int)

const INK := Color("#151d24")
const RAIL := Color("#455753")
const AMBER := Color("#ffcc76")
const PAPER := Color("#eee6d5")
const PRINT := Color("#25362f")
const MUTED := Color("#bdc9c0")

var route := ScrollContainer.new()
var stops := VBoxContainer.new()
var compact := VBoxContainer.new()
var booking := BoxContainer.new()
var settings := VBoxContainer.new()
var ticket := VBoxContainer.new()
var settings_button := Button.new()
var header := HBoxContainer.new()
var backdrop := TextureRect.new()
var exterior := TextureRect.new()
var destination := Label.new()
var subtitle := Label.new()
var current_art := ""
var active_index := -1


class StopButton extends Button:
	func _draw() -> void:
		var center := Vector2(16, size.y * 0.5)
		draw_line(Vector2(16, 0), Vector2(16, size.y), Color("#69877e"), 2)
		draw_circle(center, 6, Color("#ffd17d") if button_pressed else Color("#83988f"))
		if not button_pressed:
			draw_circle(center, 3, Color("#19222a"))


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	header.add_theme_constant_override("separation", 14)
	add_child(header)
	var bus := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/art/travel/back_alley_bar/bus_arrival.png")
	atlas.region = Rect2(16, 196, 1743, 555)
	bus.texture = atlas
	bus.custom_minimum_size = Vector2(84, 30)
	bus.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bus.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(bus)
	var nameplate := Label.new()
	nameplate.text = "Night Bus"
	nameplate.add_theme_font_size_override("font_size", 26)
	nameplate.add_theme_color_override("font_color", AMBER)
	header.add_child(nameplate)
	var heading := Label.new()
	heading.text = "Environment practice"
	heading.clip_text = true
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_color_override("font_color", MUTED)
	header.add_child(heading)
	add_child(compact)
	var station := HBoxContainer.new()
	station.size_flags_vertical = Control.SIZE_EXPAND_FILL
	station.add_theme_constant_override("separation", 14)
	add_child(station)
	route.name = "Route"
	route.follow_focus = true
	route.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	route.custom_minimum_size.x = 250
	station.add_child(route)
	stops.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stops.add_theme_constant_override("separation", 0)
	route.add_child(stops)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	station.add_child(scroll)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 0)
	scroll.add_child(right)
	var window := Panel.new()
	window.add_theme_stylebox_override("panel", VisualStyle.pixel_box(INK, RAIL, 1))
	window.custom_minimum_size.y = 128
	window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	window.clip_contents = true
	right.add_child(window)
	for image in [backdrop, exterior]:
		window.add_child(image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sign_panel := PanelContainer.new()
	sign_panel.add_theme_stylebox_override("panel", VisualStyle.pixel_box(INK, RAIL, 1))
	right.add_child(sign_panel)
	var sign_text := VBoxContainer.new()
	sign_text.add_theme_constant_override("separation", 0)
	sign_panel.add_child(sign_text)
	destination.add_theme_color_override("font_color", AMBER)
	destination.add_theme_font_size_override("font_size", 24)
	destination.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sign_text.add_child(destination)
	subtitle.add_theme_color_override("font_color", MUTED)
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sign_text.add_child(subtitle)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", VisualStyle.pixel_box(PAPER, Color("#b1ac98"), 1))
	right.add_child(paper)
	ticket.add_theme_constant_override("separation", 8)
	paper.add_child(ticket)
	ticket.add_child(booking)
	booking.add_theme_constant_override("separation", 10)
	settings_button.text = "Trip settings"
	settings_button.name = "TripSettings"
	settings_button.toggle_mode = true
	settings_button.custom_minimum_size.y = 40
	settings_button.toggled.connect(settings.set_visible)
	ticket.add_child(settings_button)
	settings.visible = false
	ticket.add_child(settings)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	var narrow := size.x < 800
	route.visible = not narrow
	compact.visible = narrow
	booking.vertical = size.x < 600


func fill_route(model: OptionButton) -> void:
	var group := ButtonGroup.new()
	for index in model.item_count:
		var stop := StopButton.new()
		stop.name = str(model.get_item_metadata(index))
		stop.text = model.get_item_text(index)
		stop.tooltip_text = stop.text
		stop.toggle_mode = true
		stop.button_group = group
		stop.clip_text = true
		stop.alignment = HORIZONTAL_ALIGNMENT_LEFT
		stop.custom_minimum_size.y = 44
		for state in ["normal", "pressed", "hover", "hover_pressed"]:
			var color := INK if state == "normal" else Color("#30443d")
			var style := VisualStyle.pixel_box(color, RAIL, 0)
			style.content_margin_left = 32
			stop.add_theme_stylebox_override(state, style)
		stop.add_theme_color_override("font_pressed_color", AMBER)
		stop.pressed.connect(func() -> void: stop_selected.emit(index))
		stops.add_child(stop)


func show_stop(model: OptionButton, description: String) -> void:
	active_index = model.selected
	if active_index < 0 or active_index >= stops.get_child_count():
		return
	var stop: Button = stops.get_child(active_index)
	stop.set_pressed_no_signal(true)
	if is_visible_in_tree() and route.visible:
		route.ensure_control_visible.call_deferred(stop)
	destination.text = model.get_item_text(active_index)
	subtitle.text = description
	subtitle.visible = not description.is_empty()
	var id := str(model.get_item_metadata(active_index))
	if id.begins_with("grand_casino_"):
		id = "grand_casino"
	if current_art == id:
		return
	current_art = id
	for part in ["backdrops", "exteriors"]:
		var path := "res://assets/art/travel/%s/%s.png" % [part, id]
		var target := backdrop if part == "backdrops" else exterior
		target.texture = load(path) if ResourceLoader.exists(path) else null
