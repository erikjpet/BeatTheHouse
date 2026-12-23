extends SceneTree

const MAIN := preload("res://scripts/ui/foundation_main.gd")
const GAME_MODULES := preload("res://scripts/core/game_module_registry.gd")
const RITUAL := preload("res://scripts/core/game_ritual_runtime.gd")
const SLOT_STATE := preload("res://scripts/games/slots/slot_machine_state.gd")
const PINBALL := preload("res://scripts/games/slots/pinball/pinball_feature.gd")
const SEED := "CORE-MONEY"

# Only the presentation clock is simulated.
class TestHost extends MAIN:
	var test_time := 100000
	var test_game := ""
	var underground_bankroll := 0
	var dealer_ace := false
	var simulate_table_interrupt := false
	var room_preparation_count := 0
	var test_loadout: Array = []

	func _apply_post_action_environment_interrupt(source: String, forced_travel_just_armed: bool = false) -> bool:
		if simulate_table_interrupt and source == "game_action":
			simulate_table_interrupt = false
			return true
		return super._apply_post_action_environment_interrupt(source, forced_travel_just_armed)

	func _prepare_room_presentation_at_boundary(restored_scenario: Dictionary = {}) -> void:
		room_preparation_count += 1
		super._prepare_room_presentation_at_boundary(restored_scenario)

	func _environment_simulation_time_msec() -> int:
		return test_time

	func _game_test_archetype() -> Dictionary:
		if underground_bankroll > 0:
			return library.environment_archetype("small_underground_casino")
		var venue := "grand_casino" if test_game in ["blackjack", "baccarat", "craps", "roulette"] else "bar"
		return library.environment_archetype(venue)

	func _prepare_game_test_prerequisites(game_id: String, environment: Dictionary) -> void:
		super._prepare_game_test_prerequisites(game_id, environment)
		if underground_bankroll > 0:
			run_state.bankroll = underground_bankroll
			if dealer_ace:
				var shoe: Array = environment.game_states.blackjack.shoe
				for i in 4:
					shoe[i] = {"rank": [4, 14, 5, 8][i], "deck": 0, "suit": i}
			run_state.grand_casino_chips = 0
			run_state.drunk_level = RunState.ALCOHOL_MAX
			run_state.crew_change_reputation(50)
			return
		if game_id == "bar_dice":
			# Seed the cups before the table binds, without prescribing any faces.
			var table: Dictionary = environment.game_states.bar_dice
			table.table_key = "BAR-1215"
			table.opener = 2
		# Fund both wallets before the table binds its authority.
		run_state.grand_casino_chips = 100
		run_state.inventory.append_array(test_loadout.duplicate(true))
		run_state.invalidate_inventory_effect_cache()

	func _game_test_seed(game_id: String) -> String:
		if underground_bankroll > 0:
			return "UNDERGROUND-DRUNK-36-blackjack"
		return SEED + "-" + game_id


class PausedGoldAutosave extends SaveService:
	var encoding_started := Semaphore.new()
	var resume_encoding := Semaphore.new()

	func _async_save_worker(snapshot: Dictionary, slot: String, path: String, backup: String, digest: String, result: Dictionary) -> void:
		encoding_started.post()
		resume_encoding.wait()
		super._async_save_worker(snapshot, slot, path, backup, digest, result)


var app: TestHost
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	app = TestHost.new()
	app.continuous_environment_clock_enabled = false
	app.script_prewarm_stopping = true
	root.add_child(app)
	await process_frame
	app.set_process(false)
	app.user_settings.coach_tips_enabled = false
	app._ensure_full_content_library_loaded()
	_check_cage_chip_purchase()
	if OS.get_cmdline_user_args().is_empty() or "blackjack" in OS.get_cmdline_user_args():
		await _check_blackjack_after_video_poker()
	for definition in app.library.games:
		var game_id := str(definition["id"])
		if not OS.get_cmdline_user_args().is_empty() and not game_id in OS.get_cmdline_user_args():
			continue
		var uninterrupted := await _play(game_id, false)
		var restored := await _play(game_id, true)
		if not uninterrupted.is_empty() and not restored.is_empty() and uninterrupted != restored:
			_fail(game_id, "settlement differs after restore: %s vs %s" % [uninterrupted, restored])
		if game_id == "roulette":
			await _check_interrupted_roulette_confirmation()
		elif game_id == "bar_dice":
			await _check_bar_prizes()
		elif game_id == "video_poker":
			await _check_video_poker_swap()
			await _check_video_poker_guide()
			app.return_to_main_menu()
		elif game_id == "baccarat":
			await _check_baccarat_all_in_confirmation()
			await _check_interrupted_baccarat_deal()
			await _check_baccarat_reads()
		elif game_id == "crew_draw_poker":
			_check_holdem_all_in_continue()
		elif game_id == "blackjack":
			await _check_blackjack_all_in_double()
			await _check_blackjack_insurance()
			await _check_eye_in_the_sky()
			await _check_blackjack_redeal_after_payout()
			await _check_blackjack_cold_redeal()
			await _check_blackjack_cached_history()
			await _check_blackjack_cufflinks()
			await _check_first_gold_blackjack_deal()
			app.return_to_main_menu()
		elif game_id == "slot":
			_check_pinball_contacts()
			await _check_pinball_sealed_controls()
		elif game_id == "scratch_tickets":
			await _check_ticket_surface_cash_in(game_id, "scratch_ticket_clerk", "redeem_scratch_winners")
			_check_scratched_wallet()
			await _check_practice_scratch_mat()
			await _check_queue_heat_feedback()
		elif game_id == "pull_tabs":
			_check_pull_tab_set_price()
			_check_pull_tab_hand_order()
			_check_pull_tab_reads()
			await _check_ticket_surface_cash_in(game_id, "ticket_redeemer", "redeem_pull_tab_winners")
	if OS.get_cmdline_user_args().is_empty() or "scratch_tickets" in OS.get_cmdline_user_args():
		await _check_home_ticket_gold()
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	for _frame in range(5):
		await process_frame
	app.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _check_cage_chip_purchase() -> void:
	var run := RunState.new()
	run.start_new(SEED + "-CAGE")
	var starting_cash := run.bankroll
	var changes: Array = []
	run.money_delta_applied.connect(func(currency: String, delta: int) -> void:
		changes.append([currency, delta])
	)
	if bool(run.buy_grand_casino_chips(5, 2).get("ok", false)):
		_fail("cage", "chip purchase accepted outside the Grand Casino")
	run.current_environment = {"archetype_id": RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID}
	run.narrative_flags["grand_casino_showdown_active"] = true
	if bool(run.buy_grand_casino_chips(5, 2).get("ok", false)):
		_fail("cage", "chip purchase accepted during the showdown")
	run.narrative_flags.erase("grand_casino_showdown_active")
	if bool(run.buy_grand_casino_chips(0, 2).get("ok", false)) \
			or bool(run.buy_grand_casino_chips(starting_cash + 1).get("ok", false)):
		_fail("cage", "chip purchase accepted a zero amount or unaffordable buy-in")
	if run.bankroll != starting_cash or run.grand_casino_chips != 0 or not changes.is_empty():
		_fail("cage", "rejected chip purchases changed a wallet or emitted a money delta")
	var accepted := run.buy_grand_casino_chips(5, 2)
	if not bool(accepted.get("ok", false)) or run.bankroll != starting_cash - 10 \
			or run.grand_casino_chips != 5 or changes != [["cash", -10], ["chips", 5]]:
		_fail("cage", "accepted chip purchase did not publish one cash debit before one chip credit")


func _check_holdem_decision() -> void:
	const GAME := "crew_draw_poker"
	var canvas: Control = app.game_surface_canvas
	var before := _account()
	var pot := int(canvas.state.pot)
	await _click("poker_study", 0)
	if canvas.state.studied_seat != 0 or _account() != before or canvas.state.turn_owner != "player":
		_fail(GAME, "reading a crew member changed the betting decision")
	for seat in canvas.state.seats:
		for card in seat.cards:
			if not card.get("hidden", false) or card.has("rank"):
				_fail(GAME, "an opponent exposed a private card before showdown")
				return
	if "raise" in _legal_ids():
		await _click("poker_raise_open")
		await _click("poker_raise_plus_five")
		var cost: int = app.current_game.wager_cost_for_context("raise", 1, app.run_state,
			app.run_state.current_environment, app._current_game_surface_ui_state())
		if not canvas.state.raise_panel_open or canvas.state.raise_cost != cost:
			_fail(GAME, "the raise preview did not match the actual extra cost")
		await _click("poker_raise_cancel")
	await _click("poker_tell_open")
	await _click("poker_tell_style", 1)
	await _click("poker_tell_cancel")
	if not canvas.state.player_signal.is_empty() or canvas.state.tell_panel_open or _account() != before:
		_fail(GAME, "previewing and cancelling a tell changed the hand")
		return
	await _click("poker_tell_open")
	await _click("poker_tell_style", 1)
	await _click("poker_fake_tell")
	if canvas.state.player_signal.get("style") != "weak" or canvas.state.turn_owner != "player" or "fake_tell" in _legal_ids() or canvas.state.pot != pot or app.run_state.bankroll != before.cash:
		_fail(GAME, "showing weakness should spend one tell and leave the betting turn open")


func _check_holdem_all_in_continue() -> void:
	const GAME := "crew_draw_poker"
	var run := RunState.new()
	run.start_new("HOLD-EM-LAST-CASH")
	var rng := run.create_rng()
	var venue := app.library.environment_archetype("small_underground_casino")
	var room := EnvironmentInstance.from_archetype_layer(venue, "back_room", 1, rng, app.library)
	if not run.set_environment(room.to_dict()).get("ok", false):
		_fail(GAME, "could not enter the Back Room")
		return
	var game := CrewDrawPokerGame.new()
	game.setup(app.library.game(GAME), app.library)
	var table := game.generate_environment_state(run, run.current_environment, rng)
	# Both blinds are opponents. The player acts first.
	table.button_index = table.members.size() - 2
	run.current_environment.game_states[GAME] = table
	run.crew_add_trust(table.members[0], 999, "table_access")
	run.bankroll = 6
	for action in ["deal", "all_in"]:
		var result := game.resolve(action, 6, run, run.current_environment, rng)
		result["defer_bankroll_zero_failure"] = action == "all_in"
		if not GameModule.apply_result(run, result, rng).get("ok", false):
			_fail(GAME, "could not commit " + action)
			return
	if run.has_liquid_run_funds() or run.is_terminal() or not game.wager_activity_incomplete(run, run.current_environment):
		_fail(GAME, "expected a live pot with the last cash committed")
		return
	var pot := int(run.current_environment.game_states[GAME].pot)
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	if restored.is_terminal() or restored.bankroll != 0 or restored.current_environment.game_states[GAME].pot != pot \
			or not game.resolve("observe", 0, restored, restored.current_environment, restored.create_rng()).get("ok", false):
		_fail(GAME, "Continue forfeited the live all-in pot before the next opponent acted")


func _play(game_id: String, reload: bool) -> Dictionary:
	app.close_game_test_menu()
	app.test_game = game_id
	var opened := app.start_game_test_session(game_id)
	if not bool(opened.get("ok", false)):
		_fail(game_id, "host could not enter seeded session: " + str(opened.get("errors", [])))
		return {}
	app.game_surface_canvas.set_process(false)
	await _tick()
	var run := app.run_state
	var game := app.current_game
	var before := _account()
	var initial_history := run.story_log.size()
	var compare_rollback := game_id == "craps" and not reload
	var before_round := run.to_dict().duplicate(true) if compare_rollback else {}
	var runtime_rollback := run.capture_runtime_rollback() if compare_rollback else {}
	var offered := game.actions(run, run.current_environment)
	if not offered.get("ok", false) or game.legal_actions(run, run.current_environment).is_empty():
		_fail(game_id, "entered game offers no legal action")
		return {}
	var boundary := await _begin(game_id, offered)
	if boundary.is_empty():
		return {}
	if not reload and game_id in ["scratch_tickets", "pull_tabs"]:
		_check_ticket_room_source(game_id, run, game)
	var saved_account := _account()
	if reload and game_id in ["bar_dice", "video_poker"]:
		app.top_inventory_button.pressed.emit()
		await process_frame
		if not app._run_inventory_popup_is_visible() or not app._route_topmost_modal_cancel():
			_fail(game_id, "could not open and dismiss Inventory")
			return {}
		await _tick()
		if app._run_inventory_popup_is_visible() or not _incomplete() or _account() != saved_account:
			_fail(game_id, "Inventory interrupted the active wager")
			return {}
		var view: Dictionary = app.game_surface_canvas.state
		if game_id == "bar_dice" and (view.player != boundary.player or view.house != boundary.rival or view.reroll != boundary.moving):
			_fail(game_id, "Inventory replaced the dice or the reroll selection")
			return {}
		if game_id == "video_poker" and (view.hand != boundary.hand or view.holds != [0]):
			_fail(game_id, "Inventory cleared the dealt cards or the hold")
			return {}
	# Checkpoint transient table state through the host's normal save path.
	app._prepare_foundation_run_save()
	var snapshot := app.run_state.to_dict().duplicate(true)
	if _account() != saved_account:
		_fail(game_id, "checkpoint moved money/items or appended a game entry")
	if reload and not await _restore(game_id, snapshot, saved_account):
		return {}
	if not await _finish(game_id, boundary):
		return {}
	var settled := _account()
	var observed_result := app.last_game_result.duplicate(true)
	var progressed := app.run_state.story_log.size() > initial_history or settled != before
	if not progressed or not bool(observed_result.get("ok", false)):
		_fail(game_id, "no accepted paid action or settlement: " + _message())
		return {}
	if not _accounted(game_id, before, initial_history, settled):
		return {}
	# Restore again to check settlement idempotence.
	app._prepare_foundation_run_save()
	var settled_save := app.run_state.to_dict().duplicate(true)
	var check := RunState.new()
	check.from_dict(settled_save)
	if _account(check) != settled:
		_fail(game_id, "restoring already settled state duplicates or loses a settlement")
		return {}
	if compare_rollback:
		run.restore_runtime_rollback(runtime_rollback)
		if run.to_dict() != before_round:
			_fail(game_id, "runtime rollback changed the serialized run after a settled round")
			return {}
	return settled


func _check_bar_prizes() -> void:
	const GAME := "bar_dice"
	app.close_game_test_menu()
	if not app.start_game_test_session(GAME).get("ok", false):
		_fail(GAME, "could not start the double-or-nothing game")
		return
	app.game_surface_canvas.set_process(false)
	await _tick()
	var canvas: Control = app.game_surface_canvas
	var cash := app.run_state.bankroll
	var opener := int(canvas.state.seat)
	# Use the top chip so the next prize is larger than any fresh bet.
	await _click("bar_dice_stake", canvas.state.stake_ladder.size() - 1)
	var entry := int(canvas.state.active_stake)
	for i in 3:
		var stake := entry << i
		await _bar_hand(i > 0)
		var view: Dictionary = canvas.state
		if not view.offer or view.prize != 2 * stake or view.seat != (opener + i) % 3 or view.can_double != (i < 2):
			_fail(GAME, "wrong prize, opponent or choices after win %d: %s" % [i + 1, _message()])
			return
		if app.run_state.bankroll != cash - entry + view.prize or app.last_game_result.bar_dice_stake != stake:
			_fail(GAME, "double must risk only the preceding prize")
			return
		if i == 0:
			app._prepare_foundation_run_save()
			if not await _restore(GAME, app.run_state.to_dict().duplicate(true), _account()):
				return
			await _click("bar_dice_stake", 0)
			if not canvas.state.offer or canvas.state.prize != 2 * entry or canvas.state.entry_stake != entry:
				_fail(GAME, "Continue or chip selection changed an outstanding offer")
				return
	var paid := _account()
	await _click("bar_dice_double")
	await _click("bar_dice_cash_out")
	if canvas.state.offer or canvas.state.seat != (opener + 1) % 3 or _account() != paid:
		_fail(GAME, "8x must end the game, rotate the opener and pay only once")
		return
	await _bar_hand(false)
	paid = _account()
	await _click("bar_dice_cash_out")
	await _click("bar_dice_cash_out")
	if canvas.state.offer or canvas.state.seat != (opener + 2) % 3 or _account() != paid or paid.cash != cash + 8 * entry:
		_fail(GAME, "early cash-out must keep the win exactly once")
		return
	await _bar_hand(false)
	var before_tie := app.run_state.bankroll
	await _bar_hand(true)
	if not canvas.state.offer or canvas.state.prize != 2 * entry or canvas.state.outcome != "push" or app.run_state.bankroll != before_tie:
		_fail(GAME, "a tie on double must preserve the prize")
		return
	var tied_seat := int(canvas.state.seat)
	await _bar_hand(true)
	if canvas.state.offer or canvas.state.seat != tied_seat or canvas.state.outcome != "lose" or app.run_state.bankroll != paid.cash - entry:
		_fail(GAME, "a lost double must cost exactly the starting bet across the game")


func _bar_hand(press_prize: bool) -> void:
	await _click("bar_dice_double" if press_prize else "bar_dice_roll")
	for i in 2:
		if app.game_surface_canvas.state.phase == "select":
			await _click(app.game_surface_canvas.state.primary_action)


func _check_blackjack_cufflinks() -> void:
	const GAME := "blackjack"
	const ORDINARY := "coolers_cufflinks"
	const BROKEN := "broken_cufflinks"
	const EFFECT := "blackjack_failed_peek_heat_absorb"
	var resolver := CollectionItemResolver.new()
	var copy := resolver.resolve_run_item({"itemdef_id": 2012, "instance_id": 1234567,
		"potency": 1.0, "condition": 1.0, "usage": 1.0})
	var absorption := int(copy.get("effect", {}).get(EFFECT, 0))
	if absorption <= 0:
		_fail(GAME, "the Home collectible fixture has no authored peek absorption")
		return
	var baseline_heat := 0
	var baseline_stake := 0
	for loadout in [[], [copy], [copy, ORDINARY], [ORDINARY]]:
		var all_in: bool = loadout == [ORDINARY]
		app.close_game_test_menu()
		app.test_game = GAME
		app.test_loadout = loadout
		var opened := app.start_game_test_session(GAME)
		app.test_loadout = []
		if not bool(opened.get("ok", false)):
			_fail(GAME, "could not enter the seeded cufflinks table")
			return
		app.game_surface_canvas.set_process(false)
		if all_in:
			app.run_state.bankroll = 0
			app.run_state.grand_casino_chips = 1
			app._refresh()
		await _tick()
		await _click("blackjack_deal")
		if all_in:
			app.confirm_pending_wager_action()
			if app.run_state.grand_casino_chips != 0 or not _incomplete():
				_fail(GAME, "the last chip was not on the table")
				return
		var peek_pos := BlackjackGame.Peek.BUTTON.get_center()
		if loadout.is_empty():
			await _tick()
			var wallet := app.run_state.grand_casino_chips
			app.game_surface_canvas.surface_pointer_action.emit("blackjack_peek", 0, "begin", peek_pos)
			await _tick()
			app.game_surface_canvas.surface_pointer_action.emit("blackjack_peek", 0, "cancel", peek_pos)
			await _tick()
			if bool(app.game_surface_canvas.state.get("dealer_hole_visible", false)) or wallet != app.run_state.grand_casino_chips or not _incomplete():
				_fail(GAME, "cancelling a lift revealed the hole card or changed the wager")
				return
			app.game_surface_canvas.surface_pointer_action.emit("blackjack_peek", 0, "begin", peek_pos)
		var watched_peek_available := false
		var focus: Dictionary = {}
		for _step in range(8):
			await _tick()
			app._advance_game_surface_automation()
			var surface: Dictionary = app.game_surface_canvas.state
			# The dealer's gaze advances between table refreshes.
			focus = app.current_game.call("_dealer_focus_for_surface_state", app.game_surface_canvas, surface)
			var beam: Dictionary = focus.get("spotlight", {})
			if beam.is_empty() or BlackjackGame.DealerSight.covers(beam, BlackjackGame.DealerSight.HOLE) == bool(focus.get("peek_window_open", false)):
				_fail(GAME, "dealer sight and the hole-card decision disagree")
				return
			watched_peek_available = bool(surface.get("can_stand", false)) \
				and bool(surface.get("peek_available", false)) \
				and BlackjackGame.DealerSight.covers(beam, BlackjackGame.DealerSight.HOLE) \
				and not app.game_surface_canvas.surface_action_is_blocked("blackjack_peek") \
				and not app._deferred_embedded_refresh_blocks_current_surface_input()
			if watched_peek_available:
				break
		if not watched_peek_available:
			var surface: Dictionary = app.game_surface_canvas.state
			_fail(GAME, "watched Peek never became actionable (phase=%s stand=%s peek=%s window=%s deferred=%s): %s" % [
				surface.get("phase", ""), surface.get("can_stand", false), surface.get("peek_available", false),
				focus.get("peek_window_open", true), app._deferred_embedded_refresh_blocks_current_surface_input(), _message()])
			return
		var history_start := app.run_state.story_log.size()
		var blocked_start := app.deferred_embedded_refresh_blocked_surface_input_count
		if loadout.is_empty():
			app.game_surface_canvas.surface_pointer_action.emit("blackjack_peek", 0, "end", peek_pos)
		else:
			app._on_game_surface_action("blackjack_peek", 0, true)
		await _tick()
		var run := app.run_state
		var caught: Array = run.story_log.slice(history_start).filter(func(row):
			return row.get("game_id") == GAME and row.get("action_id") == "peek_hole_card" and row.get("dealer_caught_cheat", false)
		)
		if caught.size() != 1 or not bool(caught[0].get("blackjack_table_barred", false)):
			_fail(GAME, "watched Peek did not commit one ban (clock=%d blocked=%d confirm=%s last=%s): %s" % [
				app.test_time, app.deferred_embedded_refresh_blocked_surface_input_count - blocked_start,
				app.pending_wager_confirm_action_id, app.last_game_result.get("action_id", ""), _message()])
			return
		var heat := int(caught[0].get("base_suspicion_delta", -1))
		var confiscated := -int(caught[0].get("currency_delta", 0))
		var ordinary_broke: bool = loadout.has(ORDINARY)
		if loadout.is_empty():
			baseline_heat = heat
			baseline_stake = confiscated
			if baseline_heat <= absorption or baseline_stake <= 0:
				_fail(GAME, "unprotected peek did not charge Heat and confiscate the bet")
		elif confiscated != (0 if all_in else baseline_stake) or heat != (0 if ordinary_broke else baseline_heat - absorption):
			_fail(GAME, "a pair did not grant its expected peek shielding or changed the confiscated stake")
		if _incomplete() or run.has_pending_paid_game_resolution():
			_fail(GAME, "a barred hand was still live after the dealer caught the peek")
		if run.inventory.has(BROKEN) != ordinary_broke or run.inventory.has(ORDINARY):
			_fail(GAME, "the caught peek converted the wrong kind of cufflinks")
		if loadout.has(copy) and not run.inventory.has(copy):
			_fail(GAME, "the caught peek changed the physical Home copy")
		var settled := _account(run)
		var settled_heat := run.suspicion_level()
		app._on_game_surface_action("blackjack_peek", 0, true)
		await _tick()
		if _account(run) != settled or run.suspicion_level() != settled_heat:
			_fail(GAME, "retrying the barred peek applied its consequences again")
		app._prepare_foundation_run_save()
		var restored := RunState.new()
		restored.from_dict(run.to_dict())
		if _account(restored) != settled or restored.suspicion_level() != settled_heat:
			_fail(GAME, "restoring the caught peek changed Heat, money or cufflinks custody")
		if all_in:
			app.return_to_main_menu()


func _check_eye_in_the_sky() -> void:
	const EVENT := "eye_in_the_sky"
	# This practice room only has one table. The switch is covered on the Grand floor.
	if (await _play("blackjack", false)).is_empty():
		return
	var game := app.current_game
	var run := app.run_state
	var settled := app.last_game_result.duplicate(true)
	var chips := run.grand_casino_chips
	var cash := run.bankroll
	if not run.enqueue_triggered_event(EVENT, "event", {}, app._triggered_entry_overrides(app.library.event(EVENT))) \
			or not app._show_next_pending_triggered_event() \
			or not app.activate_event_choice_action(EVENT, "press_anyway"):
		_fail("blackjack", "could not resolve Eye in the Sky at the settled table")
		return
	if app.current_screen != app.SCREEN_GAME or app.current_game != game or app.last_game_result != settled \
			or run.grand_casino_chips != chips or run.bankroll != cash + 30 or app.last_hook_result.get("suspicion_delta") != 20:
		_fail("blackjack", "keeping the table changed its settlement or lost the promotion payout and Heat")


func _check_blackjack_cached_history() -> void:
	if (await _play("blackjack", false)).is_empty():
		return
	var run := app.run_state
	var binding := RunState.action_authority_table_binding(app.current_game_state_key, run.current_environment)
	var table: Dictionary = run.current_environment["game_states"][app.current_game_state_key]
	var ledger: Dictionary = table[BlackjackActionAuthority.LEDGER_KEY].duplicate(true)
	if BlackjackActionAuthority.validate_persisted_ledger_cow(ledger, binding).is_empty():
		_fail("blackjack", "the completed hand did not have valid replay history")
		return
	var response: Dictionary = ledger["request_cache"][ledger["request_order"].back()]["response"]
	var content := response.duplicate(false)
	content.erase("blackjack_host_apply_receipt")
	content.erase("blackjack_host_content_fingerprint")
	if BlackjackActionAuthority.result_fingerprint(response) != RITUAL.canonical_json_native_uncached(content).sha256_text():
		_fail("blackjack", "the cached hand changed its canonical fingerprint")
	# The kept text of a room's parts must follow a change deep inside the table.
	var room := {"environment": run.current_environment.duplicate(true)}
	for step in 3:
		if RITUAL.canonical_fingerprint_uncached(room) != RITUAL.canonical_json(room).sha256_text():
			_fail("blackjack", "a changed table kept an old fingerprint")
		room["environment"]["game_states"][app.current_game_state_key][BlackjackActionAuthority.LEDGER_KEY]["probe"] = step
	var receipt: Dictionary = response["blackjack_host_apply_receipt"]
	var cause: String = receipt["cause"]
	receipt["cause"] = "changed"
	if not BlackjackActionAuthority.validate_persisted_ledger_cow(ledger, binding).is_empty():
		_fail("blackjack", "replay accepted a changed receipt")
	receipt["cause"] = cause
	var message: String = response["message"]
	response["message"] = message + " changed"
	if not BlackjackActionAuthority.validate_persisted_ledger_cow(ledger, binding).is_empty():
		_fail("blackjack", "a changed cached response reused a verified history result")
	response["message"] = message
	if BlackjackActionAuthority.validate_persisted_ledger_cow(ledger, binding).is_empty():
		_fail("blackjack", "restoring exact replay history still rejected the hand")
	var receipt_key := BlackjackActionAuthority.PENDING_APPLY_RECEIPT_KEY
	table[receipt_key] = {"fixture": true}
	app._sealed_action_host._sealed_action_host_store_ledger(run, ledger)
	var published: Dictionary = run.current_environment["game_states"][app.current_game_state_key]
	if is_same(table, published) or is_same(table["rules"], published["rules"]) or published.has(receipt_key) or not table.has(receipt_key):
		_fail("blackjack", "publishing a sealed ledger changed the previous table or kept a pending apply receipt")
	var published_ledger: Dictionary = published[BlackjackActionAuthority.LEDGER_KEY]
	var checkpoint := str(ledger["checkpoint_fingerprint"])
	ledger["checkpoint_fingerprint"] = "changed only in the caller"
	if str(published_ledger["checkpoint_fingerprint"]) != checkpoint:
		_fail("blackjack", "publishing a sealed ledger retained its mutable header")


func _check_blackjack_redeal_after_payout() -> void:
	const GAME := "blackjack"
	const DEAL := "blackjack_deal"
	const PAYOUT := "blackjack_payout"
	if (await _play(GAME, false)).is_empty():
		return
	var canvas: Control = app.game_surface_canvas
	var channels: Array = canvas.state.get("surface_animation_channels", [])
	var payout: Dictionary = {}
	for channel in channels:
		if channel.get("id") == PAYOUT:
			payout = channel
			break
	var start := int(payout.get("started_msec", 0))
	var duration := int(payout.get("duration_msec", 0))
	if start <= 0 or duration <= 0:
		_fail(GAME, "the settled hand did not publish a payout animation")
		return
	app.user_settings.reduce_motion = false
	canvas.reduce_motion = false
	var ready_time := start + duration + 1
	_set_table_time(ready_time)
	app._refresh()
	await process_frame
	await process_frame
	var position: Vector2 = canvas.local_position_for_surface_action(DEAL, 0)
	var wager := int(canvas.state.get("total_wager_cost", 0))
	if position.x < 0 or position.y < 0 or wager <= 0:
		_fail(GAME, "the next Deal had no paid control")
		return
	_set_table_time(start + 1)
	app._refresh()
	await process_frame
	if not canvas.surface_animation_active(PAYOUT) or canvas.state.get("phase") != "betting":
		_fail(GAME, "could not reach Settlement with the next wager available")
		return
	if not canvas.surface_action_is_blocked(DEAL):
		_fail(GAME, "Deal is enabled while the previous payout is still on the table")
	# After a pause the simulation runs behind the cards and chips.
	if app._sealed_action_host_needs_auto_tick(1):
		_fail(GAME, "the table prepares an action on every frame of a payout")
	var chips := app.run_state.grand_casino_chips
	canvas._activate_surface_at_position(position, false)
	if app.run_state.grand_casino_chips != chips or _incomplete():
		_fail(GAME, "a click during the payout opened or charged another hand")
		return
	_set_table_time(ready_time)
	if not app.presented_bankroll_hold_active:
		_fail(GAME, "settlement did not hold the wallet until the table reveal")
		return
	app._advance_presented_bankroll()
	if app.presented_bankroll_hold_active or int(canvas.state.get("bankroll", -1)) != app._presented_game_funds():
		_fail(GAME, "finishing the table reveal did not update the displayed wallet")
		return
	var original_drunk := app.run_state.drunk_level
	app.run_state.drunk_level = RunState.ALCOHOL_MAX
	app._refresh()
	var slow_start := int(canvas.state.get("payout_started_msec", 0))
	var last_deal_start := int(canvas.state.get("deal_started_msec", 0))
	if last_deal_start > 0 and last_deal_start < slow_start:
		_set_table_time(roundi(lerpf(last_deal_start, slow_start, 0.5)))
		app._refresh()
		_set_table_time(slow_start + roundi(duration * 0.5))
		canvas._activate_surface_at_position(position, false)
		if not canvas.surface_action_is_blocked(DEAL) or app.run_state.grand_casino_chips != chips or _incomplete():
			_fail(GAME, "Deal opened or charged a hand during the payout handoff")
			return
	var slowed_duration := ceili(float(duration) / app.run_state.drunk_time_scale())
	_set_table_time(slow_start + roundi(lerpf(duration, slowed_duration, 0.5)))
	app._refresh()
	if not canvas.surface_action_is_blocked(DEAL) or canvas.state.ritual_projection.phase_id != "settlement":
		_fail(GAME, "refresh reopened Deal during the slowed payout")
	_set_table_time(slow_start + slowed_duration + duration)
	app.next_game_surface_realtime_refresh_units = 0
	app._advance_game_surface_realtime_state()
	if canvas.surface_action_is_blocked(DEAL) or canvas.state.ritual_projection.phase_id != "wagering":
		_fail(GAME, "the slowed payout finished without reopening the table")
	app.run_state.drunk_level = original_drunk
	app._refresh()
	canvas.set_process(true)
	for _frame in range(12):
		await process_frame
		if canvas.local_position_for_surface_action(DEAL, 0).x >= 0:
			break
	canvas.set_process(false)
	position = canvas.local_position_for_surface_action(DEAL, 0)
	if position.x < 0 or position.y < 0 or canvas.surface_action_is_blocked(DEAL):
		_fail(GAME, "Deal did not become available after the payout")
		return
	var evidence: Dictionary = app.current_game.call("_blackjack_authority_evidence", app.run_state, "play_basic", wager)
	if evidence.is_empty() or app._sealed_action_host._sealed_action_host_evidence_fingerprint(evidence, app.run_state) != RITUAL.canonical_fingerprint(evidence):
		_fail(GAME, "the live Blackjack proof changed the historical fingerprint")
		return
	var room_preparations := app.room_preparation_count
	app.simulate_table_interrupt = true
	canvas._activate_surface_at_position(position, false)
	if app.simulate_table_interrupt or app.room_preparation_count != room_preparations or not app.deferred_embedded_refresh_pending:
		_fail(GAME, "a same-table interruption did not queue the next hand in the existing room")
		return
	canvas._activate_surface_at_position(position, false)
	if app.run_state.grand_casino_chips != chips - wager or not _incomplete():
		_fail(GAME, "the next Deal did not open a live hand with exactly one wager debit")


func _check_blackjack_cold_redeal() -> void:
	const GAME := "blackjack"
	const SLOT := "blackjack-settled"
	if (await _play(GAME, false)).is_empty():
		return
	var settled := _account()
	app._prepare_foundation_run_save()
	app.save_service.wait_for_async_save()
	if app.save_service.save_run(app.run_state, SLOT) != OK:
		_fail(GAME, "could not save the completed hand")
		return
	var restored := app.save_service.load_run(SLOT) as RunState
	if restored == null:
		_fail(GAME, "could not load the completed hand")
		return
	app.user_settings.reduce_motion = false
	app.game_surface_canvas.reduce_motion = false
	_set_table_time(500)
	if not await _resume_cabinet(GAME, restored, settled):
		return
	var prior: Dictionary = restored.current_environment.game_states.blackjack
	if int(prior.get("last_deal_started_msec", 0)) <= app.test_time:
		_fail(GAME, "expected the old deal to be ahead of the restarted clock")
		return
	await _click("blackjack_deal")
	if int(_account().entries) != int(settled.entries) + 1 or not _incomplete():
		_fail(GAME, "the settled hand blocked the next Deal after Continue")


func _check_blackjack_after_video_poker() -> void:
	const GAME := "blackjack"
	const FLOOR := RunState.GRAND_CASINO_ARCHETYPE_ID
	if not app.start_foundation_run("Moon", {"modifiers": {"home_archetype_id": "back_alley"}}, false):
		_fail(GAME, "could not start the two-table run")
		return
	var run := app.run_state
	run.bankroll = 1500
	run.narrative_flags[RunState.GRAND_CASINO_INVITATION_EVENT_ID] = true
	run.world_map = WorldMap.unlock_runtime_nodes(run.world_map, [FLOOR])
	if not app.generator.travel_environment_result(run, FLOOR, true).get("ok", false) \
			or not run.buy_grand_casino_chips(100).get("ok", false) \
			or not run._grant_grand_casino_players_card_tier(RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE, false):
		_fail(GAME, "could not fund the two-table run")
		return
	if not await _open_gold_fixture_blackjack():
		return
	app.set_selected_stake(10, true)
	await _click("blackjack_deal")
	for frame in range(2):
		await _tick()
	var hand: Dictionary = app._sealed_action_host_ledger(app.run_state, false, false).session
	if hand.get("wager_debited") != 10 or not _incomplete():
		_fail(GAME, "no open ten-chip hand before leaving: " + _message())
		return
	app.back_to_environment()
	app._refresh()
	if not app.activate_interactable_object("game:video_poker", true):
		_fail(GAME, "could not switch tables: " + _message())
		return
	for frame in range(120):
		if app._pending_cabinet_open.is_empty():
			break
		app._advance_cabinet_open()
		await process_frame
	await _tick()
	await _click("video_poker_deal")
	if not await _finish("video_poker", {}):
		return
	app.back_to_environment()
	app._prepare_foundation_run_save()
	var restored := RunState.new()
	restored.from_dict(app.run_state.to_dict())
	var table: Dictionary = restored.current_environment.game_states.blackjack
	var ledger: Dictionary = table.get(BlackjackActionAuthority.LEDGER_KEY, {})
	if not restored.has_pending_paid_game_resolution() or ledger.get("session") != hand or _account(restored) != _account():
		_fail(GAME, "Continue after Video Poker lost the paid hand or changed the wallet")
	app.return_to_main_menu()


func _check_first_gold_blackjack_deal() -> void:
	const GAME := "blackjack"
	const DEAL := "blackjack_deal"
	const FLOOR := RunState.GRAND_CASINO_ARCHETYPE_ID
	const CAGE := RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID
	# Close the practice selector before starting the real run.
	if app.current_game != null:
		app.back_to_environment()
	app.close_game_test_menu()
	if app._crt_practice_active() or not app.start_foundation_run("Moon", {"modifiers": {"home_archetype_id": "back_alley"}}, false):
		_fail(GAME, "could not start the Gold qualification fixture")
		return
	var run := app.run_state
	# Play a Bronze hand so its payout can overlap the first Gold Deal.
	run.bankroll = 1500
	run.narrative_flags[RunState.GRAND_CASINO_INVITATION_EVENT_ID] = true
	run.world_map = WorldMap.unlock_runtime_nodes(run.world_map, [FLOOR])
	if not app.generator.travel_environment_result(run, FLOOR, true).get("ok", false):
		_fail(GAME, "could not reach the Grand Casino floor")
		return
	if not bool(run.buy_grand_casino_chips(100).get("ok", false)) \
			or not run._grant_grand_casino_players_card_tier(RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE, false):
		_fail(GAME, "could not fund the table and award the seeded Bronze tier")
		return
	app.user_settings.reduce_motion = false
	if not await _open_gold_fixture_blackjack():
		return
	app.set_selected_stake(10, true)
	app._on_game_surface_action(DEAL, 0)
	if app.show_game_library_launcher and not await _check_practice_return_during_deal():
		return
	await _tick()
	if not await _finish(GAME, {}):
		return
	app.back_to_environment()
	if app.current_game != null or app.run_state != run or not app.generator.enter_grand_casino_room_result(run, CAGE).get("ok", false):
		_fail(GAME, "could not leave the settled Bronze table for Linda's Cage")
		return
	app._refresh()
	var silver := run.demo_objective_status()
	var required_games := int(silver.get("players_card_next_min_games", 0))
	var required_net := int(silver.get("players_card_next_net_winnings", 0))
	var started_games := int(run.narrative_flags.get("grand_casino_players_card_segment_start_games", 0))
	var started_net := int(run.narrative_flags.get("grand_casino_players_card_segment_start_net_winnings", 0))
	var current_net := int(silver.get("grand_casino_net_winnings", 0))
	run.narrative_flags["grand_casino_games_played"] = maxi(
		int(run.narrative_flags.get("grand_casino_games_played", 0)), started_games + required_games)
	run.change_bankroll(maxi(0, started_net + required_net - current_net))
	run.evaluate_environment_objective_state()
	silver = run.demo_objective_status()
	if silver.get("players_card_next_tier") != RunState.GRAND_CASINO_PLAYERS_CARD_TIER_SILVER \
			or not bool(silver.get("players_card_can_claim", false)):
		_fail(GAME, "Silver cannot be claimed after the prior hand: %s (games %d/%d, net %d/%d, Heat %d/%d)" % [
			silver.get("players_card_claim_block_reason", ""), silver.get("players_card_segment_games", -1), required_games,
			silver.get("players_card_segment_net_winnings", -1), required_net,
			silver.get("players_card_segment_max_heat", -1), silver.get("players_card_next_max_heat", -1),
		])
		return
	app._complete_cage_players_card_review()
	var gold := run.demo_objective_status()
	if gold.get("players_card_tier") != RunState.GRAND_CASINO_PLAYERS_CARD_TIER_SILVER \
			or gold.get("players_card_next_tier") != RunState.GRAND_CASINO_PLAYERS_CARD_TIER_GOLD:
		_fail(GAME, "Linda did not award Silver and start the Gold segment (tier %s, next %s): %s" % [
			gold.get("players_card_tier", ""), gold.get("players_card_next_tier", ""), _message(),
		])
		return
	if not app.generator.enter_grand_casino_room_result(run, FLOOR).get("ok", false):
		_fail(GAME, "could not return to the live casino floor after Silver")
		return
	if not await _open_gold_fixture_blackjack():
		return
	app.set_selected_stake(30, true)
	var before := _account()
	var first_event := run.story_log.size()
	var canvas: Control = app.game_surface_canvas
	var deal_position: Vector2 = canvas.local_position_for_surface_action(DEAL, 0)
	var payout_started := int(canvas.state.get("payout_started_msec", 0))
	var payout_duration := 0
	for channel: Dictionary in canvas.state.get("surface_animation_channels", []):
		if channel.get("id") == "blackjack_payout":
			payout_duration = int(channel.get("duration_msec", 0))
			break
	if deal_position.x < 0 or payout_started <= 0 or payout_duration <= 0:
		_fail(GAME, "the Gold table did not retain the previous hand's payout and Deal target")
		return
	# The test clock keeps the payout active while visiting the Cage.
	_set_table_time(payout_started + 1)
	app._refresh()
	await process_frame
	if canvas.state.get("ritual_projection", {}).get("phase_id", "") != "settlement" \
			or not canvas.surface_action_is_blocked(DEAL):
		_fail(GAME, "first Gold Deal was not blocked while the Ritual HUD showed Settlement")
		return
	canvas._activate_surface_at_position(deal_position, false)
	if _account() != before or run.story_log.size() != first_event or _incomplete():
		_fail(GAME, "a rejected Gold Deal changed funds, journal, or hand state")
		return
	app.user_settings.reduce_motion = true
	app._refresh()
	if canvas.state.ritual_projection.phase_id != "wagering" or canvas.surface_action_is_blocked(DEAL):
		_fail(GAME, "reduced motion left the Gold Deal waiting on a skipped payout")
		return
	app.user_settings.reduce_motion = false
	app._refresh()
	if not canvas.surface_action_is_blocked(DEAL):
		_fail(GAME, "restoring motion did not restore the active payout")
		return
	_set_table_time(payout_started + payout_duration)
	app.next_game_surface_realtime_refresh_units = 0
	app._advance_game_surface_realtime_state()
	await process_frame
	deal_position = canvas.local_position_for_surface_action(DEAL, 0)
	var projection: Dictionary = canvas.state.ritual_projection
	if deal_position.x < 0 or canvas.surface_action_is_blocked(DEAL) or projection.phase_id != "wagering" \
			or not projection.action_states[DEAL].enabled or int(projection.readable_totals.pending_total) != 30 \
			or canvas.surface_realtime_state_refresh_enabled():
		_fail(GAME, "first Gold Deal and its staged wager did not leave Settlement together")
		return
	if not await _deal_with_gold_autosave_in_flight(canvas, deal_position):
		return
	await _tick()
	if run.grand_casino_chips != before.chips - 30 or run.bankroll != before.cash:
		_fail(GAME, "first Gold-stage Deal did not debit exactly 30 chips: " + _message())
		return
	var deal_start := int(canvas.state.get("deal_started_msec", 0))
	var deal_duration := int(canvas.state.get("deal_animation_duration_msec", 0))
	if not _incomplete() or deal_start <= 0 or deal_duration <= 0:
		_fail(GAME, "the first Gold Deal did not start a live hand")
		return
	_set_table_time(deal_start + deal_duration + roundi(payout_duration * 0.5))
	app._refresh()
	if canvas.surface_animation_active("blackjack_payout") or canvas.state.ritual_projection.phase_id == "settlement":
		_fail(GAME, "the first Gold hand replayed the pre-Silver payout after its cards landed")
		return
	if not await _finish(GAME, {}):
		return
	var settled := _account()
	_accounted(GAME, before, first_event, settled)
	gold = run.demo_objective_status()
	if int(gold.get("players_card_segment_games", -1)) != 1:
		_fail(GAME, "first Gold-stage hand did not advance qualification exactly once")
		return
	app.back_to_environment()
	app._prepare_foundation_run_save()
	var restored := RunState.new()
	restored.from_dict(run.to_dict().duplicate(true))
	if _account(restored) != settled or restored.story_log.slice(first_event) != run.story_log.slice(first_event) \
			or int(restored.demo_objective_status().get("players_card_segment_games", -1)) != 1:
		_fail(GAME, "restoring the settled Gold-stage hand changed money, the journal, or qualification")


func _check_practice_return_during_deal() -> bool:
	var run := app.run_state
	var game := app.current_game
	var machine := game.transient_state_key_context()
	var debited := _account()
	if not app.deferred_embedded_refresh_pending:
		_fail("blackjack", "Deal did not schedule the table refresh before practice")
		return false
	app.open_game_test_menu()
	if not app._crt_practice_active():
		_fail("blackjack", "the game library failed to park the dealt hand")
		return false
	# Stay in the selector beyond the original callback's three-frame wait.
	for _frame in range(5):
		await process_frame
	app.close_game_test_menu()
	if app.run_state != run or app.current_game != game or game.transient_state_key_context() != machine \
			or not app.surface_refresh.deferred_embedded_action_refresh_identity_is_current():
		_fail("blackjack", "practice did not rebind the pending refresh to the restored table")
		return false
	for _frame in range(5):
		await process_frame
	if app.deferred_embedded_refresh_pending or _account() != debited:
		_fail("blackjack", "resuming after practice blocked input or changed the wager")
		return false
	return true


func _deal_with_gold_autosave_in_flight(canvas: Control, position: Vector2) -> bool:
	if OS.has_feature("web") and OS.has_feature("nothreads"):
		canvas._activate_surface_at_position(position, false)
		return true
	const CONTROL := "gold_deal_before_control"
	const OVERLAP := "gold_deal_before_overlap"
	var run := app.run_state
	var before := _account()
	var machine_key := app.current_game_state_key
	var reference_save := SaveService.new()
	if reference_save.begin_save_run(run, CONTROL) != OK or reference_save.wait_for_async_save() != OK:
		_fail("blackjack", "could not write the unchanged pre-Deal save")
		return false
	var reference := reference_save.load_run(CONTROL) as RunState
	var overlap_save := PausedGoldAutosave.new()
	if reference == null or overlap_save.begin_save_run(run, OVERLAP) != OK:
		_fail("blackjack", "could not start a background save at the first Gold Deal")
		return false
	var worker_started := false
	for _frame in range(120):
		if overlap_save.encoding_started.try_wait():
			worker_started = true
			break
		await process_frame
	if worker_started:
		canvas._activate_surface_at_position(position, false)
		canvas._activate_surface_at_position(position, false)
	var debited_during_save: bool = worker_started and run.grand_casino_chips == before.chips - 30 \
		and not WorkerThreadPool.is_task_completed(overlap_save.async_task_id)
	overlap_save.resume_encoding.post()
	var save_error := overlap_save.wait_for_async_save()
	var restored := overlap_save.load_run(OVERLAP) as RunState
	if not debited_during_save or save_error != OK or restored == null:
		_fail("blackjack", "the first Gold Deal did not debit 30 chips during a recoverable background save")
		return false
	var reference_table: Dictionary = reference.current_environment.get("game_states", {}).get(machine_key, {})
	var restored_table: Dictionary = restored.current_environment.get("game_states", {}).get(machine_key, {})
	var previous_result: Dictionary = reference_table.get("last_result", {})
	if reference_table.is_empty() or restored_table.is_empty() or previous_result.is_empty() \
			or restored_table.get("last_result") != previous_result \
			or _account(restored) != before or restored.story_log != reference.story_log or restored.rng_state != reference.rng_state \
			or restored_table.get(BlackjackActionAuthority.LEDGER_KEY) != reference_table.get(BlackjackActionAuthority.LEDGER_KEY):
		_fail("blackjack", "the in-flight save changed the pre-Deal payout, wallet, journal, RNG, or authority ledger")
		return false
	return true


func _open_gold_fixture_blackjack() -> bool:
	app._refresh()
	if not app.activate_interactable_object("game:blackjack", true):
		_fail("blackjack", "the normal room fixture rejected Blackjack for the Gold test")
		return false
	for _frame in range(120):
		if app._pending_cabinet_open.is_empty():
			break
		app._advance_cabinet_open()
		await process_frame
	if not app._pending_cabinet_open.is_empty() or app.current_game == null or app.current_game.get_id() != "blackjack":
		_fail("blackjack", "the normal room fixture did not open Blackjack for the Gold test")
		return false
	app.game_surface_canvas.set_process(false)
	await _tick()
	return true


func _check_home_ticket_gold() -> void:
	const Paper := MetaCollectionService.TicketCollection
	const GAME := "scratch_tickets"
	var gold_by_prize := {0: 0, 1: 1, 25: 1, 26: 2, 2500: 100, 5000: 200, 10000: 225, 15000: 250, 99999: 499, 100000: 500, 250000: 500}
	for prize: int in gold_by_prize:
		if Paper.gold_for_prize(prize) != gold_by_prize[prize]:
			_fail(GAME, "Sal should pay %d gold for a $%d prize" % [gold_by_prize[prize], prize])
	OS.set_environment(MetaCollectionService.STORE_PATH_ENV, OS.get_temp_dir().path_join("home-gold-%d.json" % Time.get_ticks_usec()))
	app.meta_collection_service.load()
	app.open_meta_home()
	await process_frame
	app.user_settings.reduce_motion = true
	var service := app.meta_collection_service
	var mat_desk = app.ticket_desk
	var pack := Paper.metadata("pack", "home-gold", "Copper", "roadside")
	pack.merge({"instance_id": 150, "rng_seed": "home-gold"})
	var papers := []
	for index in 32:
		pack.opening_seed = "home-gold/%d" % index
		papers = Paper.mint_pack(pack)
		if papers.size() == 2 and (int(papers[0].payout) > 0) != (int(papers[1].payout) > 0): break
	if papers.size() != 2 or (int(papers[0].payout) > 0) == (int(papers[1].payout) > 0):
		_fail(GAME, "expected a seeded pack containing one winner and one blank")
		return
	var winner: Dictionary = papers[0] if int(papers[0].payout) > 0 else papers[1]
	var id := str(winner.copy_id)
	var balance := int(service.presentation_snapshot().gold_balance)
	var cash_before := app.run_state.bankroll
	for print_copy: Dictionary in papers:
		Paper.remember(service.ticket_shelf(), print_copy.copy_id, print_copy)
		if not service.set_home_hand(print_copy.copy_id,false,true):
			_fail(GAME,"could not move the selected test print to the home hand")
			return
	if not Paper.gold_claims(service.ticket_shelf()).is_empty():
		_fail(GAME, "sealed tickets exposed a gold prize")
	mat_desk.open_inventory(false)
	var mat = mat_desk.mat
	for print_copy: Dictionary in papers:
		mat._select(mat.ids.find(print_copy.copy_id))
		if print_copy.copy_id == id:
			var face: Dictionary = mat.mat.game_states.scratch_tickets.active_ticket
			var frame: Rect2 = mat.game.call("_ticket_scratch_rect", face)
			var spot := ScratchTicketRegionModel.rect_for(face.scratch_regions[0], frame).get_center()
			mat._pointer("scratch_scrub", 0, "begin", spot)
			# Slow, single-pixel input must still take foil off the print.
			for step in range(1, 7):
				mat._pointer("scratch_scrub", 0, "move", spot + Vector2(step, 0))
			DurableStore.set_debug_force_write_failure(true)
			mat._pointer("scratch_scrub", 0, "end", spot + Vector2(6, 1))
			mat.put_away.pressed.emit()
			var kept_stroke: bool = mat.visible
			DurableStore.reset_debug_faults()
			if not kept_stroke:
				_fail(GAME, "putting away the mat discarded a stroke after its save failed")
			else:
				mat.discard_changes.get_cancel_button().pressed.emit()
				mat.close_requested.emit()
			service.load()
			if Paper.Trade.condition(service.ticket_shelf().copies[id]) != "Partly scratched":
				_fail(GAME, "the home mat lost a partial stroke on reload")
			mat_desk.open_inventory(false)
			mat._select(mat.ids.find(id))
		if print_copy.copy_id == id:
			var partial: Dictionary = mat.mat.game_states.scratch_tickets.active_ticket
			if not mat.game.call("scratch_result_details",partial).is_empty():
				_fail(GAME, "a partially scratched print gave away the winning spots")
			app.user_settings.reduce_motion = false
			mat.primary_button.pressed.emit()
			# Skip the remaining scratch strokes. This must show the same result
			# as the stored print and never allow Home prizes to cash out here.
			mat.primary_button.pressed.emit()
			var revealed: Dictionary = mat.surface.state.get("scratch_filing_face", {})
			if revealed.get("payout", 0) != winner.payout or mat.surface.state.get("scratch_winning_marks", []).is_empty() \
					or mat.cash.visible or app.run_state.bankroll != cash_before:
				_fail(GAME, "finishing Auto Scratch lost the winning spots, changed the prize or paid it early")
			app.user_settings.reduce_motion = true
		else:
			DurableStore.set_debug_force_write_failure(true)
			mat.primary_button.pressed.emit()
			DurableStore.reset_debug_faults()
			if mat.browsing_hand or service.ticket_shelf().copies[print_copy.copy_id].get("settled", false):
				_fail(GAME, "a failed filing discarded the finished face or claimed to have saved it")
			mat.show_hand.pressed.emit()
		mat.hide()
		service.load()
		if not service.ticket_shelf().copies[print_copy.copy_id].get("settled", false):
			_fail(GAME, "scratching at home failed to file the physical ticket")
			return
		mat_desk.open_inventory(false)
	var expected := Paper.gold_for_prize(int(winner.payout))
	var offer := {id: expected}
	mat._action("cash_in_tickets", 0, true)
	mat.hide()
	mat_desk.open()
	mat_desk._claim_gold(offer)
	if mat.cash.visible or Paper.gold_claims(service.ticket_shelf()) != offer or int(service.presentation_snapshot().gold_balance) != balance:
		_fail(GAME, "the home mat or shelf allowed a gold payout")
		return
	mat_desk.hide()
	var shelf := service.ticket_shelf()
	Paper.toggle(shelf, id, "packed", 1)
	var next := RunState.new()
	next.start_new("GOLD-CARRY")
	next.narrative_flags.scratch_run_token = "gold-carry"
	Paper.check_out(shelf, next, 1)
	if shelf.packed.has(id) or Paper.Trade.owned(next).has(id) or Paper.gold_claims(shelf) != offer:
		_fail(GAME, "a scratched home winner entered the next run or lost its gold claim")
	# Restore an older save with this winner on loan.
	var pending_checkout := shelf.duplicate(true)
	pending_checkout.leases[id] = "gold-carry"
	next.narrative_flags.scratch_loans = [id]
	Paper.Trade.pocket(next, winner.duplicate(true).merged({"settled": true}, true))
	var slot := "scratch-checkout-recovery"
	if app.save_service.save_run(next, slot) != OK:
		_fail(GAME, "could not save the legacy checkout")
		return
	if Paper.gold_claims(pending_checkout).has(id):
		_fail(GAME, "a winner on an existing loan was redeemable at home")
	var game: GameModule = app._game_module_for_id(GAME)
	next.current_environment = {"id": "player_ticket_wallet", "inventory_mat": true, "game_states": {}}
	var run_cash := next.bankroll
	if not game.call("play_pocket_copy", next, id):
		_fail(GAME, "could not present the legacy loan for run cash")
		return
	var rng := next.create_rng("packed-winner")
	var paid_cash: Dictionary = game.environment_action_command("scratch_ticket_clerk", "redeem_scratch_winners", next, next.current_environment, rng).result
	GameModule.apply_result(next, paid_cash, rng)
	Paper.settle(pending_checkout, next)
	if next.bankroll != run_cash + int(winner.payout) or Paper.gold_claims(pending_checkout).has(id) or id not in Paper.box_ids(pending_checkout,true):
		_fail(GAME, "the old loan failed to return a paid print for filing")
	var jackpot := {"copy_id": "vault-jackpot", "display_name": "The Golden Vault", "type_id": "golden_vault", "edition": "Original", "settled": true, "payout": 100000}
	Paper.remember(shelf, jackpot.copy_id, jackpot)
	Paper.toggle(shelf, jackpot.copy_id, "frames", 3)
	var previously_paid := jackpot.duplicate()
	previously_paid.merge({"copy_id": "old-receipt", "paid": true, "redeemed_by": "home", "redeemed_gold": 12}, true)
	Paper.remember(shelf, previously_paid.copy_id, previously_paid)
	var paid_jackpot := jackpot.duplicate()
	paid_jackpot.merge({"copy_id": "old-jackpot", "paid": true, "redeemed_by": "sal", "redeemed_gold": 4000}, true)
	Paper.remember(shelf, paid_jackpot.copy_id, paid_jackpot)
	var all_offers := {id: expected, "vault-jackpot": 500}
	if service.save() != OK or not app._enter_meta_location(app._meta_pawn_location_id()).ok or not app._activate_meta_interactable_object("meta_sal:talk"):
		_fail(GAME, "could not bring saved tickets to Sal at the pawn shop")
		return
	app._on_talk_dock_choice_requested("dialogue:sal_shop_talk", "sal_redeem_tickets")
	for old_quote: int in [300, 4000]:
		if service.redeem_ticket_gold({"vault-jackpot": old_quote}).ok:
			_fail(GAME, "Sal paid an obsolete jackpot quote of %d gold" % old_quote)
			return
	var claim_buttons: Array = mat_desk.rows.find_children("*", "Button", true, false)
	if not mat_desk.visible or mat_desk.screen_mode != mat_desk.SAL_TICKET_COUNTER or claim_buttons.size() != 3 or Paper.gold_claims(service.ticket_shelf()) != all_offers:
		_fail(GAME, "Sal did not offer the two eligible winners individually and together")
		return
	DurableStore.set_debug_force_write_failure(true)
	claim_buttons.back().pressed.emit()
	DurableStore.reset_debug_faults()
	if int(service.presentation_snapshot().gold_balance) != balance or Paper.gold_claims(service.ticket_shelf()) != all_offers:
		_fail(GAME, "failed batch payout changed the balance or consumed a winner")
	claim_buttons = mat_desk.rows.find_children("*", "Button", true, false)
	claim_buttons.back().pressed.emit()
	mat_desk.hide()
	service.load()
	var receipt: Dictionary = service.ticket_shelf().copies[id]
	var copies: Dictionary = service.ticket_shelf().copies
	if not receipt.get("paid", false) or receipt.get("redeemed_by") != "sal" or int(receipt.get("redeemed_gold", 0)) != expected \
			or int(receipt.payout) != int(winner.payout) or service.redeem_ticket_gold(all_offers).ok \
			or int(copies["vault-jackpot"].get("redeemed_gold", 0)) != 500 or service.ticket_shelf().frames.has("vault-jackpot") \
			or int(copies["old-receipt"].redeemed_gold) != 12 or int(copies["old-jackpot"].redeemed_gold) != 4000 \
			or int(service.presentation_snapshot().gold_balance) != balance + expected + 500 or app.run_state.bankroll != cash_before:
		_fail(GAME, "Sal's payout did not survive reload with the right balance, stamps, frames and run cash")
	for repack in [false, true]:
		var recovered_shelf := service.ticket_shelf().duplicate(true)
		if repack: Paper.toggle(recovered_shelf, id, "packed", 1)
		var interrupted := app.save_service.load_run(slot) as RunState
		Paper.reconcile_loans(recovered_shelf, interrupted)
		Paper.remove_returned_copies(recovered_shelf, interrupted)
		var stale: Dictionary = Paper.Trade.owned(interrupted).get(id, {})
		if not stale.is_empty() and not stale.get("paid", false):
			_fail(GAME, "Continue restored a cashable copy after Sal paid gold (repacked=%s)" % repack)
		Paper.settle(recovered_shelf, interrupted)
		if not recovered_shelf.copies.get(id, {}).get("paid", false):
			_fail(GAME, "returning an interrupted checkout erased Sal's stamp")
	Paper.toggle(service.ticket_shelf(), id, "packed", 1)
	next.narrative_flags.scratch_run_token = "gold-paid"
	Paper.check_out(service.ticket_shelf(), next, 1)
	if game.call("play_pocket_copy", next, id):
		_fail(GAME, "a paid keepsake could go back on a cash counter")
	var stored := RunState.compact_portable_ticket_state(GAME, {"last_settled_ticket": receipt}, true)
	if int(stored.last_settled_ticket.get("redeemed_gold", 0)) != expected:
		_fail(GAME, "compact ticket receipt lost the gold stamp")
	_check_home_prize_prices(service)


func _check_scratched_wallet() -> void:
	const GAME := "scratch_tickets"
	const Trade := MetaCollectionService.TicketCollection.Trade
	var run := RunState.new()
	run.start_new("SCRATCH-WALLET")
	var game = app._game_module_for_id(GAME)
	var mat := {"id":"player_ticket_wallet", "inventory_mat":true, "game_states":{}}
	run.current_environment = mat
	var tickets := []
	for prize: int in [0, 20]:
		var key := "wallet-%d" % prize
		var ticket: Dictionary = game._roll_ticket(game._ticket_type("two_fer"), run.create_rng(key), 0, key)
		ticket.payout = prize
		Trade.pocket(run, ticket)
		if not game.play_pocket_copy(run, ticket.copy_id):
			_fail(GAME, "an unopened ticket could not move from wallet to scratch mat")
			return
		game.surface_action_command(game.SCRATCH_ALL_ACTION, 0, false, {}, run, mat)
		var result: Dictionary = game._resolve_reveal(run, mat, run.create_rng(key), true)
		if not result.ok:
			_fail(GAME, "could not file the scratched wallet ticket")
			return
		tickets.append(mat.game_states.scratch_tickets.last_settled_ticket)
		if prize == 0 and (run.narrative_flags[Trade.WALLET].has(ticket.copy_id) or run.inventory.has(RunState.SCRATCH_TICKET_PILE_ITEM_ID)):
			_fail(GAME, "filing the last blank left it in the wallet or carried pile")
	var blank: Dictionary = tickets[0]
	var winner: Dictionary = tickets[1]
	var fresh: Dictionary = game._roll_ticket(game._ticket_type("two_fer"), run.create_rng("hidden"), 0, "hidden-blank")
	fresh.payout = 0
	Trade.pocket(run, fresh)
	var partial := fresh.duplicate(true)
	partial.id = "unfinished"
	partial.payout = 25
	partial.erase("copy_id")
	partial.scratch_regions = [{"coverage": 0.1}]
	Trade.pocket(run, partial)
	# The cabinet can be saved between Clear all and the click that files the result.
	var revealed: Dictionary = game._roll_ticket(game._ticket_type("two_fer"), run.create_rng("clear-before-save"), 0, "clear-before-save")
	revealed.payout = 0
	Trade.pocket(run, revealed)
	if not game.play_pocket_copy(run, revealed.copy_id):
		_fail(GAME, "could not place the blank on the mat before saving")
		return
	game.surface_action_command(game.SCRATCH_ALL_ACTION, 0, false, {}, run, mat)
	var old := run.to_dict()
	# Restore a stale pocket entry alongside its final counter receipt.
	old.narrative_flags.erase(Trade.Wallet.FILED)
	var stale: Dictionary = fresh.duplicate(true)
	stale.merge({"id": blank.id, "copy_id": blank.copy_id}, true)
	old.narrative_flags[Trade.WALLET][blank.copy_id] = stale
	run.from_dict(old.duplicate(true))
	run.current_environment = {"archetype_id":"small_underground_casino", "current_layer_id":"club"}
	run.narrative_flags.vince_gas_phase = posmod(run.game_clock_minutes - 60, Trade.Terms.PERIOD)
	var desk = app.ticket_desk
	desk._install_table()
	run.narrative_flags[Trade.Layout.KEY] = {"glass":[], "binder":[], "placing":[]}
	desk._vendor_display(run)
	var shown: Array = desk.table_view.wallet.map(func(row): return row.id)
	if desk.table_items.get(winner.copy_id, {}).get("unpaid_prize", 0) != 20 or desk.table_items.get(partial.copy_id, {}).has("unpaid_prize"):
		_fail(GAME, "the wallet price slip hid the unpaid prize or disclosed an unfinished ticket’s prize")
	if shown.has(revealed.copy_id) or Trade.wallet_tickets(run).has(revealed.copy_id):
		_fail(GAME, "a fully revealed blank reappeared in the wallet after Continue")
	if shown.has(blank.copy_id) or run.narrative_flags[Trade.WALLET].has(blank.copy_id) or not shown.has(winner.copy_id) or not shown.has(fresh.copy_id) or not shown.has(partial.copy_id):
		_fail(GAME, "Continue showed a filed blank or lost an unpaid winner or unopened ticket at Vince’s table")
	var quote := Trade.vince_cash_quote(run)
	if not quote.get("copies", {}).has(winner.copy_id):
		_fail(GAME, "Vince could not cash the filed winner")
		return
	var balance := run.bankroll
	Trade.cash_with_vince(run, quote.token)
	var paid_save := run.to_dict()
	# Older slots could keep a paid copy in the pocket and its unpaid counter receipt.
	paid_save.narrative_flags.erase("scratch_filed_keepsakes")
	paid_save.narrative_flags[Trade.WALLET][winner.copy_id] = Trade.owned(run)[winner.copy_id].duplicate(true)
	paid_save.portable_ticket_piles[GAME][RunState.portable_ticket_origin_key(mat)].winner_pile = [winner.duplicate(true)]
	run.from_dict(paid_save)
	Trade.cash_with_vince(run, quote.token)
	desk._vendor_display(run)
	shown = desk.table_view.wallet.map(func(row): return row.id)
	var spent_in_wallet: bool = shown.has(winner.copy_id) or run.narrative_flags[Trade.WALLET].has(winner.copy_id) or run.inventory.has(RunState.SCRATCH_TICKET_PILE_ITEM_ID)
	if spent_in_wallet or shown.size() != 2 or not shown.has(partial.copy_id) or not shown.has(fresh.copy_id) or run.bankroll != balance + 20 - Trade.VINCE_REDEMPTION_FEE:
		_fail(GAME, "the paid winner remained in the wallet or Vince paid the wrong amount after Continue")

	# Repeat the interrupted reveal with a winning ticket.
	var interrupted := old.duplicate(true)
	var pile: Dictionary = interrupted.portable_ticket_piles[GAME][RunState.portable_ticket_origin_key(mat)]
	pile.active_ticket.payout = 35
	pile.pending_queue = [stale.duplicate(true), partial.duplicate(true)]
	interrupted.narrative_flags[Trade.WALLET].erase(partial.copy_id)
	run.from_dict(interrupted)
	run.current_environment = {"archetype_id":"small_underground_casino", "current_layer_id":"club"}
	run.narrative_flags.vince_gas_phase = posmod(run.game_clock_minutes - 60, Trade.Terms.PERIOD)
	var recovered := Trade.vince_cash_quote(run)
	var restored_pile := run.portable_ticket_state(GAME, mat)
	if not recovered.get("copies", {}).has(revealed.copy_id) or restored_pile.active_ticket.get("copy_id") != partial.copy_id:
		_fail(GAME, "Continue lost the revealed winner or dealt a finished blank from the queue")
		return
	balance = run.bankroll
	Trade.cash_with_vince(run, recovered.token)
	run.from_dict(run.to_dict())
	if Trade.wallet_tickets(run).has(revealed.copy_id) or run.bankroll != balance + 55 - 2 * Trade.VINCE_REDEMPTION_FEE:
		_fail(GAME, "the recovered winning prize was lost or appeared again after payment")


func _check_home_prize_prices(service: MetaCollectionService) -> void:
	const Paper := MetaCollectionService.TicketCollection
	var resolver := CollectionItemResolver.new()
	var blue_pool := int(resolver.bag_item_definitions("", "blue")[0].itemdef_id)
	var item_mean := 0.0
	for i in range(1, 65):
		var key := "sal/%d" % i
		var box := Paper.metadata("bundle", key, "", "roadside")
		box.merge({"instance_id": i, "rng_seed": key, "bagdef_id": blue_pool})
		var contents := Paper.roll_contents(box, resolver, RngStream.new())
		item_mean += int(service.ordinary_collection_price_breakdown(contents.item).price) / 64.0
	print("Sal's blue collectible · %.2f gold average pawn quote across 64 boxes" % item_mean)
	for series: String in Paper.Series.SETS:
		var titles := Paper.Series.titles(series)
		var mean := 0.0
		for title_id: String in titles:
			var weighted := 0
			var weight := 0
			for row: Dictionary in Paper.Series.definition(title_id).prize_table:
				weight += int(row.weight)
				weighted += int(row.weight) * Paper.gold_for_prize(int(row.payout))
			mean += float(weighted) / weight
		var pack_mean := mean * Paper.Series.PACK_SIZE / titles.size()
		print("Sal's ticket counter · %s pack · %.3f gold expected" % [series, pack_mean])
		for product: String in Paper.PRODUCTS:
			var spec: Dictionary = Paper.PRODUCTS[product]
			var opening_value := pack_mean if product == "pack" else pack_mean * int(spec.packs) + item_mean
			if opening_value <= 0 or opening_value >= Paper.product_price(product, series):
				_fail("scratch_tickets", "%s %s can self-fund from its average opening" % [series, product])


func _check_ticket_room_source(game_id: String, run: RunState, cabinet: GameModule) -> void:
	var room := GAME_MODULES.create_room_source(app.library.game(game_id), app.library)
	if room == null or room.get_script() == cabinet.get_script():
		_fail(game_id, "room stock or status requires the full cabinet script")
		return
	var environment := run.current_environment
	var saved := run.to_dict().duplicate(true)
	var venue_rng := run.create_rng("ticket-room-test")
	var stock := room.generate_environment_state(run, environment, venue_rng)
	if stock.is_empty() or stock != cabinet.generate_environment_state(run, environment, run.create_rng("ticket-room-test")):
		_fail(game_id, "room stock differs from the cabinet for the same seed")
	var runtime := room.environment_runtime_state(run, environment)
	if int(runtime.get("unresolved_ticket_count", 0)) < 1 \
			or runtime != cabinet.environment_runtime_state(run, environment) \
			or room.environment_object_state(run, environment) != cabinet.environment_object_state(run, environment) \
			or room.environment_interactable_objects(run, environment) != cabinet.environment_interactable_objects(run, environment):
		_fail(game_id, "room source differs from the cabinet for a pending paid ticket")
	if run.to_dict() != saved:
		_fail(game_id, "room projection changed the saved run")


func _check_practice_scratch_mat() -> void:
	const GAME := "scratch_tickets"
	app.close_game_test_menu()
	app.test_game = GAME
	if not app.start_game_test_session(GAME).get("ok", false):
		_fail(GAME, "could not open the practice scratch machine")
		return
	var run := app.run_state
	var cabinet := app.current_game
	await _tick()
	var bought: Array[String] = []
	for selection in [200, 101]:
		await _click("scratch_buy", selection)
		for ticket in run.current_environment.game_states.scratch_tickets.tray_stack:
			bought.append(ticket.copy_id)
		cabinet.call("advance_line", run, run.current_environment, 10.0, true, app.test_time)
		await _click("scratch_collect_tray")
	await _click("open_inventory_scratch")
	var mat = app.ticket_desk.mat
	if app.run_state != run or app.current_game != cabinet or mat == null or not mat.visible or bought.size() != 5 or mat.ids != bought:
		_fail(GAME, "the practice hand must keep both purchases in sale order")
		return
	var cash := run.bankroll
	mat._select(0)
	mat.primary_button.pressed.emit()
	mat._put_away()
	await _click("open_inventory_scratch")
	if not mat.visible or mat.ids != bought.slice(1) or run.bankroll != cash:
		_fail(GAME, "closing mid-scratch should file exactly one practice ticket without cashing out")
		return
	# Looking at the newest print must not move it to the front of Auto Scratch.
	mat.select_copy(bought.back())
	mat.auto_scratch.pressed.emit()
	mat.auto_scratch.pressed.emit()
	_finish_mat_ticket(mat)
	if mat.filing or mat.ids != bought.slice(2) or run.bankroll != cash:
		_fail(GAME, "Stop should finish the oldest ticket and leave the rest untouched")
		return
	mat.auto_scratch.pressed.emit()
	for expected in bought.slice(2):
		if not mat.filing or mat.mat.game_states.scratch_tickets.last_settled_ticket.copy_id != expected:
			_fail(GAME, "resuming Auto Scratch must file each remaining copy once, oldest first")
			return
		_finish_mat_ticket(mat)
	if mat.filing or not mat.ids.is_empty() or run.bankroll != cash:
		_fail(GAME, "finishing the hand must stop without cashing out")
	mat._put_away()


func _finish_mat_ticket(mat) -> void:
	if mat.sweep and mat.filing: mat.filing.custom_step(INF)
	if mat.filing: mat.filing.custom_step(INF)


func _check_queue_heat_feedback() -> void:
	const GAME := "scratch_tickets"
	app.close_game_test_menu()
	app.test_game = GAME
	if not app.start_game_test_session(GAME).get("ok", false):
		_fail(GAME, "could not open the vending queue to check Heat feedback")
		return
	var run := app.run_state
	var hud = app.structured_hud
	var overlay = app.heat_gain_feedback_overlay
	run.add_suspicion("crowd", 3)
	if not overlay.debug_snapshot().active or hud.current_snapshot().heat_feedback_amount != 3:
		_fail(GAME, "ordinary Heat gains lost their feedback")
	overlay.cancel()
	hud.cancel_heat_feedback()
	var start := run.suspicion_level()
	for second in range(1, 5):
		app.current_game.call("advance_line", run, run.current_environment, 1.0, true, second * 1000)
		if app.current_game.call("queue_heat_glow", false) > 0.0 or run.suspicion_level() != start + second or overlay.debug_snapshot().active or hud.current_snapshot().heat_feedback_active:
			_fail(GAME, "waiting should add one Heat quietly on second %d" % second)
			return
	app._prepare_foundation_run_save()
	if not await _restore(GAME, run.to_dict().duplicate(true), _account()):
		return
	run = app.run_state
	app.current_game.call("advance_line", run, run.current_environment, 1.0, true, 5000)
	if app.current_game.call("queue_heat_glow", false) <= 0.0 or run.suspicion_level() != start + 5 or hud.current_snapshot().heat_feedback_amount != 5 or overlay.debug_snapshot().active:
		_fail(GAME, "the fifth queue Heat after Continue should light the cabinet and meter")
		return
	hud.cancel_heat_feedback()
	# Model a Web frame that rebases the surface clock ahead of the queue.
	app.current_game.call("advance_line", run, run.current_environment, 0.4, true, 25000)
	if app.current_game.call("queue_heat_glow", false) <= 0.0 or app.current_game.call("queue_heat_glow", true) <= 0.0:
		_fail(GAME, "a surface clock jump hid the cabinet glow while in line")
	app.current_game.call("advance_line", run, run.current_environment, 3.6, true, 29000)
	if app.current_game.call("queue_heat_glow", false) > 0.0 or run.suspicion_level() != start + 9 or hud.current_snapshot().heat_feedback_active or overlay.debug_snapshot().active:
		_fail(GAME, "seconds six through nine should add Heat quietly")
	app.current_game.call("advance_line", run, run.current_environment, 1.0, true, 10000)
	if app.current_game.call("queue_heat_glow", false) <= 0.0 or run.suspicion_level() != start + 10 or hud.current_snapshot().heat_feedback_amount != 5 or overlay.debug_snapshot().active:
		_fail(GAME, "the second five queue Heat should light the cabinet and meter again")
	app.current_game.surface_action_command("scratch_wait", 0, false, {}, run, run.current_environment)
	app.current_game.surface_action_command("scratch_wait", 0, false, {}, run, run.current_environment)
	if app.current_game.call("queue_heat_glow", false) > 0.0:
		_fail(GAME, "rejoining the line replayed the previous glow")


func _check_pull_tab_set_price() -> void:
	const GAME := "pull_tabs"
	var run := RunState.new()
	run.from_dict(app.run_state.to_dict())
	var game := app.current_game
	var room := run.current_environment
	var deals: Array = room.game_states[GAME].deals
	# An expensive column and a sold-out column should not mask a cheaper one.
	run.bankroll = 3
	deals[0].price = 1
	deals[1].price = 3
	deals[2].remaining = 0
	deals[2].ticket_sleeve = []
	deals[3].price = 2
	var offer: Dictionary = game.surface_state(run, room).pull_tab_set
	var command := game.surface_action_command("pull_tab_buy_all", 0, false, {}, run, room)
	if offer.indices != [0, 3] or offer.cost != 3 or not command.get("resolve", false):
		_fail(GAME, "the affordable set did not skip unavailable columns")
		return
	var sale := game.resolve_with_context(command.action_id, command.set_stake, run, room, run.create_rng(), command.ui_state)
	if sale.get("bankroll_delta") != -offer.cost or sale.get("pull_tab_ticket_count") != offer.indices.size():
		_fail(GAME, "set price or ticket count changed at purchase")


func _check_pull_tab_reads() -> void:
	const GAME := "pull_tabs"
	var run := RunState.new()
	run.from_dict(app.run_state.to_dict())
	var game := app.current_game
	var room := run.current_environment
	run.portable_ticket_piles.erase(GAME)
	run.bankroll = 200
	var machine := game.generate_environment_state(run, room, run.create_rng("tab-reads"))
	# Place a single winning ticket behind a known number of blanks per column.
	for i in machine.deals.size():
		var deal: Dictionary = machine.deals[i]
		var sleeve := []
		sleeve.resize(i + 2)
		sleeve.fill(-1)
		sleeve.append(0)
		deal.ticket_sleeve = sleeve
		deal.remaining = sleeve.size()
	machine.item_state.xray_targets = game.call("_xray_targets_for_deal_indices", machine.deals, [0, 1])
	room.game_states[GAME] = machine
	var rng := RngStream.new()
	rng.configure(1)
	var miss := game.resolve("tab_detector_scan", 0, run, room, rng)
	var view := game.surface_state(run, room).pull_tab_item_state as Dictionary
	if miss.suspicion_delta != 8 or not view.tab_detector_target.is_empty():
		_fail(GAME, "a missed Peek must charge Heat without giving a tip")
	rng.configure(2)
	var hit := game.resolve("tab_detector_scan", 0, run, room, rng)
	view = game.surface_state(run, room).pull_tab_item_state
	if hit.suspicion_delta != 9 or view.tab_detector_target.get("tickets_until") != 3 or view.tab_detector_target.has("payout"):
		_fail(GAME, "a successful Peek must reveal distance without leaking the prize")
		return
	run.add_item("xray_glasses")
	var buy := func(i: int) -> Dictionary:
		return game.resolve_with_context("buy_tab", machine.deals[i].price, run, room, rng, {"pull_tab_deal_index": i})
	buy.call(1)
	buy.call(0)
	view = game.surface_state(run, room).pull_tab_item_state
	if view.tab_detector_target.get("tickets_until") != 2 or view.xray_targets.size() != 2:
		_fail(GAME, "buying blanks lost the tip or an X-Ray mark")
		return
	var gold: Dictionary = view.xray_targets[0]
	if gold.total_cost != 2 * machine.deals[0].price or gold.total_cost != view.tab_detector_target.total_cost:
		_fail(GAME, "the quoted cost did not include the winning pull")
	buy.call(0)
	buy.call(0)
	view = game.surface_state(run, room).pull_tab_item_state
	var winner: Dictionary = room.game_states[GAME].tray_stack.back()
	if winner.payout != gold.payout or winner.get("read_mark") != "X-RAY" or view.xray_targets.size() != 1 or not view.tab_detector_target.is_empty():
		_fail(GAME, "the paid ticket did not match and retire both reads")
	run.add_item("tab_detector")
	var scan := game.resolve("tab_detector_scan", 0, run, room, rng)
	view = game.surface_state(run, room).pull_tab_item_state
	if scan.suspicion_delta != 0 or not view.tab_detector_active or view.tab_detector_target.get("deal_index") != 1:
		_fail(GAME, "the Detector should turn on for free and track the nearest winner")
		return
	if buy.call(1).suspicion_delta != 0 or buy.call(1).suspicion_delta != 0:
		_fail(GAME, "the Detector charged for a blank")
	var result: Dictionary = buy.call(1)
	var next := game.surface_state(run, room).pull_tab_item_state as Dictionary
	if result.suspicion_delta != view.tab_detector_next_heat or result.suspicion_delta <= 0 or next.tab_detector_target.get("deal_index") != 2:
		_fail(GAME, "the Detector must charge the quoted Heat on a win and find the next one")
	game.active_item_command("tab_detector", run, room, rng)
	if game.surface_state(run, room).pull_tab_item_state.tab_detector_active:
		_fail(GAME, "the item and the machine toggles disagreed")


func _check_pull_tab_hand_order() -> void:
	const GAME := "pull_tabs"
	var run := RunState.new()
	run.from_dict(app.run_state.to_dict())
	var game := app.current_game
	var room := run.current_environment
	# Keep the preceding money roundtrip's partially opened ticket out of this hand.
	run.portable_ticket_piles.erase(GAME)
	room.game_states[GAME] = game.generate_environment_state(run, room, run.create_rng("hand-order"))
	run.bankroll = 200
	var expected: Array = []
	# Two collections, including a second batch larger than a hand page.
	for sets in [1, 3]:
		for _purchase in sets:
			var command := game.surface_action_command("pull_tab_buy_all", 0, false, {}, run, room)
			game.resolve_with_context(command.action_id, command.set_stake, run, room, run.create_rng(), command.ui_state)
		for ticket in room.game_states[GAME].tray_stack:
			expected.append(ticket.id)
		game.surface_action_command("pull_tab_collect_tray", 0, false, {}, run, room)
	if expected.size() <= 10:
		_fail(GAME, "could not buy enough tickets for a second hand page")
		return
	if room.game_states[GAME].ticket_stack.map(func(ticket): return ticket.id) != expected:
		_fail(GAME, "collecting a second batch reordered purchases")
		return
	var saved := RunState.new()
	saved.from_dict(run.to_dict())
	room = saved.current_environment
	var cards: Array = game.call("mat_tickets", saved, room, {})
	if cards.map(func(card): return card.id) != expected:
		_fail(GAME, "restoring the hand changed purchase order")
		return
	if cards.any(func(card): return card.opened or not card.rows.is_empty()):
		_fail(GAME, "the hand exposed sealed rows")
		return
	var select := game.surface_action_command("pull_tab_select", 10, false, {}, saved, room)
	var peel := game.surface_action_command("pull_tab_reveal_next", 0, false, select.ui_state, saved, room)
	var file := game.surface_action_command("pull_tab_file_ticket", 0, false, peel.ui_state, saved, room)
	if file.ui_state.pull_tab_sort_ticket_id != expected[10]:
		_fail(GAME, "selecting a ticket on the second page opened a different purchase")
		return
	game.resolve_with_context(file.action_id, 0, saved, room, saved.create_rng(), file.ui_state)
	expected.remove_at(10)
	cards = game.call("mat_tickets", saved, room, file.ui_state)
	if cards.map(func(card): return card.id) != expected:
		_fail(GAME, "filing a selected pull tab changed the order of other purchases")
		return

	# Stop between peeling and filing. A resume should file the oldest
	# purchase once, leaving the reward with the cashier until redemption.
	var cash := saved.bankroll
	var start := game.surface_action_command("pull_tab_auto_open", 0, false, file.ui_state, saved, room)
	var wallet := room.duplicate(false)
	wallet.inventory_mat = true
	start.ui_state.pull_tab_auto_open_next_msec = 0
	var first := game.surface_auto_action_command(start.ui_state, saved, wallet)
	var stop := game.surface_action_command("pull_tab_auto_open", 0, false, first.ui_state, saved, wallet)
	var stopped := game.surface_state(saved, wallet, stop.ui_state)
	if stopped.pull_tab_auto_open_active or stopped.pull_tab_stack_count != expected.size() \
			or stopped.pull_tab_active_ticket_id != expected.front() or not stopped.pull_tab_stack.front().fully_revealed:
		_fail(GAME, "stopping Auto Open lost the current pull or skipped the oldest ticket")
		return
	var resume := game.surface_action_command("pull_tab_auto_open", 0, false, stop.ui_state, saved, wallet)
	resume.ui_state.pull_tab_auto_open_next_msec = 0
	var next := game.surface_auto_action_command(resume.ui_state, saved, wallet)
	if next.get("action_id") != "sort_tab_ticket" or next.ui_state.pull_tab_sort_ticket_id != expected.front():
		_fail(GAME, "resuming Auto Open did not file the already peeled ticket")
		return
	game.resolve_with_context(next.action_id, 0, saved, wallet, saved.create_rng(), next.ui_state)
	cards = game.call("mat_tickets", saved, wallet, next.ui_state)
	if saved.bankroll != cash or cards.map(func(card): return card.id) != expected.slice(1):
		_fail(GAME, "Auto Open cashed out early or removed the wrong ticket")


func _check_ticket_surface_cash_in(game_id: String, hook_id: String, action_id: String) -> void:
	app.close_game_test_menu()
	app.test_game = game_id
	if not bool(app.start_game_test_session(game_id).get("ok", false)):
		_fail(game_id, "could not open the machine to test redemption")
		return
	var run := app.run_state
	var game := app.current_game
	var machine: Dictionary = run.current_environment.game_states[game_id]
	machine["winner_pile"] = [{"id": "filed-winner", "payout": 100, "price": 1, "tainted": true}]
	var unfinished := {}
	if game_id == "scratch_tickets":
		unfinished = game.call("_roll_ticket", game.call("_ticket_type", "two_fer"), run.create_rng("wide-ticket"), 0, "scratch-in-progress")
		machine["active_ticket"] = unfinished
	game.call("_write_machine_state", run.current_environment, machine, run)
	var reference := RunState.new()
	reference.from_dict(run.to_dict())
	var rng := reference.create_rng()
	var expected: Dictionary = game.environment_action_command(hook_id, action_id, reference, reference.current_environment, rng).get("result", {})
	reference.advance_environment_turns(1)
	GameModule.apply_result(reference, expected, rng)
	app._refresh()
	await _tick()
	var canvas: Control = app.game_surface_canvas
	var position: Vector2 = canvas.local_position_for_surface_action("cash_in_tickets")
	if position.x < 0:
		_fail(game_id, "filed winner could not be cashed from the machine")
		return
	canvas._activate_surface_at_position(position, false)
	await _tick()
	if not expected.get("ok", false) or int(expected.get("suspicion_delta", 0)) <= 0 \
			or not app.last_hook_result.get("ok", false) or app.last_hook_result.bankroll_delta != expected.bankroll_delta \
			or app.last_hook_result.suspicion_delta != expected.suspicion_delta or run.suspicion_level() != reference.suspicion_level() \
			or run.bankroll != reference.bankroll or run.grand_casino_chips != reference.grand_casino_chips \
			or run.current_environment.turns != reference.current_environment.turns:
		_fail(game_id, "machine redemption differed from the cashier's payout, Heat, or turn cost")
	var settled: Dictionary = run.current_environment.game_states[game_id]
	if app.current_screen != "GAME" or app.current_game != game or not settled.winner_pile.is_empty():
		_fail(game_id, "cash-in must clear the wins pile and keep the machine open")
	if game_id == "scratch_tickets" and settled.active_ticket != unfinished:
		_fail(game_id, "cash-in changed the open scratch ticket")
	canvas._activate_surface_at_position(position, false)
	if run.bankroll != reference.bankroll or run.grand_casino_chips != reference.grand_casino_chips \
			or run.current_environment.turns != reference.current_environment.turns:
		_fail(game_id, "the emptied pile allowed a second cash-in")


func _check_blackjack_all_in_double() -> void:
	const GAME := "blackjack"
	const DOUBLE := "blackjack_double"
	app.close_game_test_menu()
	app.test_game = GAME
	app.underground_bankroll = 2
	var opened := app.start_game_test_session(GAME)
	app.underground_bankroll = 0
	if not opened.get("ok", false):
		_fail(GAME, "could not open Underground Blackjack")
		return
	await _tick()
	await _click("blackjack_deal")
	var dealt := _account()
	if dealt.cash != 1 or not _incomplete():
		_fail(GAME, "expected a live hand with one dollar left")
		return
	app._prepare_foundation_run_save()
	if not await _restore(GAME, app.run_state.to_dict().duplicate(true), dealt):
		return
	var rep_before := app.run_state.crew_reputation()
	var heat_cost := app.run_state.alcohol_adjusted_suspicion_delta(1)
	for attempt in range(2):
		for _step in range(35):
			await _tick()
			app._advance_game_surface_automation()
			if app.game_surface_canvas.state.get("can_double", false) and not app.game_surface_canvas.surface_action_is_blocked(DOUBLE) \
					and not app._deferred_embedded_refresh_blocks_current_surface_input():
				break
		app._on_game_surface_action(DOUBLE, 0)
		var quote := app.wager_gate.pending
		if quote == null or quote.action_id != "blackjack_place_bet" or quote.cost != 1 or not app._event_choice_popup_is_visible() or _account() != dealt:
			_fail(GAME, "Double must ask before spending the last dollar")
			return
		if attempt == 0:
			app.cancel_pending_wager_confirmation()
			if app.wager_gate.pending != null or _account() != dealt:
				_fail(GAME, "canceling Double changed the wager")
				return
	app.confirm_pending_wager_action()
	var doubled := _account()
	app.confirm_pending_wager_action()
	if doubled.cash != 0 or int(doubled.entries) != int(dealt.entries) + 1 or _account() != doubled or app.wager_gate.pending != null:
		_fail(GAME, "confirmed Double must charge the extra dollar once")
		return
	for _step in range(30):
		await _tick()
		app._advance_game_surface_automation()
		if not _incomplete():
			break
	var settled := _account()
	if _incomplete() or int(settled.entries) != int(doubled.entries) + 1:
		_fail(GAME, "Double did not settle after the table refresh")
		return
	var cues: Array = app.run_state.suspicion.get("cues", [])
	if cues.size() != 1 or int(cues[0].base_amount) != 1 or int(cues[0].amount) != heat_cost \
			or rep_before - app.run_state.crew_reputation() != heat_cost:
		_fail(GAME, "Double must apply the Drunk penalty to Heat and reputation once")
	await _tick()
	app._advance_game_surface_automation()
	if settled != _account():
		_fail(GAME, "Double settled more than once")



func _check_blackjack_insurance() -> void:
	const GAME := "blackjack"
	for funds in [1, 2, 3]:
		var stake := maxi(1, funds - 1)
		app.close_game_test_menu()
		app.test_game = GAME
		app.underground_bankroll = funds
		app.dealer_ace = true
		var opened := app.start_game_test_session(GAME)
		app.underground_bankroll = 0
		app.dealer_ace = false
		if not opened.get("ok", false):
			_fail(GAME, "could not open the insurance table")
			return
		await _tick()
		app.set_selected_stake(stake, true)
		await _click("blackjack_deal")
		if funds == 1:
			app.confirm_pending_wager_action()
		for _step in range(12):
			await _tick()
		var offers: Array = app.game_surface_canvas.state.get("side_bets_available", [])
		var insurance := offers.find_custom(func(bet): return bet.id == "insurance")
		if insurance < 0 or _account().cash != funds - stake:
			_fail(GAME, "expected a paid hand against an Ace")
			return
		await _click("blackjack_side_bet", insurance)
		if funds > stake:
			if app.pending_wager_confirm_action_id != "blackjack_place_bet" or _account().cash != 1:
				_fail(GAME, "insurance bypassed last-dollar confirmation")
				return
			app.confirm_pending_wager_action()
			app.confirm_pending_wager_action()
			for _step in range(8):
				await _tick()
			await _click("blackjack_side_bet", insurance)
		var session: Dictionary = app._sealed_action_host_ledger(app.run_state, false, false).session
		if _account().cash != 0 or session.get("blackjack_side_bets", []).has("insurance") != (funds > stake):
			_fail(GAME, "unfunded insurance accepted or paid coverage removed")
			return
		await _click("blackjack_hit")
		for _step in range(8):
			await _tick()
		await _click("blackjack_stand")
		for _step in range(10):
			await _tick()
			app._advance_game_surface_automation()
		# The player and dealer push on 19. Only the main wager comes back.
		if _incomplete() or _account().cash != stake or _account().entries != 2 + int(funds > stake):
			_fail(GAME, "insurance prevented or duplicated the payout")


func _check_baccarat_reads() -> void:
	const GAME := "baccarat"
	app.close_game_test_menu()
	app.test_game = GAME
	if not app.start_game_test_session(GAME).get("ok", false):
		_fail(GAME, "could not enter seeded table for the reads")
		return
	var canvas: Control = app.game_surface_canvas
	await _tick()
	var chips := app.run_state.grand_casino_chips
	var heat := app.run_state.suspicion_level()
	var guest: Dictionary = canvas.state.patrons[0].visible_bet
	await _click("baccarat_guest", 0)
	if canvas.state.guest_seat != 0 or not canvas.state.baccarat_bets.is_empty():
		_fail(GAME, "viewing the first guest should only show their wager")
		return
	await _click("baccarat_patron_bet", 0)
	if canvas.state.baccarat_bets.get(guest.id) != guest.stake or canvas.state.guest_seat != -1:
		_fail(GAME, "following a guest should stage their stake and close the choice")
		return
	await _click("baccarat_clear")
	await _click("baccarat_guide", 0)
	await _click("baccarat_guide", 2)
	if canvas.state.shoe_read_active or app.run_state.suspicion_level() != heat:
		_fail(GAME, "reading the instructions started a challenge or charged Heat")
		return
	await _click("baccarat_read_shoe")
	var cues: Array = canvas.state.shoe_read_challenge.get("cue_sequence", [])
	if cues.is_empty():
		_fail(GAME, "shoe read offered no marks")
		return
	var answer := 0
	var choices := ["low", "neutral", "zero"]
	for i in choices.size():
		if cues.count(choices[i]) > cues.count(choices[answer]):
			answer = i
	await _click("baccarat_shoe_read_answer", answer)
	if not app.last_game_result.get("baccarat_shoe_read_applied", false) or app.run_state.suspicion_level() <= heat:
		_fail(GAME, "recalling the common mark must earn a shoe read and cost Heat")
		return
	# A complete eight-deck shoe gives a known distribution including pushes.
	var full: Array = []
	for rank in range(2, 15):
		for copy in 32:
			full.append({"rank": rank})
	var odds := BaccaratGame.Read.chances(full)
	if absf(odds.player - 0.4462466093) > 0.0000001 or absf(odds.banker - 0.4585974226) > 0.0000001 or absf(odds.tie - 0.0951559680) > 0.0000001:
		_fail(GAME, "the shoe count disagrees with the eight-deck draw rules")
		return
	var after := _account()
	await _click("baccarat_shoe_read_answer", answer)
	if _account() != after:
		_fail(GAME, "a repeated answer billed the shoe read twice")
		return
	await _click("baccarat_chip", 2)
	var twenty: Dictionary = canvas.state.shoe_advice
	await _click("baccarat_chip", 0)
	await _click("baccarat_bet", 2)
	if canvas.state.shoe_advice != twenty:
		_fail(GAME, "a partial stake should still quote the playable table minimum")
		return
	await _click("baccarat_clear")
	await _click("baccarat_chip", 3)
	var quarter: Dictionary = canvas.state.shoe_advice
	if twenty.get("fee") != 1 or twenty.get("pick") != "banker" or quarter.get("fee") != 2 or quarter.get("pick") != "player":
		_fail(GAME, "the rounded Banker fee should change the better bet in this shoe")
		return
	await _click("baccarat_bet", 2)
	await _click("baccarat_chip", 2)
	if canvas.state.shoe_advice != quarter or _account() != after:
		_fail(GAME, "the read should price the placed bet without charging for it")
		return
	await _click("baccarat_clear")
	await _click("baccarat_guide", 1)
	await _click("baccarat_edge_sort")
	var calls: Array[int] = []
	for hand in 2:
		await _click("baccarat_deal")
		if not app.last_game_result.get("baccarat_sat_out", false):
			_fail(GAME, "watching a hand required a bet")
			return
		for card in app.last_game_result.baccarat_hand.player_cards.slice(0, 2):
			calls.append(0 if card.rank >= 10 else 1 if card.rank <= 6 else 2)
		await _tick()
		await _tick()
	if not canvas.state.shoe_advice.is_empty():
		_fail(GAME, "a shoe read carried into another hand")
		return
	if not canvas.state.edge_sort_ready:
		_fail(GAME, "watching the Player hands did not unlock recall")
		return
	await _click("baccarat_edge_sort_answer", (calls[0] + 1) % 3)
	await _click("baccarat_edge_undo")
	for call in calls:
		await _click("baccarat_edge_sort_answer", call)
	await _click("baccarat_edge_sort")
	var edge: Dictionary = canvas.state.edge_sort_edge
	if edge.get("hands_remaining", 0) != 3 or edge.get("skill_grade", "") != "perfect" or app.run_state.grand_casino_chips != chips:
		_fail(GAME, "corrected sequence should earn three predictions without wagering")
		return
	if not await _stage_table_bet(GAME, app.current_game.actions(app.run_state, app.run_state.current_environment)):
		return
	var wager: Dictionary = canvas.state.baccarat_bets.duplicate()
	await _click("baccarat_deal")
	if app.last_game_result.get("baccarat_edge_sort_edge_remaining", -1) != 2:
		_fail(GAME, "a prediction must expire each hand")
		return
	await _tick()
	await _tick()
	var settled := _account()
	await _click("baccarat_clear")
	if not canvas.state.baccarat_bets.is_empty():
		_fail(GAME, "Clear did not lift the working chips")
	await _click("baccarat_rebet")
	if canvas.state.baccarat_bets != wager or _account() != settled:
		_fail(GAME, "Rebet must restore the layout without charging for another hand")


func _check_video_poker_swap() -> void:
	const GAME := "video_poker"
	app.close_game_test_menu()
	app.test_game = GAME
	if not app.start_game_test_session(GAME, "triple_double_bonus").ok:
		_fail(GAME, "could not open the bonus cabinet")
		return
	await _tick()
	var before := _account()
	var canvas: GameSurfaceCanvas = app.game_surface_canvas
	await _click("video_poker_deal")
	var opening: Array = canvas.state.hand.duplicate(true)
	await _click("video_poker_hold", 2)
	await _click("video_poker_mark")
	var swap: Dictionary = canvas.state.swap
	if swap.is_empty() or swap.slot == 2 or canvas.state.holds != [2]:
		_fail(GAME, "the preview must leave the chosen hold alone")
		return
	await _click("video_poker_unmark")
	if canvas.state.holds != [2] or canvas.state.hand != opening or not canvas.state.swap.is_empty() or _account() != before:
		_fail(GAME, "backing out of a preview must restore the original choice for free")
		return
	await _click("video_poker_mark")
	for i in 2:
		var meter: Dictionary = canvas.state.holdout_meter
		if meter.chain_complete:
			break
		_set_table_time(meter.beat_results[i].target_msec)
		await _click("video_poker_palm", swap.slot)
	var locked: Dictionary = canvas.state.swap
	if not locked.applied or _account() != before:
		_fail(GAME, "a successful swap must wait for Draw to settle")
		return
	await _click("video_poker_draw")
	var result := app.last_game_result
	var lanes: Array = result.get("video_poker_hand_results", [])
	var expected := opening.duplicate(true)
	expected[swap.slot] = swap.after
	if lanes.size() != 3 or lanes[0].hand != expected or lanes[0].total != swap.pay or lanes[0].drawn_indices != [swap.slot] \
			or result.suspicion_delta != locked.heat or _account().entries != before.entries + 1:
		_fail(GAME, "Draw must honor the exact first hand, payout and heat shown before committing")
		return
	for i in [1, 2]:
		if lanes[i].hand[2] != opening[2] or lanes[i].drawn_indices != [0, 1, 3, 4]:
			_fail(GAME, "the other lanes must use the original holds and draw independently")


func _check_video_poker_guide() -> void:
	const GAME := "video_poker"
	app.close_game_test_menu()
	app.test_game = GAME
	if not app.start_game_test_session(GAME, "jacks_or_better").ok:
		_fail(GAME, "could not open the guided cabinet")
		return
	await _tick()
	var canvas: GameSurfaceCanvas = app.game_surface_canvas
	var before := _account()
	await _click("video_poker_guide", 1)
	await _click("video_poker_bet_one")
	await _click("video_poker_deal")
	var opening: Array = canvas.state.hand.duplicate(true)
	var picks: Array = canvas.state.suggested_holds.duplicate()
	await _click("video_poker_suggest")
	if not canvas.state.easy_mode or canvas.state.holds != picks or canvas.state.coin_count != 2:
		_fail(GAME, "guidance must allow betting and apply only the suggested holds")
		return
	await _click("video_poker_hold", 0)
	await _click("video_poker_mark")
	if canvas.state.marked or canvas.state.holds == picks:
		_fail(GAME, "guided holds should stay editable without arming the cheat")
		return
	await _click("video_poker_guide", 0)
	await _click("video_poker_mark")
	await _click("video_poker_palm")
	if canvas.state.marked or not canvas.state.swap.is_empty() or canvas.state.hand != opening or _account() != before:
		_fail(GAME, "checking the paytable must not unlock a swap or change the guided deal")
		return
	await _click("video_poker_guide", 1)
	await _click("video_poker_suggest")
	await _click("video_poker_draw")
	# Draw settles before the cabinet publishes its next view.
	for frame in 5:
		if not app.deferred_embedded_refresh_pending:
			break
		await _tick()
	if canvas.state.phase != "settled" or not canvas.state.easy_mode or _account().entries != before.entries + 1:
		_fail(GAME, "a guided draw must settle once and keep the guide open (%s, guided %s, entries %d)" % [
			canvas.state.phase, canvas.state.easy_mode, _account().entries - before.entries])
		return
	for index in picks:
		if canvas.state.hand[index] != opening[index]:
			_fail(GAME, "a guided draw changed a held card")
	await _click("video_poker_guide", 0)
	await _click("video_poker_deal")
	if canvas.state.phase != "hold" or canvas.state.easy_mode or canvas.state.assisted_hand:
		_fail(GAME, "a new unaided deal should restore normal play")


func _check_baccarat_all_in_confirmation() -> void:
	const GAME := "baccarat"
	const DEAL := "baccarat_deal"
	const RESOLVE := "deal_baccarat"
	app.close_game_test_menu()
	app.test_game = GAME
	if not bool(app.start_game_test_session(GAME).get("ok", false)):
		_fail(GAME, "could not enter the test table")
		return
	app.game_surface_canvas.set_process(false)
	app.run_state.bankroll = 0
	app.run_state.grand_casino_chips = int(app.game_surface_canvas.state.get("table_minimum", 0))
	app._refresh()
	await _tick()
	var offered := app.current_game.actions(app.run_state, app.run_state.current_environment)
	if not await _stage_table_bet(GAME, offered):
		return
	var before := _account()
	await _click(DEAL)
	if app.pending_wager_confirm_action_id != RESOLVE or not app._event_choice_popup_is_visible() or _account() != before:
		_fail(GAME, "Deal must ask before spending the last chips")
		return
	app.cancel_pending_wager_confirmation()
	await _tick()
	if not app.pending_wager_confirm_action_id.is_empty() or _account() != before:
		_fail(GAME, "canceling the warning must preserve the wallet")
		return
	# Selecting a larger denomination doesn't change the wager already on the felt.
	var denoms: Array = app.game_surface_canvas.state.chip_denominations
	await _click("baccarat_chip", denoms.size() - 1)
	await _click(DEAL)
	if app.pending_wager_confirm_action_id != RESOLVE or app.wager_gate.pending.cost != before.chips or _account() != before:
		_fail(GAME, "canceling must keep the wager available for an explicit retry")
		return
	app.confirm_pending_wager_action()
	await _tick()
	var settled := _account()
	if str(app.last_game_result.get("action_id", "")) != RESOLVE or not bool(app.last_game_result.get("ok", false)) \
			or app.last_game_result.get("baccarat_total_wager") != before.chips or settled.entries != before.entries + 1 \
			or settled.cash != before.cash or settled.chips != before.chips + app.last_game_result.chips_delta:
		_fail(GAME, "confirming must settle the staged wager")
		return
	app.confirm_pending_wager_action()
	await _tick()
	if _account() != settled:
		_fail(GAME, "a second confirmation must not charge the wager again")


func _check_interrupted_baccarat_deal() -> void:
	const GAME := "baccarat"
	const SLOT := "baccarat-interrupted"
	app.close_game_test_menu()
	app.test_game = GAME
	if not app.start_game_test_session(GAME).ok:
		_fail(GAME, "could not open the table for an interrupted deal")
		return
	await _tick()
	if not await _stage_table_bet(GAME, app.current_game.actions(app.run_state, app.run_state.current_environment)):
		return
	var before := _account()
	var bets: Dictionary = app.game_surface_canvas.state.baccarat_bets.duplicate()
	# Interrupt between pressing Deal and committing the result.
	var command := app._sealed_action_host_surface_intent("baccarat_deal", 0, false, app.test_time)
	app._prepare_foundation_run_save()
	if not command.has("_sealed_action_host_delivery") or app.save_service.save_run(app.run_state, SLOT) != OK:
		_fail(GAME, "could not save the interrupted deal")
		return
	var restored := SaveService.new().load_run(SLOT) as RunState
	if restored == null:
		_fail(GAME, "could not load the interrupted deal")
		return
	if not await _resume_cabinet(GAME, restored, before):
		return
	var ledger := app._sealed_action_host_ledger(app.run_state, false, false)
	if ledger.is_empty() or not ledger.pending_delivery.is_empty() or app.game_surface_canvas.state.baccarat_bets != bets or _account() != before:
		_fail(GAME, "Continue must restore the bets without dealing or moving money")
		return
	await _click("baccarat_deal")
	if app.last_game_result.get("baccarat_bets") != bets or _account().entries != before.entries + 1:
		_fail(GAME, "Deal after Continue must settle the restored bets once")


func _check_interrupted_roulette_confirmation() -> void:
	const SLOT := "roulette-confirm"
	app.close_game_test_menu()
	app.test_game = "roulette"
	if not bool(app.start_game_test_session("roulette").get("ok", false)):
		_fail("roulette", "could not enter the test wheel")
		return
	app.game_surface_canvas.set_process(false)
	await _tick()
	var offered := app.current_game.actions(app.run_state, app.run_state.current_environment)
	if not await _stage_table_bet("roulette", offered):
		return
	var before := _account()
	var command := app._sealed_action_host_surface_intent("roulette_spin", 0, true, app.test_time)
	if (command.get("_sealed_action_host_delivery", {}) as Dictionary).is_empty():
		_fail("roulette", "confirm did not stage a delivery")
		return
	app._prepare_foundation_run_save()
	if app.save_service.save_run(app.run_state, SLOT) != OK:
		_fail("roulette", "could not save the interrupted confirmation")
		return

	# Leave the disk checkpoint intact while retrying the same layout all-in.
	app._refresh()
	await _click("table_game_cancel_pending")
	var layout: Array = app.game_surface_canvas.state.roulette_bets.duplicate(true)
	var cost := int(app.game_surface_canvas.state.total_wager_cost)
	if cost <= 0 or _account() != before:
		_fail("roulette", "Cancel lost the layout or moved money")
		return
	app.run_state.bankroll = 0
	app.run_state.grand_casino_chips = cost
	app._refresh()
	var all_in := _account()
	var retry := app._sealed_action_host_surface_intent("roulette_spin", 0, true, app.test_time)
	var claim: Dictionary = retry.get("_sealed_action_host_delivery", {})
	app._refresh()
	await _tick()
	await _click("roulette_clear")
	await _click("table_game_retry_pending")
	var pending := app._sealed_action_host_ledger(app.run_state, false, false)
	if claim.is_empty() or pending.get("pending_delivery", {}) != claim or _account() != all_in \
			or app.pending_wager_confirm_action_id != "spin_roulette":
		_fail("roulette", "Retry must keep the sealed wager and ask before risking the last chips")
		return
	app.confirm_pending_wager_action()
	await _tick()
	var launch: Dictionary = app.game_surface_canvas.state.last_result
	if not launch.get("landing_pending", false) or launch.bets != layout or _account() != all_in:
		_fail("roulette", "Retry changed the locked layout or settled before landing")
		return

	var restored := SaveService.new().load_run(SLOT) as RunState
	if restored == null:
		_fail("roulette", "could not load the interrupted confirmation")
		return
	app.test_time = 1000
	if not await _resume_cabinet("roulette", restored, before):
		return
	var ledger := app._sealed_action_host_ledger(app.run_state, false, false)
	if ledger.is_empty() or not (ledger.get("pending_delivery", {}) as Dictionary).is_empty():
		_fail("roulette", "Continue left a sealed wager pending")
		return
	await _click("roulette_spin")
	await _click("roulette_spin")
	var flight: Dictionary = app.game_surface_canvas.state.last_result
	if not _incomplete() or not flight.get("landing_pending", false) or _account() != before or flight.bets.is_empty():
		_fail("roulette", "recovered table did not reserve the stake for a live launch")
		return
	var reserved := _account()
	var pointer: Signal = app.game_surface_canvas.surface_pointer_action
	pointer.emit("roulette_nudge", 0, "begin", Vector2.ZERO)
	pointer.emit("roulette_nudge", 0, "cancel", Vector2.ZERO)
	pointer.emit("roulette_nudge", 0, "end", Vector2.ZERO)
	if _account() != reserved or app.game_surface_canvas.state.nudge.held:
		_fail("roulette", "cancelled charge changed the wager or stayed pressed")
		return
	var target := int(flight.resolved_at_msec) + int(flight.nudge_plan.target)
	_set_table_time(target - RouletteGame.Nudge.FULL_CHARGE_MSEC)
	pointer.emit("roulette_nudge", 0, "begin", Vector2.ZERO)
	_set_table_time(target)
	app.next_game_surface_realtime_refresh_units = 0
	app._advance_game_surface_realtime_state()
	var quote: Dictionary = app.game_surface_canvas.state.nudge
	pointer.emit("roulette_nudge", 0, "end", Vector2.ZERO)
	var preview: Dictionary = app.game_surface_canvas.state.last_result
	if not preview.get("nudged", false) or _account() != reserved or not _incomplete() \
			or quote.power != 1.0 or preview.nudge_result.heat != quote.heat or preview.nudge_result.grade != "perfect":
		_fail("roulette", "tap failed to redirect the live flight before settlement")
		return
	_set_table_time(app.test_time + 100)
	pointer.emit("roulette_nudge", 0, "begin", Vector2.ZERO)
	pointer.emit("roulette_nudge", 0, "end", Vector2.ZERO)
	app._prepare_foundation_run_save()
	if not await _restore("roulette", app.run_state.to_dict().duplicate(true), reserved):
		return
	var resumed: Dictionary = app.game_surface_canvas.state.last_result
	if resumed.get("tap_msec") != preview.tap_msec or resumed.winning_number != preview.winning_number:
		_fail("roulette", "repeated input or Continue changed the tap")
		return
	if not await _finish("roulette", {"spin_id": flight.spin_id}):
		return
	var landed: Dictionary = app.run_state.current_environment.game_states.roulette.last_result
	if _incomplete() or not landed.get("nudged", false) or landed.spin_id != flight.spin_id \
			or int(_account().chips) != int(before.chips) + int(landed.bankroll_delta) or int(landed.suspicion_delta) != int(quote.heat) or landed.nudge_result != preview.nudge_result \
			or int(_account().entries) != int(before.entries) + 1 or landed.winning_number != preview.winning_number:
		_fail("roulette", "the landing did not settle the original wager with heat: " + _message())
		return
	var paid := _account()
	await _click("roulette_nudge")
	if paid != _account():
		_fail("roulette", "a repeated tap settled the layout again")
		return

	_set_table_time(app.test_time + RouletteGame.ROULETTE_ROUND_DELAY_MSEC)
	app.run_state.bankroll = 0
	app.run_state.grand_casino_chips = cost
	app._advance_game_surface_automation()
	app._refresh()
	if not await _stage_table_bet("roulette", offered):
		return
	var timed := _account()
	_set_table_time(app.test_time + RouletteGame.ROULETTE_ROUND_DELAY_MSEC)
	app._advance_game_surface_automation()
	if app.pending_wager_confirm_action_id != "spin_roulette" or _account() != timed:
		_fail("roulette", "the timer bypassed final-chip confirmation")
		return
	app.cancel_pending_wager_confirmation()
	for _step in range(2):
		await _tick()
		app._advance_game_surface_automation()
	if not app.pending_wager_confirm_action_id.is_empty() or _account() != timed or _incomplete() \
			or app.game_surface_canvas.state.roulette_bets != layout:
		_fail("roulette", "canceling the timed spin looped, launched, or lost the layout")



func _restore(game_id: String, snapshot: Dictionary, expected: Dictionary) -> bool:
	var fresh := RunState.new()
	fresh.from_dict(snapshot)
	return await _resume_cabinet(game_id, fresh, expected)


func _resume_cabinet(game_id: String, fresh: RunState, expected: Dictionary) -> bool:
	if _account(fresh) != expected:
		_fail(game_id, "fresh RunState changed cash, chips, items, or history")
		return false
	app._reset_game_surface_runtime_state(false)
	app.current_game = null
	app.run_state = fresh
	app._bind_run_state_presentation_signals()
	app._refresh_run_action_service()
	app._set_current_screen(app.SCREEN_ENVIRONMENT)
	if not app.enter_game(game_id, app.current_game_state_key):
		_fail(game_id, "resuming saved game failed: " + _message())
		return false
	await _tick()
	return true


func _stage_table_bet(game_id: String, offered: Dictionary) -> bool:
	var target := "red" if game_id == "roulette" else "banker"
	var index := _target_index(game_id, target)
	if index < 0:
		_fail(game_id, "could not find legal target " + target)
		return false
	var view: Dictionary = app.game_surface_canvas.state
	var stake := int(view.get("table_minimum", view.get("rules", {}).get("outside_min_each", offered.get("stake_floor", 1))))
	var chips: Array = app.game_surface_canvas.state.get("chip_denominations", [])
	var chip_index := chips.find(stake)
	if chip_index < 0:
		chip_index = 0
	if chips.is_empty():
		_fail(game_id, "could not find legal chip")
		return false
	await _click(game_id + "_chip", chip_index)
	for _step in range(ceili(float(stake) / float(chips[chip_index]))):
		await _click(game_id + "_bet", index)
	return true


func _begin(game_id: String, offered: Dictionary) -> Dictionary:
	if game_id in ["roulette", "baccarat"]:
		if not await _stage_table_bet(game_id, offered):
			return {}
		if game_id == "roulette":
			await _click("roulette_spin")
			await _click("roulette_spin")
			return {"spin_id": app.game_surface_canvas.state.last_result.get("spin_id", "")}
		return {"paid_on_finish": true}
	if game_id == "bar_dice":
		await _click("bar_dice_stake")
		await _click("bar_dice_roll")
		var opening: Dictionary = app.game_surface_canvas.state
		if not _incomplete() or opening.player.size() != 5 or opening.house.size() != 5:
			_fail(game_id, "one tap did not open both hands")
			return {}
		# Hold a low die explicitly and release every other die. Neither the
		# suggestion engine nor Continue may change that choice.
		var held: int = opening.player.find(opening.player.min())
		for i in 5:
			if (i in opening.reroll) == (i == held):
				await _click("bar_dice_select", i)
		await _click("bar_dice_shake")
		var turn: Dictionary = app.game_surface_canvas.state
		if turn.shake_number != 2 or turn.player[held] != opening.player[held] or held in turn.reroll:
			_fail(game_id, "an explicit hold changed on the second roll")
			return {}
		if turn.reroll.is_empty():
			await _click("bar_dice_select", (held + 1) % 5)
		turn = app.game_surface_canvas.state
		return {"paid_on_finish": true, "player": turn.player, "rival": turn.house, "moving": turn.reroll, "stake": turn.active_stake}
	if game_id == "blackjack":
		await _click("blackjack_deal")
		return {"paid": true}
	if game_id == "video_poker":
		await _click("video_poker_deal")
		await _click("video_poker_hold", 0)
		return {"paid_on_finish": true, "hand": app.game_surface_canvas.state.hand}
	if game_id == "crew_draw_poker":
		# The player's starting seat may owe no blind.
		app._resolve_game_action("deal", true, true)
		await _tick()
		for _step in range(8):
			var poker_ids := _legal_ids()
			if "call" in poker_ids or "fold" in poker_ids:
				await _check_holdem_decision()
				var run := app.run_state
				var game := app.current_game
				for action in ["call", "raise"]:
					if action in poker_ids and game.wager_cost_for_context(action, 1, run, run.current_environment, app._current_game_surface_ui_state()) > 0:
						var cash := run.bankroll
						app._resolve_game_action(action, true, true)
						await _tick()
						if app.run_state.bankroll < cash:
							return {"paid": true}
				break
			if "observe" not in poker_ids:
				break
			app._resolve_game_action("observe", true, true)
			await _tick()
		_fail(game_id, "could not reach live Hold’em decisions: " + str(_legal_ids()))
		return {}
	if game_id == "craps":
		# Use the generated venue's Pass Line minimum.
		var view: Dictionary = app.game_surface_canvas.state
		var stake := int(view.get("table_minimum", 5))
		var ui := app._current_game_surface_ui_state()
		ui["craps_pending_bets"] = {"pass_line": stake}
		app._resolve_game_action("roll_craps", true, true, false, ui, false, stake)
		await _tick()
		if not bool(app.last_game_result.get("ok", false)):
			_fail(game_id, "paid Pass wager rejected: " + _message())
			return {}
		return {"paid": true}
	var run := app.run_state
	var game := app.current_game
	var stake := maxi(1, int(offered.get("stake_floor", 1)))
	var ui := app._current_game_surface_ui_state()
	for row in offered.get("legal_actions", []):
		var id := str(row.get("id", ""))
		if id.is_empty() or game.wager_cost_for_context(id, stake, run, run.current_environment, ui) <= 0:
			continue
		app._resolve_game_action(id, false, true, false, {}, false, stake)
		await process_frame
		if not bool(app.last_game_result.get("ok", false)):
			_fail(game_id, "paid action %s was rejected: %s" % [id, _message()])
			return {}
		if game_id == "coin_pusher" and not _settle_pusher():
			return {}
		return {"paid": true}
	_fail(game_id, "no paid action in the module's legal actions")
	return {}


func _finish(game_id: String, boundary: Dictionary) -> bool:
	match game_id:
		"claw_machine":
			await _click("claw_drop")
		"blackjack":
			for _step in range(8):
				if not _incomplete():
					break
				await _tick()
				app._advance_game_surface_automation()
				var view: Dictionary = app.game_surface_canvas.state
				if bool(view.get("can_stand", false)):
					await _click("blackjack_stand")
					break
		"baccarat":
			await _click("baccarat_deal")
		"roulette":
			if not _incomplete() or app.game_surface_canvas.state.last_result.get("spin_id", "") != boundary.spin_id:
				_fail(game_id, "the pending launch did not survive the checkpoint")
				return false
			# Let the locked layout settle on its own with no tap.
		"bar_dice":
			var turn: Dictionary = app.game_surface_canvas.state
			if not _incomplete() or turn.player != boundary.player or turn.house != boundary.rival or turn.reroll != boundary.moving:
				_fail(game_id, "the hands or holds changed across Continue")
				return false
			await _click("bar_dice_shake")
			var result: Dictionary = app.game_surface_canvas.state
			if _incomplete() or result.phase != "settled" or app.last_game_result.get("bar_dice_stake") != boundary.stake:
				_fail(game_id, "the final throw did not settle the agreed bet")
				return false
			var expected := "win" if result.player_total > result.house_total else "lose" if result.player_total < result.house_total else "push"
			if result.outcome != expected:
				_fail(game_id, "the result disagreed with the two totals")
				return false
		"video_poker":
			await _click("video_poker_draw")
		"scratch_tickets":
			await _click("scratch_collect_tray")
			await _click("scratch_all")
			await _click("scratch_file_ticket")
		"pull_tabs":
			await _click("pull_tab_collect_tray")
			await _click("pull_tab_auto_open")
		"crew_draw_poker":
			for _step in range(16):
				if not _incomplete():
					break
				var ids := _legal_ids()
				var action := ""
				for candidate in ["fold", "observe", "call", "draw"]:
					if candidate in ids:
						action = candidate
						break
				if action.is_empty():
					break
				app._resolve_game_action(action, true, true)
				await _tick()
			if "cash_out" in _legal_ids():
				app._resolve_game_action("cash_out", true, true)
				await _tick()
		"craps":
			for _step in range(20):
				var view: Dictionary = app.game_surface_canvas.state
				if int(view.get("point", 0)) == 0:
					break
				var ui := app._current_game_surface_ui_state()
				ui["craps_pending_bets"] = {}
				app._resolve_game_action("roll_craps", true, true, false, ui)
				await _tick()
			if int(app.game_surface_canvas.state.get("point", 0)) != 0:
				_fail(game_id, "paid Pass wager did not settle")
				return false
	for _step in range(25):
		await _tick()
		app._advance_game_surface_automation()
		if not _incomplete() and game_id not in ["scratch_tickets", "pull_tabs"]:
			break
	if game_id == "pull_tabs":
		var mat = app.ticket_desk.pull_tab_mat
		var view: Dictionary = app.game_surface_canvas.state
		if mat == null or not mat.visible or view.pull_tab_auto_open_active or view.pull_tab_stack_count != 0:
			_fail(game_id, "Auto Open must finish filing the hand while the counter mat has focus")
			return false
		mat._put_away()
	if _incomplete():
		_fail(game_id, "round remained open: " + _message())
		return false
	return true


func _legal_ids() -> Array:
	return app.current_game.legal_actions(app.run_state, app.run_state.current_environment).map(func(row): return row.get("id", ""))


func _settle_pusher() -> bool:
	# Save only after the paid drop reaches a durable checkpoint.
	var game := app.current_game
	var run := app.run_state
	var room := run.current_environment
	if not game.requires_chunked_exit_settle(run, room):
		return true
	game.begin_chunked_exit_settle(run, room)
	for _step in range(80):
		if bool(game.advance_chunked_exit_settle(run, room, 32).get("done", false)):
			game.finalize_chunked_exit_settle(run, room)
			return game.foundation_save_ready(run, room)
	_fail("coin_pusher", "paid drop did not settle to a durable checkpoint")
	return false


func _target_index(game_id: String, target: String) -> int:
	var view: Dictionary = app.game_surface_canvas.state
	var rows: Array = view.get("bet_targets", [])
	for index in range(rows.size()):
		if str(rows[index].get("id", "")) == target or str(rows[index].get("type", "")) == target:
			return index
	if game_id == "baccarat" and target == "banker":
		return 4
	return -1


func _accounted(game_id: String, before: Dictionary, start: int, after: Dictionary) -> bool:
	# Hold'em records the session swing at settlement.
	if game_id == "crew_draw_poker":
		var table: Dictionary = app.run_state.current_environment.get("game_states", {}).get(game_id, {})
		if not bool(table.get("session_settled", false)) or int(table.get("hand_number", 0)) != 1 				or after.cash != before.cash + int(table.get("session_swing", 0)) or after.chips != before.chips:
			_fail(game_id, "expected one settled Hold’em hand and exact session swing: " + _message())
			return false
		return true
	var count := 0
	var currency := GameModule.presentation_currency_for_game(app.run_state, game_id, app.run_state.current_environment)
	var cash_delta := 0
	var chips_delta := 0
	for entry in app.run_state.story_log.slice(start):
		if entry.get("type", "") != "game_action" or entry.get("game_id", "") != game_id:
			continue
		count += 1
		cash_delta += int(entry.get("bankroll_delta", 0))
		chips_delta += int(entry.get("chips_delta", 0)) if currency == "chips" else 0
		if currency == "chips" and entry.get("currency", "") == "chips":
			cash_delta -= int(entry.get("bankroll_delta", 0))
			chips_delta += int(entry.get("currency_delta", entry.get("chips_delta", 0))) - int(entry.get("chips_delta", 0))
	if count == 0:
		_fail(game_id, "no journaled paid outcome was recorded")
		return false
	if before.cash + cash_delta != after.cash or before.chips + chips_delta != after.chips:
		_fail(game_id, "wallet totals differ from per-action net: %s + %s/%s != %s" % [before, cash_delta, chips_delta, after])
		return false
	return true


func _check_pinball_contacts() -> void:
	var sim := PinballSim.new()
	sim.configure(PinballBoard.new().compile(PinballBoards.bumper_alley()), 42)
	var a := sim.launch_ball({"position":Vector2(0.45,0.105)})
	var b := sim.launch_ball({"position":Vector2(0.49,0.105)})
	sim.velocities[a] = Vector2.RIGHT
	sim.velocities[b] = Vector2.LEFT
	sim.set_controls(0.0,0.0,true,false)
	sim.step_tick()
	if sim.velocities[a].x >= 0 or sim.velocities[b].x <= 0 or sim.flipper_rescue_count != 0:
		_fail("slot", "Multiball did not exchange momentum independently of a distant flip")
	var pivot := sim.flipper_positions[0]
	sim.positions[a] = pivot + sim.flipper_arm(0,sim.tick+1)*0.65 + Vector2.UP*sim.ball_radius*1.8
	sim.velocities[a] = Vector2.DOWN*0.3
	sim.step_tick()
	if sim.flipper_rescue_count != 1 or sim.velocities[a].y >= 0:
		_fail("slot", "A timed flip did not lift the ball at the point of contact")


func _check_pinball_sealed_controls() -> void:
	const GAME := "slot"
	app.close_game_test_menu()
	app.test_game = GAME
	if not bool(app.start_game_test_session(GAME, "slot").get("ok", false)):
		_fail(GAME, "could not enter the Pinball test cabinet")
		return
	app.game_surface_canvas.set_process(false)
	var run := app.run_state
	var environment := run.current_environment
	var state_key := app.current_game_state_key
	var machine := SLOT_STATE.read_machine(environment, state_key)
	var active := PINBALL.new().open(machine, "em_bumper_drop", 10, run.create_rng("sealed_pinball_clock"))
	machine["active_bonus"] = active
	machine["slot_bonus_trigger_revealed"] = true
	SLOT_STATE.write_runtime_machine(environment, state_key, machine)
	app._refresh()
	await _tick()

	# Compare proposals on the same frame before realtime physics advances the ball.
	var bankroll := run.bankroll
	for action in ["slot_bonus_launch", "slot_bonus_left", "slot_bonus_right", "slot_bonus_power_64"]:
		var tick_before := int(PINBALL.live_status(active).get("tick", -1))
		app._on_game_surface_action(action, 0, false)
		var live := PINBALL.live_status(active)
		if not bool(app.last_game_result.get("ok", false)) or str(app.last_game_result.get("action_id", "")) != action \
				or int(live.get("active_ball_count", 0)) <= 0 or int(live.get("tick", -1)) != tick_before \
				or app.run_state.bankroll != bankroll:
			_fail(GAME, "a sealed Pinball control changed physics time or settled an active ball: %s" % action)
			return
	var before_refresh := int(PINBALL.live_status(active).get("tick", -1))
	await _tick()
	if int(PINBALL.live_status(active).get("tick", -1)) <= before_refresh:
		_fail(GAME, "the live Pinball ball did not move on the realtime refresh")


func _account(run: RunState = null) -> Dictionary:
	var source := app.run_state if run == null else run
	return {"cash": source.bankroll, "chips": source.grand_casino_chips, "items": source.inventory.duplicate(true),
		"entries": source.story_log.filter(func(row): return row.get("type", "") == "game_action").size()}


func _click(action: String, index: int = 0) -> void:
	app._on_game_surface_action(action, index)
	await _tick()


func _set_table_time(now_msec: int) -> void:
	app.test_time = now_msec
	var canvas: Control = app.game_surface_canvas
	canvas.surface_simulation_clock_msec = app.test_time
	canvas.surface_presentation_clock_msec = app.test_time


func _tick() -> void:
	_set_table_time(app.test_time + 2000)
	app.next_game_surface_realtime_refresh_units = 0
	app._advance_game_surface_realtime_state()
	await process_frame


func _incomplete() -> bool:
	return app.current_game != null and app.current_game.wager_activity_incomplete(
		app.run_state, app.run_state.current_environment, app._current_game_surface_ui_state())


func _message() -> String:
	return str(app.last_game_result.get("message", "")) + " / " + str(app.message_label.text)


func _fail(game_id: String, detail: String) -> void:
	failures.append(game_id + ": " + detail)
