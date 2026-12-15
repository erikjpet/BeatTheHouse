extends RefCounted

# Builds world-map and travel-choice projections, including route costs, locks,
# risk, node visibility, and decision frames, without committing travel.

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


static func travel_result(target_id: String, destination_name: String, route: Dictionary,
		previous_environment: Dictionary, destination_environment: Dictionary, travel_decay: Dictionary,
		route_risk: Dictionary, route_status: Dictionary, game_clock_minutes: int, drunk_level: int) -> Dictionary:
	var travel_method_kind := WorldMap.travel_method_kind(route, str(route_status.get("distance", route.get("distance", ""))))
	var travel_method := WorldMap.travel_method_label(travel_method_kind)
	var cost := int(route_status.get("cost", 0))
	var suspicion_delta := int(route_status.get("suspicion_delta", 0))
	var risk_bankroll_delta := int(route_risk.get("bankroll_delta", 0)) if bool(route_risk.get("triggered", false)) else 0
	var risk_suspicion_delta := int(route_risk.get("suspicion_delta", 0)) if bool(route_risk.get("triggered", false)) else 0
	var cooled := int(travel_decay.get("cooled", 0))
	var risk_decay := int(travel_decay.get("risk_decay", route_status.get("risk_decay", 0)))
	var message := "Traveled to %s." % destination_name
	var detail_parts: Array = []
	if cost > 0:
		detail_parts.append("Route cost %d" % cost)
	var travel_minutes := maxi(0, int(route.get("travel_minutes", 0)))
	if travel_minutes > 0:
		detail_parts.append("%d min" % travel_minutes)
	if bool(route.get("force_walk_fallback", false)):
		detail_parts.append("walked out")
	if cooled > 0:
		detail_parts.append("distance shakes most heat" if risk_decay >= 70 else "distance shakes some heat")
	var drunk_delta := int(travel_decay.get("drunk_delta", 0))
	if drunk_delta < 0:
		detail_parts.append("travel sobers you %+d" % drunk_delta)
	if suspicion_delta > 0:
		detail_parts.append("risk +%d" % suspicion_delta)
	if risk_bankroll_delta != 0 or risk_suspicion_delta != 0:
		var risk_label := str(route_risk.get("label", "route risk"))
		var risk_detail := "%s" % risk_label
		if risk_bankroll_delta != 0:
			risk_detail += " %+d" % risk_bankroll_delta
		if risk_suspicion_delta > 0:
			risk_detail += ", heat +%d" % risk_suspicion_delta
		detail_parts.append(risk_detail)
	if not detail_parts.is_empty():
		message = "%s %s." % [message, ", ".join(detail_parts)]
	# Fresh presentation fallbacks reveal the room automatically. Preserve the
	# complete incident explanation in its persistent Result panel and journal,
	# alongside the already-recorded cash/Heat consequences.
	if bool(route_risk.get("triggered", false)):
		var incident_message := str(route_risk.get("message", "")).strip_edges()
		if not incident_message.is_empty():
			message += " " + incident_message
	var total_bankroll_delta := -cost + risk_bankroll_delta
	var total_suspicion_delta := suspicion_delta + risk_suspicion_delta
	var story_entry := {
		"type": "travel",
		"id": target_id,
		"route_id": target_id,
		"from_environment_id": str(previous_environment.get("id", "")),
		"from_environment_name": str(previous_environment.get("display_name", "")),
		"from_world_node_id": str(previous_environment.get("world_node_id", previous_environment.get("archetype_id", ""))),
		"to_archetype_id": target_id,
		"to_environment_id": str(destination_environment.get("id", "")),
		"to_environment_name": destination_name,
		"to_world_node_id": str(destination_environment.get("world_node_id", destination_environment.get("archetype_id", target_id))),
		"departed_game_clock_minutes": maxi(0, int(route.get("departed_game_clock_minutes", game_clock_minutes - travel_minutes))),
		"arrived_game_clock_minutes": maxi(0, int(route.get("arrived_game_clock_minutes", game_clock_minutes))),
		"bankroll_delta": total_bankroll_delta,
		"route_cost": cost,
		"travel_minutes": travel_minutes,
		"force_walk_fallback": bool(route.get("force_walk_fallback", false)),
		"suspicion_delta": total_suspicion_delta,
		"route_suspicion_delta": suspicion_delta,
		"travel_distance": str(travel_decay.get("distance", route_status.get("distance", ""))),
		"travel_method_kind": travel_method_kind,
		"travel_method": travel_method,
		"risk_decay": risk_decay,
		"risk_cooled": cooled,
		"route_risk": route_risk.duplicate(true),
		"drunk_delta": drunk_delta,
		"drunk_after": int(travel_decay.get("drunk_after", drunk_level)),
		"message": message,
	}
	var story_entries: Array = [story_entry]
	if bool(route_risk.get("triggered", false)):
		var risk_message := str(route_risk.get("message", "The route risk catches you."))
		story_entries.append({
			"type": "travel_risk_event",
			"id": str(route_risk.get("id", "travel_risk")),
			"route_id": target_id,
			"label": str(route_risk.get("label", "Route risk")),
			"roll": int(route_risk.get("roll", 0)),
			"chance_percent": int(route_risk.get("chance_percent", 0)),
			"bankroll_delta": risk_bankroll_delta,
			"suspicion_delta": risk_suspicion_delta,
			"message": risk_message,
		})
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = total_bankroll_delta
	deltas["suspicion_delta"] = total_suspicion_delta
	deltas["story_log"] = story_entries
	deltas["messages"] = [message]
	var built := GameModule.build_action_result({
		"ok": true,
		"type": "travel",
		"source_id": target_id,
		"action_id": "confirm_travel",
		"action_kind": "travel",
		"environment_id": str(destination_environment.get("id", "")),
		"environment_archetype_id": target_id,
		"bankroll_delta": total_bankroll_delta,
		"suspicion_delta": total_suspicion_delta,
		"route_cost": cost,
		"travel_method_kind": travel_method_kind,
		"travel_method": travel_method,
		"route_risk": route_risk.duplicate(true),
		"deltas": deltas,
		"message": message,
	})
	# The shared builder intentionally normalizes to the canonical action-result
	# keys. Restore the travel receipt's exact departure price so public observers
	# can distinguish a real comp from a paid route without parsing display copy.
	built["route_cost"] = cost
	return built


static func world_map_snapshot(host: Variant) -> Dictionary:
	if host.run_state == null:
		return {}
	if host._is_meta_session():
		var meta_cache_key = "meta|%s|%s|%s" % [
			host.meta_session_location_id,
			host.selected_world_map_node_id,
			host._meta_archetype_id_for_location(host.META_LOCATION_HOME),
		]
		if host.world_map_snapshot_cache_key == meta_cache_key:
			return host.world_map_snapshot_cache.duplicate(true)
		var meta_snapshot = host._meta_world_map_snapshot()
		host.world_map_snapshot_cache_key = meta_cache_key
		host.world_map_snapshot_cache = meta_snapshot.duplicate(true)
		return meta_snapshot
	var topology_key: String = host._travel_base_cache_key()
	# Choosing a stop only changes the selected ID. Reuse the visibility,
	# hours, badges and route geometry for the same travel availability.
	var cache_key = "%s|availability:%d|heat:%d" % [topology_key, _travel_availability(host, topology_key)["revision"], host.run_state.suspicion_level()]
	var enriched: Dictionary
	if host.world_map_snapshot_cache_key == cache_key:
		enriched = host.world_map_snapshot_cache.duplicate(true)
	else:
		if host._world_map_topology_key != topology_key:
			host._world_map_topology_snapshot = host.generator.world_map_snapshot(host.run_state) \
				if host.generator != null else host.WorldMapScript.snapshot(host.run_state.world_map)
			host._world_map_topology_key = topology_key
		var snapshot: Dictionary = host._world_map_topology_snapshot.duplicate(false)
		snapshot["selected_node_id"] = ""
		enriched = host._enriched_world_map_snapshot(snapshot)
		host.world_map_snapshot_cache_key = cache_key
		host.world_map_snapshot_cache = enriched.duplicate(true)
	var selected := str(host.selected_world_map_node_id).strip_edges()
	enriched["selected_node_id"] = selected if selected in host._world_map_topology_snapshot.get("visible_node_ids", []) \
		and selected in enriched.get("visible_node_ids", []) else ""
	if enriched.has("city_seed"):
		enriched["clock_minute_of_day"] = host.run_state.game_minute_of_day()
		enriched["reduce_motion"] = host._reduce_motion_enabled()
	return enriched


static func enriched_world_map_snapshot(host: Variant, snapshot: Dictionary) -> Dictionary:
	if host.run_state == null or not host.run_state.has_world_map():
		return snapshot
	var enriched = snapshot.duplicate(true)
	enriched["city_seed"] = host.run_state.seed_value
	var current_id = host.run_state.current_world_node_id()
	var target_ids = host._travel_target_ids()
	var closing_walk_target_id = host._closing_time_walk_fallback_target_id()
	var travel_enabled_ids: Array = []
	var travel_disabled_ids: Array = []
	var travel_paths: Array = []
	var route_path_geometry: Array = []
	var displayed_lookup: Dictionary = {}
	var visible_node_ids: Array = []
	var courier_layer: Dictionary = host.run_state.delivery_map_layer() if host.run_state.has_method("delivery_map_layer") else {}
	var courier_targets_by_id: Dictionary = {}
	for courier_target_value in JsonCoerceScript._copy_array(courier_layer.get("targets", [])):
		if typeof(courier_target_value) != TYPE_DICTIONARY:
			continue
		var courier_target: Dictionary = courier_target_value
		var courier_node_id := str(courier_target.get("node_id", "")).strip_edges()
		if not courier_node_id.is_empty():
			courier_targets_by_id[courier_node_id] = courier_target
	var sweep_marker: Dictionary = host.run_state.sweep_map_marker() if host.run_state.has_method("sweep_map_marker") else {}
	var sweep_marker_node_id := str(sweep_marker.get("node_id", "")).strip_edges()
	var nodes: Array = []
	var source_nodes_by_id: Dictionary = {}
	for source_node_value in JsonCoerceScript._copy_array(enriched.get("nodes", [])):
		if typeof(source_node_value) != TYPE_DICTIONARY:
			continue
		var source_node: Dictionary = source_node_value
		var source_node_id := str(source_node.get("id", "")).strip_edges()
		if not source_node_id.is_empty():
			source_nodes_by_id[source_node_id] = source_node.duplicate(true)
	for node_value in JsonCoerceScript._copy_array(enriched.get("nodes", [])):
		if typeof(node_value) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = (node_value as Dictionary).duplicate(true)
		var node_id = str(node.get("id", "")).strip_edges()
		var is_current = node_id == current_id
		var is_target = target_ids.has(node_id)
		var route = host._world_route_for_target(node_id) if is_target and not is_current else {}
		var status = host.run_state.travel_route_status(route) if not route.is_empty() else {}
		var route_hidden = bool(status.get("hidden", false))
		var route_locked = bool(status.get("locked", false))
		var closing_walk_choice: Dictionary = {}
		if is_target and not is_current and not route_hidden and not route_locked and node_id == closing_walk_target_id:
			var choice: Dictionary = host._travel_choice(node_id, target_ids)
			if bool(choice.get("force_walk_fallback", false)):
				closing_walk_choice = choice
				route = JsonCoerceScript._copy_dict(choice.get("route", {}))
		var enabled = is_target and not is_current and not route.is_empty() and not route_hidden and bool(status.get("available", true))
		var visible_travel_target = is_target and not is_current and not route_hidden
		var open_status_text = ""
		var open_now = true
		var closing_soon = false
		if visible_travel_target:
			if not closing_walk_choice.is_empty():
				open_status_text = str(closing_walk_choice.get("open_status_text", ""))
				open_now = bool(closing_walk_choice.get("open_now", true))
				closing_soon = bool(closing_walk_choice.get("closing_soon", false))
				enabled = bool(closing_walk_choice.get("enabled", false))
			else:
				var node_archetype = host._environment_archetype(node_id)
				var arrival_minute = host._arrival_minute_for_route(route, false)
				var open_status = host._environment_open_status_at(node_archetype, arrival_minute)
				open_status_text = host.TutorialFlowScript.environment_status_text(host.run_state, node_archetype, arrival_minute)
				open_now = bool(open_status.get("open", true))
				closing_soon = bool(open_status.get("closing_soon", false))
				if not open_now and not bool(status.get("venue_hours_override", false)):
					enabled = false
		if not host._world_map_node_should_render(node, is_current, visible_travel_target and not route_locked) and node_id != sweep_marker_node_id and not courier_targets_by_id.has(node_id):
			continue
		node["current"] = is_current
		if courier_targets_by_id.has(node_id):
			var courier_target: Dictionary = courier_targets_by_id.get(node_id, {})
			node["delivery_target"] = true
			node["delivery_target_status"] = str(courier_target.get("status", "pending"))
			node["delivery_deadline_remaining"] = int(courier_layer.get("deadline_remaining", 0))
			node["delivery_marker_label"] = "DONE" if str(courier_target.get("status", "pending")) == "delivered" else "DROP" if str(courier_layer.get("deadline_kind", "actions")) == "clock" else "DROP · %d" % int(courier_layer.get("deadline_remaining", 0))
		node["travel_target"] = visible_travel_target
		node["travel_enabled"] = enabled
		node["travel_disabled_reason"] = ""
		if visible_travel_target:
			node["locked"] = route_locked
			if route_locked:
				node["travel_disabled_reason"] = str(status.get("disabled_reason", "Route locked. Check the lead, the clock, or another stop."))
				node["attribute_badges"] = []
				travel_disabled_ids.append(node_id)
				var locked_route_path = JsonCoerceScript._raw_string_array(route.get("world_path", []))
				if locked_route_path.size() >= 2:
					travel_paths.append({
						"target_id": node_id,
						"path": locked_route_path,
						"enabled": false,
					})
					_append_route_path_geometry(route_path_geometry, source_nodes_by_id, node_id, locked_route_path, false)
				nodes.append(node)
				displayed_lookup[node_id] = true
				visible_node_ids.append(node_id)
				continue
			var route_choice: Dictionary = closing_walk_choice if not closing_walk_choice.is_empty() else {"route": route, "distance": str(status.get("distance", route.get("distance", "near")))}
			node["city_method"] = host._world_map_travel_method_kind(route_choice)
			node["travel_method"] = host.WorldMapScript.travel_method_label(node["city_method"])
			node["distance"] = str(status.get("distance", route.get("distance", "")))
			node["distance_blocks"] = int(route.get("distance_blocks", 0))
			node["cost"] = int(closing_walk_choice.get("cost", status.get("cost", route.get("cost", 0))))
			node["risk"] = str(status.get("risk", route.get("risk", "")))
			node["risk_decay"] = int(status.get("risk_decay", route.get("risk_decay", 0)))
			node["risk_event"] = JsonCoerceScript._copy_dict(status.get("risk_event", {}))
			node["open_status_text"] = open_status_text
			node["open_now"] = open_now
			node["closing_soon"] = closing_soon
			node["attribute_badges"] = host.AttributeBadgesScript.for_route({
				"cost": int(node.get("cost", 0)),
				"risk": str(node.get("risk", "")),
				"distance": str(node.get("distance", "")),
				"risk_decay": int(node.get("risk_decay", 0)),
				"risk_event": JsonCoerceScript._copy_dict(node.get("risk_event", {})),
			}, JsonCoerceScript._copy_dict(node.get("risk_event", {})))
			if enabled:
				travel_enabled_ids.append(node_id)
			else:
				var disabled_reason = str(status.get("disabled_reason", "Route closed. Check hours or pick another stop."))
				if not open_now and not open_status_text.is_empty():
					disabled_reason = open_status_text
				node["travel_disabled_reason"] = disabled_reason
				travel_disabled_ids.append(node_id)
			var route_path = JsonCoerceScript._raw_string_array(route.get("world_path", []))
			if route_path.size() >= 2:
				travel_paths.append({
					"target_id": node_id,
					"path": route_path,
					"enabled": enabled,
				})
				_append_route_path_geometry(route_path_geometry, source_nodes_by_id, node_id, route_path, enabled)
		elif not is_current:
			node["travel_disabled_reason"] = "Not on the route list from here right now."
		nodes.append(node)
		displayed_lookup[node_id] = true
		visible_node_ids.append(node_id)
	var visible_edges: Array = []
	for edge_value in JsonCoerceScript._copy_array(enriched.get("edges", [])):
		if typeof(edge_value) != TYPE_DICTIONARY:
			continue
		var edge: Dictionary = edge_value
		if displayed_lookup.has(str(edge.get("a", ""))) and displayed_lookup.has(str(edge.get("b", ""))):
			visible_edges.append(edge.duplicate(true))
	var visible_path: Array = []
	for path_node_id_value in JsonCoerceScript._raw_string_array(enriched.get("visited_path", [])):
		var path_node_id = str(path_node_id_value)
		if displayed_lookup.has(path_node_id):
			visible_path.append(path_node_id)
	var focus_node_ids: Array = []
	if displayed_lookup.has(current_id):
		focus_node_ids.append(current_id)
	for enabled_id_value in travel_enabled_ids:
		var enabled_id = str(enabled_id_value)
		if displayed_lookup.has(enabled_id) and not focus_node_ids.has(enabled_id):
			focus_node_ids.append(enabled_id)
	for courier_node_id_value in courier_targets_by_id.keys():
		var courier_node_id := str(courier_node_id_value)
		if displayed_lookup.has(courier_node_id) and not focus_node_ids.has(courier_node_id):
			focus_node_ids.append(courier_node_id)
	if not displayed_lookup.has(str(enriched.get("selected_node_id", ""))):
		enriched["selected_node_id"] = ""
	enriched["visible_node_ids"] = visible_node_ids
	enriched["nodes"] = nodes
	enriched["edges"] = visible_edges
	enriched["visited_path"] = visible_path
	enriched["travel_target_ids"] = target_ids
	enriched["travel_enabled_node_ids"] = travel_enabled_ids
	enriched["travel_disabled_node_ids"] = travel_disabled_ids
	enriched["travel_paths"] = travel_paths
	enriched["route_path_geometry"] = route_path_geometry
	enriched["map_focus_node_ids"] = focus_node_ids
	enriched["sweep_marker"] = sweep_marker
	if not courier_layer.is_empty():
		enriched["courier_layer"] = courier_layer
	if str(enriched.get("background_path", "")).strip_edges().is_empty():
		enriched["background_path"] = host.WorldMapScript.MAP_BACKGROUND_PATH
	return enriched


static func _append_route_path_geometry(result: Array, nodes_by_id: Dictionary, target_id: String, path: Array, enabled: bool) -> void:
	var points: Array = []
	for node_id_value in path:
		var node_id := str(node_id_value).strip_edges()
		if node_id.is_empty() or not nodes_by_id.has(node_id):
			continue
		var node: Dictionary = nodes_by_id.get(node_id, {})
		var position: Dictionary = node.get("position", {}) if typeof(node.get("position", {})) == TYPE_DICTIONARY else {}
		points.append({
			"id": node_id,
			"x": clampf(float(position.get("x", 0.5)), 0.0, 1.0),
			"y": clampf(float(position.get("y", 0.5)), 0.0, 1.0),
		})
	if points.size() >= 2:
		result.append({
			"target_id": target_id,
			"path": path.duplicate(true),
			"points": points,
			"enabled": enabled,
		})


static func world_map_node_should_render(host: Variant, node: Dictionary, is_current: bool, is_available_target: bool) -> bool:
	if is_current or is_available_target:
		return true
	# Discovery and scouting may mark a stop as seen before the player can use it.
	# Keep that progression state private until the stop is travelable or visited.
	var state = str(node.get("state", host.WorldMapScript.STATE_HIDDEN)).strip_edges().to_lower()
	return state == host.WorldMapScript.STATE_VISITED


static func _world_route_path_query(host: Variant, source_id: String) -> Dictionary:
	var map: Dictionary = host.run_state.world_map if host.run_state != null else {}
	var revision := int(map.get("revision", 0))
	var map_changed: bool = not is_same(host.world_route_cache_map, map) and (not map.is_empty() or not host.world_route_cache_map.is_empty())
	if host.world_route_cache_library != host.library or map_changed \
			or host.world_route_cache_revision != revision or host.world_route_path_query.get("source_node_id", "") != source_id:
		host.world_route_cache_map = map
		host.world_route_cache_library = host.library
		host.world_route_cache_revision = revision
		host.world_route_cache = {}
		host.world_route_path_query = host.WorldMapScript.prepare_path_query(map, source_id, true) if not map.is_empty() else {}
	return host.world_route_path_query


static func world_route_for_target(host: Variant, target_id: String) -> Dictionary:
	return _world_route_readonly(host, target_id).duplicate(true)


static func _world_route_readonly(host: Variant, target_id: String) -> Dictionary:
	var has_map: bool = host.run_state != null and host.generator != null and host.run_state.has_world_map()
	var source_id: String = host.run_state.current_world_node_id() if has_map else ""
	var path_query := _world_route_path_query(host, source_id)
	if host.world_route_cache.has(target_id):
		var cached_route: Dictionary = host.world_route_cache[target_id]
		return cached_route
	var route: Dictionary = host.generator.world_route_for_target_prepared(host.run_state, target_id, path_query) \
		if has_map else host.library.route(target_id) if host.library != null else {}
	host.world_route_cache[target_id] = route
	return route


static func travel_choice_view_list(host: Variant) -> Array:
	if host.run_state == null:
		return []
	var topology_key: String = host._travel_base_cache_key()
	var availability := _travel_availability(host, topology_key)
	var cache_key = "%s|selected:%s|availability:%d|heat:%d|scout:%d|day:%d" % [topology_key, host.selected_travel_target_id, availability["revision"], host.run_state.suspicion_level(), host.run_state.travel_scouting_level(), host.run_state.game_day()]
	if host.travel_choice_cache_key == cache_key:
		_refresh_travel_choice_countdowns(host)
		# View-model consumers are read-only and downstream snapshots transfer these
		# rows without mutation. Deep-copying all route/world-path dictionaries on
		# every HUD query made even a cache hit scale with the map size.
		return host.travel_choice_cache
	var ids = host._travel_target_ids()
	var choices: Array = []
	for target_id in ids:
		var choice = host._travel_choice(target_id, ids)
		if choice.is_empty():
			continue
		choice["selected"] = target_id == host.selected_travel_target_id
		choices.append(choice)
	choices = decision_frame_choices(choices)
	host.travel_choice_cache_key = cache_key
	host.travel_choice_cache = choices
	host._travel_choice_projection_clock = host.run_state.game_clock_minutes
	return choices


static func _refresh_travel_choice_countdowns(host: Variant) -> void:
	if host._travel_choice_projection_clock == host.run_state.game_clock_minutes:
		return
	var rows: Array = host.travel_choice_cache.duplicate()
	for index in range(rows.size()):
		var old: Dictionary = rows[index]
		if not old.has("arrival_minute"):
			continue
		var row := old.duplicate(false)
		var minute := posmod(host.run_state.game_minute_of_day() + int(row["travel_minutes"]), EnvironmentHours.MINUTES_PER_DAY)
		row["arrival_minute"] = minute
		row["open_status"] = host._environment_open_status_at(host._environment_archetype(str(row["id"])), minute)
		rows[index] = row
	host.travel_choice_cache = rows
	host._travel_choice_projection_clock = host.run_state.game_clock_minutes


static func travel_choice(host: Variant, target_id: String, known_target_ids: Array = []) -> Dictionary:
	if host._is_meta_session():
		return host._meta_travel_choice(target_id)
	var target_ids = known_target_ids if not known_target_ids.is_empty() else host._travel_target_ids()
	if target_id.is_empty() or not target_ids.has(target_id):
		return {}
	var local_door_choice = host._local_parent_home_door_travel_choice(target_id)
	if not local_door_choice.is_empty():
		return local_door_choice
	var route = host._world_route_for_target(target_id)
	var archetype = host._environment_archetype(target_id)
	var forced_walk_target = host._closing_time_walk_fallback_target_id() if host._closing_time_blocks_environment_actions() else ""
	var forced_walk = not forced_walk_target.is_empty() and forced_walk_target == target_id
	if forced_walk:
		route = route.duplicate(true)
		route["cost"] = 0
		route["base_cost"] = 0
		route["travel_method"] = "Walk"
		route["method"] = "Walk"
	var label = str(route.get("label", archetype.get("display_name", "")))
	if label.is_empty():
		label = host._travel_label_from_archetype(archetype, target_id)
	var choice = {
		"id": target_id,
		"label": label,
		"kind": str(archetype.get("kind", "")),
		"tier": int(archetype.get("tier", 1)),
		"description": str(route.get("description", "")),
		"route": route.duplicate(true),
		"decision": JsonCoerceScript._copy_dict(route.get("decision", {})),
	}
	if route.has("cost"):
		choice["cost"] = int(route.get("cost", 0))
	if route.has("risk"):
		choice["risk"] = str(route.get("risk", ""))
	if route.has("suspicion_delta"):
		choice["suspicion_delta"] = int(route.get("suspicion_delta", 0))
	if route.has("distance"):
		choice["distance"] = str(route.get("distance", ""))
	if route.has("distance_blocks"):
		choice["distance_blocks"] = int(route.get("distance_blocks", 0))
	if route.has("world_edge_id"):
		choice["world_edge_id"] = str(route.get("world_edge_id", ""))
	if route.has("risk_decay"):
		choice["risk_decay"] = int(route.get("risk_decay", 0))
	if route.has("condition_text"):
		choice["condition_text"] = str(route.get("condition_text", ""))
	var status = host.run_state.travel_route_status(route)
	var arrival_minute = host._arrival_minute_for_route(route, forced_walk)
	var open_status = host._environment_open_status_at(archetype, arrival_minute)
	choice["open_status"] = open_status.duplicate(true)
	choice["open_status_text"] = host.TutorialFlowScript.environment_status_text(host.run_state, archetype, arrival_minute)
	choice["open_now"] = bool(open_status.get("open", true))
	choice["closing_soon"] = bool(open_status.get("closing_soon", false))
	choice["arrival_minute"] = arrival_minute
	choice["travel_minutes"] = host._travel_clock_minutes_for_route(route, forced_walk)
	choice["force_walk_fallback"] = forced_walk
	if bool(status.get("hidden", false)):
		return {}
	if bool(status.get("locked", false)):
		var locked_reason = str(status.get("disabled_reason", route.get("condition_text", "This route is locked for now."))).strip_edges()
		if locked_reason.is_empty():
			locked_reason = "This route is locked for now."
		choice["distance"] = str(status.get("distance", choice.get("distance", route.get("distance", "near"))))
		choice["distance_blocks"] = int(route.get("distance_blocks", choice.get("distance_blocks", 0)))
		choice["cost"] = int(status.get("cost", choice.get("cost", route.get("cost", 0))))
		choice["risk_decay"] = int(status.get("risk_decay", route.get("risk_decay", 0)))
		choice["risk_event"] = JsonCoerceScript._copy_dict(status.get("risk_event", {}))
		choice["condition_text"] = locked_reason
		choice["unlock_summary"] = str(status.get("unlock_summary", locked_reason))
		choice["enabled"] = false
		choice["disabled_reason"] = locked_reason
		choice["locked"] = true
		choice["attribute_badges"] = []
		return choice
	choice["distance"] = str(status.get("distance", choice.get("distance", "")))
	# The status is authoritative for contextual fares such as
	# free_from_archetypes. Keeping the authored/generated fare here made a
	# genuinely free route display and badge itself as paid.
	choice["cost"] = int(status.get("cost", choice.get("cost", route.get("cost", 0))))
	choice["risk_decay"] = int(status.get("risk_decay", choice.get("risk_decay", 0)))
	choice["risk_text"] = str(status.get("risk_text", ""))
	choice["risk_event"] = JsonCoerceScript._copy_dict(status.get("risk_event", {}))
	choice["unlock_conditions"] = JsonCoerceScript._copy_array(status.get("unlock_conditions", []))
	choice["unlock_summary"] = str(status.get("unlock_summary", ""))
	if status.has("availability_turn"):
		choice["availability_turn"] = int(status.get("availability_turn", 0))
	if status.has("travel_lock_remaining"):
		choice["travel_lock_remaining"] = int(status.get("travel_lock_remaining", 0))
	var full_preview = host._travel_full_preview_enabled_for(target_id)
	var preview_environment = {}
	if full_preview and host.generator != null:
		# target_id was checked against the authoritative travel target list above.
		preview_environment = host.generator.preview_environment(host.run_state, target_id, true)
	var preview = host.run_state.travel_route_preview(route, archetype, preview_environment, full_preview)
	choice["preview"] = preview
	choice["preview_level"] = str(preview.get("level", "partial"))
	choice["preview_lines"] = JsonCoerceScript._copy_array(preview.get("lines", []))
	var enabled = bool(status.get("available", true))
	var disabled_reason = str(status.get("disabled_reason", ""))
	if not bool(open_status.get("open", true)) and not bool(status.get("venue_hours_override", false)):
		enabled = false
		disabled_reason = str(open_status.get("disabled_reason", "Closed."))
	if forced_walk:
		enabled = true
		disabled_reason = ""
		choice["cost"] = 0
		choice["travel_method"] = "Walk"
	if not enabled and disabled_reason.strip_edges().is_empty():
		disabled_reason = str(choice.get("condition_text", ""))
	if not enabled and disabled_reason.strip_edges().is_empty():
		disabled_reason = "This route is locked for now."
	choice["enabled"] = enabled
	choice["disabled_reason"] = disabled_reason
	if enabled and archetype.get("id", target_id) == "small_underground_casino" and int(choice.cost) > 0:
		var hint := "Trading at the Punchline? Earn $%d above what you paid to cover this fare." % int(choice.cost)
		choice["scratch_fare_hint"] = hint
		choice.preview_lines.push_front(hint)
	choice["attribute_badges"] = host.AttributeBadgesScript.for_route(choice, JsonCoerceScript._copy_dict(choice.get("risk_event", {})))
	return choice


static func decision_frame_choices(source_choices: Array) -> Array:
	var choices := source_choices.duplicate(true)
	for choice_index in range(choices.size()):
		if typeof(choices[choice_index]) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choices[choice_index]
		var decision: Dictionary = choice.get("decision", {}) if typeof(choice.get("decision", {})) == TYPE_DICTIONARY else {}
		var offer := str(decision.get("offer", choice.get("description", ""))).strip_edges()
		var commitment_parts: Array = []
		commitment_parts.append("%d min" % maxi(0, int(choice.get("travel_minutes", 0))))
		commitment_parts.append("$%d" % maxi(0, int(choice.get("cost", 0))))
		var heat_delta := int(choice.get("suspicion_delta", 0))
		if heat_delta != 0:
			commitment_parts.append("heat %+d" % heat_delta)
		var risk := str(choice.get("risk", "")).strip_edges()
		if not risk.is_empty():
			commitment_parts.append("%s risk" % risk)
		var forfeit_parts: Array = []
		for other_index in range(choices.size()):
			if other_index == choice_index or typeof(choices[other_index]) != TYPE_DICTIONARY:
				continue
			var other: Dictionary = choices[other_index]
			if not bool(other.get("enabled", true)):
				continue
			var other_decision: Dictionary = other.get("decision", {}) if typeof(other.get("decision", {})) == TYPE_DICTIONARY else {}
			var other_offer := str(other_decision.get("offer", other.get("description", ""))).strip_edges()
			if other_offer.is_empty():
				continue
			forfeit_parts.append("%s - %s" % [str(other.get("label", other.get("id", "Route"))), other_offer])
			if forfeit_parts.size() >= 2:
				break
		if forfeit_parts.is_empty():
			var authored_forfeit := str(decision.get("tradeoff", "another route's opening")).strip_edges()
			forfeit_parts.append(authored_forfeit)
		var decision_lines: Array = [
			"Offers: %s" % offer,
			"Commits: %s" % " · ".join(commitment_parts),
			"Forfeits now: %s" % "; ".join(forfeit_parts),
		]
		choice["decision_offer"] = offer
		choice["decision_commitment"] = str(decision_lines[1])
		choice["decision_forfeit"] = str(decision_lines[2])
		choice["decision_lines"] = decision_lines
		var preview_lines: Array = choice.get("preview_lines", []) if typeof(choice.get("preview_lines", [])) == TYPE_ARRAY else []
		choice["preview_lines"] = decision_lines + preview_lines
		choices[choice_index] = choice
	return choices


static func travel_target_ids(host: Variant) -> Array:
	if host.run_state == null:
		return []
	if host._is_meta_session():
		return host._meta_travel_target_ids()
	var topology_key: String = host._travel_base_cache_key()
	var availability := _travel_availability(host, topology_key)
	var cache_key := "%s|eligibility:%d" % [topology_key, availability["target_revision"]]
	if host.travel_target_ids_cache_key == cache_key:
		return host.travel_target_ids_cache.duplicate()
	var result: Array = []
	var option_bonus: int = host.run_state.travel_option_bonus()
	var new_target_limit: int = host.WorldMapScript.TRAVEL_NEW_TARGET_LIMIT + option_bonus
	var total_target_limit: int = host.WorldMapScript.TRAVEL_TOTAL_TARGET_LIMIT + option_bonus
	if host.run_state.has_world_map():
		var source_id = host.run_state.current_world_node_id()
		result = host.WorldMapScript.travel_target_ids(host.run_state.world_map, source_id, new_target_limit, total_target_limit, availability["enabled"])
	else:
		for source in [
			host.run_state.current_environment.get("next_archetypes", []),
			host.run_state.current_environment.get("travel_hooks", []),
		]:
			for target_id in JsonCoerceScript._raw_string_array(source):
				if not result.has(target_id):
					result.append(target_id)
	var flags: Dictionary = host.run_state.current_environment.get("local_narrative_flags", {}) if typeof(host.run_state.current_environment.get("local_narrative_flags", {})) == TYPE_DICTIONARY else {}
	for local_target_id in JsonCoerceScript._raw_string_array(flags.get("casino_room_targets", [])):
		if not result.has(local_target_id):
			result.append(local_target_id)
	result = host.TutorialFlowScript.travel_target_ids(host.run_state, result)
	result = _retain_delivery_next_hops(host, result, total_target_limit)
	# The closing exit can be outside the ordinary presentation cap.
	var closing_walk_target_id = host._closing_time_walk_fallback_target_id()
	if not closing_walk_target_id.is_empty() and not result.has(closing_walk_target_id):
		result.append(closing_walk_target_id)
	result = _remove_hidden_world_targets(host, result)
	host.travel_target_ids_cache_key = cache_key
	host.travel_target_ids_cache = result.duplicate()
	return result


static func _remove_hidden_world_targets(host: Variant, target_ids: Array) -> Array:
	# Local room doors do not have a world route. Every world target, however,
	# must pass the same visibility gate used by travel_choice(); otherwise the
	# public target list can advertise a choice that the view model omits.
	var result: Array = []
	for target_id_value in target_ids:
		var target_id := str(target_id_value).strip_edges()
		if target_id.is_empty() or result.has(target_id):
			continue
		if not host._local_parent_home_door_travel_choice(target_id).is_empty():
			result.append(target_id)
			continue
		var route: Dictionary = host._world_route_for_target(target_id)
		if route.is_empty() or bool(host.run_state.travel_route_status(route).get("hidden", false)):
			continue
		result.append(target_id)
	return result


static func _retain_delivery_next_hops(host: Variant, ordinary_target_ids: Array, total_target_limit: int) -> Array:
	# Delivery runs still use ordinary map choices and route execution. Keep
	# real handoff hops visible, and prioritize recovering stashed cargo before
	# recipients that cannot take it while it is elsewhere.
	var result := ordinary_target_ids.duplicate()
	if not host.run_state.has_world_map() or not host.run_state.has_method("delivery_has_active_run") \
			or not host.run_state.delivery_has_active_run():
		return result
	var delivery: Dictionary = host.run_state.delivery_snapshot()
	var target_values: Variant = delivery.get("targets", [])
	if typeof(target_values) != TYPE_ARRAY:
		return result
	var source_id: String = host.run_state.current_world_node_id()
	var required_next_hops: Array = []
	var recovery_next_hop := ""
	var physical_value: Variant = delivery.get("physical", {})
	if typeof(physical_value) == TYPE_DICTIONARY:
		var physical: Dictionary = physical_value
		var cargo_node_id := str(physical.get("cargo_node_id", "")).strip_edges()
		if str(physical.get("cargo_state", "")) == "stashed" and not cargo_node_id.is_empty() and cargo_node_id != source_id:
			var recovery_path: Array = host.WorldMapScript.path_between(host.run_state.world_map, source_id, cargo_node_id, true)
			if recovery_path.size() >= 2:
				var candidate_hop := str(recovery_path[1]).strip_edges()
				var recovery_route: Dictionary = host._world_route_for_target(candidate_hop)
				if not candidate_hop.is_empty() and not recovery_route.is_empty() \
						and not bool(host.run_state.travel_route_status(recovery_route).get("hidden", false)):
					recovery_next_hop = candidate_hop
					required_next_hops.append(recovery_next_hop)
	for target_value in target_values as Array:
		if typeof(target_value) != TYPE_DICTIONARY:
			continue
		var target: Dictionary = target_value
		if str(target.get("status", "pending")) != "pending":
			continue
		var target_id := str(target.get("node_id", "")).strip_edges()
		var path: Array = host.WorldMapScript.path_between(host.run_state.world_map, source_id, target_id, true)
		if path.size() < 2:
			continue
		var next_hop := str(path[1]).strip_edges()
		if not next_hop.is_empty() and not required_next_hops.has(next_hop):
			required_next_hops.append(next_hop)
	# More recipients than cards must not protect every existing card against
	# the recovery hop. Only this stashed-away case changes their priority.
	if not recovery_next_hop.is_empty() and required_next_hops.size() > maxi(0, total_target_limit):
		required_next_hops = required_next_hops.slice(0, maxi(0, total_target_limit))
	for next_hop_value in required_next_hops:
		var next_hop := str(next_hop_value)
		if result.has(next_hop):
			continue
		if result.size() < total_target_limit:
			result.append(next_hop)
			continue
		for replace_index in range(result.size() - 1, -1, -1):
			if required_next_hops.has(result[replace_index]):
				continue
			result[replace_index] = next_hop
			break
	return result


static func travel_base_cache_key(host: Variant) -> String:
	if host.run_state == null:
		return "no-run"
	# This key is evaluated throughout environment/HUD rendering. Reading the
	# authoritative scalar fields directly keeps the cache check O(1); helper
	# accessors and generic deep-copy helpers were measurable here once visited
	# rooms and inventory entries accumulated.
	var has_map: bool = not host.run_state.world_map.is_empty()
	var map_current_id: String = str(host.run_state.world_map.get("current_node_id", host.run_state.world_map.get("start_node_id", ""))).strip_edges() if has_map else ""
	var map_nodes_value: Variant = host.run_state.world_map.get("nodes", []) if has_map else []
	var map_visited_value: Variant = host.run_state.world_map.get("visited_path", []) if has_map else []
	var map_visited_count: int = (map_visited_value as Array).size() if typeof(map_visited_value) == TYPE_ARRAY else 0
	var map_node_count: int = (map_nodes_value as Array).size() if typeof(map_nodes_value) == TYPE_ARRAY else 0
	var map_revision: int = int(host.run_state.world_map.get("revision", 0)) if has_map else 0
	var closing_status: Dictionary = host.run_state.closing_time_state
	var flags: Dictionary = host.run_state.narrative_flags
	# Authored invitations and Rook's discount can change in place. Keep
	# availability distinct from path geometry and unrelated flag payloads.
	var access_stamp := "%d:%s:%s:%s:%d" % [
		flags.size(), str(flags.get("underground_tip")), str(flags.get("grand_casino_invite")),
		str(flags.get("crew_rook_ride_active")), int(flags.get("crew_rook_ride_discount_percent", 0)),
	]
	var tutorial_route_stage := ""
	if host.run_state.is_tutorial_run():
		tutorial_route_stage = "%s:%s:%s" % [
			str(host.run_state.current_environment.get("archetype_id", "")),
			str(bool(host.run_state.narrative_flags.get("underground_tip", false))),
			str(bool(host.run_state.narrative_flags.get("grand_casino_invite", false))),
		]
	var delivery_cache_key := ""
	if host.run_state.has_method("delivery_snapshot"):
		var delivery: Dictionary = host.run_state.delivery_snapshot()
		if not delivery.is_empty():
			var physical_value: Variant = delivery.get("physical", {})
			var physical: Dictionary = physical_value if typeof(physical_value) == TYPE_DICTIONARY else {}
			delivery_cache_key = "%s:%s:%d:%d:%s:%s:%s" % [
				str(delivery.get("run_id", "")),
				str(delivery.get("status", "")),
				int(delivery.get("deadline_remaining", 0)),
				int(delivery.get("delivered_count", 0)),
				str(delivery.get("handoff_pending_node_id", "")),
				str(physical.get("cargo_state", "")),
				str(physical.get("cargo_node_id", "")),
			]
	return "%d|%s|%s|%s|%d|%d|%d|%d|%d|%d|%s|%s|%s|%d|%s|%s|%s" % [
		host.run_state.get_instance_id(),
		host.run_state.seed_text,
		str(host.run_state.current_environment.get("id", "")),
		map_current_id,
		host.run_state.environment_travel_count(),
		map_visited_count,
		map_node_count,
		map_revision,
		host.run_state.current_travel_lock_remaining(),
		hash(host.run_state.unlocked_travel),
		access_stamp,
		str(host.run_state.current_environment.get("travel_lock_remaining", "")),
		str(closing_status.get("phase", "")),
		int(closing_status.get("grace_actions_remaining", 0)),
		tutorial_route_stage,
		delivery_cache_key,
		str(host.run_state.grand_casino_outward_travel_locked()),
	] + "|bonus:%d" % host.run_state.travel_option_bonus()


static func invalidate_travel_view_cache(host: Variant) -> void:
	host._world_map_topology_key = ""
	host._world_map_topology_snapshot = {}
	host._travel_availability_memo = {}
	host.travel_target_ids_cache_key = ""
	host.travel_target_ids_cache = []
	host.travel_choice_cache_key = ""
	host.travel_choice_cache = []
	host.world_route_cache_revision = -1
	host.world_route_cache_map = {}
	host.world_route_path_query = {}
	host.world_route_cache = {}
	host.world_map_snapshot_cache_key = ""
	host.world_map_snapshot_cache = {}
	host.world_map_canvas_snapshot_key = ""


static func _travel_availability(host: Variant, topology_key: String) -> Dictionary:
	var run: RunState = host.run_state
	var state_key := [topology_key, run.bankroll, run.game_clock_minutes, run.suspicion_level(),
		int(run.current_environment.get("turns", 0)), hash(run.narrative_flags), hash(run.crew_heist_state),
		run.town_state.action_index if run.town_state != null else 0]
	var previous: Dictionary = host._travel_availability_memo
	var old_key: Array = previous.get("state_key", [])
	if old_key == state_key:
		return previous
	if old_key.size() == state_key.size() and old_key[0] == topology_key and old_key.slice(2) == state_key.slice(2):
		var crosses_fare := false
		for row: Array in previous["rows"].values():
			var fare := int(row[0].get("cost", 0))
			if (int(old_key[1]) < fare) != (run.bankroll < fare):
				crosses_fare = true
				break
		if not crosses_fare:
			previous["state_key"] = state_key
			return previous
	var rows := {}
	var enabled: Array = []
	var visible: Array = []
	var source := run.current_world_node_id()
	var ids: Array = host.WorldMapScript.visible_node_ids(run.world_map) if run.has_world_map() else JsonCoerceScript._raw_string_array(run.current_environment.get("next_archetypes", [])) + JsonCoerceScript._raw_string_array(run.current_environment.get("travel_hooks", []))
	for local_id in run.current_environment.get("local_narrative_flags", {}).get("casino_room_targets", []):
		if not ids.has(local_id): ids.append(local_id)
	for target_id in ids:
		var id := str(target_id)
		if id == source:
			continue
		var route := _world_route_readonly(host, id)
		if route.is_empty():
			continue
		var status := run.travel_route_status(route)
		var archetype: Dictionary = host._environment_archetype(id)
		var hours: Dictionary = host._environment_open_status_at(archetype, host._arrival_minute_for_route(route, false))
		rows[id] = [status, hours.get("open", true), hours.get("closing_soon", false), EnvironmentHours.operating_cycle_id(archetype, run.game_clock_minutes)]
		if bool(status.get("hidden", false)):
			continue
		visible.append(id)
		if hours.get("open", true) and (status.get("available", true) or status.get("locked", false)):
			enabled.append(id)
	var revision := int(previous.get("revision", 0)) + int(rows != previous.get("rows", {}))
	var target_revision := int(previous.get("target_revision", 0)) + int(enabled != previous.get("enabled", []) or visible != previous.get("visible", []))
	host._travel_availability_memo = {"state_key": state_key, "rows": rows, "enabled": enabled,
		"visible": visible, "revision": revision, "target_revision": target_revision}
	return host._travel_availability_memo


static func enabled_world_route_ids(host: Variant, source_id: String) -> Array:
	var result: Array = []
	if host.run_state == null or not host.run_state.has_world_map():
		return result
	var clean_source_id = source_id.strip_edges()
	if clean_source_id.is_empty():
		clean_source_id = host.run_state.current_world_node_id()
	var path_query := _world_route_path_query(host, clean_source_id)
	for target_id_value in host.WorldMapScript.visible_node_ids(host.run_state.world_map):
		var target_id = str(target_id_value)
		if target_id == clean_source_id or not host.WorldMapScript.prepared_has_path(path_query, target_id):
			continue
		var route = host._world_route_for_target(target_id)
		if route.is_empty():
			continue
		var archetype = host._environment_archetype(target_id)
		if not host.TutorialFlowScript.environment_open_at(host.run_state, archetype, host._arrival_minute_for_route(route, false)):
			continue
		var status = host.run_state.travel_route_status(route)
		if not bool(status.get("hidden", false)) and (bool(status.get("available", true)) or bool(status.get("locked", false))):
			result.append(target_id)
	return result


static func current_environment_archetype(host: Variant) -> Dictionary:
	if host.run_state == null:
		return {}
	var archetype_id = str(host.run_state.current_environment.get("archetype_id", host.run_state.current_environment.get("world_node_id", ""))).strip_edges()
	return host._environment_archetype(archetype_id)


static func environment_open_status(host: Variant, archetype: Dictionary) -> Dictionary:
	if host.run_state == null:
		return EnvironmentHours.status_at(archetype, 0)
	return host.TutorialFlowScript.environment_open_status(host.run_state, archetype, host.run_state.game_minute_of_day())


static func environment_open_status_at(host: Variant, archetype: Dictionary, minute_of_day: int) -> Dictionary:
	return host.TutorialFlowScript.environment_open_status(host.run_state, archetype, minute_of_day)


static func travel_clock_minutes_for_route(host: Variant, route: Dictionary, force_walk: bool = false) -> int:
	var blocks = maxi(1, int(route.get("distance_blocks", 1)))
	var method = str(route.get("travel_method", route.get("method", ""))).strip_edges().to_lower()
	var per_block = host.WALK_CLOCK_MINUTES_PER_BLOCK if force_walk or method == "walk" else host.TRAVEL_CLOCK_MINUTES_PER_BLOCK
	return maxi(1, blocks * per_block)


static func arrival_minute_for_route(host: Variant, route: Dictionary, force_walk: bool = false) -> int:
	if host.run_state == null:
		return 0
	return (host.run_state.game_minute_of_day() + host._travel_clock_minutes_for_route(route, force_walk)) % EnvironmentHours.MINUTES_PER_DAY


static func environment_archetype(host: Variant, archetype_id: String) -> Dictionary:
	if host.library == null:
		return {}
	for archetype in host.library.environment_archetypes:
		if typeof(archetype) == TYPE_DICTIONARY and str((archetype as Dictionary).get("id", "")) == archetype_id:
			return (archetype as Dictionary).duplicate(true)
	return {}


static func travel_label_from_archetype(host: Variant, archetype: Dictionary, fallback_id: String) -> String:
	var nouns: Array = archetype.get("name_nouns", [])
	if not nouns.is_empty():
		return str(nouns[0])
	return fallback_id.replace("_", " ").capitalize()


static func travel_full_preview_enabled(host: Variant) -> bool:
	if host.run_state == null:
		return false
	return host.run_state.travel_scouting_level() > 0


static func travel_full_preview_enabled_for(host: Variant, target_id: String) -> bool:
	if host.run_state == null or not host.run_state.has_world_map():
		return false
	var node: Dictionary = host.WorldMapScript.node_metadata_by_id(host.run_state.world_map, target_id)
	var scouting_available: bool = bool(host._travel_full_preview_enabled()) or bool(node.get("scouted", false))
	if not scouting_available:
		return false
	if str(node.get("state", host.WorldMapScript.STATE_HIDDEN)) == host.WorldMapScript.STATE_VISITED:
		# Visited nodes already have a stored, exact preview and are cheap to include.
		return true
	# Exact scouting generates the not-yet-visited room so its games and stock
	# match arrival. Only do that work for the route the player is inspecting.
	# HUD/object snapshots also request the route list, but do not display these
	# details; generating every destination there made all late-run interactions
	# scale with the full accumulated save.
	var selected_target := target_id == str(host.selected_travel_target_id).strip_edges()
	var selected_map_node := target_id == str(host.selected_world_map_node_id).strip_edges()
	var map_visible: bool = host.world_map_overlay != null and bool(host.world_map_overlay.visible)
	return selected_target or (map_visible and selected_map_node)


static func travel_preview_summary(host: Variant, choice: Dictionary) -> String:
	var preview_lines = JsonCoerceScript._copy_array(choice.get("preview_lines", []))
	if preview_lines.is_empty():
		return ""
	var level = str(choice.get("preview_level", "partial"))
	var prefix = "Scout" if level == "full" else "Preview"
	var first_line = str(preview_lines[0]).strip_edges()
	if first_line.begins_with("Preview:"):
		first_line = first_line.substr("Preview:".length()).strip_edges()
	return "%s: %s" % [prefix, first_line]


static func travel_risk_summary(host: Variant, choice: Dictionary) -> String:
	var parts: Array = []
	var risk = str(choice.get("risk", ""))
	if not risk.is_empty():
		parts.append(risk)
	var distance = str(choice.get("distance", ""))
	if not distance.is_empty():
		parts.append("%s distance" % distance)
	var risk_decay = int(choice.get("risk_decay", 0))
	if risk_decay >= 70:
		parts.append("heat cools sharply")
	elif risk_decay > 0:
		parts.append("heat cools")
	var suspicion_delta = int(choice.get("suspicion_delta", 0))
	if suspicion_delta > 0:
		parts.append("heat +%d" % suspicion_delta)
	var risk_text = str(choice.get("risk_text", "")).strip_edges()
	if not risk_text.is_empty():
		parts.append(risk_text)
	var event_summary := travel_risk_event_summary(choice)
	if not event_summary.is_empty():
		parts.append(event_summary)
	return ", ".join(parts)


static func travel_risk_event_summary(choice: Dictionary) -> String:
	var risk_event = JsonCoerceScript._copy_dict(choice.get("risk_event", {}))
	if risk_event.is_empty():
		return ""
	var chance = int(risk_event.get("chance_percent", 0))
	var event_bits: Array = []
	var bankroll_delta = int(risk_event.get("bankroll_delta", 0))
	var event_heat = int(risk_event.get("suspicion_delta", 0))
	if bankroll_delta != 0:
		event_bits.append("%+d cash" % bankroll_delta)
	if event_heat > 0:
		event_bits.append("heat +%d" % event_heat)
	var label = str(risk_event.get("label", "Route event"))
	var consequence = ", ".join(event_bits)
	return "%s: %d%% chance%s" % [label, chance, ", " + consequence if not consequence.is_empty() else ""]


static func closing_time_walk_fallback_target_id(host: Variant) -> String:
	if host.run_state == null or not host.run_state.has_world_map() or not host._closing_time_blocks_environment_actions():
		return ""
	var current_id = host.run_state.current_world_node_id()
	var best_id = ""
	var best_score = 999999
	for target_id_value in host.WorldMapScript.visible_node_ids(host.run_state.world_map):
		var target_id = str(target_id_value).strip_edges()
		if target_id.is_empty() or target_id == current_id:
			continue
		var node: Dictionary = host.WorldMapScript.node_metadata_by_id(host.run_state.world_map, target_id)
		if str(node.get("state", host.WorldMapScript.STATE_HIDDEN)) != host.WorldMapScript.STATE_VISITED:
			continue
		var archetype = host._environment_archetype(target_id)
		var open_status = host._environment_open_status(archetype)
		var kind = str(archetype.get("kind", node.get("kind", ""))).strip_edges()
		if kind != "home" and not bool(open_status.get("always_open", false)):
			continue
		var route = host._world_route_for_target(target_id)
		if route.is_empty():
			continue
		var score = maxi(1, int(route.get("distance_blocks", 1)))
		if kind == "home":
			score -= 1000
		if best_id.is_empty() or score < best_score or (score == best_score and target_id < best_id):
			best_id = target_id
			best_score = score
	return best_id
