extends RefCounted

const VENUES := {
	"corner_store":"store", "back_alley":"alley", "motel":"motel", "bar":"bar",
	"gas_station_casino":"gas", "small_underground_casino":"punch", "jazz_club":"jazz",
	"kitty_cat_lounge":"lounge", "delta_queen":"queen", "beach":"beach", "pawn_shop":"pawn",
	"grand_casino":"grand", "motel_room":"room", "apartment":"apartment", "house":"house",
}
const GRAND_ROOMS := {"grand_casino_high_limit":Vector2(-11,-7),
	"grand_casino_back_room":Vector2(12,-6), "grand_casino_cage":Vector2(9,5)}
var data: Dictionary
var assigned := {}
var _pins := {}
var layout_seed := -1


func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/city_streets.json"))
	# A walk, bus and taxi can follow the same street. Previews and rides
	# read the shared path without changing it.
	# Map, preview and ride all consume these coordinates as vectors.
	var points := PackedVector2Array()
	for pair: Array in data.points:
		points.append(Vector2(pair[0], pair[1]))
	var paths: Array = data.paths
	for index in paths.size():
		var path: Array = paths[index]
		for i in path.size():
			path[i] = points[int(path[i])]
		paths[index] = PackedVector2Array(path)
	var names: Array = data.names
	var modes: Array = data.modes
	for segment: Array in data.segments:
		segment[0] = names[int(segment[0])]
		segment[1] = modes[int(segment[1])]
		segment[2] = paths[int(segment[2])]
	data.erase("names")
	data.erase("points")
	data.erase("paths")
	# Each trip only needs the indices of its shared segments.
	for trip: Array in data.trips.values():
		for index in trip.size():
			trip[index] = PackedInt32Array(trip[index])
	set_seed(0)


func set_seed(value: int) -> void:
	if layout_seed == value:
		return
	layout_seed = value
	assigned.clear()
	_pins.clear()
	for key in data.sites:
		assigned[key] = key
	var state := posmod(value,2147483646)+1
	for group: Array in data.groups:
		var tenants := group.duplicate()
		for i in range(tenants.size()-1,0,-1):
			state = state*48271 % 2147483647
			var j := state % (i+1)
			var previous: String = tenants[i]
			tenants[i] = tenants[j]
			tenants[j] = previous
		for i in tenants.size():
			assigned[tenants[i]] = group[i]


func venue(archetype: String) -> String:
	if GRAND_ROOMS.has(archetype):
		return "grand"
	return VENUES.get(archetype,"")


func site(archetype: String) -> Dictionary:
	return data.sites.get(assigned.get(venue(archetype),""),{})


func pin(archetype: String) -> Vector3:
	# Panning moves the camera. Only a new layout moves the doors.
	if _pins.has(archetype):
		return _pins[archetype]
	var lot := site(archetype)
	if lot.is_empty():
		return Vector3.ZERO
	var p: Array = lot.door
	var offset: Vector2 = GRAND_ROOMS.get(archetype,Vector2.ZERO)
	var point := Vector3(p[0]+offset.x,3.0,p[1]+offset.y)
	_pins[archetype] = point
	return point


func trip_segments(from_site: String, to_site: String, mode: String) -> PackedInt32Array:
	var options: Array = data.trips.get("%s/%s" % [from_site, to_site], [])
	var index: int = data.modes.find(mode)
	return options[index] if index >= 0 and index < options.size() else PackedInt32Array()


func route(origin: String, destination: String, method: String) -> Array:
	var mode := "taxi" if method == "night_cab" else method
	var ids := trip_segments(assigned.get(venue(origin),""), assigned.get(venue(destination),""), mode)
	var legs := []
	for index in ids:
		legs.append(data.segments[index])
	if origin == destination or (legs.is_empty() and venue(origin) != venue(destination)):
		return []
	if GRAND_ROOMS.has(origin):
		var entry := pin(origin)
		var door: Array = site(origin).door
		legs.push_front(["Palace entrance","walk",PackedVector2Array([Vector2(entry.x,entry.z), Vector2(door[0],door[1])])])
	if GRAND_ROOMS.has(destination):
		var room := pin(destination)
		var door: Array = site(destination).door
		legs.append(["Palace entrance","walk",PackedVector2Array([Vector2(door[0],door[1]), Vector2(room.x,room.z)])])
	return legs
