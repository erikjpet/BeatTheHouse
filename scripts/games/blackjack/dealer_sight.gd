extends RefCounted

# Board-space sight lines. A lifted card keeps its place on the felt, so the
# player can judge the same footprint before and during a lift.
const EYES := Vector2(449, 50)
const HALF_BRIDGE := 6.0
const CARD_SIZE := preload("res://scripts/games/salon_cards.gd").CARD
const DEALER_SCALE := 0.86
const HOLE := Rect2(Vector2(450, 136), CARD_SIZE * DEALER_SCALE)
const DUEL_EYES := Vector2(449, 86)
const DUEL_SCALE := 0.78
const DUEL_ROW := Vector2(386, 158)
const DUEL_HOLE := Rect2(DUEL_ROW + Vector2(54 * DUEL_SCALE, 0), CARD_SIZE * DUEL_SCALE)
const WAGER := Vector2(452, 305)


static func project(phase: float, attention: int, danger: int, window_percent: int, session: Dictionary, now: int) -> Dictionary:
	# Scan the bets, turn to check the rack, then come back across the felt.
	# Broken cufflinks shorten the turn. Suspicion widens peripheral vision
	# and makes the dealer keep the down card in sight even at the far turn.
	var scan := cos(TAU * (phase - 0.12))
	var glance := 1.0 - smoothstep(0.0, 0.16 * window_percent / 100.0, absf(phase - 0.62))
	var pressure := float(maxi(attention + 4, danger))
	var alert := smoothstep(46.0, 62.0, pressure)
	var spread := 0.32 + 0.0023 * pressure
	# The far turn of the scan leaves the bet in the dark for about a second.
	var swing := lerpf(0.76, 0.60, alert) if scan > 0.0 else 0.30
	var aim := 0.22 + swing * scan - glance * lerpf(0.88, 0.22, alert)
	var depth := 262.0 + 14.0 * sin(TAU * phase) - glance * 92.0 * (1.0 - alert)

	# Rourke has no distractions. He checks his shoe on the opposite
	# side, leaving a brief playable opening even at high aggression.
	if session.get("boss_duel_session", false):
		aim = -0.06 + 0.25 * scan + 1.5 * glance
		return {"left": aim - spread, "right": aim + spread, "depth": 189.0 - 46.0 * glance, "duel": true}

	# A distraction pulls the gaze all the way to a real side of the table.
	# The trailing edge approaches the card before the normal sweep resumes.
	var start := int(session.get("dealer_lookaway_started_msec", 0))
	var duration := int(session.get("dealer_lookaway_duration_msec", 0))
	var remaining := start + duration - now
	if start > 0 and duration > 0 and now >= start and remaining > -200:
		var right := str(session.get("dealer_distraction_id", "")) in ["pit_glance", "drink_pass"]
		var from_beam: Dictionary = session.get("dealer_turn_from", {})
		var approach := smoothstep(0, 190, now - start)
		var turn := smoothstep(0, 380, remaining)
		var resume := smoothstep(0, 200, -remaining)
		var glance_aim := lerpf(1.03, 1.61, turn) if right else lerpf(-0.64, -1.22, turn)
		aim = lerpf(glance_aim + scan * 0.06 * turn, aim, resume)
		depth = lerpf(156.0 - 30.0 * turn, depth, resume)
		spread = lerpf(0.36, spread, resume)
		# A second distraction may interrupt a turn already in progress.
		if approach < 1.0 and not from_beam.is_empty():
			return {
				"left": lerpf(from_beam.left, aim - spread, approach),
				"right": lerpf(from_beam.right, aim + spread, approach),
				"depth": lerpf(from_beam.depth, depth, approach),
			}
	return {"left": aim - spread, "right": aim + spread, "depth": depth}


static func eyes(beam: Dictionary) -> Vector2:
	return DUEL_EYES if beam.get("duel", false) else EYES


static func hole(beam: Dictionary) -> Rect2:
	return DUEL_HOLE if beam.get("duel", false) else HOLE


static func left_at(beam: Dictionary, depth: float) -> float:
	return eyes(beam).x - HALF_BRIDGE + float(beam.left) * depth


static func right_at(beam: Dictionary, depth: float) -> float:
	return eyes(beam).x + HALF_BRIDGE + float(beam.right) * depth


# Project only the part of the light at the card's depth onto its width.
# The reflection on the card back and the release decision share this strip.
static func lit_strip(beam: Dictionary, target: Rect2) -> Vector2:
	var origin := eyes(beam)
	var near := maxf(0.0, target.position.y - origin.y)
	var far := minf(float(beam.depth), target.end.y - origin.y)
	if near > far:
		return Vector2(1, 0)
	var first := minf(left_at(beam, near), left_at(beam, far))
	var last := maxf(right_at(beam, near), right_at(beam, far))
	return Vector2(maxf(first, target.position.x), minf(last, target.end.x))


static func covers(beam: Dictionary, target: Rect2) -> bool:
	var strip := lit_strip(beam, target)
	return strip.x <= strip.y


# The bet sits past the player's cards. A gaze over that spot sees every chip.
static func on_wager(beam: Dictionary) -> bool:
	if beam.is_empty() or beam.get("duel", false):
		return not beam.is_empty()
	var reach := WAGER.y - EYES.y
	return left_at(beam, reach) < WAGER.x + 30.0 and right_at(beam, reach) > WAGER.x - 30.0
