extends Resource

# Cabinets stock packs and bundles without ever showing a booster lid.
@export_file var lid_path: String:
	set(value):
		lid_path = value
		lid = null
@export var sleeve: Texture2D
@export var single_pack: Texture2D
@export var inner_pack: Texture2D
@export var ink := Color.WHITE

var lid: Texture2D:
	get:
		if lid == null and not lid_path.is_empty():
			lid = load(lid_path)
		return lid
