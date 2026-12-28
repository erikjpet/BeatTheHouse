class_name FirstNightDemo
extends RefCounted

const STOPS := ["gas_station_casino", "bar", "kitty_cat_lounge", "small_underground_casino"]
const DOOR := "grand_casino"
const OPENING := 18 * 60
const DAWN := 28 * 60
# An uninterrupted first night lasts an hour. Travel and timed choices
# spend some of those ten game hours just as they do in the full game.
const MINUTES_PER_SECOND := float(DAWN - OPENING) / 3600.0


static func enabled() -> bool:
	return OS.has_feature("steam_demo") or (OS.has_feature("editor") and "--steam-demo" in OS.get_cmdline_user_args())


static func targets(map: Dictionary) -> Array:
	var visited := {}
	for node in map.get("nodes", []):
		if node.get("state") == "visited":
			visited[node.id] = true
	var stops := []
	for id in STOPS:
		if id != map.get("current_node_id"):
			stops.append(id)
		if not visited.has(id):
			return stops
	stops.append(DOOR)
	return stops


static func allows_room(map: Dictionary, target: String) -> bool:
	if target not in STOPS:
		return false
	return target == map.get("current_node_id") or target in targets(map)
