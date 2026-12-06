extends Control

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const TRAVEL := 0.32

var retreating := {}
var progress := 1.0
var motion: Tween

# A placement maps a centered, unit-size print to the window's coordinates.
# Keeping rotation and both dimensions also preserves portrait and landscape art.
static func print_pose(transform: Transform2D, frame: Rect2) -> Transform2D:
	return transform * Transform2D(0,frame.size,0,frame.get_center())


func retreat(placements: Dictionary, staying: Array, still: bool) -> void:
	clear()
	if still: return
	retreating = placements.duplicate()
	for key in staying: retreating.erase(key)
	if retreating.is_empty(): return
	progress = 0.0
	motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(_step,0.0,1.0,TRAVEL)
	motion.tween_callback(clear)


func _step(value: float) -> void:
	progress = value
	queue_redraw()


func clear() -> void:
	if motion: motion.kill()
	motion = null
	retreating.clear()
	queue_redraw()


func placements() -> Dictionary:
	var result := {}
	for key in retreating:
		var row: Dictionary = retreating[key]
		var start: Transform2D = row.pose
		var finish := start.scaled_local(Vector2.ONE*0.83)
		finish.origin.y = get_global_rect().end.y+start.get_scale().length()*0.5
		result[key] = {"item":row.item,"pose":start.interpolate_with(finish,progress)}
	return result


func _draw() -> void:
	var to_local := get_global_transform().affine_inverse()
	for row: Dictionary in placements().values():
		var pose: Transform2D = to_local * row.pose
		var extent := pose.get_scale()
		draw_set_transform(pose.origin,pose.get_rotation(),Vector2.ONE)
		var frame := Rect2(-extent*0.5,extent)
		if row.item.get("icon") is Texture2D: draw_texture_rect(row.item.icon,frame,false)
		else: ItemArt.draw(self,row.item,frame,false,false)
