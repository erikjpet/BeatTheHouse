extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Stock := preload("res://scripts/core/scratch_vendor_stock.gd")
const Trade := Stock.Trade
var failures := 0

func check(value: bool,msg: String) -> void:
	if not value:
		failures+=1
		push_error(msg)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	OS.set_environment(MetaCollectionService.STORE_PATH_ENV,ProjectSettings.globalize_path("user://vendor-check.json"))
	var app=Main.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled=false
	app.user_settings.coach_tips_enabled = false
	app.start_foundation_run("VENDOR-MAT")
	var run: RunState=app.run_state
	var module: GameModule=app._game_module_for_id("scratch_tickets")
	var definitions: Array=app.library.scratch_ticket_types
	var rare_run := RunState.new()
	var examples := 0
	for seed_index in 100:
		rare_run.start_new("BINDER-%d" % seed_index)
		if rare_run.create_rng("punchline/binder").randi_range(0,9)!=0:continue
		examples+=1
		if examples!=1:continue
		Stock.prepare(rare_run,module,definitions)
		var lots: Array=rare_run.narrative_flags[Trade.BINDER].values()
		var anomalies:=lots.filter(func(item):return item.get("misprint",false))
		check(anomalies.size()==1,"Binder failed to issue exactly one misprint")
		if anomalies.size()==1:
			var rare: Dictionary=anomalies[0]
			var def: Dictionary=definitions.filter(func(d):return d.id==rare.type_id)[0]
			check(Trade.offer(rare_run,rare,def,"Ask")<Trade.Market.print_price(rare_run,rare,Trade.Market.current_quote(rare_run,def),0),"Misprint lost its binder sticker")
	check(examples>0 and examples<26,"Misprints did not stay uncommon")
	var visitor := RunState.new()
	visitor.start_new("VINCE-FIRST-VISIT")
	var delivery := visitor.game_clock_minutes+posmod(Trade.Terms.gas_phase(visitor)-visitor.game_clock_minutes,Trade.Terms.PERIOD)
	while delivery-Trade.Terms.LEAD<visitor.game_clock_minutes or not Trade.Terms.delivery(visitor,delivery): delivery+=Trade.Terms.PERIOD
	visitor.advance_game_clock_minutes(delivery-Trade.Terms.LEAD-visitor.game_clock_minutes)
	module.call("advance_unvisited_gas",visitor,0.5)
	visitor.advance_game_clock_minutes(Trade.Terms.LEAD)
	module.call("advance_unvisited_gas",visitor,30.0)
	var cabinet: Dictionary=visitor.narrative_flags[Trade.Terms.UNVISITED]
	var arrived: Dictionary=module.generate_environment_state(visitor,{"id":"real-gas","world_node_id":Trade.Terms.GAS,"archetype_id":Trade.Terms.GAS},visitor.create_rng("visit"))
	check(not visitor.narrative_flags.get(Trade.BINDER,{}).is_empty() and arrived.stock==cabinet.stock and arrived.vince_finished_trip==delivery,"First gas visit replaced stock Vince had already bought")
	run.narrative_flags["underground_tip"] = true
	run.bankroll = 2000
	app.travel_transition_force_web_runtime_for_test = true
	var destination := "small_underground_casino"
	# Give this seeded run the same route discovery a Punchline tip grants.
	var path := WorldMap.path_between(run.world_map,run.current_world_node_id(),destination,false)
	run.world_map = WorldMap.unlock_runtime_nodes(run.world_map,path)
	if not app.open_world_map() or not app.select_world_map_node(destination):
		push_error("World map could not select the Punchline: %s" % app._travel_choice(destination))
		quit(1)
		return
	var departure_fare := int(app._travel_choice(destination).get("cost",0))
	app.world_map_confirm_button.pressed.emit()
	var deadline := Time.get_ticks_msec()+20000
	while not app._pending_player_map_travel.is_empty() and Time.get_ticks_msec()<deadline:
		await process_frame
		if is_instance_valid(app.travel_cinematic_overlay) and app.travel_cinematic_overlay.departure_pending():
			app.travel_cinematic_overlay.skip_to_receipt()
	while app.travel_presentation_active and Time.get_ticks_msec()<deadline:
		app.travel_cinematic_overlay.skip_to_receipt()
		if app.travel_cinematic_overlay.phase == "receipt": app.travel_cinematic_overlay.acknowledge()
		await process_frame
	var env := run.current_environment
	check(Trade.inbound_fare(run) == departure_fare, "Table math lost the committed fare after arrival")
	if run.current_world_node_id()!=destination or app.travel_presentation_active:
		push_error("Map arrival failed: %s" % run.travel_journey_receipt)
		quit(1)
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var floor_view = app.environment_canvas
	var stage = app.room_focus_stage
	var fixture = app.ticket_desk.table_view
	if not is_instance_valid(fixture) or not fixture.is_visible_in_tree():
		push_error("Map arrival omitted the table in %s / %s (desk %s, canvas %s)" % [env.archetype_id,env.get("current_layer_id"),app.ticket_desk.location(),floor_view.ticket_desk_mode+" screen "+app.current_screen])
		quit(1)
		return
	check(fixture.visible and not fixture.browsing and not fixture.away and fixture.get_parent() == stage, "Vince's attended table missing from the club")
	await capture("vendor-floor")
	click_fixture(fixture)
	var desk=app.ticket_desk
	check(desk.screen_mode=="Swap Table" and run.narrative_flags[Trade.BINDER].size()==13,"Case and binder did not open")
	if not desk.table_open():
		push_error("Physical entry failed for %s at %s (mode %s)." % [floor_view.ticket_desk_mode,desk.location(),desk.screen_mode])
		quit(1)
		return
	var instance_count: int=run.narrative_flags[Trade.BINDER].size()
	await settle(stage)
	check(desk.table_view == fixture and stage.object_id == stage.TABLE and stage.soft_focus.visible and floor_view.visible and not desk.visible, "Table focus did not keep the live club beneath the blur")
	check(floor_view.camera_zoom > floor_view.FOCUS_ZOOM and fixture.get_rect().is_equal_approx(floor_view._board_rect_to_local_rect(floor_view._ticket_furniture_rect())), "Table left its world-space footprint during inspection")
	await process_frame
	await RenderingServer.frame_post_draw
	click_prop(desk.table_view,"page","1")
	check(desk.page==1,"Binder corner did not turn the page")
	await process_frame
	await RenderingServer.frame_post_draw
	var sleeve: Dictionary = fixture.sleeves[fixture.BINDER_CAPACITY]
	var inspect = desk.inspection
	var sleeve_point: Vector2 = fixture.global_item_rect(sleeve.id).get_center()
	await table_gesture(sleeve_point,false,true)
	check(not inspect.visible and desk.table_open(),"A canceled press opened a binder item")
	await table_gesture(sleeve_point,false)
	check(inspect.visible and inspect.item.id == sleeve.id and not app.talk_dock.visible, "Binder item skipped inspection")
	if not inspect.visible: quit(1); return
	check(app.meta_collection_service.ticket_shelf().discoveries.has(Trade.variant_key(sleeve)), "Inspecting a print should reveal its binder outline")
	check(not is_instance_valid(desk.discovery_layer) and desk.discovery_queue.is_empty(), "Inspecting Vince’s stock announced an unpurchased ticket")
	check(inspect.price.text.contains("$%d" % desk._quote(sleeve.id,"Ask")) and inspect.attributes.text.contains("#%03d" % sleeve.serial), "Binder price or serial was missing")
	if inspect.lift and inspect.lift.is_running(): await inspect.lift.finished
	await process_frame
	await RenderingServer.frame_post_draw
	await table_gesture(inspect.get_global_transform()*inspect.highlighted.get_center(),false)
	check(not inspect.visible and desk.table_open(),"Clicking the lifted ticket did not put it back")
	if inspect.visible: quit(1); return
	await table_gesture(fixture.global_item_rect(sleeve.id).get_center(),true)
	check(inspect.visible and inspect.item.id==sleeve.id,"A single touch failed to lift exactly one binder ticket")
	if not inspect.visible: quit(1); return
	if inspect.lift and inspect.lift.is_running(): await inspect.lift.finished
	await RenderingServer.frame_post_draw
	var margin: Vector2 = inspect.get_global_transform()*(inspect.highlighted.position-Vector2(8,8))
	await table_gesture(margin,true)
	check(desk.page == 1 and desk.table_open() and not inspect.visible,"Tapping beside a print did not return to its binder page")
	table_key(KEY_ENTER)
	check(inspect.visible and inspect.item.id==sleeve.id,"Confirm after putting a print back did not inspect it again")
	table_key(KEY_ESCAPE)
	check(desk.table_open() and not inspect.visible,"Escape from inspection skipped a layer")
	table_key(KEY_LEFT)
	table_key(KEY_ENTER)
	check(inspect.visible and inspect.item.id!=sleeve.id,"Directional browsing could not select the neighboring item")
	table_key(KEY_ESCAPE)
	await process_frame
	await RenderingServer.frame_post_draw
	click_prop(desk.table_view,"page","-1")
	check(run.narrative_flags[Trade.BINDER].size()==instance_count,"Paging changed the vendor stock")
	await capture("vendor")
	test_case_exchange(run)
	var id: String=desk.table_view.glass.back().id
	var before:=run.bankroll
	await table_gesture(fixture.global_item_rect(id).get_center(),true)
	check(inspect.visible and inspect.item.id == id and run.pending_talk_event("vince_swap_offer").is_empty() and run.bankroll == before, "Case inspection changed cash or opened a conversation")
	if inspect.lift and inspect.lift.is_running(): await inspect.lift.finished
	await capture("vendor-inspect")
	click_fixture(inspect.talk)
	await process_frame
	await RenderingServer.frame_post_draw
	check(app.talk_dock.visible and app.talk_dock.option.choices.any(func(r):return str(r.id).begins_with("trade/Ask/")), "Selecting a print did not offer its price in dialogue")
	var dock: Control = app.talk_dock
	var response_focus := root.gui_get_focus_owner()
	check(response_focus!=null and dock.is_ancestor_of(response_focus),"Opening Vince’s offer left keyboard focus on the table")
	var refreshed: Dictionary = dock.option.duplicate(true)
	refreshed.summary = str(refreshed.summary)+" Still the same price."
	dock.set_entry(dock.entry,refreshed,dock.queue_count)
	check(root.gui_get_focus_owner()==response_focus and is_instance_valid(response_focus),"A live comment replaced an unchanged response")
	var outside := dock.get_global_rect().position+Vector2(5,5)
	if dock.occupied_global_rect().has_point(outside): outside = dock.get_global_rect().end-Vector2(5,5)
	await table_gesture(outside,true)
	check(run.pending_talk_event("vince_swap_offer").is_empty() and run.bankroll==before and desk.table_open(),"Pressing outside an offer must leave the table open without trading")
	await process_frame
	await RenderingServer.frame_post_draw
	click_fixture_at(fixture.global_item_rect(id).get_center())
	click_fixture(inspect.talk)
	await process_frame
	app.talk_dock._complete_body_reveal()
	await capture("vendor-talk")
	app._on_talk_dock_choice_requested("vince_swap_offer","haggle")
	var entry:=run.pending_talk_event("vince_swap_offer")
	check(not entry.is_empty() and app.talk_dock.visible,"Haggle did not enter the conversation interface")
	app._on_talk_dock_choice_requested("vince_swap_offer","modest")
	var deal:=Trade.Terms.receipt(run,id,"Ask",int(Trade.set_for(run).period))
	check(not deal.is_empty(),"Conversation did not produce terms")
	if deal.is_empty():quit(1);return
	var previous_choice := "deal/%d" % deal.price
	var print_copy: Dictionary = run.narrative_flags[Trade.BINDER][id]
	Trade.Market.record_public_win(run, print_copy.type_id)
	for i in 6:
		if desk._live_offer(entry.context).move >= 0.30: break
		Trade.Market.record_trade(run, {"copy_id":"other-%d" % i,"type_id":print_copy.type_id}, int(deal.listed), "Collector")
	app._refresh_talk_dock()
	entry = run.pending_talk_event("vince_swap_offer")
	var revised: Dictionary = desk.haggle_option(entry)
	var revised_id: String = revised.choices[0].id
	var revised_price := int(revised_id.get_slice("/",1))
	check(desk._live_offer(entry.context).move>=0.30 and revised_price>int(entry.context.listed) and app.talk_dock.option.summary==revised.summary and revised.summary.contains("%"), "Vince failed to explain and raise a hot counteroffer")
	var saved_offer := RunState.new()
	saved_offer.from_dict(run.to_dict())
	check(saved_offer.pending_talk_event("vince_swap_offer").context == entry.context, "Reload lost the opening mark or counteroffer")
	var underlying: Dictionary = desk._definition(print_copy.type_id)
	check(Trade.Market.current_quote(saved_offer,underlying)==Trade.Market.current_quote(run,underlying),"Reload repriced Vince’s counteroffer")
	app._on_talk_dock_choice_requested("vince_swap_offer",previous_choice)
	check(run.bankroll==before and not Trade.owned(run).has(id),"Stale acceptance spent a new price")
	check(not is_instance_valid(desk.discovery_layer) and desk.discovery_queue.is_empty(), "A rejected offer announced a discovery")
	app._on_talk_dock_choice_requested("vince_swap_offer",revised_id)
	app._on_talk_dock_choice_requested("vince_swap_offer",revised_id)
	check(is_instance_valid(desk.discovery_layer) and desk.discovery_queue.is_empty(), "The first paid copy should announce once, even after inspection or repeated acceptance")
	check(Trade.owned(run).has(id) and run.bankroll==before-revised_price and run.pending_talk_event("vince_swap_offer").is_empty(),"Revised purchase did not settle exactly once and end the conversation")
	check(Trade.owned(run)[id].get("purchase_cash",-1)==revised_price, "Resale used the old sticker instead of the price paid")
	check(not app.talk_dock.visible and desk.table_open() and not inspect.visible and fixture.has_focus(),"Purchase failed to return control to the table")
	await process_frame
	await RenderingServer.frame_post_draw
	click_prop(desk.table_view,"wallet","")
	await process_frame
	await RenderingServer.frame_post_draw
	click_prop(desk.table_view,"select",id)
	check(inspect.visible and inspect.price.text.contains("Vendor bid"),"Wallet selection missed the sale price")
	click_fixture(inspect.talk)
	app._on_talk_dock_choice_requested("vince_swap_offer","haggle")
	entry=run.pending_talk_event("vince_swap_offer")
	var opening_bid := int(app.talk_dock.option.sell_price)
	var offer_body := str(app.talk_dock.full_body_text)
	Trade.Market.record_glut(run,print_copy.type_id)
	app._refresh_talk_dock()
	var weak_bid: Dictionary=desk._live_offer(entry.context)
	check(weak_bid.move<=-0.12 and weak_bid.listed<entry.context.listed and int(app.talk_dock.option.sell_price) == int(weak_bid.listed) and app.talk_dock.sell_quote_delta == int(weak_bid.listed) - opening_bid and app.talk_dock.full_body_text == offer_body,"Vince missed a selloff while bidding on the player’s copy")
	app._on_talk_dock_choice_requested("vince_swap_offer","bold")
	var counter_price := int(str(app.talk_dock.option.choices[0].id).get_slice("/",1))
	check(fixture.wallet.any(func(row): return row.id == id and row.price == counter_price), "Wallet did not update to Vince’s counteroffer")
	app._on_talk_dock_choice_requested("vince_swap_offer","leave")
	check(Trade.owned(run).has(id),"Walking away surrendered the ticket")
	desk.open()
	desk._start_table_talk(id,"Vince","haggle")
	entry=run.pending_talk_event("vince_swap_offer")
	app._on_talk_dock_choice_requested("vince_swap_offer",desk.haggle_option(entry).choices[0].id)
	check(not Trade.owned(run).has(id),"Negotiated player sale failed")
	app._on_talk_dock_choice_requested("vince_swap_offer","leave")
	desk.open()
	await process_frame
	await RenderingServer.frame_post_draw
	var wrappers_on_view: Array = fixture.glass.filter(func(row):return row.get("box",false))
	check(wrappers_on_view.size()==9 and wrappers_on_view.all(func(row):return fixture.global_item_rect(row.id).has_area()),"Expected every sealed item to be selectable under one lid")
	var box: String=run.narrative_flags[Stock.BOXES].keys()[0]
	click_prop(fixture,"select",box)
	check(inspect.visible and inspect.attributes.text.contains("sealed packs") and inspect.price.text.contains("$%d" % desk._quote(box,"Box")), "Box inspection lost sealed contents or price")
	if inspect.lift and inspect.lift.is_running(): await inspect.lift.finished
	await capture("vendor-box")
	click_fixture(inspect.talk)
	var box_offer: Dictionary = app.talk_dock.option.choices[0]
	check(str(box_offer.id).begins_with("trade/Box/"), "Sealed box missing its conversation price")
	var paid_box_offer := run.pending_talk_event("vince_swap_offer")
	app._on_talk_dock_choice_requested("vince_swap_offer",box_offer.id)
	check(run.narrative_flags[Stock.Cargo.CARGO].has(box) and run.pending_talk_event("vince_swap_offer").is_empty() and not app.talk_dock.visible and fixture.has_focus(),"Sealed purchase failed to deliver the wrapper and return control to the table")
	# Restore the receipt shape saved by previous versions after a successful purchase.
	paid_box_offer.context.page = "receipt"
	run.pending_triggered_events.append(paid_box_offer)
	var after_purchase := run.bankroll
	app._refresh_talk_dock()
	check(run.pending_talk_event("vince_swap_offer").is_empty() and not app.talk_dock.visible and run.bankroll==after_purchase,"An old paid receipt reopened Vince’s conversation or charged again")
	var asset_key: String=app.meta_collection_service.Collectibles.instance_key(app.meta_collection_service.ticket_shelf().profile_namespace,box)
	check(app.meta_collection_service.collectible_inventory(run).assets.any(func(r):return r.asset_id==asset_key and r.custody=="in_run"),"Bought wrapper missing its collectible identity")
	test_cash_offers(app,run)
	test_sealed_negotiation(app,run,box)
	test_vince_cashier(app,run)
	await test_trade_pile(app,run,box)
	var booster_id: String = run.narrative_flags[Stock.BOXES].keys()[0]
	desk._start_table_talk(booster_id,"Box","item")
	app._on_talk_dock_choice_requested("vince_swap_offer",app.talk_dock.option.choices[0].id)
	check(run.pending_talk_event("vince_swap_offer").is_empty(),"Paying the listed price left a vendor conversation open")
	id=run.narrative_flags[Trade.BINDER].keys()[0]
	desk._start_table_talk(id,"Ask","item")
	app._on_talk_dock_choice_requested("vince_swap_offer",app.talk_dock.option.choices[0].id)
	check(run.pending_talk_event("vince_swap_offer").is_empty(),"Paying the listed price left a vendor conversation open")
	var sealed: Dictionary=Trade.owned(run)[id]
	var face:=int(desk._definition(sealed.type_id).price)
	before=run.bankroll
	Stock.shop_sale(run,id,definitions,false)
	check(run.bankroll==before and Trade.owned(run).has(id),"Remote merchant sale")
	desk.close_table()
	var shop:=EnvironmentInstance.from_archetype(app.library.environment_archetype("corner_store"),0,run.create_rng("shop"),app.library,run.challenge_config).to_dict()
	run.set_environment(shop)
	app.back_to_environment()
	check(not fixture.visible and not desk.table_open(),"Leaving the Punchline carried the vendor fixture into the shop")
	check(app.open_shopkeeper_sale_page(),"Merchant sale entry was unavailable")
	app.run_inventory_screen.scratch_requested.emit(true)
	check(desk.visible and desk.screen_mode=="Shop tickets","Shop inventory did not open the ticket counter")
	desk._shop_sale(id)
	desk._shop_sale(id)
	desk.hide()
	run.set_environment(env)
	app.back_to_environment()
	if run.current_environment.get("current_layer_id")!="club":app._enter_environment_layer("club")
	desk.open()
	check(run.bankroll==before+face and not Trade.owned(run).has(id),"Face-value sale failed or paid twice")
	id=run.narrative_flags[Trade.BINDER].keys()[0]
	desk._start_table_talk(id,"Ask","item")
	app._on_talk_dock_choice_requested("vince_swap_offer",app.talk_dock.option.choices[0].id)
	check(run.pending_talk_event("vince_swap_offer").is_empty(),"Paying the listed price left a vendor conversation open")
	desk.close_table()
	app.open_run_inventory()
	app.run_inventory_screen.scratch_requested.emit(false)
	var mat=desk.mat
	check(mat.visible and mat.browsing_hand and mat.hand.items.size()==mat.ids.size()+mat.wrappers.size(),"Scratch mat did not open the entire hand")
	await process_frame
	if mat.hand.motion and mat.hand.motion.is_running(): await mat.hand.motion.finished
	var ticket_index: int = mat.ids.find(id)
	check(ticket_index>=0,"Portable hand omitted the purchased print")
	if ticket_index<0: quit(1); return
	var hand_point: Vector2 = mat.hand._pose(ticket_index).origin
	hover_hand(mat,hand_point)
	if mat.hand.focus_motion and mat.hand.focus_motion.is_running(): await mat.hand.focus_motion.finished
	check(mat.hand.focused_index==ticket_index and mat.hand.plate.visible and mat.hand.note.text.contains("face"),"Hand hover: expected %s, got %s, control %s, plate %s" % [ticket_index,mat.hand.focused_index,mat.gui_get_hovered_control(),mat.hand.note.text])
	await capture("mat-hover",mat)
	var plate_point: Vector2 = root.get_screen_transform().affine_inverse()*mat.hand.plate.get_screen_transform()*(mat.hand.plate.size*0.5)
	await table_gesture(plate_point,false,true)
	check(mat.browsing_hand,"A canceled press on the hand opened a ticket")
	await table_gesture(plate_point,false)
	check(not mat.browsing_hand and mat.surface.visible and not mat.hand_scroll.visible and mat._active_id()==id,"Selecting a fanned ticket did not focus its print")
	await capture("mat",mat)
	var scratch: Dictionary = mat.mat.game_states.scratch_tickets.active_ticket
	module.call("_ensure_ticket_regions",scratch)
	var sample: int=(scratch.latex_mask as Array).find(255)
	check(sample>=0,"Inventory print had no intact foil")
	if sample>=0:
		var frame: Rect2=module.call("_ticket_scratch_rect",scratch)
		var cell:=Vector2(sample%int(scratch.scratch.mask_columns),floori(float(sample)/int(scratch.scratch.mask_columns)))+Vector2(0.5,0.5)
		var point:=frame.position+cell/Vector2(scratch.scratch.mask_columns,scratch.scratch.mask_rows)*frame.size
		brush_stroke(mat,point,point+Vector2(7,2))
		check(Trade.condition(Trade.owned(run)[id])=="Partly scratched","Inventory drag did not persist the foil mask")
	var felt: Vector2 = root.get_screen_transform().affine_inverse()*mat.surface.get_screen_transform()*Vector2(5,5)
	await table_gesture(felt,true)
	check(mat.browsing_hand and mat.ids.has(id),"Returning to the hand lost the partial ticket")
	mat._select(mat.ids.find(id))
	check(Trade.condition(mat.mat.game_states.scratch_tickets.active_ticket)=="Partly scratched","Reselecting the print reset its foil")
	var cash_prior := run.bankroll
	mat.primary_button.pressed.emit()
	var filed_ticket: Dictionary = mat.mat.game_states.scratch_tickets.last_settled_ticket
	check(mat.filing!=null and not mat.browsing_hand and filed_ticket.copy_id==id and filed_ticket.settled and run.bankroll==cash_prior,"Clear all failed to settle the print before presenting it")
	check(mat.status.text.contains("$%d" % filed_ticket.payout),"Filing hid the actual prize")
	await capture("mat-result",mat)
	var filing_save := RunState.new()
	filing_save.from_dict(run.to_dict())
	check(Trade.owned(filing_save)[id].settled,"Saving during filing lost the settled print")
	if mat.filing:
		while mat.filing and float(mat.surface.state.get("scratch_filing_progress",0))<0.5: await process_frame
		await capture("mat-filing",mat)
		if mat.filing: await mat.filing.finished
	check(mat.browsing_hand and not mat.ids.has(id),"Filing did not deal the remaining hand")
	await test_other_pile(mat,module,run,definitions[0],int(filed_ticket.payout)==0)
	var save:=RunState.new()
	save.from_dict(run.to_dict())
	check(Trade.condition(Trade.owned(save)[id])!="Untouched","Save discarded foil progress")
	before=run.bankroll
	Stock.shop_sale(run,id,definitions,true)
	check(before==run.bankroll and Trade.owned(run).has(id),"Shop accepted a scratched print")
	check(mat.wrappers.has(booster_id),"Purchased booster was missing from the portable mat")
	var foil_pack := ""
	if mat.wrappers.has(booster_id):
		mat._select(mat.ids.size()+mat.wrappers.keys().find(booster_id))
		check(mat.selected_wrapper==booster_id and mat.seal.visible,"Selecting a booster did not put its seal on the mat")
		if mat.lift and mat.lift.is_running(): await mat.lift.finished
		check(not mat.seal.hint.visible and mat.seal.hint_timer.wait_time==10.0 and not mat.seal.hint_timer.is_stopped(),"The idle opening hint must wait ten seconds")
		await capture("booster-mat",mat)
		var generation: int = mat.wrapper_generation
		var cargo: Dictionary = run.narrative_flags[Stock.Cargo.CARGO]
		await process_frame
		check(mat.seal.visible and mat.surface.visible and mat.surface.state.get("working_seal",false)
			and mat.surface.state.scratch_wrapper.id==booster_id and cargo.has(booster_id) and not mat.opening_scroll.visible,
			"Opening the lid lost the inspected wrapper, its slip, or its sealed inventory copy")
		await trace_pack(mat,PackedVector2Array([Vector2(0.82,0.65),Vector2(0.82,0.15)]))
		check(mat.seal.fraction==0 and cargo.has(booster_id),"The booster opened through its side panel")
		drag_seal(mat,0.4,false)
		check(not mat.seal.hint.visible and mat.seal.hint_timer.time_left>9.0,"Peeling did not reset the idle hint")
		var partial: float = mat.seal.fraction
		await create_timer(0.3).timeout
		check(partial>0 and partial<1 and mat.seal.fraction==partial and cargo.has(booster_id),"A released lid continued opening itself")
		drag_seal(mat,1.0,false)
		check(mat.seal.visible and mat.seal.fraction==mat.seal.Wrapper.PEEL_END and cargo.has(booster_id),"Peeling the gold closure skipped the separate lid lift")
		var carton_quality: int = mat.seal.quality
		drag_seal(mat,0.45,true)
		check(mat.seal.visible and mat.seal.fraction>mat.seal.Wrapper.PEEL_END and cargo.has(booster_id),"A partial hinged lid consumed its contents")
		drag_seal(mat,1.0,true)
		if mat.seal.visible:
			check(false,"Finishing the lid gesture failed to open the booster")
			quit(1)
			return
		var packs: Array = cargo.keys().filter(func(key): return str(key).begins_with(booster_id+"/pack/"))
		var actual_foils := 0
		for child: String in packs: actual_foils += Stock.Cargo.Paper.pack_foils(cargo[child]).count(true)
		check(carton_quality==actual_foils,"Carton light did not match the contained packs")
		var loot: Array = run.inventory.filter(func(item): return item is Dictionary and item.has("wrapper_collectible"))
		check(packs.size()==4 and loot.size()==1 and not cargo.has(booster_id),"Booster opening lost its packs or collection item")
		check(mat.opening_scroll.visible and mat.opening.product=="booster" and mat.opening.rewards.size()==5,"Booster did not lay out four packs and its collectible")
		if not mat.opening.complete:
			await process_frame
			await RenderingServer.frame_post_draw
			while mat.opening.current<0 or (mat.opening.current==0 and mat.opening.phase<0.50): await process_frame
			await capture("booster-opening",mat)
			if not mat.opening.complete: await mat.opening.opened
		await capture("booster-contents",mat)
		var item_tile = mat.opening.rewards.back()
		var pull_count: int = cargo.size()
		click_popup_control(item_tile)
		check(mat.opening.review==mat.opening.rewards.size()-1 and cargo.size()==pull_count,"Inspecting the box collectible changed its contents")
		mat.primary_button.pressed.emit()
		check(mat.opening.complete and mat.opening.review<0,"Collectible inspection did not return to the opened box")
		check(item_tile.print_data.tier==loot[0].meta_collection.tier and item_tile.print_data.title==app.ticket_desk.mat.resolver.item_definition(loot[0].meta_collection.itemdef_id).display_name and item_tile.gear_texture!=null,"Booster revealed a different collectible or lost its artwork")
		mat.surface.surface_action.emit("open_scratch_wrapper",generation,false)
		for key: String in packs:
			if cargo[key].get("guaranteed_foil",false): foil_pack = key
		check(not foil_pack.is_empty() and mat.wrappers.has(foil_pack),"Opening the booster lost its guaranteed foil pack")
		if mat.wrappers.has(foil_pack):
			var pulls: Array = mat.opening.rewards.filter(func(tile): return tile.print_data.key==foil_pack and tile.print_data.get("guaranteed_foil",false))
			check(pulls.size()==1,"Guaranteed pack was missing from the displayed box contents")
			check(mat.hand.items.any(func(row): return row.id==foil_pack and row.get("guaranteed_foil",false)),"The hand dropped the visible foil guarantee")
			var art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
			check(art.Styles.resolve("pack","neon").wrapper_finish=="violet" and art.Styles.resolve("pack","sunday").wrapper_finish=="pearl" and art.Styles.resolve("pack","roadside").wrapper_finish=="matte","Collection packs lost their authored wrapper finishes")
			if pulls.is_empty(): quit(1); return
			var tile: Control = pulls[0]
			var touch := InputEventScreenTouch.new()
			touch.index = 1
			touch.position = tile.get_global_transform()*pulls[0].art_rect().get_center()
			touch.pressed = true
			mat.push_input(touch,true)
			if mat.selected_wrapper==foil_pack:
				var slide := InputEventScreenDrag.new()
				slide.index = touch.index
				slide.relative = Vector2.RIGHT*mat.seal._frame().size.x*0.22
				slide.position = touch.position+slide.relative
				mat.push_input(slide,true)
				check(mat.seal.fraction>0 and mat.seal.fraction<0.5,"The first touch on a revealed pack could not peek inside")
				touch.position = slide.position
			touch.pressed = false
			mat.push_input(touch,true)
			if mat.seal.reform and mat.seal.reform.is_running(): await mat.seal.reform.finished
			if mat.selected_wrapper!=foil_pack:
				check(false,"Displayed pack click missed: hovered=%s, pack=%s, disabled=%s" % [mat.gui_get_hovered_control(),pulls[0].name,pulls[0].disabled])
				quit(1)
				return
			check(mat.surface.state.scratch_wrapper.get("guaranteed_foil",false),"The selected sealed pack lost its gold band")
			check(mat.seal.visible,"The pack needed a second activation before dragging")
			if mat.lift and mat.lift.is_running(): await mat.lift.finished
			await capture("pack-mat",mat)
			await trace_pack(mat,PackedVector2Array([Vector2(0.04,0.10),Vector2(0.06,0.85)]))
			check(mat.seal.fraction==0 and cargo.has(foil_pack),"A vertical swipe tore the seam")
			var finishes := preload("res://scripts/core/scratch_ticket_collection.gd")
			for glow_example: Array in [["golden/0",false,0],["golden/4",false,1],["golden/4",true,2]]:
				var seeded: Dictionary = cargo[foil_pack].duplicate()
				seeded.erase("collation") # A sealed pack issued before independent finish rolls.
				seeded.merge({"opening_seed":glow_example[0],"guaranteed_foil":glow_example[1]},true)
				var actual := finishes.mint_pack(seeded).filter(func(ticket): return ticket.foil).size()
				check(actual==glow_example[2] and finishes.pack_foils(seeded).count(true)==actual,"Preview tier differs from seeded pack finishes")
			seal_key(mat,KEY_LEFT)
			check(mat.seal.fraction>0 and mat.seal.fraction<1 and mat.seal.tear.side==-1,"The keyboard could not start from the right crimp")
			seal_key(mat,KEY_ESCAPE)
			# Take hold of a pack still in the hand, then keep that same mouse press.
			var hand_index: int = mat.ids.size()+mat.wrappers.keys().find(foil_pack)
			mat.hand._focus_item(hand_index)
			mat.hand._reveal_highlight()
			if mat.hand.motion and mat.hand.motion.is_running(): await mat.hand.motion.finished
			if mat.hand.focus_motion and mat.hand.focus_motion.is_running(): await mat.hand.focus_motion.finished
			var in_hand: Rect2 = mat.hand._bounds(hand_index)
			var press_at: Vector2 = mat.hand.get_global_transform()*mat.hand._pose(hand_index)*(in_hand.position+in_hand.size*Vector2(0.48,0.45))
			var press := InputEventMouseButton.new()
			press.button_index=MOUSE_BUTTON_LEFT
			press.position=press_at
			press.global_position=press_at
			press.pressed=true
			mat.push_input(press,true)
			check(mat.seal.visible and mat.seal.pointer==mat.seal.MOUSE,"A press on the pack in the hand did not take hold of it")
			var stroke:=InputEventMouseMotion.new()
			stroke.relative=Vector2(mat.seal._frame().size.x*0.32,0)
			stroke.position=press_at+stroke.relative
			stroke.global_position=stroke.position
			stroke.button_mask=MOUSE_BUTTON_MASK_LEFT
			mat.push_input(stroke,true)
			check(mat.seal.fraction>0 and mat.seal.fraction<0.5,"The original mouse press could not peek into the pack")
			press.position=stroke.position
			press.global_position=stroke.position
			press.pressed=false
			mat.push_input(press,true)
			if mat.seal.reform and mat.seal.reform.is_running(): await mat.seal.reform.finished
			check(mat.seal.fraction==0 and not mat.seal.tear.has_cut and not Stock.Cargo.seal_broken(run,cargo[foil_pack]),"A shallow peek did not reseal cleanly")
			if mat.lift and mat.lift.is_running(): await mat.lift.finished
			var bend := PackedVector2Array([Vector2(0.06,0.10),Vector2(0.28,0.14),Vector2(0.50,0.075)])
			await trace_pack(mat,bend,false)
			check(mat.seal.tear.progress>=0.5 and not Stock.Cargo.seal_broken(run,cargo[foil_pack]),"A held halfway tear changed the saved seal")
			check(absf(mat.seal.tear.height_at(0.28)-0.14)<0.01,"The crimp lost the player's curved path")
			await capture("pack-peek",mat)
			release_touch(mat,bend[-1])
			if mat.seal.reform and mat.seal.reform.is_running(): await mat.seal.reform.finished
			check(mat.seal.fraction==0 and Stock.Cargo.seal_broken(run,cargo[foil_pack]),"A halfway release failed to reseal and mark the owned pack")
			await capture("pack-tampered",mat)
			seal_key(mat,KEY_ESCAPE)
			check(mat.browsing_hand and cargo.has(foil_pack) and not mat.seal.visible,"Backing out of a peek consumed the pack")
			check(Stock.Cargo.bid(run,cargo[foil_pack],Stock.Paper.Series.catalog(),desk.resolver)==0,"A tampered pack retained sealed resale")
			var replay := RunState.new()
			replay.from_dict(run.to_dict())
			replay.narrative_flags[Stock.Cargo.CARGO][foil_pack].erase("seal_broken")
			Stock.Cargo.reconcile(app.meta_collection_service,replay)
			check(Stock.Cargo.bid(replay,replay.narrative_flags[Stock.Cargo.CARGO][foil_pack],Stock.Paper.Series.catalog(),desk.resolver)==0,"Rewinding the run restored a sealed bid")
			mat._select(mat.ids.size()+mat.wrappers.keys().find(foil_pack))
			if mat.lift and mat.lift.is_running(): await mat.lift.finished
			# Let earlier purchase notifications leave before checking this pack's reveals.
			while is_instance_valid(desk.discovery_layer):
				await desk.discovery_layer.tree_exited
			var final_cut = mat.seal.tear
			var pack_prints := finishes.mint_pack(cargo[foil_pack])
			var acquired: Dictionary = app.meta_collection_service.ticket_shelf().discoveries
			var first_variant := Trade.variant_key(pack_prints.front())
			var last_variant := Trade.variant_key(pack_prints.back())
			acquired[first_variant] = true
			acquired[last_variant] = false # Seen at the table, still new to the collection.
			var route := PackedVector2Array([Vector2(0.96,0.10),Vector2(0.84,0.081),Vector2(0.70,0.113),Vector2(0.56,0.138),Vector2(0.43,0.115),Vector2(0.31,0.079),Vector2(0.18,0.103),Vector2(0.035,0.132)])
			await trace_pack(mat,route)
			check(mat.opening.tear==final_cut,"The reveal lost the player's tear")
			if mat.seal.visible:
				check(false,"Completing the touch tear failed to open the pack")
				quit(1)
				return
			var minted: Array = Trade.owned(run).values().filter(func(t): return t.get("source_vendor_key","")==foil_pack)
			check(final_cut.foil_count==minted.filter(func(t): return t.foil).size(),"The glow differed from the actual ticket finishes")
			check(minted.size()==2 and minted.any(func(t): return t.foil) and minted.all(func(t): return Trade.condition(t)=="Untouched"),"Opened pack did not produce two untouched prints with its foil")
			check(mat.opening.product=="pack" and mat.opening.rewards.size()==2 and minted.all(func(t):return mat.opening.rewards.any(func(tile):return tile.print_data.key==t.copy_id and tile.print_data.foil==t.foil and tile.print_data.type_id==t.type_id)),"Revealed ticket identities did not match the granted prints")
			if not mat.opening.complete:
				if mat.opening.current<0:
					check(not is_instance_valid(desk.discovery_layer), "Breaking the seal announced a hidden ticket")
					mat.next_pull.pressed.emit()
					if mat.opening.current<0: await mat.opening.beat_changed
				check(mat.opening.current==0 and not mat.opening.complete,"The opened pack did not lead into its first actual pull")
				check(is_instance_valid(desk.discovery_layer) == (first_variant == last_variant), "The first pull announced the wrong print")
				await process_frame
				await RenderingServer.frame_post_draw
				var held_index: int = mat.opening.current
				var hold := InputEventMouseButton.new()
				hold.position = mat.opening.get_global_transform()*(mat.opening.size*0.5)
				hold.global_position = hold.position
				hold.button_index = MOUSE_BUTTON_LEFT
				hold.pressed = true
				mat.push_input(hold,true)
				check(mat.opening.holding_pull and not mat.opening.motion.is_running(),"Holding a pull did not stop its reveal for inspection")
				hold.pressed = false
				hold.canceled = true
				mat.push_input(hold,true)
				check(mat.opening.current==held_index and mat.opening.motion.is_running(),"Canceling a hold skipped the pull")
				await process_frame
				await RenderingServer.frame_post_draw
				var pulled := str(mat.opening.rewards[0].print_data.key)
				check(mat.opening.current == 0 and mat.scratch_pull.visible, "The first pull must offer scratching before the next reveal.")
				await capture("pack-opening",mat)
				click_fixture_at(mat.opening.get_global_transform() * mat.opening.drawn_ticket_rect.get_center(),mat)
				check(not mat.opening_scroll.visible and mat._active_id() == pulled, "Tapping the exposed ticket must put that exact print on the mat.")
				if mat.opening_scroll.visible:
					quit(1)
					return
				mat.show_hand.pressed.emit()
			else:
				await capture("pack-contents",mat)
				mat.primary_button.pressed.emit()
			check(is_instance_valid(desk.discovery_layer) and desk.discovery_queue.is_empty(), "The pack should announce just its newly acquired print")
			check(minted.all(func(t): return app.meta_collection_service.ticket_shelf().discoveries.get(Trade.variant_key(t), false)), "Pack pulls must count as acquired prints")
			check(mat.browsing_hand and minted.all(func(t): return mat.ids.has(t.copy_id)),"Pack opening did not deal both prints into the hand")
			if mat.hand.motion and mat.hand.motion.is_running(): await mat.hand.motion.finished
			await capture("mat-hand",mat)
			var continued := RunState.new()
			continued.from_dict(run.to_dict())
			check(not Stock.Cargo.open_product(app.meta_collection_service,continued,foil_pack,mat.resolver).ok and Trade.owned(continued).has(minted[0].copy_id),"Continue reopened a consumed wrapper or discarded its print")
			var brush_id := str(minted[0].copy_id)
			mat._select(mat.ids.find(brush_id))
			var copy: Dictionary = mat.mat.game_states.scratch_tickets.active_ticket
			await process_frame
			await RenderingServer.frame_post_draw
			var paper: Rect2 = module.call("_ticket_scratch_rect",copy)
			var outside_paper: Vector2 = mat.surface.get_global_transform()*mat.surface._board_to_screen(paper.position-Vector2(12,12))
			click_fixture_at(outside_paper,mat)
			check(mat.browsing_hand and mat.ids.has(brush_id),"Felt press lost the ticket or failed to return to the hand")
			mat._select(mat.ids.find(brush_id))
			await process_frame
			await RenderingServer.frame_post_draw
			# Use ordinary brush strokes across the physical print, including the
			# pointer release that arrives after the final patch has auto-filed.
			var y := paper.position.y+2.0
			while y<paper.end.y and not mat.browsing_hand and not mat.filing:
				var left := Vector2(paper.position.x+1,y)
				var right := Vector2(paper.end.x-1,y)
				brush_stroke(mat,left,right)
				y+=8.0
			check(mat.filing!=null,"Manual scratching skipped the filing presentation")
			if mat.filing: await mat.filing.finished
			check(mat.browsing_hand and not mat.ids.has(brush_id) and mat.mat.game_states.scratch_tickets.last_settled_ticket.copy_id==brush_id,"Finishing the foil with the brush did not file that copy and reopen the hand")
	await process_frame
	# Deliver the close click via the main window, as the window manager does for
	# embedded dialogs. Both transforms include the event viewport's content scale.
	click_popup_control(mat.put_away)
	await process_frame
	check(not mat.visible,"Put away did not close the mat")
	var gas:=EnvironmentInstance.from_archetype(app.library.environment_archetype("gas_station_casino"),0,run.create_rng("gas"),app.library,run.challenge_config).to_dict()
	gas.world_node_id="gas_station_casino"
	run.advance_game_clock_minutes(posmod(Trade.Terms.gas_phase(run)+Trade.Terms.RETURN+5-run.game_clock_minutes,Trade.Terms.PERIOD))
	run.set_environment(gas)
	app.back_to_environment()
	app.enter_game("scratch_tickets")
	var machine: Dictionary=run.current_environment.game_states.scratch_tickets
	check(machine.line=="front","First arrival did not automatically take the front of the queue")
	var heat:=run.suspicion_level()
	module.call("advance_line",run,run.current_environment,2.0,true,2000)
	check(run.suspicion_level()==heat+2,"Cabinet queue did not charge Heat")
	var ordered := ""
	if machine.line=="front":
		machine.stock[0].remaining=2
		module.call("_resolve_purchase",int(machine.stock[0].price),run,run.current_environment,run.create_rng("mat-order"),{"scratch_stock_index":0,"scratch_buy_quantity":1})
		machine=run.current_environment.game_states.scratch_tickets
		check(machine.tray_stack.size()==1,"Paid order missed its lift")
		if not machine.tray_stack.is_empty(): ordered=machine.tray_stack[0].copy_id
	app._on_game_surface_action("open_inventory_scratch",0,false)
	check(mat.visible and machine.line=="","Opening the mat retained queue priority")
	heat=run.suspicion_level()
	module.call("advance_line",run,run.current_environment,2.0,false,4000)
	check(run.suspicion_level()==heat,"Portable scratching charged queue Heat")
	if not ordered.is_empty():
		mat._process(0)
		check(Trade.owned(run).has(ordered) and mat.ids.has(ordered),"Leaving mid-dispense lost the ordered copy or failed to deliver it to the open mat")
	mat.hide()
	machine = run.current_environment.game_states.scratch_tickets
	var boundary:=int(machine.next_restock_absolute_minute)
	while boundary-Trade.Terms.LEAD<run.game_clock_minutes or not Trade.Terms.delivery(run,boundary): boundary+=Trade.Terms.PERIOD
	run.advance_game_clock_minutes(boundary-Trade.Terms.LEAD-run.game_clock_minutes)
	module.call("advance_line",run,run.current_environment,0.1,false,5000)
	check(Trade.Terms.trip(run)==boundary and machine.scalper_present,"Gas trip %d, now %d, expected %d, actual phase %d, vendor %s." % [Trade.Terms.trip(run),run.game_clock_minutes,boundary,machine.restock_phase_minute,machine.scalper_present])
	var reloaded:=RunState.new()
	reloaded.from_dict(run.to_dict())
	check(Trade.Terms.trip(reloaded)==boundary and reloaded.narrative_flags[Stock.Cargo.CARGO].has(box),"Vendor trip or purchased box did not survive reload")
	var visited_gas := run.current_environment
	run.set_environment(env)
	app.back_to_environment()
	if run.current_environment.get("current_layer_id")!="club":app._enter_environment_layer("club")
	desk.open()
	check(desk.table_view.away and Trade.Terms.trip(run)==boundary,"Vince appeared at the table while queuing at the gas station")
	check(not desk.table_view.wallet.is_empty() and desk.table_view.wallet.all(func(item): return item.price == 0), "Wallet showed an offer while Vince was away")
	run.advance_game_clock_minutes(5)
	desk.sync_vendor_trip(run)
	desk.tick_market(run)
	await settle(stage)
	check(fixture.away and fixture.exit_fraction == 1.0 and fixture.hits.all(func(h): return h.kind != "talk"), "Departed Vince still offered a conversation")
	await capture("vendor-away")
	var away_item: Dictionary = fixture.glass.filter(func(row): return not row.is_empty() and not row.get("box",false)).front()
	click_prop(fixture,"select",away_item.id)
	check(inspect.visible and inspect.item.id == away_item.id and inspect.talk.disabled and not app.talk_dock.visible,"Unattended stock did not allow view-only inspection")
	var parked: Dictionary = run.narrative_flags[Stock.Layout.KEY].duplicate(true)
	var first_mark := int(away_item.price)
	Trade.Market.record_public_win(run,away_item.type_id)
	for i in 6:
		if desk._quote(away_item.id,"Ask") != first_mark: break
		Trade.Market.record_trade(run,{"copy_id":"floor-sale-%d" % i,"type_id":away_item.type_id},first_mark,"Collector")
	desk.tick_market(run)
	check(run.narrative_flags[Stock.Layout.KEY] == parked,"A market tick moved stock while Vince was away")
	var current_mark: int = desk._quote(away_item.id,"Ask")
	check(inspect.visible and inspect.item.id == away_item.id and current_mark != first_mark and inspect.price.text.contains("$%d" % current_mark), "An open inspection held a stale price after a market move")
	click_fixture(inspect.back)
	check(not inspect.visible and desk.table_open(),"Putting back an unattended item left the table")
	click_prop(fixture,"chair","")
	check(app.talk_dock.visible and app.talk_dock.entry.speaker.name != "Vince", "An absent Vince spoke from the empty chair")
	app._on_talk_dock_choice_requested("vince_swap_offer","exit")
	await settle(stage)
	check(not desk.table_open() and fixture.visible and fixture.away and not stage.soft_focus.visible and not floor_view.ticket_table_focused, "Stepping back lost the unattended table or retained focus")
	await capture("vendor-floor-away")
	click_fixture(fixture)
	check(desk.table_open() and fixture.away, "Re-entering the unattended table reset Vince")
	var unavailable: String=run.narrative_flags[Trade.BINDER].keys()[0]
	before=run.bankroll
	desk._start_table_talk(unavailable,"Ask","item")
	check(not app.talk_dock.option.choices.any(func(o): return str(o.id).begins_with("trade/")), "A purchase was offered at the vacant table")
	app._on_talk_dock_choice_requested("vince_swap_offer","trade/Ask/%d/%d" % [Trade.set_for(run).period,desk._quote(unavailable,"Ask")])
	app._on_talk_dock_choice_requested("vince_swap_offer","leave")
	check(run.bankroll==before and not Trade.owned(run).has(unavailable),"Unattended case sold a ticket")
	run.advance_game_clock_minutes(boundary-run.game_clock_minutes)
	module.call("advance_line",run,visited_gas,240.0,false,8000)
	var due := int(run.narrative_flags.get("vince_gas_back_at",-1))
	var purchases: Array = run.narrative_flags[Trade.BINDER].values().filter(func(t):return t.get("vendor_trip",-1)==boundary)
	check(due>run.game_clock_minutes and not purchases.is_empty(),"Vince did not buy tickets and start his return trip")
	if purchases.is_empty(): quit(1); return
	var return_id := str(purchases[0].copy_id)
	desk.receive_vendor_return(run,true)
	check(run.narrative_flags[Stock.Layout.KEY]==parked and not Stock.Layout.on_display(run,return_id),"Machine stock appeared before Vince returned")
	run.advance_game_clock_minutes(due-run.game_clock_minutes)
	desk.sync_vendor_trip(run)
	desk.receive_vendor_return(run,true)
	var restock: Dictionary = run.narrative_flags[Stock.Layout.KEY]
	var arrival_count: int = restock.placing.size()
	check(arrival_count>0 and restock.placing.has(return_id) and not Stock.Layout.on_display(run,return_id),"Returning stock skipped the placement queue")
	var resumed := RunState.new()
	resumed.from_dict(run.to_dict())
	check(resumed.narrative_flags[Stock.Layout.KEY]==restock and not Stock.receive_return(resumed,true),"Continue duplicated a delivery or forgot its placement progress")
	fixture.reduced_motion = false
	fixture._process(0.4)
	await process_frame
	await RenderingServer.frame_post_draw
	await capture("vince-restocking")
	for i in arrival_count: fixture._process(fixture.PLACE_SECONDS)
	check(restock.placing.is_empty() and Stock.Layout.on_display(run,return_id) and not Stock.receive_return(run,true),"Vince failed to finish one placement per delivered item")
	for section in ["glass","binder"]:
		for slot in parked[section].size():
			if not str(parked[section][slot]).is_empty(): check(restock[section][slot]==parked[section][slot],"Restock displaced an unsold ticket")
	var paid_balance := run.bankroll
	var paid_goods := Trade.owned(run).keys()
	var minutes_to_midnight := 1440 - posmod(run.game_clock_minutes, 1440)
	app.set_application_pause_owner("focus_out", false)
	app.continuous_environment_clock_enabled = true
	app._advance_run_game_clock(float(minutes_to_midnight) / app.GAME_CLOCK_MINUTES_PER_REAL_SECOND)
	app.continuous_environment_clock_enabled = false
	table_key(KEY_ESCAPE)
	await settle(stage)
	check(posmod(run.game_clock_minutes, 1440) == 0 and not desk.table_open(), "Could not leave the Swap Table across midnight")
	check(app.focus_interactable_object("environment_layer:ambient"), "The club lost its room interactions while shopping across midnight")
	app.clear_interaction_focus()
	check(not floor_view._scene_object("travel:leave").is_empty() and app.open_world_map(), "Could not leave the club after shopping")
	app.close_world_map()
	check(run.bankroll == paid_balance and Trade.owned(run).keys() == paid_goods, "Leaving the table changed a completed trade")
	run.run_status=RunState.RUN_STATUS_ENDED
	Stock.Cargo.settle(app.meta_collection_service,run)
	var count: int=app.meta_collection_service.unopened_bags().size()
	Stock.Cargo.settle(app.meta_collection_service,run)
	check(count>0 and count==app.meta_collection_service.unopened_bags().size(),"Victory did not return exactly one sealed purchase")
	var kept: Array = app.meta_collection_service.unopened_bags().filter(func(b): return str(b.get("vendor_key","")).begins_with(booster_id+"/pack/"))
	var kept_loot: Array = app.meta_collection_service.collectible_inventory().assets.filter(func(a): return a.asset_id==app.meta_collection_service.Collectibles.instance_key(app.meta_collection_service.ticket_shelf().profile_namespace,booster_id+"/item"))
	check(kept.size()==3 and kept_loot.size()==1,"Victory did not preserve the remaining sealed packs and collection item exactly once")
	var wrappers: Array=app.meta_collection_service.unopened_bags().filter(func(b):return b.get("vendor_key","")==box)
	check(wrappers.size()==1 and app.meta_collection_service.collectible_inventory().assets.any(func(r):return r.asset_id==asset_key),"Wrapper identity changed on extraction")
	app.open_meta_home()
	var shelf: Dictionary=app.meta_collection_service.ticket_shelf()
	var specimen: Dictionary=sealed.duplicate(true)
	specimen.copy_id="home-mat-test"
	shelf.copies[specimen.copy_id]=specimen
	app.open_run_inventory()
	app.run_inventory_screen.scratch_requested.emit(false)
	check(not mat.ids.has(specimen.copy_id) and kept.all(func(b): return not mat.wrappers.has(str(b.instance_id))),"Home storage copies entered the hand before pickup")
	mat.hide()
	check(desk._take_in_hand(specimen.copy_id,false),"Could not pick up the stored print")
	if not kept.is_empty(): check(desk._take_in_hand(str(kept[0].instance_id),true),"Could not pick up the returned pack")
	desk.open_inventory(false)
	if wrappers.size()==1:
		var bundle_id := str(wrappers[0].instance_id)
		check(not mat.wrappers.has(bundle_id),"The extracted bundle left storage before its shelf action")
		if not mat.wrappers.has(bundle_id):
			mat.hide()
			app._on_meta_item_action_requested("open_bag",{"instance_id":int(bundle_id)})
			await process_frame
			check(mat.seal.visible and not app.meta_collection_service.sealed_container(int(bundle_id)).is_empty(),"The shelf opened a bundle before the sleeve was pulled")
			await trace_pack(mat,PackedVector2Array([Vector2(0.08,0.12),Vector2(0.74,0.12)]))
			check(mat.seal.fraction==0,"Gripping a foil crimp dragged the paper sleeve")
			check(app.meta_collection_service.sale_quote("bag",int(bundle_id)).ok,"An untouched grip invalidated sealed resale")
			drag_seal(mat,-0.3,true)
			check(mat.seal.sleeve_side==-1,"The printed sleeve could not slide off the left end")
			var sleeve_before: float = mat.seal.fraction
			drag_seal(mat,0.12,true)
			check(mat.seal.fraction<sleeve_before and mat.seal.sleeve_side==-1,"The sleeve did not follow a pull back toward the packets")
			check(not app.meta_collection_service.sale_quote("bag",int(bundle_id)).ok,"The shelf offered gold after the glow")
			seal_key(mat,KEY_ESCAPE)
			mat._select(mat.ids.size()+mat.wrappers.keys().find(bundle_id))
			mat.primary_button.pressed.emit()
			await process_frame
			seal_key(mat,KEY_RIGHT)
			check(mat.seal.fraction>0 and mat.seal.fraction<1 and not app.meta_collection_service.sealed_container(int(bundle_id)).is_empty(),"A keyboard step opened the whole sleeve")
			drag_seal(mat,0.65,false)
			if mat.seal.sleeve_snap and mat.seal.sleeve_snap.is_running(): await create_timer(0.25).timeout
			check(mat.visible and mat.opening.product=="bundle" and mat.opening.rewards.size()==3,"Bag Shelf opening omitted its two packs or collectible")
			if not mat.opening.complete:
				while mat.opening.current<0 or (mat.opening.current==0 and mat.opening.phase<0.50): await process_frame
				await capture("bundle-opening",mat)
				var flap_deadline := Time.get_ticks_msec() + 15000
				while not mat.opening.flap_ready() and not mat.opening.complete and Time.get_ticks_msec() < flap_deadline: await process_frame
				check(mat.opening.flap_ready(), "The flipped sleeve did not wait for the player to open its flap")
				if mat.opening.flap_ready(): mat.next_pull.pressed.emit()
				else: mat.opening.finish()
				if not mat.opening.complete: await mat.opening.opened
			await capture("bundle-contents",mat)
			mat.primary_button.pressed.emit()
			var children: Array = app.meta_collection_service.collectible_inventory().assets.filter(func(r): return r.parent_asset_id==asset_key)
			check(children.size()==3 and children.filter(func(r): return r.kind=="container").size()==2 and not mat.wrappers.has(bundle_id),"Home mat lost the bundle's two sealed packs or rolled item")
	if not kept.is_empty():
		var kept_id := str(kept[0].instance_id)
		check(mat.wrappers.has(kept_id),"Returned pack was missing from the home scratch mat")
		if mat.wrappers.has(kept_id):
			app.user_settings.reduce_motion = true
			mat.size = Vector2i(470,425)
			mat._select(mat.ids.size()+mat.wrappers.keys().find(kept_id))
			mat.primary_button.pressed.emit()
			await process_frame
			check(mat.seal.visible and not mat.opening_scroll.visible and not app.meta_collection_service.sealed_container(int(kept_id)).is_empty(),"Reduce Motion bypassed the seal")
			var new_home_variants := {}
			for ticket: Dictionary in Stock.Paper.mint_pack(kept[0]):
				var variant := Trade.variant_key(ticket)
				if not app.meta_collection_service.ticket_shelf().discoveries.get(variant, false):
					new_home_variants[variant] = true
			drag_seal(mat,1.0,false)
			check(mat.opening.complete and mat.opening.product=="pack" and mat.opening.rewards.size()==2,"Reduced motion did not go straight to the awarded prints")
			var popup_count := int(is_instance_valid(desk.discovery_layer)) + int(desk.discovery_queue.size())
			check(popup_count == new_home_variants.size(), "The home pack announced %d discoveries for %d new variants" % [popup_count, new_home_variants.size()])
			await process_frame
			await capture("pack-compact",mat)
			var other_print := str(mat.opening.rewards[0].print_data.key)
			var home_print := str(mat.opening.rewards[1].print_data.key)
			click_popup_control(mat.opening.rewards[1])
			check(mat._active_id()==home_print and not mat.opening_scroll.visible,"Selecting a revealed ticket did not focus its original print")
			mat.primary_button.pressed.emit()
			if mat.filing: await mat.filing.finished
			check(mat._active_id() == other_print and not mat.browsing_hand, "Filing a pack pull must bring its untouched sibling straight to the mat.")
			check(app.meta_collection_service.ticket_shelf().copies[home_print].get("settled",false) and Trade.condition(app.meta_collection_service.ticket_shelf().copies[other_print]) == "Untouched", "Scratching one pull changed the other print.")
			mat.show_hand.pressed.emit()
			app.meta_collection_service.load()
			var copies: Dictionary = app.meta_collection_service.ticket_shelf().copies
			check(app.meta_collection_service.sealed_container(int(kept_id)).is_empty() and copies.has(home_print) and copies.values().filter(func(t): return t.get("source_vendor_key","")==kept[0].vendor_key).size()==2,"Home opening did not persist exactly two copies and consume the pack")
	var index: int=mat.ids.find(specimen.copy_id)
	check(mat.visible and index>=0,"Home inventory could not inspect a shelf print")
	if index>=0:
		mat._select(index)
		mat.primary_button.pressed.emit()
		mat.hide()
		app.meta_collection_service.load()
		check(app.meta_collection_service.ticket_shelf().copies[specimen.copy_id].get("settled", false),"Home shelf lost the scratched foil on reload")
	if kept.size()>1:
		var packed: Dictionary = kept[1]
		app.meta_collection_service.pack_container(int(packed.instance_id))
		var next := RunState.new()
		next.start_new("MAT-NEXT")
		next.narrative_flags.scratch_run_token = "MAT-NEXT"
		Stock.Cargo.check_out(app.meta_collection_service,next,1)
		var opening := Stock.Cargo.open_product(app.meta_collection_service,next,str(packed.instance_id),mat.resolver)
		check(opening.ok and opening.get("tickets",[]).size()==2 and not Stock.Cargo.open_product(app.meta_collection_service,next,str(packed.instance_id),mat.resolver).ok,"Next run could not open the packed shelf copy exactly once")
		next.run_status=RunState.RUN_STATUS_ENDED
		Stock.Cargo.settle(app.meta_collection_service,next)
		check(app.meta_collection_service.sealed_container(int(packed.instance_id)).is_empty(),"Opened loan remained sealed at home")
	if failures==0: print("PASS vendor case, binder, two-way dialogue, shop counter, travel, queue release, portable foil, mat unpacking, save and next-run ownership")
	quit(1 if failures else 0)

func test_other_pile(mat,module,run: RunState,definition: Dictionary,want_winner: bool) -> void:
	var print_copy := {}
	for i in 100:
		var key := "mat-filing-check-%d" % i
		print_copy = module._roll_ticket(definition,run.create_rng(key),0,key,false)
		if (int(print_copy.payout)>0)==want_winner: break
	check((int(print_copy.payout)>0)==want_winner,"Could not exercise complementary ticket outcome")
	Trade.pocket(run,print_copy)
	mat._list()
	mat._select(mat.ids.find(print_copy.copy_id))
	var money := run.bankroll
	var active: Dictionary = mat.mat.game_states.scratch_tickets.active_ticket
	module._ensure_ticket_regions(active)
	var frame: Rect2 = module._ticket_scratch_rect(active)
	var grid := Vector2i(active.scratch.mask_columns,active.scratch.mask_rows)
	for stroke in 160:
		if mat.filing or mat.browsing_hand: break
		await process_frame
		if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw
		active = mat.mat.game_states.scratch_tickets.active_ticket
		var cell: int = active.latex_mask.find(255)
		if cell<0: cell = active.latex_mask.find_custom(func(foil): return foil>0)
		if cell<0: break
		var xy := Vector2(cell%grid.x,floori(float(cell)/grid.x))+Vector2(0.5,0.5)
		var start := frame.position+xy/Vector2(grid)*frame.size
		var end_x := frame.end.x-2 if start.x<frame.get_center().x else frame.position.x+2
		brush_stroke(mat,start,Vector2(end_x,start.y))
	var pile_name := "winner_pile" if want_winner else "loser_pile"
	var machine: Dictionary = mat.mat.game_states.scratch_tickets
	check(mat.filing!=null and machine.last_settled_pile==pile_name and machine[pile_name].back().copy_id==print_copy.copy_id,"Finished print missed its correct pile")
	await capture("mat-other-result",mat)
	if mat.filing: await mat.filing.finished
	check(mat.browsing_hand and not mat.ids.has(print_copy.copy_id) and run.bankroll==money,"Showing the prize changed cash or left the finished print in hand")


func test_case_exchange(original: RunState) -> void:
	var run := RunState.new()
	run.from_dict(original.to_dict())
	var layout: Dictionary = run.narrative_flags[Stock.Layout.KEY]
	var before: Array = layout.glass.duplicate()
	var stock: Dictionary = run.narrative_flags[Trade.BINDER]
	var ticket: Dictionary = stock[before[0]].duplicate(true)
	ticket.merge({"copy_id":"returned-foil","type_id":"golden_vault","foil":true,"misprint":true,"vendor_trip":run.game_clock_minutes},true)
	ticket.erase("binder_sticker")
	stock[ticket.copy_id] = ticket
	run.narrative_flags.vince_gas_finished = run.game_clock_minutes
	run.narrative_flags.vince_gas_back_at = run.game_clock_minutes + 1
	check(not Stock.receive_return(run,true) and layout.glass==before,"A full case rotated before the trip ended")
	run.advance_game_clock_minutes(1)
	Stock.receive_return(run,true)
	var slot: int = layout.glass.find(ticket.copy_id)
	check(slot>=0 and layout.placing.slice(0,2)==[before[slot],ticket.copy_id] and layout.binder.has(before[slot]),"Vince did not sleeve the displaced copy before placing the new one")
	for i in before.size():
		if i!=slot: check(layout.glass[i]==before[i],"Restocking moved a neighboring print")


func test_cash_offers(app, original: RunState) -> void:
	var desk = app.ticket_desk
	for example in ["decline", "ticket", "pack"]:
		var run := RunState.new()
		run.from_dict(original.to_dict())
		app.run_state = run
		run.narrative_flags.erase("scratch_negotiations")
		run.narrative_flags.erase(Stock.Cargo.CARGO)
		run.narrative_flags.erase(Trade.WALLET)
		var side := "Box" if example == "pack" else "Ask"
		var id: String = run.narrative_flags[Trade.BINDER].keys()[0]
		if side == "Box":
			for key: String in run.narrative_flags[Stock.BOXES]:
				if run.narrative_flags[Stock.BOXES][key].product == "pack":
					id = key
					break
		var period := 0
		var listed := 0
		# Find both answers in actual market windows of the same seeded run.
		for window in 256:
			if window > 0: run.game_clock_minutes += Trade.Market.SET_MINUTES
			if Trade.Terms.trip(run) >= 0: continue
			period = int(Trade.set_for(run).period)
			listed = desk._quote(id,side,true)
			run.bankroll = listed - 1
			Trade.Terms.offer_all_cash(run,id,side,period,listed,listed,run.bankroll)
			var sample := Trade.Terms.receipt(run,id,side,period,"cash_offers")
			run.narrative_flags.erase("scratch_negotiations")
			if sample.get("accepted") == (example != "decline"): break
		desk.open_table()
		desk._start_table_talk(id,side,"item")
		var offer: String = app.talk_dock.option.choices[0].id
		app._on_talk_dock_choice_requested("vince_swap_offer","haggle")
		run.bankroll = 0
		var unfunded: Dictionary = desk.haggle_option(run.pending_talk_event("vince_swap_offer"))
		check(unfunded.choices.all(func(row):return row.id == "leave"), "Vince showed a player bid with an empty wallet")
		app._on_talk_dock_choice_requested("vince_swap_offer",offer)
		app._on_talk_dock_choice_requested("vince_swap_offer","bold")
		check(Trade.Terms.receipt(run,id,side,period,"cash_offers").is_empty() and Trade.Terms.receipt(run,id,side,period).is_empty(), "A stale all-cash or unfunded normal offer reached Vince")
		run.bankroll = listed - 1
		app._refresh_talk_dock()
		app._on_talk_dock_choice_requested("vince_swap_offer",offer)
		var cash := Trade.Terms.receipt(run,id,side,period,"cash_offers")
		check(cash.get("accepted") == (example != "decline") and run.bankroll == listed-1 and not desk.purchase_delivered(run,{"id":id,"side":side}), "Submitting cash should record an answer without buying")
		if cash.is_empty(): break
		var restored := RunState.new()
		restored.from_dict(run.to_dict())
		app.run_state = restored
		run = restored
		desk.open_table()
		app._refresh_talk_dock()
		app._on_talk_dock_choice_requested("vince_swap_offer",offer)
		check(Trade.Terms.receipt(run,id,side,period,"cash_offers") == cash, "Continue or repeating the offer changed Vince’s answer")
		if example == "decline":
			check(desk._quote(id,side) == listed, "A refused offer changed the sticker")
			check(app.talk_dock.option.choices.all(func(row):return row.id not in ["modest","bold"]), "Vince entertained a lower bid after declining the player's cash")
			app._on_talk_dock_choice_requested("vince_swap_offer","leave")
		else:
			var pay: String = app.talk_dock.option.choices[0].id
			check(pay == "trade/%s/%d/%d" % [side,period,run.bankroll], "Continue lost the agreed payment for %s (choice %s, sticker %d, live sticker %d)" % [side,pay,listed,desk._quote(id,side,true)])
			run.bankroll -= 1
			app._on_talk_dock_choice_requested("vince_swap_offer",pay)
			check(not desk.purchase_delivered(run,{"id":id,"side":side}), "An accepted deal overspent the available cash")
			run.bankroll += 1
			app._refresh_talk_dock()
			app._on_talk_dock_choice_requested("vince_swap_offer",pay)
			app._on_talk_dock_choice_requested("vince_swap_offer",pay)
			var delivered: bool = desk.purchase_delivered(run,{"id":id,"side":side})
			check(run.bankroll == 0 and not run.is_terminal() and delivered, "Last-dollar %s purchase failed (choice %s, bankroll %d, status %s, delivered %s)" % [side,pay,run.bankroll,run.run_status,delivered])
			if not delivered: break
			check(Trade.Terms.price(run,id,side,period,listed) == listed, "A completed concession could be reused to buy the same item again")
			var broke := RunState.new()
			broke.from_dict(run.to_dict())
			if side == "Box":
				var opened := Stock.Cargo.open_product(app.meta_collection_service,broke,id,desk.resolver)
				check(opened.get("ok",false) and opened.tickets.size()==2, "A zero-cash pack failed to open after Continue")
			check(not broke.is_terminal() and not RunTerminalEvaluator.evaluate(broke).terminal, "Continue stranded an unresolved paid ticket")
			var ticket: Dictionary = broke.narrative_flags[Trade.WALLET].values()[0]
			Stock.shop_sale(broke,ticket.copy_id,Stock.Paper.Series.catalog(),true)
			check(broke.bankroll > 0, "A zero-cash buyer could not recover by selling a ticket")
		desk.close_table()
	app.run_state = original
	desk.open_table()


func test_sealed_negotiation(app, original: RunState, id: String) -> void:
	var run := RunState.new()
	run.from_dict(original.to_dict())
	var desk = app.ticket_desk
	app.run_state = run
	desk.open_table()
	var initial := run.bankroll
	var cargo: Dictionary = run.narrative_flags[Stock.Cargo.CARGO]
	desk._start_table_talk(id,"Cargo","item")
	# Continue a conversation written before sealed bids supported negotiation.
	for pending: Dictionary in run.pending_triggered_events:
		if pending.get("event_id")=="vince_swap_offer":
			pending.context.erase("listed")
			pending.context.erase("market")
			pending.context.print_info.erase("product")
	check(app.save_service.save_run(run,app.autosave_slot_id)==OK and app.load_foundation_run(),"Could not Continue the legacy offer")
	run = app.run_state
	cargo = run.narrative_flags[Stock.Cargo.CARGO]
	desk.open_table()
	app._refresh_talk_dock()
	app._on_talk_dock_choice_requested("vince_swap_offer","haggle")
	app._on_talk_dock_choice_requested("vince_swap_offer","bold")
	var deal: Dictionary = app.talk_dock.option.choices.front()
	check(str(deal.id).begins_with("deal/"),"A sealed seller could not negotiate a cash bid")
	var price := int(str(deal.id).get_slice("/",1))
	var period := int(Trade.set_for(run).period)
	Stock.Cargo.sell(run,id,price+1,period,Stock.Paper.Series.catalog(),desk.resolver)
	check(run.bankroll==initial and cargo.has(id),"A stale sealed bid changed ownership")
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	check(Trade.Terms.receipt(restored,id,"Cargo",period).get("price",0)==price,"Continue lost Vince’s sealed offer")
	app._on_talk_dock_choice_requested("vince_swap_offer",deal.id)
	app._on_talk_dock_choice_requested("vince_swap_offer",deal.id)
	check(price>0 and run.bankroll==initial+price and not cargo.has(id) and Trade.set_for(run).used.has("sealed"),"Sealed negotiation failed to pay once and close the order")
	app._on_talk_dock_choice_requested("vince_swap_offer","leave")
	desk.close_table()
	app.run_state = original
	desk.open_table()


func test_vince_cashier(app, original: RunState) -> void:
	var run := RunState.new()
	run.from_dict(original.to_dict())
	var desk = app.ticket_desk
	app.run_state = run
	desk.open_table()
	var origin := {"id":"cashier_test_counter"}
	var game = app._game_module_for_id("scratch_tickets")
	var winner: Dictionary = game._roll_ticket(desk._definition("two_fer"),run.create_rng("cashier"),0,"case-win",false)
	winner.merge({"edition":"Blue","foil":true,"misprint":true,"settled":true,"payout":20,"price":5},true)
	var small: Dictionary = winner.duplicate()
	small.merge({"id":"small-win","payout":5},true)
	var extra: Dictionary = winner.duplicate()
	extra.merge({"id":"wallet-win","payout":10},true)
	var hidden: Dictionary = winner.duplicate()
	hidden.merge({"id":"hidden-prize","settled":false},true)
	run.remember_portable_ticket_state("scratch_tickets",origin,{"winner_pile":[winner,small]})
	Trade.pocket(run,extra)
	Trade.pocket(run,hidden)
	desk._start_table_talk("","","stand")
	check(app.talk_dock.option.choices.any(func(row):return row.id == "redeem"),"Stand conversation did not offer winner redemption")
	app._on_talk_dock_choice_requested("vince_swap_offer","redeem")
	var quote := Trade.vince_cash_quote(run)
	check(quote.gross == 30 and quote.fee == 10 and quote.net == 20 and quote.small == 1,"Vince quoted an incorrect fee or redeemed an unfiled or small winner")
	var confirm := "cash/" + str(quote.token)
	var balance := run.bankroll
	var parked := RunState.new()
	parked.from_dict(run.to_dict())
	parked.narrative_flags["vince_gas_visiting"] = parked.game_clock_minutes
	Trade.cash_with_vince(parked,quote.token)
	check(parked.bankroll == balance,"An absent Vince redeemed a saved quote")
	# Changing a prize invalidates the presented total, even when the ticket count is unchanged.
	extra.payout = 11
	app._on_talk_dock_choice_requested("vince_swap_offer",confirm)
	check(run.bankroll == balance,"Vince honored a stale cash quote")
	extra.payout = 10
	app._on_talk_dock_choice_requested("vince_swap_offer",confirm)
	app._on_talk_dock_choice_requested("vince_swap_offer",confirm)
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var paid: Dictionary = Trade.owned(restored).get(Trade.copy_key(run,winner),{})
	check(restored.bankroll == balance+20 and paid.get("paid") and paid.get("foil") and paid.get("misprint") and paid.get("payout") == 20 and paid.get("redeemed_cash") == 15,"Continue lost cash, double paid, or changed the collectible")
	check(Trade.vince_cash_quote(restored).copies.is_empty() and restored.portable_ticket_state("scratch_tickets",origin).winner_pile.size() == 1,"Redemption left a claimable receipt or consumed the small winner")
	app._on_talk_dock_choice_requested("vince_swap_offer","leave")
	desk.close_table()
	app.run_state = original
	desk.open_table()


func test_trade_pile(app, original: RunState, box: String) -> void:
	var run := RunState.new()
	run.from_dict(original.to_dict())
	var desk = app.ticket_desk
	app.run_state = run
	desk.open_table()
	var display = desk.table_view
	var ticket: Dictionary = display.glass.filter(func(row):return row.get("side","")=="Ask").front()
	Trade.transact(run,ticket.id,"Ask",ticket.price,int(Trade.set_for(run).period),desk.Collection.Series.catalog())
	desk._vendor_display(run)
	await settle(app.room_focus_stage)
	click_prop(display,"wallet","")
	await capture("wallet-offers")
	for id: String in [ticket.id,box]:
		await process_frame
		await RenderingServer.frame_post_draw
		var row: Dictionary = display.wallet.filter(func(item): return item.id == id).front()
		var offer := str(desk._sale_choice(id,row.side).get("id",""))
		check(row.price > 0 and int(offer.get_slice("/",3)) == row.price, "Wallet bid disagreed with Vince’s sale offer")
		var balance := run.bankroll
		click_prop(display,"add_to_pile",id)
		check(not desk.inspection.visible and desk.wallet_open and run.bankroll == balance and desk.Pile.selection(run).has(id),
			"The wallet shortcut must stage the item without inspecting or selling it")
	check(display.pile.size()==2 and display.wallet.is_empty(),"Staged wallet items did not move to the pile")
	await process_frame
	await RenderingServer.frame_post_draw
	var shown := int(display.pile_offer)
	click_prop(display,"offer_pile","")
	var choices: Array = app.talk_dock.option.get("choices",[])
	check(shown > 0 and choices.any(func(row): return str(row.id).begins_with("bulk/") and int(str(row.id).get_slice("/",2)) == shown), "Wallet sale slip disagreed with Vince’s whole-pile offer")
	var dock := app.talk_dock as TalkDock
	var original_body := dock.full_body_text
	dock._complete_body_reveal()
	check(int(dock.option.sell_price) == shown and dock.sell_quote_delta == 0, "The initial bid must match settlement and have no price change")
	var raised := shown
	for i in 12:
		Trade.Market.record_trade(run, {"copy_id":"bid-rise-%d" % i,"type_id":ticket.type_id}, shown, "Collector")
		app._refresh_talk_dock()
		raised = int(dock.option.sell_price)
		if raised > shown: break
	check(raised > shown and dock.sell_quote_delta == raised - shown and dock.full_body_text == original_body and not dock.typewriter_active, "A rising bid must update in place without starting dialogue over")
	var fallen := raised
	for i in 24:
		Trade.Market.record_trade(run, {"copy_id":"bid-drop-%d" % i,"type_id":ticket.type_id}, raised, "Vince")
		app._refresh_talk_dock()
		fallen = int(dock.option.sell_price)
		if fallen < raised: break
	app._refresh_talk_dock()
	check(fallen < raised and dock.sell_quote_delta == fallen - raised and dock.full_body_text == original_body and not dock.typewriter_active, "A falling bid must keep its last dollar change across unchanged refreshes")
	app._on_talk_dock_choice_requested("vince_swap_offer","review_pile")
	await process_frame
	await RenderingServer.frame_post_draw
	click_prop(display,"select",box)
	click_fixture(desk.inspection.pile_button)
	check(display.pile.size()==1 and run.narrative_flags[Stock.Cargo.CARGO].has(box),"Returning one item changed ownership")
	await process_frame
	await RenderingServer.frame_post_draw
	click_prop(display,"wallet","")
	await process_frame
	await RenderingServer.frame_post_draw
	click_prop(display,"add_to_pile",box)
	await process_frame
	await RenderingServer.frame_post_draw
	await capture("trade-pile")
	table_key(KEY_ESCAPE)
	check(desk.table_open() and not desk.wallet_open and display.pile.size()==2,"Escape from the wallet lost the pile or left the table")
	await process_frame
	await RenderingServer.frame_post_draw
	click_prop(display,"talk","")
	app._on_talk_dock_choice_requested("vince_swap_offer","price_pile")
	table_key(KEY_ESCAPE)
	check(run.pending_talk_event("vince_swap_offer").is_empty() and desk.table_open() and display.pile.size()==2,"Escape from a bulk offer failed to return to the same table")
	click_prop(display,"offer_pile","")
	var entry := run.pending_talk_event("vince_swap_offer")
	var ids: Array = entry.context.get("pile",[])
	var bid: Dictionary = desk.Pile.quote(run,ids,desk.resolver)
	check(not bid.is_empty() and ids==[ticket.id,box],"Vince failed to quote the exact mixed pile")
	if not bid.is_empty():
		var restored := RunState.new()
		restored.from_dict(run.to_dict())
		check(desk.Pile.quote(restored,ids,desk.resolver)==bid,"Continue changed the pile bid or its contents")
		var balance := run.bankroll
		desk.Pile.sell(run,ids,bid.price+1,bid.period,desk.resolver)
		check(run.bankroll==balance and Trade.owned(run).has(ticket.id) and run.narrative_flags[Stock.Cargo.CARGO].has(box),"A stale bulk bid sold part of a pile")
		check(bid.price<bid.individual and bid.price==roundi(bid.individual*0.95),"Incorrect bulk discount")
		var accept := "bulk/%d/%d" % [bid.period,bid.price]
		app._on_talk_dock_choice_requested("vince_swap_offer",accept)
		app._on_talk_dock_choice_requested("vince_swap_offer",accept)
		check(run.bankroll==balance+bid.price and desk.Pile.selection(run).is_empty() and not Trade.owned(run).has(ticket.id) and not run.narrative_flags[Stock.Cargo.CARGO].has(box),"Bulk trade did not settle exactly once")
		check(run.narrative_flags[Trade.BINDER].has(ticket.id) and not Stock.Layout.on_display(run,ticket.id),"A bulk sale immediately restocked the case")
	app._on_talk_dock_choice_requested("vince_swap_offer","leave")
	desk.close_table()
	app.run_state = original
	desk.open_table()


func settle(stage) -> void:
	if stage.motion != null and stage.motion.is_running(): await stage.motion.finished
	for i in 220:
		if stage.room.camera_zoom == stage.room.target_camera_zoom and stage.room.camera_offset == stage.room.target_camera_offset: break
		await process_frame
	await process_frame
	await RenderingServer.frame_post_draw

func capture(stem: String, viewport: Viewport = null) -> void:
	var dir:=OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if dir.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = (viewport if viewport else root).get_texture().get_image()
	if img!=null: img.save_png(dir.path_join(stem+".png"))

func hover_hand(mat, local: Vector2) -> void:
	var point: Vector2 = root.get_screen_transform().affine_inverse()*mat.hand.get_screen_transform()*local
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	motion.relative = Vector2(3,1)
	root.push_input(motion,true)


func brush_stroke(mat, start: Vector2, finish: Vector2) -> void:
	var canvas: GameSurfaceCanvas = mat.surface
	var scale_factor := canvas._board_scale()
	var offset := canvas._board_offset(scale_factor)
	var from := canvas.get_global_transform()*(offset+start*scale_factor)
	var to := canvas.get_global_transform()*(offset+finish*scale_factor)
	var button := InputEventMouseButton.new()
	button.position = from
	button.global_position = from
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = true
	mat.push_input(button,true)
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.global_position = to
	motion.relative = to-from
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	mat.push_input(motion,true)
	button = button.duplicate()
	button.position = to
	button.global_position = to
	button.pressed = false
	mat.push_input(button,true)


# Route physical events through Input so Godot also delivers the project's
# emulated mouse/touch partner. Viewport.push_input alone bypasses that path.
func table_gesture(point: Vector2, touch: bool, cancel := false) -> void:
	var screen := root.get_final_transform()*point
	for down in [true,false]:
		var event: InputEvent
		if touch:
			var tap := InputEventScreenTouch.new()
			tap.canceled = cancel and not down
			tap.position = screen
			tap.pressed = down
			event = tap
		else:
			var button := InputEventMouseButton.new()
			button.button_index = MOUSE_BUTTON_LEFT
			button.position = screen
			button.global_position = screen
			button.canceled = cancel and not down
			button.pressed = down
			event = button
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame


# Positional input goes through the actual mat Window and focused GUI control.
func trace_pack(mat, points: PackedVector2Array, release := true) -> void:
	var frame: Rect2 = mat.seal._frame()
	var transform: Transform2D = mat.seal.get_global_transform()
	var finger := InputEventScreenTouch.new()
	finger.index = 0
	finger.position = transform*(frame.position+frame.size*points[0])
	finger.pressed = true
	mat.push_input(finger,true)
	for i in range(1,points.size()):
		var drag := InputEventScreenDrag.new()
		drag.index = finger.index
		drag.position = transform*(frame.position+frame.size*points[i])
		drag.relative = drag.position-finger.position
		mat.push_input(drag,true)
		finger.position = drag.position
		await process_frame
		if not mat.seal.visible: break
	if release: release_touch(mat,points[-1])

func release_touch(mat, uv: Vector2) -> void:
	var frame: Rect2 = mat.seal._frame()
	var up := InputEventScreenTouch.new()
	up.index=0
	up.position=mat.seal.get_global_transform()*(frame.position+frame.size*uv)
	mat.push_input(up,true)

func drag_seal(mat, amount: float, touch: bool) -> void:
	var frame: Rect2 = mat.seal._frame()
	var start: Vector2 = mat.seal.get_global_transform()*mat.seal.grip_position()
	var delta := Vector2.UP*frame.size.y*0.54*amount
	if mat.seal.tear:
		start = mat.seal.get_global_transform()*(frame.position+frame.size*Vector2(0.035,0.104))
		delta = Vector2.RIGHT*frame.size.x*0.94*amount
	elif mat.seal.style.seam=="bundle":
		delta = Vector2.RIGHT*frame.size.x*0.71*amount
	elif mat.seal.fraction<mat.seal.Wrapper.PEEL_END:
		delta = Vector2.UP*frame.size.y*0.152*amount
	if touch:
		var finger := InputEventScreenTouch.new()
		finger.index = 0
		finger.position = start
		finger.pressed = true
		mat.push_input(finger,true)
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = start+delta
		drag.relative = delta
		mat.push_input(drag,true)
		finger.position = drag.position
		finger.pressed = false
		mat.push_input(finger,true)
	else:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = start
		mouse.global_position = start
		mouse.pressed = true
		mat.push_input(mouse,true)
		var drag := InputEventMouseMotion.new()
		drag.position = start+delta
		drag.global_position = drag.position
		drag.relative = delta
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		mat.push_input(drag,true)
		mouse.position = drag.position
		mouse.global_position = drag.position
		mouse.pressed = false
		mat.push_input(mouse,true)


func seal_key(mat, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	for down in [true,false]:
		event.pressed = down
		mat.push_input(event,true)


func table_key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	for down in [true,false]:
		event.pressed = down
		root.push_input(event,true)


func click_fixture(view: Control) -> void:
	click_fixture_at(view.get_global_rect().get_center())

func click_popup_control(control: Control) -> void:
	var point := root.get_screen_transform().affine_inverse()*control.get_screen_transform()*(control.size*0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion,true)
	click_fixture_at(point)


func click_fixture_at(point: Vector2, viewport: Viewport = null) -> void:
	var target := viewport if viewport else root
	var button := InputEventMouseButton.new()
	button.position = point
	button.global_position = point
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = true
	target.push_input(button, true)
	button = button.duplicate()
	button.pressed = false
	target.push_input(button, true)

func click_prop(view: Control,kind: String,id: String, across := 0.5) -> void:
	for hit: Dictionary in view.hits:
		if hit.kind!=kind or hit.id!=id:continue
		var slot: Rect2 = hit.rect
		var local: Vector2 = view._origin + (slot.position + slot.size * Vector2(across,0.5))*view._scale
		click_fixture_at(view.get_global_transform()*local)
		return
	check(false,"Missing table prop "+kind)
