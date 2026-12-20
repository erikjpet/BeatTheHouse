extends RefCounted

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const ID := "after_the_draw"


static func available(run: RunState) -> bool:
	if run.numbers_state == null or run.is_tutorial_run() or run.challenge_cheat_actions_disabled():
		return false
	return run.crystal_ball_memory.get("completion_path") == ID \
		or not run.numbers_state.knowledge.get("staggered_close_rumor_ids", []).is_empty() \
		or run.numbers_silas_is_here() or visible_rumor(run)


static func visible_rumor(run: RunState) -> bool:
	for rumor: Dictionary in run.current_environment.get("town_rumors", []):
		if str(rumor.get("fact_id", "")).begins_with("numbers_stagger:"):
			return true
	return false


static func decide(view: Dictionary, rules: Dictionary) -> Dictionary:
	var numbers: Dictionary = view.get(ID, {})
	var cash := int(view.get("run", {}).get("cash", 0))
	var reserve := int(rules.get("cash_reserve", 10))
	var known := str(numbers.get("number", ""))
	var stake := int(numbers.get("stake", 1))
	if bool(numbers.get("paid", false)):
		return _step("draw_paid", "paid")
	if bool(numbers.get("pending", false)):
		return _step("draw_settle", "paid")
	if not bool(numbers.get("rumors", false)):
		return _step("draw_rumor", "rumors", "event:town_rumor_staff")
	var has_tip := bool(numbers.get("tip", false))
	var required_cash := reserve + stake + (int(numbers.get("handle_price", 0)) if known.is_empty() else 0)
	if not has_tip:
		required_cash += int(numbers.get("tip_price", 0))
	if cash < required_cash:
		return _step("draw_save_cash", "handle" if has_tip else "tip")
	var ready := bool(numbers.get("posted", false)) and not bool(numbers.get("tried", false))
	var stage := "slip" if not known.is_empty() else "handle"
	if has_tip and (bool(numbers.get("tried", false)) or (bool(numbers.get("posted", false)) and not bool(numbers.get("window_open", false)))):
		return _step("draw_wait", stage)
	if has_tip and ready and not known.is_empty():
		var book := _reachable_book(numbers, cash - required_cash)
		if book.is_empty():
			return _step("draw_wait", "slip")
		if bool(book.get("current", false)):
			return _step("draw_slip", "slip", "numbers:book", {"label": known, "item": str(stake)})
		return _step("travel_to", "slip", str(book["id"]), {"place": str(book["label"])})
	if not bool(numbers.get("silas_here", false)):
		var silas: Dictionary = numbers.get("silas_stop", {})
		if not silas.is_empty() and int(silas.get("cost", 0)) <= cash - required_cash:
			return _step("travel_to", "handle" if has_tip else "tip", str(silas["id"]), {"place": str(silas["label"])})
		return _step("draw_find_silas", "handle" if has_tip else "tip", "silas_snitch")
	if not has_tip:
		return _step("draw_tip", "tip", "silas_buy_route_tip")
	if ready and bool(numbers.get("handle_available", false)) and not _reachable_book(numbers, cash - required_cash).is_empty():
		return _step("draw_handle", "handle", "silas_buy_today_handle")
	return _step("draw_wait", "handle")


static func _reachable_book(numbers: Dictionary, fare_budget: int) -> Dictionary:
	var best := {}
	var now := int(numbers.get("action", 0))
	for book: Dictionary in numbers.get("books", []):
		var travel := int(book.get("travel_actions", 0))
		if int(book.get("cost", 0)) > fare_budget or now + travel >= int(book.get("close_action", 0)):
			continue
		if best.is_empty() or travel < int(best["travel_actions"]):
			best = book
	return best


static func _step(intent: String, row: String, target: String = "", params: Dictionary = {}) -> Dictionary:
	return Decision.make("", intent, target, params, "draw." + row)
