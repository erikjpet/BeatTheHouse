extends GameModule

const Observer := preload("res://scripts/core/room_observer.gd")
const Variants := preload("res://scripts/games/claw_variants.gd")
const Motion := preload("res://scripts/games/claw_motion.gd")
const CLERK := "cabinet_clerk"
const Art := preload("res://scripts/games/claw_machine_art.gd")
const Prizes := preload("res://scripts/games/claw_prizes.gd")
# The first catalog index introduced after each saved cabinet version.
const STOCK_ADDITIONS := {1:3, 2:7, 3:14}
const STOCK_VERSION := 5
var focused_control := ""
var stick_bounds := Rect2()
var lever := Vector2.ZERO
var keys_down: Array[int] = []
var shown_seconds := -1

const TRAVEL_SPEED := 2.8
const RAIL_MIN := Vector2(Art.HOME.x, 0.65)
const RAIL_MAX := Vector2(10.35, 5.35)
# Grip tolerance in bed coordinates, independent of the cabinet framing.
const GRIP_RADIUS := Vector2(0.105, 0.175)

const AIM_TIME_MSEC := 15000
const RELAY_TIME_MSEC := 5000
const FEE := 5
const DIRECTIONS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

func practice_variants() -> Dictionary:
	return Variants.NAMES

func generate_environment_state(run: RunState, env: Dictionary, rng: RngStream) -> Dictionary:
	var variant := str(rng.pick(Variants.CABINET_ORDER, Variants.LAST_STOP))
	var requested := configured_variation_id(env)
	if Variants.CABINET_ORDER.has(requested): variant = requested
	var stock := Variants.stock_cabinet(variant,run,library,rng)
	var seed_value := rng.randi_range(1, 1000000000)
	var clerk := Observer.bind_room(env, CLERK, seed_value)
	clerk["anchor_id"] = "game:" + get_id()
	var m := {"variant":variant, "version": STOCK_VERSION, "stock": stock, "phase": "idle", "x": Art.HOME.x, "y": Art.HOME.y, "attempt": 0,
		"message": "Touch a prize to inspect it. Insert $5 for one drop.", "prompt": "", "dir": 0, "held": -1,
		"due": 0, "armed": false, "cheated": false, "seed": seed_value}
	if variant == Variants.ORBIT: m.orbit_layout = Variants.TRACK_LAYOUT
	Variants.sync_hour(m,run,0)
	return m

func _append_prizes(stock: Array, run: RunState, rng: RngStream, first: int) -> void:
	var occupied := {}
	for p: Dictionary in stock:
		occupied[Vector2i(p.x, p.y)] = true
	for i in range(first, Prizes.ALL.size()):
		if stock.size() >= Variants.MAX_STOCK: break
		var prize: Dictionary = Prizes.ALL[i]
		if run.carries_item(prize.id) or not library.item_enabled_for_challenge(prize.id, run.challenge_config):
			continue
		var cell: Vector2i = prize.start + Vector2i(rng.randi_range(-1, 1), 0)
		# Previously played cabinets can already have a parcel in the new slot.
		for step in 10:
			if not occupied.has(cell):
				stock.append({"item":i, "x":cell.x, "y":cell.y, "turned":false})
				occupied[cell] = true
				break
			cell.x = 1 + posmod(cell.x, 10)

func _upgrade_stock(m: Dictionary, run: RunState) -> void:
	Variants.upgrade_orbit(m)
	var version := int(m.get("version", 1))
	if version >= STOCK_VERSION or m.phase != "idle": return
	if STOCK_ADDITIONS.has(version):
		var rng := RngStream.new()
		rng.configure(RngStream.derive_seed(int(m.seed), 0, "claw_extra_stock"))
		_append_prizes(m.stock, run, rng, STOCK_ADDITIONS[version])
	# Retain exposed grips first when reducing an older, crowded idle cabinet.
	for i in range(m.stock.size()-1, -1, -1):
		if m.stock.size() <= Variants.MAX_STOCK: break
		if not m.stock[i].get("turned",false): m.stock.remove_at(i)
	if m.stock.size() > Variants.MAX_STOCK:
		m.stock.resize(Variants.MAX_STOCK)
	m.version = STOCK_VERSION

func _machine(env: Dictionary) -> Dictionary:
	return env.get("game_states", {}).get(get_id(), {})

func environment_object_state(run: RunState, env: Dictionary) -> Dictionary:
	var machine := _machine(env)
	if machine.is_empty(): return {}
	if int(machine.get("version",1)) < STOCK_VERSION and machine.phase == "idle":
		machine = machine.duplicate(true)
		_upgrade_stock(machine,run)
	var variant := str(machine.get("variant", Variants.LAST_STOP))
	var stock: Array = machine.get("stock", [])
	Prizes.prepare(stock, library)
	var prizes := []
	for parcel: Dictionary in stock:
		var preview := {"item":parcel.item, "x":parcel.x, "y":parcel.y}
		if parcel.has("orbit"):
			preview.orbit = parcel.orbit
			preview.radius = parcel.radius
		prizes.append(preview)
	var visual := {"variant":variant, "prizes":prizes}
	if variant == Variants.ORBIT:
		visual.orbit_phase = Variants.angle(machine, 0)
		visual.legacy_orbit = not machine.has("orbit_layout")
	if variant == Variants.COUNT:
		visual.wheel_pocket = Variants.pocket_for_hour(int(machine.seed),Variants.hour(run))
	return {"display_name":Variants.NAMES.get(variant,"Last Stop Claw"),"visual_state":visual}

func enter(run: RunState, env: Dictionary) -> Dictionary:
	_reset_controls()
	var m := _machine(env)
	if m.is_empty():
		var rng := run.create_rng("claw:" + str(env.get("world_node_id", env.get("id", ""))))
		m = generate_environment_state(run, env, rng)
		var states: Dictionary = env.get("game_states", {})
		states[get_id()] = m
		env["game_states"] = states
	Prizes.prepare(m.stock,library)
	if m.phase == "idle": Variants.sync_hour(m,run,0)
	_observer(env, m)
	if m.phase == "idle":
		m.x = Variants.home(m).x
		m.y = Variants.home(m).y
		_prune_owned(m, run)
	return super.enter(run, env)

func _prune_owned(m: Dictionary, run: RunState) -> void:
	_upgrade_stock(m, run)
	for i in range(m.stock.size() - 1, -1, -1):
		if run.carries_item(Prizes.entry(m.stock[i].item).id):
			m.stock.remove_at(i)

func uses_room_focus() -> bool:
	return true


func _observer(env: Dictionary, m: Dictionary) -> Dictionary:
	var observer := Observer.bind_room(env, CLERK, int(m.seed), int(m.get("watch", 0)))
	observer["anchor_id"] = "game:" + get_id()
	m.erase("watch")
	return observer


func _heat(run: RunState, watched: bool, action: String) -> int:
	var base := 14 if action == "claw_rock" else 24
	return maxi(0, base + (8 if watched else 0) + run.security_risk_bonus("cheat") + run.item_effect_total("cheat_suspicion_delta", get_family(), "cheat"))

func _project(run: RunState, watched: bool, action: String) -> int:
	return mini(100, run.suspicion_level() + run.alcohol_adjusted_suspicion_delta(_heat(run, watched, action)))

func wager_cost_for_context(action_id: String, _stake: int, _run: RunState, _env: Dictionary, _ui: Dictionary = {}) -> int:
	return FEE if action_id == "claw_play" else 0

func wager_activity_incomplete(_run: RunState, env: Dictionary, _ui: Dictionary = {}) -> bool:
	return _machine(env).get("phase", "idle") != "idle"

func _time(ui: Dictionary) -> int:
	return int(ui.get("surface_time_msec", Time.get_ticks_msec()))

# Older paid games could be saved before the first stick movement, or while
# waiting for the relay. Anchor an absent deadline once in the host clock's epoch.
func _ensure_deadline(m: Dictionary, now: int) -> void:
	if int(m.get("due", 0)) == 0:
		if m.get("phase") == "aim": m.due = now + AIM_TIME_MSEC
		elif m.get("phase") == "choice": m.due = now + RELAY_TIME_MSEC

func _seconds_left(m: Dictionary, now: int) -> int:
	if m.get("phase") not in ["aim", "choice"]: return -1
	return ceili(maxi(0, int(m.due) - now) / 1000.0)

func _timed_action(m: Dictionary) -> String:
	match m.phase:
		"aim": return "claw_drop"
		"choice": return "claw_carry"
		_: return "claw_settle"

func _direct(id: String) -> Dictionary:
	return {"handled": true, "direct_resolve": true, "action_id": id, "set_stake": FEE, "skip_stake_validation": true, "preserve_surface_ui_state": true}

func _changed() -> Dictionary:
	return {"handled": true, "environment_changed": true, "preserve_surface_ui_state": true}

func _spot(stock: Array, hook: Vector2) -> int:
	var best := -1
	var nearest := INF
	for i in stock.size():
		var p: Dictionary = stock[i]
		var distance := _grip_distance(hook, p)
		if distance < nearest:
			best = i
			nearest = distance
	return best

func _covered(stock: Array, p: Dictionary) -> bool:
	# Stock overlap is a property of the pile, measured in its original bed coordinates.
	var grip := Art.bed_plan(p.x, p.y)
	var clearance := Rect2(grip - Vector2(7,7), Vector2(14,14))
	for other: Dictionary in stock:
		if is_same(other.item,p.item) or other.y < p.y: continue
		if clearance.intersects(Art.ink_rect(other.item, Art.bed_plan(other.x, other.y), 1.0)):
			return true
	return false

func _move_parcel(m: Dictionary, stock: Array, i: int, step: Vector2i, now: int) -> void:
	var p: Dictionary = stock[i]
	var cell := (Vector2(p.x,p.y).round()+Vector2(step)).clamp(Vector2.ONE,Vector2(10,5))
	var landing := Variants.landing_point(m,cell)
	for other: Dictionary in stock:
		if not is_same(other.item,p.item) and landing.distance_to(Vector2(other.x,other.y)) < 0.85: return
	Variants.place(m.stock[i],cell,m,now)

func _grip_distance(hook: Vector2, prize: Dictionary) -> float:
	return ((hook - Vector2(prize.x, prize.y)) / GRIP_RADIUS).length()

func _reset_controls() -> void:
	keys_down.clear()
	lever = Vector2.ZERO

func _rail_max(m: Dictionary) -> Vector2:
	return Vector2(Variants.RIGHT.x,RAIL_MAX.y) if m.get("variant","") == Variants.COUNT else RAIL_MAX

func _advance_hook(m: Dictionary, now: int) -> void:
	if m.phase != "aim": return
	var until := mini(now,int(m.due)) if int(m.due) > 0 else now
	var drive := lever * TRAVEL_SPEED if m.prompt == "" else Vector2.ZERO
	Motion.advance(m,until,drive,RAIL_MIN,_rail_max(m))

func _hook(m: Dictionary) -> Vector2:
	return Vector2(m.x,m.y) + Motion.offset(m)

func _set_lever(m: Dictionary, direction: Vector2, now: int) -> Dictionary:
	_advance_hook(m, now)
	lever = direction
	_advance_hook(m, now)
	if m.prompt == "claw_rock" and lever != Vector2.ZERO:
		var axis := Vector2i(int(signf(lever.x)), 0) if absf(lever.x) >= absf(lever.y) else Vector2i(0, int(signf(lever.y)))
		m.dir = DIRECTIONS.find(axis)
	return {"handled":true, "surface_state_patch":{"lever":lever, "gantry":Vector2(m.x,m.y),
		"swing":Motion.offset(m), "surface_realtime_state_refresh":true, "claw":m.duplicate(true)}}

func surface_pointer_command(action: String, _index: int, phase: String, point: Vector2, ui: Dictionary, _run: RunState, env: Dictionary) -> Dictionary:
	if action != "claw_stick" or not stick_bounds.has_area(): return {}
	var m := _machine(env)
	if m.get("phase","") != "aim" or m.prompt not in ["","claw_rock"]: return {}
	var offset := (point - stick_bounds.get_center()) / (stick_bounds.size * 0.5)
	var strength := clampf((offset.length() - 0.12) / 0.88, 0.0, 1.0)
	var direction := Vector2.ZERO if phase in ["end","cancel"] else offset.normalized() * strength
	keys_down.clear()
	return _set_lever(m, direction, _time(ui))

func surface_realtime_uses_lightweight_ui_state() -> bool: return true

func surface_realtime_patch_preserves_host_state() -> bool: return true

func surface_realtime_state_patch(_run: RunState, env: Dictionary, ui: Dictionary, _state: Dictionary) -> Dictionary:
	var m := _machine(env)
	_advance_hook(m, _time(ui))
	return {"gantry": Vector2(m.x, m.y), "swing":Motion.offset(m)}

func release_cabinet_controls(env: Dictionary, now: int) -> Dictionary:
	if lever == Vector2.ZERO and keys_down.is_empty(): return {}
	var m := _machine(env)
	_advance_hook(m, now)
	_reset_controls()
	return {"lever":Vector2.ZERO, "gantry":Vector2(m.x,m.y), "swing":Motion.offset(m), "surface_realtime_state_refresh":m.phase == "aim"}

func _can_add_play(m: Dictionary, run: RunState) -> bool:
	# The active round is already paid. Leave the same cash reserve as a manual play.
	return not m.stock.is_empty() and run.bankroll > FEE * (int(m.get("queued_plays",0)) + 1)


func surface_action_command(action: String, index: int, _confirm: bool, ui: Dictionary, run: RunState, env: Dictionary) -> Dictionary:
	var m := _machine(env)
	if m.is_empty(): return {}
	var now := _time(ui)
	if action == "claw_play" and m.prompt == "" and (m.phase != "idle" or int(m.get("queued_plays",0)) > 0):
		if not run.is_terminal() and _can_add_play(m,run):
			m.queued_plays = int(m.get("queued_plays",0)) + 1
			return _changed()
		return {"handled":true}
	if m.phase in ["aim", "choice"] and now >= int(m.due) and int(m.due) > 0:
		return _direct(_timed_action(m))
	if action in ["claw_dir", "claw_dir_up"] and index in range(4) and m.phase == "aim" and m.prompt in ["", "claw_rock"]:
		if action == "claw_dir_up":
			if not keys_down.has(index): return {"handled":true}
			keys_down.erase(index)
		elif not keys_down.has(index):
			keys_down.append(index)
		var axes := Vector2.ZERO
		for key in keys_down:
			axes += Vector2(DIRECTIONS[key])
		return _set_lever(m, axes.limit_length(), now)
	if action == "claw_cancel":
		_reset_controls()
		m.prompt = ""
		return _changed()
	if action == "claw_step" and m.prompt in ["claw_hold", "claw_rock"]:
		m.step = (_dial(m, now) + 1) % 8
		return _changed()
	if action == "claw_confirm" and m.prompt in ["claw_hold", "claw_rock", "claw_forfeit"]:
		return _direct(m.prompt)
	if m.prompt != "":
		return {"handled": true}
	if action in ["claw_inspect", "claw_prize"] and m.phase in ["aim","idle"] and not m.stock.is_empty():
		_advance_hook(m,now)
		var stock := Variants.posed_stock(m,now)
		var target := index if action == "claw_prize" else Art.prize_under_hook(stock, _hook(m))
		if target < 0 or target >= m.stock.size(): return {"handled":true}
		var prize: Dictionary = stock[target]
		var item := Prizes.entry(prize.item)
		var grip := "partly covered" if not prize.turned and _covered(stock, prize) else "grip clear"
		m.message = str(item.name) + " · " + str(item.guide) + " · " + grip
		return _changed()
	if action in ["claw_play", "claw_drop", "claw_carry"]:
		return _direct(action)
	if action in ["claw_rock", "claw_hold"] and not run.challenge_cheat_actions_disabled() and not m.cheated:
		if (action == "claw_rock" and m.phase == "aim") or (action == "claw_hold" and m.phase == "choice"):
			_advance_hook(m, now)
			_reset_controls()
			m.prompt = action
			m.step = -1
			return _changed()
	if action == "claw_arm" and m.phase == "aim" and not m.cheated and not run.challenge_cheat_actions_disabled():
		m.armed = not m.armed
		return _changed()
	return {}

func _dial(m: Dictionary, now: int) -> int:
	return int(m.step) if int(m.get("step", -1)) >= 0 else floori(now / 200.0) % 8

func _start_carry(m: Dictionary, now: int, bonus: int) -> void:
	m.erase("released_gate")
	m.erase("return_x")
	m.erase("return_y")
	m.carry_bonus = bonus
	m.phase = "carry"
	m.prompt = ""
	m.started = now
	m.due = now + Variants.RETURN_MS

func _grab(m: Dictionary, now: int) -> void:
	_advance_hook(m, now)
	_reset_controls()
	m.held = -1
	m.lift_slips = false
	m.edge_catch = false
	# Stop the trolley at DROP, then predict only the descent to finger contact.
	Motion.advance(m,int(m.get("motion_time",now)),Vector2.ZERO,RAIL_MIN,_rail_max(m))
	Motion.begin_drop(m)
	m.contact_time = now + Motion.CONTACT_MS
	var stock := Variants.posed_stock(m,int(m.contact_time))
	var hook := Vector2(m.x,m.y) + Motion.drop_offset(m,Motion.CONTACT)
	var i := _spot(stock,hook)
	if i >= 0:
		var p: Dictionary = stock[i]
		var distance := _grip_distance(hook, p)
		var edge_weight := smoothstep(0.72, 1.60, distance)
		var item := Prizes.entry(p.item)
		var blocked := not bool(p.turned) and _covered(stock, p)
		# The grip gradually weakens across the brass eye and falls to zero at its rim.
		var lift := (int(item.lift) + 6 - (20 if blocked else 0)) * (1.0 - edge_weight)
		if int(m.lift_roll) < roundi(lift):
			m.held = i
			var rise_risk := 4 + roundi((90 - int(item.carry)) * 0.14 + 8 * edge_weight) + (4 if blocked else 0)
			m.lift_slips = int(m.get("rise_roll", 0)) >= 100 - rise_risk
			m.message = "The fingers closed around the grip."
			var far := absf(float(p.x)-Variants.home(m).x) + 5 - float(p.y)
			m.hold_chance = int(item.carry) - (20 if far >= 11 else (10 if far >= 6 else 0)) - (15 if distance > 0.7 else 0)
		elif distance <= 3.0:
			m.held = i
			m.edge_catch = true
			m.lift_slips = true
			m.message = "One finger caught the edge. The grip is slipping."
		else:
			m.message = "The fingers closed on air. Aim for the center of a prize."
	m.phase = "lift"
	m.started = now
	m.due = now + Motion.LIFT_MS
	m.prompt = ""

func _slip_cell(m: Dictionary) -> Vector2i:
	var home := Variants.return_home(m)
	var snapshot := Variants.posed_stock(m,int(m.get("due",0)))
	var p: Dictionary = snapshot[int(m.held)]
	var start := Vector2i(Vector2(p.x,p.y).round())
	var landing := start
	var offsets := [Vector2i.ZERO, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT]
	var edge_catch: bool = m.phase == "lift" and m.get("edge_catch", false)
	if edge_catch:
		# Tip toward the chute first, then try another adjacent spot in a crowded bed.
		var side := Vector2i.LEFT if home == Art.HOME else Vector2i.RIGHT
		var toward_chute := side if absi(start.x-home.x) > 2 or start.y == home.y else Vector2i.DOWN
		offsets.erase(toward_chute)
		offsets[0] = toward_chute
	elif m.phase == "lift":
		# The carriage is still above the pickup point. The prize tips off to one side.
		landing.x += -1 if int(m.slip_roll) % 2 == 0 else 1
	else:
		# A loose prize keeps a little of the carriage's motion as it falls.
		var gantry := Vector2(m.x, m.y)
		var impact := Art.return_position(Variants.return_start(m), int(m.slip_roll) / 100.0 + 0.035,home) + (Vector2(p.x,p.y) - gantry - Motion.drop_offset(m,Motion.CONTACT))
		if Art.chute_catches(impact,home): return home
		landing = Vector2i(impact.round())
	for offset in offsets:
		var candidate: Vector2i = landing + offset
		if m.phase == "lift" and Art.chute_catches(Vector2(candidate),home): return home
		var cell := candidate.clamp(Vector2i.ONE, Vector2i(10, 5))
		if cell == home or (edge_catch and cell == start): continue
		var rest := Variants.landing_point(m,Vector2(cell))
		var free := true
		for other: Dictionary in snapshot:
			if not is_same(other.item,p.item) and rest.distance_to(Vector2(other.x,other.y)) < 0.85:
				free = false
		if free: return cell
	return start

func _will_slip(m: Dictionary) -> bool:
	if int(m.held) < 0: return false
	if m.phase == "lift": return bool(m.get("lift_slips", false))
	return m.phase == "carry" and Variants.carry_slips(m)

func _land_prize(m: Dictionary, deltas: Dictionary) -> void:
	var i := int(m.held)
	if i < 0: return
	var p: Dictionary = m.stock[i]
	var prize: Dictionary = Prizes.entry(p.item)
	var slipped := _will_slip(m)
	var landing := _slip_cell(m) if slipped else Variants.return_home(m)
	m.held = -1
	if landing == Variants.return_home(m):
		m.stock.remove_at(i)
		deltas.inventory_add = [prize.id]
		m.message = str(prize.name) + (" slipped into the chute!" if slipped else " dropped through the chute.") + " Added to inventory."
	else:
		Variants.place(p,Vector2(landing),m,int(m.due))
		p.turned = true
		var stage := " on the way up." if m.phase == "lift" else " on the way to the chute."
		m.message = str(prize.name) + " slipped" + stage + " Its grip is exposed."

func _finish(m: Dictionary, run: RunState, env: Dictionary, forfeit: bool) -> void:
	if forfeit: m.message = "Play forfeited. The $5 is spent."
	if not forfeit and not m.cheated: Observer.clean_play(_observer(env, m))
	m.phase = "idle"
	m.erase("released_gate")
	Variants.sync_hour(m,run,int(m.due))
	m.x = Variants.home(m).x
	m.y = Variants.home(m).y
	m.held = -1
	m.prompt = ""
	m.due = 0
	_prune_owned(m, run)
	if forfeit or m.stock.is_empty() or run.bankroll <= FEE:
		m.erase("queued_plays")

func resolve_with_context(action: String, _stake: int, run: RunState, env: Dictionary, rng: RngStream, ui: Dictionary = {}) -> Dictionary:
	var m := _machine(env)
	var now := _time(ui)
	var deltas := {}
	var kind := "legal"
	if m.is_empty() or run.is_terminal(): return {"ok":false, "message":"The machine is closed."}
	Prizes.prepare(m.stock,library)
	Variants.sync_hour(m,run,now)
	# If the round times out at the Leave prompt, finish it without buying another.
	if m.prompt == "claw_forfeit" and action == _timed_action(m) and now >= int(m.due):
		m.erase("queued_plays")
	match action:
		"claw_play":
			if m.phase != "idle": return {"ok":false, "message":"Finish the current drop first."}
			_prune_owned(m, run)
			if m.stock.is_empty() or run.bankroll <= FEE: return {"ok":false, "message":"No eligible prize or insufficient cash to cover the play."}
			var instruction := "Aim for the center of a prize, then press DROP."
			var waiting := int(m.get("queued_plays",0))
			if waiting > 0:
				m.queued_plays = waiting - 1
				instruction = "%s Next play started." % m.message
			m.attempt = int(m.attempt) + 1
			var roll := RngStream.new()
			roll.configure(RngStream.derive_seed(int(m.seed), int(m.attempt), "claw"))
			m.lift_roll = roll.randi_range(0,99)
			m.carry_roll = roll.randi_range(0,99)
			m.slip_roll = roll.randi_range(30,80)
			m.rise_roll = roll.randi_range(0,99)
			_reset_controls()
			m.merge({"phase":"aim","x":Variants.home(m).x,"y":Variants.home(m).y,"due":now + AIM_TIME_MSEC,"held":-1,"armed":false,"cheated":false,"prompt":"","step":-1,"message":instruction}, true)
			Motion.reset(m,now)
			deltas.bankroll_delta = -FEE
		"claw_drop":
			if m.phase != "aim" or m.prompt != "" and (int(m.due) == 0 or now < int(m.due)): return {"ok":false,"message":"Aim first."}
			var expired := int(m.due) > 0 and now >= int(m.due)
			_grab(m, int(m.due) if expired else now)
			if expired: m.message = "Time's up! " + str(m.message)
		"claw_rock","claw_hold":
			var rock := action == "claw_rock"
			if (int(m.due) > 0 and now >= int(m.due)) or m.cheated or run.challenge_cheat_actions_disabled() or m.prompt != action or m.phase != ("aim" if rock else "choice"):
				return {"ok":false,"message":"That cheat is unavailable."}
			var observer := _observer(env, m)
			var witnessed := Observer.witnessed(observer, now)
			var heat := _heat(run, witnessed, action)
			var projected := _project(run, witnessed, action)
			var pressure := run.security_action_pressure("cheat", FEE, projected)
			deltas.suspicion_delta = heat
			deltas.bankroll_delta = int(pressure.get("bankroll_delta",0))
			kind = "cheat"
			var good := _dial(m, now) in [3,4]
			_reset_controls()
			m.cheated = true
			Observer.alert(observer)
			m.armed = false
			m.prompt = ""
			if rock:
				var stock := Variants.posed_stock(m,now)
				var i := _spot(stock,_hook(m))
				if i >= 0:
					var p: Dictionary = m.stock[i]
					p.turned = not bool(p.turned)
					if good: _move_parcel(m, stock, i, DIRECTIONS[int(m.dir)],now)
				m.message = "The tray rocks. The cashier turns to watch your hands."
			else:
				_start_carry(m, now, 32 if good else 10)
				m.message = "The relay whines. The cashier is watching."
			if not str(pressure.get("message","")).is_empty(): m.message += " " + str(pressure.message)
		"claw_carry":
			if m.phase != "choice" or (m.prompt != "" and (int(m.due) == 0 or now < int(m.due))): return {"ok":false,"message":"No parcel is waiting."}
			_start_carry(m, now, 0)
			m.message = "The carriage rattles toward the chute."
		"claw_settle":
			if m.phase not in ["lift","carry"] or now < int(m.due): return {"ok":false,"message":"The claw is still moving."}
			m.prompt = ""
			if m.phase == "lift":
				if _will_slip(m):
					_land_prize(m, deltas)
				if int(m.held) >= 0 and m.armed and not run.challenge_cheat_actions_disabled():
					m.phase = "choice"
					m.due = now + RELAY_TIME_MSEC
					m.message = "It lifted. Press CARRY, or flip the relay to risk a stronger grip."
				else: _start_carry(m, now, 0)
			else:
				var discharge := Variants.return_home(m)
				_land_prize(m, deltas)
				if discharge != Variants.home(m):
					m.x = discharge.x
					m.y = discharge.y
					_start_carry(m,now,0)
				else:
					_finish(m, run, env, false)
		"claw_forfeit":
			if m.phase == "idle" or m.prompt != action: return {"ok":false}
			_finish(m, run, env, true)
		_:
			return {"ok":false}
	var paid := action == "claw_play"
	var ended_play: bool = m.phase == "idle"
	var receipt := {
		"type":"game_action", "game_id":get_id(), "source_id":get_id(),
		"action_id":action, "action_kind":kind, "environment_id":env.get("id",""),
		"environment_archetype_id":env.get("archetype_id",""), "attempt":int(m.attempt),
		"bankroll_delta":int(deltas.get("bankroll_delta",0)), "suspicion_delta":int(deltas.get("suspicion_delta",0)),
		"stake":FEE if paid else 0, "message":m.message
	}
	if paid or ended_play or kind == "cheat":
		deltas.story_log = [receipt.duplicate()]
	var result := GameModule.build_canonical_owned_action_result(receipt.merged({"deltas":deltas}))
	# Inserting the fee starts the attempt. The cabinet's tray announces its prize.
	result.suppress_music_outcome = true
	if kind == "cheat":
		result.surface_audio_cue = "attendant_glance"
	elif action == "claw_drop":
		result.surface_audio_cue = "plate_clink"
	elif action == "claw_settle":
		result.surface_audio_cue = "tray_landing" if deltas.has("inventory_add") else "impact_metal"
	result.host_apply_result = true
	result.preserve_surface_ui_state = true
	result["continues_paid_attempt"] = action != "claw_play"
	return result

func surface_uses_auto_tick() -> bool: return true

func surface_auto_action_uses_lightweight_ui_state() -> bool: return true

func surface_needs_auto_tick(ui: Dictionary, run: RunState, env: Dictionary) -> bool:
	var m := _machine(env)
	if m.is_empty(): return false
	if m.phase == "idle" and int(m.get("queued_plays",0)) > 0: return true
	var now := _time(ui)
	_ensure_deadline(m, now)
	if m.get("variant","") == Variants.COUNT and int(m.get("wheel_hour",-1)) != Variants.hour(run): return true
	return (int(m.get("due", 0)) > 0 and now >= int(m.due)) or _seconds_left(m, now) != shown_seconds

func surface_auto_action_command(ui: Dictionary, run: RunState, env: Dictionary, _status: Dictionary = {}) -> Dictionary:
	var m := _machine(env)
	var now := _time(ui)
	if m.get("variant","") == Variants.COUNT and int(m.get("wheel_hour",-1)) != Variants.hour(run):
		Variants.sync_hour(m,run,now)
		return _changed()
	if m.phase == "idle" and int(m.get("queued_plays",0)) > 0:
		_prune_owned(m,run)
		if run.is_terminal() or m.stock.is_empty() or run.bankroll <= FEE:
			m.erase("queued_plays")
			return _changed()
		return _direct("claw_play")
	if int(m.due) > 0 and now >= int(m.due): return _direct(_timed_action(m))
	shown_seconds = _seconds_left(m, now)
	return {"handled":true, "surface_state_patch":{"countdown_seconds":shown_seconds}}

func surface_state(run: RunState, env: Dictionary, ui: Dictionary = {}) -> Dictionary:
	var m := _machine(env)
	if m.is_empty(): return {}
	Prizes.prepare(m.stock,library)
	_upgrade_stock(m, run)
	var now := _time(ui)
	_ensure_deadline(m, now)
	Variants.sync_hour(m,run,now)
	_advance_hook(m,now)
	var move := "claw_rock" if m.phase == "aim" else "claw_hold"
	var landing := Vector2i.ZERO
	if _will_slip(m):
		landing = _slip_cell(m)
	var observer := _observer(env, m)
	var watched := Observer.witnessed(observer, _time(ui))
	var show_grip_markers := run.carries_item("xray_glasses") or run.carries_item("cheap_sunglasses") or run.carries_item("jazz_drummer_glasses")
	return {"countdown_seconds":_seconds_left(m, now), "room_focus_size":Art.DESIGN, "room_observer":observer.duplicate(), "risk_away":_project(run,false,move), "risk_watched":_project(run,true,move),
		"show_grip_markers":show_grip_markers,
		"surface_realtime_state_refresh":m.phase == "aim", "swing":Motion.offset(m),
		"gantry":Vector2(m.x,m.y), "lever":lever, "slip_cell":landing, "rock_target":_spot(Variants.posed_stock(m,now),_hook(m)), "surface_animates_idle":true, "surface_time_msec":_time(ui),
		"surface_audio":{"profile_id":"coin_pusher"}, "cabinet_focus":focused_control,"game_id":get_id(),"surface_renderer":"claw_machine","surface_embeds_outcomes":true,"surface_renderer_opaque":true,
		"claw":m.duplicate(true),"disabled_cheats":run.challenge_cheat_actions_disabled(),
		"cash":run.bankroll,"can_add_play":_can_add_play(m,run),"shown_heat":run.suspicion_level(),"risk":_project(run,watched,move),"stage_heat":run.alcohol_adjusted_suspicion_delta(_heat(run,watched,move))}

func draw_surface(surface, state: Dictionary, _context: Dictionary = {}) -> bool:
	var drawn := Art.draw(surface, state)
	if drawn: stick_bounds = surface._design_rect_to_board(Art.STICK)
	return drawn

func cabinet_key(event: InputEventKey, env: Dictionary, canvas) -> Array:
	var m := _machine(env)
	if m.is_empty() or canvas == null: return []
	var key := event.keycode
	if key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] and m.phase == "aim":
		if event.echo: return ["focus", -1]
		return ["claw_dir" if event.pressed else "claw_dir_up", [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN].find(key)]
	if not event.pressed: return []
	if key == KEY_ESCAPE and m.prompt != "": return ["claw_cancel", -1]
	var actions: Array = []
	for hit: Dictionary in canvas.hit_regions:
		var id := str(hit.get("action",""))
		if id not in ["claw_dir","claw_stick","claw_prize"] and not actions.has(id):
			actions.append(id)
	if actions.is_empty(): return []
	if key == KEY_TAB:
		var next := actions.find(focused_control) + (-1 if event.shift_pressed else 1)
		focused_control = actions[posmod(next,actions.size())]
		canvas.state["cabinet_focus"] = focused_control
		canvas.queue_redraw()
		return ["focus", -1]
	if key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and not event.echo:
		var default_id := "claw_drop" if m.phase == "aim" else ("claw_play" if m.phase == "idle" else "claw_carry")
		if m.prompt!="": default_id = "claw_confirm"
		var selected := focused_control if actions.has(focused_control) else default_id
		if actions.has(selected): return [selected,-1]
	return []

func request_exit(env: Dictionary) -> bool:
	_reset_controls()
	var m := _machine(env)
	if m.is_empty(): return true
	if m.phase == "idle":
		m.erase("queued_plays")
		return true
	m.prompt = "claw_forfeit"
	return false
