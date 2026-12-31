class_name RunReportTimelineCanvas
extends Control

signal seek_requested(progress: float)

const Model := preload("res://scripts/ui/reports/run_report_view_model.gd")
const MINT := Color("#72f0d1")
const AMBER := Color("#ffcc78")
const ROSE := Color("#ef85ad")
const TEXT := Color("#eae7d2")
const FAINT := Color("#9ab6b9")
const BAND_COLORS := [Color("#285f69"),Color("#664264"),Color("#6e5537"),Color("#285d50"),Color("#4e4e79"),Color("#714249")]
var timeline: Dictionary = {}
var transit: Array[Dictionary] = []
var heat_samples: Array = []
var environment_bands: Array = []
var trace := PackedVector2Array()
var changes := PackedFloat64Array()
var replay_progress := 1.0
var _history := Node2D.new()
var _highlight := Node2D.new()
var _cursor := Node2D.new()
var reveal := 1.0:
	set(value):
		if value != reveal:
			reveal = value
			_highlight.queue_redraw()
var peak_progress := 0.0
var peak_value := 0
var peak_sample_index := -1
var dragging := false
var touch_id := -1
var readout: Dictionary = {}


# Only the bright line and peak change as the report opens. Keep both
# layers behind the cursor when the player replays or seeks.
func _init() -> void:
	_history.show_behind_parent = true
	_history.draw.connect(_draw_history)
	add_child(_history)
	_highlight.draw.connect(_draw_highlight)
	_history.add_child(_highlight)
	_cursor.draw.connect(_draw_cursor)
	_history.add_child(_cursor)


func set_timeline(data: Dictionary) -> void:
	timeline = data
	heat_samples = data.get("heat_samples",[])
	environment_bands = data.get("environment_bands",[])
	transit.clear()
	for segment: Dictionary in data.get("replay_segments",[]):
		if segment.get("kind")=="travel": transit.append(segment)
	changes = PackedFloat64Array([0])
	var previous := -1
	peak_value = 0
	peak_progress = 0
	peak_sample_index = -1
	for index in heat_samples.size():
		var sample: Dictionary = heat_samples[index]
		var value := int(sample.get("heat_value",0))
		var p := clampf(float(sample.get("progress",0)),0,1)
		if value!=previous and p>changes[-1]: changes.append(p)
		if peak_sample_index < 0 or value > peak_value:
			peak_sample_index = index
			peak_value = value
			peak_progress = p
		previous = value
	if changes[-1]<1: changes.append(1)
	_rebuild()
	set_replay_progress(1.0)


func set_replay_progress(progress: float, show_peak := false) -> void:
	replay_progress = clampf(progress,0,1)
	readout = Model.cursor_for_progress(timeline,replay_progress)
	if show_peak and peak_sample_index >= 0:
		readout.sample_index = peak_sample_index
		readout.heat = peak_value
	_cursor.queue_redraw()


func _graph_rect() -> Rect2:
	return Rect2(37,9,maxf(1,size.x-51),maxf(1,size.y-50))


func _notification(what: int) -> void:
	if what==NOTIFICATION_RESIZED: _rebuild()
	if what==NOTIFICATION_THEME_CHANGED:
		_history.queue_redraw()
		_highlight.queue_redraw()


func _rebuild() -> void:
	var g := _graph_rect()
	trace.clear()
	var last := g.end.y
	var started := false
	for sample: Dictionary in heat_samples:
		var x := g.position.x+clampf(float(sample.get("progress",0)),0,1)*g.size.x
		var y := g.end.y-clampf(float(sample.get("heat_value",0))/100,0,1)*g.size.y
		if started: trace.append(Vector2(x,last))
		trace.append(Vector2(x,y))
		last = y
		started = true
	if started: trace.append(Vector2(g.end.x,last))
	_history.queue_redraw()
	_highlight.queue_redraw()
	_cursor.queue_redraw()
	queue_redraw()


func _fraction(x: float) -> float:
	var g := _graph_rect()
	return clampf((x-g.position.x)/g.size.x,0,1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_id==-1:
			touch_id = event.index
			grab_focus()
		elif event.index!=touch_id:
			return
		if not event.canceled: seek_requested.emit(_fraction(event.position.x))
		if not event.pressed: touch_id = -1
	elif event is InputEventScreenDrag and event.index==touch_id:
		seek_requested.emit(_fraction(event.position.x))
	elif event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed: grab_focus()
		dragging = event.pressed and not event.canceled
		if not event.canceled: seek_requested.emit(_fraction(event.position.x))
	elif event is InputEventMouseMotion and dragging:
		seek_requested.emit(_fraction(event.position.x))
	elif event.is_action_pressed("ui_home"):
		seek_requested.emit(0)
	elif event.is_action_pressed("ui_end"):
		seek_requested.emit(1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var forward := event.is_action_pressed("ui_right")
		var idx := changes.bsearch(replay_progress+(0.000001 if forward else -0.000001))
		if not forward: idx-=1
		if not changes.is_empty(): seek_requested.emit(changes[clampi(idx,0,changes.size()-1)])
	else:
		return
	accept_event()


func _get_tooltip(at: Vector2) -> String:
	if timeline.is_empty(): return ""
	var cursor := Model.cursor_for_progress(timeline,_fraction(at.x))
	var reading := "Heat %d" % cursor.heat if cursor.heat >= 0 else "Heat unrecorded"
	return "%s   ·   %s\n%s" % [Model.format_game_clock(cursor.game_clock_minutes),reading,cursor.label]


func _history_label(s: String, pos: Vector2, w: float, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, points := 12) -> void:
	_history.draw_string(ThemeDB.fallback_font,pos,s,align,w,points,color)


func _draw_history() -> void:
	var g := _graph_rect()
	_history.draw_rect(Rect2(Vector2.ZERO,size),Color("#101b28"))
	for level: int in [0,25,50,75,100]:
		var y := g.end.y-g.size.y*level/100.0
		var tone := ROSE if level==100 else Color("#40515c")
		_history.draw_dashed_line(Vector2(g.position.x,y),Vector2(g.end.x,y),tone,1,5)
		if level%50==0: _history_label(str(level),Vector2(1,y+4),29,ROSE if level==100 else FAINT,HORIZONTAL_ALIGNMENT_RIGHT,11)
	var bands_y := g.end.y+5
	for leg in transit:
		var x := g.position.x+float(leg.get("start_progress",0))*g.size.x
		var span := g.size.x*(float(leg.get("end_progress",1))-float(leg.get("start_progress",0)))
		_history.draw_rect(Rect2(x,bands_y,maxf(1,span-1),16),Color("#32434d"))
		var destination := str(leg.get("to_label", ""))
		if span > 58 and not destination.is_empty():
			_history_label("To " + destination, Vector2(x + 4, bands_y + 12), span - 7, AMBER, HORIZONTAL_ALIGNMENT_LEFT, 11)
	for band: Dictionary in environment_bands:
		var start := clampf(float(band.get("start_progress",0)),0,1)
		var end := clampf(float(band.get("end_progress",1)),start,1)
		var rect := Rect2(g.position.x+g.size.x*start,bands_y,maxf(1,g.size.x*(end-start)-1),16)
		_history.draw_rect(rect,BAND_COLORS[posmod(int(band.get("color_index",0)),BAND_COLORS.size())])
		if start>0: _history.draw_dashed_line(Vector2(rect.position.x,g.position.y+2),Vector2(rect.position.x,g.end.y),Color("#738591",0.6),1,4)
		if rect.size.x>32:
			_history_label(str(band.get("label","Venue")),rect.position+Vector2(4,12),rect.size.x-7,TEXT,HORIZONTAL_ALIGNMENT_LEFT,11)
	for i in range(0,trace.size()-1):
		var a := trace[i]
		var b := trace[i+1]
		if is_equal_approx(a.y,b.y) and b.x>a.x:
			_history.draw_rect(Rect2(a,Vector2(b.x-a.x,maxf(0,g.end.y-a.y))),Color("#d19e62",0.12))
	if trace.size()>=2:
		_history.draw_polyline(trace,Color("#747e87"),2,true)


func _draw_highlight() -> void:
	var g := _graph_rect()
	if trace.size()>=2:
		var limit := g.position.x+g.size.x*reveal
		var bright := PackedVector2Array()
		for point in trace:
			if point.x>limit:
				if not bright.is_empty(): bright.append(Vector2(limit,bright[-1].y))
				break
			bright.append(point)
		if bright.size()>=2: _highlight.draw_polyline(bright,AMBER,2.5,true)
	if peak_value>0 and peak_progress<=reveal:
		var high := Vector2(g.position.x+peak_progress*g.size.x,g.end.y-g.size.y*peak_value/100.0)
		_highlight.draw_circle(high,5,Color("#151d2a"))
		_highlight.draw_arc(high,4,0,TAU,18,ROSE,2,true)
		var tag_pos := Vector2(clampf(high.x-34,g.position.x+2,g.end.x-64),high.y-20 if high.y>g.position.y+19 else high.y+5)
		_highlight.draw_rect(Rect2(tag_pos,Vector2(62,15)),Color("#302332",0.96))
		_highlight.draw_string(ThemeDB.fallback_font,tag_pos+Vector2(2,12),"PEAK  %d" % peak_value,HORIZONTAL_ALIGNMENT_CENTER,58,10,ROSE)


func _draw_cursor() -> void:
	var g := _graph_rect()
	var bands_y := g.end.y+5
	var cursor_x := g.position.x+g.size.x*replay_progress
	var cursor_y := g.end.y-g.size.y*clampf(float(readout.get("heat",0))/100,0,1)
	_cursor.draw_line(Vector2(cursor_x,g.position.y),Vector2(cursor_x,bands_y+16),MINT,1.6)
	if int(readout.get("heat",-1)) >= 0:
		_cursor.draw_circle(Vector2(cursor_x,cursor_y),4,MINT)


# Clock labels and the focus border stay above the moving cursor.
func _draw() -> void:
	var g := _graph_rect()
	var start_clock := int(timeline.get("start_game_clock_minutes",RunState.GAME_CLOCK_START_MINUTE))
	var end_clock := maxi(start_clock,int(timeline.get("end_game_clock_minutes",start_clock)))
	var ticks := 4 if g.size.x>=470 else 2
	if start_clock==end_clock: ticks=1
	for i in ticks:
		var p := float(i)/maxi(1,ticks-1)
		var clock := Model.format_game_clock(roundi(lerpf(start_clock,end_clock,p)))
		var pos_x := clampf(g.position.x+p*g.size.x-70,g.position.x,g.end.x-140)
		var align := HORIZONTAL_ALIGNMENT_CENTER
		if i==0: align=HORIZONTAL_ALIGNMENT_LEFT
		elif i==ticks-1: align=HORIZONTAL_ALIGNMENT_RIGHT
		draw_string(ThemeDB.fallback_font,Vector2(pos_x,size.y-3),clock,align,140,11,FAINT)
	if has_focus(): draw_rect(Rect2(Vector2.ZERO,size).grow(-1),MINT,false,1.5)
