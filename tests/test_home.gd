extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("_run")


func check(value: bool, message: String) -> void:
	if not value:
		failed = true
		push_error(message)


func _run() -> void:
	var library := ContentLibrary.new()
	library.load()
	_owned_homes(library)
	_motel_storage(library)
	_wear()
	_price()
	_away()
	_carry()
	_inspect_and_pack()
	_set_reward()
	_moving()
	_old_save()
	quit(1 if failed else 0)


func _owned_homes(library: ContentLibrary) -> void:
	var service := MetaCollectionService.new()
	service.add_gold(1000)
	for tier in ["back_alley", "motel_room", "apartment", "house"]:
		if service.housing_tier() != tier:
			check(service.purchase_housing_upgrade().ok, "Cannot buy " + tier)
		var modifiers := service.normal_run_start_modifiers()
		modifiers.owned = true
		var run := RunState.new()
		run.start_new("HOME", {"mode": "standard", "modifiers": modifiers})
		run.begin_act(1)
		RunGenerator.new(library).next_environment(run)
		check(run.bankroll == 100 and run.home_state.get("owned", false), "Wrong start at " + tier)
		RunState.HomeManagement.advance_day_rollovers(run, 1, 31)
		check(not run.lose_home().ok and run.home_is_active() and run.home_state.tenure.is_empty(), "Lost " + tier)


func _motel_storage(library: ContentLibrary) -> void:
	const Objects := preload("res://scripts/core/home/home_objects.gd")
	var storage := {}
	for owned in [false, true]:
		var run := RunState.new()
		run.start_new("MOTEL-STORAGE", {"modifiers": {"home_archetype_id": "motel_room", "owned": owned}})
		run.begin_act(1)
		RunGenerator.new(library).next_environment(run)
		var home := Objects.State.build(run, MetaCollectionService.new(), false)
		for row in Objects.list_for(home):
			if row.object_type == "home_storage":
				storage[owned] = row
	check(storage.size() == 2 and storage[true].enabled and not storage[false].enabled \
		and storage[false].available_actions.is_empty() and not storage[false].short_description.is_empty() \
		and storage[false].short_description != storage[true].short_description, "Locked motel storage offered the owner's packing instructions")


func _wear() -> void:
	var service := MetaCollectionService.new()
	var item := service.grant_instance({"itemdef_id": 1000, "condition": 0.7, "usage": 1.0})
	var card := service.mint_players_card({})
	var usage := 1.0
	for loss in 30:
		service.apply_failure_decay([item.instance_id, card.instance_id], str(loss))
		var owned := service.owned_instances()
		check(owned.size() == 1 and owned[0].instance_id == item.instance_id, "Only the Players Card burns")
		var remaining := float(owned[0].usage)
		check(is_equal_approx(owned[0].condition, 0.7) and remaining >= maxf(0.0, usage - 0.07501) and remaining <= maxf(0.0, usage - 0.01999), "Incorrect wear")
		usage = remaining


func _price() -> void:
	var service := MetaCollectionService.new()
	var previous := 0
	for step in 101:
		var quote := service.ordinary_collection_price_breakdown({"itemdef_id": 1000, "usage": step / 100.0})
		check(quote.price >= previous and (step > 0 or quote.price == 1), "Wear increased a quote")
		previous = quote.price


func _away() -> void:
	var service := MetaCollectionService.new()
	var item := service.grant_instance({"itemdef_id": 1000, "usage": 1.0})
	service.pack_instance(item.instance_id)
	var sale := service.arm_sale("item", item.instance_id)
	var saved := RunState.new()
	saved.start_new("AWAY", {"mode": "standard", "modifiers": service.normal_run_start_modifiers()})
	var slot := "away-items-%d" % OS.get_process_id()
	var saves := SaveService.new()
	check(saves.save_run(saved, slot) == OK, "Could not save Home gear")
	var loaded: RunState = saves.load_run(slot)
	if loaded == null:
		check(false, "Could not restore Home gear")
		return
	loaded.challenge_config.clear()
	var gear := saves.load_home_gear(slot)
	service.bind_saved_gear(gear)
	check(service.item_leases.has(item.instance_id), "Home lost the item that left on the run")
	gear.get("items", []).clear()
	service.bind_saved_gear(saves.load_home_gear(slot))
	check(not service.confirm_sale(sale.token).ok and not service.pack_instance(item.instance_id).ok, "Sold or repacked a borrowed item")
	saved.run_status = RunState.RUN_STATUS_ENDED
	check(saves.begin_save_run(saved, slot) == OK, "Could not start the terminal autosave")
	service.bind_saved_gear(saves.load_home_gear(slot))
	check(service.item_leases.is_empty() and service.away_container == -1, "A completed run kept its gear")
	var damaged := FileAccess.open(saves.run_save_path(slot), FileAccess.WRITE)
	if damaged == null:
		check(false, "Could not exercise backup recovery")
		return
	damaged.store_string("{}")
	damaged.close()
	service.bind_saved_gear(saves.load_home_gear(slot))
	check(service.item_leases.has(item.instance_id) and saves.last_load_result().outcome == SaveService.LOAD_OUTCOME_BACKUP, "Home ignored the backup's borrowed gear")
	check(saves.clear_run(slot) == OK, "Could not clear the saved run")
	service.bind_saved_gear(saves.load_home_gear(slot))
	check(service.sale_quote("item", item.instance_id).ok, "Replacing a run did not release its items")


func _carry() -> void:
	var service := MetaCollectionService.new()
	var trunk := service.grant_container("trunk")
	check(service.carry_capacity() == 7 and service.storage_slots() == 14, "Spare containers stay home")
	var run := RunState.new()
	run.start_new("CARRY", {"mode": "standard", "modifiers": service.normal_run_start_modifiers()})
	for id in ["bag", "backpack", "a", "b", "c", "d", "e"]:
		check(RunState.ItemGrants.grant(run, id, "pickup").ok, "Could not fill bag")
	for id in RunState.ItemGrants.CarryRules.config().carry_exempt:
		check(RunState.ItemGrants.grant(run, id, "pickup").ok, "Charged for an exempt item")
	check(not RunState.ItemGrants.grant(run, "extra", "purchase").ok, "Overfilled a bag")
	check(RunState.ItemGrants.grant(run, "reward", "prize").ok, "Lost a prize")
	check(RunState.ItemGrants.CarryRules.swap(run, 1).ok and not RunState.ItemGrants.CarryRules.swap(run, 0).ok, "Invalid container swap")
	check(service.choose_container(trunk.instance_id).ok and service.carry_capacity() == 14, "Could not choose trunk")


func _inspect_and_pack() -> void:
	const StorageModel := preload("res://scripts/ui/home/storage_model.gd")
	var home := FoundationMain.new()
	home.run_state = RunState.new()
	home.run_state.narrative_flags["_meta_home_session"] = true
	home.meta_session_active = true
	var service := MetaCollectionService.new()
	home.meta_collection_service = service
	var card := service.mint_players_card({"starter_card": true, "tier_reached": "bronze"})
	service.start_home_guide()
	var model := StorageModel.build(home, "", -1, "")
	check(model.selected_key == "meta:item:%d" % card.instance_id and model.rows.front().packed, "First visit should show the packed Players Card")

	var reward := service.grant_instance({"itemdef_id": 1000, "usage": 1.0})
	var key := "meta:item:%d" % reward.instance_id
	var storage := preload("res://scripts/ui/home/storage_view.gd").new()
	var moves := []
	storage.action_requested.connect(func(action, args): moves.append([action, args]))
	for taking in [true, false]:
		# Opening a reward and moving it both leave the item selected.
		model = StorageModel.build(home, key, -1, "")
		storage.refresh(model, func(_path): return null)
		var row: Dictionary = model.rows.back()
		storage._select(row)
		storage._select(row)
		check(storage.selection == key and moves.is_empty(), "Inspecting an item moved it")
		for control in storage.detail.get_children():
			if control is Button and control.visible:
				control.pressed.emit()
				break
		check(moves == [["move", {"id": reward.instance_id, "taking": taking}]], "Take or Store did not request exactly one transfer")
		moves.clear()
		if taking: service.pack_instance(reward.instance_id)
	storage.free()
	home.free()


func _set_reward() -> void:
	var service := MetaCollectionService.new()
	var shelf := service.ticket_shelf()
	var paper := MetaCollectionService.TicketCollection
	for title in paper.Series.titles("roadside"):
		for edition in paper.Trade.EDITIONS:
			for foil in [false, true]:
				var id := paper.slot_key(title, edition, foil)
				var copy := {"id": id, "copy_id": id, "type_id": title, "edition": edition, "foil": foil, "serial": 1}
				paper.remember(shelf, id, copy)
				shelf.binder_slots[id] = id
	service._award_set("roadside")
	var saved := service.snapshot()
	var restored := MetaCollectionService.new()
	restored._replace_store(restored._normalize_store(saved))
	restored._award_set("roadside")
	check(restored.unopened_bag_count() == 1 and restored.ticket_shelf().trophies.has("roadside"), "Set reward missing or repeated")


func _moving() -> void:
	var service := MetaCollectionService.new()
	service.add_gold(1000)
	var item := service.grant_instance({"itemdef_id": 1000, "usage": 0.73})
	service.grant_container("backpack")
	service.grant_bag(9000, "MOVE")
	var before := service.snapshot()
	for i in 3: check(service.purchase_housing_upgrade().ok, "Could not move")
	var after := service.snapshot()
	check(before.owned_instances == after.owned_instances and before.owned_containers == after.owned_containers and before.unopened_bags == after.unopened_bags and after.owned_instances.has(item), "Moving changed an owned item")


func _old_save() -> void:
	var service := MetaCollectionService.new()
	var trunk := service.grant_container("trunk")
	service.grant_container("suitcase")
	var packed := []
	for i in 22:
		packed.append(service.grant_instance({"itemdef_id": 1000, "usage": 0.64}).instance_id)
	var old := service.snapshot()
	old.schema_version = 3
	old.housing_tier = "apartment"
	old.erase("chosen_container")
	old.loadout = packed
	var converted := service._normalize_store(old)
	check(converted.owned_instances == old.owned_instances and converted.loadout.size() == 14 and converted.chosen_container == trunk.instance_id and converted.get("packing_notice", false), "Old loadout lost items or chose the wrong bag")
	var reloaded := service._normalize_store(JSON.parse_string(JSON.stringify(converted)))
	check(typeof(reloaded.chosen_container) == TYPE_INT and service._normalize_store(converted) == converted and service._normalize_store(old) == converted, "Migration changed a second time")
