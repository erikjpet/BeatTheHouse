extends RefCounted

# A series determines its collation. Ink editions and foil are independent finishes.
const PACK_SIZE := 2
const LEGACY := "legacy"
const SETS := {
	"roadside": {"name":"Roadside Lottery", "code":1, "tint":Color("#fff0c6"), "titles":["two_fer","lucky_7s","mile_marker","pit_stop_gold"]},
	"neon": {"name":"Neon Nights", "opening_styles":{"pack":"neon_pack"}, "code":2, "tint":Color("#f8a8ec"), "titles":["tic_tac_gold","high_roller_holdem","neon_sevens","last_call"]},
	"sunday": {"name":"Sunday Edition", "opening_styles":{"pack":"sunday_pack"}, "code":3, "tint":Color("#a6e2df"), "titles":["crossword_corner","bonus_bingo","golden_vault","double_feature"]},
}
const PRINTS := {
	"mile_marker": {"name":"Mile Marker", "layout":"two_fer", "ink":"#163e37", "paper":"#ffdfa0", "accent":"#f37b43"},
	"pit_stop_gold": {"name":"Pit Stop Gold", "layout":"tic_tac_gold", "ink":"#252639", "paper":"#ffe0a3", "accent":"#ffad46"},
	"neon_sevens": {"name":"Neon Sevens", "layout":"lucky_7s", "ink":"#23173d", "paper":"#b8ffec", "accent":"#f387d0"},
	"last_call": {"name":"Last Call", "layout":"two_fer", "ink":"#401f41", "paper":"#ffe7c8", "accent":"#ec82ba"},
	"double_feature": {"name":"Double Feature", "layout":"two_fer", "ink":"#203950", "paper":"#fff1c9", "accent":"#85d6c8"},
}
static var _catalog: Array = []
static var _by_id := {}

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
	return SETS.get(series,{}).get("name","Roadside Lottery")

static func tint(item: Dictionary) -> Color:
	return SETS.get(item.get("series",""),{}).get("tint",Color.WHITE)
