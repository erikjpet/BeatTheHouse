extends RefCounted

const Trim := preload("res://scripts/games/salon_trim.gd")
const Spec := preload("res://scripts/games/pull_tab_machine_spec.gd")
const Paper := preload("res://scripts/games/pull_tab_paper.gd")
const Money := preload("res://scripts/ui/player_text.gd")
const DESIGN := Vector2(900, 430)
const MAT_DESIGN := Vector2(518, 246)
const TICKET := Rect2(55, 24, 408, 164)
const TRAY := Rect2(229, 320, 329, 83)
const COLUMN_STEP := 80
const GLASS := Color("#13141f")
const METAL := Color("#727b8c")
const WINE := Color("#631932")
const ENAMEL := Color("#f8f1dd")
const PRINT := Color("#cf214a")


static func draw(s, state: Dictionary) -> bool:
	if str(state.get("surface_renderer", "")) != "pull_tab_machine":
		return false
	if state.get("pull_tab_mat", false):
		s.surface_begin_design_space(MAT_DESIGN)
		_on_mat(s, state)
	else:
		s.surface_begin_design_space(DESIGN)
		_cabinet(s, state)
	return true


static func _key(s, rect: Rect2, action: String, label: String, color: Color, enabled: bool, lit: bool = false, index: int = 0) -> void:
	var hot := bool(s.surface_region_hovered(action, index))
	Trim.key(s, rect, label, color, enabled, lit, hot)
	if enabled:
		s.surface_add_exact_invisible_hit(rect, action, index)
		if hot and lit:
			s.draw_rect(rect.grow(2), Trim.IVORY, false, 1)


static func _cabinet(s, state: Dictionary) -> void:
	# Short, bevelled counter under the cabinet, with both ends in view.
	s.draw_polygon([Vector2(126, 372), Vector2(774, 372), Vector2(828, 420), Vector2(72, 420)],
		[Color("#693329"), Color("#693329"), Color("#3d1c24"), Color("#3d1c24")])
	s.draw_rect(Rect2(72, 420, 756, 10), Color("#24151d"))
	s.draw_rect(Rect2(72, 420, 756, 2), Trim.BRASS)
	s.draw_rect(Rect2(787, 4, 94, 42), Trim.INK)
	s.draw_rect(Rect2(200, 394, 520, 26), Trim.SHADOW)
	s.draw_polygon([Vector2(673, 64), Vector2(697, 29), Vector2(697, 403), Vector2(673, 416)], [Trim.INK])
	for i in range(8):
		s.draw_line(Vector2(680, 268 + i * 7), Vector2(691, 261 + i * 7), Color("#353441"), 2)
	var body := Rect2(211, 64, 464, 352)
	s.draw_rect(body.grow(2), Trim.INK)
	Trim.wash(s, body, METAL, Color("#353340"))
	Trim.wash(s, body.grow(-3), Color("#292c39"), Color("#151420"))
	s.draw_rect(body.grow(-9), Trim.INK, false, 2)
	for x in [218, 668]:
		for y in [72, 407]:
			s.draw_circle(Vector2(x, y), 3, Trim.INK)
			s.draw_circle(Vector2(x, y - 1), 2, METAL)
			s.draw_line(Vector2(x - 1, y), Vector2(x + 1, y - 2), GLASS, 1)
	_marquee(s)
	var glass := Rect2(234, 84, 320, 159)
	s.draw_rect(glass.grow(6), Trim.INK)
	s.draw_rect(glass.grow(2), Color("#d6dfda"), false, 2)
	Trim.wash(s, glass, Color("#191d29"), Color("#090911"))
	for x in [239, 301]:
		var width := 49 if x == 239 else 12
		s.draw_polygon([Vector2(x + 47, 85), Vector2(x + 47 + width, 85), Vector2(x + width, 242), Vector2(x, 242)], [Color(1, 1, 1, 0.07)])
	s.draw_rect(Rect2(227, 251, 431, 44), Color("#080810"))
	s.draw_rect(Rect2(227, 251, 431, 44), METAL, false, 1)
	var offer: Dictionary = state.pull_tab_set
	var indices: Array = offer.indices
	var preview_set := bool(s.surface_region_hovered("pull_tab_buy_all"))
	for i in range(state.pull_tab_deals.size()):
		_column(s, state, state.pull_tab_deals[i], i, preview_set and i in indices)
	var price := Money.format_currency_amount(state.wager_currency, offer.cost)
	var text := "ALL 4" if indices.size() == 4 else "BUY %d" % indices.size()
	_price_key(s, Rect2(569, 256, 82, 31), "pull_tab_buy_all", 0, text, price, Trim.GOLD, not indices.is_empty(), preview_set)
	_scanner(s, state)
	_tray(s, state)
	var pending := int(state.pull_tab_pending_payout)
	var held := int(state.pull_tab_stack_count)
	var pad := Rect2(567, 321, 86, 81)
	s.draw_rect(pad.grow(2), Trim.INK)
	var mat_key := Rect2(568, 322, 84, 37 if pending else 78)
	if held > 0:
		_key(s, mat_key, "open_pull_tab_mat", "MAT   %d" % held, Trim.GOLD, true, true)
		if not pending:
			s.surface_label_centered_plain("SCRATCH", Rect2(568, 330, 84, 18), 10, Trim.INK)
	else:
		s.surface_label_centered_plain("PULL TABS", Rect2(567, 323, 86, 31), 11, Trim.GOLD)
	if pending > 0:
		_key(s, Rect2(568, 364, 84, 36), "cash_in_tickets", "CASH " + str(state.pull_tab_pending_payout_text), Trim.MINT, true, true)
	elif held == 0:
		for i in range(4):
			s.draw_rect(Rect2(582, 361 + i * 7, 56, 3), Color("#3b3945"))
			s.draw_rect(Rect2(582, 361 + i * 7, 56, 2), Color("#05050a"))


static func _marquee(s) -> void:
	s.draw_polygon([Vector2(209, 64), Vector2(263, 7), Vector2(697, 29), Vector2(676, 64)],
		[Trim.INK, Color("#4f5261"), Color("#303241"), GLASS])
	s.draw_polyline([Vector2(212, 63), Vector2(263, 7), Vector2(697, 29)], METAL, 2)
	var sign := PackedVector2Array([Vector2(301, 22), Vector2(577, 16), Vector2(593, 57), Vector2(316, 66), Vector2(301, 22)])
	s.draw_polyline(sign, Trim.INK, 7)
	s.draw_polygon(sign.slice(0, 4), [ENAMEL, Color.WHITE, ENAMEL, Color("#e2c8ad")])
	s.draw_polyline(sign, Color("#c49572"), 1)
	for x in [318, 573]:
		Trim.diamond(s, Vector2(x, 41), Vector2(4, 6), PRINT)
	s.surface_label_centered("THE", Rect2(251, 29, 48, 30), 17, Trim.ROSE)
	s.surface_label_centered_plain("M A S T E R", Rect2(326, 21, 240, 40), 31, PRINT)
	s.surface_label_centered("4", Rect2(603, 25, 50, 38), 27, Trim.ROSE)


static func _price_key(s, box: Rect2, action: String, index: int, title: String, price: String, tint: Color, enabled: bool, hot: bool) -> void:
	var rim := tint if enabled else METAL
	s.draw_rect(box.grow(2), Color(rim, 0.32 if hot else 0.14))
	s.draw_rect(Rect2(box.position + Vector2(0, 3), box.size), rim.darkened(0.55))
	s.draw_rect(box, rim)
	var face := ENAMEL.lerp(rim, 0.43 if hot or action == "pull_tab_buy_all" else 0.08) if enabled else Color("#777581")
	Trim.wash(s, box.grow(-2), face.lightened(0.18), face.darkened(0.14))
	var label := Rect2(box.position + Vector2(2, 0), Vector2(box.size.x - 4, 14))
	s.surface_label_centered_plain(title if enabled else "—", label, 10, GLASS)
	label.position.y += 13
	label.size.y = 17
	s.surface_label_centered_plain(price if enabled else "N/A", label, 14, Trim.INK)
	if enabled:
		s.surface_add_exact_invisible_hit(box.grow(3), action, index)


static func _column(s, state: Dictionary, deal: Dictionary, i: int, in_set: bool) -> void:
	var x := 234 + COLUMN_STEP * i
	var accent := Color(str(deal.palette.get("accent", "#ff4fb3"))).lerp(Trim.IVORY, 0.20)
	var paper := Color(str(deal.palette.get("paper", "#fff0d8")))
	var hot := in_set or bool(s.surface_region_hovered("pull_tab_buy", i))
	var hint := bool(deal.tab_detector_highlight)
	var mark: Dictionary = deal.xray_target
	var glass := Rect2(x + 20, 96, 40, 102)
	s.draw_rect(glass.grow(4), Trim.INK)
	s.draw_rect(glass.grow(4), accent if hot else Color("#444454"), false, 1)
	if int(deal.remaining) > 0:
		_stock(s, state, glass, deal, paper, accent)
	else:
		s.surface_label_centered_plain("EMPTY", glass, 10, Trim.ROSE)
	s.draw_polygon([Vector2(x + 31, 92), Vector2(x + 48, 92), Vector2(x + 26, 202), Vector2(x + 17, 202)], [Color(1, 1, 1, 0.09)])
	var price := Money.format_currency_amount(state.wager_currency, deal.price)
	var stock := str(deal.tension_label)
	var top := "TOP " + Money.format_currency_amount(state.wager_currency, deal.top_prize_payout) if deal.top_prize_available else "TOP GONE"
	if not mark.is_empty():
		stock = "%d TO MARK" % int(mark.tickets_until)
		top = "COST " + Money.format_currency_amount(state.wager_currency, mark.total_cost)
	elif hint:
		stock = "NEAREST"
	var color := Trim.GOLD if hint or not mark.is_empty() else Trim.ROSE if deal.last_tickets else ENAMEL
	s.surface_label_centered_plain(stock, Rect2(x + 1, 205, 78, 16), 10, color)
	s.surface_label_centered_plain(top if deal.remaining else "", Rect2(x + 1, 221, 78, 16), 10, Trim.GOLD if deal.top_prize_available or not mark.is_empty() else Trim.ROSE)
	if hint or not mark.is_empty() or hot:
		s.draw_rect(Rect2(x + 2, 86, 76, 154), Trim.GOLD if hint or not mark.is_empty() else ENAMEL, false, 2)
	_price_key(s, Rect2(x + 7, 256, 66, 31), "pull_tab_buy", i, str(i + 1), price, accent, deal.enabled, hot)
	if deal.enabled:
		s.surface_add_exact_invisible_hit(Rect2(x + 2, 86, 76, 154), "pull_tab_buy", i)


static func _stock(s, state: Dictionary, glass: Rect2, deal: Dictionary, paper: Color, accent: Color) -> void:
	var height := maxf(10.0, glass.size.y * float(deal.remaining) / maxi(1, int(deal.ticket_count)))
	var top := glass.end.y - height
	for j in range(0, int(height), 5):
		var y := glass.end.y - j
		s.draw_rect(Rect2(glass.position.x, y - 4, glass.size.x, 4), paper.darkened(0.21 + 0.04 * (j % 3)))
		s.draw_rect(Rect2(glass.position.x + 6, y - 3, glass.size.x - 12, 1), accent.darkened(0.15))
	s.draw_rect(Rect2(glass.position.x, top, glass.size.x, 9), paper)
	s.draw_rect(Rect2(glass.position.x, top, glass.size.x, 9), accent, false, 2)
	var glimmer: Dictionary = state.pull_tab_glimmer
	var mark: Dictionary = deal.xray_target
	var marked := not mark.is_empty()
	if not marked and not (glimmer.get("visible", false) and glimmer.get("deal_index", -1) == deal.index):
		return
	var offset := int(mark.offset) if marked else int(glimmer.offset)
	var depth := (offset + 0.5) / float(deal.remaining)
	var center := Vector2(glass.get_center().x, clampf(glass.end.y - height * depth, glass.position.y + 4, glass.end.y - 4))
	var glow := Rect2(center - Vector2(35, 7), Vector2(70, 14))
	var pulse := 0.75 + 0.24 * sin(float(s.surface_flicker()) * 5.0)
	s.draw_rect(glow.grow(3), Color(Trim.GOLD, pulse * 0.36))
	s.draw_rect(glow, Trim.GOLD if marked else Color(Trim.IVORY, pulse), false, 2)
	if marked:
		s.draw_rect(glow, Trim.GOLD)
		s.surface_label_centered_plain(Money.format_currency_amount(state.wager_currency, mark.payout), glow, 11, Trim.INK)


static func _scanner(s, state: Dictionary) -> void:
	var item: Dictionary = state.pull_tab_item_state
	var scan := bool(item.tab_detector_available)
	var active := bool(item.tab_detector_active)
	var armed := bool(s.surface_native_action_selected("pull_tab_detector_scan")) and not scan
	var panel := Rect2(564, 82, 92, 163)
	s.draw_rect(panel.grow(3), Trim.INK)
	Trim.wash(s, panel, ENAMEL, Color("#d6c5a7"))
	s.draw_rect(panel.grow(-2), Color("#b5a897"), false, 1)
	s.draw_circle(Vector2(610, 96), 7, METAL)
	s.draw_circle(Vector2(610, 96), 5, GLASS)
	s.draw_line(Vector2(610, 94), Vector2(610, 99), Color.BLACK, 2)
	var led := Rect2(577, 109, 66, 12)
	var light := Color("#fc6267") if armed else Color("#3de881")
	var glow := 0.18 + 0.09 * sin(float(s.surface_flicker()) * 3.0)
	s.draw_rect(led.grow(2), GLASS)
	s.draw_rect(led.grow(5), Color(light, glow))
	Trim.wash(s, led, light, light.darkened(0.30))
	s.draw_rect(Rect2(578, 110, 64, 2), Color(1, 1, 1, 0.45))
	s.surface_label_centered_plain("PLAY", Rect2(567, 129, 86, 17), 13, PRINT)
	s.surface_label_centered_plain("THE", Rect2(567, 146, 86, 17), 13, PRINT)
	s.surface_label_centered_plain("MASTER", Rect2(566, 163, 88, 25), 18, PRINT)
	var label := "SCAN ON" if active else "SCAN" if scan else "CONFIRM" if armed else "PEEK"
	_key(s, Rect2(576, 194, 68, 26), "pull_tab_detector_scan", label, Trim.MINT if scan else Trim.ROSE, true, armed or active)
	var warning := "DETECTOR" if scan else "+%d HEAT" % int(item.peek_heat)
	s.surface_label_centered_plain(warning, Rect2(566, 223, 88, 17), 10, GLASS)
	var line := "Choose a price or buy one from each column"
	var hover := int(s.surface_hovered_index("pull_tab_buy"))
	if armed or (not scan and s.surface_region_hovered("pull_tab_detector_scan")):
		line = "50% chance to spot the nearest winner. Heat every time."
	elif s.surface_region_hovered("cash_in_tickets") and state.pull_tab_cashout_heat > 0:
		line = "Cash in   /   +%d Heat" % state.pull_tab_cashout_heat
	elif s.surface_region_hovered("pull_tab_buy_all"):
		line = "One ticket per lit column, from left to right"
	elif item.tarot_armed:
		line = "TAROT   /   Next ticket reveals the next five"
	elif active:
		line = "Nearest winner marked   /   +%d Heat on a winning buy" % item.tab_detector_next_heat
	elif hover >= 0 and hover < state.pull_tab_deals.size():
		var deal: Dictionary = state.pull_tab_deals[hover]
		line = "%s   /   %d left   /   Match three in a row" % [deal.display_name, deal.remaining]
	elif item.tab_detector_highlight_index >= 0:
		line = "Nearest winner in column %d" % (int(item.tab_detector_highlight_index) + 1)
	elif item.xray_available and not item.xray_targets.is_empty():
		line = str(item.winner_marker_label) + "   /   Yellow shows tickets and total cost"
	elif not scan and item.tab_detector_peek_count > 0 and not item.tab_detector_peek_last_succeeded:
		line = "No winner spotted on the last peek"
	elif state.pull_tab_tray_count > 0:
		line = "Keep buying or collect the tray to open your tickets"
	elif state.pull_tab_stack_count > 0:
		line = "Open the scratch mat to play your tickets"
	elif state.pull_tab_set.indices.is_empty():
		var stocked: bool = state.pull_tab_deals.any(func(row): return row.remaining > 0)
		line = "Not enough for a ticket" if stocked else "Sold out"
	s.surface_label_centered_plain(line, Rect2(230, 296, 426, 22), 12, Trim.ROSE if armed else Trim.IVORY)


static func _slot(i: int) -> Rect2:
	return Rect2(241 + COLUMN_STEP * i, 338, 66, 26)


static func _tray(s, state: Dictionary) -> void:
	s.draw_rect(TRAY, Color("#090810"))
	s.draw_rect(TRAY, METAL, false, 1)
	var count := int(state.pull_tab_tray_count)
	var busy := bool(s.surface_animation_active(Spec.PULL_TAB_DISPENSE_CHANNEL))
	var hidden := {}
	var counts: Array = state.pull_tab_tray_column_counts.duplicate()
	var elapsed := int(s.surface_elapsed(Spec.PULL_TAB_DISPENSE_CHANNEL) * 1000.0)
	if busy:
		for event in state.pull_tab_dispense_events:
			var landing := int(event.start_msec) + int(event.drop_start_msec) + int(event.drop_duration_msec)
			if elapsed < landing:
				hidden[event.ticket_id] = true
				counts[event.deal_index] -= 1
	var tops := {}
	for ticket in state.pull_tab_tray_stack:
		if not hidden.has(ticket.id):
			tops[ticket.deal_index] = ticket
	for i in range(Spec.PULL_TAB_MACHINE_COLUMN_COUNT):
		var slot := _slot(i)
		s.draw_rect(slot.grow(5), GLASS)
		s.draw_rect(Rect2(slot.position - Vector2(0, 7), Vector2(slot.size.x, 3)), METAL)
		if not tops.has(i):
			s.surface_label_centered_plain(str(i + 1), slot, 12, METAL)
			continue
		var n := int(counts[i])
		for j in range(mini(n - 1, 3), 0, -1):
			s.draw_rect(Rect2(slot.position + Vector2(-j, -j * 2), slot.size), Trim.IVORY.darkened(j * 0.17))
		Paper.stub(s, tops[i], slot)
		if n > 1:
			var badge := Rect2(slot.position + Vector2(-3, 11), Vector2(25, 16))
			s.draw_rect(badge, WINE)
			s.surface_label_centered_plain("x%d" % n, badge, 10, Trim.IVORY)
	var label := Rect2(237, 372, 313, 25)
	if busy:
		s.surface_label_centered_plain("DISPENSING...", label, 12, Trim.GOLD)
		for event in state.pull_tab_dispense_events:
			_dispense(s, event, elapsed - int(event.start_msec))
	elif count > 0:
		var text := "COLLECT %d %s   /   SCRATCH MAT" % [count, "TICKET" if count == 1 else "TICKETS"]
		Trim.key(s, label, text, Trim.MINT, true, true, false)
		if s.surface_region_hovered(Spec.PULL_TAB_COLLECT_TRAY_ACTION):
			s.draw_rect(TRAY, Trim.MINT, false, 2)
		s.surface_add_exact_invisible_hit(TRAY, Spec.PULL_TAB_COLLECT_TRAY_ACTION, 0)
	else:
		s.surface_label_centered_plain("TICKET TRAY", label, 11, Trim.GOLD)


static func _dispense(s, event: Dictionary, elapsed: int) -> void:
	var start := int(event.drop_start_msec)
	var duration := int(event.drop_duration_msec)
	if elapsed < 0 or elapsed >= start + duration:
		return
	var slot := _slot(event.deal_index)
	var t := clampf(float(elapsed - start) / duration, 0.0, 1.0)
	var latch := clampf(float(elapsed) / start, 0.0, 1.0)
	# Feed from the lip of the slot so the ticket never crosses the buy keys.
	var height := maxf(2.0, slot.size.y * (0.4 * latch + 0.6 * t))
	var p := slot.position - Vector2(0, 6 * (1.0 - t))
	p.y += sin(t * PI) * 3.0
	if height < 13:
		s.draw_rect(Rect2(p, Vector2(slot.size.x, height)), Trim.IVORY)
	else:
		Paper.stub(s, event.ticket, Rect2(p, Vector2(slot.size.x, height)))


static func _on_mat(s, state: Dictionary) -> void:
	var filing := bool(s.surface_animation_active(Spec.PULL_TAB_FILE_CHANNEL))
	var ticket: Dictionary = state.pull_tab_stack.front() if state.pull_tab_stack_count else {}
	if filing:
		var flying: Dictionary = state.pull_tab_file_animation_ticket
		var won := int(flying.payout) > 0
		var t := float(s.surface_animation_progress(Spec.PULL_TAB_FILE_CHANNEL))
		var destination := Rect2(383 if won else 62, 205, 73, 29)
		var box := Rect2(TICKET.position.lerp(destination.position, t), TICKET.size.lerp(destination.size, t))
		box.position.y -= sin(t * PI) * 34
		s.draw_rect(Rect2(box.position + Vector2(3, 5), box.size), Trim.SHADOW)
		Paper.stub(s, flying, box)
		_caption(s, "WINNER   /   " + Money.format_currency_amount(state.wager_currency, flying.payout) if won else "NO MATCH", Trim.MINT if won else Trim.IVORY)
	elif ticket.is_empty():
		Paper.receipt(s, TICKET, state.pull_tab_pending_payout_text, state.pull_tab_winner_count, false)
		_caption(s, "ALL TICKETS FILED", Trim.IVORY)
	else:
		var peeling := bool(s.surface_animation_active(Spec.PULL_TAB_REVEAL_CHANNEL)) and str(ticket.id) == str(state.pull_tab_reveal_animation_ticket_id)
		var sealed := not bool(ticket.fully_revealed)
		var won := not sealed and int(ticket.payout) > 0
		var action := "pull_tab_reveal_next" if sealed else Spec.PULL_TAB_FILE_TICKET_ACTION
		var color := Trim.GOLD if sealed or peeling else Trim.MINT if won else Trim.IVORY
		var label := "Match three symbols on one row"
		if not sealed and not peeling:
			label = "WON   " + Money.format_currency_amount(state.wager_currency, ticket.payout) if won else "NO MATCH"
		_caption(s, label, color)
		s.draw_rect(Rect2(TICKET.position + Vector2(2, 5), TICKET.size), Trim.SHADOW)
		Paper.ticket_face(s, TICKET, ticket, state.wager_currency, peeling)
		if not peeling and not state.pull_tab_auto_open_active:
			s.surface_add_exact_invisible_hit(TICKET, action, 0)
			if s.surface_region_hovered(action):
				s.draw_rect(TICKET.grow(3), color, false, 2)


static func _caption(s, label: String, color: Color) -> void:
	var strip := Rect2(125, 204, 268, 27)
	s.draw_rect(strip, Color(Trim.INK, 0.91))
	s.surface_label_centered_plain(label, strip, 13, color)
