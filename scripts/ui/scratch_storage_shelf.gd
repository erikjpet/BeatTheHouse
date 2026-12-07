extends Control

signal box_chosen
signal product_chosen(id: String)

const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Style := preload("res://scripts/ui/scratch_collection_style.gd")
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const WOOD := preload("res://assets/art/scratch_tickets/walnut_display.webp")
const BOX := preload("res://assets/art/scratch_tickets/ticket_file_box.webp")
const ENVELOPE := preload("res://assets/art/items/cashout_envelope.png")
const PRODUCTS_PER_PAGE := 3
var items: Array
var ticket_count := 0
var selected := -1
var still := false


static func at_home(bags: Array, shelf: Dictionary) -> Array:
	return bags.filter(func(bag): return not shelf.container_leases.has(str(bag.instance_id)))


func setup(stock: Array, count: int, reduced: bool) -> void:
	items = stock
	ticket_count = count
	still = reduced
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in range(items.size() + 1):
		var pick := Button.new()
		add_child(pick)
		pick.anchor_left = float(i) / (PRODUCTS_PER_PAGE + 1)
		pick.anchor_right = float(i+1) / (PRODUCTS_PER_PAGE + 1)
		pick.anchor_bottom = 1
		for state in ["normal","hover","pressed"]:
			pick.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		if i == 0:
			pick.tooltip_text = "Browse the ticket box · %d prints" % count
			pick.pressed.connect(box_chosen.emit)
		else:
			var bag: Dictionary = items[i-1]
			pick.tooltip_text = "%s  #%s" % [bag.get("display_name","Collection bag"),bag.instance_id]
			pick.pressed.connect(product_chosen.emit.bind(str(bag.instance_id)))
		pick.accessibility_name = pick.tooltip_text
	queue_redraw()


func _draw() -> void:
	draw_surface(self,Rect2(Vector2.ZERO,size),items,still,true,selected,ticket_count)


static func draw_surface(canvas: CanvasItem, area: Rect2, stock: Array, reduced: bool, labels := false, active := -1, count := 0) -> void:
	var caption_space := 25.0 if labels else 0.0
	var bottom := area.end.y - caption_space
	var lip := clampf((area.size.y-caption_space)*0.11,2,11)
	var top := bottom - lip
	var x := area.position.x
	var right := area.end.x
	var depth := lip * 0.75
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x+depth,top-depth),Vector2(right-depth,top-depth),
		Vector2(right,top),Vector2(x,top)]),Color("#8e6945"))
	var fascia := Rect2(x,top,area.size.x,lip)
	canvas.draw_texture_rect_region(WOOD,fascia,Rect2(WOOD.get_size()*Vector2(0.13,0.018),WOOD.get_size()*Vector2(0.72,0.023)))
	canvas.draw_line(Vector2(x,top),Vector2(right,top),Color("#c4a26d"),1)
	canvas.draw_line(Vector2(x,bottom),Vector2(right,bottom),Color("#36271a"),1)
	var columns := PRODUCTS_PER_PAGE + 1
	var width := area.size.x / columns
	for i in range(mini(stock.size(),PRODUCTS_PER_PAGE) + 1):
		var base := top - depth * 0.32
		var bounds := Rect2(x+width*(i+0.10),area.position.y+2,width*0.8,base-area.position.y-2)
		var center := Vector2(bounds.get_center().x,base)
		var label := "Ticket box · %d" % count
		var texture: Texture2D = BOX if i == 0 else ENVELOPE
		var dimensions := texture.get_size()
		var bag: Dictionary = {} if i == 0 else stock[i-1]
		var product := str(bag.get("product",""))
		if i > 0:
			label = str(Paper.PRODUCTS.get(product,{}).get("name",bag.get("display_name","Collection bag")))
			if Paper.PRODUCTS.has(product):
				dimensions = Art.package_size(Art.Styles.resolve(product,bag.get("series","")))
		var fitted := Art.Regions.art_frame(bounds,dimensions)
		fitted.position.y = base - fitted.size.y
		if Paper.PRODUCTS.has(product):
			Art.draw(canvas,bag.merged({"box":true},true),fitted,false,reduced)
		else:
			canvas.draw_texture_rect(texture,fitted,false)
		if labels:
			var text_width := width - 10
			var font := Style.DISPLAY_FONT
			canvas.draw_string(font,Vector2(center.x-text_width*0.5,bottom+17),label,HORIZONTAL_ALIGNMENT_CENTER,text_width,13,Style.BRASS if active == i else Style.CREAM)
			if active == i:
				canvas.draw_line(Vector2(center.x-20,bottom+21),Vector2(center.x+20,bottom+21),Style.BRASS,2)
