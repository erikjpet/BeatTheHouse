extends RefCounted
## Decide which pockets will be emptied before touching inventory. The same
## deal drives the preview, the playable boards and the saved score actions.
const Model := preload("res://scripts/core/casino/grand_casino_showdown_model.gd")
const KEY := "grand_casino_trick_deal"
const TOOLS := {
	"peek": ["coolers_cufflinks"],
	"count": ["card_counters_notes", "ledger_pencil", "scratch_pad", "odds_notebook"],
	"swap": ["foil_sleeve", "holdout_wax", "sleeve_rig", "mags_lined_sleeve"],
	"nudge": ["coin_return_shim", "timing_bracelet", "mags_nudge_dampener", "lucky_reel_grease"],
	"die": ["weighted_keyring", "dice_calipers", "false_bottom_cup", "mags_loaded_dice"],
	"ace": ["marked_cards", "edge_sort_loupe", "mags_tuned_loupe", "shoe_cut_marker"],
	"sweep": ["chip_slide_wax"],
	"tabs": ["xray_glasses", "tab_detector", "tarot_card"],
	"edge": ["edge_sort_loupe", "mags_tuned_loupe", "shoe_cut_marker"],
	"post": ["sleeve_rig", "chip_slide_wax"],
}
const ORIGINAL_DRAW := ["peek", "count", "swap", "nudge", "die", "ace", "sweep"]


static func stream(run: RunState, key: String) -> RngStream:
	var attempt := int(run.narrative_flags.get("grand_casino_showdown_attempt", 1))
	return run._create_seeded_run_rng("rourke_cheats:%d:%s" % [attempt, key])


static func preview(run: RunState) -> Dictionary:
	var rng := stream(run, "lineup")
	var available := {}
	var games := []
	var others := []
	# Prefer the two signature tricks, then other matching tools in shuffled
	# order. A second tool for the same trick stays in the player's pocket.
	for trick: String in rng.shuffled(TOOLS.keys()):
		for id: String in TOOLS[trick]:
			# A loupe, sleeve or wax can help two different tricks, but is spent only once.
			if id not in available.values() and run.grand_casino_showdown_walk_item_index(id) >= 0:
				available[trick] = id
				break
		if not available.has(trick):
			others.append(trick)
		elif available[trick] in ["coolers_cufflinks", "xray_glasses"]:
			games.push_front(trick)
		else:
			games.append(trick)
	games.append_array(others)
	games.resize(Model.ROUNDS)
	var tools := {}
	for trick: String in games:
		if available.has(trick):
			tools[trick] = available[trick]
	return {"games": rng.shuffled(games), "tools": tools}


static func lineup(run: RunState) -> Array:
	if run.narrative_flags.has(KEY):
		return run.narrative_flags[KEY].games
	# Players who already went through the old search keep their original
	# seven-game draw. They cannot be charged for tools a second time.
	if run.narrative_flags.get("grand_casino_showdown_ditch_used", false):
		return stream(run, "lineup").shuffled(ORIGINAL_DRAW).slice(0, Model.ROUNDS)
	return preview(run).games


static func tool_for(run: RunState, trick: String) -> String:
	var tools: Dictionary = run.narrative_flags.get(KEY, {}).get("tools", {})
	var id := str(tools.get(trick, ""))
	if id in TOOLS[trick] and run.grand_casino_showdown_walk_item_index(id) >= 0:
		return id
	return ""


static func spend(run: RunState, step: String) -> void:
	if not run.narrative_flags.has(KEY):
		return
	var trick: String = lineup(run)[Model.TIMING_STEPS.find(step)]
	var id := tool_for(run, trick)
	if not id.is_empty():
		run.remove_available_carried_item(id)
