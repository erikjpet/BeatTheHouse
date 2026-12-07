extends Resource

const STOCK := preload("res://data/scratch_openings/after_hours_art.tres")

## A collection may supply a custom face in its existing presentation profile.
@export var artwork: Texture2D:
	get:
		if artwork: return artwork
		match seam:
			"booster": return STOCK.lid
			"bundle": return STOCK.sleeve
			_: return STOCK.single_pack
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
