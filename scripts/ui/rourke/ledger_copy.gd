extends RefCounted


static func question(run: RunState, status: Dictionary) -> String:
	var evidence := str(status.get("evidence_id", ""))
	# Without the event definitions the status still carries the saved draw.
	var ids: Array = status.get("evidence_ids", [])
	var beat := int(status.get("beat_index", 0))
	if evidence.is_empty() and beat >= 0 and beat < ids.size():
		evidence = str(ids[beat])
	var games := int(run.narrative_flags.get("grand_casino_games_played", 0))
	match evidence:
		"watched_cheat":
			return "“I watched you cheat. Which part did you think I’d miss?”"
		"cheat_evidence":
			return "“My report says cheating. What would you call it?”"
		"attention":
			return "“What should I tell my guards about you?”"
		"open_debt":
			return "“You owe somebody. Is that why you’re here?”"
		"drunk":
			return "“You’ve been drinking. Still trust your count?”"
		"prior_cameo":
			return "“Remember the last time we met?”"
		"card_ineligible":
			return "“Why did Linda close your Players Card file?”"
		"clean_record":
			return "“One clean game. What am I missing?”" if games == 1 else "“%d clean games. What am I missing?”" % games
		"linda_standing":
			return "“Linda knows your name. Would she put money on you?”"
		"crew_ties":
			return "“Would the Crew bet on you?”"
		"heat_ledger":
			return "“Your Heat hit %d. Did you think I’d let it pass?”" % run.suspicion_level()
		"winnings_ledger":
			var net := int(run.narrative_flags.get("grand_casino_net_winnings", 0))
			if net > 0:
				return "“Up $%d. Why didn’t you walk?”" % net
			if net < 0:
				return "“Down $%d. Still think you can win it back?”" % absi(net)
			return "“You’re dead even. What are you waiting for?”"
		"table_ledger":
			if games == 0:
				return "“No games on the books. What brought you to my floor?”"
			if games == 1:
				return "“One game and here you are. What happened?”"
			return "“I’ve got %d games on file. Which one should we replay?”" % games
	return "“What should I put down for the record?”"


# The dialogue is a draft until the player plays or skips the game.
static func reply(evidence: String, id: String) -> String:
	if id == "take_the_edge":
		return "Try to cheat"
	if id == "talk_down":
		match evidence:
			"crew_ties": return "“Go ask the Crew.”"
			"linda_standing", "card_ineligible": return "“Ask Linda yourself.”"
			"open_debt": return "“My friends have my back.”"
		return "“Ask around. People know me.”"
	match evidence:
		"watched_cheat", "cheat_evidence": return "“Check the footage.”"
		"attention": return "“I’m here to play.”"
		"open_debt": return "“I pay my own debts.”"
		"drunk": return "“I can still count.”"
		"prior_cameo": return "“I remember.”"
		"card_ineligible": return "“Check my file.”"
		"clean_record": return "“Nothing. I play fair.”"
		"linda_standing", "crew_ties": return "“I bet on myself.”"
		"heat_ledger": return "“I knew you’d notice.”"
		"winnings_ledger": return "“I came to beat you.”"
		"table_ledger": return "“Let’s play one here.”"
	return "“My record speaks for itself.”"
