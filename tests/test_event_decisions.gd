extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const GRAND := RunState.GRAND_CASINO_ARCHETYPE_ID
const CAMERA := "eye_in_the_sky"
const EXIT := "heat_at_exit"
const BONUS := "lucky_streak_temptation"

var app: FoundationMain
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	app = MAIN.instantiate()
	app.script_prewarm_stopping = true
	app.continuous_environment_clock_enabled = false
	root.add_child(app)
	app.user_settings.coach_tips_enabled = false
	app.autosave_slot_id = "test_event_decisions"
	await _change_tables()
	app.user_settings.reduce_motion = true
	for choice in ["lay_low", "act_natural"]:
		await _sweep(choice)
	for choice in ["freeze", "slip_away", "stand_still", "buy_confusion", "give_back"]:
		await _blackout(choice)
	for choice in ["finish_one", "pay_again", "refuse"]:
		await _inspector(choice)
	_rare_events()
	_crew_drop()
	_bank_shot()
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	quit(int(not failures.is_empty()))


func _expect(ok: bool, message: String) -> bool:
	if not ok:
		failures.append(message)
	return ok


func _grand() -> bool:
	if not _expect(app.start_foundation_run("Moon", {"modifiers": {"home_archetype_id": "back_alley"}}, false), "Run failed to start"):
		return false
	var run := app.run_state
	run.bankroll = 200
	run.narrative_flags[RunState.GRAND_CASINO_INVITATION_EVENT_ID] = true
	run.world_map = WorldMap.unlock_runtime_nodes(run.world_map, [GRAND])
	if not _expect(app.generator.travel_environment_result(run, GRAND, true).get("ok", false) \
			and run.buy_grand_casino_chips(100).get("ok", false), "Could not fund the Grand Casino visit"):
		return false
	run.event_cadence.visit_should_fire = false
	run.rourke_current_room = GRAND
	run.rourke_actions_until_move = 5
	run.rourke_off_floor_actions = 0
	run.add_suspicion("test", 25 - run.suspicion_level())
	app._refresh()
	return _expect(app.activate_interactable_object("game:blackjack"), "Could not open Blackjack")


# Use the normal trigger checks with competing events already resolved.
func _roll(id: String) -> bool:
	var run := app.run_state
	var room := RunState.environment_context_snapshot(run.current_environment)
	var resolved: Array = room.get("resolved_event_ids", []).duplicate()
	for event: Dictionary in app.library.action_trigger_event_candidates_readonly():
		if event.id not in [id, "lights_out_move", "lights_out_return"]:
			resolved.append(event.id)
	room.resolved_event_ids = resolved
	run.event_cadence.visit_should_fire = true
	run.event_cadence.visit_min_action = 0
	run.event_cadence.rng_state = 1741 # First roll is 12.
	var context := app.talk_queue._event_action_trigger_context("game_action")
	context.turns = 3
	app.talk_queue.enqueue_triggered_events_for_context("game_action", context, room)
	return run.triggered_event_pending(id)


func _offer(id: String) -> bool:
	return _expect(_roll(id) and app._show_next_pending_triggered_event() and app.pending_event_choice_popup_snapshot.get("event_id") == id, "Missing event " + id)


func _press(choice: String) -> bool:
	for control: Control in app._event_choice_focus_controls():
		if control is Button and control.get_meta("choice_id", "") == choice:
			control.pressed.emit()
			for frame in range(90):
				if not app.event_choice_resolution_pending:
					return true
				await process_frame
			break
	return _expect(false, "Could not choose %s in %s" % [choice, app.pending_event_choice_popup_snapshot.get("event_id")])


func _change_tables() -> void:
	if not _grand() or not _offer(CAMERA):
		return
	var run := app.run_state
	if not await _press("change_table") or not await _press("back"):
		return
	_expect(run.triggered_event_pending(CAMERA) and run.suspicion_level() == 25 and app.current_game_state_key == "blackjack",
		"Backing out of the picker spent the camera decision")
	if not await _press("change_table") or not await _press("game:craps"):
		return
	_expect(not run.triggered_event_pending(CAMERA) and app.current_screen == app.SCREEN_GAME \
		and app.current_game != null and app.current_game.get_id() == "craps" and app.current_game_state_key == "craps",
		"Choosing Craps left the player at the wrong table")
	_expect(run.suspicion_level() == 7 and run.bankroll == 100 and run.grand_casino_chips == 100,
		"The camera switch changed a wallet or failed to shed Heat")


func _sweep(choice: String) -> void:
	if not _grand():
		return
	var run := app.run_state
	run.rourke_off_floor_actions = 2
	_expect(not _roll("pit_boss_sweep"), "An absent pit boss offered a stack")
	run.rourke_off_floor_actions = 0
	var clock := run.game_clock_minutes
	if not _offer("pit_boss_sweep") or not await _press(choice):
		return
	var take := choice == "act_natural"
	_expect(run.bankroll == 100 and run.grand_casino_chips == (135 if take else 100) \
		and run.suspicion_level() == (45 if take else 5) and run.game_clock_minutes == clock + (0 if take else 30) \
		and run.narrative_flags.get("grand_casino_attention_pit_boss_sweep") == take, "Incorrect sweep outcome for " + choice)


func _blackout(choice: String) -> void:
	if not _grand():
		return
	var run := app.run_state
	var cash := 30 if choice == "give_back" else 31
	run.bankroll = cash
	if not _offer("lights_out"):
		return
	if choice == "freeze":
		await _press(choice)
		_expect(app.current_game != null and not app._event_choice_popup_is_visible() \
			and run.active_heat_cooldown_actions() == 4 and run.active_heat_cooldown_per_action() == 3, "Staying still failed to resume and cool play")
		return
	if not await _press("move"):
		return
	_expect(run.pit_boss_watch_status().get("temporary_modifier") == "lights_out", "Staff could watch the move in the dark")
	if choice == "slip_away":
		await _press(choice)
		_expect(app.current_game == null and app.current_screen == app.SCREEN_ENVIRONMENT and not app._event_choice_popup_is_visible() \
			and run.grand_casino_chips == 100 and run.suspicion_level() == 4, "Slipping away did not lose the camera and leave the game")
		return
	if choice == "give_back":
		# Temporary chips would cross Rourke's dirty-money threshold.
		var target := int(run.demo_objective_status().high_roller_net_winnings)
		run.narrative_flags["grand_casino_cheat_evidence"] = true
		run.narrative_flags["grand_casino_entry_bankroll"] = run.grand_casino_total_money() - target + 1
	if not await _press("pocket_chips"):
		return
	_expect(not run.rourke_showdown_pending_or_active(), "Rourke interrupted the unfinished recount")
	_expect(run.grand_casino_chips == 140 and run.bankroll == cash and run.narrative_flags.get("lights_out_unwatched_actions") == 0,
		"The lights did not return with the chips in hand")
	if choice == "stand_still":
		var saved := run.to_dict()
		app._hide_event_choice_popup()
		run.from_dict(saved)
		_expect(app._show_next_pending_triggered_event(), "Restoring the pending recount lost the choice")
		_expect(not app.resolve_event_choice("lights_out_move", "pocket_chips").get("ok", false), "Replay took a second stack")
	if not await _press(choice):
		return
	if choice == "give_back":
		_expect(not run.rourke_showdown_pending_or_active(), "Returning the chips left a false summons")
	# Three steps also earn one point of normal turn cooling.
	_expect(run.bankroll == (1 if choice == "buy_confusion" else cash) and run.grand_casino_chips == (100 if choice == "give_back" else 140) \
		and run.suspicion_level() == (48 if choice == "stand_still" else 24) and run.narrative_flags.get("lights_out_return_counted", false) \
		and app.current_screen == app.SCREEN_GAME and not app._event_choice_popup_is_visible(), "Incorrect recount for " + choice)


func _inspector(choice: String) -> void:
	if not _expect(app.start_foundation_run("INSPECTOR", {}, false), "Could not start the inspector run"):
		return
	var run := app.run_state
	run.start_new("INSPECTOR")
	run.game_clock_minutes = 720
	run.set_environment({"id": "inspector_bar", "display_name": "Roadside Bar", "archetype_id": "bar", "kind": "casino",
		"game_ids": ["bar_dice"], "travel_hooks": ["corner_store"], "event_ids": ["rowdy_regular"]})
	app._set_current_screen(app.SCREEN_ENVIRONMENT)
	app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)
	app._refresh()
	run.add_suspicion("test", 20)
	run.bankroll = 20
	_expect(not _roll("health_inspector"), "The inspector demanded the player's last dollar")
	run.bankroll = 100
	if not _offer("health_inspector"):
		return
	if choice == "finish_one":
		await _press(choice)
	else:
		await _press("slip_twenty")
		_expect(run.bankroll == 80 and run.suspicion_level() == 30 and run.narrative_flags.get("health_inspector_bribed", false), "Bad first bribe")
		run.event_cadence_advance_actions(RunState.EVENT_CADENCE_GLOBAL_GAP_ACTIONS)
		run.event_cadence_begin_visit({"id": "bar_return"})
		if not _offer("inspector_return") or not await _press(choice):
			return
		if choice == "pay_again":
			_expect(run.bankroll == 45 and run.suspicion_level() == 14 and not run.narrative_flags.get("health_inspector_closing_actions", 0),
				"Second payment failed to keep the bar open")
			return
		_expect(run.bankroll == 80 and run.suspicion_level() == 44, "Refusal moved cash or lost Heat")
	_expect(run.narrative_flags.get("health_inspector_closing_actions") == 1 and run.current_environment.id == "inspector_bar",
		"The notice consumed the promised final action")
	_expect(app.resolve_event_choice("rowdy_regular", "blend_in").get("ok", false) and run.narrative_flags.get("health_inspector_forced_travel", false) \
		and run.current_environment.archetype_id == "corner_store" and not run.narrative_flags.get("health_inspector_closing_actions", 0),
		"Last move did not resolve and then leave the bar after " + choice)


func _side_run(seed_text: String = "SIDE-95") -> RunState:
	var run := RunState.new()
	run.start_new(seed_text)
	run.set_environment({"id": "pump", "archetype_id": "gas_station_casino", "kind": "casino", "turns": 2})
	run.event_cadence_advance_actions(3)
	run.event_cadence.visit_should_fire = true
	run.bankroll = 100
	run.change_baseline_luck(3 - run.baseline_luck)
	run.add_suspicion("test", 40)
	return run


func _resolve(run: RunState, id: String, choice: String, minutes: int = 0) -> void:
	var event := EventModule.new()
	event.setup(app.library.event(id), app.library)
	if id != EXIT:
		run.enqueue_triggered_event(id, "game_action", {"trigger": "action", "turns": 2})
	var entry := run.begin_triggered_event_resolution(run.next_pending_triggered_event())
	var context: Dictionary = entry.get("context", {})
	var room: Dictionary = context.get("environment_snapshot", run.current_environment)
	var clock := run.game_clock_minutes
	_expect(entry.get("event_id") == id and event.can_trigger(run, room, context) and event.choices(run, room).size() == 2, "Unavailable choice " + id)
	var result := event.resolve(run, room, choice)
	run.complete_triggered_event_resolution(id)
	_expect(result.get("ok", false) and run.game_clock_minutes == clock + minutes \
		and not event.resolve(run, room, choice).get("ok", false), "Wrong time or duplicate settlement for " + choice)


func _rare_events() -> void:
	# These seeds give rolls 0 and 1 on the same visit, either side of the 1% gate.
	var run := _side_run()
	var quiet := _side_run("SIDE-44")
	for id in ["machine_jam", EXIT, "lay_low_booth", "door_bribe", BONUS]:
		var event := app.library.event(id)
		var source := "travel" if id == EXIT else "game_action"
		_expect(run.event_cadence_allows_world_event(id, event.trigger.type, source, event) \
			and not quiet.event_cadence_allows_world_event(id, event.trigger.type, source, event), "Wrong visit gate for " + id)
	_resolve(run, "machine_jam", "wait", 30)
	run.advance_environment_turns(3)
	_expect(run.suspicion_level() == 20 and run.active_heat_cooldown_actions() == 0, "Repair failed to cool three moves plus passive decay")
	_resolve(quiet, "machine_jam", "push")
	_expect(quiet.suspicion_level() == 58, "Forcing the machine failed to draw attention")
	run = _side_run()
	run.change_drunk(50 - RunState.DRUNK_ABSORPTION_INITIAL_POINTS)
	run.change_pending_drunk_absorption(25 + RunState.DRUNK_ABSORPTION_INITIAL_POINTS)
	_resolve(run, "lay_low_booth", "sit_out", 45)
	_expect(run.suspicion_level() == 15 and run.drunk_level == 15 and run.pending_drunk_absorption_amount() == 5, "Coffee failed to cool Heat and both drink meters")
	run = _side_run()
	_resolve(run, "lay_low_booth", "keep_moving")
	_expect(run.bankroll == 135 and run.suspicion_level() == 58, "Prize failed to pay under the spotlight")
	run = _side_run()
	run.bankroll = 31
	_resolve(run, "door_bribe", "pay")
	_expect(run.bankroll == 1 and run.suspicion_level() == 15 and not run.is_terminal(), "Wrong door payment")
	run = _side_run()
	_resolve(run, "door_bribe", "walk_past")
	_expect(run.bankroll == 100 and run.suspicion_level() == 58, "Walking past failed to draw attention")
	run = _side_run()
	var before := run.rng_state
	_resolve(run, BONUS, "pocket")
	_expect(run.bankroll == 125 and run.rng_state == before, "Taking the bonus should pay without a coin toss")
	for seed_state in [19, 50]: # The two rolls on either side of 50%.
		run = _side_run()
		run.rng_state = seed_state
		_resolve(run, BONUS, "press")
		_expect(run.bankroll == (150 if seed_state == 19 else 100), "The flip must risk only the bonus")
	for choice in ["slip_out", "rush"]:
		_exit_choice(choice)


func _exit_choice(choice: String) -> void:
	var host := FoundationMain.new()
	host.library = app.library
	var run := _side_run()
	host.run_state = run
	var room := RunState.environment_context_snapshot(run.current_environment)
	var visit := run.event_cadence.duplicate(true)
	var source := run.current_suspicion_location_id()
	var heat := run.suspicion_level()
	run.set_environment({"id": "motel", "archetype_id": "motel", "kind": "shop", "turns": 2})
	run.add_suspicion("test", 40)
	var context := {"type": "travel", "trigger": "travel", "source": "travel", "turns": 2, "travel_method_kind": "walk"}
	_expect(host.talk_queue.enqueue_triggered_events_for_context("travel", context, room, visit) \
		and visit.visit_event_count == 1 and run.event_cadence.visit_event_count == 0, "Exit took the wrong room's visit slot")
	_resolve(run, EXIT, choice, 20 if choice == "slip_out" else 0)
	_expect(run.suspicion_level() == 40 and run.suspicion_level_for_environment_id(source) == heat + (20 if choice == "rush" else 0),
		"Exit Heat went to the wrong room")
	if choice == "slip_out":
		_expect(run.active_heat_cooldown_actions() == 3 and run.active_heat_cooldown_per_action() == 7, "Stairs lost the cooling period")
	host.free()


func _crew_drop() -> void:
	const Walk := preload("res://scripts/ui/rourke/blind_spots.gd")
	var walk := Walk.new()
	var outcomes: Array[bool] = []
	walk.finished.connect(func(won: bool) -> void: outcomes.append(won))
	for matched in [false, true]:
		walk.configure_seed(47)
		walk.set_parcel("marked_cards", "Marked Cards")
		walk.start(false, true)
		# Fix the corridor so both a matching pass and a wrong pass are possible.
		walk._open = [Walk.FORK, Walk.TOP, Walk.MIDDLE]
		walk.play(0)
		walk.play(0)
		walk.play(1)
		if not _expect(walk._at_desk() and not walk.choices().is_empty(), "The walk settled before handing off to the Crew"):
			break
		walk.play(walk._runner if matched else (walk._runner + 1) % 3)
		walk.play(0)
	_expect(outcomes == [false, true], "Only the matching runner should earn the walk bonus, once")
	walk.free()


func _bank_shot() -> void:
	const Bank := preload("res://scripts/ui/rourke/bank_shot.gd")
	var board := Bank.new()
	var outcomes: Array[bool] = []
	board.finished.connect(func(won: bool) -> void: outcomes.append(won))
	board.configure_seed(24)
	board.start(true, true)
	board._aim(board.origin.x)
	board.play(1)
	_expect(board.shots_left == 2 and board.sunk == 0 and outcomes.is_empty(), "A bank miss should spend one attempt")
	for shot in 2:
		# The nearest button position must work even in the smaller pockets.
		var image := Vector2(board.pocket.x, 2 * Bank.RAIL - board.pocket.y)
		var hit := board.origin.lerp(image, (board.origin.y - Bank.RAIL) / (board.origin.y - image.y))
		var steps := roundi((hit.x - board.aim_x) / Bank.AIM_STEP)
		for step in absi(steps):
			board.play(0 if steps < 0 else 2)
		board.play(1)
	board.play(1)
	_expect(outcomes == [true] and board.sunk == 2 and board.shots_left == 0, "Both banks must count, with one award for the game")
	board.free()
