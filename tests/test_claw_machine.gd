extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const Prizes := preload("res://scripts/games/claw_prizes.gd")
const Art := preload("res://scripts/games/claw_machine/claw_machine_art.gd")
const Motion := preload("res://scripts/games/claw_machine/claw_motion.gd")
const Variants := preload("res://scripts/games/claw_machine/claw_variants.gd")
const Cheats := preload("res://scripts/games/claw_machine/claw_cheats.gd")
var failures: Array[String] = []

# Exercise the established Gas Station security rules in a Games practice session.
class CashierPracticeHost extends FoundationMain:
	func _game_test_archetype() -> Dictionary:
		return library.environment_archetype("gas_station_casino")


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, fact: String) -> void:
	if not ok:
		failures.append(fact)
		push_error(fact)


func _run() -> void:
	var app = MAIN.instantiate()
	app.set_script(CashierPracticeHost)
	root.add_child(app)
	await process_frame
	app.continuous_environment_clock_enabled = false
	app.seed_input.text = "CABINET-ROW-11"
	app.environment_library_button.pressed.emit()
	app.main_menu_background._object_card.action_button.pressed.emit()
	check(app.environment_test_seed_input.placeholder_text == "CABINET-ROW-11" and app.environment_test_seed_input.text.is_empty(),
		"Environments inherits the Run Setup seed")
	app.environment_test_seed_input.text = "MY-PRACTICE"
	app.close_environment_test_menu()
	app.seed_input.text = "ANOTHER-RUN"
	app.environment_library_button.pressed.emit()
	app.main_menu_background._object_card.action_button.pressed.emit()
	check(app.environment_test_seed_input.text == "MY-PRACTICE", "Reopening Environments keeps a typed practice seed")
	app.close_environment_test_menu()
	app.game_library_button.pressed.emit()
	app.main_menu_background._object_card.action_button.pressed.emit()
	var tile: Button = app.game_test_menu.find_child("Launch_claw_machine", true, false)
	check(tile != null and app.game_test_menu.find_child("Launch_lucky_orbit",true,false) == null
		and app.game_test_menu.find_child("Launch_count_room_claw",true,false) == null,
		"All three cabinets share one Claw Machine cartridge")
	if tile != null:
		app.game_test_seed_input.text = "PRACTICE"
		if await _launch_practice(app, "claw_machine"):
			check(app.dev_game_test_mode, "The Games tile launches claw practice")
		if app.current_game != null:
			_check_room_game_pools(app.library)
			var run: RunState = app.run_state
			var variant := str(run.current_environment.game_states.claw_machine.variant)
			check(variant == Variants.LAST_STOP, "The PRACTICE seed generates Last Stop Claw")
			if variant == Variants.LAST_STOP:
				run.add_suspicion("test_cashier_attention",38,"behavior",true)
				_play(app, run)
			await _check_variants(app)
			await _check_variant_buttons(app)
			app.back_to_environment()
			app.close_game_test_menu()
			app.open_environment_test_menu()
			app.environment_test_seed_input.text = "CABINET-ROW-11"
			var room: Dictionary = app.start_environment_test_session()
			check(room.get("ok", false), "The seeded Corner Store opens for cabinet inspection: %s" % [room.get("errors", [])])
			if room.get("ok", false):
				var machine: Dictionary = app.run_state.current_environment.game_states.claw_machine
				var floor_art: Dictionary = app._interactable_object("game:claw_machine").get("visual_state", {})
				check(machine.variant == Variants.ORBIT and floor_art.get("variant") == machine.variant
					and floor_art.get("prizes", []).size() == machine.stock.size(),
					"The unopened scenario-floor cabinet shows the playable variant and its remaining stock")
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.queue_free()
	await process_frame
	print("Claw playtest assertions: ",failures)
	quit(0 if failures.is_empty() else 1)


func _check_room_game_pools(library: ContentLibrary) -> void:
	_check_punchline_cabinets(library)
	var venues := {
		"corner_store": [], "gas_station_casino": ["scratch_tickets", "pull_tabs"],
		"kitty_cat_lounge": ["roulette", "bar_dice"],
		"delta_queen": ["blackjack", "roulette"], "beach": [], "pawn_shop": [],
	}
	for venue: String in venues:
		var archetype := library.environment_archetype(venue)
		var examples := {}
		var two_cabinets := venue == "gas_station_casino"
		for number in range(1, 49):
			var seed_text := "CABINET-ROW-%d" % number
			var challenge := RunState.standard_challenge(seed_text)
			var rng := RngStream.new()
			rng.configure(number)
			var room := EnvironmentInstance.from_archetype(archetype, 0, rng, library, challenge)
			var scout := EnvironmentInstance.travel_preview_from_archetype(archetype, 2, rng.fork("another route"), library, challenge)
			check(scout.game_ids == room.game_ids, "Scouting and another arrival route agree for " + venue)
			if venue == "beach" and room.game_ids.has("claw_machine"):
				var run := RunState.new()
				run.start_new(seed_text)
				run.set_environment(room.to_dict())
				run.bankroll = 6
				var game := GameModuleRegistry.create_module(library.game("claw_machine"), library)
				game.enter(run, run.current_environment)
				_apply(game, run, run.current_environment, rng, "claw_play", {"surface_time_msec": 1100})
				check(run.bankroll == 1 and not RunTerminalEvaluator.evaluate_terminal(run, library).terminal,
					"The paid Beach drop remains playable below the cheapest fare")
			var cabinets := room.game_ids.duplicate()
			for required: String in venues[venue]:
				check(cabinets.has(required), "%s keeps %s" % [venue, required])
				cabinets.erase(required)
			check(cabinets.size() == (2 if two_cabinets else 1), venue + " fills its cabinet positions")
			var bindings: Dictionary = room.layout.get("slot_bindings", {})
			var taken := {}
			var allowed_mounts: Array = EnvironmentPlacement.CABINET_SLOTS[venue]
			for id: String in cabinets:
				var mount: String = bindings.get("game:" + id, {}).get("slot_id", "")
				check(allowed_mounts.has(mount) and not taken.has(mount), venue + " gives each game its own physical cabinet")
				taken[mount] = true
				examples[id] = true
			if venue == "gas_station_casino":
				var clerk_actions: Array = []
				for row: Dictionary in room.object_manifest.get("rows", []):
					if row.get("object_id") == "character:nell":
						clerk_actions = row.get("action_ids", [])
				check(clerk_actions.has("game:pull_tabs") and bindings.has("game:scratch_tickets"),
					"Nell sells Pull Tabs while the Scratch Tickets rack stays on the floor")
			if examples.size() == 4: break
		check(examples.size() == 4, "All four cabinets appear across seeds in " + venue)

	var store := library.environment_archetype("corner_store")
	var no_games := RunState.custom_challenge("content_groups", "CABINET-ROW-11", {"content_groups": ["scratch_tickets_pack"]})
	var rng := RngStream.new()
	var empty_room := EnvironmentInstance.travel_preview_from_archetype(store, 0, rng, library, no_games)
	var scout := RunState.new().travel_route_preview({}, store, empty_room, true)
	check(empty_room.game_ids.is_empty() and scout.game_ids.is_empty(), "A full scout respects disabled cabinet packs")


func _check_punchline_cabinets(library: ContentLibrary) -> void:
	var venue := library.environment_archetype("small_underground_casino")
	var generator := RunGenerator.new(library)
	var examples := {}
	# Standard runs covering a mixed row, a pair and a triple of each game.
	for number in [1, 2, 3, 12, 58]:
		var run := RunState.new()
		run.start_new("CABINET-ROW-%d" % number)
		var room := EnvironmentInstance.from_archetype_layer(venue, "casino", 0, run.create_rng("arrival"), library, run.challenge_config)
		var order: Array = room.layout.get("cabinet_order", [])
		var replay := EnvironmentInstance.from_archetype_layer(venue, "casino", 2, run.create_rng("another route"), library, run.challenge_config)
		check(replay.layout.get("cabinet_order") == order, "The same seed keeps the same Punchline cabinets across routes")
		var environment := room.to_dict()
		var states := generator._generated_game_states(run, environment, run.create_rng("games"))
		var remaining := order.duplicate()
		var playable := {}
		for row: Dictionary in EnvironmentInstance.active_object_manifest_rows(environment):
			if row.object_type != "game":
				continue
			var key := str(row.object_id).trim_prefix("game:")
			var state: Dictionary = states.get(key, {})
			check(row.action_ids.has(row.object_id) and not state.is_empty(), "Missing game action or state for " + key)
			for other: Dictionary in playable.values():
				check(not is_same(state, other), "Shared game state for " + key)
			playable[key] = state
			if key != "blackjack":
				var game_id := key.get_slice(":", 0)
				check(game_id in ["slot", "video_poker", "coin_pusher"], "Unexpected Punchline cabinet: " + game_id)
				remaining.erase(game_id)
		check(order.size() == 3 and remaining.is_empty() and playable.size() == 4 and playable.has("blackjack"),
			"The Punchline needs three playable cabinets and one blackjack table")
		examples[room.game_ids.size() - 1] = true
	check(examples.size() == 3, "Punchline seeds allow triples, pairs and three different games")


func _press_menu_button(app, node_name: String) -> bool:
	var button: Button = app.game_test_menu.find_child(node_name, true, false)
	if button == null or not button.is_visible_in_tree():
		check(false, "Missing practice menu button: " + node_name)
		return false
	button.pressed.emit()
	return true


func _launch_practice(app: FoundationMain, game_id: String) -> bool:
	if not _press_menu_button(app, "Launch_" + game_id):
		return false
	# The practice console may still be loading scripts when it accepts a press.
	var deadline := Time.get_ticks_msec() + 15000
	while app.current_game == null and Time.get_ticks_msec() < deadline:
		await process_frame
	var opened := app.current_game != null and app.current_game.get_id() == game_id
	check(opened, "The Games tile opens the selected cabinet: " + game_id)
	return opened


func _return_to_selector(app: FoundationMain) -> bool:
	app.back_to_environment()
	var deadline := Time.get_ticks_msec() + 15000
	while app.current_screen != FoundationMain.SCREEN_CRT and Time.get_ticks_msec() < deadline:
		await process_frame
	var ready := app.current_screen == FoundationMain.SCREEN_CRT and app.current_game == null and not app.game_exit_settle_active
	check(ready, "Leaving the cabinet returns to the Games selector after settlement")
	return ready


func _check_variant_buttons(app) -> void:
	app.game_test_seed_input.text = "PRACTICE"
	for choice in [
		["claw_machine", Variants.COUNT, "variant", Variants.COUNT],
		["video_poker", "double_deuces", "multi_hand_count", 2],
		["slot", "slot:6", "type_id", "buffalo"],
		["coin_pusher", "vault_drop", "variation_id", "vault_drop"],
	]:
		if not await _return_to_selector(app):
			return
		var game_id := str(choice[0])
		var id := str(choice[1])
		app.game_test_menu.generation_button.button_pressed = true
		app.game_test_menu.generation_button.pressed.emit()
		if not _press_menu_button(app,"Select_" + game_id): return
		if not _press_menu_button(app,"Variant_" + id.validate_node_name()): return
		check(app.current_game == null and app.game_test_menu.is_generation_open(),
			"Picking a cabinet changes Setup without starting a game")
		if not _press_menu_button(app,"SetupDone"): return
		if not await _launch_practice(app, game_id):
			return
		var key := str(app.current_game_state_key)
		var state: Dictionary = app.run_state.current_environment.game_states[key]
		check(state.get(choice[2]) == choice[3] and (game_id != "slot" or key == id),
			"The cabinet button selects the requested variant with the same seed: " + id)

	# Reopen Setup and clear just the claw override; the same seed goes back to Last Stop.
	if not await _return_to_selector(app):
		return
	app.game_test_menu.generation_button.button_pressed = true
	app.game_test_menu.generation_button.pressed.emit()
	if not _press_menu_button(app,"Select_claw_machine"): return
	var page := app.game_test_menu.find_child("MachineVariants", true, false).get_node("claw_machine") as Control
	var reset := page.get_node("UseSeed") as Button
	reset.pressed.emit()
	if not _press_menu_button(app, "SetupDone"):
		return
	if not await _launch_practice(app, "claw_machine"):
		return
	check(app.run_state.current_environment.game_states.claw_machine.variant == Variants.LAST_STOP,
		"Use seed restores the claw cartridge's seeded choice")


func _check_variants(app) -> void:
	var orbit_stock := []
	for seed_text: String in ["3", "1", "3"]:
		if not await _return_to_selector(app):
			return
		app.game_test_seed_input.text = seed_text
		if not await _launch_practice(app, "claw_machine"):
			return
		var game: GameModule = app.current_game
		if game == null or game.get_id() != "claw_machine":
			check(false,"The single cartridge launches every seeded cabinet")
			return
		var run: RunState = app.run_state
		var env: Dictionary = run.current_environment
		var m: Dictionary = env.game_states.claw_machine
		var id := str(m.variant)
		var expected := Variants.COUNT if seed_text == "1" else Variants.ORBIT
		check(id == expected and game.environment_object_state(run,env).visual_state.variant == expected,
			"The seed selects the same cabinet for play and room art")
		if id != expected: return
		if id == Variants.ORBIT:
			if not orbit_stock.is_empty():
				check(orbit_stock == m.stock,"Replaying the same seed reproduces the cabinet and prizes")
				return
			orbit_stock = m.stock.duplicate(true)
			_check_orbit_tracks(m)
		var rng := run.create_rng()
		check(m.stock.size() >= 5 and m.stock.size() <= 9,"The themed bed starts with five to nine prizes")
		var t := 18000
		if id == Variants.COUNT:
			var repeated := false
			var switched := false
			for h in 24:
				run.game_clock_minutes = 60*h
				var previous: bool = m.black_chute
				game.surface_state(run,env,{"surface_time_msec":t})
				var color: bool = m.black_chute
				if h > 0:
					repeated = repeated or color == previous
					switched = switched or color != previous
				run.game_clock_minutes += 59
				game.surface_state(run,env,{"surface_time_msec":t})
				check(m.black_chute == color,"The gate stays put within an hour")
				check(Art.chute_catches(Vector2(Variants.home(m)),Variants.home(m)), "The active inlet accepts a loose prize")
			check(repeated and switched,"Hourly roulette can repeat or change color")
			check(Art.chute_catches(Vector2(11,5),Variants.RIGHT) and not Art.chute_catches(Vector2(11,5),Variants.LEFT),
				"A loose prize at the far right wall can enter the black chute")
			check(Art.chute_catches(Vector2(1.5,4.2),Variants.LEFT) and Art.chute_catches(Vector2(9.7,4.4),Variants.RIGHT),
				"Loose prizes can enter the widened inside edge of either chute")
		game.resolve_with_context("claw_play",5,run,env,rng,{"surface_time_msec":t})
		check(int(m.due)-t == 15000,"Each cabinet gives fifteen seconds to aim")
		var impact_stock := Variants.posed_stock(m,t+Motion.CONTACT_MS)
		var prize: Dictionary = impact_stock[0]
		if id == Variants.ORBIT:
			var before := Variants.posed_stock(m,t)
			check(before[0].x != prize.x and before.back().x == impact_stock.back().x,
				"The wheel carries its prizes through descent while rim prizes stay put")
		m.x = prize.x
		m.y = prize.y
		m.lift_roll = 0
		m.rise_roll = 0
		m.carry_roll = 0
		var ui := {"surface_time_msec":t}
		game.resolve_with_context("claw_drop",5,run,env,rng,ui)
		check(m.held == 0 and not m.lift_slips,"Leading the contact position catches the visible item")
		if id == Variants.ORBIT:
			var contact := int(m.contact_time)
			var midway := roundi(lerpf(t,contact,0.5))
			var moving: Dictionary = Variants.posed_stock(m,midway)[0]
			var caught: Dictionary = Variants.posed_stock(m,m.due)[0]
			check(Motion.phase_progress(m,midway) < Art.CONTACT and moving.x != caught.x
				and is_equal_approx(Motion.phase_progress(m,contact),Art.CONTACT)
				and Vector2(caught.x,caught.y).is_equal_approx(Vector2(m.x,m.y)),
				"The orbiting prize moves through the descent and meets the fingers at contact")
		for stage in 2:
			if id == Variants.COUNT and stage == 1:
				var gate := Variants.home(m)
				var start := Variants.return_start(m)
				var time := int(m.started)+200
				var track := Variants.route(start,200.0/Variants.RETURN_MS,gate)
				for h in 24:
					run.game_clock_minutes += 60
					game.surface_state(run,env,{"surface_time_msec":time})
					if Variants.home(m) != gate: break
				check(Variants.home(m) != gate and Variants.return_start(m).is_equal_approx(track),
					"A new hourly color reroutes a carrying claw from its actual position")
			ui.surface_time_msec = m.due
			var result: Dictionary = game.resolve_with_context("claw_settle",5,run,env,rng,ui)
			GameModule.apply_result(run,result,rng)
		check(run.carries_item(Prizes.entry(prize.item).id) and Vector2i(m.x,m.y) == Variants.home(m),
			"The prize is delivered once at the active chute")


func _check_orbit_tracks(m: Dictionary) -> void:
	var ring_counts := {}
	var rotating := 0
	for prize: Dictionary in m.stock:
		if not prize.has("orbit"): continue
		var track := Variants.nearest_ring(prize.radius)
		check(is_equal_approx(prize.radius,track), "Every rotating prize starts on a marked ring")
		ring_counts[track] = int(ring_counts.get(track,0))+1
		rotating += 1
	check(rotating < m.stock.size() and ring_counts.size() == 3, "All three rings carry prizes with some stock on the rim")

	var period_ms := roundi(1000 * TAU / Variants.WHEEL_SPEED)
	for step in range(9):
		var pose := Variants.posed_stock(m,137+roundi(period_ms*step/8.0))
		for i in pose.size():
			var prize: Dictionary = m.stock[i]
			if not prize.has("orbit"): continue
			var local := (Vector2(pose[i].x,pose[i].y)-Variants.CENTER)/Variants.RADIUS
			check(is_equal_approx(local.length(), Variants.nearest_ring(prize.radius)),
				"The pickup point stays on its assigned ring through a full turn")

	var released := {}
	var impact := Variants.orbit_point(0.7,0.60)
	Variants.place(released,impact,m,3700)
	var resting := Variants.landing_point(m,impact)
	var dropped := m.duplicate(true)
	dropped.stock = [released]
	var pose := Variants.posed_stock(dropped,3700)
	check(is_equal_approx(released.radius,Variants.RING_RADII[1]) and
		Vector2(pose[0].x,pose[0].y).is_equal_approx(resting),
		"A displaced prize joins the nearest marked ring at its visible landing point")

	var old := m.duplicate(true)
	old.orbit_layout = 2
	old.stock[0].radius = 0.59
	var old_angle := float(old.stock[0].orbit)
	var stationary: Dictionary = old.stock.back().duplicate()
	old.phase = "lift"
	Variants.upgrade_orbit(old)
	check(old.stock[0].radius == 0.59, "An older saved pickup keeps its committed trajectory")
	old.phase = "idle"
	Variants.upgrade_orbit(old)
	check(is_equal_approx(old.stock[0].radius,Variants.RING_RADII[1]) and
		is_equal_approx(old.stock[0].orbit,old_angle) and old.stock.back() == stationary,
		"An idle older cabinet seats prizes on the closest ring at the same angle")


func _play(app, run: RunState) -> void:
	var game: GameModule = app.current_game
	var env: Dictionary = run.current_environment
	var m: Dictionary = env.game_states.claw_machine
	check(app.environment_canvas.visible and app.game_surface_canvas.visible and app.room_focus_stage.object_id=="game:claw_machine","The playable cabinet shares the focused room")
	check(app.environment_canvas.selected_object_id=="game:claw_machine" and app.environment_canvas.camera_focus_active,"The cabinet takes over its selected fixture through the room camera")
	var stock_before: int = m.stock.size()
	_check_stock(game, run)
	_check_queued_plays(game, run)
	var before := run.bankroll
	var turns := int(env.get("turns",0))
	app._on_game_surface_action("claw_play",-1)
	m = run.current_environment.game_states.claw_machine
	check(m.phase=="aim" and run.bankroll==before-5 and app.current_screen==app.SCREEN_GAME, "Paid drop remains on the live surface")
	check(Vector2(m.x,m.y) == Vector2(Art.HOME), "A fresh play starts over the chute")
	if m.phase!="aim": return
	var clock: int = app._environment_simulation_time_msec()
	var ui := {"surface_time_msec": clock}
	_check_countdown(game, run, env, clock)
	_check_tag(game, run, env, clock)
	_check_aim(game, run, env.duplicate(true), clock)
	_check_slips(game, run, clock)
	_check_chute_catches(game, run, clock)
	_check_lean(game, run, clock)
	var spot: Dictionary = m.stock[0]
	m.x = spot.x
	m.y = spot.y
	m.lift_roll = 0
	m.rise_roll = 0
	# This grip gives out on the way home unless the relay holds it.
	m.carry_roll = 99
	m.slip_roll = 38
	app._on_game_surface_action("claw_drop",-1)
	check(m.phase=="lift","Physical Drop starts the lift")
	var rng := run.create_rng()
	ui.surface_time_msec = int(m.contact_time) - 40
	check(not game.surface_action_command("claw_hold",-1,false,ui,run,env).get("direct_resolve",false) and run.suspicion_level()==38,"The relay is free until the claw has a prize")
	ui.surface_time_msec = int(m.contact_time) + 60
	# Hold while the camera is looking elsewhere.
	for shift in 400:
		if Cheats.Sight.clear_for(Cheats.eyes(run, env, m), ui.surface_time_msec, Cheats.RELAY, 3000) > 2700: break
		m.seed += 1
	_check_last_cash_relay(game, run, ui)
	_check_breaker(game, run, ui)
	var projected := run.suspicion_level() + int(game.surface_state(run,env,ui).relay_heat)
	_apply(game,run,env,rng,"claw_hold",ui)
	check(run.suspicion_level()==projected and Motion.relay_on(m),"Closing the relay charges the quoted Heat once")
	# This breaker outlasts the whole trip.
	m.relay.limit = 4000
	_settle(game,run,env,rng)
	check(m.phase=="carry" and int(m.held)>=0,"The relay carries on from the lift into the carry")
	check(int(run.current_environment.get("turns",0))==turns+1,"One paid play advances one world turn")
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var restored_m: Dictionary = restored.current_environment.game_states.claw_machine
	ui.surface_time_msec = Motion.moment(m,Art.ARRIVED) + 30
	for view: Dictionary in [m, restored_m]:
		check(view.phase=="carry" and not Motion.slips(view) and Cheats.gripped(view,ui.surface_time_msec), "The live relay keeps the prize over the chute, also after a save")
	check(not game.resolve_with_context("claw_settle",5,run,env,rng,ui).get("ok",false), "The claw waits over the chute until the relay opens")
	game.surface_action_command("claw_hold",-1,false,ui,run,env)
	game.surface_action_command("claw_hold",-1,false,ui,restored,restored.current_environment)
	check(run.suspicion_level()==projected and m.cheat_fx.grade=="clean", "Letting go over the chute is clean and costs nothing more")
	_check_chute_release(restored_m)
	_settle(game,run,env,rng)
	check(run.inventory.has(Prizes.entry(spot.item).id) and m.stock.size()==stock_before-1,"Chute delivery grants the visible run item once")
	var replay := game.resolve_with_context("claw_settle",5,run,env,rng,ui)
	check(not replay.get("ok",false),"Settled attempt rejects a duplicate award")
	m.watch = 2
	game.enter(run,env)
	check(int(m.watch)==2,"Returning to the cabinet keeps the camera on it")
	for clean in 2:
		_apply(game,run,env,rng,"claw_play",ui)
		check(Art.grip_closure(m.phase, 0) == 0, "The claw is open for aiming")
		m.x = 8.5
		m.y = 3.5
		m.lift_roll = 99
		_apply(game,run,env,rng,"claw_drop",ui)
		check(m.held == -1 and Art.grip_closure(m.phase, 0) == 0 and Art.grip_closure(m.phase, 1) == 1, "The fingers close on an empty grab")
		_settle(game,run,env,rng)
		check(m.phase == "carry" and m.held == -1 and int(m.watch) == 2-clean, "An empty pickup returns home before clean play completes")
		_check_chute_release(m)
		_settle(game,run,env,rng)
		check(m.phase == "idle" and Vector2(m.x,m.y) == Vector2(Art.HOME), "An empty carriage parks above the chute")
		check(Art.grip_closure(m.phase, 1) == 0, "The empty claw parks open")
		check(int(m.watch)==1-clean and run.suspicion_level()==projected,"Only completed clean plays count toward clearing attention")
	# Revisit the captured pre-delivery save to exercise the dangerous branch.
	var re: Dictionary = restored.current_environment
	_settle(game,restored,re,restored.create_rng())
	_apply(game,restored,re,rng,"claw_play",ui)
	restored_m.held = 0
	var threatened_prize: String = Prizes.entry(restored_m.stock[0].item).id
	restored_m.merge({"phase":"lift", "started":100, "contact_time":200, "due":1100, "lift_slips":false, "hold_chance":80}, true)
	restored.add_suspicion("test_heat", 90 - restored.suspicion_level(), "behavior", true)
	var warned := game.surface_state(restored,re,{"surface_time_msec":300})
	check(int(warned.shown_heat) + int(warned.relay_heat) >= 100,"The relay's price warns of police capture")
	_apply(game,restored,re,rng,"claw_hold",{"surface_time_msec":300})
	check(restored.is_terminal() and restored.suspicion_level()==100 and not restored.inventory.has(threatened_prize),"A cheat too many ends the run before delivery")


func _check_last_cash_relay(game: GameModule, source: RunState, ui: Dictionary) -> void:
	var run := RunState.new()
	run.from_dict(source.to_dict())
	var env := run.current_environment
	env.local_narrative_flags.erase("practice_session")
	env.local_narrative_flags.erase("environment_test_session")
	var m: Dictionary = env.game_states.claw_machine
	var prize: String = Prizes.entry(m.stock[m.held].item).id
	var stock: int = m.stock.size()
	# The $5 play left $1. Security takes it without making an arrest.
	run.bankroll = 1
	run.add_suspicion("cashier_attention", 12, "behavior", true)
	var rng := run.create_rng()
	var relay := game.resolve_with_context("claw_hold", 5, run, env, rng, ui)
	var applied := GameModule.apply_result(run, relay, rng)
	check(applied.get("ok", false) and not run.is_terminal() and run.bankroll == 0 and m.phase == "lift"
		and run.suspicion_level() >= 65 and run.suspicion_level() < 100, "A shakedown must not forfeit a paid Claw delivery")
	if run.is_terminal():
		return
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	env = restored.current_environment
	m = env.game_states.claw_machine
	check(not RunTerminalEvaluator.evaluate_terminal(restored, game.library).terminal and restored.bankroll == 0
		and m.phase == "lift" and m.held >= 0 and Prizes.entry(m.stock[m.held].item).id == prize
		and not restored.inventory.has(prize), "Continue keeps the unpaid prize in the claw")
	m.relay.limit = 4000
	_settle(game, restored, env, restored.create_rng())
	game.surface_action_command("claw_hold", -1, false, {"surface_time_msec": Motion.moment(m, Art.ARRIVED) + 30}, restored, env)
	_settle(game, restored, env, restored.create_rng())
	var replay := game.resolve_with_context("claw_settle", 5, restored, env, restored.create_rng())
	check(m.phase == "idle" and m.held == -1 and m.stock.size() == stock - 1 and restored.inventory.count(prize) == 1
		and not replay.get("ok", false) and restored.run_failure_reason == RunState.FAILURE_BANKROLL_ZERO,
		"Claw delivers once before the empty wallet ends the run")


# Holding on too long trips the breaker, which drops the prize and brings Heat.
func _check_breaker(game: GameModule, source: RunState, ui: Dictionary) -> void:
	var run := RunState.new()
	run.from_dict(source.to_dict())
	var env := run.current_environment
	var m: Dictionary = env.game_states.claw_machine
	var prize: String = Prizes.entry(m.stock[m.held].item).id
	var rng := run.create_rng()
	_apply(game, run, env, rng, "claw_hold", ui)
	m.relay.limit = 900
	var paid := run.suspicion_level()
	var late := {"surface_time_msec": Cheats.trips_at(m)}
	check(game.surface_needs_auto_tick(late, run, env) and game.surface_auto_action_command(late, run, env).get("action_id") == "claw_hold", "A full breaker trips without input")
	_apply(game, run, env, rng, "claw_hold", late)
	check(run.suspicion_level() > paid and int(m.watch) == 2 and Motion.slips(m), "The trip costs Heat, wakes the camera and drops the prize")
	_settle(game, run, env, rng)
	check(not run.inventory.has(prize) and m.held == -1, "The dropped prize stays in the machine")


func _check_lean(game: GameModule, source: RunState, clock: int) -> void:
	var run := RunState.new()
	run.from_dict(source.to_dict())
	var env := run.current_environment
	var m: Dictionary = env.game_states.claw_machine
	var near: Dictionary = m.stock[0]
	var far: Dictionary = m.stock[1]
	m.stock = [near, far]
	m.due = clock + 60000
	near.merge({"x":2.4, "y":4}, true)
	far.merge({"x":8, "y":2}, true)
	var rng := run.create_rng()
	for alarm in [false, true]:
		var at := clock if not alarm else clock + 4000
		while Cheats.Sight.clear_for(Cheats.eyes(run, env, m), at, Cheats.SHOULDER) < 1300: at += 50
		var heat := run.suspicion_level()
		var quote := int(game.surface_state(run, env, {"surface_time_msec":at}).lean_heat)
		var before := Vector2(far.x, far.y)
		game.surface_action_command("claw_rock", -1, false, {"surface_time_msec":at}, run, env)
		check(Cheats.leaning(m) and run.suspicion_level() == heat, "The lean starts before any Heat")
		var end := {"surface_time_msec":at + (Cheats.ALARM_MSEC if alarm else 1000)}
		var stop := game.surface_auto_action_command(end, run, env) if alarm else game.surface_action_command("claw_rock", -1, false, end, run, env)
		check(stop.get("action_id") == "claw_rock", "The lean ends by hand or by alarm")
		_apply(game, run, env, rng, "claw_rock", end)
		if alarm:
			check(m.phase == "idle" and Vector2(far.x, far.y) == before and run.suspicion_level() > heat + quote and int(m.watch) == 2, "The alarm ends the play, moves nothing and costs more Heat")
		else:
			check(m.phase == "aim" and m.stock == [far] and far.x < before.x and run.inventory.count(Prizes.entry(near.item).id) == 1 and run.suspicion_level() == heat + quote, "A lean slides one prize down the chute for the quoted Heat")


func _check_stock(game, run: RunState) -> void:
	for kind: String in Variants.CABINET_ORDER:
		var counts := {}
		for seed_number in range(1,21):
			var rng := RngStream.new()
			rng.configure(seed_number)
			var stock := Variants.stock_cabinet(kind,run,game.library,rng)
			var unique := {}
			for parcel: Dictionary in stock:
				var id: String = Prizes.entry(parcel.item).id
				unique[id] = true
				check(not run.carries_item(id) and game.library.item_enabled_for_challenge(id,run.challenge_config), "Prize is eligible")
			check(stock.size() == unique.size() and stock.size() >= 5 and stock.size() <= 9, "Each cabinet stocks five to nine distinct prizes")
			counts[stock.size()] = true
		check(counts.size() == 5, kind + " can roll every starting stock count")
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var previous: Dictionary = restored.current_environment
	var m: Dictionary = previous.game_states.claw_machine
	m.version = 1
	m.stock = [{"item":0,"x":3,"y":5,"turned":true},{"item":1,"x":6,"y":3,"turned":false}]
	m.stock[0].x = 5
	m.stock[0].y = 1
	m.held = 1
	m.phase = "carry"
	game.enter(restored,previous)
	check(m.stock.size()==2 and int(m.held)==1, "Existing paid carries keep their stock and held prize")
	m.phase = "idle"
	m.held = -1
	var moved: Dictionary = m.stock[0].duplicate()
	game.enter(restored,previous)
	var upgraded_count: int = m.stock.size()
	game.enter(restored,previous)
	check(upgraded_count==9 and m.stock.size()==upgraded_count and m.stock[0]==moved, "Old idle cabinets gain eligible new prizes up to capacity exactly once and preserve moved stock")
	var cells := {}
	for prize: Dictionary in m.stock:
		cells[Vector2i(prize.x,prize.y)] = true
	check(cells.size()==upgraded_count,"New prizes each get a free position")
	var version_two := previous.duplicate(true)
	var older: Dictionary = version_two.game_states.claw_machine
	older.version = 2
	older.stock = older.stock.filter(func(p): return int(p.item) < 7)
	var retained_count: int = older.stock.size()
	game.enter(restored,version_two)
	check(older.stock.size()==upgraded_count and older.stock[retained_count].item>=7, "Seven-prize saves append the new catalog without replenishing past wins")
	var keychain: Dictionary = m.stock[2]
	var rng := restored.create_rng()
	var ui := {"surface_time_msec":1000}
	_apply(game,restored,previous,rng,"claw_play",ui)
	m.x = keychain.x
	m.y = keychain.y
	m.lift_roll = 0
	m.rise_roll = 0
	m.carry_roll = 0
	_apply(game,restored,previous,rng,"claw_drop",ui)
	_settle(game,restored,previous,rng)
	_settle(game,restored,previous,rng)
	check(restored.carries_item("lucky_keychain") and m.stock.size()==upgraded_count-1, "A new prize travels through the chute into inventory")
	m.version = 4
	m.stock.clear()
	for i in 14:
		m.stock.append({"item":i, "x":1+i%7, "y":1+floori(i/7.0), "turned":i==13})
	m.held = 13
	m.phase = "carry"
	var committed: Array = m.stock.duplicate(true)
	game.enter(restored,previous)
	check(m.stock == committed and m.held == 13, "An oversized saved cabinet completes a paid grab on its original prize")
	m.phase = "idle"
	m.held = -1
	var preview: Dictionary = game.environment_object_state(restored,previous).visual_state
	check(m.stock == committed and preview.prizes.size() == 9, "The room previews the smaller bed without mutating a save")
	game.enter(restored,previous)
	check(m.stock.size() <= 9 and m.stock.has(committed.back()), "The idle cabinet retains an exposed prize when reducing old stock")
	m.stock.resize(2)
	game.enter(restored,previous)
	check(m.stock.size() == 2, "Re-entry never refills a depleted cabinet")


func _check_queued_plays(game, source: RunState) -> void:
	var run := RunState.new()
	run.from_dict(source.to_dict())
	run.bankroll = 16
	var env := run.current_environment
	var m: Dictionary = env.game_states.claw_machine
	var ui := {"surface_time_msec":1000}
	var rng := run.create_rng()
	_apply(game,run,env,rng,"claw_play",ui)
	var first_deadline := int(m.due)
	game.surface_action_command("claw_play",-1,false,ui,run,env)
	check(int(m.get("queued_plays",0)) == 1 and int(m.due) == first_deadline, "Adding a play preserves the current aim and timer")
	_apply(game,run,env,rng,"claw_drop",ui)
	game.surface_action_command("claw_play",-1,false,ui,run,env)
	game.surface_action_command("claw_play",-1,false,ui,run,env)
	check(run.bankroll == 11 and m.queued_plays == 2 and m.attempt == 1,
		"Coin presses during a drop queue only affordable future plays without charging or rerolling")
	var saved := RunState.new()
	saved.from_dict(run.to_dict())
	env = saved.current_environment
	m = env.game_states.claw_machine
	rng = saved.create_rng()
	for attempt in [2,3]:
		_settle(game,saved,env,rng)
		_settle(game,saved,env,rng)
		ui.surface_time_msec += 20000
		check(m.phase == "idle" and game.surface_needs_auto_tick(ui,saved,env), "A queued play waits for the empty carriage to park")
		var auto: Dictionary = game.surface_auto_action_command(ui,saved,env)
		check(auto.get("action_id") == "claw_play", "The queue starts the next ordinary paid play")
		_apply(game,saved,env,rng,auto.get("action_id",""),ui)
		check(m.phase == "aim" and m.attempt == attempt and m.queued_plays == 3-attempt
			and saved.bankroll == 16-5*attempt and int(m.due) == int(ui.surface_time_msec)+game.AIM_TIME_MSEC
			and Vector2(m.x,m.y) == Vector2(Variants.home(m)), "Each queued play gets one fee, a fresh timer and control at the chute")
		_apply(game,saved,env,rng,"claw_drop",ui)
	_settle(game,saved,env,rng)
	_settle(game,saved,env,rng)
	check(m.phase == "idle" and not game.surface_auto_action_command(ui,saved,env).has("action_id"), "The cabinet stops after the last requested play")
	env = run.current_environment
	m = env.game_states.claw_machine
	game.request_exit(env)
	_apply(game,run,env,run.create_rng(),"claw_forfeit",ui)
	check(int(m.get("queued_plays",0)) == 0 and run.bankroll == 11, "Forfeiting cancels all unstarted plays for free")


func _check_chute_release(m: Dictionary) -> void:
	var opening := Art.grip_closure(m.phase, lerpf(Art.ARRIVED, 1.0, 0.5))
	check(Art.grip_closure(m.phase, Art.ARRIVED) == 1 and opening > 0 and opening < 1 and Art.grip_closure(m.phase, 1) == 0,
		"The returning claw reaches the chute clasped, then opens over it")


func _check_slips(game, run: RunState, clock: int) -> void:
	for case_name in ["lift", "carry", "off_center", "weak_centered"]:
		var copy := RunState.new()
		copy.from_dict(run.to_dict())
		var env: Dictionary = copy.current_environment
		var m: Dictionary = env.game_states.claw_machine
		var p: Dictionary = m.stock[0]
		var stage := "carry" if case_name == "carry" else "lift"
		var weak: bool = case_name in ["off_center", "weak_centered"]
		m.stock = [p, m.stock[1]]
		p.x = 4 if weak else 6
		p.y = 5 if weak else 2
		m.stock[1].x = 3
		m.stock[1].y = 5 if case_name == "weak_centered" else 4
		var before_drop: Array = m.stock.duplicate(true)
		m.x = p.x
		if case_name == "off_center": m.x += 0.2
		m.y = p.y
		m.lift_roll = 99 if case_name == "weak_centered" else 0
		m.rise_roll = 99 if case_name == "lift" else 0
		m.carry_roll = 99
		m.slip_roll = 38
		var cash := copy.bankroll
		var size_before: int = m.stock.size()
		var rng := copy.create_rng()
		_apply(game, copy, env, rng, "claw_drop", {"surface_time_msec":clock})
		check(m.held == 0 and m.stock == before_drop, "Drop starts the pickup at the prize's original spot: " + case_name)
		if stage == "carry": _settle(game,copy,env,rng)
		check(m.phase == stage, "Slip belongs to the " + stage + " phase")
		var landing: Vector2i = game.surface_state(copy,env,{"surface_time_msec":m.started}).slip_cell
		check(landing != Vector2i.ZERO, "The visible fall has a landing position")
		if weak:
			var neighbor: Dictionary = m.stock[1]
			check(landing.distance_squared_to(Vector2i(p.x, p.y)) == 1 and landing != Vector2i(neighbor.x, neighbor.y), "A weak grip drops the prize into an open neighboring spot")
			if case_name == "off_center":
				check(landing == Vector2i(3,5), "An open spot toward the chute receives the weak pickup")
		var saved := RunState.new()
		saved.from_dict(copy.to_dict())
		var resumed: Dictionary = saved.current_environment
		var flight: Dictionary = resumed.game_states.claw_machine
		var parcel: Dictionary = flight.stock[0]
		check(game.surface_state(saved,resumed,{"surface_time_msec":flight.started}).slip_cell == landing, "Reload preserves the " + stage + " slip")
		var after_slip := Art.ARRIVED if stage == "carry" else 1.0
		check(Art.grip_closure(flight.phase, after_slip) == 1, "A prize slipping during " + stage + " leaves the fingers clasped until the chute")
		_settle(game,saved,resumed,saved.create_rng())
		if stage == "lift":
			check(flight.phase == "carry" and flight.held == -1 and Vector2i(parcel.x,parcel.y) == landing, "The claw travels home empty after the prize lands")
			_settle(game,saved,resumed,saved.create_rng())
		check(flight.phase == "idle" and flight.held == -1 and parcel.turned and Vector2i(parcel.x,parcel.y) == landing, "The dropped prize settles in its drawn position and exposes its grip")
		check(flight.stock.size() == size_before and saved.bankroll == cash and not saved.carries_item(Prizes.ALL[int(parcel.item)].id), "A slip ends the paid play once and leaves the prize available")
		check(not game.resolve_with_context("claw_settle",5,saved,resumed,rng,{"surface_time_msec":clock}).get("ok",false), "A completed slip rejects a second settlement")


func _check_chute_catches(game: GameModule, run: RunState, clock: int) -> void:
	for stage: String in ["edge", "carry", "outside"]:
		var copy := RunState.new()
		copy.from_dict(run.to_dict())
		var env: Dictionary = copy.current_environment
		var m: Dictionary = env.game_states.claw_machine
		var p: Dictionary = m.stock[0]
		m.stock = [p]
		p.x = 6 if stage == "carry" else 2
		p.y = 5 if stage == "edge" else 3
		m.x = float(p.x) + (0.0 if stage == "carry" else 0.2)
		m.y = p.y
		m.lift_roll = 0
		m.rise_roll = 0
		m.carry_roll = 99
		m.slip_roll = 73
		var rng := copy.create_rng()
		var cash := copy.bankroll
		var ui := {"surface_time_msec":clock}
		_apply(game,copy,env,rng,"claw_drop",ui)
		if stage == "carry": _settle(game,copy,env,rng)
		var through := stage != "outside"
		check((game.surface_state(copy,env,ui).slip_cell == Art.HOME) == through, "Only a loose prize landing at the mouth goes down the chute: " + stage)
		_settle(game,copy,env,rng)
		var prize_id: String = Prizes.entry(p.item).id
		check(copy.carries_item(prize_id) == through and m.stock.is_empty() == through, "The drawn landing decides the inventory award: " + stage)
		if stage != "carry":
			check(m.phase == "carry" and m.held == -1 and not game.resolve_with_context("claw_play",5,copy,env,rng,ui).get("ok",false), "The returning claw cannot start another paid play")
			var saved := RunState.new()
			saved.from_dict(copy.to_dict())
			copy = saved
			env = copy.current_environment
			m = env.game_states.claw_machine
			_settle(game,copy,env,copy.create_rng())
		check(m.phase == "idle" and Vector2(m.x,m.y) == Vector2(Art.HOME) and copy.bankroll == cash, "The carriage parks after a single paid attempt")
		check(copy.inventory.count(prize_id) == int(through) and not game.resolve_with_context("claw_settle",5,copy,env,rng,ui).get("ok",false), "Save and settlement preserve exactly one award for a chute catch")


func _check_countdown(game, run: RunState, env: Dictionary, now: int) -> void:
	var fork := env.duplicate(true)
	var m: Dictionary = fork.game_states.claw_machine
	var paid_deadline := int(m.due)
	var start: Dictionary = game.surface_state(run, fork, {"surface_time_msec":now})
	check(paid_deadline > now and int(start.countdown_seconds) == 15, "Paying starts the cabinet countdown before any movement")
	var later := {"surface_time_msec":now + 2500}
	check(game.surface_needs_auto_tick(later,run,fork), "A stationary claw refreshes its clock")
	var tick: Dictionary = game.surface_auto_action_command(later,run,fork)
	check(int(tick.surface_state_patch.countdown_seconds) < int(start.countdown_seconds), "The display counts down without input")
	var copy := RunState.new()
	copy.from_dict(run.to_dict())
	check(int(copy.current_environment.game_states.claw_machine.due) == paid_deadline, "Saving and restoring a paid round preserves its deadline")
	m.prompt = "claw_forfeit"
	var expired := {"surface_time_msec":paid_deadline + 1}
	var drop: Dictionary = game.surface_auto_action_command(expired,run,fork)
	check(game.surface_needs_auto_tick(expired,run,fork) and drop.get("action_id") == "claw_drop", "Waiting at the exit prompt still triggers the automatic drop")
	var result: Dictionary = game.resolve_with_context("claw_drop",5,run,fork,run.create_rng(),expired)
	check(result.get("ok",false) and m.phase == "lift" and m.prompt == "", "Expiry resolves the paid drop without player confirmation")
	m.phase = "aim"
	m.due = 0
	game.surface_state(run,fork,later)
	var repaired := int(m.due)
	game.surface_state(run,fork,{"surface_time_msec":int(later.surface_time_msec)+500})
	check(repaired > int(later.surface_time_msec) and int(m.due) == repaired, "Legacy untimed rounds get one deadline which survives refresh")


func _check_tag(game, run: RunState, env: Dictionary, now: int) -> void:
	var fork := env.duplicate(true)
	var m: Dictionary = fork.game_states.claw_machine
	var ui := {"surface_time_msec":now}
	var viewer := RunState.new()
	viewer.add_item("tab_detector")
	viewer.set_active_item("tab_detector")
	check(not game.surface_state(viewer,fork,ui).show_grip_markers, "Ordinary inventory leaves prize centers unmarked")
	for glasses in ["xray_glasses", "cheap_sunglasses", "jazz_drummer_glasses"]:
		viewer.add_item(glasses)
		check(game.surface_state(viewer,fork,ui).show_grip_markers, "Carrying %s reveals the prize centers" % glasses)
		viewer.remove_item(glasses)
		check(not game.surface_state(viewer,fork,ui).show_grip_markers, "Removing the last pair hides the prize centers")
	for i in m.stock.size():
		var prize: Dictionary = m.stock[i]
		m.x = prize.x + 0.15
		m.y = prize.y
		var target := Art.prize_under_hook(m.stock, Vector2(m.x,m.y))
		check(target == i, "Hover identifies the prize body before a perfect grip")
		game.surface_action_command("claw_inspect",-1,false,ui,run,fork)
		check(str(m.message).contains(game.library.item(Prizes.ALL[int(prize.item)].id).display_name), "Inspecting the tag describes the prize under the claw")
	m.stock = [m.stock[0]]
	m.stock[0].x = 9
	m.stock[0].y = 5
	m.x = 1.0
	m.y = 1.0
	game.surface_action_command("claw_prize",0,false,ui,run,fork)
	check(Art.prize_under_hook(m.stock, Vector2(m.x,m.y)) == -1, "Inspecting a different prize leaves a tag over empty bed clear")


func _check_aim(game, run: RunState, env: Dictionary, clock: int) -> void:
	var m: Dictionary = env.game_states.claw_machine
	game.stick_bounds = Rect2(0, 0, 100, 100)
	var start := Vector2(m.x, m.y)
	var ui := {"surface_time_msec":clock}
	game.surface_pointer_command("claw_stick", -1, "begin", Vector2(79, 21), ui, run, env)
	check(Vector2(m.x, m.y) == start, "Joystick contact starts motion at the current position")
	ui.surface_time_msec += 160
	var frame: Dictionary = game.surface_realtime_state_patch(run, env, ui, {})
	var moved: Vector2 = frame.gantry - start
	check(moved.x > 0 and moved.x < 1 and moved.y < 0 and is_equal_approx(moved.x, -moved.y), "A held diagonal stick moves through fractional positions on both axes")
	game.surface_pointer_command("claw_stick", -1, "end", Vector2(79, 21), ui, run, env)
	ui.surface_time_msec += 160
	check(game.surface_realtime_state_patch(run, env, ui, {}).gantry == frame.gantry, "Release preserves the exact position between stops")
	game.surface_pointer_command("claw_stick", -1, "begin", Vector2(61, 50), ui, run, env)
	ui.surface_time_msec += 160
	game.surface_pointer_command("claw_stick", -1, "end", Vector2(61, 50), ui, run, env)
	check(m.x > frame.gantry.x and m.x - frame.gantry.x < moved.x, "A light push provides fine control")
	game.surface_action_command("claw_dir", 0, false, ui, run, env)
	ui.surface_time_msec += 70
	game.surface_action_command("claw_dir_up", 0, false, ui, run, env)
	var stopped := Vector2(m.x, m.y)
	ui.surface_time_msec += 1000
	check(game.surface_realtime_state_patch(run, env, ui, {}).gantry == stopped and stopped.x < frame.gantry.x, "Arrow release also stops fractional travel")
	var disturbed: Dictionary = frame
	check(Vector2(disturbed.swing).x < 0 and Vector2(disturbed.swing).y > 0, "Cable lags diagonal acceleration on both axes")
	# Compare stationary precision after the suspended head settles.
	Motion.reset(m,int(ui.surface_time_msec))
	var prize: Dictionary = m.stock[0]
	# This precision check uses the map's known lift/carry ratings.
	prize.item = Prizes.key_for("roadside_map")
	prize.x = 5
	prize.y = 3
	m.stock = [prize]
	prize.turned = true
	for offset: Vector2 in [Vector2(0.05, 0.08), Vector2(0.11, 0), Vector2(0.14, 0), Vector2(0, 0.23), Vector2(0.09, 0.15), Vector2(0.4, 0)]:
		var fork := env.duplicate(true)
		var test_m: Dictionary = fork.game_states.claw_machine
		test_m.x = prize.x + offset.x
		test_m.y = prize.y + offset.y
		test_m.lift_roll = 81 if offset == Vector2(0.05,0.08) else 45
		test_m.rise_roll = 95 if offset == Vector2(0.05,0.08) else 0
		game.resolve_with_context("claw_drop", 5, run, fork, run.create_rng(), ui)
		if offset == Vector2(0.4, 0):
			check(test_m.held == -1 and test_m.stock == m.stock, "Dropping clear of a grip leaves the bed untouched")
		else:
			var holds := offset in [Vector2(0.05, 0.08), Vector2(0.11, 0)]
			check(test_m.held == 0 and (not test_m.lift_slips) == holds, "A centered catch holds more reliably than a grazing pickup: " + str(offset))
	# The suspended head overshoots the stopped trolley.
	var swinging := env.duplicate(true)
	var machine: Dictionary = swinging.game_states.claw_machine
	machine.stock = [prize.duplicate()]
	machine.x = 4.0 - 0.45*game.TRAVEL_SPEED
	machine.y = 3.0
	var t := int(ui.surface_time_msec)
	Motion.reset(machine,t)
	game.surface_action_command("claw_dir",1,false,{"surface_time_msec":t},run,swinging)
	game.surface_action_command("claw_dir_up",1,false,{"surface_time_msec":t+450},run,swinging)
	var aligned := swinging.duplicate(true)
	var leading: Dictionary = aligned.game_states.claw_machine
	Motion.begin_drop(leading)
	var contact := Vector2(leading.x,leading.y)+Motion.drop_offset(leading,Art.CONTACT)
	for attempt: Dictionary in [swinging,aligned]:
		var crane: Dictionary = attempt.game_states.claw_machine
		crane.stock[0].x = contact.x if attempt == aligned else crane.x
		crane.stock[0].y = 3.0
		crane.lift_roll = 77
		crane.rise_roll = 0
		game.resolve_with_context("claw_drop",5,run,attempt,run.create_rng(),{"surface_time_msec":t+450})
	check((machine.held < 0 or machine.lift_slips) and leading.held == 0 and not leading.lift_slips,
		"The actual descending head decides which grip holds when the trolley stops")
	var cutoff_env := env.duplicate(true)
	var cutoff: Dictionary = cutoff_env.game_states.claw_machine
	cutoff.x = 5.0
	cutoff.due = int(ui.surface_time_msec) + 50
	game.surface_action_command("claw_dir", 1, false, ui, run, cutoff_env)
	ui.surface_time_msec += 1500
	game.resolve_with_context("claw_drop", 5, run, cutoff_env, run.create_rng(), ui)
	check(cutoff.x > 5.0 and cutoff.x < 5.5, "Automatic drops lock the claw at the deadline even on a late frame")


func _settle(game: GameModule, run: RunState, env: Dictionary, rng: RngStream) -> void:
	_apply(game,run,env,rng,"claw_settle",{"surface_time_msec": int(env.game_states.claw_machine.due)+1})


func _apply(game: GameModule, run: RunState, env: Dictionary, rng: RngStream, action: String, ui: Dictionary) -> void:
	var result := game.resolve_with_context(action,5,run,env,rng,ui)
	check(result.get("ok",false),"Accepted action "+action)
	if result.get("ok",false): GameModule.apply_result(run,result,rng)
