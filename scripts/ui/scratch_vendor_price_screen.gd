extends Control

const Cargo := preload("res://scripts/core/sealed_container_carry.gd")
const Market := Cargo.Market
const FACE := Vector2(288, 170)
const WINDOW := 6 * 60
const PLOT := Rect2(56, 56, 180, 61)
const PHOSPHOR := Color("#acffc6")
const DIM := Color("#81b399")

var item_id := ""
var title := ""
var caption := ""
var closed := false
var minute := -1
var samples := PackedVector2Array()
var _run: RunState
var _revision := -1
var _prices := {}
var _tube := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = FACE
	_tube.bg_color = Color("#0d211b")
	_tube.border_color = Color("#282e2c")
	_tube.set_border_width_all(5)
	_tube.set_corner_radius_all(13)


func fit_in(bounds: Rect2) -> void:
	var factor := minf(bounds.size.x / FACE.x, bounds.size.y / FACE.y)
	scale = Vector2.ONE * factor
	position = bounds.get_center() - FACE * factor * 0.5


func show_market(run: RunState, item: Dictionary, resolver: CollectionItemResolver) -> void:
	var now := Market.elapsed_minutes(run)
	var revision := int(run.narrative_flags.get("scratch_market_revision", 0))
	var id := str(item.get("id", ""))
	var market_closed: bool = item.get("seal_broken", false) or item.get("condition", "Untouched") != "Untouched"
	if _run == run and item_id == id and _revision == revision and closed == market_closed and minute <= now:
		if minute == now or id.is_empty(): return
	else:
		_prices.clear()
	_run = run
	item_id = id
	_revision = revision
	closed = market_closed
	minute = now
	title = str(item.get("name", ""))
	caption = ""
	samples.clear()
	if not item.is_empty():
		var first := maxi(0, now - WINDOW)
		var last := now
		var definition := {}
		if item.get("box", false):
			var product: Dictionary = Cargo.Paper.PRODUCTS.get(item.get("product", ""), {})
			if not product.is_empty():
				title = "%s · %s" % [Cargo.Paper.Series.name_of(item.series), product.name]
			caption = str(item.get("edition", ""))
			# A broken wrapper has no dated closing quote.
			if closed: last = -1
		else:
			caption = "%s #%03d%s" % [item.edition, item.serial, " · Foil" if item.foil else ""]
			definition = Cargo.Paper.Series.definition(item.type_id)
			var record: Dictionary = run.narrative_flags.get(Market.PRINTS, {}).get(id, {})
			first = maxi(first, int(record.get("first", now)))
			if closed: last = mini(now, int(record.get("opened", -1)) - 1)
		if first <= last:
			_sample_prices(item, definition, resolver, first, last)
	accessibility_description = "Inspect an item to see its six-hour price history."
	if closed:
		accessibility_description = "%s %s. Sealed market closed." % [title, caption]
	elif not samples.is_empty():
		accessibility_description = "%s %s. Six-hour market history. Current price $%d." % [title, caption, int(samples[-1].y)]
	queue_redraw()


func _sample_prices(item: Dictionary, definition: Dictionary, resolver: CollectionItemResolver, first: int, last: int) -> void:
	var cadence := Market.Exchange.INDICATION
	var ticks := [first]
	ticks.append_array(range((first / cadence + 1) * cadence, last, cadence))
	if last > first: ticks.append(last)
	var window_prices := {}
	for tick: int in ticks:
		var price: int
		if _prices.has(tick):
			price = _prices[tick]
		elif item.get("box", false):
			price = Cargo.market_value(_run, item, resolver, tick)
		else:
			price = Market.print_price(_run, item, Market.quote_at(_run, definition, tick), tick)
		window_prices[tick] = price
		samples.append(Vector2(tick, price))
	_prices = window_prices


func _draw() -> void:
	# The hood, recessed tube, speaker grille and feet belong to the table fixture.
	draw_rect(Rect2(49, 155, 191, 12), Color("#29272a"))
	draw_rect(Rect2(40, 165, 209, 5), Color("#453e3b"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 12), Vector2(13, 0), Vector2(275, 0), Vector2(288, 12), Vector2(288, 150), Vector2(280, 157), Vector2(7, 157), Vector2(0, 149)]), Color("#504c47"))
	draw_line(Vector2(12, 4), Vector2(274, 4), Color("#8b8476"), 3)
	draw_style_box(_tube, Rect2(8, 11, 244, 138))
	for y in range(19, 141, 4):
		var inset := maxi(0, 25 - y) + maxi(0, y - 135)
		draw_line(Vector2(15 + inset, y), Vector2(244 - inset, y), Color("#152d24"))
	draw_arc(Vector2(26, 29), 10, PI, PI * 1.50, 8, Color("#3d5649"), 1.5, true)
	for y in range(28, 83, 6):
		draw_rect(Rect2(260, y, 17, 2), Color("#292b29"))
	draw_circle(Vector2(268, 108), 9, Color("#242825"))
	draw_circle(Vector2(268, 107), 7, Color("#6b675d"))
	draw_line(Vector2(268, 107), Vector2(271, 102), Color("#bdb49b"), 2)
	draw_rect(Rect2(264, 132, 7, 3), PHOSPHOR)
	_text(Vector2(23, 32), title if not title.is_empty() else "Swap table", 14, PHOSPHOR, 214)
	_text(Vector2(23, 49), caption, 11, DIM, 124)
	var quote := "Closed" if closed else ("$%d" % int(samples[-1].y) if not samples.is_empty() else "")
	_text(Vector2(149, 49), quote, 14, PHOSPHOR, 87, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 7:
		var x := PLOT.position.x + i * PLOT.size.x / 6.0
		draw_line(Vector2(x, PLOT.position.y), Vector2(x, PLOT.end.y), Color("#284538"))
	for i in 3:
		var y := PLOT.position.y + i * PLOT.size.y / 2.0
		draw_line(Vector2(PLOT.position.x, y), Vector2(PLOT.end.x, y), Color("#345341"))
	if samples.is_empty():
		_text(Vector2(PLOT.position.x, 91), "Sealed market closed" if closed else "Inspect an item", 13, DIM, PLOT.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_draw_trace()
	_text(Vector2(PLOT.position.x, 136), "−6h", 11, DIM)
	_text(Vector2(78, 136), "Market · 5m quotes", 11, DIM, 125, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(205, 136), "Now", 11, DIM, 31, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_trace() -> void:
	var low := samples[0].y
	var high := low
	for sample in samples:
		low = minf(low, sample.y)
		high = maxf(high, sample.y)
	var upper_y := PLOT.get_center().y + 4 if high == low else PLOT.position.y + 6
	_text(Vector2(16, upper_y), "$%d" % int(high), 10, DIM, 36, HORIZONTAL_ALIGNMENT_RIGHT)
	if high != low:
		_text(Vector2(16, PLOT.end.y), "$%d" % int(low), 10, DIM, 36, HORIZONTAL_ALIGNMENT_RIGHT)
	var points := PackedVector2Array()
	for sample in samples:
		var x := PLOT.end.x - (minute - sample.x) * PLOT.size.x / WINDOW
		var y := PLOT.get_center().y if high == low else remap(sample.y, low, high, PLOT.end.y - 3, PLOT.position.y + 3)
		points.append(Vector2(x, y))
	if points.size() > 1:
		draw_polyline(points, Color("#416e4f"), 3.5, true)
		draw_polyline(points, PHOSPHOR, 1.6, true)
	draw_circle(points[-1], 2.5, PHOSPHOR)


func _text(at: Vector2, copy: String, pixels: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, at, copy, align, width, pixels, color)
