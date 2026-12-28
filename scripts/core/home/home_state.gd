extends RefCounted


# Build a read-only view at the room boundary. Run storage belongs to the
# run, even when it holds the resolved copy of a collection item.
static func build(run: RunState, service: MetaCollectionService, between: bool) -> Dictionary:
	var tier := str(run.current_environment.get("archetype_id", ""))
	var owned := between or bool(run.home_state.get("owned", false))
	var row: Dictionary = service.housing_definition(tier) if service != null else CollectionItemResolver.new().meta_home_config().housing.get(tier, {})
	var collection: Dictionary = service.presentation_snapshot() if owned and service != null else {}
	var containers: Array
	if owned and service != null:
		var rows: Variant = null if between else run.challenge_modifiers().get("meta_collection_containers")
		if rows is not Array:
			rows = service.carried_container_rows()
		containers = rows.slice(0, 3)
		if not between and not containers.is_empty():
			containers[0].item_id = RunState._inventory_item_id(RunState.ItemGrants.CarryRules.chosen(run))
	else:
		containers = run.current_home_containers()
	if not owned and not run.is_tutorial_run() and containers.is_empty():
		containers.append({"id": "away", "item_id": "bag"})
	var icons := {}
	for slot in collection.get("shown", {}):
		var item := service._owned_instance(int(collection.shown[slot]))
		if not item.is_empty():
			icons[slot] = service._collection_resolver().item_definition(item.itemdef_id).get("icon_key", "")
	return {
		"icons": icons,
		"row": row, "owned": owned, "between": between,
		"tutorial": not between and run.is_tutorial_run(),
		"containers": containers,
		"shown": collection.get("shown", {}),
		"bags": collection.get("unopened_bags", []),
		"next": service.next_housing_upgrade() if owned and service != null else {},
		"rent": {} if owned else run.home_tenure_action_status(),
		"bill": "" if owned else run.home_status_summary(),
	}
