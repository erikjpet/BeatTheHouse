extends RefCounted

const Trim := preload("res://scripts/games/salon_trim.gd")
const Spec := preload("res://scripts/games/pull_tab_machine_spec.gd")
const Paper := preload("res://scripts/games/pull_tab_paper.gd")
const Money := preload("res://scripts/ui/player_text.gd")
const DESIGN := Vector2(900, 430)
const MAT := Rect2(424, 98, 456, 315)
const TICKET := Rect2(448, 148, 408, 164)
const TRAY := Rect2(36, 312, 358, 85)
const ACTION := Rect2(448, 323, 408, 34)
const COLUMN_STEP := 89
const GLASS := Color("#13141f")
const METAL := Color("#66707d")
const WINE := Color("#631932")


static func draw(s, state: Dictionary) -> bool:
	if str(state.get("surface_renderer", "")) != "pull_tab_machine":
		return false
	s.surface_begin_design_space(DESIGN)
	_counter(s)
	_cabinet(s, state)
	_play_mat(s, state)
	return true


static func _counter(s) -> void:
	var top: Rect2 = s.surface_table_band(79, 351)
	Trim.wash(s, top, Color("#743931"), Color("#301725"))
	s.draw_rect(s.surface_table_band(79, 3), Trim.GOLD)
	s.draw_rect(s.surface_table_band(83, 4), Color("#371625"))
	for i in range(6):
		var y := 106.0 + i * 58
		s.draw_rect(s.surface_table_band(y, 2), Color("#321423"))
		s.draw_rect(s.surface_table_band(y + 2, 1), Color("#8e4939"))
		for j in range(4):
			var x := top.position.x + fposmod(i * 132 + j * 367, top.size.x)
			s.draw_rect(Rect2(x, y + 12 + j * 9, minf(top.end.x - x, 160.0), 1), Color(1, 0.7, 0.44, 0.08))
	Trim.wash(s, s.surface_table_band(420, 10), Trim.BRASS, Color("#340f20"))
	s.draw_rect(s.surface_table_band(421, 1), Trim.GOLD)
	# A dark backing keeps the shared Leave control legible over a bright room.
	s.draw_rect(Rect2(787, 4, 94, 42), Trim.INK)
	s.draw_rect(Rect2(MAT.position + Vector2(2, 4), MAT.size), Trim.SHADOW)
	Trim.wash(s, MAT, Color("#10574d"), Color("#08292b"))
	Trim.rim(s, MAT.grow(-3), Trim.BRASS)
	s.draw_rect(MAT.grow(-7), Color(Trim.GOLD, 0.4), false, 1)


static func _key(s, rect: Rect2, action: String, label: String, color: Color, enabled: bool, lit: bool = false, index: int = 0) -> void:
	var hot := bool(s.surface_region_hovered(action, index))
	Trim.key(s, rect, label, color, enabled, lit, hot)
	if enabled:
		s.surface_add_exact_invisible_hit(rect, action, index)
		if hot and lit:
			s.draw_rect(rect.grow(2), Trim.IVORY, false, 1)


static func _cabinet(s, state: Dictionary) -> void:
	var clock := float(s.surface_flicker())
	var body := Rect2(20, 42, 390, 370)
	s.draw_rect(Rect2(body.position + Vector2(5, 6), body.size), Trim.SHADOW)
	Trim.wash(s, body, Color("#ad3941"), Color("#3c1229"))
	Trim.rim(s, body.grow(-2), Trim.BRASS)
	Trim.wash(s, body.grow(-9), Color("#393542"), GLASS)
	s.draw_rect(body.grow(-9), METAL, false, 1)
	for x in [25, 405]:
		for y in [54, 399]:
			s.draw_circle(Vector2(x, y), 3, Trim.GOLD)
			s.draw_line(Vector2(x - 1, y + 1), Vector2(x + 1, y - 1), WINE, 1)
	_marquee(s, clock)
	var deals: Array = state.pull_tab_deals
	var offer: Dictionary = state.pull_tab_set
	var indices: Array = offer.indices
	var preview_set := bool(s.surface_region_hovered("pull_tab_buy_all"))
	for i in range(mini(deals.size(), Spec.PULL_TAB_MACHINE_COLUMN_COUNT)):
		_column(s, state, deals[i], i, preview_set and i in indices)
	var count := indices.size()
	var set_text := "NO SET AVAILABLE"
	if count > 0:
		set_text = "BUY %d %s   /   %s" % [count, "TICKET" if count == 1 else "TICKETS", Money.format_currency_amount(state.wager_currency, offer.cost)]
	_key(s, Rect2(39, 251, 192, 34), "pull_tab_buy_all", set_text, Trim.GOLD, count > 0)
	_scanner(s, state)
	_tray(s, state)


static func _marquee(s, clock: float) -> void:
	var sign := Rect2(40, 10, 350, 54)
	s.draw_rect(sign.grow(3), Trim.INK)
	Trim.wash(s, sign, Color("#d5464c"), Color("#791a38"))
	Trim.rim(s, sign, Trim.GOLD)
	Trim.rim(s, sign.grow(-5), Trim.BRASS)
	for i in range(16):
		var center := Vector2(57 + (i % 8) * 45, 13 if i < 8 else 61)
		var light := smoothstep(-0.45, 1.0, sin(clock * 3.2 - (i % 8) * 0.9))
		s.draw_circle(center, 5, Color(1, 0.67, 0.24, 0.13 * light))
		s.draw_circle(center, 2, Trim.BRASS.lerp(Trim.IVORY, 0.45 + 0.55 * light))
	for x in [81, 349]:
		Trim.diamond(s, Vector2(x, 37), Vector2(24, 20), Trim.GOLD)
		Trim.diamond(s, Vector2(x, 37), Vector2(22, 18), Trim.INK)
		Paper.symbol(s, "CROWN", Vector2(x, 37), 10)
	s.surface_label_centered("THE MASTER", Rect2(107, 14, 216, 28), 23, Trim.IVORY)
	s.surface_label_centered_plain("P U L L    T A B S", Rect2(107, 40, 216, 17), 12, Trim.GOLD)


static func _column(s, state: Dictionary, deal: Dictionary, i: int, in_set: bool) -> void:
	var x := 39 + COLUMN_STEP * i
	var accent := Color(str(deal.palette.get("accent", "#ff4fb3"))).lerp(Trim.IVORY, 0.29)
	var paper := Color(str(deal.palette.get("paper", "#fff0d8")))
	var hot := in_set or bool(s.surface_region_hovered("pull_tab_buy", i))
	var hint := bool(deal.tab_detector_highlight)
	var frame := Rect2(x, 73, 85, 132)
	s.draw_rect(frame, Trim.INK)
	s.draw_rect(frame, accent if hot else METAL, false, 1)
	s.draw_rect(Rect2(x + 2, 75, 81, 19), accent if deal.remaining else METAL)
	s.surface_label_centered_plain(str(deal.display_name).to_upper(), Rect2(x + 4, 75, 77, 19), 10, Trim.INK)
	var glass := Rect2(x + 10, 101, 65, 64)
	s.draw_rect(glass.grow(4), GLASS)
	if int(deal.remaining) > 0:
		_stock(s, state, glass, deal, paper, accent)
	else:
		s.surface_label_centered_plain("EMPTY", glass, 11, Trim.ROSE)
	var shine := [Vector2(x + 22, 96), Vector2(x + 48, 96), Vector2(x + 25, 169), Vector2(x + 4, 169)]
	s.draw_polygon(shine, [Color(1, 1, 1, 0.09)])
	var mark: Dictionary = deal.xray_target
	var price := Money.format_currency_amount(state.wager_currency, deal.price)
	var stock := str(deal.tension_label)
	var top := "TOP " + Money.format_currency_amount(state.wager_currency, deal.top_prize_payout) if deal.top_prize_available else "TOP GONE"
	if not mark.is_empty():
		stock = "%d TO MARK" % int(mark.tickets_until)
		top = "COST " + Money.format_currency_amount(state.wager_currency, mark.total_cost)
	elif hint:
		stock = "NEAREST"
	var color := Trim.GOLD if hint or not mark.is_empty() else Trim.ROSE if deal.last_tickets else Trim.IVORY
	s.surface_label_centered_plain(stock, Rect2(x + 2, 170, 81, 16), 10, color)
	s.surface_label_centered_plain(top if deal.remaining else "", Rect2(x + 2, 186, 81, 16), 10, Trim.GOLD if deal.top_prize_available or not mark.is_empty() else Trim.ROSE)
	_key(s, Rect2(x, 210, 85, 34), "pull_tab_buy", "BUY " + price if deal.remaining else "SOLD OUT", accent, deal.enabled, true, i)
	if hint or not mark.is_empty() or hot:
		s.draw_rect(Rect2(x - 1, 71, 87, 176), Trim.GOLD if hint or not mark.is_empty() else Trim.IVORY, false, 2)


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
	var label := "SCAN ON" if active else "SCAN" if scan else "CONFIRM" if armed else "PEEK"
	if not scan:
		label += "   +%d HEAT" % int(item.peek_heat)
	_key(s, Rect2(239, 251, 152, 34), "pull_tab_detector_scan", label, Trim.MINT if scan else Trim.ROSE, true, armed or active)
	var line := "One ticket per column, from left to right"
	if item.tarot_armed:
		line = "TAROT   /   Next ticket reveals the next five"
	elif armed or (not scan and s.surface_region_hovered("pull_tab_detector_scan")):
		line = "50% chance to spot the nearest winner. Heat every time."
	elif active:
		line = "Nearest winner marked   /   +%d Heat on a winning buy" % item.tab_detector_next_heat
	elif item.tab_detector_highlight_index >= 0:
		line = "Nearest winner in column %d" % (int(item.tab_detector_highlight_index) + 1)
	elif item.xray_available and not item.xray_targets.is_empty():
		line = str(item.winner_marker_label) + "   /   Yellow shows tickets and total cost"
	elif not scan and item.tab_detector_peek_count > 0 and not item.tab_detector_peek_last_succeeded:
		line = "No winner spotted on the last peek"
	s.surface_label_centered_plain(line, Rect2(39, 288, 352, 22), 11, Trim.ROSE if armed else Trim.IVORY)


static func _slot(i: int) -> Rect2:
	return Rect2(48 + COLUMN_STEP * i, 330, 67, 26)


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
	var label := Rect2(44, 365, 342, 26)
	if busy:
		s.surface_label_centered_plain("DISPENSING...", label, 12, Trim.GOLD)
		for event in state.pull_tab_dispense_events:
			_dispense(s, event, elapsed - int(event.start_msec))
	elif count > 0:
		var text := "COLLECT TRAY   /   %d %s" % [count, "TICKET" if count == 1 else "TICKETS"]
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


static func _play_mat(s, state: Dictionary) -> void:
	var stack: Array = state.pull_tab_stack
	var count := int(state.pull_tab_stack_count)
	var cursor := int(state.pull_tab_stack_cursor)
	var auto := bool(state.pull_tab_auto_open_active)
	var filing := bool(s.surface_animation_active(Spec.PULL_TAB_FILE_CHANNEL))
	var dispensing := bool(s.surface_animation_active(Spec.PULL_TAB_DISPENSE_CHANNEL))
	var tray := int(state.pull_tab_tray_count)
	var ticket: Dictionary = stack[0] if not stack.is_empty() else {}
	var peeling: bool = not ticket.is_empty() and bool(s.surface_animation_active(Spec.PULL_TAB_REVEAL_CHANNEL)) and ticket.id == state.pull_tab_reveal_animation_ticket_id
	var ready: bool = not filing and not peeling
	var pending := int(state.pull_tab_pending_payout)
	var staff := str(state.pull_tab_staff)
	if count > 0:
		s.surface_label_centered_plain("TAB %d / %d" % [cursor + 1, count], Rect2(442, 111, 112, 27), 13, Trim.IVORY)
		if count > 1:
			_key(s, Rect2(559, 111, 32, 27), "pull_tab_prev", "<", Trim.GOLD, ready and cursor > 0 and not auto)
			_key(s, Rect2(597, 111, 32, 27), "pull_tab_next", ">", Trim.GOLD, ready and cursor < count - 1 and not auto)
			_key(s, Rect2(635, 111, 109, 27), "pull_tab_next_unopened", "NEXT SEALED", Trim.GOLD, ready and not auto)
		_key(s, Rect2(750, 111, 106, 27), Spec.PULL_TAB_AUTO_OPEN_ACTION, "STOP AUTO" if auto else "AUTO OPEN", Trim.ROSE if auto else Trim.MINT, true, auto)
		_active_ticket(s, state, ticket, peeling, filing, auto)
	elif not filing:
		var hover := int(s.surface_hovered_index("pull_tab_buy"))
		var deal: Dictionary = state.pull_tab_deals[hover] if hover >= 0 and hover < state.pull_tab_deals.size() else {}
		var title := "PULL TABS    /    " + staff.to_upper()
		s.surface_label_centered_plain(title, Rect2(446, 110, 412, 29), 14, Trim.GOLD)
		var transaction: Dictionary = state.counter_ritual.transaction
		if tray == 0 and pending > 0 and deal.is_empty():
			Paper.receipt(s, TICKET, state.pull_tab_pending_payout_text, state.pull_tab_winner_count, false)
		elif tray == 0 and transaction.get("kind") == "redemption" and deal.is_empty():
			var paid := Money.format_currency_amount(state.wager_currency, transaction.payout)
			Paper.receipt(s, TICKET, paid, transaction.ticket_count, true)
		else:
			Paper.sample(s, TICKET, deal, state.wager_currency)
		if tray > 0 and not dispensing:
			_key(s, ACTION, Spec.PULL_TAB_COLLECT_TRAY_ACTION, "COLLECT TRAY   /   %d" % tray, Trim.MINT, true, true)
		elif dispensing:
			s.surface_label_centered_plain("Tickets dropping into the tray...", ACTION, 14, Trim.GOLD)
		elif pending > 0:
			var heat := int(state.pull_tab_cashout_heat)
			var line := "Cash in here or take your winners to %s" % staff
			if heat > 0:
				line = "Cash in draws attention   /   +%d Heat" % heat
			s.surface_label_centered_plain(line, ACTION, 14, Trim.ROSE if heat > 0 else Trim.MINT)
		elif state.pull_tab_set.indices.is_empty():
			var stocked: bool = state.pull_tab_deals.any(func(row): return row.remaining > 0)
			s.surface_label_centered_plain("Not enough for a ticket" if stocked else "Sold out", ACTION, 14, Trim.ROSE)
		else:
			s.surface_label_centered_plain("Pick a price to buy a ticket", ACTION, 15, Trim.GOLD)
	_piles(s, state, filing)


static func _active_ticket(s, state: Dictionary, ticket: Dictionary, peeling: bool, filing: bool, auto: bool) -> void:
	var sealed := not bool(ticket.fully_revealed)
	var collecting: bool = sealed and ticket.id == s.surface_animation_active_id(Spec.PULL_TAB_COLLECT_CHANNEL) and bool(s.surface_animation_active(Spec.PULL_TAB_COLLECT_CHANNEL))
	for j in range(mini(int(state.pull_tab_stack_count) - 1, 3), 0, -1):
		var sheet := Rect2(TICKET.position + Vector2(j * 2, j * 2), TICKET.size)
		s.draw_rect(sheet, Trim.IVORY.darkened(j * 0.16))
		s.draw_rect(sheet, Trim.BRASS, false, 1)
	if collecting:
		var t := float(s.surface_animation_progress(Spec.PULL_TAB_COLLECT_CHANNEL))
		_flight(s, ticket, _slot(state.pull_tab_collect_column), TICKET, t)
	else:
		Paper.ticket_face(s, TICKET, ticket, state.wager_currency, peeling)
	if filing:
		return
	if peeling:
		s.surface_label_centered_plain("Three alike on one row win", ACTION, 14, Trim.IVORY)
		return
	var won := not sealed and int(ticket.payout) > 0
	var action := "pull_tab_reveal_next" if sealed else Spec.PULL_TAB_FILE_TICKET_ACTION
	var color := Trim.GOLD if sealed else Trim.MINT if won else Trim.IVORY
	var label := "PEEL TICKET"
	if not sealed:
		label = "WON " + Money.format_currency_amount(state.wager_currency, ticket.payout) if won else "NO MATCH"
		label += "    /    FILE WINNER" if won else "    /    FILE TICKET"
	if auto:
		s.surface_label_centered_plain("AUTO OPEN" if sealed else label, ACTION, 14, color)
		return
	_key(s, ACTION, action, label, color, true, true)
	s.surface_add_exact_invisible_hit(TICKET, action, 0)
	if s.surface_region_hovered(action) and not collecting:
		s.draw_rect(TICKET.grow(3), color, false, 2)


static func _pile_slot(won: bool) -> Rect2:
	return Rect2(447 if won else 713, 370, 50, 23)


static func _piles(s, state: Dictionary, filing: bool) -> void:
	var flying: Dictionary = state.pull_tab_file_animation_ticket if filing else {}
	for won in [true, false]:
		var slot := _pile_slot(won)
		var pile: Array = state.pull_tab_winner_pile if won else state.pull_tab_loser_pile
		var count := int(state.pull_tab_winner_count if won else state.pull_tab_loser_count)
		var color := Trim.MINT if won else Trim.IVORY
		s.draw_rect(slot, Color(Trim.INK, 0.45))
		s.draw_rect(slot, Color(color, 0.44), false, 1)
		var top: Dictionary = {}
		var depth := 0
		for i in range(pile.size() - 1, -1, -1):
			var tab: Dictionary = pile[i]
			if filing and tab.get("id", "") == flying.get("id", ""):
				continue
			if top.is_empty():
				top = tab
			var off := Vector2(-depth, -depth * 2) if won else Vector2((i % 3 - 1) * 4, -depth * 2)
			s.draw_rect(Rect2(slot.position + off, slot.size), Trim.IVORY.darkened(0.32))
			depth += 1
			if depth >= 3:
				break
		if depth > 0:
			Paper.stub(s, top, slot)
		var label := "%d WINNERS" % count if won else "%d MISSES" % count
		if count == 1:
			label = "1 WINNER" if won else "1 MISS"
		var caption := Rect2(slot.position + Vector2(55, -3), Vector2(80 if won else 92, 29))
		s.surface_label_centered_plain(label, caption, 11, color)
		if won and count > 0:
			var heat := int(state.pull_tab_cashout_heat)
			var text := "CASH IN   " + str(state.pull_tab_pending_payout_text)
			if heat > 0 and s.surface_region_hovered("cash_in_tickets"):
				text = "CASH IN   +%d HEAT" % heat
			_key(s, Rect2(585, 367, 119, 29), "cash_in_tickets", text, Trim.ROSE if heat > 0 else Trim.MINT, not filing, true)
	if not flying.is_empty():
		var won := int(flying.payout) > 0
		var t := float(s.surface_animation_progress(Spec.PULL_TAB_FILE_CHANNEL))
		_flight(s, flying, TICKET, _pile_slot(won), t)
		var text := "WINNER   /   " + Money.format_currency_amount(state.wager_currency, flying.payout) if won else "NO MATCH"
		s.surface_label_centered(text, ACTION, 15, Trim.MINT if won else Trim.IVORY)


static func _flight(s, ticket: Dictionary, start: Rect2, end: Rect2, t: float) -> void:
	var travel := smoothstep(0.0, 1.0, t)
	var box := Rect2(start.position.lerp(end.position, travel), start.size.lerp(end.size, travel))
	var lift := sin(t * PI)
	box.position.y -= lift * 33
	s.draw_rect(Rect2(box.position + Vector2(2, 5 + lift * 13), box.size), Color(Trim.INK, 0.24))
	Paper.stub(s, ticket, box)
