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
			return "“My people keep asking about you. What do I tell them?”"
		"open_debt":
			return "“You owe somebody. Is that why you’re here?”"
		"drunk":
			return "“You’ve been drinking. Still trust your count?”"
		"prior_cameo":
			return "“Your name’s crossed my desk before. Recognize mine?”"
		"card_ineligible":
			return "“Linda closed your Players Card file. Care to tell me why?”"
		"clean_record":
			return "“One clean game. What am I missing?”" if games == 1 else "“%d clean games. What am I missing?”" % games
		"linda_standing":
			return "“Linda knows your name. Would she put money on you?”"
		"crew_ties":
			return "“Who in the Crew would put up their own chips for you?”"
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


static func answer(choice: Dictionary) -> String:
	var label := str(choice.get("label", ""))
	match str(choice.get("id", "")):
		"hold_steady":
			label = "Hold steady"
		"talk_down":
			label = "Name your people"
		"take_the_edge":
			label = "Cheat for an edge"
	var strength := int(choice["strength"])
	var effect := "no leverage" if strength == 0 else "%+d leverage" % strength
	return "%s\n(%s)" % [label, effect]
