extends RefCounted
## The wall scoreboard stays above the felt and the shot controls.

const Pool := preload("res://scripts/ui/bar_pool.gd")
const TROPHY := preload("res://assets/art/items/champ_trophy.png")
const ACTION := Rect2(166, 6, 88, 28)
const LOWER := Rect2(18, 24, 58, 20)
const HIGHER := Rect2(79, 24, 58, 20)
const ACCEPT := Rect2(142, 24, 104, 20)
const REMATCH := Rect2(165, 38, 89, 24)
const CHALK := Color("#ede3c6")
const MUTED := Color("#bfcec1")
const GOLD := Color("#e8c180")


static func action_label(state: Dictionary, pool: Pool) -> String:
	match str(state.phase):
		"open": return "Join for free"
		"final_call": return "Play final"
		"lost_semifinal", "lost_final", "champion", "cash_won", "cash_lost": return "Free play" if pool.match_state.enabled else ""
	return ""


static func paint(canvas: CanvasItem, state: Dictionary, pool: Pool, hover: Vector2) -> void:
	var panel := Rect2(12, 3, 248, 64)
	canvas.draw_rect(panel.grow(1), Color("#251e29"))
	canvas.draw_rect(panel, Color("#906950"))
	canvas.draw_rect(panel.grow(-2), Color("#253e36"))
	if state.has("opponent"):
		_paint_cash(canvas, state, pool, hover)
		return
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
			var turn := "Your shot" if pool.match_state.side == Pool.Match.Side.PLAYER else "%s's shot" % opponent
			line = "You vs %s     ·     %s" % [opponent, turn]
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
		_button(canvas, ACTION, action, hover)


static func bid_at(state: Dictionary, at: Vector2) -> String:
	if state.get("phase") in ["cash_won", "cash_lost"] and REMATCH.has_point(at):
		return "rematch"
	if state.get("phase") == "offer":
		if LOWER.has_point(at): return "lower"
		if HIGHER.has_point(at): return "higher"
		if ACCEPT.has_point(at): return "accept"
	return ""


static func _button(canvas: CanvasItem, rect: Rect2, caption: String, hover: Vector2) -> void:
	canvas.draw_rect(rect, Color("#516e57") if rect.has_point(hover) else Color("#394f40"))
	canvas.draw_rect(rect, GOLD, false)
	canvas.draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, rect.size.y * 0.5 + 4), caption, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 11, CHALK)


static func _paint_cash(canvas: CanvasItem, state: Dictionary, pool: Pool, hover: Vector2) -> void:
	var font := ThemeDB.fallback_font
	var stake := int(state.quote)
	if state.phase == "offer":
		canvas.draw_string(font, Vector2(19, 18), "%s   /   $%d a side" % [state.opponent, stake], HORIZONTAL_ALIGNMENT_LEFT, 232, 13, GOLD)
		_button(canvas, LOWER, "Lower", hover)
		_button(canvas, HIGHER, "Higher", hover)
		_button(canvas, ACCEPT, "Play for $%d" % stake, hover)
		canvas.draw_string(font, Vector2(19, 55), state.reply, HORIZONTAL_ALIGNMENT_LEFT, 230, 10, CHALK)
		canvas.draw_string(font, Vector2(19, 65), "Practice is free. Leaving the bar forfeits a stake.", HORIZONTAL_ALIGNMENT_LEFT, 230, 9, MUTED)
		return
	var result := "$%d in the pot" % (stake * 2)
	if state.phase == "cash_won": result = "You won the $%d pot." % (stake * 2)
	if state.phase == "cash_lost": result = "%s took the $%d pot." % [state.opponent, stake * 2]
	canvas.draw_string(font, Vector2(20, 25), "Cash game / %s" % state.opponent, HORIZONTAL_ALIGNMENT_LEFT, 142, 13, GOLD)
	canvas.draw_string(font, Vector2(20, 46), result, HORIZONTAL_ALIGNMENT_LEFT, 228, 12, CHALK)
	var complete: bool = state.phase in ["cash_won", "cash_lost"]
	canvas.draw_string(font, Vector2(20, 61), pool.match_state.note if pool.match_state.enabled else "Table open for practice.", HORIZONTAL_ALIGNMENT_LEFT, 139 if complete else 228, 10, MUTED)
	if complete: _button(canvas, REMATCH, "New wager", hover)
	var action := action_label(state, pool)
	if not action.is_empty(): _button(canvas, ACTION, action, hover)


static func paint_score(canvas: CanvasItem, pool: Pool, regular: String) -> void:
	var font := ThemeDB.fallback_font
	var panel := Rect2(423, 4, 205, 62)
	canvas.draw_rect(panel, Color("#916e50"))
	canvas.draw_rect(panel.grow(-2), Color("#233930"))
	if not pool.match_state.enabled:
		canvas.draw_string(font, Vector2(435, 26), "Practice", HORIZONTAL_ALIGNMENT_LEFT, 177, 13, GOLD)
		canvas.draw_string(font, Vector2(435, 51), "%d / 15 balls pocketed" % pool.sunk, HORIZONTAL_ALIGNMENT_LEFT, 177, 13, CHALK)
		return
	var house := regular if not regular.is_empty() else "House"
	var side := pool.match_state.side
	var title := "Your shot" if side == Pool.Match.Side.PLAYER else "%s's shot" % house
	if pool.match_state.winner >= 0:
		title = "You won" if pool.match_state.winner == Pool.Match.Side.PLAYER else "%s won" % house
	elif pool.match_state.ball_in_hand:
		title += "  ·  Ball in hand"
	elif pool.match_state.groups[0] == Pool.Match.Group.OPEN:
		title += "  ·  %d pocketed" % pool.sunk
	canvas.draw_string(font, Vector2(433, 19), title, HORIZONTAL_ALIGNMENT_LEFT, 186, 12, GOLD)
	for player in [Pool.Match.Side.PLAYER, Pool.Match.Side.HOUSE]:
		var group := int(pool.match_state.groups[player])
		var y := 34.0 + 17.0 * int(player)
		var ink := Color("#eac16a") if group != Pool.Match.Group.OPEN else MUTED
		var chip := Vector2(437, y)
		canvas.draw_circle(chip, 5, CHALK if group == Pool.Match.Group.STRIPES else ink)
		if group == Pool.Match.Group.STRIPES: canvas.draw_line(chip-Vector2(4,0), chip+Vector2(4,0), ink, 3)
		if group == Pool.Match.Group.OPEN: canvas.draw_circle(chip, 3.5, Color("#233930"))
		var owner := "You" if player == Pool.Match.Side.PLAYER else house
		var label := Pool.Match.group_name(group)
		canvas.draw_string(font, Vector2(449, y+4), "%s  ·  %s" % [owner, label], HORIZONTAL_ALIGNMENT_LEFT, 125, 12, CHALK)
		var count := "–" if group == Pool.Match.Group.OPEN else "%d/7" % Pool.Match.cleared(pool.pocketed, group)
		canvas.draw_string(font, Vector2(574, y+4), count, HORIZONTAL_ALIGNMENT_RIGHT, 43, 12, CHALK)
