extends SceneTree
# Movie Maker capture driver for 0.7 promo footage. Lives outside the repo.
const MainScene := preload("res://scenes/main.tscn")
const FPS := 60
var app
var segment := "box"
var shot_dir := "/home/user/cap/anim"
var series := "roadside"
var edition := ""
var product := "booster"
var take := "1"
var pfx := ""
var snap_every := 0.0
var quiet_room := true
var answer_talk := false
var clock_minutes := 0
var canvas
var trail_layer: CanvasLayer
var ring: Sprite2D
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--segment="): segment = a.trim_prefix("--segment=")
		elif a.begins_with("--series="): series = a.trim_prefix("--series=")
		elif a.begins_with("--edition="): edition = a.trim_prefix("--edition=").replace("_"," ")
		elif a.begins_with("--product="): product = a.trim_prefix("--product=")
		elif a.begins_with("--take="): take = a.trim_prefix("--take=")
		elif a.begins_with("--pfx="): pfx = a.trim_prefix("--pfx=")
		elif a.begins_with("--snap="): snap_every = float(a.trim_prefix("--snap="))
	call_deferred("_run")


# Capture runs slower than real time, so presentation-only pulses that read the wall
# clock would race. Patch the in-memory copies (repo files untouched) to read game time.
const WALLCLOCK_SCRIPTS := ["res://scripts/ui/scratch_foil_finish.gd", "res://scripts/games/video_poker_renderer.gd", "res://scripts/games/pull_tab_renderer.gd", "res://scripts/ui/world_map_canvas.gd"]
func patch_wallclock_scripts() -> void:
	for p in WALLCLOCK_SCRIPTS:
		var s: GDScript = load(p)
		var src := s.source_code
		var n := src.count("Time.get_ticks_msec()")
		s.source_code = src.replace("Time.get_ticks_msec()", "int(Engine.get_process_frames() * 1000 / 60)")
		var err := s.reload()
		print("PATCH ", p, " n=", n, " err=", err)

func _run() -> void:
	patch_wallclock_scripts()
	var rt := "/home/user/capwork/runtime_%s" % segment
	DirAccess.make_dir_recursive_absolute(rt)
	for f in DirAccess.get_files_at(rt): DirAccess.remove_absolute(rt + "/" + f)
	OS.set_environment("BTH_USER_SETTINGS_PATH", rt + "/user_settings.json")
	OS.set_environment("BTH_META_COLLECTION_PATH", rt + "/meta_collection.json")
	OS.set_environment("BTH_PROFILE_INVENTORY_PATH", rt + "/profile_inventory.json")
	app = MainScene.instantiate()
	app.set("autosave_slot_id", "cap07_" + segment)
	root.add_child(app)
	await frames(8)
	app.user_settings.coach_tips_enabled = false
	app.user_settings.reduce_motion = false

	var ok: bool = await call("seg_" + segment)

	print("CAP_DONE ", segment, " ok=", ok)
	quit(0 if ok else 1)

# UI-local surface animations time themselves with the wall clock. Under slow 4K capture
# the wall clock races past them between frames, so cards pop in. Rebase each realtime
# channel onto the canvas presentation clock, which advances with fixed-fps game time.
var patched_channels := 0
var proc_calls := 0
var chan_seen := {}
func _process(_delta: float) -> bool:
	proc_calls += 1
	ring_tick()
	if app == null: return false
	# Drive the host's environment clock from fixed-fps frames instead of the wall clock.
	var wall := Time.get_ticks_msec()
	var paused_total := int(app.get("environment_paused_total_msec"))
	var ps := int(app.get("environment_pause_started_msec"))
	var cur_pause := maxi(0, wall - ps) if ps > 0 else 0
	var game_ms := 20000 + int(Engine.get_process_frames() * 1000 / FPS)
	app.set("environment_clock_epoch_offset_msec", game_ms - (wall - paused_total - cur_pause))
	var c = app.get("game_surface_canvas")
	if c == null: return false
	var chans = c.get("surface_animation_channels")
	if typeof(chans) != TYPE_DICTIONARY: return false
	var pres: int = c.surface_presentation_time_msec()
	var sim: int = c.surface_simulation_time_msec()
	for id in chans.keys():
		var ch = chans[id]
		if typeof(ch) != TYPE_DICTIONARY: continue
		var aid := str(ch.get("active_id", ""))
		var key := str(id)
		if aid.is_empty() or str(chan_seen.get(key, "")) == aid: continue
		chan_seen[key] = aid
		if str(ch.get("clock_source", "realtime")) != "realtime": continue
		ch["clock_source"] = "presentation"
		ch["started_msec"] = maxi(1, pres)
		ch["elapsed_offset_msec"] = 0
		patched_channels += 1
	return false

func frames(n: int) -> void:
	for i in range(maxi(0, n)): await process_frame

func hold(s: float) -> void:
	await frames(int(round(s * FPS)))

func shot(name: String) -> void:
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [shot_dir, segment, name])
	print("SHOT ", name, " frame=", Engine.get_process_frames())

func mark(label: String) -> void:
	print("MARK ", label, " t=", "%.2f" % (float(Engine.get_process_frames()) / FPS))

# ---------- home booster box + pack rip ----------
func clear_talk() -> void:
	var rs: RunState = app.get("run_state")
	var n := 0
	var dock = app.get("talk_dock")
	while n < 10:
		var nxt: Dictionary = rs.next_pending_talk_event()
		if nxt.is_empty(): break
		var eid := str(nxt.get("event_id", ""))
		var answered := false
		if answer_talk and dock != null and str(dock.entry.get("event_id","")) == eid:
			var ch: Array = dock.call("_choices")
			if ch.size() > 0:
				var cid := str(ch[0].get("id", ch[0].get("choice_id","")))
				print("ANSWER_TALK ", eid, " ", cid)
				app.call("_on_talk_dock_choice_requested", eid, cid)
				answered = true
		if not answered or rs.next_pending_talk_event().get("event_id","") == eid:
			rs.complete_talk_event_resolution(eid)
		n += 1
		app.call("_refresh_talk_dock")
	if n > 0:
		print("CLEARED_TALK ", n)

func env_from(archetype_id: String) -> Dictionary:
	var library = app.get("library")
	var run_state: RunState = app.get("run_state")
	var archetype: Dictionary = library.environment_archetype(archetype_id)
	var rng = run_state.create_rng("cap_env:%s" % archetype_id)
	var environment = EnvironmentInstance.from_archetype(archetype, 1, rng, library, run_state.challenge_config)
	var data: Dictionary = environment.to_dict()
	data["world_node_id"] = archetype_id
	data["layout"] = EnvironmentInstance.ensure_generated_layout(data)
	run_state.save_rng(rng)
	return data

func prepare(archetype_id: String, gid: String = "", seed_text: String = "BTH-07-CAPTURE") -> bool:
	app.start_foundation_run(seed_text, {}, false)
	await frames(8)
	app.continuous_environment_clock_enabled = false
	var run_state: RunState = app.get("run_state")
	if clock_minutes > 0: run_state.advance_game_clock_minutes(clock_minutes)
	var env_data := env_from(archetype_id)
	if quiet_room:
		env_data["event_ids"] = []
	run_state.set_environment(env_data)
	app.call("_clear_selected_game_action")
	app.call("_clear_selected_travel")
	app.call("clear_interaction_focus")
	app.call("_refresh")
	await frames(10)
	if gid != "":
		app.call("enter_game", gid)
		await frames(12)
		if str(app.get("current_screen")) != "GAME":
			print("could not enter ", gid); return false
	return true


func enter_bar(seed := "BTH-C03-BAR") -> bool:
	if not await prepare("bar", "", seed): return false
	canvas = app.get("environment_canvas")
	clear_talk()
	await hold(0.5)
	clear_talk()
	print("BAR art=", canvas.bar_interior != null and canvas.bar_interior.visible, " env=", canvas.environment_id)
	return true

func set_pan(p: float) -> void:
	canvas._set_bar_pan(p)
	canvas._update_camera_target_if_needed()
	canvas.camera_offset = canvas.target_camera_offset

func seg_probe() -> bool:
	if not await enter_bar(): return false
	for p in [0.0, 0.5, 1.0]:
		set_pan(p)
		await hold(0.6)
		await shot("pan%.1f" % p)
	var objs = canvas.call("current_view_snapshot")
	for o in objs.get("interactable_objects", objs.get("objects", [])):
		print("OBJ ", o.get("object_id",""), " | ", o.get("label",""))
	print("KEYS ", objs.keys())
	return true

func seg_seeds() -> bool:
	for sd in ["BTH-C03-A", "BTH-C03-B", "BTH-C03-C", "BTH-C03-D", "BTH-C03-E", "BTH-C03-F"]:
		if not await enter_bar(sd): continue
		var labels := []
		for o in canvas.call("current_view_snapshot").get("objects", []):
			labels.append(str(o.get("label","")))
		print("SEED ", sd, " ", labels)
	return true

# ---------- c03 bar shots ----------
const ART := preload("res://scripts/ui/bar_interior_art.gd")
var dot: Sprite2D
var show_dot := true

func overlay() -> void:
	if trail_layer != null: return
	trail_layer = CanvasLayer.new(); trail_layer.layer = 128; root.add_child(trail_layer)
	ring = Sprite2D.new(); ring.texture = ImageTexture.create_from_image(Image.load_from_file("/home/user/capwork/ring.png")); ring.modulate.a = 0.0; trail_layer.add_child(ring)
	dot = Sprite2D.new(); dot.texture = ImageTexture.create_from_image(Image.load_from_file("/home/user/capwork/dot.png")); dot.modulate.a = 0.0; dot.scale = Vector2(0.55,0.55); trail_layer.add_child(dot)

func calm_bar() -> bool:
	if not await enter_bar("BTH-C03-F"): return false
	canvas.set_object_labels_and_borders_enabled(false)
	overlay()
	return true

func rel_to_local(p: Vector2) -> Vector2:
	return canvas._board_to_local_position((p + ART.ART_ORIGIN) * canvas.room_board_size / ART.ART_SIZE)

func local_to_global(l: Vector2) -> Vector2:
	return canvas.get_global_transform_with_canvas() * l

func feed(l: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = l
	m.global_position = local_to_global(l)
	canvas._gui_input(m)
	if show_dot:
		dot.position = local_to_global(l)

func dot_fade(target: float, n: int = 10) -> void:
	var a := dot.modulate.a
	for i in range(n):
		dot.modulate.a = lerpf(a, target, float(i + 1) / n)
		await process_frame

# Sweep the pointer through art-relative points (bar_interior_art coordinates).
func sweep(points: Array, dur: float) -> void:
	var n := maxi(2, int(dur * FPS))
	var total := 0.0
	for i in range(points.size() - 1): total += (points[i+1] as Vector2).distance_to(points[i])
	for f in range(n + 1):
		var t := float(f) / n
		t = t * t * (3.0 - 2.0 * t)
		var d := t * total
		var p: Vector2 = points[-1]
		for i in range(points.size() - 1):
			var seg := (points[i+1] as Vector2).distance_to(points[i])
			if d <= seg or i == points.size() - 2:
				p = (points[i] as Vector2).lerp(points[i+1], clampf(d / maxf(seg, 0.001), 0.0, 1.0)); break
			d -= seg
		feed(rel_to_local(p))
		await process_frame

func pointer_off() -> void:
	var m := InputEventMouseMotion.new(); m.position = Vector2(-5000, -5000)
	canvas.bar_pointer = ART.NO_POINTER
	await dot_fade(0.0, 8)

func pan_to(p: float, dur: float) -> void:
	var a: float = canvas.bar_pan
	var n := maxi(1, int(dur * FPS))
	for i in range(n):
		var t := float(i + 1) / n
		t = t * t * (3.0 - 2.0 * t)
		set_pan(lerpf(a, p, t))
		await process_frame

func seg_pan() -> bool:
	if not await calm_bar(): return false
	set_pan(0.0); await hold(1.5)
	mark("pan_start")
	await pan_to(1.0, 10.0)
	await hold(1.5)
	return true

func seg_door() -> bool:
	if not await calm_bar(): return false
	set_pan(0.0); await hold(1.0)
	var door: Vector2 = ART.exit_door_bounds().get_center()
	mark("door_hover")
	await dot_fade(1.0, 6)
	await sweep([door + Vector2(160, 40), door], 0.9)
	await hold(2.2)
	await sweep([door, door + Vector2(220, 60)], 0.8)
	await pointer_off()
	await hold(1.2)
	return true

func seg_bottles() -> bool:
	if not await calm_bar(): return false
	set_pan(0.22); await hold(1.0)
	await dot_fade(1.0, 6)
	mark("top_shelf")
	await sweep([Vector2(80, 150), Vector2(760, 162)], 0.55)
	await hold(1.6)
	mark("low_shelf")
	await sweep([Vector2(760, 262), Vector2(90, 268)], 0.5)
	await pointer_off()
	await hold(3.0)
	return true

func seg_counter() -> bool:
	if not await calm_bar(): return false
	set_pan(0.25); await hold(1.0)
	await dot_fade(1.0, 6)
	mark("taps")
	await sweep([Vector2(250, 300), Vector2(400, 290)], 0.6)
	mark("register")
	await sweep([Vector2(400, 290), Vector2(690, 300), Vector2(820, 280)], 0.9)
	await hold(0.4)
	mark("stools")
	await sweep([Vector2(820, 470), Vector2(120, 455)], 1.0)
	await pointer_off()
	await hold(2.5)
	return true

func seg_lamp() -> bool:
	if not await calm_bar(): return false
	set_pan(1.0); await hold(1.0)
	await dot_fade(1.0, 6)
	mark("lamp")
	await sweep([Vector2(980, 240), Vector2(1240, 232)], 0.5)
	await pointer_off()
	await hold(3.0)
	return true

func seg_roompool() -> bool:
	if not await calm_bar(): return false
	set_pan(1.0); await hold(1.0)
	var art = canvas.bar_interior
	var cue: Vector2 = art.pool_to_art(art.pool.balls[0])
	await dot_fade(1.0, 6)
	mark("cue_swipe")
	await sweep([cue + Vector2(-70, 1), cue + Vector2(-25, 0)], 0.25)
	feed(rel_to_local(cue + Vector2(-20, 0)))
	await process_frame
	feed(rel_to_local(cue + Vector2(18, 0)))
	await process_frame
	feed(rel_to_local(cue + Vector2(40, -1)))
	await process_frame
	print("CUE_AFTER ", art.pool.balls[0], " moving=", art.pool.moving)
	await pointer_off()
	await hold(4.0)
	return true

func seg_poolview() -> bool:
	if not await calm_bar(): return false
	set_pan(1.0); await hold(0.8)
	var art = canvas.bar_interior
	var plate: Vector2 = art.POOL_PLAY_RECT.get_center()
	await dot_fade(1.0, 6)
	await sweep([plate + Vector2(-120, 60), plate], 0.6)
	ring_at(dot.position)
	mark("open_pool")
	var tap := InputEventScreenTouch.new(); tap.pressed = true; tap.position = rel_to_local(plate)
	canvas._gui_input(tap)
	await dot_fade(0.0, 6)
	await hold(0.8)
	var view = canvas.bar_pool_view
	if view == null: print("NO VIEW"); return false
	view._toggle_mode()  # 8-ball against the House
	await hold(1.0)
	mark("break")
	await view_shot(view, Vector2(-55, 2))
	var t := 0
	while t < 60 * 14:
		await process_frame; t += 1
		if view.pool.match_state.winner >= 0: break
		if view.pool.match_state.side == 0 and not view.pool.moving and view.pool.can_shoot() and t > 60:
			if view.pool.match_state.ball_in_hand:
				view.pool.place_cue(view.pool.CUE_SPOT); view.refresh()
			mark("player_shot")
			await view_shot(view, view.pool.cpu_pull())
	await hold(1.0)
	return true

var ring_f := -1
func ring_at(g: Vector2) -> void:
	ring.position = g; ring_f = 0

func ring_tick() -> void:
	if ring == null or ring_f < 0: return
	var t := float(ring_f) / 17.0
	ring.scale = Vector2.ONE * lerpf(0.25, 0.75, t)
	ring.modulate.a = 1.0 - t
	ring_f += 1
	if ring_f > 17: ring_f = -1; ring.modulate.a = 0.0

# Player pulls back from the cue ball (pull in table units) and releases.
func view_shot(view, pull: Vector2) -> void:
	var felt: Rect2 = view.felt_rect()
	var unit: float = felt.size.x / view.Pool.TABLE_SIZE.x
	var cue_l: Vector2 = felt.position + view.pool.balls[0] * unit
	var g := func(l: Vector2) -> Vector2: return view.get_global_transform_with_canvas() * l
	dot.position = g.call(cue_l + Vector2(-40, 30)); await dot_fade(1.0, 6)
	for i in range(20):
		var l: Vector2 = (cue_l + Vector2(-40, 30)).lerp(cue_l, float(i + 1) / 20); dot.position = g.call(l); await process_frame
	ring_at(g.call(cue_l))
	var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.pressed = true; b.position = cue_l
	view._gui_input(b)
	var target := cue_l + pull * unit
	for i in range(36):
		var l: Vector2 = cue_l.lerp(target, sin(float(i + 1) / 36 * PI * 0.5))
		var m := InputEventMouseMotion.new(); m.position = l; view._gui_input(m)
		dot.position = g.call(l)
		await process_frame
	await hold(0.25)
	var r := InputEventMouseButton.new(); r.button_index = MOUSE_BUTTON_LEFT; r.pressed = false; r.position = target
	view._gui_input(r)
	await dot_fade(0.0, 8)

func seg_roompool2() -> bool:
	if not await calm_bar(): return false
	set_pan(1.0); await hold(1.0)
	var art = canvas.bar_interior
	mark("cue_swipe")
	show_dot = false
	for k in range(3):
		var cue: Vector2 = art.pool_to_art(art.pool.balls[0])
		var y_off := 30.0
		if k == 0:
			ring_at(local_to_global(rel_to_local(cue)))
			feed(rel_to_local(cue + Vector2(-24, y_off))); await process_frame
		else:
			feed(rel_to_local(cue + Vector2(22, y_off))); await process_frame
			feed(rel_to_local(cue + Vector2(-22, y_off))); await process_frame
		feed(rel_to_local(cue + Vector2(-22, 0))); await process_frame
		cue = art.pool_to_art(art.pool.balls[0])
		feed(rel_to_local(cue + Vector2(20, 0))); await process_frame
		print("PASS ", k, " v=", art.pool.velocities[0])
	canvas.bar_pointer = ART.NO_POINTER
	await hold(5.0)
	return true
