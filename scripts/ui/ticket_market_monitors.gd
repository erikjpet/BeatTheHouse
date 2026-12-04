extends ScrollContainer

const Market := preload("res://scripts/core/scratch_ticket_market.gd")
const WALL := Rect2(232, 3, 432, 70)
const CASE := Color("#343e41")
const GLASS := Color("#101c1d")
const INK := Color("#e6e9dc")
const DIM := Color("#abc1b4")
const TRACE := Color("#93e4b6")
const SALE_INK := Color("#f4bf72")

var rows: Array[Dictionary] = []
var elapsed := -1
var _live_run: RunState
var _print_count := -1
var _selection: Dictionary = {}
var _print_rows: Dictionary = {}
var _seed := ""
var _news: Dictionary = {}
var _wall_panels: Array[Dictionary] = []
var _grid := Control.new()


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
	visibility_changed.connect(_place_screens)


func _place_screens() -> void:
	var count := _grid.get_child_count()
	if count == 0 or _grid.size.x <= 0:
		return
	var columns := clampi(int(_grid.size.x / 201.0), 1, 4)
	var bands := ceili(float(count) / columns)
	var gap := 6.0
	_grid.custom_minimum_size.y = bands * 127 + (bands - 1) * gap
	var screen_size := Vector2((_grid.size.x - (columns - 1) * gap) / columns,
		(_grid.size.y - (bands - 1) * gap) / bands)
	for index in count:
		var band := index / columns
		var on_row := mini(columns, count - band * columns)
		var inset := (columns - on_row) * (screen_size.x + gap) * 0.5
		var screen: Control = _grid.get_child(index)
		screen.position = Vector2(inset + (index % columns) * (screen_size.x + gap), band * (screen_size.y + gap))
		screen.size = screen_size


func update_quotes(run: RunState, definitions: Array) -> void:
	var minute := Market.elapsed_minutes(run)
	var news := {"prints": int(run.narrative_flags.get("scratch_market_revision", 0)), "wins": run.narrative_flags.get(Market.NEWS_KEY, {}), "supply": run.narrative_flags.get(Market.SUPPLY_KEY, {})}
	if _live_run != run:
		_selection.clear()
		_seed = ""
	_live_run = run
	var catalog: Dictionary = run.narrative_flags.get(Market.PRINTS, {})
	var rebuild := _print_count != catalog.size() or rows.is_empty() or run.seed_text != _seed or news != _news \
		or minute < elapsed or minute / Market.SET_MINUTES != elapsed / Market.SET_MINUTES
	if not rebuild and minute == elapsed:
		return
	if rebuild:
		_print_count = catalog.size()
		rows = Market.histories(run, definitions)
		_print_rows.clear()
		_news = news.duplicate(true)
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
			screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_grid.add_child(screen)
			screen.draw.connect(_draw_detail.bind(screen, index))
			var selector := OptionButton.new()
			selector.name = "Print"
			selector.tooltip_text = "Choose a print to see its resale value since it entered the run."
			selector.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			selector.offset_left = -117
			selector.offset_right = -4
			selector.offset_top = 19
			selector.offset_bottom = 44
			selector.fit_to_longest_item = false
			selector.add_theme_font_size_override("font_size", 10)
			screen.add_child(selector)
			selector.item_selected.connect(_select_print.bind(index, selector))
		if rebuild:
			var selector: OptionButton = _grid.get_child(index).get_node("Print")
			selector.clear()
			selector.add_item("Title price")
			selector.set_item_metadata(0, "")
			for id in catalog:
				var copy: Dictionary = catalog[id]
				if copy.type_id != row.id:
					continue
				selector.add_item("%s #%03d%s" % [copy.edition, int(copy.serial), " Foil" if copy.foil else ""])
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
	if not id.is_empty() and _live_run.narrative_flags.get(Market.PRINTS, {}).has(id):
		if not _print_rows.has(id):
			_print_rows[id] = Market.print_history(_live_run, _live_run.narrative_flags[Market.PRINTS][id], row)
		row = _print_rows[id]
	_draw_panel(screen, _panel(row, elapsed, Rect2(Vector2.ZERO, screen.size), false), false)


func _select_print(item: int, index: int, selector: OptionButton) -> void:
	_selection[index] = str(selector.get_item_metadata(item))
	_grid.get_child(index).queue_redraw()


static func _duration(minutes: int) -> String:
	if minutes < 60:
		return "%dm" % minutes
	return "%dh %02dm" % [minutes / 60, minutes % 60]


static func _panel(row: Dictionary, minutes: int, rect: Rect2, compact: bool) -> Dictionary:
	var samples: PackedVector2Array = row["samples"]
	var low := int(samples[0].y)
	var high := low
	for sample in samples:
		low = mini(low, int(sample.y))
		high = maxi(high, int(sample.y))
	var sales: PackedVector2Array = row.get("trades", PackedVector2Array())
	for sale in sales:
		low = mini(low, int(sale.y))
		high = maxi(high, int(sale.y))
	var pad := maxi(1, ceili((high - low) * 0.08))
	low = maxi(0, low - pad)
	high += pad
	var origin := rect.position + (Vector2(5, 15) if compact else Vector2(37, 48))
	var end := rect.end - (Vector2(5, 5) if compact else Vector2(11, 23))
	var plot := Rect2(origin, (end - origin).max(Vector2.ONE))
	var points := PackedVector2Array()
	var previous_y := 0.0
	var last_column := -1
	var ymin := 0.0
	var ymax := 0.0
	# Collapse subpixel steps into one vertical range, retaining both extrema.
	for sample in samples:
		var column := roundi(plot.size.x * sample.x / maxi(1, minutes))
		var y := plot.end.y - plot.size.y * (sample.y - low) / (high - low)
		if column != last_column:
			if last_column >= 0:
				_append_range(points, plot.position.x + last_column, ymin, ymax, previous_y)
				points.append(Vector2(plot.position.x + column, previous_y))
			ymin = y
			ymax = y
			last_column = column
		else:
			ymin = minf(ymin, y)
			ymax = maxf(ymax, y)
		previous_y = y
	_append_range(points, plot.position.x + last_column, ymin, ymax, previous_y)
	if minutes > 0:
		points.append(Vector2(plot.end.x, previous_y))
	var executions := PackedVector2Array()
	for sale in sales:
		executions.append(Vector2(plot.position.x + plot.size.x * sale.x / maxi(1, minutes), plot.end.y - plot.size.y * (sale.y - low) / (high - low)))
	return {"rect": rect, "plot": plot, "name": row["name"], "price": int(samples[-1].y), "executions": executions,
		"points": points, "low": low, "high": high, "minutes": minutes}


static func _append_range(points: PackedVector2Array, x: float, ymin: float, ymax: float, last: float) -> void:
	points.append(Vector2(x, ymin))
	if ymax != ymin:
		points.append(Vector2(x, ymax))
		if last != ymax:
			points.append(Vector2(x, last))


static func _draw_panel(surface: Control, panel: Dictionary, compact: bool) -> void:
	var rect: Rect2 = panel["rect"]
	var plot: Rect2 = panel["plot"]
	var font := ThemeDB.fallback_font
	surface.draw_rect(rect, CASE)
	surface.draw_rect(rect.grow(-2), GLASS)
	var name_width := rect.size.x - (34 if compact else 16)
	var header := rect.position + (Vector2(5, 10) if compact else Vector2(9, 18))
	surface.draw_string(font, header, panel["name"], HORIZONTAL_ALIGNMENT_LEFT, name_width, 7 if compact else 13, INK)
	var price := "$%d" % int(panel["price"])
	if compact:
		surface.draw_string(font, rect.position + Vector2(2, 10), price, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 7, 7, TRACE)
	else:
		surface.draw_string(font, rect.position + Vector2(9, 39), price, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, TRACE)
		for i in 3:
			var y := plot.position.y + plot.size.y * i * 0.5
			surface.draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), CASE)
		for endpoint in [["high", plot.position.y + 4], ["low", plot.end.y]]:
			surface.draw_string(font, Vector2(rect.position.x + 1, endpoint[1]), "$%d" % int(panel[endpoint[0]]), HORIZONTAL_ALIGNMENT_RIGHT, 32, 10, DIM)
		var baseline := Vector2(plot.position.x, rect.end.y - 7)
		surface.draw_string(font, baseline, "0m", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, DIM)
		surface.draw_string(font, baseline, "Run time", HORIZONTAL_ALIGNMENT_CENTER, plot.size.x, 10, DIM)
		if int(panel["minutes"]) > 0:
			surface.draw_string(font, baseline, _duration(panel["minutes"]), HORIZONTAL_ALIGNMENT_RIGHT, plot.size.x, 10, DIM)
	var points: PackedVector2Array = panel["points"]
	if points.size() > 1:
		surface.draw_polyline(points, TRACE, 1.0 if compact else 1.6, true)
	surface.draw_circle(points[-1], 1.5 if compact else 2.5, TRACE)
	var executions: PackedVector2Array = panel.executions
	for point in executions:
		surface.draw_circle(point, 1.5 if compact else 3.0, SALE_INK)
	if not compact and not executions.is_empty():
		surface.draw_circle(rect.position + Vector2(76, 35), 3.0, SALE_INK)
		surface.draw_string(font, rect.position + Vector2(83, 39), "Sale", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, SALE_INK)
