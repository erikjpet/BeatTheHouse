extends RefCounted

const Trim := preload("res://scripts/games/salon_trim.gd")
const Spec := preload("res://scripts/games/pull_tab_machine_spec.gd")
const Money := preload("res://scripts/ui/player_text.gd")
const RED := Color("#9e213d")
const PAPER := Color("#fff2ce")
const INK := Color("#35182b")
const FELT := Color("#0b3d39")


# The flare and the open windows use the same printed marks.
static func symbol(s, mark: String, p: Vector2, r: float) -> void:
	var gold := Color("#ffbf31")
	var red := Color("#fd4058")
	match mark:
		"CHERRY":
			for side in [-1, 1]:
				var fruit := p + Vector2(side * 0.47, 0.38 + side * 0.1) * r
				s.draw_line(fruit, p + Vector2(0.25, -0.8) * r, Trim.MINT, r * 0.19)
				s.draw_circle(fruit, r * 0.47, RED)
				s.draw_circle(fruit - Vector2(0.06, 0.1) * r, r * 0.39, red)
				s.draw_circle(fruit - Vector2(0.17, 0.24) * r, r * 0.12, PAPER)
			Trim.diamond(s, p - Vector2(0.18, 0.8) * r, Vector2(0.49, 0.23) * r, Color("#8ce672"))
		"LEMON":
			Trim.diamond(s, p, Vector2(1.05, 0.7) * r, gold)
			s.draw_circle(p, r * 0.71, gold)
			s.draw_circle(p + Vector2(0.08, -0.12) * r, r * 0.59, Color("#ffef4f"))
			Trim.diamond(s, p + Vector2(0.55, -0.73) * r, Vector2(0.53, 0.21) * r, Trim.MINT)
		"BELL":
			s.draw_circle(p - Vector2(0, r * 0.77), r * 0.21, Trim.IVORY)
			s.draw_circle(p + Vector2(0, r * 0.67), r * 0.28, Color("#ff8135"))
			s.draw_circle(p, r * 0.71, gold)
			s.draw_polygon([p + Vector2(-0.66, -0.2) * r, p + Vector2(0.66, -0.2) * r,
				p + Vector2(0.91, 0.57) * r, p + Vector2(-0.91, 0.57) * r], [gold])
			s.draw_line(p + Vector2(-0.82, 0.4) * r, p + Vector2(0.82, 0.4) * r, PAPER, r * 0.17)
		"BAR":
			var box := Rect2(p - Vector2(1.38, 0.64) * r, Vector2(2.76, 1.28) * r)
			s.draw_rect(box, PAPER)
			s.surface_label_centered_plain("BAR", box, int(r * 1.03), INK)
		"7":
			var path := [p + Vector2(-0.78, -0.67) * r, p + Vector2(0.7, -0.67) * r, p + Vector2(-0.25, 0.85) * r]
			s.draw_polyline(path, red, r * 0.53)
			s.draw_line(p + Vector2(-0.4, 0.04) * r, p + Vector2(0.55, 0.04) * r, PAPER, r * 0.18)
		"CROWN":
			s.draw_polygon([p + Vector2(-0.77, 0.69) * r, p + Vector2(-1, -0.62) * r,
				p + Vector2(-0.42, -0.06) * r, p - Vector2(0, r), p + Vector2(0.42, -0.06) * r,
				p + Vector2(1, -0.62) * r, p + Vector2(0.77, 0.69) * r], [gold])
			s.draw_circle(p + Vector2(0, 0.22) * r, r * 0.2, RED)
			s.draw_line(p + Vector2(-0.74, 0.74) * r, p + Vector2(0.74, 0.74) * r, PAPER, r * 0.17)
		_:
			s.surface_label_centered_plain(mark.left(3), Rect2(p - Vector2(12, 7), Vector2(24, 14)), 8, PAPER)


static func stub(s, ticket: Dictionary, rect: Rect2) -> void:
	var colors: Dictionary = ticket.get("palette", {})
	var paper := Color(str(colors.get("paper", "#fff0d8")))
	var stripe := Color(str(colors.get("accent", "#ff4fb3")))
	s.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Trim.SHADOW)
	s.draw_rect(rect, paper)
	s.draw_rect(rect, stripe.darkened(0.34), false, 1)
	var w := rect.size.x
	var h := rect.size.y
	s.draw_rect(Rect2(rect.position + Vector2(w * 0.05, h * 0.11), Vector2(w * 0.9, h * 0.21)), stripe)
	for i in range(3):
		s.draw_rect(Rect2(rect.position + Vector2(w * (0.06 + 0.15 * i), h * 0.48), Vector2(w * 0.11, h * 0.35)), INK)
	if h < 14: return
	s.surface_label_centered_plain(str(ticket.get("ticket_number", "")),
		Rect2(rect.position + Vector2(w * 0.5, h * 0.35), Vector2(w * 0.46, h * 0.57)), int(clampf(h * 0.37, 7, 15)), INK)


static func _stock(s, box: Rect2, paper: Color, ink: Color) -> void:
	s.draw_rect(Rect2(box.position + Vector2(3, 5), box.size), Trim.SHADOW)
	Trim.wash(s, box, paper, paper.darkened(0.08))
	s.draw_rect(box.grow(-4), ink, false, 1)
	for x in [box.position.x, box.end.x]:
		for i in range(7):
			s.draw_circle(Vector2(x, box.position.y + 12 + 23 * i), 2.6, FELT)


# The hand uses only public details until a ticket has actually been peeled.
static func hand_print(s: CanvasItem, box: Rect2, item: Dictionary) -> void:
	var paper := Color(str(item.palette.get("paper", "#fff0d8")))
	var accent := Color(str(item.palette.get("accent", "#ff4fb3")))
	var ink := INK.lerp(accent, 0.26)
	var w := box.size.x
	var h := box.size.y
	var p := box.position
	var edge := maxf(1.0, w * 0.018)
	s.draw_rect(Rect2(p + Vector2(edge, edge * 2), box.size), Trim.SHADOW)
	Trim.wash(s, box, paper.lightened(0.18), paper.darkened(0.12))
	s.draw_rect(box, ink, false, edge)
	s.draw_rect(box.grow(-edge * 2), accent, false, edge)
	var header := Rect2(p + box.size * Vector2(0.065, 0.045), box.size * Vector2(0.87, 0.29))
	Trim.wash(s, header, ink, Trim.INK)
	var read_mark := str(item.get("read_mark", ""))
	var marked := not read_mark.is_empty() and not bool(item.opened)
	var tint := Trim.MINT if read_mark in ["PEEK", "SCAN"] else Trim.GOLD
	if marked:
		s.draw_rect(header, tint, false, edge)
	# Either edge can be exposed as the selected ticket moves across the fan.
	for side in [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT]:
		_stamp_text(s, header, 0.28, "%03d" % item.order, 0.15, tint if marked else PAPER, side)
	Trim.diamond(s, header.position + header.size * Vector2(0.5, 0.28), Vector2(0.033, 0.044) * w, Trim.GOLD)
	_stamp_text(s, header, 0.77, item.name.to_upper(), 0.105, PAPER)
	for i in range(3):
		var strip := Rect2(p + box.size * Vector2(0.09, 0.39 + i * 0.145), box.size * Vector2(0.82, 0.118))
		var opened := bool(item.opened)
		s.draw_rect(strip, ink if opened else paper.lightened(0.35))
		s.draw_rect(strip, ink, false, edge * 0.55)
		if not opened:
			_stamp_text(s, strip, 0.5, "PULL  %d" % (i + 1), 0.115, ink)
			for x in [0.12, 0.88]:
				var arrow := strip.position + strip.size * Vector2(x, 0.5)
				var r := w * 0.036
				s.draw_polyline([arrow - Vector2(r, r), arrow, arrow + Vector2(-r, r)], ink, edge)
			continue
		for j in range(3):
			var center := strip.position + strip.size * Vector2(0.24 + j * 0.26, 0.5)
			var r := w * 0.062
			var mark := str(item.rows[i][j])
			if mark in ["BELL", "CHERRY", "CROWN", "LEMON", "7"]:
				symbol(s, mark, center, r)
			else:
				_stamp_text(s, Rect2(center - Vector2.ONE * r, Vector2.ONE * r * 2), 0.5, mark, 0.64, PAPER)
	var foot := Rect2(p + box.size * Vector2(0.065, 0.84), box.size * Vector2(0.87, 0.11))
	s.draw_rect(foot, tint if marked else FELT if item.won else ink)
	_stamp_text(s, foot, 0.5, item.note.to_upper(), 0.105, Trim.INK if marked else PAPER)


static func _stamp_text(s: CanvasItem, box: Rect2, line: float, text: String, ratio: float, tint: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	var point := maxi(1, roundi(ratio * box.size.x))
	var width := box.size.x * 0.91
	var measured := font.get_string_size(text, align, -1, point).x
	point = maxi(1, floori(point * minf(1.0, width / maxf(measured, 1.0))))
	var at := box.position + Vector2(box.size.x * 0.045, line * box.size.y + point * 0.35)
	s.draw_string(font, at, text, align, width, point, tint)


static func receipt(s, box: Rect2, amount: String, count: int, paid: bool) -> void:
	_stock(s, box, PAPER, RED)
	var p := box.position
	var face := Rect2(p + Vector2(10, 10), Vector2(258, 144))
	Trim.wash(s, face, Color("#14504e"), Color("#10212c"))
	Trim.rim(s, face.grow(-4), Trim.GOLD)
	if count > 0: symbol(s, "CROWN", p + Vector2(139, 37), 14)
	s.surface_label_centered_plain("LAST PAYOUT" if paid else "WINNINGS" if count else "NO WINNING TICKETS",
		Rect2(p + Vector2(18, 55), Vector2(242, 22)), 13, Trim.GOLD)
	s.surface_label_centered(amount, Rect2(p + Vector2(18, 77), Vector2(242, 51)), 35, Trim.IVORY)
	var stamp := Rect2(p + Vector2(283, 36), Vector2(108, 86))
	Trim.rim(s, stamp, RED)
	s.draw_rect(stamp.grow(-4), RED, false, 1)
	s.surface_label_centered_plain("PAID" if paid else "FILED", Rect2(stamp.position + Vector2(6, 6), Vector2(96, 39)), 22, RED)
	var label := "%d WINNER%s" % [count, "" if count == 1 else "S"]
	s.surface_label_centered_plain(label, Rect2(stamp.position + Vector2(7, 47), Vector2(94, 26)), 12, INK)


static func _chart(s, box: Rect2, ticket: Dictionary, currency: String, open: bool) -> void:
	var tarot := bool(ticket.get("tarot_converted", false))
	var entries: Array = ticket.get("tarot_reading" if tarot else "prize_rows", [])
	var title := "NEXT 5" if tarot else "PRIZE TABLE"
	if not ticket.has("ticket_number"):
		title = str(ticket.get("display_name", "")).to_upper()
	s.draw_rect(box, Color("#251b30") if tarot else Trim.INK)
	s.surface_label_centered_plain(title, Rect2(box.position, Vector2(box.size.x, 21)), 11, Trim.GOLD)
	for i in range(mini(entries.size(), 5 if tarot else 6)):
		var entry: Dictionary = entries[i]
		var marks: Array = entry.get("symbols", [])
		var payout := int(entry.get("payout", 0))
		var amount := Money.format_currency_amount(currency, payout)
		var hit := open and not tarot and payout > 0 and payout == int(ticket.get("payout", 0)) and str(entry.get("label", "")) == str(ticket.get("prize_label", ""))
		var row := Rect2(box.position + Vector2(3, 21 + i * 20), Vector2(box.size.x - 6, 19))
		s.draw_rect(row, Color("#116052") if hit else Color(1, 1, 1, 0.08 if i % 2 == 0 else 0.035))
		if hit:
			Trim.rim(s, row.grow(-1), Trim.GOLD)
		if tarot:
			s.surface_label_centered_plain(str(i + 1), Rect2(row.position, Vector2(18, 19)), 10, Trim.GOLD)
		if not marks.is_empty() and marks[0] != "MISS":
			symbol(s, str(marks[0]), row.position + Vector2(32 if tarot else 21, 9), 7.5)
		var inset := 45.0 if tarot else 35.0
		s.surface_label_centered_plain(amount if payout else "MISS", Rect2(row.position + Vector2(inset, 0), Vector2(row.size.x - inset, 19)), 12, Trim.MINT if hit else PAPER)
	if tarot:
		var burned := int(ticket.get("burned_payout", 0))
		var footer := "BURNED " + Money.format_currency_amount(currency, burned) if burned else "TAROT"
		s.surface_label_centered_plain(footer, Rect2(box.position + Vector2(0, 121), Vector2(box.size.x, 21)), 10, Trim.ROSE)


static func ticket_face(s, box: Rect2, ticket: Dictionary, currency: String, time: float) -> void:
	var palette: Dictionary = ticket.get("palette", {})
	var paper := Color(str(palette.get("paper", "#fff0d8")))
	var accent := Color(str(palette.get("accent", "#ff4fb3")))
	var ink := Color(str(palette.get("ink", "#241027")))
	var p := box.position
	_stock(s, box, paper, ink)
	s.draw_rect(Rect2(p + Vector2(10, 9), Vector2(258, 24)), ink)
	s.surface_label_centered_plain(str(ticket.get("display_name", "")).to_upper(),
		Rect2(p + Vector2(12, 9), Vector2(185, 24)), 15, paper)
	s.surface_label_centered_plain(str(ticket.get("ticket_number", "")),
		Rect2(p + Vector2(198, 9), Vector2(68, 24)), 13, Trim.GOLD)
	var line := "%s   /   %s   /   %s" % [ticket.get("form", ""), ticket.get("serial", ""), Money.format_currency_amount(currency, int(ticket.get("price", 0)))]
	s.surface_label_centered_plain(line, Rect2(p + Vector2(10, 33), Vector2(258, 18)), 10, ink)
	var rows: Array = ticket.get("rows", [])
	var paid_row := int(ticket.get("winning_row_index", -1))
	var matched := time >= Spec.win_time(ticket) and int(ticket.get("payout", 0)) > 0
	for i in range(mini(rows.size(), 3)):
		var row := Rect2(p + Vector2(11, 51 + i * 36), Vector2(256, 31))
		_window(s, row, rows[i], i, accent, ink, paper, time, matched and i == paid_row)
	_chart(s, Rect2(p + Vector2(277, 10), Vector2(121, 144)), ticket, currency, matched)


static func _window(s, box: Rect2, marks: Array, index: int, accent: Color, ink: Color, paper: Color, time: float, hit: bool) -> void:
	var p := box.position
	var t := Spec.row_progress(time, index)
	var age := (time - index * Spec.ROW_STEP_MSEC - Spec.PEEL_MSEC) / 1000.0
	var bounce := sin(PI * clampf(age / 0.31, 0.0, 1.0)) if hit else 0.0
	s.draw_rect(box.grow(1), ink)
	Trim.wash(s, box, Color("#0b624d") if hit else Color("#0b0711"), Color("#09332f") if hit else Color("#282330"))
	if t > 0.0:
		for i in range(mini(marks.size(), 3)):
			var center := p + Vector2(57 + i * 71, 15.5)
			if hit:
				s.draw_circle(center, 14, Color(Trim.MINT, 0.12 + bounce * 0.19))
			symbol(s, marks[i], center, 11.8 + bounce * 1.8)
			if i < 2:
				s.draw_rect(Rect2(p + Vector2(92 + i * 71, 4), Vector2(1, 23)), Color(Trim.IVORY, 0.22))
		if hit:
			Trim.rim(s, box.grow(-1), Trim.GOLD)
			for x in [15, 241]:
				Trim.diamond(s, p + Vector2(x, 15), Vector2(5, 9), Trim.GOLD)
	# The broken perforations stay on the ticket. Only the flap moves.
	var edge := box.size.x * smoothstep(0.0, 1.0, t)
	for x in range(3, int(edge) - 2, 8):
		for side in [0, 1]:
			var y := 0.0 if side == 0 else box.size.y
			s.draw_rect(Rect2(p + Vector2(x, y - 0.8), Vector2(3, 1.6)), paper)
	if box.size.x - edge < 0.1: return
	var cover := Rect2(p + Vector2(edge, 0), Vector2(box.size.x - edge, box.size.y))
	Trim.wash(s, cover, paper.lerp(accent, 0.15), paper.lerp(accent, 0.42))
	for x in range(3, int(box.size.x) - 4, 8):
		if x < edge: continue
		for y in [2, 28]:
			s.draw_rect(Rect2(p + Vector2(x, y), Vector2(5, 1)), Color(ink, 0.52))
	if edge < 97:
		s.surface_label_centered_plain("PULL  %d" % (index + 1), box, 13, ink)
	if edge < 204:
		for x in [211, 222, 233]:
			s.draw_polyline([p + Vector2(x, 10), p + Vector2(x + 5, 15.5), p + Vector2(x, 21)], Color(ink, 0.6), 2)
	if edge < 0.1:
		# A lifted half-moon grip, with two ridges to catch a thumb.
		s.draw_arc(p + Vector2(0, 15.5), 4, -PI * 0.5, PI * 0.5, 14, ink, 8)
		for x in [16, 20, 24]:
			s.draw_line(p + Vector2(x, 9), p + Vector2(x, 22), ink, 1.5)
			s.draw_line(p + Vector2(x + 1, 9), p + Vector2(x + 1, 22), Trim.IVORY, 0.8)
		return
	_fold(s, cover, t, paper, accent, index)


# Sample the curve across the back of the strip. The trailing edge lifts
# away from the slot while its shadow stays on the face of the ticket.
static func _fold(s, cover: Rect2, t: float, paper: Color, accent: Color, row: int) -> void:
	# Foreshorten the lifted end as the last perforations break. Keep
	# its free edge in the window, clear of the printed prize table.
	var lift := sin(t * PI)
	var width := 106.0 * lift * minf(1.0, 2.0 * (1.0 - t))
	if width < 0.6: return
	var base := cover.position
	var h := Vector2(0, cover.size.y)
	var cast := Vector2(5, 6) * lift
	var tip := base + Vector2(width, -lift * (12 + row * 2))
	s.draw_polygon([base, tip + cast, tip + h + cast, base + h], [Trim.SHADOW])
	var previous := base
	var bottom := base + h
	var color := paper.darkened(0.46)
	var back := paper.lerp(Trim.IVORY, 0.58)
	for i in range(1, 15):
		var u := i / 14.0
		var rise := (13.0 * sin(PI * u) + (12 + row * 2) * u) * lift
		var next := base + Vector2(width * u, -rise)
		var end := next + h + Vector2(5, -2) * u * lift
		var shade := back.darkened(0.32 * pow(1.0 - u, 10) + 0.18 * u * u)
		shade = shade.lightened(0.45 * exp(-pow((u - 0.25) * 8.0, 2.0)))
		s.draw_polygon([previous, next, end, bottom], [color, shade, shade, color])
		s.draw_line(previous, next, Trim.IVORY, 1)
		s.draw_line(bottom, end, paper.darkened(0.28), 1)
		if i == 12: s.draw_line(next, end, Color(accent, 0.52), maxf(1, width * 0.045))
		color = shade
		previous = next
		bottom = end
	s.draw_line(previous, bottom, Trim.IVORY, 1.5)
	# Bits of the broken seal spring away on alternate sides of the tear.
	if lift < 0.18: return
	for j in range(5):
		var f := fposmod(t * 5.0 + j * 0.2, 1.0)
		var from_top := (row + j) % 2 == 0
		var chip := base + Vector2(-20.0 * f, -6 * sin(f * PI) if from_top else h.y + 5 * sin(f * PI))
		Trim.diamond(s, chip, Vector2(2.0, 1.0) * lift, Color(paper, 1.0 - f))
