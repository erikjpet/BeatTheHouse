extends Control

signal put_back
signal discuss
signal other_buyers
signal toggle_pile

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Market := preload("res://scripts/core/scratch_ticket_market.gd")
const MatStyle := preload("res://scripts/ui/scratch_mat_style.gd")
const INK := VisualStyle.WHITE
const MUTED := VisualStyle.SOFT
var item := {}
var slip := PanelContainer.new()
var letterhead := Label.new()
var title := Label.new()
var price := Label.new()
var attributes := Label.new()
var talk := Button.new()
var visitors := Button.new()
var pile_button := Button.new()
var back := Button.new()
var source := Rect2()
var target := Rect2()
var monitor_rect := Rect2()
var highlighted := Rect2()
var progress := 1.0
var lift: Tween
var click := preload("res://scripts/ui/table_click.gd").new()


func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(VisualStyle.DARK_2,0.97)
	paper.border_color = Color(VisualStyle.CYAN,0.82)
	paper.set_border_width_all(1)
	paper.shadow_size = 5
	paper.shadow_color = Color(0.05,0.03,0.03,0.45)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: paper.set_content_margin(side, 15)
	slip.add_theme_stylebox_override("panel",paper)
	add_child(slip)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",7)
	slip.add_child(column)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation",6)
	scroll.add_child(text)
	letterhead.text = "PUNCHLINE SWAP TABLE"
	_add_label(text,letterhead,12,VisualStyle.CYAN)
	_add_label(text,title,24,INK)
	_add_label(text,price,19,VisualStyle.YELLOW)
	var rule := ColorRect.new()
	rule.color = Color(VisualStyle.CYAN,0.35)
	rule.custom_minimum_size.y = 1
	text.add_child(rule)
	_add_label(text,attributes,16,MUTED)
	talk.text = "Talk to Vince"
	visitors.text = "Check other bids"
	back.text = "Put back"
	for button: Button in [talk,visitors,pile_button,back]:
		MatStyle.button(button,button == talk)
		column.add_child(button)
	talk.pressed.connect(func(): discuss.emit())
	visitors.pressed.connect(func(): other_buyers.emit())
	pile_button.pressed.connect(func(): toggle_pile.emit())
	back.pressed.connect(func(): put_back.emit())
	resized.connect(_layout)
	slip.minimum_size_changed.connect(_layout)


func _add_label(parent: Control, label: Label, pixels: int, color: Color) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)


var reduced_motion := false
var market_run: RunState


func inspect(row: Dictionary, from_global: Rect2, absent: bool, reduce_motion: bool) -> void:
	reduced_motion = reduce_motion
	source = get_global_transform().affine_inverse() * from_global
	update_item(row, absent)
	_layout()
	show()
	if lift: lift.kill()
	progress = 1.0 if reduce_motion or not source.has_area() else 0.0
	if progress == 0.0:
		lift = create_tween()
		lift.tween_method(_set_progress, 0.0, 1.0, 0.23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_set_progress(progress)
	if absent or talk.disabled: back.grab_focus()
	else: talk.grab_focus()


func update_item(row: Dictionary, absent: bool) -> void:
	item = row
	letterhead.text = "SAL'S TRADING TABLE" if row.get("sal_trade", false) else "PUNCHLINE SWAP TABLE"
	title.text = row.name
	var selling := bool(row.get("owned",false))
	var quote := int(row.price)
	price.text = ("%s  $%d" % ["Vendor bid" if selling else "Asking price",quote]) if quote > 0 else "No current bid"
	var lines := PackedStringArray()
	if row.get("box",false):
		if int(row.get("value",0))>0: price.text += "   ·   Market $%d" % row.value
		if row.get("seal_broken",false): lines.append("%s · finish opening on the scratch mat" % Paper.seal_condition(row,true))
		lines.append(row.contents)
		if Paper.Series.SETS.has(row.get("series","")):
			lines.append("Possible tickets · "+Paper.lineup(row.series))
		if not str(row.edition).is_empty(): lines.append("%s edition" % row.edition)
		if not str(row.grade).is_empty(): lines.append("%s collectible tier" % row.grade)
	else:
		lines.append("%s edition  ·  #%03d" % [row.edition,row.serial])
		lines.append("%s  ·  %s" % [row.condition,"Foil" if row.foil else "Standard finish"])
		if row.foil and row.condition == "Untouched": lines.append("Foil premium · 2× winning prizes")
		if row.misprint: lines.append("Double-struck misprint")
		lines.append(row.collection)
		if row.condition == "Untouched" and not row.get("sal_trade", false):
			lines.append("Face $%d  ·  Market $%d" % [row.face,row.value])
		else:
			lines.append("Face $%d" % row.face)
	if market_run != null and not row.get("sal_trade",false) and int(row.get("value",0)) > 0:
		if Paper.PRODUCTS.has(row.get("product","")) or row.get("condition","") == "Untouched":
			lines.append(Market.Factors.description(market_run,row,Market.elapsed_minutes(market_run)))
	attributes.text = "\n".join(lines)
	talk.disabled = absent
	talk.text = "Vince is away" if absent else "Talk to Vince"
	visitors.visible = absent and row.side == "Vince"
	pile_button.visible = selling and not row.get("seal_broken",false) and (row.get("cargo",false) or row.get("condition","") == "Untouched" or row.get("in_pile",false))
	pile_button.text = "Return to wallet" if row.get("in_pile",false) else "Add to trade pile"
	if row.get("sal_trade", false):
		price.text = row.trade_terms
		talk.text = row.trade_action if not str(row.trade_action).is_empty() else "Trade unavailable"
		talk.disabled = str(row.trade_action).is_empty()
		visitors.hide()
		pile_button.hide()
	var controls: Array = [talk,visitors,pile_button,back].filter(func(button): return button.visible and not button.disabled)
	for i in controls.size():
		var button: Button = controls[i]
		button.focus_next = button.get_path_to(controls[(i+1)%controls.size()])
		button.focus_previous = button.get_path_to(controls[posmod(i-1,controls.size())])
		button.focus_neighbor_top = button.focus_previous
		button.focus_neighbor_bottom = button.focus_next
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.focus_neighbor_left
	if absent and talk.has_focus(): back.grab_focus()
	queue_redraw()


func clear() -> void:
	if lift: lift.kill()
	click.reset()
	hide()
	item = {}


func _set_progress(value: float) -> void:
	progress = value
	slip.modulate.a = smoothstep(0.15, 0.9, value)
	queue_redraw()


func reserve_monitor(bounds: Rect2) -> void:
	if monitor_rect.is_equal_approx(bounds): return
	monitor_rect = bounds
	if visible: _layout()


func _layout() -> void:
	if item.is_empty() or size.x <= 24 or size.y <= 24: return
	const GAP := 16.0
	var field := Rect2(Vector2.ZERO, size).grow(-12)
	var art_area := field
	if size.x < 600 and size.y > size.x:
		var below_monitor := maxf(0, field.end.y - monitor_rect.end.y - GAP)
		slip.size = Vector2(minf(400, field.size.x), minf(305, minf(field.size.y * 0.52, below_monitor)))
		slip.position = Vector2(field.get_center().x - slip.size.x * 0.5, field.end.y - slip.size.y)
		art_area.size.y = maxf(0, slip.position.y - GAP - field.position.y)
	else:
		var beside_monitor := maxf(0, field.end.x - monitor_rect.end.x - GAP)
		slip.size = Vector2(minf(345, minf(field.size.x * 0.44, beside_monitor)), minf(348, field.size.y))
		slip.position = Vector2(field.end.x - slip.size.x, field.get_center().y - slip.size.y * 0.5)
		art_area.size.x = maxf(0, slip.position.x - GAP - field.position.x)
	# Fit the largest product once so every item is inspected at the same magnification.
	var carton := ItemArt.package_size(ItemArt.Styles.resolve("booster"))
	var space := art_area
	var reserved := art_area.intersection(monitor_rect.grow(GAP))
	if reserved.has_area():
		var spaces := [
			Rect2(reserved.end.x, art_area.position.y, art_area.end.x - reserved.end.x, art_area.size.y),
			Rect2(art_area.position.x, reserved.end.y, art_area.size.x, art_area.end.y - reserved.end.y),
			Rect2(art_area.position, Vector2(art_area.size.x, reserved.position.y - art_area.position.y)),
		]
		var best_scale := -1.0
		for candidate: Rect2 in spaces:
			var fit := minf(candidate.size.x / carton.x, candidate.size.y / carton.y)
			if fit > best_scale:
				space = candidate
				best_scale = fit
	var zoom := minf(space.size.x / carton.x, space.size.y / carton.y)
	var extent := ItemArt.physical_size(item) * zoom
	target = Rect2(space.get_center() - extent * 0.5, extent)
	queue_redraw()


func _draw() -> void:
	if item.is_empty(): return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.045,0.035,0.065,0.72*progress))
	var frame := Rect2(source.position.lerp(target.position,progress), source.size.lerp(target.size,progress))
	highlighted = ItemArt.draw(self,item,frame,false,reduced_motion)
	VisualStyle.draw_object_focus(self,highlighted.grow(5))


func _get_tooltip(at_position: Vector2) -> String:
	return "Put back" if highlighted.grow(5).has_point(at_position) else ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		click.completed(event)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if highlighted.grow(5).has_point(event.position) else CURSOR_ARROW
		return
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	accept_event()
	var on_mat := not slip.get_rect().has_point(event.position)
	if click.completed(event,"back" if on_mat else ""): put_back.emit()
