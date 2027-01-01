extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const NightBusSelector := preload("res://scripts/ui/night_bus_selector.gd")
const SLOT_STATE := preload("res://scripts/games/slots/slot_machine_state.gd")
const SCENARIO_SCHEMA := preload("res://scripts/core/scenarios/scenario_sequence_schema.gd")
const OFFERS := preload("res://scripts/core/characters/character_offer_model.gd")
const Escort := preload("res://scripts/ui/rourke/escort.gd")
const TrickStage := preload("res://scripts/ui/rourke/trick_stage.gd")
const DESTINATION := "gas_station_casino"
const TRAVEL_SAVE_PREFIX := "TRAVEL_SAVE "
const ROURKE_ASSISTS := {
	"ace": "marked_cards", "tabs": "xray_glasses", "peek": "coolers_cufflinks",
	"die": "weighted_keyring", "swap": "foil_sleeve",
}


class CabinetEntryHost extends FoundationMain:
	var deferred_travel_clock_minutes := 0

	func _prepare_detached_travel_clock(candidate: RunState, route: Dictionary, minutes: int, frame_boundary: Signal = Signal()) -> Dictionary:
		if not frame_boundary.is_null():
			deferred_travel_clock_minutes = minutes
		return await super._prepare_detached_travel_clock(candidate, route, minutes, frame_boundary)

	func _should_stage_cabinet_open() -> bool:
		return true

	func _travel_prewarm_module_paths(environment: Dictionary) -> Array[String]:
		var paths := super._travel_prewarm_module_paths(environment)
		paths.erase(SCRATCH_TICKETS_MODULE_PATH)
		paths.erase("res://scripts/games/pull_tabs.gd")
		return paths

	func _request_game_module_script_prewarm(game_ids: Array = []) -> void:
		super._request_game_module_script_prewarm(game_ids)
		game_module_script_prewarm_requests.erase(GameModuleRegistryScript.SLOT_MODULE_PATH)
		game_module_script_prewarm_requests.erase(SCRATCH_TICKETS_MODULE_PATH)
		game_module_script_prewarm_requests.erase("res://scripts/games/pull_tabs.gd")


class ContinueHost extends CabinetEntryHost:
	func _should_stage_player_continue() -> bool:
		return true


# Longer descriptions keep the travel scale when the route clears the roof.
func _check_route_switch_scale() -> String:
	var framing := preload("res://scripts/ui/city/route_framing.gd")
	var roof := Vector3(-150, -65, 0)
	var route := PackedVector3Array([Vector3(-160, -80, 0), roof, Vector3(160, 80, 0)])
	var plain := framing.fit(route, roof, Basis.IDENTITY, Vector2(1200, 600), 100, 0, 38, [], Vector2.ZERO)
	var detailed := framing.fit(route, roof, Basis.IDENTITY, Vector2(1200, 600), 100, 240, 38, [], Vector2.ZERO)
	if plain.is_empty() or detailed.is_empty() or not is_equal_approx(plain.span, detailed.span):
		return "Switching to the more detailed destination unnecessarily widened the route."
	return ""


func _check_walking_arrival() -> String:
	var timeline := preload("res://scripts/ui/travel_arrival_timeline.gd")
	var catalog := preload("res://scripts/ui/travel_presentation_catalog.gd")
	var receipt := {"presentation_key": catalog.STANDARD_KEY, "effective_destination_archetype_id": "motel",
		"travel_method_kind": "walk"}
	var scene := catalog.profile(receipt)
	var handoff := timeline.sample(timeline.CITY_WALK_HANDOFF_SECONDS, "walk", scene.motion)
	if handoff.phase != "walk_transit" or not handoff.player_moving or not handoff.player_visible \
			or handoff.vehicle_visible or handoff.player_side_facing <= 0.0:
		return "The city handoff must show the player already walking in from the curb."
	for mode in ["walk", "taxi", "bus"]:
		receipt["travel_method_kind"] = mode
		scene = catalog.profile(receipt)
		var at_door := timeline.sample(timeline.DOOR_REACH_SECONDS, mode, scene.motion)
		var entering := timeline.sample(lerpf(timeline.ENTER_SECONDS, timeline.ENTRY_INSIDE_SECONDS, 0.5), mode, scene.motion)
		if at_door.phase != "destination_open" or not entering.player_in_entrance or not entering.player_facing_away \
				or entering.player_scale >= at_door.player_scale or entering.destination_door_open <= 0.0:
			return "The final walk must open the destination door and carry the player inside it."
	return ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var app = MAIN.instantiate()
	if arguments.is_empty():
		app.set_script(CabinetEntryHost)
	else:
		app.set_script(ContinueHost)
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.user_settings.coach_tips_enabled = false
	app.autosave_slot_id = "test_travel"
	var failure: String
	if arguments.is_empty():
		failure = _check_route_switch_scale()
		if failure.is_empty():
			failure = _check_walking_arrival()
		if failure.is_empty():
			failure = _check_resident_movement(app)
		if failure.is_empty():
			failure = await _check_practice_exit(app)
		if failure.is_empty():
			failure = await _check_rourke_practice(app)
		if failure.is_empty():
			failure = _check_expired_scenario_reentry(app)
		if failure.is_empty():
			failure = _check_delivery_retry(app.library)
		if failure.is_empty():
			# Choose the Web viewport policy before the first trip. Subsequent
			# rides reuse the same city, including after a skipped departure.
			app.world_map_nodes_layer.share_ride_view = true
			failure = await _check_roadside_map_scout(app)
		if failure.is_empty():
			failure = await _check_map_button_midnight_travel(app, true)
		if failure.is_empty():
			failure = await _check_map_button_midnight_travel(app, false)
		if failure.is_empty():
			failure = await _check_rafi_ride(app)
		if failure.is_empty():
			failure = _check_first_night_fare(app)
		if failure.is_empty():
			failure = await _check_grand_casino_door_travel(app)
		if failure.is_empty():
			failure = _check_rourke_warning(app)
		if failure.is_empty():
			failure = await _check_rourke_summons(app)
		if failure.is_empty():
			failure = await _check_environment_real_run_starts(app)
		if failure.is_empty():
			failure = await _play_and_save(app)
		if failure.is_empty():
			process_frame.connect(_unexpected_frame_after_exit, CONNECT_ONE_SHOT)
			app.exit_game()
			return
	elif arguments.size() == 2 and arguments[0] == "--continue":
		failure = await _continue(app, Marshalls.base64_to_utf8(arguments[1]))
	else:
		failure = "Expected the travel writer or its cold Continue phase."
	var city_path := ""
	if failure.is_empty() and ClassDB.class_exists(&"Camera3D"):
		city_path = app.world_map_nodes_layer.MODEL
	# Let the loader finish before scene deletion joins its thread.
	app.script_prewarm_stopping = true
	var prewarm: Thread = app.script_prewarm_thread
	while prewarm != null and prewarm.is_alive():
		await process_frame
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.queue_free()
	await process_frame
	await process_frame
	if not city_path.is_empty() and ResourceLoader.load_threaded_get_status(city_path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		failure = "Leaving the restored room left the city model request unclaimed."
	if not failure.is_empty():
		push_error(failure)
	quit(0 if failure.is_empty() else 1)


func _unexpected_frame_after_exit() -> void:
	push_error("Normal quit did not exit after Save.")
	quit(1)


func _check_resident_movement(app) -> String:
	app.open_environment_test_menu()
	app.environment_test_seed_input.text = "NIGHT-PASSENGERS"
	app.environment_test_menu.stops.get_node("bar").pressed.emit()
	app._environment_test_select_id(app.environment_test_scenario_option, "__none")
	var started: Dictionary = app.start_environment_test_session()
	if not started.get("ok", false):
		return "Could not open the Bar for the resident movement check."
	var canvas: PixelSceneCanvas = app.environment_canvas
	var patron := "character:dot"
	if not canvas.settled_person_objects_cache.has(patron) or not canvas.person_transit_ids.is_empty():
		return "Opening the Bar sent established residents to Leave."
	var room: Dictionary = app._environment_view_snapshot()
	var awaiting_catalog := room.duplicate(true)
	awaiting_catalog["interactable_objects"] = []
	canvas.render_environment_snapshot(awaiting_catalog)
	if not canvas.person_transit_ids.is_empty():
		return "A pending interaction catalog made Bar residents depart."
	canvas.render_environment_snapshot(room)
	if not canvas.person_transit_ids.is_empty():
		return "Restoring interactions made Bar residents walk in again."

	# Exercise the same projection boundary with one actual membership change.
	var absent := room.duplicate(true)
	var member_id: String = canvas.settled_person_objects_cache[patron].manifest_object_id
	absent.object_manifest.rows = absent.object_manifest.rows.filter(func(row): return row.instance_object_id != member_id)
	absent.interactable_objects = absent.interactable_objects.filter(func(record): return record.object_id != patron)
	canvas.render_environment_snapshot(absent)
	if canvas.person_transit_ids != [patron] or canvas.person_transits[patron].kind != "departure":
		return "Removing Dot from the room roster should animate only her departure."
	canvas.actor_route_time += 30.0
	canvas._advance_person_transits()
	canvas.render_environment_snapshot(room)
	if canvas.person_transit_ids != [patron] or canvas.person_transits[patron].kind != "arrival":
		return "Adding Dot to the room roster should animate only her arrival."
	app.return_to_main_menu()
	return ""


func _check_practice_exit(app) -> String:
	app.environment_library_button.pressed.emit()
	app.main_menu_background._object_card.action_button.pressed.emit()
	await process_frame
	var bus = app.environment_test_menu
	if app.start_screen.is_visible_in_tree() or bus.timetable.is_visible_in_tree() or bus.booth.is_visible_in_tree():
		return "The platform should open with its fixtures closed and the title scene parked."
	await _click_station_fixture(bus.timetable_hit)
	var route_stop: Button = bus.stops.get_node("small_underground_casino")
	for turn in ceili(bus.stops.get_child_count() / float(bus.PER_PAGE)):
		if route_stop.is_visible_in_tree():
			break
		await _click_station_fixture(bus.next_stops)
	if not route_stop.is_visible_in_tree():
		return "The station timetable never reached the Punchline."
	await _click_station_fixture(route_stop)
	if not bus.timetable.is_visible_in_tree() or app._environment_test_selected_id(app.environment_test_archetype_option) != "small_underground_casino":
		return "Choosing a venue should keep its photographs and scenarios on the board."
	var club_photo: Texture2D = bus.room_photo.texture
	await _click_station_fixture(bus.scenario_list.get_node("punchline_high_stakes_night"))
	if app._environment_test_selected_id(app.environment_test_layer_option) != "casino" or app._environment_test_selected_id(app.environment_test_scenario_option) != "punchline_high_stakes_night":
		return "Selecting High-Stakes Night should punch the ticket for its Hidden Casino floor."
	if club_photo == null or bus.exterior_photo.texture == null or bus.room_photo.texture == null or bus.room_photo.texture == club_photo:
		return "Selecting a different arrival area should show its room photograph."
	await _click_station_fixture(bus.scenario_list.get_node("__none"))
	await _click_station_fixture(bus.to_bus)
	if not bus.boarding.is_visible_in_tree():
		return "Taking the ticket should lead to the waiting bus."
	await _click_station_fixture(bus.booth_hit)
	await _click_station_fixture(bus.log_tabs[3])
	if not app.environment_test_seed_input.is_visible_in_tree():
		return "The dispatcher's seed page could not be edited."
	app.environment_test_seed_input.text = "LEAVE-HOTSPOT"
	var floor_model: OptionButton = app.environment_test_layer_option
	var arrow: Button = bus.wheels[floor_model].get_node("Next")
	for turn in floor_model.item_count:
		if app._environment_test_selected_id(floor_model) == "back_room":
			break
		await _click_station_fixture(arrow)
	if app._environment_test_selected_id(floor_model) != "back_room":
		return "The ticket window could not set the starting area for a base-room visit."
	await _click_station_fixture(bus.step_back)
	if bus.booth.is_visible_in_tree() or not bus.boarding.is_visible_in_tree():
		return "Stepping away from the ticket window should return to the platform."
	bus.reduced_motion = true
	await _click_station_fixture(bus.boarding)
	if app.run_state == null or app.run_state.current_environment.get("current_layer_id") != "back_room":
		return "Could not start Crew Back Room practice."
	await process_frame
	var canvas: PixelSceneCanvas = app.environment_canvas
	var door := canvas.global_rect_for_object("travel:leave")
	if not door.has_area():
		return "The Crew Back Room is missing its practice exit hotspot."
	_click_at(door.get_center(), true)
	await process_frame
	if not bus.is_visible_in_tree():
		return "Double-clicking the Crew Back Room exit failed to reopen the environment selector."
	if not route_stop.button_pressed or app._environment_test_selected_id(app.environment_test_layer_option) != "back_room" or app._environment_test_selected_id(app.environment_test_scenario_option) != "__none" or app.environment_test_seed_input.text != "LEAVE-HOTSPOT":
		return "Night Bus lost the booked trip when the player used Leave."
	app.environment_test_back_button.pressed.emit()
	if not app.run_screen.is_visible_in_tree():
		return "Resuming from the station should restore the practice room."
	app.return_to_main_menu()
	return ""


func _check_rourke_practice(app: FoundationMain) -> String:
	var profile := app.profile_inventory.to_dict().duplicate(true)
	if not app.start_game_test_session("blackjack", "rourke_duel").get("ok", false):
		return "Could not start Rourke practice at the console."
	var run := app.run_state
	var status := run.run_status
	var wallet := [run.bankroll, run.grand_casino_chips]
	var tells := ["deck_stack", "", "hole_swap", ""]
	for hand in range(5):
		app._on_game_surface_action("blackjack_deal", 0)
		var dealt := app.current_game.surface_state(run, run.current_environment)
		if not dealt.get("boss_duel_active", false) or (hand < tells.size() and dealt.get("boss_tell_id") != tells[hand]):
			return "Rourke practice lost the expected tell on hand %d." % (hand + 1)
		# Advance past the deal before standing, including on natural blackjacks.
		app.game_surface_canvas.surface_presentation_clock_msec += 10000
		app._on_game_surface_action("blackjack_stand", 0)
		for _frame in range(24):
			if app._rourke_resolution.is_empty() and not app.deferred_embedded_refresh_pending:
				break
			await process_frame
		if run.grand_casino_duel_status().get("hand_index") != hand + 1:
			return "Rourke practice failed to settle hand %d." % (hand + 1)
	var duel := run.grand_casino_duel_status()
	if duel.get("status") != "complete" or str(duel.get("outcome", "")).is_empty():
		return "Five practice hands did not produce a duel outcome."
	if run.run_status != status or run.narrative_flags.has("grand_casino_duel_outcome") \
			or not app.terminal_game_result_presentation.is_empty() or app.current_screen != FoundationMain.SCREEN_GAME:
		return "Rourke practice reached a run ending."
	if [run.bankroll, run.grand_casino_chips] != wallet or app.profile_inventory.to_dict() != profile:
		return "Rourke practice changed the wallet, profile or run history."
	app._on_game_surface_action("blackjack_deal", 0)
	if not run.grand_casino_duel_active() or run.grand_casino_duel_status().get("hand_index") != 0 \
			or app.current_game.surface_state(run, run.current_environment).get("boss_tell_id") != tells[0]:
		return "Deal did not restart practice with a fresh stacked shoe."
	app.back_to_environment()
	if app.current_game != null or app.current_screen != FoundationMain.SCREEN_CRT:
		return "Leaving Rourke practice during a hand failed to return to the console."
	var failure := _check_endless_rush(app)
	if not failure.is_empty():
		return failure
	if app.run_state != null or app.profile_inventory.to_dict() != profile:
		return "Endless Rush started a run or changed the profile."
	app.close_game_test_menu()
	return ""


func _check_endless_rush(app: FoundationMain) -> String:
	var previous_seed := app.game_test_seed_input.text
	app.game_test_seed_input.text = "RUSH-PRACTICE"
	var started := app.practice.start_endless_rush()
	app.game_test_seed_input.text = previous_seed
	if not started or app.practice.rush == null:
		return "The console could not start Endless Rush."
	var rush = app.practice.rush
	if app.game_audio.rush_music_owner != rush.rush_audio or not rush.rush_audio.playing:
		return "Endless Rush should take over the console music on the first deal."
	app.game_audio.update_music()
	if not rush.rush_audio.playing:
		return "A room refresh interrupted the Rush track."
	var unseen := TrickStage.TRICKS.keys()
	var previous := ""
	# Win a full pack and the opening game of the next one.
	var wins := unseen.size() + 1
	for i in wins:
		if app.run_state != null:
			return "Endless Rush created a run during practice."
		if rush.game == null or not rush.result.is_empty() or rush.trick == previous:
			return "Endless Rush stopped or repeated a game after %d wins." % i
		if i < wins - 1:
			if rush.trick not in unseen:
				return "Endless Rush repeated %s before dealing every game." % rush.trick
			unseen.erase(rush.trick)
		previous = rush.trick
		if not _play_rourke_board(rush) or rush.streak != i + 1:
			return "Endless Rush did not count a win on %s." % previous
		rush._process(2.0)
	# Wait for a playable decision before letting the clock run out.
	if rush.game == null or not rush.result.is_empty():
		return "Endless Rush stopped after the second pack began."
	for _step in 600:
		if not rush.game.choices().is_empty():
			break
		rush.game.advance(1.0 / 30.0)
	rush.game.tick(50.0)
	rush._process(2.0)
	if rush.result != "miss" or rush.streak != wins or rush.best != wins:
		return "One miss should end Endless Rush and keep the completed streak."
	rush.restart()
	if rush.game == null or not rush.result.is_empty() or rush.streak != 0 or rush.best != wins:
		return "Restarting Endless Rush should clear the streak and keep the session best."
	app.close_game_test_menu()
	if app.game_audio.rush_music_owner != null or rush.rush_audio.playing:
		return "Leaving a live Rush game should return the music to the console."
	if app.practice.rush != null or app.current_screen != FoundationMain.SCREEN_CRT:
		return "Leaving Endless Rush failed to return to the console."
	return ""


func _click_station_fixture(fixture: Control) -> void:
	_click_at(fixture.get_global_rect().get_center())
	await process_frame


func _click_at(point: Vector2, double_click: bool = false) -> void:
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.double_click = pressed and double_click
		click.position = point
		click.global_position = point
		root.push_input(click, true)


func _play_and_save(app) -> String:
	var travel_failure := await _travel(app)
	if not travel_failure.is_empty():
		return travel_failure
	if not ResourceLoader.has_cached(GameModuleRegistry.SLOT_MODULE_PATH):
		return "Travel must warm Slot before the player can open the room's cabinet."
	for game_id in ["scratch_tickets", "pull_tabs"]:
		var opening_failure := await _check_staged_cabinet_entry(app, game_id)
		if not opening_failure.is_empty():
			return opening_failure
	if not app.activate_interactable_object("game:slot") or app.current_game == null:
		return "The seeded arrival has no playable Slot cabinet."
	var run: RunState = app.run_state
	var machine_key: String = app.current_game_state_key
	var before := SLOT_STATE.read_machine(run.current_environment, machine_key)
	var cash_before := run.bankroll
	app._on_game_surface_action("slot_bet", 0, false)
	app._on_game_surface_action("slot_auto_toggle", 0, false)
	var automatic := SLOT_STATE.read_machine(run.current_environment, machine_key)
	var due := int(automatic.get("slot_autoplay_next_msec", 0))
	run.bankroll = int(SLOT_STATE.BET_OPTIONS[0]["total_credits"])
	var command: Dictionary = app.current_game.surface_auto_action_command(
		{"surface_time_msec": due}, run, run.current_environment)
	app.table_commands.apply_surface_command(command)
	if app.pending_wager_confirm_action_id != "spin":
		return "Autoplay did not ask before risking the last cash."
	run.bankroll = cash_before
	app.confirm_pending_wager_action()
	var declined := SLOT_STATE.read_machine(run.current_environment, machine_key)
	if not app.pending_wager_confirm_action_id.is_empty() or run.bankroll != cash_before \
			or int(declined.get("spin_count", 0)) != int(before.get("spin_count", 0)):
		return "A stale autoplay quote spent money or started a spin."
	app._on_game_surface_action("slot_spin", 0, false)
	if not app.pending_wager_confirm_action_id.is_empty():
		app.confirm_pending_wager_action()
	await process_frame
	var after := SLOT_STATE.read_machine(run.current_environment, machine_key)
	var stake := int(after.get("coin_in", 0)) - int(before.get("coin_in", 0))
	var payout := int(after.get("coin_out", 0)) - int(before.get("coin_out", 0))
	if not app.last_game_result.get("ok", false) or stake != int(SLOT_STATE.BET_OPTIONS[0]["total_credits"]) \
			or payout < 0 or run.bankroll != cash_before - stake + payout \
			or int(after.get("spin_count", 0)) != int(before.get("spin_count", 0)) + 1:
		return "The paid Slot round did not settle exactly once."

	app.back_to_environment()
	if app.current_game != null:
		return "The settled Slot round did not return to the venue floor."
	var settled := _resume_state(run, machine_key).duplicate(true)
	var settled_minute := run.game_clock_minutes
	var rejected: Dictionary = app._travel_to("back_alley", "Home", {"enabled": false}, true)
	if rejected.get("ok", false) or app.run_state != run or app.current_game != null \
			or run.game_clock_minutes != settled_minute or _resume_state(run, machine_key) != settled:
		return "A closed return route changed the venue, wallet, time or settled Slot round."
	var generation: int = app.autosave_completed_generation
	app.open_run_menu()
	app.save_run_from_menu()
	if not OS.has_feature("web"):
		var manual_generation: int = app.autosave_dirty_generation
		if not app._run_menu_is_visible() or app._desktop_manual_save_generation != manual_generation \
				or app.autosave_completed_generation >= manual_generation:
			return "Desktop Save should keep the menu open until its new generation is confirmed."
		app.save_run_from_menu()
		if app.autosave_dirty_generation != manual_generation:
			return "A repeated Save started a second manual generation."
		var deadline := Time.get_ticks_msec() + 10000
		while app._desktop_manual_save_generation > 0 and Time.get_ticks_msec() < deadline:
			await process_frame
		if app._run_menu_is_visible():
			return "Desktop Save did not confirm and close the run menu."
	if app.autosave_completed_generation <= generation or not app.save_service.last_save_outcome.get("ok", false):
		return "The run menu did not complete a new Save."
	var expected := JSON.stringify(_resume_state(run, machine_key))
	print(TRAVEL_SAVE_PREFIX + Marshalls.utf8_to_base64(expected))
	return ""


func _check_staged_cabinet_entry(app, game_id: String) -> String:
	var cabinet := "game:%s" % game_id
	var module_path: String = app.library.game(game_id).get("module_path", "")
	var run: RunState = app.run_state
	var bankroll := run.bankroll
	var clock := run.game_clock_minutes
	app.environment_canvas.object_focused.emit(cabinet)
	await process_frame
	var preview: Dictionary = app._game_entry_preview(game_id)
	if not bool(preview.get("ok", false)) or ResourceLoader.has_cached(module_path):
		return "Inspecting %s must show its actions without loading the playable cabinet." % game_id
	app.environment_canvas.object_activated.emit(cabinet)
	if app._pending_cabinet_open.is_empty() or app.current_game != null or app.open_world_map():
		return "A cold cabinet opening must keep the run on the room floor and own room input."
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	root.push_input(cancel)
	if not app._pending_cabinet_open.is_empty() or app.current_game != null:
		return "Cancel must discard the pending cabinet opening."
	app.environment_canvas.object_activated.emit(cabinet)
	if app._pending_cabinet_open.is_empty():
		return "The canceled opening must accept another room activation."
	for frame in range(32):
		if app._pending_cabinet_open.is_empty():
			break
		if app.run_state != run or run.bankroll != bankroll or run.game_clock_minutes != clock:
			return "Cabinet preparation must keep the room and run intact."
		if app.current_game != null:
			if not app._pending_cabinet_open.has("presentation_stage") or app.current_game.get_id() != game_id or app.open_world_map():
				return "A staged cabinet presentation must own the selected game and keep room input blocked."
		await process_frame
	if app.current_game == null or app.current_game.get_id() != game_id or app.current_game_state_key != game_id:
		return "Cabinet preparation must enter the original physical cabinet."
	app.back_to_environment()
	return ""


func _continue(app, expected: String) -> String:
	var snapshot: Variant = JSON.parse_string(expected)
	if not snapshot is Dictionary or str(snapshot.get("machine_key", "")).is_empty():
		return "Cold Continue did not receive a valid saved-state snapshot."
	app.autosave_loadable_available = app.save_service.has_run(app.autosave_slot_id)
	if not app.start_or_continue_primary(true) or not app._player_continue_staged:
		return "Cold Continue did not start staged restoration."
	app.new_run_button.pressed.emit()
	app.main_menu_background._object_card.action_button.pressed.emit()
	if app._pending_player_start.is_valid():
		return "Continue accepted another title request during restoration."
	for frame in range(240):
		if app._player_continue_staged:
			if app.run_state != null or app.run_screen.visible:
				return "Continue published the run before its restoration finished."
		if app.run_state != null and app._player_start_presentation_stage < 0:
			break
		await process_frame
	if app.run_state == null:
		return "The new process could not Continue the saved run."
	if app.save_service.last_load_result().get("outcome") != SaveService.LOAD_OUTCOME_PRIMARY:
		return "Cold Continue did not load the primary save."
	var run: RunState = app.run_state
	if app.travel_presentation_active or run.travel_journey_receipt.get("receipt_pending", true):
		return "Cold Continue replayed an acknowledged trip."
	var restored := JSON.stringify(_resume_state(run, str(snapshot["machine_key"])))
	if restored != expected:
		return "Cold Continue changed the saved location or settlement.\nExpected: %s\nRestored: %s" % [expected, restored]
	if ResourceLoader.has_cached(GameModuleRegistry.SLOT_MODULE_PATH):
		return "Continuing a room with an idle Slot must leave its playable cabinet unloaded."
	return await _check_staged_cabinet_entry(app, "slot")


func _resume_state(run: RunState, machine_key: String) -> Dictionary:
	var machine := SLOT_STATE.read_machine(run.current_environment, machine_key)
	return {
		"seed": run.seed_text,
		"node": run.current_world_node_id(),
		"venue": run.current_environment.get("id"),
		"travel_count": run.environment_travel_count(),
		"journey_id": run.travel_journey_receipt.get("journey_id"),
		"cash": run.bankroll,
		"chips": run.grand_casino_chips,
		"items": run.inventory,
		"machine_key": machine_key,
		"spins": int(machine.get("spin_count", -1)),
		"coin_in": int(machine.get("coin_in", -1)),
		"coin_out": int(machine.get("coin_out", -1)),
	}


class DeliveryRun extends RunState:
	var reject_publication := false

	func prepare_current_environment_object_membership_for_publication() -> Dictionary:
		if reject_publication:
			return {"ok": false, "errors": ["Room unavailable"]}
		return super.prepare_current_environment_object_membership_for_publication()


func _check_delivery_retry(library: ContentLibrary) -> String:
	var run := DeliveryRun.new()
	run.start_new("PLAYTEST-CATALOG-01", {"modifiers": {"home_archetype_id": "back_alley"}})
	run.begin_act(1)
	var generator := RunGenerator.new(library)
	generator.next_environment(run)
	if not generator.travel_environment_result(run, "motel", true).ok:
		return "Could not reach the motel for a delivery."
	if not run.delivery_begin_package({"initial_cargo_state": "carried", "deadline_actions": 24}).ok:
		return "Could not accept a package at the motel."
	run.reject_publication = true
	if run.delivery_apply_physical_action("stash", "store").ok or run.inventory.count("crew_package") != 1:
		return "A rejected stash lost the carried package."
	run.reject_publication = false
	if not run.delivery_apply_physical_action("stash", "store").ok or run.inventory.has("crew_package"):
		return "The motel could not accept the package on retry."
	return ""


func _check_expired_scenario_reentry(app) -> String:
	if not app.start_foundation_run("PLAYTEST-CATALOG-01", {"modifiers": {"home_archetype_id": "back_alley"}}, false):
		return "Could not start the motel reentry run."
	var run: RunState = app.run_state
	var generator: RunGenerator = app.generator
	var source := run.current_world_node_id()
	var visit := generator.travel_environment_result(run, "motel", true)
	if not visit.get("ok", false):
		return "Could not establish the first motel visit: %s." % str(visit.get("errors", []))
	var retained_definition := run._seeded_scenario_definition_for_node_readonly("motel")
	var candidate := run.detached_world_travel_candidate()
	if retained_definition.is_empty() or not is_same(retained_definition, candidate._seeded_scenario_definition_for_node_readonly("motel")):
		return "The travel candidate failed to retain the immutable motel definition."
	var replacement := retained_definition.duplicate(true)
	replacement.erase(ScenarioEngine.VALIDATED_SEQUENCE_MARKER)
	replacement["display_name"] = "Candidate-only motel situation"
	if not candidate.seed_scenario_for_node("motel", replacement) \
			or candidate._seeded_scenario_definition_for_node_readonly("motel").get("display_name") != replacement["display_name"] \
			or not is_same(retained_definition, run._seeded_scenario_definition_for_node_readonly("motel")):
		return "Replacing a detached town seed altered the departing run."
	var unvalidated := candidate._seeded_scenario_definition_for_node_readonly("motel")
	candidate.remember_seeded_scenario_validation("motel")
	if unvalidated.has(ScenarioEngine.VALIDATED_SEQUENCE_MARKER) \
			or not candidate._seeded_scenario_definition_for_node_readonly("motel").get(ScenarioEngine.VALIDATED_SEQUENCE_MARKER, false):
		return "Stamping a town seed changed a definition already held by another reader."
	var sequence := SCENARIO_SCHEMA.sequence(run.seeded_scenario_definition_for_node("motel"))
	var expiry: Dictionary = sequence.get("expiry", {})
	if expiry.get("policy", "") not in ["cleanup", "fail"]:
		return "The motel fixture needs an expiring scenario: %s." % str(expiry)
	var expired := run.scenario_sequence_apply_expiry_boundary(str(expiry["boundary"]), int(expiry["after"]))
	if not expired.get("ok", false) or not expired.get("expired", false):
		return "The motel scenario did not expire through its authored boundary: %s." % str(expired.get("errors", []))
	var departure := generator.travel_environment_result(run, source, true)
	if not departure.get("ok", false):
		return "Could not leave the expired motel: %s." % str(departure.get("errors", []))
	var reentry := generator.travel_environment_result(run, "motel", true)
	if not reentry.get("ok", false) or run.current_world_node_id() != "motel":
		return "A completed motel scenario blocked the return trip: %s." % str(reentry.get("errors", []))
	if run.current_environment.get("scenario_sequence_state", {}).get("status") != "cleaned":
		return "Motel reentry did not preserve the completed scenario."
	return ""


func _check_first_night_fare(app) -> String:
	var seed := "FIRST-NIGHT-ACE-17"
	var config: Dictionary = app.library.challenge_config_for(TutorialFlow.CHALLENGE_ID, seed)
	if not app.start_foundation_run(seed, config, false):
		return "Could not start First Night for the Grand fare."
	var run: RunState = app.run_state
	if not app.generator.travel_environment_result(run, TutorialFlow.UNDERGROUND_CASINO_ID, true).get("ok", false):
		return "Could not prepare the Underground for the invitation."
	run.narrative_flags[TutorialFlow.INVITATION_FLAG] = true
	run.add_next_archetypes([TutorialFlow.GRAND_CASINO_ID])
	var route: Dictionary = app.generator.world_route_for_target(run, TutorialFlow.GRAND_CASINO_ID)
	var status := run.travel_route_status(route)
	if status.cost != 5 or status.get("regular_cost", 0) <= status.cost \
			or status.regular_cost != RunState.TravelRoutes._regular_route_cost(run, route):
		return "The Grand invitation lost its discount or the usual fare."
	if not app.start_foundation_run("ORDINARY-FARE", {}, false) or app.run_state.travel_route_status(route).has("regular_cost"):
		return "An ordinary trip displayed a tutorial discount."
	return ""


func _check_grand_casino_door_travel(app) -> String:
	if not app.start_foundation_run("AGENCY-CASINO-DOOR", {"modifiers": {"home_archetype_id": "back_alley"}}, false):
		return "Could not start the Grand Casino door run."
	var run: RunState = app.run_state
	var floor_id := RunState.GRAND_CASINO_ARCHETYPE_ID
	if not app.generator.travel_environment_result(run, floor_id, true).get("ok", false):
		return "Could not prepare the Grand Casino floor."
	run.bankroll = 250
	app._refresh()
	var destinations := [RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID, floor_id, RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID]
	for hop in destinations.size():
		var destination: String = destinations[hop]
		var stage_travel := hop == 1
		app.travel_transition_force_web_runtime_for_test = stage_travel
		var quote: Dictionary = app._travel_choice(destination)
		if not quote.get("enabled", false) or not quote.get("local_casino_room", false):
			return "The casino door is missing or locked for %s." % destination
		var room_id := str(run.current_environment.get("id", ""))
		var money := run.bankroll
		var clock := run.game_clock_minutes
		var fare := int(quote.get("cost", 0))
		app.environment_canvas.object_activated.emit("travel:" + destination)
		if (stage_travel and not app._player_map_travel_staged) \
				or (not stage_travel and app._player_map_travel_thread == null) \
				or str(run.current_environment.get("id", "")) != room_id \
				or run.bankroll != money or run.game_clock_minutes != clock:
			return "The casino door committed before detached preparation for %s." % destination
		var deadline := Time.get_ticks_msec() + 15000
		while app.travel_transition_active and Time.get_ticks_msec() < deadline:
			await process_frame
		if app.travel_transition_active or app.run_state != run or run.current_world_node_id() != floor_id \
				or run.current_environment.get("archetype_id") != destination \
				or run.bankroll != money - fare \
				or run.game_clock_minutes != clock + int(quote.get("travel_minutes", 0)):
			return "The casino door failed its room, fare, or clock settlement for %s." % destination
		app.back_to_environment()

	# Reject the trip even if the invalid candidate has advanced its own clock.
	var original_floor: Dictionary = run.grand_casino_room_states.get(floor_id, {})
	run.grand_casino_room_states[floor_id] = {"archetype_id": RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID}
	var source_id := str(run.current_environment.get("id", ""))
	var source_cash := run.bankroll
	var source_clock := run.game_clock_minutes
	var source_rng := run.rng_state
	app.travel_transition_force_web_runtime_for_test = true
	app.environment_canvas.object_activated.emit("travel:" + floor_id)
	if not app._player_map_travel_staged:
		return "The rejection check did not prepare the damaged casino room."
	var rejection_deadline := Time.get_ticks_msec() + 15000
	while app._player_map_travel_staged and Time.get_ticks_msec() < rejection_deadline:
		await process_frame
	app.travel_transition_force_web_runtime_for_test = false
	run.grand_casino_room_states[floor_id] = original_floor
	if app._player_map_travel_staged or app.travel_transition_active or app.run_state != run \
			or run.current_environment.get("id") != source_id or run.bankroll != source_cash \
			or run.game_clock_minutes != source_clock or run.rng_state != source_rng:
		return "A rejected casino door changed the live room, money, clock, or RNG."
	return ""


func _check_rourke_warning(app: FoundationMain) -> String:
	if not app.start_foundation_run("ROURKE-WARNING", {}, false):
		return "Could not start the Rourke warning run."
	var run := app.run_state
	var warning := app.library.event("pit_boss_heat_warning")
	var context := {"trigger": "heat_threshold", "threshold": warning.trigger.level}
	var in_person := []
	for room in [RunState.GRAND_CASINO_ARCHETYPE_ID, "corner_store"]:
		if not app.generator.travel_environment_result(run, room, true).get("ok", false):
			return "Could not visit %s for the warning." % room
		run.rourke_current_room = RunState.GRAND_CASINO_ARCHETYPE_ID
		if not run.enqueue_triggered_event(warning.id, "heat_threshold", context, app._triggered_entry_overrides(warning)):
			return "Could not queue the warning."
		if room == RunState.GRAND_CASINO_ARCHETYPE_ID:
			app._refresh_talk_dock()
			var speaker: Dictionary = app.talk_dock.entry.get("speaker", {})
			if not speaker.get("environment_actor", false) or speaker.get("voice_line_key") != "heat_warning" \
					or speaker.get("presentation") != "animated_character_model":
				return "Rourke did not give the warning in person on his own floor."
			in_person = app.talk_dock.option.choices
			run.rourke_current_room = RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID
		app._refresh_talk_dock()
		var note: Dictionary = app.talk_dock.entry.get("speaker", {})
		if note.get("environment_actor", true) or note.get("role") != "pit_boss" or note.get("voice_line_key") != "matchbook_heat" \
				or str(note.get("behavior", "")).is_empty() or str(note.get("voice_line", "")).is_empty():
			return "Rourke did not send a signed matchbook to %s." % room
		var replies: Array = app.talk_dock.option.choices
		if replies.is_empty() or replies.size() != in_person.size():
			return "Rourke's note in %s changed the number of replies." % room
		for i in replies.size():
			var reply: Dictionary = replies[i]
			var spoken: Dictionary = in_person[i]
			# The bluff's chance and both outcomes are part of its consequences.
			if reply.id != spoken.id or reply.consequences != spoken.consequences or reply.check != spoken.check:
				return "Rourke's note in %s changed the terms of %s." % [room, spoken.id]
			if reply.label == spoken.label or reply.text == spoken.text:
				return "Rourke's note in %s kept a face-to-face reply for %s." % [room, spoken.id]
		var abandoned: Array = app.talk_queue.pending_talk_entries()
		if abandoned.size() != 1 or abandoned[0].speaker.voice_line_key != note.voice_line_key:
			return "Leaving %s did not preserve the unanswered matchbook." % room
		app._refresh_talk_dock()
	return ""


func _check_rourke_summons(app) -> String:
	app.user_settings.reduce_motion = false
	if not app.start_foundation_run("ROURKE-SUMMONS", {}, false):
		return "Could not start the Rourke summons run."
	var run: RunState = app.run_state
	var library: ContentLibrary = app.library
	var high_limit := library.environment_archetype(RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID)
	var room := EnvironmentInstance.from_archetype(high_limit, 2, run.create_rng("summons_room"), library)
	if not run.set_environment(room.to_dict()).get("ok", false):
		return "Could not set up the Grand Casino High-Limit room."
	# Leave Mina speaking and a floor interruption waiting when Rourke calls.
	var probe := library.event("blackjack_counter_probe")
	var context := {"trigger": "table_approach", "game_id": "blackjack", "hands_played": 4}
	if not run.enqueue_triggered_event(probe.id, "table_approach", context, app._triggered_entry_overrides(probe), run.current_environment) \
			or not run.enqueue_triggered_event("eye_in_the_sky", "event", {"turns": 4}):
		return "Could not queue the public table conversations."
	app._refresh_talk_dock()
	if not app.talk_dock.conversation_active or app.talk_dock.entry.event_id != probe.id:
		return "Mina could not approach a public blackjack table."
	for item in ROURKE_ASSISTS.values():
		run.add_item(item)
	run.add_suspicion("rourke_summons_fixture", 95)
	if not run.evaluate_environment_objective_state().get("showdown_pending", false):
		return "Could not trigger the Rourke summons."
	if not app.generator.enter_grand_casino_room_result(run, RunState.GRAND_CASINO_ARCHETYPE_ID).get("ok", false):
		return "Could not bring the pending summons into the Grand Casino main room."
	app._refresh()
	await process_frame
	await process_frame
	var overlay_state: Dictionary = app.current_overlay_state_snapshot()
	if not overlay_state.get("event_choice_popup_blocking", false) or app.pending_event_choice_popup_snapshot.get("dismissible", true):
		return "The pending Rourke summons did not open as a mandatory notice."
	var controls: Array[Control] = app._event_choice_focus_controls()
	if controls.size() != 1 or not controls[0] is Button or controls[0].get_meta("choice_id", "") != "enter_back_room" or not controls[0].has_focus():
		return "The Rourke summons did not focus the inventory check."
	var follow := controls[0] as Button
	var cash := run.bankroll
	follow.release_focus()
	app._on_environment_object_focused("travel:leave")
	if not follow.has_focus() or app.activate_interactable_object("travel:leave"):
		return "Trying to focus or activate Leave bypassed the Rourke summons."
	if not app._route_topmost_modal_cancel() or not follow.has_focus() or not app._event_choice_popup_is_visible():
		return "Cancel closed the mandatory Rourke summons."
	follow.pressed.emit()
	for frame in range(60):
		if not app.event_choice_resolution_pending:
			break
		await process_frame
	var showdown: Dictionary = app.run_state.grand_casino_showdown_status()
	if app.event_choice_resolution_pending or showdown.get("step") != RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK or run.bankroll != cash:
		return "The summons failed to open the inventory check without moving cash."
	return await _check_rourke_showdown(app)


func _check_rourke_showdown(app) -> String:
	var run: RunState = app.run_state
	var start := _rourke_choice_button(app, "play_challenge")
	if start == null or _rourke_choice_button(app, "pass_challenge") == null:
		return "The walk did not offer the games or let the player skip them."
	start.pressed.emit()
	app.events.drain_event_response_before_exit()
	var lineup := Escort.lineup(run)
	for trick in ROURKE_ASSISTS:
		if trick not in lineup or not run.carries_item(ROURKE_ASSISTS[trick]):
			return "The walk lost the item or matching game for %s." % trick
	if not run.narrative_flags.get("grand_casino_showdown_timing", {}).is_empty():
		return "The drop-off spent a trick."
	for i in 4:
		if not await _win_rourke_trick(app, i, lineup[i]):
			return "Could not complete trick %d (%s) after the drop-off." % [i + 1, lineup[i]]
	if run.current_environment.get("archetype_id") != RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID:
		return "Rourke did not bring the player into the Back Room."
	var last_trick: String = app.popup_choices.escort.trick
	var travel_slot: String = app.autosave_slot_id
	app.autosave_slot_id = "test_rourke_showdown"
	app.save_service.wait_for_async_save()
	var resumed: bool = app.save_service.save_run(run, app.autosave_slot_id) == OK and app.load_foundation_run()
	app.autosave_slot_id = travel_slot
	if not resumed or not app.popup_choices.escort_visible() or app.popup_choices.escort.trick != last_trick:
		return "Continue did not reopen the same fifth trick."
	run = app.run_state
	if not await _win_rourke_trick(app, 4, lineup[4]):
		return "Could not finish the last trick."
	var blackjack: GameModule = app.current_game
	if blackjack == null or not run.grand_casino_duel_active():
		return "The fifth trick did not open the blackjack table."
	if run.grand_casino_duel_terms().pat_down.tier != "clean":
		return "The guards counted tools that were already spent."
	if run.grand_casino_duel_terms().get("player_bonus") != 20 or run.grand_casino_duel_terms().get("rourke_bonus") != 0:
		return "The five wins did not reach the player's stack across Continue."
	var heat := run.suspicion_level()
	var waiting := run.pending_talk_event("blackjack_counter_probe")
	if waiting.is_empty() or not run.triggered_event_pending("eye_in_the_sky"):
		return "The saved showdown discarded a waiting floor conversation."
	for _hand in range(4):
		app._apply_post_action_environment_interrupt("game_action")
	app._refresh_talk_dock()
	if app.talk_dock.conversation_active or app._event_choice_popup_is_visible() or not run.focused_talk_speaker().is_empty() \
			or run.pending_talk_event("blackjack_counter_probe") != waiting or run.suspicion_level() != heat:
		return "A floor conversation interrupted Rourke or expired during his duel."
	var env := run.current_environment
	var terms := run.grand_casino_duel_terms()
	var duel := run.grand_casino_duel_status()
	var schedule: Array = duel.get("edge_schedule", [])
	var catalog: Array = terms.get("edge_catalog", [])
	var last_hand := duel
	for _hand in range(int(duel.hand_limit) - 1):
		last_hand = GrandCasinoDuelModel.apply_hand(last_hand, {"transfer": 0}, terms).state
	if last_hand.last_bark != terms.barks.final_hand:
		return "Rourke did not announce the final hand at the table."
	# Read the authored tell to make this fixture deterministic.
	schedule[0] = (catalog[0] as Dictionary).merged({"active": true})
	run.narrative_flags["grand_casino_duel_state"] = duel
	var before: Dictionary = blackjack.surface_state(run, env)
	if not str(before.get("boss_tell", "")).is_empty() or before.get("boss_can_challenge", true) or int(before.get("selected_stake", 0)) != int(duel.get("ante", 0)):
		return "The table revealed the tell before Deal or misreported the ante."
	var help: Dictionary = blackjack.surface_action_command("blackjack_boss_help", 0, false, {}, run, env)
	if help.get("ui_state", {}).get("boss_table_detail") != "challenges" or run.grand_casino_duel_status() != duel:
		return "Inspecting challenge help changed the authoritative duel."
	var before_coach := blackjack.coach_state(run, env)
	var deal := blackjack.surface_action_command("blackjack_deal", 0, false, {}, run, env)
	var dealt: Dictionary = blackjack.surface_state(run, env)
	var coach := blackjack.coach_state(run, env, deal.ui_state)
	if dealt.get("boss_character") != app.library.character("rourke_pit_boss").model:
		return "The Back Room lost Rourke's character model."
	var events: Array = dealt.get("deal_animation_events", [])
	if events.size() != 4:
		return "Rourke did not deal both opening hands."
	for event: Dictionary in events:
		if event.from != BlackjackGame.TableVisualsScript.event_point(BlackjackGame.DUEL_SHOE_POS):
			return "A duel card did not start at Rourke's shoe."
	if before_coach.boss_tell_visible or not coach.boss_duel_active or not coach.boss_tell_visible:
		return "The coach did not follow the dealt tell at Rourke's table."
	if dealt.get("boss_tell_id") != "deck_stack" or not dealt.get("boss_can_challenge", false):
		return "The dealt stacked shoe did not expose the expected challenge window."
	var player_before := int(duel.get("player_stack", 0))
	blackjack.surface_action_command("blackjack_boss_callout", 0, false, {}, run, env)
	blackjack.surface_action_command("blackjack_boss_callout", 0, false, {}, run, env)
	var called := run.grand_casino_duel_status()
	if not _check_rourke_late_challenge(blackjack):
		return "Undoing the stacked edge lost a player draw or put it back into the shoe."
	var after: Dictionary = blackjack.surface_state(run, env)
	var rules: Dictionary = terms.get("rules", {})
	var swing := mini(int(rules.get("correct_call_swing", 0)), int(duel.get("rourke_stack", 0)))
	if after.get("boss_can_challenge", true) or int(called.get("player_stack", 0)) != player_before + swing:
		return "The shoe challenge transferred the wrong amount or was accepted twice."
	var saved_session := run.grand_casino_duel_session()
	app.autosave_slot_id = "test_rourke_showdown"
	app.save_service.wait_for_async_save()
	resumed = app.save_service.save_run(run, app.autosave_slot_id) == OK and app.load_foundation_run()
	app.autosave_slot_id = travel_slot
	if not resumed or app.current_game == null:
		return "Continue did not reopen the saved blackjack duel."
	run = app.run_state
	blackjack = app.current_game
	env = run.current_environment
	var restored_session := run.grand_casino_duel_session()
	for key in ["player_hands", "dealer_cards", "shoe", "cards_consumed"]:
		# Save/Continue can widen JSON numbers; these are the same card and cursor values.
		if JSON.parse_string(JSON.stringify(restored_session.get(key))) != JSON.parse_string(JSON.stringify(saved_session.get(key))):
			return "Continue changed the saved duel field %s." % key
	var restored_surface: Dictionary = blackjack.surface_state(run, env)
	if not restored_surface.get("boss_callout_used", false) or restored_surface.get("boss_can_challenge", true):
		return "Continue reopened a spent accusation."
	if int(restored_surface.get("boss_player_stack", 0)) != int(called.get("player_stack", 0)) or int(restored_surface.get("boss_rourke_stack", 0)) != int(called.get("rourke_stack", 0)):
		return "Continue changed a duel chip stack."
	var alternate: Dictionary = called.duplicate(true)
	var alternate_schedule: Array = alternate.get("edge_schedule", [])
	alternate_schedule[0] = (catalog[1] as Dictionary).merged({"active": true})
	run.narrative_flags["grand_casino_duel_state"] = alternate
	var hidden: Dictionary = blackjack.surface_state(run, env)
	if hidden.get("boss_tell_id") != "hole_swap" or not hidden.get("boss_can_challenge", false):
		return "A hidden-card edge changed the challenge controls or omitted its tell."
	blackjack.surface_action_command("blackjack_boss_callout", 0, false, {}, run, env)
	if int(run.grand_casino_duel_status().get("player_stack", 0)) != int(called.get("player_stack", 0)) - int(rules.get("false_call_cost", 0)):
		return "A missed challenge charged a different amount from the table terms."
	var previous_hands := int(run.grand_casino_duel_status().get("hand_index", 0))
	var previous_balance := run.bankroll
	var previous_chips := run.grand_casino_chips
	if not blackjack.surface_state(run, env).get("can_double", false):
		return "The duel fixture did not leave an eligible two-card hand."
	app._on_game_surface_action("blackjack_double", 0, true)
	if app._rourke_resolution.is_empty() or int(run.grand_casino_duel_status().get("hand_index", 0)) != previous_hands:
		return "Rourke's surface did not keep settlement private until replay."
	for frame in range(24):
		if app._rourke_resolution.is_empty():
			break
		await process_frame
	if not app._rourke_resolution.is_empty() or not app.last_game_result.get("blackjack_boss_duel", false) \
			or int(run.grand_casino_duel_status().get("hand_index", 0)) != previous_hands + 1 \
			or run.bankroll != previous_balance or run.grand_casino_chips != previous_chips:
		return "Double did not settle exactly one duel hand without charging ordinary chips."
	var doubled: Array = app.last_game_result.get("blackjack_player_hands", [])
	if doubled.size() != 1 or not doubled[0].get("doubled", false) \
			or int(doubled[0].get("wager_multiplier", 0)) != 2 or doubled[0].get("cards", []).size() != 3:
		return "Double did not settle with exactly one extra card and twice the duel ante."
	return ""


func _check_environment_real_run_starts(app) -> String:
	app._autosave_foundation_run("Test save before replacement.", true)
	var original: RunState = app.run_state
	app.open_environment_test_menu()
	var station: NightBusSelector = app.environment_test_menu
	station.timetable_hit.pressed.emit()
	station.real_run_tab.pressed.emit()
	station.rourke_real_run_button.pressed.emit()
	if not app.new_run_confirmation.visible or app.run_state != original:
		return "A real-run start did not wait for the existing Resume Slot replacement confirmation."
	app.main_menu.close_new_run_confirmation()
	if app.run_state != original or not station.visible:
		return "Cancel did not keep the current run and return to the departures board."
	station.rourke_real_run_button.pressed.emit()
	app.main_menu.confirm_new_run_start()
	await process_frame
	var run: RunState = app.run_state
	if run == original or not run.grand_casino_duel_active() or app.current_game == null or station.visible:
		return "The Night Bus did not start a real run at Rourke's table: %s" % station.real_run_status.text
	if run.bankroll != 100 or app.dev_game_test_mode or app.dev_environment_test_mode or not run.has_world_map():
		return "The showdown bookmark lost its $100 cash or loaded a practice session."
	var duel := run.grand_casino_duel_status()
	var surface: Dictionary = app.current_game.surface_state(run, run.current_environment)
	var ante := int(duel.get("ante", 0))
	var payouts: Dictionary = surface.get("boss_bet_payouts", {})
	if ante <= 0 or int(surface.get("selected_stake", 0)) != ante or int(surface.get("boss_double_stake", 0)) != ante * 2:
		return "The duel did not project its actual fixed bet and doubled wager."
	if int(duel.get("hand_index", -1)) != 0 or not surface.get("can_deal", false) or surface.get("boss_at_stake", -1) != 0:
		return "Rourke's first hand had already been dealt at the bookmark."
	if int(payouts.get("win", 0)) != mini(ante, int(duel.get("rourke_stack", 0))) or int(payouts.get("loss", 0)) != mini(ante, int(duel.get("player_stack", 0))):
		return "The displayed win and loss amounts disagree with the live duel stacks."
	if not app._autosave_foundation_run("Bookmark saved.", true):
		return "The Rourke start could not be saved to the normal Resume Slot."
	var saved: RunState = app.save_service.load_run(app.autosave_slot_id)
	if saved == null or not saved.grand_casino_duel_active() or saved.bankroll != 100:
		return "The Resume Slot did not retain the Rourke start."
	if run.meta_collection_enabled_for_run():
		return "The Rourke bookmark gained active-run Home perks."

	# Seed settled hands to isolate the duel's terminal handoff.
	run.add_item("creased_luck_card")
	for _hand in int(duel.get("hand_limit", 0)):
		if run.is_terminal():
			break
		if not run.apply_grand_casino_duel_hand({"transfer": ante}).get("ok", false):
			return "The Rourke victory fixture could not settle a hand."
	app.user_settings.reduce_motion = false
	app._refresh()
	if run.run_status != RunState.RUN_STATUS_ENDED or run.narrative_flags.get("demo_victory_route") != RunState.GRAND_CASINO_SHOWDOWN_ROUTE:
		return "The Rourke victory fixture did not reach the successful showdown ending."
	var checkout = app.victory_checkout
	if not checkout.visible or app.run_report_screen.visible or checkout.phase != checkout.Phase.OPEN \
			or checkout.route != RunState.GRAND_CASINO_SHOWDOWN_ROUTE:
		return "Rourke's winning run skipped the chip reveal on its way to the recap."
	var chip_amount := int(run.narrative_flags.get("grand_casino_duel_cashed_chip_amount", 0))
	if chip_amount <= 0:
		chip_amount = int(run.grand_casino_duel_status().get("player_stack", 0))
	if chip_amount <= 0 or not str(chip_amount) in checkout.prize:
		return "The Rourke reveal did not show the recorded chips."
	checkout._activate("spread")
	var handoff := _check_bookmark_keepsake_handoff(app, "hand", "creased_luck_card")
	if not handoff.is_empty():
		return "Rourke: " + handoff

	app._set_current_screen(FoundationMain.SCREEN_START)
	app.open_environment_test_menu()
	station.timetable_hit.pressed.emit()
	station.real_run_tab.pressed.emit()
	station.gold_real_run_button.pressed.emit()
	app.main_menu.confirm_new_run_start()
	for _step in range(600):
		if app._player_start_room_thread == null and app._player_start_presentation_stage < 0:
			break
		await create_timer(0.01).timeout
	if app._player_start_room_thread != null or app._player_start_presentation_stage >= 0:
		return "The Gold start did not finish its title-screen transition."
	run = app.run_state
	if run.current_environment.get("archetype_id") != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID or app.dev_environment_test_mode or station.visible:
		return "The Gold bookmark did not open the regular Cage room: %s" % station.real_run_status.text
	if run.meta_collection_enabled_for_run():
		return "The Gold bookmark gained active-run Home perks."
	if not app.activate_interactable_object("casino_fixture:cage_counter", true):
		return "Could not open the Cage counter services."
	app.talk_dock.choice_requested.emit("dialogue:linda_cage_services", "cage_claim_card")
	if app.talk_dock.entry.get("event_id") != "dialogue:linda_gold_review":
		return "Linda's Gold review was not available at the Cage."
	app.user_settings.reduce_motion = false
	app.talk_dock.choice_requested.emit("dialogue:linda_gold_review", "accept_gold_card")
	if run.run_status != RunState.RUN_STATUS_ENDED or run.narrative_flags.get("demo_victory_route") != RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID:
		return "Taking Linda's card did not end the run on the Gold route."
	if not checkout.visible or app.run_report_screen.visible or checkout.phase != checkout.Phase.OPEN \
			or checkout.route != RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID:
		return "Linda awarded Gold but the recap appeared without the Gold sequence."
	if not checkout.prize.contains("Gold Players Card"):
		return "Linda's reveal did not show the Gold Players Card."
	checkout._activate("spread")
	if not app.load_foundation_run() or not checkout.visible or app.run_report_screen.visible:
		return "Continue skipped an unclaimed Gold keepsake."
	checkout._activate("spread")
	handoff = _check_bookmark_keepsake_handoff(app, "offer")
	if not handoff.is_empty():
		return "Gold: " + handoff
	if not app.load_foundation_run() or not app.run_report_screen.visible or checkout.visible:
		return "Continue did not reopen the completed Gold recap."
	return ""


func _check_bookmark_keepsake_handoff(app: FoundationMain, kind: String, item_id := "") -> String:
	var checkout = app.victory_checkout
	if checkout.phase != checkout.Phase.CHOOSE or not checkout.visible or app.run_report_screen.visible or checkout.retry_needed:
		return "The prize reveal skipped the keepsake selection."
	for index in checkout.stock.size():
		var item: Dictionary = checkout.stock[index]
		if item.kind != kind or (not item_id.is_empty() and item.id != item_id):
			continue
		checkout._activate("card/%d" % index)
		checkout._activate("seal")
		if not checkout.receipt_open or app._terminal_reward_selection_pending() or app.run_report_screen.visible:
			return "The keepsake did not save before the recap."
		checkout._activate("spread")
		checkout._activate("tear")
		checkout._finish_tear()
		return "" if app.run_report_screen.visible and not checkout.visible else "The receipt did not open the recap."
	return "No eligible keepsake of the expected kind was offered."


func _check_rourke_late_challenge(blackjack: GameModule) -> bool:
	var two := {"rank": 2, "suit": 0, "deck": 0}
	var three := {"rank": 3, "suit": 0, "deck": 0}
	var four := {"rank": 4, "suit": 0, "deck": 0}
	var six := {"rank": 6, "suit": 0, "deck": 0}
	var seven := {"rank": 7, "suit": 0, "deck": 0}
	var nine := {"rank": 9, "suit": 0, "deck": 0}
	var session := {
		"player_hands": [{"cards": [six, four, three], "stood": false}],
		"dealer_cards": [seven, nine],
		"shoe": [two],
		"cards_consumed": 5,
		"boss_edge_original": {"player_hands": [{"cards": [three, four]}], "dealer_cards": [seven, nine], "shoe": [six, two]},
	}
	blackjack.call("_restore_rourke_edge_session", session)
	return session["player_hands"][0]["cards"] == [three, four, six] and session["shoe"] == [two] and session["cards_consumed"] == 5


func _win_rourke_trick(app, index: int, trick: String) -> bool:
	await process_frame
	if not app.popup_choices.escort_visible():
		return false
	var escort = app.popup_choices.escort
	var board = escort.game
	if board == null or escort.round_index != index or _rourke_choice_button(app, "pass_challenge") != null:
		return false
	if escort.trick != trick or board.difficulty != Escort.levels(app.run_state)[index]:
		return false
	var item: String = ROURKE_ASSISTS.get(trick, "")
	if board.assist != item or not app.run_state.carries_item(item):
		return false
	if trick == "peek":
		# Let the deadline pass. The cufflinks should replay this reveal for full credit.
		board.tick(board.duration + 1.0)
		if not escort.retrying or app.event_choice_resolution_pending:
			return false
		for _step in 600:
			if not escort.retrying:
				break
			escort._process(1.0 / 30.0)
		if escort.retrying or escort.round_index != index or escort.game != board:
			return false
	if not _play_rourke_board(escort, app) or not app.event_choice_resolution_pending:
		return false
	# Finish the accepted action independently of presentation time.
	app.events.drain_event_response_before_exit()
	await process_frame
	return not app.event_choice_resolution_pending and not app.run_state.carries_item(item)


# Play the same board directly in practice and through the duel's keyboard controls.
func _play_rourke_board(host: TrickStage, popup: FoundationMain = null) -> bool:
	var board = host.game
	var trick: String = host.trick
	var counter := BlackjackGame.new() if trick == "count" else null
	for _frame in 600:
		if not host.result.is_empty():
			return host.result == "hit"
		if board.choices().is_empty() or (trick == "nudge" and not board.can_nudge()) \
				or (trick == "peek" and board.holding and not board.safe):
			board.advance(1.0 / 30.0)
			continue
		var move := 0
		match trick:
			"count": move = 1 - counter._count_value_for_card(board.cards[board.hits])
			"sweep": move = board.rows[board.hits]
			"die", "ace", "tabs", "post": move = board.correct
			"edge": move = board.marks[board.picked.find(-1)]
			"swap", "slip_it_in": move = board.odd
			"cup_switch": move = board.slot
			"top_heavy": move = int(board.turns[board.caught] > 0)
			"gold_rush": move = clampi(roundi((board.cup(board.FALL) - 110) / 100.0), 0, 5)
			"pop_tabs": move = board.best
			"silver_lining": move = board.winner
			"stone_face":
				if board.hands[board.round_index] != 0:
					if not board.still:
						board.advance(1.0 / 30.0)
						continue
					move = 1
			"plus_one":
				if board.still:
					move = int(board.values[board.index] != 1)
				elif board.values[board.index] != 1 or board.called.has(board.index) or board.clock < board.due(board.index):
					board.advance(1.0 / 30.0)
					continue
			"bell_skip":
				if not board.lit:
					board.advance(1.0 / 30.0)
					continue
			"golden_grab":
				if board.grabbing or absf(board.x - board.positions[board.target]) > board.reach:
					board.advance(1.0 / 30.0)
					continue
			"shoe_runner":
				if board.feeding:
					board.advance(1.0 / 30.0)
					continue
				if not board.dealing:
					move = board.answer
			"rotor_read":
				if board.turning:
					board.advance(1.0 / 30.0)
					continue
				if not board.reading:
					move = board.bets.find(board.bias.favored_label)
			"bank_shot":
				if board.pulling:
					if board.aim.distance_to(board.goal) <= board.radius:
						board.release_key()
					else:
						board.advance(1.0 / 30.0)
					continue
			"steady_five":
				if board.rolling:
					if board.face() == board.goal:
						board.release_key()
					else:
						board.advance(1.0 / 30.0)
					continue
		if (trick == "silver_lining" and board.active) or (trick == "pop_tabs" and board.tearing):
			board.advance(1.0 / 30.0)
			continue
		if popup == null:
			board.play(move)
			continue
		if not board.has_focus() or host.actions.get_child_count() != 0:
			return false
		var key := InputEventKey.new()
		key.keycode = KEY_1 + move
		key.pressed = trick != "peek" or not board.holding
		board._input(key)
	return false


func _rourke_choice_button(app, choice_id: String) -> Button:
	for control: Control in app._event_choice_focus_controls():
		if control is Button and str(control.get_meta("choice_id", "")) == choice_id:
			return control as Button
	return null


func _door_to_door_distance(legs: Array) -> float:
	var points := PackedVector2Array()
	for leg: Array in legs:
		for p: Array in leg[2]:
			points.append(Vector2(p[0], p[1]))
	var distance := 0.0
	for i in range(1, points.size()):
		distance += points[i-1].distance_to(points[i])
	return distance


func _tap_map(app, at: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.pressed = true
	app.city_travel.on_world_map_holder_gui_input(click)
	click.pressed = false
	app.city_travel.on_world_map_holder_gui_input(click)


func _check_map_route_gestures(app) -> String:
	var city = app.world_map_nodes_layer
	var controller = app.world_map_overlay_controller
	if city.route_options.size() < 2:
		app.run_state.advance_game_clock_minutes(6 * 60)
		app._refresh_world_map_overlay()
	city.zoom_map(1)
	city._settle_camera()
	var browsing_center: Vector3 = city.center
	var browsing_span: float = city.span
	var clicked := Vector2.INF
	var destination := ""
	for legs: Array in city.route_legs.values():
		for leg: Array in legs:
			for p: Array in leg[2]:
				var at: Vector2 = city._screen_position(Vector3(p[0], 0.58, p[1]))
				if controller._node_button_contains_holder_position(at):
					continue
				destination = city.route_at(at)
				if not destination.is_empty():
					clicked = at
					break
			if clicked.is_finite():
				break
		if clicked.is_finite():
			break
	if not clicked.is_finite():
		return "No reachable route line could be clicked from the browse view."
	_tap_map(app, clicked)
	if app.selected_world_map_node_id != destination or not city.inspecting_venue:
		return "Clicking a route did not inspect its destination."
	var target_scale: float = city.goal_span
	city.begin_navigation_drag(clicked)
	city.update_navigation_drag(clicked + Vector2.ONE)
	if city.end_navigation_drag() or not is_equal_approx(city.goal_span, target_scale):
		return "A tap with slight pointer motion interrupted route framing."
	city._settle_camera()
	city.begin_navigation_drag(clicked)
	var motion := InputEventMouseMotion.new()
	motion.position = clicked + Vector2(26, 8)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	app.city_travel.on_world_map_holder_gui_input(motion)
	if not city.end_navigation_drag() or app.selected_world_map_node_id != destination:
		return "Panning dismissed the selected route."
	controller.sync_node_buttons(app.world_map_layout_snapshot, true)
	var selected_pin: Button
	for button: Button in controller.node_button_pool:
		if is_instance_valid(button) and button.get_meta("node_id", "") == destination:
			selected_pin = button
			break
	if selected_pin == null or selected_pin.mouse_filter != Control.MOUSE_FILTER_IGNORE \
			or selected_pin.focus_mode != Control.FOCUS_ALL:
		return "The venue pin must pass pointer gestures to the map and keep keyboard focus."
	var before_pinch: float = city.camera.size
	var anchor: Vector2 = city.size * 0.75
	if controller._detail_popup_contains_local_position(anchor):
		anchor.x = city.size.x * 0.25
	var first := InputEventScreenTouch.new()
	first.index = 2
	first.position = anchor
	first.pressed = true
	var second := first.duplicate() as InputEventScreenTouch
	second.position += Vector2(40,0)
	second.index = 5
	for finger in [first,second]:
		app.city_travel.on_world_map_holder_gui_input(finger)
	var pinch := InputEventScreenDrag.new()
	pinch.index = second.index
	pinch.position = anchor + Vector2(80,0)
	app.city_travel.on_world_map_holder_gui_input(pinch)
	city.finish_pinch()
	if city.camera.size >= before_pinch:
		return "Spreading fingers did not zoom in."
	pinch.position = second.position
	app.city_travel.on_world_map_holder_gui_input(pinch)
	for finger in [first,second]:
		finger.pressed = false
		app.city_travel.on_world_map_holder_gui_input(finger)
	if not is_equal_approx(city.camera.size, before_pinch) or city.city_drag or app.selected_world_map_node_id != destination:
		return "Pinching back or lifting fingers triggered a selection or left a drag active."
	var alternate := ""
	for id: String in city.route_options:
		if id != destination:
			alternate = id
			break
	if alternate.is_empty() or not app.select_world_map_node(alternate):
		return "Could not switch to a second reachable route."
	city._settle_camera()
	for fraction in [Vector2(0.06, 0.08), Vector2(0.92, 0.08), Vector2(0.06, 0.92), Vector2(0.92, 0.92)]:
		var at: Vector2 = city.size * fraction
		if not city.route_at(at).is_empty() or controller._node_button_contains_holder_position(at) \
				or controller._detail_popup_contains_local_position(at):
			continue
		_tap_map(app, at)
		city._settle_camera()
		if not app.selected_world_map_node_id.is_empty() or city.overview_active \
				or not city.center.is_equal_approx(browsing_center) or not is_equal_approx(city.span, browsing_span):
			return "Clicking empty city after switching routes did not return to the previous browse view."
		return ""
	return "No empty part of the city was available to dismiss the route."


func _check_roadside_map_scout(app) -> String:
	const SCOUT_STOP := "motel"
	if not app.start_foundation_run("STANDARD-TRAVEL-back_alley-2", {"modifiers": {"home_archetype_id": "back_alley"}}, false):
		return "Could not start the Roadside Map run."
	app.run_state.add_item("roadside_map")
	if not app.open_world_map():
		return "Could not open the city to choose a destination."
	var controls = app.city_map_controls
	var listed: Array = []
	for button: Button in controls.destinations:
		if not button.visible:
			continue
		var id: String = button.get_meta("node_id")
		listed.append(id)
		var choice: Dictionary = app._travel_choice(id)
		var option: Dictionary = controls.options[listed.size() - 1]
		if option.cost != choice.cost or option.travel_minutes != choice.travel_minutes:
			return "The destination button quote disagrees with the travel decision."
	if listed != app.world_map_nodes_layer.snapshot.travel_enabled_node_ids.slice(0, 3) or not listed.has(SCOUT_STOP):
		return "The destination buttons must offer the currently reachable stops."
	# A build without Camera3D still offers the same trip from the flat map.
	var flat := WorldMapCanvas.new()
	var flat_controls = app.MapControlsScript.new()
	var requested: Array[String] = []
	flat_controls.bind_map(flat)
	flat_controls.destination_requested.connect(func(id: String): requested.append(id))
	flat_controls.refresh(app.world_map_nodes_layer.snapshot)
	flat_controls.destinations[listed.find(SCOUT_STOP)].pressed.emit()
	flat_controls.free()
	flat.free()
	if requested != [SCOUT_STOP]:
		return "The flat map did not offer the same destination."
	controls.destinations[listed.find(SCOUT_STOP)].pressed.emit()
	if app.selected_world_map_node_id != SCOUT_STOP or not app.world_map_detail_label.is_visible_in_tree() or not app._pending_player_map_travel.is_empty():
		return "Choosing a destination must preview it and wait for Travel confirmation."
	var scout: Dictionary = app._travel_choice(SCOUT_STOP).get("preview", {})
	var scout_lines: Array = scout.get("lines", [])
	if scout.get("level", "") != "full" or scout_lines.size() < 2:
		return "Roadside Map did not provide a full scout for the revealed destination."
	for line in scout_lines:
		if not str(line) in app.world_map_detail_label.text:
			return "The selected map stop omitted part of its full scout."
	var city = app.world_map_nodes_layer
	var load_deadline := Time.get_ticks_msec()+20000
	while city.loading and Time.get_ticks_msec() < load_deadline:
		await process_frame
	if not city._active_city():
		return "The motel scout requires the playable city."
	# Switch routes before the camera reaches its requested angle.
	controls.orbit.pressed.emit()
	city.orbit_from(city.view_angles(), Vector2(-30,20))
	city.finish_orbit()
	var chosen: Vector2 = city.view_angles()
	if chosen.x <= city.DEFAULT_TILT or chosen.y <= city.DEFAULT_BEARING:
		return "The map angle controls did not apply the requested tilt and bearing."
	app._clear_world_map_selection()
	if not city.buildings.faded.is_empty():
		return "Browsing the city left buildings translucent."
	if not app.select_world_map_node(SCOUT_STOP):
		return "The map did not restore the motel route after changing the viewing angle."
	city.fit_selection(false)
	if city.view_angles() != chosen or not is_equal_approx(city.tilt, chosen.x) or not is_equal_approx(city.bearing, chosen.y):
		return "The route preview changed the player's chosen viewing angle."
	if not _faded_buildings_block_only_selection(city, SCOUT_STOP):
		return "The motel preview did not limit the cutaway to its selected silhouette and blockers."
	controls.orbit.pressed.emit()
	city.fit_selection(false)
	# Each pump site needs a working entrance whichever tenant the seed assigns.
	var streets: Dictionary = city.survey.data
	for lot in ["gas", "station1"]:
		var door: Array = streets.sites[lot].door
		var entrance := Vector2(door[0], door[1])
		for mode in ["walk", "bus", "taxi"]:
			var inbound: PackedInt32Array = streets.trips["alley/" + lot].get(mode, PackedInt32Array())
			var outbound: PackedInt32Array = streets.trips[lot + "/alley"].get(mode, PackedInt32Array())
			if inbound.is_empty() or outbound.is_empty():
				return "A gas station is missing its round trip by %s." % mode
			var arrival: Array = streets.segments[inbound[-1]][2].back()
			var departure: Array = streets.segments[outbound[0]][2].front()
			if entrance.distance_to(Vector2(arrival[0], arrival[1])) > 0.01 or entrance.distance_to(Vector2(departure[0], departure[1])) > 0.01:
				return "The %s route misses the gas station entrance." % mode
	# The bar and Punchline swap leases.
	for stop in ["bar", "small_underground_casino"]:
		var bus: Array = city.survey.route("back_alley", stop, "bus")
		var direct: Array = city.survey.route("back_alley", stop, "taxi")
		if direct.is_empty() or direct.front()[1] != "walk" or not direct.any(func(leg): return leg[1] == "taxi"):
			return "Leaving the Back Alley by cab must start on foot and pick up on a public street."
		if bus.size() < 3 or bus.front()[1] != "walk" or bus.back()[1] != "walk":
			return "The bar bus must board and alight at public curbs."
		if not bus.slice(1, -1).all(func(leg): return leg[1] == "bus"):
			return "The bar bus must actually drive the street portion."
		if not is_equal_approx(_door_to_door_distance(bus), _door_to_door_distance(direct)):
			return "The bus took a detour on a directly served bar route."
	if city.night_mix != 0.0 or city.snapshot.clock_minute_of_day != app.run_state.game_minute_of_day():
		return "The city did not open in the starting daytime palette."
	app.close_world_map()
	app.run_state.advance_game_clock_minutes(7 * 60)
	if not app.open_world_map() or not is_equal_approx(city.night_mix, 0.5):
		return "Reopening travel at 19:00 did not pick up dusk from the run clock."
	city.zoom_map(9)
	city._settle_camera()
	if not is_equal_approx(city.night_mix, 0.5):
		return "Zooming in changed the dusk palette."
	app.close_world_map()
	app.run_state.advance_game_clock_minutes(6 * 60)
	if not app.open_world_map() or city.night_mix != 1.0:
		return "The city did not stay in its night palette across midnight."
	city.zoom_map(-12)
	city._settle_camera()
	if city.night_mix != 1.0:
		return "Zooming out changed the night palette."
	# Further outward zoom must preserve the stop being inspected.
	var controller = app.world_map_overlay_controller
	var layout_size: Vector2 = controller.button_layout_size
	var route_count: int = controls.options.size()
	city.begin_navigation_drag(city.size * 0.5)
	var drag := InputEventMouseMotion.new()
	drag.position = city.size * 0.45
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	app.city_travel.on_world_map_holder_gui_input(drag)
	city.end_navigation_drag()
	await process_frame
	if controller.button_layout_size != layout_size or controls.options.size() != route_count:
		return "Panning the map changed the destination controls."
	var inspected: Vector3 = city.center
	city.zoom_map(-1)
	city._settle_camera()
	if not city.center.is_equal_approx(inspected):
		return "Scrolling past the widest travel scale moved the player away from their stop."
	app.close_world_map()
	app.run_state.advance_game_clock_minutes(6 * 60)
	if not app.open_world_map() or not is_equal_approx(city.night_mix, 0.5):
		return "The city did not pick up dawn on the following day."
	city.zoom_map(3)
	app.close_world_map()
	if not app.open_world_map() or not city.overview_active:
		return "Reopening Travel kept the previous inspection crop."
	if not city.street.previews.mesh or not city.street.current_legs.is_empty():
		return "Browsing travel must preview the available routes without an active trip."
	for id in city.nodes_by_id_cache:
		var option: Dictionary = city.nodes_by_id_cache[id]
		if city.route_options.has(id) != (id != app.run_state.current_world_node_id() and bool(option.get("travel_enabled",false))):
			return "Route previews do not match the available travel choices."
		if (option.current or option.travel_enabled) and not city.overview_points.has(city.survey.pin(city._archetype(id))):
			return "The route view omitted a reachable stop: %s." % id
	controls.full.pressed.emit()
	city._settle_camera()
	if not city.whole_city_active:
		return "The full city button did not change framing."
	for site: Dictionary in city.survey.data.sites.values():
		if not city.camera.is_position_in_frustum(Vector3(site.door[0], 3, site.door[1])):
			return "The city overview missed a possible venue."
	controls.routes.pressed.emit()
	city._settle_camera()
	if not city.overview_active or not app.selected_world_map_node_id.is_empty():
		return "Routes did not restore the current travel choices."
	var gesture_failure := _check_map_route_gestures(app)
	if not gesture_failure.is_empty():
		return gesture_failure
	var path_query: Dictionary = app.world_route_path_query
	var route: Dictionary = app._world_route_for_target(SCOUT_STOP)
	app.run_state.bankroll += 1
	app.run_state.advance_game_clock_minutes(1)
	if not is_same(path_query, app.world_route_path_query) or app._world_route_for_target(SCOUT_STOP) != route:
		return "Map path geometry changed with cash and clock."
	app._refresh_world_map_overlay()
	if city.snapshot.clock_minute_of_day != app.run_state.game_minute_of_day():
		return "Cached travel routes left the city clock behind."
	var canvas: PixelSceneCanvas = app.environment_canvas
	var generation := canvas.environment_snapshot_render_generation
	app.close_world_map()
	if canvas.environment_snapshot_render_generation <= generation:
		return "The map reused a room after the run clock changed."
	generation = canvas.environment_snapshot_render_generation
	if not app.open_world_map():
		return "Could not reopen the map for a read-only visit."
	if canvas.environment_snapshot_render_generation != generation:
		return "Opening an unchanged map rebuilt the room."
	if not canvas.city_map_backing_only or not canvas.is_visible_in_tree():
		return "The open city should retain the room canvas as its backdrop."
	if not canvas.reduce_motion:
		var actor_time := canvas.actor_route_time
		await process_frame
		await process_frame
		if canvas.actor_route_time <= actor_time:
			return "The room's animation stopped while the city map was open."
	app.close_world_map()
	if canvas.environment_snapshot_render_generation != generation or canvas.foundation_snapshot.get("world_map_overlay_visible", true):
		return "Closing an unchanged map rebuilt the room or left the map published."
	if canvas.city_map_backing_only:
		return "Closing the city map did not restore the room's foreground."
	app.open_run_inventory()
	if not app._run_inventory_popup_is_visible():
		return "Could not open the run inventory for inspection."
	generation = canvas.environment_snapshot_render_generation
	app.close_run_inventory()
	if canvas.environment_snapshot_render_generation != generation or app._run_inventory_popup_is_visible():
		return "Closing an unchanged inventory rebuilt the room or left it open."
	return ""


func _faded_buildings_block_only_selection(city, selected: String) -> bool:
	var direction: Vector3 = city.camera.global_basis.z
	var door: Vector3 = city.survey.pin(selected)
	var targets: Array[AABB] = [AABB(door - Vector3(1.5, 2.5, 1.5), Vector3(3, 5, 3))]
	for item: MeshInstance3D in city.buildings.highlighted:
		targets.append(item.global_transform * item.get_aabb())
	var mask: Texture2D = city.silhouette_view.get_texture()
	for item: MeshInstance3D in city.buildings.faded:
		for surface in item.mesh.get_surface_count():
			var exterior := item.get_surface_override_material(surface) as ShaderMaterial
			var overlap := exterior.next_pass as ShaderMaterial if exterior else null
			if not overlap or exterior.get_shader_parameter("venue_mask") != mask or overlap.get_shader_parameter("venue_mask") != mask:
				return false
		var bounds := item.global_transform * item.get_aabb()
		if not targets.any(func(target: AABB) -> bool:
			var box := AABB(bounds.position - target.size * 0.5, bounds.size + target.size)
			var start := target.get_center()
			return box.intersects_segment(start, start + direction * city.buildings.REVEAL_LENGTH) != null):
			return false
	return true


func _check_map_button_midnight_travel(app: CabinetEntryHost, web_runtime: bool) -> String:
	const TARGET := "bar"
	if not app.start_foundation_run("PROBE-TRAVEL-1", {"modifiers": {"home_archetype_id": "back_alley"}}, false):
		return "Could not start the map-button midnight trip."
	var run := app.run_state
	run.bankroll = 2000
	run.advance_game_clock_minutes(1430 - run.game_minute_of_day())
	if not app.open_world_map() or not app.select_world_map_node(TARGET) or app.world_map_confirm_button.disabled:
		return "The map did not offer Travel to the bar before midnight."
	var fare := int(app._travel_choice(TARGET).get("cost", 0))
	var cash_before := run.bankroll
	var clock_before := run.game_clock_minutes
	var count_before := run.environment_travel_count()
	app.deferred_travel_clock_minutes = 0
	app.travel_transition_force_web_runtime_for_test = web_runtime
	app.world_map_confirm_button.pressed.emit()
	var deadline := Time.get_ticks_msec() + 15000
	var used_native_thread := false
	var skipped_departure := false
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if web_runtime and not skipped_departure and is_instance_valid(app.travel_cinematic_overlay) \
				and app.travel_cinematic_overlay.departure_pending():
			app.travel_cinematic_overlay.skip_to_receipt()
			if not app.travel_cinematic_overlay.departure_pending() or app.travel_cinematic_overlay.phase == "receipt":
				return "Skipping a pending departure displayed a receipt before settlement."
			skipped_departure = true
		if app._player_map_travel_thread != null:
			used_native_thread = true
			if run.bankroll != cash_before or run.game_clock_minutes != clock_before:
				return "Native travel changed the departing run before publication."
		if app.travel_presentation_active and app._travel_destination_preparation_ready_for_acknowledgement():
			app.travel_cinematic_overlay.skip_to_receipt()
			app.travel_cinematic_overlay.acknowledge()
		if run.current_world_node_id() == TARGET and not app.travel_transition_active and not app.travel_presentation_active:
			break
	app.travel_transition_force_web_runtime_for_test = false
	var receipt := run.travel_journey_receipt
	if run.current_world_node_id() != TARGET or run.game_minute_of_day() >= 60:
		return "The confirmed map trip failed to arrive after midnight."
	if int(receipt.get("arrived_game_clock_minutes", -1)) != run.game_clock_minutes:
		return "The confirmed trip did not record the arrival clock."
	if web_runtime and (app.deferred_travel_clock_minutes <= 0 \
			or app.deferred_travel_clock_minutes != int(receipt.get("base_minutes", 0))):
		return "The map's Travel button advanced midnight before the staged trip."
	if web_runtime and not skipped_departure:
		return "The queued route did not show its departure before settlement."
	if not web_runtime and (not used_native_thread or fare <= 0 or run.bankroll != cash_before - fare \
			or run.environment_travel_count() != count_before + 1):
		return "Native map travel must use its worker and charge one fare for one trip."
	if app.travel_transition_active or app.travel_presentation_active:
		return "The confirmed map trip did not finish after crossing midnight."
	return ""


func _check_rafi_ride(app: FoundationMain) -> String:
	const OFFER_ID := "rafi_grand_casino_ride"
	const TARGET := RunState.GRAND_CASINO_ARCHETYPE_ID
	if not app.start_foundation_run("PERF-RAFI-RIDE", {"modifiers": {"home_archetype_id": "back_alley"}}, false):
		return "Could not start the offered-ride fixture."
	var run := app.run_state
	run.advance_game_clock_minutes(posmod(1200 - run.game_minute_of_day(), EnvironmentHours.MINUTES_PER_DAY))
	if not app.generator.travel_environment_result(run, "bar", true).get("ok", false):
		return "Could not install Rafi's bar."
	run.bankroll = 200
	run.narrative_flags["grand_casino_invite"] = true
	run.world_map = WorldMap.unlock_nodes(run.world_map, [TARGET])
	app.back_to_environment()
	if not app._travel_choice(TARGET).get("enabled", false):
		return "Could not start from an open Grand Casino route."
	run.narrative_flags["grand_casino_invite"] = false
	if app._travel_choice(TARGET).get("enabled", false):
		return "The map kept its open quote after the invitation changed."
	run.narrative_flags["grand_casino_invite"] = true
	var bar := app.library.environment_archetype("bar")
	var cycle := EnvironmentHours.operating_cycle_id(bar, run.game_clock_minutes)
	run.narrative_flags[OFFERS.STATE_KEY] = {"rafi": {
		"offer_id": OFFER_ID, "status": "available", "roll": 1, "cycle_id": cycle,
		"visit_id": "%s#%d" % [run.current_environment.get("id"), run.environment_travel_count()],
	}}
	var clock := run.game_clock_minutes
	var cash := run.bankroll
	var rng := run.rng_state
	# An earlier confirmation must not choose the response to a new offer.
	app.popup_choices.focus_choice_id = "decline"
	if not app._review_character_offer(OFFER_ID):
		return "The offered ride did not quote a reachable destination."
	if not app.popup_choices.focus_choice_id.is_empty():
		return "The ride offer inherited a choice from the previous prompt."
	var popup: Dictionary = app.pending_event_choice_popup_snapshot
	var preview: Dictionary = popup.get("route_preview", {})
	var expected_arrival := int(preview.get("arrival_game_clock_minutes", -1))
	if int(preview.get("fare", -1)) != 5 or expected_arrival <= clock or run.bankroll != cash or run.game_clock_minutes != clock or run.rng_state != rng:
		return "The offered-ride preview changed live state or quoted the wrong fare."
	app.travel_transition_force_web_runtime_for_test = true
	var result := app._resolve_character_offer_response(OFFER_ID, popup.get("token", {}), true)
	if not result.get("preparing", false) or not app._player_map_travel_staged or run.bankroll != cash or run.game_clock_minutes != clock:
		return "The offered ride committed before preparing its destination."
	var deadline := Time.get_ticks_msec() + 15000
	while app._player_map_travel_staged and Time.get_ticks_msec() < deadline:
		await process_frame
	app.travel_transition_force_web_runtime_for_test = false
	if app._player_map_travel_staged or run.current_world_node_id() != TARGET or run.bankroll != cash - 5 or run.game_clock_minutes != expected_arrival:
		return "The offered ride failed to commit the quoted destination, fare, and clock."
	return ""


func _travel(app) -> String:
	app.user_settings.reduce_motion = false
	app.travel_transition_force_web_runtime_for_test = true
	# This route tests cold Slot entry after travel. Select its three cabinets through Run Setup.
	var groups := ["slot_pack", "pull_tabs_pack", "scratch_tickets_pack"]
	if not app.start_foundation_run("STANDARD-TRAVEL-back_alley-0", {"modifiers": {"home_archetype_id": "back_alley", "content_groups": groups}}, false):
		return "Could not start a fresh seeded travel run."
	var run: RunState = app.run_state
	var quote: Dictionary = app._travel_choice(DESTINATION)
	var fare := int(quote.get("cost", 0))
	if not quote.get("enabled", false) or fare <= 0:
		return "Travel fixture needs an open route with a positive fare: %s." % quote
	var cash_before := run.bankroll
	var chips_before := run.grand_casino_chips
	var items_before := run.inventory.duplicate(true)
	var count_before := run.environment_travel_count()
	var clock_before := run.game_clock_minutes
	if not app.open_world_map():
		return "The world map did not open."
	var city = app.world_map_nodes_layer
	if city.allows_node_title(DESTINATION) or city.allows_node_title(run.current_world_node_id()) or not city.street.street_labels.is_empty():
		return "Browsing the city revealed an unselected venue or route label."
	if not app.select_world_map_node(DESTINATION):
		return "The world map did not accept the quoted route."
	var load_deadline := Time.get_ticks_msec()+20000
	while city.loading and Time.get_ticks_msec() < load_deadline:
		await process_frame
	if not city._active_city() or city.street.path.point_count < 2:
		return "The playable city did not connect the selected venue to the current entrance."
	if not city.inspecting_venue or not city.has_venue_callout():
		return "Choosing a city destination must start inspecting its building."
	if not city.allows_node_title(DESTINATION) or city.allows_node_title(run.current_world_node_id()) or city.street.street_labels.is_empty():
		return "City labels did not follow the selected destination and route."
	var venue = city.buildings.leases[city.survey.venue(DESTINATION)]
	if venue.material_overlay != null or not (venue.layers & city.buildings.SELECTION_LAYER) or city.buildings.faded.has(venue):
		return "Selecting a destination must outline its solid building with its original materials."
	var surveyed_height: float = city.survey.pin(DESTINATION).y
	for point: Vector3 in city.selection_points:
		surveyed_height = maxf(surveyed_height,point.y)
	var roof: float = (venue.global_transform * venue.get_aabb()).end.y
	if surveyed_height < roof-0.01:
		return "The selected stop's framing data omits its roof."
	var camera_focus: Vector3 = city.center
	var camera_span: float = city.span
	city.reset_navigation_view()
	city._on_city_resize()
	if not camera_focus.is_equal_approx(city.center) or not is_equal_approx(camera_span,city.span):
		return "Refreshing the selected stop moved the player's map camera."
	var origin_pin: Vector3 = city.survey.pin("back_alley")
	var destination_pin: Vector3 = city.survey.pin(DESTINATION)
	if city.street.path.get_point_position(0).distance_to(origin_pin)>4 or city.street.path.get_point_position(city.street.path.point_count-1).distance_to(destination_pin)>4:
		return "The route does not meet the entrance of each seeded tenant."
	await process_frame
	await process_frame
	# Keep the queued write pending until the simulated lifecycle flush.
	app._queue_pending_autosave("Autosaved.", 0, 60000, 60000)
	var room_modulate: Color = app.run_screen.modulate
	app.world_map_confirm_button.pressed.emit()
	if app._pending_player_map_travel.is_empty() or run.bankroll != cash_before \
			or run.environment_travel_count() != count_before:
		return "The Travel button committed the route before its departure preparation."
	var deadline := Time.get_ticks_msec() + 20000
	var staged_departure := false
	var played_before_preparation := false
	var covered_room_animation_time := -1.0
	var saw_arrival_handoff := false
	while not app._pending_player_map_travel.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
		if city.trip_elapsed >= 0 and not app._player_map_travel_staged:
			played_before_preparation = true
		if app._player_map_travel_staged:
			if not staged_departure:
				var completed_generation: int = app.autosave_completed_generation
				if not app.pending_autosave or not app._flush_pending_autosave_for_lifecycle() \
						or app.pending_autosave or app.autosave_completed_generation <= completed_generation:
					return "Backgrounding during browser travel did not save the departing run."
				if app.return_to_main_menu() or app.leave_without_saving_confirmation.visible:
					return "Leaving during browser travel bypassed the active trip or showed a save failure."
			staged_departure = true
			if run.game_clock_minutes != clock_before or run.bankroll != cash_before or not run.travel_journey_receipt.is_empty():
				return "Browser room preparation changed the departing run."
		if is_instance_valid(app.travel_cinematic_overlay) and app.travel_cinematic_overlay.departure_pending():
			if (run.bankroll != cash_before or run.game_clock_minutes != clock_before
					or run.environment_travel_count() != count_before or not run.travel_journey_receipt.is_empty()):
				return "The departure choreography published travel before settlement."
			if app.run_screen.modulate.a != 0.0 or not app.environment_canvas.is_visible_in_tree():
				return "The departure cinematic must cull the covered room without hiding its canvas."
			if covered_room_animation_time < 0.0:
				covered_room_animation_time = app.environment_canvas.actor_route_time
				continue
			if app.environment_canvas.actor_route_time <= covered_room_animation_time:
				return "The covered room stopped animating during departure."
			if app.travel_cinematic_overlay.phase == "street_travel":
				if city.ride_view != city.city_view or not city.ride_camera.current:
					return "The ride did not take over the existing city viewport."
				city.advance_ride(city.trip_duration)
			if app.travel_cinematic_overlay.phase == "arrival_handoff":
				return "The exterior started moving before the trip settled."
	if not played_before_preparation:
		return "The city ride did not begin before destination preparation."
	if not staged_departure:
		return "The browser route did not prepare the destination across frames."
	var clip = app.travel_cinematic_overlay
	var preparing_audio: Callable = clip.preparing_audio
	clip.preparing_audio = func() -> bool: return true
	while not app.travel_destination_preparation.get("ready", false) and Time.get_ticks_msec() < deadline:
		await process_frame
	if clip.phase != "at_curb" or not app._travel_destination_preparation_ready_for_acknowledgement():
		return "Pending Web audio must hold the fade without blocking acknowledgement of a ready room."
	clip.preparing_audio = preparing_audio
	while app.travel_presentation_active and Time.get_ticks_msec() < deadline:
		if clip.phase == "arrival_handoff":
			if not app.travel_destination_preparation.get("ready", false):
				return "The arrival started while the destination room was still being built."
			var scene: Dictionary = clip.snapshot()
			if not clip.street_ride_in_motion() or not scene.has_art:
				return "The arrival handoff did not show the prepared exterior under the street shot."
			if not scene.choreography.vehicle_visible or scene.choreography.player_visible:
				return "The passenger stepped out before the street shot cleared."
			saw_arrival_handoff = true
		elif saw_arrival_handoff:
			if clip.street_ride_in_motion() or city.trip_elapsed >= 0.0:
				return "The city ride kept running after the facade took over."
			if not city.camera.current or city.city_view.render_target_update_mode != SubViewport.UPDATE_WHEN_VISIBLE:
				return "Returning from the ride left the map without a live camera."
			break
		await process_frame
	if not saw_arrival_handoff:
		return "The city ride skipped the handoff to the facade."
	var journey := str(run.travel_journey_receipt.get("journey_id", ""))
	if app.travel_presentation_active and is_instance_valid(app.travel_cinematic_overlay):
		app.travel_cinematic_overlay.skip_to_receipt()
		# Skip automatically acknowledges a fresh journey; reduced motion exposes Continue.
		await process_frame
		if app.travel_presentation_active and app.travel_cinematic_overlay.phase == "receipt":
			app.travel_cinematic_overlay.acknowledge()
	for frame in range(30):
		if not app.travel_presentation_active and not app.travel_transition_active:
			break
		await process_frame
	var receipt := run.travel_journey_receipt
	if journey.is_empty() or receipt.get("journey_id") != journey or receipt.get("receipt_pending", true) \
			or app.travel_presentation_active or app.travel_transition_active:
		return "Arrival did not acknowledge the committed journey."
	if app.run_screen.modulate != room_modulate or not app.environment_canvas.is_visible_in_tree():
		return "Arrival must restore rendering of the destination room after the cinematic."
	if run.current_world_node_id() != DESTINATION or run.environment_travel_count() != count_before + 1 \
			or receipt.get("effective_destination_environment_id") != run.current_environment.get("id") \
			or receipt.get("route_risk", {}).get("triggered", false):
		return "Fixture did not make exactly one ordinary trip to the chosen destination."
	if int(receipt.get("quoted_departure_fare", -1)) != fare or run.bankroll != cash_before - fare \
			or run.grand_casino_chips != chips_before or run.inventory != items_before:
		return "One trip must charge the quoted fare once and preserve chips and items."
	return ""
