extends RefCounted
## Travel signs, event props and scenario markers.

const IconSpriteRendererScript := preload("res://scripts/ui/icon_sprite_renderer.gd")
const C_POLICE_BLUE := Color("#1f64ff")

var canvas: PixelSceneCanvas
var _scenario_route_arrow_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _scenario_vehicle_canopy_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _scenario_hazard_fill_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _scenario_hazard_outline_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _init(target: PixelSceneCanvas) -> void:
	canvas = target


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
		canvas.draw_texture_rect(travel_icon_texture, travel_icon, false)
	else:
		IconSpriteRendererScript.draw_canvas(canvas, object_data.get("icon_sprite", {}), travel_icon, accent)


func _draw_travel_door(rect: Rect2, accent: Color) -> void:
	var door := Rect2(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.10), Vector2(rect.size.x * 0.34, rect.size.y * 0.72))
	canvas.draw_rect(door, VisualStyle.SHADOW)
	canvas.draw_rect(Rect2(door.position + Vector2(4, 4), door.size - Vector2(8, 4)), Color("#171735"))
	canvas.draw_rect(Rect2(door.position + Vector2(door.size.x - 9, door.size.y * 0.48), Vector2(4, 4)), VisualStyle.YELLOW)
	canvas.draw_line(door.position + Vector2(door.size.x, 8), door.position + Vector2(door.size.x + rect.size.x * 0.18, 0), accent, 2)
	canvas.draw_line(door.position + Vector2(door.size.x, door.size.y - 8), door.position + Vector2(door.size.x + rect.size.x * 0.18, door.size.y), accent.darkened(0.1), 2)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.82), Vector2(rect.size.x * 0.60, 5)), Color(accent.r, accent.g, accent.b, 0.35))


func _draw_travel_bus_stop(rect: Rect2, accent: Color) -> void:
	var pole_x := rect.position.x + rect.size.x * 0.30
	canvas.draw_line(Vector2(pole_x, rect.position.y + rect.size.y * 0.18), Vector2(pole_x, rect.position.y + rect.size.y * 0.86), VisualStyle.SHADOW, 4)
	canvas.draw_rect(Rect2(pole_x - 14, rect.position.y + rect.size.y * 0.16, 28, 18), accent)
	canvas._neon_text("BUS", Vector2(pole_x - 13, rect.position.y + rect.size.y * 0.31), 9, VisualStyle.DARK)
	var bus := Rect2(rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.42), Vector2(rect.size.x * 0.44, rect.size.y * 0.25))
	canvas.draw_rect(bus, Color("#14233f"))
	canvas.draw_rect(Rect2(bus.position + Vector2(5, 4), Vector2(bus.size.x - 10, 8)), VisualStyle.CYAN)
	canvas.draw_circle(bus.position + Vector2(10, bus.size.y + 2), 4, VisualStyle.PINK)
	canvas.draw_circle(bus.position + Vector2(bus.size.x - 10, bus.size.y + 2), 4, VisualStyle.PINK)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.86), Vector2(rect.size.x * 0.68, 4)), Color(accent.r, accent.g, accent.b, 0.26))


func _draw_travel_payphone(rect: Rect2, accent: Color) -> void:
	var booth := Rect2(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.12), Vector2(rect.size.x * 0.34, rect.size.y * 0.70))
	canvas.draw_rect(booth, Color("#101028"))
	canvas.draw_rect(Rect2(booth.position + Vector2(4, 4), Vector2(booth.size.x - 8, booth.size.y * 0.30)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.42))
	canvas.draw_rect(Rect2(booth.position + Vector2(booth.size.x * 0.28, booth.size.y * 0.42), Vector2(booth.size.x * 0.44, booth.size.y * 0.22)), VisualStyle.SHADOW)
	for i in range(3):
		for j in range(2):
			canvas.draw_rect(Rect2(booth.position + Vector2(booth.size.x * 0.30 + i * 6, booth.size.y * 0.70 + j * 6), Vector2(3, 3)), accent)
	canvas.draw_line(booth.position + Vector2(booth.size.x * 0.74, booth.size.y * 0.44), booth.position + Vector2(booth.size.x + 10, booth.size.y * 0.28), VisualStyle.YELLOW, 2)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.84), Vector2(rect.size.x * 0.56, 4)), Color(accent.r, accent.g, accent.b, 0.26))


func _draw_travel_ride(rect: Rect2, accent: Color) -> void:
	var car := Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.50), Vector2(rect.size.x * 0.64, rect.size.y * 0.22))
	canvas.draw_rect(car, Color("#241024"))
	canvas.draw_rect(Rect2(car.position + Vector2(car.size.x * 0.22, -car.size.y * 0.42), Vector2(car.size.x * 0.36, car.size.y * 0.44)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.30))
	canvas.draw_circle(car.position + Vector2(car.size.x * 0.20, car.size.y + 2), 5, VisualStyle.YELLOW)
	canvas.draw_circle(car.position + Vector2(car.size.x * 0.78, car.size.y + 2), 5, VisualStyle.YELLOW)
	canvas._silhouette(rect.position + Vector2(rect.size.x * 0.72, rect.size.y * 0.56), 0.32, VisualStyle.SHADOW)
	canvas.draw_line(rect.position + Vector2(rect.size.x * 0.70, rect.size.y * 0.38), rect.position + Vector2(rect.size.x * 0.86, rect.size.y * 0.24), accent, 3)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.84), Vector2(rect.size.x * 0.64, 4)), Color(accent.r, accent.g, accent.b, 0.26))


func travel_arrow_center(rect: Rect2) -> Vector2:
	return rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.72 - 20.0)


func _draw_travel_arrow(rect: Rect2, accent: Color) -> void:
	var center := travel_arrow_center(rect)
	var base := center + Vector2(0, 20)
	canvas.draw_line(base + Vector2(-32, 18), base + Vector2(-32, -18), VisualStyle.SHADOW, 4)
	canvas.draw_line(base + Vector2(32, 18), base + Vector2(32, -18), VisualStyle.SHADOW, 4)
	canvas.draw_line(center + Vector2(-40, 0), center + Vector2(40, 0), accent, 5)
	canvas.draw_line(center + Vector2(40, 0), center + Vector2(26, -14), accent, 5)
	canvas.draw_line(center + Vector2(40, 0), center + Vector2(26, 14), accent, 5)
	canvas.draw_line(base + Vector2(-26, 2), base + Vector2(20, -10), VisualStyle.CYAN, 3)


func fallback_event_prop(visual_key: String, icon_key: String, public_state: String = "") -> String:
	var explicit_icon := icon_key.strip_edges().to_lower()
	if explicit_icon in [
		"paper_note", "room_seating", "room_barrier", "room_signal", "room_refreshment",
		"room_surface", "room_storage", "room_display", "room_vehicle", "room_hazard",
		"payphone", "security_camera", "security_exit", "side_door", "room_route",
		"trunk_offer", "jammed_machine", "clerk_counter", "clerk_talk", "patron_talk",
		"room_trace", "room_fixture", "motel_door",
	]:
		return explicit_icon
	if explicit_icon.begins_with("scenario_scene ") or explicit_icon.begins_with("scenario_actor "):
		return _fallback_scenario_semantic_prop(explicit_icon)
	var key := ("%s %s %s" % [visual_key, icon_key, public_state]).to_lower()
	if key.find("manifest") != -1 or key.find("paper") != -1 or key.find("label") != -1 or key.find("evidence") != -1:
		return "paper_note"
	if key.find("ledger") != -1 or key.find("record") != -1 or key.find("ticket") != -1 or key.find("badge") != -1 or key.find("clipboard") != -1 or key.find("entry card") != -1:
		return "paper_note"
	if key.find("crate") != -1 or key.find("carton") != -1 or key.find("stock") != -1 or key.find("goods") != -1 or key.find("case") != -1 or key.find("luggage") != -1 or key.find("trunk") != -1:
		return "trunk_offer"
	if key.find("rope") != -1 or key.find("rail") != -1 or key.find("barrier") != -1 or key.find("barricade") != -1 or key.find("fence") != -1 or key.find("picket") != -1 or key.find("windbreak") != -1 or key.find("cage") != -1:
		return "room_barrier"
	if key.find("chair") != -1 or key.find("seat") != -1 or key.find("booth") != -1 or key.find("bench") != -1:
		return "room_seating"
	if key.find("light") != -1 or key.find("lamp") != -1 or key.find("sign") != -1 or key.find("signal") != -1 or key.find("beacon") != -1:
		return "room_signal"
	if key.find("bottle") != -1 or key.find("drink") != -1 or key.find("glass") != -1 or key.find("keg") != -1 or key.find("food") != -1:
		return "room_refreshment"
	if key.find("table") != -1 or key.find("counter") != -1 or key.find("desk") != -1 or key.find("stage") != -1 or key.find("platform") != -1 or key.find("surface") != -1 or key.find("stand") != -1 or key.find("stall") != -1:
		return "room_surface"
	if key.find("machine") != -1 or key.find("workstation") != -1 or key.find("terminal") != -1 or key.find("engine") != -1 or key.find("pump") != -1 or key.find("repair") != -1 or key.find("tool") != -1 or key.find("speaker") != -1 or key.find("equipment") != -1 or key.find("panel") != -1 or key.find("job") != -1:
		return "jammed_machine"
	if key.find("bed") != -1 or key.find("furniture") != -1 or key.find("rack") != -1 or key.find("shelf") != -1 or key.find("cart") != -1 or key.find("tray") != -1 or key.find("trolley") != -1:
		return "room_storage"
	if key.find("gauge") != -1 or key.find("instrument") != -1 or key.find("board") != -1 or key.find("score") != -1 or key.find("bracket") != -1 or key.find("display") != -1:
		return "room_display"
	if key.find("vehicle") != -1 or key.find("rig") != -1 or key.find("cruiser") != -1 or key.find("bus") != -1 or key.find("dolly") != -1:
		return "room_vehicle"
	if key.find("fire") != -1 or key.find("smoke") != -1 or key.find("fog") != -1 or key.find("storm") != -1 or key.find("flood") != -1 or key.find("leak") != -1:
		return "room_hazard"
	if key.find("phone") != -1:
		return "payphone"
	if key.find("camera") != -1 or key.find("sky") != -1:
		return "security_camera"
	if key.find("security") != -1 or key.find("heat") != -1:
		return "security_exit"
	if key.find("progression") != -1 or key.find("door") != -1 or key.find("exit") != -1 or key.find("lane") != -1:
		return "side_door"
	if key.find("route") != -1 or key.find("marker") != -1 or key.find("path") != -1 or key.find("corridor") != -1 or key.find("hallway") != -1 or key.find("gangway") != -1 or key.find("ring") != -1 or key.find("zone") != -1:
		return "room_route"
	if key.find("note") != -1 or key.find("tip") != -1:
		return "paper_note"
	if key.find("offer") != -1:
		return "trunk_offer"
	if key.find("clerk") != -1 or key.find("server") != -1 or key.find("staff") != -1 or key.find("worker") != -1:
		return "clerk_talk"
	if key.find("actor") != -1 or key.find("person") != -1 or key.find("patron") != -1 or key.find("guest") != -1 or key.find("witness") != -1 or key.find("crowd") != -1 or key.find("audience") != -1:
		return "patron_talk"
	if key.find("trace") != -1 or key.find("aftermath") != -1 or key.find("debris") != -1 or key.find("abandoned") != -1 or key.find("interrupted") != -1:
		return "room_trace"
	return "patron_talk"


func public_prop_state_variant(public_state: String) -> String:
	var normalized := public_state.strip_edges().to_lower()
	if normalized.is_empty():
		return ""
	return "public_%s" % normalized.sha256_text().left(10)


func public_prop_state_label(public_state: String) -> String:
	var normalized := public_state.strip_edges().to_lower()
	for prefix in ["changed_by_", "acted_", "state_"]:
		if normalized.begins_with(prefix):
			normalized = normalized.trim_prefix(prefix)
			break
	var tokens := normalized.split("_", false)
	for preferred in ["opened", "open", "closed", "cleared", "released", "ready", "lit", "fixed", "repaired", "moved", "failed", "fail", "refused", "refuse", "complete", "completed"]:
		if tokens.has(preferred):
			return preferred.to_upper().substr(0, 9)
	if tokens.is_empty():
		return ""
	# Show only approved state labels.
	return "CHANGED"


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
	canvas.draw_rect(rail, Color(0.02, 0.02, 0.05, 0.72))
	for column in range(mini(10, fingerprint.length())):
		var code := fingerprint.unicode_at(column)
		var nibble := code - 48 if code <= 57 else code - 87
		for bit in range(4):
			var bit_rect := Rect2(rail.position + Vector2(2.0 + float(column) * 4.5, float(bit) * 0.75), Vector2(3.0, 0.65))
			if (nibble & (1 << bit)) != 0:
				canvas.draw_rect(bit_rect, marker_color)
			else:
				canvas.draw_rect(bit_rect, Color(marker_color.r, marker_color.g, marker_color.b, 0.18), false, 1.0)
	canvas.draw_line(rect.position + Vector2(3.0, rect.size.y - 10.0), rect.position + Vector2(3.0, rect.size.y - 2.0), marker_color, 2.0)
	canvas.draw_line(rect.end - Vector2(3.0, 10.0), rect.end - Vector2(3.0, 2.0), marker_color, 2.0)


func _fallback_scenario_semantic_prop(value: String) -> String:
	var tokens: Dictionary = {}
	var normalized := value.to_lower()
	for separator in ["_", "-", "/", "\\", ".", ",", ":", ";", "!", "?", "'", "(", ")"]:
		normalized = normalized.replace(separator, " ")
	for token_value in normalized.split(" ", false): tokens[str(token_value)] = true
	if normalized.begins_with("scenario actor "):
		return "clerk_talk" if _tokens_have(tokens, ["clerk", "server", "worker"]) else "patron_talk"
	if _tokens_have(tokens, ["exit", "door", "doorway", "gangway"]): return "side_door"
	if _tokens_have(tokens, ["route", "lane", "corridor", "path", "aisle", "trail", "ring"]): return "room_route"
	if _tokens_have(tokens, ["manifest", "paper", "label", "evidence", "ledger", "record", "ticket", "badge", "clipboard", "note", "card", "cards", "tag", "sheet", "slip", "receipt", "pencil", "placard", "placards"]): return "paper_note"
	if _tokens_have(tokens, ["crate", "carton", "stock", "goods", "case", "luggage", "trunk", "pallet", "box", "boxes", "pouch"]): return "trunk_offer"
	if _tokens_have(tokens, ["rope", "rail", "barrier", "barricade", "fence", "picket", "windbreak", "cage", "cordon", "gate", "gates", "shutter", "shutters"]): return "room_barrier"
	if _tokens_have(tokens, ["chair", "chairs", "seat", "seats", "booth", "bench", "benches", "stool"]): return "room_seating"
	if _tokens_have(tokens, ["light", "lights", "flashlight", "lamp", "sign", "signal", "beacon", "marker"]): return "room_signal"
	if _tokens_have(tokens, ["bottle", "drink", "glass", "keg", "food", "cup", "coffee"]): return "room_refreshment"
	if _tokens_have(tokens, ["table", "tables", "counter", "desk", "lectern", "stage", "platform", "surface", "stand", "stall", "station"]): return "room_surface"
	if _tokens_have(tokens, ["machine", "workstation", "terminal", "engine", "generator", "pump", "repair", "tool", "tools", "speaker", "equipment", "panel", "microphone", "cable", "circuit", "cooler", "sink", "job", "jobs"]): return "jammed_machine"
	if _tokens_have(tokens, ["bed", "furniture", "rack", "shelf", "cart", "tray", "trolley", "stack", "dock", "coat"]): return "room_storage"
	if _tokens_have(tokens, ["gauge", "instrument", "board", "score", "scoreboard", "bracket", "display", "slate", "tally"]): return "room_display"
	if _tokens_have(tokens, ["vehicle", "rig", "cruiser", "bus", "dolly", "patrol", "car"]): return "room_vehicle"
	if _tokens_have(tokens, ["fire", "smoke", "fog", "storm", "flood", "leak", "hazard"]): return "room_hazard"
	if _tokens_have(tokens, ["phone", "payphone"]): return "payphone"
	if _tokens_have(tokens, ["camera"]): return "security_camera"
	if _tokens_have(tokens, ["security", "heat"]): return "security_exit"
	if _tokens_have(tokens, ["clerk", "server", "worker"]): return "clerk_talk"
	if _tokens_have(tokens, ["actor", "person", "patron", "guest", "witness", "crowd", "audience", "queue", "staff", "brawler", "passenger", "bartender", "judges"]): return "patron_talk"
	if _tokens_have(tokens, ["trace", "traces", "clue", "clues", "aftermath", "debris", "abandoned", "interrupted"]): return "room_trace"
	return "room_fixture"


func _tokens_have(tokens: Dictionary, candidates: Array) -> bool:
	for candidate_value in candidates:
		if tokens.has(str(candidate_value)): return true
	return false


func draw_event_prop(rect: Rect2, object_data: Dictionary, selected: bool) -> void:
	var prop := str(object_data.get("prop", "")).strip_edges()
	if prop.is_empty():
		prop = fallback_event_prop(str(object_data.get("visual_key", "")), str(object_data.get("icon_key", "")), str(object_data.get("state", "")))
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
		canvas.draw_line(Vector2(x, floor_y), Vector2(x, rect.position.y + rect.size.y * 0.30), VisualStyle.SHADOW, 5)
		canvas.draw_circle(Vector2(x, rect.position.y + rect.size.y * 0.27), 4, accent)
	canvas.draw_line(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.44), rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.58), accent, 4)
	canvas.draw_line(rect.position + Vector2(rect.size.x * 0.16, floor_y), rect.position + Vector2(rect.size.x * 0.84, floor_y), Color(accent.r, accent.g, accent.b, 0.28), 3)


func _draw_scenario_seating_prop(rect: Rect2, accent: Color) -> void:
	for x_ratio in [0.28, 0.62]:
		var chair: Rect2 = Rect2(rect.position + Vector2(rect.size.x * float(x_ratio), rect.size.y * 0.34), Vector2(rect.size.x * 0.22, rect.size.y * 0.30))
		canvas.draw_rect(chair, Color("#281a31"))
		canvas.draw_rect(chair, accent, false, 2)
		canvas.draw_line(chair.position + Vector2(2, chair.size.y), chair.position + Vector2(0, chair.size.y + rect.size.y * 0.20), VisualStyle.SHADOW, 3)
		canvas.draw_line(chair.end - Vector2(2, 0), chair.end + Vector2(0, rect.size.y * 0.20), VisualStyle.SHADOW, 3)


func _draw_scenario_signal_prop(rect: Rect2, accent: Color) -> void:
	var center := rect.get_center()
	canvas.draw_line(center + Vector2(0, rect.size.y * 0.35), center - Vector2(0, rect.size.y * 0.12), VisualStyle.SHADOW, 5)
	canvas.draw_circle(center - Vector2(0, rect.size.y * 0.22), minf(rect.size.x, rect.size.y) * 0.16, accent)
	for radius in [0.25, 0.34]:
		canvas.draw_arc(center - Vector2(0, rect.size.y * 0.22), minf(rect.size.x, rect.size.y) * radius, PI * 1.12, PI * 1.88, 12, Color(accent.r, accent.g, accent.b, 0.42), 2)


func _draw_scenario_refreshment_prop(rect: Rect2, accent: Color) -> void:
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.70), Vector2(rect.size.x * 0.76, 5)), VisualStyle.SHADOW)
	for index in range(3):
		var bottle := Rect2(rect.position + Vector2(rect.size.x * (0.25 + index * 0.20), rect.size.y * (0.30 + (index % 2) * 0.08)), Vector2(8, rect.size.y * 0.34))
		canvas.draw_rect(bottle, accent.darkened(float(index) * 0.10))
		canvas.draw_rect(Rect2(bottle.position + Vector2(2, -5), Vector2(4, 6)), VisualStyle.YELLOW)


func _draw_scenario_surface_prop(rect: Rect2, accent: Color) -> void:
	var top := Rect2(rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.50), Vector2(rect.size.x * 0.84, rect.size.y * 0.18))
	canvas.draw_rect(top, Color("#34213a"))
	canvas.draw_rect(top, accent, false, 2)
	canvas.draw_line(top.position + Vector2(top.size.x * 0.16, top.size.y), top.position + Vector2(top.size.x * 0.12, rect.size.y * 0.42), VisualStyle.SHADOW, 4)
	canvas.draw_line(top.position + Vector2(top.size.x * 0.84, top.size.y), top.position + Vector2(top.size.x * 0.88, rect.size.y * 0.42), VisualStyle.SHADOW, 4)


func _draw_scenario_fixture_prop(rect: Rect2, accent: Color) -> void:
	var fixture := Rect2(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.28), Vector2(rect.size.x * 0.56, rect.size.y * 0.46))
	canvas.draw_rect(fixture, Color("#19172b"))
	canvas.draw_rect(fixture, accent, false, 2)
	canvas.draw_line(fixture.position + Vector2(5, fixture.size.y * 0.34), fixture.end - Vector2(5, fixture.size.y * 0.66), Color(accent.r, accent.g, accent.b, 0.45), 2)
	canvas.draw_line(fixture.position + Vector2(5, fixture.size.y * 0.66), fixture.end - Vector2(5, fixture.size.y * 0.34), Color(accent.r, accent.g, accent.b, 0.45), 2)


func _draw_scenario_trace_prop(rect: Rect2, accent: Color) -> void:
	var baseline := rect.position.y + rect.size.y * 0.72
	canvas.draw_line(Vector2(rect.position.x + rect.size.x * 0.12, baseline), Vector2(rect.end.x - rect.size.x * 0.12, baseline), Color(accent.r, accent.g, accent.b, 0.35), 2)
	for index in range(4):
		var center := rect.position + Vector2(rect.size.x * (0.20 + float(index) * 0.19), rect.size.y * (0.38 + float(index % 2) * 0.16))
		canvas.draw_circle(center, 4.0 + float(index % 2), accent.darkened(float(index) * 0.08))
		canvas.draw_line(center + Vector2(-5, 7), center + Vector2(6, 10), VisualStyle.SHADOW, 2)


func _draw_scenario_route_prop(rect: Rect2, accent: Color) -> void:
	var start := rect.position + Vector2(rect.size.x * 0.14, rect.size.y * 0.68)
	var finish := rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.32)
	canvas.draw_dashed_line(start, finish, accent, 3.0, 7.0, true)
	_scenario_route_arrow_points[0] = finish
	_scenario_route_arrow_points[1] = finish + Vector2(-10, -1)
	_scenario_route_arrow_points[2] = finish + Vector2(-3, 9)
	canvas.draw_colored_polygon(_scenario_route_arrow_points, accent)


func _draw_scenario_storage_prop(rect: Rect2, accent: Color) -> void:
	var frame := Rect2(rect.position + Vector2(rect.size.x * 0.14, rect.size.y * 0.24), Vector2(rect.size.x * 0.72, rect.size.y * 0.54))
	canvas.draw_rect(frame, Color("#21182d"))
	canvas.draw_rect(frame, accent, false, 2)
	for y_ratio in [0.34, 0.66]:
		canvas.draw_line(Vector2(frame.position.x + 3, frame.position.y + frame.size.y * float(y_ratio)), Vector2(frame.end.x - 3, frame.position.y + frame.size.y * float(y_ratio)), accent.darkened(0.22), 2)


func _draw_scenario_display_prop(rect: Rect2, accent: Color) -> void:
	var board := Rect2(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.18), Vector2(rect.size.x * 0.76, rect.size.y * 0.55))
	canvas.draw_rect(board, Color("#161b2d"))
	canvas.draw_rect(board, accent, false, 2)
	for index in range(3):
		var y := board.position.y + board.size.y * (0.25 + float(index) * 0.23)
		canvas.draw_line(Vector2(board.position.x + 7, y), Vector2(board.end.x - 7 - index * 5, y), accent.lightened(0.10), 2)
	canvas.draw_line(board.get_center() + Vector2(0, board.size.y * 0.50), board.get_center() + Vector2(0, board.size.y * 0.72), VisualStyle.SHADOW, 4)


func _draw_scenario_vehicle_prop(rect: Rect2, accent: Color) -> void:
	var body := Rect2(rect.position + Vector2(rect.size.x * 0.10, rect.size.y * 0.40), Vector2(rect.size.x * 0.80, rect.size.y * 0.30))
	canvas.draw_rect(body, accent.darkened(0.50))
	canvas.draw_rect(body, accent, false, 2)
	_scenario_vehicle_canopy_points[0] = body.position + Vector2(body.size.x * 0.22, 0)
	_scenario_vehicle_canopy_points[1] = body.position + Vector2(body.size.x * 0.38, -rect.size.y * 0.18)
	_scenario_vehicle_canopy_points[2] = body.position + Vector2(body.size.x * 0.68, -rect.size.y * 0.18)
	_scenario_vehicle_canopy_points[3] = body.position + Vector2(body.size.x * 0.82, 0)
	canvas.draw_colored_polygon(_scenario_vehicle_canopy_points, accent.darkened(0.36))
	canvas.draw_circle(body.position + Vector2(body.size.x * 0.24, body.size.y), 5, VisualStyle.SHADOW)
	canvas.draw_circle(body.position + Vector2(body.size.x * 0.76, body.size.y), 5, VisualStyle.SHADOW)


func _draw_scenario_hazard_prop(rect: Rect2, accent: Color) -> void:
	var center := rect.get_center()
	_scenario_hazard_fill_points[0] = center + Vector2(0, -rect.size.y * 0.32)
	_scenario_hazard_fill_points[1] = center + Vector2(rect.size.x * 0.34, rect.size.y * 0.28)
	_scenario_hazard_fill_points[2] = center + Vector2(-rect.size.x * 0.34, rect.size.y * 0.28)
	_scenario_hazard_outline_points[0] = _scenario_hazard_fill_points[0]
	_scenario_hazard_outline_points[1] = _scenario_hazard_fill_points[1]
	_scenario_hazard_outline_points[2] = _scenario_hazard_fill_points[2]
	_scenario_hazard_outline_points[3] = _scenario_hazard_fill_points[0]
	canvas.draw_colored_polygon(_scenario_hazard_fill_points, accent.darkened(0.42))
	canvas.draw_polyline(_scenario_hazard_outline_points, accent, 2)
	canvas._neon_text("!", center + Vector2(-4, 8), 16, VisualStyle.WHITE)


func _draw_event_clerk_prop(rect: Rect2, accent: Color, talking: bool) -> void:
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.58), Vector2(rect.size.x * 0.84, rect.size.y * 0.18)), Color("#241327"))
	canvas.draw_line(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.61), rect.position + Vector2(rect.size.x * 0.88, rect.size.y * 0.61), accent, 3)
	canvas._silhouette(rect.position + Vector2(rect.size.x * 0.38, rect.size.y * 0.64), 0.44, VisualStyle.SHADOW)
	if talking:
		_draw_event_speech_bubble(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.20), accent)
	else:
		canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.56, rect.size.y * 0.30), Vector2(32, 18)), VisualStyle.YELLOW)
		canvas.draw_line(rect.position + Vector2(rect.size.x * 0.59, rect.size.y * 0.40), rect.position + Vector2(rect.size.x * 0.79, rect.size.y * 0.33), VisualStyle.PINK, 2)


func _draw_event_paper_prop(rect: Rect2, accent: Color) -> void:
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.16, rect.size.y * 0.66), Vector2(rect.size.x * 0.68, 5)), Color(accent.r, accent.g, accent.b, 0.32))
	var paper := Rect2(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.22), Vector2(rect.size.x * 0.34, rect.size.y * 0.42))
	canvas.draw_rect(paper, VisualStyle.SOFT)
	canvas.draw_rect(paper, accent, false, 2)
	for i in range(3):
		canvas.draw_line(paper.position + Vector2(6, 9 + i * 8), paper.position + Vector2(paper.size.x - 7, 9 + i * 8), Color(0.0, 0.0, 0.0, 0.34), 1)
	canvas.draw_line(paper.position + Vector2(paper.size.x * 0.82, 0), paper.position + Vector2(paper.size.x, paper.size.y * 0.18), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.75), 2)


func _draw_event_trunk_prop(rect: Rect2, accent: Color) -> void:
	var car := Rect2(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.54), Vector2(rect.size.x * 0.70, rect.size.y * 0.22))
	canvas.draw_rect(car, Color("#15101d"))
	canvas.draw_rect(Rect2(car.position + Vector2(car.size.x * 0.08, -car.size.y * 0.30), Vector2(car.size.x * 0.40, car.size.y * 0.32)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.28))
	canvas.draw_line(car.position + Vector2(car.size.x * 0.55, 0), car.position + Vector2(car.size.x * 0.78, -rect.size.y * 0.24), accent, 4)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.52, rect.size.y * 0.30), Vector2(28, 22)), Color("#4a2d13"))
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.27), Vector2(12, 5)), VisualStyle.YELLOW)
	canvas.draw_circle(car.position + Vector2(12, car.size.y + 2), 5, VisualStyle.PINK)
	canvas.draw_circle(car.position + Vector2(car.size.x - 12, car.size.y + 2), 5, VisualStyle.PINK)


func _draw_event_door_prop(rect: Rect2, accent: Color, motel: bool) -> void:
	var door := Rect2(rect.position + Vector2(rect.size.x * 0.34, rect.size.y * 0.10), Vector2(rect.size.x * 0.34, rect.size.y * 0.72))
	canvas.draw_rect(door, VisualStyle.SHADOW)
	canvas.draw_rect(Rect2(door.position + Vector2(4, 4), door.size - Vector2(8, 4)), Color("#1a1830"))
	canvas.draw_rect(Rect2(door.position + Vector2(door.size.x - 9, door.size.y * 0.48), Vector2(4, 4)), VisualStyle.YELLOW)
	if motel:
		canvas._neon_text("NO", door.position + Vector2(7, 19), 9, VisualStyle.PINK)
		for i in range(3):
			canvas.draw_line(door.position + Vector2(door.size.x + 6 + i * 5, door.size.y * 0.28), door.position + Vector2(door.size.x + 12 + i * 5, door.size.y * 0.36), accent, 1)
	else:
		canvas.draw_line(door.position + Vector2(door.size.x, 8), door.position + Vector2(door.size.x + rect.size.x * 0.18, 0), accent, 2)
		canvas.draw_line(door.position + Vector2(door.size.x, door.size.y - 8), door.position + Vector2(door.size.x + rect.size.x * 0.18, door.size.y), accent.darkened(0.1), 2)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.82), Vector2(rect.size.x * 0.60, 5)), Color(accent.r, accent.g, accent.b, 0.35))


func _draw_event_machine_prop(rect: Rect2, accent: Color) -> void:
	var machine := Rect2(rect.position + Vector2(rect.size.x * 0.26, 6), Vector2(rect.size.x * 0.48, rect.size.y * 0.74))
	canvas.draw_rect(machine, Color("#0b0c13"))
	canvas.draw_rect(machine, Color(accent.r, accent.g, accent.b, 0.24), false, 2)
	var service_panel := Rect2(machine.position + Vector2(machine.size.x * 0.16, machine.size.y * 0.18), Vector2(machine.size.x * 0.68, machine.size.y * 0.42))
	canvas.draw_rect(service_panel, Color("#171421"))
	canvas.draw_line(service_panel.position + Vector2(2, service_panel.size.y * 0.72), service_panel.end - Vector2(2, service_panel.size.y * 0.72), accent.darkened(0.18), 2)
	canvas.draw_line(service_panel.position + Vector2(service_panel.size.x * 0.30, 3), service_panel.position + Vector2(service_panel.size.x * 0.54, service_panel.size.y - 3), VisualStyle.PINK, 2)
	canvas.draw_line(machine.position + Vector2(machine.size.x * 0.18, machine.size.y * 0.24), machine.position + Vector2(machine.size.x * 0.82, machine.size.y * 0.45), VisualStyle.PINK, 3)
	var badge := Rect2(rect.position + Vector2(rect.size.x * 0.66, rect.size.y * 0.18), Vector2(rect.size.x * 0.18, rect.size.y * 0.22))
	canvas.draw_rect(badge, Color(0.05, 0.04, 0.08, 0.86))
	canvas.draw_rect(badge, VisualStyle.YELLOW, false, 2)
	canvas._neon_text("!", badge.position + Vector2(badge.size.x * 0.28, badge.size.y * 0.78), 18, VisualStyle.YELLOW)


func _draw_event_security_prop(rect: Rect2, accent: Color) -> void:
	canvas._silhouette(rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.78), 0.52, VisualStyle.SHADOW)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.62, rect.size.y * 0.28), Vector2(24, 34)), Color("#111120"))
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.65, rect.size.y * 0.34), Vector2(16, 8)), C_POLICE_BLUE)
	canvas.draw_line(rect.position + Vector2(rect.size.x * 0.24, rect.size.y * 0.82), rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.82), Color(accent.r, accent.g, accent.b, 0.45), 3)


func _draw_event_camera_prop(rect: Rect2, accent: Color) -> void:
	var mount := rect.position + Vector2(rect.size.x * 0.52, rect.size.y * 0.22)
	canvas.draw_line(mount + Vector2(-18, -12), mount, VisualStyle.SHADOW, 4)
	canvas.draw_rect(Rect2(mount + Vector2(-18, 0), Vector2(36, 20)), Color("#141423"))
	canvas.draw_circle(mount + Vector2(18, 10), 9, Color(C_POLICE_BLUE.r, C_POLICE_BLUE.g, C_POLICE_BLUE.b, 0.68))
	for i in range(3):
		canvas.draw_line(mount + Vector2(16, 18), mount + Vector2(40 + i * 10, 42 + i * 8), Color(accent.r, accent.g, accent.b, 0.18), 1)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.78), Vector2(rect.size.x * 0.60, 4)), Color(accent.r, accent.g, accent.b, 0.28))


func _draw_event_host_prop(rect: Rect2, accent: Color) -> void:
	_draw_event_patron_prop(rect, accent, 0.58)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.60, rect.size.y * 0.42), Vector2(24, 16)), VisualStyle.YELLOW)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.63, rect.size.y * 0.38), Vector2(11, 16)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.65))


func _draw_event_patron_prop(rect: Rect2, accent: Color, scale_value: float = 0.58, suited: bool = false, noisy: bool = false) -> void:
	canvas._silhouette(rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.78), scale_value, VisualStyle.SHADOW)
	if suited:
		canvas.draw_line(rect.position + Vector2(rect.size.x * 0.35, rect.size.y * 0.48), rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.66), VisualStyle.WHITE, 2)
		canvas.draw_line(rect.position + Vector2(rect.size.x * 0.49, rect.size.y * 0.48), rect.position + Vector2(rect.size.x * 0.42, rect.size.y * 0.66), VisualStyle.WHITE, 2)
		canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.56, rect.size.y * 0.30), Vector2(18, 30)), accent)
	elif noisy:
		_draw_event_speech_bubble(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.18), accent)
		canvas.draw_line(rect.position + Vector2(rect.size.x * 0.30, rect.size.y * 0.56), rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.42), accent, 3)
	else:
		_draw_event_speech_bubble(rect.position + Vector2(rect.size.x * 0.58, rect.size.y * 0.22), accent)
	canvas.draw_line(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.84), rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.84), Color(accent.r, accent.g, accent.b, 0.42), 3)


func _draw_event_speech_bubble(position: Vector2, accent: Color) -> void:
	var bubble := Rect2(position, Vector2(34, 20))
	canvas.draw_rect(bubble, Color(0.05, 0.04, 0.08, 0.82))
	canvas.draw_rect(bubble, accent, false, 2)
	canvas.draw_line(bubble.position + Vector2(8, bubble.size.y), bubble.position + Vector2(2, bubble.size.y + 8), accent, 2)
	canvas.draw_line(bubble.position + Vector2(9, 7), bubble.position + Vector2(25, 7), Color(VisualStyle.WHITE.r, VisualStyle.WHITE.g, VisualStyle.WHITE.b, 0.52), 1)
	canvas.draw_line(bubble.position + Vector2(9, 13), bubble.position + Vector2(21, 13), Color(VisualStyle.WHITE.r, VisualStyle.WHITE.g, VisualStyle.WHITE.b, 0.36), 1)


func draw_drink_prop(rect: Rect2, selected: bool) -> void:
	var accent := VisualStyle.TEAL if selected else VisualStyle.AMBER
	if selected:
		canvas._draw_interactable_light(rect, accent, true)
	canvas.draw_rect(Rect2(rect.position + Vector2(8, rect.size.y * 0.58), Vector2(rect.size.x - 16, 18)), Color("#3a1c16"))
	for i in range(3):
		var x := rect.position.x + 28 + i * 24
		canvas.draw_rect(Rect2(x, rect.position.y + 20 - i % 2 * 8, 12, 34), accent.darkened(0.15))
		canvas.draw_rect(Rect2(x + 3, rect.position.y + 12 - i % 2 * 8, 6, 9), VisualStyle.SOFT)
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x - 36, 26), Vector2(22, 28)), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.32))
