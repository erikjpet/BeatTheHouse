extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var full := OS.get_environment("BTH_DISTRIBUTION_DATA_ROOT").replace("\\", "/")
	if full.is_empty() or not FirstNightDemo.enabled():
		push_error("Run demo isolation through tests/run_all.gd in its fresh sandbox.")
		quit(1)
		return
	var slot := "foundation_ui_autosave"
	var paths := [full.path_join("profile_inventory.json"), full.path_join("meta_collection.json"),
		full.path_join("settings.json"), full.path_join("saves/" + slot + ".json")]
	DirAccess.make_dir_recursive_absolute(full.path_join("saves"))
	for path: String in paths:
		if FileAccess.file_exists(path):
			push_error("Expected an empty test profile.")
			quit(1)
			return
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string("full profile sentinel")
		file.close()
	OS.set_environment("BTH_PROFILE_INVENTORY_PATH", paths[0])
	OS.set_environment("BTH_META_COLLECTION_PATH", paths[1])
	OS.set_environment("BTH_USER_SETTINGS_PATH", paths[2])
	var app: FoundationMain = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	while app.run_ui_build_in_progress:
		await process_frame
	var ok := app.start_foundation_run("DEMO-ISOLATION")
	var service := app.save_service
	if ok:
		var run := app.run_state
		ok = run.current_world_node_id() == FirstNightDemo.STOPS[0] and run.world_map.nodes.size() == 5
		ok = ok and service.run_save_path(slot) != paths[3] and app.profile_inventory.save() == OK
		ok = ok and service.save_run(run, slot) == OK and service.has_run(slot)
		var restored: RunState = service.load_run(slot)
		ok = ok and restored != null and restored.seed_text == run.seed_text
		for target: String in ["bar", "kitty_cat_lounge", "small_underground_casino"]:
			if not ok: break
			var choice := app._travel_choice(target)
			ok = choice.get("enabled", false) and app.generator.travel_environment_result(run, target, true).get("ok", false)
		ok = ok and not app.generator.travel_environment_result(run, FirstNightDemo.DOOR, true).get("ok", false)
		app._refresh()
		ok = ok and app.open_world_map() and app.select_world_map_node(FirstNightDemo.DOOR)
		ok = ok and app.city_travel.confirm_world_map_travel(false).get("demo_end", false)
		ok = ok and app.pending_event_choice_popup_snapshot.get("popup_type") == "demo_end"
		if ok:
			app.city_travel._leave_demo(true)
			ok = not service.has_run(slot) and app.seed_input.text != "DEMO-ISOLATION"
	await process_frame
	await process_frame
	app.free()
	for path: String in paths:
		ok = ok and FileAccess.get_file_as_string(path) == "full profile sentinel"
	if not ok: push_error("The first night must reach the door and leave the full profile untouched.")
	quit(0 if ok else 1)
