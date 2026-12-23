extends SceneTree

const PixelSceneCanvasScript := preload("res://scripts/ui/pixel_scene_canvas.gd")
const BarArt := preload("res://scripts/ui/bar_interior_art.gd")
const GameSurfaceCanvasScript := preload("res://scripts/ui/game_surface_canvas.gd")
const BlackjackGameScript := preload("res://scripts/games/blackjack.gd")
const RouletteGameScript := preload("res://scripts/games/roulette.gd")
const Pool := preload("res://scripts/ui/dive_bar/bar_pool.gd")
const PoolView := preload("res://scripts/ui/dive_bar/bar_pool_view.gd")
const PoolMatch := preload("res://scripts/ui/dive_bar/bar_pool_match.gd")
const TalkDockScript := preload("res://scripts/ui/talk_dock.gd")
const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var environment_canvas: Control = PixelSceneCanvasScript.new()
	environment_canvas.size = Vector2(VisualStyleScript.ENVIRONMENT_BOARD_SIZE)
	root.add_child(environment_canvas)
	await process_frame
	environment_canvas.process_mode = Node.PROCESS_MODE_DISABLED
	environment_canvas.set_process(false)
	environment_canvas.call("render_environment_snapshot", {
		"id": "animation_liveness_environment",
		"display_name": "Animation Liveness Environment",
		"reduce_motion": false,
		"interactable_objects": [],
	})
	environment_canvas.call("set_developer_slot_placement_mode", true)
	environment_canvas.call("reset_performance_counters")
	var environment_start: Dictionary = environment_canvas.call("current_view_snapshot")
	for _frame_index in range(24):
		await process_frame
	var environment_end: Dictionary = environment_canvas.call("current_view_snapshot")
	if environment_canvas.process_mode != Node.PROCESS_MODE_PAUSABLE \
			or not environment_canvas.is_processing() \
			or not bool(environment_end.get("scene_idle_animation_active", false)) \
			or float(environment_end.get("scene_animation_time", 0.0)) <= float(environment_start.get("scene_animation_time", 0.0)) \
			or int(environment_end.get("scene_idle_animation_redraw_count", 0)) <= int(environment_start.get("scene_idle_animation_redraw_count", 0)):
		push_error("Environment animation stopped without pointer input while slot placement was active.")
		quit(1)
		return

	if not _check_world_selection_cues(environment_canvas) or not _check_contextual_room_caption(environment_canvas) or not _check_bar_furniture_picking(environment_canvas):
		quit(1)
		return

	# The static texture and the live illustration must coexist in placement mode.
	var bar = environment_canvas.bar_interior
	var initial_clock: float = bar.clock
	var initial_moth: Vector2 = bar.moth_position
	for frame in range(24):
		await process_frame
	if bar.atlas == null or bar.clock <= initial_clock or bar.moth_position == initial_moth:
		push_error("Bar ambient motion stopped while its cached furniture was visible.")
		quit(1)
		return

	environment_canvas.set_developer_slot_family_visible("all", true)
	var review: Dictionary = environment_canvas.developer_slot_placement_snapshot()
	if review.get("active_family") != "all" or not review.get("review_ready", false):
		push_error("Selecting all slot families left a required family unreviewed.")
		quit(1)
		return
	environment_canvas.set_developer_slot_placement_mode(false)
	if not _check_bar_door_exit(environment_canvas) or not _check_bar_edge_pan() \
			or not _check_bar_bottle_heat(environment_canvas) or not _check_bar_pool_visit(environment_canvas):
		quit(1)
		return

	if not _check_apartment_visit(environment_canvas):
		quit(1)
		return

	var game_canvas: Control = GameSurfaceCanvasScript.new()
	game_canvas.size = Vector2(VisualStyleScript.GAME_BOARD_SIZE)
	root.add_child(game_canvas)
	await process_frame
	var blackjack = BlackjackGameScript.new()
	game_canvas.call("set_game_module", blackjack)
	game_canvas.process_mode = Node.PROCESS_MODE_DISABLED
	game_canvas.set_process(false)
	game_canvas.call("render_game_snapshot", {
		"game_id": "animation_liveness_game",
		"surface_renderer": "blackjack",
		"surface_renderer_opaque": true,
		"surface_animates_idle": true,
		"surface_native_low_detail_idle": true,
		"phase": "betting",
		"between_hands": true,
		"dealer_name": "Liveness Dealer",
		"dealer_profile": {"blink_offset": 0},
		"patrons": [{"name": "Liveness Patron", "animation_offset": 320, "watching_player": false}],
		"reduce_motion": false,
	})
	game_canvas.call("reset_performance_counters")
	var game_start: Dictionary = game_canvas.call("current_view_snapshot")
	var cast_start: Dictionary = game_canvas.call("debug_surface_motion_sample")
	for _frame_index in range(24):
		await process_frame
	var game_end: Dictionary = game_canvas.call("current_view_snapshot")
	var cast_end: Dictionary = game_canvas.call("debug_surface_motion_sample")
	if game_canvas.process_mode != Node.PROCESS_MODE_PAUSABLE \
			or not game_canvas.is_processing() \
			or not bool(game_end.get("surface_animation_liveness_active", false)) \
			or int(game_end.get("surface_animation_redraw_count", 0)) <= int(game_start.get("surface_animation_redraw_count", 0)):
		push_error("Game-surface animation stopped without pointer input.")
		quit(1)
		return
	if not bool(game_canvas.call("surface_low_detail_idle")):
		push_error("Blackjack between-hand animation did not retain low-detail rendering.")
		quit(1)
		return
	if not _schedules_full_rate_idle(game_canvas):
		push_error("Blackjack did not schedule a redraw at each idle animation tick.")
		quit(1)
		return
	if not bool(cast_start.get("between_hand_cast_active", false)) \
			or JSON.stringify(cast_start.get("dealer_motion", [])) == JSON.stringify(cast_end.get("dealer_motion", [])) \
			or JSON.stringify(cast_start.get("patron_motion", [])) == JSON.stringify(cast_end.get("patron_motion", [])):
		push_error("Blackjack dealer or patron motion did not advance autonomously between hands.")
		quit(1)
		return

	var bar_dice := preload("res://scripts/games/bar_dice.gd").new()
	game_canvas.call("set_game_module", bar_dice)
	game_canvas.call("render_game_snapshot", bar_dice.surface_state(RunState.new(), {}))
	if not _schedules_full_rate_idle(game_canvas):
		push_error("Bar Dice stopped animating while waiting for the first throw.")
		quit(1)
		return

	var roulette := RouletteGameScript.new()
	var roulette_state := roulette.surface_state(RunState.new(), {})
	game_canvas.call("set_game_module", roulette)
	game_canvas.call("render_game_snapshot", roulette_state)
	if not _schedules_full_rate_idle(game_canvas):
		push_error("Roulette did not schedule a redraw at each idle animation tick.")
		quit(1)
		return
	game_canvas.call("reset_performance_counters")
	var wheel_start: Dictionary = game_canvas.call("debug_surface_motion_sample")
	for _frame_index in range(24):
		await process_frame
	var wheel_end: Dictionary = game_canvas.call("debug_surface_motion_sample")
	var roulette_end: Dictionary = game_canvas.call("current_view_snapshot")
	if wheel_start == wheel_end or int(roulette_end.get("surface_animation_redraw_count", 0)) <= 0:
		push_error("Roulette wheel or ball motion did not advance without pointer input.")
		quit(1)
		return

	roulette_state["reduce_motion"] = true
	game_canvas.call("render_game_snapshot", roulette_state)
	game_canvas.call("reset_performance_counters")
	var reduced: Dictionary = game_canvas.call("debug_advance_idle_liveness", 1.0)
	if not game_canvas.is_processing() or float(reduced.get("surface_idle_animation_fps", -1.0)) != 0.0 \
			or int(reduced.get("surface_animation_redraw_count", -1)) != 0:
		push_error("Reduced motion did not hold idle animation while keeping the game canvas processing.")
		quit(1)
		return

	var portrait := TalkDockScript.PortraitModel.new()
	root.add_child(portrait)
	portrait.set_animation_active(true)
	for tick in range(1, 13):
		portrait._process(1.0 / 60.0)
		if portrait.animation_redraw_count != tick:
			push_error("Dialogue portrait did not schedule a redraw at each idle animation tick.")
			quit(1)
			return

	if not _check_kept_art():
		push_error("Kept art did not repaint for a new stamp or a moving clock.")
		quit(1)
		return

	print("Animation liveness without pointer input: PASS")
	quit(0)


## Kept art repaints for a new stamp. Its moving parts repaint every time, and
## so does art that read the clock without being marked as moving.
func _check_kept_art() -> bool:
	var host := Node2D.new()
	root.add_child(host)
	var ink := PaintLayers.new()
	var painted := {"still": 0, "moving": 0, "clocked": 0}
	for stamp in [1, 1, 1, 2]:
		ink.begin(host, Rect2(0, 0, 64, 64))
		ink.still("still", stamp, func() -> void:
			painted.still += 1
			ink.live(func() -> void: painted.moving += 1))
		ink.still("clocked", null, func() -> void:
			ink.note_clock()
			painted.clocked += 1)
		ink.finish()
	return painted == {"still": 2, "moving": 4, "clocked": 4}


func _schedules_full_rate_idle(canvas: Control) -> bool:
	if not is_equal_approx(float(canvas.call("surface_idle_animation_fps")), 60.0):
		return false
	canvas.call("reset_performance_counters")
	for tick in range(1, 13):
		var status: Dictionary = canvas.call("debug_advance_idle_liveness", 1.0 / 60.0)
		if int(status.get("surface_animation_redraw_count", 0)) != tick:
			return false
	return true


func _check_world_selection_cues(canvas: Control) -> bool:
	canvas.call("set_developer_slot_placement_mode", false)
	var item := {"object_id": "item:fixture", "object_type": "item", "label": "Fixture", "asset_path": "res://assets/art/items/extra_ball_token.png", "focus_point": {"x": 0.3, "y": 0.65}}
	var drink := {"object_id": "drink:fixture", "object_type": "drink", "label": "Fixture drink", "focus_point": {"x": 0.7, "y": 0.65}}
	var machine := {"object_id": "game:fixture", "object_type": "game", "label": "Fixture cabinet", "focus_point": {"x": 0.5, "y": 0.3}}
	var storage := {"object_id": "home_storage:place", "object_type": "home_storage", "label": "Storage Spot", "enabled": false, "focus_point": {"x": 0.2, "y": 0.83}}
	var rent := {"object_id": "home_tenure:status", "object_type": "home_tenure", "label": "Pay Rent", "focus_point": {"x": 0.8, "y": 0.83}}
	storage["short_description"] = "A place for a container."
	for usable: Dictionary in [item, drink, machine, rent]:
		usable["confirm_action_id"] = "use"
	var fixtures := [item, drink, machine, storage, rent]
	canvas.call("render_environment_snapshot", {
		"id": "world_selection_cues",
		"interactable_objects": fixtures,
	})
	if not canvas.call("_generic_prop_has_art", canvas.call("_scene_object", item["object_id"])) \
			or canvas.call("_generic_prop_has_art", canvas.call("_scene_object", storage["object_id"])) \
			or canvas.call("_generic_prop_has_art", canvas.call("_scene_object", rent["object_id"])):
		push_error("Artwork-backed items and untextured home spots were not distinguished.")
		return false
	if not (canvas.call("_room_caption_rect", storage["object_id"]) as Rect2).has_area():
		push_error("The room gave no inspectable example before selection.")
		return false
	for record: Dictionary in fixtures:
		var offer: Dictionary = canvas.call("_scene_object", record["object_id"])
		if offer.is_empty():
			push_error("World object fixture was not composed.")
			return false
		canvas.call("set_selected_object", "")
		var kind := "readable" if record == storage else "action"
		if canvas.call("_room_marker_kind", offer) != kind or not canvas.room_marker_rects.has(offer["id"]):
			push_error("An object's ambient marker did not match its available actions.")
			return false
		canvas.call("_set_hovered_object", offer["id"])
		if canvas.call("_scene_object_cues_visible", offer) or not canvas.call("_selected_object_info").is_empty() \
			or not (canvas.call("_room_caption_rect", offer["id"]) as Rect2).has_area():
			push_error("Pointing should identify the object while keeping the full card closed.")
			return false
		canvas.call("set_selected_object", offer["id"])
		var other_id: String = str(machine["object_id"] if record != machine else item["object_id"])
		canvas.call("_set_hovered_object", other_id)
		var info: Dictionary = canvas.call("_selected_object_info")
		if not canvas.call("_scene_object_cues_visible", offer) or info.get("object_id") != offer["id"] \
			or canvas.call("_scene_object_cues_visible", canvas.call("_scene_object", other_id)) \
			or not canvas.tooltip_text.is_empty():
			push_error("Selecting a world object did not reveal its cues and details.")
			return false
		if not canvas.get("info_card_animating") or float(canvas.call("_object_info_reveal_opacity")) >= 1.0:
			push_error("World object selection did not start a fade: " + str(offer["id"]))
			return false
		canvas.call("_update_info_card_animation", 1.0)
		if canvas.get("info_card_animating") or float(canvas.call("_object_info_reveal_opacity")) < 1.0:
			push_error("World object selection did not settle: " + str(offer["id"]))
			return false
		canvas.call("set_selected_object", "")
		if canvas.call("_scene_object_cues_visible", offer):
			push_error("Clearing selection did not remove world object cues.")
			return false
	storage["enabled"] = true
	storage["confirm_action_id"] = "place"
	canvas.call("render_environment_snapshot", {"id": "world_selection_cues", "interactable_objects": fixtures})
	if canvas.call("_room_marker_kind", canvas.call("_scene_object", storage["object_id"])) != "action" \
			or not canvas.room_unlock_time.has(storage["object_id"]):
		push_error("Unlocking storage did not call attention to its new action.")
		return false
	canvas.call("_advance_room_guides", 10.0)
	canvas.call("render_environment_snapshot", {"id": "world_selection_cues", "interactable_objects": fixtures})
	if canvas.room_unlock_time.has(storage["object_id"]):
		push_error("Refreshing the same room replayed the storage unlock.")
		return false
	canvas.set("reduce_motion", true)
	canvas.call("set_selected_object", item["object_id"])
	var snapped := not bool(canvas.get("info_card_animating")) and float(canvas.call("_object_info_reveal_opacity")) >= 1.0
	canvas.call("set_selected_object", "")
	canvas.set("reduce_motion", false)
	if not snapped:
		push_error("Reduce Motion did not bypass the item entrance.")
	return snapped


# Check room recommendations without pointer input or accepting an offer.
func _check_contextual_room_caption(canvas: Control) -> bool:
	var run := RunState.new()
	run.start_new("ROOM-OPPORTUNITIES")
	run.current_environment = {"id": "bar", "archetype_id": "bar", "game_ids": ["pull_tabs"]}
	run.bankroll = 20
	var game := {"object_id": "game:pull_tabs", "source_id": "pull_tabs", "object_type": "game", "label": "Pull Tabs",
		"available_actions": [{"id": "enter_game", "label": "Play"}], "focus_point": {"x": 0.3, "y": 0.6}}
	var shop := {"object_id": "shopkeeper:merchant", "object_type": "shopkeeper", "label": "Merchant",
		"confirm_action_id": "open_shop", "focus_point": {"x": 0.7, "y": 0.6}}
	var records := [shop, game]
	var snapshot := {"id": "bar", "interactable_objects": records}
	canvas.call("render_environment_snapshot", snapshot)
	if canvas.room_landmark_id != shop.object_id:
		push_error("An ordinary machine displaced the existing room landmark.")
		return false
	run.add_item("xray_glasses")
	var view_model := preload("res://scripts/ui/rooms/environment_interaction_view_model.gd")
	snapshot = view_model.environment_snapshot(run, {"interactable_objects": records})
	canvas.call("render_environment_snapshot", snapshot)
	if canvas.room_landmark_id != game.object_id or not canvas.selected_object_id.is_empty():
		push_error("Carrying the glasses did not surface a usable dispenser before selection.")
		return false
	var cash_in := {"key": "redeem", "enabled": true, "record": {"object_id": "game_hook:pull_tabs:ticket_redeemer"},
		"action": {"id": "redeem_pull_tab_winners", "payout_ready": true}, "label": "Cash in"}
	shop["attached_room_actions"] = [cash_in]
	canvas.call("render_environment_snapshot", snapshot)
	if canvas.room_landmark_id != shop.object_id:
		push_error("An outstanding prize did not surface its physical counter.")
		return false
	cash_in["enabled"] = false
	canvas.call("render_environment_snapshot", snapshot)
	if canvas.room_landmark_id != game.object_id:
		push_error("An unavailable cash-in action displaced usable gear.")
		return false
	run.remove_item("xray_glasses")
	canvas.call("render_environment_snapshot", view_model.environment_snapshot(run, {"interactable_objects": records}))
	if canvas.room_landmark_id != shop.object_id:
		push_error("The room continued promoting gear that had left the inventory.")
		return false
	var opportunities := preload("res://scripts/ui/rooms/room_opportunities.gd")
	var ready := {"players_card_ready_to_claim": true, "players_card_can_claim": true}
	var claim: Dictionary = opportunities.for_run(run, ready)
	if not claim.has("travel:grand_casino_cage") or not claim.has("casino_fixture:cage_counter"):
		push_error("A claimable card did not identify the Cage and its counter.")
		return false
	ready.merge({"players_card_can_claim": false, "grand_casino_atm_debt": 21}, true)
	if opportunities.for_run(run, ready).has("travel:grand_casino_cage"):
		push_error("A blocked claim suggested an unaffordable marker payment.")
		return false
	run.bankroll = 21
	var payment: Dictionary = opportunities.for_run(run, ready)
	if not payment.has("casino_fixture:cage_atm") or payment.has("casino_fixture:cage_counter"):
		push_error("A funded marker did not point to repayment before the card claim.")
		return false
	# Neither offer has a known content ID. Ranking follows the live terms.
	var tip := {"object_id": "event:shift_work", "object_type": "event", "source_id": "shift_work", "label": "Odd job",
		"available_actions": [{"id": "inspect_event_choices", "label": "Talk"}], "focus_point": {"x": 0.2, "y": 0.4}}
	var rest := {"object_id": "service:quiet_seat", "object_type": "service", "source_id": "quiet_seat", "label": "Quiet seat",
		"available_actions": [{"id": "use_service_hook", "label": "Rest"}], "focus_point": {"x": 0.6, "y": 0.4}}
	var choice := {"enabled": true, "consequences": {"bankroll_delta": 14, "suspicion_delta": 1}}
	var offers := {"event_options": [{"id": "shift_work", "choices": [choice]}],
		"service_options": [{"id": "quiet_seat", "enabled": true, "deltas": {"bankroll_delta": -2, "suspicion_delta": -12}}],
		"interactable_objects": [tip, rest, game, shop]}
	run.bankroll = 8
	run.suspicion["level"] = 0
	run.add_item("xray_glasses")
	canvas.call("render_environment_snapshot", view_model.environment_snapshot(run, offers))
	if canvas.room_landmark_id != tip.object_id or canvas.room_alternative_id != game.object_id:
		push_error("Cash pressure and carried gear did not surface two distinct available plays.")
		return false
	run.suspicion["level"] = 90
	canvas.call("render_environment_snapshot", view_model.environment_snapshot(run, offers))
	if canvas.room_landmark_id != rest.object_id:
		push_error("High Heat did not change which of the same room actions was most useful.")
		return false
	choice["effects_hidden"] = true
	run.suspicion["level"] = 0
	offers.service_options[0].enabled = false
	canvas.call("render_environment_snapshot", view_model.environment_snapshot(run, offers))
	if canvas.room_landmark_id != game.object_id or not canvas.room_alternative_id.is_empty():
		push_error("A private payoff or unavailable service still influenced the room labels.")
		return false
	run.current_environment["game_ids"] = []
	var route := {"id": "near", "label": "Roadside Bar", "enabled": true, "cost": 1,
		"preview": {"level": "full", "game_ids": ["pull_tabs"]}}
	offers["travel_choices"] = [route]
	var scouted: Dictionary = opportunities.for_run(run, {}, offers)
	route.preview.level = "partial"
	if scouted.get("map_destination") != "Roadside Bar" or opportunities.for_run(run, {}, offers).has("map_destination"):
		push_error("Travel suggestions did not respect the player's scouting information.")
		return false
	var slot := {"source_id": "slot", "runtime_state": {"slot_free_spins": 2}}
	if opportunities.action_priority(slot, {"id": "enter_game"}, {"game:slot": -1}) < opportunities.MIN_SUGGESTION:
		push_error("An earned play was discarded because a new wager was unaffordable.")
		return false
	slot.runtime_state.slot_free_spins = 0
	if opportunities.action_priority(slot, {"id": "enter_game"}, {"game:slot": -1}) >= 0:
		push_error("A depleted fixture continued offering an unaffordable play.")
		return false
	return true


func _check_apartment_visit(canvas: Control) -> bool:
	var bed := {"object_id": "home_sleep:bed", "object_type": "home_sleep",
		"confirm_action_id": "home_sleep", "available_actions": [{"id": "home_sleep", "label": "Sleep"}]}
	var visit := {"id": "apartment", "environment_visit_id": "home-1", "interactable_objects": [bed]}
	canvas.render_environment_snapshot(visit)
	var home = canvas.apartment
	if home == null or not canvas._apartment_bed_hidden(bed.object_id):
		push_error("The bedroom should start closed on arrival.")
		return false
	var doorway: Vector2 = home.DOORS["Bedroom"].get_center()
	home.update_pointer(doorway)
	if home.art.door_hint != "Bedroom" or not canvas._apartment_bed_hidden(bed.object_id):
		push_error("Hovering a door should preview it without entering the bedroom.")
		return false
	home.interact(doorway, false)
	canvas.set_selected_object(bed.object_id)
	canvas.render_environment_snapshot(visit)
	if canvas.apartment != home or canvas._apartment_bed_hidden(bed.object_id) or canvas.selected_object_id != bed.object_id:
		push_error("Refreshing the apartment lost the open bedroom or sleep action.")
		return false
	home.tabs["Bathroom"].pressed.emit()
	if not canvas._apartment_bed_hidden(bed.object_id) or not canvas.selected_object_id.is_empty():
		push_error("The bathroom retained a sleep action through a closed bedroom wall.")
		return false
	home.art.bath_reveal = 1.0
	var toilet: Vector2 = home.BATH["Toilet"].get_center()
	home.update_pointer(toilet)
	if home.art.routine != "flush":
		push_error("Moving the mouse over the toilet should start the flush.")
		return false
	home.art.routine = ""
	home.update_pointer(toilet)
	home.interact(toilet, false)
	if not home.art.routine.is_empty():
		push_error("A stationary mouse or a click replayed a hover reaction.")
		return false
	home.update_pointer(home.Art.HIDDEN)
	home.interact(toilet, true)
	if home.art.routine != "flush":
		push_error("Tapping a fixture should work without a mouse.")
		return false
	canvas.render_environment_snapshot({"id": "corner_store", "environment_visit_id": "away"})
	if canvas.apartment != null or canvas._panorama_active():
		push_error("Leaving home kept the apartment controls in the next venue.")
		return false
	return true


func _check_bar_furniture_picking(canvas: Control) -> bool:
	const Art := preload("res://scripts/ui/bar_interior_art.gd")
	if Art.object_plane(377.0, 0, "bar_tap_counter") != Art.FurnitureDepth.COUNTER:
		push_error("Drink service on the tap counter is hidden behind its own surface.")
		return false
	canvas.set_object_labels_and_borders_enabled(false)
	# At both panorama ends, only the exposed part of the prop accepts inspection.
	for point: Vector2 in [Vector2(450,356), Vector2(1100,368), Vector2(1170,508)]:
		var anchor := (point + Art.ART_ORIGIN) / Art.ART_SIZE
		var record := {"object_id": "item:token", "object_type": "item", "label": "Token",
			"confirm_action_id": "use", "focus_point": {"x": anchor.x, "y": anchor.y}}
		canvas.render_environment_snapshot({"id": "bar", "interactable_objects": [record]})
		var unit: float = canvas.BOARD_SIZE.y / Art.ART_SIZE.y
		canvas._set_bar_pan(0.0 if point.x < 600 else 1.0)
		canvas._update_camera_target_if_needed()
		canvas.camera_offset = canvas.target_camera_offset
		var lip := (point + Art.ART_ORIGIN) * unit
		var exposed: Vector2 = canvas._board_to_local_position(lip - Vector2(0, 4))
		var covered: Vector2 = canvas._board_to_local_position(lip + Vector2(0, 4))
		if not canvas._object_ids_at_local_position(exposed).has("item:token") or canvas._object_ids_at_local_position(covered).has("item:token"):
			push_error("Bar furniture did not separate exposed and covered interactions at " + str(point))
			return false
	return true


func _check_bar_door_exit(canvas: Control) -> bool:
	const Art := preload("res://scripts/ui/bar_interior_art.gd")
	var leave := {"object_id": "travel:leave", "object_type": "travel", "label": "Leave",
		"confirm_action_id": "open_map", "available_actions": [{"id": "open_map", "label": "Open Map"}],
		"focus_point": {"x": 0.97, "y": 0.91}}
	canvas.render_environment_snapshot({"id": "bar", "interactable_objects": [leave]})
	canvas._set_bar_pan(0.0)
	canvas._update_camera_target_if_needed()
	canvas.camera_offset = canvas.target_camera_offset
	var door := Art.exit_door_bounds().get_center() + Art.ART_ORIGIN
	var doorway: Vector2 = door * canvas.room_board_size / Art.ART_SIZE
	var former_exit: Vector2 = Vector2(0.97, 0.91) * canvas.room_board_size
	if not canvas._object_ids_at_local_position(canvas._board_to_local_position(doorway)).has("travel:leave") \
			or canvas._object_ids_at_local_position(canvas._board_to_local_position(former_exit)).has("travel:leave"):
		push_error("The Leave action was not attached to the Bar's illustrated doorway.")
		return false
	canvas.set_object_labels_and_borders_enabled(true)
	canvas._set_bar_pan(1.0)
	canvas._update_camera_target_if_needed()
	canvas.camera_offset = canvas.target_camera_offset
	var caption: Rect2 = canvas._room_caption_rect("travel:leave")
	var target: Vector2 = canvas._board_to_local_position(caption.get_center())
	if not caption.has_area() or not Rect2(Vector2.ZERO, canvas.size).has_point(target) \
			or not canvas._object_ids_at_local_position(target).has("travel:leave"):
		push_error("The exit label stopped offering Leave at the other end of the Bar.")
		return false
	return true


func _check_bar_edge_pan() -> bool:
	var inner := BarArt.edge_pan_speed(0.04)
	var middle := BarArt.edge_pan_speed(0.02)
	var outer := BarArt.edge_pan_speed(0.0)
	if not is_zero_approx(BarArt.edge_pan_speed(0.051)) \
			or inner >= 0.0 or middle >= inner or outer >= middle \
			or absf(outer - middle) <= absf(middle - inner) \
			or not is_equal_approx(BarArt.edge_pan_speed(0.98), -middle):
		push_error("Bar edge panning did not start in the outer 5% or accelerate toward both edges.")
		return false
	return true


func _check_bar_bottle_heat(canvas: Control) -> bool:
	var run := RunState.new()
	run.start_new("BAR-BOTTLE-HEAT")
	run.current_environment = {"id": "bar", "archetype_id": "bar"}
	run.drunk_level = 80
	var art = canvas.bar_interior
	canvas.bar_bottles_dropped.connect(run.record_bar_bottle_drops)
	var before := run.suspicion_level()
	# Bottle 1 can fall. A slow nudge does not tip it past the shelf edge.
	art.bottle_speeds[1] = 0.1
	art.update_bottles(0.02)
	if run.suspicion_level() != before:
		push_error("A bottle wobble added Heat.")
		return false
	for index in [1, 5]:
		art.bottle_angles[index] = 0.45
		art.bottle_speeds[index] = 2.0
	art.update_bottles(0.02)
	# Advancing through the fall, bounce and reset cannot charge the same drop again.
	for frame in range(100):
		art.update_bottles(0.03)
	if run.suspicion_level() != before + 6:
		push_error("Two falling bottles did not add exactly 3 Heat apiece.")
		return false
	return true


func _check_bar_pool_visit(canvas: Control) -> bool:
	var visit := {"id": "bar", "environment_visit_id": "pool-visit-1", "interactable_objects": []}
	canvas.render_environment_snapshot(visit)
	var art = canvas.bar_interior
	var pool: Pool = art.pool
	art.bottle_angles[2] = 0.48
	art.bottle_lean[2] = 0.48
	pool.balls[1] = Vector2(120, 36)
	canvas.render_environment_snapshot(visit)
	if art.bottle_angles[2] == 0.0 or pool.balls[1] == Pool.RACK_TIP:
		push_error("Refreshing the same room interrupted its ongoing table or shelf state.")
		return false
	canvas.render_environment_snapshot({"id": "corner_store", "environment_visit_id": "pool-away"})
	visit.environment_visit_id = "pool-visit-2"
	canvas.render_environment_snapshot(visit)
	if art.bottle_angles[2] != 0.0 or art.bottle_lean[2] != 0.0 or pool.balls.size() != 16 or pool.balls[1] != Pool.RACK_TIP:
		push_error("Returning to the Bar did not restore the shelf and the full rack.")
		return false
	canvas._set_bar_pan(1.0)
	canvas._update_camera_target_if_needed()
	canvas.camera_offset = canvas.target_camera_offset
	var felt: Vector2 = (art.pool_to_art(Vector2(148, 90)) + art.ART_ORIGIN) * canvas.room_board_size / art.ART_SIZE
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.position = canvas._board_to_local_position(felt)
	canvas._gui_input(tap)
	if not canvas.bar_pool_focused or canvas.target_camera_zoom <= 1.0 or (canvas.bar_pool_view != null and canvas.bar_pool_view.visible):
		push_error("The first table tap should focus the room and leave the balls reachable.")
		return false
	canvas.camera_zoom = canvas.target_camera_zoom
	canvas.camera_offset = canvas.target_camera_offset
	pool.rack(true)
	var cue: Vector2 = art.pool_to_art(pool.balls[0]) + art.ART_ORIGIN
	for offset in [-20.0, 18.0]:
		var motion := InputEventMouseMotion.new()
		motion.position = canvas._board_to_local_position((cue + Vector2(offset, 0)) * canvas.room_board_size / art.ART_SIZE)
		canvas._gui_input(motion)
	var start_pose := pool.orientations[0]
	art.advance_pool(0.06)
	var after_swipe := pool.balls[0]
	var brushed_pose := pool.orientations[0]
	if after_swipe.x <= Pool.CUE_SPOT.x or pool.match_state.enabled or brushed_pose.is_equal_approx(start_pose):
		push_error("A room swipe did not move the live ball and switch to free play.")
		return false

	tap.position = canvas._board_to_local_position(felt)
	canvas._gui_input(tap)
	if canvas.bar_pool_view == null or canvas.bar_pool_view.pool != pool or pool.balls[0] != after_swipe \
			or canvas.bar_pool_view.ball_art != art.ball_art or pool.orientations[0] != brushed_pose:
		push_error("The second table tap did not open the live room rack.")
		return false
	var view = canvas.bar_pool_view
	view._opened_at = -1.0  # The opening tap is complete.
	var leave: Vector2 = view.Art.LEAVE_PLATE.get_center()
	view._button(leave, true, view.Pointer.MOUSE)
	view._button(leave, true, view.Pointer.TOUCH)
	if not view.visible:
		push_error("The Leave press exposed room objects to a synthesized second press.")
		return false
	view._button(leave, false, view.Pointer.MOUSE)
	if view.visible or pool.orientations[0] != brushed_pose:
		push_error("Leaving the table did not return its live pose to the Bar.")
		return false
	pool.rack()
	return _check_shot_controls(canvas) and _check_pool_shots(pool) and _check_pool_match(pool) and _check_quick_pool() and _check_pool_roll()


func _pool_pointer(view: PoolView, kind: String, at: Vector2, touch: bool, emulated := false) -> void:
	var position := view.fixture.position + at * view.fixture.scale
	var event: InputEvent
	if touch and kind == "drag":
		var drag := InputEventScreenDrag.new()
		drag.position = position
		drag.index = 3
		event = drag
	elif touch:
		var tap := InputEventScreenTouch.new()
		tap.position = position
		tap.index = 3
		tap.pressed = kind == "press"
		tap.canceled = kind == "cancel"
		event = tap
	elif kind == "drag":
		var move := InputEventMouseMotion.new()
		move.position = position
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		event = move
	else:
		var button := InputEventMouseButton.new()
		button.position = position
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = kind == "press"
		button.canceled = kind == "cancel"
		event = button
	if emulated:
		event.device = InputEvent.DEVICE_ID_EMULATION
	view._gui_input(event)


func _pool_click(view: PoolView, at: Vector2, touch: bool) -> void:
	_pool_pointer(view, "press", at, touch)
	_pool_pointer(view, "release", at, touch)


func _check_shot_controls(canvas: Control) -> bool:
	const Panel := PoolView.ShotPanel
	var pool: Pool = canvas.bar_interior.pool
	for touch: bool in [false, true]:
		pool.rack()
		canvas._open_bar_pool()
		var view: PoolView = canvas.bar_pool_view
		view._opened_at = -1.0
		var cue := view.Art.project(pool.balls[0])
		var handle := view._crosshair()
		var line := Vector2(80, -20).normalized()
		var target := view.Art.project(pool.balls[0] + line * 48.0)
		_pool_pointer(view, "press", handle, touch)
		_pool_pointer(view, "drag", target, touch)
		_pool_pointer(view, "release", target, touch)
		view._motion(cue, view.Pointer.MOUSE)
		var axis := view._cue_direction()
		var rear := cue - axis * 24.0
		_pool_pointer(view, "press", rear, touch)
		_pool_pointer(view, "drag", rear - axis * 15.0, touch)
		_pool_pointer(view, "release", rear, touch)
		if view.shot.locked or pool.shots != 0 or not view.shot.aim.is_equal_approx(line):
			push_error("Returning an unlocked cue to rest fired or changed the aim.")
			return false

		var tip := Panel.BALL + Vector2(11, -9)
		_pool_click(view, tip, touch)
		var lock := Panel.ACTION.get_center()
		_pool_click(view, lock, touch)
		_pool_click(view, lock, touch)
		if view.shot.locked or view.shot.contact.x <= 0 or view.shot.contact.y >= 0:
			push_error("Unlocking aim lost the spin setting.")
			return false
		_pool_click(view, lock, touch)
		_pool_pointer(view, "press", Panel.LIFT_AREA.get_center(), touch)
		_pool_pointer(view, "release", Vector2(Panel.LIFT_END, 263), touch)
		_pool_click(view, view.Art.project(pool.balls[0] + Vector2(24, 28)), touch)
		_pool_click(view, rear, touch)
		_pool_pointer(view, "press", rear, touch)
		_pool_pointer(view, "drag", rear - axis * 40.0, touch)
		_pool_pointer(view, "release", rear, touch)
		_pool_pointer(view, "press", rear, touch)
		_pool_pointer(view, "drag", rear - axis * 28.0, touch)
		_pool_pointer(view, "cancel", rear, touch)
		if pool.shots != 0 or not view.shot.locked or not view.shot.aim.is_equal_approx(line) or view.shot.power != 0.0 or view.shot.elevation != 1.0:
			push_error("A front tap, returned cue or canceled stroke fired, unlocked aim or lost the cue angle.")
			return false

		var pull := axis * view.FULL_DRAW
		_pool_pointer(view, "press", rear, touch)
		_pool_pointer(view, "drag", rear - pull, touch)
		_pool_pointer(view, "press", rear, not touch, true)
		_pool_pointer(view, "release", rear, not touch, true)
		if not is_equal_approx(view.shot.power, 1.0):
			push_error("Full draw did not reach full power or an emulated event interrupted the stroke.")
			return false
		_pool_pointer(view, "drag", rear - pull * 0.5, touch)
		if not is_equal_approx(view.shot.power, 0.5):
			push_error("Bringing the cue partway forward did not reduce its power.")
			return false
		_pool_pointer(view, "release", rear - pull * 0.5, touch)
		if pool.shots != 1 or not pool.velocities[0].is_equal_approx(line * Pool.shot_speed(0.5) * 0.88) or pool.side_spin[0] <= 0 or pool.cue_curve <= 0 or pool.roll[0].dot(line) <= 0:
			push_error("Releasing the drawn cue did not strike once with the chosen line, speed, spin and elevation.")
			return false
		pool.rack()
		view.refresh()
		var contact := pool.aim_contact(Vector2.RIGHT)
		if contact.ball != 1 or not contact.normal.is_equal_approx(Vector2.RIGHT):
			push_error("The break guide did not identify the apex ball and its outgoing direction.")
			return false
		var short_draw := view.Art.project(pool.balls[0]) - view._cue_direction() * 24.0
		_pool_pointer(view, "press", short_draw, touch)
		_pool_pointer(view, "release", short_draw - Vector2(0.5, 0), touch)
		if pool.shots != 1 or pool.velocities[0].x <= 0.0:
			push_error("A short unlocked draw was discarded.")
			return false
		view.close()
	pool.rack()
	return true


func _check_quick_pool() -> bool:
	var draw := _cue_after_contact(1.0)
	var follow := _cue_after_contact(-1.0)
	if draw >= 0.0 or follow <= 0.0:
		push_error("Low and high contact did not draw back and follow through the same head-on shot.")
		return false
	var left := _bank_result(-1.0)
	var right := _bank_result(1.0)
	if left >= 0.0 or right <= 0.0:
		push_error("Opposite side spin did not change the rebound in opposite directions.")
		return false
	var level := _curve_result(0.0)
	var raised := _curve_result(0.75)
	if absf(level) > 0.05 or raised <= level + 1.0:
		push_error("An elevated side-spin shot did not curve away from the level shot.")
		return false
	var pool := Pool.new()
	for i in range(1, Pool.BALL_COUNT):
		pool.pocketed[i] = 1
	pool.sunk = Pool.BALL_COUNT - 1
	pool.advance(0.02)
	if pool.sunk != 0 or not pool.can_shoot() or pool.balls[1] != Pool.RACK_TIP:
		push_error("Clearing the casual table did not deal a fresh rack.")
		return false
	return true


func _check_pool_roll() -> bool:
	var pool := Pool.new()
	var stripe := 9
	var start := Vector2(22, 106)
	var direction := Vector2(0.6, -0.8)
	var axis := Vector3(direction.y, direction.x, 0.0)
	var initial := pool.orientations[stripe]
	pool.balls[stripe] = start
	pool.velocities[stripe] = direction * 135.0
	pool.roll[stripe] = pool.velocities[stripe]
	pool.moving = true
	for tick in range(120):
		pool.advance(Pool.STEP)
		var radians := (pool.balls[stripe] - start).dot(direction) / Pool.BALL_RADIUS
		var expected := Quaternion(axis, radians) * initial
		if absf(expected.dot(pool.orientations[stripe])) < 0.99999:
			push_error("The stripe slipped or jumped during a free roll at step %d." % tick)
			return false

	pool.rack()
	pool.balls[stripe] = Vector2(280, 97)
	pool.velocities[stripe] = Vector2(110, 0)
	pool.roll[stripe] = pool.velocities[stripe]
	pool.moving = true
	while pool.velocities[stripe].x > 0.0:
		var before := pool.orientations[stripe]
		pool.advance(Pool.STEP)
		if absf(before.dot(pool.orientations[stripe])) < 0.995:
			push_error("A bank snapped the stripe around to the outgoing heading.")
			return false
	if pool.roll[stripe].x <= 0.0:
		push_error("The cushion reversed natural roll before cloth friction could act.")
		return false

	pool.rack()
	pool.balls[0] = Vector2(82, 36)
	pool.balls[stripe] = Vector2(94, 36)
	initial = pool.orientations[stripe]
	pool.strike(Vector2.RIGHT, 180.0, Vector2(0.7, 0), 0.0)
	for tick in range(8):
		pool.advance(Pool.STEP)
		if pool.velocities[stripe].x > 0.0:
			break
	if pool.velocities[stripe].x <= 0.0 or pool.side_spin[stripe] >= 0.0 or pool.orientations[stripe] != initial:
		push_error("Ball contact must transfer English without turning the stripe instantly.")
		return false
	pool.advance(Pool.STEP * 3.0)
	if pool.orientations[stripe].is_equal_approx(initial):
		push_error("The struck stripe did not rotate after contact.")
		return false

	pool.rack()
	pool.moving = true
	pool.side_spin[0] = 40.0
	pool.advance(Pool.STEP)
	initial = pool.orientations[0]
	if not pool.can_shoot() or not pool.advance(0.05) or pool.balls[0] != Pool.CUE_SPOT \
			or pool.orientations[0].is_equal_approx(initial):
		push_error("A ball spinning in place must keep turning while the next shot is available.")
		return false
	for tick in range(90):
		pool.advance(0.04)
	if pool.side_spin[0] != 0.0 or pool.advance(Pool.STEP):
		push_error("Residual side spin never settled.")
		return false
	return true


func _cue_after_contact(height: float) -> float:
	var pool := Pool.new()
	pool.balls[0] = Vector2(68,30)
	pool.balls[1] = Vector2(90,30)
	pool.strike(Vector2.RIGHT, 205.0, Vector2(0,height), 0.0)
	for i in range(36):
		pool.advance(Pool.STEP)
	return pool.velocities[0].x


func _bank_result(side: float) -> float:
	var pool := Pool.new()
	pool.balls[0] = Vector2(263,38)
	pool.strike(Vector2.RIGHT, 230.0, Vector2(side,0), 0.0)
	for i in range(30):
		pool.advance(Pool.STEP)
	return pool.velocities[0].y


func _curve_result(lift: float) -> float:
	var pool := Pool.new()
	pool.balls[0] = Vector2(72,32)
	pool.strike(Vector2.RIGHT, 215.0, Vector2(0.8,0), lift)
	for i in range(35):
		pool.advance(Pool.STEP)
	return pool.balls[0].y - 32.0


func _check_pool_shots(pool: Pool) -> bool:
	# A free rolling ball stops at v²/(2 μr g), in metres.
	pool.balls[0] = Vector2(28, 33)
	var start := pool.balls[0]
	pool.velocities[0] = Vector2.RIGHT * (0.4 * Pool.UNITS_PER_METRE)
	pool.roll[0] = pool.velocities[0]
	pool.moving = true
	_settle_pool(pool)
	var metres := pool.balls[0].distance_to(start) / Pool.UNITS_PER_METRE
	if pool.moving or absf(metres - 0.4 * 0.4 / (2.0 * 0.01 * 9.81)) > 0.01:
		push_error("Free roll stopped at %.3f metres." % metres)
		return false

	pool.rack()
	pool.balls[0] = start
	pool.strike(Vector2.RIGHT, 0.9 * Pool.UNITS_PER_METRE, Vector2.ZERO, 0.0)
	for tick in range(50):
		pool.advance(Pool.STEP)
		if pool.roll[0].is_equal_approx(pool.velocities[0]):
			break
	if not pool.roll[0].is_equal_approx(pool.velocities[0]) or absf(pool.velocities[0].x / Pool.UNITS_PER_METRE - 0.9 * 5.0 / 7.0) > 0.002:
		push_error("A sliding center-ball shot did not enter natural roll at five sevenths of launch speed.")
		return false

	for draw: float in [0.5, 1.0]:
		pool.rack()
		pool.balls[0] = start
		pool.shoot(Vector2.LEFT * Pool.MAX_PULL * draw)
		var mph := pool.velocities[0].length() / (Pool.UNITS_PER_METRE * 0.44704)
		var target_mph := 3.0 if draw == 0.5 else 20.0
		if absf(mph - target_mph) > 0.05:
			push_error("Expected %.1f mph at %d%% draw, got %.2f." % [target_mph, roundi(draw * 100), mph])
			return false
		var banks := 0
		var heading := 1.0
		var travel := 0.0
		for tick in range(3600):
			var before := pool.balls[0]
			pool.advance(Pool.STEP)
			travel += before.distance_to(pool.balls[0])
			if not pool.moving:
				break
			if pool.velocities[0].x * heading < 0.0:
				banks += 1
				heading = -heading
		if pool.moving or (draw == 1.0 and banks < 3):
			push_error("Unexpected bank shot at %d%% draw (%d end rails)." % [roundi(draw * 100), banks])
			return false
		print("Pool %d%% draw: %.2f mph, %d end rails, %.2f m travelled." % [roundi(draw * 100), mph, banks, travel / Pool.UNITS_PER_METRE])

	pool.rack()
	if not pool.shoot(Vector2(-55, 0)) or pool.shoot(Vector2(-55, 0)):
		push_error("The pool table did not accept exactly one break shot.")
		return false
	var rack_tip: Vector2 = pool.RACK_TIP
	_settle_pool(pool)
	if pool.moving or pool.balls[1].distance_to(rack_tip) < 8.0:
		push_error("The break did not transfer momentum to the rack and settle.")
		return false

	pool.rack()
	_play_side_pocket_shot(pool, 1)
	for step in range(220):
		pool.advance(0.02)
	if not pool.pocketed[1] or pool.sunk != 1:
		push_error("A lined-up shot did not pocket its object ball.")
		return false

	pool.rack()
	pool.balls[0] = Vector2(144, 25)
	pool.shoot(Vector2(0, 27))
	for step in range(220):
		pool.advance(0.02)
	if not pool.scratched or not pool.can_shoot() or pool.sunk != 0 or pool.balls[0] != pool.CUE_SPOT:
		push_error("A scratched cue ball did not return for the next shot.")
		return false
	return true


func _check_pool_match(pool: Pool) -> bool:
	pool.rack(true)
	var match_state := pool.match_state
	pool.shoot(Vector2(-12, 0))
	_settle_pool(pool)
	if match_state.side != PoolMatch.Side.HOUSE or not match_state.ball_in_hand:
		push_error("A soft break did not give the House ball in hand.")
		return false
	pool.place_cpu_cue()
	if pool.shoot(Vector2(-22, 0)) or not pool.shoot(pool.cpu_pull(), PoolMatch.Side.HOUSE):
		push_error("The House did not place the cue and take its own turn.")
		return false
	_settle_pool(pool)

	pool.rack(true)
	match_state.on_break = false
	_play_side_pocket_shot(pool, 1)
	_settle_pool(pool)
	if match_state.groups != [PoolMatch.Group.SOLIDS, PoolMatch.Group.STRIPES] or match_state.side != PoolMatch.Side.PLAYER:
		push_error("A legal open-table pot did not assign both groups and continue the turn.")
		return false

	pool.balls[0] = Vector2(144, 25)
	pool.shoot(Vector2(0, 27))
	_settle_pool(pool)
	if not match_state.ball_in_hand or match_state.side != PoolMatch.Side.HOUSE \
			or pool.place_cue(pool.balls[8]) or not pool.place_cue(Pool.CUE_SPOT):
		push_error("A scratch did not switch sides and require valid cue ball placement.")
		return false

	pool.rack(true)
	match_state.on_break = false
	_play_side_pocket_shot(pool, 8)
	_settle_pool(pool)
	if match_state.winner != PoolMatch.Side.HOUSE or pool.can_shoot():
		push_error("The early 8-ball did not end the match.")
		return false

	pool.rack(true)
	match_state.on_break = false
	match_state.groups = [PoolMatch.Group.SOLIDS, PoolMatch.Group.STRIPES]
	for ball in range(1, 8):
		pool.pocketed[ball] = 1
	_play_side_pocket_shot(pool, 8)
	_settle_pool(pool)
	if match_state.winner != PoolMatch.Side.PLAYER or pool.can_shoot():
		push_error("Clearing a group and pocketing the 8-ball did not win the match.")
		return false
	return true


func _play_side_pocket_shot(pool: Pool, ball: int) -> void:
	pool.balls[0] = Vector2(144, 61)
	pool.balls[ball] = Vector2(144, 24)
	# Keep the cue ball sliding at contact so it stays out of the pocket.
	pool.strike(Vector2.UP, 2.2 * Pool.UNITS_PER_METRE, Vector2.ZERO, 0.0)


func _settle_pool(pool: Pool) -> void:
	for step in range(1200):
		pool.advance(0.02)
		if not pool.moving and pool.sink_time.count(0.0) == Pool.BALL_COUNT:
			break
