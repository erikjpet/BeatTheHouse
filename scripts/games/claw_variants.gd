extends RefCounted

const Prizes := preload("res://scripts/games/claw_prizes.gd")
const LAST_STOP := "claw_machine"
const ORBIT := "lucky_orbit"
const COUNT := "count_room_claw"
const CABINET_ORDER := [LAST_STOP, ORBIT, COUNT]
const NAMES := {LAST_STOP: "Last Stop Claw", ORBIT: "Lucky Orbit", COUNT: "The Count Room"}
const LEFT := Vector2i(0,5)
const RIGHT := Vector2i(10,5)
const CENTER := Vector2(5.5,3.0)
const RADIUS := Vector2(2.6,1.55)
const WHEEL_SPEED := TAU / 24.0
const CHARMS := ["creased_luck_card","lucky_bar_napkin","lucky_keychain","lucky_penny",
	"lucky_ladies_compact","neon_players_charm","gold_tooth_token","lucky_reel_grease"]
const GRAND_PACKS := ["blackjack_pack","baccarat_pack","video_poker_pack","slot_pack","roulette_pack","craps_pack","coin_pusher_pack"]
const ORBIT_RIM := [Vector2(1,1), Vector2(5,0.7), Vector2(9,1), Vector2(10,3),
	Vector2(9,5), Vector2(5,5.3), Vector2(2,5)]
const WHEEL_SLOTS := 7

static func stock_cabinet(kind: String, run: RunState, library: ContentLibrary, rng: RngStream) -> Array:
	var featured := []
	var general := []
	for item: Dictionary in library.items:
		if run.carries_item(item.id) or not library.item_enabled_for_challenge(item.id, run.challenge_config): continue
		var fits := CHARMS.has(item.id)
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
	var specialty_count := 11 if kind == COUNT else WHEEL_SLOTS
	var picks := ids.slice(0,specialty_count)
	picks.append_array(filler)
	picks.append_array(ids.slice(specialty_count))
	var cells := []
	for y in range(1,6):
		for x in range(1,11):
			if y == 5 and x in [1,10]: continue
			cells.append(Vector2(x,y))
	cells = rng.shuffled(cells)
	var stock := []
	for i in mini(14,picks.size()):
		var p := {"item":Prizes.key_for(picks[i]), "turned":false}
		var cell: Vector2 = cells[i]
		if kind == ORBIT:
			if i < WHEEL_SLOTS:
				p.orbit = TAU * i / WHEEL_SLOTS
				p.radius = 0.82
				cell = orbit_point(p.orbit, p.radius)
			else: cell = ORBIT_RIM[i-WHEEL_SLOTS]
		p.x = cell.x
		p.y = cell.y
		stock.append(p)
	Prizes.prepare(stock, library)
	return stock

static func angle(m: Dictionary, now: int) -> float:
	return fposmod(now * 0.001 * WHEEL_SPEED + int(m.seed) % 360 * PI / 180.0, TAU)

static func orbit_point(a: float, radius: float) -> Vector2:
	return CENTER + Vector2.from_angle(a) * RADIUS * radius

static func place(parcel: Dictionary, point: Vector2, m: Dictionary, now: int) -> void:
	parcel.x = point.x
	parcel.y = point.y
	parcel.erase("orbit")
	parcel.erase("radius")
	if m.get("variant","") == ORBIT:
		var local := (point - CENTER) / RADIUS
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
		var point := orbit_point(float(p.orbit)+angle(m,t),p.radius)
		p.x = point.x
		p.y = point.y
	return stock

static func home(m: Dictionary) -> Vector2i:
	return RIGHT if m.get("black_chute",false) else LEFT

const ARRIVED := 0.82
const RETURN_MS := 1650

static func return_home(m: Dictionary) -> Vector2i:
	return Vector2i(int(m.get("released_gate",home(m).x)),LEFT.y)

static func return_start(m: Dictionary) -> Vector2:
	return Vector2(m.get("return_x",m.x),m.get("return_y",m.y))

static func route(start: Vector2, progress: float, destination: Vector2i) -> Vector2:
	return start.lerp(Vector2(destination),smoothstep(0,ARRIVED,progress))

static func carry_slips(m: Dictionary) -> bool:
	return int(m.held) >= 0 and int(m.carry_roll) >= mini(95,int(m.hold_chance)+int(m.carry_bonus))

static func hour(run: RunState) -> int:
	return floori(run.game_clock_minutes / 60.0)

static func sync_hour(m: Dictionary, run: RunState, now: int) -> void:
	if m.get("variant","") != COUNT: return
	var slot := hour(run)
	if int(m.get("wheel_hour",-1)) != slot:
		var rng := RngStream.new()
		rng.configure(RngStream.derive_seed(int(m.seed),slot,"count_room_wheel"))
		m.wheel_pocket = rng.randi_range(0,35)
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
