extends RefCounted

# Decision: what the run solver would do next, and why, in one dictionary.
# Every policy and brain returns one. The test harness sends `command`; the
# Crystal Ball shows `intent` + `params` through data/crystal_ball/tips.json.
#
# {
#   "command": "click_object casino_fixture:cage_counter",   # harness command string, unchanged format
#   "intent": "buy_chips",                                    # tips.json key, "" for housekeeping
#   "target": "casino_fixture:cage_counter",                  # object/choice/node id, may be ""
#   "params": {"place": "", "person": "", "game": "", "item": "", "label": "Cage"},
#   "milestone": "gold.chips",                                # milestones.json row id this step serves, may be ""
# }
#
# Housekeeping commands (wait, key Enter, skip scene, scroll, close overlay,
# coach dismiss, setup and menus) carry intent "" and never change the tip.

const INTENTS := [
	"travel_to", "go_to", "talk_to", "choose", "game_action", "play_game",
	"buy_chips", "cash_chips", "find_invite", "take_invite", "earn_tier", "claim_card",
	"answer_rourke", "rourke_walk", "rourke_search", "rourke_interrogation", "win_duel",
	"cool_off", "sober_up", "rest", "raise_cash",
	"sell_item", "stash_item", "use_item", "buy_item", "take_loan", "pay_debt", "pay_cage_marker", "leave_now",
	"peek", "lookaway", "count_cards", "meet_crew", "recruit", "crew_audit", "crew_plan",
	"crew_schedule", "crew_cart", "crew_live", "crew_prompt", "crew_getaway", "check_ball", "steady",
	"collect_check_machine", "collect_buy", "collect_trade", "collect_fund", "collect_visit_vince",
	"collect_wait_machine", "collect_wait_vince", "collect_restock", "collect_find_tip", "collect_leave_machine",
	"collect_rotate",
	"chase_open_pack", "chase_open_box", "chase_legacy",
	"draw_rumor", "draw_find_silas", "draw_tip", "draw_handle", "draw_wait",
	"draw_slip", "draw_settle", "draw_paid", "draw_save_cash",
]
const PARAM_KEYS := ["place", "person", "game", "item", "label"]


static func make(command: String, intent: String = "", target: String = "", params: Dictionary = {}, milestone: String = "") -> Dictionary:
	var clean_params := {}
	for key in PARAM_KEYS:
		clean_params[key] = str(params.get(key, ""))
	return {"command": command, "intent": intent, "target": target, "params": clean_params, "milestone": milestone}


static func housekeeping(command: String) -> Dictionary:
	return make(command)


static func command_of(decision: Variant) -> String:
	if typeof(decision) == TYPE_STRING:
		return str(decision)
	if typeof(decision) == TYPE_DICTIONARY:
		return str((decision as Dictionary).get("command", ""))
	return ""


static func intent_of(decision: Variant) -> String:
	return str((decision as Dictionary).get("intent", "")) if typeof(decision) == TYPE_DICTIONARY else ""


static func is_housekeeping(decision: Variant) -> bool:
	return intent_of(decision).is_empty()


# Fill an intent from the command's form when a policy didn't annotate one.
# label_lookup: object/choice/node id -> visible label, from the public view.
static func infer(command: String, label_lookup: Dictionary) -> Dictionary:
	var parts := command.split(" ", false, 1)
	var verb := parts[0] if parts.size() > 0 else ""
	var arg := parts[1] if parts.size() > 1 else ""
	var label := str(label_lookup.get(arg, ""))
	match verb:
		"click_object":
			if arg.begins_with("travel:"):
				return make(command, "travel_to", arg, {"place": label})
			return make(command, "go_to", arg, {"label": label})
		"click_choice":
			return make(command, "choose", arg, {"label": label})
		"click_action":
			return make(command, "game_action", arg, {"label": label})
		"click_map_node", "travel":
			return make(command, "travel_to", arg, {"place": label})
	return housekeeping(command)
