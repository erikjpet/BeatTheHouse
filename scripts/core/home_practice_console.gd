extends RefCounted

const OBJECT_ID := "home_console:tv"
const SLOT_ID := "fixed.home_console"
const PROFILE := "home_practice_console_v1"
const ROOM_RECTS := {
	"motel_room": Rect2(88, 224, 148, 64),
	"apartment": Rect2(535, 276, 142, 116),
	"house": Rect2(76, 234, 144, 56),
}


static func eligible(environment: Dictionary) -> bool:
	return str(environment.get("kind", "")) == "home" \
		and ROOM_RECTS.has(str(environment.get("archetype_id", ""))) \
		and not bool(environment.get("home_lost", false))


static func profile_id(environment: Dictionary) -> String:
	return PROFILE if eligible(environment) else ""


static func surface_map(environment: Dictionary, base: Dictionary) -> Dictionary:
	if not eligible(environment):
		return base
	var result := base.duplicate(true)
	var rect: Rect2 = ROOM_RECTS[str(environment.get("archetype_id", ""))]
	var center := rect.get_center()
	var slots: Array = result.get("fixed_slots", [])
	slots.append({
		"id": SLOT_ID, "kind": "fixed", "pos": [center.x, rect.end.y],
		"footprint_class": "floor_fixture", "physical_role": "Television and practice game console",
		"occupant_ids": [OBJECT_ID], "runtime_reserve": false, "reserve_reason": "",
		"hit_rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
		"label_anchor": [center.x, rect.position.y - 6], "facing": "none",
		"priority": 10, "zone_id": "room", "support_id": "floor",
		"walk_lane_ids": [], "occupancy_required": false,
	})
	result["fixed_slots"] = slots
	for field in ["fixed_object_slot_ids", "object_family_ids", "class_overrides", "fixed_category_slot_ids"]:
		var mapping: Dictionary = result.get(field, {})
		match field:
			"fixed_object_slot_ids": mapping[OBJECT_ID] = SLOT_ID
			"object_family_ids": mapping[OBJECT_ID] = "fixed"
			"class_overrides": mapping[OBJECT_ID] = "floor_fixture"
			"fixed_category_slot_ids": mapping["home_console_spots:0"] = SLOT_ID
		result[field] = mapping
	return result
