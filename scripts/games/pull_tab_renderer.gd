extends RefCounted

const Penlight := preload("res://scripts/games/pull_tab_penlight.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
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
		s.surface_still("mat", _on_mat.bind(s, state))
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
	s.surface_still("case", _case.bind(s))
	var offer: Dictionary = state.pull_tab_set
	var indices: Array = offer.indices
	var penlight: Dictionary = state.pull_tab_item_state.penlight
	var preview_set := bool(s.surface_region_hovered("pull_tab_buy_all"))
	# The lights pulse continuously, but the printed panel changes only at column boundaries.
	var sweep := _sweep_column(s)
	for i in range(state.pull_tab_deals.size()):
		s.surface_still(["column", i], _column.bind(s, state, state.pull_tab_deals[i], i, preview_set and i in indices, sweep), sweep)
	s.surface_still("panel", func() -> void:
		var price := Money.format_currency_amount(state.wager_currency, offer.cost)
		var text := "ALL 4" if indices.size() == 4 else "BUY %d" % indices.size()
		_price_key(s, Rect2(569, 256, 82, 31), "pull_tab_buy_all", 0, text, price, Trim.GOLD, not indices.is_empty() and penlight.is_empty(), preview_set, not penlight.is_empty())
		_scanner(s, state, sweep), sweep)
	var fx: Dictionary = state.pull_tab_item_state.penlight_fx
	var now := int(s.surface_simulation_time_msec())
	if not penlight.is_empty():
		Penlight.draw(s, penlight, state.pull_tab_deals, now)
	elif not fx.is_empty() and (fx.found or fx.grade == Sight.CAUGHT):
		Sight.stamp(s, fx, Vector2(394, 150), now - int(fx.at), 28)
	s.surface_still("tray", _tray.bind(s, state))
	s.surface_still("desk", _desk.bind(s, state))


static func _case(s) -> void:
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


static func _desk(s, state: Dictionary) -> void:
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
		var cash := Rect2(568, 364, 84, 36)
		_key(s, cash, "cash_in_tickets", "", Trim.GOLD, true, true)
		s.surface_label_centered_plain("CASH OUT", Rect2(cash.position, Vector2(84, 17)), 10, Trim.INK)
		s.surface_label_centered_plain(str(state.pull_tab_pending_payout_text), Rect2(cash.position + Vector2(0, 15), Vector2(84, 19)), 14, Trim.INK)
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


static func _price_key(s, box: Rect2, action: String, index: int, title: String, price: String, tint: Color, enabled: bool, hot: bool, dark := false) -> void:
	var rim := tint if enabled else METAL
	s.draw_rect(box.grow(2), Color(rim, 0.32 if hot else 0.14))
	s.draw_rect(Rect2(box.position + Vector2(0, 3), box.size), rim.darkened(0.55))
	s.draw_rect(box, rim)
	var face := ENAMEL.lerp(rim, 0.43 if hot or action == "pull_tab_buy_all" else 0.08) if enabled else Color("#777581")
	Trim.wash(s, box.grow(-2), face.lightened(0.18), face.darkened(0.14))
	var label := Rect2(box.position + Vector2(2, 0), Vector2(box.size.x - 4, 14))
	s.surface_label_centered_plain(title if enabled or dark else "—", label, 10, GLASS)
	label.position.y += 13
	label.size.y = 17
	s.surface_label_centered_plain(price if enabled or dark else "N/A", label, 14, Trim.INK)
	if enabled:
		s.surface_add_exact_invisible_hit(box.grow(3), action, index)


static func _column(s, state: Dictionary, deal: Dictionary, i: int, in_set: bool, sweep: int) -> void:
	var x := 234 + COLUMN_STEP * i
	var accent := Color(str(deal.palette.get("accent", "#ff4fb3"))).lerp(Trim.IVORY, 0.20)
	var paper := Color(str(deal.palette.get("paper", "#fff0d8")))
	var hot := in_set or bool(s.surface_region_hovered("pull_tab_buy", i))
	var hint := bool(deal.tab_detector_highlight) and sweep < 0
	var moving := sweep == i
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
	if not mark.is_empty():
		stock = "NEXT PULL" if mark.tickets_until == 1 else "%d PULLS" % int(mark.tickets_until)
		var cost := "COST " + Money.format_currency_amount(state.wager_currency, mark.total_cost)
		s.surface_label_centered_plain(cost, Rect2(x + 1, 221, 78, 16), 10, Trim.GOLD)
	var color := Trim.GOLD if not mark.is_empty() else Trim.ROSE if deal.last_tickets else ENAMEL
	s.surface_label_centered_plain(stock, Rect2(x + 1, 213 if mark.is_empty() else 205, 78, 16), 10, color)
	if not mark.is_empty() or hot:
		s.draw_rect(Rect2(x + 2, 86, 76, 154), Trim.GOLD if not mark.is_empty() else ENAMEL, false, 2)
	if hint or moving:
		s.live(func() -> void:
			var pulse := 0.8 + 0.18 * sin(float(s.surface_flicker()) * 6.0)
			for side in [-1, 1]:
				var light := Vector2(x + 40 + side * 30, 147)
				s.draw_rect(Rect2(light - Vector2(2, 49), Vector2(4, 98)), Color(Trim.MINT, 0.45 * pulse))
				for j in range(3):
					var p := light + Vector2(0, (j - 1) * 13)
					s.draw_polyline([p + Vector2(-4, -3), p + Vector2(0, 2), p + Vector2(4, -3)], Color(Trim.MINT, pulse), 2))
		if moving:
			s.draw_rect(glass.grow(3), Color(Trim.MINT, 0.38))
	var key := Rect2(x + 7, 256, 66, 31)
	var press := _key_press(s, state, i)
	key.position.y += 2.5 * press
	var face := Trim.MINT if hint or moving else accent
	var searching: bool = not state.pull_tab_item_state.penlight.is_empty()
	_price_key(s, key, "pull_tab_buy", i, str(i + 1), price, face, deal.enabled and not searching, hot or hint or press > 0.0, searching and deal.enabled)
	if searching:
		if int(deal.remaining) > 0:
			s.surface_add_exact_invisible_hit(Rect2(x + 2, 86, 76, 201), "pull_tab_light_move", i)
		return
	if hint:
		s.draw_rect(key.grow(3), Trim.MINT, false, 2)
		Trim.diamond(s, Vector2(x + 40, 249), Vector2(5, 4), Trim.MINT)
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
	var glow := Rect2(center - Vector2(25, 7), Vector2(50, 14))
	s.live(func() -> void:
		var pulse := 0.75 + 0.24 * sin(float(s.surface_flicker()) * 5.0)
		s.draw_rect(glow.grow(3), Color(Trim.GOLD, pulse * 0.36))
		s.draw_rect(glow, Trim.GOLD if marked else Color(Trim.IVORY, pulse), false, 2))
	if marked:
		s.draw_rect(glow, Trim.GOLD)
		s.surface_label_centered_plain(Money.format_currency_amount(state.wager_currency, mark.payout), glow, 12, Trim.INK)


static func _sweep_column(s) -> int:
	if not s.surface_animation_active(Spec.PULL_TAB_SCAN_CHANNEL): return -1
	var t := float(s.surface_animation_progress(Spec.PULL_TAB_SCAN_CHANNEL))
	return mini(3, int(t * 4.0))


static func _key_press(s, state: Dictionary, column: int) -> float:
	if not s.surface_animation_active(Spec.PULL_TAB_DISPENSE_CHANNEL): return 0.0
	for event in state.pull_tab_dispense_events:
		if event.deal_index != column: continue
		if not s.surface_passed(Spec.PULL_TAB_DISPENSE_CHANNEL, int(event.start_msec)): continue
		if s.surface_passed(Spec.PULL_TAB_DISPENSE_CHANNEL, int(event.start_msec) + int(event.drop_start_msec)): continue
		var now := float(s.surface_elapsed(Spec.PULL_TAB_DISPENSE_CHANNEL)) * 1000.0
		var phase := (now - float(event.start_msec)) / maxf(1.0, float(event.drop_start_msec))
		if phase >= 0 and phase < 1: return sin(phase * PI)
	return 0.0


static func _scanner(s, state: Dictionary, sweep: int) -> void:
	var item: Dictionary = state.pull_tab_item_state
	var scan := bool(item.tab_detector_available)
	var active := bool(item.tab_detector_active)
	var torch: Dictionary = item.penlight.get("light", {})
	var armed := not torch.is_empty()
	var target: Dictionary = item.tab_detector_target
	var panel := Rect2(564, 82, 92, 163)
	s.draw_rect(panel.grow(3), Trim.INK)
	Trim.wash(s, panel, ENAMEL, Color("#d6c5a7"))
	s.draw_rect(panel.grow(-2), Color("#b5a897"), false, 1)
	s.draw_circle(Vector2(610, 96), 7, METAL)
	s.draw_circle(Vector2(610, 96), 5, GLASS)
	s.draw_line(Vector2(610, 94), Vector2(610, 99), Color.BLACK, 2)
	var led := Rect2(575, 109, 70, 13)
	s.draw_rect(led.grow(2), GLASS)
	for i in range(4):
		var lit := sweep == i if sweep >= 0 else target.is_empty() or int(target.deal_index) == i
		var lamp := Rect2(led.position + Vector2(i * 18, 0), Vector2(16, 13))
		var light := Trim.MINT if sweep >= 0 else Trim.ROSE if armed or item.peek_missed else Color("#41e89c")
		if lit:
			s.live(func() -> void:
				s.draw_rect(lamp.grow(3), Color(light, 0.20 + 0.09 * sin(float(s.surface_flicker()) * 4.0))))
			Trim.wash(s, lamp, light, light.darkened(0.26))
		if sweep >= 0 or not target.is_empty():
			s.surface_label_centered_plain(str(i + 1), lamp, 10, GLASS if lit else METAL)
	var label := "STOP" if active else "SCAN" if scan else "READ" if armed else "PEEK"
	var warning := "+%d HEAT" % int(item.peek_heat)
	if scan:
		warning = "DETECTOR" if not active else "+%d HEAT/WIN" % int(item.tab_detector_next_heat)
	var readout := Rect2(571, 128, 78, 59)
	if sweep >= 0:
		_readout(s, readout, "READING", str(sweep + 1), "•  •  •", Trim.MINT)
	elif armed:
		_readout(s, readout, "LIGHT ON", "COLUMN %d" % (Penlight.lit(torch) + 1), "", Trim.GOLD)
		var bar := Rect2(readout.position + Vector2(8, 46), Vector2(62, 6))
		var on := int(torch.path[0][1])
		s.live(func() -> void:
			var left := clampf(1.0 - float(int(s.surface_simulation_time_msec()) - on) / Penlight.LIFE_MSEC, 0.0, 1.0)
			s.draw_rect(bar, METAL.darkened(0.5))
			s.draw_rect(Rect2(bar.position, Vector2(bar.size.x * left, 6)), Trim.GOLD if left > 0.3 else Trim.ROSE))
	elif not target.is_empty():
		var cost := Money.format_currency_amount(state.wager_currency, target.total_cost)
		var count := int(target.tickets_until)
		var distance := "NEXT" if count == 1 else "%d PULLS" % count
		_readout(s, readout, "COLUMN %d" % (int(target.deal_index) + 1), distance, cost + " TOTAL", Trim.MINT)
	elif active:
		_readout(s, readout, "DETECTOR", "NO WINS", "LEFT", Trim.GOLD)
	elif item.peek_missed:
		_readout(s, readout, "PEEK", "MISS", "NO TIP", Trim.ROSE)
	else:
		s.surface_label_centered_plain("PLAY", Rect2(567, 129, 86, 17), 13, PRINT)
		s.surface_label_centered_plain("THE", Rect2(567, 146, 86, 17), 13, PRINT)
		s.surface_label_centered_plain("MASTER", Rect2(566, 163, 88, 25), 18, PRINT)
	var stock: bool = state.pull_tab_deals.any(func(row): return row.remaining > 0)
	_key(s, Rect2(573, 194, 74, 26), "pull_tab_detector_scan", label, Trim.MINT if scan else Trim.ROSE, stock or active, armed or active)
	s.surface_label_centered_plain(warning if stock or active else "EMPTY", Rect2(566, 223, 88, 17), 10, GLASS)
	var line := _guidance(s, state, item, target, armed, sweep, stock)
	s.surface_label_centered_plain(line, Rect2(230, 296, 426, 22), 12, Trim.ROSE if armed else Trim.IVORY)


static func _readout(s, box: Rect2, top: String, main: String, bottom: String, ink: Color) -> void:
	s.draw_rect(box.grow(1), METAL)
	s.draw_rect(box, GLASS)
	s.surface_label_centered_plain(top, Rect2(box.position, Vector2(78, 17)), 10, ink)
	s.surface_label_centered_plain(main, Rect2(box.position + Vector2(2, 16), Vector2(74, 26)), 17, ink)
	s.surface_label_centered_plain(bottom, Rect2(box.position + Vector2(0, 41), Vector2(78, 17)), 10, ENAMEL)


static func _guidance(s, state: Dictionary, item: Dictionary, target: Dictionary, armed: bool, sweep: int, stock: bool) -> String:
	if sweep >= 0: return "Looking for a winning ticket…"
	if armed:
		return "Read the steady gold in the beam. Tap a stack to dodge the laser."
	if s.surface_region_hovered("cash_in_tickets") and state.pull_tab_cashout_heat > 0:
		return "Cash in   /   +%d Heat" % state.pull_tab_cashout_heat
	if item.tarot_armed:
		return "TAROT   /   Next ticket burns, even a winner. Read the next five."
	if not stock: return "Sold out"
	if s.surface_region_hovered("pull_tab_detector_scan") and item.tab_detector_available and not item.tab_detector_active:
		return "Free scan. Buying a winner adds +%d Heat." % item.tab_detector_next_heat
	if not target.is_empty():
		var col := int(target.deal_index) + 1
		var pulls := int(target.tickets_until)
		var gold: Dictionary = state.pull_tab_deals[col - 1].xray_target
		if not gold.is_empty():
			var prize := Money.format_currency_amount(state.wager_currency, gold.payout)
			var next := "next" if pulls == 1 else "in %d pulls" % pulls
			if int(gold.tickets_until) == pulls:
				return "Column %d wins %s %s. Both lights point to it." % [col, prize, next]
			return "Column %d wins %s. Gold %s is %d pulls away." % [col, next, prize, gold.tickets_until]
		if pulls == 1: return "Buy column %d next for a winning ticket." % col
		return "Buy %d tickets from column %d. The last one wins." % [pulls, col]
	if s.surface_region_hovered("pull_tab_buy_all"):
		return "One ticket per lit column, from left to right"
	if item.peek_missed: return "No winner in the light. Buy any ticket or risk another Peek."
	if item.tab_detector_active: return "No more winning tickets in these stacks."
	if s.surface_region_hovered("pull_tab_detector_scan"):
		return "Shine a penlight up the stacks. Every Peek adds Heat."
	var hover := int(s.surface_hovered_index("pull_tab_buy"))
	if hover >= 0 and hover < state.pull_tab_deals.size():
		var deal: Dictionary = state.pull_tab_deals[hover]
		var mark: Dictionary = deal.xray_target
		if not mark.is_empty():
			return "Column %d   /   %s wins %s   /   %s to reach it" % [hover + 1, mark.ticket_label,
				Money.format_currency_amount(state.wager_currency, mark.payout), Money.format_currency_amount(state.wager_currency, mark.total_cost)]
		return "%s   /   %d left   /   Match three in a row" % [deal.display_name, deal.remaining]
	if item.xray_available and not item.xray_targets.is_empty():
		return str(item.winner_marker_label) + "   /   Gold shows the prize. Cost includes the winning pull."
	if state.pull_tab_tray_count > 0: return "Keep buying or collect the tray to open your tickets"
	if state.pull_tab_stack_count > 0: return "Open the scratch mat to play your tickets"
	if state.pull_tab_set.indices.is_empty(): return "Not enough for a ticket"
	return "Choose a price or buy one from each column"


static func _slot(i: int) -> Rect2:
	return Rect2(241 + COLUMN_STEP * i, 338, 66, 26)


static func _tray(s, state: Dictionary) -> void:
	s.draw_rect(TRAY, Color("#090810"))
	s.draw_rect(TRAY, METAL, false, 1)
	var count := int(state.pull_tab_tray_count)
	var busy := bool(s.surface_animation_active(Spec.PULL_TAB_DISPENSE_CHANNEL))
	var hidden := {}
	var counts: Array = state.pull_tab_tray_column_counts.duplicate()
	if busy:
		for event in state.pull_tab_dispense_events:
			var landing := int(event.start_msec) + int(event.drop_start_msec) + int(event.drop_duration_msec)
			if not s.surface_passed(Spec.PULL_TAB_DISPENSE_CHANNEL, landing):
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
		if tops[i].has("read_mark"):
			var tint := Trim.MINT if tops[i].read_mark in ["PEEK", "SCAN"] else Trim.GOLD
			s.draw_rect(slot.grow(2), tint, false, 2)
			Trim.diamond(s, slot.position, Vector2(5, 5), tint)
		if n > 1:
			var badge := Rect2(slot.position + Vector2(-3, 11), Vector2(25, 16))
			s.draw_rect(badge, WINE)
			s.surface_label_centered_plain("x%d" % n, badge, 10, Trim.IVORY)
	var label := Rect2(237, 372, 313, 25)
	if busy:
		var delivered := maxi(0, count - hidden.size())
		s.surface_label_centered_plain("IN TRAY   %d / %d" % [delivered, count], label, 12, Trim.GOLD)
		s.live(func() -> void:
			var elapsed := int(s.surface_elapsed(Spec.PULL_TAB_DISPENSE_CHANNEL) * 1000.0)
			for event in state.pull_tab_dispense_events:
				_dispense(s, event, elapsed - int(event.start_msec)))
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
	if elapsed < 0 or elapsed >= start + duration: return
	var slot := _slot(event.deal_index)
	var latch := smoothstep(0.0, maxf(1.0, start), elapsed)
	var impact := Spec.dispense_impact_msec(event)
	var fall := clampf(float(elapsed - start) / maxi(1, impact - start), 0.0, 1.0)
	var settle := clampf(float(elapsed - impact) / maxi(1, start + duration - impact), 0.0, 1.0)
	var side := -1.0 if int(event.deal_index) % 2 == 0 else 1.0
	# A folded edge emerges from the bottom of the magazine, falls under
	# gravity, then springs once. End at the exact resting pose of the stub.
	var center := Vector2(slot.get_center().x, lerpf(190.0, 204.0, latch))
	var drift := sin(fall * PI)
	center.x += side * drift * 7.0
	center.y = lerpf(center.y, slot.get_center().y, fall * fall)
	center.y -= 4.0 * sin(settle * PI) * (1.0 - settle)
	var extent := Vector2(40, 6).lerp(Vector2(52, 18), latch)
	extent = extent.lerp(slot.size, smoothstep(0.0, 0.82, fall))
	var tilt := side * (0.14 * sin(fall * TAU) - 0.04 * sin(settle * PI))
	var transform: Dictionary = s.debug_design_space_transform(DESIGN)
	var scale: Vector2 = transform.scale
	var origin: Vector2 = transform.position
	s.draw_set_transform(origin + center * scale, tilt, scale)
	var box := Rect2(-extent * 0.5, extent)
	s.draw_rect(Rect2(box.position + Vector2(2, 4) * drift, box.size), Color(Trim.INK, drift * 0.36))
	Paper.stub(s, event.ticket, box)
	s.surface_begin_design_space(DESIGN)


static func _on_mat(s, state: Dictionary) -> void:
	if s.surface_animation_active(Spec.PULL_TAB_FILE_CHANNEL):
		_file_slip(s, state)
		return
	if state.pull_tab_stack_count == 0:
		Paper.receipt(s, TICKET, state.pull_tab_pending_payout_text, state.pull_tab_winner_count, false)
		_caption(s, "ALL TICKETS FILED", Trim.IVORY)
		return
	var ticket: Dictionary = state.pull_tab_stack.front()
	var sealed := not bool(ticket.fully_revealed)
	var current := str(ticket.id) == str(state.pull_tab_reveal_animation_ticket_id)
	var peeling := current and bool(s.surface_animation_active(Spec.PULL_TAB_REVEAL_CHANNEL))
	var time := float(ticket.revealed_count) * Spec.ROW_STEP_MSEC if sealed else 999999.0
	if current and not sealed:
		# A win can keep sparkling for a second after its row opens.
		var duration := float(s.surface_animation_duration(Spec.PULL_TAB_REVEAL_CHANNEL))
		var spark_end := Spec.win_time(ticket) + 1000 - float(state.get("pull_tab_peel_lead", 0))
		var end_msec := duration * 1000.0 * spark_end / Spec.PULL_TAB_REVEAL_TOTAL_MSEC
		if peeling or (int(ticket.payout) > 0 and not s.surface_passed(Spec.PULL_TAB_REVEAL_CHANNEL, end_msec, true)):
			time = Spec.peel_time(s, state)
	var won := not sealed and int(ticket.payout) > 0 and time >= Spec.win_time(ticket)
	Paper.ticket_face(s, TICKET, ticket, state.wager_currency, time)
	if won:
		_win_banner(s, ticket, state.wager_currency, (time - Spec.win_time(ticket)) / 1000.0)
	elif sealed or peeling:
		_caption(s, "Match three symbols in a row", Trim.GOLD)
	else:
		_caption(s, "NO MATCH", Trim.IVORY)
	if peeling or state.pull_tab_auto_open_active: return
	var action := "pull_tab_reveal_next" if sealed else Spec.PULL_TAB_FILE_TICKET_ACTION
	if sealed:
		s.surface_add_drag_hit(TICKET, action, 0)
	else:
		s.surface_add_exact_invisible_hit(TICKET, action, 0)
	if s.surface_region_hovered(action):
		s.draw_rect(TICKET.grow(3), Trim.GOLD if sealed else Trim.MINT if won else Trim.IVORY, false, 1)


static func _file_slip(s, state: Dictionary) -> void:
	var ticket: Dictionary = state.pull_tab_file_animation_ticket
	var won := int(ticket.payout) > 0
	var t := float(s.surface_animation_progress(Spec.PULL_TAB_FILE_CHANNEL))
	var slide := smoothstep(0.0, 1.0, t)
	var destination := Rect2(383 if won else 62, 205, 73, 29)
	var box := Rect2(TICKET.position.lerp(destination.position, slide), TICKET.size.lerp(destination.size, slide))
	box.position.y -= sin(t * PI) * 23
	var label := Money.format_currency_amount(state.wager_currency, ticket.payout) + " FILED" if won else "NO MATCH"
	_caption(s, label, Trim.MINT if won else Trim.IVORY)
	# Flip off the printed face before the back of the ticket slides away.
	var transform: Dictionary = s.debug_design_space_transform(MAT_DESIGN)
	var scale: Vector2 = transform.scale
	var origin: Vector2 = transform.position
	var turn := clampf(t * 1.85, 0.0, 1.0)
	var squash := maxf(0.025, absf(cos(turn * PI)))
	var tilt := (0.12 if won else -0.12) * sin(PI * t)
	s.draw_set_transform(origin + box.get_center() * scale, tilt, scale * box.size / TICKET.size * Vector2(1, squash))
	var face := Rect2(-TICKET.size * 0.5, TICKET.size)
	if turn < 0.5:
		Paper.ticket_face(s, face, ticket, state.wager_currency, 999999.0)
	else:
		Paper.stub(s, ticket, face)
		if won: Trim.rim(s, face.grow(3), Trim.GOLD)
	s.surface_begin_design_space(MAT_DESIGN)


static func _win_banner(s, ticket: Dictionary, currency: String, age: float) -> void:
	var bounce := sin(PI * clampf(age / 0.38, 0.0, 1.0))
	var amount := Money.format_currency_amount(currency, ticket.payout)
	var plate := Rect2(131, 198 - 4 * bounce, 256, 39)
	var big := int(ticket.payout) >= maxi(1, int(ticket.price)) * 10
	var gold := Trim.GOLD.lightened(0.3 * bounce)
	var row := int(ticket.get("winning_row_index", -1))
	if age < 1.0:
		_sparks(s, age, big, row)
		s.draw_rect(TICKET.grow(4), Color(gold, bounce * 0.25), false, 5)
	Trim.rim(s, TICKET.grow(2), gold)
	s.draw_rect(Rect2(plate.position + Vector2(1, 3), plate.size), Trim.SHADOW)
	Trim.wash(s, plate, Color("#14524d"), Color("#09252b"))
	Trim.rim(s, plate, gold)
	var left := Rect2(plate.position + Vector2(4, 4), Vector2(82, 31))
	Trim.wash(s, left, Trim.IVORY, gold)
	s.surface_label_centered_plain("BIG WIN" if big else "WINNER", left, 14, Trim.INK)
	s.surface_label_centered_plain(amount, Rect2(plate.position + Vector2(89, 1), Vector2(110, 37)), 26 + roundi(3 * bounce), Trim.IVORY)
	if row >= 0:
		s.draw_line(plate.position + Vector2(201, 7), plate.position + Vector2(201, 32), gold, 1)
		s.surface_label_centered_plain("ROW %d" % (row + 1), Rect2(plate.position + Vector2(203, 1), Vector2(50, 37)), 11, Trim.MINT)


static func _sparks(s, age: float, big: bool, row: int) -> void:
	# Keep the amount, winning symbols and prize table readable throughout.
	for side in [-1, 1]:
		for i in range(18 if big else 11):
			var t := clampf((age - 0.025 * (i % 4)) / (0.68 + 0.1 * (i % 3)), 0.0, 1.0)
			var radius := (3.0 + i % 4) * sin(t * PI)
			if radius < 0.45: continue
			var x := 208 + (13 + i * 23 % 35) * (1.0 - pow(1.0 - t, 3))
			var y := 90 + 36 * row - (62 + i * 41 % 162) * t + 173 * t * t
			var center := Vector2(259 + side * x, y)
			var color := [Trim.GOLD, Trim.MINT, Trim.IVORY][i % 3] as Color
			if i % 2 == 0:
				Trim.diamond(s, center, Vector2(radius * 0.35, radius), color)
				Trim.diamond(s, center, Vector2(radius, radius * 0.35), color)
			else:
				var spin := Vector2.from_angle(i + t * TAU) * radius * 0.65
				s.draw_line(center - spin, center + spin, color, 2)


static func _caption(s, label: String, color: Color) -> void:
	var strip := Rect2(125, 204, 268, 27)
	s.draw_rect(strip, Color(Trim.INK, 0.91))
	s.surface_label_centered_plain(label, strip, 13, color)
