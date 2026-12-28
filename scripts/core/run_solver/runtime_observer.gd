extends RefCounted

const Public := preload("res://scripts/core/run_solver/public_observation.gd")
const Context := preload("res://scripts/core/run_solver/decision_context.gd")
const Recruitment := preload("res://scripts/core/crew/crew_recruitment_model.gd")
const PokerRecovery := preload("res://scripts/core/run_solver/gold_video_poker_recovery.gd")
const DuelPolicy := preload("res://scripts/core/run_solver/duel_policy.gd")
const SealedCargo := preload("res://scripts/core/collection/sealed_container_carry.gd")
const VendorTerms := preload("res://scripts/core/scratch_vendor_terms.gd")
const ScratchEdition := preload("res://scripts/core/tickets/scratch_print_edition.gd")
const GameFields := [
	"game_id", "display_name", "family", "phase", "message", "selected_stake", "stake_min", "stake_max",
	"active_hand_index", "has_recent_outcome", "outcome_message", "round_complete", "can_deal", "can_hit", "can_stand", "can_double", "can_split", "can_surrender",
	"counting_enabled", "settle_available", "peek_available", "peek_window_open", "dealer_hole_visible", "dealer_up_card",
	"dealer_cards", "player_hands", "blackjack_total", "blackjack_soft", "boss_duel_active",
	"boss_player_stack", "boss_rourke_stack", "boss_hand_number", "boss_hand_limit", "boss_callout_used",
	"table_rules_text", "wager_currency", "main_wager_cost", "total_wager_cost",
]
const EFFECT_FAMILIES := ["blackjack", "slots", "wheel", "dice", "video_poker", "pull_tabs", "scratch_tickets"]


static func build(host: Variant, cache: Dictionary = {}, advisory: bool = false) -> Dictionary:
	if host == null or host.run_state == null:
		return Public.sanitize({})
	var overlay: Dictionary = host.current_overlay_state_snapshot(not advisory)
	var screen_id := str(overlay.get("screen", ""))
	var map_visible := bool(overlay.get("world_map_visible", false))
	var navigation: Dictionary = {}
	if map_visible:
		navigation = _advice_navigation(host) if advisory else _canvas(host.world_map_nodes_layer)
	var run: RunState = host.run_state
	var map: Dictionary = {}
	var map_revision: Array = []
	if advisory:
		if map_visible:
			var topology: Dictionary = host.world_map_snapshot_cache
			if topology.is_empty():
				var revision := [run.get_instance_id(), run.world_map.get("revision", 0), run.current_world_node_id()]
				topology = _cached_piece(cache, "topology", revision, WorldMap.runtime_travel_snapshot.bind(run.world_map))
			map = {"current_node_id": run.current_world_node_id(),
				"selected_node_id": host.selected_world_map_node_id, "nodes": topology.get("nodes", [])}
	else:
		map_revision = _map_revision(host, run)
		map = _cached_piece(cache, "map", map_revision, _map.bind(host, cache, map_revision[1]))
	var visible_map := _visible_map(host, map, navigation, advisory) if map_visible else {}
	var screen := {
		"screen": screen_id, "has_run": true, "has_game": host.current_game != null,
		"travel_transition_active": bool(overlay.get("travel_transition_active", false)),
		"overlay_state": overlay, "world_map_overlay_visible": map_visible,
		"run_report_visible": screen_id in ["VICTORY", "FAILURE"],
		"world_map_detail_popup_visible": map_visible and host.world_map_detail_popup != null and host.world_map_detail_popup.visible,
		"world_map_confirm_enabled": map_visible and host.world_map_confirm_button != null and not host.world_map_confirm_button.disabled,
		"world_map": visible_map,
	}
	var room_canvas: Variant = host.environment_canvas
	var room: Dictionary = room_canvas.current_solver_snapshot() if not map_visible and room_canvas != null and room_canvas.visible else {}
	var game_canvas: Variant = host.game_surface_canvas
	var surface: Dictionary = game_canvas.current_solver_snapshot() \
		if screen_id == "GAME" and game_canvas != null and game_canvas.visible else {}
	var popup: Dictionary = host.current_event_choice_popup_snapshot() if bool(overlay.get("event_choice_popup_visible", false)) else {}
	popup["render_valid"] = _popup_ready(host, popup)
	var talk: Dictionary = host.talk_dock.current_snapshot() \
		if host.talk_dock != null and (not advisory or host.talk_dock.visible) else {}
	talk["render_valid"] = _talk_ready(host.talk_dock, talk)
	talk["body_complete"] = bool(talk["render_valid"]) and not bool(talk.get("typewriter_active", false)) \
		and int(talk.get("visible_characters", -1)) == -1
	var show_game := not surface.is_empty() and not map_visible and not bool(popup.get("visible", false)) \
		and not bool(talk.get("visible", false)) and not bool(overlay.get("settings_visible", false)) \
		and not bool(overlay.get("run_inventory_visible", false)) and not bool(overlay.get("run_menu_visible", false)) \
		and not bool(overlay.get("run_journal_visible", false))
	var game: Dictionary = {}
	if show_game:
		# Advice uses the installed rendering model, including its realtime patches.
		game = game_canvas.realtime_surface_state() if advisory else host._game_view_snapshot(true)
	var hud: Dictionary = _advisory_hud(host, run) if advisory else host.current_run_status_hud_snapshot()
	if not advisory:
		hud["bankroll_rendered"] = hud.has("bankroll")
		hud["chips_rendered"] = bool(hud.get("chips_visible", hud.get("show_chips", false)))
		hud["heat_rendered"] = hud.has("heat_level")
	hud["debt_indicator"] = _debt_indicator(host.structured_hud, hud)
	var inventory: Dictionary = host.current_run_inventory_snapshot() if bool(overlay.get("run_inventory_visible", false)) else {}
	var inventory_revision := [run.get_instance_id(), run.inventory_presentation_revision()]
	inventory["carried"] = _cached_piece(cache, "carried", inventory_revision, _items.bind(host))
	var objective: Dictionary = hud.get("demo_objective", {})
	var raw := {
		"screen": screen,
		"environment": run.current_environment,
		"spatial": host.current_solver_selection() if advisory else host.current_spatial_interaction_snapshot(),
		"game": game,
		"event_popup": popup,
		"talk": talk,
		"status_hud": hud,
		"inventory": inventory,
		"run": _run(host, objective),
	}
	if advisory:
		var public_hud: Dictionary = {
			"bankroll": hud["bankroll"], "bankroll_rendered": true,
			"heat_level": hud["heat_level"], "heat_rendered": true,
			"chips_rendered": hud["chips_rendered"], "debt_indicator": hud["debt_indicator"],
		}
		if hud["chips_rendered"]:
			public_hud["chips"] = host._presented_chips()
		raw["status_hud"] = public_hud
		raw["card_progress"] = objective
	else:
		raw["equipment"] = _cached_piece(cache, "equipment", inventory_revision, _equipment.bind(run))
		raw["game_canvas"] = surface
		raw["room_canvas"] = room
		raw["feedback"] = host.current_environment_result_feedback_snapshot()
	var view := Public.sanitize_advice(raw) if advisory else Public.sanitize(raw)
	if advisory:
		var flags := run.narrative_flags
		if view["run"].get("crew_heist_status") in ["setup", "play"]:
			view["crew_prompt"] = run.crew_heist_prompt()
		if bool(objective.get("players_card_ready_to_claim", false)):
			view["cage_claim_choice"] = _cage_claim_choice(host.talk_dock, talk)
		view["checklist_run"] = view["run"].merged({
			"flags": {
				"tutorial_lessons_completed": view["run"]["flags"]["tutorial_lessons_completed"],
				"grand_casino_invite": bool(flags.get("grand_casino_invite", false)),
				"grand_casino_entry_environment_id": str(flags.get("grand_casino_entry_environment_id", "")),
				"grand_casino_showdown_success": bool(flags.get("grand_casino_showdown_success", false)),
			},
			"closing_time_active": run.closing_time_active(),
			"objective_complete": bool(objective.get("complete", false)),
			"showdown_ready": bool(objective.get("showdown_ready", false)) \
				or bool(objective.get("showdown_pending", false)) or bool(objective.get("showdown_active", false)),
		}, true)
	if not advisory and not map.is_empty():
		view["travel"] = _cached_piece(cache, "public_map", map_revision, Public._world_map.bind(map))
	elif advisory and not run.is_tutorial_run() and _might_exceed_cash(host.travel_choice_cache, run.bankroll):
		view["travel"] = advice_piece(host, cache, "travel")
	var actions := _surface_actions(host.game_surface_canvas, surface, game) if show_game else []
	var options := _talk_choices(host.talk_dock, talk)
	view["game"] = _game(view["game"], actions, host.game_surface_canvas) if show_game else {}
	var room_objects: Array = []
	if not room.is_empty():
		var geometry_key: Array = room_canvas.solver_geometry_key() if advisory else []
		if advisory:
			room_objects = room_canvas.current_solver_objects() if geometry_key.is_empty() \
				else _cached_piece(cache, "room_objects", geometry_key, room_canvas.current_solver_objects)
		else:
			room_objects = _room_objects(view["room_canvas"], room_canvas, host.run_state)
	view["clickable"] = {
		"room_pan": {"value": float(room_canvas.bar_pan)} if not room.is_empty() and room_canvas._panorama_active() \
			and not bool(popup.get("visible", false)) and not bool(talk.get("visible", false)) else {},
		"buttons": _buttons(host, view, room, popup),
		"scroll_surfaces": [],
		"talk_choices": options,
		"canvas_objects": room_objects,
		"room_actions": _room_actions(room),
		"game_surface_actions": actions,
	}
	if view["game"].get("game_id") in ["video_poker", "slot"]:
		PokerRecovery.observe(view, host.game_surface_canvas.realtime_surface_state())
	elif view["game"].get("game_id") == "blackjack" and not bool(view["game"].get("boss_duel_active", false)):
		DuelPolicy.observe_floor_peek(view["game"], host.current_game as BlackjackGame, host.game_surface_canvas)
	var coach: Dictionary = host.coach_overlay.current_solver_snapshot() \
		if advisory and host.coach_overlay != null else host.current_coach_snapshot()
	view["crystal_ball_reveal_open"] = host.crystal_ball_reveal != null and host.crystal_ball_reveal.is_open()
	view["coach"] = Public._scalars(coach, ["visible", "lesson_id", "anchor_id", "dismiss_label", "dismissible"])
	if bool(visible_map.get("destination_menu_visible", false)):
		view["screen"]["world_map"]["destination_menu_visible"] = true
	view["map_navigation"] = {
		"selected_focus_zoom_animating": bool(navigation.get("selected_focus_zoom_animating", false)),
		"navigation": Public._scalars(navigation.get("navigation", {}), ["at_minimum_zoom"]),
	}
	view["crew_day"] = str(hud.get("presentation", {}).get("time_day", "DAY %d" % int(hud.get("clock_day", 1))))
	view["crew_situation"] = str(room.get("scenario_signage", ""))
	return view


static func advice_piece(host: Variant, cache: Dictionary, piece: String) -> Dictionary:
	if piece == "equipment":
		var run: RunState = host.run_state
		var inventory_revision := [run.get_instance_id(), run.inventory_presentation_revision()]
		return _cached_piece(cache, "equipment", inventory_revision, _equipment.bind(run))
	var revision := _map_revision(host, host.run_state)
	return _cached_piece(cache, "advice_stops", revision, _advice_stops.bind(host, revision[1]))


static func observe_path_objective(host: Variant, objective: String, chase: Dictionary = {}) -> Dictionary:
	if objective == "after_the_draw":
		return _after_the_draw(host)
	if objective == "sealed_scratch":
		return _sealed_scratch_market(host)
	if objective == "scratch_chase" and not chase.is_empty():
		var run: RunState = host.run_state
		var market := _sealed_scratch_market(host, true)
		var copies: Array = SealedCargo.Trade.owned(run).values()
		market["owned_target"] = copies.any(func(copy: Dictionary) -> bool:
			return copy.get("type_id") == chase.get("type_id") and SealedCargo.Trade.variant_key(copy) == chase["slot"])
		market["closing"] = run.closing_time_forced_travel_required()
		market["target"] = chase
		return market
	return {}


static func _after_the_draw(host: Variant) -> Dictionary:
	var run: RunState = host.run_state
	var model = run.numbers_state
	if model == null:
		return {}
	var status := run.numbers_status()
	var knowledge: Dictionary = model.knowledge
	var rules: Dictionary = RunState.NumbersModelScript.tuning()
	var terms: Dictionary = rules.get("past_posting", {})
	var post := int(status.get("post_action", 0))
	var now := int(status.get("action_index", 0))
	var posted := bool(status.get("posted", false))
	var here := run.current_world_node_id()
	var silas_here := run.numbers_silas_is_here()
	var silas_node := str(run.traveler_state("silas_snitch").get("node_id", ""))
	var silas_stop := {}
	if not silas_here and not silas_node.is_empty() and status.get("published_number", "") == "":
		silas_stop = _numbers_travel_quote(host, silas_node)
	var books: Array[Dictionary] = []
	var window_open := false
	for venue: Dictionary in status.get("venue_status", []):
		var close := int(venue.get("close_action", 0))
		if close <= post or not bool(venue.get("open", false)):
			continue
		window_open = true
		if not posted:
			continue
		var id := str(venue["id"])
		var choice := {"id": id, "label": str(venue["label"]), "cost": 0, "travel_actions": 0, "current": true} \
			if id == here else _numbers_travel_quote(host, id)
		if not choice.is_empty():
			choice["close_action"] = close
			books.append(choice)
	var day := int(status.get("day", 0))
	var paid := false
	var pending := false
	var tried := false
	for slip: Dictionary in model.slips:
		if not bool(slip.get("past_post", false)):
			continue
		var slip_status := str(slip.get("status", ""))
		paid = paid or (slip_status == "settled" and int(slip.get("payout", 0)) > 0)
		pending = pending or slip_status == "open"
		tried = tried or int(slip.get("day", -1)) == day
	return {
		"action": now, "posted": posted, "number": str(status.get("published_number", "")),
		"rumors": knowledge.get("staggered_close_rumor_ids", []).size() >= int(terms.get("required_distinct_staggered_close_rumors", 2)),
		"tip": bool(knowledge.get("silas_tip", false)), "tip_price": int(terms.get("silas_tip_price", 12)),
		"handle_price": int(terms.get("silas_today_number_price", 24)), "stake": int(rules.get("slips", {}).get("stake_min", 1)),
		"window_open": window_open, "silas_here": silas_here, "silas_stop": silas_stop,
		"handle_available": silas_here and bool(run.numbers_silas_status().get("handle_available", false)),
		"books": books, "paid": paid, "pending": pending, "tried": tried,
	}


static func _numbers_travel_quote(host: Variant, id: String) -> Dictionary:
	var choice: Dictionary = host._travel_choice(id)
	if not bool(choice.get("enabled", false)):
		return {}
	var minutes := int(choice.get("travel_minutes", 0))
	return {"id": id, "label": str(choice.get("label", id.replace("_", " ").capitalize())),
		"cost": int(choice.get("cost", 0)), "travel_actions": maxi(1, ceili(float(minutes) / RunState.ACTION_CLOCK_MINUTES))}


static func _sealed_scratch_market(host: Variant, include_home_loadout := false) -> Dictionary:
	var run: RunState = host.run_state
	var cargo: Dictionary = run.narrative_flags.get(SealedCargo.CARGO, {})
	var held := []
	for id: String in cargo:
		var item: Dictionary = cargo[id]
		if include_home_loadout or not str(item.get("vendor_key", "")).is_empty():
			held.append(_sealed_offer(item, id, 0, SealedCargo.seal_broken(run, item)))
	var desk: Variant = host.ticket_desk
	var at_vince: bool = VendorTerms.at_table(run) and desk != null and desk.displayed_run == run
	var offers := []
	var can_trade := false
	var can_trade_spare_wrapper := false
	var lot_types := {}
	var vince_away := false
	if at_vince:
		vince_away = desk.table_view.away
		var placing: Array = run.narrative_flags.get(SealedCargo.Trade.Layout.KEY, {}).get("placing", [])
		for row: Dictionary in desk.table_items.values():
			var id := str(row.get("id", ""))
			if row.get("side") == "Box" and not placing.has(id):
				offers.append(_sealed_offer(row, id, int(row.get("price", 0)), bool(row.get("seal_broken", false))))
				if row.get("product") in ["bundle", "booster"]:
					lot_types["%s/%s" % [row.get("series"), row.get("product")]] = true
			elif row.get("side") in ["Vince", "Cargo"] and int(row.get("price", 0)) > 0:
				can_trade = true
				can_trade_spare_wrapper = can_trade_spare_wrapper or (row.get("side") == "Cargo" \
					and cargo.get(id, {}).has("vendor_key") and not bool(row.get("seal_broken", false)))
	var cabinet_visible: bool = host.current_screen == host.SCREEN_GAME and host.current_game != null \
		and host.current_game.get_id() == "scratch_tickets" and is_instance_valid(host.game_surface_canvas)
	var cabinet_busy := false
	if cabinet_visible:
		var cabinet: Dictionary = host.game_surface_canvas.realtime_surface_state()
		for row: Dictionary in cabinet.get("scratch_stock", []):
			cabinet_busy = cabinet_busy or bool(row.get("blocked", false))
			if row.has("product") and int(row.get("remaining", 0)) > 0:
				offers.append(_sealed_offer(row, str(row.get("type_id", "")), int(row.get("price", 0))))
	return {"location": run.current_world_node_id(), "minute": run.game_clock_minutes,
		"held": held, "offers": offers, "at_vince": at_vince, "vince_away": vince_away,
		"can_trade": can_trade, "can_trade_spare_wrapper": can_trade_spare_wrapper,
		"vince_lots_full": lot_types.size() == SealedCargo.Paper.Series.SETS.size() * 2,
		"cabinet_visible": cabinet_visible, "cabinet_busy": cabinet_busy}


static func _sealed_offer(item: Dictionary, id: String, price: int, broken: bool = false) -> Dictionary:
	var product := str(item.get("product", ""))
	var series := str(item.get("series", "")).capitalize()
	var format := "box" if product == "booster" else product
	var edition := ScratchEdition.of(item)
	var label_edition := "First Ed." if edition == ScratchEdition.FIRST else edition
	return {"id": id, "product": product, "edition": edition,
		"series": str(item.get("series", "")), "guaranteed_foil": bool(item.get("guaranteed_foil", false)),
		"seal_broken": broken, "price": price, "label": "%s %s %s" % [label_edition, series, format]}


static func _advice_stops(host: Variant, topology_key: String) -> Dictionary:
	var fares := {}
	if str(host.travel_choice_cache_key).begins_with(topology_key + "|"):
		for choice: Dictionary in host.travel_choice_cache:
			if choice.has("cost"):
				fares[str(choice.get("id", ""))] = int(choice["cost"])
	var topology: Dictionary = host.world_map_snapshot_cache
	var use_rendered := not topology.is_empty() and str(host.world_map_snapshot_cache_key).begins_with(topology_key + "|")
	if not use_rendered:
		topology = host.run_state.world_map
	var stops: Array[Dictionary] = []
	for node: Dictionary in topology.get("nodes", []):
		var id := str(node.get("id", ""))
		if id.is_empty() or (not use_rendered and not WorldMap._node_is_visible(node)):
			continue
		stops.append({
			"id": id, "archetype_id": str(node.get("archetype_id", id)), "kind": str(node.get("kind", "")),
			"label": Context.place_name(node) if use_rendered else str(node.get("label", "")),
			"cost": int(fares.get(id, 0)), "locked": bool(node.get("locked", false)) if use_rendered else false,
			"current": bool(node.get("current", false)) if use_rendered else false,
			"delivery_target": bool(node.get("delivery_target", false)) if use_rendered else false,
		})
	return {"nodes": stops}


static func _map_revision(host: Variant, run: RunState) -> Array:
	return [run.get_instance_id(), host._travel_base_cache_key(), host.travel_choice_cache_key, host.selected_world_map_node_id]


static func _might_exceed_cash(choices: Array, cash: int) -> bool:
	for choice: Dictionary in choices:
		if int(choice.get("cost", 0)) > cash:
			return true
	return cash < 0


static func _advisory_hud(host: Variant, run: RunState) -> Dictionary:
	var bar: Variant = host.structured_hud
	return {
		"bankroll": host._presented_bankroll(),
		"heat_level": run.suspicion_level(), "demo_objective": run.demo_objective_status(),
		"chips_rendered": bar != null and bar.chips_chip != null and bar.chips_chip.visible,
		"status_icons": bar._status_details if bar != null else [],
		"presentation": {"time_day": bar.time_day_label.text} if bar != null and bar.time_day_label != null else {},
		"clock_day": run.game_day(),
	}


static func _debt_indicator(bar: Control, hud: Dictionary) -> Dictionary:
	if bar == null or not bar.is_visible_in_tree():
		return {"rendered": false, "present": false}
	for status: Dictionary in hud.get("status_icons", []):
		if status.get("id") == "debt":
			return {"rendered": true, "present": true, "tooltip": str(status.get("tooltip", ""))}
	return {"rendered": true, "present": false}


static func _popup_ready(host: Variant, popup: Dictionary) -> bool:
	if popup.get("choices", []).is_empty():
		return false
	var panel: Control = host.event_choice_popup_panel
	var scroll: ScrollContainer = host.event_choice_popup_scroll
	var choices: Control = host.event_choice_popup_choices_list
	if panel == null or scroll == null or choices == null or not choices.is_visible_in_tree():
		return false
	var viewport: Rect2 = host.get_viewport().get_visible_rect()
	var panel_rect := panel.get_global_rect()
	var scroll_rect := scroll.get_global_rect()
	var choice_rect := choices.get_global_rect()
	var minimum := choices.get_combined_minimum_size()
	return choice_rect.size.x + 0.75 >= minimum.x and choice_rect.size.y + 0.75 >= minimum.y \
		and choice_rect.has_area() and viewport.grow(0.75).encloses(panel_rect) \
		and scroll_rect.grow(0.75).encloses(choice_rect) \
		and _label_ready(host.event_choice_popup_title_label, panel_rect) \
		and _label_ready(host.event_choice_popup_summary_label, panel_rect)


static func _talk_ready(dock: Variant, talk: Dictionary) -> bool:
	if dock == null or not bool(talk.get("visible", false)) or not bool(talk.get("expanded", false)) \
			or talk.get("choice_ids", []).is_empty() or bool(talk.get("body_text_clipped", false)):
		return false
	var panel: Control = dock.panel
	var choices: Control = dock.choice_list
	if panel == null or choices == null or not choices.is_visible_in_tree():
		return false
	var bounds := panel.get_global_rect()
	var choice_rect := choices.get_global_rect()
	var minimum := choices.get_combined_minimum_size()
	return bounds.has_area() and dock.get_viewport_rect().grow(0.75).encloses(bounds) \
		and choice_rect.has_area() and bounds.grow(0.75).encloses(choice_rect) \
		and choice_rect.size.x + 0.75 >= minimum.x and choice_rect.size.y + 0.75 >= minimum.y \
		and _label_ready(dock.body_label, bounds)


static func _label_ready(label: Label, bounds: Rect2) -> bool:
	if label == null or not label.is_visible_in_tree() or not bounds.grow(0.75).encloses(label.get_global_rect()):
		return false
	if label.get_visible_line_count() < label.get_line_count():
		return false
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return true
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	if font == null or font_size <= 0:
		return false
	var measured := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	return measured.x <= label.size.x + 0.75 and measured.y <= label.size.y + 0.75


static func _cached_piece(cache: Dictionary, key: String, revision: Array, build_value: Callable) -> Variant:
	var entry: Dictionary = cache.get(key, {})
	if entry.get("revision") == revision:
		return entry["value"]
	var value: Variant = build_value.call()
	cache[key] = {"revision": revision, "value": value}
	return value


static func _canvas(canvas: Variant) -> Dictionary:
	return canvas.current_view_snapshot() if canvas != null and canvas.visible else {}


static func _map_touch_size(host: Variant) -> Vector2:
	var controller: WorldMapOverlayController = host.world_map_overlay_controller
	return SmallScreenPolicy.map_node_size(controller.small_screen_mode) if controller != null else Vector2(48, 48)


static func _advice_navigation(host: Variant) -> Dictionary:
	var canvas: WorldMapCanvas = host.world_map_nodes_layer
	if canvas == null or not canvas.visible:
		return {}
	var canvas_bounds := canvas.get_global_rect()
	var bounds := canvas_bounds.intersection(host.get_viewport().get_visible_rect()).grow(0.75)
	bounds.position -= canvas_bounds.position
	return canvas.current_solver_navigation(bounds, _map_touch_size(host))


static func _map(host: Variant, cache: Dictionary, topology_key: String) -> Dictionary:
	var run: RunState = host.run_state
	var topology: Dictionary = host.world_map_snapshot_cache
	if topology.is_empty() or not str(host.world_map_snapshot_cache_key).begins_with(topology_key + "|"):
		var revision := [run.get_instance_id(), run.world_map.get("revision", 0), run.current_world_node_id()]
		topology = _cached_piece(cache, "topology", revision, WorldMap.snapshot.bind(run.world_map))
	var choices := {}
	if str(host.travel_choice_cache_key).begins_with(topology_key + "|"):
		for choice: Dictionary in host.travel_choice_cache:
			choices[str(choice.get("id", ""))] = choice
	var nodes: Array = []
	for source: Dictionary in topology.get("nodes", []):
		var node := source.duplicate(false)
		var id := str(node.get("id", ""))
		var choice: Dictionary = choices.get(id, {})
		node.erase("cost")
		if choice.has("cost"):
			node["cost"] = int(choice["cost"])
		node["selected"] = id == host.selected_world_map_node_id
		nodes.append(node)
	return {"current_node_id": topology.get("current_node_id", ""), "selected_node_id": host.selected_world_map_node_id, "nodes": nodes}


static func _visible_map(host: Variant, map: Dictionary, navigation: Dictionary, advisory: bool) -> Dictionary:
	var visible_ids: Dictionary = navigation.get("visible_ids", {})
	if navigation.has("icon_markers"):
		var canvas: Variant = host.world_map_nodes_layer
		var canvas_bounds: Rect2 = canvas.get_global_rect()
		var viewport_bounds: Rect2 = host.get_viewport().get_visible_rect()
		var bounds := canvas_bounds.intersection(viewport_bounds).grow(0.75)
		var target_size := _map_touch_size(host)
		for marker: Dictionary in navigation["icon_markers"]:
			var center: Dictionary = marker.get("screen_center", {})
			var position := canvas_bounds.position + Vector2(float(center.get("x", 0)), float(center.get("y", 0)))
			if bounds.encloses(Rect2(position - target_size * 0.5, target_size)):
				visible_ids[str(marker.get("id", ""))] = true
	var listed := {}
	for button: Button in host.city_map_controls.destinations:
		if button.is_visible_in_tree() and not button.disabled:
			listed[button.get_meta("node_id")] = button.accessibility_name
	var selected := str(map.get("selected_node_id", ""))
	var preview: bool = host.world_map_detail_popup != null and host.world_map_detail_popup.visible
	var nodes := []
	for source: Dictionary in map.get("nodes", []):
		var id := str(source.get("id", ""))
		var detailed := preview and id == selected
		if not visible_ids.has(id) and not listed.has(id) and not detailed:
			continue
		var row := Public._scalars(source, ["id", "archetype_id", "display_name", "label", "kind", "state",
			"current", "selected"])
		if advisory:
			row["selected"] = id == selected
		if bool(source.get("delivery_target", false)) and source.get("delivery_target_status") != "delivered":
			row["delivery_target"] = true
		if listed.has(id):
			row["listed"] = true
			row["listed_label"] = listed[id]
		if detailed:
			row.merge(Public._scalars(source, ["cost", "travel_disabled_reason", "open_status_text"]))
			if advisory:
				row.erase("cost")
				if str(host.travel_choice_cache_key).begins_with(host._travel_base_cache_key() + "|"):
					for choice: Dictionary in host.travel_choice_cache:
						if choice.get("id") == id and choice.has("cost"):
							row["cost"] = int(choice["cost"])
							break
			row["travel_enabled"] = host.world_map_confirm_button != null and not host.world_map_confirm_button.disabled
		nodes.append(row)
	return {"current_node_id": map.get("current_node_id", ""), "selected_node_id": selected,
		"nodes": nodes}


static func _run(host: Variant, objective: Dictionary) -> Dictionary:
	var run: RunState = host.run_state
	var crew_contacts := []
	if not run.crew_recruitment_encounters.get("meetings", {}).is_empty():
		var recruitment := Recruitment.normalize_encounter_state(run.crew_recruitment_encounters)
		var meetings: Dictionary = recruitment.get("meetings", {})
		for member: String in ["bishop", "switch", "mags", "knuckles", "velvet", "lucky"]:
			if meetings.get("crew_" + member, {}).get("outcome") == "accepted":
				crew_contacts.append(member)
	var camera_windows := 0
	var camera_active := false
	for job: Dictionary in run.crew_jobs.values():
		if job.get("definition_id") == "bishop_camera_window":
			camera_windows += int(job.get("outcome") == "success")
			camera_active = camera_active or job.get("status") == "active"
	var setup: Dictionary = run.crew_heist_state.get("setup", {})
	var flags: Dictionary = run.narrative_flags
	return {
		"tutorial": run.is_tutorial_run(),
		"terminal": run.is_terminal(),
		"tutorial_invited": bool(flags.get("grand_casino_invite", false)),
		"cash": run.bankroll, "grand_casino_chips": run.grand_casino_chips,
		"heat": run.suspicion_level(), "drunk": run.drunk_level,
		"cheats_disabled": run.challenge_cheat_actions_disabled(),
		"cheat_recorded": bool(flags.get("grand_casino_players_card_ineligible", false)) \
			or bool(flags.get("grand_casino_cheat_evidence", false)) or bool(flags.get("grand_casino_watched_cheat_evidence", false)),
		"crew_contacts": crew_contacts,
		"crew_recruits": crew_contacts.size(),
		"bishop_met": "bishop" in crew_contacts,
		"crew_camera_windows": camera_windows,
		"crew_camera_active": camera_active,
		"crew_schedule_complete": bool(setup.get("schedule", false)),
		"crew_cart_complete": bool(setup.get("swap_cart", false)),
		"audit_read": bool(run.story_flags.get("crew_heist_count_audit_roster_read", false)),
		"showdown_pending": bool(objective.get("showdown_pending", false)),
		"showdown_active": bool(objective.get("showdown_active", false)),
		"showdown_step": str(flags.get("grand_casino_showdown_step", "")),
		"players_card_tier": str(objective.get("players_card_tier", "none")),
		"players_card_ready_to_claim": bool(objective.get("players_card_ready_to_claim", false)),
		"crew_reputation": run.crew_reputation(),
		"crew_heist_status": str(run.crew_heist_state.get("status", "")),
		"has_instant_coffee": _has_item(run.inventory, "instant_coffee"),
		"has_ledger_pencil": _has_item(run.inventory, "ledger_pencil"),
		"flags": {"tutorial_lessons_completed": flags.get("tutorial_lessons_completed", {})},
	}


static func _has_item(inventory: Array, wanted: String) -> bool:
	for entry: Variant in inventory:
		if _item_id(entry) == wanted:
			return true
	return false


static func _item_id(entry: Variant) -> String:
	return str(entry.get("item_id", entry.get("id", ""))) if entry is Dictionary else str(entry)


static func _items(host: Variant) -> Array:
	var rows := []
	for entry: Variant in host.run_state.inventory:
		var id := _item_id(entry)
		var definition: Dictionary = host.library.item(id)
		if definition.is_empty():
			continue
		var flags: Array = definition.get("risk_flags", [])
		var effect: Dictionary = definition.get("effect", {})
		var cheat_tool := _has_cheat_effect(effect)
		var families: Dictionary = effect.get("families", {})
		var game_effects := {}
		for family: String in EFFECT_FAMILIES if not effect.is_empty() else []:
			var scoped: Dictionary = families.get(family, {})
			cheat_tool = cheat_tool or _has_cheat_effect(scoped)
			var win := int(effect.get("win_chance", 0)) + int(scoped.get("win_chance", 0))
			var legal := int(effect.get("legal_win_chance", 0))
			var heat := int(effect.get("cheat_suspicion_delta", 0))
			if win != 0 or legal != 0 or heat != 0:
				game_effects[family] = {"win_chance": win, "legal_win_chance": legal, "cheat_heat_delta": heat}
		rows.append({
			"id": id, "display_name": str(definition.get("display_name", id)),
			"sale_price": int(definition.get("sale_price", 0)) if bool(definition.get("sellable", false)) else 0,
			"contraband": str(definition.get("class", "")) == "contraband" or "contraband" in flags,
			"sweep_sensitive": "sweep_sensitive" in flags,
			"cheat_tool": cheat_tool,
			"game_effects": game_effects,
		})
	return rows


static func _equipment(run: Variant) -> Dictionary:
	var result := {}
	if run.inventory.is_empty():
		return result
	for family: String in EFFECT_FAMILIES:
		result[family] = {
			"legal_win_chance": run.item_effect_total("win_chance", family, "legal"),
			"cheat_win_chance": run.item_effect_total("win_chance", family, "cheat"),
			"cheat_heat_delta": run.item_effect_total("suspicion_delta", family, "cheat"),
		}
	return result


static func _has_cheat_effect(effect: Dictionary) -> bool:
	for key: String in effect:
		var parts := key.split("_", false)
		if "peek" in parts or "count" in parts or "counting" in parts or "swap" in parts:
			return true
	return false


static func _cage_claim_choice(dock: Variant, talk: Dictionary) -> Dictionary:
	# These menu actions are public as soon as Linda opens their dialogue node.
	# The rendered-button check used by runners can still be waiting on layout.
	if dock == null or not bool(talk.get("visible", false)) or talk.get("event_id") not in [
		"dialogue:linda_cage_services", "dialogue:linda_gold_review",
	]:
		return {}
	for choice: Dictionary in dock._choices():
		var id := str(choice.get("id", ""))
		if id in ["open_card", "cage_claim_card", "accept_gold_card"] and bool(choice.get("enabled", true)):
			return {"id": id, "label": str(dock._choice_display_label(choice))}
	return {}


static func _talk_choices(dock: Variant, talk: Dictionary) -> Array:
	if dock == null or not bool(talk.get("visible", false)) or not bool(talk.get("render_valid", false)):
		return []
	var rows := []
	for source: Dictionary in dock._choices():
		var label: String = dock._choice_display_label(source)
		var enabled := bool(source.get("enabled", true))
		if not enabled and not str(source.get("disabled_reason", "")).is_empty():
			label += "\n" + str(source["disabled_reason"])
		if dock.armed_choice_id == source.get("id") and dock._choice_requires_confirm(source):
			label = "Confirm: " + label
		rows.append({"id": str(source.get("id", "")), "label": label, "enabled": enabled})
	return rows


static func _room_objects(room: Dictionary, canvas: Variant, run: RunState = null) -> Array:
	var result := []
	if canvas == null or not canvas.is_visible_in_tree():
		return result
	var room_rect: Rect2 = canvas.get_global_rect()
	var viewport_rect: Rect2 = canvas.get_viewport_rect()
	if not room_rect.has_area() or not viewport_rect.grow(0.75).encloses(room_rect):
		return result
	for row: Dictionary in room.get("objects", []):
		if not bool(row.get("visible", true)):
			continue
		var id := str(row.get("id", row.get("object_id", ""))).strip_edges()
		if id.is_empty():
			continue
		if run != null and id.begins_with("item:") and not RunState.ItemGrants.CarryRules.can_take(run, id.trim_prefix("item:"), "pickup").ok:
			continue
		var object_rect: Rect2 = canvas.global_rect_for_object(id)
		var clipped := object_rect.intersection(room_rect)
		if not (clipped.has_area() and clipped.grow(0.75).encloses(object_rect)):
			var caption: Rect2 = canvas.global_rect_for_object_caption(id)
			if not caption.intersection(room_rect).has_area():
				continue
		result.append({
			"semantic_id": id,
			"label": str(row.get("label", "")),
			"object_type": str(row.get("object_type", row.get("type", ""))),
			"enabled": bool(row.get("enabled", true)) and not bool(row.get("disabled", false)) and bool(row.get("interactive", true)),
			"rendered": true,
		})
	return result


static func _room_actions(room: Dictionary) -> Array:
	var selected: Dictionary = room.get("selected_info", {})
	if not bool(selected.get("visible", false)):
		return []
	var rows: Array = selected.get("actions", [])
	var result := []
	for index in rows.size():
		var row := Public._scalars(rows[index], ["id", "action", "action_id", "emit_object_id", "label", "enabled"])
		row["index"] = index
		row["selected_object_id"] = str(selected.get("object_id", ""))
		row["rendered"] = true
		result.append(row)
	return result


static func _surface_actions(canvas: Variant, surface: Dictionary, game: Dictionary) -> Array:
	var result := []
	var current := bool(surface.get("surface_hit_regions_current", false))
	var stable_actions := Public.stable_cabinet_actions(surface.merged({"state": canvas.realtime_surface_state()})) \
		if not current else []
	if not current and stable_actions.is_empty():
		return result
	for row: Dictionary in surface.get("surface_hit_actions", []):
		var id := str(row.get("action", ""))
		if not current and id not in stable_actions:
			continue
		if id == "blackjack_deal" and (not bool(game.get("can_deal", false)) or bool(row.get("invisible", false))):
			continue
		result.append({
			"action": id, "index": int(row.get("index", 0)), "label": str(row.get("label", "")),
			"enabled": not bool(canvas.surface_action_is_blocked(id)),
		})
	return result


static func _game(game: Dictionary, actions: Array, canvas: Variant) -> Dictionary:
	var result := {}
	for key: String in GameFields:
		if game.has(key):
			result[key] = game[key]
	var hand_visible := actions.any(func(action: Dictionary) -> bool:
		return bool(action.get("enabled", false)) and action.get("action") in [
			"blackjack_hit", "blackjack_stand", "blackjack_settle", "blackjack_boss_callout"])
	if not hand_visible:
		for key in ["dealer_up_card", "dealer_cards", "player_hands", "blackjack_total", "blackjack_soft"]:
			result.erase(key)
	var surface: Dictionary = canvas.realtime_surface_state()
	if result.get("game_id") == "blackjack":
		result["settlement_frame"] = Engine.get_process_frames()
	if bool(result.get("boss_duel_active", false)):
		DuelPolicy.observe_duel_ante(result, surface)
		result["boss_tell"] = str(game.get("boss_tell", "")).left(42)
		var callouts: Array = game.get("boss_callouts", [])
		var visible_callouts := []
		for action: Dictionary in actions:
			var index := int(action.get("index", -1))
			if action.get("action") == "blackjack_boss_callout" and index >= 0 and index < callouts.size():
				var callout: Dictionary = callouts[index].duplicate()
				callout["index"] = index
				callout["label"] = str(callout.get("label", "CALL")).to_upper().left(16)
				visible_callouts.append(callout)
		result["boss_callouts"] = visible_callouts
	else:
		var projection: Dictionary = surface.get("ritual_projection", {})
		if projection.has("phase_id"):
			result["blackjack_presentation"] = str(projection["phase_id"])
		var rail: Array = surface.get("chip_denominations", [])
		if not rail.is_empty():
			var visible_rail := []
			visible_rail.resize(rail.size())
			visible_rail.fill(0)
			for action: Dictionary in actions:
				var index := int(action.get("index", -1))
				if action.get("action") == "blackjack_wager_place_gesture" and bool(action.get("enabled", false)) and index >= 0 and index < rail.size():
					visible_rail[index] = int(rail[index])
			result["chip_denominations"] = visible_rail
		if result.get("game_id") == "pull_tabs":
			var tab_items: Dictionary = surface.get("pull_tab_item_state", {})
			result["pull_tab_scan_label"] = "SCAN" if bool(tab_items.get("tab_detector_available", false)) else \
				("PEEK" if tab_items.get("penlight", {}).is_empty() else "CONFIRM")
	return result


static func _buttons(host: Variant, view: Dictionary, room: Dictionary, popup: Dictionary) -> Array:
	var rows := []
	var screen: Dictionary = view["screen"]
	if not room.is_empty() and host.environment_canvas.interior != null and host.environment_canvas.interior.tabs.has("Bedroom"):
		var bedroom: Button = host.environment_canvas.interior.tabs["Bedroom"]
		if bedroom.is_visible_in_tree():
			rows.append(_button(str(bedroom.get_path()), bedroom.accessibility_name))
	var inventory: Variant = host.top_inventory_button
	if inventory != null and inventory.is_visible_in_tree() and not inventory.disabled:
		rows.append(_button(str(inventory.get_path()), str(inventory.text)))
	var hud: Variant = host.structured_hud
	if hud != null and hud.crystal_ball_chip != null and hud.crystal_ball_chip.is_visible_in_tree():
		rows.append(_button(str(hud.crystal_ball_chip.get_path()), "Crystal Ball"))
	if host.crystal_ball_reveal != null and host.crystal_ball_reveal.visible:
		var close: Variant = host.crystal_ball_reveal.get("_close_button")
		if close != null and close.is_visible_in_tree() and not close.disabled:
			rows.append(_button(str(close.get_path()), str(close.text)))
	if bool(screen.get("world_map_overlay_visible", false)):
		for button in [host.world_map_confirm_button, host.city_map_controls.routes, host.city_map_controls.full, host.world_map_close_button]:
			if button != null and button.is_visible_in_tree() and not button.disabled:
				rows.append(_button(str(button.get_path()), str(button.text)))
		for button: Button in host.city_map_controls.destinations:
			if button.is_visible_in_tree():
				rows.append(_button(str(button.get_path()), button.accessibility_name))
	var choices: Array = view.get("event_popup", {}).get("choices", [])
	if screen.get("screen") == "EVENT" and popup.get("event_id") == "crew_planning_table":
		# This planning prompt can show a usable response while other cards scroll.
		choices = popup.get("choices", []).filter(func(choice: Dictionary) -> bool:
			return Context.CREW_PLANNING_LABELS.has(choice.get("id")))
	for choice: Dictionary in choices:
		if bool(choice.get("enabled", true)):
			rows.append(_button(str(choice.get("id", "")), str(choice.get("label", ""))))
	for object: Dictionary in room.get("objects", []):
		var label := str(object.get("label", ""))
		for action: Dictionary in object.get("actions", []):
			if bool(action.get("enabled", false)):
				var action_label := str(action.get("label", ""))
				rows.append(_button(str(action.get("id", "")), "%s: %s" % [label, action_label]))
	return rows


static func _button(id: String, label: String) -> Dictionary:
	return {"id": id, "text": label, "enabled": true, "fully_visible": true}
