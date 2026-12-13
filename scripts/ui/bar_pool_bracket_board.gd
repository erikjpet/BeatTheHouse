extends RefCounted
## The wall scoreboard stays above the felt and the shot controls.

const Pool := preload("res://scripts/ui/bar_pool.gd")
const TROPHY := preload("res://assets/art/items/champ_trophy.png")
const ACTION := Rect2(166, 6, 88, 28)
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
	var panel := Rect2(12, 3, 248, 64)
	canvas.draw_rect(panel.grow(1), Color("#251e29"))
	canvas.draw_rect(panel, Color("#906950"))
	canvas.draw_rect(panel.grow(-2), Color("#253e36"))
	canvas.draw_line(Vector2(20, 35), Vector2(252, 35), Color("#587265"))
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
			title = "Pool Night"
			line = "Semifinals     You vs Dot   ·   Red vs Mae"
			detail = "Dot: “Entry’s free. Win twice and the cup’s yours.”"
		"semifinal", "final":
			title = "Pool Night   /   %s" % ("Semifinal" if phase == "semifinal" else "Final")
			var group := Pool.Match.group_name(pool.match_state.target_group(pool.pocketed))
			var turn := "Your shot" if pool.match_state.side == Pool.Match.Side.PLAYER else "%s's shot" % opponent
			line = "You vs %s     ·     %s     ·     %s" % [opponent, turn, group]
			detail = pool.match_state.note
			if pool.match_state.ball_in_hand:
				detail += "   /   Ball in hand"
		"final_call":
			title = "Pool Night / Final"
			line = "You beat Dot.   %s beat %s." % [finalist, "Mae" if finalist == "Red" else "Red"]
			detail = "One rack left. Winner takes the Champ Trophy."
		"champion":
			title = "Champion"
			line = "You beat Dot and %s." % finalist
			detail = "Champ Trophy   ·   Restock chance 50% → 60%"
		"lost_semifinal", "lost_final":
			title = "Bracket closed"
			line = "%s won the %s." % ["Dot" if phase == "lost_semifinal" else finalist, "semifinal" if phase == "lost_semifinal" else "final"]
			detail = "You’re out for tonight. Free play is open."
	canvas.draw_texture_rect(TROPHY, Rect2(19,8,21,21), false)
	canvas.draw_string(font, Vector2(45,25), title, HORIZONTAL_ALIGNMENT_LEFT, 116 if not action.is_empty() else 202, 12, GOLD)
	canvas.draw_string(font, Vector2(20,49), line, HORIZONTAL_ALIGNMENT_LEFT, 232, 10, CHALK)
	canvas.draw_string(font, Vector2(20,62), detail, HORIZONTAL_ALIGNMENT_LEFT, 232, 9, MUTED)
	if not action.is_empty():
		canvas.draw_rect(ACTION, Color("#516e57") if ACTION.has_point(hover) else Color("#394f40"))
		canvas.draw_rect(ACTION, GOLD, false)
		canvas.draw_string(font, ACTION.position + Vector2(0,18), action, HORIZONTAL_ALIGNMENT_CENTER, ACTION.size.x, 10, CHALK)
