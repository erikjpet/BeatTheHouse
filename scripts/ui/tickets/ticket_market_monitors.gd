extends ScrollContainer

const Market := preload("res://scripts/core/tickets/scratch_ticket_market.gd")
const Index := preload("res://scripts/core/tickets/ticket_market_index.gd")
const Chart := preload("res://scripts/ui/tickets/ticket_candle_chart.gd")
const WALL := Rect2(232, 3, 432, 70)
const WINDOW := 360
const INK := Color("#e6e9dc")
const DIM := Color("#a5b8ae")
const CASE := Color("#34403e")
const GLASS := Color("#101c1d")
const UP := Color("#80dfb0")
const DOWN := Color("#f09988")

var rows: Array[Dictionary] = []
var elapsed := -1
var _live_run: RunState
var _revision := -1
var _grid := GridContainer.new()
var _inspected := {}
var _wall_panels: Array[Dictionary] = []


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#0c1416")
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: background.set_content_margin(side,8)
	add_theme_stylebox_override("panel",background)
	var board := VBoxContainer.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(board)
	var header := Label.new()
	header.text = "Punchline market indexes   ·   Last 6h   ·   Open = 100   ·   EMA 4"
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	board.add_child(header)
	board.add_child(_grid)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_grid.columns = clampi(int((size.x-20) / 193),1,4)


func update_quotes(run: RunState) -> void:
	var now := Market.elapsed_minutes(run)
	var revision := int(run.narrative_flags.get("scratch_market_revision",0))
	if _live_run == run and now == elapsed and _revision == revision: return
	if _live_run != run or now < elapsed: _inspected.clear()
	_live_run = run
	elapsed = now
	_revision = revision
	if rows.is_empty():
		var names := Index.names()
		for id: String in names:
			var index := rows.size()
			rows.append({"id":id, "name":names[id], "samples":PackedVector2Array()})
			var screen := Control.new()
			screen.custom_minimum_size.y = 116
			screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			screen.mouse_filter = Control.MOUSE_FILTER_PASS
			screen.tooltip_text = "Equal-weight title prices" if id.begins_with("set/") else "Demand for this attribute, relative to opening"
			if id == "market": screen.tooltip_text = "Loose tickets, packs, bundles and booster boxes each carry 25%."
			if Index.COMPONENTS.has(id): screen.tooltip_text = "25% of the global index. Contribution is measured from the start of the displayed window."
			_grid.add_child(screen)
			screen.draw.connect(_draw_detail.bind(screen,index))
			screen.gui_input.connect(_inspect.bind(screen,index))
			screen.mouse_exited.connect(_clear_inspection.bind(screen,index))
	for row in rows: row.samples.clear()
	for tick: int in Index.times(run, maxi(0,now-WINDOW), now):
		var levels := Index.levels(run,tick)
		for row in rows: row.samples.append(Vector2(tick,levels[row.id]))
	for index in rows.size():
		var row := rows[index]
		var chart := Chart.new(row.samples, mini(now, WINDOW), 24)
		row.chart = chart
		var screen: Control = _grid.get_child(index)
		screen.accessibility_name = "%s, %.1f points" % [row.name, chart.last.y]
		if row.id == "market" or Index.COMPONENTS.has(row.id):
			var move := chart.last.y - chart.first.y
			row.global_move = move if row.id == "market" else move / Index.COMPONENTS.size()
			var caption := "Global move  %+.2f pts" if row.id == "market" else "%+.2f pts to global"
			row.move_label = caption % snappedf(row.global_move, 0.01)
			screen.accessibility_description = row.move_label
		screen.queue_redraw()
	_update_wall()


func _update_wall() -> void:
	_wall_panels.clear()
	var rotating := rows.filter(func(row): return row.id != "market" and not Index.COMPONENTS.has(row.id))
	var screens := [rows[0]]
	for slot in 3:
		screens.append(rotating[(elapsed / Market.SET_MINUTES * 3 + slot) % rotating.size()])
	screens.append_array(rows.filter(func(row): return Index.COMPONENTS.has(row.id)))
	for slot in screens.size():
		var origin := WALL.position + Vector2(slot%4*109,slot/4*36)
		var tile := Rect2(origin,Vector2(104,33))
		_wall_panels.append(_panel(screens[slot],tile,true))


func draw_wall(surface: Control) -> void:
	for panel in _wall_panels: _draw_panel(surface,panel,true)


func _draw_detail(screen: Control, index: int) -> void:
	var panel := _panel(rows[index],Rect2(Vector2.ZERO,screen.size),false)
	screen.set_meta("price_plot",panel.plot)
	_draw_panel(screen,panel,false)
	if not _inspected.has(index):
		if rows[index].has("move_label"):
			var color := DOWN if rows[index].global_move < 0.0 else UP if rows[index].global_move > 0.0 else DIM
			_text(screen,Vector2(8,screen.size.y-5),rows[index].move_label,11,color,screen.size.x-16)
		return
	var samples: PackedVector2Array = rows[index].samples
	var sample_index := clampi(int(_inspected[index]),0,samples.size()-1)
	var mark := samples[sample_index]
	var chart: Chart = panel.chart
	var dot := Vector2(Chart.time_x(mark.x,panel.plot,int(chart.first.x),int(chart.last.x)), Chart.price_y(mark.y,panel.plot,chart.low,chart.high))
	screen.draw_line(Vector2(dot.x,panel.plot.position.y),Vector2(dot.x,panel.plot.end.y),DIM)
	screen.draw_circle(dot,3,INK)
	var age := elapsed-int(mark.x)
	_text(screen,Vector2(8,screen.size.y-5),"%.1f pts · %dm ago" % [mark.y,age],11,INK,screen.size.x-16)


func _inspect(event: InputEvent, screen: Control, index: int) -> void:
	if not (event is InputEventMouseMotion or (event is InputEventScreenTouch and event.pressed)): return
	var plot: Rect2 = screen.get_meta("price_plot",Rect2())
	if not plot.has_point(event.position):
		_clear_inspection(screen,index)
		return
	var samples: PackedVector2Array = rows[index].samples
	var minute := lerpf(samples[0].x,samples[-1].x,(event.position.x-plot.position.x)/plot.size.x)
	var nearest := 0
	for i in range(1,samples.size()):
		if absf(samples[i].x-minute) > absf(samples[nearest].x-minute): break
		nearest = i
	_inspected[index] = nearest
	screen.queue_redraw()


func _clear_inspection(screen: Control, index: int) -> void:
	if _inspected.erase(index): screen.queue_redraw()


static func _panel(row: Dictionary, rect: Rect2, compact: bool) -> Dictionary:
	var samples: PackedVector2Array = row.samples
	var first := samples[0]
	var last := samples[-1]
	var chart: Chart = Chart.new(samples, int(last.x-first.x), 12) if compact else row.chart
	var plot := Rect2(rect.position+Vector2(4,13),rect.size-Vector2(8,16)) if compact else Rect2(rect.position+Vector2(38,48),rect.size-Vector2(46,67))
	var change := (last.y/first.y-1.0)*100.0
	return {"rect":rect,"plot":plot,"name":row.name,"last":last.y,"change":change,"low":chart.low,"high":chart.high,"chart":chart}


static func _draw_panel(c: Control, panel: Dictionary, compact: bool) -> void:
	var rect: Rect2 = panel.rect
	var plot: Rect2 = panel.plot
	var chart: Chart = panel.chart
	var color := DOWN if panel.change < 0 else UP
	c.draw_rect(rect,CASE)
	c.draw_rect(rect.grow(-1),GLASS)
	if compact:
		_text(c,rect.position+Vector2(3,10),panel.name,7,INK,67)
		_text(c,rect.position+Vector2(68,10),"%.1f" % panel.last,8,color,32,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_text(c,rect.position+Vector2(8,16),panel.name,14,INK,rect.size.x-16)
		_text(c,rect.position+Vector2(8,36),"%.1f pts" % panel.last,14,color,rect.size.x-16)
		_text(c,rect.position+Vector2(8,36),"%+.1f%%" % panel.change,12,color,rect.size.x-16,HORIZONTAL_ALIGNMENT_RIGHT)
		_text(c,Vector2(rect.position.x+2,plot.position.y+7),"%.1f" % panel.high,9,DIM,32,HORIZONTAL_ALIGNMENT_RIGHT)
		if panel.low != panel.high:
			_text(c,Vector2(rect.position.x+2,plot.end.y),"%.1f" % panel.low,9,DIM,32,HORIZONTAL_ALIGNMENT_RIGHT)
		for i in 3:
			var y := plot.position.y+i*plot.size.y*0.5
			c.draw_line(Vector2(plot.position.x,y),Vector2(plot.end.x,y),CASE)
	chart.paint(c,plot,int(chart.first.x),int(chart.last.x),chart.low,chart.high)


static func _text(c: Control, at: Vector2, value: String, pixels: int, color: Color, width: float, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_string(ThemeDB.fallback_font,at,value,align,width,pixels,color)
