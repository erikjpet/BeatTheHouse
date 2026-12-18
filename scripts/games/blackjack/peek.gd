extends RefCounted

# A lift is private until the release. The host clocks both edges of the
# gesture and checks the dealer's actual gaze when the corner is turned.
const LIFT := "blackjack_peek_lift"
const RELEASE := "blackjack_peek_release"
const FOLD := "blackjack_peek_fold"
const BUTTON := Rect2(686, 391, 110, 29)
const LIFT_MSEC := 380
const STEADY_MSEC := 1200
const TURN_MSEC := 340


static func intent(phase: String, pos: Vector2) -> Dictionary:
	var action := ""
	match phase:
		"begin": action = LIFT
		"cancel": action = FOLD
		"end": action = RELEASE if BUTTON.grow(10).has_point(pos) else FOLD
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


static func held(state: Dictionary, now: int) -> int:
	var start := int(state.get("peek", {}).get("started", -1))
	return maxi(0, now - start) if start >= 0 else -1
