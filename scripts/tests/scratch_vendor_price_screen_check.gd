extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Market := preload("res://scripts/core/scratch_ticket_market.gd")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func check(passed: bool, message: String) -> void:
	if not passed: failures.append(message)


func _run() -> void:
	# Drive the table's input handler directly, independent of the desktop pointer.
	root.gui_disable_input = true
	var app = Main.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.user_settings.coach_tips_enabled = false
	app.user_settings.reduce_motion = true
	app.start_foundation_run("VINCE-PRICE-SCREEN", {}, false)
	var run: RunState = app.run_state
	var club := EnvironmentInstance.from_archetype(app.library.environment_archetype("small_underground_casino"),
		0, run.create_rng("club"), app.library, run.challenge_config)
	run.set_environment(club.to_dict())
	app.back_to_environment()
	app._refresh()
	var desk = app.ticket_desk
	desk.open_table()
	var fixture = desk.table_view
	var screen = app.room_focus_stage.price_screen
	if fixture == null or screen == null or not desk.table_open():
		push_error("The Punchline did not open Vince’s table.")
		quit(1)
		return
	var print_item: Dictionary = fixture.glass.back()
	check(screen.item_id.is_empty(), "The CRT must wait for the first inspection.")
	desk._table_touch("select", print_item.id)
	check(screen.item_id == print_item.id and screen.samples.size() == 1, "A new print must start at issuance.")
	run.advance_game_clock_minutes(437)
	desk.tick_market(run)
	var now := Market.elapsed_minutes(run)
	check(screen.samples[0].x == now - 360 and screen.samples[-1].x == now, "The trace must cover the trailing six game hours.")
	check(int(screen.samples[-1].y) == int(desk.inspection.item.value), "The trace must end at the inspected print’s market value.")
	var first_value := Market.print_price(run, print_item, Market.quote_at(run, desk._definition(print_item.type_id), now - 360), now - 360)
	check(int(screen.samples[0].y) == first_value, "The left edge must use the price at the cutoff.")
	await _capture("vince-ticket-inspection")
	desk.step_back()
	check(not desk.inspection.visible and screen.item_id == print_item.id, "Putting a ticket back must keep its graph on the table.")
	await process_frame
	var box: Dictionary = fixture.glass.front()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var other: Dictionary = fixture.sleeves.front()
		var motion := InputEventMouseMotion.new()
		motion.global_position = fixture.global_item_rect(other.id).get_center()
		motion.position = fixture.get_global_transform().affine_inverse() * motion.global_position
		fixture._gui_input(motion)
		check(fixture.hover >= 0 and fixture.hits[fixture.hover].id == other.id, "The pointer must highlight a different ticket.")
		await _capture("vince-table-crt")
		check(screen.item_id == print_item.id, "Hovering another ticket must keep the inspected ticket’s graph.")
		var navigate := InputEventAction.new()
		navigate.action = "ui_focus_next"
		navigate.pressed = true
		fixture._gui_input(navigate)
		check(fixture.keyboard_browsing and screen.item_id == print_item.id, "Keyboard browsing must keep the inspected ticket’s graph.")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = motion.position
		click.global_position = motion.global_position
		click.pressed = true
		fixture._gui_input(click)
		check(not desk.inspection.visible and screen.item_id == print_item.id, "Pressing a ticket must wait for a completed selection.")
		click.pressed = false
		fixture._gui_input(click)
		check(desk.inspection.visible and desk.inspection.item.id == other.id and screen.item_id == other.id, "Opening the other ticket must switch its graph.")
		desk.step_back()
		desk._table_touch("page", "1")
		check(screen.item_id == other.id, "Turning the binder page must keep the last inspected ticket.")
	desk._table_touch("select", box.id)
	check(screen.item_id == desk.inspection.item.id and int(screen.samples[-1].y) == int(box.value), "Inspection must show that product’s market value.")
	if desk.inspection.lift and desk.inspection.lift.is_running(): await desk.inspection.lift.finished
	await _capture("vince-crt-inspection")
	run.advance_game_clock_minutes(1)
	desk.tick_market(run)
	check(screen.samples[0].x == now - 359 and screen.samples[-1].x == now + 1, "The window must roll between quote ticks.")
	desk.close_table()
	check(screen.item_id.is_empty(), "Stepping away must clear the selected item.")
	for message in failures: push_error(message)
	if failures.is_empty(): print("PASS Vince’s CRT follows inspection, keeps the graph while browsing, and shows six game hours")
	quit(0 if failures.is_empty() else 1)


func _capture(stem: String) -> void:
	var dir := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if dir.is_empty() or DisplayServer.get_name() == "headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(stem + ".png"))
