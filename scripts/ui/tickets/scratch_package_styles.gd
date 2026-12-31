extends RefCounted

const Profile := preload("res://scripts/ui/scratch_opening_profile.gd")
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const DEFAULT: Profile = preload("res://data/scratch_openings/pack.tres")
static var profiles := {}


static func resolve(product: String, series := "") -> Profile:
	var spec: Dictionary = Paper.PRODUCTS.get(product,{})
	var overrides: Dictionary = Paper.Series.SETS.get(series,{}).get("opening_styles",{})
	var id := str(overrides.get(product,spec.get("opening_style",product)))
	if not profiles.has(id):
		var style: Profile
		var path := "res://data/scratch_openings/%s.tres" % id
		if id.is_valid_identifier() and ResourceLoader.exists(path):
			style = load(path) as Profile
		profiles[id] = style if style and style.has_artwork() else DEFAULT
	return profiles[id]
