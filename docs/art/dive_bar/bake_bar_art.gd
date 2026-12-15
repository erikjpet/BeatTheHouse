extends SceneTree
## Rebuild bar_fixtures.png with the project's Compatibility renderer.
## Pass the output PNG path after -- when running this script.

const Art := preload("res://docs/art/dive_bar/bar_art_source.gd")


func _initialize() -> void:
	call_deferred("_bake")


func _bake() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path() or args[0].get_extension() != "png":
		push_error("Pass an absolute output PNG path after --.")
		quit(1)
		return
	var viewport := SubViewport.new()
	viewport.size = Art.ATLAS_SIZE
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	var target := Node2D.new()
	var art := Art.new()
	target.draw.connect(art.draw_atlas.bind(target))
	viewport.add_child(target)
	await RenderingServer.frame_post_draw
	var pixels := viewport.get_texture().get_image()
	if pixels == null or pixels.is_empty():
		push_error("A graphical renderer is required to bake the Bar.")
		art.free()
		quit(1)
		return
	# Canvas blending in the transparent viewport produces premultiplied RGB.
	# PNG textures use straight alpha when composited over the live game.
	pixels.convert(Image.FORMAT_RGBA8)
	var bytes := pixels.get_data()
	for i in range(3, bytes.size(), 4):
		var alpha := bytes[i]
		if alpha > 0 and alpha < 255:
			for channel in range(i - 3, i):
				bytes[channel] = clampi(roundi(bytes[channel] * 255.0 / alpha), 0, 255)
	pixels.set_data(pixels.get_width(), pixels.get_height(), false, Image.FORMAT_RGBA8, bytes)
	var result := pixels.save_png(args[0])
	art.free()
	quit(0 if result == OK else 1)
