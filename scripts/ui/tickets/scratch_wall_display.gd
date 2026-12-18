extends Control

signal print_selected(id: String)

const WOOD := preload("res://assets/art/scratch_tickets/walnut_display.webp")
const Mount := preload("res://scripts/ui/tickets/scratch_print_mount.gd")
const Style := preload("res://scripts/ui/tickets/scratch_collection_style.gd")
const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
var mounts := []
var ids: Array
var copies: Dictionary
var selected_id := ""
var still := false


func setup(shelf: Dictionary, reduced: bool) -> void:
	ids = shelf.frames.duplicate()
	copies = shelf.copies
	still = reduced
	custom_minimum_size.y = 270
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in Paper.FRAME_CAPACITY:
		var occupied := i < ids.size()
		var copy: Dictionary = copies.get(ids[i], {}) if occupied else {}
		var mount := Mount.new()
		add_child(mount)
		_position_mount(mount, i)
		mount.configure(copy, occupied, occupied, true, still)
		mounts.append(mount)
		if occupied:
			var pick := Button.new()
			add_child(pick)
			_position_mount(pick, i)
			pick.anchor_bottom += 0.065
			for state in ["normal", "hover", "pressed"]:
				pick.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			pick.tooltip_text = Paper.Trade.label(copy)
			pick.accessibility_name = pick.tooltip_text
			pick.pressed.connect(print_selected.emit.bind(str(ids[i])))


static func _origin(slot: int) -> Vector2:
	return Vector2(0.20 + 0.30 * (slot % 3), 0.065 if slot < 3 else 0.51)


func _position_mount(mount: Control, slot: float) -> void:
	var index := floori(slot)
	var origin := _origin(index).lerp(_origin(index + 1), slot - index)
	mount.anchor_left = origin.x - 0.135
	mount.anchor_right = origin.x + 0.135
	mount.anchor_top = origin.y
	mount.anchor_bottom = origin.y + 0.33


func select_print(id: String) -> void:
	selected_id = id
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(WOOD, Rect2(Vector2.ZERO, size), false)
	for i in Paper.FRAME_CAPACITY:
		var center := size * (_origin(i) + Vector2(0, 0.36))
		var caption := "Vacant"
		var selected := false
		if i < ids.size():
			var ticket: Dictionary = copies[ids[i]]
			caption = "%s  ·  #%03d" % [ticket.get("display_name","Print"), int(ticket.get("serial",0))]
			if size.x < 550: caption = "#%03d" % int(ticket.get("serial",0))
			selected = selected_id == ids[i]
		var width := minf(176, size.x * 0.26)
		var plate := Rect2(center - Vector2(width,18) * 0.5, Vector2(width,18))
		draw_rect(Rect2(plate.position + Vector2(1,2),plate.size), Color("#102015"))
		draw_rect(plate, Color("#9f8553"))
		draw_rect(plate.grow(-1), Color("#f1d899") if selected else Color("#d2ba82"))
		draw_line(plate.position + Vector2.ONE, Vector2(plate.end.x-1,plate.position.y+1), Color("#eddaac"))
		for end in [-1,1]:
			draw_circle(center + Vector2(end*(width*0.5-5),0),1.6,Color("#796343"))
		var font_size := 12
		while font_size > 10 and Style.DISPLAY_FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > width-18:
			font_size -= 1
		if i < ids.size() and Style.DISPLAY_FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > width-18:
			caption = "#%03d" % int(copies[ids[i]].get("serial",0))
		draw_string(Style.DISPLAY_FONT,plate.position+Vector2(9,13),caption,HORIZONTAL_ALIGNMENT_CENTER,width-18,font_size,Style.INK)


func play_change(before: Array, id: String) -> void:
	if still: return
	if ids.has(id):
		mounts[ids.find(id)].animate(copies[id], false)
		return
	var old_slot := before.find(id)
	if old_slot < 0: return
	var leaving := Mount.new()
	add_child(leaving)
	_position_mount(leaving, old_slot)
	leaving.configure(copies[id], true, true, true, still)
	leaving.filed = false
	leaving.impression.hide()
	leaving.clips.hide()
	leaving.z_index = 3
	leaving.self_modulate.a = 0
	leaving.animate(copies[id], true)
	leaving.motion.finished.connect(leaving.queue_free)
	for i in range(old_slot, ids.size()):
		var mount: Control = mounts[i]
		_position_mount(mount, i + 1)
		var glide := mount.create_tween()
		glide.tween_interval(0.16)
		glide.tween_method(func(slot: float): _position_mount(mount, slot),
			float(i + 1), float(i), 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func draw_furniture(canvas: CanvasItem, area: Rect2, frames: Array, reduced: bool) -> void:
	canvas.draw_texture_rect(WOOD, area, false)
	for i in Paper.FRAME_CAPACITY:
		var extent := area.size * Vector2(0.24, 0.32)
		var center := area.position + area.size * (_origin(i) + Vector2(0,0.16))
		var mat := Rect2(center - extent * 0.5, extent)
		canvas.draw_rect(mat, Color("#254137"))
		canvas.draw_rect(mat, Color("#b69965"), false, 1)
		if i < frames.size(): Art.draw(canvas, frames[i], mat.grow(-1.5), false, reduced)
		canvas.draw_rect(Rect2(center.x-extent.x*0.26,mat.end.y+1,extent.x*0.52,1.5), Color("#cdb27b"))
