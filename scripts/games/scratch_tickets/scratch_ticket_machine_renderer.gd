class_name ScratchTicketMachineRenderer
extends RefCounted


const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const StockArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Edition := preload("res://scripts/core/tickets/scratch_print_edition.gd")
const C_WHITE := VisualStyleScript.WHITE
const C_SOFT := VisualStyleScript.SOFT
const C_YELLOW := VisualStyleScript.YELLOW
const C_PINK := VisualStyleScript.PINK
const C_TEAL := VisualStyleScript.TEAL
const DISPENSE_CHANNEL := "scratch_ticket_dispense"
const COLLECT_TRAY_ACTION := "scratch_collect_tray"
const DISPENSE_DURATION_MSEC := 1500
const Layout := preload("res://scripts/games/scratch_tickets/scratch_vending_layout.gd")
const HATCH_MSEC := Layout.HATCH_MSEC
const LOAD_TICKET_MSEC := Layout.LOAD_TICKET_MSEC
const SEAL_MSEC := 750
const ALARM_AMBER := Color("#ffb64a")
const DESIGN := Vector2(390, 478)
const CASE := Rect2(8, 9, 362, 450)
const LEAVE_BUTTON := {"x": 277, "y": 299, "w": 79, "h": 34}
const TICKET_LABELS := {
	"two_fer": ["2-fer"],
	"lucky_7s": ["Lucky 7s"],
	"tic_tac_gold": ["Tic Tac", "Gold"],
	"crossword_corner": ["Crossword", "Corner"],
	"bonus_bingo": ["Bonus", "Bingo"],
	"high_roller_holdem": ["High Roller", "Hold’em"],
	"golden_vault": ["Golden", "Vault"],
}


static func draw(surface, state: Dictionary, heat_glow: float) -> void:
	surface.surface_begin_design_space(DESIGN)
	var machine_rect := CASE
	var controls_rect := _console_rect(machine_rect)
	surface.surface_still("case", _draw_case.bind(surface, machine_rect, heat_glow), heat_glow)
	surface.surface_still("camera", _draw_camera.bind(surface, state, Vector2(controls_rect.get_center().x, 39), heat_glow), [heat_glow, surface.surface_state_stamp("alarm_tick_msec")])

	var stock: Array = state.get("scratch_stock", []) if typeof(state.get("scratch_stock", [])) == TYPE_ARRAY else []
	var glass := _stock_glass_rect(machine_rect)
	var elapsed := int(surface.surface_elapsed(DISPENSE_CHANNEL) * 1000.0)
	var sale := _active_dispense_event(state, elapsed) if surface.surface_animation_active(DISPENSE_CHANNEL) and not state.get("scratch_reduce_motion", false) else {}
	var selling := -1 if sale.is_empty() else int(sale.slot)
	var deliveries: int = state.get("restock_slots", []).size()
	var landed := _landed_count(_loader_elapsed(surface, state), deliveries)
	# The lift only changes the shelf art when it takes the last visible print.
	# During restocking, some of the remaining copies may still be in the feeder.
	var lifted := selling >= 0 and selling < stock.size() and stock[selling] is Dictionary \
		and (landed < deliveries or int(stock[selling].get("remaining", 0)) <= 0) \
		and elapsed - int(sale.start_msec) >= int(sale.get("lift_arrive_msec", 470))
	surface.surface_still("gallery", _draw_stock_gallery.bind(surface, state, stock, glass, selling, lifted, landed), [selling, lifted, landed])
	var rail_x := glass.end.x - 11.0
	surface.surface_still("tray", func() -> void:
		_draw_output_tray(surface, state, output_tray_rect(machine_rect))
		_draw_lift_rails(surface, _mechanism_bay_rect(machine_rect), glass, rail_x))
	surface.surface_still("lift", _draw_delivery_mechanism.bind(surface, state, machine_rect, glass, rail_x, stock, sale, elapsed), elapsed if selling >= 0 else -1)
	surface.surface_still("loader", _draw_stock_loader.bind(surface, state, glass))
	surface.surface_still("console", func() -> void:
		_paint_waste_basket(surface, Rect2(machine_rect.position + Vector2(279, 328), Vector2(56, 58)))
		var collection := Rect2(machine_rect.position + Vector2(266, 385), Vector2(85, 12))
		var complete := bool(state.get("scratch_collection_complete", false))
		surface.surface_label_centered(str(state.get("scratch_collection_status", "0/7 PRINTS FOUND")), collection, 7, C_YELLOW if not complete else Color("#fff3a0"))
		_draw_touch_console(surface, state, controls_rect, heat_glow, landed), [heat_glow, landed, surface.surface_state_stamp("queue_heat")])
	surface.surface_still("feeder", _draw_feeder_display.bind(surface, state, machine_rect.position + Vector2(14, 398)))


static func _pulse(surface) -> float:
	return 0.58 + absf(sin(float(surface.surface_flicker()) * 2.3)) * 0.34


static func _draw_case(surface, machine_rect: Rect2, heat_glow: float) -> void:
	for x in [30, machine_rect.end.x - 36]:
		surface.draw_rect(Rect2(x, machine_rect.end.y - 3, 19, 12), Color("#27262b"))
		surface.draw_rect(Rect2(x - 2, machine_rect.end.y + 7, 23, 3), Color("#645755"))
	var edge := machine_rect.end.x
	surface.draw_colored_polygon(PackedVector2Array([
		Vector2(edge - 11, machine_rect.position.y), Vector2(edge + 12, 13),
		Vector2(edge + 12, machine_rect.end.y - 14), machine_rect.end - Vector2(11, 0)
	]), Color("#49202c"))
	for vent in 6:
		surface.draw_line(Vector2(edge + 2, 353 + vent * 6), Vector2(edge + 9, 350 + vent * 6), Color("#1c1721"), 2)
	var cabinet := PackedVector2Array([
		machine_rect.position + Vector2(9, 0),
		machine_rect.position + Vector2(machine_rect.size.x - 10, 0),
		machine_rect.position + Vector2(machine_rect.size.x, 12),
		machine_rect.end - Vector2(0, 13),
		machine_rect.end - Vector2(12, 0),
		machine_rect.position + Vector2(11, machine_rect.size.y),
		machine_rect.position + Vector2(0, machine_rect.size.y - 14),
		machine_rect.position + Vector2(0, 14),
	])
	surface.draw_polygon(cabinet, [Color("#772738")])
	surface.draw_rect(machine_rect.grow(-5), Color("#ba8d56"), false, 2)
	_draw_light_rails(surface, machine_rect, heat_glow)
	_draw_marquee(surface, _marquee_rect(machine_rect))


static func _loader_elapsed(surface, state: Dictionary) -> int:
	var started := int(state.get("restock_started_msec", -1))
	if started < 0 or state.get("restock_slots", []).is_empty() or state.get("scratch_reduce_motion", false): return -1
	var tickets: Array = state.get("restock_slots", [])
	var duration := Layout.restock_msec(tickets.size()) + SEAL_MSEC
	var elapsed: int = surface.surface_age_msec(started, duration)
	return elapsed if elapsed >= 0 and elapsed < duration else -1


static func _landed_count(elapsed: int, count: int) -> int:
	if elapsed < 0:
		return count
	return clampi(floori(float(elapsed - HATCH_MSEC) / LOAD_TICKET_MSEC), 0, count)


static func _draw_stock_loader(surface, state: Dictionary, glass: Rect2) -> void:
	var elapsed := _loader_elapsed(surface, state)
	var load: Array = state.get("restock_slots", [])
	if _lift_busy(surface, state):
		return
	var door := Rect2(glass.position.x + 8, glass.end.y + 14, glass.size.x - 16, 22)
	var seal_time := elapsed - Layout.restock_msec(load.size())
	var opening := smoothstep(0, HATCH_MSEC, elapsed) * (1.0 - smoothstep(0, SEAL_MSEC, seal_time))
	surface.draw_rect(door.grow(1), Color("#9aaba3"))
	surface.draw_rect(door, Color("#111f25"))
	var landed := _landed_count(elapsed, load.size())
	var ready := bool(state.get("feeder_ready", false))
	var lamp := C_YELLOW if ready or elapsed >= 0 else C_TEAL
	var magazine := door.position + Vector2(19, 12)
	var carrier := Vector2(door.end.x - 16, magazine.y)
	if opening > 0:
		var clock := 0.0 if state.get("scratch_reduce_motion", false) else float(surface.surface_simulation_time_msec()) * 0.003
		for i in range(landed, load.size()):
			var sheet: Dictionary = state.scratch_stock[int(load[i])]
			var strip := Rect2(magazine + Vector2(0, (i - landed) * 3), Vector2(32, 3))
			surface.draw_rect(strip, Color(str(sheet.get("palette", {}).get("accent", "#f2c461"))))
		surface.draw_line(magazine + Vector2(0, 7), carrier + Vector2(2, 7), Color("#8a9da5"), 2)
		for k in 4:
			var roller := magazine.lerp(carrier, (k + 1) / 5.0)
			surface.draw_circle(roller, 5, Color("#697b80"))
			surface.draw_line(roller, roller + Vector2.from_angle(clock * 4.0 + k) * 4, C_WHITE, 1)
	var cover := Rect2(door.position, Vector2(door.size.x * (1.0 - opening), door.size.y))
	if cover.size.x >= 1:
		surface.draw_rect(cover, Color("#344852"))
		for x in range(5, int(cover.size.x) - 6, 9):
			surface.draw_line(cover.position + Vector2(x, 4), cover.position + Vector2(x + 3, 2), Color("#a9bbb8"), 2)
		if cover.size.x > 76:
			surface.surface_label("AUTO FEED", cover.position + Vector2(8, 17), 8, Color("#d3e3dc"))
	surface.draw_circle(door.end - Vector2(5, 6), 2, lamp)
	if elapsed < 0 or landed >= load.size() or elapsed < HATCH_MSEC:
		return
	var slot := int(load[landed])
	var stock: Array = state.scratch_stock
	if slot < 0 or slot >= stock.size():
		return
	var shelf := _stock_bay(glass, slot)
	var target := _stock_art_area(shelf)
	var t := float((elapsed - HATCH_MSEC) % LOAD_TICKET_MSEC) / LOAD_TICKET_MSEC
	var top := Vector2(carrier.x, target.get_center().y)
	var pickup := magazine.lerp(carrier, smoothstep(0.0, 0.32, t))
	var center := pickup.lerp(top, smoothstep(0.32, 0.68, t))
	var seat := smoothstep(0.68, 0.96, t)
	center = center.lerp(target.get_center(), seat)
	var extent := Vector2(38, 18).lerp(target.size, seat)
	surface.draw_rect(Rect2(Vector2(carrier.x - 4, minf(carrier.y, center.y)), Vector2(8, absf(carrier.y - center.y))), Color("#567077"))
	if t > 0.32:
		surface.draw_line(Vector2(carrier.x, center.y + 8), center + Vector2(-21, 8), C_YELLOW, 3)
	_paint_print(surface, stock[slot], Rect2(center - extent * 0.5, extent))
	if t >= 0.68:
		surface.draw_rect(shelf, C_YELLOW, false, 2)


static func _draw_feeder_display(surface, state: Dictionary, at: Vector2) -> void:
	var arrived := str(state.get("last_delivery", ""))
	var load: Array = state.get("restock_slots", [])
	var elapsed := _loader_elapsed(surface, state)
	var fed := _landed_count(elapsed, load.size())
	var caption := "FEEDER STANDBY"
	var detail := "Paid tickets drop into the tray."
	var ink := C_TEAL
	if elapsed >= 0:
		ink = C_YELLOW
		if elapsed < HATCH_MSEC:
			caption = "READING CASSETTE"
		elif fed < load.size():
			var phase := float((elapsed - HATCH_MSEC) % LOAD_TICKET_MSEC) / LOAD_TICKET_MSEC
			var action := "PICK" if phase < 0.32 else "LIFT" if phase < 0.68 else "SEAT"
			caption = "%s SHEET   %d / %d" % [action, fed + 1, load.size()]
		else:
			caption = "LOCKING CASSETTE"
		if load.is_empty():
			detail = str(state.restock_result)
		else:
			var slot := int(load[mini(fed, load.size() - 1)])
			var sheet: Dictionary = state.scratch_stock[slot]
			detail = "%s · %s · Slot %d" % [sheet.display_name, Edition.of(sheet), slot + 1]
	elif state.get("feeder_ready", false):
		caption = "FEED MOTOR PRIMING"
		detail = "Tickets queued in the cassette."
		ink = C_YELLOW
	elif not arrived.is_empty():
		caption = "SHELVES STOCKED"
		detail = arrived
	elif int(state.get("restock_event_count", 0)) > 0:
		caption = "SUPPLY CHECK #%03d" % int(state.restock_event_count)
		detail = str(state.restock_result)
	if state.has("sal_gold") and elapsed < 0:
		caption = "SAL'S TICKET MACHINE"
		detail = str(state.get("sal_receipt", ""))
		if detail.is_empty(): detail = "Supply check every 2 real minutes."
	var stock: Array = state.get("scratch_stock", [])
	var focus := int(surface.surface_hovered_index("scratch_buy"))
	var receipt := str(state.get("sal_receipt", ""))
	if elapsed < 0 and receipt.is_empty() and not _lift_busy(surface, state) and focus >= 0 and focus % 100 < stock.size():
		var slot: Dictionary = stock[focus % 100]
		caption = str(slot.display_name)
		detail = Edition.of(slot)
	var display := Rect2(at, Vector2(334, 45))
	surface.draw_rect(display.grow(2), Color("#96a19a"))
	surface.draw_rect(display, Color("#102329"))
	surface.draw_rect(Rect2(at, Vector2(3, 45)), ink)
	surface.surface_label(caption, at + Vector2(9, 17), 13, ink)
	surface.surface_label(detail, at + Vector2(9, 37), 12, C_WHITE)
	# One indicator per committed sheet. It fills only after the slot is seated.
	for i in load.size():
		var pip := Rect2(at + Vector2(display.size.x - 16 - i * 13, 6), Vector2(8, 9))
		surface.draw_rect(pip, ink, false, 1)
		if i < fed:
			surface.draw_rect(pip.grow(-2), ink)
	if elapsed >= 0:
		var duration := Layout.restock_msec(load.size()) + SEAL_MSEC
		surface.draw_rect(Rect2(at + Vector2(4, 42), Vector2((display.size.x - 8) * elapsed / duration, 2)), ink)


static func _draw_camera(surface, state: Dictionary, mount: Vector2, heat_glow: float) -> void:
	var watching := not str(state.get("line", "")).is_empty()
	var quiet := bool(state.get("scratch_reduce_motion", false))
	var alarm := watching and int(state.get("alarm_tick_msec", -1)) >= 0
	surface.draw_rect(Rect2(mount + Vector2(9, -15), Vector2(17, 6)), Color("#c7cfbf"))
	surface.draw_line(mount + Vector2(20, -12), mount + Vector2(15, 4), Color("#41545c"), 5)
	surface.draw_circle(mount + Vector2(15, 4), 5, Color("#adb9b2"))
	var body := Rect2(mount + Vector2(-23, -11), Vector2(36, 24))
	surface.draw_rect(body.grow(2), Color("#17252e"))
	surface.draw_rect(body, Color("#94a3a0"))
	surface.draw_rect(body.grow(-3), Color("#263b45"))
	surface.live(func() -> void:
		var gaze := -3.0 if watching else 0.0 if quiet else 3.0 * sin(int(surface.surface_simulation_time_msec()) * 0.0009)
		var lens := mount + Vector2(gaze - 4, 3 if watching else 0)
		surface.draw_circle(lens, 9, Color("#627c80"))
		surface.draw_circle(lens, 7, Color("#09181f"))
		surface.draw_circle(lens, 4, C_TEAL)
		surface.draw_circle(lens + Vector2(-2, -2), 1.6, C_WHITE))
	surface.draw_rect(Rect2(body.position - Vector2(3, 2), Vector2(42, 4)), Color("#e3dec6"))
	var beacon := mount + Vector2(21, 12)
	if heat_glow > 0.0:
		surface.draw_circle(beacon, 21, Color(ALARM_AMBER, 0.20 * heat_glow))
		surface.draw_circle(beacon, 13, Color(ALARM_AMBER, 0.50 * heat_glow))
	if alarm:
		surface.draw_circle(beacon, 8, Color(1.0, 0.53, 0.18, 0.20))
	surface.draw_circle(beacon, 6, Color("#19232c"))
	var lens_color := Color("#ff9b46") if alarm else Color("#704431")
	surface.draw_circle(beacon, 4, lens_color.lerp(Color("#fff1bd"), heat_glow))
	surface.draw_rect(Rect2(beacon + Vector2(-7, 4), Vector2(14, 3)), Color("#c7cfbf"))


static func _draw_light_rails(surface, machine_rect: Rect2, heat_glow: float) -> void:
	var left := Rect2(machine_rect.position + Vector2(5, 58), Vector2(4, machine_rect.size.y - 77))
	var right := Rect2(machine_rect.position + Vector2(machine_rect.size.x - 9, 58), Vector2(4, machine_rect.size.y - 77))
	for rail in [left, right]:
		if heat_glow > 0.0:
			surface.draw_rect(rail.grow(5), Color(ALARM_AMBER, 0.26 * heat_glow))
		surface.draw_rect(rail.grow(2), Color("#071019"))
	surface.live(func() -> void:
		var pulse := _pulse(surface)
		var rail_color := Color(C_TEAL, 0.48 + pulse * 0.36).lerp(ALARM_AMBER, heat_glow)
		surface.draw_rect(left, rail_color)
		surface.draw_rect(right, rail_color)
		for dot in range(7):
			var y := machine_rect.position.y + 76.0 + float(dot) * 42.0
			var color := C_YELLOW if dot % 2 == 0 else C_PINK
			surface.draw_circle(Vector2(machine_rect.position.x + 7, y), 1.7, Color(color.r, color.g, color.b, 0.50 + pulse * 0.40))
			surface.draw_circle(Vector2(machine_rect.end.x - 7, y), 1.7, Color(color.r, color.g, color.b, 0.50 + pulse * 0.40)))


static func _draw_marquee(surface, rect: Rect2) -> void:
	surface.draw_rect(rect, Color("#071019"))
	surface.draw_rect(rect.grow(-3), Color("#d82958"))
	surface.draw_rect(Rect2(rect.position + Vector2(5, 5), Vector2(rect.size.x - 10, 3)), Color("#ffdf59"))
	var star := rect.position + Vector2(35, 25)
	surface.draw_colored_polygon(PackedVector2Array([
		star + Vector2(0, -12), star + Vector2(3, -3), star + Vector2(14, 0), star + Vector2(3, 3),
		star + Vector2(0, 12), star + Vector2(-3, 3), star + Vector2(-14, 0), star + Vector2(-3, -3)
	]), C_YELLOW)
	surface.live(func() -> void:
		var glow := Color(1.0, 0.83, 0.28, 0.58 + _pulse(surface) * 0.40)
		for bulb in range(16):
			var x := rect.position.x + 8.0 + float(bulb) * (rect.size.x - 16.0) / 15.0
			surface.draw_circle(Vector2(x, rect.end.y - 5), 2.1, glow))
	surface.surface_label_centered("LUCKY ROAD", Rect2(rect.position + Vector2(6, 9), Vector2(rect.size.x - 12, 27)), 23, C_WHITE)
	surface.surface_label_centered("INSTANT SCRATCH TICKETS", Rect2(rect.position + Vector2(6, 36), Vector2(rect.size.x - 12, 11)), 8, Color("#fff2cc"))


static func _stock_bay(glass: Rect2, slot: int) -> Rect2:
	var shelf_space := Rect2(glass.position + Vector2(4, 17), glass.size - Vector2(19, 21))
	return Layout.bay(shelf_space, slot)


static func _stock_art_area(bubble: Rect2) -> Rect2:
	return Rect2(bubble.position + Vector2(2, 21), bubble.size - Vector2(4, 61))


static func _draw_stock_gallery(surface, state: Dictionary, stock: Array, glass: Rect2, selling: int, selling_lifted: bool, landed: int) -> void:
	surface.draw_rect(glass.grow(4), Color("#c7d6df"))
	surface.draw_rect(glass.grow(2), Color("#14283a"))
	surface.draw_rect(glass, Color("#05090f"))
	surface.surface_label("SINGLE TICKETS", glass.position + Vector2(6, 12), 9, C_SOFT)
	var sealed := _stock_bay(glass, Layout.SINGLES)
	surface.surface_label("SEALED", Vector2(sealed.position.x + 2, glass.position.y + 12), 9, C_YELLOW)
	var load: Array = state.get("restock_slots", [])
	for index in range(stock.size()):
		if typeof(stock[index]) != TYPE_DICTIONARY:
			continue
		var row := _stock_bay(glass, index)
		var incoming := 0
		for sheet in range(landed, load.size()):
			if int(load[sheet]) == index:
				incoming += 1
		var moving := index == selling
		_paint_stock_bubble(surface, stock[index], row, int(stock[index].get("source_stock_index", index)), incoming, moving, moving and selling_lifted, selling >= 0)
	surface.draw_polygon([
		glass.position + Vector2(5, 2),
		glass.position + Vector2(24, 2),
		glass.position + Vector2(88, glass.size.y - 2),
		glass.position + Vector2(66, glass.size.y - 2),
	], [Color(0.72, 0.94, 1.0, 0.075)])
	var seal := Rect2(Vector2(glass.end.x - 32, glass.position.y + 4), Vector2(20, 8))
	surface.draw_rect(seal, Color("#e8f2f4"))
	surface.draw_line(seal.position + Vector2(3, 4), seal.end - Vector2(3, 4), Color("#243746"), 1)


static func _lift_busy(surface, state: Dictionary) -> bool:
	return surface.surface_animation_active(DISPENSE_CHANNEL) or (int(state.get("scratch_tray_count", 0)) > 0 and not bool(state.get("scratch_tray_ready", true)))


static func _draw_touch_console(surface, state: Dictionary, rect: Rect2, heat_glow: float, landed: int) -> void:
	surface.draw_rect(rect, Color("#071019"))
	surface.draw_rect(rect, Color("#8db7cb"), false, 2)
	var screen := Rect2(rect.position + Vector2(5, 5), Vector2(rect.size.x - 10, 66))
	surface.draw_rect(screen, Color("#041c25"))
	surface.live(func() -> void: surface.draw_rect(screen, Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, 0.55 + _pulse(surface) * 0.30), false, 2))
	var tray_count := int(state.get("scratch_tray_count", 0))
	var dispensing := _lift_busy(surface, state)
	var status := "LIFTING" if dispensing else "COLLECT" if tray_count > 0 else "SELECT"
	var status_color := C_YELLOW if dispensing or tray_count > 0 else Color("#69efb3")
	surface.surface_label_centered("FEEDER ARMED" if state.get("feeder_ready", false) else "LUCKY ROAD", Rect2(screen.position + Vector2(2, 5), Vector2(screen.size.x - 4, 17)), 9, Color("#b9f7ff"))
	surface.surface_label_centered(status, Rect2(screen.position + Vector2(2, 21), Vector2(screen.size.x - 4, 23)), 18, status_color)
	var loading: Array = state.get("restock_slots", [])
	var pending := loading.size() - landed
	var available := maxi(0, int(state.get("scratch_stock_available", 0)) - pending)
	surface.surface_label_centered("%d IN STOCK" % available, Rect2(screen.position + Vector2(2, 44), Vector2(screen.size.x - 4, 18)), 10, C_SOFT)
	var line := str(state.get("line", ""))
	var front := line == "front"
	var vince := bool(state.get("scratch_scalper_present", false))
	var button := Rect2(rect.position + Vector2(5, 79), Vector2(rect.size.x - 10, 58))
	if state.has("sal_gold"):
		surface.draw_rect(button, Color("#12453e"))
		surface.draw_rect(button, C_TEAL, false, 1)
		surface.surface_label_centered("GOLD", Rect2(button.position, Vector2(button.size.x, 24)), 13, C_WHITE)
		surface.surface_label_centered(str(state.sal_gold), Rect2(button.position + Vector2(0, 19), Vector2(button.size.x, 30)), 20, C_YELLOW)
		_draw_cash_button(surface, state, Rect2(rect.position + Vector2(5, 150), Vector2(rect.size.x - 10, 32)))
		return
	surface.draw_rect(button, Color("#12453e"))
	surface.draw_rect(button, C_TEAL.lerp(ALARM_AMBER, heat_glow), false, 1.0 + heat_glow)
	var caption := ["WAIT", "IN LINE"] if not vince else ["WAIT BEHIND", "VINCE"]
	if not line.is_empty():
		caption = ["FIRST IN LINE" if front else "BEHIND VINCE", "LEAVE LINE"]
	if line == "checkout":
		caption = ["CHECKOUT", "PICK UP AT TRAY"]
	for row in caption.size():
		surface.surface_label_centered(caption[row], Rect2(button.position + Vector2(0, 2 + row * 17), Vector2(button.size.x, 19)), 10, C_WHITE)
	var security := "CAM · SWEEP" if line.is_empty() else "REC   HEAT %02d" % int(state.get("queue_heat", 0))
	surface.draw_rect(Rect2(button.position + Vector2(3, 38), Vector2(button.size.x - 6, 16)), Color("#15232b").lerp(Color("#88460e"), heat_glow))
	surface.surface_label_centered(security, Rect2(button.position + Vector2(0, 38), Vector2(button.size.x, 16)), 9, C_TEAL if line.is_empty() else C_YELLOW.lerp(Color("#fff6de"), heat_glow))
	if line != "checkout":
		surface.surface_add_hit(button, "scratch_wait", 0)
	var mat := Rect2(rect.position + Vector2(5, 148), Vector2(rect.size.x - 10, 30))
	surface.draw_rect(mat, Color("#43334d"))
	surface.draw_rect(mat, Color("#aa8fba"), false, 1)
	surface.surface_label_centered("SCRATCH MAT", mat, 11, C_WHITE)
	surface.surface_add_hit(mat, "open_inventory_scratch", 0)
	var cash := Rect2(mat.position + Vector2(0, 36), mat.size)
	_draw_cash_button(surface, state, cash)


static func _draw_cash_button(surface, state: Dictionary, cash: Rect2) -> void:
	var amount := int(state.get("cabinet_cashout", 0))
	var focused: bool = amount > 0 and surface.surface_region_hovered("cash_in_tickets", 0)
	var gold := Color("#f2c378").lightened(0.16 if focused else 0.0)
	surface.draw_rect(cash, gold if amount > 0 else Color("#212b30"))
	var label := "CASH OUT" if amount <= 0 else "CASH OUT %d GOLD" % amount if state.has("sal_gold") else "CASH OUT $%d" % amount
	surface.surface_label_centered_plain(label, cash, 10 if label.length() > 13 else 11, Color("#11131f") if amount > 0 else C_SOFT)
	if amount > 0:
		surface.draw_rect(cash, C_WHITE if focused else gold, false, 2 if focused else 1)
		surface.surface_add_hit(cash, "cash_in_tickets", 0)


static func _draw_lift_rails(surface, bay: Rect2, glass: Rect2, rail_x: float) -> void:
	surface.draw_rect(bay, Color("#071019"))
	surface.draw_rect(bay, Color("#6f8794"), false, 2)
	surface.draw_line(Vector2(rail_x, glass.position.y + 6), Vector2(rail_x, bay.end.y - 4), Color("#748a98"), 3)
	surface.draw_line(Vector2(rail_x + 5, glass.position.y + 6), Vector2(rail_x + 5, bay.end.y - 4), Color("#263743"), 2)
	for notch in range(12):
		var y := glass.position.y + 9.0 + float(notch) * 21.0
		surface.draw_line(Vector2(rail_x - 2, y), Vector2(rail_x + 8, y), Color("#9fb2bd"), 1)


static func _draw_delivery_mechanism(surface, state: Dictionary, machine_rect: Rect2, glass: Rect2, rail_x: float, stock: Array, event: Dictionary, now: int) -> void:
	var bay := _mechanism_bay_rect(machine_rect)
	if event.is_empty():
		var parked := Rect2(Vector2(glass.position.x + 5, bay.position.y + 3), Vector2(glass.size.x - 17, 7))
		surface.draw_rect(parked, Color("#9ba8ae"))
		surface.draw_rect(parked, Color("#d9e2e5"), false, 1)
		return
	var slot := int(event.slot)
	if slot < 0 or slot >= stock.size():
		return
	var local_msec := now - int(event.start_msec)
	var print_data: Dictionary = stock[slot].merged(event.get("ticket", {}), true)
	var source := _stock_art_area(_stock_bay(glass, slot))
	var physical_size := StockArt.physical_size(_print_view(print_data))
	var source_frame := StockArt.Regions.art_frame(source, physical_size)
	var pickup_y := source_frame.end.y + 2
	var parked_y := bay.position.y + 4.0

	var tray_count := int(state.get("scratch_tray_count", 0))
	var filed: bool = state.get("sealed_dispense", false)
	var sequence := int(event.get("sequence_index", 0))
	var events: Array = state.get("scratch_dispense_events", [])
	var stack_index := tray_count if filed else tray_count - events.size() + sequence
	var destination := _tray_print_area(output_tray_rect(machine_rect), clampi(stack_index, 0, 3))
	var arrive := int(event.get("lift_arrive_msec", 470))
	var pickup := int(event.get("pickup_msec", 650))
	var land := int(event.get("tray_land_msec", 1360))

	var carry_area := source
	if local_msec >= pickup:
		var t := float(local_msec - pickup) / (land - pickup)
		var tray_frame := StockArt.Regions.art_frame(destination, physical_size)
		var lifted_area := Rect2(destination.position + Vector2(source.get_center().x - destination.get_center().x, parked_y - tray_frame.end.y - 2), destination.size)
		var hatch_area := Rect2(Vector2(destination.position.x, lifted_area.position.y), destination.size)
		if t < 0.60:
			var lowering := smoothstep(0.0, 0.60, t)
			carry_area = Rect2(source.position.lerp(lifted_area.position, lowering), source.size.lerp(destination.size, lowering))
		elif t < 0.84:
			carry_area = Rect2(lifted_area.position.lerp(hatch_area.position, smoothstep(0.60, 0.84, t)), destination.size)
		else:
			carry_area = Rect2(hatch_area.position.lerp(destination.position, smoothstep(0.84, 1.0, t)), destination.size)
	var carry_frame := StockArt.Regions.art_frame(carry_area, physical_size)
	var shelf_y := clampf(carry_frame.end.y + 2, pickup_y, maxf(parked_y, pickup_y))
	var shelf_left := carry_frame.position.x - 5
	if local_msec < arrive:
		var approach := smoothstep(0, arrive, local_msec)
		shelf_y = lerpf(parked_y, pickup_y, approach)
		shelf_left = lerpf(rail_x - 36, shelf_left, approach)
	var shelf := Rect2(Vector2(shelf_left, shelf_y - 3), Vector2(rail_x - shelf_left, 8))
	surface.draw_rect(shelf.grow(3), Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, 0.14))
	surface.draw_rect(shelf, Color("#aebbc1"))
	surface.draw_rect(shelf, Color("#edf5f7"), false, 1)
	surface.draw_circle(Vector2(rail_x + 2, shelf_y + 1), 5, Color("#f1bd48"))
	if local_msec >= arrive and (local_msec < land or filed or tray_count == 0):
		ScratchTicketIconRenderer.prepare_next_mark(str(print_data.get("type_id", "")))
		_paint_print(surface, print_data, carry_area)


static func _draw_output_tray(surface, state: Dictionary, rect: Rect2) -> void:
	surface.draw_rect(rect.grow(3), Color("#020305"))
	surface.draw_rect(rect, Color("#101820"))
	surface.draw_rect(Rect2(rect.position + Vector2(5, 7), Vector2(rect.size.x - 10, rect.size.y - 12)), Color("#020407"))
	surface.draw_line(rect.position + Vector2(7, 7), rect.end - Vector2(7, rect.size.y - 7), Color("#6f8794"), 2)
	var tray: Array = state.get("scratch_tray_stack", []) if typeof(state.get("scratch_tray_stack", [])) == TYPE_ARRAY else []
	var hidden := _hidden_dispensing_ids(surface, state)
	var visible: Array = []
	for ticket_value in tray:
		if typeof(ticket_value) == TYPE_DICTIONARY and not hidden.has(str((ticket_value as Dictionary).get("id", ""))):
			visible.append(ticket_value)
	var shown := mini(4, visible.size())
	for index in range(shown):
		var ticket: Dictionary = visible[visible.size() - shown + index]
		_paint_print(surface, ticket, _tray_print_area(rect, index))
	var total := int(state.get("scratch_tray_count", tray.size()))
	var dispensing := _lift_busy(surface, state)
	var label := "LIFT IN MOTION" if dispensing else "COLLECT TICKETS  •  %d" % total if total > 0 else "DELIVERY TRAY"
	if not dispensing and total == 0 and state.get("sealed_dispense", false):
		label = "FILED IN BAG"
	var color := C_YELLOW if dispensing or total > 0 else C_SOFT
	surface.surface_label_centered(label, Rect2(rect.position + Vector2(94, 5), Vector2(rect.size.x - 98, rect.size.y - 10)), 11, color)
	if total > 0 and not dispensing:
		surface.live(func() -> void: surface.draw_rect(rect.grow(2), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.35 + _pulse(surface) * 0.30), false, 2))
		surface.surface_add_invisible_hit(rect.grow(3), COLLECT_TRAY_ACTION, 0)


static func _active_dispense_event(state: Dictionary, elapsed_msec: int) -> Dictionary:
	var events: Array = state.get("scratch_dispense_events", []) if typeof(state.get("scratch_dispense_events", [])) == TYPE_ARRAY else []
	for event_value in events:
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		var local := elapsed_msec - int(event.get("start_msec", 0))
		if local >= 0 and local < int(event.get("duration_msec", DISPENSE_DURATION_MSEC)):
			return event
	return {}


static func _hidden_dispensing_ids(surface, state: Dictionary) -> Dictionary:
	var hidden := {}
	if not bool(surface.surface_animation_active(DISPENSE_CHANNEL)):
		return hidden
	var events: Array = state.get("scratch_dispense_events", []) if typeof(state.get("scratch_dispense_events", [])) == TYPE_ARRAY else []
	for event_value in events:
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		var landing := int(event.get("start_msec", 0)) + int(event.get("tray_land_msec", 1360))
		if not surface.surface_passed(DISPENSE_CHANNEL, landing):
			hidden[str(event.get("ticket_id", ""))] = true
	return hidden


static func _paint_stock_bubble(surface, slot: Dictionary, rect: Rect2, action_index: int, incoming: int, moving: bool, lifted: bool, dispensing: bool) -> void:
	var accent := Color(str(slot.get("palette", {}).get("accent", "#8eb6c1")))
	var on_shelf := maxi(0, int(slot.remaining) - incoming)
	var sold_out := on_shelf == 0
	var enabled: bool = not sold_out and not dispensing and not slot.get("blocked", false)
	var hovered: bool = enabled and surface.surface_region_hovered("scratch_buy", action_index)
	surface.draw_rect(rect, Color("#1d3742") if hovered else Color("#11232f"))
	var outline := C_YELLOW if moving else C_TEAL if hovered or slot.get("recent_delivery", false) else accent.darkened(0.4)
	surface.draw_rect(rect, outline, false, 2 if moving or hovered else 1)

	var well := _stock_art_area(rect)
	surface.draw_rect(well, Color("#080e18"))
	if not lifted or not sold_out:
		_paint_print(surface, slot, well)
		if sold_out and not moving:
			surface.draw_rect(well, Color(0.04, 0.06, 0.08, 0.56))

	var labels := _stock_bubble_labels(surface.scratch_stock_label_cache, action_index, slot)
	var label_x := rect.position.x + 1
	var label_width := rect.size.x - 2
	surface.surface_label_centered(labels["price"], Rect2(label_x, rect.position.y + 1, label_width, 10), 10, C_SOFT if sold_out else C_YELLOW)
	var inventory: String = "Loading" if incoming > 0 else labels["inventory"]
	surface.surface_label_centered(inventory, Rect2(label_x, rect.position.y + 11, label_width, 9), 8, C_PINK if sold_out else C_SOFT)
	var names: Array = labels["names"]
	for line in names.size():
		var title_y := rect.end.y - 40 + 9 * line + (4 if names.size() == 1 else 0)
		surface.surface_label_centered(names[line], Rect2(label_x, title_y, label_width, 9), 9, C_SOFT if sold_out else C_WHITE)

	var single_purchase: bool = slot.has("product") or slot.get("gold_price", false)
	var quantity := 1 if single_purchase else clampi(on_shelf, 1, 3)
	surface.surface_label_centered(labels["edition"], Rect2(label_x, rect.end.y - 21, label_width, 9), 8, C_SOFT if sold_out else accent.lightened(0.48))
	if enabled:
		surface.surface_add_hit(rect, "scratch_buy", action_index, false)
	for count in range(2, quantity + 1):
		var button_width := (rect.size.x - 6) * 0.5
		var button_x := rect.position.x + 2 + (button_width + 2) * (count - 2)
		var button := Rect2(button_x, rect.end.y - 12, button_width, 10)
		var index := action_index + (count - 1) * 100
		var focused: bool = enabled and surface.surface_region_hovered("scratch_buy", index)
		surface.draw_rect(button, Color("#35756a") if focused else Color("#1d4734"))
		surface.draw_rect(button, C_TEAL if focused else Color("#52897d"), false, 1)
		surface.surface_label_centered("×2" if count == 2 else "×3", button, 8, C_WHITE if enabled else C_SOFT)
		if enabled:
			surface.surface_add_hit(button, "scratch_buy", index, false)


static func _stock_bubble_labels(cache: Dictionary, action_index: int, slot: Dictionary) -> Dictionary:
	var revision := [slot.price, slot.remaining, slot.get("gold_price", false),
		slot.type_id, slot.display_name, slot.has("product"), slot.get("series"), slot.get("product"), slot.get("edition")]
	var previous: Array = cache.get(action_index, [])
	if not previous.is_empty() and previous[0] == revision:
		return previous[1]
	var price := "%dg" % int(slot.price) if slot.get("gold_price", false) else "$%d" % int(slot.price)
	var inventory := "Sold out" if int(slot.remaining) <= 0 else "%d left" % int(slot.remaining)
	var names: Array = TICKET_LABELS.get(str(slot.type_id), [str(slot.display_name)])
	if slot.has("product"):
		names = [str(slot.series).capitalize(), str(slot.product).capitalize()]
	var edition := Edition.of(slot)
	var result := {"price": price, "inventory": inventory, "names": names,
		"edition": "First Ed." if edition == Edition.FIRST else edition}
	if cache.size() >= 11 and not cache.has(action_index):
		cache.erase(cache.keys()[0])
	cache[action_index] = [revision, result]
	return result


static func _print_view(item: Dictionary) -> Dictionary:
	return item.merged({"box": item.has("product"), "condition": "Untouched"}, true)


static func _paint_print(surface, item: Dictionary, rect: Rect2) -> void:
	StockArt.draw(surface, _print_view(item), rect, false, true, false)


static func _tray_print_area(tray: Rect2, stack_index: int) -> Rect2:
	return Rect2(tray.position + Vector2(9 + stack_index * 5, 8 - stack_index), Vector2(70, tray.size.y - 12))


static func output_tray_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(14, 352), Vector2(242, 39))


static func waste_basket_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(205, 319), Vector2(57, 72))


static func waste_basket_drop_rect(machine_rect: Rect2) -> Rect2:
	var basket := waste_basket_rect(machine_rect)
	return Rect2(basket.position + Vector2(7, 9), Vector2(basket.size.x - 14, basket.size.y - 18))


static func _marquee_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(11, 7), Vector2(machine_rect.size.x - 22, 51))


static func _stock_glass_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(14, 66), Vector2(242, 238))


static func _console_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(264, 66), Vector2(89, 265))


static func _mechanism_bay_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(14, 309), Vector2(242, 39))


static func _paint_waste_basket(surface, rect: Rect2) -> void:
	var metal := Color("#83878b")
	var dark := Color("#20262c")
	surface.draw_rect(Rect2(rect.position + Vector2(4, 13), Vector2(rect.size.x - 8, rect.size.y - 18)), dark)
	surface.draw_polygon([
		rect.position + Vector2(8, 18),
		rect.end - Vector2(8, rect.size.y - 18),
		rect.end - Vector2(14, 7),
		rect.position + Vector2(14, rect.size.y - 7),
	], [metal])
	for bar in range(4):
		var x := rect.position.x + 15 + bar * 9
		surface.draw_line(Vector2(x, rect.position.y + 22), Vector2(x - 2, rect.end.y - 11), dark, 2)
	surface.draw_rect(Rect2(rect.position + Vector2(4, 12), Vector2(rect.size.x - 8, 7)), metal.lightened(0.15))
	surface.draw_rect(Rect2(rect.position + Vector2(16, 5), Vector2(rect.size.x - 32, 8)), dark, false, 3)
	surface.surface_label_centered("USED PAPER", Rect2(rect.position + Vector2(-3, rect.size.y - 14), Vector2(rect.size.x + 6, 12)), 6, C_SOFT)
