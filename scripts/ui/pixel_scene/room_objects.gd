extends RefCounted
## Compose room objects from snapshot records before animation or drawing.

const ItemIconArt := preload("res://scripts/ui/collection/item_icon_art.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/rooms/environment_placement.gd")
const EnvironmentObjectManifestScript := preload("res://scripts/core/rooms/environment_object_manifest.gd")
const BOARD_SIZE := VisualStyle.ENVIRONMENT_BOARD_SIZE
const DEFAULT_OBJECT_VISUAL_MIN_SIZE := Vector2(72.0, 48.0)
const SAL_SHELF_VISUAL_MIN_SIZE := Vector2(44.0, 44.0)


static func slot_frame_rect(rect: Rect2) -> Rect2:
	return Rect2(
		rect.position + Vector2(rect.size.x * 0.14, rect.size.y * 0.03),
		Vector2(rect.size.x * 0.72, rect.size.y * 0.92)
	)


static func from_snapshot(snapshot: Dictionary, in_interior: bool) -> Array:
	var interactable_objects: Array = snapshot.get("interactable_objects", [])
	var objects: Array = []
	if snapshot.has("interactable_objects"):
		objects = _objects_from_interactable_records(interactable_objects, in_interior)
		objects.sort_custom(_sort_composed_scene_objects)
		return objects
	var games := JsonCoerceScript._raw_string_array(snapshot.get("game_ids", []))
	for index in range(games.size()):
		objects.append({
			"id": "game:%s" % games[index],
			"type": "game",
			"position": Vector2(0.28 + float(index % 3) * 0.18, 0.56 + float(index / 3) * 0.13),
			"size": Vector2(118, 72),
		})
	var events := JsonCoerceScript._raw_string_array(snapshot.get("event_ids", []))
	for index in range(events.size()):
		objects.append({
			"id": "event:%s" % events[index],
			"type": "event",
			"position": Vector2(0.68 + float(index % 2) * 0.12, 0.42 + float(index / 2) * 0.14),
			"size": Vector2(100, 64),
		})
	var offers: Array = snapshot.get("item_offers", [])
	for index in range(offers.size()):
		if typeof(offers[index]) != TYPE_DICTIONARY:
			continue
		var offer: Dictionary = offers[index]
		var item_id := str(offer.get("id", "item_%d" % index))
		objects.append({
			"id": "item:%s" % item_id,
			"type": "item",
			"label": str(offer.get("display_name", item_id)),
			"surface": "counter",
			"asset_path": str(offer.get("asset_path", "")),
			"icon_key": str(offer.get("icon_key", item_id)),
			"position": Vector2(0.30 + float(index % 4) * 0.12, 0.76),
			"size": Vector2(90, 54),
		})
	var travel_targets := JsonCoerceScript._raw_string_array(snapshot.get("next_archetypes", []))
	if travel_targets.is_empty():
		travel_targets = JsonCoerceScript._raw_string_array(snapshot.get("travel_hooks", []))
	if not travel_targets.is_empty():
		objects.append({
			"id": "travel:leave",
			"type": "travel",
			"label": "Leave",
			"prop": "door",
			"position": Vector2(0.78, 0.64),
			"size": Vector2(118, 64),
		})
	var ids: Dictionary = {}
	for object_value in objects:
		if typeof(object_value) == TYPE_DICTIONARY:
			ids[str((object_value as Dictionary).get("id", ""))] = true
	var render_snapshot_value: Variant = snapshot.get("scenario_render_snapshot", {})
	var render_snapshot: Dictionary = render_snapshot_value as Dictionary if typeof(render_snapshot_value) == TYPE_DICTIONARY else {}
	if not EnvironmentObjectManifestScript.has_causal_scenario_renderer_snapshot(snapshot):
		objects.sort_custom(_sort_composed_scene_objects)
		return objects
	for visual_value in array_view(render_snapshot.get("visual_objects", [])):
		if typeof(visual_value) != TYPE_DICTIONARY:
			continue
		var visual := visual_value as Dictionary
		var object_id := str(visual.get("object_id", ""))
		if object_id.is_empty() or object_id == "home_tickets:wall" or ids.has(object_id) or not bool(visual.get("visible", true)):
			continue
		objects.append_array(_objects_from_interactable_records([visual], in_interior))
		ids[object_id] = true
	objects.sort_custom(_sort_composed_scene_objects)
	return objects


static func _objects_from_interactable_records(records: Array, in_interior: bool) -> Array:
	var objects: Array = []
	var rendered_slot_holders: Dictionary = {}
	var rendered_object_ids: Dictionary = {}
	for index in range(records.size()):
		if typeof(records[index]) != TYPE_DICTIONARY:
			continue
		var record: Dictionary = records[index]
		if not bool(record.get("visible", true)) or str(record.get("presentation_mode", "room")) == "overflow":
			continue
		var object_id := str(record.get("object_id", ""))
		if object_id.is_empty() or object_id == "home_tickets:wall":
			continue
		if rendered_object_ids.has(object_id):
			continue
		var slot_id := str(record.get("slot_id", "")).strip_edges()
		var slot_holder := str(rendered_slot_holders.get(slot_id, "")) if not slot_id.is_empty() else ""
		if not slot_holder.is_empty():
			continue
		rendered_object_ids[object_id] = true
		if not slot_id.is_empty():
			rendered_slot_holders[slot_id] = object_id
		var interaction_type := str(record.get("object_type", "info"))
		var object_type := str(record.get("visual_type", interaction_type))
		var normalized_rect := _normalized_rect_from_record(record)
		var focus_point := normalized_rect.position + normalized_rect.size * 0.5
		var layout_resolved := bool(record.get("scenario_layout_resolved", false)) or bool(record.get("fixed_slot_geometry", false))
		var minimum_visual_size := Vector2.ZERO if layout_resolved else _minimum_object_visual_size(object_type)
		var scene_object := {
			"id": object_id,
			"type": object_type,
			"interaction_type": interaction_type,
			"source_id": str(record.get("source_id", "")),
			"label": str(record.get("label", "")),
			"description": str(record.get("short_description", "")),
			"identity_summary": str(record.get("identity_summary", "")),
			"presence": str(record.get("presence", "dynamic")),
			"interactive": bool(record.get("interactive", true)),
			"decorative": bool(record.get("decorative", not bool(record.get("interactive", true)))),
			"position": focus_point,
			"size": Vector2(
				maxf(normalized_rect.size.x * float(BOARD_SIZE.x), minimum_visual_size.x),
				maxf(normalized_rect.size.y * float(BOARD_SIZE.y), minimum_visual_size.y)
			),
			"disabled": not bool(record.get("enabled", true)),
			"disabled_reason": str(record.get("disabled_reason", "")),
			"action_summary": str(record.get("action_summary", "")),
			"status_summary": str(record.get("status_summary", "")),
			"effect_summary": str(record.get("effect_summary", "")),
			"impact_summary": str(record.get("impact_summary", "")),
			"choice_summary": str(record.get("choice_summary", "")),
			"risk_summary": str(record.get("risk_summary", "")),
			"classification_summary": str(record.get("classification_summary", "")),
			"addition_count": maxi(0, int(record.get("addition_count", 0))),
			"cost_summary": str(record.get("cost_summary", "")),
			"attribute_badges": array_view(record.get("attribute_badges", [])),
			"runtime_state": record.get("runtime_state", {}) as Dictionary if typeof(record.get("runtime_state", {})) == TYPE_DICTIONARY else {},
			"visual_state": record.get("visual_state", {}) as Dictionary if typeof(record.get("visual_state", {})) == TYPE_DICTIONARY else {},
			"character_actor": record.get("character_actor", {}) as Dictionary if typeof(record.get("character_actor", {})) == TYPE_DICTIONARY else {},
			"owner_namespace": str(record.get("owner_namespace", "")),
			"stable_object_id": str(record.get("stable_object_id", "")),
			"semantic_role": str(record.get("semantic_role", "")),
			"semantic_state": str(record.get("semantic_state", "")),
			"semantic_appearance": str(record.get("semantic_appearance", "")),
			"anchor_id": str(record.get("anchor_id", "")),
			"zone_id": str(record.get("zone_id", "")),
			"actor_id": str(record.get("actor_id", "")),
			"actor_pose": str(record.get("actor_pose", "")),
			"actor_behavior": str(record.get("actor_behavior", "")),
			"actor_route_id": str(record.get("actor_route_id", "")),
			"actor_route_points": array_view(record.get("actor_route_points", [])),
			"actor_route_stage": record.get("actor_route_stage", {}) as Dictionary if typeof(record.get("actor_route_stage", {})) == TYPE_DICTIONARY else {},
			"small_screen_rect": record.get("small_screen_rect", {}) as Dictionary if typeof(record.get("small_screen_rect", {})) == TYPE_DICTIONARY else {},
			"label_rect": record.get("label_rect", {}) as Dictionary if typeof(record.get("label_rect", {})) == TYPE_DICTIONARY else {},
			"small_screen_label_rect": record.get("small_screen_label_rect", {}) as Dictionary if typeof(record.get("small_screen_label_rect", {})) == TYPE_DICTIONARY else {},
			"fixed_slot_geometry": bool(record.get("fixed_slot_geometry", false)),
			"scenario_z_order": int(record.get("scenario_z_order", index)),
			"scenario_layout_resolved": bool(record.get("scenario_layout_resolved", false)),
			"scenario_layout_authority_identity": str(record.get("scenario_layout_authority_identity", "")),
			"scenario_layout_authority_digest": str(record.get("scenario_layout_authority_digest", "")),
			"source_order": index,
			"state_badge": str(record.get("state_badge", "")),
			"visual_key": str(record.get("visual_key", record.get("manifest_render_key", ""))),
			"prop": str(record.get("prop", "")),
			"surface": str(record.get("surface", "")),
			"icon_key": str(record.get("icon_key", "")),
			"asset_path": str(record.get("asset_path", "")),
			"available_actions": array_view(record.get("available_actions", [])),
			"inline_actions": array_view(record.get("inline_actions", [])),
			"attached_room_actions": array_view(record.get("attached_room_actions", [])),
			"confirm_action_id": str(record.get("confirm_action_id", "")),
			"delivery_contact": bool(record.get("delivery_contact", false)),
			"scenario_owner_namespace": str(record.get("scenario_owner_namespace", "")),
			"scenario_stable_object_id": str(record.get("scenario_stable_object_id", "")),
			"scenario_command_id": str(record.get("scenario_command_id", "")),
			"role": str(record.get("role", "")),
			"state": str(record.get("state", "")),
			"appearance": str(record.get("appearance", "")),
			"pose": str(record.get("pose", "")),
			"behavior": str(record.get("behavior", "")),
			"route_id": str(record.get("route_id", "")),
			"authored_position_route_id": str(record.get("authored_position_route_id", "")),
			"route_points": array_view(record.get("route_points", [])),
			"non_color_state": str(record.get("non_color_state", "")),
			"z_order": int(record.get("z_order", 0)),
			"z_order_explicit": bool(record.get("z_order_explicit", record.has("z_order"))),
			"focus_order": maxi(0, int(record.get("focus_order", 0))),
			"layout_index": maxi(0, int(record.get("layout_index", 0))),
			"layout_spot_field": str(record.get("layout_spot_field", "")),
			"placement_class": str(record.get("placement_class", "")),
			"slot_id": slot_id,
			"slot_family": str(record.get("slot_family", record.get("manifest_family", ""))),
			"manifest_object_id": str(record.get("manifest_object_id", "")),
			"manifest_presentation_id": str(record.get("manifest_presentation_id", "")),
			"manifest_family": str(record.get("manifest_family", record.get("slot_family", ""))),
			"manifest_source_kind": str(record.get("manifest_source_kind", "")),
			"manifest_source_id": str(record.get("manifest_source_id", "")),
			"manifest_exact_slot_id": str(record.get("manifest_exact_slot_id", "")),
			"manifest_required": bool(record.get("manifest_required", false)),
			"manifest_physical": bool(record.get("manifest_physical", false)),
			"manifest_render_key": str(record.get("manifest_render_key", "")),
			"manifest_action_ids": array_view(record.get("manifest_action_ids", [])),
			"manifest_metadata": record.get("manifest_metadata", {}) as Dictionary if typeof(record.get("manifest_metadata", {})) == TYPE_DICTIONARY else {},
			"presentation_mode": str(record.get("presentation_mode", "room")),
			"contact": str(record.get("contact", "")),
		}
		objects.append(_apply_draw_hints(scene_object, object_type, index, in_interior))
	return objects


static func _sort_composed_scene_objects(a: Dictionary, b: Dictionary) -> bool:
	var az := _composed_z_order(a)
	var bz := _composed_z_order(b)
	return str(a.get("id", "")) < str(b.get("id", "")) if az == bz else az < bz


static func _composed_z_order(value: Dictionary) -> int:
	if bool(value.get("z_order_explicit", false)):
		return int(value.get("z_order", 0))
	var position_value: Variant = value.get("position", Vector2.ZERO)
	if typeof(position_value) != TYPE_VECTOR2:
		return 0
	return int(round(float((position_value as Vector2).y) * BOARD_SIZE.y))


static func _apply_draw_hints(object_data: Dictionary, object_type: String, index: int, in_interior: bool) -> Dictionary:
	match object_type:
		"game":
			object_data["prop"] = _production_game_prop(object_data)
		"travel":
			object_data["prop"] = "door" if index == 0 else "arrow"
		"event":
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = fallback_event_prop(str(object_data.get("visual_key", "")), str(object_data.get("icon_key", "")), str(object_data.get("state", "")))
		"scenario_object":
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				var scenario_prop := fallback_event_prop(str(object_data.get("visual_key", "")), str(object_data.get("icon_key", "")), str(object_data.get("state", "")))
				var icon_hint := str(object_data.get("icon_key", "")).strip_edges().to_lower()
				var authored_patron := icon_hint == "patron_talk" or icon_hint.begins_with("scenario_scene ")
				object_data["prop"] = "room_fixture" if scenario_prop == "patron_talk" and not authored_patron else scenario_prop
			var public_state := str(object_data.get("state", ""))
			var state_variant := _public_prop_state_variant(public_state)
			object_data["prop_state_variant"] = state_variant
			object_data["prop_state_pattern"] = state_variant.trim_prefix("public_")
			object_data["prop_state_label"] = _public_prop_state_label(public_state)
			var first_code := str(object_data["prop_state_pattern"]).unicode_at(0) if not str(object_data["prop_state_pattern"]).is_empty() else 48
			var first_nibble := first_code - 48 if first_code <= 57 else first_code - 87
			object_data["prop_state_color_index"] = first_nibble % 4
		"service":
			if str(object_data.get("surface", "")).strip_edges().is_empty():
				object_data["surface"] = "counter_case"
		"shopkeeper":
			object_data["surface"] = "counter_case"
		"lender":
			object_data["surface"] = "wire_cage"
		"home_tenure":
			object_data["surface"] = "counter"
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = "paper_note"
		"home_sleep":
			object_data["surface"] = "floor"
			object_data["prop"] = "bed"
		"home_console":
			object_data["surface"] = "floor"
			object_data["prop"] = "crt_console"
		"home_storage":
			object_data["surface"] = "floor"
		"home_container":
			object_data["surface"] = "floor"
			if in_interior:
				var container := str(object_data.get("icon_key", ""))
				if container in ["bag", "backpack", "suitcase", "trunk"]:
					object_data["asset_path"] = ItemIconArt.ITEM_DIR + container + ".png"
		"meta_bag":
			object_data["surface"] = "floor"
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = "paper_bag"
		"meta_upgrade":
			object_data["surface"] = "wall"
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = "sign"
		"meta_trade_up":
			object_data["surface"] = "counter"
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = "workbench"
		"meta_pawn_counter":
			object_data["surface"] = "counter_case"
		"save", "load":
			object_data["surface"] = "counter"
		_:
			if not object_data.has("surface"):
				object_data["surface"] = "counter"
	var placement_class := str(object_data.get("placement_class", ""))
	if placement_class.is_empty():
		placement_class = EnvironmentPlacementScript.classify(object_data, object_type, str(object_data.get("id", "")), str(object_data.get("prop", object_data.get("icon_key", ""))))
	object_data["placement_class"] = placement_class
	object_data["shadow_kind"] = EnvironmentPlacementScript.shadow_kind(placement_class)
	return object_data


static func _production_game_prop(object_data: Dictionary) -> String:
	var source_id := str(object_data.get("source_id", object_data.get("icon_key", ""))).strip_edges().to_lower()
	var family := str(object_data.get("visual_key", "")).strip_edges().to_lower()
	var authored := str(object_data.get("prop", "")).strip_edges().to_lower()
	if authored == "claw_machine" or family == "claw_machine" or source_id == "claw_machine":
		return "claw_machine"
	if source_id == "coin_pusher" or family == "coin_pusher":
		return "coin_pusher_room"
	if source_id == "scratch_tickets":
		return "scratch_ticket_room"
	if source_id == "craps":
		var visual: Dictionary = object_data.get("visual_state", {}) if typeof(object_data.get("visual_state", {})) == TYPE_DICTIONARY else {}
		if authored == "street_craps_circle" or str(visual.get("variant", "")) == "street_craps":
			return "street_craps_circle"
		return "craps_room"
	if source_id == "bar_dice":
		return "bar_dice_room"
	if source_id == "video_poker" or authored == "video_poker_machine":
		return "video_poker_machine"
	if source_id == "roulette" or family == "wheel" or authored == "roulette_table":
		return "roulette_table"
	if source_id in ["slot", "pull_tabs"] or family in ["slots", "novelty"]:
		return "machine"
	if not authored.is_empty():
		return authored
	if family == "dice":
		return "dice_table"
	return "card_table"


static func _normalized_rect_from_record(record: Dictionary) -> Rect2:
	var layout_resolved := bool(record.get("scenario_layout_resolved", false)) or bool(record.get("fixed_slot_geometry", false))
	var rect := rect_from_dict(record.get("normalized_rect", record.get("focus_rect", {})))
	if layout_resolved:
		# Use the sealed board coordinates.
		return rect
	var object_type := str(record.get("visual_type", record.get("object_type", "info")))
	var minimum_visual_size := _minimum_object_visual_size(object_type)
	var minimum_normalized_size := Vector2(
		minimum_visual_size.x / float(BOARD_SIZE.x),
		minimum_visual_size.y / float(BOARD_SIZE.y)
	)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		var focus_point := vector2_from_dict(record.get("focus_point", {}), Vector2(0.5, 0.5))
		rect = Rect2(focus_point - Vector2(0.08, 0.14) * 0.5, Vector2(0.08, 0.14))
	return Rect2(
		Vector2(clampf(rect.position.x, 0.02, 0.96), clampf(rect.position.y, 0.04, 0.92)),
		Vector2(
			clampf(rect.size.x, minimum_normalized_size.x, 0.22),
			clampf(rect.size.y, minimum_normalized_size.y, 0.28)
		)
	)


static func _minimum_object_visual_size(object_type: String) -> Vector2:
	if object_type == "meta_sal_shelf":
		return SAL_SHELF_VISUAL_MIN_SIZE
	return DEFAULT_OBJECT_VISUAL_MIN_SIZE


static func array_view(value: Variant) -> Array:
	if typeof(value) != TYPE_ARRAY:
		return []
	return value as Array


static func dictionary_view(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func rect_from_dict(value: Variant) -> Rect2:
	if typeof(value) == TYPE_RECT2:
		return value as Rect2
	if typeof(value) != TYPE_DICTIONARY:
		return Rect2()
	var data: Dictionary = value
	return Rect2(
		Vector2(float(data.get("x", 0.0)), float(data.get("y", 0.0))),
		Vector2(float(data.get("w", 0.0)), float(data.get("h", 0.0)))
	)


static func vector2_from_dict(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if typeof(value) == TYPE_VECTOR2:
		return value as Vector2
	if typeof(value) != TYPE_DICTIONARY:
		return fallback
	var data: Dictionary = value
	return Vector2(float(data.get("x", fallback.x)), float(data.get("y", fallback.y)))


static func fallback_event_prop(visual_key: String, icon_key: String, public_state: String = "") -> String:
	var explicit_icon := icon_key.strip_edges().to_lower()
	if explicit_icon in [
		"paper_note", "room_seating", "room_barrier", "room_signal", "room_refreshment",
		"room_surface", "room_storage", "room_display", "room_vehicle", "room_hazard",
		"payphone", "security_camera", "security_exit", "side_door", "room_route",
		"trunk_offer", "jammed_machine", "clerk_counter", "clerk_talk", "patron_talk",
		"room_trace", "room_fixture", "motel_door",
	]:
		return explicit_icon
	if explicit_icon.begins_with("scenario_scene ") or explicit_icon.begins_with("scenario_actor "):
		return _fallback_scenario_semantic_prop(explicit_icon)
	var key := ("%s %s %s" % [visual_key, icon_key, public_state]).to_lower()
	if key.find("manifest") != -1 or key.find("paper") != -1 or key.find("label") != -1 or key.find("evidence") != -1:
		return "paper_note"
	if key.find("ledger") != -1 or key.find("record") != -1 or key.find("ticket") != -1 or key.find("badge") != -1 or key.find("clipboard") != -1 or key.find("entry card") != -1:
		return "paper_note"
	if key.find("crate") != -1 or key.find("carton") != -1 or key.find("stock") != -1 or key.find("goods") != -1 or key.find("case") != -1 or key.find("luggage") != -1 or key.find("trunk") != -1:
		return "trunk_offer"
	if key.find("rope") != -1 or key.find("rail") != -1 or key.find("barrier") != -1 or key.find("barricade") != -1 or key.find("fence") != -1 or key.find("picket") != -1 or key.find("windbreak") != -1 or key.find("cage") != -1:
		return "room_barrier"
	if key.find("chair") != -1 or key.find("seat") != -1 or key.find("booth") != -1 or key.find("bench") != -1:
		return "room_seating"
	if key.find("light") != -1 or key.find("lamp") != -1 or key.find("sign") != -1 or key.find("signal") != -1 or key.find("beacon") != -1:
		return "room_signal"
	if key.find("bottle") != -1 or key.find("drink") != -1 or key.find("glass") != -1 or key.find("keg") != -1 or key.find("food") != -1:
		return "room_refreshment"
	if key.find("table") != -1 or key.find("counter") != -1 or key.find("desk") != -1 or key.find("stage") != -1 or key.find("platform") != -1 or key.find("surface") != -1 or key.find("stand") != -1 or key.find("stall") != -1:
		return "room_surface"
	if key.find("machine") != -1 or key.find("workstation") != -1 or key.find("terminal") != -1 or key.find("engine") != -1 or key.find("pump") != -1 or key.find("repair") != -1 or key.find("tool") != -1 or key.find("speaker") != -1 or key.find("equipment") != -1 or key.find("panel") != -1 or key.find("job") != -1:
		return "jammed_machine"
	if key.find("bed") != -1 or key.find("furniture") != -1 or key.find("rack") != -1 or key.find("shelf") != -1 or key.find("cart") != -1 or key.find("tray") != -1 or key.find("trolley") != -1:
		return "room_storage"
	if key.find("gauge") != -1 or key.find("instrument") != -1 or key.find("board") != -1 or key.find("score") != -1 or key.find("bracket") != -1 or key.find("display") != -1:
		return "room_display"
	if key.find("vehicle") != -1 or key.find("rig") != -1 or key.find("cruiser") != -1 or key.find("bus") != -1 or key.find("dolly") != -1:
		return "room_vehicle"
	if key.find("fire") != -1 or key.find("smoke") != -1 or key.find("fog") != -1 or key.find("storm") != -1 or key.find("flood") != -1 or key.find("leak") != -1:
		return "room_hazard"
	if key.find("phone") != -1:
		return "payphone"
	if key.find("camera") != -1 or key.find("sky") != -1:
		return "security_camera"
	if key.find("security") != -1 or key.find("heat") != -1:
		return "security_exit"
	if key.find("progression") != -1 or key.find("door") != -1 or key.find("exit") != -1 or key.find("lane") != -1:
		return "side_door"
	if key.find("route") != -1 or key.find("marker") != -1 or key.find("path") != -1 or key.find("corridor") != -1 or key.find("hallway") != -1 or key.find("gangway") != -1 or key.find("ring") != -1 or key.find("zone") != -1:
		return "room_route"
	if key.find("note") != -1 or key.find("tip") != -1:
		return "paper_note"
	if key.find("offer") != -1:
		return "trunk_offer"
	if key.find("clerk") != -1 or key.find("server") != -1 or key.find("staff") != -1 or key.find("worker") != -1:
		return "clerk_talk"
	if key.find("actor") != -1 or key.find("person") != -1 or key.find("patron") != -1 or key.find("guest") != -1 or key.find("witness") != -1 or key.find("crowd") != -1 or key.find("audience") != -1:
		return "patron_talk"
	if key.find("trace") != -1 or key.find("aftermath") != -1 or key.find("debris") != -1 or key.find("abandoned") != -1 or key.find("interrupted") != -1:
		return "room_trace"
	return "patron_talk"


static func _public_prop_state_variant(public_state: String) -> String:
	var normalized := public_state.strip_edges().to_lower()
	if normalized.is_empty():
		return ""
	return "public_%s" % normalized.sha256_text().left(10)


static func _public_prop_state_label(public_state: String) -> String:
	var normalized := public_state.strip_edges().to_lower()
	for prefix in ["changed_by_", "acted_", "state_"]:
		if normalized.begins_with(prefix):
			normalized = normalized.trim_prefix(prefix)
			break
	var tokens := normalized.split("_", false)
	for preferred in ["opened", "open", "closed", "cleared", "released", "ready", "lit", "fixed", "repaired", "moved", "failed", "fail", "refused", "refuse", "complete", "completed"]:
		if tokens.has(preferred):
			return preferred.to_upper().substr(0, 9)
	if tokens.is_empty():
		return ""
	# Show only approved state labels.
	return "CHANGED"


static func _fallback_scenario_semantic_prop(value: String) -> String:
	var tokens: Dictionary = {}
	var normalized := value.to_lower()
	for separator in ["_", "-", "/", "\\", ".", ",", ":", ";", "!", "?", "'", "(", ")"]:
		normalized = normalized.replace(separator, " ")
	for token_value in normalized.split(" ", false): tokens[str(token_value)] = true
	if normalized.begins_with("scenario actor "):
		return "clerk_talk" if _tokens_have(tokens, ["clerk", "server", "worker"]) else "patron_talk"
	if _tokens_have(tokens, ["exit", "door", "doorway", "gangway"]): return "side_door"
	if _tokens_have(tokens, ["route", "lane", "corridor", "path", "aisle", "trail", "ring"]): return "room_route"
	if _tokens_have(tokens, ["manifest", "paper", "label", "evidence", "ledger", "record", "ticket", "badge", "clipboard", "note", "card", "cards", "tag", "sheet", "slip", "receipt", "pencil", "placard", "placards"]): return "paper_note"
	if _tokens_have(tokens, ["crate", "carton", "stock", "goods", "case", "luggage", "trunk", "pallet", "box", "boxes", "pouch"]): return "trunk_offer"
	if _tokens_have(tokens, ["rope", "rail", "barrier", "barricade", "fence", "picket", "windbreak", "cage", "cordon", "gate", "gates", "shutter", "shutters"]): return "room_barrier"
	if _tokens_have(tokens, ["chair", "chairs", "seat", "seats", "booth", "bench", "benches", "stool"]): return "room_seating"
	if _tokens_have(tokens, ["light", "lights", "flashlight", "lamp", "sign", "signal", "beacon", "marker"]): return "room_signal"
	if _tokens_have(tokens, ["bottle", "drink", "glass", "keg", "food", "cup", "coffee"]): return "room_refreshment"
	if _tokens_have(tokens, ["table", "tables", "counter", "desk", "lectern", "stage", "platform", "surface", "stand", "stall", "station"]): return "room_surface"
	if _tokens_have(tokens, ["machine", "workstation", "terminal", "engine", "generator", "pump", "repair", "tool", "tools", "speaker", "equipment", "panel", "microphone", "cable", "circuit", "cooler", "sink", "job", "jobs"]): return "jammed_machine"
	if _tokens_have(tokens, ["bed", "furniture", "rack", "shelf", "cart", "tray", "trolley", "stack", "dock", "coat"]): return "room_storage"
	if _tokens_have(tokens, ["gauge", "instrument", "board", "score", "scoreboard", "bracket", "display", "slate", "tally"]): return "room_display"
	if _tokens_have(tokens, ["vehicle", "rig", "cruiser", "bus", "dolly", "patrol", "car"]): return "room_vehicle"
	if _tokens_have(tokens, ["fire", "smoke", "fog", "storm", "flood", "leak", "hazard"]): return "room_hazard"
	if _tokens_have(tokens, ["phone", "payphone"]): return "payphone"
	if _tokens_have(tokens, ["camera"]): return "security_camera"
	if _tokens_have(tokens, ["security", "heat"]): return "security_exit"
	if _tokens_have(tokens, ["clerk", "server", "worker"]): return "clerk_talk"
	if _tokens_have(tokens, ["actor", "person", "patron", "guest", "witness", "crowd", "audience", "queue", "staff", "brawler", "passenger", "bartender", "judges"]): return "patron_talk"
	if _tokens_have(tokens, ["trace", "traces", "clue", "clues", "aftermath", "debris", "abandoned", "interrupted"]): return "room_trace"
	return "room_fixture"


static func _tokens_have(tokens: Dictionary, candidates: Array) -> bool:
	for candidate_value in candidates:
		if tokens.has(str(candidate_value)): return true
	return false
