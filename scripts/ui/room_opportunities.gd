extends RefCounted

# A single existing room caption can surface an opportunity. Only public actions
# on objects composed into the current room can spend that caption.
enum Priority { ORDINARY = 0, EQUIPMENT = 10, INVITATION = 20, CASH_IN = 30, CLAIM = 40, HANDOFF = 50 }

static func for_run(run: RunState, objective: Dictionary) -> Dictionary:
	var priorities := {}
	var environment := run.current_environment
	for game: String in environment.get("game_ids", []):
		var minimum := maxi(1, GameModule.stake_floor_for_game(environment, game))
		var advantage := false
		match game:
			"pull_tabs":
				# The glasses and detector both expose controls on the dispenser.
				advantage = run.inventory.has("xray_glasses") or run.inventory.has("tab_detector")
				minimum = 1
			"blackjack":
				advantage = run.item_effect_total("blackjack_basic_strategy_card", "cards") > 0 or run.item_effect_total("blackjack_peek_loss_reduction", "cards") > 0
				var table: Dictionary = environment.get("game_states", {}).get(game, {})
				if bool(table.get("barred", false)):
					continue
				if run.item_effect_total("blackjack_table_minimum_to_previous_max", "cards") > 0:
					minimum = maxi(minimum, GameModule.stake_ceiling_for_game(environment, game, run.wager_capacity_for_game(game, environment)))
			"video_poker":
				advantage = run.item_effect_total("video_poker_strategy_hint", "cards", "legal") > 0
			"baccarat":
				advantage = run.item_effect_total("baccarat_edge_sort_cue_count", "cards") < 0 or run.item_effect_total("baccarat_edge_sort_memory_tolerance", "cards") > 0
			"bar_dice":
				advantage = run.item_effect_total("bar_dice_controlled_roll_perfect_msec", "dice") > 0
		if advantage and bool(run.preview_grand_casino_wager_funding(game, minimum, environment).get("ok", false)):
			priorities["game:" + game] = Priority.EQUIPMENT
	if bool(objective.get("players_card_can_claim", false)):
		priorities["casino_fixture:cage_counter"] = Priority.CLAIM
		priorities["travel:grand_casino_cage"] = Priority.CLAIM
	elif bool(objective.get("players_card_ready_to_claim", false)) and not bool(objective.get("showdown_pending", false)) and not bool(objective.get("showdown_active", false)):
		var debt := int(objective.get("grand_casino_atm_debt", 0))
		if debt > 0 and run.bankroll >= debt:
			priorities["casino_fixture:cage_atm"] = Priority.CLAIM
			priorities["travel:grand_casino_cage"] = Priority.CLAIM
	return priorities


static func action_priority(record: Dictionary, action: Dictionary, priorities: Dictionary) -> int:
	var id := str(record.get("object_id", record.get("id", "")))
	var verb := str(action.get("id", ""))
	if verb == "delivery_handoff_direct" or (id == "crew::package_handoff" and verb == "make_handoff"):
		return Priority.HANDOFF
	if verb in ["redeem_pull_tab_winners", "redeem_scratch_winners"] and bool(action.get("payout_ready", false)):
		return Priority.CASH_IN
	if id in ["event:grand_casino_invite", "event:the_house_calls"] and verb == "inspect_event_choices":
		return Priority.INVITATION
	if verb == "enter_game":
		var state: Dictionary = record.get("runtime_state", {})
		if not bool(state.get("can_buy_pull_tab", true)):
			return Priority.ORDINARY
		return int(priorities.get("game:" + str(record.get("source_id", "")), Priority.ORDINARY))
	return int(priorities.get(id, Priority.ORDINARY)) if not id.begins_with("game:") else Priority.ORDINARY
