class_name MetaSessionController
extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


const CONTEXT_MODE_TRAVEL := "travel"
const CONTEXT_MODE_HOME_CONTAINER := "home_container"
const CONTEXT_MODE_META_BAG := "meta_bag"
const CONTEXT_MODE_META_UPGRADE := "meta_upgrade"
const CONTEXT_MODE_META_TRADE_UP := "meta_trade_up"
const SalPrints := preload("res://scripts/core/sal_ticket_stock.gd")
const CONTEXT_MODE_META_PAWN_COUNTER := "meta_pawn_counter"
const CONTEXT_MODE_META_SAL_SHELF := "meta_sal_shelf"
const CONTEXT_MODE_META_SAL_TALK := "meta_sal_talk"
# Cap visible rewards at three, within the room's authored surface capacity.
# Larger collections remain reachable through the existing Bag Shelf object.
const MAX_VISIBLE_HOME_BAG_OBJECTS := 3
const META_LOCATION_HOME := "home"
const META_LOCATION_START_RUN := "start_run"

const MetaCollectionServiceScript := preload("res://scripts/core/meta_collection_service.gd")
const CollectionItemResolverScript := preload("res://scripts/core/collection_item_resolver.gd")
const EnvironmentSlotBinderScript := preload("res://scripts/core/environment_slot_binder.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/environment_placement.gd")
const MetaCollectionViewModelScript := preload("res://scripts/ui/meta_collection_view_model.gd")
const WorldMapScript := preload("res://scripts/core/world_map.gd")
const AttributeBadgesScript := preload("res://scripts/core/attribute_badges.gd")

var library: ContentLibrary
var meta_collection_service: MetaCollectionService
var interactable_object_view_cache: Array = []
var interactable_object_view_cache_key := ""
var _shared_collection_resolver: CollectionItemResolver


func configure(source_library: ContentLibrary, source_meta_collection_service: MetaCollectionService) -> void:
	library = source_library
	meta_collection_service = source_meta_collection_service
	invalidate_cache()


func invalidate_cache() -> void:
	interactable_object_view_cache = []
	interactable_object_view_cache_key = ""


func pawn_location_id() -> String:
	return "pawn" + "_shop"


func build_environment_result(location_id: String, run_state: RunState) -> Dictionary:
	if run_state == null or meta_collection_service == null:
		return {}
	var clean_location := location_id.strip_edges()
	var environment := _build_pawn_environment(run_state) if clean_location == pawn_location_id() else _build_home_environment(run_state)
	if environment.is_empty():
		return {}
	var result := {"environment": environment}
	if clean_location != pawn_location_id():
		result["home_state"] = _home_state_for_environment(environment, run_state)
	return result


func home_summary_view() -> Dictionary:
	if meta_collection_service == null:
		return {}
	var snapshot: Dictionary = meta_collection_service.snapshot()
	var housing_tier := str(snapshot.get("housing_tier", MetaCollectionServiceScript.HOUSING_BACK_ALLEY))
	var definition: Dictionary = meta_collection_service.housing_definition(housing_tier)
	var owned_instances := JsonCoerceScript._copy_array(snapshot.get("owned_instances", []))
	var loadout := JsonCoerceScript._copy_array(snapshot.get("loadout", []))
	var carried_ids: Array = _snapshot_carried_instance_ids(owned_instances, loadout, housing_tier)
	var carry_capacity := _snapshot_container_capacity(JsonCoerceScript._copy_array(snapshot.get("owned_containers", [])))
	var storage_slots := maxi(0, int(definition.get("storage_slots", 0)))
	return {
		"housing_tier": housing_tier,
		"display_name": str(definition.get("display_name", housing_tier.capitalize())),
		"gold_balance": int(snapshot.get("gold_balance", 0)),
		"storage_slots": storage_slots,
		"carry_capacity": carry_capacity,
		"total_capacity": storage_slots + carry_capacity,
		"trade_up_unlocked": meta_collection_service.trade_up_unlocked(),
		"carried_count": carried_ids.size(),
		"upgrade": meta_collection_service.next_housing_upgrade(),
	}


func interactable_object_view_list(location_id: String, run_state: RunState, hover_target_id: String, focus_target_id: String, selected_object_id: String) -> Array:
	var cache_key := _interactable_object_view_cache_key(location_id)
	if cache_key == interactable_object_view_cache_key and not interactable_object_view_cache.is_empty():
		return JsonCoerceScript._copy_array(interactable_object_view_cache)
	var objects := _pawn_interactable_objects(run_state, hover_target_id, focus_target_id, selected_object_id) if location_id == pawn_location_id() else _home_interactable_objects(run_state, hover_target_id, focus_target_id, selected_object_id)
	if run_state != null:
		var environment := JsonCoerceScript._copy_dict(run_state.current_environment)
		var layout := _current_environment_layout(run_state)
		environment["layout"] = layout
		var room_slot_occupancy: Dictionary = {}
		var binding := EnvironmentSlotBinderScript.bind_base_records(environment, objects, JsonCoerceScript._copy_dict(layout.get("slot_bindings", {})), room_slot_occupancy)
		# A persisted fixed-slot envelope is authority here too. Never fall back to
		# unbound source objects when its closed schema/digests fail validation.
		objects = JsonCoerceScript._copy_array(binding.get("records", [])) if bool(binding.get("ok", false)) else []
	interactable_object_view_cache_key = cache_key
	interactable_object_view_cache = JsonCoerceScript._copy_array(objects)
	return objects


func unopened_bag_rows(limit: int = -1) -> Array:
	var rows: Array = []
	if meta_collection_service == null:
		return rows
	var resolver: Variant = _collection_resolver()
	for bag_value in meta_collection_service.unopened_bags(limit):
		if typeof(bag_value) != TYPE_DICTIONARY:
			continue
		var bag: Dictionary = bag_value
		var definition: Dictionary = resolver.bag_definition(int(bag.get("bagdef_id", -1)))
		var collection: Dictionary = resolver.collection_definition(str(definition.get("collection_id", bag.get("collection_id", ""))))
		var tier := str(definition.get("tier", bag.get("tier", "")))
		rows.append({
			"instance_id": int(bag.get("instance_id", 0)),
			"bagdef_id": int(bag.get("bagdef_id", -1)),
			"display_name": str(bag.get("display_name", definition.get("display_name", "Collection Bag"))),
			"collection_id": str(definition.get("collection_id", bag.get("collection_id", ""))),
			"collection_display_name": str(collection.get("display_name", bag.get("collection_display_name", "Collection"))),
			"tier": tier,
			"tier_label": tier.capitalize(),
			"icon_key": str(definition.get("icon_key", bag.get("icon_key", ""))),
			"contents": str(bag.get("contents", "")),
			"source": str(bag.get("source", "")),
			"source_id": str(bag.get("source_id", "")),
			"tier_badges": [{
				"glyph_id": "collection_tier",
				"value_text": tier.capitalize(),
				"polarity": "positive",
				"tooltip": "%s collection tier" % tier.capitalize(),
			}],
		})
	return rows


func owned_item_rows() -> Array:
	var rows: Array = []
	if meta_collection_service == null:
		return rows
	var resolver: Variant = _collection_resolver()
	var packed_ids := meta_collection_service.carried_instance_ids()
	for instance_value in meta_collection_service.owned_instances():
		if typeof(instance_value) != TYPE_DICTIONARY:
			continue
		var instance: Dictionary = instance_value
		var itemdef_id := int(instance.get("itemdef_id", -1))
		var definition: Dictionary = resolver.item_definition(itemdef_id)
		var collection: Dictionary = resolver.collection_definition(str(definition.get("collection_id", "")))
		var run_item: Dictionary = resolver.resolve_run_item(instance)
		var meta: Dictionary = JsonCoerceScript._copy_dict(run_item.get("meta_collection", {}))
		var item_class := str(definition.get("item_class", CollectionItemResolverScript.ITEM_CLASS_COLLECTION))
		var collection_name := str(collection.get("display_name", "Collection"))
		var float_summary := MetaCollectionViewModelScript._float_summary(instance)
		if item_class == CollectionItemResolverScript.ITEM_CLASS_PLAYERS_CARD:
			var stamp := JsonCoerceScript._copy_dict(instance.get("instance_data", {}))
			collection_name = "Grand Casino Rewards"
			float_summary = "Critical · Score %d · Day %d · %s" % [int(stamp.get("final_score", 0)), int(stamp.get("days_survived", 1)), str(stamp.get("seed", ""))]
		elif item_class == CollectionItemResolverScript.ITEM_CLASS_CHIP_STACK:
			var quote: Dictionary = meta_collection_service.sale_quote(MetaCollectionServiceScript.SALE_KIND_ITEM, int(instance.get("instance_id", 0)))
			collection_name = "Grand Casino Rewards"
			float_summary = "%d chips face value · Sal offers %d gold" % [maxi(0, int(instance.get("face_value", 0))), maxi(0, int(quote.get("price", 0)))]
		rows.append({
			"instance_id": int(instance.get("instance_id", 0)),
			"itemdef_id": itemdef_id,
			"display_name": str(definition.get("display_name", "Collection Item")),
			"collection_display_name": collection_name,
			"tier": str(definition.get("tier", "")),
			"condition_band": str(meta.get("condition_band", "")),
			"float_summary": float_summary,
			"packed": packed_ids.has(int(instance.get("instance_id", 0))),
			"packable": bool(definition.get("loadout_eligible", true)),
		})
	return rows


func sale_rows() -> Array:
	var rows: Array = []
	if meta_collection_service == null:
		return rows
	for item_row_value in owned_item_rows():
		var item_row := JsonCoerceScript._copy_dict(item_row_value)
		var instance_id := int(item_row.get("instance_id", 0))
		var quote: Dictionary = meta_collection_service.sale_quote(MetaCollectionServiceScript.SALE_KIND_ITEM, instance_id)
		if not bool(quote.get("ok", false)):
			continue
		rows.append({
			"kind": MetaCollectionServiceScript.SALE_KIND_ITEM,
			"instance_id": instance_id,
			"display_name": str(item_row.get("display_name", "Collection Item")),
			"detail": "%s. %s" % [str(item_row.get("collection_display_name", "Collection")), str(item_row.get("float_summary", ""))],
			"price": int(quote.get("price", 0)),
		})
	var resolver: Variant = _collection_resolver()
	for bag_value in meta_collection_service.unopened_bags():
		if typeof(bag_value) != TYPE_DICTIONARY:
			continue
		var bag: Dictionary = bag_value
		var bagdef_id := int(bag.get("bagdef_id", -1))
		var definition: Dictionary = resolver.bag_definition(bagdef_id)
		var collection: Dictionary = resolver.collection_definition(str(definition.get("collection_id", "")))
		var instance_id := int(bag.get("instance_id", 0))
		var quote: Dictionary = meta_collection_service.sale_quote(MetaCollectionServiceScript.SALE_KIND_BAG, instance_id)
		if not bool(quote.get("ok", false)):
			continue
		rows.append({
			"kind": MetaCollectionServiceScript.SALE_KIND_BAG,
			"instance_id": instance_id,
			"display_name": str(quote.display_name),
			"detail": str(bag.get("contents", "%s unopened bag." % str(collection.get("display_name", "Collection")))),
			"price": int(quote.get("price", 0)),
		})
	return rows


func sal_shelf_rows() -> Array:
	var rows: Array = []
	if meta_collection_service == null:
		return rows
	var resolver: Variant = _collection_resolver()
	var store_snapshot: Dictionary = meta_collection_service.snapshot()
	var gold_balance := int(store_snapshot.get("gold_balance", 0))
	for slot_value in meta_collection_service.sal_shelf_rows():
		var slot := JsonCoerceScript._copy_dict(slot_value)
		var item := JsonCoerceScript._copy_dict(slot.get("item", {}))
		var definition: Dictionary = resolver.item_definition(int(item.get("itemdef_id", -1)))
		var collection: Dictionary = resolver.collection_definition(str(definition.get("collection_id", "")))
		var quote := JsonCoerceScript._copy_dict(slot.get("quote_basis", {}))
		slot["display_name"] = str(definition.get("display_name", "Empty Shelf")) if bool(slot.get("occupied", false)) else "Empty Shelf"
		slot["collection_display_name"] = str(collection.get("display_name", "Collection"))
		slot["tier"] = str(definition.get("tier", ""))
		slot["icon_key"] = str(definition.get("icon_key", "pawn_receipt_sleeve"))
		slot["gold_balance"] = gold_balance
		slot["quote_basis"] = quote
		rows.append(slot)
	return rows


func next_tier(tier: String) -> String:
	var order := ["blue", "purple", "pink", "red", "gold"]
	var index := order.find(tier.strip_edges().to_lower())
	if index < 0 or index >= order.size() - 1:
		return ""
	return str(order[index + 1])


func collection_reveal_text(result: Dictionary) -> String:
	if not bool(result.get("ok", false)):
		return str(result.get("message", "Bag could not be opened."))
	var reveal := JsonCoerceScript._copy_dict(result.get("reveal", {}))
	var definition := JsonCoerceScript._copy_dict(reveal.get("definition", {}))
	var item := JsonCoerceScript._copy_dict(reveal.get("item", {}))
	var bag := JsonCoerceScript._copy_dict(reveal.get(MetaCollectionServiceScript.REVEAL_BAG_KEY, {}))
	var tier := str(definition.get("tier", "")).capitalize()
	var condition := str(reveal.get("condition_band", "unknown")).capitalize()
	var floats := "P %d%% / C %d%% / R %d%% / U %d%%" % [
		int(round(clampf(float(item.get("potency", 0.0)), 0.0, 1.0) * 100.0)),
		int(round(clampf(float(item.get("condition", 0.0)), 0.0, 1.0) * 100.0)),
		int(round(clampf(float(item.get("resonance", 0.0)), 0.0, 1.0) * 100.0)),
		int(round(clampf(float(item.get("usage", 0.0)), 0.0, 1.0) * 100.0)),
	]
	return "Opened %s: %s, %s, %s. %s" % [
		str(bag.get("display_name", "Collection Bag")),
		str(definition.get("display_name", "Collection Item")),
		tier,
		condition,
		floats,
	]


func map_node_ids() -> Array:
	return [META_LOCATION_HOME, META_LOCATION_START_RUN, pawn_location_id()]


func travel_target_ids(location_id: String) -> Array:
	var targets: Array = []
	var ordered_ids: Array = [META_LOCATION_HOME, pawn_location_id(), META_LOCATION_START_RUN]
	if location_id == META_LOCATION_HOME:
		ordered_ids = [pawn_location_id(), META_LOCATION_START_RUN]
	elif location_id == pawn_location_id():
		ordered_ids = [META_LOCATION_HOME, META_LOCATION_START_RUN]
	for node_id in ordered_ids:
		if str(node_id) != location_id:
			targets.append(node_id)
	return targets


func travel_choice(target_id: String, location_id: String) -> Dictionary:
	var clean_id := target_id.strip_edges()
	if not map_node_ids().has(clean_id):
		return {}
	var label := "Home"
	var description := "Free out-of-run travel."
	var travel_method := "Walk"
	if clean_id == pawn_location_id():
		label = "Sal's Pawn Shop"
	elif clean_id == META_LOCATION_START_RUN:
		label = "Start Run"
		description = "Begin a clean run immediately with a random seed and no challenge modifiers."
		travel_method = "Begin"
	return {
		"id": clean_id,
		"label": label,
		"kind": "meta",
		"tier": 0,
		"description": description,
		"route": {
			"id": clean_id,
			"cost": 0,
			"distance": "near",
			"distance_blocks": 0,
			"travel_method": travel_method,
		},
		"cost": 0,
		"distance": "near",
		"distance_blocks": 0,
		"travel_minutes": 0,
		"enabled": clean_id != location_id,
		"disabled_reason": "You are here." if clean_id == location_id else "",
		"open_now": true,
		"open_status_text": "Always open",
		"attribute_badges": [],
	}


func world_map_snapshot(location_id: String, selected_node_id: String) -> Dictionary:
	var selected_id := selected_node_id
	if selected_id.is_empty():
		selected_id = location_id
	var nodes: Array = [
		_world_map_node(META_LOCATION_HOME, Vector2(0.34, 0.56), selected_id, location_id),
		_world_map_node(META_LOCATION_START_RUN, Vector2(0.52, 0.34), selected_id, location_id),
		_world_map_node(pawn_location_id(), Vector2(0.68, 0.56), selected_id, location_id),
	]
	var targets := travel_target_ids(location_id)
	var travel_paths: Array = []
	for target_id in targets:
		travel_paths.append({"target_id": target_id, "path": [location_id, target_id], "enabled": true})
	return {
		"schema_version": 1,
		"current_node_id": location_id,
		"selected_node_id": selected_id,
		"nodes": nodes,
		"edges": [
			{"id": "home-pawn", "a": META_LOCATION_HOME, "b": pawn_location_id(), "distance": "near"},
			{"id": "home-start-run", "a": META_LOCATION_HOME, "b": META_LOCATION_START_RUN, "distance": "near"},
			{"id": "pawn-start-run", "a": pawn_location_id(), "b": META_LOCATION_START_RUN, "distance": "near"},
		],
		"visited_path": [location_id],
		"travel_target_ids": targets,
		"travel_enabled_node_ids": targets,
		"travel_disabled_node_ids": [],
		"travel_paths": travel_paths,
		"map_focus_node_ids": map_node_ids(),
		"fit_all_nodes": true,
		"background_path": WorldMapScript.MAP_BACKGROUND_PATH,
	}


func archetype_id_for_location(node_id: String) -> String:
	if node_id == pawn_location_id():
		return pawn_location_id()
	if node_id == META_LOCATION_START_RUN:
		return "gas_station_casino"
	if meta_collection_service == null:
		return MetaCollectionServiceScript.HOUSING_BACK_ALLEY
	return str(meta_collection_service.housing_definition().get("archetype_id", MetaCollectionServiceScript.HOUSING_BACK_ALLEY))


func map_icon_archetype_id(node_id: String) -> String:
	if node_id == pawn_location_id():
		return pawn_location_id()
	if node_id == META_LOCATION_START_RUN:
		return "gas_station_casino"
	return archetype_id_for_location(node_id)


func world_map_detail_view(location_id: String, selected_node_id: String) -> Dictionary:
	if selected_node_id.is_empty():
		return {"text": "Select a revealed stop.", "confirm_enabled": false, "badges": []}
	var label := "Home"
	var description := "Your room, storage, and loadout."
	if selected_node_id == pawn_location_id():
		label = "Sal's Pawn Shop"
		description = "Sal buys, repairs, and lends."
	elif selected_node_id == META_LOCATION_START_RUN:
		label = "Start Run"
		description = "Begin a new run through the city."
	var lines: Array = [
		label,
		"Hours: Open 24 hours (OPEN)",
		description,
		"0 min * 0$ * Walk",
	]
	return {"text": "\n".join(lines), "confirm_enabled": selected_node_id != location_id, "badges": []}


func _build_home_environment(run_state: RunState) -> Dictionary:
	var definition: Dictionary = meta_collection_service.housing_definition()
	var archetype_id := str(definition.get("archetype_id", MetaCollectionServiceScript.HOUSING_BACK_ALLEY)).strip_edges()
	if archetype_id.is_empty():
		archetype_id = MetaCollectionServiceScript.HOUSING_BACK_ALLEY
	var archetype := _environment_archetype(archetype_id)
	if archetype.is_empty():
		return {}
	var rng := run_state.create_rng("meta_home:%s" % archetype_id)
	var instance := EnvironmentInstance.from_archetype(archetype, 1, rng, library, {})
	var data: Dictionary = instance.to_dict()
	data["id"] = "meta_home_%s" % archetype_id
	data["archetype_id"] = archetype_id
	data["world_node_id"] = META_LOCATION_HOME
	data["world_map_travel"] = true
	data["kind"] = "home"
	data["display_name"] = str(definition.get("display_name", data.get("display_name", "Home")))
	data["objective_hint"] = "Use room props to manage storage, bags, upgrades, and travel."
	data["game_ids"] = []
	data["game_states"] = {}
	data["event_ids"] = []
	data["item_offers"] = []
	data["service_ids"] = []
	data["lender_hooks"] = []
	data["object_fixtures"] = []
	data["travel_hooks"] = [META_LOCATION_START_RUN, pawn_location_id()]
	data["next_archetypes"] = [META_LOCATION_START_RUN, pawn_location_id()]
	data["home_profile"] = JsonCoerceScript._copy_dict(archetype.get("home_profile", {}))
	data["home_containers"] = _container_rows()
	data["home_container_index"] = JsonCoerceScript._copy_array(data.get("home_containers", [])).size()
	data["home_lost"] = false
	data["meta_session"] = true
	data["meta_location"] = META_LOCATION_HOME
	data["layout"] = EnvironmentInstance.ensure_generated_layout(data)
	return data


func _build_pawn_environment(run_state: RunState) -> Dictionary:
	var pawn_location := pawn_location_id()
	var archetype := _environment_archetype(pawn_location)
	if archetype.is_empty():
		return {}
	var rng := run_state.create_rng("meta_pawn_shop")
	var instance := EnvironmentInstance.from_archetype(archetype, 1, rng, library, {})
	var data: Dictionary = instance.to_dict()
	data["id"] = "meta_pawn_shop"
	data["world_node_id"] = pawn_location
	data["world_map_travel"] = true
	data["kind"] = "pawn" + "_shop"
	data["display_name"] = "Sal's Pawn Shop"
	data["objective_hint"] = "Trade prints at Sal's table, check the ticket machine, or visit the pawn counter."
	data["game_ids"] = []
	data["game_states"] = {}
	data["event_ids"] = []
	data["item_offers"] = _sal_layout_item_offers()
	data["service_ids"] = []
	data["lender_hooks"] = []
	data["object_fixtures"] = []
	data["travel_hooks"] = [META_LOCATION_HOME, META_LOCATION_START_RUN]
	data["next_archetypes"] = [META_LOCATION_HOME, META_LOCATION_START_RUN]
	data["home_containers"] = []
	data["meta_session"] = true
	data["meta_location"] = pawn_location
	var fixtures := []
	for shop: String in SalPrints.LABELS:
		fixtures.append({"object_id": shop, "object_type": shop, "visual_prop": shop, "slot_family": "fixed",
			"placement_class": "floor_fixture", "label": SalPrints.LABELS[shop]})
	data["runtime_object_manifest_entries"] = fixtures
	data["layout"] = EnvironmentInstance.ensure_generated_layout(data)
	return data


func _home_state_for_environment(environment: Dictionary, run_state: RunState) -> Dictionary:
	return {
		"active": true,
		"lost": false,
		"act_index": maxi(1, run_state.act_marker()),
		"home_archetype_id": str(environment.get("archetype_id", MetaCollectionServiceScript.HOUSING_BACK_ALLEY)),
		"home_node_id": META_LOCATION_HOME,
		"display_name": str(environment.get("display_name", "Home")),
		"started_day": run_state.game_day(),
		"lost_day": 0,
		"lost_reason": "",
		"tenure": {},
	}


func _container_rows() -> Array:
	var rows: Array = []
	if meta_collection_service == null:
		return rows
	for container_value in meta_collection_service.carried_container_rows():
		if typeof(container_value) != TYPE_DICTIONARY:
			continue
		var container: Dictionary = JsonCoerceScript._copy_dict(container_value)
		var item_id := str(container.get("item_id", "bag")).strip_edges()
		if item_id.is_empty():
			continue
		container["display_name"] = _container_label(item_id)
		rows.append(container)
	# Home storage is a permanent walkable fixture. A fresh profile and the
	# tutorial Players Card handoff may have no purchased container yet, but the
	# room still needs a visible object and a stable coach anchor.
	if rows.is_empty():
		rows.append({
			"id": "home_storage",
			"item_id": "bag",
			"display_name": "Home Storage",
		})
	return rows


func _container_label(item_id: String) -> String:
	var clean_id := item_id.strip_edges()
	if library != null:
		var item := library.item(clean_id)
		if not item.is_empty():
			return str(item.get("display_name", clean_id.replace("_", " ").capitalize()))
	return clean_id.replace("_", " ").capitalize()


func _interactable_object_view_cache_key(location_id: String) -> String:
	var parts: Array[String] = [location_id]
	if location_id == pawn_location_id(): parts.append(str(SalPrints.today()))
	if meta_collection_service != null:
		parts.append(str(meta_collection_service.state_revision()))
	return "|".join(parts)


func _home_interactable_objects(run_state: RunState, hover_target_id: String, focus_target_id: String, selected_object_id: String) -> Array:
	var objects: Array = []
	if run_state == null:
		return objects
	if EnvironmentPlacementScript.HomePracticeConsoleScript.eligible(run_state.current_environment):
		objects.append(_make_interactable_object(EnvironmentPlacementScript.HomePracticeConsoleScript.interactable_record(
			_interaction_rect_for_object(run_state, "home_console:tv", "home_console", 0)), hover_target_id, focus_target_id, selected_object_id))
	var home := home_summary_view()
	var gold := int(home.get("gold_balance", 0))
	var containers := run_state.current_home_containers()
	for index in range(containers.size()):
		if typeof(containers[index]) != TYPE_DICTIONARY:
			continue
		var container: Dictionary = containers[index]
		var container_id := str(container.get("id", ""))
		objects.append(_make_interactable_object({
			"object_id": "meta_container:%s" % container_id,
			"object_type": CONTEXT_MODE_HOME_CONTAINER,
			"visual_type": CONTEXT_MODE_HOME_CONTAINER,
			"slot_binding_source_id": "home_container:%s" % container_id,
			"placement_class": "floor_fixture",
			"source_id": container_id,
			"label": str(container.get("display_name", "Container")),
			"short_description": "Storage you own. Click to inspect packed and stored collection items.",
			"presence": "fixture",
			"interactive": true,
			"enabled": true,
			"action_summary": "Open contents.",
			"status_summary": "%d carried / %d capacity" % [int(home.get("carried_count", 0)), int(home.get("carry_capacity", 0))],
			"effect_summary": "Gold: %d" % gold,
			"visual_key": "home_container",
			"prop": "satchel",
			"icon_key": str(container.get("item_id", "b" + "ag")),
			"available_actions": [{"id": "open_meta_container", "label": "Open"}],
			"confirm_action_id": "open_meta_container",
			"focus_rect": _interaction_rect_for_object(run_state, "meta_container:%s" % container_id, CONTEXT_MODE_HOME_CONTAINER, index),
		}, hover_target_id, focus_target_id, selected_object_id))
	var bag_count := meta_collection_service.unopened_bag_count() if meta_collection_service != null else 0
	var trade_unlocked := bool(home.get("trade_up_unlocked", false))
	var trade_station_visible := trade_unlocked or str(home.get("housing_tier", "")) != MetaCollectionServiceScript.HOUSING_BACK_ALLEY
	var surface_map := EnvironmentPlacementScript.surface_map(run_state.current_environment)
	var bag_slots := 0
	for slot_value in JsonCoerceScript._copy_array(surface_map.get("fixed_slots", [])):
		if typeof(slot_value) == TYPE_DICTIONARY and str((slot_value as Dictionary).get("footprint_class", "")) == "surface_item":
			bag_slots += 1
	# The Trade-Up Station shares this slot family. Back Alley has only one
	# surface-item slot: show one shelf for multiple rewards, not two required
	# objects that make the unchanged closed-envelope binder reject the room.
	var visible_bag_limit := clampi(bag_slots - (1 if trade_station_visible else 0), 0, MAX_VISIBLE_HOME_BAG_OBJECTS)
	var direct_bag_limit := visible_bag_limit if bag_count <= visible_bag_limit else maxi(0, visible_bag_limit - 1)
	var bags := unopened_bag_rows(direct_bag_limit)
	for index in range(bags.size()):
		var bag := JsonCoerceScript._copy_dict(bags[index])
		var bag_id := int(bag.get("instance_id", 0))
		objects.append(_make_interactable_object({
			"object_id": "meta_bag:%d" % bag_id,
			"object_type": CONTEXT_MODE_META_BAG,
			"visual_type": CONTEXT_MODE_META_BAG,
			"placement_class": "surface_item",
			"layout_spot_field": "home_bag_spots",
			"layout_index": index,
			"source_id": str(bag_id),
			"label": str(bag.get("display_name", "Collection Bag")),
			"short_description": str(bag.get("contents", bag.get("collection_display_name", "Unopened collection bag"))),
			"presence": "fixture",
			"interactive": true,
			"enabled": true,
			"action_summary": "Open this bag.",
			"status_summary": str(bag.get("tier_label", "")),
			"attribute_badges": JsonCoerceScript._copy_array(bag.get("tier_badges", [])),
			"visual_key": "meta_bag",
			"prop": "paper_bag",
			"icon_key": str(bag.get("icon_key", "cashout" + "_envelope")),
			"available_actions": [{"id": "open_meta_bag", "label": "Open"}],
			"confirm_action_id": "open_meta_bag",
			"focus_rect": _interaction_rect_for_object(run_state, "meta_bag:%d" % bag_id, CONTEXT_MODE_META_BAG, index),
		}, hover_target_id, focus_target_id, selected_object_id))
	if bag_count > bags.size():
		objects.append(_make_interactable_object({
			"object_id": "meta_bags:all",
			"object_type": CONTEXT_MODE_META_BAG,
			"visual_type": CONTEXT_MODE_META_BAG,
			"placement_class": "surface_item",
			"layout_spot_field": "home_bag_spots",
			"layout_index": bags.size(),
			"source_id": "0",
			"label": "Bag Shelf",
			"short_description": "%d sealed bags, packs and boxes are stored here." % bag_count,
			"presence": "fixture",
			"interactive": true,
			"enabled": true,
			"action_summary": "Browse sealed containers.",
			"status_summary": "%d sealed" % bag_count,
			"visual_key": "meta_bag",
			"prop": "paper_bag",
			"icon_key": "cashout_envelope",
			"available_actions": [{"id": "open_meta_bag", "label": "Browse"}],
			"confirm_action_id": "open_meta_bag",
			"focus_rect": _interaction_rect_for_object(run_state, "meta_bags:all", CONTEXT_MODE_META_BAG, bags.size()),
		}, hover_target_id, focus_target_id, selected_object_id))
	var upgrade := JsonCoerceScript._copy_dict(home.get("upgrade", {}))
	var upgrade_enabled := not upgrade.is_empty() and bool(upgrade.get("affordable", false))
	objects.append(_make_interactable_object({
		"object_id": "meta_upgrade:home",
		"object_type": CONTEXT_MODE_META_UPGRADE,
		"visual_type": CONTEXT_MODE_META_UPGRADE,
		"placement_class": "wall_mounted",
		"source_id": "home",
		"label": "Upgrade Sign",
		"short_description": "Buy the next housing tier with pawn-shop gold.",
		"presence": "fixture",
		"interactive": not upgrade.is_empty(),
		"enabled": upgrade_enabled,
		"disabled_reason": "No further upgrade." if upgrade.is_empty() else "Needs %d gold." % int(upgrade.get("price", 0)),
		"action_summary": "Buy %s." % str(upgrade.get("display_name", "next home")) if upgrade_enabled else "Inspect the next housing price.",
		"cost_summary": "Gold: %d / %d" % [gold, int(upgrade.get("price", 0))] if not upgrade.is_empty() else "",
		"visual_key": "meta_upgrade",
		"prop": "sign",
		"icon_key": "roadside" + "_map",
		"available_actions": [{"id": "buy_home_upgrade", "label": "Buy"}] if upgrade_enabled else [],
		"confirm_action_id": "buy_home_upgrade" if upgrade_enabled else "",
		"focus_rect": _interaction_rect_for_object(run_state, "meta_upgrade:home", CONTEXT_MODE_META_UPGRADE, 0),
	}, hover_target_id, focus_target_id, selected_object_id))
	if trade_station_visible:
		objects.append(_make_interactable_object({
			"object_id": "meta_trade_up:station",
			"object_type": CONTEXT_MODE_META_TRADE_UP,
			"visual_type": CONTEXT_MODE_META_TRADE_UP,
			"placement_class": "surface_item",
			"source_id": "station",
			"label": "Trade-Up Station",
			"short_description": "Trade five matching collection items for one next-tier item.",
			"presence": "fixture",
			"interactive": true,
			"enabled": trade_unlocked,
			"disabled_reason": "" if trade_unlocked else "Trade-ups unlock with an apartment or house.",
			"action_summary": "Review eligible trades." if trade_unlocked else "Housing tier is too low.",
			"visual_key": "meta_trade_up",
			"prop": "workbench",
			"icon_key": "ledger" + "_pencil",
			"available_actions": [{"id": "open_trade_up", "label": "Trade"}] if trade_unlocked else [],
			"confirm_action_id": "open_trade_up" if trade_unlocked else "",
			"focus_rect": _interaction_rect_for_object(run_state, "meta_trade_up:station", CONTEXT_MODE_META_TRADE_UP, 0),
		}, hover_target_id, focus_target_id, selected_object_id))
	objects.append(_make_interactable_object({
		"object_id": "travel:leave",
		"object_type": CONTEXT_MODE_TRAVEL,
		"placement_class": "doorway",
		"source_id": "leave",
		"label": "Map Door",
		"short_description": "Open the meta travel map.",
		"enabled": true,
		"action_summary": "Travel to Sal's Pawn Shop.",
		"cost_summary": "Free",
		"visual_key": "travel",
		"prop": "door",
		"icon_key": "travel",
		"available_actions": [{"id": "open_meta_map", "label": "Open Map"}],
		"confirm_action_id": "open_meta_map",
		"focus_rect": _interaction_rect_for_object(run_state, "travel:leave", CONTEXT_MODE_TRAVEL, 0),
	}, hover_target_id, focus_target_id, selected_object_id))
	return objects


func _pawn_interactable_objects(run_state: RunState, hover_target_id: String, focus_target_id: String, selected_object_id: String) -> Array:
	var objects: Array = []
	for shop: String in SalPrints.LABELS:
		var table := shop == SalPrints.TABLE
		var stock_rows := []
		var remaining := 0
		if table:
			for offer in meta_collection_service.sal_print_offers(shop):
				var inks: Array = SalPrints.Paper.Series.SETS[offer.series].inks
				stock_rows.append({"type_id": offer.type_id, "remaining": 1, "paper_color": Color(inks[0]), "accent_color": Color(inks[3])})
			remaining = stock_rows.size()
		else:
			stock_rows = meta_collection_service.sal_machine_state().get("stock", [])
			for row in stock_rows: remaining += int(row.remaining)
		objects.append(_make_interactable_object({
			"object_id": shop, "object_type": shop, "source_id": shop, "label": SalPrints.LABELS[shop],
			"visual_key": shop, "prop": shop, "surface": "floor", "placement_class": "floor_fixture",
			"short_description": "Swap an untouched ticket from your hand. Sal changes his offers on Mondays." if table else "Buy tickets, packs and bundles for gold, or cash your winning tickets.",
			"action_summary": "Browse trades" if table else "Browse the machine",
			"status_summary": "%d remaining" % remaining, "visual_state": {"stock_rows": stock_rows},
			"available_actions": [{"id": shop, "label": "Browse"}], "confirm_action_id": shop,
			"focus_rect": _generated_object_interaction_rect(run_state, shop),
		}, hover_target_id, focus_target_id, selected_object_id))
	for slot_value in sal_shelf_rows():
		var slot := JsonCoerceScript._copy_dict(slot_value)
		var index := int(slot.get("slot_index", objects.size()))
		var occupied := bool(slot.get("occupied", false))
		var item := JsonCoerceScript._copy_dict(slot.get("item", {}))
		var quote := JsonCoerceScript._copy_dict(slot.get("quote_basis", {}))
		var mode := str(slot.get("listing_mode", ""))
		objects.append(_make_interactable_object({
			"object_id": "meta_sal_shelf:%d" % index,
			"object_type": CONTEXT_MODE_META_SAL_SHELF,
			"visual_type": CONTEXT_MODE_META_SAL_SHELF,
			"slot_binding_source_id": "item:sal_shelf_%d" % index,
			"placement_class": "shop_item",
			"source_id": str(index),
			"label": str(slot.get("display_name", "Empty Shelf")),
			"short_description": "%s, %s." % [str(slot.get("collection_display_name", "Collection")), str(slot.get("tier", "")).capitalize()] if occupied else "An empty spot behind Sal's locked glass.",
			"identity_summary": "Instance %d" % int(item.get("instance_id", 0)) if occupied else "Slot %d" % (index + 1),
			"presence": "fixture",
			"interactive": true,
			"enabled": occupied,
			"disabled_reason": "This shelf spot is empty.",
			"action_summary": "Inspect and buy this exact item." if occupied else "Nothing is listed here.",
			"status_summary": "%s listing" % mode.replace("_", " ").capitalize() if occupied else "Empty",
			"effect_summary": "Rarity %.3fx · Sal pays %d" % [float(quote.get("rarity_multiplier", 1.0)), int(quote.get("pawn_quote", 0))] if occupied else "A later victory may restock it.",
			"cost_summary": "%d gold · You have %d" % [int(slot.get("asking_price", 0)), int(slot.get("gold_balance", 0))] if occupied else "",
			"runtime_state": {"slot": slot},
			"visual_state": {"occupied": occupied, "listing_mode": mode, "tier": str(slot.get("tier", ""))},
			"state_badge": str(slot.get("tier", "")).capitalize() if occupied else "EMPTY",
			"visual_key": "meta_sal_shelf_item" if occupied else "meta_sal_shelf_empty",
			"prop": "locked_shelf_item" if occupied else "empty_shelf",
			"icon_key": str(slot.get("icon_key", "pawn_receipt_sleeve")) if occupied else "storage",
			"available_actions": [{"id": "inspect_sal_shelf", "label": "Inspect"}] if occupied else [],
			"confirm_action_id": "inspect_sal_shelf" if occupied else "",
			"focus_rect": _sal_shelf_interaction_rect(run_state, index),
		}, hover_target_id, focus_target_id, selected_object_id))
	objects.append_array([
		_make_interactable_object({
			"object_id": "meta_sal:talk",
			"object_type": CONTEXT_MODE_META_SAL_TALK,
			"visual_type": CONTEXT_MODE_META_SAL_TALK,
			"slot_binding_source_id": "staff:pawn_counter_sal",
			"placement_class": "behind_counter_person",
			"source_id": "sal",
			"label": "Sal",
			"short_description": "Sal waits behind the barred counter to talk, buy, and sell.",
			"presence": "fixture",
			"interactive": true,
			"enabled": true,
			"action_summary": "Talk to Sal or sell an item.",
			"effect_summary": "Sal handles the pawn shop's sales and cashouts from this counter.",
			"visual_key": "meta_sal",
			"prop": "pawn_broker",
			"icon_key": "pawn_receipt_sleeve",
			"available_actions": [
				{"id": "talk_sal", "label": "Talk"},
				{"id": "open_sell_counter", "label": "Sell"},
			],
			"inline_actions": [
				{"label": "Talk", "emit_object_id": "meta_sal:talk"},
				{"label": "Sell", "emit_object_id": "meta_sal:sell"},
			],
			"confirm_action_id": "talk_sal",
			"focus_rect": _interaction_rect_for_object(run_state, "staff:pawn_counter_sal", CONTEXT_MODE_META_SAL_TALK, 0),
		}, hover_target_id, focus_target_id, selected_object_id),
		_make_interactable_object({
			"object_id": "travel:leave",
			"object_type": CONTEXT_MODE_TRAVEL,
			"source_id": "leave",
			"label": "Street Door",
			"short_description": "Open the meta travel map.",
			"enabled": true,
			"action_summary": "Return home.",
			"cost_summary": "Free",
			"visual_key": "travel",
			"prop": "door",
			"icon_key": "travel",
			"available_actions": [{"id": "open_meta_map", "label": "Open Map"}],
			"confirm_action_id": "open_meta_map",
			"focus_rect": _pawn_exit_interaction_rect(run_state),
		}, hover_target_id, focus_target_id, selected_object_id),
	])
	return objects


func _sal_layout_item_offers() -> Array:
	var offers: Array = []
	for slot_value in sal_shelf_rows():
		var slot := JsonCoerceScript._copy_dict(slot_value)
		var index := int(slot.get("slot_index", offers.size()))
		offers.append({
			"id": "sal_shelf_%d" % index,
			"item_id": "sal_shelf_%d" % index,
			"display_name": str(slot.get("display_name", "Empty Shelf")),
			"icon_key": str(slot.get("icon_key", "storage")),
			"price": int(slot.get("asking_price", 0)),
			"meta_sal_slot": true,
			"occupied": bool(slot.get("occupied", false)),
		})
	return offers


func _sal_shelf_interaction_rect(run_state: RunState, index: int) -> Rect2:
	var authored := _generated_object_interaction_rect(run_state, "item:sal_shelf_%d" % index)
	if authored.size.x > 0.0 and authored.size.y > 0.0:
		var center := authored.position + authored.size * 0.5
		var board_size := Vector2(VisualStyle.ENVIRONMENT_BOARD_SIZE)
		var shelf_size := Vector2(46.0 / board_size.x, 44.0 / board_size.y)
		return Rect2(center - shelf_size * 0.5, shelf_size)
	return _normalized_interaction_rect(CONTEXT_MODE_META_SAL_SHELF, index)


func _pawn_exit_interaction_rect(run_state: RunState) -> Rect2:
	var authored := _generated_object_interaction_rect(run_state, "travel:leave")
	if authored.size.x > 0.0 and authored.size.y > 0.0:
		return authored
	return _normalized_interaction_rect(CONTEXT_MODE_TRAVEL, 0)


func _world_map_node(node_id: String, position: Vector2, selected_id: String, location_id: String) -> Dictionary:
	var is_current := node_id == location_id
	var label := "Home" if node_id == META_LOCATION_HOME else "Sal's Pawn Shop"
	var flavor := "Your current housing room." if node_id == META_LOCATION_HOME else "Sell collection finds at the pawn shop."
	if node_id == META_LOCATION_START_RUN:
		label = "Start Run"
		flavor = "Begin a clean random run without challenge modifiers."
	return {
		"id": node_id,
		"archetype_id": archetype_id_for_location(node_id),
		"icon_path": "res://assets/art/map_icons/%s.png" % map_icon_archetype_id(node_id),
		"label": label,
		"kind": "meta",
		"state": "visited",
		"position": {"x": position.x, "y": position.y},
		"current": is_current,
		"selected": node_id == selected_id,
		"travel_target": node_id != location_id,
		"travel_enabled": node_id != location_id,
		"open_now": true,
		"open_status_text": "Always open",
		"flavor": flavor,
	}


func _snapshot_carried_instance_ids(owned_instances: Array, loadout: Array, housing_tier: String) -> Array:
	var owned_ids: Array = []
	var owned_lookup := {}
	for instance_value in owned_instances:
		var instance: Dictionary = instance_value if typeof(instance_value) == TYPE_DICTIONARY else {}
		var instance_id := int(instance.get("instance_id", 0))
		if instance_id > 0 and not owned_lookup.has(instance_id):
			owned_ids.append(instance_id)
			owned_lookup[instance_id] = true
	if housing_tier == MetaCollectionServiceScript.HOUSING_BACK_ALLEY:
		return owned_ids
	var carried: Array = []
	var carried_lookup := {}
	for id_value in loadout:
		var instance_id := int(id_value)
		if instance_id > 0 and owned_lookup.has(instance_id) and not carried_lookup.has(instance_id):
			carried.append(instance_id)
			carried_lookup[instance_id] = true
	return carried


func _snapshot_container_capacity(containers: Array) -> int:
	var total := 0
	for container_value in containers:
		var container: Dictionary = container_value if typeof(container_value) == TYPE_DICTIONARY else {}
		total += maxi(0, int(container.get("capacity", 0)))
	return total


func _environment_archetype(archetype_id: String) -> Dictionary:
	if library == null:
		return {}
	for archetype in library.environment_archetypes:
		if typeof(archetype) == TYPE_DICTIONARY and str((archetype as Dictionary).get("id", "")) == archetype_id:
			return (archetype as Dictionary).duplicate(true)
	return {}


func _make_interactable_object(source: Dictionary, hover_target_id: String, focus_target_id: String, selected_object_id: String) -> Dictionary:
	var focus_rect := _rect_from_dict(source.get("focus_rect", {}))
	var focus_point := focus_rect.position + focus_rect.size * 0.5
	var enabled := bool(source.get("enabled", true))
	var interactive := bool(source.get("interactive", true))
	var object_id := str(source.get("object_id", ""))
	# Meta-room records are assembled after environment generation, before the
	# general manifest join can annotate them. They still belong to the same
	# four-family contract: navigation is exit; every other home/pawn fixture or
	# inventory presentation consumes fixed capacity.
	var object_type := str(source.get("object_type", "info"))
	var slot_family := str(source.get("slot_family", "")).strip_edges()
	if slot_family not in EnvironmentSlotBinderScript.SLOT_FAMILIES:
		slot_family = "exit" if object_type == CONTEXT_MODE_TRAVEL else "fixed"
	return {
		"object_id": object_id,
		"object_type": object_type,
		"visual_type": str(source.get("visual_type", object_type)),
		"slot_family": slot_family,
		"slot_binding_source_id": str(source.get("slot_binding_source_id", "")),
		"presence": str(source.get("presence", "dynamic")),
		"interactive": interactive,
		"decorative": not interactive,
		"source_id": str(source.get("source_id", "")),
		"parent_id": str(source.get("parent_id", "")),
		"label": str(source.get("label", "")),
		"short_description": str(source.get("short_description", "")),
		"identity_summary": str(source.get("identity_summary", "")),
		"enabled": enabled,
		"disabled_reason": str(source.get("disabled_reason", "")) if not enabled else "",
		"normalized_rect": _rect_to_dict(focus_rect),
		"focus_rect": _rect_to_dict(focus_rect),
		"focus_point": _vector2_to_dict(focus_point),
		"action_summary": str(source.get("action_summary", "")),
		"status_summary": str(source.get("status_summary", "")),
		"effect_summary": str(source.get("effect_summary", "")),
		"impact_summary": str(source.get("impact_summary", "")),
		"choice_summary": str(source.get("choice_summary", "")),
		"risk_summary": str(source.get("risk_summary", "")),
		"cost_summary": str(source.get("cost_summary", "")),
		"attribute_badges": JsonCoerceScript._copy_array(source.get("attribute_badges", [])),
		"runtime_state": (source.get("runtime_state", {}) as Dictionary).duplicate(true) if typeof(source.get("runtime_state", {})) == TYPE_DICTIONARY else {},
		"visual_state": (source.get("visual_state", {}) as Dictionary).duplicate(true) if typeof(source.get("visual_state", {})) == TYPE_DICTIONARY else {},
		"state_badge": str(source.get("state_badge", "")),
		"visual_key": str(source.get("visual_key", "")),
		"prop": str(source.get("prop", "")),
		"surface": str(source.get("surface", "")),
		"icon_key": str(source.get("icon_key", "")),
		"presentation_mode": str(source.get("presentation_mode", "room")),
		"slot_id": str(source.get("slot_id", "")),
		"placement_class": str(source.get("placement_class", "")),
		"asset_path": str(source.get("asset_path", "")),
		"unique_object_class": str(source.get("unique_object_class", "")).strip_edges(),
		"unique_object_priority": int(source.get("unique_object_priority", 0)),
		"allow_duplicate_unique_class": bool(source.get("allow_duplicate_unique_class", false)),
		"available_actions": JsonCoerceScript._copy_array(source.get("available_actions", [])),
		"inline_actions": JsonCoerceScript._copy_array(source.get("inline_actions", [])),
		"confirm_action_id": str(source.get("confirm_action_id", "")),
		"hovered": object_id == hover_target_id,
		"focused": object_id == focus_target_id,
		"selected": object_id == selected_object_id,
	}


func _interaction_rect_for_object(run_state: RunState, object_id: String, object_type: String, index: int) -> Rect2:
	var object_rect := _generated_object_interaction_rect(run_state, object_id)
	if object_rect.size.x > 0.0 and object_rect.size.y > 0.0:
		return object_rect
	return Rect2()


func _generated_object_interaction_rect(run_state: RunState, object_id: String) -> Rect2:
	if run_state == null or object_id.is_empty():
		return Rect2()
	var layout := _current_environment_layout(run_state)
	var object_rects: Variant = layout.get("object_rects", {})
	if typeof(object_rects) != TYPE_DICTIONARY or not (object_rects as Dictionary).has(object_id):
		return Rect2()
	return _rect_from_dict((object_rects as Dictionary).get(object_id, {}))


func _current_environment_layout(run_state: RunState) -> Dictionary:
	var serialized_layout: Variant = run_state.current_environment.get("layout", {})
	if typeof(serialized_layout) == TYPE_DICTIONARY and not (serialized_layout as Dictionary).is_empty():
		return serialized_layout as Dictionary
	var archetype_id := str(run_state.current_environment.get("archetype_id", ""))
	var archetype := _environment_archetype(archetype_id)
	var archetype_layout: Variant = archetype.get("layout", {})
	if typeof(archetype_layout) != TYPE_DICTIONARY:
		return {}
	return archetype_layout as Dictionary


func _normalized_interaction_rect(object_type: String, index: int) -> Rect2:
	var board_size := Vector2(VisualStyle.ENVIRONMENT_BOARD_SIZE)
	var center := Vector2(0.5, 0.5)
	var size := Vector2(0.12, 0.18)
	match object_type:
		CONTEXT_MODE_TRAVEL:
			center = Vector2(0.78, 0.64 + float(index) * 0.12)
			size = Vector2(118.0 / board_size.x, 64.0 / board_size.y)
		CONTEXT_MODE_HOME_CONTAINER:
			center = Vector2(0.22 + float(index % 4) * 0.18, 0.76 + float(index / 4) * 0.11)
			size = Vector2(104.0 / board_size.x, 58.0 / board_size.y)
		CONTEXT_MODE_META_BAG:
			center = Vector2(0.42 + float(index % 3) * 0.12, 0.66 + float(index / 3) * 0.11)
			size = Vector2(90.0 / board_size.x, 54.0 / board_size.y)
		CONTEXT_MODE_META_UPGRADE:
			center = Vector2(0.78, 0.34)
			size = Vector2(118.0 / board_size.x, 64.0 / board_size.y)
		CONTEXT_MODE_META_TRADE_UP:
			center = Vector2(0.62, 0.72)
			size = Vector2(118.0 / board_size.x, 64.0 / board_size.y)
		CONTEXT_MODE_META_PAWN_COUNTER:
			center = Vector2(0.50, 0.48)
			size = Vector2(136.0 / board_size.x, 72.0 / board_size.y)
		CONTEXT_MODE_META_SAL_SHELF:
			center = Vector2(0.16 + float(index % 2) * 0.08 if index < 2 else 0.78 + float(index % 2) * 0.08, 0.34 + float(index / 2) * 0.16)
			size = Vector2(62.0 / board_size.x, 52.0 / board_size.y)
		CONTEXT_MODE_META_SAL_TALK:
			center = Vector2(0.50, 0.23)
			size = Vector2(96.0 / board_size.x, 76.0 / board_size.y)
	return Rect2(center - size * 0.5, size)


func _rect_to_dict(rect: Rect2) -> Dictionary:
	return {
		"x": rect.position.x,
		"y": rect.position.y,
		"w": rect.size.x,
		"h": rect.size.y,
	}


func _rect_from_dict(value: Variant) -> Rect2:
	if typeof(value) == TYPE_RECT2:
		return value as Rect2
	if typeof(value) != TYPE_DICTIONARY:
		return Rect2()
	var data: Dictionary = value
	return Rect2(
		Vector2(float(data.get("x", 0.0)), float(data.get("y", 0.0))),
		Vector2(float(data.get("w", 0.0)), float(data.get("h", 0.0)))
	)


func _vector2_to_dict(value: Vector2) -> Dictionary:
	return {
		"x": value.x,
		"y": value.y,
	}


func _collection_resolver() -> CollectionItemResolver:
	if _shared_collection_resolver == null:
		_shared_collection_resolver = CollectionItemResolverScript.new()
	return _shared_collection_resolver
