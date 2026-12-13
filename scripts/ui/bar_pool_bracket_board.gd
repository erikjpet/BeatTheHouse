extends RefCounted
## A chalkboard hanging off the table's front rail.

const Pool := preload("res://scripts/ui/bar_pool.gd")
const TROPHY := preload("res://assets/art/items/champ_trophy.png")
const ACTION := Rect2(481, 253, 77, 23)
const CHALK := Color("#ede3c6")
const MUTED := Color("#bfcec1")
const GOLD := Color("#e8c180")


static func action_label(state: Dictionary, pool: Pool) -> String:
	match str(state.phase):
		"open": return "Join for free"
		"final_call": return "Play final"
		"lost_semifinal", "lost_final", "champion": return "Free play" if pool.match_state.enabled else ""
	return ""


static func paint(canvas: CanvasItem, state: Dictionary, pool: Pool, hover: Vector2) -> void:
	var panel := Rect2(223, 233, 346, 56)
	canvas.draw_rect(panel.grow(1), Color("#251e29"))
	canvas.draw_rect(panel, Color("#906950"))
	canvas.draw_rect(panel.grow(-2), Color("#253e36"))
	canvas.draw_line(Vector2(231, 251), Vector2(561, 251), Color("#587265"))
	var font := ThemeDB.fallback_font
	var title := "Pool Night"
	var line := ""
	var detail := ""
	var action := action_label(state, pool)
	var phase := str(state.phase)
	var finalist := str(state.finalist)
	var opponent := "Dot" if phase == "semifinal" else finalist
	match phase:
		"open":
			title = "Pool Night   /   Sign-up"
			line = "Semifinals     You vs Dot     ·     Red vs Mae"
			detail = "Dot: “Free seat. Two wins takes the trophy.”"
		"semifinal", "final":
			title = "Pool Night   /   %s" % ("Semifinal" if phase == "semifinal" else "Final")
			var group := Pool.Match.group_name(pool.match_state.target_group(pool.pocketed))
			var turn := "Your shot" if pool.match_state.side == Pool.Match.Side.PLAYER else "%s's shot" % opponent
			line = "You vs %s     ·     %s     ·     %s" % [opponent, turn, group]
			detail = pool.match_state.note
			if pool.match_state.ball_in_hand:
				detail += "   /   Ball in hand"
		"final_call":
			title = "Pool Night   /   Final call"
			line = "You beat Dot.   %s beat %s." % [finalist, "Mae" if finalist == "Red" else "Red"]
			detail = "One rack left. Winner takes the Champ Trophy."
		"champion":
			title = "Pool Night   /   Champion"
			line = "You beat Dot and %s." % finalist
			detail = "Champ Trophy   ·   Restock chance 50% → 60%"
		"lost_semifinal", "lost_final":
			title = "Pool Night   /   Bracket closed"
			line = "%s won the %s." % ["Dot" if phase == "lost_semifinal" else finalist, "semifinal" if phase == "lost_semifinal" else "final"]
			detail = "You're out for tonight. The table is open for free play."
	canvas.draw_string(font, Vector2(232,246), title, HORIZONTAL_ALIGNMENT_LEFT, 235, 11, GOLD)
	canvas.draw_string(font, Vector2(232,265), line, HORIZONTAL_ALIGNMENT_LEFT, 245, 10, CHALK)
	canvas.draw_string(font, Vector2(232,282), detail, HORIZONTAL_ALIGNMENT_LEFT, 300, 9, MUTED)
	canvas.draw_texture_rect(TROPHY, Rect2(538,233,18,18), false)
	if not action.is_empty():
		canvas.draw_rect(ACTION, Color("#516e57") if ACTION.has_point(hover) else Color("#394f40"))
		canvas.draw_rect(ACTION, GOLD, false)
		canvas.draw_string(font, ACTION.position + Vector2(0,15), action, HORIZONTAL_ALIGNMENT_CENTER, ACTION.size.x, 10, CHALK)
