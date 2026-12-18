extends RefCounted

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const Opening := preload("res://scripts/core/run_solver/opening_policy.gd")
const Blackjack := preload("res://scripts/core/run_solver/blackjack_policy.gd")
const CORNER := "corner_store"
const UNDERGROUND := "small_underground_casino"
const GRAND := "grand_casino"

static var _lessons: Dictionary = _load_lessons()


static func advise(view: Dictionary, memory: Dictionary) -> Dictionary:
	var next := memory.duplicate(true)
	return {"decision": _decide(view, next), "memory": next}


static func has_ball_intro() -> bool:
	return _lessons.has("tutorial_crystal_ball_intro")


static func _decide(view: Dictionary, memory: Dictionary) -> Dictionary:
	if bool(view.get("crystal_ball_reveal_open", false)):
		return Decision.housekeeping(Opening.button(view, ["Close"]))
	var run: Dictionary = view.get("run", {})
	var done: Dictionary = run.get("flags", {}).get("tutorial_lessons_completed", {})
	var dialogue := _continue_lesson_dialogue(view)
	if not dialogue.is_empty():
		if not bool(done.get("tutorial_crystal_ball_intro", false)) and bool(done.get("tutorial_apartment_xray", false)):
			return Decision.make(dialogue, "check_ball", "crystal_ball", {"item": "Crystal Ball"}, "fn.check_ball")
		if bool(done.get("tutorial_crystal_ball_intro", false)) and not bool(done.get("tutorial_travel_corner", false)):
			return Decision.make(dialogue, "travel_to", CORNER, {"place": "Corner Store"}, "fn.corner")
		return Decision.housekeeping(dialogue)
	var coach: Dictionary = view.get("coach", {})
	var id := str(coach.get("lesson_id", "")) if bool(coach.get("visible", false)) else ""
	if id.begins_with("tutorial_recovery:"):
		id = ""
	if id == "tutorial_apartment_xray":
		var pickup := _room(view, "item:crystal_ball", ["Take", "Pick Up"])
		if pickup.is_empty():
			pickup = _room(view, "item:xray_glasses", ["Take", "Pick Up"])
		return Decision.make(pickup, "check_ball", "crystal_ball", {"item": "Crystal Ball"}, "fn.take_ball")
	if not bool(done.get("tutorial_crystal_ball_intro", false)):
		var inventory_open := bool(view.get("screen", {}).get("overlay_state", {}).get("run_inventory_visible", false))
		var labels := ["crystal_ball", "Crystal Ball"]
		if inventory_open:
			labels = ["Close", "Done", "Back"]
		elif id == "tutorial_inventory_xray":
			labels = ["Inventory"]
		var open_ball := Opening.button(view, labels)
		return Decision.make(open_ball, "check_ball", "crystal_ball", {"item": "Crystal Ball"}, "fn.check_ball")

	var environment: Dictionary = view.get("environment", {})
	var location := str(environment.get("archetype_id", ""))
	var game: Dictionary = view.get("game", {})
	if id.is_empty() and location == UNDERGROUND and game.get("phase") == "betting" \
			and bool(done.get("tutorial_blackjack_count_start", false)) and not bool(done.get("tutorial_blackjack_count_finish", false)):
		var deal := Opening.surface_action(view, ["blackjack_deal"])
		if not deal.is_empty():
			return Decision.make(deal, "count_cards", "blackjack", {"game": "Blackjack"}, "fn.peek")
	var milestone := _milestone(done, run, id, location)
	if milestone.is_empty():
		return Decision.make("", "steady")

	var command := _choice(view, milestone, id)
	if command.is_empty():
		command = _lesson_command(view, id, memory)
	if id.begins_with("tutorial_blackjack_count"):
		return Decision.make(command, "count_cards", "blackjack", {"game": "Blackjack"}, "fn.peek")
	match milestone:
		"fn.corner":
			return _travel(view, command, CORNER, "Corner Store", milestone)
		"fn.stock_up":
			var item := "Instant Coffee" if not bool(run.get("has_instant_coffee", false)) else "Ledger Pencil"
			return Decision.make(command, "buy_item" if id.begins_with("tutorial_inspect") or id.begins_with("tutorial_buy") else "take_loan",
				"", {"item": item, "place": "Corner Store"}, milestone)
		"fn.gas":
			if id == "tutorial_gas_redeem":
				return Decision.make(command, "talk_to", "character:nell", {"person": "Nell", "place": "the Gas Station"}, milestone)
			return Decision.make(command, "play_game", "pull_tabs", {"game": "Pull Tabs", "place": "the Gas Station"}, milestone)
		"fn.clean_hand":
			if id == "tutorial_parking_tip":
				return Decision.make(command, "go_to", "event:parking_lot_tip", {"label": "parking lot", "place": "Corner Store"}, milestone)
			if location in [CORNER, "gas_station_casino"]:
				return _travel(view, command, UNDERGROUND, "the Underground Casino", milestone)
			return Decision.make(command, "play_game", "blackjack", {"game": "Blackjack"}, milestone)
		"fn.peek":
			return Decision.make(command, "peek", "blackjack", {"game": "Blackjack"}, milestone)
		"fn.invite":
			return Decision.make(command, "take_invite", "tutorial_grand_casino_invitation", {"place": "the Underground Casino"}, milestone)
		"fn.grand":
			if location == GRAND and id == "tutorial_host_entry":
				return Decision.make(command, "go_to", "casino_fixture:host_desk", {"label": "host desk", "place": "the Grand"}, milestone)
			return _travel(view, command, GRAND, "the Grand", milestone)
		"fn.chips":
			return Decision.make(command, "buy_chips", "casino_fixture:cage_counter", {"place": "the Grand", "person": "Linda"}, milestone)
		"fn.bronze":
			if command.is_empty() and id.is_empty() and location == GRAND and bool(done.get("tutorial_enter_grand_table", false)):
				command = _play_bronze_hand(view, memory)
			return Decision.make(command, "earn_tier", "bronze", {"label": "Bronze", "place": "the Grand"}, milestone)
		"fn.claim":
			if command.is_empty() and id.is_empty() and bool(run.get("players_card_ready_to_claim", false)):
				if not game.is_empty():
					command = Opening.surface_action(view, ["surface_back"])
				elif location == GRAND:
					command = _room(view, "travel:grand_casino_cage", ["Enter Room"])
				elif location == "grand_casino_cage":
					command = _room(view, "casino_fixture:cage_counter", ["Inspect", "Review Standing"])
			return Decision.make(command, "claim_card", "bronze", {"label": "Bronze", "place": "the Grand", "person": "Linda"}, milestone)
	return Decision.make("", "steady")


static func _milestone(done: Dictionary, run: Dictionary, lesson_id: String, location: String) -> String:
	if not bool(done.get("tutorial_travel_corner", false)) and location != CORNER:
		return "fn.corner"
	if not bool(done.get("tutorial_family_debt", false)):
		return "fn.stock_up"
	if lesson_id.begins_with("tutorial_gas_") and not bool(done.get("tutorial_gas_redeem", false)):
		return "fn.gas"
	if not bool(done.get("tutorial_blackjack_clean_finish", false)):
		return "fn.clean_hand"
	if not bool(done.get("tutorial_blackjack_peek_finish", false)):
		return "fn.peek"
	if not bool(run.get("tutorial_invited", false)):
		return "fn.invite"
	if not bool(done.get("tutorial_host_entry", false)):
		return "fn.grand"
	if not bool(done.get("tutorial_buy_cage_chips", false)):
		return "fn.chips"
	if not bool(done.get("tutorial_earn_bronze", false)) and not bool(run.get("players_card_ready_to_claim", false)):
		return "fn.bronze"
	return "" if bool(done.get("tutorial_claim_bronze", false)) else "fn.claim"


static func _lesson_command(view: Dictionary, id: String, memory: Dictionary) -> String:
	var game: Dictionary = view.get("game", {})
	if id == "tutorial_blackjack_count_start" and game.get("phase") in ["decision", "settling"] \
			and bool(game.get("counting_enabled", false)):
		return "wait 16"
	var lesson: Dictionary = _lessons.get(id, {})
	var completion: Dictionary = lesson.get("completion", {})
	if completion.get("type") == "explicit_ok":
		return Opening.button(view, ["Got it"])
	var anchor: Dictionary = lesson.get("anchor", {})
	var target := str(view.get("coach", {}).get("anchor_id", ""))
	if target.is_empty():
		target = str(anchor.get("id", ""))
	if str(completion.get("action_id", "")) == "map":
		return _room(view, "travel:leave", ["Open Map"])
	if id == "tutorial_buy_remaining_store_item":
		var stocked := bool(view.get("run", {}).get("has_instant_coffee", false))
		return _room(view, "item:ledger_pencil" if stocked else "item:instant_coffee", ["Buy"])
	if id in ["tutorial_buy_cage_chips", "tutorial_claim_bronze"]:
		return _room(view, "casino_fixture:cage_counter", ["Buy Chips"] if id == "tutorial_buy_cage_chips" else ["Review Standing"])
	if id == "tutorial_blackjack_peek_finish":
		var total := int(game.get("blackjack_total", 0))
		var soft := bool(game.get("blackjack_soft", false))
		if total > 0 and total < (19 if soft else 17):
			var hit := Opening.surface_action(view, ["blackjack_hit"])
			if not hit.is_empty():
				return hit
	if id == "tutorial_blackjack_count_finish":
		var bubble := Opening.surface_action(view, ["blackjack_count_icon"])
		if not bubble.is_empty():
			return bubble
	if id == "tutorial_earn_bronze":
		return _play_bronze_hand(view, memory)
	match anchor.get("kind"):
		"surface_action":
			var role := target.get_slice(":", 0)
			var action := Opening.surface_action(view, [role, "blackjack_settle"] if role == "blackjack_stand" else [role])
			return action if not action.is_empty() else "wait 16"
		"interactable_object":
			var action_id := str(completion.get("action_id", ""))
			if action_id.begins_with("focus:"):
				return "click_object " + target
			return _room(view, target, ["Buy", "Talk", "Enter Room", "Enter", "Play", "Read", "Open"])
	return ""


static func _continue_lesson_dialogue(view: Dictionary) -> String:
	var talk: Dictionary = view.get("talk", {})
	if not bool(talk.get("visible", false)) or not str(talk.get("event_id", "")).begins_with("tutorial_guide:"):
		return ""
	for choice: Dictionary in view.get("clickable", {}).get("talk_choices", []):
		if choice.get("id") == "continue" and bool(choice.get("enabled", false)):
			return "click_choice continue"
	return "wait 16"


static func _choice(view: Dictionary, milestone: String, lesson: String) -> String:
	var popup: Dictionary = view.get("event_popup", {})
	var choices: Array = popup.get("choices", []) if bool(popup.get("visible", false)) else view.get("clickable", {}).get("talk_choices", [])
	var preferred := ["accept_invite", "accept", "borrow", "cage_buy_50", "cage_buy_25", "open_chips", "claim_bronze",
		"cage_review", "redeem", "take_cash", "play_cool", "walk_now", "continue", "acknowledge", "close"]
	if lesson in ["tutorial_cage_shop", "tutorial_return_main_floor"]:
		preferred = ["leave_counter", "back_main", "close"] + preferred
	elif milestone == "fn.claim":
		preferred = ["cage_claim_card", "claim_bronze", "cage_finish_tutorial_card", "thank_linda",
			"cage_review", "open_card", "review", "back_main"] + preferred
	for id: String in preferred:
		for choice: Dictionary in choices:
			if choice.get("id") == id and bool(choice.get("enabled", false)):
				return "click_choice " + id
	for choice: Dictionary in choices:
		if bool(choice.get("enabled", false)):
			return "click_choice " + str(choice.get("id", ""))
	return ""


static func _play_bronze_hand(view: Dictionary, memory: Dictionary) -> String:
	var game: Dictionary = view.get("game", {})
	var screen: Dictionary = view.get("screen", {})
	if screen.get("screen") in ["ENVIRONMENT", "RESULT"]:
		memory["bronze_deal_polls"] = 0
		return _room(view, "game:blackjack", ["Enter", "Play"])
	if game.get("phase") == "betting":
		var deal := Opening.surface_action(view, ["blackjack_deal"])
		if not deal.is_empty():
			memory["bronze_deal_polls"] = 0
			return deal
		var polls := int(memory.get("bronze_deal_polls", 0))
		memory["bronze_deal_polls"] = polls + 1
		if polls >= 10:
			var back := Opening.surface_action(view, ["surface_back", "leave_game"])
			if not back.is_empty():
				return back
		return "wait 16"
	memory["bronze_deal_polls"] = 0
	var clean := view.duplicate(false)
	var conservative := game.duplicate(false)
	conservative["can_double"] = false
	conservative["can_split"] = false
	clean["game"] = conservative
	return Decision.command_of(Blackjack.decide(clean, "balanced"))


static func _room(view: Dictionary, target: String, labels: Array) -> String:
	return Opening.new().room_object(view, target, labels)


static func _travel(view: Dictionary, command: String, target: String, place: String, milestone: String) -> Dictionary:
	var screen: Dictionary = view.get("screen", {})
	if command.is_empty() and bool(screen.get("world_map_overlay_visible", false)):
		var map: Dictionary = screen.get("world_map", {})
		if map.get("selected_node_id") == target:
			command = Opening.button(view, ["Travel"])
		else:
			for node: Dictionary in map.get("nodes", []):
				if node.get("id") == target:
					command = ("choose_destination " if bool(node.get("listed", false)) else "click_map ") + target
					break
			if command.is_empty():
				command = Opening.button(view, ["Destinations ("], true)
	elif command.is_empty() and view.get("environment", {}).get("archetype_id") != target:
		command = _room(view, "travel:leave", ["Open Map"])
	return Decision.make(command, "travel_to", target, {"place": place}, milestone)


static func _load_lessons() -> Dictionary:
	var result := {}
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial/lessons.json"))
	if rows is Array:
		for lesson: Dictionary in rows:
			result[str(lesson.get("id", ""))] = lesson
	return result
