extends RefCounted

# The wallet files a print as soon as Auto scratch is pressed. Animate a
# private copy of its remaining coating, never the receipt or the next print.
const Model := preload("res://scripts/games/scratch_tickets/scratch_ticket_region_model.gd")
const Mask := preload("res://scripts/games/scratch_tickets/scratch_ticket_mask.gd")
const RADIUS := 21.0

var face: Dictionary
var frame: Rect2
var path := PackedVector2Array()
var lengths := PackedFloat32Array()
var length := 0.0
var cursor := 1
var point := Vector2.ZERO


func _init(ticket: Dictionary, bounds: Rect2) -> void:
	frame = bounds
	face = ticket.duplicate(false)
	face.scratch = ticket.scratch.duplicate()
	face.scratch.brush_radius = RADIUS
	face.latex_mask = ticket.latex_mask.duplicate()
	face.scratch_regions = ticket.scratch_regions.duplicate(true)
	var remaining: Array[Rect2] = []
	var area := Rect2()
	for region: Dictionary in face.scratch_regions:
		if region.revealed: continue
		var rect := Model.rect_for(region,frame)
		remaining.append(rect)
		area = rect if remaining.size() == 1 else area.merge(rect)
	if remaining.is_empty(): return

	# Alternate direction across just the bands with foil left on them.
	var bands := maxi(1,ceili(area.size.y / (RADIUS * 1.28)))
	var pitch := area.size.y / bands
	var reverse := false
	for i in bands:
		var y := area.position.y + (i + 0.5) * pitch
		var left := area.end.x
		var right := area.position.x
		for rect in remaining:
			if rect.end.y < y - pitch * 0.5 or rect.position.y > y + pitch * 0.5: continue
			left = minf(left,rect.position.x)
			right = maxf(right,rect.end.x)
		if left >= right: continue
		_add(Vector2(right + 3 if reverse else left - 3,y - 1.5))
		_add(Vector2(left - 3 if reverse else right + 3,y + 1.5))
		reverse = not reverse
	if not path.is_empty(): point = path[0]


func _add(next: Vector2) -> void:
	if not path.is_empty(): length += next.distance_to(path[-1])
	path.append(next)
	lengths.append(length)


func duration() -> float:
	return clampf(0.38 + length / 2200.0,0.56,1.46)


func advance(progress: float) -> int:
	var distance := length * progress
	var erased := 0
	# A slow frame may span several corners. Keep each stroke on its row.
	while cursor < path.size():
		var end := float(lengths[cursor])
		var fraction := clampf(inverse_lerp(lengths[cursor-1],end,distance),0,1)
		var next := path[cursor-1].lerp(path[cursor],fraction)
		if not point.is_equal_approx(next):
			erased += int(Mask.scratch(face,point,next,frame,true).erased_samples)
			point = next
		if distance < end: break
		cursor += 1
	# The result stamp and prize cue belong to the real filed print.
	face.result_ready = false
	return erased
