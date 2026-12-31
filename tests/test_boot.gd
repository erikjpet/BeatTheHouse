extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const BarArt := preload("res://scripts/ui/bar_interior_art.gd")
const PoolArt := preload("res://scripts/ui/dive_bar/bar_pool_table_art.gd")


class NextWebHost extends FoundationMain:
	var page_path := ""

	func _play_page_path() -> String:
		return page_path


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var diagnostics_requested := OS.get_cmdline_user_args().has("--bth_perf=1")
	if diagnostics_requested:
		OS.set_environment("BTH_DISTRIBUTION_BUILD", "1")
	var app := MAIN.instantiate()
	root.add_child(app)
	# Settings loads before the run interface builds its menu.
	app.settings.user_settings_load_outcome = {"code": "recovered_defaults"}
	await process_frame
	var diagnostics_blocked: bool = app.perf_telemetry_overlay == null
	var menu_passed := await _check_live_bar_menu(app)
	if app.main_menu_background != null:
		app.main_menu_background.reset_room_focus()
	# Disable periodic saves during startup.
	app.continuous_environment_clock_enabled = false
	app.profile_inventory.tutorial_completed = true
	app.seed_input.text = "CORE-BOOT"
	if diagnostics_requested:
		app.selected_home_type_id = "house"
	_click_fixture(app.new_run_button)
	var start_inspected: bool = app.main_menu_background._object_card.is_visible_in_tree() and not app._pending_player_start.is_valid()
	_click_fixture(app.main_menu_background._object_card.action_button)
	var queued: bool = app.run_state == null and app._pending_player_start.is_valid()
	await _wait_for_room(app)
	var run: RunState = app.run_state
	var passed: bool = start_inspected and queued and run != null and not run.is_terminal() and run.seed_text == "CORE-BOOT" \
		and not run.current_world_node_id().is_empty() and run.room_presentation_revision() != 0 \
		and app.environment_canvas != null and app.environment_canvas.is_visible_in_tree()
	if not passed:
		push_error("Main could not start an active seeded run in a generated room.")
	else:
		var node_id := run.current_world_node_id()
		var bankroll := run.bankroll
		var rng_state := run.rng_state
		if app.return_to_main_menu():
			_click_fixture(app.new_run_button)
			_click_fixture(app.main_menu_background._object_card.action_button)
			await _wait_for_room(app)
			var resumed: RunState = app.run_state
			passed = resumed != null and resumed != run and resumed.seed_text == run.seed_text \
				and resumed.current_world_node_id() == node_id and resumed.room_presentation_revision() != 0 \
				and resumed.bankroll == bankroll and resumed.rng_state == rng_state \
				and app.run_screen.is_visible_in_tree()
		else:
			passed = false
		if not passed:
			push_error("Continue failed to restore the newly saved room and its accounting.")
	if passed and (app.settings_menu == null or app.settings_menu.recovery_banner_message.is_empty()):
		push_error("The Settings menu lost the startup recovery warning.")
		passed = false
	if passed and diagnostics_requested:
		passed = await _check_distribution_access(app)
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.queue_free()
	await process_frame
	if diagnostics_requested:
		var next_practice_passed := await _check_next_practice()
		passed = passed and next_practice_passed
		OS.unset_environment("BTH_DISTRIBUTION_BUILD")
		var qa_app := MAIN.instantiate()
		root.add_child(qa_app)
		await process_frame
		if not diagnostics_blocked or qa_app.perf_telemetry_overlay == null:
			push_error("Diagnostics must stay disabled in distribution builds and available in QA.")
			passed = false
		qa_app.queue_free()
		await process_frame
	quit(0 if passed and menu_passed else 1)


func _check_next_practice() -> bool:
	var original := BuildIdentity.manifest()
	var commit := "0123456789".repeat(4)
	BuildIdentity._manifest_cache = _test_build_manifest("web", commit, "0.6.2-dev+" + commit.left(12))
	var scene := MAIN.instantiate()
	scene.set_script(NextWebHost)
	var app := scene as NextWebHost
	app.page_path = "/p/beat-the-house/play/archive/v0.6.2/index.html"
	var archive_gated := not app.show_game_library_launcher
	app.page_path = BuildIdentity.NEXT_WEB_PATH + "f".repeat(40) + "/"
	var mismatched_source_gated := not app.show_game_library_launcher
	app.page_path = BuildIdentity.NEXT_WEB_PATH + commit + "/index.html"
	var lan_tools_correct := BuildIdentity.is_lan_next_developer_page("https:", "192.168.0.10", "8443", app.page_path) \
		and not BuildIdentity.is_lan_next_developer_page("https:", "play.example.com", "8443", app.page_path) \
		and not BuildIdentity.is_lan_next_developer_page("https:", "192.168.0.10", "8443", "/p/beat-the-house/play/latest/") \
		and not BuildIdentity.is_lan_next_developer_page("http:", "192.168.0.10", "8443", app.page_path) \
		and not BuildIdentity.is_lan_next_developer_page("https:", "192.168.0.10", "", app.page_path)
	root.add_child(app)
	await process_frame
	var launched := false
	if app.game_library_button != null and app.environment_library_button != null:
		_click_fixture(app.environment_library_button)
		_click_fixture(app.main_menu_background._object_card.action_button)
		var environments_open := app.environment_test_menu != null and app.environment_test_menu.is_visible_in_tree()
		app.close_environment_test_menu()
		await process_frame
		_click_fixture(app.game_library_button)
		_click_fixture(app.main_menu_background._object_card.action_button)
		launched = environments_open and app.game_test_menu != null and app.game_test_menu.is_visible_in_tree()
		app.close_game_test_menu()
	app.queue_free()
	await process_frame
	BuildIdentity._manifest_cache = original
	if not lan_tools_correct:
		push_error("Placement tools must be restricted to the secure private LAN NEXT origin and matching build path.")
		return false
	# Headless has no browser origin. Build just the controls that LAN NEXT adds.
	var menu := SettingsMenu.new()
	menu.setup(UserSettings.new())
	menu._build_developer_controls(menu)
	menu.draft.developer_slot_placement_mode = true
	menu._sync()
	var placement_only := menu.developer_slot_placement_mode.button_pressed and menu.crystal_ball_debug == null
	menu.free()
	if not placement_only:
		push_error("LAN NEXT must sync placement settings without enabling Crystal Ball debug.")
		return false
	if not (archive_gated and mismatched_source_gated and launched):
		push_error("NEXT must expose both practice fixtures only at the matching Web build path.")
		return false
	return true


func _check_distribution_access(app: Node) -> bool:
	var settings := UserSettings.new()
	settings.from_dict({"developer_placement_mode": true, "developer_slot_placement_mode": true,
		"crystal_ball_debug": true, "alternate_item_icons": true})
	if settings.developer_placement_mode or settings.developer_slot_placement_mode or settings.crystal_ball_debug \
			or not settings.alternate_item_icons:
		push_error("Player settings must ignore old developer flags and retain the icon preference.")
		return false
	app.settings.open_settings_menu()
	var menu: SettingsMenu = app.settings_menu
	if app.game_library_button != null or app.environment_library_button != null or menu.game_library != null \
			or menu.environment_library != null or menu.add_booster_box != null or menu.crystal_ball_debug != null \
			or menu.developer_placement_mode != null or menu.developer_slot_placement_mode != null:
		push_error("Developer controls were available in the player build.")
		return false
	if not await _check_distribution_support(app, menu):
		return false
	var collection: MetaCollectionService = app.meta_collection_service
	var before := collection.snapshot()
	app.meta_items.on_settings_booster_box_requested("roadside")
	if collection.grant_developer_booster("roadside").ok or collection.snapshot() != before:
		push_error("A developer booster request changed the player collection.")
		return false
	app.settings.close_settings_menu()
	var shortcut := InputEventKey.new()
	shortcut.keycode = KEY_F1
	shortcut.pressed = true
	app.environment_canvas._unhandled_key_input(shortcut)
	app.open_environment_test_menu()
	app.open_game_test_menu()
	if app.environment_canvas.developer_slot_placement_mode or app.environment_test_menu != null \
			or app._crt_practice_active() or app._crt_entry_wait_run != null:
		push_error("A developer shortcut opened in the player build.")
		return false
	var bankroll: int = app.run_state.bankroll
	var inventory: Array = app.run_state.inventory.duplicate(true)
	var equipped: String = app.run_state.active_item_id
	if not app.open_practice_console():
		push_error("The Home TV could not open practice in the player build.")
		return false
	var deadline := Time.get_ticks_msec() + 20000
	while app._crt_entry_wait_run != null and Time.get_ticks_msec() < deadline:
		await process_frame
	if not app.start_game_test_session("slot").ok:
		push_error("The Home TV could not start a practice game.")
		return false
	if app.events.apply_closing_time_clock_boundary() or app.run_state.closing_time_active():
		push_error("Closing time interrupted a practice game.")
		return false
	if not app.use_active_item_slot() or app.pending_active_item_id != "cumquat_sandwich":
		push_error("Slot practice did not start with the Cumquat Sandwich equipped.")
		return false
	app.confirm_pending_active_item_use()
	app._on_game_surface_action("slot_spin", 0)
	var machine := SlotMachineState.read_machine(app.run_state.current_environment, app.current_game_state_key)
	if not SlotMachineState.active_bonus_incomplete(machine) or not app.last_game_result.get("slot_forced_bonus_item", false):
		push_error("The practice sandwich did not force a bonus on the next paid spin.")
		return false
	if not app.use_active_item_slot() or app.pending_active_item_id != "cumquat_sandwich":
		push_error("The practice sandwich did not stay equipped for another use.")
		return false
	app.confirm_pending_active_item_use()
	machine = SlotMachineState.read_machine(app.run_state.current_environment, app.current_game_state_key)
	if not machine.slot_item_state.get("cumquat_force_bonus_pending", false) \
			or app.run_state.inventory.count("cumquat_sandwich") != 1:
		push_error("Reusing the sandwich should arm the next paid spin and keep one sandwich.")
		return false
	app.back_to_environment()
	app.close_game_test_menu()
	if app._crt_practice_active() or app.run_state == null or app.run_state.bankroll != bankroll:
		push_error("Leaving practice failed to restore the saved run's bankroll.")
		return false
	if app.run_state.inventory != inventory or app.run_state.active_item_id != equipped:
		push_error("Slot practice changed the saved run's inventory or equipped item.")
		return false
	var legacy := ProfileInventory.new()
	var items := [{"id": "profile_poker_chip", "display_name": "Chip", "description": "",
		"icon_key": "poker_chip", "quantity": 3}]
	legacy.from_dict({"items": items})
	if legacy.to_dict().items != items:
		push_error("Existing profile items changed during the save round trip.")
		return false
	if not app.return_to_main_menu():
		return false
	app.open_inventory_page()
	if not app._is_meta_session() or not app.meta_item_interaction_screen.visible or collection.snapshot() != before:
		push_error("Lobby Inventory should open Home storage without altering the collection.")
		return false
	app.meta_item_interaction_screen.close_requested.emit()
	if not app._enter_meta_location(app._meta_pawn_location_id()).ok \
			or not app.room_interaction.activate_meta_interactable_object("meta_sal:talk"):
		push_error("Could not speak to Sal from the lobby pawn shop.")
		return false
	await process_frame
	await process_frame
	if not app.talk_dock.collapse_button.is_visible_in_tree():
		push_error("Sal's conversation could not be dismissed.")
		return false
	app.talk_dock.collapse_button.pressed.emit()
	if not app.talk_dock.entry.is_empty() or app.pending_autosave \
			or not app.return_to_main_menu() or not app.load_foundation_run() \
			or app.run_state.seed_text != "CORE-BOOT" or app.run_state.bankroll != bankroll:
		push_error("Closing Sal's conversation in the lobby must preserve the active run.")
		return false
	return true


func _check_distribution_support(app: Node, menu: SettingsMenu) -> bool:
	var original := BuildIdentity.manifest()
	var commit := "0123456789".repeat(4)
	BuildIdentity._manifest_cache = _test_build_manifest("windows", commit, BuildIdentity.release_version())
	var display := BuildIdentity.display_version()
	var report: Dictionary = JSON.parse_string(app.support_diagnostics_text())
	BuildIdentity._manifest_cache = original
	if display != BuildIdentity.release_version() or report.build.version != display \
			or report.build.source_commit != commit:
		push_error("Show the release version alone and keep the source revision in diagnostics.")
		return false
	menu.licenses.button_pressed = true
	await process_frame
	if not menu.notices.is_visible_in_tree() or menu.notices.editable or menu.notices.text.is_empty() \
			or not FileAccess.file_exists(SupportDiagnostics.FONT_LICENSE):
		push_error("Support could not open the bundled license notices.")
		return false
	menu.licenses.button_pressed = false
	return true


func _test_build_manifest(platform: String, commit: String, version: String) -> Dictionary:
	var digest := "a".repeat(64)
	return {
		"schema": "beat_the_house.build_manifest/v1", "build_version": version,
		"source_commit": commit, "source_tree": "f".repeat(40), "platform": platform,
		"dirty_state_digest": digest, "engine_sha256": digest,
		"export_presets_sha256": digest, "native_library_sha256": digest,
	}


func _check_live_bar_menu(app: Node) -> bool:
	var menu_room = app.main_menu_background
	if menu_room == null or menu_room.room.atlas == null:
		push_error("The main menu did not stage the Bar illustration.")
		return false
	var bar_transform: Transform2D = menu_room.room.get_global_transform_with_canvas()
	var bottle := BarArt.ART_ORIGIN + Vector2(168, 158)
	_move_mouse(bar_transform * (bottle - Vector2(30, 0)))
	await process_frame
	_move_mouse(bar_transform * (bottle + Vector2(30, 0)))
	await process_frame
	if is_zero_approx(menu_room.room.bottle_speeds[1]):
		push_error("The menu pointer did not brush the Bar's bottles.")
		return false

	for fixture: Button in menu_room.navigation.get_children():
		_move_mouse(fixture.get_global_transform() * (fixture.size * 0.5))
		if root.gui_get_hovered_control() != fixture:
			push_error("The fixture %s was unreachable from the title room." % fixture.name)
			return false
	var room_frame: Transform2D = menu_room.stage.get_global_transform()
	for edge: float in [2.0, menu_room.size.x - 2.0]:
		_move_mouse(Vector2(edge, menu_room.size.y * 0.9))
		await process_frame
		await process_frame
		if menu_room.stage.get_global_transform() != room_frame:
			push_error("Holding the pointer at a screen edge moved the title room.")
			return false
	_click_fixture(app.run_config_button)
	if app.run_config_panel.is_visible_in_tree() or menu_room._focused_fixture != "setup" \
			or not menu_room._object_card.is_visible_in_tree() \
			or menu_room._object_card.accessibility_description.is_empty() \
			or menu_room.stage.get_global_transform() != room_frame:
		push_error("The fixture did not show its description and action in place.")
		return false
	if not app._route_topmost_modal_cancel() or not menu_room._focused_fixture.is_empty():
		push_error("Cancel should clear the focused title room fixture.")
		return false
	_click_fixture(app.run_config_button)
	_click_fixture(app.run_config_button)
	if app.run_config_panel.is_visible_in_tree():
		push_error("Clicking the fixture again opened setup without its action button.")
		return false
	_click_fixture(menu_room._object_card.action_button)
	var opening_clock: float = menu_room.room.clock
	for frame in range(12):
		await process_frame
	var setup_passed: bool = app.run_config_panel.is_visible_in_tree() \
		and not app.daily_run_button.is_visible_in_tree() and menu_room.room.clock > opening_clock
	app.close_run_configuration()
	await process_frame
	var passed: bool = setup_passed and app.daily_run_button.is_visible_in_tree()
	if not passed:
		push_error("Run Setup blocked the live Bar or did not restore its menu actions.")
		return false
	return await _check_lobby_pool(app, menu_room)


func _check_lobby_pool(app: Node, menu_room: Control) -> bool:
	var pool_table: Button = menu_room._actions["pool"]
	menu_room.room.pool.rack()
	var bar_transform: Transform2D = menu_room.room.get_global_transform_with_canvas()
	var cue_in_room: Vector2 = BarArt.ART_ORIGIN + menu_room.room.pool_to_art(menu_room.room.pool.balls[0])
	_move_mouse(bar_transform * (cue_in_room - Vector2(15, 0)))
	_move_mouse(bar_transform * (cue_in_room + Vector2(15, 0)))
	if not menu_room.room.pool.moving:
		push_error("The menu pointer did not brush the cue ball in the room.")
		return false
	menu_room.room.pool.rack()
	_click_fixture(pool_table)
	if menu_room.pool_practice_open() or menu_room._focused_fixture != "pool":
		push_error("The initial pool table click should focus the felt in place.")
		return false
	_click_fixture(menu_room._object_card.action_button)
	await create_timer(0.14).timeout
	var view = menu_room._pool_view
	if view == null or not view.is_visible_in_tree() or app.run_state != null:
		push_error("The pool table did not open solo practice.")
		return false
	var transform: Transform2D = view.fixture.get_global_transform()
	var aim: Vector2 = view._cue_direction()
	var cue: Vector2 = PoolArt.project(view.pool.balls[0])
	var stick := cue - aim * 24.0
	var shots: int = view.pool.shots
	_push_mouse_button(transform * stick, true)
	_push_mouse_button(transform * (stick - aim * 38.0), false)
	await process_frame
	var struck: bool = view.pool.shots == shots + 1 and view.pool.moving
	app._route_topmost_modal_cancel()
	if not struck or view.is_visible_in_tree() or app.run_state != null:
		push_error("Pool practice did not accept the cue stroke or return to the lobby.")
		return false
	return true


func _click_fixture(button: Button) -> void:
	var point := button.get_global_transform() * (button.size * 0.5)
	_move_mouse(point)
	_push_mouse_button(point, true)
	_push_mouse_button(point, false)


func _move_mouse(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)


func _push_mouse_button(point: Vector2, pressed: bool) -> void:
	var pointer := InputEventMouseButton.new()
	pointer.button_index = MOUSE_BUTTON_LEFT
	pointer.position = point
	pointer.pressed = pressed
	root.push_input(pointer, true)


func _wait_for_room(app: Node) -> void:
	var deadline := Time.get_ticks_msec() + 20000
	while (app.run_screen == null or not app.run_screen.is_visible_in_tree()) and Time.get_ticks_msec() < deadline:
		await process_frame
