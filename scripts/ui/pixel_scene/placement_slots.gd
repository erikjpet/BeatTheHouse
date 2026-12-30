extends RefCounted
## Authored placement slots, occupancy, visibility and overlaps.

const RoomObjects := preload("res://scripts/ui/pixel_scene/room_objects.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/rooms/environment_placement.gd")
const SLOT_COLLECTION_FIELDS := ["fixed_slots", "event_slots", "scenario_slots", "exit_slots"]
const SLOT_FAMILIES := ["fixed", "event", "scenario", "exit"]
const SLOT_FILTER_OPTIONS := ["fixed", "event", "scenario", "exit", "all"]
const SLOT_DRAW_LAYERS := {"behind": -1, "standard": 0, "front": 1}
const SLOT_OBJECT_SCALE_MIN := 0.5
const SLOT_OBJECT_SCALE_MAX := 2.0
const SLOT_OBJECT_SCALE_STEP := 0.1
const ROUTE_COLLISION_EDGE_TOLERANCE := 1.01

var canvas: PixelSceneCanvas
var _placement_surface_map_cache: Dictionary = {}
var _placement_surface_map_cache_valid := false
var slot_selected_id := ""
var slot_pending_rect := Rect2()
var _slots_cache: Array = []
var _available_slots_cache: Array = []
var _visible_slots_cache: Array = []
var _slots_by_id_cache: Dictionary = {}
var _slot_rects_by_id_cache: Dictionary = {}
var _slot_positions_by_id_cache: Dictionary = {}
var _slots_cache_valid := false
var _available_slots_cache_valid := false
var _visible_slots_cache_valid := false
var _slot_occupants_by_id_cache: Dictionary = {}
var _required_slot_ids_cache: Dictionary = {}
var _slot_overlay_rows_cache: Array = []
var _slot_overlay_cache_valid := false
var slot_overlay_cache_rebuild_count := 0
var _slot_overlap_summary_cache: Dictionary = {}
var _slot_overlap_summary_cache_valid := false
var slot_show_empty_capacity := true
var slot_show_runtime_reserves := true
var slot_edit_shared_in_scenario := false
var slot_hovered_id := ""
var slot_cache_rebuild_count := 0
var slot_overlap_audit_count := 0
var _review_context := ""
var _reviewed_families: Dictionary = {}
var _family_filters := {
	"fixed": true,
	"event": false,
	"scenario": false,
	"exit": false,
	"all": false,
}


func _init(target: PixelSceneCanvas) -> void:
	canvas = target


static func context_key(snapshot: Dictionary) -> String:
	if snapshot.is_empty():
		return ""
	var archetype_id := str(snapshot.get("archetype_id", snapshot.get("id", ""))).strip_edges()
	var layer_id := str(snapshot.get("current_layer_id", snapshot.get("layer_id", ""))).strip_edges()
	var map_id := "%s:%s" % [archetype_id, layer_id] if not layer_id.is_empty() else archetype_id
	var scenario_id := EnvironmentPlacementScript.active_scenario_id(snapshot)
	return "%s::%s" % [map_id, scenario_id if not scenario_id.is_empty() else "base"]


func configure_slot_context(reset_family: bool) -> void:
	var exact_scenario := slot_has_active_scenario()
	if not exact_scenario:
		slot_edit_shared_in_scenario = false
	if not reset_family and (exact_scenario or not family_visible("scenario")):
		return
	slot_show_empty_capacity = true
	slot_show_runtime_reserves = true
	slot_edit_shared_in_scenario = false
	slot_selected_id = ""
	slot_hovered_id = ""
	_review_context = context_key(canvas.foundation_snapshot)
	_reviewed_families.clear()
	_select_family("scenario" if exact_scenario else "fixed")
	invalidate_derived_caches()


func _ensure_review_context() -> void:
	var current := context_key(canvas.foundation_snapshot)
	if current != _review_context:
		_review_context = current
		_reviewed_families.clear()


func set_family_visible(family: String, visible: bool) -> bool:
	if family not in SLOT_FILTER_OPTIONS:
		return false
	if not visible:
		return not family_visible(family)
	if family != "all" and not slot_family_available(family):
		return false
	_ensure_review_context()
	_select_family(family)
	return true


func _select_family(selected: String) -> void:
	for family: String in SLOT_FAMILIES:
		var included := family == selected or (selected == "all" and slot_family_available(family))
		_family_filters[family] = included
		if included:
			_reviewed_families[family] = true
	_family_filters["all"] = selected == "all"


func family_filter_snapshot() -> Dictionary:
	return _family_filters.duplicate(true)


func begin_occupancy() -> void:
	_slot_occupants_by_id_cache = {}
	_required_slot_ids_cache = {}
	for row_value in _manifest_rows():
		if typeof(row_value) != TYPE_DICTIONARY:
			continue
		var row := row_value as Dictionary
		var required_slot_id := str(row.get("exact_slot_id", "")).strip_edges()
		if not required_slot_id.is_empty() and bool(row.get("active", true)) \
				and bool(row.get("physical", true)) and bool(row.get("required", false)):
			_required_slot_ids_cache[required_slot_id] = true


func record_occupant(object_data: Dictionary) -> void:
	var slot_id := str(object_data.get("slot_id", "")).strip_edges()
	if not slot_id.is_empty():
		var occupants_value: Variant = _slot_occupants_by_id_cache.get(slot_id, [])
		var occupants: Array = occupants_value as Array if typeof(occupants_value) == TYPE_ARRAY else []
		occupants.append(object_data)
		_slot_occupants_by_id_cache[slot_id] = occupants
		if bool(object_data.get("manifest_required", false)):
			_required_slot_ids_cache[slot_id] = true


func overlay_rows() -> Array:
	if _slot_overlay_cache_valid:
		return _slot_overlay_rows_cache
	slot_overlay_cache_rebuild_count += 1
	var comparison_slots := list_slots(true)
	var rows: Array = []
	for slot_value in list_slots():
		var slot := slot_value as Dictionary
		var slot_id := str(slot.get("id", ""))
		var slot_state := slot_state(slot, comparison_slots)
		rows.append({
			"slot": slot,
			"editable": slot_is_editable(slot),
			"occupied": not _slot_occupant_records(slot_id).is_empty(),
			"has_warnings": not (slot_state.get("warnings", []) as Array).is_empty(),
			"primary_label": slot_primary_label(slot),
		})
	_slot_overlay_rows_cache = rows
	_slot_overlay_cache_valid = true
	return _slot_overlay_rows_cache


func slot_has_active_scenario() -> bool:
	return not EnvironmentPlacementScript.active_scenario_id(canvas.foundation_snapshot).is_empty()


func slot_family_available(family: String) -> bool:
	var normalized_family := family.strip_edges().to_lower()
	return normalized_family in SLOT_FAMILIES \
		and (normalized_family != "scenario" or slot_has_active_scenario())


func slot_scope(slot: Dictionary) -> String:
	return "scenario_local" if bool(slot.get("scenario_instance", false)) else "room_shared"


func slot_is_editable(slot: Dictionary) -> bool:
	if slot.is_empty() or not slot_family_available(slot_family(slot)):
		return false
	if slot_scope(slot) == "scenario_local":
		return not slot.is_empty()
	return not slot_has_active_scenario() or slot_edit_shared_in_scenario


func invalidate_geometry() -> void:
	invalidate_derived_caches()
	var previous := _placement_surface_map_cache
	_placement_surface_map_cache = {}
	_placement_surface_map_cache_valid = false
	# Only the frozen surface determines the slot index and counter lists.
	# Recheck its identity after a room refresh or placement revision.
	if previous.is_read_only() and canvas.foundation_snapshot.has("archetype_id") \
			and not canvas.developer_placement_mode and not canvas.developer_slot_placement_mode \
			and is_same(previous, placement_surface_map()):
		return
	canvas.room_surface_slots_by_id_cache.clear()
	canvas.room_surface_counters_by_id_cache.clear()
	canvas.room_foreground_counters_cache = []
	canvas.room_surface_draw_cache_valid = false
	_slots_cache = []
	_slots_by_id_cache.clear()
	_slot_rects_by_id_cache.clear()
	_slot_positions_by_id_cache.clear()
	_slots_cache_valid = false


func invalidate_derived_caches() -> void:
	_available_slots_cache = []
	_available_slots_cache_valid = false
	_visible_slots_cache = []
	_visible_slots_cache_valid = false
	_slot_overlay_rows_cache = []
	_slot_overlay_cache_valid = false
	_slot_overlap_summary_cache.clear()
	_slot_overlap_summary_cache_valid = false


func slot_draw_layer(slot: Dictionary) -> int:
	if slot.has("draw_layer"):
		return clampi(int(slot.get("draw_layer", 0)), -1, 1)
	return -1 if str(slot.get("footprint_class", "")) == "behind_counter_person" else 0


func slot_draw_layer_label(layer: int) -> String:
	match clampi(layer, -1, 1):
		-1: return "Behind"
		1: return "Front"
		_: return "Standard"


func slot_object_scale(slot: Dictionary) -> float:
	return clampf(float(slot.get("object_scale", 1.0)), SLOT_OBJECT_SCALE_MIN, SLOT_OBJECT_SCALE_MAX)


func placement_surface_map() -> Dictionary:
	if not _placement_surface_map_cache_valid:
		_placement_surface_map_cache = EnvironmentPlacementScript.surface_map(_slot_environment_view())
		_placement_surface_map_cache_valid = true
	return _placement_surface_map_cache


# Editor requests outlive the current snapshot. Only the immediate
# surface lookup can borrow its scenario dictionaries.
func slot_environment() -> Dictionary:
	return _slot_environment_view().duplicate(true)


func _slot_environment_view() -> Dictionary:
	return {
		"archetype_id": str(canvas.foundation_snapshot.get("archetype_id", canvas.foundation_snapshot.get("id", canvas.environment_id))),
		"current_layer_id": str(canvas.foundation_snapshot.get("current_layer_id", canvas.foundation_snapshot.get("layer_id", ""))),
		"scenario_id": str(canvas.foundation_snapshot.get("scenario_id", "")),
		"scenario_state": RoomObjects.dictionary_view(canvas.foundation_snapshot.get("scenario_state")),
		"scenario_sequence_state": RoomObjects.dictionary_view(canvas.foundation_snapshot.get("scenario_sequence_state")),
	}


func list_slots(include_hidden: bool = false) -> Array:
	if canvas.foundation_snapshot.is_empty() and canvas.environment_id.is_empty():
		return []
	var available_slots := _available_slots()
	if include_hidden:
		return available_slots
	if _visible_slots_cache_valid:
		return _visible_slots_cache
	var slots: Array = []
	for slot_value in available_slots:
		var slot := slot_value as Dictionary
		if slot_visible_in_preview(slot):
			slots.append(slot)
	_visible_slots_cache = slots
	_visible_slots_cache_valid = true
	return _visible_slots_cache


func _available_slots() -> Array:
	ensure_slot_cache()
	if _available_slots_cache_valid:
		return _available_slots_cache
	var slots: Array = []
	for slot_value in _slots_cache:
		var slot := slot_value as Dictionary
		if slot_family_available(slot_family(slot)):
			slots.append(slot)
	_available_slots_cache = slots
	_available_slots_cache_valid = true
	return _available_slots_cache


func authored_slots() -> Array:
	ensure_slot_cache()
	return _slots_cache


func ensure_slot_cache() -> void:
	if _slots_cache_valid:
		return
	slot_cache_rebuild_count += 1
	var surface_map := placement_surface_map()
	var slots: Array = []
	var slots_by_id: Dictionary = {}
	var slot_rects_by_id: Dictionary = {}
	var slot_positions_by_id: Dictionary = {}
	for field in SLOT_COLLECTION_FIELDS:
		for slot_value in RoomObjects.array_view(surface_map.get(field, [])):
			if typeof(slot_value) != TYPE_DICTIONARY:
				continue
			var slot := slot_value as Dictionary
			var slot_id := str(slot.get("id", "")).strip_edges()
			if slot_id.is_empty():
				continue
			slots.append(slot)
			slots_by_id[slot_id] = slot
			var position := slot_position(slot)
			var rect_values := RoomObjects.array_view(slot.get("hit_rect", []))
			var rect := Rect2(position - Vector2(22.0, 22.0), Vector2(44.0, 44.0))
			if rect_values.size() >= 4:
				rect = Rect2(float(rect_values[0]), float(rect_values[1]), float(rect_values[2]), float(rect_values[3]))
			slot_positions_by_id[slot_id] = position
			slot_rects_by_id[slot_id] = rect
	slots.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
		var left := left_value as Dictionary
		var right := right_value as Dictionary
		var left_kind := str(left.get("kind", ""))
		var right_kind := str(right.get("kind", ""))
		return str(left.get("id", "")) < str(right.get("id", "")) if left_kind == right_kind else left_kind < right_kind
	)
	_slots_cache = slots
	_slots_by_id_cache = slots_by_id
	_slot_rects_by_id_cache = slot_rects_by_id
	_slot_positions_by_id_cache = slot_positions_by_id
	_slots_cache_valid = true


func slot_active_family() -> String:
	if bool(_family_filters.get("all", false)):
		return "all"
	for family_value in SLOT_FAMILIES:
		var family := str(family_value)
		if bool(_family_filters.get(family, false)):
			return family
	return "fixed"


func slot_visible_in_preview(slot: Dictionary) -> bool:
	if not family_visible(slot_family(slot)):
		return false
	return slot_visible_by_detail(slot)


func slot_visible_by_detail(slot: Dictionary) -> bool:
	if not _slot_occupant_records(str(slot.get("id", ""))).is_empty():
		return true
	if _slot_is_required(slot):
		return true
	if slot_is_runtime_reserve(slot):
		return slot_show_runtime_reserves
	return slot_show_empty_capacity


func slot_is_runtime_reserve(slot: Dictionary) -> bool:
	if bool(slot.get("runtime_reserve", false)):
		return true
	var capacity_role := str(slot.get("capacity_role", "")).strip_edges().to_lower()
	if capacity_role == "runtime_reserve":
		return true
	var metadata := JsonCoerce._copy_dict(slot.get("metadata", {}))
	return bool(metadata.get("runtime_reserve", false)) \
			or str(metadata.get("capacity_role", "")).strip_edges().to_lower() == "runtime_reserve"


func slot_reserve_reason(slot: Dictionary) -> String:
	var reason := str(slot.get("reserve_reason", "")).strip_edges()
	if reason.is_empty():
		reason = str(JsonCoerce._copy_dict(slot.get("metadata", {})).get("reserve_reason", "")).strip_edges()
	return reason.replace("_", " ").capitalize()


func _slot_is_required(slot: Dictionary) -> bool:
	if bool(slot.get("occupancy_required", false)):
		return true
	var slot_id := str(slot.get("id", "")).strip_edges()
	if canvas.scene_object_cache_valid:
		return _required_slot_ids_cache.has(slot_id)
	for row_value in _manifest_rows():
		if typeof(row_value) != TYPE_DICTIONARY:
			continue
		var row := row_value as Dictionary
		if bool(row.get("active", true)) and bool(row.get("physical", true)) \
				and bool(row.get("required", false)) \
				and str(row.get("exact_slot_id", "")).strip_edges() == slot_id:
			return true
	for occupant_value in _slot_occupant_records(slot_id):
		if typeof(occupant_value) == TYPE_DICTIONARY \
				and bool((occupant_value as Dictionary).get("manifest_required", false)):
			return true
	return false


func family_counts() -> Dictionary:
	var counts := {}
	for family: String in SLOT_FILTER_OPTIONS:
		counts[family] = {"total": 0, "visible": 0}
	var all_slots: Dictionary = counts["all"]
	for slot: Dictionary in list_slots(true):
		var group: Dictionary = counts[slot_family(slot)]
		group["total"] += 1
		all_slots["total"] += 1
		if slot_visible_by_detail(slot):
			group["visible"] += 1
			all_slots["visible"] += 1
	return counts


func review_status(counts: Dictionary = {}) -> Dictionary:
	_ensure_review_context()
	var required: Array[String] = []
	if slot_has_active_scenario():
		required.append("scenario")
	else:
		if counts.is_empty():
			counts = family_counts()
		for family: String in SLOT_FAMILIES:
			if int(counts[family]["total"]) > 0:
				required.append(family)
	var reviewed: Array[String] = []
	var missing: Array[String] = []
	for family in required:
		if _reviewed_families.has(family):
			reviewed.append(family)
		else:
			missing.append(family)
	return {
		"required": required,
		"reviewed": reviewed,
		"missing": missing,
		"ready": missing.is_empty(),
	}


func slot_preview_context() -> Dictionary:
	var sequence_state := JsonCoerce._copy_dict(canvas.foundation_snapshot.get("scenario_sequence_state", {}))
	var scenario_state := JsonCoerce._copy_dict(canvas.foundation_snapshot.get("scenario_state", {}))
	var projection := JsonCoerce._copy_dict(canvas.foundation_snapshot.get("scenario_sequence_projection", {}))
	var scenario_id := EnvironmentPlacementScript.active_scenario_id(canvas.foundation_snapshot)
	var scenario_name := str(canvas.foundation_snapshot.get("scenario_display_name", scenario_state.get("display_name", ""))).strip_edges()
	if scenario_name.is_empty():
		scenario_name = _friendly_identifier(scenario_id)
	var phase_id := str(projection.get("phase_id", sequence_state.get("phase_id", ""))).strip_edges()
	var status := str(projection.get("status", sequence_state.get("status", ""))).strip_edges()
	var resolved_outcomes := RoomObjects.array_view(projection.get("resolved_outcomes", sequence_state.get("resolved_outcomes", [])))
	var outcome_id := str(resolved_outcomes.back()).strip_edges() if not resolved_outcomes.is_empty() else ""
	var label := "Active preview: no scenario"
	if not scenario_id.is_empty():
		label = "Active preview: %s" % scenario_name
		if not phase_id.is_empty():
			label += " · %s" % _friendly_identifier(phase_id)
		elif not outcome_id.is_empty():
			label += " · Aftermath: %s" % _friendly_identifier(outcome_id)
		elif not status.is_empty() and status.to_lower() != "active":
			label += " · %s" % _friendly_identifier(status)
	return {
		"scenario_id": scenario_id,
		"scenario_name": scenario_name,
		"phase_id": phase_id,
		"status": status,
		"outcome_id": outcome_id,
		"label": label,
	}


func _friendly_identifier(value: String) -> String:
	var friendly := value.strip_edges().replace("_", " ").replace("-", " ")
	return friendly.capitalize() if not friendly.is_empty() else ""


func by_id(slot_id: String) -> Dictionary:
	var clean_id := slot_id.strip_edges()
	if clean_id.is_empty() or (canvas.foundation_snapshot.is_empty() and canvas.environment_id.is_empty()):
		return {}
	ensure_slot_cache()
	return cached_slot(clean_id)


func cached_slot(slot_id: String) -> Dictionary:
	var slot_value: Variant = _slots_by_id_cache.get(slot_id, {})
	return slot_value as Dictionary if typeof(slot_value) == TYPE_DICTIONARY else {}


func rect_for_slot(slot: Dictionary) -> Rect2:
	var slot_id := str(slot.get("id", "")).strip_edges()
	var cached_value: Variant = _slot_rects_by_id_cache.get(slot_id)
	if typeof(cached_value) == TYPE_RECT2:
		return cached_value
	var values := RoomObjects.array_view(slot.get("hit_rect", []))
	if values.size() >= 4:
		return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))
	var position := slot_position(slot)
	return Rect2(position - Vector2(22.0, 22.0), Vector2(44.0, 44.0))


func slot_visual_rect(slot: Dictionary, base_rect: Rect2 = Rect2()) -> Rect2:
	var authored_rect := rect_for_slot(slot)
	var rect := base_rect if base_rect.has_area() else authored_rect
	var scale := slot_object_scale(slot)
	for occupant in _slot_occupant_records(str(slot.get("id", ""))):
		if typeof(occupant) != TYPE_DICTIONARY:
			continue
		var model := canvas._slot_machine_world_visual_rect(occupant, rect, scale)
		if model.has_area():
			return RoomObjects.slot_frame_rect(model)
	if not rect.has_area() or is_equal_approx(scale, 1.0):
		return rect
	var anchor := slot_position(slot) + rect.position - authored_rect.position
	return Rect2(anchor + (rect.position - anchor) * scale, rect.size * scale)


func slot_position(slot: Dictionary) -> Vector2:
	var slot_id := str(slot.get("id", "")).strip_edges()
	var cached_value: Variant = _slot_positions_by_id_cache.get(slot_id)
	if typeof(cached_value) == TYPE_VECTOR2:
		return cached_value
	var values := RoomObjects.array_view(slot.get("pos", []))
	if values.size() < 2:
		return Vector2.ZERO
	return Vector2(float(values[0]), float(values[1]))


func slot_occupants(slot_id: String) -> Array[String]:
	var occupants: Array[String] = []
	for object_data in _slot_occupant_records(slot_id):
		var label := str(object_data.get("label", "")).strip_edges()
		if label.is_empty():
			label = _friendly_identifier(str(object_data.get("id", "object")).get_slice(":", 1))
		if label.is_empty():
			label = "Object"
		if not occupants.has(label):
			occupants.append(label)
	occupants.sort()
	return occupants


func _slot_occupant_records(slot_id: String) -> Array:
	if canvas.scene_object_cache_valid:
		var cached_value: Variant = _slot_occupants_by_id_cache.get(slot_id, [])
		return cached_value as Array if typeof(cached_value) == TYPE_ARRAY else []
	var occupants: Array = []
	for object_value in canvas.foundation_scene_objects:
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object_data := object_value as Dictionary
		if str(object_data.get("slot_id", "")) == slot_id:
			occupants.append(object_data)
	return occupants


func slot_contains_object(slot_id: String, object_id: String) -> bool:
	if slot_id.is_empty() or object_id.is_empty():
		return false
	for object_value in _slot_occupant_records(slot_id):
		if typeof(object_value) == TYPE_DICTIONARY \
				and str((object_value as Dictionary).get("id", "")) == object_id:
			return true
	return false


func slot_primary_label(slot: Dictionary) -> String:
	var label := _slot_unqualified_label(slot)
	if not bool(slot.get("scenario_instance", false)) or not _slot_label_repeats(label, slot):
		return label
	var qualifier := _slot_zone_label(slot)
	if qualifier.is_empty():
		qualifier = "Position %d" % int(slot.get("scenario_ordinal", 0))
	elif _slot_label_and_zone_repeat(label, qualifier, slot):
		qualifier += " %d" % int(slot.get("scenario_ordinal", 0))
	return "%s - %s" % [label, qualifier]


func _slot_unqualified_label(slot: Dictionary) -> String:
	var occupants := slot_occupants(str(slot.get("id", "")))
	if occupants.size() == 1:
		return occupants[0]
	if occupants.size() > 1:
		return "%s +%d" % [occupants[0], occupants.size() - 1]
	if bool(slot.get("scenario_instance", false)):
		var claimant_labels := slot_claimant_labels(slot)
		if claimant_labels.size() == 1:
			return claimant_labels[0]
		if claimant_labels.size() > 1:
			var alternate_count := claimant_labels.size() - 1
			return "%s (+%d alternate%s)" % [
				claimant_labels[0],
				alternate_count,
				"" if alternate_count == 1 else "s",
			]
	return _slot_capacity_label(slot)


func _slot_label_repeats(label: String, slot: Dictionary) -> bool:
	var normalized := label.strip_edges().to_lower()
	if normalized.is_empty():
		return false
	for candidate_value in list_slots(true):
		var candidate := candidate_value as Dictionary
		if str(candidate.get("id", "")) == str(slot.get("id", "")) \
				or not bool(candidate.get("scenario_instance", false)):
			continue
		if _slot_unqualified_label(candidate).strip_edges().to_lower() == normalized:
			return true
	return false


func _slot_label_and_zone_repeat(label: String, qualifier: String, slot: Dictionary) -> bool:
	var normalized_label := label.strip_edges().to_lower()
	var normalized_zone := qualifier.strip_edges().to_lower()
	for candidate_value in list_slots(true):
		var candidate := candidate_value as Dictionary
		if str(candidate.get("id", "")) == str(slot.get("id", "")) \
				or not bool(candidate.get("scenario_instance", false)):
			continue
		if _slot_unqualified_label(candidate).strip_edges().to_lower() == normalized_label \
				and _slot_zone_label(candidate).strip_edges().to_lower() == normalized_zone:
			return true
	return false


func _slot_zone_label(slot: Dictionary) -> String:
	var zone_ids := RoomObjects.array_view(slot.get("scenario_zone_ids", []))
	var zone_id := str(zone_ids[0]).strip_edges() if not zone_ids.is_empty() else ""
	if zone_id.is_empty():
		zone_id = str(slot.get("zone_id", "")).strip_edges()
	return _friendly_identifier(zone_id)


func _slot_capacity_label(slot: Dictionary) -> String:
	var physical_role := str(slot.get("physical_role", "")).strip_edges()
	var slot_id := str(slot.get("id", "")).strip_edges()
	var family := slot_family(slot)
	var identity := slot_id.get_slice(".", 1) if slot_id.contains(".") else slot_id
	var suffix := identity.get_slice("_", identity.get_slice_count("_") - 1)
	if not physical_role.is_empty():
		if suffix.is_valid_int() and not physical_role.ends_with(" %s" % suffix):
			return "%s %s" % [physical_role, suffix]
		return physical_role
	if family in ["fixed", "exit"]:
		return _friendly_identifier(identity)
	var placement_class := str(slot.get("footprint_class", "capacity")).strip_edges()
	var label := _friendly_identifier(placement_class)
	if suffix.is_valid_int():
		label += " %s" % suffix
	return label


func _slot_known_claimants(slot: Dictionary) -> Array[String]:
	var claimants: Array[String] = []
	for claimant_value in RoomObjects.array_view(slot.get("occupant_ids", [])):
		var claimant := str(claimant_value).strip_edges()
		if not claimant.is_empty() and not claimants.has(claimant):
			claimants.append(claimant)
	claimants.sort()
	return claimants


func slot_claimant_labels(slot: Dictionary) -> Array[String]:
	if not bool(slot.get("scenario_instance", false)):
		return []
	var candidates: Array[Dictionary] = []
	var authored_labels := RoomObjects.array_view(slot.get("scenario_occupant_labels", []))
	for label_value in authored_labels:
		var authored_label := str(label_value).strip_edges()
		if authored_label.is_empty():
			continue
		candidates.append({
			"label": authored_label,
			"priority": 10 if authored_label.to_lower().begins_with("aftermath:") else 0,
		})
	var scenario_id := str(slot.get("scenario_id", "")).strip_edges()
	if candidates.is_empty():
		for claimant in _slot_known_claimants(slot):
			var label := _slot_claimant_label(claimant, scenario_id)
			if label.is_empty():
				continue
			candidates.append({
				"label": label,
				"priority": 10 if claimant.to_lower().contains("aftermath_") else 0,
			})
	candidates.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
		var left := left_value as Dictionary
		var right := right_value as Dictionary
		var left_priority := int(left.get("priority", 0))
		var right_priority := int(right.get("priority", 0))
		return str(left.get("label", "")) < str(right.get("label", "")) if left_priority == right_priority else left_priority < right_priority
	)
	var labels: Array[String] = []
	var normalized_labels: Dictionary = {}
	for candidate in candidates:
		var label := str(candidate.get("label", ""))
		var normalized := label.strip_edges().to_lower()
		if normalized.is_empty() or normalized_labels.has(normalized):
			continue
		normalized_labels[normalized] = true
		labels.append(label)
	return labels


func _slot_claimant_label(claimant_id: String, scenario_id: String) -> String:
	var identity := claimant_id.strip_edges()
	if identity.begins_with("meta_sal_shelf:"):
		var shelf_index := identity.get_slice(":", 1)
		if shelf_index.is_valid_int():
			return "Sal's Shelf Slot %d" % (int(shelf_index) + 1)
	if _slot_claimant_is_action_only(identity):
		return ""
	var double_separator := identity.find("::")
	if double_separator >= 0:
		identity = identity.substr(double_separator + 2)
	else:
		var separator := identity.find(":")
		if separator >= 0:
			identity = identity.substr(separator + 1)
	var scenario_prefix := "%s_" % scenario_id
	if not scenario_id.is_empty() and identity.begins_with(scenario_prefix):
		identity = identity.trim_prefix(scenario_prefix)
	if identity.begins_with("scenario_"):
		identity = identity.trim_prefix("scenario_")
	var aftermath := identity.begins_with("aftermath_")
	if aftermath:
		identity = identity.trim_prefix("aftermath_")
	for suffix in ["_actor", "_prop"]:
		if identity.ends_with(suffix):
			identity = identity.left(identity.length() - suffix.length())
	var label := _friendly_identifier(identity)
	return "Aftermath: %s" % label if aftermath and not label.is_empty() else label


func _slot_claimant_is_action_only(identity: String) -> bool:
	var tokens := identity.to_lower().split("_", false)
	var count := tokens.size()
	if count >= 2 and tokens[count - 2] == "task" and tokens[count - 1].is_valid_int():
		return true
	return count >= 4 \
		and tokens[count - 4] == "work" \
		and tokens[count - 3].is_valid_int() \
		and tokens[count - 2] == "choice" \
		and tokens[count - 1].is_valid_int()


func slot_family(slot: Dictionary) -> String:
	var family := str(slot.get("kind", "")).strip_edges().to_lower()
	if family in SLOT_FAMILIES:
		return family
	var slot_id := str(slot.get("id", "")).strip_edges().to_lower()
	var separator := slot_id.find(".")
	if separator > 0:
		family = slot_id.left(separator)
	return family if family in SLOT_FAMILIES else "unknown"


func family_visible(family: String) -> bool:
	return bool(_family_filters.get(family, false))


func slot_family_color(family: String) -> Color:
	match family:
		"fixed": return VisualStyle.CYAN
		"event": return VisualStyle.AMBER
		"scenario": return VisualStyle.PURPLE_2
		"exit": return VisualStyle.PINK
	return VisualStyle.SOFT


func _manifest_rows() -> Array:
	var manifest_value: Variant = canvas.foundation_snapshot.get("object_manifest", {})
	if typeof(manifest_value) != TYPE_DICTIONARY:
		return []
	return RoomObjects.array_view((manifest_value as Dictionary).get("rows", []))


func slot_state(slot: Dictionary, comparison_slots: Array = []) -> Dictionary:
	var slot_id := str(slot.get("id", "")).strip_edges()
	var family := slot_family(slot)
	var placement_class := str(slot.get("footprint_class", "")).strip_edges()
	var support_id := str(slot.get("support_id", "")).strip_edges()
	var required := _slot_is_required(slot)
	var occupants := _slot_occupant_records(slot_id)
	var warnings: Array[String] = []
	if str(slot.get("kind", family)).strip_edges().to_lower() != family:
		warnings.append("kind/prefix mismatch")
	if required and occupants.is_empty():
		warnings.append("required occupant missing")
	if occupants.size() > 1:
		warnings.append("multiple occupants")
	var slot_rect := slot_visual_rect(slot)
	var diagnose_overlap := slot_id == slot_selected_id or slot_is_context_active(slot)
	if diagnose_overlap:
		var slots_to_compare := comparison_slots if not comparison_slots.is_empty() else _slot_overlap_candidates(slot_id)
		for other_value in slots_to_compare:
			var other := other_value as Dictionary
			var other_id := str(other.get("id", ""))
			if other_id != slot_id \
					and slot_is_context_active(slot) \
					and slot_is_context_active(other) \
					and slot_rect.intersects(slot_visual_rect(other)):
				warnings.append("overlaps %s" % other_id)
				break
	for occupant_value in occupants:
		var occupant := occupant_value as Dictionary
		var occupant_family := str(occupant.get("manifest_family", occupant.get("slot_family", ""))).strip_edges().to_lower()
		if occupant_family.is_empty():
			var occupant_slot := str(occupant.get("slot_id", ""))
			var separator := occupant_slot.find(".")
			if separator > 0:
				occupant_family = occupant_slot.left(separator)
		if not occupant_family.is_empty() and occupant_family != family:
			warnings.append("family crossover: %s" % occupant_family)
		var occupant_class := str(occupant.get("placement_class", "")).strip_edges()
		if not placement_class.is_empty() and not occupant_class.is_empty() and occupant_class != placement_class:
			warnings.append("class mismatch: %s" % occupant_class)
		var metadata := JsonCoerce._copy_dict(occupant.get("manifest_metadata", {}))
		var occupant_support := str(occupant.get("support_id", metadata.get("support_id", ""))).strip_edges()
		if not support_id.is_empty() and not occupant_support.is_empty() and occupant_support != support_id:
			warnings.append("support mismatch: %s" % occupant_support)
	return {
		"family": family,
		"required": required,
		"occupants": occupants,
		"warnings": warnings,
	}


func slot_is_context_active(slot: Dictionary) -> bool:
	var slot_id := str(slot.get("id", "")).strip_edges()
	return _slot_is_required(slot) or not _slot_occupant_records(slot_id).is_empty()


func _slot_overlap_candidates(selected_slot_id: String = "") -> Array:
	var candidates: Array = []
	for slot_value in list_slots(true):
		var slot := slot_value as Dictionary
		var slot_id := str(slot.get("id", ""))
		if slot_id != selected_slot_id:
			candidates.append(slot)
	return candidates


func slot_overlap_summary() -> Dictionary:
	if _slot_overlap_summary_cache_valid:
		return _slot_overlap_summary_cache
	slot_overlap_audit_count += 1
	var slots := list_slots(true)
	var rects := slots.map(slot_visual_rect)
	var active_pairs: Array[String] = []
	var alternative_pairs: Array[String] = []
	for left_index in range(slots.size()):
		var left := slots[left_index] as Dictionary
		var left_id := str(left.get("id", ""))
		var left_rect: Rect2 = rects[left_index]
		for right_index in range(left_index + 1, slots.size()):
			if not left_rect.intersects(rects[right_index]):
				continue
			var right := slots[right_index] as Dictionary
			var right_id := str(right.get("id", ""))
			var pair_label := "%s / %s" % [left_id, right_id]
			if slot_is_context_active(left) and slot_is_context_active(right):
				active_pairs.append(pair_label)
			else:
				alternative_pairs.append(pair_label)
	_slot_overlap_summary_cache = {
		"active_count": active_pairs.size(),
		"active_pairs": active_pairs,
		"alternative_count": alternative_pairs.size(),
		"alternative_pairs": alternative_pairs,
	}
	_slot_overlap_summary_cache_valid = true
	return _slot_overlap_summary_cache


func slot_label_ids() -> Array[String]:
	var result: Array[String] = []
	for slot_id in [slot_selected_id, slot_hovered_id]:
		var clean_id := str(slot_id).strip_edges()
		if clean_id.is_empty() or result.has(clean_id):
			continue
		var slot := by_id(clean_id)
		if not slot.is_empty() and slot_visible_in_preview(slot):
			result.append(clean_id)
	return result


func slot_id_at_local_position(local_position: Vector2) -> String:
	var board_position := canvas._local_to_board_position(local_position)
	var selected := by_id(slot_selected_id)
	if not selected.is_empty():
		var selected_base_rect := slot_pending_rect if slot_pending_rect.has_area() else rect_for_slot(selected)
		var selected_rect := slot_visual_rect(selected, selected_base_rect)
		if canvas._room_model_rect(selected_rect).has_point(board_position):
			return slot_selected_id
	var slots := list_slots()
	for index in range(slots.size() - 1, -1, -1):
		var slot := slots[index] as Dictionary
		if canvas._room_model_rect(slot_visual_rect(slot)).has_point(board_position):
			return str(slot.get("id", ""))
	return ""


func slot_overlap_is_allowed(selected_slot: Dictionary, other_slot: Dictionary) -> bool:
	return slot_scope(selected_slot) == "scenario_local" \
		or slot_scope(other_slot) == "scenario_local"


func slot_is_route_endpoint(slot_id: String) -> bool:
	if slot_id.is_empty():
		return false
	for route_value in RoomObjects.array_view(placement_surface_map().get("actor_routes", [])):
		if typeof(route_value) != TYPE_DICTIONARY:
			continue
		var route := route_value as Dictionary
		if slot_id in [
			str(route.get("start_slot_id", "")),
			str(route.get("end_slot_id", "")),
			str(route.get("reduced_motion_slot_id", "")),
		]:
			return true
	return false


func slot_expanded_rect(rect: Rect2) -> Rect2:
	if not rect.has_area():
		return Rect2()
	var minimum := Vector2(SmallScreenPolicyScript.ENVIRONMENT_OBJECT_HIT_SIZE)
	var expanded_size := Vector2(maxf(rect.size.x, minimum.x), maxf(rect.size.y, minimum.y))
	var expanded := Rect2(rect.get_center() - expanded_size * 0.5, expanded_size)
	expanded.position = Vector2(
		clampf(expanded.position.x, 0.0, float(VisualStyle.ENVIRONMENT_BOARD_SIZE.x) - expanded.size.x),
		clampf(expanded.position.y, 0.0, float(VisualStyle.ENVIRONMENT_BOARD_SIZE.y) - expanded.size.y)
	)
	return expanded


func slot_rects_meaningfully_intersect(left: Rect2, right: Rect2) -> bool:
	if not left.has_area() or not right.has_area() or not left.intersects(right):
		return false
	var overlap := left.intersection(right)
	return overlap.size.x > ROUTE_COLLISION_EDGE_TOLERANCE \
		and overlap.size.y > ROUTE_COLLISION_EDGE_TOLERANCE
