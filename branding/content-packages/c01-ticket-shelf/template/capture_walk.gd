extends SceneTree
# Movie Maker capture driver for 0.7 promo footage. Lives outside the repo.
const MainScene := preload("res://scenes/main.tscn")
const FPS := 60
var app
var segment := "box"
var shot_dir := "/home/user/cap/anim"
var series := "roadside"
var edition := ""
var product := "booster"
var take := "1"
var snap_every := 0.0

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--segment="): segment = a.trim_prefix("--segment=")
		elif a.begins_with("--series="): series = a.trim_prefix("--series=")
		elif a.begins_with("--edition="): edition = a.trim_prefix("--edition=").replace("_"," ")
		elif a.begins_with("--product="): product = a.trim_prefix("--product=")
		elif a.begins_with("--take="): take = a.trim_prefix("--take=")
		elif a.begins_with("--snap="): snap_every = float(a.trim_prefix("--snap="))
	call_deferred("_run")

func _run() -> void:
	patch_wallclock_scripts()
	var rt := "/home/user/capwork/runtime_%s" % take
	DirAccess.make_dir_recursive_absolute(rt)
	for f in DirAccess.get_files_at(rt): DirAccess.remove_absolute(rt + "/" + f)
	OS.set_environment("BTH_USER_SETTINGS_PATH", rt + "/user_settings.json")
	OS.set_environment("BTH_META_COLLECTION_PATH", rt + "/meta_collection.json")
	OS.set_environment("BTH_PROFILE_INVENTORY_PATH", rt + "/profile_inventory.json")
	app = MainScene.instantiate()
	app.set("autosave_slot_id", "cap07_" + segment + "_" + take)
	root.add_child(app)
	await frames(8)
	app.user_settings.coach_tips_enabled = false
	app.user_settings.reduce_motion = false
	if snap_every > 0.0: snap_loop(segment + take, snap_every)
	var ok: bool = await call("seg_" + segment)
	snapping = false
	print("CAP_DONE ", segment, " ok=", ok)
	quit(0 if ok else 1)

const WALLCLOCK_SCRIPTS := ["res://scripts/ui/scratch_foil_finish.gd", "res://scripts/games/video_poker_renderer.gd", "res://scripts/games/pull_tab_renderer.gd", "res://scripts/ui/world_map_canvas.gd"]
func patch_wallclock_scripts() -> void:
	for p in WALLCLOCK_SCRIPTS:
		var s: GDScript = load(p)
		var src := s.source_code
		var n := src.count("Time.get_ticks_msec()")
		s.source_code = src.replace("Time.get_ticks_msec()", "int(Engine.get_process_frames() * 1000 / 60)")
		var err := s.reload()
		print("PATCH ", p, " n=", n, " err=", err)

var patched_channels := 0
var proc_calls := 0
var chan_seen := {}
func _process(_delta: float) -> bool:
	proc_calls += 1
	if app == null: return false
	# Drive the host's environment clock from fixed-fps frames instead of the wall clock.
	var wall := Time.get_ticks_msec()
	var paused_total := int(app.get("environment_paused_total_msec"))
	var ps := int(app.get("environment_pause_started_msec"))
	var cur_pause := maxi(0, wall - ps) if ps > 0 else 0
	var game_ms := 20000 + int(Engine.get_process_frames() * 1000 / FPS)
	app.set("environment_clock_epoch_offset_msec", game_ms - (wall - paused_total - cur_pause))
	var c = app.get("game_surface_canvas")
	if c == null: return false
	var chans = c.get("surface_animation_channels")
	if typeof(chans) != TYPE_DICTIONARY: return false
	var pres: int = c.surface_presentation_time_msec()
	var sim: int = c.surface_simulation_time_msec()
	for id in chans.keys():
		var ch = chans[id]
		if typeof(ch) != TYPE_DICTIONARY: continue
		var aid := str(ch.get("active_id", ""))
		var key := str(id)
		if aid.is_empty() or str(chan_seen.get(key, "")) == aid: continue
		chan_seen[key] = aid
		if str(ch.get("clock_source", "realtime")) != "realtime": continue
		ch["clock_source"] = "presentation"
		ch["started_msec"] = maxi(1, pres)
		ch["elapsed_offset_msec"] = 0
		patched_channels += 1
	return false

func frames(n: int) -> void:
	for i in range(maxi(0, n)): await process_frame

func hold(s: float) -> void:
	await frames(int(round(s * FPS)))

func shot(name: String) -> void:
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [shot_dir, segment, name])
	print("SHOT ", name, " frame=", Engine.get_process_frames())

func mark(label: String) -> void:
	print("MARK ", label, " t=", "%.2f" % (float(Engine.get_process_frames()) / FPS))

# ---------- home booster box + pack rip ----------
func seg_box() -> bool:
	app.open_meta_home()
	await hold(1.5)
	await shot("home")
	var service = app.meta_collection_service
	print(service.grant_developer_booster(series))
	var bags: Array = service.unopened_bags()
	var box: Dictionary = bags.back()
	var box_id := int(box.instance_id)
	app._refresh()
	await hold(0.5)
	app.ticket_desk.open()
	await hold(1.0)
	await shot("desk")
	app.ticket_desk.hide()
	app.ticket_desk._open_product(box_id)
	app.ticket_desk.location()
	await hold(1.0)
	await shot("mat_opened")
	var mat = app.ticket_desk.mat
	if mat == null:
		print("no mat"); return false
	print("seal visible=", mat.seal.visible, " wrapper=", mat.selected_wrapper)
	await hold(1.0)
	mark("peel")
	var W = mat.seal.Wrapper
	for i in range(1, 46):
		mat.seal._box_step(W.PEEL_END * i / 45.0)
		await process_frame
	await hold(0.4)
	await shot("peeled")
	mark("lift")
	for i in range(1, 51):
		mat.seal._box_step(W.PEEL_END + (1.0 - W.PEEL_END) * i / 50.0)
		await process_frame
	await hold(2.0)
	await shot("box_open")
	var packs: Array = service.unopened_bags().filter(func(b): return b.get("source_bag_instance_id") == box_id)
	print("packs=", packs.size())
	await hold(1.0)
	return true

func animate_seal(seal) -> void:
	var W = seal.Wrapper
	if seal.tear:
		var T = seal.tear
		mark("tear_start")
		var steps := 54
		for i in range(1, steps + 1):
			var x := float(i) / steps
			x = x * x * (3.0 - 2.0 * x) # ease
			if not T.has_cut: T.begin(Vector2(0.0, T.SEAM_Y))
			seal._cut_to(Vector2(maxf(x, T.tip.x + 0.001), T.SEAM_Y + 0.012 * sin(i * 0.5)))
			await process_frame
			if seal.fraction >= 1.0: break
		if seal.fraction < 1.0: seal.advance_opening()
		mark("tear_end")
	elif seal.style.seam == "booster":
		mark("peel_start")
		for i in range(1, 46):
			seal._box_step(W.PEEL_END * i / 45.0)
			await process_frame
		await hold(0.35)
		mark("lift_start")
		for i in range(1, 51):
			seal._box_step(W.PEEL_END + (1.0 - W.PEEL_END) * i / 50.0)
			await process_frame
		mark("lift_end")
	else:
		mark("sleeve_start")
		seal.sleeve_side = 1
		for i in range(1, 61):
			seal._advance(float(i) / 60.0)
			await process_frame
		mark("sleeve_end")

var art_rewards: Array = []
func describe_rewards(mat) -> void:
	for tile in mat.opening.rewards:
		var d: Dictionary = tile.print_data
		art_rewards.append(d)
		print("  REWARD ", d.get("key"), " ", JSON.stringify(d).left(300))

func run_mat(mat, max_steps: int, dwell: float, stop_after_packs: int) -> void:
	var packs_opened := 0
	for step in range(max_steps):
		if mat.seal.visible:
			await hold(0.8)
			await animate_seal(mat.seal)
			await hold(0.3)
			packs_opened += 1
			describe_rewards(mat)
			await shot("opened_%d" % packs_opened)
		elif not mat.next_button.visible:
			print("no next step"); break
		else:
			mark("next_%d" % step)
			if mat.opening_scroll.visible and mat.opening.complete and packs_opened >= stop_after_packs:
				await shot("final")
				break
			var foil_key := ""
			if mat.opening_scroll.visible and mat.opening.complete:
				for tile in mat.opening.rewards:
					if tile.print_data.get("guaranteed_foil", false) and mat.wrappers.has(str(tile.print_data.key)):
						foil_key = str(tile.print_data.key)
			if foil_key != "":
				mark("choose_foil_pack")
				mat._choose_reward(foil_key)
			else:
				mat._advance_opening()
		await hold(dwell)

func seg_rip() -> bool:
	app.open_meta_home()
	await hold(1.0)
	var service = app.meta_collection_service
	grant(service)
	var box_id := int(service.unopened_bags().back().instance_id)
	app._refresh()
	await hold(0.3)
	app.ticket_desk.open()
	await hold(0.2)
	app.ticket_desk.hide()
	app.ticket_desk._open_product(box_id)
	await hold(1.0)
	var mat = app.ticket_desk.mat
	await run_mat(mat, 40, 0.9, 2)
	await hold(1.5)
	return true

func grant(service) -> void:
	var TC = MetaCollectionService.TicketCollection
	var seed_key := "cap07/%s/%s/%s/%s" % [product, series, edition, take]
	var options: Array = service._collection_resolver().bag_item_definitions("", "blue")
	var wrapper: Dictionary = TC.metadata(product, seed_key, edition, series)
	wrapper["source"] = "Developer Settings"
	print("GRANT ", service.grant_bag(int(options[0].itemdef_id), seed_key, wrapper).get("display_name", "?"))
	service.save()

const ENV_FOR := {"scratch_tickets":"gas_station_casino","pull_tabs":"bar","slot":"gas_station_casino","bar_dice":"bar","blackjack":"delta_queen","baccarat":"grand_casino_high_limit","craps":"grand_casino","roulette":"kitty_cat_lounge","video_poker":"corner_store","claw_machine":"corner_store","coin_pusher":"kitty_cat_lounge"}
var game_id := "slot"

func env_from(archetype_id: String) -> Dictionary:
	var library = app.get("library")
	var run_state: RunState = app.get("run_state")
	var archetype: Dictionary = library.environment_archetype(archetype_id)
	var rng = run_state.create_rng("cap_env:%s" % archetype_id)
	var environment = EnvironmentInstance.from_archetype(archetype, 1, rng, library, run_state.challenge_config)
	var data: Dictionary = environment.to_dict()
	data["world_node_id"] = archetype_id
	data["layout"] = EnvironmentInstance.ensure_generated_layout(data)
	run_state.save_rng(rng)
	return data

func prepare(archetype_id: String, gid: String = "", seed_text: String = "BTH-07-CAPTURE") -> bool:
	app.start_foundation_run(seed_text, {}, false)
	await frames(8)
	app.continuous_environment_clock_enabled = false
	var run_state: RunState = app.get("run_state")
	if clock_minutes > 0: run_state.advance_game_clock_minutes(clock_minutes)
	var env_data := env_from(archetype_id)
	if quiet_room: env_data["event_ids"] = []
	run_state.set_environment(env_data)
	app.call("_clear_selected_game_action")
	app.call("_clear_selected_travel")
	app.call("clear_interaction_focus")
	app.call("_refresh")
	await frames(10)
	if gid != "":
		app.call("enter_game", gid)
		await frames(12)
		if str(app.get("current_screen")) != "GAME":
			print("could not enter ", gid); return false
	return true

func clear_talk() -> void:
	var rs: RunState = app.get("run_state")
	var n := 0
	var dock = app.get("talk_dock")
	while n < 10:
		var nxt: Dictionary = rs.next_pending_talk_event()
		if nxt.is_empty(): break
		var eid := str(nxt.get("event_id", ""))
		var answered := false
		if answer_talk and dock != null and str(dock.entry.get("event_id","")) == eid:
			var ch: Array = dock.call("_choices")
			if ch.size() > 0:
				var cid := str(ch[0].get("id", ch[0].get("choice_id","")))
				print("ANSWER_TALK ", eid, " ", cid)
				app.call("_on_talk_dock_choice_requested", eid, cid)
				answered = true
		if not answered or rs.next_pending_talk_event().get("event_id","") == eid:
			rs.complete_talk_event_resolution(eid)
		n += 1
		app.call("_refresh_talk_dock")
	if n > 0:
		print("CLEARED_TALK ", n)

func surface_actions() -> Array:
	var c = app.get("game_surface_canvas")
	if c == null or not c.visible: return []
	var snap: Dictionary = c.call("current_view_snapshot")
	var out := []
	for h in snap.get("surface_hit_actions", []):
		if typeof(h) == TYPE_DICTIONARY and not out.has(str(h.get("action",""))): out.append(str(h.get("action","")))
	return out

func act(candidates: Array) -> bool:
	var c = app.get("game_surface_canvas")
	if c == null or not c.visible: return false
	var snap: Dictionary = c.call("current_view_snapshot")
	for cand_value in candidates:
		var cand := str(cand_value)
		var want_index := -999
		if cand.contains(":"):
			want_index = int(cand.get_slice(":", 1))
			cand = cand.get_slice(":", 0)
		for h in snap.get("surface_hit_actions", []):
			if typeof(h) == TYPE_DICTIONARY and str(h.get("action","")) == cand and (want_index == -999 or int(h.get("index", 0)) == want_index):
				mark("act_" + str(cand))
				app.call("_on_game_surface_action", str(cand), int(h.get("index", 0)), true)
				await frames(4)
				return true
	print("MISSING ", candidates, " have ", surface_actions())
	return false

func seg_probe() -> bool:
	for gid in ENV_FOR.keys():
		segment = "probe_" + gid
		if not await prepare(ENV_FOR[gid], gid):
			continue
		var run_state: RunState = app.get("run_state")
		run_state.bankroll = 400
		app._refresh()
		await hold(1.0)
		print("ACTIONS ", gid, " ", surface_actions())
		var state: Dictionary = app.get("game_surface_canvas").call("current_view_snapshot").get("state", {})
		print("LEGAL ", gid, " ", state.get("legal_actions"))
		print("CHEAT ", gid, " ", state.get("cheat_actions"))
		await shot("enter")
		app.call("back_to_environment")
		await hold(0.3)
	segment = "probe"
	return true

const PLANS := {
	"slot": [["slot_spin"]],
	"scratch_tickets": [["scratch_buy"]],
	"pull_tabs": [["pull_tab_buy_all"], ["pull_tab_collect_tray"], ["pull_tab_reveal_next"], ["pull_tab_file_ticket", "pull_tab_reveal_next"], ["pull_tab_reveal_next", "pull_tab_file_ticket"], ["pull_tab_file_ticket", "pull_tab_reveal_next"], ["pull_tab_reveal_next", "pull_tab_file_ticket"], ["pull_tab_file_ticket", "pull_tab_reveal_next"]],
	"bar_dice": [["bar_dice_roll"], ["bar_dice_ack_cover"], ["bar_dice_shake"], ["bar_dice_throw"], ["bar_dice_shake", "bar_dice_resolve"], ["bar_dice_throw", "bar_dice_resolve"], ["bar_dice_resolve", "bar_dice_ack_cover"]],
	"bar_dice_cheat": [["bar_dice_roll"], ["bar_dice_ack_cover"], ["bar_dice_load"], ["bar_dice_shake"], ["bar_dice_throw"], ["bar_dice_shake", "bar_dice_resolve"], ["bar_dice_throw", "bar_dice_resolve"], ["bar_dice_resolve", "bar_dice_ack_cover"]],
	"blackjack": [["blackjack_deal"], ["blackjack_stand"]],
	"baccarat": [["baccarat_chip:5"], ["baccarat_bet:2"], ["baccarat_deal"]],
	"craps": [["craps_bet:0"], ["craps_pass_dice"], ["craps_throw"], ["craps_throw"], ["craps_throw"], ["craps_throw"]],
	"roulette": [["roulette_chip"], ["roulette_bet"], ["roulette_spin"]],
	"video_poker": [["video_poker_deal"], ["video_poker_hold"], ["video_poker_draw"]],
	"claw_machine": [["claw_play"], ["claw_drop"], ["claw_carry", "claw_settle"], ["claw_settle"]],
	"coin_pusher": [["coin_pusher_drop_charge"], ["coin_pusher_drop_charge"], ["coin_pusher_force_slam"], ["coin_pusher_nudge"]],
}
var rounds := 6
var step_hold := 1.1
var env_override := ""

func bankroll() -> int:
	return int(app.get("run_state").bankroll)

func seg_play() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game="): game_id = a.trim_prefix("--game=")
		elif a.begins_with("--rounds="): rounds = int(a.trim_prefix("--rounds="))
		elif a.begins_with("--env="): env_override = a.trim_prefix("--env=")
		elif a.begins_with("--hold="): step_hold = float(a.trim_prefix("--hold="))
	var env_id: String = env_override if env_override != "" else ENV_FOR[game_id]
	if not await prepare(env_id, game_id, "BTH-07-" + game_id.to_upper() + "-" + take):
		return false
	var run_state: RunState = app.get("run_state")
	run_state.bankroll = 400
	run_state.grand_casino_chips = 2000
	app.set("selected_stake", 10)
	app._refresh()
	await hold(1.5)
	var plan: Array = PLANS[game_id]
	for r in range(rounds):
		var before := bankroll()
		mark("round_%d" % r)
		for step in plan:
			print("  AVAIL ", surface_actions())
			if await act(step):
				await hold(step_hold)
		await hold(1.2)
		print("ROUND ", r, " delta=", bankroll() - before, " bankroll=", bankroll(), " heat=", run_state.suspicion if "suspicion" in run_state else "?")
		await shot("round_%d" % r)
	return true

func dump_hits(tag: String) -> void:
	var c = app.get("game_surface_canvas")
	var snap: Dictionary = c.call("current_view_snapshot")
	var seen := {}
	for h in snap.get("surface_hit_actions", []):
		if typeof(h) != TYPE_DICTIONARY: continue
		var k := "%s#%s" % [h.get("action"), h.get("index")]
		if seen.has(k): continue
		seen[k] = true
		var d: Dictionary = h.duplicate()
		d.erase("rect")
		print("HIT ", tag, " ", JSON.stringify(d).left(220))

func seg_hits() -> bool:
	var steps: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game="): game_id = a.trim_prefix("--game=")
		elif a.begins_with("--steps="): steps = Array(a.trim_prefix("--steps=").split(",", false))
	if not await prepare(ENV_FOR[game_id], game_id): return false
	app.get("run_state").bankroll = 400
	app.get("run_state").grand_casino_chips = 2000
	app._refresh()
	await hold(1.0)
	dump_hits("start")
	for s in steps:
		var parts: PackedStringArray = s.split(":")
		var c = app.get("game_surface_canvas")
		if parts.size() > 1:
			mark("act_" + s)
			app.call("_on_game_surface_action", parts[0], int(parts[1]), true)
			await frames(4)
		else:
			await act([s])
		await hold(1.2)
		dump_hits(s)
		await shot(s.replace(":", "_"))
	return true

const PRIORITY := {
	"craps": ["craps_throw"],
	"bar_dice": ["bar_dice_reveal", "bar_dice_ack_call", "bar_dice_ack_cover", "bar_dice_throw", "bar_dice_shake", "bar_dice_roll", "bar_dice_resolve"],
	"bar_dice_cheat": ["bar_dice_reveal", "bar_dice_ack_call", "bar_dice_ack_cover", "bar_dice_throw", "bar_dice_load", "bar_dice_shake", "bar_dice_roll", "bar_dice_resolve"],
	"baccarat": ["baccarat_rebet", "baccarat_deal"],
	"pull_tabs": ["pull_tab_reveal_next", "pull_tab_collect_tray", "pull_tab_buy_all"],
	"slot": ["slot_spin"],
	"video_poker": ["video_poker_draw", "video_poker_deal"],
	"claw_machine": ["claw_drop", "claw_play"],
	"roulette": ["roulette_spin", "roulette_bet"],
	"blackjack": ["blackjack_stand", "blackjack_deal"],
	"roulette_pp": ["roulette_past_post","roulette_spin","roulette_bet"],
	"claw_hold": ["claw_hold","claw_settle","claw_carry","claw_drop","claw_play"],
	"coin_slam": ["coin_pusher_nudge","coin_pusher_drop_charge"],
	"coin_drop": ["coin_pusher_drop_charge"],
}
var once_used := {}
var quiet_room := true
var heat_add := 0
var answer_talk := true
var clock_minutes := 0

func seg_auto() -> bool:
	var steps := 30
	var prio_key := ""
	var once: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game="): game_id = a.trim_prefix("--game=")
		elif a.begins_with("--steps="): steps = int(a.trim_prefix("--steps="))
		elif a.begins_with("--prio="): prio_key = a.trim_prefix("--prio=")
		elif a.begins_with("--env="): env_override = a.trim_prefix("--env=")
		elif a.begins_with("--hold="): step_hold = float(a.trim_prefix("--hold="))
		elif a.begins_with("--once="): once = Array(a.trim_prefix("--once=").split(",", false))
		elif a.begins_with("--heat="): heat_add = int(a.trim_prefix("--heat="))
	if prio_key == "": prio_key = game_id
	var env_id: String = env_override if env_override != "" else ENV_FOR[game_id]
	if not await prepare(env_id, game_id, "BTH-07-" + game_id.to_upper() + "-" + take): return false
	var run_state: RunState = app.get("run_state")
	run_state.bankroll = 400
	run_state.grand_casino_chips = 2000
	app.set("selected_stake", 10)
	if heat_add > 0: run_state.add_suspicion("cap_heat", heat_add, "behavior", true)
	app._refresh()
	await hold(1.5)
	for o in once:
		await act([o]); await hold(0.6)
	var prio: Array = PRIORITY[prio_key]
	var idle := 0
	var last := bankroll()
	for i in range(steps):
		clear_talk()
		var avail := surface_actions()
		var picked := ""
		for p in prio:
			if avail.has(str(p).get_slice(":", 0)): picked = p; break
		if picked == "":
			idle += 1
			if idle > 12: print("STUCK ", avail); break
			await hold(0.5)
			continue
		idle = 0
		await act([picked])
		await hold(step_hold)
		var b := bankroll()
		if b != last:
			mark("bank_%+d" % (b - last))
			print("BANK step=", i, " ", picked, " delta=", b - last, " now=", b)
			last = b
	await hold(1.5)
	return true

func wait_act(name: String, timeout_s: float) -> bool:
	var base := name.get_slice(":", 0)
	var n := int(timeout_s * FPS)
	for i in range(n):
		clear_talk()
		if surface_actions().has(base):
			await act([name])
			return true
		await process_frame
	print("TIMEOUT ", name, " avail=", surface_actions())
	return false

func seg_seq() -> bool:
	var seq: Array = []
	var tmo := 12.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game="): game_id = a.trim_prefix("--game=")
		elif a.begins_with("--seq="): seq = Array(a.trim_prefix("--seq=").split(",", false))
		elif a.begins_with("--rounds="): rounds = int(a.trim_prefix("--rounds="))
		elif a.begins_with("--hold="): step_hold = float(a.trim_prefix("--hold="))
		elif a.begins_with("--env="): env_override = a.trim_prefix("--env=")
		elif a.begins_with("--heat="): heat_add = int(a.trim_prefix("--heat="))
		elif a.begins_with("--tmo="): tmo = float(a.trim_prefix("--tmo="))
	var env_id: String = env_override if env_override != "" else ENV_FOR[game_id]
	if not await prepare(env_id, game_id, "BTH-07-" + game_id.to_upper() + "-" + take): return false
	var run_state: RunState = app.get("run_state")
	run_state.bankroll = 400
	run_state.grand_casino_chips = 2000
	app.set("selected_stake", 10)
	if heat_add > 0: run_state.add_suspicion("cap_heat", heat_add, "behavior", true)
	app._refresh()
	await hold(1.5)
	var last := bankroll()
	for r in range(rounds):
		for item in seq:
			var it := str(item)
			var optional := it.begins_with("?")
			if optional: it = it.substr(1)
			var delay := 0.0
			if it.contains("@"):
				delay = float(it.get_slice("@", 1)); it = it.get_slice("@", 0)
			if delay > 0: await hold(delay)
			var ok := await wait_act(it, 1.0 if optional else tmo)
			if not ok and not optional: break
			await frames(2)
		await hold(step_hold)
		var b := bankroll()
		if b != last:
			mark("bank_%+d" % (b - last)); print("BANK round=", r, " delta=", b - last, " now=", b)
			last = b
	await hold(1.0)
	return true

func claw_m() -> Dictionary:
	var rs: RunState = app.get("run_state")
	return rs.current_environment.get("game_states", {}).get("claw_machine", {})

func move_claw_to(target: Vector2) -> void:
	for axis in [0, 1]:
		for guard in range(400):
			var m := claw_m()
			var d: float = (target.x - float(m.x)) if axis == 0 else (target.y - float(m.y))
			if absf(d) < 0.08: break
			var idx := (1 if d > 0 else 0) if axis == 0 else (3 if d > 0 else 2)
			app.call("_on_game_surface_action", "claw_dir", idx, true)
			await frames(3)
			app.call("_on_game_surface_action", "claw_dir_up", idx, true)
			await frames(1)
		await frames(10)

func seg_claw() -> bool:
	if not await prepare("corner_store", "claw_machine", "BTH-07-CLAW-" + take): return false
	var run_state: RunState = app.get("run_state")
	run_state.bankroll = 400
	app._refresh()
	await hold(1.5)
	var Prizes = load("res://scripts/games/claw_prizes.gd")
	for r in range(rounds):
		await wait_act("claw_play", 6)
		for i in range(120):
			if str(claw_m().get("phase","")) == "aim": break
			await process_frame
		await wait_act("?claw_arm".substr(1), 2)
		var m := claw_m()
		var best := -1; var best_lift := -999
		for i in range(m.stock.size()):
			var p: Dictionary = m.stock[i]
			var lift := int(Prizes.entry(p.item).lift)
			print("PRIZE ", i, " ", p.item, " x=", p.x, " y=", p.y, " lift=", lift, " turned=", p.get("turned"))
			if lift > best_lift: best_lift = lift; best = i
		print("ROLL lift_roll=", m.get("lift_roll"), " hook=", m.x, ",", m.y, " best=", best)
		var tp: Dictionary = m.stock[best]
		await move_claw_to(Vector2(float(tp.x), float(tp.y)))
		var m2 := claw_m()
		print("AT ", m2.x, ",", m2.y)
		await hold(0.4)
		await wait_act("claw_drop", 3)
		for i in range(400):
			var ph := str(claw_m().get("phase",""))
			if ph == "choice" or ph == "idle": break
			if surface_actions().has("claw_settle"): await act(["claw_settle"])
			await process_frame
		print("PHASE ", claw_m().get("phase"), " held=", claw_m().get("held"), " msg=", claw_m().get("message"))
		if str(claw_m().get("phase","")) == "choice":
			await wait_act("claw_hold", 2)
			await hold(0.5)
			await wait_act("claw_confirm", 2)
		for i in range(600):
			if str(claw_m().get("phase","")) == "idle": break
			if surface_actions().has("claw_settle"): await act(["claw_settle"])
			await process_frame
		print("END ", claw_m().get("message"))
		await hold(2.0)
		var b := bankroll()
		print("BANK round=", r, " now=", b)
	return true

func direct(a: String, i: int = 0) -> void:
	mark("direct_" + a)
	app.call("_on_game_surface_action", a, i, true)

func seg_slam() -> bool:
	answer_talk = false
	clock_minutes = 540
	if not await prepare("kitty_cat_lounge", "coin_pusher", "BTH-07-COIN-" + take): return false
	var run_state: RunState = app.get("run_state")
	run_state.bankroll = 400
	app._refresh()
	await hold(1.5)
	for i in range(8):
		clear_talk(); direct("coin_pusher_drop"); await hold(0.9)
	print("AFTER_DROPS bank=", bankroll(), " heat=", run_state.suspicion_level())
	await hold(1.5)
	direct("coin_pusher_force_slam"); await frames(10)
	var cm: Dictionary = run_state.current_environment.get("game_states", {}).get("coin_pusher", {})
	cm["nudge_force"] = "slam"; cm["nudge_direction"] = "front"
	print("TOL ", cm.get("alarm_tolerance_remaining"))
	direct("coin_pusher_direction_front"); await frames(10)
	for k in range(6):
		clear_talk(); mark("nudge"); app.call("select_game_action", "nudge_machine", "cheat"); await frames(2); app.call("_resolve_game_action", "nudge_machine", true, true, false, {}, true); await hold(1.6)
		print("NUDGE ", k, " bank=", bankroll(), " heat=", run_state.suspicion_level(), " avail=", surface_actions().slice(0,6))
	for z in range(6):
		clear_talk(); await hold(0.5)
	print("END bank=", bankroll(), " heat=", run_state.suspicion_level())
	return true

func seg_pp() -> bool:
	clock_minutes = 540
	if not await prepare("kitty_cat_lounge", "roulette", "BTH-07-PP-" + take): return false
	var run_state: RunState = app.get("run_state")
	run_state.bankroll = 400
	app.set("selected_stake", 10)
	app._refresh()
	await hold(1.5)
	for r in range(3):
		clear_talk()
		await wait_act("roulette_bet", 4); await hold(0.4)
		await wait_act("roulette_spin", 4)
		var h0 := run_state.suspicion_level(); var b0 := bankroll()
		var done := false
		for f in range(int(9.0 * FPS)):
			if f % 4 == 0 and not done:
				app.call("_on_game_surface_action", "roulette_past_post", 0, true)
				if run_state.suspicion_level() != h0 or bankroll() != b0:
					mark("past_post_landed"); print("PP r=", r, " f=", f, " heat=", run_state.suspicion_level(), " bank=", bankroll()); done = true
			await process_frame
		await hold(1.0)
		print("ROUND ", r, " bank=", bankroll(), " heat=", run_state.suspicion_level())
	return true

func seg_bus() -> bool:
	app.set("show_game_library_launcher", true)
	app.call("open_environment_test_menu")
	await hold(1.6)
	var menu = app.get("environment_test_menu")
	if menu == null: print("NO MENU"); return false
	var opt: OptionButton = app.get("environment_test_archetype_option")
	var idx := -1
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == "kitty_cat_lounge": idx = i
	print("STOPS ", opt.item_count, " idx=", idx)
	mark("timetable"); menu.call("_set_view", 1); await hold(1.6)
	mark("choose"); menu.call("choose_stop", maxi(idx, 0)); await hold(1.6)
	mark("booth"); menu.call("inspect_ticket_window"); await hold(1.4)
	mark("ticket"); menu.call("_take_ticket"); await hold(1.4)
	mark("board"); menu.call("_board"); await hold(4.0)
	print("SCREEN ", app.get("current_screen"))
	shot("arrive")
	return true

func seg_vince() -> bool:
	app.start_foundation_run("BTH-07-VINCE-" + take, {}, false)
	await frames(8)
	app.continuous_environment_clock_enabled = false
	var run: RunState = app.run_state
	run.bankroll = 300
	run.advance_game_clock_minutes(437)
	var club := EnvironmentInstance.from_archetype(app.library.environment_archetype("small_underground_casino"), 0, run.create_rng("club"), app.library, run.challenge_config)
	run.set_environment(club.to_dict())
	run.narrative_flags["vince_gas_phase"] = posmod(run.game_clock_minutes + 90, 180)
	run.bankroll = 2000
	app.back_to_environment()
	app._refresh()
	await hold(1.5)
	mark("open_table")
	var desk = app.ticket_desk
	desk.open_table()
	await hold(2.0)
	var fixture = desk.table_view
	if fixture == null or not desk.table_open(): print("NO TABLE"); return false
	var glass: Array = fixture.glass
	print("GLASS ", glass.size())
	for k in range(mini(2, glass.size())):
		var it: Dictionary = glass[glass.size() - 1 - k]
		mark("select_" + str(it.get("label", "")))
		desk._table_touch("select", it.id)
		await hold(2.2)
		if k == 0:
			for m in range(4):
				run.advance_game_clock_minutes(5); desk.tick_market(run); await hold(0.4)
		desk.step_back()
		await hold(0.8)
	var target: Dictionary = glass.back()
	for g in glass:
		if str(g.id).ends_with("/neon/booster"): target = g
	desk._table_touch("select", target.id)
	await hold(1.0)
	mark("haggle")
	desk._start_table_talk(target.id, str(target.get("side","Ask")), "item")
	await hold(1.8)
	var dock = app.get("talk_dock")
	var ch: Array = dock.call("_choices")
	for c in ch: print("CHOICE ", c.get("id", c.get("choice_id","")), " | ", c.get("label",""))
	var pick := ""
	for c in ch:
		var cid := str(c.get("id", c.get("choice_id","")))
		if cid.contains("haggle") or cid.contains("counter") or cid.contains("push"): pick = cid; break
	if pick == "" and ch.size() > 0: pick = str(ch[0].get("id", ch[0].get("choice_id","")))
	mark("choice_" + pick)
	app.call("_on_talk_dock_choice_requested", "vince_swap_offer", pick)
	await hold(2.5)
	var ch2: Array = dock.call("_choices")
	for c in ch2: print("CHOICE2 ", c.get("id", c.get("choice_id","")), " | ", c.get("label",""))
	await hold(1.0)
	return true

func seg_shelf() -> bool:
	product = "pack"
	await seg_rip()
	var desk = app.ticket_desk
	if desk.mat != null and desk.mat.has_method("close"): desk.mat.close()
	elif desk.mat != null: desk.mat.hide()
	await hold(0.5)
	app.open_meta_home()
	await hold(1.0)
	desk.open()
	await hold(1.5)
	print("LOC ", desk.location())
	var service = app.meta_collection_service
	var shelf = service.ticket_shelf()
	print("COPIES ", shelf.copies.keys().size(), " frames=", shelf.frames, " hand=", shelf.hand_tickets)
	for hid in shelf.hand_tickets.duplicate():
		print("RETURN ", hid, " ", service.set_home_hand(str(hid), false, false))
	desk.refresh()
	await hold(0.5)
	mark("binders"); desk._select_home("Master binders"); await hold(3.0)
	var ids: Array = shelf.copies.keys()
	if ids.size() > 0:
		const C = preload("res://scripts/core/scratch_ticket_collection.gd")
		print("DBG loc=", desk.location(), " hand=", shelf.hand_tickets, " box0=", C.box_ids(shelf,false), " box1=", C.box_ids(shelf,true), " packed=", shelf.get("packed"), " leases=", shelf.get("leases"))
		mark("file"); desk._file_shelf_copy(str(ids[0])); await hold(2.0)
		print("NOTICE ", desk.notice.text)
		print("BINDER ", shelf.binder_slots)
	mark("wall"); desk._select_home("Wall frame"); await hold(2.0)
	shelf = service.ticket_shelf()
	for hid in shelf.hand_tickets.duplicate(): service.set_home_hand(str(hid), false, false)
	shelf = service.ticket_shelf()
	var filed: Array = shelf.binder_slots.values()
	print("BINDER2 ", shelf.binder_slots)
	var k := 0
	for fid in shelf.copies.keys():
		if fid in filed or shelf.hand_tickets.has(fid) or k >= 2: continue
		mark("frame_" + str(k)); desk._toggle(str(fid), "frames"); await hold(2.0); k += 1
		print("NOTICE_F ", desk.notice.text)
	shelf = service.ticket_shelf()
	print("FRAMES ", shelf.frames, " NOTICE ", desk.notice.text)
	await hold(1.5)
	return true

func scratch_machine() -> Dictionary:
	var env: Dictionary = app.run_state.current_environment
	return env.get("game_states", {}).get("scratch_tickets", {})

func scrub_rect() -> Rect2:
	var snap: Dictionary = app.game_surface_canvas.current_view_snapshot()
	for h in snap.get("surface_hit_actions", []):
		if typeof(h) == TYPE_DICTIONARY and str(h.get("action")) == "scratch_scrub":
			return h.get("rect", Rect2())
	return Rect2()

func seg_scratch() -> bool:
	if not await prepare("gas_station_casino", "scratch_tickets", "BTH-07-SCRATCHWIN-" + take):
		return false
	app.run_state.bankroll = 400
	app._refresh()
	await hold(1.2)
	mark("buy")
	await act(["scratch_buy"])
	await hold(1.5)
	var m := scratch_machine()
	var pays := []
	for t in m.get("tray_stack", []): pays.append([t.get("type_id"), t.get("payout")])
	print("TRAY ", pays)
	if pays.is_empty() or int(pays[0][1]) <= 0:
		print("LOSER")
		return true
	mark("open_mat")
	await act(["open_inventory_scratch"])
	await hold(2.0)
	var mat = app.ticket_desk.mat
	await hold(0.6)
	var g = app._game_module_for_id("scratch_tickets")
	for k in range(8):
		if not mat.ids.is_empty(): break
		g.advance_line(app.run_state, app.run_state.current_environment, 1.0, true, Time.get_ticks_msec())
		await hold(0.1)
	for w in range(300):
		if not mat.ids.is_empty(): break
		await process_frame
	print("MATIDS ", mat.ids, " vis=", mat.visible)
	if mat.ids.is_empty(): return true
	mark("select")
	mat.select_copy(str(mat.ids[0]))
	await hold(1.5)
	var snap: Dictionary = mat.surface.current_view_snapshot()
	var r := Rect2()
	for h in snap.get("surface_hit_actions", []):
		if typeof(h) == TYPE_DICTIONARY and str(h.get("action")) == "scratch_scrub": r = h.get("rect", Rect2())
	print("RECT ", r)
	if r.size == Vector2.ZERO: return true
	mark("scrub")
	var rows := 7
	var y0 := float(OS.get_environment("Y0")) if OS.get_environment("Y0") != "" else 0.40
	var y1 := float(OS.get_environment("Y1")) if OS.get_environment("Y1") != "" else 0.68
	mat._pointer("scratch_scrub", 0, "begin", r.position + Vector2(6, 6))
	for row in range(rows):
		var y := r.position.y + r.size.y * (y0 + (y1 - y0) * (row + 0.5) / rows)
		for st in range(40):
			var fx := float(st) / 39.0
			if row % 2 == 1: fx = 1.0 - fx
			mat._pointer("scratch_scrub", 0, "move", Vector2(r.position.x + r.size.x * (0.03 + 0.94 * fx), y))
			await process_frame
	mat._pointer("scratch_scrub", 0, "end", r.position + r.size * 0.5)
	mark("scrub_end")
	await hold(4.0)
	print("END bank=", app.run_state.bankroll, " status=", mat.status.text)
	return true

func seg_sweep() -> bool:
	var heat := 55
	var arche := "bar"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--heat="): heat = int(a.trim_prefix("--heat="))
		elif a.begins_with("--env="): arche = a.trim_prefix("--env=")
	answer_talk = false
	if not await prepare(arche, "", "BTH-07-SWEEP-" + take):
		return false
	clear_talk()
	var rs: RunState = app.run_state
	var node := rs.current_world_node_id()
	var town = rs.town_state
	print("NODE ", node, " happen=", town.happenings.map(func(h): return h.get("id")))
	print("OVR ", town.apply_generation_overrides({"happenings": ["police_sweep"]}))
	rs.configure_town_world(rs.world_map, false)
	var sw = town.police_sweep
	print("SW configured=", sw.configured, " segs=", sw.segments.size(), " idx=", sw.segment_index, " act=", sw.action_index, " status=", sw.status())
	if sw.segments.is_empty(): return true
	var si: int = clampi(sw.segment_index, 0, sw.segments.size() - 1)
	sw.segment_index = si
	sw.segments[si]["node_id"] = node
	sw.segments[si]["start_action"] = 0
	sw.segments[si]["end_action"] = sw.action_index + 20
	sw.last_encounter_segment = -1
	sw.last_encounter_node_id = ""
	print("SW2 ", sw.status(), " at=", town.sweep_is_at(node))
	rs.add_suspicion("cap_heat", heat, "behavior", true)
	app._refresh()
	await hold(2.0)
	mark("sweep")
	var res: Dictionary = rs.resolve_current_police_sweep_encounter()
	print("SWEEP ", JSON.stringify(res).left(400))
	app._refresh()
	app.call("_refresh_talk_dock")
	await hold(4.0)
	answer_talk = true
	for k in range(4):
		var nxt: Dictionary = rs.next_pending_talk_event()
		if nxt.is_empty(): break
		var eid := str(nxt.get("event_id", ""))
		var ch: Array = app.talk_dock.call("_choices")
		print("TALK ", eid, " choices=", ch.map(func(c): return str(c.get("label", c.get("text", c.get("id",""))))))
		if ch.is_empty(): break
		mark("answer_%d" % k)
		app.call("_on_talk_dock_choice_requested", eid, str(ch[0].get("id", ch[0].get("choice_id",""))))
		await hold(3.0)
	await hold(2.0)
	print("END heat=", rs.suspicion.get("current", rs.suspicion.size()), " bank=", rs.bankroll)
	return true

# ---------- animatic helpers ----------
func gstate(gid: String = "") -> Dictionary:
	var rs: RunState = app.get("run_state")
	var gs: Dictionary = rs.current_environment.get("game_states", {})
	var k := str(app.get("current_game_state_key"))
	if gs.has(k): return gs[k]
	for key in gs.keys():
		if gid != "" and str(key).begins_with(gid): return gs[key]
	print("GSKEYS cur=", k, " have=", gs.keys())
	return {}

func seg_cards() -> bool:
	for gid in ["blackjack", "baccarat"]:
		if not await prepare(ENV_FOR[gid], gid): continue
		var rs0: RunState = app.get("run_state"); rs0.bankroll = 2000; app._refresh(); await frames(4)
		if gid == "blackjack":
			await act(["blackjack_max_bet"]); await act(["blackjack_deal"])
		else:
			await act(["baccarat_bet"]); await act(["baccarat_deal"])
		await hold(1.0)
		var st := gstate(gid)
		var lr = st.get("last_result", {})
		print("HANDS ", gid, " ", str(st.get("player_hands", st.get("player_cards", ""))).left(300), " dealer=", str(st.get("dealer_cards", st.get("banker_cards",""))).left(200))
		print("KEY ", app.get("current_game_state_key"), " keys=", st.keys().slice(0, 40))
		var shoe: Array = st.get("shoe", [])
		print("SHOE ", gid, " n=", shoe.size(), " first=", shoe.slice(0, 6))
		print("ACTIONS ", gid, " ", surface_actions())
		app.call("back_to_environment")
		await hold(0.3)
	return true

func seg_vpsearch() -> bool:
	if not await prepare("corner_store", "video_poker"): return false
	var st := gstate()
	var rs: RunState = app.get("run_state")
	var mod = app.call("_game_module_for_id", "video_poker")
	print("VPKEY ", st.get("cabinet_key"), " hands=", st.get("hands_played"), " rng=", rs.rng_state, " seed=", rs.seed_text)
	var orig := int(rs.rng_state)
	var t0 := Time.get_ticks_msec()
	var best := []
	for i in range(1, 3000000):
		rs.rng_state = i
		var hand: Array = mod.call("_opening_hand", rs, st)
		var suit := int(hand[0].get("suit", -1)); var ok := true; var ranks := {}
		for c in hand:
			if int(c.get("suit", -2)) != suit: ok = false; break
			ranks[int(c.get("rank", 0))] = true
		if ok:
			var royal := ranks.has(10) and ranks.has(11) and ranks.has(12) and ranks.has(13) and (ranks.has(1) or ranks.has(14))
			if royal:
				print("ROYAL rng_state=", i, " hand=", hand); best.append(i)
				if best.size() >= 2: break
		if i % 200000 == 0: print("PROG ", i, " ms=", Time.get_ticks_msec() - t0)
	rs.rng_state = orig
	return true

func put_front(st: Dictionary, cards: Array) -> void:
	var shoe: Array = st.get("shoe", [])
	for c in cards:
		for i in range(shoe.size()):
			if int(shoe[i].rank) == int(c[0]) and int(shoe[i].suit) == int(c[1]):
				shoe.remove_at(i); break
	var front := []
	for c in cards: front.append({"rank": int(c[0]), "suit": int(c[1]), "deck": 0})
	st["shoe"] = front + shoe

func seg_bj() -> bool:
	if not await prepare("delta_queen", "blackjack"): return false
	var rs: RunState = app.get("run_state"); rs.bankroll = 1500; app._refresh(); await frames(4)
	await act(["blackjack_max_bet"]); await hold(0.6)
	var st := gstate("blackjack")
	put_front(st, [[14,0],[9,1],[13,0],[7,2],[5,0],[6,0]])
	print("FRONT ", st["shoe"].slice(0,4))
	await shot("bet")
	await act(["blackjack_deal"])
	for i in range(8):
		await hold(0.75)
		await shot("deal_%d" % i)
	print("ACTIONS ", surface_actions())
	return true

var mods := {}
func install_mods() -> void:
	var library = app.get("library")
	var cache: Dictionary = app.get("game_module_cache")
	for gid in mods.keys():
		var m = load(mods[gid]).new()
		m.setup(library.game(gid), library)
		cache[gid] = m
		print("MOD ", gid)

var snapping := false
var snap_n := 0
func snap_loop(prefix: String, every: float) -> void:
	snapping = true
	while snapping:
		await hold(every)
		if not snapping: break
		await process_frame
		var img := root.get_texture().get_image()
		img.save_jpg("%s/%s_%03d.jpg" % [shot_dir, prefix, snap_n], 0.92)
		snap_n += 1

func hits_for(action: String) -> Array:
	var c = app.get("game_surface_canvas")
	var snap: Dictionary = c.call("current_view_snapshot")
	var out := []
	for h in snap.get("surface_hit_actions", []):
		if typeof(h) == TYPE_DICTIONARY and str(h.get("action","")) == action: out.append(h)
	return out

func seg_roul() -> bool:
	mods = {"roulette": "/home/user/capwork/mods/roulette_cap.gd"}
	app.start_foundation_run("BTH-07-CAPTURE", {}, false)
	await frames(8)
	install_mods()
	if not await prepare("kitty_cat_lounge", "roulette"): return false
	var cache: Dictionary = app.get("game_module_cache")
	print("CACHED ", cache["roulette"].get_script().resource_path)
	var rs: RunState = app.get("run_state"); rs.bankroll = 1500; app._refresh(); await frames(4)
	var hs := hits_for("roulette_bet")
	print("NBET ", hs.size())
	for h in hs.slice(0, 50): print("BET ", JSON.stringify(h).left(240))
	print("CHIP ", JSON.stringify(hits_for("roulette_chip")).left(600))
	return true

func seg_roul2() -> bool:
	mods = {"roulette": "/home/user/capwork/mods/roulette_cap.gd"}
	app.start_foundation_run("BTH-07-CAPTURE", {}, false)
	await frames(8)
	install_mods()
	if not await prepare("kitty_cat_lounge", "roulette"): return false
	var cache: Dictionary = app.get("game_module_cache")
	cache["roulette"].get_script().set("target", "17")
	var rs: RunState = app.get("run_state"); rs.bankroll = 1500; app._refresh(); await frames(4)
	await act(["roulette_chip:3"]); await hold(0.3)
	for i in range(3):
		await act(["roulette_bet:18"]); await hold(0.35)

	await shot("bets")
	snap_n = 0
	clear_talk()
	var ui: Dictionary = app.get("game_surface_ui_state")
	print("UIBETS ", JSON.stringify(ui.get("roulette_bets", "none")).left(300), " keys=", ui.keys())
	snap_loop("roul", 0.5)
	await act(["roulette_spin"])
	await hold(0.1)
	print("UIBETS2 ", JSON.stringify(app.get("game_surface_ui_state").get("locked_bets", "none")).left(300))
	for k in range(8):
		await hold(2.0)
		print("T ", k, " bank=", rs.bankroll, " lr=", str(gstate("roulette").get("last_result", {}).get("message","")).left(120))
	snapping = false
	print("RESULT ", JSON.stringify(gstate("roulette").get("last_result", {})).left(400))
	print("BANK ", rs.bankroll)
	return true


func seg_bjpeek() -> bool:
	mods = {"blackjack": "/home/user/capwork/mods/blackjack_cap.gd"}
	app.start_foundation_run("BTH-07-PEEK-" + take, {}, false)
	await frames(8)
	install_mods()
	if not await prepare("delta_queen", "blackjack"): return false
	app.game_module_cache["blackjack"].get_script().set("force_watch", true)
	var rs: RunState = app.get("run_state"); rs.bankroll = 1500; app._refresh(); await frames(4)
	await act(["blackjack_max_bet"]); await hold(0.6)
	var st := gstate("blackjack")
	put_front(st, [[7,2],[10,1],[9,3],[6,0],[5,0],[8,0]])
	await act(["blackjack_deal"])
	await hold(3.0)
	await shot("dealt")
	print("ACTIONS ", surface_actions())
	await act(["blackjack_peek"])
	for i in range(6):
		await hold(0.6)
		await shot("peek_%d" % i)
	print("ACTIONS2 ", surface_actions(), " heat=", rs.suspicion_level())
	await act(["blackjack_stand"])
	for i in range(8):
		await hold(0.75)
		await shot("after_%d" % i)
	print("END bank=", rs.bankroll, " heat=", rs.suspicion_level())
	return true

func seg_vp() -> bool:
	mods = {"video_poker": "/home/user/capwork/mods/video_poker_cap.gd"}
	app.start_foundation_run("BTH-07-VP-" + take, {}, false)
	await frames(8)
	install_mods()
	if not await prepare("corner_store", "video_poker"): return false
	app.game_module_cache["video_poker"].get_script().set("front", [{"rank":14,"suit":0},{"rank":13,"suit":0},{"rank":11,"suit":0},{"rank":10,"suit":0},{"rank":3,"suit":3},{"rank":12,"suit":0}])
	var rs: RunState = app.get("run_state"); rs.bankroll = 400; app._refresh(); await frames(4)
	clear_talk()
	await act(["video_poker_bet_max"]); await hold(0.8)
	await shot("bet")
	await act(["video_poker_deal"]); await hold(2.5)
	await shot("dealt")
	print("ACTIONS ", surface_actions())
	for i in range(4):
		await act(["video_poker_hold:%d" % i]); await hold(0.35)
	await hold(0.6)
	await shot("held")
	app.game_module_cache["video_poker"].get_script().set("draw_only", [{"rank":12,"suit":0}])
	await act(["video_poker_draw"])
	for i in range(8):
		await hold(0.6)
		await shot("draw_%d" % i)
	print("END bank=", rs.bankroll, " actions=", surface_actions())
	return true

func seg_bac() -> bool:
	if not await prepare(ENV_FOR["baccarat"], "baccarat", "BTH-07-BAC-" + take): return false
	var rs: RunState = app.get("run_state"); rs.bankroll = 1500; rs.grand_casino_chips = 2000
	app.set("selected_stake", 50); app._refresh(); await hold(1.0)
	clear_talk()
	dump_hits("start")
	await act(["baccarat_chip:5"]); await hold(0.5)
	await act(["baccarat_bet:0"]); await hold(0.5)
	var st := gstate("baccarat")
	print("SHOE ", (st.get("shoe", []) as Array).size(), " keys=", st.keys().slice(0, 30))
	if (st.get("shoe", []) as Array).size() >= 12:
		put_front(st, [[4,0],[13,1],[5,2],[12,3],[3,1],[2,1]])
	await shot("bet")
	await act(["baccarat_deal"])
	for i in range(14):
		clear_talk()
		await hold(0.6)
		await shot("deal_%02d" % i)
		var av := surface_actions()
		if i % 3 == 2: print("AV ", av)
	print("END bank=", rs.bankroll, " last=", str(st.get("last_result", {})).left(300))
	return true

func seg_rooms() -> bool:
	quiet_room = true
	for arche in ["apartment", "corner_store", "gas_station_casino", "bar", "kitty_cat_lounge", "delta_queen", "grand_casino", "grand_casino_cage"]:
		if not await prepare(arche, "", "BTH-07-ROOMS"): print("FAIL ", arche); continue
		clear_talk()
		await hold(1.6)
		clear_talk()
		await hold(0.3)
		await shot(arche)
	return true

func seg_shove() -> bool:
	mods = {"coin_pusher": "/home/user/capwork/mods/coin_pusher_cap.gd"}
	answer_talk = false
	clock_minutes = 540
	app.start_foundation_run("BTH-07-SHOVE-" + take, {}, false)
	await frames(8)
	install_mods()
	if not await prepare("kitty_cat_lounge", "coin_pusher", "BTH-07-COIN-" + take): return false
	app.game_module_cache["coin_pusher"].get_script().set("keep_tolerance", true)
	var run_state: RunState = app.get("run_state")
	run_state.bankroll = 400
	app._refresh()
	await hold(1.0)
	for i in range(14):
		clear_talk(); await act(["coin_pusher_drop_charge"]); await hold(0.7)
	print("DROPS bank=", bankroll())
	await hold(2.0)
	print("AFTER_DROPS bank=", bankroll(), " avail=", surface_actions())
	await act(["coin_pusher_force_shove"]); await frames(6)
	await act(["coin_pusher_direction_front"]); await frames(6)
	for k in range(5):
		clear_talk(); mark("nudge_%d" % k)
		await act(["coin_pusher_nudge"]); await hold(2.2)
		var mm := gstate("coin_pusher")
		print("NUDGE ", k, " bank=", bankroll(), " heat=", run_state.suspicion_level(), " tray=", str(mm.get("tray", mm.get("collect_tray", "?"))).left(120), " tol=", mm.get("alarm_tolerance_remaining"))
	await act(["coin_pusher_collect"]); await hold(2.0)
	print("END bank=", bankroll(), " heat=", run_state.suspicion_level())
	return true

func seg_travel() -> bool:
	var want := "bar"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--to="): want = a.trim_prefix("--to=")
	app.start_foundation_run("BTH-07-TRAVEL-" + take, {}, false)
	await frames(8)
	var rs: RunState = app.run_state
	rs.bankroll = 300
	app._refresh(); await hold(1.0)
	clear_talk()
	print("ENV ", rs.current_environment.get("archetype_id"))
	var snap: Dictionary = app._world_map_snapshot()
	var ids: Array = app._world_map_node_ids(snap)
	var pick := ""
	for id in ids:
		var ch: Dictionary = app._travel_choice(str(id))
		var meta: Dictionary = load("res://scripts/core/world_map.gd").node_metadata_by_id(rs.world_map, str(id))
		print("NODE ", id, " arche=", meta.get("archetype_id"), " method=", ch.get("travel_method_kind"), " en=", ch.get("enabled"), " local=", ch.get("local_door"), ch.get("local_casino_room"))
		if bool(ch.get("enabled", false)) and str(ch.get("travel_method_kind","")) in ["bus","walk","taxi"] and not bool(ch.get("local_door", false)):
			if pick == "" or str(meta.get("archetype_id","")) == want: pick = str(id)
	print("PICK ", pick)
	if pick == "": return false
	app.open_world_map()
	await hold(1.5)
	await shot("map")
	app.set("selected_world_map_node_id", pick)
	app._refresh_world_map_overlay()
	await hold(1.0)
	await shot("map_sel")
	if take.begins_with("c"): print("CONFIRM ", app.confirm_world_map_travel())
	else: app._queue_player_map_travel()
	for i in range(14 * FPS):
		await process_frame
		if i % 120 == 0: print("T ", i / 60, " screen=", app.get("current_screen"), " env=", rs.current_environment.get("archetype_id"))
	return true


# ---------- walkthrough segments ----------
func seg_win() -> bool:
	app.start_foundation_run("BTH-07-WIN-" + take, {"mode":"standard","modifiers":{"meta_collection_enabled": true}}, true)
	await frames(8)
	var run: RunState = app.run_state
	print("META_ENABLED ", run.meta_collection_enabled_for_run())
	run.run_status = RunState.RUN_STATUS_ENDED
	run.narrative_flags["demo_victory"] = true
	run.narrative_flags["demo_victory_route"] = RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID
	app._route_ended_run_if_needed({"message": ""})
	await hold(2.0)
	await shot("w0")
	var vc = app.victory_checkout
	print("VC visible=", vc.visible, " phase=", vc.get("phase"))
	print("PENDING ", run.pending_bag_markers())
	for i in range(8):
		await hold(1.5)
		await shot("w%d" % (i+1))
	return true

func wait_phase(vc, ph, secs: float) -> void:
	for i in range(int(secs * FPS)):
		if vc.phase == ph: return
		await process_frame

func seg_claim() -> bool:
	app.start_foundation_run("BTH-07-WIN-" + take, {"mode":"standard","modifiers":{"meta_collection_enabled": true}}, true)
	await frames(8)
	var run: RunState = app.run_state
	run.run_status = RunState.RUN_STATUS_ENDED
	run.narrative_flags["demo_victory"] = true
	run.narrative_flags["demo_victory_route"] = RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID
	mark("victory")
	app._route_ended_run_if_needed({"message": ""})
	var vc = app.victory_checkout
	await wait_phase(vc, vc.Phase.CHOOSE, 8.0)
	mark("choose_shown")
	await hold(2.5)
	var idx := 0
	for i in range(vc.stock.size()):
		print("STOCK ", i, " ", vc.stock[i].title)
		if str(vc.stock[i].title).to_lower().contains("pack") or str(vc.stock[i].title).to_lower().contains("box") or str(vc.stock[i].title).to_lower().contains("bundle"): idx = i
	mark("pick")
	vc._activate("card/%d" % idx)
	await hold(2.0)
	mark("seal")
	vc._activate("seal")
	await wait_phase(vc, vc.Phase.SEAL, 6.0)
	await hold(1.6)
	if vc.phase == vc.Phase.SEAL: vc._activate("")
	await wait_phase(vc, vc.Phase.RECEIPT, 4.0)
	mark("receipt")
	await hold(2.5)
	vc._activate("tear")
	mark("tear")
	await hold(3.0)
	return true

func home_desk() -> void:
	app.open_meta_home()
	await hold(1.0)
	app.ticket_desk.open()
	await hold(0.5)

func binder():
	return app.ticket_desk.rows.get_child(0)

func seg_tour() -> bool:
	print("SETS ", Collection_keys())
	app.open_meta_home()
	await hold(2.0)
	mark("desk")
	app.ticket_desk.open()
	await hold(2.5)
	mark("binders")
	app.ticket_desk._select_home("Master binders")
	await hold(2.5)
	for s in Collection_keys():
		mark("set_" + s)
		binder()._choose_set(s)
		await hold(2.0)
	mark("foil")
	binder()._choose_finish(true)
	await hold(2.0)
	mark("album")
	app.ticket_desk._select_home("Collection album")
	await hold(3.0)
	return true

func Collection_keys() -> Array:
	return preload("res://scripts/core/scratch_pack_series.gd").SETS.keys()

func open_everything(service) -> int:
	var n := 0
	for loop in range(60):
		var bags: Array = service.unopened_bags()
		if bags.is_empty(): break
		var r: Dictionary = service.open_bag(int(bags[0].instance_id))
		if not r.get("ok", false): print("OPENFAIL ", r.get("message","")); break
		n += 1
	service.save()
	var shelf = service.ticket_shelf()
	for hid in shelf.hand_tickets.duplicate(): service.set_home_hand(str(hid), false, false)
	return n

func file_all() -> int:
	var service = app.meta_collection_service
	var shelf = service.ticket_shelf()
	var n := 0
	for id in shelf.copies.keys():
		if id in shelf.binder_slots.values(): continue
		app.ticket_desk._file_shelf_copy(str(id))
		n += 1
	return n

func file_direct(service) -> int:
	const C := preload("res://scripts/core/scratch_ticket_collection.gd")
	const T := preload("res://scripts/core/scratch_ticket_trade.gd")
	var shelf = service.ticket_shelf()
	var n := 0
	for id in shelf.copies.keys():
		var copy: Dictionary = shelf.copies[id]
		var slot = T.variant_key(copy)
		if shelf.binder_slots.has(slot): continue
		service.change_binder_slot(C.set_for_print(copy), copy.get("edition","Original"), copy.get("foil",false), copy.type_id, id, false)
		n += 1
	service.save()
	return n

func seg_fill() -> bool:
	var service = app.meta_collection_service
	var s := series
	app.open_meta_home()
	await hold(1.0)
	app.ticket_desk.open()
	await hold(0.5)
	app.ticket_desk._select_home("Master binders")
	await hold(1.0)
	binder()._choose_set(s)
	mark("empty")
	await hold(3.0)
	for stage in range(4):
		for b in range(stage + 1):
			service.grant_developer_booster(s)
		print("OPENED ", open_everything(service))
		print("FILED ", file_direct(service))
		mark("cut_%d" % stage)
		app.ticket_desk.refresh()
		await frames(2)
		binder()._choose_set(s)
		mark("show_%d" % stage)
		await hold(3.0)
	if binder().has_method("_choose_finish"):
		binder()._choose_finish(true)
		mark("foil")
		await hold(3.0)
	return true

func seg_market() -> bool:
	app.start_foundation_run("BTH-07-MKT-" + take, {}, false)
	await frames(8)
	app.continuous_environment_clock_enabled = false
	var run: RunState = app.run_state
	run.bankroll = 300
	run.advance_game_clock_minutes(437)
	var club := EnvironmentInstance.from_archetype(app.library.environment_archetype("small_underground_casino"), 0, run.create_rng("club"), app.library, run.challenge_config)
	run.set_environment(club.to_dict())
	run.narrative_flags["vince_gas_phase"] = posmod(run.game_clock_minutes + 90, 180)
	run.bankroll = 2000
	app.back_to_environment()
	app._refresh()
	await hold(1.5)
	mark("open_table")
	var desk = app.ticket_desk
	desk.open_table()
	await hold(3.0)
	var fixture = desk.table_view
	if fixture == null or not desk.table_open(): print("NO TABLE"); return false
	var glass: Array = fixture.glass
	print("GLASS ", glass.map(func(g): return [g.id, g.get("label"), g.get("side")]))
	var target: Dictionary = glass.back()
	for g in glass:
		if str(g.id).ends_with("/neon/booster"): target = g
	mark("select")
	desk._table_touch("select", target.id)
	await hold(1.0)
	for m in range(10):
		run.advance_game_clock_minutes(5); desk.tick_market(run); await hold(0.35)
	await hold(1.0)
	mark("talk")
	desk._start_table_talk(target.id, str(target.get("side","Ask")), "item")
	await hold(2.0)
	var dock = app.get("talk_dock")
	var ch: Array = dock.call("_choices")
	var pick := ""
	for c in ch:
		var cid := str(c.get("id", c.get("choice_id","")))
		print("CHOICE ", cid, " | ", c.get("label",""))
		if cid.begins_with("trade/"): pick = cid
	if pick == "": return true
	mark("buy")
	app.call("_on_talk_dock_choice_requested", "vince_swap_offer", pick)
	await hold(2.5)
	for c in dock.call("_choices"): print("CHOICE2 ", c.get("id", c.get("choice_id","")), " | ", c.get("label",""))
	print("BANK ", run.bankroll, " OWNED ", Trade_owned(run).keys())
	await hold(1.0)
	mark("wallet")
	desk._table_touch("wallet", "")
	await hold(2.0)
	print("ITEMS ", desk.table_items.keys())
	var sell_id := ""
	for k in desk.table_items.keys():
		if desk.table_items[k].get("side","") != "Ask" and desk.table_items[k].get("side","") != "Box": sell_id = str(k)
	print("SELL_ID ", sell_id, " ", desk.table_items.get(sell_id, {}).get("side",""))
	if sell_id != "":
		mark("sell_select")
		desk._table_touch("select", sell_id)
		await hold(2.0)
		desk._start_table_talk(sell_id, str(desk.table_items[sell_id].side), "item")
		await hold(2.0)
		var sp := ""
		for c in dock.call("_choices"):
			var cid := str(c.get("id", c.get("choice_id","")))
			print("SCHOICE ", cid, " | ", c.get("label",""))
			if cid.begins_with("trade/"): sp = cid
		if sp != "":
			mark("sell")
			app.call("_on_talk_dock_choice_requested", "vince_swap_offer", sp)
			await hold(3.0)
	print("BANK2 ", run.bankroll)
	return true

func Trade_owned(run) -> Dictionary:
	return preload("res://scripts/core/scratch_ticket_trade.gd").owned(run)

func seg_sal() -> bool:
	var service = app.meta_collection_service
	var pawn: String = app._meta_pawn_location_id()
	print("PAWN ", pawn, " ", app._enter_meta_location(pawn))
	await hold(2.0)
	await shot("pawn")
	print("LOC ", app.ticket_desk.location())
	app.ticket_desk.open_sal_shop("sal_ticket_machine")
	await hold(3.0)
	await shot("machine")
	app.ticket_desk.open_sal_shop("sal_trade_table")
	await hold(3.0)
	await shot("table")
	return true

func talk_choices() -> Array:
	var dock = app.get("talk_dock")
	var out := []
	for c in dock.call("_choices"):
		out.append([str(c.get("id", c.get("choice_id",""))), str(c.get("label",""))])
	print("CHOICES ", out)
	return out

func pick(prefix: String) -> bool:
	for c in talk_choices():
		if c[0].begins_with(prefix):
			mark("pick_" + prefix.replace("/","_"))
			app.call("_on_talk_dock_choice_requested", "vince_swap_offer", c[0])
			return true
	print("NO CHOICE ", prefix)
	return false

func seg_trade() -> bool:
	app.start_foundation_run("BTH-07-TRD-" + take, {}, false)
	await frames(8)
	app.continuous_environment_clock_enabled = false
	var run: RunState = app.run_state
	run.advance_game_clock_minutes(437)
	var club := EnvironmentInstance.from_archetype(app.library.environment_archetype("small_underground_casino"), 0, run.create_rng("club"), app.library, run.challenge_config)
	run.set_environment(club.to_dict())
	run.narrative_flags["vince_gas_phase"] = posmod(run.game_clock_minutes + 90, 180)
	run.bankroll = 2000
	app.back_to_environment()
	app._refresh()
	await hold(1.0)
	var desk = app.ticket_desk
	mark("open_table")
	desk.open_table()
	await hold(3.5)
	var fixture = desk.table_view
	if fixture == null or not desk.table_open(): print("NO TABLE"); return false
	var glass: Array = fixture.glass
	print("GLASS ", glass.map(func(g): return [g.id, g.get("label"), g.get("side")]))
	# market moves
	mark("index_moves")
	for m in range(12):
		run.advance_game_clock_minutes(5); desk.tick_market(run); await hold(0.3)
	# who is buying
	mark("buyers")
	desk._table_touch("talk", "")
	await hold(1.8)
	if pick("buyers"):
		await hold(3.2)
	pick("leave")
	await hold(0.8)
	# browse sealed stock across series
	var browse := []
	for suffix in ["/roadside/bundle", "/neon/booster", "/sunday/pack"]:
		for g in glass:
			if str(g.id).ends_with(suffix): browse.append(g)
	for g in browse:
		mark("browse")
		desk._table_touch("select", g.id)
		await hold(1.6)
		for m in range(4):
			run.advance_game_clock_minutes(5); desk.tick_market(run); await hold(0.25)
		desk.step_back()
		await hold(0.8)
	# haggle for a single ticket
	var single: Dictionary = {}
	for g in glass:
		if str(g.get("side","")) == "Ask": single = g
	if single.is_empty(): return true
	if desk.inspection.visible: desk.step_back(); await hold(0.4)
	mark("single")
	desk._table_touch("select", single.id)
	await hold(1.8)
	desk._start_table_talk(single.id, "Ask", "item")
	await hold(2.2)
	if not pick("haggle"): return true
	await hold(2.4)
	if not pick("modest"): pick("bold")
	await hold(2.6)
	if not pick("deal/"): pick("trade/")
	await hold(2.6)
	talk_choices()
	pick("leave")
	await hold(1.0)
	print("BANK ", run.bankroll)
	# sell it to another buyer
	if desk.inspection.visible: desk.step_back(); await hold(0.6)
	mark("wallet")
	desk._table_touch("wallet", "")
	await hold(2.0)
	var sell_id := ""
	for k in desk.table_items.keys():
		if str(desk.table_items[k].get("side","")) == "Vince": sell_id = str(k)
	print("SELL_ID ", sell_id)
	if sell_id == "": return true
	if desk.inspection.visible: desk.step_back(); await hold(0.4)
	desk._table_touch("select", sell_id)
	await hold(1.8)
	desk._start_table_talk(sell_id, "Vince", "item")
	await hold(2.4)
	if pick("haggle"):
		await hold(2.4)
		if not pick("bold"): pick("modest")
		await hold(2.6)
		pick("deal/")
	else:
		pick("trade/")
	await hold(2.8)
	talk_choices()
	pick("leave")
	await hold(1.5)
	print("BANK2 ", run.bankroll)
	return true

# ---- art cutouts: render sealed products and tickets on a transparent canvas
const WrapperArt := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const TicketArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
var art_dir := "/home/user/cap/art"

func find_script_node(n: Node, suffix: String) -> Node:
	var s = n.get_script()
	if s != null and str(s.resource_path).ends_with(suffix) and n.get("style") != null: return n
	for c in n.get_children():
		var r := find_script_node(c, suffix)
		if r != null: return r
	return null

func paint(name: String, size: Vector2i, fn: Callable) -> void:
	var vp := SubViewport.new()
	vp.size = size; vp.transparent_bg = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c := Control.new(); c.size = Vector2(size)
	c.theme = app.theme if app.get("theme") else null
	c.draw.connect(func(): fn.call(c))
	vp.add_child(c); root.add_child(vp)
	await frames(4)
	DirAccess.make_dir_recursive_absolute(art_dir)
	var img := vp.get_texture().get_image()
	img.save_png("%s/%s.png" % [art_dir, name])
	print("ART ", name, " ", size)
	vp.queue_free()

func seg_art() -> bool:
	app.open_meta_home()
	await hold(1.0)
	var service = app.meta_collection_service
	grant(service)
	var box_id := int(service.unopened_bags().back().instance_id)
	app._refresh(); await hold(0.3)
	app.ticket_desk.open(); await hold(0.2); app.ticket_desk.hide()
	app.ticket_desk._open_product(box_id)
	await hold(1.0)
	var mat = app.ticket_desk.mat
	var sl = mat.seal
	var tries := 0
	while (sl.style == null or not sl.visible) and tries < 20:
		await hold(0.3); tries += 1
	if sl.style == null: print("NO SEAL"); return false
	print("STYLE ", sl.style.seam)
	var count := int(WrapperArt.ItemArt.Styles.Paper.PRODUCTS.get(sl.bag.product,{}).get("packs",0))
	var ext := Vector2(1600, 1600)
	var frame: Rect2 = WrapperArt.frame_for(ext, sl.style)
	await paint("%s_%s_sealed" % [product, series], Vector2i(ext), func(c):
		WrapperArt.draw(c, sl.style, frame, 0.0, 0.0, sl.bag, count, true, 0, 2))
	await paint("%s_%s_opened" % [product, series], Vector2i(ext), func(c):
		WrapperArt.draw(c, sl.style, frame, 1.0, 0.0, sl.bag, count, true, 0, 2))
	await paint("%s_%s_empty" % [product, series], Vector2i(ext), func(c):
		WrapperArt.draw(c, sl.style, frame, 1.0, 0.0, sl.bag, 0, true, 0, 2))
	await paint("%s_%s_retreat" % [product, series], Vector2i(ext), func(c):
		WrapperArt.draw(c, sl.style, frame, 1.0, 1.0, sl.bag, count, true, 0, 2))
	await paint("%s_%s_side1" % [product, series], Vector2i(ext), func(c):
		WrapperArt.draw(c, sl.style, frame, 1.0, 0.0, sl.bag, count, true, 1, 2))
	var op = mat.opening
	await run_mat(mat, 40, 0.3, 2)
	await hold(0.5)
	print("REWARDS ", art_rewards.size())
	var k := 0
	for pd: Dictionary in art_rewards:
		if pd.has("icon") or pd.get("inner_pack", false): continue
		var a := Rect2(Vector2(40,40), Vector2(1520,1520))
		await paint("%s_%s_ticket%d" % [product, series, k], Vector2i(1600,1600), func(c): TicketArt.draw(c, pd, a, false, true))
		print("TICKET ", k, " ", pd.get("title",""), " ", pd.get("detail",""))
		k += 1
	return true

func scrub_ticket(mat, id: String, tag: String) -> void:
	mat.select_copy(id)
	await hold(1.2)
	var snap: Dictionary = mat.surface.current_view_snapshot()
	var r := Rect2()
	for h in snap.get("surface_hit_actions", []):
		if typeof(h) == TYPE_DICTIONARY and str(h.get("action")) == "scratch_scrub": r = h.get("rect", Rect2())
	if r.size == Vector2.ZERO: print("NORECT ", id); return
	mat._pointer("scratch_scrub", 0, "begin", r.position + Vector2(6, 6))
	var rows := 12
	for row in range(rows):
		var y := r.position.y + r.size.y * (0.04 + 0.92 * (row + 0.5) / rows)
		for st in range(30):
			var fx := float(st) / 29.0
			if row % 2 == 1: fx = 1.0 - fx
			mat._pointer("scratch_scrub", 0, "move", Vector2(r.position.x + r.size.x * (0.03 + 0.94 * fx), y))
			await process_frame
		if row >= 9: await shot(tag + "_r%d" % row)
	mat._pointer("scratch_scrub", 0, "end", r.position + r.size * 0.5)
	await process_frame
	await shot(tag + "_e0")
	await hold(0.4)
	await shot(tag + "_e1")
	await hold(0.8)
	await shot(tag + "_e2")
	await hold(2.0)
	print("SCRATCHED ", tag, " bank=", app.run_state.bankroll, " status=", mat.status.text)

func seg_scratch3() -> bool:
	shot_dir = "/home/user/cap/art/scr3"
	DirAccess.make_dir_recursive_absolute(shot_dir)
	if not await prepare("gas_station_casino", "scratch_tickets", "BTH-07-SCRATCHWIN-" + take):
		return false
	app.run_state.bankroll = 400
	app._refresh()
	await hold(1.0)
	var c = app.get("game_surface_canvas")
	var snap0: Dictionary = c.call("current_view_snapshot")
	var idx := []
	for h in snap0.get("surface_hit_actions", []):
		if typeof(h) == TYPE_DICTIONARY and str(h.get("action","")) == "scratch_buy": idx.append(int(h.get("index",0)))
	print("BUY_IDX ", idx)
	await act(["scratch_buy:%s" % OS.get_environment("BUYIDX") if OS.get_environment("BUYIDX") != "" else "scratch_buy:200"])
	await hold(2.0)
	var m := scratch_machine()
	var pays := []
	for t in m.get("tray_stack", []): pays.append([t.get("type_id"), t.get("payout")])
	print("TRAY ", pays)
	await act(["open_inventory_scratch"])
	await hold(2.0)
	var mat = app.ticket_desk.mat
	var g = app._game_module_for_id("scratch_tickets")
	for k in range(12):
		g.advance_line(app.run_state, app.run_state.current_environment, 1.0, true, Time.get_ticks_msec())
		await hold(0.1)
	for w in range(300):
		if mat.ids.size() >= 2: break
		await process_frame
	print("MATIDS ", mat.ids)
	var ids: Array = mat.ids.duplicate()
	var n := 0
	for id in ids:
		await scrub_ticket(mat, str(id), "t%d" % n)
		n += 1
	await hold(1.0)
	await shot("all")
	return true

func buy_hits() -> Array:
	var c = app.get("game_surface_canvas")
	var snap: Dictionary = c.call("current_view_snapshot")
	var out := []
	for h in snap.get("surface_hit_actions", []):
		if typeof(h) == TYPE_DICTIONARY and str(h.get("action","")).begins_with("scratch"):
			out.append([h.get("action"), h.get("index"), h.get("label", h.get("tooltip", "")), h.get("rect", Rect2())])
	return out

func has_buy() -> bool:
	for h in buy_hits():
		if str(h[0]) == "scratch_buy": return true
	return false

func checkout_wait(label: String) -> void:
	for k in range(60):
		if "scratch_collect_tray" in surface_actions():
			await hold(0.6)
			mark("collect_" + label)
			await act(["scratch_collect_tray"])
			await hold(0.7); app._refresh(); await hold(0.7)
			break
		var mm := scratch_machine()
		if k == 0: print("CHECKOUT_SECONDS ", mm.get("checkout_seconds"), " line=", mm.get("line"))
		if k == 5 and float(mm.get("checkout_seconds", 0.0)) > 1.0: mm["checkout_seconds"] = 1.0
		var g = app._game_module_for_id("scratch_tickets")
		g.advance_line(app.run_state, app.run_state.current_environment, 0.2, true, Time.get_ticks_msec())
		if k % 3 == 2: app._refresh()
		await hold(0.2)
	var m := scratch_machine()
	var tr := []
	for t in m.get("tray_stack", []): tr.append(t.get("type_id"))
	print("CHECKOUT ", label, " buy=", has_buy(), " tray=", tr)

func t_now() -> float:
	return Time.get_ticks_msec() / 1000.0

func do_restock() -> void:
	var VT = load("res://scripts/core/scratch_vendor_terms.gd")
	var run: RunState = app.run_state
	var m := scratch_machine()
	var b := int(m.get("next_restock_absolute_minute", run.game_clock_minutes + 60))
	for i in range(30):
		if VT.delivery(run, b): break
		b += 180
	run.narrative_flags["vince_gas_finished"] = b
	run.narrative_flags["vince_gas_back_at"] = b + 1000
	print("RESTOCK_AT ", b, " now ", run.game_clock_minutes)
	mark("restock")
	run.game_clock_minutes = b
	app._refresh()
	await hold(0.2)
	m = scratch_machine()
	print("RESTOCKED ", m.get("last_delivery"), " slots=", m.get("restock_slots"), " started=", m.get("restock_started_msec", -1))

func scrub_movie(mat, id: String, tag: String) -> void:
	mat.select_copy(id)
	await hold(1.4)
	var snap: Dictionary = mat.surface.current_view_snapshot()
	var r := Rect2()
	for h in snap.get("surface_hit_actions", []):
		if typeof(h) == TYPE_DICTIONARY and str(h.get("action")) == "scratch_scrub": r = h.get("rect", Rect2())
	if r.size == Vector2.ZERO: print("NORECT ", id); return
	mark("scrub_" + tag)
	mat._pointer("scratch_scrub", 0, "begin", r.position + Vector2(6, 6))
	var rows := 14 if r.size.y > r.size.x * 0.8 else 10
	for row in range(rows):
		var y := r.position.y + r.size.y * (0.03 + 0.94 * (row + 0.5) / rows)
		for st in range(26):
			var fx := float(st) / 25.0
			if row % 2 == 1: fx = 1.0 - fx
			mat._pointer("scratch_scrub", 0, "move", Vector2(r.position.x + r.size.x * (0.03 + 0.94 * fx), y))
			await process_frame
		if row == rows - 2: await shot("scr_" + tag)
	mat._pointer("scratch_scrub", 0, "end", r.position + r.size * 0.5)
	mark("scrub_end_" + tag)
	await hold(2.6)
	print("SCRATCHED ", tag, " status=", mat.status.text)

func seg_vend() -> bool:
	shot_dir = "/home/user/cap/art/vend"
	DirAccess.make_dir_recursive_absolute(shot_dir)
	if not await prepare("gas_station_casino", "scratch_tickets", "BTH-07-SCRATCHWIN-" + take):
		return false
	app.run_state.bankroll = 400
	app._refresh()
	await hold(1.8)
	mark("buy1")
	await act(["scratch_buy:%s" % OS.get_environment("BUY1") if OS.get_environment("BUY1") != "" else "scratch_buy:5"])
	await hold(3.0)
	await shot("after_buy1")
	var g1 = app._game_module_for_id("scratch_tickets")
	for k in range(30):
		var m1 := scratch_machine()
		if float(m1.get("checkout_seconds", 0.0)) <= 0.001: break
		if k == 5 and float(m1.get("checkout_seconds", 0.0)) > 1.0: m1["checkout_seconds"] = 1.0
		g1.advance_line(app.run_state, app.run_state.current_environment, 0.2, true, Time.get_ticks_msec())
		await hold(0.2)
	app._refresh()
	await hold(1.5)
	await do_restock()
	await hold(4.0)
	await shot("after_restock")
	await checkout_wait("1")
	await hold(1.0)
	print("TURNS ", app.run_state.current_environment.get("turns", "none"))
	app.run_state.current_environment["turns"] = 0
	mark("buy2")
	await act(["scratch_buy:%s" % OS.get_environment("BUY2") if OS.get_environment("BUY2") != "" else "scratch_buy:0"])
	await hold(2.5)
	var g0 = app._game_module_for_id("scratch_tickets")
	for k in range(40):
		var mm := scratch_machine()
		if float(mm.get("checkout_seconds", 0.0)) <= 0.001 and not mm.get("tray_stack", []).is_empty(): break
		g0.advance_line(app.run_state, app.run_state.current_environment, 0.2, true, Time.get_ticks_msec())
		await hold(0.2)
	app._refresh()
	await hold(1.0)
	print("TRAY_READY ", surface_actions())
	var b3 := OS.get_environment("BUY3")
	if b3 != "":
		mark("buy3")
		await act(["scratch_buy:%s" % b3])
		await hold(3.0)
		await checkout_wait("3")
	var Tr = load("res://scripts/core/scratch_ticket_trade.gd") if ResourceLoader.exists("res://scripts/core/scratch_ticket_trade.gd") else null
	var mq := scratch_machine()
	print("PREOPEN wallet=", (Tr.wallet_tickets(app.run_state).keys() if Tr else "?"), " tray=", mq.get("tray_stack", []).size(), " active=", not mq.get("active_ticket", {}).is_empty(), " keys=", mq.keys())
	await hold(8.0)
	print("GUARDS rourke=", app._rourke_call_captures_room_input(), " travel=", app.travel_transition_active, app.travel_presentation_active, " event=", app._event_choice_popup_is_visible(), " settle=", app.game_exit_settle_active, " term=", app.terminal_game_result_presentation.is_empty())
	await shot("preopen")
	mark("open_mat")
	await act(["open_inventory_scratch"])
	for k in range(40):
		await hold(0.5)
		if app.ticket_desk.mat != null and app.ticket_desk.mat.visible: break
	print("MATVIS k=", app.ticket_desk.mat != null and app.ticket_desk.mat.visible, " screen=", app.current_screen)
	var mat = app.ticket_desk.mat
	if mat == null: print("NOMAT ", surface_actions()); return false
	var g = app._game_module_for_id("scratch_tickets")
	for k in range(12):
		if mat.ids.size() >= (3 if b3 != "" else 2): break
		g.advance_line(app.run_state, app.run_state.current_environment, 1.0, true, Time.get_ticks_msec())
		await hold(0.1)
	print("MATIDS ", mat.ids, " vis=", mat.visible, " wait=", mat.get("waiting_for_tray"), " wallet=", (Tr.wallet_tickets(app.run_state).keys() if Tr else "?"))
	await hold(1.0)
	var n := 0
	for id in mat.ids.duplicate():
		await scrub_movie(mat, str(id), "t%d" % n)
		n += 1
	await hold(1.5)
	mark("end")
	return true

func seg_browse() -> bool:
	app.start_foundation_run("BTH-07-TRD-" + take, {}, false)
	await frames(8)
	app.continuous_environment_clock_enabled = false
	var run: RunState = app.run_state
	run.advance_game_clock_minutes(437)
	var club := EnvironmentInstance.from_archetype(app.library.environment_archetype("small_underground_casino"), 0, run.create_rng("club"), app.library, run.challenge_config)
	run.set_environment(club.to_dict())
	run.narrative_flags["vince_gas_phase"] = posmod(run.game_clock_minutes + 90, 180)
	run.bankroll = 2000
	app.back_to_environment()
	app._refresh()
	await hold(1.0)
	var desk = app.ticket_desk
	mark("open_table")
	desk.open_table()
	await hold(3.0)
	var fixture = desk.table_view
	if fixture == null or not desk.table_open(): print("NO TABLE"); return false
	var glass: Array = fixture.glass
	print("GLASS ", glass.map(func(g): return [g.id, g.get("label"), g.get("side")]))
	mark("index_moves")
	for m in range(10):
		run.advance_game_clock_minutes(5); desk.tick_market(run); await hold(0.3)
	var browse := []
	var singles := []
	for g in glass:
		if str(g.get("side","")) == "Ask" and not str(g.id).ends_with("/pack") and not str(g.id).ends_with("/bundle") and not str(g.id).ends_with("/booster"): singles.append(g)
	for suffix in ["/roadside/bundle", "/neon/booster"]:
		for g in glass:
			if str(g.id).ends_with(suffix): browse.append(g)
	for k in range(mini(3, singles.size())): browse.insert(1 + k, singles[k])
	print("BROWSE ", browse.map(func(g): return g.id))
	for g in browse:
		if desk.inspection.visible: desk.step_back(); await hold(0.5)
		mark("browse")
		desk._table_touch("select", g.id)
		await hold(1.2)
		for m in range(5):
			run.advance_game_clock_minutes(5); desk.tick_market(run); await hold(0.25)
		await hold(0.4)
	if desk.inspection.visible: desk.step_back()
	await hold(1.2)
	mark("end")
	return true
