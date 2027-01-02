extends RefCounted

# Coins with weight. Every coin has its own throw, its own landing and its own
# place in the heap, and all of it is worked out from one seed, so a paused or
# reopened machine shows the same pile.
const GRAVITY := 1500.0
const COLUMNS := 26
const STEP := 5.4
const STEEP := 11.0
const BOUNCE_MSEC := 260
const CELL := 40
const TILTS := 8
static var _plans := {}
static var _art: ImageTexture


# One throw per coin: when it leaves the chute, how it flies and where it rests.
# Coins roll off a steep heap, and once the tray is full the rest go over the lip.
static func _plan(id: String, count: int, mouth: Vector2, tray: Rect2, spread_msec: int) -> Dictionary:
	var key := "%s:%d:%s:%s:%d" % [id, count, mouth, tray, spread_msec]
	if _plans.has(key):
		return _plans[key]
	if _plans.size() > 6:
		_plans.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var wide := tray.size.x / COLUMNS
	var heap := PackedFloat32Array()
	heap.resize(COLUMNS)
	# Each side of the lip is painted separately, in original throw order.
	var coins := {false: [], true: []}
	for i in count:
		# The hopper starts slowly, runs hard, then coughs out the last few.
		var u := float(i) / maxi(1, count - 1)
		var at := roundi(spread_msec * (0.5 - 0.5 * cos(PI * clampf(0.10 + u * 0.80, 0, 1)) - 0.024) / 0.951)
		var column := clampi(int(rng.randfn(COLUMNS * 0.5, COLUMNS * 0.23)), 0, COLUMNS - 1)
		for step in COLUMNS:
			var left := heap[column - 1] if column > 0 else INF
			var right := heap[column + 1] if column < COLUMNS - 1 else INF
			if heap[column] - minf(left, right) < STEEP:
				break
			column += -1 if left < right else 1
		var over := heap[column] > tray.size.y - STEP
		var rest := Vector2(tray.position.x + (column + rng.randf_range(0.15, 0.85)) * wide, tray.end.y - 5.0 - heap[column])
		if over:
			rest = Vector2(tray.position.x + rng.randf_range(-0.05, 1.05) * tray.size.x, tray.end.y + rng.randf_range(120, 210))
		else:
			heap[column] += STEP
		# Keep the arc and the top of the spinning coin below the reel glass.
		var hop := rng.randf_range(14, 46)
		var rise := sqrt(2.0 * GRAVITY * hop)
		var fall := sqrt(2.0 * maxf(4.0, rest.y - mouth.y + hop) / GRAVITY)
		coins[over].append({
			"at": at, "fly": roundi((rise / GRAVITY + fall) * 1000.0), "rise": rise, "rest": rest, "glint_phase": i * 1.7,
			"from": mouth + Vector2(rng.randf_range(-16, 16), 0), "spin": rng.randf_range(2.5, 5.5), "turn": rng.randf() * TAU,
			"tilt": rng.randf_range(0.30, 0.62), "tone": rng.randf(), "skip": rng.randf_range(-9, 9),
		})
	_plans[key] = coins
	return coins


# How much of the money has landed, from 0 to 1.
static func landed(age: int, spread_msec: int) -> float:
	return clampf(float(age - 260) / maxi(1, spread_msec), 0.0, 1.0)


# Draws the coins inside the tray, or the ones that jump the lip. The caller
# paints the front of the tray between the two.
static func draw(s, id: String, count: int, mouth: Vector2, tray: Rect2, age: int, spread_msec: int, over: bool, shift: Vector2 = Vector2.ZERO, clock: int = 0) -> void:
	var coins: Array = _plan(id, count, mouth, tray, spread_msec)[over]
	if coins.is_empty():
		return
	var falling: Array[Dictionary] = []
	for coin: Dictionary in coins:
		var since := age - int(coin.at)
		if since < 0:
			break
		if since < int(coin.fly):
			falling.append(coin)
		elif not over:
			var after := since - int(coin.fly)
			var place: Vector2 = coin.rest + shift
			if after < BOUNCE_MSEC:
				var u := float(after) / BOUNCE_MSEC
				place += Vector2(coin.skip * (u - 1.0), -9.0 * sin(PI * u) * (1.0 - u * 0.4))
			_coin(s, place, 8.5, coin.tilt, coin.tone)
			var glint := sin(clock / 210.0 + coin.glint_phase) - 0.965
			if glint > 0.0:
				_glint(s, place - Vector2(2, 3), minf(1.0, glint * 40.0))
	for coin in falling:
		var t := float(age - int(coin.at)) / 1000.0
		var share := t * 1000.0 / int(coin.fly)
		var place := Vector2(lerpf(coin.from.x, coin.rest.x, share), coin.from.y - coin.rise * t + 0.5 * GRAVITY * t * t)
		_coin(s, place + shift, 9.0, absf(cos(coin.turn + coin.spin * t * TAU)), coin.tone)


# A handful thrown up from a meter that is not a tray.
static func burst(s, from: Vector2, count: int, age: int, still: bool = false) -> void:
	if still or age < 0 or age > 1900:
		return
	for i in count:
		var turn := fposmod(i * 0.6180339, 1.0)
		var t := (age - int(i * 520.0 / count)) / 1000.0
		if t < 0.0:
			continue
		var way := Vector2((turn - 0.62) * 560.0, -420.0 - 330.0 * fposmod(i * 0.371, 1.0))
		var place := from + way * t + Vector2(0, 0.5 * GRAVITY * t * t)
		if place.y < 640:
			_coin(s, place, 9.0, absf(cos(t * 13.0 + i)), turn)


static func _coin(s, at: Vector2, r: float, tilt: float, tone: float) -> void:
	var size := r * CELL / 17.0
	s.draw_texture_rect_region(_sheet(), Rect2(at - Vector2(size, size) * 0.5, Vector2(size, size)),
		Rect2(CELL * clampi(roundi(tilt * (TILTS - 1)), 0, TILTS - 1), 0, CELL, CELL), Color(1.0, 1.0 - tone * 0.17, 1.0 - tone * 0.34))


static func _glint(s, at: Vector2, power: float) -> void:
	var arm := 6.0 * power
	s.draw_line(at - Vector2(arm, 0), at + Vector2(arm, 0), Color("#fffbe8"), 1.3)
	s.draw_line(at - Vector2(0, arm), at + Vector2(0, arm), Color("#fffbe8"), 1.3)


# Eight tilts of one struck coin, drawn once. After that a coin costs one blit.
static func _sheet() -> ImageTexture:
	if _art != null:
		return _art
	var image := Image.create(CELL * TILTS, CELL, false, Image.FORMAT_RGBA8)
	var dark := Color("#5d2c10")
	var edge := Color("#a35a17")
	for frame in TILTS:
		var tilt := lerpf(0.13, 1.0, float(frame) / (TILTS - 1))
		var thick := roundi(7.0 * (1.0 - tilt)) + 2
		for y in CELL:
			var up := y + 0.5 - CELL * 0.5 + thick * 0.5
			var dy := up / (17.0 * tilt)
			var side := (up - clampf(up, 0.0, float(thick))) / (17.0 * tilt)
			# The rim extends at least as far as the face on each row.
			if absf(side) > 1.0:
				continue
			for x in CELL:
				var dx := (x + 0.5 - CELL * 0.5) / 17.0
				if dx * dx + side * side > 1.0:
					continue
				var e := dx * dx + dy * dy
				var paint: Color
				if e <= 1.0:
					paint = Color("#ffcf5c")
					if e > 0.86:
						paint = Color("#ffe79c") if dy < 0.1 else Color("#c97d20")
					elif e > 0.58:
						paint = Color("#f3ab33") if dy > dx * 0.4 else Color("#ffd768")
					elif e > 0.48:
						paint = Color("#b96a1b")
					elif absf(dx) < 0.13 and absf(dy) < 0.5 or absf(dx) < 0.3 and absf(absf(dy) - 0.32) < 0.09:
						paint = Color("#b96a1b")
					elif dx + dy < -0.5:
						paint = Color("#fff3c4")
				else:
					paint = edge if x % 4 > 0 else dark
				image.set_pixel(frame * CELL + x, y, paint)
	_art = ImageTexture.create_from_image(image)
	return _art
