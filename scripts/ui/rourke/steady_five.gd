extends "res://scripts/ui/rourke/special.gd"
## Read the matching dice, palm the odd one, release on the missing face.
var goal := 5
var slot := 0
var faces: Array = []
var step := 0
var interval := 0.0
var rolling := false
var held_at := 0.0
var origin := Vector2.ZERO


func deal() -> void:
	goal = 5 if difficulty == 0 else rng.randi_range(2, 6)
	slot = rng.randi_range(0, 4)
	faces = [goal, goal, goal, goal, goal]
	faces[slot] = 1
	if difficulty == 2:
		faces[(slot + 1) % 5] = 1 + goal % 6
	interval = [0.59, 0.44, 0.33][difficulty] + (0.16 if helped else 0.0)
	rolling = false
	step = rng.randi_range(1, 3)
	held_at = 0
	cue("Match the %ds!" % goal, "Hold the big die or Space. Release on %d." % goal, ["Hold"])


func face() -> int:
	return posmod(goal - 1 - step + floori(held_at / interval), 6) + 1


func touch(p: Vector2) -> void:
	if p.distance_to(Vector2(360, 153)) < 97:
		origin = p
		play(0)


func drag(p: Vector2) -> void:
	if rolling and p.distance_to(origin) > (93 if helped else 70):
		finish(false)


func press(_index: int) -> void:
	if rolling:
		return
	rolling = true
	sounded.emit(Sound.CLICK)
	held_at = 0
	cue("Wait for %d!" % goal, "Release when the big die matches.", ["Hold"])


func cancel_contact() -> void:
	super()
	if rolling and not done:
		rolling = false
		held_at = 0
		cue("Match the %ds!" % goal, "Hold the big die or Space. Release on %d." % goal, ["Hold"])


func release_key() -> void:
	if not rolling or done or paused:
		return
	if held_at < 0.13:
		cancel_contact()
		return
	faces[slot] = face()
	finish(face() == goal)


func update_round(delta: float) -> void:
	if rolling:
		var before := face()
		held_at += delta
		if face() == goal and before != goal:
			sounded.emit(Sound.MARK[3])
			cue("Release!", "Let the die slip into the cup.", ["Release"])
		elif face() != goal and before == goal:
			cue("Wait for %d!" % goal, "Catch it on the next turn.", ["Hold"])


func paint_board() -> void:
	felt(Color("#543458"), Color("#201831"))
	var home := Vector2(0, 0)
	for i in 5:
		var p := Vector2(184 + i*88, 49)
		if i == slot:
			home = p
			draw_rect(Rect2(p - Vector2(26, 26), Vector2(52, 52)), MINT, false, 3)
		else:
			die(p, faces[i], 23, GOLD if faces[i] == goal else PAPER)
	var t := reaction() if done else 0.0
	var hot_face := rolling and face() == goal
	var center := Vector2(360, 151)
	var angle := 0.0 if still or not rolling or done else 0.11 * sin(TAU * held_at / interval)
	die(center.lerp(home, t), face() if rolling else 1, lerpf(59, 23, t), MINT if hot_face else PAPER, angle)
	if not done:
		die(Vector2(138, 151), goal, 34, GOLD)
		arrow(Vector2(193, 151), Vector2(270, 151))
		if rolling:
			die(Vector2(560, 151), face() % 6 + 1, 27, Art.BRASS)
			label("Next", Vector2(560, 202), 16, GOLD)
		else:
			badge("HOLD", Vector2(559, 151), MINT)
