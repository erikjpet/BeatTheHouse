extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const Ball := preload("res://scripts/core/crystal_ball/crystal_ball_service.gd")
const Decision := preload("res://scripts/core/run_solver/decision.gd")
const Checklist := preload("res://scripts/core/crystal_ball/crystal_ball_checklist.gd")
const Offer := preload("res://scripts/core/characters/character_offer_model.gd")
const PullTabs := preload("res://scripts/games/pull_tabs.gd")
const Reveal := preload("res://scripts/ui/hud/crystal_ball_reveal.gd")
const Cargo := preload("res://scripts/core/collection/sealed_container_carry.gd")
const Observer := preload("res://scripts/core/run_solver/runtime_observer.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var app = MAIN.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.user_settings.reduce_motion = true
	app.user_settings.coach_tips_enabled = false
	var standard := RunState.standard_challenge("CRYSTAL-BALL")
	standard["modifiers"]["meta_collection_enabled"] = true
	if _check(app.start_foundation_run("CRYSTAL-BALL", standard, false), "Ordinary start failed."):
		await _ordinary(app)
	await _optional_room_tip(app)
	await _first_night(app)
	await _ending_checkpoints(app)
	await process_frame
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.free()
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _optional_room_tip(app) -> void:
	if not _check(app.start_foundation_run("CRYSTAL-BALL", {}, false), "Room tip start failed."):
		return
	var run: RunState = app.run_state
	run.bankroll = 150
	run.narrative_flags["grand_casino_invite"] = true
	run.world_map = WorldMap.unlock_nodes(run.world_map, ["grand_casino"])
	var trip: Dictionary = await app.generator.travel_environment_result(run, "corner_store", true)
	if not _check(trip.get("ok", false), "Could not reach the Corner Store."):
		return
	app._refresh()
	await process_frame
	app.inventory_ui.open_crystal_ball()
	var lines: Dictionary = app.crystal_ball_service.current()
	var reveal: Dictionary = app.crystal_ball_reveal.current_snapshot()
	var active: Array = reveal.rows.filter(func(row: Dictionary) -> bool: return row.state == "now")
	var optional: Array = reveal.rows.filter(func(row: Dictionary) -> bool: return row.state == "optional")
	var tip: Dictionary = lines.get("room_tip", {})
	_check(tip.get("id") == "event:parking_lot_tip" and app.structured_hud.crystal_ball_chip.current_snapshot().tip == tip.get("hud"),
		"The HUD skipped the free parking lot note before leaving.")
	_check(lines.get("milestone") == "gold.grand" and run.crystal_ball_memory.last_objective.decision.target == "grand_casino"
		and active.size() == 1 and active[0].step != lines.step_hud and optional.size() == 1 and not optional[0].step.is_empty(),
		"The optional note displaced the Grand Casino route or lost its explanation.")
	if reveal.open:
		app.crystal_ball_reveal.close()
		await app.crystal_ball_reveal.closed
	if not _check(app._activate_event_object("parking_lot_tip"), "The suggested note was not actionable."):
		return
	await _settle_ending_input(app)
	if not _check(app.activate_event_choice_action("parking_lot_tip", "ignore_tip"), "Could not skip the optional note."):
		return
	await _settle_ending_input(app)
	app.back_to_environment()
	await process_frame
	var resumed: Dictionary = app.crystal_ball_service.refresh_now()
	_check(not resumed.has("room_tip") and resumed.ball == reveal.ball_text and active.size() == 1 and resumed.step_hud == active[0].step,
		"Skipping the note did not restore travel advice in the same room.")


func _ending_checkpoints(app) -> void:
	await _crew_checkpoints(app)
	await _gold_checkpoints(app)
	await _rourke_checkpoints(app)


func _ending_start(app, description: String) -> bool:
	if not _check(app.start_foundation_run("REL-9DA5866E5BC3", {}, false), description + " checkpoint start failed."):
		return false
	var run: RunState = app.run_state
	run.bankroll = 250
	run.narrative_flags["grand_casino_invite"] = true
	var trip: Dictionary = await app.generator.travel_environment_result(run, "grand_casino", true)
	app._refresh()
	return _check(bool(trip.get("ok", false)), description + " checkpoint could not enter the Grand.")


func _crew_checkpoints(app) -> void:
	if not await _ending_start(app, "Crew"):
		return
	var run: RunState = app.run_state
	var state: Dictionary = RunState.CrewHeistModelScript.begin("the_count", 0)
	run.story_flags["crew_heist_count_audit_roster_read"] = true
	run.crew_heist_state = state.duplicate(true)
	await _check_ending_step(app, "crew.schedule", ["crew_prompt"], true)
	state["setup"]["schedule"] = true
	run.crew_heist_state = state.duplicate(true)
	await _check_ending_step(app, "crew.cart", ["crew_prompt"], true)
	state["setup"]["swap_cart"] = true
	run.crew_heist_state = state.duplicate(true)
	await _check_ending_step(app, "crew.live", ["crew_prompt"], true)
	state["status"] = "play"
	run.story_flags["heist_live_table_active"] = true
	var decisions := {}
	var choices := ["go_hold", "distraction_sit", "exit_dock", "begin_getaway"]
	var decision_ids := ["go", "distraction", "exit"]
	for round_index in range(choices.size()):
		state["play"] = {"round": round_index, "score": 100, "decisions": decisions.duplicate()}
		run.crew_heist_state = state.duplicate(true)
		if not _check(run._crew_heist_boundary_sync(), "Crew checkpoint could not register the Live Table."):
			return
		app._refresh()
		var before: String = await _check_ending_step(app, "crew.live", ["crew_prompt"], true)
		_check(before.begins_with(str(run.crew_heist_prompt().get("label", ""))),
			"Crew guidance did not match the current Live Table decision.")
		if not _check(app._activate_event_object("heist_live_table"), "Crew checkpoint could not open the Live Table."):
			return
		await _settle_ending_input(app)
		await _check_ending_step(app, "crew.live", ["crew_prompt"])
		app._on_talk_dock_choice_requested("heist_live_table", choices[round_index])
		await _settle_ending_input(app)
		if round_index < decision_ids.size():
			decisions = run.crew_heist_state.get("play", {}).get("decisions", {}).duplicate()
			_check(decisions.has(decision_ids[round_index]), "Crew checkpoint choice did not advance the live hand.")
			var after: String = await _check_ending_step(app, "crew.live", ["crew_prompt"])
			_check(after != before, "The choice left the same Crew hint instead of advancing to the hand.")
			app.back_to_environment()
			await _check_ending_step(app, "crew.live", ["crew_prompt"], true)
		else:
			_check(run.crew_heist_state.get("status") == "getaway", "Crew checkpoint did not start the getaway.")
			app.back_to_environment()
			await _check_ending_step(app, "crew.getaway", ["travel_to", "crew_getaway"], true)


func _gold_checkpoints(app) -> void:
	if not await _ending_start(app, "Gold"):
		return
	var run: RunState = app.run_state
	var trip: Dictionary = await app.generator.enter_grand_casino_room_result(run, "grand_casino_cage")
	if not _check(bool(trip.get("ok", false)), "Gold checkpoint could not enter the Cage."):
		return
	app._refresh()
	await _check_ending_step(app, "gold.chips", ["buy_chips"], true)
	_check(app._buy_cage_chips(50), "Gold checkpoint chip purchase failed.")
	await process_frame
	_check(app.crystal_ball_service.current().get("intent") == "travel_to", "A completed buy-in did not return guidance to the floor.")
	for tier in ["bronze", "silver", "gold"]:
		if tier == "bronze":
			app.structured_hud.crystal_ball_chip.pressed.emit()
		# Stage qualification without a bankroll or clock change to exercise the same-room cache.
		run.narrative_flags["grand_casino_players_card_ready_to_claim"] = true
		run.narrative_flags["grand_casino_players_card_ready_tier"] = tier
		var claim_hint: String = await _check_ending_step(app, "gold." + tier, ["claim_card"], tier != "bronze")
		if tier == "bronze":
			var reveal: Dictionary = app.crystal_ball_reveal.current_snapshot()
			var active: Array = reveal.rows.filter(func(row: Dictionary) -> bool: return row.get("state") == "now")
			_check(reveal.open and active.size() == 1 and active[0].get("step") == claim_hint,
				"The open reveal missed same-room Bronze qualification.")
			if reveal.open:
				app.crystal_ball_reveal.close()
				await app.crystal_ball_reveal.closed
		if not _check(app._start_linda_cage_services({}), "Gold checkpoint could not open Linda's menu."):
			return
		await _settle_ending_input(app)
		await _check_ending_step(app, "gold." + tier, ["choose"], false, "click_choice open_card")
		app._on_talk_dock_choice_requested("dialogue:linda_cage_services", "open_card")
		await _settle_ending_input(app)
		await _check_ending_step(app, "gold." + tier, ["choose"], false, "click_choice cage_claim_card")
		app._on_talk_dock_choice_requested("dialogue:linda_cage_services", "cage_claim_card")
		await _settle_ending_input(app)
		if tier == "gold":
			await _check_ending_step(app, "gold.gold", ["choose"], false, "click_choice accept_gold_card")
			app._on_talk_dock_choice_requested("dialogue:linda_gold_review", "accept_gold_card")
			await _settle_ending_input(app)
			_check(run.is_terminal(), "Accepting the Gold Card did not finish the run.")
		else:
			_check(run.demo_objective_status().get("players_card_tier") == tier, "The Cage did not award the staged tier.")
			if app.talk_dock.conversation_active:
				app._close_talk_without_effect(str(app.talk_dock.entry.get("event_id", "")))
				await _settle_ending_input(app)


func _rourke_checkpoints(app) -> void:
	if not await _ending_start(app, "Rourke"):
		return
	var run: RunState = app.run_state
	run.grand_casino_chips = 150
	run._trigger_grand_casino_showdown(run.demo_objective_status(), "forced_heat")
	app._refresh()
	var event := RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
	if not app._event_choice_popup_is_visible():
		_check(app._show_interactable_event_popup(event), "Rourke checkpoint could not present the summons.")
	await _check_ending_step(app, "rourke.answer", ["answer_rourke"])
	for choice in ["enter_back_room", "keep_everything", "face_rourke", "finish_escort"]:
		if not _check(app.activate_event_choice_action(event, choice), "Rourke checkpoint could not advance " + choice):
			return
		await _settle_ending_input(app)
		match str(run.narrative_flags.get("grand_casino_showdown_step", "")):
			"walk": await _check_ending_step(app, "rourke.prep", ["choose", "rourke_walk"])
			"pat_down": await _check_ending_step(app, "rourke.prep", ["choose", "rourke_search"])
			"interrogation": await _check_ending_step(app, "rourke.prep", ["choose", "rourke_interrogation"])
	_check(run.grand_casino_duel_active(run.current_environment), "Rourke checkpoint did not reach playable blackjack.")
	await _check_ending_step(app, "rourke.duel", ["win_duel"], true)
	_check_duel_peek(app, run)


func _check_duel_peek(app, run: RunState) -> void:
	# Exercise both decisions on the same hand, independent of the
	# render clock and of where in his sweep Rourke started.
	var game: BlackjackGame = app.current_game
	var room := run.current_environment
	var deal := game.surface_action_command("blackjack_deal", 0, false, {}, run, room)
	var session: Dictionary = deal.get("ui_state", {})
	# A natural ends before the player can peek. Give both sides a live hand.
	session["player_hands"] = [{"cards": [{"rank": 9, "suit": 0}, {"rank": 7, "suit": 1}]}]
	session["dealer_cards"] = [{"rank": 8, "suit": 2}, {"rank": 6, "suit": 3}]
	var state := game.surface_state(run, room, session)
	_check(state.get("peek_available", false), "A playable duel hand must allow a peek.")
	for clear in [false, true]:
		var found := false
		for sample in range(10000, 18000, 50):
			state["surface_time_msec"] = sample
			var focus := game._dealer_focus_for_surface_state(null, state)
			if not focus.spotlight.get("duel", false) or focus.peek_window_open != clear:
				continue
			session["surface_time_msec"] = sample
			var result := game.surface_action_command("blackjack_peek", 0, false, session, run, room)
			session = result.get("ui_state", {})
			_check(bool(session.get("dealer_hole_visible", false)) == clear, "Rourke's peek ignored the dealer's sight.")
			found = true
			break
		_check(found, "Rourke needs both a guarded card and an opening.")


func _settle_ending_input(app) -> void:
	await process_frame
	for attempt in range(150):
		var talk: Dictionary = app.talk_dock.current_snapshot()
		if app._event_response_transaction.is_empty() and app._rourke_resolution.is_empty() \
				and not bool(talk.get("typewriter_active", false)):
			return
		await process_frame


func _check_ending_step(app, milestone: String, intents: Array, gaze := false, command := "") -> String:
	app.inventory_ui.request_crystal_ball_refresh()
	await process_frame
	var lines: Dictionary = app.crystal_ball_service.current()
	var hud: String = app.structured_hud.crystal_ball_chip.current_snapshot().tip
	var step := str(lines.get("step_hud", ""))
	_check(lines.get("intent") in intents and (command.is_empty() or lines.get("command") == command),
		"%s expected %s %s, got %s (%s)." % [milestone, intents, command, lines.get("intent"), step])
	var active: Array = lines.get("rows", []).filter(func(row: Dictionary) -> bool: return row.get("state") == "now")
	_check(active.size() == 1 and active[0].get("id") == milestone and active[0].get("step") == step and hud == step,
		"%s HUD and checklist disagree. Got %s and %s." % [milestone, hud, active])
	if gaze:
		app.structured_hud.crystal_ball_chip.pressed.emit()
		var reveal: Dictionary = app.crystal_ball_reveal.current_snapshot()
		var shown: Array = reveal.rows.filter(func(row: Dictionary) -> bool: return row.get("state") == "now")
		_check(reveal.open and shown.size() == 1 and shown[0].get("step") == step, milestone + " reveal showed stale guidance.")
		if reveal.open:
			app.crystal_ball_reveal.close()
			await app.crystal_ball_reveal.closed
	return step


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
	var context: Dictionary = app._coach_context_snapshot(false)
	context.run.merge(Observer.build(app, {}, true)["checklist_run"])
	_check_data(context)
	_check_checklist(app._coach_context_snapshot(false))
	_check_reveal_curves(app.crystal_ball_reveal)
	app.inventory_ui.open_crystal_ball()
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
	_check_chaser(app, run)
	lines = app.crystal_ball_service.current()
	app.crystal_ball_reveal.close()
	await app.crystal_ball_reveal.closed
	_check(not app.crystal_ball_reveal.current_snapshot().open, "Closing left the reveal open.")
	var restored := RunState.new()
	var saved := run.to_save_snapshot()
	restored.from_dict(saved)
	_check(restored.crystal_ball_memory == run.crystal_ball_memory, "Save/load changed Crystal Ball memory.")
	app.run_state = restored
	app.inventory_ui.request_crystal_ball_refresh()
	var loaded: Dictionary = app.crystal_ball_service.refresh_now()
	_check(loaded.goal == "rourke_duel", "Continue did not retain the chosen ending.")
	var row_progress := func(row: Dictionary) -> Array: return [row.id, row.state]
	var loaded_rows: Array = loaded.get("rows", [])
	_check(loaded_rows.map(row_progress) == lines.rows.map(row_progress), "Continue changed checklist progress.")
	app.run_state = run
	await _check_advice_retry_in_same_room(app, run)
	run.remove_item("crystal_ball")
	app.inventory_ui.request_crystal_ball_refresh()
	_check(app._run_status_hud_model().objective_guidance.text != lines.step_hud, "An uncarried ball still owns HUD guidance.")
	run.add_item("fortune_cookie")
	_check(app.inventory_ui.use_global_active_item("fortune_cookie", {}) and not run.carries_item("fortune_cookie") and not app.message_label.text.is_empty(), "The cookie did not spend itself and show a fortune.")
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


func _check_chaser(app, run: RunState) -> void:
	var profile: MetaCollectionService = app.meta_collection_service
	var service = app.crystal_ball_service
	var pack := Cargo.Paper.stock_wrapper("pack", "chaser-test-pack", "Alternate", "neon", "Vince")
	var prints := Cargo.Paper.mint_pack(pack)
	var target: Dictionary = prints[0]
	var slot := Cargo.Paper.slot_key(target.type_id, target.edition, target.foil)
	_check(not profile.ticket_shelf().discoveries.has(slot), "The Chaser test must start with an undiscovered print.")
	if not _check(profile.toggle_chase_print("neon", target.type_id, target.edition, target.foil), "Could not mark an undiscovered binder print."):
		return
	var loaded_profile := MetaCollectionService.new()
	loaded_profile.load()
	_check(loaded_profile.chase_print().get("slot") == slot, "The chase print did not survive a profile reload.")
	for path in ["crew_heist", "collector", "chaser"]:
		app.crystal_ball_reveal._ask_button.pressed.emit()
		_check(service.current().get("completion_path") == path, "The marked print did not enable the Chaser in Ask Again.")
	var cargo: Dictionary = run.narrative_flags.get(Cargo.CARGO, {})
	run.narrative_flags[Cargo.CARGO] = cargo
	var wrong_pack := Cargo.Paper.stock_wrapper("pack", "chaser-wrong-pack", "Normal", "neon", "Vince")
	cargo[wrong_pack.vendor_key] = wrong_pack
	_check(service.refresh_now().get("intent") != "chase_open_pack", "The Chaser recommended opening the wrong edition.")
	var cash := run.bankroll
	run.bankroll = 10
	_check(service.refresh_now().get("objective_paused"), "The Chaser kept shopping with only the cash reserve left.")
	run.bankroll = cash
	cargo[pack.vendor_key] = pack
	var wrong_finish := target.merged({"copy_id": "chaser-wrong-finish", "foil": not target.foil}, true)
	Cargo.Trade.pocket(run, wrong_finish)
	var advice: Dictionary = service.refresh_now()
	_check(advice.get("intent") == "chase_open_pack" and not advice.get("objective_complete"),
		"The Chaser accepted the wrong finish or missed the matching pack.")
	var opened := Cargo.open_product(profile, run, pack.vendor_key, CollectionItemResolver.new())
	advice = service.refresh_now()
	_check(opened.get("ok") and advice.get("objective_complete") and advice.get("goal") == "gold_card",
		"The Chaser did not switch to extraction after opening the exact print.")
	for ticket: Dictionary in opened.get("tickets", []):
		Cargo.Trade.take(run, ticket.copy_id)
	Cargo.Trade.take(run, wrong_finish.copy_id)
	cargo.erase(wrong_pack.vendor_key)
	_check(profile.toggle_chase_print("neon", target.type_id, target.edition, target.foil), "Could not clear the chase print.")
	_check(service.refresh_now().get("completion_path") != "chaser", "The Chaser remained active after clearing its target.")
	service.refresh_now("rourke_duel")


func _check_advice_retry_in_same_room(app, run: RunState) -> void:
	app.inventory_ui.request_crystal_ball_refresh()
	var prior: Dictionary = app.crystal_ball_service.refresh_now()
	var location := run.current_world_node_id()
	var previous_drunk := run.drunk_level
	var chip: CrystalBallChip = app.structured_hud.crystal_ball_chip
	app.user_settings.reduce_motion = false
	app.inventory_ui.render_crystal_ball_chip()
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
	app.inventory_ui.request_crystal_ball_refresh()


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
		app.inventory_ui.open_crystal_ball()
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
	for name in ["config", "milestones", "tips"]:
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
	var invited := {"run": {"flags": {"grand_casino_invite": true}}}
	var earned := Checklist.build(milestones, "gold_card", invited, {}, "", {})
	var again := Checklist.build(milestones, "gold_card", invited, {}, "", earned.latched)
	var restored := Checklist.build(milestones, "gold_card", invited, {}, "", {"gold.invite": true})
	_check(earned.newly_done == ["gold.invite"] and again.newly_done.is_empty() and restored.newly_done.is_empty(),
		"An invitation should be announced only when first earned.")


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
