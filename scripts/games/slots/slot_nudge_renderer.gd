extends RefCounted
## The bonus coin is the next face on the last drum. A press changes
## only that drum's remaining travel, starting on the frame the player saw.

const Token := preload("res://scripts/games/slots/slot_token.gd")
const Cabinet := preload("res://scripts/games/slots/slot_cabinet.gd")


static func apply(sig: Dictionary, state: Dictionary, plan: Dictionary, ms: int) -> void:
	var spring: Dictionary = plan.get("spring", {})
	var hit: Dictionary = plan.get("nudge", {})
	if sig.result_reveal_ready or sig.reel_motion.is_empty() or (not spring.has("bell") and not hit.has("height")):
		return
	var pressed := not hit.is_empty()
	var frame := ms if pressed else int(state.get("slot_spin_elapsed_msec", ms))
	var sample := hit if pressed else Token.sample(spring, mini(frame,int(spring.end)))
	var release := frame if pressed else frame - int(spring.end)
	var win: bool = hit.skill_outcome == "perfect" if pressed else state.slot_win_kind == "feature"
	var last: Dictionary = sig.reel_motion.back()
	var rows := int(state.slot_row_count)
	var lift := float(sample.height)
	var live := not pressed and Token.open_at(spring, frame)
	sig["peek"] = true
	sig["nudge_live"] = live
	sig["cue"] = live and frame >= int(spring.bell) and sample.skill_outcome == "perfect"
	sig["listen"] = not pressed and frame >= int(spring.start)-350 and release < 0
	sig["nudge_result"] = hit
	sig["hide_locks"] = release < roundi(Token.SNAP_SEC*1000)
	if release >= 0:
		var target := float(rows - rows/2) if win else 0.0
		var t := release * 0.001
		var p := clampf(t / Token.SNAP_SEC,0.0,1.0)
		var q := clampf((t-Token.SNAP_SEC)/Token.SETTLE_SEC,0.0,1.0)
		lift = lerpf(lift,target,1.0-pow(1.0-p,3))
		lift += sin(q*TAU)*(1.0-q)*0.085*(1.0 if win else -1.0)
		last["phase"] = "settled" if q >= 1.0 else "settle"
		last["scroll_cells"] = 0.0
		last["blur"] = 0.24*sin(p*PI)
	last["scroll_cells"] = float(last.scroll_cells)+lift


# Clip the gold rim to the reel glass. The stamp uses the same full-size
# target as the final symbol so the coin never shrinks to fit the peek.
static func draw_coin(s, cab: Cabinet, face: Rect2, clip: Rect2, symbol: String, lit: bool) -> void:
	var stamp := face.grow(-12 if cab.edition == 0 else -5)
	if cab.edition == 0:
		stamp.size.y -= 21
	var r := minf(stamp.size.x,stamp.size.y)*0.5
	var c := stamp.get_center()
	var edge := clampf((c.y-clip.end.y+2)/r,-1.0,1.0)
	var arc := acos(edge)
	if arc > 0.0:
		s.draw_arc(c,r-1,-PI*0.5-arc,-PI*0.5+arc,48,Cabinet.GOLD if lit else Color("#b77823"),4)
		s.draw_arc(c,r-3,-PI*0.5-arc,-PI*0.5+arc,48,Cabinet.WHITE if lit else Cabinet.GOLD,2)
	cab.art.draw(s,symbol,stamp,clip)
