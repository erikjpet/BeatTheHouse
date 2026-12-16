extends "res://tests/ending_solvers/ending_solver/player_run_solver.gd"

const FloorPolicy := preload("res://tests/ending_solvers/rourke_solver/rourke_duel_policy.gd")

const WINNING_REPORTS := ["heist_clean_sweep", "heist_out_hot", "heist_somebody_got_pinched"]
const COOLING_RESPONSES := {
	"eye_in_the_sky": "change_table",
	"blackjack_counter_probe": "play_dumb",
	"floor_staff_heat_warning": "play_cool",
	"pit_boss_heat_warning": "walk_now",
	"rival_counter": "tip_off",
	"whale_sighting": "fade",
	"dave_bus_warning": "acknowledge",
	"heat_at_exit": "slip_out",
	"machine_jam": "wait",
	"the_collector": "promise",
}
const LIVE_CHOICES := ["go_hold", "distraction_sit", "exit_dock", "begin_getaway"]
const LIVE_STAKE := 8
const MAX_AUDIT_DAYS := 7
const CAMERA_WINDOW_REWARD := 30
const CAMERA_WINDOW_STANDING := 6
const CAMERA_HOLD_ATTEMPT_LIMIT := 8
const CAMERA_WINDOWS_FOR_PLANNING := 5
const MAX_CAMERA_WINDOWS := 12
const ASSOCIATE_STANDING := 30
const INNER_CIRCLE_STANDING := 90
const MAX_RECRUITMENT_TALKS := 3
const RECRUITMENT_RESPONSES := {
	"switch": "work_with_switch",
	"mags": "work_with_mags",
	"knuckles": "work_with_knuckles",
	"velvet": "work_with_velvet",
	"lucky": "work_with_lucky",
}
const CAMERA_TRAVEL_RESERVE := 25
const CAMERA_TRAVEL_CUSHION := 10
const CAMERA_DETOUR_REMAINING_CASH := 20
const CAMERA_DETOUR_MAX_VISITS := 2
const CAMERA_MARKER_DRAW := 50
const FIRST_CAMERA_RESERVE := 100
const CAMERA_CAGE_RESERVE := 200
const CAMERA_CAGE_DRAW_LIMIT := 4
const CAMERA_TRANSIT_HUBS := ["kitty_cat_lounge", "delta_queen"]
const FUNDING_STOPS := ["motel", "back_alley", "home", "grand_casino"]
const RECRUITMENT_STOPS := ["back_alley", "bar", "gas_station_casino", "kitty_cat_lounge", "motel", "corner_store", "beach"]

enum Stage { AUDIT, ACCESS, CAMERA_WINDOW, PLAN, SCHEDULE, CART, LIVE, GETAWAY }

var stage := Stage.AUDIT
var last_checked_day := ""
var audit_days: Array[String] = []
var destination_rejections: Dictionary = {}
var pending_map_destination := ""
var map_detour_goal := ""
var map_detour_target := ""
var map_zoom_exhausted := false
var map_routes_exhausted := false
var map_destination_retries := 0
var obscured_delivery_object := ""
var previous_world_node := ""
var route_stop := ""
var bishop_recruited := false
var recruited_members: Array[String] = []
var bishop_room_rechecks := 0
var bishop_refresh_needed := false
var bishop_recruitment_fallback := false
var camera_windows := 0
var camera_window_start_cash := -1
var camera_window_reward_cash := -1
var camera_travel_reserve := CAMERA_TRAVEL_RESERVE
var camera_return_cost := 0
var camera_departure_fare := 0
var reserve_checked_window := -1
var camera_cage_draws := 0
var expected_cash_after_draw := -1
var last_hold_cash := -1
var camera_hold_attempts := 0
var camera_hold_pending := false
var camera_hold_popup_attempted := false
var camera_abandoning := false
var camera_abandon_popup_attempted := false
var failed_camera_windows := 0
var grand_door_signature := ""
var grand_door_attempts := 0
var rejected_recruitment: Dictionary = {}
var recruitment_talks: Dictionary = {}
var camera_target := ""
var camera_target_polls := 0
var live_round := 0
var live_choice_made := false
var live_deal_sent := false
var live_repeat_attempted := false
var reopen_planning_table := false
var awaiting_schedule_presentation := false
var recruiting_for_plan := false
var contacts_at_last_plan := 0
var checked_recruitment_stops: Dictionary = {}
var next_planning_window := CAMERA_WINDOWS_FOR_PLANNING
var planning_fare := 0
var plan_last_draw_at := -1
var reachable_from: Dictionary = {}
var camera_visits: Dictionary = {}


func observe() -> Dictionary:
	var view := super.observe()
	var hud := app.get("structured_hud") as Control
	var day := hud.get("time_day_label") as Label if hud != null else null
	if _label_text_is_fully_rendered(day):
		view["crew_day"] = day.text
	var header := app.get("environment_header") as Control
	var signage := header.get("situation_label") as Label if header != null else null
	if _label_text_is_fully_rendered(signage):
		view["crew_situation"] = signage.text
	return view


func send(command: String) -> Dictionary:
	if command == "zoom_map_out":
		var holder := app.get("world_map_holder") as Control
		if holder == null or not holder.is_visible_in_tree():
			return {"ok": false, "reason": "world map is closed"}
		var bounds := _clipped_control_rect(holder)
		if not bounds.has_area():
			return {"ok": false, "reason": "world map has no visible hit area"}
		var before := float(_map_view().get("target_map_bounds", {}).get("width", 0.0))
		var position := bounds.position + bounds.size * Vector2(0.25, 0.75)
		await _push_mouse_wheel(position, MOUSE_BUTTON_WHEEL_DOWN)
		var after := float(_map_view().get("target_map_bounds", {}).get("width", 0.0))
		map_zoom_exhausted = after <= before
		return {"ok": not map_zoom_exhausted, "reason": "world map did not zoom out" if map_zoom_exhausted else ""}
	var input := await super.send(command)
	if (command.begins_with("click_object delivery:") and not bool(input.get("ok", false))
			and str(input.get("reason", "")).contains("not hittable")):
		obscured_delivery_object = command.trim_prefix("click_object ").trim_suffix(" double")
	if command.begins_with("click_object event:recruitment_") and not bool(input.get("ok", false)) \
			and str(input.get("reason", "")).contains("not hittable"):
		var contact := command.trim_prefix("click_object ").trim_suffix(" double")
		rejected_recruitment[contact] = 0
	if command.begins_with("choose_destination ") and not bool(input.get("ok", false)):
		destination_rejections[command.trim_prefix("choose_destination ")] = input.get("reason", "")
	return input


func _visible_map(screen: Dictionary, buttons: Array) -> void:
	var targets := {}
	for node: Dictionary in screen.get("world_map", {}).get("nodes", []):
		if bool(node.get("delivery_target", false)) and node.get("delivery_target_status") != "delivered":
			targets[node.get("id")] = true
	super._visible_map(screen, buttons)
	for node: Dictionary in screen.get("world_map", {}).get("nodes", []):
		if targets.has(node.get("id")):
			node["delivery_target"] = true


func _ending_command(view: Dictionary) -> String:
	var command := _choose_heist_command(view)
	if command.is_empty() or command != OpeningPolicy.button(view, ["Travel"]):
		return command
	var hud: Dictionary = view.get("status_hud", {})
	if not bool(hud.get("bankroll_rendered", false)):
		return command
	var map: Dictionary = view.get("screen", {}).get("world_map", {})
	var selected := str(map.get("selected_node_id", ""))
	for marker: Dictionary in map.get("nodes", []):
		var fare := int(marker.get("cost", 0))
		if marker.get("id") != selected or fare <= 0:
			continue
		var reserve := 1
		if stage == Stage.CAMERA_WINDOW:
			var marked := bool(marker.get("delivery_target", false))
			var funded_return := maxi(1, camera_return_cost - CAMERA_WINDOW_REWARD + CAMERA_TRAVEL_CUSHION)
			reserve = funded_return if marked else maxi(funded_return, CAMERA_DETOUR_REMAINING_CASH)
			if not marked and selected in FUNDING_STOPS:
				reserve = CAMERA_DETOUR_REMAINING_CASH
			elif not marked and fare > CAMERA_WINDOW_REWARD and not reachable_from.get(selected, {}).has(camera_target):
				var first_connection := (camera_visits.size() == 1
					and previous_world_node == "grand_casino" and selected in CAMERA_TRANSIT_HUBS)
				if not first_connection:
					destination_rejections[selected] = "No onward job route was observed for this expensive detour."
					return OpeningPolicy.map_close(view)
				reserve = maxi(reserve, fare - CAMERA_WINDOW_REWARD + CAMERA_TRAVEL_CUSHION)
		if int(hud.get("bankroll", 0)) - fare < reserve:
			destination_rejections[selected] = "The fare would leave too little cash to continue."
			opening.map_rejections[selected] = true
			print("BTH_CREW_FARE_REJECTED ", JSON.stringify({"destination": selected, "fare": fare, "reserve": reserve}))
			return "wait 8"
	return command


func _choose_heist_command(view: Dictionary) -> String:
	var screen: Dictionary = view.get("screen", {})
	if stage == Stage.PLAN and screen.get("screen") == "EVENT":
		var planning_button := OpeningPolicy.button(view, ["Lock The Count", "Watch the schedule"])
		if not planning_button.is_empty():
			return planning_button
	var modal := _modal_command(view)
	if not modal.is_empty():
		return modal
	if bool(screen.get("travel_transition_active", false)) or bool(view.get("spatial", {}).get("loading", false)):
		return "wait 16"
	if screen.get("screen") == "GAME":
		return _live_game(view)
	var room: Dictionary = view.get("environment", {})
	var world_node := str(room.get("world_node_id", ""))
	if not world_node.is_empty() and world_node != previous_world_node:
		previous_world_node = world_node
		rejected_recruitment.clear()
		recruitment_talks.clear()
		if stage == Stage.CAMERA_WINDOW:
			camera_visits[world_node] = int(camera_visits.get(world_node, 0)) + 1
		_reset_route_search()
	var archetype := str(room.get("archetype_id", ""))
	var walk := opening.river_queen_walk(view)
	if not walk.is_empty():
		return walk
	match stage:
		Stage.AUDIT:
			return _search_audit(view, archetype)
		Stage.ACCESS:
			return _earn_access(view, archetype)
		Stage.CAMERA_WINDOW:
			return _camera_window(view, world_node)
		Stage.PLAN:
			return _plan_command(view, archetype)
		Stage.SCHEDULE:
			if awaiting_schedule_presentation:
				awaiting_schedule_presentation = false
				if view.get("spatial", {}).get("selected_object_id") == "event:crew_planning_table":
					return "click_blank_room"
				return "wait 16"
			if archetype == "grand_casino_cage":
				return _hold_sightline(view, world_node)
			if archetype == "grand_casino":
				return _grand_room(view, "grand_casino_cage", "Grand Casino Cage")
			var recovery := OpeningPolicy.button(view, ["Room unavailable - Return to casino"])
			if not recovery.is_empty():
				return recovery
			if (archetype == "small_underground_casino" and not bool(screen.get("world_map_overlay_visible", false))
					and not _room_object_visible(view, "travel:leave") and not _room_object_visible(view, "environment_layer:casino")):
				return "key Left"
			if _room_object_visible(view, "environment_layer:casino") and not _room_object_visible(view, "travel:leave"):
				return opening.room_object(view, "environment_layer:casino", ["Enter Room"], ["Hidden Casino: Enter Room"])
			return _travel(view, "grand_casino", true)
		Stage.CART:
			if archetype == "grand_casino_cage":
				return _grand_room(view, "grand_casino", "Main Floor")
			var handoff := "crew::package_handoff"
			var direct_handoff := "delivery:handoff:" + world_node
			if _room_object_visible(view, direct_handoff) or direct_handoff == obscured_delivery_object:
				handoff = direct_handoff
			if handoff == obscured_delivery_object and view.get("spatial", {}).get("selected_object_id") != handoff:
				return "key Right"
			return opening.room_object(view, handoff, ["Hand Over The Package"], ["The Floor Contact: Hand Over The Package"])
		Stage.LIVE:
			if archetype != "grand_casino":
				route_stop = "the live table is no longer on Grand Main"
				return ""
			if live_choice_made:
				return opening.room_object(view, "game:blackjack", ["Enter", "Play"], ["Blackjack: Enter", "Blackjack: Play"])
			return opening.room_object(view, "event:heist_live_table", ["Hold", "Sit", "Dock", "Take the exit", "Open"], ["Live Table: Hold", "Live Table: Sit", "Live Table: Dock", "Live Table: Take the exit"])
		Stage.GETAWAY:
			return _travel(view, "delta_queen", true)
	return ""


func _reset_route_search() -> void:
	destination_rejections.clear()
	pending_map_destination = ""
	map_detour_goal = ""
	map_detour_target = ""
	map_zoom_exhausted = false
	map_routes_exhausted = false
	opening.map_rejections.clear()
	opening.destinations_checked = false
	opening.map_overview_rejections = -1


func _search_audit(view: Dictionary, archetype: String) -> String:
	var day := str(view.get("crew_day", ""))
	if archetype == "grand_casino":
		if not day.is_empty() and day not in audit_days:
			audit_days.append(day)
			var objects := _witness(view).get("room_objects", []) as Array
			print("BTH_CREW_AUDIT " + JSON.stringify({
				"day": day, "signage": view.get("crew_situation", ""),
				"roster": _room_object_visible(view, "event:scenario_audit_roster"),
				"room_objects": objects,
			}))
		if _room_object_visible(view, "event:scenario_audit_roster") or str(view.get("crew_situation", "")).contains("EVERY DRAWER"):
			return opening.room_object(view, "event:scenario_audit_roster", ["Read the shift", "Open"], ["The Audit Roster: Read the shift"])
		if day.is_empty():
			return "wait 16"
		last_checked_day = day
		if audit_days.size() >= MAX_AUDIT_DAYS:
			route_stop = "no visible Audit window found within seven Grand Main day checks"
			return ""
	if not last_checked_day.is_empty() and day == last_checked_day:
		if str(view.get("environment", {}).get("kind", "")) == "home":
			return opening.room_object(view, "home_sleep:bed", ["Sleep"], ["Bed: Sleep"])
		return _travel(view, "home")
	if not last_checked_day.is_empty():
		return _travel(view, "grand_casino")
	var recruit := _visible_recruitment(view)
	if not recruit.is_empty():
		return recruit
	return opening.decide(view)


func _earn_access(view: Dictionary, archetype: String) -> String:
	var standing := _earned_standing()
	var try_recruiting_before_more_jobs := bishop_recruited and next_planning_window == CAMERA_WINDOWS_FOR_PLANNING \
		and standing >= INNER_CIRCLE_STANDING - ASSOCIATE_STANDING \
		and (camera_windows > 0 or archetype == "small_underground_casino")
	if _ready_to_plan() or try_recruiting_before_more_jobs:
		stage = Stage.PLAN
		return _plan_command(view, archetype)
	if archetype not in ["grand_casino", "grand_casino_cage"]:
		# The Punchline recruits during planning.
		if bishop_recruited and archetype != "small_underground_casino":
			var recruit := _visible_recruitment(view)
			if not recruit.is_empty():
				return recruit
		if not bool(view.get("screen", {}).get("world_map_overlay_visible", false)):
			var funding := opening.recover_cash(view, FIRST_CAMERA_RESERVE)
			if not funding.is_empty():
				return funding
		return _travel(view, "grand_casino")
	if not bishop_recruited:
		return opening.room_object(view, "event:recruitment_bishop", ["Talk"], ["Bishop: Talk"])
	var reserve := _camera_reserve_command(view, archetype)
	if not reserve.is_empty():
		return reserve
	if bishop_refresh_needed and archetype == "grand_casino":
		return _grand_room(view, "grand_casino_cage", "Grand Casino Cage")
	bishop_refresh_needed = false
	var contact := "event:crew_contact_bishop"
	if _room_object_visible(view, contact):
		return opening.room_object(view, contact, ["Talk"], ["Bishop: Talk"])
	if bishop_room_rechecks >= 6:
		if not bishop_recruitment_fallback and failed_camera_windows > 0:
			# Failed windows can lower Bishop's trust below the job requirement.
			stage = Stage.PLAN
			bishop_recruitment_fallback = true
			recruiting_for_plan = true
			contacts_at_last_plan = recruited_members.size()
			return _plan_command(view, archetype)
		route_stop = "Bishop's job contact did not appear after checking Grand Main and Cage"
		return ""
	if archetype == "grand_casino_cage":
		return _grand_room(view, "grand_casino", "Main Floor")
	return _grand_room(view, "grand_casino_cage", "Grand Casino Cage")


func _earned_standing() -> int:
	var contacts := recruited_members.size() + int(bishop_recruited)
	return contacts * ASSOCIATE_STANDING + (camera_windows - failed_camera_windows) * CAMERA_WINDOW_STANDING


func _ready_to_plan() -> bool:
	return camera_windows >= next_planning_window \
		or (next_planning_window == CAMERA_WINDOWS_FOR_PLANNING and _earned_standing() >= INNER_CIRCLE_STANDING)


func _camera_reserve_command(view: Dictionary, archetype: String) -> String:
	var hud: Dictionary = view.get("status_hud", {})
	if not bool(hud.get("bankroll_rendered", false)):
		return ""
	var cash := int(hud.get("bankroll", 0))
	# The balance on return to the Cage includes the reward and both fares.
	if camera_window_start_cash >= 0:
		var round_trip_loss := camera_window_start_cash - cash
		camera_travel_reserve = maxi(
			camera_travel_reserve, round_trip_loss + CAMERA_WINDOW_REWARD + CAMERA_TRAVEL_CUSHION
		)
		camera_return_cost = maxi(0, camera_window_reward_cash - cash)
		camera_window_start_cash = -1
	var return_reserve := maxi(0, camera_return_cost - CAMERA_WINDOW_REWARD)
	var departure_reserve := camera_departure_fare + return_reserve + CAMERA_TRAVEL_CUSHION if camera_departure_fare > 0 else 0
	var reserve := maxi(CAMERA_CAGE_RESERVE, maxi(camera_travel_reserve, departure_reserve))
	var already_checked := reserve_checked_window == camera_windows
	if cash >= reserve or camera_cage_draws >= CAMERA_CAGE_DRAW_LIMIT:
		return ""
	if already_checked and cash != expected_cash_after_draw:
		return ""
	if archetype == "grand_casino":
		return _grand_room(view, "grand_casino_cage", "Grand Casino Cage")
	var atm := "casino_fixture:cage_atm"
	if view.get("spatial", {}).get("selected_object_id") != atm and _room_object_visible(view, atm):
		return "click_object " + atm
	var draw := _atm_draw(view)
	if draw.is_empty():
		return ""
	camera_cage_draws += 1
	reserve_checked_window = camera_windows
	expected_cash_after_draw = cash + CAMERA_MARKER_DRAW
	return draw


func _atm_draw(view: Dictionary) -> String:
	var atm := "casino_fixture:cage_atm"
	var loan := "Borrow $50"
	for action: Dictionary in view.get("clickable", {}).get("room_actions", []):
		if action.get("selected_object_id") == atm and action.get("label") == loan and bool(action.get("enabled", false)):
			return OpeningPolicy._room_action(action, atm)
	return OpeningPolicy.button(view, ["Casino ATM: " + loan])


func _camera_window(view: Dictionary, world_node: String) -> String:
	if last_hold_cash >= 0:
		var hud: Dictionary = view.get("status_hud", {})
		if bool(hud.get("bankroll_rendered", false)) and int(hud.get("bankroll", 0)) >= last_hold_cash + CAMERA_WINDOW_REWARD:
			camera_windows += 1
			camera_cage_draws = 0
			camera_window_reward_cash = int(hud.get("bankroll", 0))
			stage = Stage.PLAN if _ready_to_plan() else Stage.ACCESS
			bishop_refresh_needed = world_node == "grand_casino"
			last_hold_cash = -1
			return "wait 16"
	if camera_abandoning:
		return _cancel_camera_window(view)
	if bool(view.get("screen", {}).get("world_map_overlay_visible", false)):
		return _travel(view, "", true)
	if camera_hold_pending:
		camera_hold_pending = false
		return "wait 24"
	if camera_hold_attempts >= 3 and not camera_hold_popup_attempted:
		var package := OpeningPolicy.button(view, ["Package"])
		if not package.is_empty():
			camera_hold_popup_attempted = true
			return package
	if camera_hold_attempts >= CAMERA_HOLD_ATTEMPT_LIMIT:
		camera_abandoning = true
		return _cancel_camera_window(view)
	if _room_object_visible(view, "delivery:hold:" + world_node) \
			or not OpeningPolicy.button(view, ["Hold Sightline"]).is_empty():
		camera_target_polls = 0
		return _hold_sightline(view, world_node)
	if not camera_target.is_empty() and world_node == camera_target:
		# The arrival can publish the venue one frame before its job controls.
		# Keep ownership of the current contract while that view settles.
		if camera_target_polls < 6:
			camera_target_polls += 1
			return "wait 24"
		var package := OpeningPolicy.button(view, ["Package"])
		if not camera_hold_popup_attempted and not package.is_empty():
			camera_hold_popup_attempted = true
			return package
		camera_abandoning = true
		return _cancel_camera_window(view)
	return _travel(view, "", true)


func _hold_sightline(view: Dictionary, world_node: String) -> String:
	var id := "delivery:hold:" + world_node
	for row: Dictionary in view.get("clickable", {}).get("room_actions", []):
		if row.get("selected_object_id") == id and row.get("label") == "Hold Sightline" and bool(row.get("enabled", false)):
			return "click_action room %d %s label %s" % [int(row.get("index", 0)), Marshalls.utf8_to_base64(id), Marshalls.utf8_to_base64("Hold Sightline")]
	if id == obscured_delivery_object:
		var button := OpeningPolicy.button(view, ["Hold Sightline"])
		return button if not button.is_empty() else "key Right"
	return opening.room_object(view, id, ["Hold Sightline"], ["Hold Sightline"])


func _plan_command(view: Dictionary, archetype: String) -> String:
	var recruit := _visible_recruitment(view)
	if not recruit.is_empty():
		return recruit
	if not bool(view.get("screen", {}).get("world_map_overlay_visible", false)):
		var funding := _fund_planning_trip(view, archetype)
		if not funding.is_empty():
			return funding
	if recruiting_for_plan:
		if recruited_members.size() > contacts_at_last_plan:
			recruiting_for_plan = false
		else:
			return _find_plan_contact(view)
	if archetype != "small_underground_casino":
		if archetype == "grand_casino_cage":
			return _grand_room(view, "grand_casino", "Main Floor")
		return _travel(view, "small_underground_casino")
	if str(view.get("environment", {}).get("kind", "")) == "crew" or _room_object_visible(view, "event:crew_planning_table"):
		if reopen_planning_table:
			reopen_planning_table = false
			if view.get("spatial", {}).get("selected_object_id") == "event:crew_planning_table":
				return "click_blank_room"
			return "wait 16"
		return opening.room_object(view, "event:crew_planning_table", ["Lock The Count", "Watch the schedule", "Open"], ["Planning Table: Lock The Count", "Planning Table: Watch the schedule"])
	if _room_object_visible(view, "event:side_door"):
		return opening.room_object(view, "event:side_door", ["Try the word", "Open"], ["Side Door: Try the word"])
	var back_room := opening.room_object(view, "environment_layer:back_room", ["Enter Room"], ["Crew Back Room: Enter Room"])
	if _room_object_visible(view, "environment_layer:back_room") or back_room.begins_with("click"):
		return back_room
	return opening.room_object(view, "environment_layer:casino", ["Enter Casino", "Enter Room"], ["Enter Casino: Enter Room", "Casino: Enter Room"])


func _fund_planning_trip(view: Dictionary, archetype: String) -> String:
	var hud: Dictionary = view.get("status_hud", {})
	if not bool(hud.get("bankroll_rendered", false)) or archetype == "small_underground_casino":
		return ""
	var cash := int(hud.get("bankroll", 0))
	var reserve := maxi(FIRST_CAMERA_RESERVE, planning_fare + LIVE_STAKE * LIVE_CHOICES.size())
	if cash >= reserve:
		return ""
	if archetype == "grand_casino":
		return _grand_room(view, "grand_casino_cage", "Grand Casino Cage") if cash != plan_last_draw_at else ""
	if archetype == "grand_casino_cage" and cash != plan_last_draw_at:
		var atm := "casino_fixture:cage_atm"
		if view.get("spatial", {}).get("selected_object_id") != atm and _room_object_visible(view, atm):
			return "click_object " + atm
		var draw := _atm_draw(view)
		plan_last_draw_at = cash
		return draw
	return opening.recover_cash(view, CAMERA_TRAVEL_RESERVE)


func _find_plan_contact(view: Dictionary) -> String:
	var room: Dictionary = view.get("environment", {})
	var node := str(room.get("world_node_id", ""))
	if room.get("kind") == "crew":
		return opening.room_object(view, "environment_layer:casino", ["Enter Room"], ["Casino: Enter Room", "Hidden Casino: Enter Room"])
	checked_recruitment_stops[node] = true
	for destination: String in RECRUITMENT_STOPS:
		if not checked_recruitment_stops.has(destination) and not destination_rejections.has(destination):
			return _travel(view, destination)
	if camera_windows >= MAX_CAMERA_WINDOWS:
		route_stop = "The Planning Table still needs more standing after scouting contacts and working Camera Windows."
		return ""
	var needed := maxi(1, ceili(float(INNER_CIRCLE_STANDING - _earned_standing()) / CAMERA_WINDOW_STANDING))
	next_planning_window = mini(MAX_CAMERA_WINDOWS, camera_windows + needed)
	recruiting_for_plan = false
	stage = Stage.ACCESS
	return _earn_access(view, str(room.get("archetype_id", "")))


func _visible_recruitment(view: Dictionary) -> String:
	if bool(view.get("screen", {}).get("world_map_overlay_visible", false)):
		return ""
	for member: String in RECRUITMENT_RESPONSES:
		var event := "event:recruitment_" + member
		if member not in recruited_members and int(recruitment_talks.get(event, 0)) < MAX_RECRUITMENT_TALKS \
				and _room_object_visible(view, event):
			var talk := opening.room_object(view, event, ["Talk"], [member.capitalize() + ": Talk"])
			if not rejected_recruitment.has(event) or not talk.begins_with("click_object "):
				return talk
			var focus_steps := int(rejected_recruitment[event])
			if focus_steps < view.get("clickable", {}).get("canvas_objects", []).size():
				rejected_recruitment[event] = focus_steps + 1
				return "key Right"
	return ""


func _live_game(view: Dictionary) -> String:
	if stage != Stage.LIVE:
		return OpeningPolicy.surface_action(view, ["surface_back", "leave_game"])
	var game: Dictionary = view.get("game", {})
	if game.get("game_id") != "blackjack":
		return "wait 16"
	var phase := str(game.get("phase", ""))
	if phase == "barred" or bool(game.get("boss_duel_active", false)):
		route_stop = "ordinary Blackjack is no longer playable for The Count"
		return ""
	var settle := OpeningPolicy.surface_action(view, ["blackjack_settle"])
	if not settle.is_empty() and bool(game.get("settle_available", false)):
		return settle
	if phase == "decision":
		return OpeningPolicy.surface_action(view, ["blackjack_stand"])
	if phase != "betting":
		return "wait 16"
	if live_deal_sent:
		return OpeningPolicy.surface_action(view, ["surface_back", "leave_game"])
	var stake := int(game.get("selected_stake", 0))
	if stake == LIVE_STAKE:
		return OpeningPolicy.surface_action(view, ["blackjack_deal"])
	if live_round > 0 and not live_repeat_attempted:
		var repeat := OpeningPolicy.surface_action(view, ["blackjack_repeat_bet"])
		if not repeat.is_empty():
			live_repeat_attempted = true
			return repeat
	var edits: Array = view.get("clickable", {}).get("game_surface_actions", [])
	var denominations: Array = game.get("chip_denominations", [])
	var edit_action := "blackjack_wager_place_gesture" if stake < LIVE_STAKE else "blackjack_remove_chip"
	var best_value := 0
	var edit := ""
	for row: Dictionary in edits:
		var index := int(row.get("index", -1))
		if not bool(row.get("enabled", false)) or row.get("action") != edit_action or index < 0 or index >= denominations.size():
			continue
		var value := int(denominations[index])
		if value > best_value and value <= absi(stake - LIVE_STAKE):
			best_value = value
			edit = "click_action %s %d" % [edit_action, index]
	if not edit.is_empty():
		return edit
	return OpeningPolicy.surface_action(view, ["blackjack_max_bet"]) if stake < LIVE_STAKE else "wait 16"


func _modal_command(view: Dictionary) -> String:
	var popup: Dictionary = view.get("event_popup", {})
	var talk: Dictionary = view.get("talk", {})
	if not bool(popup.get("visible", false)) and not bool(talk.get("visible", false)):
		return ""
	var choices: Array = popup.get("choices", []) if bool(popup.get("visible", false)) else view.get("clickable", {}).get("talk_choices", [])
	var event := str(popup.get("event_id", "")) if bool(popup.get("visible", false)) else str(talk.get("event_id", ""))
	var hud: Dictionary = view.get("status_hud", {})
	if stage == Stage.CAMERA_WINDOW and str(view.get("screen", {}).get("overlay_state", {}).get("event_choice_popup_type", "")) == "delivery_actions":
		var label := "Break Hold" if camera_abandoning else "Hold Sightline"
		var delivery := OpeningPolicy.button(view, [label])
		if not delivery.is_empty():
			return delivery
	var cash := int(hud.get("bankroll", -1)) if bool(hud.get("bankroll_rendered", false)) else -1
	var finance := OpeningPolicy.funding_choice(view, cash, FIRST_CAMERA_RESERVE)
	if not finance.is_empty():
		return finance
	if stage == Stage.PLAN and event == "crew_planning_table" and choices.size() == 1 \
			and choices[0].get("id") == "leave" and bool(choices[0].get("enabled", false)):
		recruiting_for_plan = true
		contacts_at_last_plan = recruited_members.size()
		return "click_choice leave"
	var preferred := ["read_the_shift", "punchline_password", "lock_the_count", "count_schedule",
		"wait_for_bishop", "work_with_bishop", "job_bishop_camera_window", "follow_tip",
		"accept_invite", "continue", "dismiss", "leave_it", "ignore", "decline"]
	if event == "heist_live_table":
		preferred = [LIVE_CHOICES[live_round], "dismiss"]
	elif COOLING_RESPONSES.has(event):
		preferred.push_front(COOLING_RESPONSES[event])
	elif FloorPolicy.INCIDENTAL_CHOICES.has(event):
		preferred.push_front(FloorPolicy.INCIDENTAL_CHOICES[event])
	elif event.begins_with("recruitment_"):
		var response := str(RECRUITMENT_RESPONSES.get(event.trim_prefix("recruitment_"), ""))
		if not response.is_empty():
			preferred.push_front(response)
	for id in preferred:
		for choice: Dictionary in choices:
			if choice.get("id") == id and bool(choice.get("enabled", false)):
				return "click_choice " + id
	var close := OpeningPolicy.button(view, ["Close", "Back", "OK"])
	return close if not close.is_empty() else "wait 16"


func _travel(view: Dictionary, destination: String, marked: bool = false) -> String:
	var screen: Dictionary = view.get("screen", {})
	if not bool(screen.get("world_map_overlay_visible", false)):
		return opening.room_object(view, "travel:leave", ["Open Map"], ["Open Map", "Leave: Open Map"])
	if not map_detour_target.is_empty() and destination == map_detour_goal:
		if destination_rejections.has(map_detour_target):
			map_detour_target = ""
		else:
			return _travel(view, map_detour_target)
	var map: Dictionary = screen.get("world_map", {})
	var selected := str(map.get("selected_node_id", ""))
	var menu_open := bool(map.get("destination_menu_visible", false))
	if menu_open:
		var reachable := {}
		for node: Dictionary in map.get("nodes", []):
			if bool(node.get("listed", false)):
				reachable[node.get("id")] = true
		reachable_from[previous_world_node] = reachable
	var candidate: Dictionary = {}
	for node: Dictionary in map.get("nodes", []):
		if marked and not bool(node.get("delivery_target", false)):
			continue
		var id := str(node.get("id", ""))
		if marked and destination.is_empty():
			camera_target = id
		if bool(node.get("current", false)):
			if marked and destination.is_empty():
				return OpeningPolicy.map_close(view)
			continue
		if menu_open and not bool(node.get("listed", false)):
			continue
		if (not destination_rejections.has(id)
				and (destination.is_empty() or id == destination or node.get("archetype_id") == destination or node.get("kind") == destination)):
			candidate = node
			break
	if candidate.is_empty():
		if marked and destination.is_empty() and not camera_target.is_empty():
			return _travel_detour(view, camera_target)
		if menu_open:
			return "key Escape" if marked else _travel_detour(view, destination)
		var menu := opening.open_destinations(view)
		if not menu.is_empty():
			return menu
		if marked and not destination.is_empty():
			return "wait 16"
		# The map may frame nearby stops and clip the Grand's marker until zoomed out.
		if stage == Stage.ACCESS and destination == "grand_casino" and not map_zoom_exhausted \
				and not destination_rejections.has(destination):
			var canvas_view := _map_view()
			if bool(canvas_view.get("selected_focus_zoom_animating", false)):
				return "wait 16"
			if not bool(canvas_view.get("navigation", {}).get("at_minimum_zoom", true)):
				return "zoom_map_out"
		return _travel_detour(view, destination)
	var target := str(candidate.get("id", ""))
	if menu_open:
		pending_map_destination = target
		map_destination_retries = 2
		return "choose_destination " + target
	if selected != target:
		if pending_map_destination != target:
			pending_map_destination = target
			map_destination_retries = 0
			return "click_map " + target
		var overview := OpeningPolicy.button(view, ["All stops"])
		if map_destination_retries == 0 and not overview.is_empty():
			map_destination_retries += 1
			return overview
		if map_destination_retries < 2:
			map_destination_retries = 2
			return "click_map " + target
		var menu := opening.open_destinations(view)
		if not menu.is_empty():
			return menu
		destination_rejections[target] = "The destination marker did not open its route."
		pending_map_destination = ""
		return "wait 8"
	if not candidate.has("travel_enabled"):
		return "wait 16"
	pending_map_destination = ""
	if (stage == Stage.CAMERA_WINDOW and marked and destination.is_empty()
			and view.get("environment", {}).get("archetype_id") == "grand_casino"):
		camera_departure_fare = maxi(camera_departure_fare, int(candidate.get("cost", 0)))
	if (stage == Stage.PLAN and destination == "small_underground_casino"
			and view.get("environment", {}).get("archetype_id") == "grand_casino"):
		planning_fare = maxi(planning_fare, int(candidate.get("cost", 0)))
	if not bool(candidate.get("travel_enabled", false)):
		if (not marked and destination != "home") or (marked and destination.is_empty()):
			return _close_blocked_travel(view, candidate)
		return "wait 16"
	return OpeningPolicy.button(view, ["Travel"])


func _map_view() -> Dictionary:
	var canvas := app.get("world_map_nodes_layer") as Control
	return canvas.current_view_snapshot() if canvas != null else {}


func _travel_detour(view: Dictionary, destination: String) -> String:
	var map: Dictionary = view.get("screen", {}).get("world_map", {})
	var markers: Array = map.get("nodes", [])
	var node := str(view.get("environment", {}).get("world_node_id", ""))
	if node != opening.last_node:
		opening.last_node = node
		opening.visits[node] = int(opening.visits.get(node, 0)) + 1
		opening.map_rejections.clear()
	for rejected in destination_rejections:
		opening.map_rejections[rejected] = true
	for marker: Dictionary in markers:
		if (marker.get("id") == map.get("selected_node_id") and marker.has("travel_enabled")
				and not bool(map.get("destination_menu_visible", false)) and not bool(marker.get("travel_enabled", false))):
			return _close_blocked_travel(view, marker)
	if stage == Stage.CAMERA_WINDOW:
		return _camera_detour(view, markers, bool(map.get("destination_menu_visible", false)))
	# Use the Queen or Lounge when the through fare is unaffordable.
	if destination == "grand_casino":
		for approach in ["delta_queen", "kitty_cat_lounge"]:
			for marker: Dictionary in markers:
				if bool(map.get("destination_menu_visible", false)) and not bool(marker.get("listed", false)):
					continue
				if marker.get("id") == approach and not marker.get("current", false) and not opening.map_rejections.has(approach):
					map_detour_goal = destination
					map_detour_target = approach
					return _travel(view, approach)
	var command := opening.decide(view)
	if command == "key Escape" and bool(map.get("destination_menu_visible", false)):
		map_routes_exhausted = true
	if command.is_empty() and map_routes_exhausted and stage == Stage.ACCESS:
		route_stop = "The current map has no affordable connection to " + destination
		return ""
	if command.is_empty() and not bool(map.get("destination_menu_visible", false)):
		# Refresh the reachable routes after exhausting the currently drawn markers.
		var destinations := OpeningPolicy.button(view, ["Destinations ("], true)
		if not destinations.is_empty():
			return destinations
	if (command.begins_with("choose_destination ") or command.begins_with("click_map ")) \
			and command.get_slice(" ", 1) != destination:
		map_detour_goal = destination
		map_detour_target = command.get_slice(" ", 1)
	return command


func _camera_detour(view: Dictionary, markers: Array, menu_open: bool) -> String:
	# Remember visible connections for a later package route.
	if not pending_map_destination.is_empty() and pending_map_destination != camera_target \
			and not destination_rejections.has(pending_map_destination):
		for marker: Dictionary in markers:
			if marker.get("id") == pending_map_destination and (not menu_open or bool(marker.get("listed", false))):
				return _travel(view, pending_map_destination)
	if not menu_open:
		var menu := opening.open_destinations(view)
		if not menu.is_empty():
			return menu
	var best := ""
	var best_score := -100000
	for marker: Dictionary in markers:
		var id := str(marker.get("id", ""))
		if bool(marker.get("current", false)) or destination_rejections.has(id) \
				or (menu_open and not bool(marker.get("listed", false))):
			continue
		var visits := int(camera_visits.get(id, 0))
		if visits >= CAMERA_DETOUR_MAX_VISITS:
			continue
		var score := -100 * visits
		if reachable_from.get(id, {}).has(camera_target):
			score += 80
		elif id == "back_alley" and camera_target == "bar":
			score += 60
		if str(marker.get("listed_label", "")).contains("Walk"):
			score += 20
		if id == "grand_casino" and id != camera_target:
			score -= 25
		if score > best_score:
			best = id
			best_score = score
	if not best.is_empty():
		return _travel(view, best)
	if menu_open:
		return "key Escape"
	var overview := OpeningPolicy.button(view, ["All stops"])
	if not overview.is_empty() and opening.map_overview_rejections != destination_rejections.size():
		opening.map_overview_rejections = destination_rejections.size()
		return overview
	var close := OpeningPolicy.map_close(view)
	if close.is_empty():
		return "wait 16"
	camera_abandoning = true
	return close


func _cancel_camera_window(view: Dictionary) -> String:
	var package := OpeningPolicy.button(view, ["Package"])
	if not camera_abandon_popup_attempted and not package.is_empty():
		camera_abandon_popup_attempted = true
		return package
	camera_abandoning = false
	camera_window_start_cash = -1
	last_hold_cash = -1
	stage = Stage.ACCESS
	_reset_route_search()
	return "wait 16"


func _close_blocked_travel(view: Dictionary, marker: Dictionary) -> String:
	var reason := str(marker.get("travel_disabled_reason", ""))
	var hud: Dictionary = view.get("status_hud", {})
	var cash := int(hud.get("bankroll", -1)) if bool(hud.get("bankroll_rendered", false)) else -1
	if not opening.plan_river_queen_walks(reason, cash, int(marker.get("cost", 0)) + 1):
		destination_rejections[marker.get("id")] = reason
	return OpeningPolicy.map_close(view)


func _grand_room(view: Dictionary, room: String, label: String) -> String:
	var command := opening.room_object(view, "travel:" + room, ["Enter Room", "Enter"], [label + ": Enter Room"])
	var signature := str(view.get("environment", {}).get("archetype_id", "")) + ":" + room
	if signature != grand_door_signature:
		grand_door_signature = signature
		grand_door_attempts = 0
	if command.begins_with("click_action room ") and grand_door_attempts >= 6 and _request_room_recovery():
		return "wait 16"
	if command.begins_with("click_action room ") and grand_door_attempts in [2, 3, 5]:
		grand_door_attempts += 1
		return "click_blank_room" if grand_door_attempts == 4 else "key Enter"
	if command.begins_with("click_action room "):
		grand_door_attempts += 1
	return command


func _room_object_visible(view: Dictionary, id: String) -> bool:
	return not OpeningPolicy._rendered_object(view, id).is_empty() or view.get("spatial", {}).get("selected_object_id") == id


func _record_ending_input(command: String, view: Dictionary) -> void:
	var choice := command.trim_prefix("click_choice ") if command.begins_with("click_choice ") else ""
	if stage == Stage.PLAN and view.get("screen", {}).get("screen") == "EVENT":
		if command == OpeningPolicy.button(view, ["Lock The Count"]):
			choice = "lock_the_count"
		elif command == OpeningPolicy.button(view, ["Watch the schedule"]):
			choice = "count_schedule"
	if camera_abandoning and command == OpeningPolicy.button(view, ["Break Hold"]):
		failed_camera_windows += 1
		camera_cage_draws = 0
		reserve_checked_window = -1
		camera_abandoning = false
		camera_window_start_cash = -1
		last_hold_cash = -1
		stage = Stage.ACCESS
		_reset_route_search()
	var held_sightline := command == OpeningPolicy.button(view, ["Hold Sightline"])
	if command.begins_with("click_action room "):
		var object := Marshalls.base64_to_raw(command.get_slice(" ", 3)).get_string_from_utf8()
		var identity := Marshalls.base64_to_raw(command.get_slice(" ", 5)).get_string_from_utf8()
		if object.begins_with("event:recruitment_") and identity == "Talk":
			recruitment_talks[object] = int(recruitment_talks.get(object, 0)) + 1
		if identity.begins_with("event_response:"):
			choice = identity.get_slice(":", 2)
		if stage == Stage.ACCESS and object in ["travel:grand_casino", "travel:grand_casino_cage"]:
			bishop_room_rechecks += 1
		if object.begins_with("delivery:hold:") and (identity in ["Hold Sightline", "wait"] or identity.ends_with(":wait")):
			held_sightline = true
		if stage == Stage.CART and (object == "crew::package_handoff" or object.begins_with("delivery:handoff:")):
			stage = Stage.LIVE
	match choice:
		"read_the_shift": stage = Stage.ACCESS
		"work_with_bishop": bishop_recruited = true
		"lock_the_count": reopen_planning_table = true
		"job_bishop_camera_window":
			stage = Stage.CAMERA_WINDOW
			_reset_route_search()
			camera_visits.clear()
			camera_visits[previous_world_node] = 1
			camera_window_start_cash = int(view.get("status_hud", {}).get("bankroll", -1))
			last_hold_cash = -1
			camera_hold_attempts = 0
			camera_hold_pending = false
			camera_hold_popup_attempted = false
			camera_abandoning = false
			camera_abandon_popup_attempted = false
			camera_target = ""
			camera_target_polls = 0
			bishop_room_rechecks = 0
		"count_schedule":
			stage = Stage.SCHEDULE
			awaiting_schedule_presentation = true
		"go_hold", "distraction_sit", "exit_dock": live_choice_made = true
		"begin_getaway": stage = Stage.GETAWAY
	for member: String in RECRUITMENT_RESPONSES:
		if choice == RECRUITMENT_RESPONSES[member] and member not in recruited_members:
			recruited_members.append(member)
	if held_sightline:
		if stage == Stage.SCHEDULE:
			stage = Stage.CART
		elif stage == Stage.CAMERA_WINDOW:
			camera_hold_attempts += 1
			camera_hold_pending = true
			last_hold_cash = int(view.get("status_hud", {}).get("bankroll", -1))
	if stage == Stage.CART and command == OpeningPolicy.button(view, ["The Floor Contact: Hand Over The Package"]):
		stage = Stage.LIVE
	if stage == Stage.LIVE and command == "click_action blackjack_deal 0":
		live_deal_sent = true
	if stage == Stage.LIVE and live_deal_sent and command.begins_with("click_action surface_back "):
		live_round += 1
		live_choice_made = false
		live_deal_sent = false
		live_repeat_attempted = false


func _witness(view: Dictionary) -> Dictionary:
	var result := super._witness(view)
	result["crew_stage"] = Stage.keys()[stage]
	result["crew_round"] = live_round
	result["crew_day"] = view.get("crew_day", "")
	result["crew_situation"] = view.get("crew_situation", "")
	result["crew_camera_windows"] = camera_windows
	result["crew_recruits"] = recruited_members.duplicate()
	var message: Dictionary = view.get("message", {})
	if message.get("visible", false):
		result["crew_message"] = message.get("text", "")
	var feedback: Dictionary = view.get("feedback", {})
	if feedback.get("visible", false):
		result["crew_feedback"] = feedback.get("text", "")
	if bool(view.get("screen", {}).get("world_map_overlay_visible", false)):
		var map: Dictionary = view.get("screen", {}).get("world_map", {})
		result["crew_route_markers"] = []
		for node: Dictionary in map.get("nodes", []):
			if bool(node.get("delivery_target", false)):
				result["crew_route_markers"].append(str(node.get("id", "")))
			if node.get("id") == map.get("selected_node_id"):
				result["crew_map_travel_enabled"] = node.get("travel_enabled")
				result["crew_map_travel_disabled_reason"] = node.get("travel_disabled_reason", "")
	var game: Dictionary = view.get("game", {})
	if game.has("selected_stake"):
		result["crew_stake"] = game["selected_stake"]
	return result


func _ending_stop_reason(_view: Dictionary) -> String:
	return route_stop


func _matches_target_key(key: String) -> bool:
	return key in WINNING_REPORTS


func _target_ending() -> String:
	return "crew_heist"
