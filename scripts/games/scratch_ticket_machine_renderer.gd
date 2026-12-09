class_name ScratchTicketMachineRenderer
extends RefCounted

# Draws the vending cabinet, stock glass, console, motorized shelf, timed ticket
# transfer, output tray, lighting, and discard basket from surface state.

const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const StockArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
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
const Layout := preload("res://scripts/games/scratch_vending_layout.gd")
const DESIGN := Vector2(1060, 520)
const CASE := Rect2(4, 3, 1052, 514)
const GLASS := Rect2(14, 61, 1032, 361)
const TRAY := Rect2(19, 447, 237, 51)
const LEAVE_BUTTON := {"x":935, "y":449, "w":104, "h":49}
const CREAM := Color("#f2e5c3")
const INK := Color("#152635")
const RED := Color("#9c283e")
const BRASS := Color("#d5b16b")


static func draw(surface, state: Dictionary, heat_glow: float) -> void:
	surface.surface_begin_design_space(DESIGN)
	var stock: Array = state.get("scratch_stock", [])
	var now := int(surface.surface_elapsed(DISPENSE_CHANNEL) * 1000.0)
	var sale := _active_dispense_event(state, now) if surface.surface_animation_active(DISPENSE_CHANNEL) and not state.get("scratch_reduce_motion", false) else {}
	var load: Array = state.get("restock_slots", [])
	var elapsed := _loader_elapsed(surface, state)
	var landed := _landed_count(elapsed, load.size())
	_draw_case(surface, state, heat_glow, sale, elapsed, landed)
	for i in stock.size():
		var incoming := 0
		for j in range(landed, load.size()):
			if int(load[j]) == i: incoming += 1
		var moving := not sale.is_empty() and int(sale.slot) == i
		var lifted := moving and now - int(sale.start_msec) >= int(sale.get("lift_arrive_msec", 470))
		_draw_product(surface, stock[i], i, incoming, moving, lifted, not sale.is_empty())
	_draw_controls(surface, state)
	_draw_tray(surface, state)
	if not sale.is_empty():
		_draw_sale(surface, state, stock, sale, now - int(sale.start_msec))
	elif elapsed >= 0:
		_draw_refill(surface, stock, load, elapsed, landed)


static func _draw_case(c, state: Dictionary, heat_glow: float, sale: Dictionary, elapsed: int, landed: int) -> void:
	c.draw_rect(CASE, Color("#371924"))
	c.draw_rect(CASE.grow(-2), RED)
	c.draw_rect(CASE.grow(-4), BRASS, false, 2)
	var head := Rect2(12, 8, 1036, 32)
	c.draw_rect(head, Color("#681f34"))
	for i in 5:
		c.draw_rect(Rect2(23 + i * 9, 14 + i % 2 * 8, 8, 8), BRASS)
	c.surface_label("LUCKY ROAD", Vector2(80, 32), 23, CREAM)
	c.surface_label("TICKET EXCHANGE", Vector2(230, 30), 13, BRASS)
	var status := str(state.get("sal_receipt", state.get("last_delivery", "")))
	if state.get("feeder_ready", false): status = "Feeder ready"
	if status.is_empty() and int(state.get("restock_event_count", 0)) > 0: status = str(state.get("restock_result", ""))
	if status.is_empty(): status = "Supply check every 2 minutes" if state.has("sal_gold") else str(state.get("scratch_collection_status", ""))
	var stock: Array = state.get("scratch_stock", [])
	var deliveries: Array = state.get("restock_slots", [])
	if not sale.is_empty() and int(sale.slot) < stock.size():
		status = "Dispensing  ·  %s" % stock[int(sale.slot)].display_name
	elif elapsed >= 0 and landed < deliveries.size() and int(deliveries[landed]) < stock.size():
		status = "Restocking  ·  %s" % stock[int(deliveries[landed])].display_name
	c.surface_label_centered(status, Rect2(435, 11, 405, 24), 13, CREAM)
	c.surface_label_centered("%d IN STOCK" % int(state.get("scratch_stock_available", 0)), Rect2(846, 9, 124, 28), 15, C_WHITE)
	_draw_camera(c, state, Vector2(1005, 21), heat_glow)
	c.draw_rect(Rect2(10, 40, 1040, 393), INK)
	c.draw_rect(Rect2(10, 40, 1040, 393), BRASS, false, 2)
	for sealed in [false, true]:
		var x := GLASS.position.x + (GLASS.size.x * Layout.PACK_BANK if sealed else 0.0)
		var w := GLASS.size.x * (1.0 - Layout.PACK_BANK if sealed else Layout.PACK_BANK)
		c.draw_rect(Rect2(x + 4, 44, w - 8, 17), Color("#493444") if sealed else Color("#214d4e"))
		c.surface_label("SEALED PACKS & BUNDLES" if sealed else "SINGLE TICKETS", Vector2(x + 12, 57), 12, CREAM)
	c.draw_line(Vector2(19, 428), Vector2(1040, 428), Color("#88a8aa"), 2)
	c.draw_line(Vector2(19, 432), Vector2(1040, 432), Color("#171b24"), 2)


static func _art_area(tile: Rect2) -> Rect2:
	return Rect2(tile.position + Vector2(7, 22), tile.size - Vector2(14, 64))


static func _print(c, item: Dictionary, area: Rect2) -> void:
	var display := item.merged({"box":item.has("product"), "condition":"Untouched"}, true)
	StockArt.draw(c, display, area, false, true, false)


static func _draw_product(c, slot: Dictionary, i: int, incoming: int, moving: bool, lifted: bool, dispensing: bool) -> void:
	var tile := Layout.bay(GLASS, i)
	var left := maxi(0, int(slot.get("remaining", 0)) - incoming)
	var ink := INK if left > 0 else Color("#b1adb0")
	var accent := Color(str(slot.get("palette", {}).get("accent", "#bb9870")))
	var action_index := int(slot.get("source_stock_index", i))
	var enabled: bool = left > 0 and not dispensing and not slot.get("blocked", false)
	var hover: bool = enabled and bool(c.surface_region_hovered("scratch_buy", action_index))
	c.draw_rect(tile, CREAM if left > 0 else Color("#303944"))
	var art := _art_area(tile)
	c.draw_rect(Rect2(tile.position + Vector2.ONE * 2, Vector2(tile.size.x - 4, art.end.y - tile.position.y)), Color("#fff6de") if left else Color("#46505a"))
	c.draw_rect(Rect2(tile.position, Vector2(tile.size.x, 3)), accent)
	if not lifted or left > 0:
		_print(c, slot, art)
		if left == 0 and not moving: c.draw_rect(art, Color(0.12, 0.15, 0.18, 0.48))
	if moving or hover or (left > 0 and slot.get("recent_delivery", false)):
		c.draw_rect(tile, C_YELLOW if moving else C_TEAL, false, 3)
	var price := "%d gold" % int(slot.price) if slot.get("gold_price", false) else "$%d" % int(slot.price)
	c.surface_label(price, tile.position + Vector2(8, 19), 15, ink)
	var availability := "%d left" % left
	if incoming > 0: availability = "Loading"
	elif left == 0: availability = "Sold out"
	var stock_rect := Rect2(tile.end.x - 73, tile.position.y + 4, 68, 18)
	c.surface_label_centered(availability, stock_rect, 13, Color("#26554a") if left else Color("#f3c8c3"))
	c.surface_label_centered(str(slot.get("display_name", "Ticket")), Rect2(tile.position.x + 3, tile.end.y - 39, tile.size.x - 6, 21), 16, ink)
	var single_purchase: bool = slot.has("product") or slot.get("gold_price", false)
	var max_quantity := 1 if single_purchase else clampi(left, 1, 3)
	var quantity_size := Vector2(31, 19)
	var edition_row := Rect2(tile.position.x + 5, tile.end.y - 22, tile.size.x - 10, 19)
	var quantity_width := (max_quantity - 1) * (quantity_size.x + 4)
	edition_row.size.x -= quantity_width
	c.surface_label_centered(Edition.of(slot), edition_row, 12, ink)
	if enabled:
		c.surface_add_hit(tile, "scratch_buy", action_index, false)
	for quantity in range(2, max_quantity + 1):
		var button_left := edition_row.end.x + 4 + (quantity - 2) * (quantity_size.x + 4)
		var button := Rect2(Vector2(button_left, edition_row.position.y), quantity_size)
		var button_index := action_index + (quantity - 1) * 100
		var focused: bool = enabled and c.surface_region_hovered("scratch_buy", button_index)
		c.draw_rect(button, Color("#307066") if focused else Color("#234c48") if enabled else Color("#52595a"))
		c.draw_rect(button, C_TEAL if focused else BRASS, false, 1)
		c.surface_label_centered("×%d" % quantity, button, 13, C_WHITE)
		if enabled:
			c.surface_add_hit(button, "scratch_buy", button_index, false)


static func _key(c, rect: Rect2, label: String, action: String, enabled: bool) -> void:
	c.draw_rect(rect, Color("#204743") if enabled else Color("#32383e"))
	var focused: bool = enabled and c.surface_region_hovered(action, 0)
	c.draw_rect(rect, C_TEAL if focused else BRASS if enabled else Color("#59555a"), false, 2 if focused else 1)
	c.surface_label_centered(label, rect.grow(-3), 15, CREAM if enabled else C_SOFT)
	if enabled: c.surface_add_hit(rect, action, 0)


static func _draw_controls(c, state: Dictionary) -> void:
	var at_home := state.has("sal_gold")
	var line := str(state.get("line", ""))
	if at_home:
		c.surface_label_centered("Balance   %d gold" % int(state.sal_gold), Rect2(272, 447, 250, 51), 18, CREAM)
	else:
		var queue := "Wait behind Vince" if state.get("scratch_scalper_present", false) else "Join line"
		if line == "front": queue = "First in line · Leave"
		if line == "behind": queue = "Behind Vince · Leave"
		if line == "checkout": queue = "Checkout"
		_key(c, Rect2(270, 448, 222, 36), queue, "scratch_wait", line != "checkout")
		c.surface_label_centered("SECURITY    /    HEAT %02d" % int(state.get("queue_heat", 0)), Rect2(272, 484, 218, 17), 11, CREAM)
		_key(c, Rect2(505, 449, 142, 49), "Scratch mat", "open_inventory_scratch", true)
	var prize := int(state.get("cabinet_cashout", 0))
	var cash := "Cash winners" if prize <= 0 else ("Cash %d gold" if at_home else "Cash $%d") % prize
	_key(c, Rect2(665, 449, 248, 49), cash, "cash_in_tickets", prize > 0)


static func _tray_art(index: int) -> Rect2:
	return Rect2(TRAY.position + Vector2(5 + 6 * mini(index, 3), 3), Vector2(74, TRAY.size.y - 6))


static func _draw_tray(c, state: Dictionary) -> void:
	c.draw_rect(TRAY.grow(3), Color("#b48c5a"))
	c.draw_rect(TRAY, Color("#070e14"))
	c.draw_line(TRAY.position + Vector2(3, 4), Vector2(TRAY.end.x - 3, TRAY.position.y + 4), Color("#516373"), 3)
	var hidden := _hidden_dispensing_ids(c, state)
	var visible := []
	for item: Dictionary in state.get("scratch_tray_stack", []):
		if not hidden.has(str(item.get("id", ""))): visible.append(item)
	var first := maxi(0, visible.size() - 4)
	for i in range(first, visible.size()): _print(c, visible[i], _tray_art(i - first))
	var total := int(state.get("scratch_tray_count", 0))
	var busy: bool = c.surface_animation_active(DISPENSE_CHANNEL) or (total > 0 and not state.get("scratch_tray_ready", true))
	var label := "Collect  ·  %d" % total if total else "Delivery tray"
	if total == 0 and state.get("sealed_dispense", false): label = "Filed in bag"
	if busy: label = "Dispensing…"
	c.surface_label_centered(label, Rect2(TRAY.position + Vector2(91, 0), TRAY.size - Vector2(93, 0)), 15, C_YELLOW if busy or total else C_SOFT)
	if total > 0 and not busy:
		if c.surface_region_hovered(COLLECT_TRAY_ACTION, 0):
			c.draw_rect(TRAY.grow(3), C_TEAL, false, 2)
		c.surface_add_invisible_hit(TRAY, COLLECT_TRAY_ACTION, 0)


static func _draw_sale(c, state: Dictionary, stock: Array, event: Dictionary, ms: int) -> void:
	var slot := int(event.slot)
	if slot < 0 or slot >= stock.size(): return
	var tile := Layout.bay(GLASS, slot)
	var source := _art_area(tile)
	var item: Dictionary = stock[slot].merged(event.get("ticket", {}), true)
	var sequence := int(event.get("sequence_index", 0))
	var tray_count := int(state.get("scratch_tray_count", 0))
	var order_count := (state.get("scratch_dispense_events", []) as Array).size()
	var filed: bool = state.get("sealed_dispense", false)
	var dest := _tray_art(clampi(tray_count if filed else tray_count - order_count + sequence, 0, 3))
	var arrive := int(event.get("lift_arrive_msec", 470))
	var pick := int(event.get("pickup_msec", 650))
	var land := int(event.get("tray_land_msec", 1360))
	var start := _grip(item, dest)
	var contact := _grip(item, source)
	var rail := Vector2(contact.x, 428)
	var hatch := Vector2(start.x, rail.y)
	var bounds := source
	if ms < arrive:
		var t := float(ms) / arrive
		var carriage := start.lerp(hatch, smoothstep(0, 0.18, t))
		if t >= 0.18: carriage = hatch.lerp(rail, smoothstep(0.18, 0.64, t))
		if t >= 0.64: carriage = rail.lerp(contact, smoothstep(0.64, 1.0, t))
		_draw_clamp(c, carriage, 30)
		return
	if ms >= pick:
		var t := float(ms - pick) / (land - pick)
		var at_rail := Rect2(dest.position + rail - start, dest.size)
		var at_hatch := Rect2(dest.position + hatch - start, dest.size)
		if t < 0.4:
			var drop := smoothstep(0.0, 0.4, t)
			bounds = Rect2(source.position.lerp(at_rail.position, drop), source.size.lerp(dest.size, drop))
		elif t < 0.82:
			bounds = Rect2(at_rail.position.lerp(at_hatch.position, smoothstep(0.4, 0.82, t)), dest.size)
		else:
			bounds = Rect2(at_hatch.position.lerp(dest.position, smoothstep(0.82, 1.0, t)), dest.size)
	if ms < land or filed or tray_count == 0:
		_print(c, item, bounds)
		_draw_clamp(c, _grip(item, bounds), 30)


static func _grip(item: Dictionary, area: Rect2) -> Vector2:
	var size := StockArt.physical_size(item.merged({"box":item.has("product")}, true))
	var print_frame := StockArt.Regions.art_frame(area, size)
	return Vector2(print_frame.get_center().x, print_frame.end.y - 2)


static func _draw_clamp(c, at: Vector2, width: float) -> void:
	c.draw_line(at - Vector2(width * 0.5, 0), at + Vector2(width * 0.5, 0), BRASS, 4)
	for edge in [-1, 1]:
		var end := at + Vector2(edge * width * 0.5, 0)
		c.draw_line(end, end - Vector2(0, 6), C_TEAL, 3)


static func _draw_refill(c, stock: Array, load: Array, ms: int, landed: int) -> void:
	var magazine := Vector2(986, 429)
	c.draw_circle(magazine, 5, C_YELLOW)
	if ms < HATCH_MSEC or landed >= load.size(): return
	var slot := int(load[landed])
	if slot < 0 or slot >= stock.size(): return
	var tile := Layout.bay(GLASS, slot)
	var target := _art_area(tile)
	var t := smoothstep(0, LOAD_TICKET_MSEC, (ms - HATCH_MSEC) % LOAD_TICKET_MSEC)
	var rail := Vector2(target.get_center().x, magazine.y)
	var center := magazine.lerp(rail, minf(1.0, t * 2.0)).lerp(target.get_center(), maxf(0.0, t * 2.0 - 1.0))
	var extent := Vector2(46, 32).lerp(target.size, maxf(0.0, t * 2.0 - 1.0))
	_print(c, stock[slot], Rect2(center - extent * 0.5, extent))
	c.draw_rect(tile, C_YELLOW, false, 2)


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


static func waste_basket_rect(machine_rect: Rect2) -> Rect2:
	return Rect2(machine_rect.position + Vector2(205, 319), Vector2(57, 72))


static func waste_basket_drop_rect(machine_rect: Rect2) -> Rect2:
	var basket := waste_basket_rect(machine_rect)
	return Rect2(basket.position + Vector2(7, 9), Vector2(basket.size.x - 14, basket.size.y - 18))
