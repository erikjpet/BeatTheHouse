extends RefCounted
## Travel signs, event props and scenario markers.

const IconSpriteRendererScript := preload("res://scripts/ui/icon_sprite_renderer.gd")
const RoomObjects := preload("res://scripts/ui/pixel_scene/room_objects.gd")
const C_POLICE_BLUE := Color("#1f64ff")

var canvas: PixelSceneCanvas
var ink: PaintLayers
var _scenario_route_arrow_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _scenario_vehicle_canopy_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _scenario_hazard_fill_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _scenario_hazard_outline_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _init(target: PixelSceneCanvas) -> void:
	canvas = target
	ink = target.ink


func draw_travel_prop(rect: Rect2, object_data: Dictionary, selected: bool) -> void:
	var accent := VisualStyle.YELLOW if selected else VisualStyle.ORANGE
	canvas._draw_interactable_light(rect, accent, selected)
	var prop := str(object_data.get("prop", "arrow"))
	match prop:
		"door":
			_draw_travel_door(rect, accent)
		"bus_stop":
			_draw_travel_bus_stop(rect, accent)
		"payphone":
			_draw_travel_payphone(rect, accent)
		"ride":
			_draw_travel_ride(rect, accent)
		_:
			_draw_travel_arrow(rect, accent)
	var travel_icon := canvas._centered_icon_rect(rect, 30.0, Vector2(rect.size.x * 0.22, -rect.size.y * 0.20))
	var travel_icon_texture := canvas._texture_for_icon_sprite(object_data.get("icon_sprite", {}), object_data, accent, 30)
	if travel_icon_texture != null:
		ink.draw_texture_rect(travel_icon_texture, travel_icon, false)
	else:
		IconSpriteRendererScript.draw_canvas(ink, object_data.get("icon_sprite", {}), travel_icon, accent)


func _draw_travel_door(rect: Rect2, accent: Color) -> void:
	var door := Rect2(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.10), Vector2(rect.size.x * 0.34, rect.size.y * 0.72))
	ink.draw_rect(door, VisualStyle.SHADOW)
	ink.draw_rect(Rect2(door.position + Vector2(4, 4), door.size - Vector2(8, 4)), Color("#171735"))
	ink.draw_rect(Rect2(door.position + Vector2(door.size.x - 9, door.size.y * 0.48), Vector2(4, 4)), VisualStyle.YELLOW)
	ink.draw_line(door.position + Vector2(door.size.x, 8), door.position + Vector2(door.size.x + rect.size.x * 0.18, 0), accent, 2)
	ink.draw_line(door.position + Vector2(door.size.x, door.size.y - 8), door.position + Vector2(door.size.x + rect.size.x * 0.18, door.size.y), accent.darkened(0.1), 2)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.82), Vector2(rect.size.x * 0.60, 5)), Color(accent.r, accent.g, accent.b, 0.35))


func _draw_travel_bus_stop(rect: Rect2, accent: Color) -> void:
	var pole_x := rect.position.x + rect.size.x * 0.30
	ink.draw_line(Vector2(pole_x, rect.position.y + rect.size.y * 0.18), Vector2(pole_x, rect.position.y + rect.size.y * 0.86), VisualStyle.SHADOW, 4)
	ink.draw_rect(Rect2(pole_x - 14, rect.position.y + rect.size.y * 0.16, 28, 18), accent)
	canvas._neon_text("BUS", Vector2(pole_x - 13, rect.position.y + rect.size.y * 0.31), 9, VisualStyle.DARK)
	var bus := Rect2(rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.42), Vector2(rect.size.x * 0.44, rect.size.y * 0.25))
	ink.draw_rect(bus, Color("#14233f"))
	ink.draw_rect(Rect2(bus.position + Vector2(5, 4), Vector2(bus.size.x - 10, 8)), VisualStyle.CYAN)
	ink.draw_circle(bus.position + Vector2(10, bus.size.y + 2), 4, VisualStyle.PINK)
	ink.draw_circle(bus.position + Vector2(bus.size.x - 10, bus.size.y + 2), 4, VisualStyle.PINK)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.86), Vector2(rect.size.x * 0.68, 4)), Color(accent.r, accent.g, accent.b, 0.26))


func _draw_travel_payphone(rect: Rect2, accent: Color) -> void:
	var booth := Rect2(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.12), Vector2(rect.size.x * 0.34, rect.size.y * 0.70))
	ink.draw_rect(booth, Color("#101028"))
	ink.draw_rect(Rect2(booth.position + Vector2(4, 4), Vector2(booth.size.x - 8, booth.size.y * 0.30)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.42))
	ink.draw_rect(Rect2(booth.position + Vector2(booth.size.x * 0.28, booth.size.y * 0.42), Vector2(booth.size.x * 0.44, booth.size.y * 0.22)), VisualStyle.SHADOW)
	for i in range(3):
		for j in range(2):
			ink.draw_rect(Rect2(booth.position + Vector2(booth.size.x * 0.30 + i * 6, booth.size.y * 0.70 + j * 6), Vector2(3, 3)), accent)
	ink.draw_line(booth.position + Vector2(booth.size.x * 0.74, booth.size.y * 0.44), booth.position + Vector2(booth.size.x + 10, booth.size.y * 0.28), VisualStyle.YELLOW, 2)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.84), Vector2(rect.size.x * 0.56, 4)), Color(accent.r, accent.g, accent.b, 0.26))


func _draw_travel_ride(rect: Rect2, accent: Color) -> void:
	var car := Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.50), Vector2(rect.size.x * 0.64, rect.size.y * 0.22))
	ink.draw_rect(car, Color("#241024"))
	ink.draw_rect(Rect2(car.position + Vector2(car.size.x * 0.22, -car.size.y * 0.42), Vector2(car.size.x * 0.36, car.size.y * 0.44)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.30))
	ink.draw_circle(car.position + Vector2(car.size.x * 0.20, car.size.y + 2), 5, VisualStyle.YELLOW)
	ink.draw_circle(car.position + Vector2(car.size.x * 0.78, car.size.y + 2), 5, VisualStyle.YELLOW)
	canvas._silhouette(rect.position + Vector2(rect.size.x * 0.72, rect.size.y * 0.56), 0.32, VisualStyle.SHADOW)
	ink.draw_line(rect.position + Vector2(rect.size.x * 0.70, rect.size.y * 0.38), rect.position + Vector2(rect.size.x * 0.86, rect.size.y * 0.24), accent, 3)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.84), Vector2(rect.size.x * 0.64, 4)), Color(accent.r, accent.g, accent.b, 0.26))


func travel_arrow_center(rect: Rect2) -> Vector2:
	return rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.72 - 20.0)


func _draw_travel_arrow(rect: Rect2, accent: Color) -> void:
	var center := travel_arrow_center(rect)
	var base := center + Vector2(0, 20)
	ink.draw_line(base + Vector2(-32, 18), base + Vector2(-32, -18), VisualStyle.SHADOW, 4)
	ink.draw_line(base + Vector2(32, 18), base + Vector2(32, -18), VisualStyle.SHADOW, 4)
	ink.draw_line(center + Vector2(-40, 0), center + Vector2(40, 0), accent, 5)
	ink.draw_line(center + Vector2(40, 0), center + Vector2(26, -14), accent, 5)
	ink.draw_line(center + Vector2(40, 0), center + Vector2(26, 14), accent, 5)
	ink.draw_line(base + Vector2(-26, 2), base + Vector2(20, -10), VisualStyle.CYAN, 3)


func draw_public_prop_state_marker(rect: Rect2, object_data: Dictionary) -> void:
	var variant := str(object_data.get("prop_state_variant", ""))
	if variant.is_empty():
		return
	var fingerprint := str(object_data.get("prop_state_pattern", ""))
	var marker_color := VisualStyle.CYAN
	match int(object_data.get("prop_state_color_index", 0)):
		1: marker_color = VisualStyle.YELLOW
		2: marker_color = VisualStyle.PINK
		3: marker_color = VisualStyle.TEAL
	var rail := Rect2(rect.position + Vector2(5.0, rect.size.y - 7.0), Vector2(maxf(1.0, rect.size.x - 10.0), 3.0))
	ink.draw_rect(rail, Color(0.02, 0.02, 0.05, 0.72))
	for column in range(mini(10, fingerprint.length())):
		var code := fingerprint.unicode_at(column)
		var nibble := code - 48 if code <= 57 else code - 87
		for bit in range(4):
			var bit_rect := Rect2(rail.position + Vector2(2.0 + float(column) * 4.5, float(bit) * 0.75), Vector2(3.0, 0.65))
			if (nibble & (1 << bit)) != 0:
				ink.draw_rect(bit_rect, marker_color)
			else:
				ink.draw_rect(bit_rect, Color(marker_color.r, marker_color.g, marker_color.b, 0.18), false, 1.0)
	ink.draw_line(rect.position + Vector2(3.0, rect.size.y - 10.0), rect.position + Vector2(3.0, rect.size.y - 2.0), marker_color, 2.0)
	ink.draw_line(rect.end - Vector2(3.0, 10.0), rect.end - Vector2(3.0, 2.0), marker_color, 2.0)


# The tab envelopes occupy the slot immediately above this freestanding
# rail. Use the full height of its slot so the papers rest on the wood.
func draw_order_rail(rect: Rect2, object_data: Dictionary) -> void:
	var origin := rect.position.round()
	var width := rect.size.x
	var leg_height := rect.size.y - 18.0
	for x in [8.0, width - 15.0]:
		var leg := origin + Vector2(x, 9)
		ink.draw_rect(Rect2(leg, Vector2(7, leg_height)), Color("#291d2d"))
		ink.draw_rect(Rect2(leg + Vector2(1, 0), Vector2(3, leg_height - 4)), Color("#64404a"))
		ink.draw_rect(Rect2(leg + Vector2(0, leg_height - 4), Vector2(7, 2)), Color("#b8895f"))
	ink.draw_rect(Rect2(origin + Vector2(5, 6), Vector2(width - 10, 22)), Color("#472938"))
	ink.draw_rect(Rect2(origin + Vector2(9, 11), Vector2(width - 18, 13)), Color("#683c45"))
	ink.draw_rect(Rect2(origin, Vector2(width, 8)), Color("#975e45"))
	ink.draw_rect(Rect2(origin, Vector2(width, 3)), Color("#ba8762"))
	ink.draw_rect(Rect2(origin + Vector2(0, 7), Vector2(width, 2)), Color("#301d2a"))
	ink.draw_string(ink.get_theme_default_font(), origin + Vector2(9, 21), "ORDERS", HORIZONTAL_ALIGNMENT_CENTER, width - 18, 9, Color("#f3cf91"))
	if not str(object_data.get("state", "")).is_empty():
		draw_public_prop_state_marker(rect, object_data)


# The rear hall already has a door in the room art. Mount the scenario's
# directional sign below its plaque and leave the handle in view.
func draw_bar_exit(rect: Rect2, object_data: Dictionary, selected: bool) -> void:
	var sign := Rect2((rect.get_center() - Vector2(23, 9)).round(), Vector2(46, 18))
	var brass := Color("#ffdfa0") if selected else Color("#d2a968")
	ink.draw_rect(sign, Color("#321d2c"))
	ink.draw_rect(sign.grow(-1), brass)
	ink.draw_rect(sign.grow(-2), Color("#164347"))
	ink.draw_string(ink.get_theme_default_font(), sign.position + Vector2(4, 12), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, 24, 9, brass)
	var point := sign.position + Vector2(31, 8)
	ink.draw_rect(Rect2(point, Vector2(10, 2)), brass)
	for i in 4:
		ink.draw_rect(Rect2(point + Vector2(5 + i, i - 3), Vector2(2, 8 - i * 2)), brass)
	if not str(object_data.get("state", "")).is_empty():
		draw_public_prop_state_marker(Rect2(sign.position, Vector2(sign.size.x, 28)), object_data)


func draw_event_prop(rect: Rect2, object_data: Dictionary, selected: bool) -> void:
	var prop := str(object_data.get("prop", "")).strip_edges()
	if prop.is_empty():
		prop = RoomObjects.fallback_event_prop(str(object_data.get("visual_key", "")), str(object_data.get("icon_key", "")), str(object_data.get("state", "")))
	var accent := _event_prop_accent(prop, selected)
	canvas._draw_interactable_light(rect, accent, selected)
	match prop:
		"clerk_counter", "clerk_talk":
			_draw_event_clerk_prop(rect, accent, prop == "clerk_talk")
		"paper_note":
			_draw_event_paper_prop(rect, accent)
		"trunk_offer":
			_draw_event_trunk_prop(rect, accent)
		"motel_door", "side_door":
			_draw_event_door_prop(rect, accent, prop == "motel_door")
		"jammed_machine":
			_draw_event_machine_prop(rect, accent)
		"security_exit":
			_draw_event_security_prop(rect, accent)
		"security_camera":
			_draw_event_camera_prop(rect, accent)
		"pit_boss":
			_draw_event_patron_prop(rect, accent, 0.72, true)
		"casino_host":
			_draw_event_host_prop(rect, accent)
		"rowdy_patron":
			_draw_event_patron_prop(rect, accent, 0.64, false, true)
		"payphone", "counter_phone":
			_draw_travel_payphone(rect, accent)
		"room_barrier":
			_draw_scenario_barrier_prop(rect, accent)
		"room_seating":
			_draw_scenario_seating_prop(rect, accent)
		"room_signal":
			_draw_scenario_signal_prop(rect, accent)
		"room_refreshment":
			_draw_scenario_refreshment_prop(rect, accent)
		"room_surface":
			_draw_scenario_surface_prop(rect, accent)
		"room_fixture":
			_draw_scenario_fixture_prop(rect, accent)
		"room_trace":
			_draw_scenario_trace_prop(rect, accent)
		"room_route":
			_draw_scenario_route_prop(rect, accent)
		"room_storage":
			_draw_scenario_storage_prop(rect, accent)
		"room_display":
			_draw_scenario_display_prop(rect, accent)
		"room_vehicle":
			_draw_scenario_vehicle_prop(rect, accent)
		"room_hazard":
			_draw_scenario_hazard_prop(rect, accent)
		_:
			_draw_event_patron_prop(rect, accent)
	if selected:
		var icon_texture := canvas._object_icon_texture(object_data)
		if icon_texture != null:
			canvas._draw_live_texture_icon(icon_texture, _event_icon_rect(rect, prop), object_data, accent, true, bool(object_data.get("disabled", false)))


func _event_prop_accent(prop: String, selected: bool) -> Color:
	if selected:
		return VisualStyle.YELLOW
	if prop in ["security_exit", "security_camera", "pit_boss", "jammed_machine"]:
		return VisualStyle.PINK
	if prop in ["paper_note", "side_door", "motel_door", "payphone", "counter_phone"]:
		return VisualStyle.ORANGE
	return VisualStyle.PURPLE_2


func _event_icon_rect(rect: Rect2, prop: String) -> Rect2:
	match prop:
		"paper_note":
			return canvas._centered_icon_rect(rect, 32.0, Vector2(18, -14))
		"security_camera":
			return canvas._centered_icon_rect(rect, 30.0, Vector2(20, 10))
		"motel_door", "side_door":
			return canvas._centered_icon_rect(rect, 30.0, Vector2(22, -10))
		"jammed_machine":
			return canvas._centered_icon_rect(rect, 30.0, Vector2(22, -18))
		"payphone", "counter_phone":
			return canvas._centered_icon_rect(rect, 26.0, Vector2(24, -10))
	return canvas._centered_icon_rect(rect, 34.0, Vector2(24, -18))


func _draw_scenario_barrier_prop(rect: Rect2, accent: Color) -> void:
	var floor_y := rect.position.y + rect.size.y * 0.78
	for x_ratio in [0.22, 0.78]:
		var x: float = rect.position.x + rect.size.x * float(x_ratio)
		ink.draw_line(Vector2(x, floor_y), Vector2(x, rect.position.y + rect.size.y * 0.30), VisualStyle.SHADOW, 5)
		ink.draw_circle(Vector2(x, rect.position.y + rect.size.y * 0.27), 4, accent)
	ink.draw_line(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.44), rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.58), accent, 4)
	ink.draw_line(Vector2(rect.position.x + rect.size.x * 0.16, floor_y), Vector2(rect.position.x + rect.size.x * 0.84, floor_y), Color(accent.r, accent.g, accent.b, 0.28), 3)


func _draw_scenario_seating_prop(rect: Rect2, accent: Color) -> void:
	for x_ratio in [0.28, 0.62]:
		var chair: Rect2 = Rect2(rect.position + Vector2(rect.size.x * float(x_ratio), rect.size.y * 0.34), Vector2(rect.size.x * 0.22, rect.size.y * 0.30))
		ink.draw_rect(chair, Color("#281a31"))
		ink.draw_rect(chair, accent, false, 2)
		ink.draw_line(chair.position + Vector2(2, chair.size.y), chair.position + Vector2(0, chair.size.y + rect.size.y * 0.20), VisualStyle.SHADOW, 3)
		ink.draw_line(chair.end - Vector2(2, 0), chair.end + Vector2(0, rect.size.y * 0.20), VisualStyle.SHADOW, 3)


func _draw_scenario_signal_prop(rect: Rect2, accent: Color) -> void:
	var center := rect.get_center()
	ink.draw_line(center + Vector2(0, rect.size.y * 0.35), center - Vector2(0, rect.size.y * 0.12), VisualStyle.SHADOW, 5)
	ink.draw_circle(center - Vector2(0, rect.size.y * 0.22), minf(rect.size.x, rect.size.y) * 0.16, accent)
	for radius in [0.25, 0.34]:
		ink.draw_arc(center - Vector2(0, rect.size.y * 0.22), minf(rect.size.x, rect.size.y) * radius, PI * 1.12, PI * 1.88, 12, Color(accent.r, accent.g, accent.b, 0.42), 2)


func _draw_scenario_refreshment_prop(rect: Rect2, accent: Color) -> void:
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.70), Vector2(rect.size.x * 0.76, 5)), VisualStyle.SHADOW)
	for index in range(3):
		var bottle := Rect2(rect.position + Vector2(rect.size.x * (0.25 + index * 0.20), rect.size.y * (0.30 + (index % 2) * 0.08)), Vector2(8, rect.size.y * 0.34))
		ink.draw_rect(bottle, accent.darkened(float(index) * 0.10))
		ink.draw_rect(Rect2(bottle.position + Vector2(2, -5), Vector2(4, 6)), VisualStyle.YELLOW)


func _draw_scenario_surface_prop(rect: Rect2, accent: Color) -> void:
	var top := Rect2(rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.50), Vector2(rect.size.x * 0.84, rect.size.y * 0.18))
	ink.draw_rect(top, Color("#34213a"))
	ink.draw_rect(top, accent, false, 2)
	ink.draw_line(top.position + Vector2(top.size.x * 0.16, top.size.y), top.position + Vector2(top.size.x * 0.12, rect.size.y * 0.42), VisualStyle.SHADOW, 4)
	ink.draw_line(top.position + Vector2(top.size.x * 0.84, top.size.y), top.position + Vector2(top.size.x * 0.88, rect.size.y * 0.42), VisualStyle.SHADOW, 4)


func _draw_scenario_fixture_prop(rect: Rect2, accent: Color) -> void:
	var fixture := Rect2(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.28), Vector2(rect.size.x * 0.56, rect.size.y * 0.46))
	ink.draw_rect(fixture, Color("#19172b"))
	ink.draw_rect(fixture, accent, false, 2)
	ink.draw_line(fixture.position + Vector2(5, fixture.size.y * 0.34), fixture.end - Vector2(5, fixture.size.y * 0.66), Color(accent.r, accent.g, accent.b, 0.45), 2)
	ink.draw_line(fixture.position + Vector2(5, fixture.size.y * 0.66), fixture.end - Vector2(5, fixture.size.y * 0.34), Color(accent.r, accent.g, accent.b, 0.45), 2)


func _draw_scenario_trace_prop(rect: Rect2, accent: Color) -> void:
	var baseline := rect.position.y + rect.size.y * 0.72
	ink.draw_line(Vector2(rect.position.x + rect.size.x * 0.12, baseline), Vector2(rect.end.x - rect.size.x * 0.12, baseline), Color(accent.r, accent.g, accent.b, 0.35), 2)
	for index in range(4):
		var center := rect.position + Vector2(rect.size.x * (0.20 + float(index) * 0.19), rect.size.y * (0.38 + float(index % 2) * 0.16))
		ink.draw_circle(center, 4.0 + float(index % 2), accent.darkened(float(index) * 0.08))
		ink.draw_line(center + Vector2(-5, 7), center + Vector2(6, 10), VisualStyle.SHADOW, 2)


func _draw_scenario_route_prop(rect: Rect2, accent: Color) -> void:
	var start := rect.position + Vector2(rect.size.x * 0.14, rect.size.y * 0.68)
	var finish := rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.32)
	ink.draw_dashed_line(start, finish, accent, 3.0, 7.0, true)
	_scenario_route_arrow_points[0] = finish
	_scenario_route_arrow_points[1] = finish + Vector2(-10, -1)
	_scenario_route_arrow_points[2] = finish + Vector2(-3, 9)
	ink.draw_colored_polygon(_scenario_route_arrow_points, accent)


func _draw_scenario_storage_prop(rect: Rect2, accent: Color) -> void:
	var frame := Rect2(rect.position + Vector2(rect.size.x * 0.14, rect.size.y * 0.24), Vector2(rect.size.x * 0.72, rect.size.y * 0.54))
	ink.draw_rect(frame, Color("#21182d"))
	ink.draw_rect(frame, accent, false, 2)
	for y_ratio in [0.34, 0.66]:
		ink.draw_line(Vector2(frame.position.x + 3, frame.position.y + frame.size.y * float(y_ratio)), Vector2(frame.end.x - 3, frame.position.y + frame.size.y * float(y_ratio)), accent.darkened(0.22), 2)


func _draw_scenario_display_prop(rect: Rect2, accent: Color) -> void:
	var board := Rect2(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.18), Vector2(rect.size.x * 0.76, rect.size.y * 0.55))
	ink.draw_rect(board, Color("#161b2d"))
	ink.draw_rect(board, accent, false, 2)
	for index in range(3):
		var y := board.position.y + board.size.y * (0.25 + float(index) * 0.23)
		ink.draw_line(Vector2(board.position.x + 7, y), Vector2(board.end.x - 7 - index * 5, y), accent.lightened(0.10), 2)
	ink.draw_line(board.get_center() + Vector2(0, board.size.y * 0.50), board.get_center() + Vector2(0, board.size.y * 0.72), VisualStyle.SHADOW, 4)


func _draw_scenario_vehicle_prop(rect: Rect2, accent: Color) -> void:
	var body := Rect2(rect.position + Vector2(rect.size.x * 0.10, rect.size.y * 0.40), Vector2(rect.size.x * 0.80, rect.size.y * 0.30))
	ink.draw_rect(body, accent.darkened(0.50))
	ink.draw_rect(body, accent, false, 2)
	_scenario_vehicle_canopy_points[0] = body.position + Vector2(body.size.x * 0.22, 0)
	_scenario_vehicle_canopy_points[1] = body.position + Vector2(body.size.x * 0.38, -rect.size.y * 0.18)
	_scenario_vehicle_canopy_points[2] = body.position + Vector2(body.size.x * 0.68, -rect.size.y * 0.18)
	_scenario_vehicle_canopy_points[3] = body.position + Vector2(body.size.x * 0.82, 0)
	ink.draw_colored_polygon(_scenario_vehicle_canopy_points, accent.darkened(0.36))
	ink.draw_circle(body.position + Vector2(body.size.x * 0.24, body.size.y), 5, VisualStyle.SHADOW)
	ink.draw_circle(body.position + Vector2(body.size.x * 0.76, body.size.y), 5, VisualStyle.SHADOW)


func _draw_scenario_hazard_prop(rect: Rect2, accent: Color) -> void:
	var center := rect.get_center()
	_scenario_hazard_fill_points[0] = center + Vector2(0, -rect.size.y * 0.32)
	_scenario_hazard_fill_points[1] = center + Vector2(rect.size.x * 0.34, rect.size.y * 0.28)
	_scenario_hazard_fill_points[2] = center + Vector2(-rect.size.x * 0.34, rect.size.y * 0.28)
	_scenario_hazard_outline_points[0] = _scenario_hazard_fill_points[0]
	_scenario_hazard_outline_points[1] = _scenario_hazard_fill_points[1]
	_scenario_hazard_outline_points[2] = _scenario_hazard_fill_points[2]
	_scenario_hazard_outline_points[3] = _scenario_hazard_fill_points[0]
	ink.draw_colored_polygon(_scenario_hazard_fill_points, accent.darkened(0.42))
	ink.draw_polyline(_scenario_hazard_outline_points, accent, 2)
	canvas._neon_text("!", center + Vector2(-4, 8), 16, VisualStyle.WHITE)


func _draw_event_clerk_prop(rect: Rect2, accent: Color, talking: bool) -> void:
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.58), Vector2(rect.size.x * 0.84, rect.size.y * 0.18)), Color("#241327"))
	ink.draw_line(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.61), rect.position + Vector2(rect.size.x * 0.88, rect.size.y * 0.61), accent, 3)
	canvas._silhouette(rect.position + Vector2(rect.size.x * 0.38, rect.size.y * 0.64), 0.44, VisualStyle.SHADOW)
	if talking:
		_draw_event_speech_bubble(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.20), accent)
	else:
		ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.56, rect.size.y * 0.30), Vector2(32, 18)), VisualStyle.YELLOW)
		ink.draw_line(rect.position + Vector2(rect.size.x * 0.59, rect.size.y * 0.40), rect.position + Vector2(rect.size.x * 0.79, rect.size.y * 0.33), VisualStyle.PINK, 2)


func _draw_event_paper_prop(rect: Rect2, accent: Color) -> void:
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.16, rect.size.y * 0.66), Vector2(rect.size.x * 0.68, 5)), Color(accent.r, accent.g, accent.b, 0.32))
	var paper := Rect2(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.22), Vector2(rect.size.x * 0.34, rect.size.y * 0.42))
	ink.draw_rect(paper, VisualStyle.SOFT)
	ink.draw_rect(paper, accent, false, 2)
	for i in range(3):
		ink.draw_line(paper.position + Vector2(6, 9 + i * 8), paper.position + Vector2(paper.size.x - 7, 9 + i * 8), Color(0.0, 0.0, 0.0, 0.34), 1)
	ink.draw_line(paper.position + Vector2(paper.size.x * 0.82, 0), paper.position + Vector2(paper.size.x, paper.size.y * 0.18), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.75), 2)


func _draw_event_trunk_prop(rect: Rect2, accent: Color) -> void:
	var car := Rect2(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.54), Vector2(rect.size.x * 0.70, rect.size.y * 0.22))
	ink.draw_rect(car, Color("#15101d"))
	ink.draw_rect(Rect2(car.position + Vector2(car.size.x * 0.08, -car.size.y * 0.30), Vector2(car.size.x * 0.40, car.size.y * 0.32)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.28))
	ink.draw_line(car.position + Vector2(car.size.x * 0.55, 0), car.position + Vector2(car.size.x * 0.78, -rect.size.y * 0.24), accent, 4)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.52, rect.size.y * 0.30), Vector2(28, 22)), Color("#4a2d13"))
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.27), Vector2(12, 5)), VisualStyle.YELLOW)
	ink.draw_circle(car.position + Vector2(12, car.size.y + 2), 5, VisualStyle.PINK)
	ink.draw_circle(car.position + Vector2(car.size.x - 12, car.size.y + 2), 5, VisualStyle.PINK)


func _draw_event_door_prop(rect: Rect2, accent: Color, motel: bool) -> void:
	var door := Rect2(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.10), Vector2(rect.size.x * 0.34, rect.size.y * 0.72))
	ink.draw_rect(door, VisualStyle.SHADOW)
	ink.draw_rect(Rect2(door.position + Vector2(4, 4), door.size - Vector2(8, 4)), Color("#1a1830"))
	ink.draw_rect(Rect2(door.position + Vector2(door.size.x - 9, door.size.y * 0.48), Vector2(4, 4)), VisualStyle.YELLOW)
	if motel:
		canvas._neon_text("NO", door.position + Vector2(7, 19), 9, VisualStyle.PINK)
		for i in range(3):
			ink.draw_line(door.position + Vector2(door.size.x + 6 + i * 5, door.size.y * 0.28), door.position + Vector2(door.size.x + 12 + i * 5, door.size.y * 0.36), accent, 1)
	else:
		ink.draw_line(door.position + Vector2(door.size.x, 8), door.position + Vector2(door.size.x + rect.size.x * 0.18, 0), accent, 2)
		ink.draw_line(door.position + Vector2(door.size.x, door.size.y - 8), door.position + Vector2(door.size.x + rect.size.x * 0.18, door.size.y), accent.darkened(0.1), 2)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.82), Vector2(rect.size.x * 0.60, 5)), Color(accent.r, accent.g, accent.b, 0.35))


func _draw_event_machine_prop(rect: Rect2, accent: Color) -> void:
	var machine := Rect2(rect.position + Vector2(rect.size.x * 0.26, 6), Vector2(rect.size.x * 0.48, rect.size.y * 0.74))
	ink.draw_rect(machine, Color("#0b0c13"))
	ink.draw_rect(machine, Color(accent.r, accent.g, accent.b, 0.24), false, 2)
	var service_panel := Rect2(machine.position + Vector2(machine.size.x * 0.16, machine.size.y * 0.18), Vector2(machine.size.x * 0.68, machine.size.y * 0.42))
	ink.draw_rect(service_panel, Color("#171421"))
	ink.draw_line(service_panel.position + Vector2(2, service_panel.size.y * 0.72), service_panel.end - Vector2(2, service_panel.size.y * 0.72), accent.darkened(0.18), 2)
	ink.draw_line(service_panel.position + Vector2(service_panel.size.x * 0.30, 3), service_panel.position + Vector2(service_panel.size.x * 0.54, service_panel.size.y - 3), VisualStyle.PINK, 2)
	ink.draw_line(machine.position + Vector2(machine.size.x * 0.18, machine.size.y * 0.24), machine.position + Vector2(machine.size.x * 0.82, machine.size.y * 0.45), VisualStyle.PINK, 3)
	var badge := Rect2(rect.position + Vector2(rect.size.x * 0.66, rect.size.y * 0.18), Vector2(rect.size.x * 0.18, rect.size.y * 0.22))
	ink.draw_rect(badge, Color(0.05, 0.04, 0.08, 0.86))
	ink.draw_rect(badge, VisualStyle.YELLOW, false, 2)
	canvas._neon_text("!", badge.position + Vector2(badge.size.x * 0.28, badge.size.y * 0.78), 18, VisualStyle.YELLOW)


func _draw_event_security_prop(rect: Rect2, accent: Color) -> void:
	canvas._silhouette(rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.78), 0.52, VisualStyle.SHADOW)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.62, rect.size.y * 0.28), Vector2(24, 34)), Color("#111120"))
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.65, rect.size.y * 0.34), Vector2(16, 8)), C_POLICE_BLUE)
	ink.draw_line(rect.position + Vector2(rect.size.x * 0.24, rect.size.y * 0.82), rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.82), Color(accent.r, accent.g, accent.b, 0.45), 3)


func _draw_event_camera_prop(rect: Rect2, accent: Color) -> void:
	var mount := rect.position + Vector2(rect.size.x * 0.52, rect.size.y * 0.22)
	ink.draw_line(mount + Vector2(-18, -12), mount, VisualStyle.SHADOW, 4)
	ink.draw_rect(Rect2(mount + Vector2(-18, 0), Vector2(36, 20)), Color("#141423"))
	ink.draw_circle(mount + Vector2(18, 10), 9, Color(C_POLICE_BLUE.r, C_POLICE_BLUE.g, C_POLICE_BLUE.b, 0.68))
	for i in range(3):
		ink.draw_line(mount + Vector2(16, 18), mount + Vector2(40 + i * 10, 42 + i * 8), Color(accent.r, accent.g, accent.b, 0.18), 1)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.78), Vector2(rect.size.x * 0.60, 4)), Color(accent.r, accent.g, accent.b, 0.28))


func _draw_event_host_prop(rect: Rect2, accent: Color) -> void:
	_draw_event_patron_prop(rect, accent, 0.58)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.60, rect.size.y * 0.42), Vector2(24, 16)), VisualStyle.YELLOW)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.63, rect.size.y * 0.38), Vector2(11, 16)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.65))


func _draw_event_patron_prop(rect: Rect2, accent: Color, scale_value: float = 0.58, suited: bool = false, noisy: bool = false) -> void:
	canvas._silhouette(rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.78), scale_value, VisualStyle.SHADOW)
	if suited:
		ink.draw_line(rect.position + Vector2(rect.size.x * 0.35, rect.size.y * 0.48), rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.66), VisualStyle.WHITE, 2)
		ink.draw_line(rect.position + Vector2(rect.size.x * 0.49, rect.size.y * 0.48), rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.66), VisualStyle.WHITE, 2)
		ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.56, rect.size.y * 0.30), Vector2(18, 30)), accent)
	elif noisy:
		_draw_event_speech_bubble(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.18), accent)
		ink.draw_line(rect.position + Vector2(rect.size.x * 0.30, rect.size.y * 0.56), rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.42), accent, 3)
	else:
		_draw_event_speech_bubble(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.22), accent)
	ink.draw_line(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.84), rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.84), Color(accent.r, accent.g, accent.b, 0.42), 3)


func _draw_event_speech_bubble(position: Vector2, accent: Color) -> void:
	var bubble := Rect2(position, Vector2(34, 20))
	ink.draw_rect(bubble, Color(0.05, 0.04, 0.08, 0.82))
	ink.draw_rect(bubble, accent, false, 2)
	ink.draw_line(bubble.position + Vector2(8, bubble.size.y), bubble.position + Vector2(2, bubble.size.y + 8), accent, 2)
	ink.draw_line(bubble.position + Vector2(9, 7), bubble.position + Vector2(25, 7), Color(VisualStyle.WHITE.r, VisualStyle.WHITE.g, VisualStyle.WHITE.b, 0.52), 1)
	ink.draw_line(bubble.position + Vector2(9, 13), bubble.position + Vector2(21, 13), Color(VisualStyle.WHITE.r, VisualStyle.WHITE.g, VisualStyle.WHITE.b, 0.36), 1)


# The Dive Bar already has a full tap set behind the service rail.
func _draw_pints(rect: Rect2) -> void:
	var unit := minf(rect.size.x / 72.0, rect.size.y / 48.0)
	var origin := Vector2(rect.get_center().x, rect.end.y) - Vector2(15, 21) * unit
	for i in 2:
		var glass := origin + Vector2(16 * i, 2 * i) * unit
		ink.draw_rect(Rect2(glass + Vector2(-2, 16) * unit, Vector2(18, 3) * unit), Color("#3d2332"))
		ink.draw_rect(Rect2(glass, Vector2(12, 17) * unit), Color("#c7b591"))
		ink.draw_rect(Rect2(glass + Vector2(1, 3) * unit, Vector2(10, 12) * unit), Color("#bd7337"))
		ink.draw_rect(Rect2(glass + Vector2(1, 3) * unit, Vector2(7, 11) * unit), Color("#db9743"))
		ink.draw_rect(Rect2(glass + Vector2(2, 5) * unit, Vector2(1, 7) * unit), Color("#ffe3a5"))
		ink.draw_rect(Rect2(glass - Vector2(1, 0) * unit, Vector2(14, 3) * unit), Color("#ffe5bd"))
		ink.draw_rect(Rect2(glass + Vector2(7, 2) * unit, Vector2(2, 3) * unit), Color("#f4d697"))


func draw_drink_prop(rect: Rect2, selected: bool) -> void:
	var accent := VisualStyle.TEAL if selected else VisualStyle.AMBER
	if selected:
		canvas._draw_interactable_light(rect, accent, true)
	if canvas.bar_interior != null and canvas.bar_interior.visible:
		_draw_pints(rect)
		return
	ink.draw_rect(Rect2(rect.position + Vector2(8, rect.size.y * 0.58), Vector2(rect.size.x - 16, 18)), Color("#3a1c16"))
	for i in range(3):
		var x := rect.position.x + 28 + i * 24
		ink.draw_rect(Rect2(x, rect.position.y + 20 - i % 2 * 8, 12, 34), accent.darkened(0.15))
		ink.draw_rect(Rect2(x + 3, rect.position.y + 12 - i % 2 * 8, 6, 9), VisualStyle.SOFT)
	ink.draw_rect(Rect2(rect.position + Vector2(rect.size.x - 36, 26), Vector2(22, 28)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.32))
