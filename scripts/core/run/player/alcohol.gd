extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


static func change_pending_drunk_absorption(run: RunState, delta: int) -> void:
	if delta >= 0:
		if delta > 0:
			queue_drunk_absorption(run, delta)
		return
	var remaining_reduction := maxi(0, -delta)
	if remaining_reduction <= 0 or run.pending_drunk_absorption.is_empty():
		return
	var next_queue: Array = []
	for entry_value in run.pending_drunk_absorption:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = (entry_value as Dictionary).duplicate(true)
		var remaining := maxi(0, int(entry.get("remaining", 0)))
		if remaining_reduction > 0:
			var removed := mini(remaining, remaining_reduction)
			remaining -= removed
			remaining_reduction -= removed
		if remaining > 0:
			entry["remaining"] = remaining
			next_queue.append(entry)
	run.pending_drunk_absorption = next_queue


static func update_drunk_absorption(run: RunState, now_msec: int = -1) -> Dictionary:
	if run.pending_drunk_absorption.is_empty():
		return {
			"applied": 0,
			"pending": 0,
			"active": false,
		}
	if now_msec < 0:
		now_msec = run.simulation_time_msec()
	var applied := 0
	var next_queue: Array = []
	for entry_value in run.pending_drunk_absorption:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = (entry_value as Dictionary).duplicate(true)
		var remaining := maxi(0, int(entry.get("remaining", 0)))
		var interval := maxi(1, int(entry.get("interval_msec", RunState.DRUNK_ABSORPTION_INTERVAL_MSEC)))
		var next_msec := int(entry.get("next_msec", now_msec + interval))
		if remaining <= 0:
			continue
		while remaining > 0 and run.drunk_level < RunState.ALCOHOL_MAX and now_msec >= next_msec:
			var step := mini(remaining, RunState.DRUNK_ABSORPTION_POINTS_PER_INTERVAL)
			step = mini(step, RunState.ALCOHOL_MAX - run.drunk_level)
			set_drunk_level(run, run.drunk_level + step)
			remaining -= step
			applied += step
			next_msec += interval
		if remaining > 0 and run.drunk_level < RunState.ALCOHOL_MAX:
			entry["remaining"] = remaining
			entry["next_msec"] = next_msec
			entry["interval_msec"] = interval
			next_queue.append(entry)
	run.pending_drunk_absorption = next_queue
	return {
		"applied": applied,
		"pending": run.pending_drunk_absorption_amount(),
		"active": run.has_pending_drunk_absorption(),
	}


static func queue_drunk_absorption(run: RunState, amount: int) -> void:
	var capacity := maxi(0, RunState.ALCOHOL_MAX - run.drunk_level - run.pending_drunk_absorption_amount())
	var queued := mini(maxi(0, amount), capacity)
	if queued <= 0:
		return
	var immediate := mini(queued, RunState.DRUNK_ABSORPTION_INITIAL_POINTS)
	if immediate > 0:
		set_drunk_level(run, run.drunk_level + immediate)
		queued -= immediate
	if queued <= 0:
		return
	var now_msec := run.simulation_time_msec()
	var next_msec := now_msec + RunState.DRUNK_ABSORPTION_INTERVAL_MSEC
	for entry_value in run.pending_drunk_absorption:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value as Dictionary
		var queued_msec := int(entry.get("queued_msec", 0))
		if queued_msec > 0 and now_msec - queued_msec <= RunState.DRUNK_ABSORPTION_STACK_GRACE_MSEC:
			next_msec = int(entry.get("next_msec", next_msec))
			break
	run.pending_drunk_absorption.append({
		"remaining": queued,
		"interval_msec": RunState.DRUNK_ABSORPTION_INTERVAL_MSEC,
		"next_msec": next_msec,
		"queued_msec": now_msec,
	})


static func set_drunk_level(run: RunState, next_level: int) -> void:
	var previous_level := run.drunk_level
	run.drunk_level = clampi(next_level, 0, RunState.ALCOHOL_MAX)
	if run.is_tutorial_run() \
			and previous_level <= RunState.TUTORIAL_DRUNK_COFFEE_THRESHOLD \
			and run.drunk_level > RunState.TUTORIAL_DRUNK_COFFEE_THRESHOLD:
		_publish_tutorial_drunk_coffee_intervention(run, previous_level, run.drunk_level)


static func _publish_tutorial_drunk_coffee_intervention(run: RunState, previous_level: int, current_level: int) -> void:
	var already_owned := run.inventory.has(RunState.TUTORIAL_DRUNK_COFFEE_ITEM_ID)
	RunState.ItemGrants.grant(run, RunState.TUTORIAL_DRUNK_COFFEE_ITEM_ID, "story")
	var serial := int(run.narrative_flags.get("tutorial_drunk_coffee_intervention_serial", 0)) + 1
	run.narrative_flags["tutorial_drunk_coffee_intervention_serial"] = serial
	var pending: Array = JsonCoerceScript._copy_array(run.narrative_flags.get(RunState.TUTORIAL_DRUNK_COFFEE_PENDING_FLAG, []))
	pending.append({
		"serial": serial,
		"previous_level": previous_level,
		"current_level": current_level,
		"threshold": RunState.TUTORIAL_DRUNK_COFFEE_THRESHOLD,
		"item_id": RunState.TUTORIAL_DRUNK_COFFEE_ITEM_ID,
		"item_granted": not already_owned,
	})
	run.narrative_flags[RunState.TUTORIAL_DRUNK_COFFEE_PENDING_FLAG] = pending
	run.log_story({
		"type": "tutorial_drunk_coffee_intervention",
		"drunk_before": previous_level,
		"drunk_after": current_level,
		"item_id": RunState.TUTORIAL_DRUNK_COFFEE_ITEM_ID,
		"item_granted": not already_owned,
		"message": "Pal steps in with coffee after Drunk crosses 33%.",
	})


static func alcohol_heat_multiplier(run: RunState) -> float:
	var multiplier := 1.0
	if run.drunk_level >= 85:
		multiplier += 0.42
	elif run.drunk_level >= 65:
		multiplier += 0.30
	elif run.drunk_level >= 45:
		multiplier += 0.20
	elif run.drunk_level >= 30:
		multiplier += 0.14
	elif run.drunk_level >= 12:
		multiplier += 0.08
	var dependency_gap := maxi(0, run.alcoholic_level - run.drunk_level)
	if dependency_gap >= 60:
		multiplier += 0.15
	elif dependency_gap >= 30:
		multiplier += 0.10
	return multiplier


static func alcohol_pressure_summary(run: RunState) -> String:
	var luck := run.effective_luck()
	var luck_text := "luck %+d" % luck if luck != 0 else "luck steady"
	var time_text := ""
	if run.drunk_level > 0:
		time_text = ", world %d%% speed" % run.drunk_time_scale_percent()
	var pending := run.pending_drunk_absorption_amount()
	if pending > 0:
		return "%s; drink still kicking in +%d, %s%s." % [run.alcohol_condition_label().capitalize(), pending, luck_text, time_text]
	if run.alcoholic_level > run.drunk_level:
		return "%s; need outpaces drink, %s%s." % [run.alcohol_condition_label().capitalize(), luck_text, time_text]
	if run.drunk_level > 0:
		return "%s; %s, heat rises faster%s." % [run.alcohol_condition_label().capitalize(), luck_text, time_text]
	return "Sober; %s." % luck_text


static func normalize_pending_drunk_absorption(entries: Array) -> Array:
	var result: Array = []
	var now_msec := 0
	for entry_value in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value as Dictionary
		var remaining := maxi(0, int(entry.get("remaining", 0)))
		if remaining <= 0:
			continue
		var interval := maxi(1, int(entry.get("interval_msec", RunState.DRUNK_ABSORPTION_INTERVAL_MSEC)))
		var next_msec := int(entry.get("next_msec", now_msec + interval))
		if next_msec <= 0:
			next_msec = now_msec + interval
		var queued_msec := int(entry.get("queued_msec", now_msec))
		if queued_msec <= 0:
			queued_msec = maxi(0, next_msec - interval)
		result.append({
			"remaining": remaining,
			"interval_msec": interval,
			"next_msec": next_msec,
			"queued_msec": queued_msec,
		})
	return result
