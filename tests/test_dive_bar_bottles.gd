extends SceneTree

const Meta := preload("res://scripts/core/collection/meta_collection_service.gd")
const Durable := preload("res://scripts/core/persistence/durable_store.gd")
const BarArt := preload("res://scripts/ui/bar_interior_art.gd")
const Menu := preload("res://scripts/ui/main_menu_room.gd")
const Splash := preload("res://scripts/ui/dive_bar/dive_bar_bottle_splash.gd")
const Rng := preload("res://scripts/core/rng_stream.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var input_ok: bool = await _check_touch_input()
	var splashes_ok := _check_splash_variation()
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
	var valid := input_ok and splashes_ok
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
	var batch_ok := _check_swipe_save(after_failure)
	valid = valid and batch_ok
	room.free()
	await process_frame
	if not valid:
		push_error("Dive Bar reward check failed. Landings: %s, count: %d, kinds: %s, products: %s, payouts: %d, change: %d, save failure rejected: %s." % [
			landed, result.count, kinds, products, payouts, change, not failure.ok,
		])
	quit(0 if valid else 1)


func _check_touch_input() -> bool:
	var menu := Menu.new()
	menu.size = Vector2(1280, 720)
	root.add_child(menu)
	menu.configure_bottle_game(null)
	await process_frame
	var room := menu.room
	var transform := room.get_global_transform_with_canvas()
	var start: Vector2 = transform * (BarArt.ART_ORIGIN + Vector2(78, 262))
	var finish: Vector2 = transform * (BarArt.ART_ORIGIN + Vector2(755, 260))
	var tap: Vector2 = transform * (BarArt.ART_ORIGIN + room.bottle_center(4))
	_push_touch(4, tap, true)
	_push_touch(4, tap, false)
	_push_touch(6, start, true)
	_push_touch(6, finish, false, true)
	for i in range(35):
		room.update_bottles(1.0 / 60.0)
	var valid := room.bottle_label_count == 1
	_push_touch(7, start, true)
	var other_finger := InputEventScreenDrag.new()
	other_finger.index = 8
	other_finger.position = finish
	root.push_input(other_finger, true)
	for i in range(20):
		room.update_bottles(1.0 / 60.0)
	valid = valid and room.bottle_label_count == 1
	# The first bottle may already be wobbling as the finger reaches the shelf.
	room.bottle_speeds[13] = 0.25
	room.bottle_wait[13] = 0.18
	for i in range(1, 51):
		var event := InputEventScreenDrag.new()
		event.index = 7
		event.position = start.lerp(finish, i / 50.0)
		root.push_input(event, true)
		room.update_bottles(1.0 / 60.0)
	_push_touch(7, finish, false)
	for i in range(35):
		room.update_bottles(1.0 / 60.0)
	valid = valid and room.bottle_label_count == 14
	if not valid:
		push_error("Dive Bar touch tap, cancel, finger isolation or slow swipe failed with %d drops." % room.bottle_label_count)
	var portrait_actions := VBoxContainer.new()
	portrait_actions.size = Vector2(400, 450)
	root.add_child(portrait_actions)
	menu.set_portrait(true, portrait_actions)
	menu.navigation.hide()
	room.bottle_label_count = 0
	room.reset_visit()
	await process_frame
	await process_frame
	transform = room.get_global_transform_with_canvas()
	start = transform * (BarArt.ART_ORIGIN + Vector2(78, 160))
	finish = transform * (BarArt.ART_ORIGIN + Vector2(755, 159))
	_push_touch(9, start, true)
	_push_touch(9, finish, false)
	for i in range(35):
		room.update_bottles(1.0 / 60.0)
	if room.bottle_label_count != 13:
		push_error("Dive Bar portrait swipe dropped %d of 13 bottles." % room.bottle_label_count)
		valid = false
	menu.set_portrait(false, portrait_actions)
	menu.free()
	portrait_actions.free()
	return valid


func _check_swipe_save(meta: MetaCollectionService) -> bool:
	var first := meta.dive_bar_bottles_dropped()
	var roll := RandomNumberGenerator.new()
	# Pick a profile that finds change in the first bottle so its impact precedes the save.
	var seeded := false
	for candidate in range(2500):
		var profile := "%032x" % candidate
		roll.seed = Rng.derive_seed(1, 1, "%s/dive-bar/%d" % [profile, first + 1])
		var i := roll.randi_range(0, Meta.DIVE_BAR_REWARD_SLOTS - 1)
		if i >= Meta.DIVE_BAR_RARE_SLOTS and i < Meta.DIVE_BAR_RARE_SLOTS + Meta.DIVE_BAR_CHANGE_SLOTS:
			meta.ticket_shelf().profile_namespace = profile
			seeded = true
			break
	var menu := Menu.new()
	root.add_child(menu)
	menu.configure_bottle_game(meta)
	menu.hide()
	menu._bottle_touch = 4
	menu._on_bottles_dropped([1])
	var impact := Vector2(312, BarArt.COUNTER_BACK_EDGE)
	menu._on_bottle_landed(1, impact, 1.0)
	menu._on_bottles_dropped([2, 3])
	menu._save_bottle_batch_when_due()
	var valid := seeded and meta.dive_bar_bottles_dropped() == first and menu._bottle_rewards._queue.is_empty()
	menu._finish_bottle_batch()
	menu._finish_bottle_batch()
	var cold := Meta.new()
	cold.load()
	valid = valid and cold.dive_bar_bottles_dropped() == first + 3 and menu.room.bottle_label_count == first + 3
	valid = valid and cold.snapshot() == meta.snapshot()
	var rewards := menu._bottle_rewards._queue
	valid = valid and not rewards.is_empty() and rewards[0].kind == "change" and rewards[0].get("point") == Menu.ROOM_OFFSET + impact
	menu.free()
	if not valid:
		push_error("A bottle swipe saved mid-gesture, lost a break point, or failed to persist the batch once.")
	return valid


func _push_touch(index: int, point: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event, true)


func _check_splash_variation() -> bool:
	var families := {}
	var silhouettes := {}
	var valid := true
	for drop in range(50):
		var swipe_seed := (drop + 1) * 96601 + (drop % 26) * 1319 + 8009 * 26
		var splash := Splash.new(Vector2(300, 356), 2, 1.0, 0.0, swipe_seed, Vector2(82, 809))
		families[splash.family] = true
		var paths: Array = []
		for piece in splash._pieces:
			paths.append([piece.shape, piece.travel, piece.starts, piece.size])
		var silhouette := str(paths)
		valid = valid and paths.size() <= Splash.MAX_PIECES and not silhouettes.has(silhouette)
		silhouettes[silhouette] = true
	valid = valid and families.size() == Splash.RECIPES.size()
	if not valid:
		push_error("Dive Bar bursts reused paths, missed a silhouette or exceeded the particle budget.")
	return valid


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
