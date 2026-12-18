extends SceneTree

const Meta := preload("res://scripts/core/meta_collection_service.gd")
const Durable := preload("res://scripts/core/durable_store.gd")
const BarArt := preload("res://scripts/ui/bar_interior_art.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var meta := Meta.new()
	meta.load()
	meta.ticket_shelf().profile_namespace = "a811a75e729ee3d360098c83ebd0571d"
	var before := meta.presentation_snapshot()
	var first := meta.dive_bar_bottles_dropped()
	var room := BarArt.new()
	room.bottle_label_count = first
	root.add_child(room)
	room.layer_numbered_bottles_behind_counter()
	var landed := {}
	room.numbered_bottle_landed.connect(func(index: int, _point: Vector2, fall_energy: float) -> void:
		landed[index] = fall_energy
	)
	room.numbered_bottles_dropped.connect(func(indices: Array[int]) -> void:
		var saved := meta.record_dive_bar_bottles(indices.size())
		room.bottle_label_count = saved.count
	)
	var tapped_upper := room.tap_numbered_bottle(room.bottle_center(1))
	var tapped_lower := room.tap_numbered_bottle(room.bottle_center(14))
	var showed_shatter := false
	for step in range(240):
		room.update_bottles(1.0 / 60.0)
		showed_shatter = showed_shatter or not room._counter_splashes.is_empty()
	var result := meta.record_dive_bar_bottles(148)
	var after := meta.snapshot()
	var reloaded := Meta.new()
	reloaded.load()
	var committed := reloaded.snapshot()
	Durable.debug_force_write_failure = true
	var failure := reloaded.record_dive_bar_bottles(20)
	Durable.debug_force_write_failure = false
	var kinds := {}
	var products := {}
	var offsets := {}
	var valid := true
	for reward: Dictionary in result.rewards:
		var kind: String = reward.kind
		valid = valid and not offsets.has(reward.drop_offset)
		offsets[reward.drop_offset] = true
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		if kind == "item":
			valid = valid and _has_instance(after.owned_instances, reward.instance_id)
		elif kind == "ticket":
			valid = valid and _has_instance(after.unopened_bags, reward.instance_id)
			products[reward.product] = true
	valid = valid and tapped_upper and tapped_lower and landed.size() == 2
	valid = valid and landed.has(1) and landed.has(14) and float(landed[1]) > float(landed[14])
	valid = valid and room.bottle_labels[1] == first + 2 and room.bottle_labels[14] == first + 2
	valid = valid and showed_shatter and room._counter_splashes.is_empty()
	valid = valid and result.ok and result.count == first + 150 and kinds.size() == 3 and products.size() == 3
	# The initial clicks were saved separately and can also earn gold.
	var gold_delta := int(after.gold_balance) - int(before.gold_balance)
	valid = valid and gold_delta >= int(kinds.get("gold", 0)) and gold_delta <= int(kinds.get("gold", 0)) + 2
	valid = valid and committed.dive_bar_bottles_dropped == after.dive_bar_bottles_dropped
	valid = valid and committed.gold_balance == after.gold_balance
	valid = valid and committed.owned_instances.size() == after.owned_instances.size()
	valid = valid and committed.unopened_bags.size() == after.unopened_bags.size()
	valid = valid and not failure.ok and reloaded.snapshot() == committed
	room.free()
	if not valid:
		push_error("Dive Bar reward check failed. Landings: %s, count: %d, kinds: %s, products: %s, persisted bags: %d/%d, save failure rejected: %s." % [
			landed, result.count, kinds, products, committed.unopened_bags.size(), after.unopened_bags.size(), not failure.ok,
		])
	quit(0 if valid else 1)


func _has_instance(rows: Array, instance_id: int) -> bool:
	for row: Dictionary in rows:
		if int(row.instance_id) == instance_id:
			return true
	return false
