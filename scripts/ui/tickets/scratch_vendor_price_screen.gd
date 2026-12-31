extends BaseButton

const Cargo := preload("res://scripts/core/collection/sealed_container_carry.gd")
const Market := Cargo.Market
const Index := preload("res://scripts/core/tickets/ticket_market_index.gd")
const Chart := preload("res://scripts/ui/tickets/ticket_candle_chart.gd")
const INDEX_MINUTES := 6 * 60
const FACE := Vector2(288, 170)
const PLOT := Rect2(56, 56, 180, 61)
const PHOSPHOR := Color("#acffc6")
const DIM := Color("#81b399")

var item_id := ""
var title := ""
var caption := ""
var closed := false
var minute := -1
var samples := PackedVector2Array()
var reference := PackedVector2Array()
var _chart: Chart
var _reference_chart: Chart
var _history_count := 0
var _run: RunState
var _revision := -1
var _prices := {}
var _tube := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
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
	var same_item := _run == run and item_id == id and _revision == revision and closed == market_closed and minute <= now
	if same_item and minute == now: return
	if same_item and not id.is_empty() and minute / Market.Exchange.INDICATION == now / Market.Exchange.INDICATION and Market.Exchange.start(run) <= 0:
		minute = now
		_extend_to_now()
		_update_chart()
		return
	var extended := same_item and _append_print_quote(item, now)
	if not same_item: _prices.clear()
	_run = run
	item_id = id
	tooltip_text = "" if id.is_empty() else "Show the global market index"
	mouse_default_cursor_shape = CURSOR_ARROW if id.is_empty() else CURSOR_POINTING_HAND
	_revision = revision
	closed = market_closed
	minute = now
	title = str(item.get("name", ""))
	if not extended:
		caption = ""
		samples.clear()
		reference.clear()
	if item.is_empty():
		title = "Global market index"
		caption = "Open 100 · all formats"
		_sample_index()
	elif not extended:
		if item.get("box", false):
			var product: Dictionary = Cargo.Paper.PRODUCTS.get(item.get("product", ""), {})
			if not product.is_empty():
				title = "%s · %s" % [Cargo.Paper.Series.name_of(item.series), product.name]
			caption = str(item.get("edition", ""))
			if not closed: _sample_container(item, resolver)
		else:
			caption = "%s #%03d%s" % [item.edition, item.serial, " · Foil" if item.foil else ""]
			var definition := Cargo.Paper.Series.definition(item.type_id)
			var title_row := Market.histories(run, [definition])[0]
			var record: Dictionary = run.narrative_flags.get(Market.PRINTS, {}).get(id, {})
			if record.is_empty():
				record = item.duplicate()
				record.merge({"copy_id": id, "first": now})
			if closed and not record.has("opened"):
				reference = Market.before_issue(title_row.samples, int(record.first))
			else:
				var row := Market.print_history(run, record, title_row)
				samples = row.samples
				reference = row.reference
				if row.closed:
					# Zero marks a market closure.
					var end := samples[-1].x
					samples.remove_at(samples.size() - 1)
					if samples[-1].x < end: samples.append(Vector2(end, samples[-1].y))
	_history_count = samples.size()
	_extend_to_now()
	accessibility_description = "Inspect an item to see market prices since the start of this run."
	if item.is_empty():
		accessibility_description = "Global market index, last six game hours. Loose tickets, packs, bundles and booster boxes each carry a quarter of the index. Opened at 100 points. Current index %.1f points." % samples[-1].y
	elif closed:
		accessibility_description = "%s %s. Sealed market closed." % [title, caption]
	elif not samples.is_empty():
		accessibility_description = "%s %s. Run price history. Current price $%d." % [title, caption, int(samples[-1].y)]
	if not reference.is_empty(): accessibility_description += " The earlier trace shows the title price before this copy was issued."
	_update_chart()


# With the same market revision there were no orders between auctions.
# A live print only needs the new five-minute mark, never the trailing
# point drawn by _extend_to_now between quotes.
func _append_print_quote(item: Dictionary, now: int) -> bool:
	if closed or item_id.is_empty() or item.get("box", false) or _history_count == 0: return false
	if Market.Exchange.start(_run) != 0 or Market.Factors.start(_run) != 0: return false
	var interval := Market.Exchange.INDICATION
	if now / interval != minute / interval + 1: return false
	var record: Dictionary = _run.narrative_flags.get(Market.PRINTS, {}).get(item_id, {})
	if record.is_empty() or record.has("opened"): return false
	var tick := now / interval * interval
	var definition := Cargo.Paper.Series.definition(item.type_id)
	var price := Market.print_price(_run, record, Market.quote_at(_run, definition, tick), tick)
	samples.resize(_history_count)
	if samples[-1].y != price: samples.append(Vector2(tick, price))
	return true


func _update_chart() -> void:
	var span := minute - _start_minute()
	_chart = null if samples.is_empty() else Chart.new(samples, span, 24)
	_reference_chart = null if reference.is_empty() else Chart.new(reference, span, 24)
	queue_redraw()


func _extend_to_now() -> void:
	if closed or _history_count == 0: return
	samples.resize(_history_count)
	if samples[-1].x < minute:
		samples.append(Vector2(minute, samples[-1].y))


func _start_minute() -> int:
	return maxi(0, minute - INDEX_MINUTES) if item_id.is_empty() else 0


func _sample_index() -> void:
	var first := _start_minute()
	var visible_prices := {}
	for tick: int in Index.times(_run, first, minute):
		var level: float
		if _prices.has(tick):
			level = _prices[tick]
		else:
			level = Index.level(_run, tick)
		visible_prices[tick] = level
		samples.append(Vector2(tick, level))
	_prices = visible_prices


func _sample_container(item: Dictionary, resolver: CollectionItemResolver) -> void:
	var definitions := []
	for id: String in Cargo.Paper.Series.titles(str(item.series)):
		definitions.append(Cargo.Paper.Series.definition(id))
	var timestamps := {0: true}
	Market.add_premium_ticks(_run, timestamps, 0, minute)
	Market.add_title_ticks(_run, definitions, timestamps)
	var ticks := timestamps.keys()
	ticks.sort()
	# Every booster mark uses the same opening basket for this history.
	var print_averages := {}
	for tick: int in ticks:
		if not _prices.has(tick):
			_prices[tick] = Cargo.market_value(_run, item, resolver, tick, print_averages)
		samples.append(Vector2(tick, _prices[tick]))


func _draw() -> void:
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
	var quote := "Closed" if closed else (_quote_label(samples[-1].y) if not samples.is_empty() else "")
	if item_id.is_empty() and not quote.is_empty(): quote += " pts"
	_text(Vector2(149, 49), quote, 14, PHOSPHOR, 87, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 7:
		var x := PLOT.position.x + i * PLOT.size.x / 6.0
		draw_line(Vector2(x, PLOT.position.y), Vector2(x, PLOT.end.y), Color("#284538"))
	for i in 3:
		var y := PLOT.position.y + i * PLOT.size.y / 2.0
		draw_line(Vector2(PLOT.position.x, y), Vector2(PLOT.end.x, y), Color("#345341"))
	if samples.is_empty() and reference.is_empty():
		_text(Vector2(PLOT.position.x, 91), "Sealed market closed" if closed else "Inspect an item", 13, DIM, PLOT.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_draw_trace()
	var age := maxi(0, minute - _start_minute())
	var start_label := "−%dm" % age if age < 60 else "−%dh%02dm" % [age / 60, age % 60]
	_text(Vector2(PLOT.position.x, 136), start_label, 10, DIM)
	if reference.is_empty():
		if _chart != null:
			var duration := "%dm" % _chart.interval if _chart.interval % 60 != 0 else "%dh" % (_chart.interval / 60)
			_text(Vector2(100, 136), duration + " bars · EMA 4", 10, DIM, 105, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		draw_line(Vector2(102, 132), Vector2(111, 132), Color("#a4aab1"), 2)
		_text(Vector2(115, 136), "Title before issue", 10, DIM, 91)
	_text(Vector2(205, 136), "Now", 11, DIM, 31, HORIZONTAL_ALIGNMENT_RIGHT)


func _quote_label(value: float) -> String:
	return "%.1f" % value if item_id.is_empty() else "$%d" % int(value)


func _draw_trace() -> void:
	var primary := _chart if _chart != null else _reference_chart
	var low := primary.low
	var high := primary.high
	if _reference_chart != null:
		low = minf(low, _reference_chart.low)
		high = maxf(high, _reference_chart.high)
	var upper_y := PLOT.get_center().y + 4 if high == low else PLOT.position.y + 6
	_text(Vector2(16, upper_y), _quote_label(high), 10, DIM, 36, HORIZONTAL_ALIGNMENT_RIGHT)
	if high != low:
		_text(Vector2(16, PLOT.end.y), _quote_label(low), 10, DIM, 36, HORIZONTAL_ALIGNMENT_RIGHT)
	var plot := PLOT.grow_individual(0,-3,0,-3)
	if _reference_chart != null: _reference_chart.paint(self, plot, _start_minute(), minute, low, high, true)
	if _chart != null: _chart.paint(self, plot, _start_minute(), minute, low, high)


func _text(at: Vector2, copy: String, pixels: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, at, copy, align, width, pixels, color)
