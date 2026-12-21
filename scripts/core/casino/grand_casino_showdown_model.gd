class_name GrandCasinoShowdownModel
extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


const CREW_LENDER_ID := "the_crew"
const WIN_SCORE := 4
const LOSS_SCORE := -3
const PASS_SCORE := -1
const TIMING_FLAG := "grand_casino_showdown_timing"
const TIMING_STEPS := ["face_rourke", "trick_2", "trick_3", "trick_4", "finish_escort"]
const ROUNDS := 5
const LEGACY_STEPS := ["walk", "pat_down", "answer_1", "answer_2", "answer_3"]


static func valid_score(value: Variant) -> int:
	# JSON numbers may come back as floats. Require an exact stake before converting.
	if typeof(value) in [TYPE_INT, TYPE_FLOAT]:
		for score in [WIN_SCORE, LOSS_SCORE, PASS_SCORE]:
			if value == score:
				return score
	return 0


static func trick_index(flags: Dictionary) -> int:
	var saved := JsonCoerceScript._copy_dict(flags.get(TIMING_FLAG, {}))
	# A direct start at the table (Night Bus) takes the chair without a game.
	# Saves with an old reply have already earned their final game bonus.
	if saved.get("face_rourke", -1) == 0 or saved.has("finish_escort") \
			or saved.has("answer_1") or saved.has("answer_2") or saved.has("answer_3") \
			or int(flags.get("grand_casino_showdown_interrogation_beat", 0)) > 0 \
			or not JsonCoerceScript._copy_array(flags.get("grand_casino_showdown_interrogation_answers", [])).is_empty():
		return ROUNDS
	# In older escorts the walk and search each included a scored game.
	var played := int(saved.has("walk")) + int(saved.has("pat_down")) + int(saved.has("face_rourke"))
	# Older saves can lack the timing dictionary even after entering the room.
	if flags.get("grand_casino_showdown_step") == "interrogation":
		played = maxi(1, played)
	for i in range(1, ROUNDS):
		if saved.has(TIMING_STEPS[i]):
			played = maxi(played, i + 1)
	return played


static func next_trick_id(flags: Dictionary) -> String:
	return TIMING_STEPS[mini(trick_index(flags), ROUNDS - 1)]


static func player_bonus(flags: Dictionary) -> int:
	return _bonus(flags, true)


static func rourke_bonus(flags: Dictionary) -> int:
	return _bonus(flags, false)


static func _bonus(flags: Dictionary, for_player: bool) -> int:
	var outcomes := JsonCoerceScript._copy_dict(flags.get(TIMING_FLAG, {}))
	var bonus := 0
	for step in TIMING_STEPS + LEGACY_STEPS:
		var saved: Variant = outcomes.get(step, 0)
		var score := valid_score(saved)
		if typeof(saved) == TYPE_BOOL:
			# Older saves only awarded a normal win for a successful press.
			score = WIN_SCORE if saved else 0
		elif typeof(saved) in [TYPE_INT, TYPE_FLOAT] and (saved == WIN_SCORE * 2 or saved == LOSS_SCORE * 2):
			# Preserve completed high-stakes games from the five-game escort.
			score = int(saved)
		bonus += maxi(0, score if for_player else -score)
	return bonus


static func crew_interacted(flags: Dictionary, debts: Array) -> bool:
	for flag_id in [
		"crew_marker_open",
		"crew_favor_pending",
		"crew_favor_completed",
		"crew_favor_refused",
		"crew_marker_clear",
		"crew_marker_converted_to_cash",
	]:
		if bool(flags.get(flag_id, false)):
			return true
	for debt_value in debts:
		if typeof(debt_value) != TYPE_DICTIONARY:
			continue
		if str((debt_value as Dictionary).get("lender_id", "")) == CREW_LENDER_ID:
			return true
	return false


static func pat_down(inventory: Array, config: Dictionary, watched_cheat: bool) -> Dictionary:
	var contraband_ids: Array = []
	var surveillance_ids: Array = []
	for item_value in inventory:
		var item_id := str((item_value as Dictionary).get("id", "") if item_value is Dictionary else item_value).strip_edges()
		var classification_id := item_classification_id(item_id, config)
		if classification_id == "contraband" and not contraband_ids.has(item_id):
			contraband_ids.append(item_id)
		elif classification_id == "surveillance" and not surveillance_ids.has(item_id):
			surveillance_ids.append(item_id)
	var carried: Array = contraband_ids.duplicate()
	for item_id in surveillance_ids:
		if not carried.has(item_id):
			carried.append(item_id)
	var blatant_min := maxi(1, int(config.get("blatant_min_items", 3)))
	var tier := "clean"
	if contraband_ids.size() >= blatant_min or watched_cheat and not contraband_ids.is_empty():
		tier = "blatant"
	elif not surveillance_ids.is_empty() or contraband_ids.size() >= 2:
		tier = "serious"
	elif contraband_ids.size() == 1:
		tier = "minor"
	return {
		"tier": tier,
		"contraband_items": contraband_ids,
		"surveillance_items": surveillance_ids,
		"classified_items": carried,
		"confiscated_items": [] if tier == "clean" else carried.duplicate(),
		"handicap": maxi(0, int(config.get("serious_handicap", 18))) if tier == "serious" else 0,
		"watched_escalation": watched_cheat and not contraband_ids.is_empty(),
	}


static func build_duel_terms(snapshot: Dictionary, pat_down_data: Dictionary, answers: Array, evidence_ids: Array, config: Dictionary) -> Dictionary:
	# Only legacy saves carry answers. Keep the benefits and penalties already earned.
	var response_total := 0
	var edge_count := 0
	var answer_ids: Array = []
	for answer_value in answers:
		if typeof(answer_value) != TYPE_DICTIONARY:
			continue
		var answer: Dictionary = answer_value
		response_total += int(answer.get("strength", 0))
		var choice_id := str(answer.get("choice_id", ""))
		answer_ids.append(choice_id)
		if choice_id == "take_the_edge":
			edge_count += 1
	var response_modifier := int(round(float(response_total) / float(maxi(1, answer_ids.size()))))
	var modifiers := JsonCoerceScript._copy_dict(snapshot.get("modifiers", {}))
	var pat_down_handicap := maxi(0, int(pat_down_data.get("handicap", 0)))
	var leverage := (
		response_modifier
		+ int(modifiers.get("prior_boss_event_modifier", 0))
		- int(modifiers.get("heat_penalty", 0))
		- int(modifiers.get("evidence_penalty", 0))
		- int(modifiers.get("alcohol_debt_penalty", 0))
		- pat_down_handicap
	)
	var base_stack := maxi(25, int(config.get("base_stack", 100)))
	var player_chips := player_bonus(snapshot)
	var rourke_chips := rourke_bonus(snapshot)
	var player_stack := maxi(25, base_stack + leverage) + player_chips
	var aggression := clampi(
		1
		+ int(floor(float(int(modifiers.get("heat_penalty", 0))) / 8.0))
		+ int(floor(float(int(modifiers.get("evidence_penalty", 0))) / 10.0))
		+ edge_count
		+ (1 if str(pat_down_data.get("tier", "clean")) == "serious" else 0),
		1,
		5
	)
	var cheat_level := clampi(
		(2 if bool(snapshot.get("watched_cheat", false)) else 1 if bool(snapshot.get("cheat_evidence", false)) else 0)
		+ (1 if edge_count > 0 else 0)
		+ (1 if str(pat_down_data.get("tier", "clean")) == "serious" else 0),
		0,
		3
	)
	var margin_thresholds := JsonCoerceScript._copy_dict(config.get("margin_thresholds", {}))
	if margin_thresholds.is_empty():
		margin_thresholds = {"walk_out_clean_min": 12, "shown_the_door_min": -8}
	return {
		"version": 1,
		"player_bonus": player_chips,
		"rourke_bonus": rourke_chips,
		"starting_stacks": {
			"player": player_stack,
			"rourke": base_stack + aggression * maxi(1, int(config.get("rourke_stack_per_aggression", 5))) + rourke_chips,
		},
		"handicaps": {
			"player": pat_down_handicap,
			"forced_ante": maxi(0, int(config.get("serious_forced_ante", 5))) if str(pat_down_data.get("tier", "clean")) == "serious" else 0,
		},
		"rourke_aggression": aggression,
		"rourke_cheat_level": cheat_level,
		"margin_thresholds": margin_thresholds,
		"rules": JsonCoerceScript._copy_dict(config.get("rules", {})),
		"edge_catalog": JsonCoerceScript._copy_array(config.get("edge_catalog", [])),
		"barks": JsonCoerceScript._copy_dict(config.get("barks", {})),
		"pat_down": pat_down_data.duplicate(true),
		"interrogation": {
			"evidence_ids": evidence_ids.duplicate(true),
			"answer_ids": answer_ids,
			"answers": answers.duplicate(true),
			"response_modifier": response_modifier,
			"leverage": leverage,
		},
	}


static func item_classification_id(item_id: String, config: Dictionary) -> String:
	var clean_id := item_id.strip_edges()
	if clean_id.is_empty():
		return ""
	for classification_value in JsonCoerceScript._copy_array(config.get("classifications", [])):
		if typeof(classification_value) != TYPE_DICTIONARY:
			continue
		var classification: Dictionary = classification_value
		if JsonCoerceScript._copy_array(classification.get("item_ids", [])).has(clean_id):
			return str(classification.get("id", "")).strip_edges().to_lower()
	return ""


static func item_forbidden_by_pat_down(item_id: String, config: Dictionary) -> bool:
	return ["contraband", "surveillance"].has(item_classification_id(item_id, config))
