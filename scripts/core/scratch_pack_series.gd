extends RefCounted

# A series determines its collation. Ink editions and foil are independent finishes.
const PACK_SIZE := 2
const LEGACY := "legacy"
# Stable IDs belong to saves. The print catalog owns display names, stock and artwork.
static var _print_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/games/scratch_print_catalog.json"))
static var SETS: Dictionary = _set_profiles()
static var PRINTS: Dictionary = _print_data.prints
static var _catalog: Array = []
static var _by_id := {}

static func _set_profiles() -> Dictionary:
	var profiles: Dictionary = _print_data.sets
	for profile: Dictionary in profiles.values():
		profile.tint = Color(profile.tint)
	return profiles

static func catalog() -> Array:
	if _catalog.is_empty():
		_catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/games/scratch_tickets.json"))
		for row: Dictionary in _catalog:
			_by_id[row.id] = row
		for id: String in PRINTS:
			var design: Dictionary = PRINTS[id]
			var row: Dictionary = _by_id[design.layout].duplicate(true)
			row.id = id
			row.display_name = design.name
			row.face.palette.merge({"ink":design.ink,"paper":design.paper,"accent":design.accent},true)
			_catalog.append(row)
			_by_id[id] = row
	return _catalog

static func definition(id: String) -> Dictionary:
	catalog()
	return _by_id.get(id,{})

static func layout(id: String) -> String:
	return PRINTS[id].layout if PRINTS.has(id) else id

static func titles(series: String) -> Array:
	if series == LEGACY: return ["two_fer","lucky_7s"]
	return SETS.get(series,{}).get("titles",[])

static func name_of(series: String) -> String:
	return SETS.get(series, SETS.roadside).name

static func tint(item: Dictionary) -> Color:
	return SETS.get(item.get("series",""),{}).get("tint",Color.WHITE)
