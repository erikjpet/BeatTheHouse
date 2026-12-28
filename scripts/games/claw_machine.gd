extends GameModule

const Sight := preload("res://scripts/games/cheats/sight.gd")
const Sleight := preload("res://scripts/games/cheats/sleight.gd")
const Cheats := preload("res://scripts/games/claw_machine/claw_cheats.gd")
const Variants := preload("res://scripts/games/claw_machine/claw_variants.gd")
const Motion := preload("res://scripts/games/claw_machine/claw_motion.gd")
const Art := preload("res://scripts/games/claw_machine/claw_machine_art.gd")
const Prizes := preload("res://scripts/games/claw_prizes.gd")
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
const GRIP_RADIUS := Vector2(0.105, 0.175)

const AIM_TIME_MSEC := 15000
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
	var m := {"variant":variant, "version": STOCK_VERSION, "stock": stock, "phase": "idle", "x": Art.HOME.x, "y": Art.HOME.y, "attempt": 0,
		"message": "Touch a prize to inspect it. Insert $5 for one drop.", "prompt": "", "dir": 0, "held": -1,
		"due": 0, "cheated": false, "seed": seed_value}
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


func _cheats_open(run: RunState) -> bool:
	return not run.is_terminal() and not run.challenge_cheat_actions_disabled()


# Charges one grade of Heat and reports what the room saw. `paid` is Heat the
# same move has already cost.
func _charge(m: Dictionary, run: RunState, env: Dictionary, base: int, verdict: Dictionary, deltas: Dictionary, paid: int = 0) -> int:
	var raw := maxi(0, Sleight.raw_heat(self, run, env, base, verdict.grade) - paid)
	var heat := run.alcohol_adjusted_suspicion_delta(raw)
	var pressure := run.security_action_pressure("cheat", FEE, mini(100, run.suspicion_level() + heat))
	deltas.suspicion_delta = raw
	deltas.bankroll_delta = int(pressure.get("bankroll_delta", 0))
	m.cheated = true
	m.security = str(pressure.get("message", ""))
	if verdict.grade == Sight.CAUGHT:
		Cheats.set_watch(run, env, m, 2, int(verdict.at))
	return raw


func _show(m: Dictionary, run: RunState, verdict: Dictionary, raw: int, cue: String = "") -> void:
	m.cheat_fx = {"at": int(verdict.at), "grade": verdict.grade, "by": verdict.by, "heat": run.alcohol_adjusted_suspicion_delta(raw),
		"cue": "cheat_" + str(verdict.grade) if cue.is_empty() else cue}


func wager_cost_for_context(action_id: String, _stake: int, _run: RunState, _env: Dictionary, _ui: Dictionary = {}) -> int:
	return FEE if action_id == "claw_play" else 0


func wager_activity_incomplete(_run: RunState, env: Dictionary, _ui: Dictionary = {}) -> bool:
	return _machine(env).get("phase", "idle") != "idle"


func _time(ui: Dictionary) -> int:
	return int(ui.get("surface_time_msec", Time.get_ticks_msec()))


# Older saves could precede the aiming clock or wait at the armed relay.
func _ensure_deadline(m: Dictionary, now: int) -> void:
	if m.get("phase") == "aim" and int(m.get("due", 0)) == 0: m.due = now + AIM_TIME_MSEC
	elif m.get("phase") == "choice": _start_carry(m, now)
	# A lean never outlives the hand that started it.
	if m.has("lean_at") and (now < int(m.lean_at) or now > int(m.lean_at) + 4 * Cheats.ALARM_MSEC): m.erase("lean_at")


func _seconds_left(m: Dictionary, now: int) -> int:
	if m.get("phase") != "aim": return -1
	return ceili(maxi(0, int(m.due) - now) / 1000.0)


func _timed_action(m: Dictionary) -> String:
	return "claw_drop" if m.phase == "aim" else "claw_settle"


# The next thing the machine does on its own, or nothing yet.
func _automatic(m: Dictionary, run: RunState, env: Dictionary, now: int) -> String:
	if Motion.relay_on(m):
		if now >= Cheats.trips_at(m) or Cheats.relay_seen(m, Cheats.eyes(run, env, m), now) >= 0: return "claw_hold"
		if m.phase == "carry": return ""
	var late: bool = int(m.get("due", 0)) > 0 and now >= int(m.due)
	if Cheats.leaning(m) and (late or now >= int(m.lean_at) + Cheats.ALARM_MSEC): return "claw_rock"
	return _timed_action(m) if late else ""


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
	var drive := lever * TRAVEL_SPEED if m.prompt == "" and not Cheats.leaning(m) else Vector2.ZERO
	Motion.advance(m,until,drive,RAIL_MIN,_rail_max(m))


func _hook(m: Dictionary) -> Vector2:
	return Vector2(m.x,m.y) + Motion.offset(m)


func _swing(m: Dictionary, now: int) -> Vector2:
	return Motion.offset(m) + Vector2(Cheats.hang(m,now),0)


func _set_lever(m: Dictionary, direction: Vector2, now: int) -> Dictionary:
	_advance_hook(m, now)
	lever = direction
	_advance_hook(m, now)
	return {"handled":true, "surface_state_patch":{"lever":lever, "gantry":Vector2(m.x,m.y),
		"swing":_swing(m,now), "surface_realtime_state_refresh":true, "claw":m.duplicate(true)}}


func surface_pointer_command(action: String, _index: int, phase: String, point: Vector2, ui: Dictionary, _run: RunState, env: Dictionary) -> Dictionary:
	if action != "claw_stick" or not stick_bounds.has_area(): return {}
	var m := _machine(env)
	if m.get("phase","") != "aim" or m.prompt != "" or Cheats.leaning(m): return {}
	var offset := (point - stick_bounds.get_center()) / (stick_bounds.size * 0.5)
	var strength := clampf((offset.length() - 0.12) / 0.88, 0.0, 1.0)
	var direction := Vector2.ZERO if phase in ["end","cancel"] else offset.normalized() * strength
	keys_down.clear()
	return _set_lever(m, direction, _time(ui))


func surface_realtime_uses_lightweight_ui_state() -> bool: return true


func surface_realtime_patch_preserves_host_state() -> bool: return true


func surface_moving_state() -> PackedStringArray:
	return ["gantry", "swing", "lever", "countdown_seconds", "cheat_beat"]


func surface_realtime_state_patch(_run: RunState, env: Dictionary, ui: Dictionary, _state: Dictionary) -> Dictionary:
	var m := _machine(env)
	var now := _time(ui)
	_advance_hook(m, now)
	return {"gantry": Vector2(m.x, m.y), "swing":_swing(m,now), "cheat_beat":Cheats.beat(m,now)}


func release_cabinet_controls(env: Dictionary, now: int) -> Dictionary:
	if lever == Vector2.ZERO and keys_down.is_empty(): return {}
	var m := _machine(env)
	_advance_hook(m, now)
	_reset_controls()
	return {"lever":Vector2.ZERO, "gantry":Vector2(m.x,m.y), "swing":_swing(m,now), "surface_realtime_state_refresh":m.phase == "aim"}


func _can_add_play(m: Dictionary, run: RunState) -> bool:
	return RunState.ItemGrants.CarryRules.can_take(run, "prize", "pickup").ok and not m.stock.is_empty() and run.bankroll > FEE * (int(m.get("queued_plays",0)) + 1)


func surface_action_command(action: String, index: int, _confirm: bool, ui: Dictionary, run: RunState, env: Dictionary) -> Dictionary:
	var m := _machine(env)
	if m.is_empty(): return {}
	var now := _time(ui)
	if action == "claw_play" and m.prompt == "" and (m.phase != "idle" or int(m.get("queued_plays",0)) > 0):
		if not run.is_terminal() and _can_add_play(m,run):
			m.queued_plays = int(m.get("queued_plays",0)) + 1
			return _changed()
		return {"handled":true}
	var automatic := _automatic(m, run, env, now) if m.phase != "idle" else ""
	if automatic in ["claw_drop", "claw_rock", "claw_hold"]:
		return _direct(automatic)
	if action == "claw_rock" and m.phase == "aim" and m.prompt == "" and _cheats_open(run):
		_advance_hook(m, now)
		if not Cheats.leaning(m):
			if int(m.get("leans", 0)) >= Cheats.LEANS: return {"handled":true}
			_reset_controls()
			m.lean_at = now
			m.erase("cheat_fx")
			return _changed()
		if now - int(m.lean_at) >= Cheats.BUMP_MSEC: return _direct("claw_rock")
		m.erase("lean_at")
		return _changed()
	if action == "claw_hold" and m.prompt == "" and _cheats_open(run):
		if not Motion.relay_on(m):
			return _direct("claw_hold") if Cheats.gripped(m, now) and not Cheats.relay(m).has("dead") else {"handled":true}
		var clean: bool = Cheats.over_chute(m, now) and not Cheats.relay(m).caught
		Cheats.open(m, now)
		if clean: _show(m, run, {"grade":Sight.CLEAN, "by":"", "at":now}, int(Cheats.relay(m).heat))
		return _changed()
	if Cheats.leaning(m):
		return {"handled":true}
	if action in ["claw_dir", "claw_dir_up"] and index in range(4) and m.phase == "aim" and m.prompt == "":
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
	if action == "claw_confirm" and m.prompt == "claw_forfeit":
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
	if action in ["claw_play", "claw_drop"]:
		return _direct(action)
	return {}


func _start_carry(m: Dictionary, now: int) -> void:
	for key in ["released_gate", "return_x", "return_y", "drop_at", "carry_bonus"]: m.erase(key)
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
			m.hold_chance = int(item.carry) - 45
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
		var side := Vector2i.LEFT if home == Art.HOME else Vector2i.RIGHT
		var toward_chute := side if absi(start.x-home.x) > 2 or start.y == home.y else Vector2i.DOWN
		offsets.erase(toward_chute)
		offsets[0] = toward_chute
	elif m.phase == "lift":
		landing.x += -1 if int(m.slip_roll) % 2 == 0 else 1
	else:
		var gantry := Vector2(m.x, m.y)
		var impact := Art.return_position(Variants.return_start(m), Motion.weak_point(m) + 0.035,home) + (Vector2(p.x,p.y) - gantry - Motion.drop_offset(m,Motion.CONTACT))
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


func _land_prize(m: Dictionary, deltas: Dictionary) -> void:
	var i := int(m.held)
	if i < 0: return
	var p: Dictionary = m.stock[i]
	var prize: Dictionary = Prizes.entry(p.item)
	var slipped := Motion.slips(m)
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
	if not forfeit and not m.cheated and int(m.get("watch",0)) > 0: Cheats.set_watch(run, env, m, int(m.watch)-1, int(m.due))
	m.phase = "idle"
	m.erase("released_gate")
	Variants.sync_hour(m,run,int(m.due))
	m.x = Variants.home(m).x
	m.y = Variants.home(m).y
	m.held = -1
	m.prompt = ""
	m.due = 0
	for key in ["relay", "lean_at", "leans", "drop_at"]: m.erase(key)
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
			var space := RunState.ItemGrants.CarryRules.can_take(run, "prize", "pickup")
			if not space.ok: return space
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
			m.merge({"phase":"aim","x":Variants.home(m).x,"y":Variants.home(m).y,"due":now + AIM_TIME_MSEC,"held":-1,"cheated":false,"prompt":"","message":instruction}, true)
			m.erase("cheat_fx")
			Motion.reset(m,now)
			deltas.bankroll_delta = -FEE
		"claw_drop":
			if m.phase != "aim" or m.prompt != "" and (int(m.due) == 0 or now < int(m.due)): return {"ok":false,"message":"Aim first."}
			var expired := int(m.due) > 0 and now >= int(m.due)
			_grab(m, int(m.due) if expired else now)
			if expired: m.message = "Time's up! " + str(m.message)
		"claw_rock":
			if m.phase != "aim" or not Cheats.leaning(m) or not _cheats_open(run): return {"ok":false,"message":"The cabinet is standing level."}
			kind = "cheat"
			_reset_controls()
			_advance_hook(m, now)
			var stop := mini(now, int(m.lean_at) + Cheats.ALARM_MSEC)
			var msec := stop - int(m.lean_at)
			var alarm := msec >= Cheats.ALARM_MSEC
			var verdict := Sight.judge(Cheats.eyes(run, env, m), int(m.lean_at), stop, Cheats.SHOULDER, Cheats.EVIDENCE_MSEC)
			if alarm: verdict = {"grade":Sight.CAUGHT, "by":"The whole room"}
			verdict.at = now
			var falls := []
			# The alarm locks the chute and the tray drops back where it was.
			for i in range(m.stock.size() - 1, -1, -1) if not alarm else []:
				var p: Dictionary = m.stock[i]
				var fell := Art.falls_at(m, p, msec)
				var rest := Cheats.slid(m, p, msec if fell < 0 else fell)
				if fell < 0:
					Cheats.settle(m, p, rest, stop)
					continue
				falls.append({"item":p.item, "x":rest.x, "y":rest.y, "at":int(m.lean_at) + fell})
				m.stock.remove_at(i)
			if not falls.is_empty():
				deltas.inventory_add = falls.map(func(fall: Dictionary) -> String: return Prizes.entry(fall.item).id)
			m.swing_x = float(m.get("swing_x", 0.0)) + Cheats.hang(m, stop)
			m.erase("lean_at")
			m.leans = int(m.get("leans", 0)) + 1
			_show(m, run, verdict, _charge(m, run, env, Cheats.LEAN_HEAT, verdict, deltas), "cheat_crash" if alarm else "")
			m.cheat_fx.falls = falls
			var won := ", ".join(falls.map(func(fall: Dictionary) -> String: return Prizes.entry(fall.item).name))
			m.message = won + " slid down the chute. Added to inventory." if not won.is_empty() else "The prizes slid toward the chute."
			if alarm:
				_finish(m, run, env, true)
				m.message = "TILT. The chute locked and this play is over."
			if not m.security.is_empty(): m.message += " " + m.security
		"claw_hold":
			if not _cheats_open(run): return {"ok":false,"message":"That cheat is unavailable."}
			kind = "cheat"
			if Motion.relay_on(m):
				var dead := now >= Cheats.trips_at(m)
				if not dead and Cheats.relay_seen(m, Cheats.eyes(run, env, m), now) < 0: return {"ok":false,"message":"The relay is already closed."}
				var verdict := {"grade":Sight.CAUGHT, "by":"The whole room" if dead else "The camera", "at":now}
				var known: bool = m.relay.caught
				var raw := 0 if known else _charge(m, run, env, Cheats.RELAY_HEAT, verdict, deltas, int(m.relay.heat))
				m.relay.caught = true
				_show(m, run, verdict, raw, "cheat_breaker" if dead else "")
				m.message = "The camera saw your hand on the relay."
				if dead:
					m.message = "The breaker tripped. The claw is dead."
					Cheats.trip(m, now)
			else:
				if not Cheats.gripped(m, now) or Cheats.relay(m).has("dead"): return {"ok":false,"message":"The claw has nothing to hold."}
				var first := Cheats.relay(m).is_empty()
				Cheats.close(m, now, int(Prizes.entry(m.stock[int(m.held)].item).carry))
				if first: m.relay.heat = _charge(m, run, env, Cheats.RELAY_HEAT, {"grade":Sight.CLEAN}, deltas)
				m.message = "Full grip. Let go over the chute."
			if not str(m.get("security", "")).is_empty() and deltas.has("suspicion_delta"): m.message += " " + m.security
		"claw_settle":
			if m.phase not in ["lift","carry"] or now < int(m.due) or m.phase == "carry" and Motion.relay_on(m): return {"ok":false,"message":"The claw is still moving."}
			m.prompt = ""
			if m.phase == "lift":
				if Motion.slips(m):
					_land_prize(m, deltas)
				_start_carry(m, now)
			else:
				var discharge := Variants.return_home(m)
				_land_prize(m, deltas)
				if discharge != Variants.home(m):
					m.x = discharge.x
					m.y = discharge.y
					_start_carry(m,now)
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
	result.suppress_music_outcome = true
	if action == "claw_drop":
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
	return m.phase != "idle" and not _automatic(m, run, env, now).is_empty() or _seconds_left(m, now) != shown_seconds


func surface_auto_action_command(ui: Dictionary, run: RunState, env: Dictionary, _status: Dictionary = {}) -> Dictionary:
	var m := _machine(env)
	var now := _time(ui)
	if m.get("variant","") == Variants.COUNT and int(m.get("wheel_hour",-1)) != Variants.hour(run):
		Variants.sync_hour(m,run,now)
		return _changed()
	if m.phase == "idle" and int(m.get("queued_plays",0)) > 0:
		_prune_owned(m,run)
		if run.is_terminal() or m.stock.is_empty() or run.bankroll <= FEE or not RunState.ItemGrants.CarryRules.can_take(run, "prize", "pickup").ok:
			m.erase("queued_plays")
			return _changed()
		return _direct("claw_play")
	var automatic := _automatic(m, run, env, now) if m.phase != "idle" else ""
	if not automatic.is_empty(): return _direct(automatic)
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
	var landing := Vector2i.ZERO
	if Motion.slips(m):
		landing = _slip_cell(m)
	var show_grip_markers := run.carries_item("xray_glasses") or run.carries_item("cheap_sunglasses") or run.carries_item("jazz_drummer_glasses")
	return {"countdown_seconds":_seconds_left(m, now), "room_focus_size":Art.DESIGN,
		"show_grip_markers":show_grip_markers,
		"surface_realtime_state_refresh":m.phase != "idle", "swing":_swing(m,now),
		"gantry":Vector2(m.x,m.y), "lever":lever, "slip_cell":landing, "surface_animates_idle":true, "surface_time_msec":now,
		"surface_audio":{"profile_id":"coin_pusher","state_sync":{"method":"cheat_moves"}}, "cheat_beat":Cheats.beat(m,now),
		"cabinet_focus":focused_control,"game_id":get_id(),"surface_renderer":"claw_machine","surface_embeds_outcomes":true,"surface_renderer_opaque":true,
		"claw":m.duplicate(true),"disabled_cheats":run.challenge_cheat_actions_disabled(),
		"eyes":Cheats.eyes(run,env,m),"shown_heat":run.suspicion_level(),
		"lean_heat":Sleight.quote(self,run,env,Cheats.LEAN_HEAT),"relay_heat":Sleight.quote(self,run,env,Cheats.RELAY_HEAT),
		"cash":run.bankroll,"can_add_play":_can_add_play(m,run)}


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
		canvas.repaint()
		return ["focus", -1]
	if key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and not event.echo:
		var default_id := "claw_drop" if m.phase == "aim" else ("claw_play" if m.phase == "idle" else "claw_hold")
		if Cheats.leaning(m): default_id = "claw_rock"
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
	m.erase("lean_at")
	m.prompt = "claw_forfeit"
	return false
