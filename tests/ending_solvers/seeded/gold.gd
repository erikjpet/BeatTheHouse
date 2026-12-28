extends RefCounted

# Offline planning only. Predict from a copy of the seed stream, then pay for
# and resolve the chosen bet against the untouched game stream.
const FLOOR := "grand_casino"
const CAGE := "grand_casino_cage"


func solve(path) -> String:
	var run: RunState = path.run
	for tier in ["bronze", "silver", "gold"]:
		if run.current_environment.get("archetype_id") != FLOOR and not path.travel(FLOOR):
			return "Cannot return to the main floor."
		var progress := run.demo_objective_status()
		if progress.get("players_card_next_tier") != tier or not progress.players_card_eligible:
			return "Linda cannot offer the %s tier." % tier
		var error := play_craps(path, progress.players_card_next_remaining_net_winnings,
				progress.players_card_next_remaining_games)
		if not error.is_empty():
			return error
		if not path.travel(CAGE):
			return "Cannot visit Linda at the Cage."
		var claim := run.claim_grand_casino_players_card_tier()
		if not claim.ok:
			return str(claim.message)
		if not claim.get("review_required", false):
			if not run.advance_environment_turns_with_external_rollback().ok:
				return "Could not advance after Linda issued %s." % tier
			run.complete_talk_event_resolution("dialogue:linda_%s_tier" % tier)
		path.record("Claim %s" % tier.capitalize(), claim.message, {"tier": tier})
	var finish := run.complete_grand_casino_high_roller_cashout()
	if not finish.ok:
		return str(finish.message)
	path.record("Accept Gold Card", finish.message, {"choice": "accept_gold_card"})
	return ""


static func play_craps(path, net: int, min_games := 0) -> String:
	var run: RunState = path.run
	if "craps" not in run.current_environment.get("game_ids", []):
		return "No Craps table in this room."
	var game := CrapsGame.new()
	game.setup(path.library.game("craps"), path.library)
	var entered := game.enter(run, run.current_environment)
	if not entered.ok:
		return str(entered.message)
	path.record("Play Craps", entered.message)
	var goal := run.grand_casino_total_money() + net
	var rolls := 0
	for step in 32:
		if rolls >= min_games and run.grand_casino_total_money() >= goal:
			return ""
		var table: Dictionary = run.current_environment.game_states.craps
		# Passing the dice removes the mandatory line wager on the come-out.
		if int(table.point) == 0 and int(table.shooter_index) == 0:
			var passed := _resolve(path, game, "pass_craps_dice", "Pass the dice", {})
			if not passed.is_empty():
				return passed
			continue
		var roll := CrapsRules.roll_dice(run.create_rng(), table.rules)
		var bet := "field"
		if roll.total == 7:
			bet = "any_seven"
		elif roll.total in [5, 6, 8]:
			bet = "place_%d" % roll.total
		var limits := game.actions(run, run.current_environment)
		var stake := mini(10, int(limits.stake_ceiling))
		if stake < int(limits.stake_floor):
			return "Cannot cover the Craps minimum."
		var label := "Bet %d on %s" % [stake, bet.capitalize()]
		var error := _resolve(path, game, "roll_craps", label, {
			"craps_working_on_come_out": true, "craps_pending_bets": {bet: stake},
		})
		if not error.is_empty():
			return error
		rolls += 1
		# Place wagers keep working after a win. Return the stake before
		# wagering again or leaving the table to claim a tier.
		if bet.begins_with("place_"):
			error = _resolve(path, game, "take_down_craps_bet", "Take down " + bet.capitalize(),
					{"craps_take_down_id": bet})
			if not error.is_empty():
				return error
	return "Did not reach the Craps target within 32 table actions."


static func _resolve(path, game: CrapsGame, action: String, label: String, ui: Dictionary) -> String:
	var run: RunState = path.run
	var cost := game.wager_cost_for_context(action, 0, run, run.current_environment, ui)
	var funding := run.fund_grand_casino_wager("craps", cost, run.current_environment)
	if not funding.ok:
		return str(funding.message)
	var state := ui.merged({"_host_wager_funding": funding})
	var result := game.resolve_with_context(action, cost, run, run.current_environment, run.create_rng(), state)
	if not result.ok:
		return str(result.message)
	if not run.advance_environment_turns_with_external_rollback().ok:
		return "Could not advance after " + label
	path.record(label, result.message, {
		"game": "craps", "action_id": action, "stake": cost, "controls": ui,
		"dice": result.get("craps_roll", {}).get("dice", []),
	})
	return ""
