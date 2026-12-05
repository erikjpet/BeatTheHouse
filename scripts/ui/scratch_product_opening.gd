extends Control

signal opened
signal selected(key: String)

const Wrapper := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Felt := preload("res://assets/art/scratch_tickets/lottery_mat.webp")
const GOLD := Color("#e9c78a")

class Reward extends Button:
	var print_data: Dictionary
	var gear_texture: Texture2D
	var label_alpha := 0.0

	func setup(data: Dictionary) -> void:
		print_data = data
		flat = true
		var empty := StyleBoxEmpty.new()
		for style in ["normal","focus","hover","pressed","disabled","hover_pressed"]:
			add_theme_stylebox_override(style,empty)
		accessibility_name = "%s, %s" % [data.title,data.detail]
		tooltip_text = accessibility_name
		gear_texture = data.get("icon")
		if gear_texture: texture_filter = TEXTURE_FILTER_NEAREST
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func expose(amount: float, settled: bool) -> void:
		if label_alpha != amount:
			label_alpha = amount
			queue_redraw()
		var actionable := settled and not str(print_data.key).is_empty()
		disabled = not actionable
		focus_mode = FOCUS_ALL if actionable else FOCUS_NONE
		mouse_filter = MOUSE_FILTER_STOP if actionable else MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if actionable else CURSOR_ARROW

	func _draw() -> void:
		var art_area := Rect2(8,3,maxf(1,size.x-16),maxf(1,size.y-93))
		if print_data.has("icon"):
			var mount := ItemArt.Regions.art_frame(art_area,Vector2.ONE)
			draw_rect(mount,Color("#292c2c"))
			draw_rect(mount.grow(-3),VisualStyle.rarity_outline_color(print_data.tier),false,2)
			if gear_texture:
				draw_texture_rect(gear_texture,ItemArt.Regions.art_frame(mount.grow(-9),gear_texture.get_size()),false)
		else: ItemArt.draw(self,print_data,art_area,false)
		if label_alpha>0.0:
			var font := get_theme_default_font()
			var width := maxf(1.0,size.x-8.0)
			var title_ink := Color("#fff2d7")
			var detail_ink := GOLD if print_data.get("foil",false) else Color("#cbddd0")
			title_ink.a = label_alpha
			detail_ink.a = label_alpha
			draw_multiline_string(font,Vector2(4,size.y-58),print_data.title,HORIZONTAL_ALIGNMENT_CENTER,width,16,2,title_ink)
			draw_multiline_string(font,Vector2(4,size.y-19),print_data.detail,HORIZONTAL_ALIGNMENT_CENTER,width,14,2,detail_ink)
		if not disabled and (is_hovered() or has_focus()):
			draw_rect(Rect2(Vector2.ONE*2,size-Vector2.ONE*4),GOLD,false,2,true)


var product := ""
var series := ""
var rewards: Array[Reward] = []
var progress := 0.0
var complete := false
var motion: Tween


func _ready() -> void:
	resized.connect(_layout)


func present(bag: Dictionary, result: Dictionary, home: bool, reduce_motion: bool) -> void:
	clear()
	product = bag.product
	series = bag.get("series","")
	for ticket: Dictionary in result.get("tickets",[]):
		var foil := bool(ticket.get("foil",false))
		var detail := "%s #%03d" % [ticket.edition,ticket.serial]
		_add_reward({"key":str(ticket.copy_id),"type_id":ticket.type_id,"title":ticket.display_name,"condition":"Untouched",
			"foil":foil,"detail":detail+(" · Foil" if foil else "")})
	for pack: Dictionary in result.get("packs",[]):
		var guaranteed := bool(pack.get("guaranteed_foil",false))
		_add_reward({"key":str(pack.instance_id) if home else str(pack.vendor_key),"box":true,"product":"pack","series":pack.get("series",""),
			"title":str(pack.display_name),"detail":"Sealed · Guaranteed foil" if guaranteed else "Sealed · 2 tickets","foil":guaranteed})
	var gear: Dictionary = result.get("run_item",{})
	if not gear.is_empty():
		var meta: Dictionary = gear.meta_collection
		var path := "res://assets/art/items/%s.png" % gear.icon_key
		var texture := load(path) as Texture2D if ResourceLoader.exists(path) else null
		_add_reward({"key":"","title":result.definition.display_name,"tier":meta.tier,"icon":texture,
			"detail":"%s · %s" % [str(meta.tier).capitalize(),str(meta.condition_band).capitalize()]})
	_layout()
	if reduce_motion:
		finish()
	else:
		_advance(0.0)
		motion = create_tween()
		motion.tween_method(_advance,0.0,1.0,1.65+0.10*rewards.size())
		motion.tween_callback(finish)


func _add_reward(data: Dictionary) -> void:
	var tile := Reward.new()
	tile.setup(data)
	add_child(tile)
	rewards.append(tile)
	if not str(data.key).is_empty(): tile.pressed.connect(selected.emit.bind(str(data.key)))


func clear() -> void:
	if motion: motion.kill()
	motion = null
	for tile in rewards:
		remove_child(tile)
		tile.queue_free()
	rewards.clear()
	product = ""
	progress = 0.0
	complete = false
	custom_minimum_size.y = 0.0


func finish() -> void:
	if complete or product.is_empty(): return
	if motion: motion.kill()
	motion = null
	complete = true
	_advance(1.0)
	opened.emit()


func _columns() -> int:
	return clampi(floori((size.x-24.0)/158.0),1,maxi(1,rewards.size()))


func _layout() -> void:
	if rewards.is_empty(): return
	var rows := ceili(float(rewards.size())/_columns())
	custom_minimum_size.y = 18+rows*181.0
	_advance(progress)


func _advance(value: float) -> void:
	progress = value
	var columns := _columns()
	var rows := ceili(float(rewards.size())/columns)
	var slot := Vector2(minf(245,(size.x-24.0)/columns),minf(275,(size.y-18.0)/maxi(1,rows)))
	var group_top := (size.y-slot.y*rows)*0.5
	var source := _opening_center()-Vector2(0,_wrapper_extent().y*(0.30 if product=="pack" else 0.16))
	for i in rewards.size():
		var tile := rewards[i]
		var row := floori(float(i)/columns)
		var row_count := mini(columns,rewards.size()-row*columns)
		var target := Vector2(size.x*0.5+((i%columns)+0.5-row_count*0.5)*slot.x,group_top+(row+0.5)*slot.y)
		var start := 0.36+0.24*i/maxi(1,rewards.size()-1)
		var travel := smoothstep(start,start+0.38,progress)
		var center := source.lerp(target,travel)-Vector2(0,sin(travel*PI)*size.y*0.14)
		tile.size = slot-Vector2(6,4)
		tile.pivot_offset = tile.size*0.5
		tile.position = center-tile.pivot_offset
		tile.scale = Vector2.ONE*lerpf(0.34,1,travel)
		tile.rotation = (1.0-travel)*deg_to_rad(-9.0+i*4)
		tile.modulate.a = smoothstep(0.0,0.30,travel)
		tile.expose(smoothstep(0.64,1.0,travel),complete)
	queue_redraw()


func _opening_center() -> Vector2:
	# A short viewport can scroll the results. Open the wrapper in the visible part.
	var viewport_height := (get_parent() as Control).size.y
	return Vector2(size.x*0.5,minf(size.y,viewport_height)*0.5)


func _wrapper_extent() -> Vector2:
	var viewport_height := (get_parent() as Control).size.y
	return Vector2(minf(size.x*0.63,430),minf(viewport_height*0.70,336))


func _draw() -> void:
	draw_texture_rect(Felt,Rect2(Vector2.ZERO,size),false)
	if product.is_empty() or progress>=0.84: return
	var extent := _wrapper_extent()
	Wrapper.draw(self,product,Rect2(_opening_center()-extent*0.5,extent),progress,series)
