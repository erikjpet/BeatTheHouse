extends RefCounted

const Gold := preload("res://tests/ending_solvers/seeded/gold.gd")
const MAX_ATTEMPTS := 8


func solve(path) -> String:
	var run: RunState = path.run
	var error := Gold.play_craps(path, 30)
	if not error.is_empty():
		return error
	# Another roll changes the seeded duel. Keep the first survival as a
	# fallback while looking for a clean exit that cashes out every chip.
	var fallback := {}
	var fallback_steps: Array[Dictionary] = []
	for attempt in MAX_ATTEMPTS:
		var before := run.capture_runtime_rollback()
		var count: int = path.steps.size()
		error = _summon(path)
		if not error.is_empty():
			break
		var outcome := str(run.narrative_flags.get("grand_casino_duel_outcome", ""))
		if outcome == GrandCasinoDuelModel.OUTCOME_WALK_OUT_CLEAN:
			return ""
		if outcome == GrandCasinoDuelModel.OUTCOME_SHOWN_THE_DOOR and fallback.is_empty():
			fallback = run.capture_runtime_rollback()
			fallback_steps = path.steps.duplicate()
		if attempt + 1 == MAX_ATTEMPTS:
			break
		path.host._set_active_game_binding()
		path.host.current_game = null
		run.restore_runtime_rollback(before)
		path.steps.resize(count)
		error = Gold.play_craps(path, 0, 1)
		if not error.is_empty():
			break
	if not fallback.is_empty():
		run.restore_runtime_rollback(fallback)
		path.steps = fallback_steps
		return ""
	return error if not error.is_empty() else "Rourke won all %d duel attempts." % MAX_ATTEMPTS


func _summon(path) -> String:
	var run: RunState = path.run
	# A single nudge after reaching the review threshold sends the win to Rourke.
	var pusher := CoinPusherGame.new()
	pusher.setup(path.library.game("coin_pusher"), path.library)
	var room := run.current_environment
	if not pusher.enter(run, room).ok:
		return "Coin Pusher was unavailable."
	var input := pusher.surface_action_command("coin_pusher_nudge", 0, true, {}, run, room)
	if not input.get("direct_resolve", false):
		return "Nudging was unavailable."
	var result := pusher.resolve(input.action_id, 0, run, room, run.create_rng())
	if not GameModule.apply_result(run, result).ok:
		return result.message
	if not run.advance_environment_turns_with_external_rollback().ok:
		return "The cabinet could not settle."
	path.record("Nudge Coin Pusher", "The casino sends the winnings to Rourke for review.", {
		"game": "coin_pusher", "action_id": input.action_id,
	})
	if not run.demo_objective_status().showdown_pending:
		return "The House did not call."
	return _escort(path)


func _escort(path) -> String:
	var run: RunState = path.run
	var event := EventModule.new()
	event.setup(path.library.event(RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID), path.library)
	run.reconcile_current_environment_object_manifest()
	if not event.can_trigger(run, run.current_environment):
		return "Rourke's summons was unavailable."
	# Skip to blackjack commits PASS_SCORE for each trick, just like the
	# pass_challenge input in scripts/ui/rourke/escort.gd.
	for choice in ["enter_back_room", "keep_everything"] + GrandCasinoShowdownModel.TIMING_STEPS:
		event.rourke_score = GrandCasinoShowdownModel.PASS_SCORE
		var reply := event.resolve(run, run.current_environment, choice)
		if not reply.ok:
			return "Rourke declined %s." % choice
		if choice == "enter_back_room":
			path.record("Follow Rourke", "Skip the five tricks and take the search.", {"choice": "pass_challenge"})
		elif choice == "keep_everything":
			path.record("Keep everything", "Submit to the pat-down.")
		else:
			path.record("Pass trick %d" % (GrandCasinoShowdownModel.TIMING_STEPS.find(choice) + 1), "Rourke gains one starting chip.")
		if choice == "face_rourke":
			var entry: Dictionary = path.generator.enter_grand_casino_room_result_with_caller_rollback(run, RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID)
			if not entry.ok:
				return "Could not enter the Back Room."
			path.record("Take the chair", "Rourke escorts you to the Back Room.")
	if not run.grand_casino_duel_active(run.current_environment):
		return "The blackjack duel did not start."
	var game := BlackjackGame.new()
	game.setup(path.library.game("blackjack"), path.library)
	if not game.enter(run, run.current_environment).ok:
		return "Could not sit at the duel table."
	var host: FoundationMain = path.host
	host.FoundationActionViewModelScript = preload("res://scripts/ui/foundation_action_view_model.gd")
	host.game_module_cache["blackjack"] = game
	host.current_game = game
	host._set_active_game_binding("blackjack")
	host.selected_stake = run.grand_casino_duel_status().ante
	for index in run.grand_casino_duel_status().hand_limit:
		var error := _hand(path, game, index)
		if not error.is_empty() or run.is_terminal():
			return error
	return "The duel did not finish."


func _hand(path, game: BlackjackGame, index: int) -> String:
	var run: RunState = path.run
	var host: FoundationMain = path.host
	var ante := int(run.grand_casino_duel_status().ante)
	var clock := 1000000 * (index + 1)
	var command := host._sealed_action_host_surface_intent("blackjack_deal", 0, true, clock)
	var ui: Dictionary = command.get("ui_state", {})
	if not game._has_dealt_hand(ui):
		return "The duel deal was rejected. " + str(command.get("message", ""))
	path.record("Deal hand %d" % (index + 1), "Ante %d chips." % ante, _cards(ui))
	var tell := game._rourke_visible_tell_id(run, run.current_environment, ui)
	if not tell.is_empty():
		var catalog: Array = run.grand_casino_duel_terms().edge_catalog
		var call := catalog.find_custom(func(edge): return edge.id == tell)
		if call < 0:
			return "Unrecognized Rourke tell."
		clock += 20000
		command = host._sealed_action_host_surface_intent("blackjack_boss_callout", call, true, clock)
		ui = command.ui_state
		path.record(catalog[call].label, command.message, _cards(ui))
		if run.is_terminal():
			return ""
	var table := game._table_state_preview(run, run.current_environment)
	var moves: Array = _best(game, table, ui, ante).moves
	for move in moves:
		clock += 20000
		command = host._sealed_action_host_surface_intent("blackjack_" + move, 0, true, clock)
		ui = command.get("ui_state", {})
		if not command.get("handled", false):
			return "Rejected blackjack action %s." % move
		if move != "settle":
			path.record(move.capitalize(), "Duel hand %d" % (index + 1), _cards(ui))
	if not command.has("_sealed_action_host_delivery"):
		command = host._sealed_action_host_surface_intent("blackjack_settle", 0, true, clock + 20000)
	var receipt: Dictionary = command.get("_sealed_action_host_delivery", {})
	if receipt.get("action_id", "") != "play_basic":
		return "Hand %d did not reach settlement. %s" % [index + 1, command.get("message", "")]
	var outcome := host._sealed_action_host_resolve_intent(receipt.action_id, receipt.stake, receipt, command["_sealed_action_host_prepared"])
	if not outcome.ok:
		return outcome.message
	var state: Dictionary = outcome.grand_casino_duel_status
	var proof := _cards(ui)
	proof.dealer = outcome.blackjack_dealer.map(func(card): return card.rank)
	proof.player_stack = state.player_stack
	proof.rourke_stack = state.rourke_stack
	path.record("Settle hand %d" % (index + 1), "%s You %d, Rourke %d." % [outcome.message, state.player_stack, state.rourke_stack], proof)
	return ""


func _cards(ui: Dictionary) -> Dictionary:
	return {"player": ui.player_hands[0].cards.map(func(card): return card.rank), "dealer": [ui.dealer_cards[0].rank]}


# Each duel hand has its own seeded shoe. Compare the actual game payouts for
# standing, doubling and each possible hit count without touching the live hand.
func _best(game: BlackjackGame, table: Dictionary, ui: Dictionary, ante: int) -> Dictionary:
	if game._all_hands_complete(ui) or game._dealer_has_blackjack(ui.dealer_cards):
		return {"moves": ["settle"], "profit": _payout(game, table, ui, ante)}
	var best := {"moves": ["stand"], "profit": _payout(game, table, ui, ante)}
	if game._can_double(ui, table, ante):
		var doubled := ui.duplicate(true)
		game._double_active_hand(doubled, table)
		var profit := _payout(game, table, doubled, ante)
		if profit > best.profit:
			best = {"moves": ["double"], "profit": profit}
	if game._can_hit(ui):
		var hit := ui.duplicate(true)
		game._deal_to_active_hand(hit, table)
		game._autoadvance_finished_hands(hit)
		var more := _best(game, table, hit, ante)
		if more.profit > best.profit:
			best = {"moves": ["hit"] + ([] if more.moves == ["settle"] else more.moves), "profit": more.profit}
	return best


func _payout(game: BlackjackGame, table: Dictionary, ui: Dictionary, ante: int) -> int:
	var dealer := game._dealer_final_cards(ui.duplicate(true), table)
	return game._net_result(game._settle_player_hands(ui.player_hands, dealer, ante))
