extends RefCounted

var app: FoundationMain
var character_offer_ride_preview_cache_key: String = ""
var character_offer_ride_preview_cache: Dictionary = {}


func _init(scene: FoundationMain) -> void:
	app = scene


func character_offer_home_matches(state: RunState, home_node_id: String) -> bool:
	if state == null or home_node_id.is_empty() or not state.home_is_active() or not state.has_world_map():
		return false
	if str(state.home_state.get("home_node_id", "")).strip_edges() != home_node_id:
		return false
	var home_node := FoundationMain.WorldMapScript.node_metadata_by_id(state.world_map, home_node_id)
	return not home_node.is_empty() and not bool(home_node.get("home_lost", false))


func _character_offer_comped_route(route: Dictionary) -> Dictionary:
	var result := route.duplicate(true)
	result["cost"] = 0
	result["base_cost"] = 0
	return result


func _character_offer_is_ride(offer: Dictionary) -> bool:
	return bool(offer.get("free_home_ride", false)) or not str(offer.get("ride_target_node_id", "")).strip_edges().is_empty()


func character_offer_destination_route_status(state: RunState, route: Dictionary, target_id: String, fare: int) -> Dictionary:
	if state == null or route.is_empty():
		return {"available": false}
	var status := state.travel_route_status(_character_offer_comped_route(route))
	status["cost"] = maxi(0, fare)
	if state.is_terminal() or not state.has_world_map() or target_id == state.current_world_node_id() \
			or not FoundationMain.WorldMapScript.is_node_visible(state.world_map, target_id) \
			or str(route.get("target_node_id", route.get("destination_archetype", ""))) != target_id \
			or bool(status.get("hidden", false)) or bool(status.get("locked", false)) or state.bankroll < fare:
		status["available"] = false
	return status


func _character_offer_destination_preview(offer: Dictionary) -> Dictionary:
	if app.run_state == null or app.generator == null or app.library == null or app.run_state.is_terminal():
		return {}
	var target_id := str(offer.get("ride_target_node_id", "")).strip_edges()
	var fare := maxi(0, int(offer.get("cash_cost", 0)))
	var target_node := FoundationMain.WorldMapScript.node_metadata_by_id(app.run_state.world_map, target_id)
	var target_archetype := app._environment_archetype(str(target_node.get("archetype_id", target_id)))
	if target_id.is_empty() or target_node.is_empty() or target_archetype.is_empty():
		return {}
	var cache_key := "%s|offered_ride:%s|target:%s|node:%d|fare:%d|clock:%d|flags:%d|delivery:%d|rng:%d|cash:%d" % [
		app._travel_base_cache_key(), str(offer.get("id", "")), target_id, hash(target_node), fare, app.run_state.game_clock_minutes,
		hash(app.run_state.narrative_flags), hash(app.run_state.active_delivery_run), app.run_state.rng_state, app.run_state.bankroll,
	]
	if character_offer_ride_preview_cache_key == cache_key:
		return character_offer_ride_preview_cache.duplicate(true)
	character_offer_ride_preview_cache_key = cache_key
	character_offer_ride_preview_cache = {}
	var route := app._world_route_for_target(target_id)
	var departure_status := character_offer_destination_route_status(app.run_state, route, target_id, fare)
	if not bool(departure_status.get("available", false)):
		return {}
	route["cost"] = fare
	route["base_cost"] = fare
	var travel_minutes := app._travel_clock_minutes_for_route(route)
	var candidate := app.run_state.detached_world_travel_candidate()
	var clock_result := candidate.advance_game_clock_minutes(travel_minutes)
	var arrival_status := character_offer_destination_route_status(candidate, route, target_id, fare)
	if not bool(clock_result.get("ok", false)) or not bool(arrival_status.get("available", false)) \
			or not FoundationMain.TutorialFlowScript.environment_open_at(candidate, target_archetype, candidate.game_minute_of_day()):
		return {}
	var target_name := str(target_node.get("label", "")).strip_edges()
	if target_name.is_empty():
		target_name = app._travel_label_from_archetype(target_archetype, target_id)
	var travel_details := departure_status.duplicate(true)
	travel_details["risk_event"] = app.run_state.travel_route_risk_preview(route)
	travel_details["risk_text"] = str(route.get("risk_text", ""))
	var route_consequences := app._travel_risk_summary(travel_details)
	var summary := "Destination: %s. Total fare: $%d.\nDepart: %s. Travel: %d min.\nArrive: %s.\n%s" % [
		target_name, fare, FoundationMain.PlayerTextScript.format_game_clock(app.run_state.game_clock_minutes, true), travel_minutes,
		FoundationMain.PlayerTextScript.format_game_clock(candidate.game_clock_minutes, true),
		"Travel: %s." % route_consequences if not route_consequences.is_empty() else "Normal travel consequences apply.",
	]
	character_offer_ride_preview_cache = {
		"target_node_id": target_id, "target_name": target_name, "fare": fare, "route": route,
		"wait_minutes": 0, "departure_game_clock_minutes": app.run_state.game_clock_minutes,
		"travel_minutes": travel_minutes, "arrival_game_clock_minutes": candidate.game_clock_minutes,
		"summary": summary,
	}
	return character_offer_ride_preview_cache.duplicate(true)


func character_offer_route_preview(offer: Dictionary) -> Dictionary:
	if not str(offer.get("ride_target_node_id", "")).strip_edges().is_empty():
		return _character_offer_destination_preview(offer)
	if app.run_state == null or app.generator == null or app.library == null or not bool(offer.get("free_home_ride", false)):
		return {}
	var home_node_id := str(app.run_state.home_state.get("home_node_id", "")).strip_edges()
	if not character_offer_home_matches(app.run_state, home_node_id) or app.run_state.is_terminal():
		return {}
	var cache_key := "%s|offer:%s|shift:%d|home:%d|delivery:%d|flags:%d|rng:%d|clock:%d|cash:%d" % [
		app._travel_base_cache_key(), str(offer.get("id", "")), int(offer.get("shift_end_minute", 300)), hash(app.run_state.home_state),
		hash(app.run_state.active_delivery_run), hash(app.run_state.narrative_flags), app.run_state.rng_state, app.run_state.game_clock_minutes, app.run_state.bankroll,
	]
	if character_offer_ride_preview_cache_key == cache_key:
		return character_offer_ride_preview_cache.duplicate(true)
	character_offer_ride_preview_cache_key = cache_key
	character_offer_ride_preview_cache = {}
	var shift_end := clampi(int(offer.get("shift_end_minute", 300)), 0, EnvironmentHours.MINUTES_PER_DAY - 1)
	var wait_minutes := posmod(shift_end - app.run_state.game_minute_of_day(), EnvironmentHours.MINUTES_PER_DAY)
	if wait_minutes <= 0:
		return {}
	var home_archetype_id := str(app.run_state.home_state.get("home_archetype_id", "")).strip_edges()
	var home_archetype := app._environment_archetype(home_archetype_id)
	if home_archetype.is_empty() or str(home_archetype.get("kind", "")) != "home":
		return {}
	var route := app._world_route_for_target(home_node_id)
	if route.is_empty():
		return {}
	route = _character_offer_comped_route(route)
	var route_status := app.run_state.travel_route_status(route)
	if not bool(route_status.get("available", false)) or bool(route_status.get("hidden", false)):
		return {}
	var candidate := app.run_state.detached_world_travel_candidate()
	var wait_result := candidate.advance_game_clock_minutes(wait_minutes)
	if not bool(wait_result.get("ok", false)) or candidate.is_terminal() or not character_offer_home_matches(candidate, home_node_id):
		return {}
	var departure_route := app.generator.world_route_for_target(candidate, home_node_id)
	if departure_route.is_empty():
		return {}
	departure_route = _character_offer_comped_route(departure_route)
	var departure_status := candidate.travel_route_status(departure_route)
	if not bool(departure_status.get("available", false)) or bool(departure_status.get("hidden", false)):
		return {}
	var travel_minutes := app._travel_clock_minutes_for_route(departure_route)
	var departure_minutes := candidate.game_clock_minutes
	var arrival_result := candidate.advance_game_clock_minutes(travel_minutes)
	if not bool(arrival_result.get("ok", false)) or candidate.is_terminal() or not character_offer_home_matches(candidate, home_node_id):
		return {}
	if not FoundationMain.TutorialFlowScript.environment_open_at(candidate, home_archetype, candidate.game_minute_of_day()):
		return {}
	var arrival_status := candidate.travel_route_status(departure_route)
	if not bool(arrival_status.get("available", false)) or bool(arrival_status.get("hidden", false)):
		return {}
	var home_name := str(app.run_state.home_state.get("display_name", "")).strip_edges()
	if home_name.is_empty():
		home_name = app._travel_label_from_archetype(home_archetype, home_node_id)
	var risk_preview := candidate.travel_route_risk_preview(departure_route)
	var travel_details := departure_status.duplicate(true)
	travel_details["risk_event"] = risk_preview
	travel_details["risk_text"] = str(departure_route.get("risk_text", ""))
	var route_consequences := app._travel_risk_summary(travel_details)
	var summary := "Home: %s. Fare: $0.\nWait: %d min. Depart: %s.\nTravel: %d min. Arrive: %s.\n%s" % [
		home_name, wait_minutes, FoundationMain.PlayerTextScript.format_game_clock(departure_minutes, true),
		travel_minutes, FoundationMain.PlayerTextScript.format_game_clock(candidate.game_clock_minutes, true),
		"Travel: %s." % route_consequences if not route_consequences.is_empty() else "Normal travel consequences apply.",
	]
	character_offer_ride_preview_cache = {
		"home_node_id": home_node_id, "home_name": home_name, "route": departure_route,
		"wait_minutes": wait_minutes, "departure_game_clock_minutes": departure_minutes,
		"travel_minutes": travel_minutes, "arrival_game_clock_minutes": candidate.game_clock_minutes,
		"summary": summary,
	}
	return character_offer_ride_preview_cache.duplicate(true)


func review_character_offer(offer_id: String) -> bool:
	if app.run_state == null or app.scene_overlays.guard_player_input_route(false, "character_offer:%s" % offer_id):
		return false
	var offer := FoundationMain.CharacterOfferModelScript.view(app.run_state, app.library, offer_id)
	if offer.is_empty():
		app._show_message("That offer is no longer available.")
		app._refresh()
		return false
	var route_preview := character_offer_route_preview(offer) if _character_offer_is_ride(offer) else {}
	if _character_offer_is_ride(offer) and route_preview.is_empty():
		app._show_message("There is no available route for this ride.")
		app._refresh()
		return false
	var summary := str(route_preview.get("summary", offer.get("summary", "")))
	var dialogue := str(offer.get("dialogue", ""))
	if bool(offer.get("crystal_reading", false)):
		app.inventory_ui.request_crystal_ball_refresh()
		if app.crystal_ball_service != null:
			app.crystal_ball_service.refresh_now()
		var speaker := {"character_id": str(offer.get("character_id", ""))}
		var greeting := str(app._resolve_character_speaker(speaker, offer_id + ":greeting", "greeting").get("voice_line", ""))
		dialogue = str(app._resolve_character_speaker(speaker, offer_id, "offer").get("voice_line", dialogue))
		if not greeting.is_empty():
			dialogue = "%s %s" % [greeting, dialogue]
	var token := FoundationMain.JsonCoerceScript._copy_dict(offer.get("token", {}))
	app.popup_choices.begin(str(offer.get("label", "Offer")), dialogue, {
		"popup_type": "character_offer", "offer_id": offer_id, "token": token,
		"blocking": true, "dismissible": false, "dialogue": dialogue,
		"summary": summary, "route_preview": route_preview,
		"choices": [{"id": "accept", "label": str(offer.get("accept_label", "Accept"))}, {"id": "decline", "label": str(offer.get("decline_label", "No, thanks"))}],
	})
	app.popup_choices.add_card(str(offer.get("accept_label", "Accept")), summary, Callable(app, "_resolve_character_offer_response").bind(offer_id, token, true), true, [], "", "accept", true)
	app.popup_choices.add_card(str(offer.get("decline_label", "No, thanks")), "No cost, time, or penalty.", Callable(app, "_resolve_character_offer_response").bind(offer_id, token, false), false)
	app.popup_choices.present_event_choice_popup()
	app.autosaves.save_run("Offer saved.")
	return true


func character_offer_response_error(message: String) -> Dictionary:
	app.popup_choices.hide_event_choice_popup()
	app._show_message(message)
	app._refresh()
	return {"ok": false, "errors": [message], "messages": [message]}


func resolve_character_offer_response(offer_id: String, token: Dictionary, accept: bool) -> Dictionary:
	if app.run_state == null:
		return character_offer_response_error("There is no active run.")
	if str(app.pending_event_choice_popup_snapshot.get("popup_type", "")) != "character_offer" \
			or str(app.pending_event_choice_popup_snapshot.get("offer_id", "")) != offer_id \
			or FoundationMain.JsonCoerceScript._copy_dict(app.pending_event_choice_popup_snapshot.get("token", {})) != token:
		return character_offer_response_error("Review the current offer before choosing.")
	var offer := FoundationMain.CharacterOfferModelScript.view(app.run_state, app.library, offer_id)
	if offer.is_empty() or FoundationMain.JsonCoerceScript._copy_dict(offer.get("token", {})) != token:
		return character_offer_response_error("That offer has changed. Review the current offer before choosing.")
	if accept and _character_offer_is_ride(offer):
		character_offer_ride_preview_cache_key = ""
		var preview := character_offer_route_preview(offer)
		if preview.is_empty():
			return character_offer_response_error("There is no available route for this ride.")
		if str(app.pending_event_choice_popup_snapshot.get("offer_id", "")) == offer_id:
			var displayed_preview := FoundationMain.JsonCoerceScript._copy_dict(app.pending_event_choice_popup_snapshot.get("route_preview", {}))
			if displayed_preview != preview:
				return character_offer_response_error("The ride details have changed. Review the current offer before choosing.")
		var rollback := app.ui_recovery.capture()
		var claimed := FoundationMain.CharacterOfferModelScript.claim(app.run_state, app.library, offer_id, token)
		if not bool(claimed.get("ok", false)):
			return character_offer_response_error("That offer is no longer available.")
		var waited := app.run_state.advance_game_clock_minutes(int(preview.get("wait_minutes", 0)))
		var home_ride := bool(offer.get("free_home_ride", false))
		var destination_id := str(preview.get("home_node_id", "")) if home_ride else str(preview.get("target_node_id", ""))
		var destination_name := str(preview.get("home_name", "Home")) if home_ride else str(preview.get("target_name", destination_id))
		var fare := 0 if home_ride else maxi(0, int(preview.get("fare", 0)))
		var route := app.generator.world_route_for_target(app.run_state, destination_id) if bool(waited.get("ok", false)) else {}
		if not route.is_empty():
			route = _character_offer_comped_route(route)
			route["cost"] = fare
			route["base_cost"] = fare
		var route_status := app.run_state.travel_route_status(route) if home_ride and not route.is_empty() else character_offer_destination_route_status(app.run_state, route, destination_id, fare)
		if not bool(waited.get("ok", false)) or app.run_state.is_terminal() or route.is_empty() \
				or (home_ride and not character_offer_home_matches(app.run_state, destination_id)) \
				or not bool(route_status.get("available", false)) or bool(route_status.get("hidden", false)) \
				or app._travel_clock_minutes_for_route(route) != int(preview.get("travel_minutes", 0)):
			app.ui_recovery.restore(rollback)
			return character_offer_response_error("The ride could not reach its destination safely. Nothing was spent.")
		var choice := {
			"id": destination_id, "label": destination_name, "route": route,
			"enabled": true, "travel_minutes": int(preview.get("travel_minutes", 0)), "_caller_presents_travel_failure": true,
		}
		if home_ride:
			choice["expected_active_home_node_id"] = destination_id
		else:
			choice["expected_offer_target_node_id"] = destination_id
			choice["offer_route_fare"] = fare
		var travel := app.travel_arrival.travel_to_with_lifecycle_snapshot(destination_id, destination_name, choice, true, rollback, true)
		if not bool(travel.get("ok", false)):
			return character_offer_response_error("The ride could not reach its destination safely. Nothing was spent.")
		return travel
	if bool(offer.get("crystal_reading", false)) and accept:
		app.inventory_ui.request_crystal_ball_refresh()
		if app.crystal_ball_service != null:
			token = token.duplicate()
			token["crystal_reading_text"] = str(app.crystal_ball_service.refresh_now().get("teller", ""))
	var result := FoundationMain.CharacterOfferModelScript.resolve(app.run_state, app.library, offer_id, token, accept)
	app.popup_choices.hide_event_choice_popup()
	var messages := FoundationMain.JsonCoerceScript._copy_array(result.get("messages", []))
	var errors := FoundationMain.JsonCoerceScript._copy_array(result.get("errors", []))
	var response := str(result.get("message", " ".join(messages if not messages.is_empty() else errors)))
	if bool(offer.get("crystal_reading", false)) and bool(result.get("ok", false)):
		if not accept:
			var speaker := {"character_id": str(offer.get("character_id", ""))}
			response = str(app._resolve_character_speaker(speaker, offer_id + ":decline", "decline").get("voice_line", response))
		app._par_reading = {
			"run": app.run_state, "room": app.run_state.current_world_node_id(), "text": response,
			"speaker": app._resolve_character_speaker({
				"character_id": str(offer.get("character_id", "")),
				"name": "Par", "role": "Fortune Teller", "presentation": "animated_character_model",
			}, offer_id),
		}
		response = "Par: %s" % response
	app._show_message(response)
	if bool(result.get("ok", false)):
		app.last_hook_result = result.duplicate(true)
		app.events.apply_closing_time_clock_boundary()
		app.autosaves.save_run("Offer saved.")
	app._refresh()
	return result
