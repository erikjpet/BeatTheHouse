extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const BarArt := preload("res://scripts/ui/bar_interior_art.gd")
const PoolArt := preload("res://scripts/ui/bar_pool_table_art.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var diagnostics_requested := OS.get_cmdline_user_args().has("--bth_perf=1")
	if diagnostics_requested:
		OS.set_environment("BTH_DISTRIBUTION_BUILD", "1")
	var app := MAIN.instantiate()
	root.add_child(app)
	await process_frame
	var diagnostics_blocked: bool = app.perf_telemetry_overlay == null
	var menu_passed := await _check_live_bar_menu(app)
	if app.main_menu_background != null:
		app.main_menu_background.return_to_entrance()
	# Disable periodic saves during startup.
	app.continuous_environment_clock_enabled = false
	app.profile_inventory.tutorial_completed = true
	app.seed_input.text = "CORE-BOOT"
	_click_fixture(app.new_run_button)
	var queued: bool = app.run_state == null and app._pending_player_start.is_valid()
	await _wait_for_room(app)
	var run: RunState = app.run_state
	var passed: bool = queued and run != null and not run.is_terminal() and run.seed_text == "CORE-BOOT" \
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
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.queue_free()
	await process_frame
	if diagnostics_requested:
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

	var right_edge := Vector2(menu_room.size.x - 2.0, menu_room.size.y * 0.9)
	_move_mouse(right_edge)
	await process_frame
	await process_frame
	if menu_room._pan <= 0.0:
		push_error("Holding the pointer at the edge did not pan the title room.")
		return false
	menu_room.return_to_entrance()
	var overview_scale: float = menu_room.stage.scale.x
	_click_fixture(app.run_config_button)
	await _wait_for_menu_camera(menu_room)
	if app.run_config_panel.is_visible_in_tree() or menu_room.stage.scale.x <= overview_scale:
		push_error("The first fixture click should focus the object without opening its destination.")
		return false
	_move_mouse(right_edge)
	await process_frame
	await process_frame
	if not is_zero_approx(menu_room._pan) or not app._route_topmost_modal_cancel():
		push_error("Room focus should hold the camera until the player cancels it.")
		return false
	await _wait_for_menu_camera(menu_room)
	_click_fixture(app.run_config_button)
	await _wait_for_menu_camera(menu_room)
	_click_fixture(app.run_config_button)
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
	var pool_edge: Button = menu_room._edge_actions["pool"]
	var pool_table: Button = menu_room._actions["pool"]
	if not pool_edge.is_visible_in_tree() or pool_table.is_visible_in_tree():
		push_error("The off-screen pool table did not have a side preview.")
		return false
	_click_fixture(pool_edge)
	await _wait_for_menu_camera(menu_room)
	if not pool_table.is_visible_in_tree() or pool_edge.is_visible_in_tree() or app.run_state != null:
		push_error("The side preview did not reveal the table in the lobby.")
		return false
	var bar_transform: Transform2D = menu_room.room.get_global_transform_with_canvas()
	var cue_in_room: Vector2 = BarArt.ART_ORIGIN + menu_room.room.pool_to_art(menu_room.room.pool.balls[0])
	_move_mouse(bar_transform * (cue_in_room - Vector2(15, 0)))
	_move_mouse(bar_transform * (cue_in_room + Vector2(15, 0)))
	if not menu_room.room.pool.moving:
		push_error("The menu pointer did not brush the cue ball in the room.")
		return false
	menu_room.room.pool.rack()
	_click_fixture(pool_table)
	await _wait_for_menu_camera(menu_room)
	if menu_room.pool_practice_open():
		push_error("The initial pool table click should focus the felt before opening practice.")
		return false
	_click_fixture(pool_table)
	await create_timer(0.14).timeout
	var view = menu_room._pool_view
	if view == null or not view.is_visible_in_tree() or app.run_state != null:
		push_error("The pool table did not open solo practice.")
		return false
	var transform: Transform2D = view.fixture.get_global_transform()
	var aim: Vector2 = view._cue_direction()
	var cue: Vector2 = PoolArt.project(view.pool.balls[0])
	var shots: int = view.pool.shots
	_push_mouse_button(transform * cue, true)
	_push_mouse_button(transform * (cue - aim * 38.0), false)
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


func _wait_for_menu_camera(menu_room: Control) -> void:
	if menu_room._pan_tween != null and menu_room._pan_tween.is_running():
		await menu_room._pan_tween.finished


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
