extends SceneTree

const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Collection := preload("res://scripts/core/scratch_ticket_collection.gd")
const Main := preload("res://scenes/main.tscn")
var failures := 0


func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var profile_path := ProjectSettings.globalize_path("user://scratch-depth-%d.json" % OS.get_process_id())
	OS.set_environment(MetaCollectionService.STORE_PATH_ENV, profile_path)
	var app = Main.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.start_foundation_run("SCRATCH-DEPTH", {}, false)
	var run: RunState = app.run_state
	var game: ScratchTicketsGame = app._game_module_for_id("scratch_tickets")
	var env := {"id": "test_machine", "world_node_id": "gas_station_casino", "display_name": "Gas Station", "archetype_id": "gas_station_casino", "entered_game_clock_minutes": 720, "game_states": {}, "game_ids": ["scratch_tickets"]}
	run.current_environment = env
	var machine: Dictionary = game.generate_environment_state(run, env, run.create_rng("stock"))
	var boundary := int(machine.next_restock_absolute_minute)
	while boundary-Trade.Terms.LEAD-1<run.game_clock_minutes or not Trade.Terms.delivery(run,boundary): boundary+=Trade.Terms.PERIOD
	run.advance_game_clock_minutes(boundary-Trade.Terms.LEAD-1-run.game_clock_minutes)
	machine.next_restock_absolute_minute=boundary
	for row: Dictionary in machine.stock:
		row.remaining = 0
	machine.stock[1].remaining = 5
	machine.stock[1].edition = "Blue"
	machine.stock[1].next_serial = 17
	machine.scalper_present = false
	machine.scalper_visit_token = game._scratch_visit_token(run, env)
	env.game_states.scratch_tickets = machine
	run.bankroll = 500
	game.surface_action_command("scratch_wait", 0, false, {}, run, env)
	machine = env.game_states.scratch_tickets
	machine.scalper_present = true
	var heat := run.suspicion_level()
	game.advance_line(run, env, 9.7, true, 9700)
	var security := game.surface_state(run, env)
	check(security.alarm_tick_msec == 9700 and security.queue_heat == heat + 9, "Queue alarm missed an applied Heat gain")
	game.surface_action_command("scratch_wait", 0, false, {}, run, env)
	machine = env.game_states.scratch_tickets
	check(game.surface_state(run, env).alarm_tick_msec < 0, "Leaving the queue left the alarm active")
	check(machine.line == "" and is_equal_approx(float(machine.wait_fraction), 0.7), "Leaving erased fractional Heat")
	machine.scalper_present = false
	game.surface_action_command("scratch_wait", 0, false, {}, run, env)
	machine = env.game_states.scratch_tickets
	run.advance_game_clock_minutes(1)
	game.advance_line(run, env, 0.3, true, 0)
	check(run.suspicion_level() - heat == 10 and machine.stock[1].remaining == 5, "Front of line lost priority or ten-second Heat rate")
	game._resolve_purchase(10, run, env, run.create_rng("order"), {"scratch_stock_index": 1, "scratch_buy_quantity": 2})
	machine = env.game_states.scratch_tickets
	check(machine.tray_stack.size() == 2 and machine.line == "checkout", "Player order failed")
	var ticket: Dictionary = machine.tray_stack[0]
	check(ticket.edition == Trade.Edition.NORMAL and int(ticket.serial) == 17 and int(machine.tray_stack[1].serial) == 18, "Consecutive roll identity")
	var id := str(ticket.copy_id)
	game.advance_line(run, env, 2.99, true, 2990)
	check(not game.surface_state(run, env).scratch_tray_ready, "The cabinet offered pickup before the lift arrived")
	game.surface_action_command("scratch_collect_tray", 0, false, {}, run, env)
	check(env.game_states.scratch_tickets.tray_stack.size() == 2, "Early pickup")
	game.advance_line(run, env, 0.01, true, 3000)
	check(game.surface_state(run, env).scratch_tray_ready, "The completed order stayed unavailable on the cabinet")
	game.surface_action_command("scratch_collect_tray", 0, false, {}, run, env)
	run.advance_game_clock_minutes(Trade.Terms.LEAD)
	game.advance_line(run,env,0.001,true,3000)
	machine=env.game_states.scratch_tickets
	# Finish the feeder before measuring the queued purchases.
	machine.erase("restock_started_msec")
	# Stock three prints so Vince can lift two and leave the last for the player.
	for row: Dictionary in machine.stock: row.remaining=0
	machine.stock[1].remaining=3
	game.surface_action_command("scratch_wait", 0, false, {}, run, env)
	game.surface_action_command("scratch_wait", 0, false, {}, run, env)
	machine = env.game_states.scratch_tickets
	check(machine.line == "behind", "Vince should lead after checkout")
	var blocked := game.surface_action_command("scratch_buy", 1, false, {}, run, env)
	check(not blocked.get("direct_resolve", false), "Player cut ahead")
	game.advance_line(run, env, 0.6, true, 3600)
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	run = restored
	env = run.current_environment
	machine = env.game_states.scratch_tickets
	check(not machine.get("vince_ticket", {}).is_empty() and is_equal_approx(float(machine.vince_seconds), 0.9), "Mid-lift reload")
	game.advance_line(run, env, 3.89, true, 7490)
	check(run.narrative_flags.get(Trade.BINDER, {}).size() == 2, "Vince skipped a delivery")
	game.advance_line(run, env, 0.01, true, 7500)
	check(run.narrative_flags.get(Trade.BINDER, {}).size() == 2 and machine.stock[1].remaining == 1 and machine.scalper_present, "Vince must leave the queued player a ticket")
	game.advance_line(run, env, 2.0, true, 9500)
	check(machine.line == "front" and not machine.scalper_present, "Last pickup must precede departure")
	game.learn_schedule(run, env, machine)
	var schedule := FoundationHudViewModel.ticket_schedule(run)
	check(not schedule.is_empty(), "HUD restock schedule missing")
	var hud: FoundationHudBar = app.structured_hud
	var warning := FoundationHudViewModel.save_status_icon(true, "offline")
	hud.render_save_status(warning, true)
	hud.update_ticket_schedule(schedule)
	check(hud._status_details.front() == warning, "A ticket restock displaced the save warning")
	hud.render_save_status(FoundationHudViewModel.save_status_icon(false, ""), false)
	test_windows(game, run, machine, env)
	test_home(app, run, id)
	test_products(app)
	await test_market(app, run, id)
	test_rewards(app)
	await test_shelf_view(app)
	await test_live_machine(app)
	if failures == 0:
		print("PASS physical queue, save mid-dispense, trades, ticket shelf, products, finite Sal stock and room access")
	quit(1 if failures else 0)


func test_home(app, run: RunState, id: String) -> void:
	var service: MetaCollectionService = app.meta_collection_service
	var shelf := service.ticket_shelf()
	run.challenge_config = {"mode": "standard", "modifiers": {"meta_collection_enabled": true}}
	run.run_status = RunState.RUN_STATUS_ENDED
	Collection.extract(shelf, run, id, 12)
	check(shelf.copies.has(id), "Victory extraction")
	if not shelf.copies.has(id):
		return
	var prize := int(shelf.copies[id].payout)
	Collection.extract(shelf, run, id, 12)
	Collection.toggle(shelf, id, "frames")
	check(shelf.copies.size() == 1 and shelf.frames == [id], "Duplicate extraction or frame")
	check(service.save() == OK, "Profile save")
	service.load()
	shelf = service.ticket_shelf()
	check(int(shelf.copies[id].payout) == prize and shelf.frames == [id], "Framed copy changed on disk")
	var old_save := RunState.new()
	old_save.from_dict(run.to_dict())
	check(Collection.remove_returned_copies(shelf, old_save) and not Trade.owned(old_save).has(id), "Reloaded terminal save duplicated the transferred ticket")
	check(not Collection.remove_returned_copies(shelf, old_save), "Transfer replay was not idempotent")
	Collection.toggle(shelf, id, "packed", 1)
	var next := RunState.new()
	next.start_new(run.seed_text)
	next.narrative_flags.scratch_run_token = "repeat-seed"
	Collection.check_out(shelf, next, 1)
	var borrowed: Dictionary = next.narrative_flags[Trade.WALLET][id]
	borrowed.scratch_regions = [{"sample_total": 20, "mask_remaining_units": 5000}]
	check(Trade.condition(borrowed) == "Partly scratched", "First scratch must end resale")
	check(Trade.offer(next, borrowed, app.library.scratch_ticket_types[1], "Vince") == 0, "Partly scratched bid")
	Collection.settle(shelf, next)
	check(Trade.condition(shelf.copies[id]) == "Partly scratched" and not Collection.settle(shelf, next), "Bust/retry must preserve latest state")
	Collection.toggle(shelf, id, "packed", 1)
	next.narrative_flags.scratch_run_token = "last-loan"
	Collection.check_out(shelf, next, 1)
	check(shelf.leases.is_empty() and id in Collection.box_ids(shelf,true), "Returned marked loan must await filing at home")
	service.release_shelf_copy(id)
	check(not shelf.copies.has(id) and not shelf.discoveries.is_empty(), "Discarded copy erased discovery")
	run.run_status = RunState.RUN_STATUS_ACTIVE


func test_products(app) -> void:
	var service: MetaCollectionService = app.meta_collection_service
	service.add_gold(100)
	var before := int(service.presentation_snapshot().gold_balance)
	service.buy_ticket_product("booster")
	service.buy_ticket_product("booster")
	check(int(service.presentation_snapshot().gold_balance) == before - Collection.product_price("booster", "roadside"), "Sal stock must be finite")
	var box: Dictionary = service.unopened_bags().back()
	var opened := service.open_bag(int(box.instance_id))
	check(opened.get("ok", false) and opened.get("packs", []).size() == 4 and opened.get("item", {}).has("potency"), "Booster must grant four wrapped packs and an attributed item")
	if not opened.get("ok", false):
		return
	check(not service.open_bag(int(box.instance_id)).ok, "Already opened box reopened")
	var guaranteed: Array = opened.packs.filter(func(p: Dictionary): return p.guaranteed_foil)
	check(guaranteed.size() == 1, "Exactly one guaranteed pack")
	var foil_pack := service.open_bag(int(guaranteed[0].instance_id))
	check(foil_pack.tickets.size() == 2 and foil_pack.tickets.any(func(t: Dictionary): return t.foil), "Foil missing")
	check(foil_pack.tickets.all(func(t: Dictionary): return t.edition == box.edition and Trade.condition(t) == "Untouched"), "Wrapper edition or pre-scratched contents")


func test_market(app, run: RunState, id: String) -> void:
	var env := EnvironmentInstance.from_archetype(app.library.environment_archetype("small_underground_casino"), 0, run.create_rng("club"), app.library, run.challenge_config).to_dict()
	run.set_environment(env)
	app.run_state = run
	app.back_to_environment()
	app._refresh()
	check(app.ticket_desk.location() == "Swap Table" and app.environment_canvas.ticket_desk_mode == "Swap Table", "Public-floor Swap Table access")
	app.ticket_desk.open()
	check(app.ticket_desk.table_open() and not app.ticket_desk.table_view.glass.is_empty(), "Swap Table presentation")
	await _capture("swap-table")
	app.ticket_desk.close_table()
	var ticket: Dictionary = Trade.owned(run).get(id, {})
	check(not ticket.is_empty(), "Exact purchased copy missing from collection")
	if ticket.is_empty(): return
	var desk := Trade.set_for(run)
	desk.want = {"type_id": ticket.type_id, "edition": ticket.edition, "digit": int(ticket.serial) % 10}
	var price := Trade.offer(run, ticket, app.library.scratch_ticket_types[1], "Collector")
	var balance := run.bankroll
	Trade.transact(run, id, "Collector", price, int(desk.period), app.library.scratch_ticket_types)
	Trade.transact(run, id, "Collector", price, int(desk.period), app.library.scratch_ticket_types)
	check(price > 0 and run.bankroll == balance + price and not Trade.owned(run).has(id), "Collector price, limit or double payment")
	var monitor_rows := Trade.Market.histories(run, app.library.scratch_ticket_types)
	var registered: Dictionary = run.narrative_flags[Trade.Market.PRINTS][id]
	var curve := Trade.Market.print_history(run, registered, monitor_rows[1])
	check(curve.trades.size() == 1 and int(curve.trades[0].y) == price, "Collector trade or duplicate incorrectly plotted")
	check(int(curve.samples[-1].y) == Trade.Market.print_price(run, ticket, int(monitor_rows[1].samples[-1].y), Trade.Market.elapsed_minutes(run)), "Per-copy chart and live quote disagree")
	var next: Dictionary = desk.next.duplicate()
	run.advance_game_clock_minutes(30)
	check(Trade.set_for(run).want == next, "Posted collector request changed")
	if Trade.Terms.trip(run)>=0: run.advance_game_clock_minutes(Trade.Terms.PERIOD+Trade.Terms.RETURN+1)
	var sleeves: Array = run.narrative_flags[Trade.Layout.KEY].binder
	var actual: Dictionary = run.narrative_flags[Trade.BINDER][sleeves.front()]
	var definition: Dictionary = app.library.scratch_ticket_types.filter(func(row):return row.id==actual.type_id)[0]
	var ask := Trade.offer(run, actual, definition, "Ask")
	check(ask > 0, "Displayed binder ticket missing its ask")
	Trade.transact(run, actual.copy_id, "Ask", ask, int(Trade.set_for(run).period), app.library.scratch_ticket_types)
	check(Trade.owned(run).has(actual.copy_id) and not run.narrative_flags[Trade.BINDER].has(actual.copy_id), "Binder sale fabricated a copy")


func test_windows(game: ScratchTicketsGame, run: RunState, machine: Dictionary, env: Dictionary) -> void:
	var witnessed := {}
	var tested_full := false
	for i in 96:
		var full := witnessed.has(2) and not tested_full
		for slot: Dictionary in machine.stock:
			slot.remaining = slot.capacity if full else 0
		machine.line = "front"
		run.narrative_flags.erase("scratch_schedules")
		run.game_clock_minutes = int(machine.next_restock_absolute_minute)
		# A room refresh and a cabinet tick may encounter the same boundary in either order.
		if i % 2 == 0:
			game._ensure_machine_state(run, env, true)
		game.advance_line(run, env, 0.001, true, 1100)
		var view := game.surface_state(run, env)
		var loaded: Array = view.restock_slots
		check(view.restock_started_msec == (-1 if loaded.is_empty() else 1100) and loaded.size() == machine.last_restock_stocked_count, "Attending a window missed its committed shipment")
		for index in machine.stock.size():
			var slot: Dictionary = machine.stock[index]
			check(slot.remaining == (slot.capacity if full else loaded.count(index)), "Delivery receipt disagreed with shelf stock")
		var event_count := int(machine.restock_event_count)
		game.advance_line(run, env, 0.001, true, 1300)
		check(machine.restock_event_count == event_count and machine.get("restock_started_msec", -1) == (-1 if loaded.is_empty() else 1100), "Repeated tick stocked or announced one window twice")
		if int(machine.last_restock_stocked_count) > 0:
			check(str(machine.last_delivery).contains("Restocked") and not FoundationHudViewModel.ticket_schedule(run).is_empty(), "Delivery did not light a slot and teach the schedule")
		else:
			check(str(machine.last_delivery).is_empty() and FoundationHudViewModel.ticket_schedule(run).is_empty(), "A dry window revealed the schedule")
		if full:
			tested_full = int(machine.last_restock_scheduled_count) > 0
		else:
			witnessed[loaded.size()] = true
		if witnessed.size() == 3 and tested_full:
			break
	check(witnessed.size() == 3 and tested_full, "Missing an empty, single, double or full-cabinet delivery case")
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var room := restored.current_environment
	var continued := game.surface_state(restored, room, game.restored_surface_ui_state(restored, room))
	check(continued.alarm_tick_msec < 0, "Continue replayed a queue alarm")
	check(continued.restock_started_msec < 0 and continued.restock_event_count == machine.restock_event_count, "Continue replayed or lost the last supply check")


func test_rewards(app) -> void:
	var run := RunState.new()
	run.start_new("sealed victory")
	run.run_status = RunState.RUN_STATUS_ENDED
	run.challenge_config = {"mode": "standard", "modifiers": {"meta_collection_enabled": true}}
	run.narrative_flags.scratch_run_token = "reward-test"
	var service: MetaCollectionService = app.meta_collection_service
	var drops := CollectionDropService.new()
	drops.stock_sal_after_success(run, service)
	var choices: Array = drops.ensure_run_end_pending_bags(run)
	var product: Array = choices.filter(func(m: Dictionary): return m.has("product"))
	check(product.size() == 1 and choices.size() >= 2, "Ticket wrapper missing from victory selection")
	if product.is_empty(): return
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var selected: Dictionary = product[0]
	var before := service.unopened_bag_count()
	drops.flush_selected_pending_bag(run, service, selected.marker_id)
	drops.flush_selected_pending_bag(restored, service, selected.marker_id)
	check(service.unopened_bag_count() == before + 1 and service.unopened_bags().back().get("product") == selected.product, "Reward retry or wrapper metadata changed")
	var bundle := service.grant_bag(9000, "bundle", Collection.metadata("bundle", "bundle", "Ivory"))
	var opened := service.open_bag(bundle.instance_id)
	check(opened.get("packs", []).size() == 2 and opened.get("item", {}).has("condition"), "Bundle must include two packs and a rolled item")


func test_shelf_view(app) -> void:
	app.open_meta_home()
	await process_frame
	await process_frame
	app._refresh()
	check(app.ticket_desk.location() == "Ticket Shelf" and app.ticket_desk.entry.visible, "Home shelf not reachable")
	var records: Array = app._interactable_object_view_list()
	var ids := records.map(func(r: Dictionary): return str(r.get("object_id", "")))
	check(ids.has("meta_bags:all") and ids.any(func(id: String): return id.begins_with("home_container:")), "Home shelves or storage are missing: %s" % [ids])

	var shelf: Dictionary = app.meta_collection_service.ticket_shelf()
	for id in shelf.copies:
		Collection.toggle(shelf, id, "frames")
		if shelf.frames.size() == 3: break
	app.ticket_desk.sync_entry()
	check(app.environment_canvas.ticket_frames.size() == shelf.frames.size(), "Room frames disagree with profile")
	var room: PixelSceneCanvas = app.environment_canvas
	var bag := room._scene_object("meta_bags:all")
	check(not bag.is_empty() and not room._ticket_furniture_rect().intersects(room._board_rect_for_object(bag)), "Ticket frames must sit beside the clickable Bag Shelf")
	await _check_home_shelf(app, room, "back_alley")
	var profile: MetaCollectionService = app.meta_collection_service
	profile.add_gold(10000)
	for expected in ["motel_room", "apartment", "house"]:
		check(profile.purchase_housing_upgrade().get("ok", false), "Cannot upgrade to " + expected)
		app.open_meta_home()
		await _check_home_shelf(app, room, expected)
		var home_ids: Array = app._interactable_object_view_list().map(func(r): return r.object_id)
		check(home_ids.has("meta_bags:all") and home_ids.has("meta_trade_up:station") == profile.trade_up_unlocked(), "Missing %s shelf or station: %s" % [expected, home_ids])
	app._enter_meta_location(app._meta_pawn_location_id())
	check(app.ticket_desk.location() == "Sealed stock" and app._interactable_object_view_list().any(func(r): return r.object_id == "meta_sal:talk"), "Sealed stock must coexist with Sal's counter")


func _check_home_shelf(app, room: PixelSceneCanvas, tier: String) -> void:
	await process_frame
	var shelf := room._ticket_furniture_rect()
	check(room.environment_id == tier, "Wrong home room for the ticket shelf: " + tier)
	# Both rows of framed prints and the lower storage shelf must be usable in the room itself.
	var mounts := [Vector2(0.125,0.86), Vector2(0.375,0.86), Vector2(0.625,0.86), Vector2(0.875,0.86)]
	for y in [0.18,0.55]:
		for x in [0.2,0.5,0.8]: mounts.append(Vector2(x,y))
	for uv: Vector2 in mounts:
		var at := room._board_to_local_position(shelf.position + shelf.size * uv)
		var blockers := room._object_ids_at_local_position(at, false)
		room._focus_object_at_local_position(at)
		check(app.ticket_desk.visible, "Shelf blocked in %s at %s by %s" % [tier, uv, blockers])
		app.ticket_desk.hide()
	await _capture("ticket-shelf-" + tier)


func _capture(stem: String) -> void:
	var evidence := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if evidence.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var capture := root.get_texture().get_image()
	check(capture != null and capture.save_png(evidence.path_join(stem + ".png")) == OK, "Cannot capture " + stem)


func test_live_machine(app) -> void:
	app.start_foundation_run("TICKET-CABINET", {}, false)
	var run: RunState = app.run_state
	var installed: Dictionary = app.generator.environment_test_result(run, {"archetype_id": "gas_station_casino", "scenario_id": "__none"})
	check(installed.get("ok", false), "Could not install live gas station")
	if not installed.get("ok", false): return
	app.back_to_environment()
	var game: ScratchTicketsGame = app._game_module_for_id("scratch_tickets")
	var machine: Dictionary = run.current_environment.game_states.scratch_tickets
	machine.stock[0].remaining = 2
	machine.scalper_visit_token = game._scratch_visit_token(run, run.current_environment)
	machine.scalper_present = false
	run.advance_game_clock_minutes(posmod(Trade.Terms.gas_phase(run)+Trade.Terms.RETURN+2-run.game_clock_minutes,Trade.Terms.PERIOD))
	check(app.enter_game("scratch_tickets"), "Could not open live cabinet")
	var floor_view: PixelSceneCanvas = app.environment_canvas
	check(floor_view.visible and floor_view.camera_focus_active and floor_view.focused_game_object == "game:scratch_tickets", "The cabinet did not take over its fixture on the casino floor")
	run.drunk_level = 100
	app._refresh()
	await process_frame
	await process_frame
	var joint_effect: DrunkDistortionOverlay = app.room_focus_stage.get_node("FocusedDrunkDistortionOverlay")
	check(joint_effect.is_visible_in_tree() and joint_effect.ui_protected_rect_count() > 0, "The focused cabinet did not collect protected controls for its shared distortion pass")
	check(not floor_view.drunk_distortion_overlay.is_visible_in_tree() and not app.game_surface_canvas.drunk_distortion_overlay.is_visible_in_tree(), "The room and cabinet rendered separate distortion passes while focused")
	run.drunk_level = 0
	app._refresh()
	await process_frame
	await process_frame
	machine = run.current_environment.game_states.scratch_tickets
	check(machine.get("line") == "front", "Opening the cabinet did not join the line")
	app.continuous_environment_clock_enabled = true
	var start := run.suspicion_level()
	# The off-screen graphics worker simulates a foreground window for this clock test.
	app.set_application_pause_owner("focus_out", false)
	app.set_application_pause_owner("ticket-test", true)
	app._advance_run_game_clock(10)
	check(run.suspicion_level() == start, "Paused line charged Heat")
	app.set_application_pause_owner("ticket-test", false)
	app._advance_run_game_clock(1.25)
	check(run.suspicion_level() == start + 1, "Live cabinet did not advance autonomously: %s / %s / line %s" % [app.application_lifecycle_snapshot(), app.current_screen, machine.get("line")])
	var queue_view: Dictionary = app.game_surface_canvas.view_data
	check(queue_view.get("queue_heat", -1) == start + 1 and queue_view.get("alarm_tick_msec", -1) >= 0, "Cabinet display missed the queue Heat tick")
	check(queue_view.get("counter_attention", {}).get("suspicion", -1) == start + 1, "Counter attention missed the queue Heat tick")
	app.continuous_environment_clock_enabled = false
	check(app.save_service.save_run(run, app.autosave_slot_id) == OK and app.load_foundation_run(), "Cannot reload live line")
	run = app.run_state
	machine = run.current_environment.game_states.scratch_tickets
	check(app.current_screen == app.SCREEN_GAME and machine.line == "front" and is_equal_approx(float(machine.get("wait_fraction", -1)), 0.25), "Loading interrupted queue priority or fractional Heat: %s, %s, %s" % [app.current_screen, machine.get("line"), machine.get("wait_fraction")])
	await _capture("ticket-queue")
	check(floor_view.visible and app.room_focus_stage.object_id == "game:scratch_tickets", "Continue lost the cabinet's place on the floor")
	app._on_game_surface_action("scratch_wait", 0, false)
	check(floor_view.visible and app.room_focus_stage.object_id.is_empty() and not app.game_surface_canvas.visible, "Leaving the line did not release the room")
	var env := run.current_environment
	var paid_copy: Dictionary = game._roll_ticket(game._ticket_type("two_fer"), run.create_rng("shelf-proof"), 0, "framed-proof")
	paid_copy.payout = 24
	Trade.pocket(run, paid_copy)
	var id := str(paid_copy.copy_id)
	check(game.play_pocket_copy(run, id), "Packed ticket did not reach scratch counter")
	machine = env.game_states.scratch_tickets
	game._ensure_ticket_regions(machine.active_ticket)
	var ticket: Dictionary = machine.active_ticket
	var mask: Array = ticket.latex_mask
	var sample := mask.find(255)
	check(sample >= 0, "Missing scratchable samples")
	if sample >= 0:
		var rect: Rect2 = game.active_ticket_rect
		var pos := rect.position + Vector2((sample % int(ticket.scratch.mask_columns) + 0.5) / float(ticket.scratch.mask_columns), (sample / int(ticket.scratch.mask_columns) + 0.5) / float(ticket.scratch.mask_rows)) * rect.size
		game._scratch_segment(machine, pos, pos + Vector2(6, 2))
		check(Trade.condition(machine.active_ticket) == "Partly scratched", "Brush did not remove material")
		game._write_machine_state(env, machine, run)
		var service: MetaCollectionService = app.meta_collection_service
		Collection.remember(service.ticket_shelf(), id, machine.active_ticket)
		var prior_mask: Array = machine.active_ticket.latex_mask.duplicate()
		check(service.save() == OK, "Cannot save scratched shelf copy")
		service.load()
		check(service.ticket_shelf().copies[id].latex_mask == prior_mask, "Foil mask changed on disk")
	game.surface_action_command(game.SCRATCH_ALL_ACTION, 0, false, {}, run, env)
	game._resolve_reveal(run, env, run.create_rng(), true)
	var cash := run.bankroll
	for attempt in 2:
		var receipt := game.environment_action_command("scratch_ticket_clerk", game.REDEEM_ACTION_ID, run, env, run.create_rng())
		if receipt.get("result", {}).get("ok", false):
			GameModule.apply_result(run, receipt.result, run.create_rng())
	check(run.bankroll == cash + 24 and Trade.condition(Trade.owned(run)[id]) == "Paid $24", "Paid copy lost its stamp or redeemed twice: $%d to $%d, %s" % [cash, run.bankroll, Trade.condition(Trade.owned(run).get(id, {}))])
