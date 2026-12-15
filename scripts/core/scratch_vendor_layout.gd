extends RefCounted

const KEY := "scratch_vendor_layout"


static func on_display(run: RunState, id: String) -> bool:
	if not run.narrative_flags.has(KEY): return true
	var layout: Dictionary = run.narrative_flags[KEY]
	return not layout.placing.has(id) and (layout.glass.has(id) or layout.binder.has(id))


static func remove_print(run: RunState, id: String) -> void:
	if not run.narrative_flags.has(KEY): return
	var layout: Dictionary = run.narrative_flags[KEY]
	for slots: Array in [layout.glass,layout.binder]:
		var index := slots.find(id)
		if index >= 0: slots[index] = ""


static func place(slots: Array, id: String) -> void:
	var vacancy := slots.find("")
	if vacancy >= 0: slots[vacancy] = id
	else: slots.append(id)
