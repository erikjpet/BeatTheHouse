extends SceneTree

const Meta := preload("res://scripts/core/meta_collection_service.gd")
const Durable := preload("res://scripts/core/durable_store.gd")
const BarArt := preload("res://scripts/ui/bar_interior_art.gd")
const Rng := preload("res://scripts/core/rng_stream.gd")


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
	var finds: Array[Dictionary] = []
	room.numbered_bottle_landed.connect(func(index: int, _point: Vector2, fall_energy: float) -> void:
		landed[index] = fall_energy
	)
	room.numbered_bottles_dropped.connect(func(indices: Array[int]) -> void:
		var saved := meta.record_dive_bar_bottles(indices.size())
		room.bottle_label_count = saved.count
		finds.append_array(saved.rewards)
	)
	var tapped_upper := room.tap_numbered_bottle(room.bottle_center(1))
	var tapped_lower := room.tap_numbered_bottle(room.bottle_center(14))
	var showed_shatter := false
	for step in range(240):
		room.update_bottles(1.0 / 60.0)
		showed_shatter = showed_shatter or not room._counter_splashes.is_empty()
	const SAMPLE_DROPS := 15_000
	var result := meta.record_dive_bar_bottles(SAMPLE_DROPS - 2)
	finds.append_array(result.rewards)
	var after := meta.snapshot()
	var reloaded := Meta.new()
	reloaded.load()
	var committed := reloaded.snapshot()
	reloaded._store["dive_bar_change_cents"] = 99
	var before_failed_payout := reloaded.snapshot()
	Durable.debug_force_write_failure = true
	var failure := reloaded.record_dive_bar_bottles(_next_change_distance(reloaded))
	Durable.debug_force_write_failure = false
	var kinds := {}
	var products := {}
	var offsets := {}
	var valid := true
	var change := int(before.dive_bar_change_cents)
	var expected_gold := 0
	var denominations := {}
	var payouts := 0
	var carried_change := false
	for reward: Dictionary in result.rewards:
		valid = valid and not offsets.has(reward.drop_offset)
		offsets[reward.drop_offset] = true
	for reward: Dictionary in finds:
		var kind: String = reward.kind
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		if kind == "change":
			var cents := int(reward.cents)
			denominations[cents] = true
			var subtotal := change + cents
			var payout := int(subtotal >= Meta.DIVE_BAR_CHANGE_TARGET)
			change = subtotal % Meta.DIVE_BAR_CHANGE_TARGET
			valid = valid and cents in Meta.DIVE_BAR_DENOMINATIONS and int(reward.change_cents) == change
			valid = valid and int(reward.gold_awarded) == payout
			payouts += payout
			carried_change = carried_change or (payout > 0 and change > 0)
			expected_gold += payout
		elif kind == "gold":
			expected_gold += 1
		elif kind == "item":
			valid = valid and _has_instance(after.owned_instances, reward.instance_id)
		elif kind == "ticket":
			valid = valid and _has_instance(after.unopened_bags, reward.instance_id)
			products[reward.product] = true
	valid = valid and tapped_upper and tapped_lower and landed.size() == 2
	valid = valid and landed.has(1) and landed.has(14) and float(landed[1]) > float(landed[14])
	valid = valid and room.bottle_labels[1] == first + 2 and room.bottle_labels[14] == first + 2
	valid = valid and showed_shatter and room._counter_splashes.is_empty()
	valid = valid and result.ok and result.count == first + SAMPLE_DROPS and kinds.size() == 4 and products.size() == 3
	valid = valid and denominations.size() == 3 and payouts > 1 and carried_change
	valid = valid and int(kinds.get("change", 0)) > 2 * (finds.size() - int(kinds.get("change", 0)))
	valid = valid and int(after.dive_bar_change_cents) == change and int(after.gold_balance) - int(before.gold_balance) == expected_gold
	valid = valid and committed.dive_bar_bottles_dropped == after.dive_bar_bottles_dropped
	valid = valid and committed.gold_balance == after.gold_balance
	valid = valid and committed.dive_bar_change_cents == after.dive_bar_change_cents
	valid = valid and committed.owned_instances.size() == after.owned_instances.size()
	valid = valid and committed.unopened_bags.size() == after.unopened_bags.size()
	valid = valid and not failure.ok and reloaded.snapshot() == before_failed_payout
	var after_failure := Meta.new()
	after_failure.load()
	valid = valid and after_failure.snapshot() == committed
	room.free()
	if not valid:
		push_error("Dive Bar reward check failed. Landings: %s, count: %d, kinds: %s, products: %s, payouts: %d, change: %d, save failure rejected: %s." % [
			landed, result.count, kinds, products, payouts, change, not failure.ok,
		])
	quit(0 if valid else 1)


func _next_change_distance(meta: MetaCollectionService) -> int:
	var roll := RandomNumberGenerator.new()
	var profile: String = meta.ticket_shelf().profile_namespace
	var first := meta.dive_bar_bottles_dropped()
	for offset in range(1, Meta.DIVE_BAR_REWARD_SLOTS + 1):
		roll.seed = Rng.derive_seed(1, 1, "%s/dive-bar/%d" % [profile, first + offset])
		var outcome := roll.randi_range(0, Meta.DIVE_BAR_REWARD_SLOTS - 1)
		if outcome >= Meta.DIVE_BAR_RARE_SLOTS and outcome < Meta.DIVE_BAR_RARE_SLOTS + Meta.DIVE_BAR_CHANGE_SLOTS:
			return offset
	return 0


func _has_instance(rows: Array, instance_id: int) -> bool:
	for row: Dictionary in rows:
		if int(row.instance_id) == instance_id:
			return true
	return false
