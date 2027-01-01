extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Catalog := preload("res://scripts/core/collection/collectible_catalog.gd")
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Cargo := preload("res://scripts/core/collection/sealed_container_carry.gd")
var failures := 0


class FailingProfile extends MetaCollectionService:
	var reject_next := false

	func save() -> Error:
		if reject_next:
			reject_next = false
			return ERR_CANT_CREATE
		return super.save()


func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment(MetaCollectionService.STORE_PATH_ENV, ProjectSettings.globalize_path("user://economy-check-%d.json" % OS.get_process_id()))
	var types := Catalog.ticket_types()
	var resolver := CollectionItemResolver.new()
	_test_terminal_cargo()
	_test_reward_save_retry()
	_test_series()
	var economy := _measure_quotes(types)
	var defs := Catalog.itemdefs(resolver, types)
	var ids := {}
	for row: Dictionary in defs:
		check(row.itemdefid > 0 and not ids.has(row.itemdefid) and not row.marketable and not row.tradable, "Definition collision or external listing")
		ids[row.itemdefid] = true
	var app = Main.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.open_meta_home()
	var service: MetaCollectionService = app.meta_collection_service
	var second := MetaCollectionService.new()
	check(second.ticket_shelf().profile_namespace != service.ticket_shelf().profile_namespace, "Profiles share an instance namespace")
	var box := service.grant_bag(9000, "economy-box", Paper.metadata("booster", "economy-box", "Ivory"))
	var pack := service.grant_bag(9000, "economy-pack", Paper.metadata("pack", "economy-pack", "Blue"))
	var ordinary := service.grant_bag(9000, "ordinary")
	var before_box := service.snapshot()
	var in_run := MetaCollectionService.new()
	in_run._store = before_box
	in_run._rebuild_owned_instance_index()
	var alternate := RunState.new()
	alternate.start_new("BOX-CUSTODY")
	alternate.narrative_flags.scratch_run_token = "box-custody"
	in_run.pack_container(box.instance_id)
	Cargo.check_out(in_run,alternate,1)
	var run_packs: Array = Cargo.open_product(in_run,alternate,str(box.instance_id),resolver).packs
	var run_pair: Array = Cargo.open_product(in_run,alternate,run_packs[0].vendor_key,resolver).tickets
	var opened := service.open_bag(box.instance_id)
	check(opened.get("ok", false), "Cannot open booster")
	if not opened.get("ok", false):
		quit(1)
		return
	var child: Dictionary = opened.packs[0]
	var prints: Array = service.open_bag(child.instance_id).tickets
	for i in prints.size():
		check(prints[i].copy_id==run_pair[i].copy_id and prints[i].serial==run_pair[i].serial and prints[i].source_vendor_key==run_pair[i].source_vendor_key,"Opening location changed a ticket identity")
	var same_pack := child.duplicate(true)
	same_pack.instance_id = 2000
	var replay := Paper.mint_pack(same_pack)
	for i in prints.size():
		check(prints[i].payout == replay[i].payout and prints[i].foil == replay[i].foil and prints[i].type_id == replay[i].type_id, "Opening order changed committed contents")
	var named := service.collectible_inventory()
	var identity := Catalog.instance_key(named.profile_namespace, child.vendor_key)
	var item_assets := 0
	var child_tickets := 0
	for asset: Dictionary in named.assets:
		check(ids.has(asset.itemdefid) and asset.authority == "local" and not asset.properties.has("payout"), "Invalid public collectible")
		if asset.parent_asset_id == identity:
			child_tickets += 1
		elif asset.parent_asset_id == Catalog.instance_key(named.profile_namespace, box.instance_id):
			item_assets += 1
	check(child_tickets == 2 and item_assets == 4, "Lost parent box or sealed pack provenance")
	var id: String = prints[0].copy_id
	var retired: String = prints[1].copy_id
	check(service.release_shelf_copy(retired).begins_with("Copy retired") and not service.ticket_shelf().copies.has(retired), "Retirement cannot free shelf space")
	service.add_gold(200)
	service.purchase_housing_upgrade()
	Paper.toggle(service.ticket_shelf(), id, "packed", service.available_ticket_slots())
	service.pack_container(pack.instance_id)
	service.pack_container(ordinary.instance_id)
	check(service.save() == OK, "Profile commit")
	service.load()
	check(not service.open_bag(pack.instance_id).ok and not service.sale_quote("bag", ordinary.instance_id).ok, "Packed wrappers spendable at home")
	app.ticket_desk.open()
	var album: Button
	for child_control in app.ticket_desk.home_bar.get_children():
		if child_control is Button and child_control.text == "Collection album":
			album = child_control
			break
	if album == null or not album.is_visible_in_tree() or album.disabled:
		check(false, "Ticket Shelf is missing the Collection album button")
		quit(1)
		return
	album.pressed.emit()
	check(app.ticket_desk.shelf_page == app.ticket_desk.ALBUM and app.ticket_desk.rows.get_child_count() > 3, "Collection album did not display discoveries")
	app.ticket_desk.hide()
	var entered: Dictionary = app._enter_meta_location("start_run")
	check(entered.get("ok", false), "Home Start Run failed")
	# A previous full run in the same disposable campaign leaves a continue slot.
	if app.new_run_confirmation.visible:
		var qa_root := OS.get_environment("BTH_QA_RUN_DIR").replace("\\", "/").simplify_path()
		var save_dir := OS.get_user_data_dir().replace("\\", "/").simplify_path()
		if qa_root.is_empty() or not save_dir.begins_with(qa_root + "/"):
			check(false, "Existing save needs an isolated QA run directory")
			quit(1)
			return
		app.main_menu.confirm_new_run_start()
	var run: RunState = app.run_state
	check(run.meta_collection_enabled_for_run() and Paper.Trade.owned(run).has(id), "Home Start Run dropped the ticket")
	var cargo: Dictionary = run.narrative_flags.get(Cargo.CARGO, {})
	check(cargo.size() == 2 and service.ticket_shelf().container_leases.size() == 2, "Actual Home Start Run dropped sealed containers")
	if cargo.size() != 2:
		quit(1)
		return
	var env := EnvironmentInstance.from_archetype(app.library.environment_archetype("small_underground_casino"), 0, run.create_rng("economy-club"), app.library, run.challenge_config).to_dict()
	run.set_environment(env)
	# Schedule the consignment while Vince is at his table for the next two minutes.
	var hours := Paper.Trade.Terms
	run.advance_game_clock_minutes(posmod(hours.gas_phase(run)+hours.RETURN-run.game_clock_minutes,hours.PERIOD))
	var token: String = run.narrative_flags.scratch_run_token
	var backup := RunState.new()
	backup.from_dict(run.to_dict())
	app.back_to_environment()
	if run.current_environment.get("current_layer_id") != "club":
		check(app._enter_environment_layer("club"), "Cannot enter the Punchline comedy floor")
	app._refresh()
	app.ticket_desk.open()
	var previous_table: Control = app.ticket_desk.table_view
	var old_text: String = app.ticket_desk._market_clock_text(run)
	run.advance_game_clock_minutes(1)
	app.ticket_desk.tick_market(run)
	check(app.ticket_desk.table_open() and app.ticket_desk.table_view == previous_table and app.ticket_desk._market_clock_text(run) != old_text, "An unchanged bid replaced the focused trading controls")
	app.ticket_desk.close_table()
	var quote := int(app.ticket_desk.table_items[str(pack.instance_id)].price)
	var period := int(Paper.Trade.set_for(run).period)
	var cash := run.bankroll
	Cargo.sell(run, str(pack.instance_id), quote + 1, period, resolver)
	check(run.bankroll == cash, "Stale sealed quote spent")
	var sale_result := Cargo.sell(run, str(pack.instance_id), quote, period, resolver)
	Cargo.sell(run, str(pack.instance_id), quote, period, resolver)
	cargo = run.narrative_flags[Cargo.CARGO]
	check(run.bankroll == cash + quote and cargo.size() == 1 and cargo.has(str(ordinary.instance_id)), "Sealed sale %s. Bid %d, cash %d to %d, %d in cargo." % [sale_result, quote, cash, run.bankroll, cargo.size()])
	var absent_key := Catalog.instance_key(named.profile_namespace, pack.instance_id)
	check(service.collectible_inventory().reservations.size() == 3, "Home snapshot advertised checked-out assets")
	var live := service.collectible_inventory(run)
	check(live.reservations.is_empty() and not live.assets.any(func(row): return row.asset_id == absent_key), "Active inventory advertised a sold container")
	check(app.save_service.save_run(run, app.autosave_slot_id) == OK, "Cannot save consignment")
	app.open_meta_home()
	app.main_menu.confirm_delete_saved_run()
	service.load()
	check(service.sealed_container(pack.instance_id).is_empty() and not service.sealed_container(ordinary.instance_id).is_empty(), "Deleting or replacing lost an unsold copy or recreated a sold one")
	check(service.ticket_shelf().leases.is_empty() and service.ticket_shelf().copies.has(id), "Delete left packed ticket stranded")
	Cargo.reconcile(service, backup)
	Paper.reconcile_loans(service.ticket_shelf(), backup)
	check(backup.narrative_flags[Cargo.CARGO].is_empty() and not Paper.Trade.owned(backup).has(id), "Restoring an earlier run duplicated settled assets")
	backup.run_status = RunState.RUN_STATUS_ENDED
	var drops := CollectionDropService.new()
	var sibling := RunState.new()
	sibling.from_dict(backup.to_dict())
	var first := drops.stock_sal_after_success(backup, service)
	var again := drops.stock_sal_after_success(sibling, service)
	check(first.get("stocked", false) and again.get("recovered", false) and service.ticket_shelf().stocked_runs.has(token), "Rewinding restocked twice")
	var spare_pack: Dictionary = opened.packs[1]
	var missing_id: String = service.open_bag(spare_pack.instance_id).tickets[0].copy_id
	service.ticket_shelf().leases[missing_id] = "missing-slot"
	service.retire_missing_loan("ticket", missing_id, "missing-slot")
	check(service.ticket_shelf().copies.has(missing_id), "Recoverable loan retired")
	service.retire_missing_loan("ticket", missing_id, "")
	check(not service.ticket_shelf().copies.has(missing_id) and service.ticket_shelf().receipts.has("missing-slot/" + missing_id), "Missing checkout cannot be retired safely")
	var evidence := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if not evidence.is_empty():
		var measurements := FileAccess.open(evidence.path_join("ticket-prices.json"), FileAccess.WRITE)
		check(measurements != null, "Cannot write price measurements")
		if measurements != null:
			measurements.store_string(JSON.stringify(economy, "  "))
			measurements.close()
		var file := FileAccess.open(evidence.path_join("inventory-itemdefs.json"), FileAccess.WRITE)
		check(file != null, "Cannot write inventory draft")
		if file != null:
			file.store_string(JSON.stringify({"items": defs}, "  "))
			file.close()
	if failures == 0:
		print("PASS %d unique definitions, durable parentage, collection album, home entry, consignment, slot deletion, rewind and restock" % defs.size())
	quit(1 if failures else 0)


func _test_series() -> void:
	var titles := {}
	var formats := {}
	for series: String in Paper.Series.SETS:
		var seen := {}
		for product: String in Paper.PRODUCTS:
			var service := MetaCollectionService.new()
			service.add_gold(Paper.product_price(product, series))
			service.buy_ticket_product(product,series)
			var bags := service.unopened_bags()
			check(bags.size() == 1, "Could not buy %s %s with its listed price" % [series, product])
			if bags.is_empty():
				continue
			var bag: Dictionary = bags.back()
			check(bag.product == product and bag.series == series,"Sal sold a different series or format")
			formats[Catalog.wrapper_definition(bag)] = true
			var marker := RunState._normalize_pending_bag_marker(bag)
			check(marker.get("series","")==series,"Victory reward lost its series during save normalization")
			var opened := service.open_bag(bag.instance_id)
			check(opened.ok,"%s %s: %s" % [series,product,opened.get("message","")])
			for pack: Dictionary in opened.get("packs",[]):
				check(pack.series == series and pack.edition == bag.edition,"Child pack lost its printed series or edition")
				var pair := Paper.mint_pack(pack)
				check(pair.size() == 2 and pair[0].type_id != pair[1].type_id,"Invalid child pack collation")
			if product == "pack":
				check(opened.tickets.size() == 2,"Loose pack did not award two tickets")
		for i in 24:
			var key := "%s/%d" % [series,i]
			var bag := Paper.metadata("pack",key,"Blue",series)
			bag.rng_seed = key
			var pair := Paper.mint_pack(bag)
			check(pair.size()==2 and pair[0].type_id!=pair[1].type_id,"Duplicate or missing title in a pack")
			for ticket: Dictionary in pair:
				check(Paper.Series.titles(series).has(ticket.type_id) and ticket.series == series,"Out-of-series print")
				if not seen.has(ticket.type_id):
					var regions := preload("res://scripts/games/scratch_tickets/scratch_ticket_region_model.gd").build(ticket)
					check(not regions.is_empty() and regions.size()==ticket.spots.size(),"Print lost its scratch regions")
					check(not titles.has(ticket.type_id) and Catalog.ticket_definition(ticket)>0,"Title shared across series or missing its item definition")
					titles[ticket.type_id] = true
					seen[ticket.type_id] = true
		check(seen.size()==4,"A collection title could not be pulled")
	check(titles.size()==12 and formats.size()==9,"Expected twelve distinct titles and nine sealed products")
	var legacy := {"product":"pack","edition":"Blue","rng_seed":"previous","display_name":"Blue Ticket pack","bagdef_id":9000}
	var old_def := Catalog.wrapper_definition(legacy)
	Paper.refresh_legacy(legacy)
	check(Catalog.wrapper_definition(legacy)==old_def and Paper.mint_pack(legacy).size()==2,"Existing wrapper could not open under its original collectible ID")


func _measure_quotes(types: Array) -> Dictionary:
	var observations := []
	var directions := {}
	var changed_within_run := false
	for seed_index in 64:
		var run := RunState.new()
		run.start_new("ECONOMY-%d" % seed_index)
		var quote_copy := {"type_id": "lucky_7s", "copy_id": "benchmark-blue-017", "edition": "Blue", "serial": 17, "foil": false}
		var last := 0
		for period in 8:
			var value := Paper.Trade.Market.current_quote(run, types[1])
			var print_bid := Paper.Trade.Market.print_price(run, quote_copy, value, period * 30)
			observations.append({"title": value, "market": print_bid, "vince": maxi(1, roundi(print_bid * 0.8)), "collector": roundi(print_bid * 2.15)})
			quote_copy["payout"] = 100000
			check(Paper.Trade.Market.print_price(run, quote_copy, value, period * 30) == print_bid, "Sealed quote exposed hidden prize")
			directions[Paper.Trade.Market.outlook(run, "lucky_7s")] = true
			if last > 0 and last != print_bid:
				changed_within_run = true
			last = print_bid
			run.advance_game_clock_minutes(30)
		var modern := Paper.Trade.Market.histories(run, types)
		var saved := RunState.new()
		saved.from_dict(run.to_dict())
		check(Paper.Trade.Market.histories(saved, types) == modern, "Trend history changed on load")
		run.narrative_flags.erase("scratch_market_version")
		saved.from_dict(run.to_dict())
		check(not saved.narrative_flags.has("scratch_market_version") and Paper.Trade.Market.histories(saved, types) == Paper.Trade.Market.histories(run, types), "Legacy price series changed on load")
	check(directions.size() == 3 and changed_within_run, "Missing market directions")
	var report := {"seeds": 64, "sets_per_seed": 8, "copy": "Lucky 7s Blue #017, ordinary", "observations": observations.size()}
	for series: String in ["title", "market", "vince", "collector"]:
		var values := observations.map(func(row: Dictionary): return row[series])
		values.sort()
		report[series] = {"min": values.front(), "median": values[values.size() / 2], "max": values.back()}
	return report


func _test_terminal_cargo() -> void:
	for status in [RunState.RUN_STATUS_FAILED, RunState.RUN_STATUS_ENDED]:
		var service := MetaCollectionService.new()
		var run := RunState.new()
		run.start_new("same seed")
		run.narrative_flags.scratch_run_token = "terminal/" + str(status)
		var kept := service.grant_bag(9000, "kept")
		var sold := service.grant_bag(9000, "sold")
		service.pack_container(kept.instance_id)
		service.pack_container(sold.instance_id)
		Cargo.check_out(service, run, 2)
		var shelf := service.ticket_shelf()
		check(not service.open_bag(kept.instance_id).ok and not service.sale_quote("bag", sold.instance_id).ok, "Loan spent at home")
		run.narrative_flags[Cargo.CARGO].erase(str(sold.instance_id))
		run.run_status = status
		check(Cargo.settle(service, run) and not Cargo.settle(service, run), "Terminal cargo settlement repeated")
		check(shelf.container_leases.is_empty() and service.sealed_container(sold.instance_id).is_empty() and service.sealed_container(kept.instance_id).rng_seed == "kept", "Terminal cargo changed identity or returned a sale")


func _test_reward_save_retry() -> void:
	var original_path := OS.get_environment(MetaCollectionService.STORE_PATH_ENV)
	OS.set_environment(MetaCollectionService.STORE_PATH_ENV, ProjectSettings.globalize_path("user://economy-reward-retry.json"))
	var profile := FailingProfile.new()
	check(profile.save() == OK, "Cannot create reward fixture")
	var wrapper := {"product":"pack","vendor_key":"retry-fixture"}
	profile.reject_next = true
	check(not profile.break_wrapper_seal(wrapper) and not profile.ticket_shelf().broken_seals.has("retry-fixture"), "Failed save exposed the wrapper")
	check(profile.break_wrapper_seal(wrapper), "Could not retry the seal write")
	profile.load()
	check(profile.ticket_shelf().broken_seals.has("retry-fixture"), "Seal exposure did not survive reload")
	var run := RunState.new()
	run.start_new("reward persistence")
	run.narrative_flags.scratch_run_token = "retry-victory"
	run.challenge_config = {"mode": "standard", "modifiers": {"meta_collection_enabled": true}}
	run.run_status = RunState.RUN_STATUS_ENDED
	var drops := CollectionDropService.new()
	drops.stock_sal_after_success(run, profile)
	var choices := drops.ensure_run_end_pending_bags(run)
	if choices.size() < 2:
		check(false, "Missing victory choices")
		OS.set_environment(MetaCollectionService.STORE_PATH_ENV, original_path)
		return
	var before := RunState.new()
	before.from_dict(run.to_dict())
	profile.reject_next = true
	var rejected := drops.flush_selected_pending_bag(run, profile, choices[1].marker_id)
	check(not rejected.ok and profile.unopened_bags().is_empty() and not run.pending_bag_markers().is_empty(), "Write failure removed reward or allowed a phantom grant")
	var retry := drops.flush_selected_pending_bag(run, profile, choices[1].marker_id)
	profile.load()
	var repeated := drops.flush_selected_pending_bag(before, profile, choices[0].marker_id)
	check(retry.ok and repeated.ok and profile.unopened_bag_count() == 1 and before.narrative_flags[drops.SELECTED_FLAG] == choices[1].marker_id, "Restored report granted a different choice")
	OS.set_environment(MetaCollectionService.STORE_PATH_ENV, original_path)
