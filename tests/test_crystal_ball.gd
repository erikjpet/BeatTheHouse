extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const Ball := preload("res://scripts/core/crystal_ball/crystal_ball_service.gd")
const Decision := preload("res://scripts/core/run_solver/decision.gd")
const Checklist := preload("res://scripts/core/crystal_ball/crystal_ball_checklist.gd")
const Offer := preload("res://scripts/core/character_offer_model.gd")
const PullTabs := preload("res://scripts/games/pull_tabs.gd")
const Reveal := preload("res://scripts/ui/crystal_ball_reveal.gd")
const Cargo := preload("res://scripts/core/sealed_container_carry.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var app = MAIN.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.user_settings.reduce_motion = true
	app.user_settings.coach_tips_enabled = false
	if _check(app.start_foundation_run("CRYSTAL-BALL", {"modifiers": {"meta_collection_enabled": true}}, false), "Ordinary start failed."):
		await _ordinary(app)
	await _first_night(app)
	await process_frame
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.free()
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _ordinary(app) -> void:
	var run: RunState = app.run_state
	_check(run.carries_item("crystal_ball"), "Ordinary home start did not grant the ball.")
	_check_rare_drop()
	var lines: Dictionary = app.crystal_ball_service.refresh_now()
	if not _check(not lines.get("step_hud", "").is_empty(), "The service published no step."):
		return
	print("Crystal Ball initial compute: ", app.crystal_ball_service.last_compute_usec, " µs")
	_check(lines.get("scores", {}).size() == 3, "Ordinary advice did not score the three endings.")
	_check(app._run_status_hud_model().objective_guidance.text == lines.step_hud, "The carried step did not replace objective guidance.")
	_check_data(app._coach_context_snapshot(false))
	_check_checklist(app._coach_context_snapshot(false))
	_check_reveal_curves(app.crystal_ball_reveal)
	app._open_crystal_ball()
	var reveal: Dictionary = app.crystal_ball_reveal.current_snapshot()
	_check(reveal.open and reveal.phase == "idle" and reveal.rows.size() == lines.rows.size(), "Gaze did not open the reduced-motion checklist.")
	_check(lines.goal == "gold_card" and reveal.completion_path == "gold_card", "A fresh ball did not start on the Gold Card path.")
	var playstyles := {str(reveal.playstyle): true}
	for path: String in ["rourke_duel", "crew_heist", "collector", "gold_card", "rourke_duel"]:
		app.crystal_ball_reveal._ask_button.pressed.emit()
		lines = app.crystal_ball_service.current()
		reveal = app.crystal_ball_reveal.current_snapshot()
		_check(reveal.completion_path == path and not lines.rows.is_empty(),
			"Ask Again did not show the engine's %s path and checklist." % path)
		playstyles[str(reveal.playstyle)] = true
		if path == "collector":
			_check_collector_handoff(app, run)
	_check(playstyles.size() == 4 and not playstyles.has(""), "The paths did not have distinct recommended playstyles.")
	app.crystal_ball_reveal.close()
	await app.crystal_ball_reveal.closed
	_check(not app.crystal_ball_reveal.current_snapshot().open, "Closing left the reveal open.")
	var restored := RunState.new()
	var saved := run.to_save_snapshot()
	restored.from_dict(saved)
	_check(restored.crystal_ball_memory == run.crystal_ball_memory, "Save/load changed Crystal Ball memory.")
	app.run_state = restored
	app._request_crystal_ball_refresh()
	var loaded: Dictionary = app.crystal_ball_service.refresh_now()
	_check(loaded.goal == "rourke_duel", "Continue did not retain the chosen ending.")
	var row_progress := func(row: Dictionary) -> Array: return [row.id, row.state]
	var loaded_rows: Array = loaded.get("rows", [])
	_check(loaded_rows.map(row_progress) == lines.rows.map(row_progress), "Continue changed checklist progress.")
	app.run_state = run
	await _check_advice_retry_in_same_room(app, run)
	run.remove_item("crystal_ball")
	app._request_crystal_ball_refresh()
	_check(app._run_status_hud_model().objective_guidance.text != lines.step_hud, "An uncarried ball still owns HUD guidance.")
	run.add_item("fortune_cookie")
	_check(app._use_global_active_item("fortune_cookie", {}) and not run.carries_item("fortune_cookie") and not app.message_label.text.is_empty(), "The cookie did not spend itself and show a fortune.")
	app.back_to_environment()
	var trip: Dictionary = app.generator.travel_environment_result(run, "beach", true)
	if not _check(bool(trip.get("ok", false)), "Could not reach Par's beach room: %s" % str(trip.get("errors", []))):
		return
	app._refresh()
	var offer := Offer.view(run, app.library, "par_reading")
	var before_offer: Dictionary = app.crystal_ball_service.refresh_now()
	if _check(not offer.is_empty() and app._review_character_offer("par_reading"), "Par's reading was unavailable without the ball."):
		var cash := run.bankroll
		var minutes := run.game_clock_minutes
		var expected: Dictionary = app.crystal_ball_service.refresh_now()
		_check(expected.get("teller") == before_offer.get("teller"), "Reviewing Par's offer changed the underlying advice.")
		var response: Dictionary = app._resolve_character_offer_response("par_reading", offer.token, true)
		_check(bool(response.get("ok", false)) and run.bankroll == cash - 5 and run.game_clock_minutes == minutes + 10, "Par charged the wrong resources.")
		_check(response.get("message") == expected.get("teller"), "Par did not give the service's reading.")
		_check(app.talk_dock.entry.get("event_id") == app.PAR_READING_EVENT_ID, "The paid reading did not open the talk dock.")
		app._on_talk_dock_choice_requested(app.PAR_READING_EVENT_ID, "continue")


func _check_collector_handoff(app, run: RunState) -> void:
	var service = app.crystal_ball_service
	_check(service.current().milestone == "collector.acquire" and not service.current().objective_complete,
		"The Collector path did not start by seeking a rare wrapper.")
	var bag := Cargo.Paper.stock_wrapper("booster", "collector-test", "First Edition", "sunday", "Vince")
	var cargo: Dictionary = run.narrative_flags.get(Cargo.CARGO, {})
	run.narrative_flags[Cargo.CARGO] = cargo
	cargo[bag.vendor_key] = bag
	var advice: Dictionary = service.refresh_now()
	_check(advice.completion_path == "collector" and advice.objective_complete and advice.goal == "gold_card",
		"A sealed First Edition did not hand Collector advice to Gold Card.")
	run.narrative_flags["grand_casino_players_card_ineligible"] = true
	advice = service.refresh_now()
	_check(advice.completion_path == "collector" and advice.objective_complete and advice.goal == "rourke_duel",
		"The Collector path did not fall back to Rourke after Gold Card was blocked.")
	bag.seal_broken = true
	advice = service.refresh_now()
	_check(not advice.objective_complete and advice.milestone == "collector.acquire",
		"Breaking the seal did not restart the collectible search.")
	cargo.erase(bag.vendor_key)
	run.narrative_flags.erase("grand_casino_players_card_ineligible")


func _check_advice_retry_in_same_room(app, run: RunState) -> void:
	app._request_crystal_ball_refresh()
	var prior: Dictionary = app.crystal_ball_service.refresh_now()
	var location := run.current_world_node_id()
	var previous_drunk := run.drunk_level
	var chip: CrystalBallChip = app.structured_hud.crystal_ball_chip
	app.user_settings.reduce_motion = false
	app._render_crystal_ball_chip()
	var pulses: Array[bool] = []
	var on_tip := func(_lines: Dictionary) -> void:
		pulses.append(bool(chip.current_snapshot().pulsing))
	app.crystal_ball_service.tip_changed.connect(on_tip, Object.CONNECT_ONE_SHOT)
	run.drunk_level = 75
	app.crystal_ball_service._retry_after_settlement(app)
	await create_timer(0.5).timeout
	var next: Dictionary = app.crystal_ball_service.current()
	_check(run.current_world_node_id() == location and next.get("intent") == "sober_up"
		and chip.current_snapshot().tip != prior.get("step_hud"), "Deferred Crystal Ball advice did not reach the HUD in the same room.")
	_check(chip.current_snapshot().tip == next.get("step_hud"), "The chip did not show the refreshed advice.")
	_check(pulses == [true], "Changed advice did not pulse the Crystal Ball tab once.")
	if app.crystal_ball_service.tip_changed.is_connected(on_tip):
		app.crystal_ball_service.tip_changed.disconnect(on_tip)
	run.drunk_level = previous_drunk
	app.user_settings.reduce_motion = true
	app._request_crystal_ball_refresh()


func _first_night(app) -> void:
	var config: Dictionary = app.library.challenge_config_for("tutorial_first_card", "CRYSTAL-FIRST-NIGHT")
	if not _check(app.start_foundation_run("CRYSTAL-FIRST-NIGHT", config, false), "First Night did not start."):
		return
	var run: RunState = app.run_state
	_check(not run.carries_item("crystal_ball") and not app._item_offer("crystal_ball").is_empty() and app._item_offer("xray_glasses").is_empty(), "First Night did not offer the ball in place of the glasses.")
	var legacy := run.to_save_snapshot()
	legacy.challenge_config = legacy.challenge_config.duplicate(true)
	legacy.current_environment = legacy.current_environment.duplicate(true)
	legacy.challenge_config.modifiers.erase("tutorial_pull_tab_reveal_item")
	legacy.challenge_config.modifiers.tutorial_environment_overrides.apartment.home_profile.starting_item_pool = ["xray_glasses"]
	for offer: Dictionary in legacy.current_environment.item_offers:
		if offer.id == "crystal_ball":
			offer.id = "xray_glasses"
	var restored := RunState.new()
	restored.from_dict(legacy)
	_check(restored.tutorial_pull_tab_reveal_item() == "crystal_ball" and restored.current_environment.item_offers.any(
		func(offer: Dictionary) -> bool: return offer.id == "crystal_ball"
	), "Continue did not convert the legacy apartment pickup.")
	if not _check(app.apply_item_offer("crystal_ball"), "First Night could not pick up the ball."):
		return
	run.narrative_flags["tutorial_lessons_completed"] = {
		"tutorial_apartment_xray": true, "tutorial_inventory_xray": true,
	}
	app.user_settings.coach_tips_enabled = true
	app._configure_coach_for_run()
	app._refresh_coach_at_boundary()
	if _check(app.coach_overlay.active_lesson_id() == "tutorial_crystal_ball_intro", "The Crystal Ball lesson did not follow inventory."):
		var event_id := "tutorial_guide:tutorial_crystal_ball_intro"
		app._on_talk_dock_choice_requested(event_id, "continue")
		app._open_crystal_ball()
		_check(bool(run.narrative_flags.tutorial_lessons_completed.get("tutorial_crystal_ball_intro", false)), "Gaze did not complete the introduction.")
		var advice: Dictionary = app.crystal_ball_service.current()
		_check(advice.get("goal") == "first_night" and advice.get("milestone") == "fn.corner" \
			and not str(advice.get("command", "")).is_empty(), "The reveal did not use the engine's Corner Store decision.")
		if app.crystal_ball_reveal.is_open():
			app.crystal_ball_reveal._ask_button.pressed.emit()
			_check(app.crystal_ball_service.current().goal == "first_night", "Ask Again interrupted First Night guidance.")
			app.crystal_ball_reveal.close()
			await app.crystal_ball_reveal.closed
	var arrival: Dictionary = app.generator.travel_environment_result(run, "gas_station_casino", true)
	if _check(bool(arrival.get("ok", false)), "Could not prepare First Night's Gas Station."):
		var game = PullTabs.new()
		game.setup(app.library.game("pull_tabs"), app.library)
		var machine: Dictionary = game.generate_environment_state(run, run.current_environment, run.create_rng("crystal-pull-tabs"))
		var marked: Dictionary = game._pull_tab_item_surface_state(machine, run)
		_check(marked.xray_available and not marked.xray_target.is_empty(), "The carried ball did not mark the scripted pull tab.")
		var ordinary := RunState.new()
		ordinary.add_item("crystal_ball")
		_check(not game._pull_tab_item_surface_state(machine, ordinary).xray_available, "The ordinary ball revealed a pull tab.")


func _check_rare_drop() -> void:
	var run := RunState.new()
	run.start_new("CRYSTAL-BALL-SILVER")
	var odds := int(Ball.data("config").rare_drop.one_in)
	var rng := RngStream.new()
	var winning_seed := 0
	for seed_value in range(1, odds * 16):
		rng.configure(RngStream.derive_seed(seed_value, 0, "crystal_ball:silver"))
		if rng.randi_range(1, odds) == 1:
			winning_seed = seed_value
			break
	if not _check(winning_seed > 0, "Could not construct a winning drop seed."):
		return
	run.rng_seed = winning_seed
	run.current_environment = {
		"archetype_id": RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID,
		"demo_objective": {"id": RunState.GRAND_CASINO_OBJECTIVE_ID},
	}
	run.narrative_flags["grand_casino_players_card_awarded_tier"] = RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE
	run.narrative_flags["grand_casino_players_card_ready_to_claim"] = true
	var wager_rng := run.rng_state
	var claim := run.claim_grand_casino_players_card_tier()
	_check(claim.get("tier") == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_SILVER and run.carries_item("crystal_ball"), "The winning Silver claim did not grant a carried ball: %s" % claim.get("message", ""))
	_check(not run.claim_grand_casino_players_card_tier().get("ok", false) and run.rng_state == wager_rng, "Silver could be claimed twice or the drop advanced the wager RNG.")


func _check_data(context: Dictionary) -> void:
	for name in ["config", "milestones", "sources", "tips"]:
		_check(not Ball.data(name).is_empty(), "Missing Crystal Ball data: %s" % name)
	var tips: Dictionary = Ball.data("tips").intents
	for intent in Decision.INTENTS:
		var lines: Dictionary = tips.get(intent, {})
		for field in ["hud", "ball", "teller", "cookie"]:
			_check(not str(lines.get(field, "")).is_empty(), "%s lacks %s wording." % [intent, field])
		_check(str(lines.get("hud", "")).length() <= 44 and str(lines.get("ball", "")).length() <= 30, "%s exceeds its wording caps." % intent)
	for rows in Ball.data("milestones").values():
		if not rows is Array:
			continue
		for row in rows:
			for condition in ["done_when", "skip_when", "show_when"]:
				for predicate in row.get(condition, []):
					var value: Variant = context
					for segment in str(predicate.path).split("."):
						value = value.get(segment) if value is Dictionary else null
					_check(value != null, "Unresolved milestone path: %s" % predicate.path)


func _check_checklist(context: Dictionary) -> void:
	var milestones := Ball.data("milestones")
	context.run.grand_casino_chips = 10
	context.run.heat = 90
	var first := Checklist.build(milestones, "gold_card", context, Decision.make("", "steady"), "step", {})
	_check(first.latched.has("gold.chips") and first.rows[0].state == "warn", "Checklist did not record chips or prioritize survival.")
	context.run.grand_casino_chips = 0
	var later := Checklist.build(milestones, "gold_card", context, Decision.make("", "steady"), "step", first.latched)
	_check(later.latched.has("gold.chips"), "Checklist dropped a completed milestone.")


func _check_reveal_curves(reveal) -> void:
	var timeline: Dictionary = reveal.timeline
	var before: float = timeline.shake_start - 1.0
	var after: float = timeline.shake_end + 1.0
	_check(Reveal.shake_at(before, timeline, reveal.shake_tuning).is_zero_approx(), "Shake is active outside its opening boundary.")
	_check(Reveal.shake_at(after, timeline, reveal.shake_tuning).is_zero_approx(), "Shake is active after settling.")
	_check(is_zero_approx(Reveal.rise_at(before, timeline)) and is_equal_approx(Reveal.rise_at(timeline.rise_end, timeline), 1.0), "Rise does not reach its endpoints.")
	var previous := 0.0
	for sample in range(21):
		var angle := Reveal.mist_turns_at(timeline.glow_end * sample / 20.0, timeline, reveal.mist_tuning)
		_check(angle >= previous, "Mist rotation reversed.")
		previous = angle


func _check(condition: bool, failure: String) -> bool:
	if not condition:
		failures.append(failure)
	return condition
