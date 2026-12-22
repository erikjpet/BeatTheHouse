extends RefCounted

# A lift is private until the release. The host clocks both edges of the
# gesture and checks the dealer's actual gaze when the corner is turned.
const LIFT := "blackjack_peek_lift"
const RELEASE := "blackjack_peek_release"
const FOLD := "blackjack_peek_fold"
const BUTTON := Rect2(686, 391, 110, 29)
const DUEL_BUTTON := Rect2(690, 350, 95, 26)
const LIFT_MSEC := 380
const STEADY_MSEC := 1200
const TURN_MSEC := 340


static func intent(phase: String, pos: Vector2, duel: bool = false) -> Dictionary:
	var button := DUEL_BUTTON if duel else BUTTON
	var action := ""
	match phase:
		"begin": action = LIFT
		"cancel": action = FOLD
		"end": action = RELEASE if button.grow(10).has_point(pos) else FOLD
		_: return {"handled": false}
	return {"handled": true, "blackjack_surface_intent": action, "blackjack_surface_intent_index": 0}


static func extra_heat(held_msec: int) -> int:
	return clampi(ceili(float(held_msec - STEADY_MSEC) / 450.0), 0, 6)


static func view(session: Dictionary) -> Dictionary:
	return {
		"started": int(session.get("peek_lift_msec", -1)),
		"turned": int(session.get("peek_turned_msec", -1)),
		"heat": int(session.get("peek_linger_heat", 0)),
	}


# Reads the table clock only while a card is lifted or turning, so the art
# around a resting card can stay on the GPU.
static func now(s, state: Dictionary) -> int:
	var peek: Dictionary = state.get("peek", {})
	var turned := int(peek.get("turned", -1))
	if int(peek.get("started", -1)) >= 0 or (turned >= 0 and s.surface_simulation_clock_msec < turned + TURN_MSEC):
		return int(s.surface_simulation_time_msec())
	return roundi(s.surface_simulation_clock_msec)


static func held(state: Dictionary, now: int) -> int:
	var start := int(state.get("peek", {}).get("started", -1))
	return maxi(0, now - start) if start >= 0 else -1


static func turn_progress(state: Dictionary, now: int, reduced_motion: bool) -> float:
	# The face and its total must agree on the first static frame as well.
	var turned := int(state.get("peek", {}).get("turned", -1))
	if reduced_motion or turned < 0 or now < turned:
		return 1.0
	return smoothstep(0, TURN_MSEC, now - turned)
