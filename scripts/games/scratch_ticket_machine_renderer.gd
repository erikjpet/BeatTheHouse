class_name ScratchTicketMachineRenderer
extends RefCounted

# Draws the vending cabinet, stock glass, console, motorized shelf, timed ticket
# transfer, output tray, lighting, and discard basket from surface state.

const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const Edition := preload("res://scripts/core/scratch_print_edition.gd")
const C_WHITE := VisualStyleScript.WHITE
const C_SOFT := VisualStyleScript.SOFT
const C_YELLOW := VisualStyleScript.YELLOW
const C_PINK := VisualStyleScript.PINK
const C_TEAL := VisualStyleScript.TEAL
const DISPENSE_CHANNEL := "scratch_ticket_dispense"
const COLLECT_TRAY_ACTION := "scratch_collect_tray"
const DISPENSE_DURATION_MSEC := 1500
const HATCH_MSEC := 1050
const LOAD_TICKET_MSEC := 1850
const SEAL_MSEC := 750
const ALARM_AMBER := Color("#ffb64a")
const DESIGN := Vector2(390, 478)
const CASE := Rect2(8, 9, 362, 450)
const LEAVE_BUTTON := {"x": 253, "y": 299, "w": 105, "h": 34}


static func draw(surface, state: Dictionary, heat_glow: float) -> void:
	surface.surface_begin_design_space(DESIGN)
	var machine_rect := CASE
	var pulse := 0.58 + absf(sin(float(surface.surface_flicker()) * 2.3)) * 0.34
	var controls_rect := _console_rect(machine_rect)
	for x in [30, 333]:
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
	_draw_light_rails(surface, machine_rect, pulse, heat_glow)
	_draw_marquee(surface, _marquee_rect(machine_rect), pulse)
	_draw_camera(surface, state, Vector2(319, 39), heat_glow)

	var stock: Array = state.get("scratch_stock", []) if typeof(state.get("scratch_stock", [])) == TYPE_ARRAY else []
	var glass := _stock_glass_rect(machine_rect)
	_draw_stock_gallery(surface, state, stock, glass)
	_draw_delivery_mechanism(surface, state, machine_rect, glass)
	_draw_stock_loader(surface, state, glass)
	_draw_output_tray(surface, state, output_tray_rect(machine_rect), pulse)

	var basket := Rect2(machine_rect.position + Vector2(267, 328), Vector2(56, 58))
	_paint_waste_basket(surface, basket)
	var collection := Rect2(machine_rect.position + Vector2(246, 384), Vector2(103, 12))
	var complete := bool(state.get("scratch_collection_complete", false))
	surface.surface_label_centered(str(state.get("scratch_collection_status", "0/6 PRINTS FOUND")), collection, 6, C_YELLOW if not complete else Color("#fff3a0"))
	_draw_touch_console(surface, state, controls_rect, pulse, heat_glow)
	_draw_feeder_display(surface, state, machine_rect.position + Vector2(14, 398))


static func _loader_elapsed(surface, state: Dictionary) -> int:
	var started := int(state.get("restock_started_msec", -1))
	if started < 0 or state.get("restock_slots", []).is_empty() or state.get("scratch_reduce_motion", false): return -1
	var elapsed := int(surface.surface_simulation_time_msec()) - started
	var tickets: Array = state.get("restock_slots", [])
	var duration := HATCH_MSEC + tickets.size() * LOAD_TICKET_MSEC + SEAL_MSEC
	return elapsed if elapsed >= 0 and elapsed < duration else -1


static func _landed_count(elapsed: int, count: int) -> int:
	if elapsed < 0:
		return count
	return clampi(floori(float(elapsed - HATCH_MSEC) / LOAD_TICKET_MSEC), 0, count)


static func _draw_stock_loader(surface, state: Dictionary, glass: Rect2) -> void:
	var elapsed := _loader_elapsed(surface, state)
	var load: Array = state.get("restock_slots", [])
	if elapsed < 0 and _lift_busy(surface, state):
		return
	# The feed cassette sits below the purchase lift. Its striped door reveals the
	# magazine under glass, even on a check where there is no sheet to pick up.
	var door := Rect2(glass.position.x + 8, glass.end.y + 14, glass.size.x - 16, 22)
	var seal_time := elapsed - HATCH_MSEC - load.size() * LOAD_TICKET_MSEC
	var opening := smoothstep(0, HATCH_MSEC, elapsed) * (1.0 - smoothstep(0, SEAL_MSEC, seal_time))
	surface.draw_rect(door.grow(1), Color("#9aaba3"))
	surface.draw_rect(door, Color("#111f25"))
	var landed := _landed_count(elapsed, load.size())
	var clock := 0.0 if state.get("scratch_reduce_motion", false) else float(surface.surface_simulation_time_msec()) * 0.003
	var ready := bool(state.get("feeder_ready", false))
	var lamp := C_YELLOW if ready or elapsed >= 0 else C_TEAL
	var magazine := door.position + Vector2(19, 12)
	var carrier := Vector2(door.end.x - 16, magazine.y)
	if opening > 0:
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
	var height := (glass.size.y - 8.0) / stock.size()
	var shelf := Rect2(glass.position + Vector2(4, 4 + slot * height), Vector2(glass.size.x - 8, height - 2))
	var t := float((elapsed - HATCH_MSEC) % LOAD_TICKET_MSEC) / LOAD_TICKET_MSEC
	var top := Vector2(carrier.x, shelf.get_center().y)
	var pickup := magazine.lerp(carrier, smoothstep(0.0, 0.32, t))
	var center := pickup.lerp(top, smoothstep(0.32, 0.68, t))
	center = center.lerp(Vector2(shelf.position.x + 21, top.y), smoothstep(0.68, 0.96, t))
	surface.draw_rect(Rect2(Vector2(carrier.x - 4, minf(carrier.y, center.y)), Vector2(8, absf(carrier.y - center.y))), Color("#567077"))
	if t > 0.32:
		surface.draw_line(Vector2(carrier.x, center.y + 8), center + Vector2(-21, 8), C_YELLOW, 3)
	_paint_tray_ticket(surface, stock[slot], Rect2(center - Vector2(19, 8), Vector2(38, 16)), 1.0)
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
	var display := Rect2(at, Vector2(334, 45))
	surface.draw_rect(display.grow(2), Color("#96a19a"))
	surface.draw_rect(display, Color("#102329"))
	surface.draw_rect(Rect2(at, Vector2(3, 45)), ink)
	surface.surface_label(caption, at + Vector2(9, 15), 10, ink)
	surface.surface_label(detail, at + Vector2(9, 35), 9, C_WHITE)
	# One indicator per committed sheet. It fills only after the slot is seated.
	for i in load.size():
		var pip := Rect2(at + Vector2(318 - i * 13, 6), Vector2(8, 9))
		surface.draw_rect(pip, ink, false, 1)
		if i < fed:
			surface.draw_rect(pip.grow(-2), ink)
	if elapsed >= 0:
		var duration := HATCH_MSEC + load.size() * LOAD_TICKET_MSEC + SEAL_MSEC
		surface.draw_rect(Rect2(at + Vector2(4, 42), Vector2(329.0 * elapsed / duration, 2)), ink)


static func _draw_camera(surface, state: Dictionary, mount: Vector2, heat_glow: float) -> void:
	var watching := not str(state.get("line", "")).is_empty()
	var now := int(surface.surface_simulation_time_msec())
	var quiet := bool(state.get("scratch_reduce_motion", false))
	var alarm := watching and int(state.get("alarm_tick_msec", -1)) >= 0
	var gaze := -3.0 if watching else 0.0 if quiet else 3.0 * sin(now * 0.0009)
	var lens := mount + Vector2(gaze - 4, 3 if watching else 0)
	# Suspended pan head and recessed lens. A separate amber beacon sits on the arm.
	surface.draw_rect(Rect2(mount + Vector2(9, -15), Vector2(17, 6)), Color("#c7cfbf"))
	surface.draw_line(mount + Vector2(20, -12), mount + Vector2(15, 4), Color("#41545c"), 5)
	surface.draw_circle(mount + Vector2(15, 4), 5, Color("#adb9b2"))
	var body := Rect2(mount + Vector2(-23, -11), Vector2(36, 24))
	surface.draw_rect(body.grow(2), Color("#17252e"))
	surface.draw_rect(body, Color("#94a3a0"))
	surface.draw_rect(body.grow(-3), Color("#263b45"))
	surface.draw_circle(lens, 9, Color("#627c80"))
	surface.draw_circle(lens, 7, Color("#09181f"))
	surface.draw_circle(lens, 4, C_TEAL)
	surface.draw_circle(lens + Vector2(-2, -2), 1.6, C_WHITE)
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


static func _draw_light_rails(surface, machine_rect: Rect2, pulse: float, heat_glow: float) -> void:
	var left := Rect2(machine_rect.position + Vector2(5, 58), Vector2(4, machine_rect.size.y - 77))
	var right := Rect2(machine_rect.position + Vector2(machine_rect.size.x - 9, 58), Vector2(4, machine_rect.size.y - 77))
	var rail_color := Color(C_TEAL, 0.48 + pulse * 0.36).lerp(ALARM_AMBER, heat_glow)
	for rail in [left, right]:
		if heat_glow > 0.0:
			surface.draw_rect(rail.grow(5), Color(ALARM_AMBER, 0.26 * heat_glow))
		surface.draw_rect(rail.grow(2), Color("#071019"))
		surface.draw_rect(rail, rail_color)
	for dot in range(7):
		var y := machine_rect.position.y + 76.0 + float(dot) * 42.0
		var color := C_YELLOW if dot % 2 == 0 else C_PINK
		surface.draw_circle(Vector2(machine_rect.position.x + 7, y), 1.7, Color(color.r, color.g, color.b, 0.50 + pulse * 0.40))
		surface.draw_circle(Vector2(machine_rect.end.x - 7, y), 1.7, Color(color.r, color.g, color.b, 0.50 + pulse * 0.40))


static func _draw_marquee(surface, rect: Rect2, pulse: float) -> void:
	surface.draw_rect(rect, Color("#071019"))
	surface.draw_rect(rect.grow(-3), Color("#d82958"))
	surface.draw_rect(Rect2(rect.position + Vector2(5, 5), Vector2(rect.size.x - 10, 3)), Color("#ffdf59"))
	var star := rect.position + Vector2(35, 25)
	surface.draw_colored_polygon(PackedVector2Array([
		star + Vector2(0, -12), star + Vector2(3, -3), star + Vector2(14, 0), star + Vector2(3, 3),
		star + Vector2(0, 12), star + Vector2(-3, 3), star + Vector2(-14, 0), star + Vector2(-3, -3)
	]), C_YELLOW)
	for bulb in range(16):
		var x := rect.position.x + 8.0 + float(bulb) * (rect.size.x - 16.0) / 15.0
		surface.draw_circle(Vector2(x, rect.end.y - 5), 2.1, Color(1.0, 0.83, 0.28, 0.58 + pulse * 0.40))
	surface.surface_label_centered("LUCKY ROAD", Rect2(rect.position + Vector2(6, 9), Vector2(rect.size.x - 12, 27)), 23, C_WHITE)
	surface.surface_label_centered("INSTANT SCRATCH TICKETS", Rect2(rect.position + Vector2(6, 36), Vector2(rect.size.x - 12, 11)), 8, Color("#fff2cc"))


static func _draw_stock_gallery(surface, state: Dictionary, stock: Array, glass: Rect2) -> void:
	surface.draw_rect(glass.grow(4), Color("#c7d6df"))
	surface.draw_rect(glass.grow(2), Color("#14283a"))
	surface.draw_rect(glass, Color("#05090f"))
	var row_height := (glass.size.y - 8.0) / float(maxi(1, stock.size()))
	var load: Array = state.get("restock_slots", [])
	var elapsed := _loader_elapsed(surface, state)
	var landed := _landed_count(elapsed, load.size())
	for index in range(stock.size()):
		if typeof(stock[index]) != TYPE_DICTIONARY:
			continue
		var row := Rect2(glass.position + Vector2(4, 4 + float(index) * row_height), Vector2(glass.size.x - 8, row_height - 2))
		var incoming := 0
		for sheet in range(landed, load.size()):
			if int(load[sheet]) == index:
				incoming += 1
		_paint_stock_row(surface, stock[index], row, index, int(stock[index].get("source_stock_index", index)), incoming)
	# Tempered-glass reflection and the little anti-tamper seal make the cabinet
	# read as a real merchandise machine instead of a flat menu.
	surface.draw_polygon([
		glass.position + Vector2(5, 2),
		glass.position + Vector2(24, 2),
		glass.position + Vector2(88, glass.size.y - 2),
		glass.position + Vector2(66, glass.size.y - 2),
	], [Color(0.72, 0.94, 1.0, 0.075)])
	var seal := Rect2(glass.end - Vector2(31, 13), Vector2(27, 9))
	surface.draw_rect(seal, Color("#e8f2f4"))
	surface.surface_label_centered("SEALED", seal, 5, Color("#243746"))


static func _lift_busy(surface, state: Dictionary) -> bool:
	return surface.surface_animation_active(DISPENSE_CHANNEL) or (int(state.get("scratch_tray_count", 0)) > 0 and not bool(state.get("scratch_tray_ready", true)))


static func _draw_touch_console(surface, state: Dictionary, rect: Rect2, pulse: float, heat_glow: float) -> void:
	surface.draw_rect(rect, Color("#071019"))
	surface.draw_rect(rect, Color("#8db7cb"), false, 2)
	var screen := Rect2(rect.position + Vector2(5, 5), Vector2(rect.size.x - 10, 66))
	surface.draw_rect(screen, Color("#041c25"))
	surface.draw_rect(screen, Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, 0.55 + pulse * 0.30), false, 2)
	var tray_count := int(state.get("scratch_tray_count", 0))
	var dispensing := _lift_busy(surface, state)
	var status := "LIFTING" if dispensing else "COLLECT" if tray_count > 0 else "SELECT"
	var status_color := C_YELLOW if dispensing or tray_count > 0 else Color("#69efb3")
	surface.surface_label_centered("FEEDER ARMED" if state.get("feeder_ready", false) else "LUCKY ROAD", Rect2(screen.position + Vector2(2, 7), Vector2(screen.size.x - 4, 10)), 8, Color("#b9f7ff"))
	surface.surface_label_centered(status, Rect2(screen.position + Vector2(2, 23), Vector2(screen.size.x - 4, 17)), 10, status_color)
	var loading: Array = state.get("restock_slots", [])
	var pending := loading.size() - _landed_count(_loader_elapsed(surface, state), loading.size())
	var available := maxi(0, int(state.get("scratch_stock_available", 0)) - pending)
	surface.surface_label_centered("%d IN STOCK" % available, Rect2(screen.position + Vector2(2, 48), Vector2(screen.size.x - 4, 12)), 9, C_SOFT)
	var line := str(state.get("line", ""))
	var front := line == "front"
	var vince := bool(state.get("scratch_scalper_present", false))
	var button := Rect2(rect.position + Vector2(5, 79), Vector2(rect.size.x - 10, 58))
	if state.has("sal_gold"):
		surface.draw_rect(button, Color("#12453e"))
		surface.draw_rect(button, C_TEAL, false, 1)
		surface.surface_label_centered("GOLD", Rect2(button.position, Vector2(button.size.x, 24)), 9, C_WHITE)
		surface.surface_label_centered(str(state.sal_gold), Rect2(button.position + Vector2(0, 19), Vector2(button.size.x, 30)), 14, C_YELLOW)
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
		surface.surface_label_centered(caption[row], Rect2(button.position + Vector2(0, 5 + row * 16), Vector2(button.size.x, 14)), 9, C_WHITE)
	var security := "CAM · SWEEP" if line.is_empty() else "REC   HEAT %02d" % int(state.get("queue_heat", 0))
	surface.draw_rect(Rect2(button.position + Vector2(3, 38), Vector2(button.size.x - 6, 16)), Color("#15232b").lerp(Color("#88460e"), heat_glow))
	surface.surface_label_centered(security, Rect2(button.position + Vector2(0, 40), Vector2(button.size.x, 12)), 8, C_TEAL if line.is_empty() else C_YELLOW.lerp(Color("#fff6de"), heat_glow))
	if line != "checkout":
		surface.surface_add_hit(button, "scratch_wait", 0)
	var mat := Rect2(rect.position + Vector2(5, 148), Vector2(rect.size.x - 10, 30))
	surface.draw_rect(mat, Color("#43334d"))
	surface.draw_rect(mat, Color("#aa8fba"), false, 1)
	surface.surface_label_centered("SCRATCH MAT", mat, 10, C_WHITE)
	surface.surface_add_hit(mat, "open_inventory_scratch", 0)
	var cash := Rect2(mat.position + Vector2(0, 36), mat.size)
	_draw_cash_button(surface, state, cash)


static func _draw_cash_button(surface, state: Dictionary, cash: Rect2) -> void:
	var amount := int(state.get("cabinet_cashout", 0))
	surface.draw_rect(cash, Color("#215640") if amount > 0 else Color("#212b30"))
	var label := "CASH WINNERS" if amount <= 0 else "CASH %d GOLD" % amount if state.has("sal_gold") else "CASH $%d" % amount
	surface.surface_label_centered(label, cash, 9, C_WHITE if amount > 0 else C_SOFT)
	if amount > 0:
		surface.draw_rect(cash, C_TEAL, false, 1)
		surface.surface_add_hit(cash, "cash_in_tickets", 0)


static func _draw_delivery_mechanism(surface, state: Dictionary, machine_rect: Rect2, glass: Rect2) -> void:
	var bay := _mechanism_bay_rect(machine_rect)
	surface.draw_rect(bay, Color("#071019"))
	surface.draw_rect(bay, Color("#6f8794"), false, 2)
	var rail_x := glass.end.x - 11.0
	surface.draw_line(Vector2(rail_x, glass.position.y + 6), Vector2(rail_x, bay.end.y - 4), Color("#748a98"), 3)
	surface.draw_line(Vector2(rail_x + 5, glass.position.y + 6), Vector2(rail_x + 5, bay.end.y - 4), Color("#263743"), 2)
	for notch in range(12):
		var y := glass.position.y + 9.0 + float(notch) * 21.0
		surface.draw_line(Vector2(rail_x - 2, y), Vector2(rail_x + 8, y), Color("#9fb2bd"), 1)
	if not bool(surface.surface_animation_active(DISPENSE_CHANNEL)):
		var parked := Rect2(Vector2(glass.position.x + 5, bay.position.y + 3), Vector2(glass.size.x - 17, 7))
		surface.draw_rect(parked, Color("#9ba8ae"))
		surface.draw_rect(parked, Color("#d9e2e5"), false, 1)
		return
	var elapsed_msec := int(surface.surface_elapsed(DISPENSE_CHANNEL) * 1000.0)
	var event := _active_dispense_event(state, elapsed_msec)
	if event.is_empty():
		return
	var local_msec := elapsed_msec - int(event.get("start_msec", 0))
	var rows := maxi(1, state.get("scratch_stock", []).size())
	var slot := clampi(int(event.get("slot", 0)), 0, rows - 1)
	var row_height := (glass.size.y - 8.0) / rows
	var pickup_y := glass.position.y + 4.0 + (float(slot) + 0.5) * row_height
	var parked_y := bay.position.y + 4.0
	var lift_arrive := maxi(1, int(event.get("lift_arrive_msec", 470)))
	var pickup_end := maxi(lift_arrive + 1, int(event.get("pickup_msec", 650)))
	var lower_start := maxi(pickup_end + 1, int(event.get("lower_start_msec", 720)))
	var tray_land := maxi(lower_start + 1, int(event.get("tray_land_msec", 1360)))
	var shelf_y := parked_y
	if local_msec < lift_arrive:
		shelf_y = lerpf(parked_y, pickup_y, _ease_in_out_cubic(float(local_msec) / float(lift_arrive)))
	elif local_msec < lower_start:
		shelf_y = pickup_y
	elif local_msec < tray_land:
		shelf_y = lerpf(pickup_y, parked_y, _ease_in_out_cubic(float(local_msec - lower_start) / float(tray_land - lower_start)))
	var shelf_extension := 0.62
	if local_msec >= lift_arrive and local_msec < pickup_end:
		shelf_extension = lerpf(0.62, 1.0, clampf(float(local_msec - lift_arrive) / float(pickup_end - lift_arrive), 0.0, 1.0))
	elif local_msec >= pickup_end:
		shelf_extension = 1.0
	var shelf_width := (glass.size.x - 17.0) * shelf_extension
	var shelf := Rect2(Vector2(glass.end.x - 11.0 - shelf_width, shelf_y - 3.0), Vector2(shelf_width, 8))
	surface.draw_rect(shelf.grow(3), Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, 0.14))
	surface.draw_rect(shelf, Color("#aebbc1"))
	surface.draw_rect(shelf, Color("#edf5f7"), false, 1)
	surface.draw_circle(Vector2(rail_x + 2, shelf_y + 1), 5, Color("#f1bd48"))
	var ticket: Dictionary = event.get("ticket", {}) if typeof(event.get("ticket", {})) == TYPE_DICTIONARY else {}
	if local_msec >= lift_arrive and not ticket.is_empty():
		var ticket_size := Vector2(62, 19)
		var ticket_pos := Vector2(shelf.position.x + 8, shelf.position.y - ticket_size.y + 2)
		if local_msec >= tray_land:
			var drop_t := clampf(float(local_msec - tray_land) / float(maxi(1, DISPENSE_DURATION_MSEC - tray_land)), 0.0, 1.0)
			ticket_pos = ticket_pos.lerp(output_tray_rect(machine_rect).position + Vector2(44, 8), _ease_out_cubic(drop_t))
		_paint_tray_ticket(surface, ticket, Rect2(ticket_pos, ticket_size), 1.0)


static func _draw_output_tray(surface, state: Dictionary, rect: Rect2, pulse: float) -> void:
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
		var ticket_rect := Rect2(rect.position + Vector2(13.0 + float(index) * 5.0, 9.0 - float(index) * 2.0), Vector2(92, 22))
		_paint_tray_ticket(surface, ticket, ticket_rect, 0.96)
	var total := int(state.get("scratch_tray_count", tray.size()))
	var dispensing := _lift_busy(surface, state)
	var label := "LIFT IN MOTION" if dispensing else "COLLECT TICKETS  •  %d" % total if total > 0 else "DELIVERY TRAY"
	var color := C_YELLOW if dispensing or total > 0 else C_SOFT
	surface.surface_label_centered(label, Rect2(rect.position + Vector2(4, rect.size.y - 14), Vector2(rect.size.x - 8, 10)), 6, color)
	if total > 0 and not dispensing:
		surface.draw_rect(rect.grow(2), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.35 + pulse * 0.30), false, 2)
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
	var elapsed_msec := int(surface.surface_elapsed(DISPENSE_CHANNEL) * 1000.0)
	var events: Array = state.get("scratch_dispense_events", []) if typeof(state.get("scratch_dispense_events", [])) == TYPE_ARRAY else []
	for event_value in events:
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		var local := elapsed_msec - int(event.get("start_msec", 0))
		if local < int(event.get("tray_land_msec", 1360)):
			hidden[str(event.get("ticket_id", ""))] = true
	return hidden


static func _paint_stock_row(surface, slot: Dictionary, rect: Rect2, display_index: int, action_index: int, incoming: int) -> void:
	if slot.get("empty_bay", false):
		surface.draw_rect(rect, Color("#0b1820"))
		surface.draw_line(Vector2(rect.position.x, rect.end.y - 1), rect.end - Vector2(0, 1), Color("#354552"), 2)
		return
	var palette: Dictionary = slot.get("palette", {}) if typeof(slot.get("palette", {})) == TYPE_DICTIONARY else {}
	var paper := Color(str(palette.get("paper", "#fff2c7")))
	var ink := Color(str(palette.get("ink", "#35152e")))
	var accent := Color(str(palette.get("accent", "#ef3156")))
	var trim := Color(str(palette.get("trim", "#f5c843")))
	var remaining := int(slot.get("remaining", 0))
	var feeding := mini(remaining, incoming)
	var on_shelf := remaining - feeding
	var sold_out := on_shelf <= 0
	var hovered := bool(surface.surface_region_hovered("scratch_buy", action_index))
	surface.draw_rect(rect, Color("#112233") if not hovered else Color("#19394d"))
	surface.draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.56 if hovered else 0.28), false, 1)
	var ticket := Rect2(rect.position + Vector2(3, 3), Vector2(35, rect.size.y - 6))
	surface.draw_rect(Rect2(ticket.position + Vector2(2, 2), ticket.size), Color(0.0, 0.0, 0.0, 0.46))
	surface.draw_rect(ticket, paper.darkened(0.62) if on_shelf == 0 else paper)
	surface.draw_rect(Rect2(ticket.position, Vector2(ticket.size.x, maxf(6.0, ticket.size.y * 0.30))), Color(accent.r, accent.g, accent.b, 0.36 if on_shelf == 0 else 1.0))
	for mark in range(3):
		surface.draw_circle(ticket.position + Vector2(8 + mark * 9, ticket.size.y * 0.70), 1.8, Color(trim.r, trim.g, trim.b, 0.30 if sold_out else 0.84))
	if slot.has("product"):
		var seam := ticket.end - Vector2(5, 2)
		surface.draw_line(seam, Vector2(seam.x, ticket.position.y + 2), ink, 2)
	surface.surface_label(_stock_label(slot) + " · " + Edition.of(slot), rect.position + Vector2(42, 9), 8, C_WHITE)
	var stock_label := "OUT" if sold_out else "$%d  %d LEFT" % [int(slot.get("price", 1)), on_shelf]
	if slot.get("gold_price", false) and not sold_out:
		stock_label = "%d GOLD  ·  %d LEFT" % [int(slot.price), on_shelf]
	if feeding > 0:
		stock_label = "%d + %d LOADING" % [on_shelf, feeding]
	surface.surface_label(stock_label, rect.position + Vector2(42, rect.size.y - 1), 8, C_PINK if sold_out else C_SOFT)
	var select := Rect2(rect.end - Vector2(22, rect.size.y - 4), Vector2(18, rect.size.y - 8))
	surface.draw_rect(select, Color("#43131b") if sold_out else Color("#126544"))
	surface.draw_rect(select, C_PINK if sold_out else Color("#62e3a2"), false, 1 if not hovered else 2)
	surface.surface_label_centered(str(display_index + 1), select, 8, C_WHITE)
	if slot.get("recent_delivery", false) and on_shelf > 0:
		surface.draw_rect(rect, C_TEAL, false, 2)
	if not sold_out and not slot.get("blocked", false):
		surface.surface_add_hit(rect, "scratch_buy", action_index)
		for quantity in range(2, 1 if slot.get("gold_price", false) else mini(3, on_shelf) + 1):
			var quantity_rect := Rect2(rect.position + Vector2(rect.size.x - 50.0 - float(quantity - 2) * 25.0, rect.size.y - 15.0), Vector2(23, 14))
			surface.draw_rect(quantity_rect, Color("#1d4734"))
			surface.draw_rect(quantity_rect, Color("#62e3a2"), false, 1)
			surface.surface_label_centered("×%d" % quantity, quantity_rect, 8, C_WHITE)
			surface.surface_add_hit(quantity_rect, "scratch_buy", action_index + (quantity - 1) * 100)


static func _paint_tray_ticket(surface, ticket: Dictionary, rect: Rect2, alpha: float) -> void:
	var face: Dictionary = ticket.get("face", {}) if typeof(ticket.get("face", {})) == TYPE_DICTIONARY else {}
	var palette: Dictionary = face.get("palette", ticket.get("palette", {})) if typeof(face.get("palette", ticket.get("palette", {}))) == TYPE_DICTIONARY else {}
	var paper := Color(str(palette.get("paper", "#fff2c7")))
	var accent := Color(str(palette.get("accent", "#ef3156")))
	surface.draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size), Color(0.0, 0.0, 0.0, 0.30 * alpha))
	surface.draw_rect(rect, Color(paper.r, paper.g, paper.b, alpha))
	surface.draw_rect(Rect2(rect.position, Vector2(rect.size.x, maxf(5.0, rect.size.y * 0.28))), Color(accent.r, accent.g, accent.b, alpha))
	surface.draw_rect(rect, Color(accent.r, accent.g, accent.b, alpha), false, 1)
	surface.surface_label(str(ticket.get("display_name", "TICKET")).to_upper().left(13), rect.position + Vector2(5, rect.size.y - 5), 5, Color("#251722"))


static func output_tray_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(14, 352), Vector2(220, 39))


static func waste_basket_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(205, 319), Vector2(57, 72))


static func waste_basket_drop_rect(machine_rect: Rect2) -> Rect2:
	var basket := waste_basket_rect(machine_rect)
	return Rect2(basket.position + Vector2(7, 9), Vector2(basket.size.x - 14, basket.size.y - 18))


static func _marquee_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(11, 7), Vector2(machine_rect.size.x - 22, 51))


static func _stock_glass_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(14, 66), Vector2(220, 238))


static func _console_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(242, 66), Vector2(111, 265))


static func _mechanism_bay_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(14, 309), Vector2(220, 39))


static func _stock_label(slot: Dictionary) -> String:
	if slot.has("product"):
		return str(slot.display_name).to_upper()
	match str(slot.get("type_id", "")):
		"crossword_corner": return "CROSSWORD"
		"high_roller_holdem": return "HIGH ROLLER"
		"golden_vault": return "GOLD VAULT"
	return str(slot.get("display_name", "TICKET")).to_upper().left(13)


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


static func _ease_in_out_cubic(value: float) -> float:
	var t := clampf(value, 0.0, 1.0)
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5


static func _ease_out_cubic(value: float) -> float:
	var inverse := 1.0 - clampf(value, 0.0, 1.0)
	return 1.0 - inverse * inverse * inverse
