extends SceneTree

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Trade := Paper.Trade
const Edition := Paper.Edition
const PrintArt := preload("res://scripts/games/scratch_tickets/scratch_ticket_background_renderer.gd")
const WrapperStock := preload("res://data/scratch_openings/after_hours_art.tres")
var failures := 0


class FailedBinderSave extends MetaCollectionService:
	func save() -> Error:
		return ERR_CANT_CREATE


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _check_print_editions(service: MetaCollectionService) -> void:
	var counts := {Edition.NORMAL:0, Edition.ALTERNATE:0, Edition.FIRST:0}
	for roll in 100:
		counts[Edition.from_roll(roll)] += 1
	check(counts[Edition.NORMAL] == 80 and counts[Edition.ALTERNATE] == 15 and counts[Edition.FIRST] == 5, "First Edition must be the rarest print")

	for edition: String in [Edition.NORMAL, Edition.ORIGINAL, "Blue", "unknown"]:
		check(WrapperStock.edition_slip({"edition":edition}) == null, "Unexpected wrapper tag for " + edition)
	check(WrapperStock.edition_slip({}) == null, "Legacy wrapper without an edition received a tag")
	var alternate_slip := WrapperStock.edition_slip({"edition":Edition.ALTERNATE})
	var first_slip := WrapperStock.edition_slip({"edition":Edition.FIRST})
	check(alternate_slip != null and first_slip != null and alternate_slip != first_slip, "Alternate and First Edition need distinct wrapper tags")
	check(WrapperStock.edition_slip({"edition":"Copper"}) == alternate_slip and WrapperStock.edition_slip({"edition":"Ivory"}) == first_slip, "Saved Alternate or First Edition wrappers lost their tag")

	for series: String in Paper.Series.SETS:
		for title: String in Paper.Series.titles(series):
			var original := PrintArt.texture_for(title, Edition.NORMAL)
			var alternate := PrintArt.texture_for(title, Edition.ALTERNATE)
			check(alternate != null and alternate != original, "Missing full Alternate plate for " + title)
		var normal := Paper.metadata("booster", series, Edition.NORMAL, series)
		normal.merge({"rng_seed":series, "bagdef_id":9000})
		var first := normal.merged({"edition":Edition.FIRST}, true)
		var original_stock := WrapperStock.print_for({"series":series})
		check(WrapperStock.print_for(normal) == WrapperStock.print_for(first), "First Edition stopped using Normal wrapper art")
		check(WrapperStock.print_for(normal) != original_stock, "Normal wrapper art fell through to Original")
		var standard := Paper.roll_contents(normal, service._collection_resolver(), RngStream.new())
		for edition: String in Edition.CURRENT:
			var wrapper: Dictionary = normal.merged({"edition":edition}, true)
			var saved: Dictionary = normal.merged({"edition":Edition.saved_name(edition)}, true)
			check(service.Collectibles.wrapper_definition(wrapper) == service.Collectibles.wrapper_definition(saved), "Existing wrapper SKU changed")
			var contents := Paper.roll_contents(wrapper, service._collection_resolver(), RngStream.new())
			for index in contents.packs.size():
				var pack: Dictionary = contents.packs[index]
				check(pack.edition == edition and pack.series == series, "Child pack lost its edition or set")
				var base := Paper.mint_pack(standard.packs[index])
				var prints := Paper.mint_pack(pack)
				for pull in prints.size():
					var card: Dictionary = prints[pull]
					var previous: Dictionary = card.merged({"edition":Edition.saved_name(edition)}, true)
					check(card.edition == edition and card.type_id in Paper.Series.titles(series), "Pack did not issue the edition and set printed on the wrapper")
					check(card.copy_id == base[pull].copy_id and card.foil == base[pull].foil and card.payout == base[pull].payout, "Edition changed the seeded pulls")
					check(Trade.variant_key(card) == Trade.variant_key(previous) and service.Collectibles.ticket_definition(card) == service.Collectibles.ticket_definition(previous), "Existing binder slot or ticket SKU changed")


func _run() -> void:
	var app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_meta_home()
	var service: MetaCollectionService = app.meta_collection_service
	_check_print_editions(service)
	_check_bundle_foil_draw(service)
	_check_developer_boxes(app, service)
	var run := RunState.new()
	run.start_new("MASTER-BINDER")
	var shelf := service.ticket_shelf()
	var initial_gold := int(service.snapshot().gold_balance)
	var firsts := []
	var blanks := 0
	var wins := 0
	var winning_copy := {}
	for n in 16:
		var bag := Paper.metadata("pack", str(n), "Blue", "roadside")
		bag.merge({"rng_seed": str(n), "instance_id": n + 1, "guaranteed_foil": true})
		for ticket: Dictionary in Paper.mint_pack(bag):
			var base := int(ticket.outcome.payout)
			Trade.pocket(run, ticket)
			if ticket.foil:
				check(ticket.payout == 2 * base, "Foil multiplier paid incorrectly after transfer")
				if base == 0: blanks += 1
				else:
					wins += 1
					if base > Trade.VINCE_REDEMPTION_FEE: winning_copy = ticket
			else: check(ticket.payout == base, "Standard ticket payout changed")
	check(blanks > 0 and wins > 0, "Expected blank and winning foil coverage")
	run.current_environment = {"id":"club", "archetype_id":"small_underground_casino", "current_layer_id":"club"}
	run.narrative_flags.vince_gas_phase = posmod(run.game_clock_minutes + 90, Trade.Terms.PERIOD)
	if not winning_copy.is_empty():
		winning_copy.settled = true
		var cash := Trade.vince_cash_quote(run)
		var gross := 2 * int(winning_copy.outcome.payout)
		check(cash.get("gross", 0) == gross, "Vince did not quote the foil prize")
		var before_cash := run.bankroll
		Trade.cash_with_vince(run, cash.get("token", ""))
		check(run.bankroll == before_cash + gross - Trade.VINCE_REDEMPTION_FEE, "Incorrect foil redemption")
		check(Trade.vince_cash_quote(run).get("gross", 0) == 0, "Foil prize redeemable twice")
	else: check(false, "Missing foil redemption case")
	Paper.merge_discoveries(shelf, run, firsts)
	check(not firsts.is_empty() and not Paper.merge_discoveries(shelf, run), "Repeat discoveries")
	app.ticket_desk.announce_discoveries(firsts.slice(0, 1))
	check(is_instance_valid(app.ticket_desk.discovery_layer) and app.ticket_desk.discovery_layer.visible, "New variant did not open its discovery popup")
	var titles := Paper.Series.titles("roadside")
	for title: String in titles:
		var copy := {"copy_id":title, "id":title, "type_id":title, "edition":"Blue", "foil":true,
			"display_name":Paper.Series.definition(title).display_name, "serial":1}
		Paper.remember(service.ticket_shelf(), title, copy)
		service.change_binder_slot("roadside", Edition.NORMAL, true, title, title, false)
	check(int(service.snapshot().gold_balance) == initial_gold + Paper.page_bonus(true), "Completed page reward")
	service.load()
	shelf = service.ticket_shelf()
	check(shelf.binder_slots.size() == 4 and Paper.loose_count(shelf) == 0, "Filed cards lost or on shelf after load")
	var title: String = titles.front()
	Paper.toggle(shelf, title, "frames")
	service.release_shelf_copy(title)
	check(shelf.frames.is_empty() and shelf.copies.has(title), "Binder custody lost")
	run.narrative_flags.scratch_run_token = "older-run"
	run.narrative_flags.scratch_loans = [title]
	Trade.pocket(run, shelf.copies[title].duplicate(true))
	Paper.reconcile_loans(shelf, run)
	check(not shelf.leases.has(title) and not Trade.owned(run).has(title), "Restored run took a filed card")
	service.change_binder_slot("roadside", "Blue", true, title, title, true)
	service.change_binder_slot("roadside", Edition.NORMAL, true, title, title, false)
	service.load()
	check(int(service.snapshot().gold_balance) == initial_gold + Paper.page_bonus(true), "Refiling repaid gold")
	app.ticket_desk.open()
	app.ticket_desk._select_home(app.ticket_desk.BINDERS)
	var binder = app.ticket_desk.rows.get_child(0)
	check(binder.get_script() == preload("res://scripts/ui/tickets/scratch_master_binder.gd"), "Home frame binder entry")
	var foil_key := Paper.slot_key(title, Edition.NORMAL, true)
	var regular_key := Paper.slot_key(title, Edition.NORMAL, false)
	check(binder.pockets.size() == 24 and binder.pockets.has(regular_key) and binder.pockets.has(foil_key), "Expected every regular variant on the same set spread")
	binder.pockets[foil_key].button.pressed.emit()
	await process_frame
	var before_removal: String = binder._series_tab.text
	binder._change(foil_key, title, true)
	check(Paper.loose_count(service.ticket_shelf()) == 1, "Home binder could not remove the print")
	check(Paper.progress(service.ticket_shelf(), binder.series).x == 3 and binder._series_tab.text != before_removal,
		"Removing a filed print should update the current set count without reopening the binder")
	# A player can switch drawers or refile while the previous print is still moving.
	app.user_settings.reduce_motion = true
	binder._change(foil_key, title, false)
	binder._change(foil_key, title, false)
	check(Paper.loose_count(service.ticket_shelf()) == 0 and binder.pockets[foil_key].mount.motion == null, "Immediate refiling in Reduce Motion")
	check(int(service.snapshot().gold_balance) == initial_gold + Paper.page_bonus(true), "Rapid refiling paid twice")
	binder._change(foil_key, title, true)
	app.ticket_desk._select_home(app.ticket_desk.WALL)
	app.ticket_desk._toggle(title, "frames")
	check(service.ticket_shelf().frames.has(title) and app.ticket_desk.wall.ids.has(title), "Wall mount did not receive the returned copy")
	app.ticket_desk._toggle(title, "frames")
	check(service.ticket_shelf().frames.is_empty() and Paper.loose_count(service.ticket_shelf()) == 1, "Mounted print did not return to the shelf")
	for n in 7:
		var id := "frame-test-%d" % n
		Paper.remember(service.ticket_shelf(),id,service.ticket_shelf().copies[title])
		Paper.toggle(service.ticket_shelf(),id,"frames")
	service.save()
	service.load()
	shelf = service.ticket_shelf()
	check(shelf.frames.size()==6 and shelf.frames.back()=="frame-test-5", "Six frame positions did not survive a reload")
	check(Paper.box_ids(shelf).has("frame-test-6") and not Paper.box_ids(shelf).has("frame-test-5"), "The seventh print must stay in the ticket box")
	Paper.toggle(shelf,"frame-test-1","frames")
	Paper.toggle(shelf,"frame-test-6","frames")
	check(Paper.box_ids(shelf).has("frame-test-1") and not Paper.box_ids(shelf).has("frame-test-6"), "Removing a print must make its mount available")
	var foil: Dictionary = service.ticket_shelf().copies[title]
	var plain := foil.duplicate()
	plain.foil = false
	var definition := Paper.Series.definition(title)
	var desk := Trade.set_for(run)
	desk.want = {"foil_series":"roadside"}
	check(Trade.listed_price(run, foil, definition, "Collector") > 0 and Trade.listed_price(run, plain, definition, "Collector") == 0, "Foil commission eligibility")
	check(absi(Trade.Market.print_price(run, foil, 20, 0) - 2 * Trade.Market.print_price(run, plain, 20, 0)) <= 1, "Foil market value")
	var failed := FailedBinderSave.new()
	for other: String in titles:
		var ticket := {"type_id":other, "edition":"Blue", "foil":false}
		Paper.remember(failed.ticket_shelf(), other, ticket)
		if other != title: failed.ticket_shelf().binder_slots[Trade.variant_key(ticket)] = other
	var before_gold := int(failed.snapshot().gold_balance)
	failed.change_binder_slot("roadside", "Blue", false, title, title, false)
	check(failed.ticket_shelf().binder_slots.size() == 3 and failed.ticket_shelf().claimed_pages.is_empty() and int(failed.snapshot().gold_balance) == before_gold, "Failed write consumed a page bonus")
	await _check_scratched_pockets(app,service)
	await _check_full_shelf_opening(app,service)
	await _check_hand_filing(app,service)
	await _check_automatic_bundle_opening(app,service)
	# Pump frames before deletion to avoid joining the loader during teardown.
	app.script_prewarm_stopping = true
	var prewarm: Thread = app.script_prewarm_thread
	while prewarm != null and prewarm.is_alive():
		await process_frame
	app.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _check_scratched_pockets(app, service: MetaCollectionService) -> void:
	var title: String = Paper.Series.titles("neon").front()
	var print_copy := {"type_id":title,"edition":"Ivory","foil":false,"id":"mint","copy_id":"mint","serial":804}
	var scratched := print_copy.merged({"id":"worn","copy_id":"worn","serial":171,"settled":true,"payout":25},true)
	var key := Trade.variant_key(scratched)
	check(Paper.slot_state(service.ticket_shelf(),key) == "Unknown","Empty unseen pocket")
	service.note_print_seen(print_copy)
	check(Paper.slot_state(service.ticket_shelf(),key) == "Seen","A spotted print should show its outline")
	var legacy := Paper.normalized({"copies":{"worn":scratched},"frames":["worn"],"packed":["worn"]})
	check(legacy.frames.is_empty() and legacy.packed.is_empty() and Paper.box_ids(legacy,true) == ["worn"] and Paper.box_ids(legacy).is_empty(),"Old marked copies should be offered for filing")
	Paper.remember(service.ticket_shelf(),"worn",scratched)
	Paper.remember(service.ticket_shelf(),"mint",print_copy)
	app.ticket_desk.open()
	check(app.ticket_desk.shelf_selection == "worn","Shelf did not present the outstanding filing choice")
	app.ticket_desk._file_shelf_copy("worn")
	var binder = app.ticket_desk.rows.get_child(0)
	check(Paper.slot_state(service.ticket_shelf(),key) == "Scratched" and binder.selected == key and Paper.gold_claims(service.ticket_shelf()).has("worn"),"Filing lost the scratched copy or prize")
	binder._confirm_discard(key,"worn","mint")
	var prompt: ConfirmationDialog = binder.find_children("*","ConfirmationDialog",false,false).back()
	prompt.get_cancel_button().pressed.emit()
	await process_frame
	check(service.ticket_shelf().binder_slots[key] == "worn","Canceling replacement lost a ticket")
	DurableStore.set_debug_force_write_failure(true)
	binder._change(key,"mint",false,"worn")
	DurableStore.reset_debug_faults()
	check(service.ticket_shelf().copies.has_all(["mint","worn"]) and service.ticket_shelf().binder_slots[key] == "worn","Failed replacement was not atomic")
	check(service.redeem_ticket_gold({"worn":1}).ok,"Filed winner was not redeemable")
	var balance := int(service.snapshot().gold_balance)
	app.ticket_desk._select_home("Wall frame")
	app.ticket_desk._file_shelf_copy("mint")
	binder = app.ticket_desk.rows.get_child(0)
	prompt = binder.find_children("*","ConfirmationDialog",false,false).back()
	prompt.get_ok_button().pressed.emit()
	await process_frame
	service.load()
	var shelf := service.ticket_shelf()
	check(Paper.slot_state(shelf,key) == "Unscratched" and shelf.binder_slots[key] == "mint" and int(shelf.copies.mint.serial) == 804 and not shelf.copies.has("worn"),"Replacement lost condition, identity or custody across reload")
	check(int(service.snapshot().gold_balance) == balance and Paper.gold_claims(shelf).is_empty(),"Replacement replayed a reward")
	binder._change(key,"mint",true)
	check(Paper.slot_state(service.ticket_shelf(),key) == "Seen" and Paper.box_ids(service.ticket_shelf()).has("mint"),"Removing an untouched print should return it and remember the pocket")
	Paper.remember(service.ticket_shelf(),"worn",scratched)
	binder._render()
	binder._change(key,"worn",false)
	binder._confirm_discard(key,"worn","")
	prompt = binder.find_children("*","ConfirmationDialog",false,false).back()
	prompt.get_ok_button().pressed.emit()
	await process_frame
	check(Paper.slot_state(service.ticket_shelf(),key) == "Seen" and not service.ticket_shelf().copies.has("worn"),"Discarding a filed ticket must only leave discovery")
	Paper.remember(service.ticket_shelf(),"duplicate",scratched.merged({"copy_id":"duplicate"},true))
	app.ticket_desk.open()
	app.ticket_desk._retire("duplicate")
	check(service.ticket_shelf().copies.has("duplicate"),"First discard press destroyed the copy")
	app.ticket_desk._retire("duplicate")
	service.load()
	check(not service.ticket_shelf().copies.has("duplicate") and Paper.slot_state(service.ticket_shelf(),key) == "Seen","Discarding from the shelf failed to persist")


func _check_developer_boxes(app, service: MetaCollectionService) -> void:
	app.settings.open_settings_menu()
	var menu: SettingsMenu = app.settings_menu
	var picker := menu.booster_collection
	var balance := int(service.presentation_snapshot().gold_balance)
	var stock: Dictionary = service.ticket_shelf().sal.duplicate()
	var granted := {}
	for i in picker.item_count:
		picker.select(i)
		var series := str(picker.get_selected_metadata())
		menu.add_booster_box.pressed.emit()
		var bags := service.unopened_bags()
		if bags.is_empty():
			check(false, "The Settings button did not add a booster")
			return
		var box: Dictionary = bags.back()
		check(box.get("series") == series and box.get("product") == "booster", "Wrong box for the selected collection")
		granted[series] = int(box.instance_id)
	check(granted.size() == Paper.Series.SETS.size() and granted.has_all(Paper.Series.SETS.keys()), "Missing booster collection")
	menu.add_booster_box.pressed.emit()
	var repeat: Dictionary = service.unopened_bags().back()
	check(int(repeat.instance_id) != granted[str(picker.get_selected_metadata())], "Repeat grant reused a box")
	app.settings.close_settings_menu()
	service.load()
	check(int(service.presentation_snapshot().gold_balance) == balance, "A developer grant spent gold")
	var saved_stock: Dictionary = service.ticket_shelf().sal
	check(saved_stock.size() == stock.size(), "A developer grant changed Sal's catalog")
	for sku: String in stock:
		check(int(saved_stock.get(sku, -1)) == int(stock[sku]), "Stock changed for %s from %s to %s" % [sku, stock[sku], saved_stock.get(sku)])
	for series: String in granted:
		check(service.sealed_container(granted[series]).get("series") == series, "Granted box did not survive reload")
	var box_id := int(repeat.instance_id)
	app.ticket_desk.open()
	var gallery = app.ticket_desk.rows.get_child(0)
	check(gallery.bags.has(str(box_id)), "Granted box missing from the home shelf")
	var pile_stock: Array = gallery.surface.pile.items
	check(pile_stock.size() == service.unopened_bags().size(), "The home pile omitted owned boxes")
	var last_slot := pile_stock.size()
	gallery.surface.get_child(last_slot).pressed.emit()
	check(app.ticket_desk.shelf_selection == str(pile_stock.back().instance_id), "Selecting a stacked carton chose a different copy")
	app.ticket_desk._open_product(box_id)
	var mat = app.ticket_desk.mat
	check(mat.seal.visible and mat.selected_wrapper == str(box_id), "Home shelf opened a different box")
	var materials = mat.get("materials")
	mat.seal._box_step(mat.seal.Wrapper.PEEL_END * 0.5)
	check(materials != null and materials.friction.stream == materials.ADHESIVE and materials.target_gain > 0,
		"Peeling a booster on the home scratch mat must drive the recorded adhesive")
	mat.seal._box_step(1.0)
	mat.seal._box_step(0.75)
	check(materials != null and materials.friction.stream == materials.HINGE,
		"Lifting the opened seal must switch the live mat to the lid recording")
	mat.seal._box_step(1.0)
	var packs := service.unopened_bags().filter(func(bag): return bag.get("source_bag_instance_id") == box_id)
	check(packs.size() == 4 and packs.all(func(bag): return bag.series == repeat.series) and service.sealed_container(box_id).is_empty(), "Opening the granted box did not produce its collection's four packs")
	if not packs.is_empty():
		mat._return_to_hand()
		mat.prepare_wrapper(str(packs.front().instance_id))
		mat.return_to_storage.pressed.emit()
	mat.hide()
	if not packs.is_empty():
		var pack_id := int(packs.front().instance_id)
		app.ticket_desk.shelf_selection = str(pack_id)
		app.ticket_desk.shelf_selection_is_bag = true
		app.ticket_desk.open()
		gallery = app.ticket_desk.rows.get_child(0)
		var sliders: Array = gallery.inspector.find_children("*","HSlider",true,false)
		check(sliders.size() == 1, "A sealed shelf pack must offer a closer look")
		if sliders.size() == 1:
			var zoom: HSlider = sliders.front()
			zoom.value = zoom.max_value
			check(app.ticket_desk.shelf_selection == str(pack_id) and service.sealed_container(pack_id) == packs.front(), "Inspecting a pack changed its selection or contents")
			gallery.surface.get_child(0).pressed.emit()
			check(gallery.inspector.find_children("*","HSlider",true,false).is_empty(), "Pack zoom followed the selection into the ticket box")
			var finder: MenuButton = gallery.shelf_section.find_children("*","MenuButton",true,false).front()
			var index: int = gallery.stock.find_custom(func(bag): return int(bag.instance_id) == pack_id)
			var slot := index+1
			check(slot in gallery.surface.pile.sections.get("pack",[]), "The loose pack was filed with another product")
			var listing := finder.get_popup()
			var entry := listing.get_item_index(slot)
			check(entry >= 0 and not listing.is_item_separator(entry), "The grouped stock finder omitted an owned pack")
			if entry >= 0: listing.id_pressed.emit(listing.get_item_id(entry))
			check(app.ticket_desk.shelf_selection == str(pack_id), "Finding a pack in the pile selected a different copy")
		app.ticket_desk.hide()
	var failed := FailedBinderSave.new()
	var before := failed.snapshot()
	check(not failed.grant_developer_booster("roadside").ok and failed.snapshot() == before, "Failed grant changed the profile")


func _check_bundle_foil_draw(service: MetaCollectionService) -> void:
	const Cargo := preload("res://scripts/core/collection/sealed_container_carry.gd")
	var resolver := CollectionItemResolver.new()
	var pool := int(resolver.bag_item_definitions("", "blue")[0].itemdef_id)
	for sample in [5, 25]:
		var key := "bundle-draw/%d" % sample
		var run := RunState.new()
		run.start_new(key)
		var bag := Paper.metadata("bundle", key, "Blue", "roadside")
		bag.merge({"rng_seed": key, "opening_seed": key, "vendor_key": key, "bagdef_id": pool})
		run.narrative_flags[Cargo.CARGO] = {key: bag}
		var contents := Cargo.open_product(service, run, key, resolver)
		check(contents.get("packs", []).size() == 2 and contents.has("run_item"), "Bundle lost its packs or collectible")
		if not contents.ok: return
		var special: Dictionary = contents.packs[0 if sample == 5 else 1]
		var ordinary: Dictionary = contents.packs[1 if sample == 5 else 0]
		check(Paper.is_all_foil_pack(special) and not Paper.is_all_foil_pack(ordinary), "Siblings lost their independent foil draws")
		check(Paper.sealed_foil_hint(special) == Paper.sealed_foil_hint(ordinary) and Paper.sealed_foil_hint(bag) == 0 and not special.guaranteed_foil, "Wrapper gave away a bundle foil draw")
		check(Paper.contents_label(special) == Paper.contents_label(ordinary) and Cargo.market_value(run, special, resolver) == Cargo.market_value(run, ordinary, resolver), "Sealed listing revealed the foil draw")
		run.from_dict(run.to_dict())
		var prints := Cargo.open_product(service, run, special.vendor_key, resolver)
		check(prints.get("tickets", []).size() == 2 and prints.tickets.all(func(t): return t.foil), "All-foil pack lost a foil on Continue")
		check(not Cargo.open_product(service, run, special.vendor_key, resolver).ok, "Bundle pack could be opened twice")
		var legacy := bag.merged({"collation": 2}, true)
		var older: Array = Paper.roll_contents(legacy, resolver, RngStream.new()).packs
		check(not older.any(Paper.is_all_foil_pack), "Previously issued bundle changed its contents")


func _check_full_shelf_opening(app, service: MetaCollectionService) -> void:
	app.user_settings.reduce_motion = true
	var initial := Paper.loose_count(service.ticket_shelf())
	var count := maxi(13,ceili(float(service.ticket_capacity()-initial)/Paper.Series.PACK_SIZE)+1)
	var packs: Array[Dictionary] = []
	var pool := int(service.unopened_bags().front().bagdef_id)
	for i in count:
		var seed_text := "crowded-shelf-%d" % i
		packs.append(service.grant_bag(pool,seed_text,Paper.metadata("pack",seed_text,"Blue","roadside")))
	var parent := service.grant_bag(pool,"crowded-carton",Paper.metadata("booster","crowded-carton","Blue","roadside"))
	app.ticket_desk.open_inventory(false)
	var mat = app.ticket_desk.mat
	check(not mat.wrappers.has(str(parent.instance_id)) and not mat.wrappers.has(str(packs.back().instance_id)), "Stored wrappers leaked into the home hand")
	mat.hide()
	for bag: Dictionary in packs: check(service.set_home_hand(str(bag.instance_id),true,true),"Could not pick up a pack")
	app.ticket_desk.open_inventory(false)
	await process_frame
	var last_copy := str(mat.hand.items.back().id)
	for code in [KEY_END,KEY_ENTER]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = true
		mat.push_input(key,true)
		key.pressed = false
		mat.push_input(key,true)
	check(mat.seal.visible and mat.selected_wrapper == last_copy, "Could not navigate to and inspect the last held pack")
	mat.show_hand.pressed.emit()
	check(mat.browsing_hand and mat.hand.focused_index == mat.hand.items.size()-1, "Returning from inspection lost the selected copy")
	await process_frame
	# In headless mode, send input in slip-local coordinates.
	var slip_point: Vector2 = mat.hand.plate.size*0.5
	for canceled in [true,false]:
		for down in [true,false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = slip_point
			click.global_position = slip_point
			click.pressed = down
			click.canceled = canceled and not down
			mat.hand.plate.gui_input.emit(click)
		check(mat.browsing_hand == canceled, "The hand detail slip mishandled a click or cancellation")
	check(mat.seal.visible and mat.selected_wrapper == last_copy, "The detail slip opened another copy")
	mat.hide()
	app.ticket_desk.open()
	app.ticket_desk._open_product(int(parent.instance_id))
	check(mat.seal.visible and mat.selected_wrapper == str(parent.instance_id), "Could not select the owned carton in a crowded hand")
	var before := service.snapshot()
	for wrapper in [parent, packs.front()]:
		DurableStore.set_debug_force_write_failure(true)
		var attempt := service.open_shelf_ticket_product(wrapper.instance_id)
		DurableStore.reset_debug_faults()
		check(not attempt.ok and service.snapshot() == before, "A failed opening changed the collection or consumed the wrapper")
	mat.seal._box_step(1.0)
	mat.seal._box_step(1.0)
	var children := service.unopened_bags().filter(func(b): return b.get("source_bag_instance_id") == parent.instance_id)
	check(service.sealed_container(parent.instance_id).is_empty() and children.size() == 4 and children.all(func(b): return service.ticket_shelf().hand_wrappers.has(str(b.instance_id))),"Crowded hand rejected the carton or lost its packs")
	mat.hide()
	# A previous failed attempt may already have durably marked this pack.
	var last := packs.back() as Dictionary
	service.break_wrapper_seal(last)
	service.load()
	app.ticket_desk.open()
	app.ticket_desk._open_product(packs.front().instance_id)
	for i in count:
		var id := str(packs[i].instance_id)
		if i > 0: mat.prepare_wrapper(id)
		for n in 5:
			if not mat.seal.visible: break
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.pressed = true
			mat.push_input(key,true)
			key.pressed = false
			mat.push_input(key,true)
		if not mat.opening_scroll.visible or not mat.opening.complete:
			check(false,"Pack %d of %d returned to hand with %d loose tickets (capacity %d): %s" % [i+1,count,Paper.loose_count(service.ticket_shelf()),service.ticket_capacity(),mat.status.text])
			mat.hide()
			return
		mat.next_button.pressed.emit()
		await process_frame
	mat.hide()
	service.load()
	check(Paper.loose_count(service.ticket_shelf()) == initial+Paper.Series.PACK_SIZE*count, "Opening across shelf capacity lost or duplicated prints")
	for copy: Dictionary in Paper.mint_pack(last):
		check(service.ticket_shelf().copies.has(copy.copy_id), "Previously stuck pack lost its original contents")
	check(not service.open_shelf_ticket_product(int(last.instance_id)).ok, "Opened pack could be claimed again after reload")


func _check_automatic_bundle_opening(app, service: MetaCollectionService) -> void:
	app.user_settings.reduce_motion = false
	var bag := service.grant_bag(9000,"automatic-bundle",Paper.metadata("bundle","automatic-bundle",Edition.NORMAL,"roadside"))
	app.ticket_desk.open()
	app.ticket_desk._open_product(int(bag.instance_id))
	var mat = app.ticket_desk.mat
	mat.next_button.pressed.emit()
	var opening = mat.opening
	var playback: Tween = opening.motion
	check(playback != null and opening.rewards.size() == 3, "Opening the bundle did not start playback for both packs and the collectible")
	if playback == null:
		mat.hide()
		return
	check(mat.opening_speed.visible and mat.opening_speed.toggle_mode and not mat.primary_button.visible, "The active opening must offer a speed toggle")
	mat.opening_speed.button_pressed = true
	check(opening.playback_speed == 2.0 and opening.motion == playback, "Double speed did not update the live opening")
	mat.opening_speed.button_pressed = false
	check(opening.playback_speed == 1.0 and opening.motion == playback, "Turning double speed off restarted playback")
	mat.opening_speed.button_pressed = true
	var pulls: Array[int] = []
	var record_pull := func():
		if opening.current >= 0 and opening.current < opening.rewards.size():
			pulls.append(opening.current)
	opening.beat_changed.connect(record_pull)
	var deadline := Time.get_ticks_msec() + 15000
	while not opening.complete and Time.get_ticks_msec() < deadline:
		await process_frame
	opening.beat_changed.disconnect(record_pull)
	check(opening.complete and pulls == [0, 1, 2] and opening.rewards.back().gear_texture != null, "The bundle did not reveal both packs and its envelope collectible automatically")
	check(mat.next_button.visible and mat.opening_speed.visible and mat.show_hand.visible, "The contents sheet hid its opening controls")
	if not opening.complete:
		mat.hide()
		return
	var first := str(opening.rewards.front().print_data.key)
	var second := str(opening.rewards[1].print_data.key)
	mat.next_button.pressed.emit()
	check(mat.seal.visible and mat.selected_wrapper == first and not mat.seal.exposure_recorded, "Next did not select the first sealed child for inspection")
	mat.next_button.pressed.emit()
	check(opening.product == "pack" and opening.rewards.size() == 2 and mat.wrappers.has(second), "Next did not open just the selected child")
	for press in 4:
		mat.next_button.pressed.emit()
	check(opening.complete and opening.rewards.size() == 2, "Repeated Next presses did not advance all the way through the pack's pulls")
	mat.next_button.pressed.emit()
	var next_in_hand: int = mat.hand.items.find_custom(func(item): return mat.wrappers.has(item.id))
	check(mat.browsing_hand and next_in_hand >= 0, "Next did not return to the remaining sealed stock")
	if next_in_hand >= 0:
		var expected: String = mat.hand.items[next_in_hand].id
		mat.next_button.pressed.emit()
		check(mat.seal.visible and mat.selected_wrapper == expected, "Next did not select the first sealed item in hand order")
	mat.hide()

	var carton := service.grant_bag(9000,"next-button-carton",Paper.metadata("booster","next-button-carton",Edition.FIRST,"neon"))
	app.ticket_desk.open()
	app.ticket_desk._open_product(int(carton.instance_id))
	mat.next_button.pressed.emit()
	check(mat.seal.visible and not mat.seal.exposure_recorded, "The first carton step must leave the lid closed and the carton sealed")
	mat.next_button.pressed.emit()
	check(opening.product == "booster" and opening.sealed_count == 4, "The next carton step did not lift the lid and deliver its packs")
	mat.hide()


func _check_hand_filing(app, service: MetaCollectionService) -> void:
	var title: String = Paper.Series.titles("sunday").back()
	var copy := {"copy_id":"hand-foil","type_id":title,"edition":"Ivory","foil":true,"serial":401}
	var slot := Trade.variant_key(copy)
	Paper.remember(service.ticket_shelf(),copy.copy_id,copy)
	check(service.set_home_hand(copy.copy_id,false,true),"Could not pick up the binder print")
	var desk = app.ticket_desk
	desk.open_inventory(false)
	var mat = desk.mat
	mat.hand._focus_item(mat.ids.find(copy.copy_id),true)
	check(mat.add_to_binder.visible and not mat.add_to_binder.disabled,"The held foil had no filing action")
	DurableStore.set_debug_force_write_failure(true)
	mat.add_to_binder.pressed.emit()
	DurableStore.reset_debug_faults()
	var shelf := service.ticket_shelf()
	check(mat.visible and shelf.hand_tickets.has(copy.copy_id) and not shelf.binder_slots.has(slot),"A failed filing removed the held foil")
	mat.add_to_binder.pressed.emit()
	await process_frame
	if not desk.visible or desk.shelf_page != desk.BINDERS:
		check(false,"Hand filing did not open the master binder")
		return
	var binder = desk.rows.get_child(0)
	check(binder.series=="sunday" and binder.selected==slot and binder.pockets[slot].mount.filed,"Filing opened a different pocket")
	var deadline := Time.get_ticks_msec()+3000
	while not mat.visible and Time.get_ticks_msec()<deadline: await process_frame
	check(mat.visible and mat.browsing_hand and not mat.ids.has(copy.copy_id),"Filing did not return to the scratch mat")
	service.load()
	shelf = service.ticket_shelf()
	check(shelf.binder_slots.get(slot)==copy.copy_id and not shelf.hand_tickets.has(copy.copy_id) and shelf.copies[copy.copy_id].serial==401,"Filing changed or duplicated the copy on reload")
	var duplicate := copy.merged({"copy_id":"second-hand-foil","serial":402},true)
	Paper.remember(shelf,duplicate.copy_id,duplicate)
	service.set_home_hand(duplicate.copy_id,false,true)
	desk.open_inventory(false)
	mat.hand._focus_item(mat.ids.find(duplicate.copy_id),true)
	check(mat.add_to_binder.disabled,"A held duplicate could overwrite an unscratched pocket")
	check(shelf.hand_tickets.has(duplicate.copy_id),"A full pocket took the duplicate from the hand")
	mat.hide()
