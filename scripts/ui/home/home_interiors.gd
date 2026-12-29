extends RefCounted

const Scene := preload("res://scripts/ui/home/scene_interior.gd")
const INTERIORS := {"apartment": "res://scripts/ui/apartment/apartment_interior.gd"}
const TICKET_DISPLAYS := {
	"back_alley": Rect2(211, 39, 164, 112),
	"motel_room": Rect2(436, 5, 115, 78),
	"apartment": Rect2(606, 91, 98, 80),
	"house": Rect2(64, 17, 146, 98),
}


static var previews := {}


static func has_interior(id: String) -> bool:
	return INTERIORS.has(id) or previews.has(id)


static func create(id: String):
	if previews.has(id): return preview(previews[id])
	# The run UI warms the script. Standalone canvases can load it here too.
	return load(INTERIORS[id]).new() if INTERIORS.has(id) else null


static func preview(scene: PackedScene):
	return Scene.new(scene)
