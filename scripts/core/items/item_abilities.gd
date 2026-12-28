extends RefCounted

## The keys in effect, base_effect and the roll bindings are ability references.
## Keep the amounts on each item so old saves and live rolls use the same reader.
const PATH := "res://data/items/abilities.json"
const METADATA := ["active_item", "active_mode", "active_target", "inventory_add",
	"inventory_remove", "messages", "repair_to_item"]
const FAMILIES := {
	"slots": ["slot"], "wheel": ["roulette"], "dice": ["bar_dice", "craps"],
	"cards": ["blackjack", "baccarat", "crew_draw_poker", "video_poker"],
	"novelty": ["pull_tabs", "scratch_tickets"], "coin_pusher": ["coin_pusher"],
	"claw_machine": ["claw_machine"],
}

# Independent of the copy. Adding a row to the JSON alone must never make an
# unimplemented bonus valid. These are the keys read by each game or service.
const READERS := {
	"bar_dice video_poker": ["win_chance"],
	"video_poker": [
		"legal_win_chance", "video_poker_strategy_hint", "video_poker_holdout_perfect_msec",
		"video_poker_holdout_good_msec", "video_poker_holdout_close_msec", "video_poker_holdout_heat_delta",
		"video_poker_win_heat",
	],
	"bar_dice blackjack craps pull_tabs slot video_poker": [
		"win_bonus", "baseline_luck_delta", "carried_luck", "use_luck",
	],
	"bar_dice blackjack slot video_poker": ["loss_reduction"],
	"baccarat bar_dice blackjack claw_machine craps crew_draw_poker pull_tabs roulette slot video_poker": [
		"cheat_suspicion_delta",
	],
	"run": [
		"drunk_delta", "pending_drunk_absorption_delta", "drunk_distortion_suppression_turns", "alcohol_intake",
		"crystal_hint", "crystal_ball_hud", "exact_clock_minutes", "repair_cost",
	],
	"travel": ["travel_option_bonus", "travel_scouting_level", "sealed_package"],
	"debt": ["debt_grace_turns", "debt_default_heat_delta"],
	"home": ["container_capacity"],
	"numbers": ["numbers_bets"],
	"jazz_club": ["house_drink"],
	"rourke": ["trick_tool"],
	"blackjack": [
		"blackjack_peek_heat_delta", "blackjack_dealer_catch_chance", "blackjack_peek_loss_reduction",
		"blackjack_failed_peek_heat_absorb", "break_on_peek", "blackjack_peek_window_percent",
		"blackjack_count_tolerance", "blackjack_count_window_msec", "blackjack_count_heat_delta",
		"blackjack_count_cover", "blackjack_count_edge_bonus", "blackjack_side_bet_bonus",
		"blackjack_side_bet_loss_reduction", "blackjack_side_bet_flat_bonus",
		"blackjack_lucky_ladies_stake_multiplier", "blackjack_lucky_ladies_payout_multiplier",
		"blackjack_table_limit_multiplier", "blackjack_table_minimum_to_previous_max",
		"blackjack_basic_strategy_card",
	],
	"baccarat crew_draw_poker": [
		"baccarat_edge_sort_cue_count", "baccarat_edge_sort_memory_tolerance", "baccarat_edge_sort_heat_delta",
		"skill_cheat_drunk_memory_offset",
	],
	"bar_dice craps baccarat crew_draw_poker roulette video_poker": [
		"skill_cheat_drunk_window_offset_msec",
	],
	"roulette": [
		"roulette_past_post_perfect_msec", "roulette_past_post_good_msec", "roulette_past_post_window_msec",
		"roulette_past_post_base_heat",
	],
	"bar_dice craps": [
		"pocket_die", "hide_die", "bar_dice_controlled_roll_perfect_msec", "bar_dice_controlled_roll_close_msec",
		"bar_dice_controlled_roll_good_msec", "bar_dice_controlled_roll_meter_period_msec",
	],
	"bar_dice": ["bar_dice_controlled_roll_base_heat"],
	"scratch_tickets": [
		"restock_chance", "scratch_peek_cells", "scratch_peek_heat", "scratch_fortune_hint",
		"scratch_penalty_shields", "carry_scratch",
	],
	"pull_tabs": ["track_winner", "read_columns", "burn_ticket", "carry_tabs"],
	"claw_machine": ["show_grip"],
	"coin_pusher": [
		"strong_push", "coin_pusher_nudge_tolerance_band_delta", "vault_peek", "coin_pusher_drop_density",
		"coin_pusher_gutter_recovery_uses",
	],
	"slot": [
		"slots.win_chance", "slot_three_reel_loss_refund_percent", "slot_gold_tooth_coin_upgrade_chance",
		"slot_gold_tooth_coin_multiplier", "slot_first_bonus_bonus_percent", "slot_first_bonus_bonus_cap",
		"slot_feature_weight_bonus_percent", "slot_reel_win_weight_percent", "grease_reels", "force_bonus",
		"trip_plug", "slot_nudge_perfect_msec_bonus", "slot_split_reel_note_perfect_msec_bonus",
		"slot_cold_quarter_heat_reduction", "cold_charges", "slot_pinball_drain_cleaner_uses",
		"slot_pinball_drain_cleaner_floor_percent", "slot_pinball_drain_cleaner_award_percent",
		"slot_pinball_jackpot_magnet_uses", "slot_pinball_jackpot_magnet_award_percent",
		"slot_pinball_jackpot_magnet_progress_bonus", "slot_pinball_splitter_token_uses",
		"slot_pinball_splitter_token_extra_balls", "slot_pinball_return_spring_uses",
		"slot_pinball_return_spring_impulse", "slot_pinball_tilt_dampener_percent",
		"slot_pinball_bumper_battery_hits", "slot_pinball_bumper_battery_award_percent",
		"slot_pinball_bumper_battery_kick_percent", "slot_pinball_rubber_pegs",
		"slot_pinball_magnet_cup_radius_percent", "slot_pinball_extra_ball_token",
		"slot_pinball_plunger_tuner_width_percent", "slot_pinball_lock_jammer_uses",
	],
}

# These actions still check the actual inventory id, not a numeric modifier.
const BY_ID := {
	"carry_tabs": ["pile_of_pull_tabs"],
	"carry_scratch": ["pile_of_scratch_tickets"],
	"numbers_bets": ["numbers_slips"],
	"sealed_package": ["crew_package"],
	"grease_reels": ["lucky_reel_grease"],
	"trip_plug": ["payday_plug"],
	"force_bonus": ["cumquat_sandwich"],
	"track_winner": ["tab_detector"],
	"burn_ticket": ["tarot_card"],
	"read_columns": ["xray_glasses"],
	"vault_peek": ["xray_glasses"],
	"show_grip": ["xray_glasses", "cheap_sunglasses", "jazz_drummer_glasses"],
	"hide_die": ["false_bottom_cup"],
	"strong_push": ["weighted_keyring"],
	"house_drink": ["jazz_sax_lucky_coin", "jazz_drummer_lucky_coin", "jazz_cello_lucky_coin", "jazz_drummer_glasses"],
}
const VARIANTS := ["slots.win_chance", "use_luck", "carried_luck", "break_on_peek",
	"cold_charges", "container_capacity", "trick_tool"]

# The old slot payload transports these settings but the bell and the pinball
# simulation ignore them. Only retain the original values in their original slots.
const LEGACY := {
	"timing_bracelet": {"slots.slot_nudge_close_msec_bonus": 25},
	"split_reel_note": {"slot_split_reel_note_close_msec_bonus": 90},
	"bumper_battery": {"slots.slot_pinball_bumper_battery_up_impulse": 18},
}

static var _loaded := false
static var _rows: Dictionary = {}
static var _params: Dictionary = {}
static var _errors: Array[String] = []


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or parsed.is_empty():
		_errors.append("Missing or invalid ability catalog at " + PATH)
		return
	for key: String in parsed:
		var row: Variant = parsed[key]
		if not row is Dictionary or not row.get("games") is Array or row.games.is_empty() \
				or not row.get("params", []) is Array or str(row.get("text", "")).is_empty() \
				or str(row.get("when", "")).is_empty():
			_errors.append("Incomplete item ability: " + key)
			continue
		var consumed: Array = READERS.get(" ".join(row.games), [])
		if key not in consumed:
			_errors.append("No matching game or service reads item ability: " + key)
			continue
		for param in row.get("params", []):
			if param not in consumed or param in parsed or param in _params:
				_errors.append("Invalid item ability parameter: %s.%s" % [key, param])
			else:
				_params[param] = key
		_rows[key] = row
	for key in BY_ID.keys() + VARIANTS:
		if key not in _rows:
			_errors.append("Missing item ability: " + str(key))


static func catalog_errors() -> Array[String]:
	_load()
	return _errors.duplicate()


static func definition(key: String) -> Dictionary:
	_load()
	return _rows.get(key, {})


static func games_for(row: Dictionary, family: String) -> Array:
	var games: Array = row.get("games", [])
	if family.is_empty():
		return games
	var allowed: Array = FAMILIES.get(family, [])
	return games.filter(func(game): return game in allowed)


static func scoped_key(key: String, family: String) -> String:
	# Slots explicitly subtract the global roll bonus before weighting reels.
	return "slots.win_chance" if family == "slots" and key == "win_chance" else key


static func errors_for(item: Dictionary) -> Array[String]:
	_load()
	var errors: Array[String] = []
	var id := str(item.get("id", ""))
	var extra: Variant = item.get("abilities", [])
	if not extra is Array:
		errors.append("%s abilities must be an array." % id)
		return errors
	for key in extra:
		if not key is String or id not in BY_ID.get(key, []) or key not in _rows:
			errors.append("%s has no handler for ability %s." % [id, key])
	for key in BY_ID:
		if id in BY_ID[key] and key not in extra:
			errors.append("%s is missing its %s ability." % [id, key])
	var effect: Variant = item.get("effect", item.get("base_effect", {}))
	if not effect is Dictionary:
		errors.append("%s requires an effect dictionary." % id)
		return errors
	_check_group(id, effect, effect.get("families", {}), errors, true)
	var pairs: Variant = effect.get("synergies", [])
	if not pairs is Array:
		errors.append("%s has invalid synergies." % id)
	else:
		for pair in pairs:
			if not pair is Dictionary:
				errors.append("%s has an invalid synergy." % id)
				continue
			_check_group(id, pair.get("effects", {}), pair.get("families", {}), errors, false)
	var bindings: Variant = item.get("float_bindings", {})
	if not bindings is Dictionary:
		errors.append("%s has invalid roll bindings." % id)
	else:
		for kind in ["potency", "resonance"]:
			if not bindings.has(kind):
				continue
			var binding: Variant = bindings[kind]
			var key := str(binding.get("effect_key", "")) if binding is Dictionary else ""
			if not _numeric_key(key) or (_params.has(key) and not effect.has(_params[key])):
				errors.append("%s has an unsupported %s ability: %s." % [id, kind, key])
	return errors


static func _check_group(id: String, values: Variant, families: Variant, errors: Array[String], root: bool) -> void:
	if not values is Dictionary or not families is Dictionary:
		errors.append("%s has malformed effects or families." % id)
		return
	_check_values(id, values, "", errors, root)
	for family in families:
		if family not in FAMILIES or not families[family] is Dictionary:
			errors.append("%s has an unsupported item family: %s." % [id, family])
			continue
		_check_values(id, families[family], family, errors, false)


static func _numeric_key(key: String) -> bool:
	return key in _params or (key in _rows and key not in BY_ID and key not in VARIANTS)


static func _check_values(id: String, values: Dictionary, family: String, errors: Array[String], root: bool) -> void:
	for key: String in values:
		if root and (key in METADATA or key in ["families", "synergies"]):
			continue
		var path := key if family.is_empty() else family + "." + key
		var amount: Variant = values[key]
		if not amount is int and not amount is float:
			errors.append("%s needs a numeric amount for %s." % [id, path])
			continue
		if (root or family == "slots") and LEGACY.get(id, {}).get(path) == amount:
			continue
		if not root and key in ["baseline_luck_delta", "repair_cost", "crystal_hint", "crystal_ball_hud",
				"pocket_die", "drunk_delta", "pending_drunk_absorption_delta", "alcohol_intake",
				"drunk_distortion_suppression_turns"]:
			errors.append("%s cannot use %s as a conditional modifier." % [id, path])
			continue
		var primary: String = _params.get(key, key)
		var row: Dictionary = _rows.get(scoped_key(primary, family), {})
		if not _numeric_key(key) or not values.has(primary) or games_for(row, family).is_empty():
			errors.append("%s has an unknown or unused ability: %s." % [id, path])
			continue
		for param in row.get("params", []):
			if not values.has(param):
				errors.append("%s is missing %s for %s." % [id, param, path])


# Filter before indexing, including deferred loads and the save/keepsake readers.
static func accepted(items: Array, failures: Array = []) -> Array:
	var issues := catalog_errors()
	var valid := []
	if issues.is_empty():
		for item in items:
			if not item is Dictionary:
				issues.append("Invalid item definition.")
				continue
			var errors := errors_for(item)
			if errors.is_empty():
				valid.append(item)
			else:
				issues.append_array(errors)
	for error in issues:
		failures.append(error)
		push_error(error)
	return valid
