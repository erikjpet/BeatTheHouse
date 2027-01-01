extends SceneTree

const MAIN := preload("res://scripts/ui/foundation_main.gd")
const REPORT := preload("res://scripts/ui/reports/run_report_view_model.gd")


class CollectionWriteFailure extends MetaCollectionService:
	func save() -> Error:
		return ERR_CANT_CREATE


class ProfileWriteFailure extends ProfileInventory:
	func save() -> Error:
		return ERR_CANT_CREATE


class RunAcknowledgementFailure extends SaveService:
	func save_run(state: RunState, slot_id: String = "autosave") -> Error:
		if bool(state.narrative_flags.get(REPORT.TAKE_HOME_ITEM_EXTRACTED_FLAG, false)):
			return ERR_CANT_CREATE
		return super.save_run(state, slot_id)


class PausedAutosave extends SaveService:
	var resume_encoding := Semaphore.new()

	func _async_save_worker(snapshot: Dictionary, slot: String, path: String, digest: String, result: Dictionary) -> void:
		resume_encoding.wait()
		super._async_save_worker(snapshot, slot, path, digest, result)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var app := MAIN.new()
	app.RunReportViewModelScript = REPORT
	var failure := _check_home_collection_baseline_luck(app)
	if failure.is_empty():
		failure = _check_container_recovery(app)
	if failure.is_empty():
		failure = _check_merchant_repair(app.library)
	if failure.is_empty():
		failure = _check_pawn_redemption(app.library)
	if failure.is_empty():
		failure = _check_loan_expiry()
	if failure.is_empty():
		failure = _check_victory_checkout(app)
	if failure.is_empty():
		failure = _check_daily_checkout(app)
	if failure.is_empty():
		failure = _check_victory_payout_cues()
	if failure.is_empty():
		failure = _check_envelope_handoff()
	if failure.is_empty():
		failure = _check_run_statement()
	if failure.is_empty():
		failure = _check_loss_closeout()
	if failure.is_empty():
		failure = _check_profile_recovery(app)
	if failure.is_empty():
		failure = _check_blackjack_autosave_frame_spacing(app)
	app.free()
	if failure.is_empty():
		failure = _check_damaged_resume_slot()
	if failure.is_empty():
		failure = _check_legacy_numbers_slip()
	if failure.is_empty():
		failure = _check_autosave_generation()
	if failure.is_empty():
		failure = await _check_frame_staged_autosave()
	if not failure.is_empty():
		push_error(failure)
	quit(0 if failure.is_empty() else 1)


func _check_merchant_repair(library: ContentLibrary) -> String:
	var run := RunState.new()
	run.start_new("CUFF-REPAIR")
	var room := EnvironmentInstance.from_archetype(library.environment_archetype("corner_store"), 0, run.create_rng(), library)
	var merchant := RunActionService.new()
	merchant.setup(library, run)
	if not run.set_environment(room.to_dict()).get("ok", false) or not merchant.shopkeeper_available():
		return "The repair fixture needs a merchant."
	run.add_item("broken_cufflinks")
	var history := run.story_log.size()
	run.bankroll = 50
	if merchant.repair_inventory_item("broken_cufflinks").ok or run.is_terminal() or run.bankroll != 50 \
			or not run.inventory.has("broken_cufflinks") or run.inventory.has("coolers_cufflinks") or run.story_log.size() != history:
		return "An unaffordable repair consumed the last dollar or changed the run."
	run.bankroll = 200
	run.add_item("coolers_cufflinks")
	if merchant.repair_inventory_item("broken_cufflinks").ok or run.bankroll != 200 or run.story_log.size() != history \
			or not run.inventory.has("broken_cufflinks") or run.inventory.count("coolers_cufflinks") != 1:
		return "Repairing into an owned pair charged cash or destroyed gear."
	run.remove_item("coolers_cufflinks")
	run.bankroll = 51
	if not merchant.repair_inventory_item("broken_cufflinks").ok or merchant.repair_inventory_item("broken_cufflinks").ok \
			or run.bankroll != 1 or run.inventory.has("broken_cufflinks") or run.inventory.count("coolers_cufflinks") != 1:
		return "A valid repair did not charge and convert gear exactly once."
	return ""


func _check_pawn_redemption(library: ContentLibrary) -> String:
	var run := RunState.new()
	run.start_new("SAL-REBUY")
	var room := EnvironmentInstance.from_archetype(library.environment_archetype("pawn_shop"), 0, run.create_rng(), library)
	var counter := RunActionService.new()
	counter.setup(library, run)
	if not run.set_environment(room.to_dict()).get("ok", false) or counter.item_offer_view_list().is_empty():
		return "The pawn fixture needs Sal's shelf."
	run.bankroll = 150
	var item: String = counter.item_offer_view_list()[0].id
	run.add_item(item)
	if not counter.pawn_inventory_item(item).ok or run.debt.is_empty() or run.carries_item(item):
		return "Sal did not take collateral in exchange for a ticket."
	var ticket: String = run.debt[0].id
	var due: int = run.debt[0].balance
	var quote := run.discounted_debt_settlement_preview(20)
	if not quote.ok or not counter.buy_item_offer(item).ok:
		return "Could not quote Sal's ticket and buy a replacement."
	var cash := run.bankroll
	var outstanding := run.debt.duplicate(true)
	var tickets := run.pawn_tickets_for_lender(RunActionService.SALS_PAWN_COUNTER_ID)
	if tickets.size() != 1 or tickets[0].enabled or run.repay_debt(ticket).ok or run.discounted_debt_settlement_preview(20).ok \
			or run.apply_discounted_debt_settlement(quote).ok or run.bankroll != cash or run.debt != outstanding or run.inventory.count(item) != 1:
		return "Sal or the Collector accepted a ticket without room to return the item."
	if not counter.sell_inventory_item(item).ok:
		return "Could not sell the replacement to make room for redemption."
	cash = run.bankroll
	if not run.repay_debt(ticket).ok or run.repay_debt(ticket).ok or run.bankroll != cash - due \
			or not run.debt.is_empty() or run.inventory.count(item) != 1:
		return "Sal did not charge and return the collateral exactly once."
	return ""


func _check_loan_expiry() -> String:
	var run := RunState.new()
	run.start_new("LATE-NOTE")
	run.bankroll = 96
	run.add_debt({"id": "note", "balance": 52, "turns_remaining": 1, "default_consequence": "forced_repayment"})
	RunState.DebtLedger.advance_debt_clocks(run, 1)
	if run.bankroll != 64 or run.suspicion_level() != 4 or run.debt.size() != 1 \
			or run.debt[0].balance != 20 or run.debt[0].status != "overdue":
		return "Expiry must take one third of cash, add four Heat and leave the balance overdue."
	var resumed := RunState.new()
	resumed.from_dict(run.to_dict())
	RunState.DebtLedger.advance_debt_clocks(resumed, 2)
	if resumed.bankroll != 64 or resumed.suspicion_level() != 4 or not resumed.repay_debt("note").ok \
			or resumed.bankroll != 44 or not resumed.debt.is_empty():
		return "An overdue note must collect only the remaining balance after Continue."
	return ""


func _check_legacy_numbers_slip() -> String:
	var book := NumbersModel.new()
	book.reset(137)
	var handle: String = book.buy_silas_tip(true).number
	if not book.buy_slip("bar", handle, 1, "straight").ok:
		return "Could not place a Numbers slip before the draw."
	var saved := book.snapshot()
	var legacy := {}
	for key in NumbersModel.LEGACY_SNAPSHOT_KEYS:
		legacy[key] = saved[key]
	legacy.slips[0].erase("physical_state")

	for seized in [false, true]:
		if not book.restore(legacy, 137):
			return "Could not load an open slip from an older save."
		if seized:
			book.confiscate_open_slips()
		var settlement := book.settlement_action(0)
		book.advance_to(settlement)
		var closed := book.snapshot()
		var resumed := NumbersModel.new()
		if not resumed.restore(closed, 137) or resumed.snapshot() != closed:
			return "Continue lost a migrated Numbers slip after it closed."
		if not resumed.advance_to(settlement + 1).is_empty() or resumed.open_slip_count() != 0:
			return "Continue replayed a closed Numbers slip."
		if seized:
			if resumed.slips[0].status != "confiscated" or resumed.slips[0].has("payout"):
				return "A confiscated Numbers slip paid out."
		else:
			if resumed.slips[0].payout <= 0:
				return "A winning Numbers slip lost its payout."
			closed.depth_causes.pop_back()
			closed.bookmaker_aftermath.clear()
			if resumed.restore(closed, 137):
				return "A migrated slip became settled with no settlement record."
	return ""


func _check_damaged_resume_slot() -> String:
	const SLOT := "damaged-resume"
	var service := SaveService.new()
	var run := RunState.new()
	run.start_new("RESUME-BACKUP")
	run.bankroll = 37
	if service.save_run(run, SLOT) != OK or service.save_run(run, SLOT) != OK:
		return "Could not prepare two generations of the saved run."
	var missing_cash := run.to_dict()
	missing_cash.erase("bankroll")
	for payload in [
		{"schema": SaveService.SAVE_SCHEMA, "version": SaveService.SAVE_VERSION, "run_state": {"bankroll": 1}},
		{"schema": SaveService.SAVE_SCHEMA, "version": SaveService.SAVE_VERSION, "run_state": missing_cash},
		missing_cash,
	]:
		var primary := FileAccess.open(service.run_save_path(SLOT), FileAccess.WRITE)
		if primary == null:
			return "Could not open the test slot."
		primary.store_string(JSON.stringify(payload))
		primary.close()
		var status := service.slot_status(SLOT)
		if not status.primary_corrupt or not status.backup_loadable:
			return "The damaged primary did not leave a usable backup."
		var restored := service.load_run(SLOT) as RunState
		if restored == null or restored.seed_text != run.seed_text or restored.bankroll != run.bankroll \
				or service.last_load_result().outcome != SaveService.LOAD_OUTCOME_BACKUP:
			return "Continue ignored the valid backup and loaded a damaged run."
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(service.backup_save_path(SLOT))) != OK:
		return "Could not remove the test backup."
	if service.load_run(SLOT) != null or service.last_load_result().outcome != SaveService.LOAD_OUTCOME_NONE:
		return "Continue accepted a damaged run without a backup."
	return ""


func _check_home_collection_baseline_luck(app: FoundationMain) -> String:
	var home := MetaCollectionService.new()
	home.add_gold(60)
	if not home.purchase_housing_upgrade().get("ok", false) or home.grant_container("backpack").is_empty():
		return "Could not set up Home and carry space for the collection luck test."
	# The third Keychain stays in storage.
	var packed_keychains: Array[String] = []
	var resolver := CollectionItemResolver.new()
	for spec: Array in [[1000, 0.0, 0.0], [1008, 1.0, 0.0], [1008, 0.0, 0.0],
			[1009, 0.0, 0.0], [1013, 0.0, 1.0], [1011, 0.0, 1.0]]:
		var instance := home.grant_instance({"itemdef_id": spec[0], "potency": spec[1],
			"resonance": spec[2], "condition": 1.0, "usage": 1.0})
		if not home.pack_instance(int(instance.instance_id)).get("ok", false):
			return "The test collection item could not be packed at Home."
		if int(spec[0]) == 1008:
			packed_keychains.append(str(resolver.resolve_run_item(instance).id))
	var stored := home.grant_instance({"itemdef_id": 1008, "potency": 1.0, "condition": 1.0, "usage": 1.0})
	var stored_id := str(resolver.resolve_run_item(stored).id)
	var modifiers := home.normal_run_start_modifiers()
	modifiers["baseline_luck_delta"] = -5
	var run := RunState.new()
	run.start_new("HOME-COLLECTION-LUCK", {"mode": "standard", "modifiers": modifiers})
	app._apply_meta_collection_loadout_to_run(run)
	app._apply_meta_collection_loadout_to_run(run)
	if run.baseline_luck != 6 or run.effective_luck() != 6 or run.carries_item(stored_id):
		return "Home did not apply each packed copy's resolved luck once and leave the stored copy inactive."
	var rolled_copy: Dictionary = run.inventory[run.available_carried_item_index(packed_keychains[0])]
	run.inventory.append(rolled_copy.duplicate(true))
	run.invalidate_inventory_effect_cache()
	if run.baseline_luck != 6:
		return "A duplicate record for the same Home instance stacked its baseline luck."
	run.inventory.pop_back()
	run.invalidate_inventory_effect_cache()
	var candidate := run.detached_host_action_candidate()
	if candidate.baseline_luck != 6:
		return "The action proposal lost earned luck or counted the Home contribution twice."
	candidate.change_baseline_luck(2)
	if not run.publish_host_action_candidate(candidate) or run.baseline_luck != 8 or int(run.to_dict().baseline_luck) != -3:
		return "The action failed to publish earned luck separately from the Home contribution."
	var practice := RunState.new()
	if not practice.restore_environment_test_player_state(run.environment_test_player_state()) or practice.baseline_luck != 8:
		return "Changing practice rooms did not preserve earned and carried luck."

	# Older saves store only earned baseline luck, alongside the resolved loadout.
	var old_shape := run.to_dict()
	old_shape["baseline_luck"] = -4
	var restored := RunState.new()
	restored.from_dict(old_shape)
	if restored.baseline_luck != 7 or restored.effective_luck() != 7:
		return "Restoring a pre-fix save did not derive its carried luck exactly once."
	if not restored.remove_available_carried_item(packed_keychains[0]) or restored.baseline_luck != 4 \
			or not restored.carries_item(packed_keychains[1]):
		return "Removing the stronger copy failed to remove only its own luck."
	# Carrying the ordinary card must not replay its one-time luck gain.
	restored.add_item("creased_luck_card")
	restored.change_baseline_luck(1)
	if restored.baseline_luck != 5:
		return "Ordinary acquisition luck was counted twice with a Home copy present."

	var service := SaveService.new()
	const SLOT := "home-collection-luck"
	if service.save_run(restored, SLOT) != OK:
		return "Could not save the Home baseline luck regression state."
	var continued := SaveService.new().load_run(SLOT) as RunState
	if continued == null or continued.baseline_luck != 5 or continued.effective_luck() != 5 \
			or continued.carries_item(packed_keychains[0]) or not continued.carries_item(packed_keychains[1]):
		return "Continuing did not preserve earned luck and the exact remaining packed copies."
	return ""


func _check_run_statement() -> String:
	var report := preload("res://scripts/ui/reports/run_report_screen.gd").new()
	report.size = Vector2(1180,666)
	root.add_child(report)
	report.set_reduce_motion(true)
	var model := {"seed":"STATEMENT","outcome":{"title":"Busted"},"money_rows":[],
		"timeline":{"travel_keyframes":[],"replay_segments":[]}}
	for i in 13:
		model.money_rows.append({"label":"Table %d" % i,"currency":"cash","net":i-4})
	report.set_report(model)
	report._next_page("money")
	report._next_page("money")
	var ok: bool = report.pages.money==2 and report._visible_rows("money")[0].net==8
	report._on_timeline_seek(0.65)
	report._next_page("money")
	ok = ok and report.pages.money==0 and is_equal_approx(report.replay_progress,0.65)
	ok = ok and report.map_canvas.visible and report.timeline_canvas.visible
	# A round trip returns to the same pin with a later arrival and a different Heat.
	model.timeline = {"start_game_clock_minutes":720,"end_game_clock_minutes":820,
		"travel_keyframes":[{"node_id":"back_alley","label":"Alley","progress":0.0},{"node_id":"bar","label":"Bar","progress":0.4},{"node_id":"back_alley","label":"Alley","progress":0.8}],
		"replay_segments":[{"kind":"travel","leg_index":1,"from_node_id":"bar","to_node_id":"back_alley","from_label":"Bar","to_label":"Alley","start_progress":0.6,"end_progress":0.8}],
		"heat_samples":[{"progress":0.2,"heat_value":0},{"progress":0.6,"heat_value":75},{"progress":0.6,"heat_value":51},{"progress":0.8,"heat_value":23}]}
	var city := {"nodes":[{"id":"back_alley","position":{"x":0.46,"y":0.40}},{"id":"bar","position":{"x":0.51,"y":0.67}}]}
	model.map_snapshot = REPORT.build_report_map_snapshot(city, {"visited_node_ids":["back_alley","bar","back_alley"]})
	report.set_report(model)
	# Fitting a short route must still expose the entire city after a manual zoom.
	var full_city := Rect2(Vector2.ZERO, Vector2.ONE)
	ok = ok and report.map_canvas.target_map_view_bounds_cache.is_equal_approx(full_city)
	ok = ok and report.map_canvas.zoom_map(1)
	report.buttons.fit.pressed.emit()
	ok = ok and report.map_canvas.target_map_view_bounds_cache.is_equal_approx(full_city)
	report._on_timeline_seek(0.0)
	ok = ok and report.heat < 0
	report._jump_peak()
	ok = ok and report.heat==75 and report.map_canvas.cursor.from_id=="bar" and report.map_canvas.cursor.phase=="travel"
	report._on_timeline_seek(0.6)
	ok = ok and report.heat==51
	report._step_stop(1)
	ok = ok and report.heat==23 and report.map_canvas.cursor.from_id=="back_alley" and report.map_canvas.cursor.leg_index==2
	report._step_stop(-1)
	ok = ok and is_equal_approx(report.replay_progress,0.4) and report.heat==0
	var map := report.map_canvas
	var legacy := REPORT.build_report_map_snapshot({}, {"visited_node_ids":["bar","unmapped_stop"]})
	var bar_icon := map._texture_for_node(map.nodes_by_id_cache.bar)
	ok = ok and bar_icon != null and map._texture_for_node(legacy.nodes[0]) == bar_icon
	ok = ok and map._texture_for_node(legacy.nodes[1]) == null
	for expanded in [false,true]:
		if report.expanded_map != expanded: report.toggle_map_size()
		report._on_timeline_seek(0.4)
		map._select_stop(map.local_position_for_node("back_alley") + Vector2(0,20))
		ok = ok and is_equal_approx(report.replay_progress,0.8)
	report.clear_report()
	ok = ok and report.report_model.is_empty() and report._visible_rows("money").is_empty()
	report.queue_free()
	return "" if ok else "The run statement lost recorded entries, replay position or retained a closed run."


func _check_loss_closeout() -> String:
	var model := {"run_status":RunState.RUN_STATUS_FAILED, "run_failure_reason":"", "narrative_flags":{"demo_victory":true,"_meta_heist_gold":74}}
	var definitions := REPORT.load_outcome_registry()
	for reason: String in [RunState.FAILURE_BANKROLL_ZERO, RunState.FAILURE_STRANDED, RunState.FAILURE_POLICE_CAPTURE, RunState.FAILURE_CASINO_TAKEN_OUT_BACK, RunState.FAILURE_ABANDONED]:
		model.run_failure_reason = reason
		var outcome := REPORT.build_outcome(model, definitions)
		var expected := "walkaway" if reason == RunState.FAILURE_ABANDONED else "loss"
		if outcome.kind != expected or outcome.won or outcome.key != reason or REPORT.build_meta_reward(model).visible:
			return "A terminal failure inherited a victory or lost its recorded cause."
	model.run_status = RunState.RUN_STATUS_ENDED
	if REPORT.build_outcome(model, definitions).kind != "win":
		return "A completed victory was routed as a failure."
	var closeout := preload("res://scripts/ui/run_loss_closeout.gd").new()
	root.add_child(closeout)
	var reveals := []
	closeout.reveal_report.connect(func(): reveals.append(closeout.run_id))
	for owner in [11, 12]:
		closeout.arm(owner)
		closeout.present({"kind":"loss","title":"Stranded"})
		if not closeout.covers_report(owner): return "The loss closeout did not take the handoff."
		if owner == 11:
			closeout.skip()
		else:
			closeout._process(closeout.END_AT)
		closeout.skip()
		if closeout.visible or closeout.covers_report(owner): return "The recap stayed covered after a loss."
	closeout.queue_free()
	return "" if reveals == [11,12] else "A loss handed off to the recap more than once."


func _check_envelope_handoff() -> String:
	var mat := preload("res://scripts/ui/reports/victory_checkout.gd").new()
	root.add_child(mat)
	var claims: Array = []
	var reports: Array = []
	mat.claim_requested.connect(func(kind, id): claims.append([kind,id]))
	mat.report_requested.connect(func(): reports.append(true))
	mat.present(17, RunState.CREW_HEIST_ROUTE, {"prize":"74 gold"},
		[{"marker_id":"house", "display_name":"House bag"}], [{"id":"pencil", "display_name":"Ledger pencil"}], true, true)
	mat._activate("seal")
	mat._activate("card/0")
	mat._activate("card/1")
	mat._activate("seal")
	mat._activate("seal")
	mat._activate("tear")
	var success := claims == [["hand","pencil"]] and reports.is_empty()
	mat.show_error("Try again")
	mat._activate("seal")
	mat.show_receipt("Ledger pencil")
	mat._activate("tear")
	mat._activate("tear")
	success = success and claims == [["hand","pencil"],["hand","pencil"]] and reports.size() == 1
	mat.queue_free()
	return "" if success else "The cashout envelope must claim one selected item and release the report only after storage."


func _check_blackjack_autosave_frame_spacing(app: FoundationMain) -> String:
	app._web_blackjack_presentation_work_frame = 120
	if not app._defer_web_blackjack_autosave_for_presentation(120) \
			or not app._defer_web_blackjack_autosave_for_presentation(121):
		return "Automatic saves can overlap the Blackjack action or its next presentation frame."
	app._web_blackjack_presentation_work_frame = 122
	if app._defer_web_blackjack_autosave_for_presentation(122):
		return "Continuous Blackjack presentation prevented the autosave from advancing."
	if app._defer_web_blackjack_autosave_for_presentation(124):
		return "A completed Blackjack presentation kept the autosave paused."
	return ""


func _check_autosave_generation() -> String:
	if OS.has_feature("web") and OS.has_feature("nothreads"):
		return ""
	var run := RunState.new()
	run.start_new("CORE-AUTOSAVE-GENERATION")
	var dealer := {"name": "Old dealer"}
	var table := {"dealer_profile": dealer}
	run.current_environment["game_states"] = {"blackjack": table}
	var service := PausedAutosave.new()
	const SLOT := "autosave-generation"
	if service.begin_save_run(run, SLOT) != OK:
		return "Could not begin the background autosave generation."
	# Make a live nested replacement after begin_save_run but before encoding.
	table["dealer_profile"] = {"name": "New dealer"}
	dealer["name"] = "Late mutation to the previous dealer"
	service.resume_encoding.post()
	if service.wait_for_async_save() != OK:
		return "The background autosave failed after the live table changed."
	var restored := service.load_run(SLOT) as RunState
	if restored == null or restored.current_environment.get("game_states", {}).get("blackjack", {}).get("dealer_profile", {}).get("name") != "Old dealer":
		return "Background autosave encoded a nested Blackjack change from after capture."
	return ""


func _check_frame_staged_autosave() -> String:
	# Exercise a negative zero beyond the first scan batch.
	var run := RunState.new()
	run.start_new("CORE-STAGED-AUTOSAVE")
	var library := ContentLibrary.new()
	library.load(false)
	var generator := RunGenerator.new(library)
	generator.next_environment(run, "bar", true)
	if not generator.travel_environment_result(run, "gas_station_casino", true).get("ok", false):
		return "The staged autosave fixture could not store a visited room."
	var numbers: Array = []
	numbers.resize(RunSaveCodec.WEB_SAVE_SIGNED_ZERO_SCAN_BATCH * 2 + 1)
	numbers.fill(31)
	numbers[0] = -0.0
	var packed_values := PackedInt32Array([-5, 17])
	run.story_log.append({"type": "test", "numeric_probe_values": numbers, "packed_probe_values": packed_values})
	var snapshot := run.capture_autosave_projection()
	var expected := RunSaveCodec.pack_for_storage(RunSaveCodec.encode(run.to_save_snapshot_for_encoding()))
	if not expected.get("ok", false):
		return "Could not build the reference autosave."
	var reference_text := RunSaveCodec._validated_storage_source(expected["packed"]).get_string_from_utf8()
	if not reference_text.contains('"numeric_probe_values":[-0.0,'):
		return "The reference autosave did not contain a signed zero."
	var service := SaveService.new()
	const SLOT := "frame-staged-autosave"
	var path := service.run_save_path(SLOT)
	if service._begin_web_save(snapshot, SLOT, path, "") != OK:
		return "Could not begin the frame-staged autosave."
	# A newer action may change both scalar and nested state before encoding.
	run.bankroll += 19
	numbers[0] = 17.0
	packed_values[0] = 91
	for _frame in range(128):
		await process_frame
		var result := service.poll_async_save()
		if not bool(result.get("completed", false)):
			continue
		if int(result.get("error", FAILED)) != OK:
			return "The frame-staged autosave failed validation or publication."
		break
	if service.async_save_in_flight():
		return "The frame-staged autosave did not finish."
	var installed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not installed is Dictionary or installed.get("run_state", {}).get("data", "") != expected["packed"]["data"]:
		return "The frame-staged autosave changed the canonical storage bytes."
	if service._begin_web_save(run.capture_autosave_projection(), SLOT, path, service._trusted_primary_digest(SLOT, path)) != OK \
			or service.wait_for_async_save() != OK or service.async_save_in_flight():
		return "An explicit save could not drain frame-staged autosave work."
	if not OS.has_feature("web"):
		var native_expected := RunSaveCodec.pack_for_storage(RunSaveCodec.encode(run.to_save_snapshot_for_encoding()))
		if service.begin_save_run(run, SLOT) != OK or service.wait_for_async_save() != OK:
			return "The worker could not project and install the detached generation."
		var native_installed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not native_installed is Dictionary or native_installed.get("run_state", {}).get("data", "") != native_expected["packed"]["data"]:
			return "The worker changed the canonical storage bytes."
	return ""


func _check_container_recovery(app: FoundationMain) -> String:
	app.library = ContentLibrary.new()
	app.library.load(false)
	app.run_state = RunState.new()
	app.run_state.start_new("CORE-TERMINAL", {"mode": "standard", "modifiers": {"meta_collection_enabled": true}})
	if not app.run_state.meta_collection_enabled_for_run():
		return "The terminal reward fixture could not enable the Home collection."
	app.run_state.run_status = RunState.RUN_STATUS_ENDED
	app.run_state.add_item("backpack")
	app.run_state.add_item("suitcase")
	app.autosave_slot_id = "terminal-container"
	app.save_service = RunAcknowledgementFailure.new()
	app.meta_collection_service = CollectionWriteFailure.new()
	var original_count := _container_count(app.meta_collection_service)

	var rejected: Dictionary = app.run_ending.persist_victory_container_claim("backpack")
	if bool(rejected.get("ok", false)) or _container_count(app.meta_collection_service) != original_count \
			or bool(app.run_state.narrative_flags.get(REPORT.TAKE_HOME_ITEM_EXTRACTED_FLAG, false)):
		return "A failed Home write kept or acknowledged an uncommitted container."

	app.meta_collection_service = MetaCollectionService.new()
	var interrupted: Dictionary = app.run_ending.persist_victory_container_claim("backpack")
	if bool(interrupted.get("ok", false)) or _container_count(app.meta_collection_service) != original_count + 1 \
			or bool(app.run_state.narrative_flags.get(REPORT.TAKE_HOME_ITEM_EXTRACTED_FLAG, false)):
		return "The run write did not leave one saved Home claim pending: %s" % str(interrupted)

	app.save_service = SaveService.new()
	app.run_state = app.save_service.load_run(app.autosave_slot_id) as RunState
	if app.run_state == null:
		return "No run was available to reconcile after the interrupted write."
	app.meta_collection_service = MetaCollectionService.new()
	app.meta_collection_service.load()
	var recovered: Dictionary = app.run_ending.persist_victory_container_claim("suitcase")
	var restored := app.save_service.load_run(app.autosave_slot_id) as RunState
	if not bool(recovered.get("resolved", false)) or restored == null \
			or str(restored.narrative_flags.get(REPORT.TAKE_HOME_ITEM_ID_FLAG, "")) != "backpack" \
			or _container_count(app.meta_collection_service) != original_count + 1:
		return "The stored claim failed to recover the original container exactly once."
	return ""


func _check_victory_checkout(app: FoundationMain) -> String:
	var drops := CollectionDropService.new()
	app.collection_drop_service = drops
	for route in [RunState.CREW_HEIST_ROUTE, RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID, RunState.GRAND_CASINO_SHOWDOWN_ROUTE]:
		var run := RunState.new()
		run.start_new("checkout-" + route, {"mode": "standard", "modifiers": {"meta_collection_enabled": true}})
		app.run_state = run
		app.autosave_slot_id = "checkout-" + route
		run.run_status = RunState.RUN_STATUS_ENDED
		run.narrative_flags["demo_victory"] = true
		run.narrative_flags["demo_victory_route"] = route
		run.narrative_flags["grand_casino_duel_cashed_chip_amount"] = 78
		run.crew_heist_state = {"status": "completed", "payout": 750}
		run.add_item("creased_luck_card")
		var meta := app.meta_collection_service
		var before := meta.snapshot()
		drops.stock_sal_after_success(run, meta)
		drops.ensure_run_end_pending_bags(run)
		var prepared := drops.prepare_terminal_special_outcome(run, meta)
		if not prepared.get("ok") or not drops.commit_terminal_special_outcome(run, meta).get("ok"):
			return "Could not settle the ending prize."
		var settled := meta.snapshot()
		if route == RunState.CREW_HEIST_ROUTE and int(settled.gold_balance) - int(before.gold_balance) != 75:
			return "The heist cut was not deposited as gold."
		if route == RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID and run.narrative_flags.get(drops.PLAYERS_CARD_REWARD_FLAG, {}).get("instance_data", {}).get("tier_reached") != "gold":
			return "The Gold ending did not mint its stamped card."
		if route == RunState.GRAND_CASINO_SHOWDOWN_ROUTE and run.narrative_flags.get(drops.GRAND_CASINO_CHIPS_REWARD_FLAG, {}).get("stack_amount") != 78:
			return "The duel did not store the player's chip stack."
		drops.commit_terminal_special_outcome(run, meta)
		if meta.snapshot() != settled or not app._terminal_reward_selection_pending():
			return "Replaying the ending repeated the prize or bypassed the keepsake."
		var offer_id := str(run.pending_bag_markers()[0].marker_id)
		var hand_first: bool = route != RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID
		var result: Dictionary = app.run_ending.persist_victory_container_claim("creased_luck_card") if hand_first else app.run_ending.persist_victory_bag_claim(offer_id)
		if not result.get("resolved") or app._terminal_reward_selection_pending():
			return "The chosen keepsake did not settle."
		if hand_first:
			var receipt: String = run.narrative_flags[drops.SAL_STOCK_RECEIPT_FLAG]
			var instance := meta.terminal_container_claim(receipt)
			if CollectionItemResolver.new().resolve_run_item(instance).get("id") != "creased_luck_card":
				return "Carried gear lost its original playable identity."
			if not meta.pack_instance(instance.instance_id).ok:
				return "Could not pack the keepsake for the next night."
			var next_run := RunState.new()
			next_run.start_new("packed-keepsake", {"mode": "standard", "modifiers": meta.normal_run_start_modifiers()})
			app._apply_meta_collection_loadout_to_run(next_run)
			var offers := REPORT.carried_keepsake_choices(next_run.inventory, REPORT.catalog_by_id(app.library.items), next_run.challenge_modifiers().meta_collection_loadout)
			if not next_run.inventory.has("creased_luck_card") or offers.any(func(entry): return entry.id == "creased_luck_card"):
				return "Packed keepsakes must work as ordinary gear and cannot be extracted twice."
			app._apply_meta_collection_loadout_to_run(next_run)
			if next_run.baseline_luck != 1:
				return "The packed ordinary Creased Luck Card should grant its acquisition luck once."
			next_run.remove_item("creased_luck_card")
			if next_run.baseline_luck != 1:
				return "Removing the ordinary card should preserve its acquisition luck."
		var after := meta.snapshot()
		app.run_state = app.save_service.load_run(app.autosave_slot_id) as RunState
		if hand_first:
			app.run_ending.persist_victory_bag_claim(offer_id)
		else:
			app.run_ending.persist_victory_container_claim("creased_luck_card")
		if app._terminal_reward_selection_pending() or meta.snapshot() != after:
			return "A second reward was available after loading a settled choice."
	# A pre-checkout save could already have settled its other profile effects.
	var legacy := RunState.new()
	legacy.start_new("legacy-heist", {"mode": "standard", "modifiers": {"meta_collection_enabled": true}})
	legacy.run_status = RunState.RUN_STATUS_ENDED
	legacy.narrative_flags.merge({"demo_victory": true, "demo_victory_route": RunState.CREW_HEIST_ROUTE,
		drops.SPECIAL_OUTCOME_PROCESSED_FLAG: true, drops.SAL_STOCK_RECEIPT_FLAG: "sal/legacy-heist"})
	legacy.crew_heist_state = {"status": "completed", "payout": 420}
	var flags_before := legacy.narrative_flags.duplicate(true)
	var gold_before := int(app.meta_collection_service.snapshot().gold_balance)
	drops.settle_missing_victory_prize(legacy, app.meta_collection_service)
	legacy.narrative_flags = flags_before
	drops.settle_missing_victory_prize(legacy, app.meta_collection_service)
	if int(app.meta_collection_service.snapshot().gold_balance) != gold_before + 42 or int(legacy.narrative_flags.get(drops.HEIST_GOLD_FLAG, 0)) != 42:
		return "An interrupted legacy heist payout did not recover exactly once."
	return ""


func _check_daily_checkout(app: FoundationMain) -> String:
	var home := app.meta_collection_service
	var packed := home.grant_instance({"itemdef_id": 1000, "usage": 1.0})
	if not home.pack_instance(packed.instance_id).ok:
		return "Could not pack gear before starting the daily."
	var run := RunState.new()
	var daily := RunState.daily_challenge("daily-test", "DAILY-CHECKOUT", true)
	run.start_new(daily.seed_text, app.run_configuration.challenge_with_meta_home_for_run(daily.seed_text, daily))
	app.run_state = run
	app.autosave_slot_id = "daily-checkout"
	app._apply_meta_collection_loadout_to_run(run)
	if not run.inventory.is_empty() or run.meta_collection_enabled_for_run() or run.challenge_modifiers().has("meta_collection_loadout"):
		return "The daily allowed a Home loadout."
	run.add_item("ledger_pencil")
	run.run_status = RunState.RUN_STATUS_ENDED
	run.narrative_flags.merge({"demo_victory": true, "demo_victory_route": RunState.CREW_HEIST_ROUTE}, true)
	run.crew_heist_state = {"status": "completed", "payout": 750}
	var gold := int(home.snapshot().gold_balance)
	if not app.run_ending._process_terminal_meta_bag_drops() or not app._terminal_reward_selection_pending() \
			or run.pending_bag_markers().is_empty() or home.snapshot().gold_balance != gold + 75:
		return "The daily victory did not offer a keepsake and pay the heist prize."
	var offer := REPORT.build_take_home_item_reward(REPORT.snapshot_run(run), REPORT.catalog_by_id(app.library.items))
	if not offer.pending or not offer.choices.any(func(item): return item.id == "ledger_pencil"):
		return "The daily report omitted gear earned during the run."
	if not app.run_ending.persist_victory_container_claim("ledger_pencil").get("resolved", false):
		return "Could not take the daily keepsake home."
	var claim := home.terminal_container_claim(run.narrative_flags[CollectionDropService.SAL_STOCK_RECEIPT_FLAG])
	if CollectionItemResolver.new().resolve_run_item(claim).get("id") != "ledger_pencil":
		return "Home did not receive the chosen daily keepsake."
	var settled := home.snapshot()
	app.run_state = app.save_service.load_run(app.autosave_slot_id) as RunState
	if app.run_state == null or not app.run_ending._process_terminal_meta_bag_drops() \
			or app._terminal_reward_selection_pending() or home.snapshot() != settled:
		return "Continuing a completed daily reopened or duplicated its rewards."
	return ""


func _check_victory_payout_cues() -> String:
	var manifest := preload("res://scripts/core/surface_sfx_manifest.gd")
	var checkout := preload("res://scripts/ui/reports/victory_checkout.gd").new()
	var events: Array[String] = []
	checkout.payout_sound.connect(func(cue: String, _gain_db: float, profile_id: String):
		var sound: Dictionary = manifest.select_event(profile_id, cue, 1, 0)
		events.append(str(sound.get("event_id", "")))
	)
	checkout.route = RunState.CREW_HEIST_ROUTE
	checkout._prize_sound(false)
	checkout._prize_sound(true)
	checkout.route = RunState.GRAND_CASINO_SHOWDOWN_ROUTE
	checkout._prize_sound(false)
	checkout._prize_sound(true)
	checkout.free()
	var expected: Array[String] = [
		"coin_pusher_coin_metal", "coin_pusher_coin_stack", "roulette_chip_stack", "roulette_chip_sweep",
	]
	return "" if events == expected else "Victory payout cues did not resolve to their registered sounds."


func _container_count(collection: MetaCollectionService) -> int:
	var containers: Array = collection.snapshot()["owned_containers"]
	return containers.size()


func _check_profile_recovery(app: FoundationMain) -> String:
	app.run_state = RunState.new()
	app.run_state.start_new("CORE-CAREER")
	app.run_state.run_status = RunState.RUN_STATUS_FAILED
	app.run_state.run_failure_reason = RunState.FAILURE_BANKROLL_ZERO
	app.autosave_slot_id = "terminal-career"
	app.save_service = SaveService.new()
	app.profile_inventory = ProfileWriteFailure.new()
	app.run_ending.record_profile_run_result_once()
	if not app.profile_inventory.run_history.is_empty() or not app.profile_inventory.lifetime_stats.is_empty():
		return "A failed profile write left a staged career result in memory."

	app.profile_inventory = ProfileInventory.new()
	app.run_ending.record_profile_run_result_once()
	if not bool(app.run_state.narrative_flags.get("profile_run_result_recorded", false)):
		return "The terminal career result was not recorded."
	# The run acknowledgement in memory intentionally has not been saved.
	app.save_service = SaveService.new()
	app.run_state = app.save_service.load_run(app.autosave_slot_id) as RunState
	if app.run_state == null or bool(app.run_state.narrative_flags.get("profile_run_result_recorded", false)):
		return "The test failed to restore the pre-acknowledgement generation."
	app.profile_inventory = ProfileInventory.new()
	app.profile_inventory.load()
	app.run_ending.record_profile_run_result_once()
	if app.profile_inventory.run_history.size() != 1 or int(app.profile_inventory.lifetime_stats.get("total_runs", 0)) != 1:
		return "Cold Continue recorded a career result twice."
	return ""
