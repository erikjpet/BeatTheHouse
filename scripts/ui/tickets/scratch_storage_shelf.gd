extends Control

signal box_chosen
signal product_chosen(id: String)

const Pile := preload("res://scripts/ui/tickets/scratch_shelf_pile.gd")
const ENVELOPE := Pile.ENVELOPE
const Style := preload("res://scripts/ui/tickets/scratch_collection_style.gd")
const GALLERY_UNIT := 1.18
var pile: Pile
var selected := -1
var hover := -1


static func at_home(bags: Array, shelf: Dictionary) -> Array:
	return bags.filter(func(bag): return not shelf.container_leases.has(str(bag.instance_id)) and not shelf.hand_wrappers.has(str(bag.instance_id)))


func setup(stock: Array, count: int) -> void:
	pile = Pile.new(stock)
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(ceilf(pile.width*GALLERY_UNIT),ceilf(Pile.HEIGHT*GALLERY_UNIT)+22)
	for i in pile.frames.size():
		var pick := TextureButton.new()
		add_child(pick)
		pick.ignore_texture_size = true
		pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		if i == 0:
			pick.tooltip_text = "Browse the ticket box · %d prints" % count
			pick.pressed.connect(box_chosen.emit)
		else:
			var bag: Dictionary = stock[i-1]
			pick.tooltip_text = Pile.label(bag)
			pick.pressed.connect(product_chosen.emit.bind(str(bag.instance_id)))
		pick.accessibility_name = pick.tooltip_text
		pick.mouse_entered.connect(_highlight.bind(i))
		pick.mouse_exited.connect(_highlight.bind(-1))
		pick.focus_entered.connect(_highlight.bind(i))
		pick.focus_exited.connect(_highlight.bind(-1))
	resized.connect(_place_buttons)
	_place_buttons()


func _highlight(slot: int) -> void:
	hover = slot
	queue_redraw()


func _place_buttons() -> void:
	var field := stock_area(Rect2(Vector2.ZERO,size))
	for i in pile.frames.size():
		var frame := pile.frame(i,field,GALLERY_UNIT)
		var pick := get_child(i) as TextureButton
		pick.position = frame.position
		pick.size = frame.size
	queue_redraw()


func select(slot: int) -> void:
	selected = slot
	if slot >= 0: (get_parent() as ScrollContainer).ensure_control_visible.call_deferred(get_child(slot))
	queue_redraw()


func _draw() -> void:
	if pile: draw_surface(self,Rect2(Vector2.ZERO,size),pile,GALLERY_UNIT,selected,hover,true)


static func stock_area(area: Rect2) -> Rect2:
	var lip := clampf(area.size.y*0.12,2,18)
	return Rect2(area.position,area.size-Vector2(0,lip*1.2))


static func room_zoom(area: Rect2, pile_data: Pile) -> float:
	var field := stock_area(area)
	return minf(field.size.x/pile_data.width,field.size.y/Pile.HEIGHT)


static func draw_surface(canvas, area: Rect2, pile_data: Pile, zoom: float, active := -1, hovered := -1, labels := false) -> void:
	var field := stock_area(area)
	var lip := area.end.y-field.end.y
	var x := area.position.x
	var right := area.end.x
	var top := field.end.y
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x+lip*0.6,top-lip*0.4),Vector2(right-lip*0.6,top-lip*0.4),
		Vector2(right,top+lip*0.25),Vector2(x,top+lip*0.25)]),Color("#8e6945"))
	var fascia := Rect2(x,top+lip*0.25,area.size.x,lip*0.75)
	var wood := Style.shelf_wood()
	canvas.draw_texture_rect_region(wood,fascia,Rect2(wood.get_size()*Vector2(0.13,0.018),wood.get_size()*Vector2(0.72,0.023)))
	canvas.draw_line(fascia.position,Vector2(right,fascia.position.y),Color("#c4a26d"),1)
	canvas.draw_line(Vector2(x,area.end.y),area.end,Color("#36271a"),1)
	pile_data.draw(canvas,field,zoom,active,hovered)
	if labels: pile_data.draw_labels(canvas,fascia,zoom)
