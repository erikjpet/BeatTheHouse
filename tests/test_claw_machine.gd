extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const Observer := preload("res://scripts/core/room_observer.gd")
var failures: Array[String] = []

# Exercise the established Gas Station security rules in a Games practice session.
class CashierPracticeHost extends FoundationMain:
	func _game_test_archetype() -> Dictionary:
		return library.environment_archetype("gas_station_casino")


func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, fact: String) -> void:
	if not ok:
		failures.append(fact)
		push_error(fact)

func _run() -> void:
	var app = MAIN.instantiate()
	app.set_script(CashierPracticeHost)
	root.add_child(app)
	await process_frame
	app.continuous_environment_clock_enabled = false
	app.game_library_button.pressed.emit()
	var tile: Button = app.game_test_menu.find_child("Launch_claw_machine", true, false)
	check(tile != null, "Games contains the Last Stop Claw cartridge")
	if tile != null:
		tile.pressed.emit()
		await process_frame
		check(app.current_game != null and app.current_game.get_id()=="claw_machine" and app.dev_game_test_mode, "The Games tile launches claw practice")
		if app.current_game != null:
			var run: RunState = app.run_state
			run.add_suspicion("test_cashier_attention",38,"behavior",true)
			_play(app, run)
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.queue_free()
	await process_frame
	print("Claw playtest assertions: ",failures)
	quit(0 if failures.is_empty() else 1)

func _play(app, run: RunState) -> void:
	var game: GameModule = app.current_game
	var env: Dictionary = run.current_environment
	var m: Dictionary = env.game_states.claw_machine
	var clerk: Dictionary = env.room_observers.cabinet_clerk
	check(app.environment_canvas.visible and app.game_surface_canvas.visible and app.room_focus_stage.object_id=="game:claw_machine","The playable cabinet shares the focused room")
	check(app.environment_canvas.selected_object_id=="game:claw_machine" and app.environment_canvas.camera_focus_active,"The cabinet takes over its selected fixture through the room camera")
	var working := 13600-int(clerk.offset_msec)
	var seen := working+9000
	check(not Observer.witnessed(clerk,working) and Observer.witnessed(clerk,seen),"The room clerk looks away and watches without player input")
	var away_heat := int(game.surface_state(run,env,{"surface_time_msec":working}).risk)
	check(int(game.surface_state(run,env,{"surface_time_msec":seen}).risk)==away_heat+8,"Witnessed and unwitnessed actions preview different Heat")
	var before := run.bankroll
	var turns := int(env.get("turns",0))
	app._on_game_surface_action("claw_play",-1)
	m = run.current_environment.game_states.claw_machine
	check(m.phase=="aim" and run.bankroll==before-5 and app.current_screen==app.SCREEN_GAME, "Paid drop remains on the live surface")
	if m.phase!="aim": return
	var clock := 1000000
	var ui := {"surface_time_msec": clock}
	# A tap on the right gate moves one cell. Holding repeats until release.
	game.set("stick_bounds", Rect2(0,0,100,100))
	var start_x := int(m.x)
	game.surface_pointer_command("claw_stick",-1,"begin",Vector2(84,50),ui,run,env)
	check(int(m.x)==start_x+1,"The physical joystick moves the gantry on contact")
	var held_clock := {"surface_time_msec":clock+300}
	check(game.surface_needs_auto_tick(held_clock,run,env),"A held stick repeats without extra pointer moves")
	game.surface_auto_action_command(held_clock,run,env)
	game.surface_pointer_command("claw_stick",-1,"end",Vector2(84,50),held_clock,run,env)
	check(int(m.x)==start_x+2 and not game.surface_needs_auto_tick({"surface_time_msec":clock+600},run,env),"Releasing the joystick stops repeat motion")
	var spot: Dictionary = m.stock[0]
	m.x = spot.x
	m.y = spot.y
	m.moved = clock - 750
	m.lift_roll = 0
	m.carry_roll = 0
	game.surface_action_command("claw_arm",-1,false,ui,run,env)
	app._on_game_surface_action("claw_drop",-1)
	check(m.phase=="lift","Physical Drop starts the lift")
	var rng := run.create_rng()
	_settle(game,run,env,rng)
	check(m.phase=="choice" and int(m.held)>=0,"Armed relay offers a choice only after pickup")
	game.surface_action_command("claw_hold",-1,false,ui,run,env)
	game.surface_action_command("claw_cancel",-1,false,ui,run,env)
	check(run.suspicion_level()==38 and int(clerk.alert_plays)==0,"Looking at the relay or canceling is free")
	game.surface_action_command("claw_hold",-1,false,ui,run,env)
	var projected := int(game.surface_state(run,env,{"surface_time_msec":app._environment_simulation_time_msec()}).risk)
	app._on_game_surface_action("claw_confirm",-1)
	check(int(clerk.alert_plays)==2 and run.suspicion_level()==projected and m.phase=="carry","Confirmed relay charges the actual venue Heat once")
	check(int(run.current_environment.get("turns",0))==turns+1,"One paid play advances one world turn")
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var restored_m: Dictionary = restored.current_environment.game_states.claw_machine
	check(int(restored.current_environment.room_observers.cabinet_clerk.alert_plays)==2 and restored_m.phase=="carry","Watch counter and paid carry survive save roundtrip")
	_settle(game,run,env,rng)
	check(run.inventory.has("roadside_map") and m.stock.size()==2 and int(clerk.alert_plays)==2,"Chute delivery grants the visible run item once")
	var replay := game.resolve_with_context("claw_settle",5,run,env,rng,ui)
	check(not replay.get("ok",false),"Settled attempt rejects a duplicate award")
	game.enter(run,env)
	check(int(clerk.alert_plays)==2,"Returning to the cabinet preserves the cashier's attention")
	for clean in 2:
		_apply(game,run,env,rng,"claw_play",ui)
		m.x = 10
		m.y = 5
		m.lift_roll = 99
		_apply(game,run,env,rng,"claw_drop",ui)
		_settle(game,run,env,rng)
		check(int(clerk.alert_plays)==1-clean and run.suspicion_level()==projected,"Only completed clean plays count toward clearing attention")
	# Revisit the captured pre-delivery save to exercise the dangerous branch.
	var re: Dictionary = restored.current_environment
	_settle(game,restored,re,restored.create_rng())
	_apply(game,restored,re,rng,"claw_play",ui)
	restored_m.held = 0
	restored_m.phase = "choice"
	game.surface_action_command("claw_hold",-1,false,ui,restored,re)
	check(int(game.surface_state(restored,re,ui).risk)==100,"Risk preview warns of police capture")
	_apply(game,restored,re,rng,"claw_hold",ui)
	check(restored.is_terminal() and restored.suspicion_level()==100 and not restored.inventory.has("cheap_sunglasses"),"Repeated witnessed cheat ends the run before delivery")

func _settle(game: GameModule, run: RunState, env: Dictionary, rng: RngStream) -> void:
	_apply(game,run,env,rng,"claw_settle",{"surface_time_msec": int(env.game_states.claw_machine.due)+1})

func _apply(game: GameModule, run: RunState, env: Dictionary, rng: RngStream, action: String, ui: Dictionary) -> void:
	var result := game.resolve_with_context(action,5,run,env,rng,ui)
	check(result.get("ok",false),"Accepted action "+action)
	if result.get("ok",false): GameModule.apply_result(run,result,rng)
