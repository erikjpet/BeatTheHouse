extends Resource

const PrintSet := preload("res://scripts/ui/scratch_packaging_print.gd")
const PackagingArt := preload("res://scripts/ui/scratch_packaging_art.gd")

# Room drawing also imports this script on the title screen.
static var STOCK: PackagingArt:
	get:
		if STOCK == null:
			STOCK = load("res://data/scratch_openings/after_hours_art.tres")
		return STOCK

var _custom_face: Texture2D
@export var artwork: Texture2D:
	get: return face_for(STOCK)
	set(value): _custom_face = value


@export_enum("matte", "violet", "pearl", "gold", "prism") var wrapper_finish: String = "matte"
@export_enum("pack", "bundle", "booster") var seam: String = "pack"
@export_enum("turn", "slide", "lift") var entrance: String = "turn"
@export_range(0.3,3.0) var seal_seconds := 1.0
@export_range(0.5,3.0) var pull_seconds := 1.25
@export_range(0.0,2.0) var special_hold := 0.45
@export var seal_cue := "paper_peel"
@export var landing_cue := "ticket_navigation"
@export var stamp_cue := "scratch_box_pop"
@export var accent := Color("#e2c18b")

# Resolving a style also happens for shelf measurements. Check the
# default print without decoding Roadside artwork for other sets.
func has_artwork() -> bool:
	if _custom_face:
		return true
	match seam:
		"booster": return ResourceLoader.exists(STOCK.lid_path, "Texture2D")
		"bundle": return ResourceLoader.exists(STOCK.sleeve_path, "Texture2D")
		_: return ResourceLoader.exists(STOCK.single_pack_path, "Texture2D")


func face_for(plates: PrintSet) -> Texture2D:
	if _custom_face: return _custom_face
	match seam:
		"booster": return plates.lid
		"bundle": return plates.sleeve
		_: return plates.single_pack
