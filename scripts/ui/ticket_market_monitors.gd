extends ScrollContainer

const Series := preload("res://scripts/core/scratch_pack_series.gd")

const Market := preload("res://scripts/core/scratch_ticket_market.gd")
const WALL := Rect2(232, 3, 432, 70)
const CASE := Color("#343e41")
const GLASS := Color("#101c1d")
const INK := Color("#e6e9dc")
const DIM := Color("#abc1b4")
const TRACE := Color("#65da9e")
const DOWN := Color("#f2767c")
const REFERENCE := Color("#a4aab1")
const AVERAGE := Color("#87b8d0")
const HEADER := 28
const SALE_INK := Color("#f4bf72")

var rows: Array[Dictionary] = []
var elapsed := -1
var _live_run: RunState
var _print_count := -1
var _selection: Dictionary = {}
var _inspected: Dictionary = {}
var _print_rows: Dictionary = {}
var _seed := ""
var _revision := -1
var _wall_panels: Array[Dictionary] = []
var _grid := Control.new()
var _breadth := ""


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#0c1416")
	for edge in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		background.set_content_margin(edge, 8)
	add_theme_stylebox_override("panel", background)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_grid)
	_grid.resized.connect(_place_screens)
	_grid.draw.connect(_draw_header)
	visibility_changed.connect(_place_screens)


func _place_screens() -> void:
	var count := _grid.get_child_count()
	if count == 0 or _grid.size.x <= 0:
		return
	var columns := clampi(int(_grid.size.x / 201.0), 1, 4)
	var bands := ceili(float(count) / columns)
	var gap := 6.0
	_grid.custom_minimum_size.y = HEADER + bands * 157 + (bands - 1) * gap
	var screen_size := Vector2((_grid.size.x - (columns - 1) * gap) / columns,
		(_grid.size.y - HEADER - (bands - 1) * gap) / bands)
	for index in count:
		var band := index / columns
		var on_row := mini(columns, count - band * columns)
		var inset := (columns - on_row) * (screen_size.x + gap) * 0.5
		var screen: Control = _grid.get_child(index)
		screen.position = Vector2(inset + (index % columns) * (screen_size.x + gap), HEADER + band * (screen_size.y + gap))
		screen.size = screen_size


func update_quotes(run: RunState, definitions: Array) -> void:
	var minute := Market.elapsed_minutes(run)
	var revision := int(run.narrative_flags.get("scratch_market_revision", 0))
	if _live_run != run:
		_selection.clear()
		_inspected.clear()
		_seed = ""
	_live_run = run
	var catalog: Dictionary = run.narrative_flags.get(Market.PRINTS, {})
	var listings_changed := _print_count != catalog.size() or rows.is_empty() or run.seed_text != _seed or minute < elapsed
	var rebuild := listings_changed or revision != _revision \
		or minute < elapsed or minute / Market.Exchange.INDICATION != elapsed / Market.Exchange.INDICATION
	if not rebuild and minute == elapsed:
		return
	if rebuild:
		_print_count = catalog.size()
		rows = Market.histories(run, definitions)
		_print_rows.clear()
		var advancing := 0
		var falling := 0
		for row in rows:
			var bar: Dictionary = row.bars.back()
			advancing += int(bar.close > bar.open)
			falling += int(bar.close < bar.open)
		_breadth = "%d rising   %d falling   %d flat" % [advancing, falling, rows.size() - advancing - falling]
		_grid.queue_redraw()
		_revision = revision
		_seed = run.seed_text
	elapsed = minute
	_wall_panels.clear()
	for index in rows.size():
		var row := rows[index]
		var screen_size := Vector2(104, 33)
		var x := WALL.position.x + (index % 4) * 109 + (54 if index >= 4 else 0)
		var rect := Rect2(Vector2(x, WALL.position.y + (index / 4) * 36), screen_size)
		_wall_panels.append(_panel(row, elapsed, rect, true))
		if index >= _grid.get_child_count():
			var screen := Control.new()
			screen.mouse_filter = Control.MOUSE_FILTER_PASS
			screen.gui_input.connect(_inspect_bar.bind(screen, index))
			screen.mouse_exited.connect(_clear_inspection.bind(screen, index))
			_grid.add_child(screen)
			screen.draw.connect(_draw_detail.bind(screen, index))
			var selector := OptionButton.new()
			selector.name = "Print"
			selector.tooltip_text = "Choose a print. Grey shows its title before issue. Candles show the issued copy."
			selector.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			selector.offset_left = -94
			selector.offset_right = -4
			selector.offset_top = 23
			selector.offset_bottom = 43
			selector.fit_to_longest_item = false
			selector.add_theme_font_size_override("font_size", 10)
			screen.add_child(selector)
			selector.item_selected.connect(_select_print.bind(index, selector))
		if listings_changed:
			var selector: OptionButton = _grid.get_child(index).get_node("Print")
			selector.clear()
			selector.add_item("Title price")
			selector.set_item_metadata(0, "")
			for title: String in Series.PRINTS:
				if Series.layout(title) != row.id: continue
				var key := "title/" + title
				selector.add_item(str(Series.PRINTS[title].name) + " · title")
				selector.set_item_metadata(selector.item_count-1,key)
				if _selection.get(index,"") == key: selector.select(selector.item_count-1)
			for id in catalog:
				var copy: Dictionary = catalog[id]
				if Series.layout(copy.type_id) != row.id:
					continue
				var title_prefix := str(Series.definition(copy.type_id).display_name) + " · " if copy.type_id != row.id else ""
				selector.add_item(title_prefix + "%s #%03d%s%s" % [copy.edition, int(copy.serial), " Foil" if copy.foil else "", " Misprint" if copy.get("misprint", false) else ""])
				selector.set_item_metadata(selector.item_count - 1, id)
				if _selection.get(index, "") == id:
					selector.select(selector.item_count - 1)
			selector.visible = selector.item_count > 1
		_grid.get_child(index).queue_redraw()
	if rebuild:
		_place_screens()


func draw_wall(surface: Control) -> void:
	for panel in _wall_panels:
		_draw_panel(surface, panel, true)


func _draw_detail(screen: Control, index: int) -> void:
	var row := rows[index]
	var id := str(_selection.get(index, ""))
	if id.begins_with("title/"):
		if not _print_rows.has(id):
			_print_rows[id] = Market.histories(_live_run,[Series.definition(id.trim_prefix("title/"))])[0]
		row = _print_rows[id]
	elif not id.is_empty() and _live_run.narrative_flags.get(Market.PRINTS, {}).has(id):
		if not _print_rows.has(id):
			var copy: Dictionary = _live_run.narrative_flags[Market.PRINTS][id]
			var title_row := row if copy.type_id == row.id else Market.histories(_live_run,[Series.definition(copy.type_id)])[0]
			_print_rows[id] = Market.print_history(_live_run, copy, title_row)
		row = _print_rows[id]
	var panel := _panel(row, elapsed, Rect2(Vector2.ZERO, screen.size), false)
	screen.set_meta("price_plot", panel.plot)
	if _inspected.has(index):
		var minute := int(_inspected[index])
		var tick := minute / Market.BAR_MINUTES
		var source: Array = row.bars
		var offset := tick - int(source[0].minute) / Market.BAR_MINUTES
		if minute < int(panel.first) and not panel.reference.is_empty():
			for mark: Vector2 in panel.reference:
				if mark.x > minute: break
				panel["reference_price"] = int(mark.y)
		elif minute >= int(panel.first) and minute <= int(panel.last_mark) and offset >= 0 and offset < source.size():
			panel["inspected"] = source[offset]
	_draw_panel(screen, panel, false)


func _inspect_bar(event: InputEvent, screen: Control, index: int) -> void:
	var position: Vector2
	if event is InputEventMouseMotion or (event is InputEventScreenTouch and event.pressed):
		position = event.position
	else:
		return
	var plot: Rect2 = screen.get_meta("price_plot", Rect2())
	if not plot.has_point(position):
		_clear_inspection(screen, index)
		return
	var minute := floori((position.x - plot.position.x) / plot.size.x * elapsed)
	if _inspected.get(index, -1) != minute:
		_inspected[index] = minute
		screen.queue_redraw()


func _clear_inspection(screen: Control, index: int) -> void:
	if _inspected.erase(index): screen.queue_redraw()


func _select_print(item: int, index: int, selector: OptionButton) -> void:
	_inspected.erase(index)
	_selection[index] = str(selector.get_item_metadata(item))
	_grid.get_child(index).queue_redraw()


static func _duration(minutes: int) -> String:
	if minutes < 60:
		return "%dm" % minutes
	return "%dh %02dm" % [minutes / 60, minutes % 60]


func _draw_header() -> void:
	if rows.is_empty(): return
	var font := ThemeDB.fallback_font
	_grid.draw_string(font, Vector2(5, 18), "PUNCHLINE EXCHANGE   /   15m", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	if _grid.size.x >= 610:
		_grid.draw_line(Vector2(211,14), Vector2(225,14), AVERAGE, 2)
		_grid.draw_string(font, Vector2(230,18), "EMA 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
		_grid.draw_circle(Vector2(286,14), 2.3, SALE_INK)
		_grid.draw_string(font, Vector2(293,18), "Sale", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
	if _grid.size.x >= 450:
		_grid.draw_string(font, Vector2(0, 18), _breadth, HORIZONTAL_ALIGNMENT_RIGHT, _grid.size.x - 6, 11, DIM)


static func _panel(row: Dictionary, minutes: int, rect: Rect2, compact: bool) -> Dictionary:
	var bars: Array = row.bars
	var last: Dictionary = bars.back()
	var low := int(last.low)
	var high := int(last.high)
	var max_volume := 1
	for bar: Dictionary in bars:
		low = mini(low, bar.low)
		high = maxi(high, bar.high)
	var sales: PackedVector2Array = row.trades
	for sale in sales:
		low = mini(low, int(sale.y))
		high = maxi(high, int(sale.y))
	var reference: PackedVector2Array = row.get("reference", PackedVector2Array())
	for mark in reference:
		low = mini(low, int(mark.y))
		high = maxi(high, int(mark.y))
	var pad := maxi(1, ceili((high - low) * 0.08))
	low = maxi(0, low - pad)
	high += pad
	var origin := rect.position + (Vector2(4, 13) if compact else Vector2(32, 49))
	var end := rect.end - (Vector2(4, 3) if compact else Vector2(8, 56))
	var plot := Rect2(origin, (end - origin).max(Vector2.ONE))
	var total := minutes / Market.BAR_MINUTES + 1
	var group := maxi(1, ceili(total / maxf(1.0, plot.size.x / (2 if compact else 4))))
	var buckets: Array[Dictionary] = []
	var ema := float(bars[0].open)
	for bar: Dictionary in bars:
		var index := int(bar.minute) / Market.BAR_MINUTES / group
		ema = lerpf(ema, bar.close, 0.4)
		if buckets.is_empty() or buckets[-1].index != index:
			buckets.append({"index": index, "open": bar.open, "close": bar.close, "low": bar.low, "high": bar.high, "volume": 0, "ema": ema})
		var bucket: Dictionary = buckets.back()
		bucket.close = bar.close
		bucket.low = mini(bucket.low, bar.low)
		bucket.high = maxi(bucket.high, bar.high)
		bucket.volume += bar.volume
		bucket.ema = ema
		max_volume = maxi(max_volume, bucket.volume)
	var trend := "above EMA" if last.close > ema + 0.25 else "below EMA" if last.close < ema - 0.25 else "at EMA"
	var driver := str(row.outlook)
	if bars.size() >= 4: driver = (driver + " · " if not driver.is_empty() else "") + trend
	var executions := PackedVector2Array()
	for sale in sales:
		executions.append(Vector2(plot.position.x + plot.size.x * sale.x / maxi(1, minutes),
			plot.end.y - plot.size.y * (sale.y - low) / (high - low)))
	return {"rect": rect, "plot": plot, "last": last, "name": row.name, "executions": executions, "reference": reference, "closed": row.get("closed", false),
		"bars": buckets, "first": int(row.samples[0].x), "last_mark": int(row.samples[-1].x) if row.get("closed", false) else minutes, "group": group, "max_volume": max_volume, "high": high, "low": low, "minutes": minutes,
		"driver": driver, "change": 100.0 * (int(last.close) - int(last.open)) / maxi(1, last.open)}


static func _y(plot: Rect2, price: float, panel: Dictionary) -> float:
	return plot.end.y - plot.size.y * (price - int(panel.low)) / (int(panel.high) - int(panel.low))


static func _draw_panel(surface: Control, panel: Dictionary, compact: bool) -> void:
	var rect: Rect2 = panel.rect
	var plot: Rect2 = panel.plot
	var font := ThemeDB.fallback_font
	surface.draw_rect(rect, CASE)
	surface.draw_rect(rect.grow(-2), GLASS)
	var last: Dictionary = panel.last
	var tint := TRACE if last.close > last.open else DOWN if last.close < last.open else DIM
	var header := rect.position + (Vector2(4, 10) if compact else Vector2(8, 17))
	surface.draw_string(font, header, panel.name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - (35 if compact else 12), 7 if compact else 13, INK)
	var price := "Opened" if panel.closed else "$%d" % last.close
	if compact:
		surface.draw_string(font, rect.position + Vector2(1, 10), price, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 6, 7, tint)
	else:
		surface.draw_string(font, rect.position + Vector2(8, 38), "%s  %+.1f%%" % [price, panel.change], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tint)
		for i in 3:
			var y := plot.position.y + plot.size.y * i * 0.5
			surface.draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), CASE)
		for endpoint in [[panel.high, plot.position.y + 5], [panel.low, plot.end.y]]:
			surface.draw_string(font, Vector2(rect.position.x, endpoint[1]), "$%d" % endpoint[0], HORIZONTAL_ALIGNMENT_RIGHT, 28, 9, DIM)
	var per_minute := plot.size.x / maxi(1, panel.minutes)
	var prior := PackedVector2Array()
	for mark: Vector2 in panel.reference:
		prior.append(Vector2(plot.position.x + mark.x * per_minute, _y(plot, mark.y, panel)))
	if prior.size() > 1:
		surface.draw_polyline(prior, REFERENCE, 1.4, true)
	var previous := Vector2.INF
	for bar: Dictionary in panel.bars:
		var slot := int(bar.index) * int(panel.group)
		var begin := maxi(panel.first, slot * Market.BAR_MINUTES)
		var end := mini(panel.last_mark, (slot + int(panel.group)) * Market.BAR_MINUTES)
		var width := maxf(1.0, (end - begin) * per_minute)
		var x := clampf(plot.position.x + begin * per_minute + width * 0.5, plot.position.x + 0.5, plot.end.x - 0.5)
		var top := _y(plot, maxi(bar.open, bar.close), panel)
		var bottom := _y(plot, mini(bar.open, bar.close), panel)
		var color := TRACE if bar.close > bar.open else DOWN if bar.close < bar.open else DIM
		var body := clampf(width * 0.68, 1.0, 7.0 if compact else 14.0)
		surface.draw_line(Vector2(x, _y(plot, bar.high, panel)), Vector2(x, _y(plot, bar.low, panel)), color)
		surface.draw_rect(Rect2(x - body * 0.5, top, body, maxf(1.0, bottom - top)), color)
		if not compact:
			var average := Vector2(x, _y(plot, bar.ema, panel))
			if previous.is_finite(): surface.draw_line(previous, average, AVERAGE, 1, true)
			previous = average
			var volume := 9.0 * int(bar.volume) / float(panel.max_volume)
			surface.draw_rect(Rect2(x - body * 0.5, plot.end.y + 12 - volume, body, volume), color.darkened(0.4))
	for point in panel.executions:
		surface.draw_circle(point, 1.3 if compact else 2.2, SALE_INK)
	if compact: return
	var x0 := rect.position.x + 8
	var bottom := rect.end.y
	var readout: Dictionary = panel.get("inspected", last)
	var caption := str(panel.driver) if panel.reference.is_empty() else "Grey line · title before issue"
	if panel.has("inspected"):
		var begin := maxi(panel.first, readout.minute)
		var end := mini(panel.last_mark, int(readout.minute) + Market.BAR_MINUTES)
		var x := plot.position.x + (begin + end) * 0.5 * per_minute
		surface.draw_dashed_line(Vector2(x,plot.position.y), Vector2(x,plot.end.y), DIM, 1, 3)
		caption = "%s – %s   /   run time" % [_duration(begin), _duration(end)]
	surface.draw_string(font, Vector2(plot.position.x, bottom - 32), "0m", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, DIM)
	surface.draw_string(font, Vector2(plot.position.x, bottom - 32), _duration(panel.minutes), HORIZONTAL_ALIGNMENT_RIGHT, plot.size.x, 9, DIM)
	var ohlc := "O %d   H %d   L %d   C %d   Vol %d" % [readout.open, readout.high, readout.low, readout.close, readout.volume]
	if panel.has("reference_price"): ohlc = "Title before issue   $%d" % panel.reference_price
	surface.draw_string(font, Vector2(x0, bottom - 19), ohlc, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 14, 10, INK)
	surface.draw_string(font, Vector2(x0, bottom - 6), caption, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 15, 10, DIM)
