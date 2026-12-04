extends RefCounted

const Prizes := preload("res://scripts/games/claw_prizes.gd")
const LAST_STOP := "claw_machine"
const ORBIT := "lucky_orbit"
const COUNT := "count_room_claw"
const CABINET_ORDER := [LAST_STOP, ORBIT, COUNT]
const NAMES := {LAST_STOP: "Last Stop Claw", ORBIT: "Lucky Orbit", COUNT: "The Count Room"}
const LEFT := Vector2i(0,5)
const RIGHT := Vector2i(11,5)
const CENTER := Vector2(5.35,3.10)
const RADIUS := Vector2(4.35,2.16)
const OLD_CENTER := Vector2(5.5,3.0)
const OLD_RADIUS := Vector2(2.6,1.55)
const RING_RADII: Array[float] = [0.42, 0.64, 0.86]
const TRACK_LAYOUT := 3
const WHEEL_SPEED := TAU / 24.0
const CHARMS := ["creased_luck_card","lucky_bar_napkin","lucky_keychain","lucky_penny",
	"lucky_ladies_compact","neon_players_charm","gold_tooth_token","lucky_reel_grease"]
const GRAND_PACKS := ["blackjack_pack","baccarat_pack","video_poker_pack","slot_pack","roulette_pack","craps_pack","coin_pusher_pack"]
const ORBIT_RIM := [Vector2(0.85,1), Vector2(3.65,0.72), Vector2(8.65,0.95), Vector2(10.15,3),
	Vector2(9.35,4.95), Vector2(7.25,5.33), Vector2(2.0,4.96)]
const WHEEL_SLOTS := 7
const MIN_STOCK := 5
const MAX_STOCK := 9

static func stock_cabinet(kind: String, run: RunState, library: ContentLibrary, rng: RngStream) -> Array:
	var capacity := rng.randi_range(MIN_STOCK, MAX_STOCK)
	var featured := []
	var general := []
	for item: Dictionary in library.items:
		if run.carries_item(item.id) or not library.item_enabled_for_challenge(item.id, run.challenge_config): continue
		var fits := kind == ORBIT and CHARMS.has(item.id)
		if kind == COUNT:
			fits = item.id in ["ledger_pencil","creased_luck_card","mags_tuned_loupe"]
			for group in item.get("content_groups", []):
				if group in GRAND_PACKS: fits = true
			for family in item.get("effect", {}).get("families", {}):
				if family in ["cards","blackjack","baccarat","video_poker","poker","slots","wheel","roulette","craps","coin_pusher"]: fits = true
		if fits: featured.append(item.id)
		elif Prizes.key_for(item.id) is int: general.append(item.id)
	var ids := rng.shuffled(featured)
	var filler := rng.shuffled(general)
	var wheel_count := mini(capacity-1, roundi(capacity*0.7))
	var specialty_count := ceili(capacity*0.75) if kind == COUNT else wheel_count
	var picks := ids.slice(0,specialty_count)
	picks.append_array(filler)
	picks.append_array(ids.slice(specialty_count))
	var count := mini(capacity, picks.size())
	var placement := rng.fork("prize_placement")
	var cells: Array = []
	var layout: Array[Vector2] = []
	if kind == ORBIT:
		wheel_count = mini(wheel_count,count)
		layout = orbit_layout(placement,wheel_count)
		cells = placement.shuffled(ORBIT_RIM)
	else:
		cells = spaced_cells(placement, count, kind == COUNT)
	var stock := []
	for i in count:
		var p := {"item":Prizes.key_for(picks[i]), "turned":false}
		var cell: Vector2
		if kind == ORBIT:
			if i < wheel_count:
				p.orbit = layout[i].x
				p.radius = layout[i].y
				cell = orbit_point(p.orbit, p.radius)
			else:
				cell = cells[i-wheel_count] + Vector2(placement.randi_range(-19,19),placement.randi_range(-12,12))*0.01
				cell = cell.clamp(Vector2(0.65,0.65),Vector2(10.35,5.35))
		else:
			cell = cells[i]
		p.x = cell.x
		p.y = cell.y
		stock.append(p)
	Prizes.prepare(stock, library)
	return stock

static func spaced_cells(rng: RngStream, count: int, two_chutes: bool) -> Array:
	var cells := []
	for y in range(1,6):
		for x in range(1,11):
			if y >= 4 and (x <= 2 or (two_chutes and x >= 9)): continue
			cells.append(Vector2(x,y))
	cells = rng.shuffled(cells)
	var chosen := []
	for i in count:
		var best := 0
		var best_distance := -1.0
		for j in cells.size():
			var nearest := INF
			for other: Vector2 in chosen:
				nearest = minf(nearest, other.distance_squared_to(cells[j]))
			if nearest > best_distance:
				best = j
				best_distance = nearest
		chosen.append(cells.pop_at(best))
	return chosen

# The original seven-sector layout is also used to recover legacy orbit saves.
static func orbit_layout(rng: RngStream, count: int = WHEEL_SLOTS) -> Array[Vector2]:
	var ring_order := [0, 1, 2, 2, 1, 0, 2].slice(0,count)
	ring_order.sort()
	var rings := rng.shuffled(ring_order)
	var offset := deg_to_rad(rng.randi_range(0,359))
	var result: Array[Vector2] = []
	for i in count:
		var a := offset + (i + rng.randi_range(-17,17)*0.01)*TAU/count
		result.append(Vector2(a, RING_RADII[rings[i]]))
	return result

static func nearest_ring(radius: float) -> float:
	var nearest := RING_RADII[0]
	for ring in RING_RADII:
		if absf(ring-radius) < absf(nearest-radius):
			nearest = ring
	return nearest

static func upgrade_orbit(m: Dictionary) -> void:
	if m.get("variant","") != ORBIT or int(m.get("orbit_layout", 1)) >= TRACK_LAYOUT or m.phase != "idle":
		return
	var layout: Array[Vector2] = []
	if not m.has("orbit_layout"):
		var rng := RngStream.new()
		rng.configure(RngStream.derive_seed(int(m.seed),0,"orbit_distribution"))
		layout = orbit_layout(rng)
	for p: Dictionary in m.stock:
		if not p.has("orbit"): continue
		if not layout.is_empty():
			var slot := roundi(float(p.orbit)*WHEEL_SLOTS/TAU)
			if slot >= 0 and slot < WHEEL_SLOTS and is_equal_approx(p.radius,0.82) and is_equal_approx(p.orbit,TAU*slot/WHEEL_SLOTS):
				p.orbit = layout[slot].x
				p.radius = layout[slot].y
		p.radius = nearest_ring(p.radius)
	m.orbit_layout = TRACK_LAYOUT

static func angle(m: Dictionary, now: int) -> float:
	return fposmod(now * 0.001 * WHEEL_SPEED + int(m.seed) % 360 * PI / 180.0, TAU)

static func orbit_point(a: float, radius: float, old_bed: bool = false) -> Vector2:
	var direction := Vector2.from_angle(a) * radius
	return OLD_CENTER + direction * OLD_RADIUS if old_bed else CENTER + direction * RADIUS

# A prize landing on the turntable seats in the nearest groove at its impact angle.
static func landing_point(m: Dictionary, point: Vector2) -> Vector2:
	if m.get("variant","") != ORBIT or int(m.get("orbit_layout",1)) < TRACK_LAYOUT:
		return point
	var local := (point - CENTER) / RADIUS
	if local.length_squared() > 1.0: return point
	return orbit_point(local.angle(), nearest_ring(local.length()))

static func place(parcel: Dictionary, point: Vector2, m: Dictionary, now: int) -> void:
	point = landing_point(m,point)
	parcel.x = point.x
	parcel.y = point.y
	parcel.erase("orbit")
	parcel.erase("radius")
	if m.get("variant","") == ORBIT:
		var local := (point - CENTER) / RADIUS if m.has("orbit_layout") else (point - OLD_CENTER) / OLD_RADIUS
		if local.length() <= 1.0:
			parcel.orbit = local.angle() - angle(m,now)
			parcel.radius = local.length()

# Only the held prize stops rotating, at the instant the fingers reach it.
static func posed_stock(m: Dictionary, now: int) -> Array:
	if m.get("variant","") != ORBIT: return m.stock
	var stock: Array = m.stock.duplicate(true)
	for i in stock.size():
		var p: Dictionary = stock[i]
		if not p.has("orbit"): continue
		var t := now
		if i == int(m.held) and m.phase in ["lift","choice","carry"]:
			t = mini(t,int(m.contact_time))
		var point := orbit_point(float(p.orbit)+angle(m,t),p.radius,not m.has("orbit_layout"))
		p.x = point.x
		p.y = point.y
	return stock

static func home(m: Dictionary) -> Vector2i:
	return RIGHT if m.get("black_chute",false) else LEFT

const ARRIVED := 0.82
const RETURN_MS := 1650

static func return_home(m: Dictionary) -> Vector2i:
	return LEFT if int(m.get("released_gate",home(m).x)) == LEFT.x else RIGHT

static func return_start(m: Dictionary) -> Vector2:
	return Vector2(m.get("return_x",m.x),m.get("return_y",m.y))

static func route(start: Vector2, progress: float, destination: Vector2i) -> Vector2:
	return start.lerp(Vector2(destination),smoothstep(0,ARRIVED,progress))

static func carry_slips(m: Dictionary) -> bool:
	return int(m.held) >= 0 and int(m.carry_roll) >= mini(95,int(m.hold_chance)+int(m.carry_bonus))

static func hour(run: RunState) -> int:
	return floori(run.game_clock_minutes / 60.0)

static func pocket_for_hour(machine_seed: int, slot: int) -> int:
	var rng := RngStream.new()
	rng.configure(RngStream.derive_seed(machine_seed,slot,"count_room_wheel"))
	return rng.randi_range(0,35)

static func sync_hour(m: Dictionary, run: RunState, now: int) -> void:
	if m.get("variant","") != COUNT: return
	var slot := hour(run)
	if int(m.get("wheel_hour",-1)) != slot:
		m.wheel_pocket = pocket_for_hour(int(m.seed),slot)
		m.spin_started = now if m.has("wheel_hour") else -10000
		m.wheel_hour = slot
	var black := int(m.wheel_pocket) % 2 == 1
	var previous := home(m)
	m.black_chute = black
	if m.phase == "idle":
		m.x = home(m).x
		m.y = home(m).y
	elif m.phase == "carry" and previous != home(m) and not m.has("released_gate"):
		var progress := clampf((now-int(m.started))/maxf(1,int(m.due)-int(m.started)),0,1)
		var release := float(m.slip_roll)/100.0 if carry_slips(m) else ARRIVED
		if int(m.held) >= 0 and progress >= release:
			# A prize already released finishes its own trajectory. The empty
			# carriage will then park over the newly opened gate.
			m.released_gate = previous.x
		else:
			var track := route(return_start(m),progress,previous)
			m.return_x = track.x
			m.return_y = track.y
			m.started = now
			m.due = now + RETURN_MS
