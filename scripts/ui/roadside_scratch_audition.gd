extends Control

signal rubbed(speed: float, coverage: float)
signal lifted
signal cleared
signal finished

const Mask := preload("res://scripts/games/scratch_ticket_mask.gd")
const Regions := preload("res://scripts/games/scratch_ticket_region_model.gd")
const Background := preload("res://scripts/games/scratch_ticket_background_renderer.gd")
const Symbols := preload("res://scripts/games/scratch_ticket_icon_renderer.gd")
const Foil := preload("res://scripts/games/scratch_ticket_foil_renderer.gd")
const NO_POINTER := -3
const MOUSE := -2
const KEY := -1

var coating := Foil.new()
var ticket := {}
var pointer := NO_POINTER
var previous := Vector2.ZERO
var previous_usec := 0
var crumbs: Array = []
var still := false
var key_region := -1
var key_distance := 0.0

func _ready() -> void:
	focus_mode = FOCUS_ALL
	accessibility_name = "Scratch ticket"
	focus_exited.connect(release)
	visibility_changed.connect(release)
	resized.connect(queue_redraw)

func present(copy: Dictionary, reduced: bool, resume := false) -> void:
	release()
	coating.clear()
	ticket = copy.duplicate(true)
	still = reduced
	if not resume: Mask.initialize(ticket, ticket)
	show()
	grab_focus()
	queue_redraw()

func frame() -> Rect2:
	var bounds := Rect2(size*Vector2(0.11,0.15),size*Vector2(0.78,0.70))
	return Regions.art_frame(bounds,Regions.art_size(ticket.get("type_id","two_fer")))

func release() -> void:
	pointer = NO_POINTER
	crumbs.clear()
	key_region = -1
	lifted.emit()
	queue_redraw()

func _begin(id: int, point: Vector2) -> void:
	if pointer!=NO_POINTER or not frame().has_point(point): return
	grab_focus()
	pointer = id
	previous = point
	previous_usec = Time.get_ticks_usec()

func _rub(point: Vector2, seconds: float) -> void:
	var distance := point.distance_to(previous)
	if distance < 0.75: return
	var art := frame()
	var scale_to_board := 520.0/art.size.x
	var board := Rect2(Vector2.ZERO,art.size*scale_to_board)
	var from := (previous-art.position)*scale_to_board
	var to := (point-art.position)*scale_to_board
	previous = point
	var result := Mask.scratch(ticket,from,to,board)
	var units := int(result.get("erased_units",0))
	crumbs.clear()
	if units==0:
		lifted.emit()
	else:
		var area := board.size.x*board.size.y/(Mask.MASK_COLUMNS*Mask.MASK_ROWS)
		var swept := maxf(1.0,from.distance_to(to)*float(ticket.scratch.brush_radius)*1.6)
		var fresh := clampf(units*area/(255.0*swept),0,1)
		rubbed.emit(clampf(from.distance_to(to)/maxf(seconds,0.004)/620.0,0,1),fresh)
		if not still:
			var normal := (to-from).normalized().orthogonal()
			for i in 3:
				var p := point+normal*(5+i*2)-(to-from).normalized()*(5+i*4)
				crumbs.append({"x":p.x,"y":p.y,"r":1.4-i*0.25})
	if not result.get("swept_sections",[]).is_empty(): cleared.emit()
	if result.get("ticket_complete",false):
		release()
		finished.emit()
	queue_redraw()

func _move(id: int, point: Vector2) -> void:
	if id!=pointer: return
	var now := Time.get_ticks_usec()
	if previous.distance_to(point)<0.75: return
	_rub(point,clampf((now-previous_usec)*0.000001,0.004,0.16))
	previous_usec = now

func _gui_input(event: InputEvent) -> void:
	if ticket.is_empty() or ticket.result_ready or event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed and not event.canceled: _begin(MOUSE,event.position)
		elif pointer==MOUSE: release()
	elif event is InputEventMouseMotion: _move(MOUSE,event.position)
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled: _begin(event.index,event.position)
		elif pointer==event.index: release()
	elif event is InputEventScreenDrag: _move(event.index,event.position)
	elif event.is_action("ui_accept"):
		if event.is_pressed() and pointer==NO_POINTER:
			pointer = KEY
			key_region = -1
		elif not event.is_pressed() and pointer==KEY: release()
	else: return
	accept_event()

func _process(delta: float) -> void:
	if pointer!=KEY: return
	# Trace real passes through each remaining panel for the keyboard player.
	var regions: Array = ticket.scratch_regions
	var index := regions.find_custom(func(region): return not region.revealed)
	if index<0: return
	var field := Regions.rect_for(regions[index],frame())
	var pitch := 12.0*frame().size.x/520.0
	if index!=key_region:
		key_distance = 0
		key_region = index
		previous = field.position
	key_distance += minf(delta,0.05)*frame().size.x*0.70
	var row := floori(key_distance/field.size.x)
	var x := fmod(key_distance,field.size.x)
	var y := fmod(row*pitch,maxf(1.0,field.size.y))
	_rub(field.position+Vector2(x if row%2==0 else field.size.x-x,y),delta)

func _draw() -> void:
	if ticket.is_empty(): return
	var art := frame()
	draw_rect(Rect2(art.position+Vector2(2,5),art.size),Color(0,0,0,0.28))
	Background.draw(self,ticket,art)
	Symbols.draw(self,ticket,art)
	coating.draw(self,ticket,art,{"scratch_drag_active":pointer!=NO_POINTER,
		"scratch_crumbs":crumbs,"scratch_last_pointer":previous,
		"scratch_brush_radius":ticket.scratch.brush_radius*art.size.x/520.0})

func surface_label_centered(value: String, rect: Rect2, pixels: int, ink: Color) -> void:
	var font := get_theme_default_font()
	var baseline := rect.get_center().y+(font.get_ascent(pixels)-font.get_descent(pixels))*0.5
	draw_string(font,Vector2(rect.position.x,baseline),value,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,pixels,ink)
