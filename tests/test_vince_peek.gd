extends SceneTree

# A clean look at Vince's ticket is free. A look he sees sells it at a markup.
const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const TicketRoll := preload("res://scripts/core/tickets/scratch_ticket_roll.gd")
var failures := 0
var app


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


func _run() -> void:
	OS.set_environment(MetaCollectionService.STORE_PATH_ENV, ProjectSettings.globalize_path("user://vince-peek.json"))
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.user_settings.coach_tips_enabled = false
	app.start_foundation_run("VINCE-PEEK")
	var run: RunState = app.run_state
	var room := RunGenerator.new(app.library).environment_test_result(run, {"archetype_id": "small_underground_casino", "layer_id": "club", "scenario_id": "__none"})
	check(room.get("ok", false), "Vince's room did not open")
	run.bankroll = 900
	app._refresh()
	await _settle()
	app.ticket_desk.open_table()
	await _settle()
	for caught in [false, true]:
		await _peek(run, caught)
	await _restore_vendor_choices(run)
	run.bankroll = 1
	check(not Trade.peek_offer(run, {}, 10).funded, "Vince let a broke player risk a peek")
	run.challenge_config.modifiers = {"disable_cheat_actions": true}
	check(Trade.peek_offer(run, {}, 10).is_empty(), "Vince offered a peek with cheating off")
	quit(mini(failures, 1))


func _restore_vendor_choices(run: RunState) -> void:
	var cash := run.bankroll
	app.ticket_desk._table_touch("talk", "")
	await process_frame
	var checkpoint: Dictionary = app.ui_recovery.capture()
	app.ui_recovery.restore(checkpoint)
	for button in app.talk_dock.choice_list.find_children("*", "Button", true, false):
		if button.get_meta("choice_id", "") == "exit":
			button.pressed.emit()
			check(run.pending_talk_event("vince_swap_offer").is_empty() and run.bankroll == cash, "Leaving Vince after rollback changed the sale or left it open")
			return
	check(false, "Rollback left Vince's offer without a way out")


func _settle() -> void:
	for i in 40:
		await process_frame


func _peek(run: RunState, caught: bool) -> void:
	var desk = app.ticket_desk
	var slip = desk.inspection
	var peek = slip.peek
	var binder: Dictionary = run.narrative_flags[Trade.BINDER]
	var fresh: Array = desk.table_view.sleeves.filter(func(item): return binder.has(item.id) and not binder[item.id].has("peeked"))
	if fresh.is_empty():
		check(false, "Vince has nothing to peek at")
		return
	var id := str(fresh[0].id)
	desk._table_touch("select", id)
	await _settle()
	var cash := run.bankroll
	var fine := int(slip.item.peek.fine)
	check(fine == ceili(desk._quote(id, "Ask") * 1.5), "The slip hides what a caught peek costs")
	slip.peek_button.pressed.emit()
	peek.set_process(false)
	await create_timer(0.4).timeout
	check(peek.running(), "The peek did not start")
	await _shot("vp_ready")
	var spot: Rect2 = peek._bounds(peek.patch(0))
	for step in 1500:
		var clear: int = peek.Sight.clear_for(peek.eyes, peek.now(), spot, 2000)
		if caught and clear > 300 and clear < 700 or not caught and clear > 1000:
			break
		peek.advance(20)
	peek.press(0)
	peek.advance(280)
	await _shot("vp_lift_%s" % caught)
	peek.advance(1000)
	check(not peek.verdict.is_empty() and (peek.verdict.grade == "caught") == caught, "Vince's light did not decide the peek")
	await _shot("vp_%s" % caught)
	var charge := fine if caught else 0
	check(run.narrative_flags.get(Trade.WALLET, {}).has(id) == caught and cash - run.bankroll == charge, "The peek settled at the wrong price")
	Trade.settle_peek(run, id, [0], true, app.library.scratch_ticket_types)
	check(cash - run.bankroll == charge, "One peek charged twice")
	peek.advance(3000)
	await _settle()
	check(slip.visible != caught, "The peek left the wrong view open")
	if not caught:
		check(slip.peek_button.disabled, "Vince's ticket allowed a second look")
		await _shot("vp_after")
		await _draw_every_print(run, slip)
		slip.clear()
		desk.table_view.resume_browsing()
		await _settle()


# Every game prints different symbols, and both views of a ticket must draw them.
func _draw_every_print(run: RunState, slip) -> void:
	var peek = slip.peek
	for definition: Dictionary in app.library.scratch_ticket_types:
		var ticket := TicketRoll.roll(definition, run.create_rng("print"), 0, "print", false)
		slip.item.type_id = ticket.type_id
		slip.item.peek = {"ticket": ticket, "spots": range(peek.Regions.layout_template(ticket.type_id).size()), "tries": 0}
		slip.queue_redraw()
		await process_frame
		peek.start(ticket, Rect2(420, 120, 340, 460), 0, true)
		check(not peek.regions.is_empty(), "%s has no spot to lift" % ticket.type_id)
		for spot in peek.regions.size():
			peek.spot = spot
			peek.lift = 0.6
			peek.queue_redraw()
			await process_frame
		peek.stop()


func _shot(label: String) -> void:
	var folder := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	app.ticket_desk.inspection.peek.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(label + ".png"))
