extends RefCounted


static func apply(run: RunState, item: Variant, reason: String) -> void:
	# Other acquisition effects already settle in the action's deltas.
	if reason == "from_home" and item is Dictionary and item.id == "creased_luck_card":
		run.change_baseline_luck(int(item.get("effect", {}).get("baseline_luck_delta", 0)))
