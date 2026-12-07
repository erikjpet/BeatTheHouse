extends Control

const WOOD := preload("res://assets/art/scratch_tickets/walnut_display.webp")
const Mount := preload("res://scripts/ui/scratch_print_mount.gd")
const Style := preload("res://scripts/ui/scratch_collection_style.gd")
const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
var mounts := []
var ids: Array
var copies: Dictionary
var still := false


func setup(shelf: Dictionary, reduced: bool) -> void:
	ids = shelf.frames.duplicate()
	copies = shelf.copies
	still = reduced
	custom_minimum_size.y = 222
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in 3:
		var occupied := i < ids.size()
		var copy: Dictionary = copies.get(ids[i], {}) if occupied else {}
		var mount := Mount.new()
		add_child(mount)
		_position_mount(mount, i)
		mount.configure(copy, occupied, occupied, true, still)
		mounts.append(mount)


func _position_mount(mount: Control, slot: float) -> void:
	var middle := 0.24 + 0.26 * slot
	mount.anchor_left = middle - 0.12
	mount.anchor_right = middle + 0.12
	mount.anchor_top = 0.115
	mount.anchor_bottom = 0.81


func _draw() -> void:
	draw_texture_rect(WOOD, Rect2(Vector2.ZERO, size), false)
	for i in 3:
		var center := Vector2(size.x * (0.24 + 0.26 * i), size.y * 0.846)
		var text := "Vacant"
		if i < ids.size():
			var ticket: Dictionary = copies[ids[i]]
			text = "%s  ·  #%03d" % [ticket.get("display_name", "Print"), int(ticket.get("serial", 0))]
			if size.x < 520: text = "#%03d" % int(ticket.get("serial", 0))
		var width := minf(175, size.x * 0.24)
		var plate := Rect2(center - Vector2(width, 20) * 0.5, Vector2(width,20))
		draw_rect(Rect2(plate.position + Vector2(1, 2), plate.size), Color("#102015"))
		draw_rect(plate, Color("#9f8553"))
		draw_rect(plate.grow(-1), Color("#d2ba82"))
		draw_line(plate.position + Vector2.ONE, Vector2(plate.end.x - 1, plate.position.y + 1), Color("#eddaac"))
		for end in [-1, 1]:
			draw_circle(center + Vector2(end * (width * 0.5 - 5), 0), 1.6, Color("#796343"))
		draw_string(Style.DISPLAY_FONT, plate.position + Vector2(9,14), text, HORIZONTAL_ALIGNMENT_CENTER, width - 18, 12, Style.INK)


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
	for i in 3:
		var extent := area.size * Vector2(0.21, 0.67)
		var center := area.position + area.size * Vector2(0.24 + 0.26 * i, 0.48)
		var mat := Rect2(center - extent * 0.5, extent)
		canvas.draw_rect(mat, Color("#254137"))
		canvas.draw_rect(mat, Color("#b69965"), false, 1)
		if i < frames.size(): Art.draw(canvas, frames[i], mat.grow(-2), false, reduced)
		canvas.draw_rect(Rect2(center.x - extent.x * 0.26, mat.end.y + 2, extent.x * 0.52, 2), Color("#cdb27b"))
