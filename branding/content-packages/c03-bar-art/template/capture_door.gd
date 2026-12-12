extends SceneTree
var out := "/home/user/cap/door"
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	root.transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	var v = load("/home/user/capwork/mods_door/vault_cap.gd").new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(v)
	await process_frame
	v.size = root.get_visible_rect().size
	v._layout()
	v.run_id = 1
	v.show()
	v.set_process(true)
	var n := 0
	for f in range(30 * 5):
		await process_frame
		var img := root.get_texture().get_image()
		img.save_png("%s/door_%03d.png" % [out, n]); n += 1
	print("DOOR_DONE ", n, " ", root.get_texture().get_image().get_size(), " fmt=", root.get_texture().get_image().get_format())
	quit()
