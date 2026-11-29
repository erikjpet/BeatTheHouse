extends GameModule

const Observer := preload("res://scripts/core/room_observer.gd")
const CLERK := "cabinet_clerk"
const Art := preload("res://scripts/games/claw_machine_art.gd")
const IDS := ["roadside_map", "cheap_sunglasses", "thermos_black_coffee"]
const NAMES := ["Roadside Map", "Cheap Sunglasses", "Thermos of Black Coffee"]
const GUIDE := ["Loop grip · helps scout the road", "Slim case · reduces cheat Heat", "Heavy tin · sobers you up"]
const LIFT := [80, 70, 60]
const CARRY := [90, 70, 55]
const START := [[3, 5], [6, 3], [9, 1]]
var focused_control := ""
var stick_bounds := Rect2()
var lever := Vector2i.ZERO
var next_stick_step := 0

const FEE := 5
const DIRECTIONS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

func generate_environment_state(run: RunState, env: Dictionary, rng: RngStream) -> Dictionary:
	var stock := []
	for i in IDS.size():
		if run.carries_item(IDS[i]) or not library.item_enabled_for_challenge(IDS[i], run.challenge_config):
			continue
		stock.append({"item": i, "x": START[i][0] + rng.randi_range(-1, 1), "y": START[i][1], "turned": false})
	var seed_value := rng.randi_range(1, 1000000000)
	var clerk := Observer.bind_room(env, CLERK, seed_value)
	clerk["anchor_id"] = "game:" + get_id()
	return {"version": 1, "stock": stock, "phase": "idle", "x": 4, "y": 5, "attempt": 0,
		"message": "Touch a prize to inspect it. Insert $5 for one drop.", "prompt": "", "dir": 0, "held": -1, "selection": 0,
		"due": 0, "armed": false, "cheated": false, "seed": seed_value}

func _machine(env: Dictionary) -> Dictionary:
	return env.get("game_states", {}).get(get_id(), {})

func enter(run: RunState, env: Dictionary) -> Dictionary:
	var m := _machine(env)
	if m.is_empty():
		var rng := run.create_rng("claw:" + str(env.get("world_node_id", env.get("id", ""))))
		m = generate_environment_state(run, env, rng)
		var states: Dictionary = env.get("game_states", {})
		states[get_id()] = m
		env["game_states"] = states
	_observer(env, m)
	if m.phase == "idle":
		_prune_owned(m, run)
	return super.enter(run, env)

func _prune_owned(m: Dictionary, run: RunState) -> void:
	for i in range(m.stock.size() - 1, -1, -1):
		if run.carries_item(IDS[int(m.stock[i].item)]):
			m.stock.remove_at(i)
	m.selection = clampi(int(m.selection), 0, maxi(0, m.stock.size() - 1))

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

func _direct(id: String) -> Dictionary:
	return {"handled": true, "direct_resolve": true, "action_id": id, "set_stake": FEE, "skip_stake_validation": true, "preserve_surface_ui_state": true}

func _changed() -> Dictionary:
	return {"handled": true, "environment_changed": true, "preserve_surface_ui_state": true}

func _spot(m: Dictionary) -> int:
	var best := -1
	var nearest := 999
	for i in m.stock.size():
		var p: Dictionary = m.stock[i]
		var distance := absi(int(p.x) - int(m.x)) + absi(int(p.y) - int(m.y))
		if distance < nearest:
			best = i
			nearest = distance
	return best

func _covered(stock: Array, p: Dictionary) -> bool:
	for other: Dictionary in stock:
		if int(other.item) != int(p.item) and int(other.y) >= int(p.y) and absi(int(other.x) - int(p.x)) + absi(int(other.y) - int(p.y)) <= 2:
			return true
	return false

func _move_parcel(m: Dictionary, p: Dictionary, step: Vector2i) -> void:
	var x := clampi(int(p.x) + step.x, 1, 10)
	var y := clampi(int(p.y) + step.y, 1, 5)
	for other: Dictionary in m.stock:
		if other.item != p.item and int(other.x) == x and int(other.y) == y:
			return
	p.x = x
	p.y = y

func surface_pointer_command(action: String, _index: int, phase: String, point: Vector2, ui: Dictionary, _run: RunState, env: Dictionary) -> Dictionary:
	if action != "claw_stick" or not stick_bounds.has_area(): return {}
	var m := _machine(env)
	if phase in ["end","cancel"] or m.get("phase","")!="aim" or m.prompt not in ["","claw_rock"]:
		lever = Vector2i.ZERO
		next_stick_step = 0
		return {"handled":true,"surface_state_patch":{"lever":Vector2.ZERO}}
	var offset := (point - stick_bounds.get_center()) / (stick_bounds.size * 0.5)
	var direction := Vector2i.ZERO
	if offset.length() >= 0.20:
		direction = Vector2i(signi(roundi(offset.x*100)),0) if absf(offset.x)>=absf(offset.y) else Vector2i(0,signi(roundi(offset.y*100)))
	if direction == lever: return {"handled":true}
	lever = direction
	next_stick_step = 0
	if lever == Vector2i.ZERO:
		return {"handled":true,"surface_state_patch":{"lever":Vector2.ZERO}}
	if m.prompt=="claw_rock":
		m.dir = DIRECTIONS.find(lever)
	else:
		var now := _time(ui)
		_move_hook(m,int(m.x)+lever.x,int(m.y)+lever.y,now)
		next_stick_step = now+280
	return _changed()

func _move_hook(m: Dictionary, x: int, y: int, now: int) -> void:
	if int(m.due) == 0: m.due = now + 20000
	m.x = clampi(x, 1, 10)
	m.y = clampi(y, 1, 5)
	m.moved = now

func surface_action_command(action: String, index: int, _confirm: bool, ui: Dictionary, run: RunState, env: Dictionary) -> Dictionary:
	var m := _machine(env)
	if m.is_empty(): return {}
	var now := _time(ui)
	if action == "claw_cancel":
		m.prompt = ""
		return _changed()
	if action == "claw_step" and m.prompt in ["claw_hold", "claw_rock"]:
		m.step = (_dial(m, now) + 1) % 8
		return _changed()
	if action == "claw_confirm" and m.prompt in ["claw_hold", "claw_rock", "claw_forfeit"]:
		return _direct(m.prompt)
	if m.prompt != "":
		if action == "claw_dir" and m.prompt == "claw_rock" and index in range(4):
			m.dir = index
			return _changed()
		return {"handled": true}
	if action in ["claw_inspect", "claw_prize"] and m.phase in ["aim","idle"] and not m.stock.is_empty():
		m.selection = index if action == "claw_prize" and index in range(m.stock.size()) else (int(m.selection) + 1) % m.stock.size()
		var prize: Dictionary = m.stock[int(m.selection)]
		var item := int(prize.item)
		var grip := "partly covered" if not prize.turned and _covered(m.stock, prize) else "grip clear"
		m.message = NAMES[item] + " · " + GUIDE[item] + " · " + grip
		return _changed()
	if action in ["claw_play", "claw_drop", "claw_carry"]:
		return _direct(action)
	if action in ["claw_rock", "claw_hold"] and not run.challenge_cheat_actions_disabled() and not m.cheated:
		if (action == "claw_rock" and m.phase == "aim") or (action == "claw_hold" and m.phase == "choice"):
			m.prompt = action
			m.step = -1
			return _changed()
	if action == "claw_arm" and m.phase == "aim" and not m.cheated and not run.challenge_cheat_actions_disabled():
		m.armed = not m.armed
		return _changed()
	if m.phase == "aim":
		if action == "claw_dir" and index in range(4):
			var d: Vector2i = DIRECTIONS[index]
			_move_hook(m, int(m.x) + d.x, int(m.y) + d.y, now)
			return _changed()
	return {}

func _dial(m: Dictionary, now: int) -> int:
	return int(m.step) if int(m.get("step", -1)) >= 0 else floori(now / 200.0) % 8

func _start_carry(m: Dictionary, now: int, bonus: int) -> void:
	m.carry_bonus = bonus
	m.phase = "carry"
	m.started = now
	m.due = now + 1350

func _grab(m: Dictionary, now: int) -> void:
	lever = Vector2i.ZERO
	next_stick_step = 0
	m.held = -1
	var i := _spot(m)
	if i >= 0:
		var p: Dictionary = m.stock[i]
		var dist := absi(int(p.x) - int(m.x)) + absi(int(p.y) - int(m.y))
		var edge := dist == 1 or (dist == 0 and now - int(m.get("moved", -1000)) < 240)
		var item := int(p.item)
		var blocked := not bool(p.turned) and _covered(m.stock, p)
		var lift := int(LIFT[item]) - (25 if edge else 0) - (20 if blocked else 0)
		if dist <= 1 and int(m.lift_roll) < lift:
			m.held = i
			var far := int(p.x) + 5 - int(p.y)
			m.hold_chance = int(CARRY[item]) - (20 if far >= 11 else (10 if far >= 6 else 0)) - (15 if edge else 0)
		elif dist <= 2:
			p.turned = not bool(p.turned)
			_move_parcel(m, p, Vector2i.LEFT if int(p.x) > 2 else Vector2i.DOWN)
			m.message = "One finger caught the edge. The parcel turned toward the chute."
		else:
			m.message = "The fingers closed on air. Line up the shadow with a grip."
	m.phase = "lift"
	m.started = now
	m.due = now + 950
	m.prompt = ""

func _slip_cell(m: Dictionary, p: Dictionary) -> Vector2i:
	var start := Vector2i(int(p.x), int(p.y))
	var landing := Vector2i(maxi(1, start.x - ceili((start.x - 1) * int(m.slip_roll) / 100.0)), mini(5, start.y + 1))
	for offset in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT]:
		var cell: Vector2i = (landing + offset).clamp(Vector2i.ONE, Vector2i(10, 5))
		var free := true
		for other: Dictionary in m.stock:
			if other.item != p.item and cell == Vector2i(int(other.x), int(other.y)):
				free = false
		if free: return cell
	return start

func _finish(m: Dictionary, run: RunState, env: Dictionary, deltas: Dictionary, forfeit: bool) -> void:
	if not forfeit and int(m.held) >= 0:
		var i := int(m.held)
		var p: Dictionary = m.stock[i]
		var item := int(p.item)
		if int(m.carry_roll) < mini(95, int(m.hold_chance) + int(m.carry_bonus)):
			m.stock.remove_at(i)
			deltas.inventory_add = [IDS[item]]
			m.message = NAMES[item] + " dropped through the chute. Added to inventory."
		else:
			var landing := _slip_cell(m, p)
			p.x = landing.x
			p.y = landing.y
			p.turned = true
			m.message = NAMES[item] + " slipped and landed closer. Its grip is exposed."
	if forfeit: m.message = "Play forfeited. The $5 is spent."
	if not forfeit and not m.cheated: Observer.clean_play(_observer(env, m))
	m.phase = "idle"
	m.held = -1
	m.prompt = ""
	m.due = 0
	_prune_owned(m, run)

func resolve_with_context(action: String, _stake: int, run: RunState, env: Dictionary, rng: RngStream, ui: Dictionary = {}) -> Dictionary:
	var m := _machine(env)
	var now := _time(ui)
	var deltas := {}
	var kind := "legal"
	if m.is_empty() or run.is_terminal(): return {"ok":false, "message":"The machine is closed."}
	match action:
		"claw_play":
			if m.phase != "idle": return {"ok":false, "message":"Finish the current drop first."}
			_prune_owned(m, run)
			if m.stock.is_empty() or run.bankroll <= FEE: return {"ok":false, "message":"No eligible prize or insufficient cash to cover the play."}
			m.attempt = int(m.attempt) + 1
			var roll := RngStream.new()
			roll.configure(RngStream.derive_seed(int(m.seed), int(m.attempt), "claw"))
			m.lift_roll = roll.randi_range(0,99)
			m.carry_roll = roll.randi_range(0,99)
			m.slip_roll = roll.randi_range(30,80)
			m.merge({"phase":"aim","x":3,"y":5,"due":0,"held":-1,"armed":false,"cheated":false,"prompt":"","step":-1,"moved":-1000,"message":"Move the stick over a grip. Press the lit DROP button."}, true)
			deltas.bankroll_delta = -FEE
		"claw_drop":
			if m.phase != "aim" or m.prompt != "" and (int(m.due) == 0 or now < int(m.due)): return {"ok":false,"message":"Aim first."}
			_grab(m, now)
		"claw_rock","claw_hold":
			var rock := action == "claw_rock"
			if m.cheated or run.challenge_cheat_actions_disabled() or m.prompt != action or m.phase != ("aim" if rock else "choice"):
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
			m.cheated = true
			Observer.alert(observer)
			m.armed = false
			m.prompt = ""
			if rock:
				var i := _spot(m)
				if i >= 0:
					var p: Dictionary = m.stock[i]
					p.turned = not bool(p.turned)
					if good: _move_parcel(m, p, DIRECTIONS[int(m.dir)])
				m.message = "The tray rocks. The cashier turns to watch your hands."
			else:
				_start_carry(m, now, 32 if good else 10)
				m.message = "The relay whines. The cashier is watching."
			if not str(pressure.get("message","")).is_empty(): m.message += " " + str(pressure.message)
		"claw_carry":
			if m.phase != "choice" or m.prompt != "": return {"ok":false,"message":"No parcel is waiting."}
			_start_carry(m, now, 0)
			m.message = "The carriage rattles toward the chute."
		"claw_settle":
			if m.phase not in ["lift","carry"] or now < int(m.due): return {"ok":false,"message":"The claw is still moving."}
			if m.phase == "lift" and int(m.held) >= 0:
				if m.armed and not run.challenge_cheat_actions_disabled():
					m.phase = "choice"
					m.due = 0
					m.message = "It lifted. Press CARRY, or flip the relay to risk a stronger grip."
				else: _start_carry(m, now, 0)
			else: _finish(m, run, env, deltas, false)
		"claw_forfeit":
			if m.phase == "idle" or m.prompt != action: return {"ok":false}
			_finish(m, run, env, deltas, true)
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
	if kind == "cheat":
		result.surface_audio_cue = "attendant_glance"
	elif action == "claw_drop":
		result.surface_audio_cue = "plate_clink"
	elif action == "claw_settle":
		result.surface_audio_cue = "tray_landing" if deltas.has("inventory_add") else "impact"
	result.host_apply_result = true
	result.preserve_surface_ui_state = true
	result["continues_paid_attempt"] = action != "claw_play"
	return result

func surface_uses_auto_tick() -> bool: return true

func surface_auto_action_uses_lightweight_ui_state() -> bool: return true

func surface_needs_auto_tick(ui: Dictionary, _run: RunState, env: Dictionary) -> bool:
	var m := _machine(env)
	var now := _time(ui)
	if m.get("phase")=="aim" and m.prompt=="" and next_stick_step>0 and now>=next_stick_step: return true
	return int(m.get("due", 0)) > 0 and now >= int(m.due) and m.get("prompt","") != "claw_forfeit"

func surface_auto_action_command(ui: Dictionary, _run: RunState, env: Dictionary, _status: Dictionary = {}) -> Dictionary:
	var m := _machine(env)
	var now := _time(ui)
	if m.phase == "aim" and m.prompt=="" and next_stick_step>0 and now<int(m.due):
		next_stick_step = now + 145
		var cell := Vector2i(int(m.x),int(m.y))
		var target := (cell + lever).clamp(Vector2i.ONE,Vector2i(10,5))
		if target==cell:
			next_stick_step = 0
			return {"handled":true}
		_move_hook(m,target.x,target.y,now)
		return _changed()
	lever = Vector2i.ZERO
	next_stick_step = 0
	return _direct("claw_drop" if m.phase == "aim" else "claw_settle")

func surface_state(run: RunState, env: Dictionary, ui: Dictionary = {}) -> Dictionary:
	var m := _machine(env)
	if m.is_empty(): return {}
	var move := "claw_rock" if m.phase == "aim" else "claw_hold"
	var landing := Vector2i.ZERO
	if m.phase == "carry" and int(m.held) >= 0 and int(m.carry_roll) >= mini(95, int(m.hold_chance) + int(m.carry_bonus)):
		landing = _slip_cell(m, m.stock[int(m.held)])
	var observer := _observer(env, m)
	var watched := Observer.witnessed(observer, _time(ui))
	return {"room_focus_size":Art.DESIGN, "room_observer":observer.duplicate(), "risk_away":_project(run,false,move), "risk_watched":_project(run,true,move),
		"lever":Vector2(lever), "slip_cell":landing, "rock_target":_spot(m), "surface_animates_idle":true, "surface_time_msec":_time(ui),
		"surface_audio":{"profile_id":"coin_pusher"}, "cabinet_focus":focused_control,"game_id":get_id(),"surface_renderer":"claw_machine","surface_embeds_outcomes":true,"surface_renderer_opaque":true,
		"claw":m.duplicate(true),"disabled_cheats":run.challenge_cheat_actions_disabled(),
		"cash":run.bankroll,"shown_heat":run.suspicion_level(),"risk":_project(run,watched,move),"stage_heat":run.alcohol_adjusted_suspicion_delta(_heat(run,watched,move))}

func draw_surface(surface, state: Dictionary, _context: Dictionary = {}) -> bool:
	var drawn := Art.draw(surface, state)
	if drawn: stick_bounds = surface._design_rect_to_board(Art.STICK)
	return drawn

func cabinet_key(event: InputEventKey, env: Dictionary, canvas) -> Array:
	var m := _machine(env)
	if m.is_empty() or canvas == null: return []
	var key := event.keycode
	if key == KEY_ESCAPE and m.prompt != "": return ["claw_cancel", -1]
	if key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] and (m.phase == "aim" or m.prompt == "claw_rock"):
		return ["claw_dir", [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN].find(key)]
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
	lever = Vector2i.ZERO
	next_stick_step = 0
	var m := _machine(env)
	if m.is_empty() or m.phase == "idle": return true
	m.prompt = "claw_forfeit"
	return false
