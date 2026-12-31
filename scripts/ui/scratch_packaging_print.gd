extends Resource

# One print set supplies several products. Load each face on first use.
@export_file var lid_path: String:
	set(value):
		lid_path = value
		lid = null
@export_file var sleeve_path: String:
	set(value):
		sleeve_path = value
		sleeve = null
@export_file var single_pack_path: String:
	set(value):
		single_pack_path = value
		single_pack = null
@export_file var inner_pack_path: String:
	set(value):
		inner_pack_path = value
		inner_pack = null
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

var single_pack: Texture2D:
	get:
		if single_pack == null and not single_pack_path.is_empty():
			single_pack = load(single_pack_path)
		return single_pack

var inner_pack: Texture2D:
	get:
		if inner_pack == null and not inner_pack_path.is_empty():
			inner_pack = load(inner_pack_path)
		return inner_pack
