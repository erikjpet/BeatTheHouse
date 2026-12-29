extends SceneTree

# Keep each row of animation frames together. The browser can then decode
# one strip at a time without the full 26 MiB image and its upload copy.
func _initialize() -> void:
	# Only the disposable Web project has the staged table prints.
	if not DirAccess.dir_exists_absolute("res://assets/art/scratch_tickets/layers/table"):
		push_error("Expected the staged Web export project.")
		quit(1)
		return
	var path := "res://data/environments/punchline_interiors.json"
	var rooms: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var room: Dictionary = rooms.punchline_club
	var base := "res://assets/art/environments/"
	var source: String = base + room.sheet + ".png"
	var atlas := Image.new()
	if atlas.load_png_from_buffer(FileAccess.get_file_as_bytes(source)) != OK:
		quit(1)
		return
	var rows := {}
	for layer: Dictionary in room.layers:
		var r: Array = layer.region
		var y := int(r[1])
		var end := Vector2i(int(r[0]) + int(r[2]) * int(layer.get("frames", 1)), y + int(r[3]))
		rows[y] = end.max(rows.get(y, Vector2i.ZERO))
		layer.sheet = "%s-%d" % [room.sheet, y]
		r[1] = 0
	for y: int in rows:
		var end: Vector2i = rows[y]
		var strip := Rect2i(0, y, end.x, end.y - y)
		if not Rect2i(Vector2i.ZERO, atlas.get_size()).encloses(strip) \
				or atlas.get_region(strip).save_png(base + "%s-%d.png" % [room.sheet, y]) != OK:
			push_error("Could not stage Punchline artwork at row %d." % y)
			quit(1)
			return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_string(JSON.stringify(rooms))
	file.flush()
	if file.get_error() != OK:
		quit(1)
		return
	# All club layers now use strips. Keep Godot's all-resources export
	# from importing a second copy of the art in this staging project.
	quit(DirAccess.rename_absolute(source, source + ".source"))
