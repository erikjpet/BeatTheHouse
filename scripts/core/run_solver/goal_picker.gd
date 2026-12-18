extends RefCounted

const GOLD := "gold_card"
const ROURKE := "rourke_duel"
const CREW := "crew_heist"
const FIRST_NIGHT := "first_night"
const CONFIG_PATH := "res://data/crystal_ball/config.json"

static var _config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))


static func pick(view: Dictionary, memory: Dictionary) -> String:
	return str(evaluate(view, memory)["goal"])


static func locked_goal(run: Dictionary) -> String:
	if bool(run.get("showdown_pending", false)) or bool(run.get("showdown_active", false)):
		return ROURKE
	if str(run.get("crew_heist_status", "")) in ["locked", "setup", "play", "interview", "getaway"]:
		return CREW
	return FIRST_NIGHT if bool(run.get("tutorial", false)) else ""


static func evaluate(view: Dictionary, memory: Dictionary, next_stops: Dictionary = {}, preferred_goal: String = "") -> Dictionary:
	var run: Dictionary = view.get("run", {})
	var locked := locked_goal(run)
	if locked == FIRST_NIGHT:
		return {"goal": FIRST_NIGHT, "scores": {}}
	var rules: Dictionary = _config["goal_picker"]
	var hud: Dictionary = view.get("status_hud", {})
	var cash := int(run.get("cash", hud.get("bankroll", 0)))
	var chips := int(run.get("grand_casino_chips", hud.get("chips", 0)))
	var heat := int(run.get("heat", hud.get("heat_level", 0)))
	var items: Array = view.get("inventory", {}).get("carried", view.get("inventory", {}).get("items", []))
	var sale_value := 0
	var cheat_tools := 0
	for item: Dictionary in items:
		sale_value += int(item.get("sale_price", 0)) * maxi(1, int(item.get("count", item.get("quantity", 1))))
		if bool(item.get("cheat_tool", false)):
			cheat_tools += 1

	var rourke: Dictionary = rules["rourke"]
	var cheat_modifier := 0
	if not bool(run.get("cheats_disabled", false)):
		cheat_modifier = mini(cheat_tools * int(rourke["cheat_tool_each"]), int(rourke["cheat_tool_cap"]))
	var gold: Dictionary = rules["gold"]
	var card_step := maxi(0, ["none", "bronze", "silver", "gold"].find(str(run.get("players_card_tier", "none"))))
	var gold_score := int(gold["base"]) + int(gold["card_tier_step"]) * card_step
	if cash + chips >= int(gold["liquid_floor"]):
		gold_score += int(gold["liquid_bonus"])
	gold_score -= maxi(0, heat - int(gold["heat_free"])) * int(gold["heat_penalty_per_point"])
	gold_score -= cheat_modifier
	if bool(gold["cheat_record_zero"]) and bool(run.get("cheat_recorded", false)):
		gold_score = 0

	var rourke_score := int(rourke["base"]) + cheat_modifier
	if heat >= int(rourke["heat_band"][0]) and heat <= int(rourke["heat_band"][1]):
		rourke_score += int(rourke["heat_band_bonus"])
	if chips >= int(rourke["chips_floor"]):
		rourke_score += int(rourke["chips_bonus"])

	var crew: Dictionary = rules["crew"]
	var crew_score := int(crew["base"])
	var associate := int(crew["standing"]["ASSOCIATE"])
	var inner_circle := int(crew["standing"]["INNER_CIRCLE"])
	var reputation := int(run.get("crew_reputation", 0))
	crew_score += roundi(remap(clampi(reputation, 0, inner_circle), 0, inner_circle, 0, inner_circle - associate))
	crew_score += int(run.get("crew_recruits", 0)) * int(crew["recruit_each"])
	var done: Dictionary = memory.get("crystal_ball", {}).get("done", {})
	if bool(run.get("audit_read", false)) or bool(done.get("crew_audit", false)):
		crew_score -= int(crew["audit_read"])
	if bool(run.get("bishop_met", false)) or bool(done.get("crew_meet", false)):
		crew_score -= int(crew["bishop_met"])

	var scores := {GOLD: gold_score, ROURKE: rourke_score, CREW: crew_score}
	var best := ""
	var tie_order: Array = rules["tie_order"]
	for key: String in tie_order:
		var stop: Dictionary = next_stops.get(key, {})
		if int(stop.get("cost", 0)) > cash + sale_value:
			scores[key] -= int(rules["fare_unpayable_penalty"])
		scores[key] = clampi(int(scores[key]), 0, 100)
		if best.is_empty() or scores[key] > scores[best]:
			best = key
	var previous := str(memory.get("goal", ""))
	if scores.has(previous) and int(scores[best]) - int(scores[previous]) < int(rules["hysteresis"]):
		best = previous
	if scores.has(preferred_goal):
		best = preferred_goal
	return {"goal": best if locked.is_empty() else locked, "scores": scores}
