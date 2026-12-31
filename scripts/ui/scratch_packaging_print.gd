extends Resource

# A single pack needs neither the bundle sleeve nor the carton lid.
@export_file var lid_path: String:
	set(value):
		lid_path = value
		lid = null
@export_file var sleeve_path: String:
	set(value):
		sleeve_path = value
		sleeve = null
@export var single_pack: Texture2D
@export var inner_pack: Texture2D
@export var ink := Color.WHITE

var lid: Texture2D:
	get:
		if lid == null and not lid_path.is_empty():
			lid = load(lid_path)
		return lid

var sleeve: Texture2D:
	get:
		if sleeve == null and not sleeve_path.is_empty():
			sleeve = load(sleeve_path)
		return sleeve
