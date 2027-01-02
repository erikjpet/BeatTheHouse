class_name RunReportScreen
extends "res://scripts/ui/reports/run_report_counter_art.gd"

const ItemIconArt := preload("res://scripts/ui/collection/item_icon_art.gd")

signal new_run_requested
signal home_requested
signal main_menu_requested
signal copy_seed_requested(seed: String)
signal ticket_shelf_requested
signal reward_claim_requested(kind: String, id: String)

const Tab := preload("res://scripts/ui/reports/run_report_tab.gd")
const Model := preload("res://scripts/ui/reports/run_report_view_model.gd")
const Foley := preload("res://scripts/ui/audio/roadside_material_audio.gd")
const TravelArt := preload("res://scripts/ui/travel_presentation_catalog.gd")
const Map := preload("res://scripts/ui/reports/run_report_route_canvas.gd")
const Itinerary := preload("res://scripts/ui/reports/run_report_itinerary.gd")
const Timeline := preload("res://scripts/ui/reports/run_report_timeline_canvas.gd")
const REPLAY_SECONDS := 7.0

var reduce_motion := false
var small_screen_mode := false
var replay_progress := 0.0
var replay_playing := false
var map_canvas: Map
var timeline_canvas: RunReportTimelineCanvas
var itinerary: Itinerary
var ticket_button: Tab
var new_run_button: Tab
var home_button: Tab
var main_menu_button: Tab
var stage := Control.new()
var records_stage := Control.new()
var buttons := {}
var page_buttons := {}
var note_labels := {}
var hints := {}
var sound: Foley
var claim_options: Array = []
var claim_index := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	accessibility_name = "End-of-run recap"
	route_readout.draw.connect(_draw_route_readout)
	theme_changed.connect(route_readout.queue_redraw)
	add_child(route_readout)
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(stage)
	records_stage.mouse_filter = MOUSE_FILTER_IGNORE
	stage.add_child(records_stage)
	map_canvas = Map.new()
	map_canvas.clip_contents = true
	map_canvas.arrival_requested.connect(_on_timeline_seek)
	stage.add_child(map_canvas)
	itinerary = Itinerary.new()
	itinerary.seek_requested.connect(_on_timeline_seek)
	stage.add_child(itinerary)
	timeline_canvas = Timeline.new()
	timeline_canvas.seek_requested.connect(_on_timeline_seek)
	timeline_canvas.accessibility_name = "Heat history. Left and right move to recorded changes. Home and End seek to the endpoints."
	timeline_canvas.focus_mode = FOCUS_ALL
	stage.add_child(timeline_canvas)
	new_run_button = _button("New run","cloth",GREEN,func(): new_run_requested.emit())
	home_button = _button("Home","cloth",OXBLOOD,func(): home_requested.emit())
	main_menu_button = _button("Main menu","cloth",BLUE,func(): main_menu_requested.emit())
	ticket_button = _button("Take tickets home","paper",PAPER,func(): ticket_shelf_requested.emit())
	ticket_button.hide()
	buttons.seed = _button("Copy seed","paper",PAPER,func(): copy_seed_requested.emit(str(report_model.get("seed",""))))
	buttons.play = _button("Replay","cloth",GREEN,_on_play_pressed)
	buttons.earlier = _button("‹","paper",PAPER,_step_stop.bind(-1))
	buttons.later = _button("›","paper",PAPER,_step_stop.bind(1))
	buttons.fit = _button("Fit map","paper",PAPER,map_canvas.reset_navigation_view)
	buttons.expand = _button("Enlarge","paper",PAPER,toggle_map_size)
	buttons.peak = _button("Peak","paper",PAPER,_jump_peak)
	buttons.earlier.accessibility_name = "Previous arrival"
	buttons.later.accessibility_name = "Next arrival"
	buttons.peak.tooltip_text = "Seek to the first recorded peak Heat."
	for key in ROW_COUNTS:
		page_buttons[key] = _button("More  ›","paper",PAPER,_next_page.bind(key))
	buttons.previous = _button("‹","paper",PAPER,_step_choice.bind(-1))
	buttons.next = _button("›","paper",PAPER,_step_choice.bind(1))
	buttons.claim = _button("Bring home","cloth",GREEN,_claim)
	for key in ["header","payout","money","debt","items"]:
		hints[key] = _hint()
	for name in NOTE_NAMES: note_labels[name] = _hint()
	for control: Control in hints.values() + note_labels.values() + [new_run_button, home_button, main_menu_button, ticket_button, buttons.seed, buttons.claim, buttons.previous, buttons.next] + page_buttons.values():
		control.reparent(records_stage, false)
	resized.connect(_layout)
	get_window().size_changed.connect(_layout)
	set_process(false)
	_layout()


func _hint() -> Control:
	var area := Control.new()
	area.mouse_filter = MOUSE_FILTER_PASS
	area.focus_mode = FOCUS_ACCESSIBILITY
	stage.add_child(area)
	stage.move_child(area,0)
	return area


func _button(caption: String, material: String, color: Color, action: Callable) -> Tab:
	var button := Tab.new()
	button.setup(caption,material,color)
	button.pressed.connect(action)
	stage.add_child(button)
	return button


func _texture(path: String) -> Texture2D:
	path = ItemIconArt.path(path)
	return load(path) if not path.is_empty() and ResourceLoader.exists(path) else null


static func request_venue_art(environment: Dictionary) -> Array[String]:
	var requested: Array[String] = []
	var venue := TravelArt.exterior_contract(str(environment.get("archetype_id", environment.get("id", ""))))
	for key in ["texture", "backdrop_texture"]:
		var path := str(venue.get(key, ""))
		if not path.is_empty() and not ResourceLoader.has_cached(path) and ResourceLoader.exists(path) \
				and ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
			requested.append(path)
	return requested


func _art() -> void:
	if not sound:
		sound = Foley.new(false)
		add_child(sound)
		for key in ["wallet","debt"]: pictures[key] = _texture("res://assets/art/ui/icons/"+key+".png")
		pictures.stamp = _texture("res://assets/art/victory/stamp.webp")
	for i in NOTE_NAMES.size():
		pictures[NOTE_NAMES[i]] = _texture("res://assets/art/"+str(NOTE_ART[i]))
	pictures.bag = _texture("res://assets/art/items/backpack.png")
	var outcome: Dictionary = report_model.get("outcome",{})
	var venue := TravelArt.exterior_contract(str(outcome.get("venue_id","")))
	pictures.venue = _texture(str(venue.get("texture","")))
	pictures.backdrop = _texture(str(venue.get("backdrop_texture","")))
	pictures.outcome = _texture(str(outcome.get("icon_path","")))
	var reward_kind := str(report_model.get("meta_reward",{}).get("kind",""))
	var plates := {"heist_gold":"bullion","players_card_minted":"players_card","grand_casino_chips":"chip_rack"}
	pictures.reward = pictures.outcome if report_model.get("meta_reward",{}).get("visible",false) else pictures.wallet
	if plates.has(reward_kind): pictures.reward = _texture("res://assets/art/victory/%s.webp" % plates[reward_kind])
	if not pictures.reward: pictures.reward = pictures.wallet


func set_report(model: Dictionary) -> void:
	var fresh: bool = report_model.is_empty() or report_model.get("seed")!=model.get("seed") or report_model.get("outcome")!=model.get("outcome")
	report_model = model
	_art()
	_records()
	_rewards()
	_ledger()
	for key in pages:
		pages[key] = 0 if fresh else clampi(pages[key],0,_page_count(key)-1)
	var tutorial := bool(model.get("tutorial_failure",false))
	_caption(new_run_button,"Restart tutorial" if tutorial else "New run")
	_caption(home_button,"Start normal run" if tutorial else "Home")
	var timeline: Dictionary = model.get("timeline",{})
	timeline_canvas.set_timeline(timeline)
	itinerary.install(timeline)
	map_canvas.set_map_snapshot(model.get("map_snapshot",{}))
	map_canvas.set_run_report_replay(timeline.get("travel_keyframes",[]),reduce_motion,timeline.get("replay_segments",[]))
	peak_heat = timeline_canvas.peak_value
	stop_count = timeline.get("travel_keyframes",[]).size()
	legs = 0
	for segment: Dictionary in timeline.get("replay_segments",[]):
		if segment.get("kind")=="travel": legs+=1
	replay_playing = false
	_describe()
	if fresh:
		expanded_map = false
		issue = 1.0 if reduce_motion else 0.0
		if not reduce_motion and is_visible_in_tree(): sound.tap(Foley.SLIP,-15)
	timeline_canvas.reveal = 0.0 if issue<1 else 1.0
	_seek(timeline_canvas.reveal)
	_layout()
	set_process(issue<1)
	queue_redraw()


func _records() -> void:
	lists.money = report_model.get("money_rows",[])
	lists.debt = report_model.get("debts",[])
	lists.items = []
	money_max = {"cash":1,"chips":1}
	for row: Dictionary in lists.money:
		var currency := str(row.get("currency","cash"))
		money_max[currency] = maxi(int(money_max.get(currency,1)),absi(int(row.get("net",0))))
	for kind in ["kept","pawned","sold"]:
		for row: Dictionary in report_model.get("items",{}).get(kind,[]):
			var fate := "Carried"
			if kind=="pawned": fate = str(row.get("fate","Pawned")).capitalize()
			if kind=="sold": fate = "Sold $%d" % int(row.get("price",0))
			var name := str(row.get("label","Item"))
			if int(row.get("count",1))>1: name += " ×%d" % int(row.count)
			lists.items.append({"label":name,"fate":fate,"texture":_texture(str(row.get("icon_path","")))})


func _rewards() -> void:
	var item: Dictionary = report_model.get("take_home_item_reward",{})
	var bag: Dictionary = report_model.get("bag_reward",{})
	var text := str(item.get("summary_line",""))
	if text.is_empty(): text = " · ".join(bag.get("stored_lines",bag.get("summary_lines",[])))
	kept_name = text.get_slice(":",0)
	kept_detail = text
	pictures.keepsake = _texture(str(item.get("selected_icon","")))
	if not pictures.keepsake and not kept_name.is_empty():
		var art := "cashout_envelope.png"
		if kept_name.to_lower().contains("bag"): art = "bag.png"
		pictures.keepsake = _texture("res://assets/art/items/"+art)
	claim_options.clear()
	for key in ["bag_reward","take_home_item_reward"]:
		var reward: Dictionary = report_model.get(key,{})
		if not reward.get("pending",false): continue
		for choice: Dictionary in reward.get("choices",[]):
			var id := str(choice.get("marker_id" if key=="bag_reward" else "id",""))
			if not id.is_empty(): claim_options.append({"kind":key,"id":id,"name":str(choice.get("display_name",id))})
	pending_choice = not claim_options.is_empty()
	claim_index = clampi(claim_index,0,maxi(0,claim_options.size()-1))
	for button: Tab in [new_run_button,home_button,main_menu_button]: button.disabled = pending_choice


func _ledger() -> void:
	var ledger: Dictionary = report_model.get("release_0_6",{})
	var crew: Dictionary = ledger.get("crew",{})
	var world: Dictionary = ledger.get("world",{})
	var numbers: Dictionary = ledger.get("numbers",{})
	var deliveries: Dictionary = ledger.get("deliveries",{})
	var games: Array = ledger.get("games",[])
	var plays := 0
	for game: Dictionary in games: plays += int(game.get("value",0))
	notes = ["%s · %d jobs" % [str(crew.get("standing","stranger")).capitalize(),int(crew.get("jobs_completed",0))],
		"%d nights · %d scenarios" % [int(world.get("nights_survived",0)),world.get("scenarios",[]).size()],
		"%d slips · %d hits" % [int(numbers.get("slips_placed",0)),int(numbers.get("hits",0))],
		"%d played · %d types" % [plays,games.size()],
		"%d complete · %d lost" % [int(deliveries.get("runs_completed",0)),int(deliveries.get("packages_lost",0))]]
	var most_played := {}
	for game: Dictionary in games:
		if int(game.get("value",0))>int(most_played.get("value",0)): most_played = game
	note_details = ["%d met · %d abandoned" % [crew.get("members_met",[]).size(),int(crew.get("jobs_abandoned",0))],
		"%d aftermath · %d sweeps" % [world.get("notable_outcomes",[]).size(),int(world.get("sweeps_encountered",0))],
		"Rig used" if numbers.get("rig_route_used",false) else "Rig unused",
		"Most played · "+str(most_played.get("label","")) if not most_played.is_empty() else "No tables played",
		str(report_model.get("bag_reward",{}).get("stock_update",""))]
	for i in NOTE_NAMES.size():
		var label: Control = note_labels[NOTE_NAMES[i]]
		var lines := PackedStringArray([NOTE_NAMES[i]+" · "+str(notes[i])])
		for value in ledger.get("summary_lines",[]):
			if str(value).begins_with(NOTE_NAMES[i]+" |") or (i==0 and str(value).begins_with("The Turn")):
				lines.append(str(value).replace(" | "," · "))
		if i==1 and not str(report_model.get("bag_reward",{}).get("stock_update","")).is_empty():
			lines.append(str(report_model.bag_reward.stock_update))
		_describe_area(label,"\n".join(lines))


func _describe() -> void:
	var outcome: Dictionary = report_model.get("outcome",{})
	var seed := str(report_model.get("seed",""))
	var summary := "%s. %s. %s. Final score %d. Seed %s." % [outcome.get("title",""),outcome.get("how",""),outcome.get("where",""),int(report_model.get("score",{}).get("final_score",0)),seed]
	accessibility_description = summary
	_describe_area(hints.header,summary)
	var prize: Dictionary = report_model.get("meta_reward",{})
	_describe_area(hints.payout," ".join([str(prize.get("prize",prize.get("title",""))),str(prize.get("detail","")),kept_detail,str(outcome.get("where",""))]).strip_edges())
	for key in ROW_COUNTS:
		var lines := PackedStringArray()
		for row: Dictionary in _visible_rows(key):
			if key=="items": lines.append("%s · %s" % [row.label,row.fate])
			elif key=="debt": lines.append("%s · $%d · %s" % [row.get("lender",""),int(row.get("amount",0)),row.get("outcome","")])
			else: lines.append("%s · %+d %s" % [row.get("label",""),int(row.get("net",0)),row.get("currency","cash")])
		_describe_area(hints[key],"\n".join(lines))
	buttons.seed.tooltip_text = seed


func _describe_area(area: Control, description: String) -> void:
	area.tooltip_text = description
	area.accessibility_name = description


func clear_report() -> void:
	report_model = {}
	expanded_map = false
	lists = {"money":[],"debt":[],"items":[]}
	notes.clear()
	note_details.clear()
	claim_options.clear()
	pending_choice = false
	replay_playing = false
	issue = 1
	set_process(false)
	if map_canvas:
		map_canvas.cursor = {}
		map_canvas.set_map_snapshot({})
		map_canvas.set_run_report_replay([],reduce_motion,[])
		timeline_canvas.set_timeline({})
		itinerary.install({})
	if sound: sound.silence()
	for key in ["venue","backdrop","reward","outcome","keepsake"]: pictures.erase(key)
	for area in hints.values()+note_labels.values(): _describe_area(area,"")
	route_readout.queue_redraw()
	queue_redraw()


func _page_count(key: String) -> int:
	return maxi(1,ceili(float(lists[key].size())/int(ROW_COUNTS[key])))


func _next_page(key: String) -> void:
	pages[key] = (int(pages[key])+1)%_page_count(key)
	if sound and not reduce_motion: sound.tap(Foley.SLIP,-17)
	_describe()
	_controls()
	queue_redraw()


func _step_choice(amount: int) -> void:
	if pending_choice:
		claim_index = posmod(claim_index+amount,claim_options.size())
		_controls()


func _claim() -> void:
	if not pending_choice: return
	var choice: Dictionary = claim_options[claim_index]
	reward_claim_requested.emit(choice.kind, choice.id)


func _jump_peak() -> void:
	_on_timeline_seek(timeline_canvas.peak_progress, true)


func _step_stop(direction: int) -> void:
	var times := map_canvas.replay_keyframes
	if direction>0:
		for frame: Dictionary in times:
			if float(frame.progress)>replay_progress+0.000001:
				_on_timeline_seek(float(frame.progress))
				return
	else:
		for i in range(times.size()-1,-1,-1):
			if float(times[i].progress)<replay_progress-0.000001:
				_on_timeline_seek(float(times[i].progress))
				return


func _settle_intro() -> void:
	if issue < 1.0:
		queue_redraw()
	issue = 1.0
	timeline_canvas.reveal = 1.0


func _on_play_pressed() -> void:
	if reduce_motion: return
	if issue<1:
		_settle_intro()
		_seek(0.0)
	elif not replay_playing and replay_progress>=1:
		_seek(0)
	replay_playing = not replay_playing
	_controls()
	set_process(replay_playing)


func _on_timeline_seek(progress: float, show_peak := false) -> void:
	_settle_intro()
	replay_playing = false
	_seek(progress, show_peak)
	_controls()
	set_process(false)


func _seek(value: float, show_peak := false) -> void:
	replay_progress = clampf(value,0,1)
	timeline_canvas.set_replay_progress(replay_progress, show_peak)
	var cursor := timeline_canvas.readout
	itinerary.exposure = issue
	itinerary.set_visit(cursor.leg_index)
	if issue<1: itinerary.queue_redraw()
	map_canvas.cursor = cursor
	map_canvas.set_run_report_replay_progress(replay_progress)
	map_canvas.queue_redraw()
	current_clock = Model.format_game_clock(cursor.game_clock_minutes)
	if int(cursor.segment_minutes)>0:
		current_clock += "   ·   %s %d min" % ["Trip" if cursor.phase=="travel" else "Visit",cursor.segment_minutes]
	place_line = "Leg %d · %s" % [cursor.leg_index+1,cursor.label] if cursor.phase=="travel" else "Stop %02d · %s" % [cursor.leg_index+1,cursor.label]
	heat = cursor.heat
	var frames := map_canvas.replay_keyframes
	if frames.is_empty(): place_line = "No route recorded"
	buttons.earlier.disabled = frames.is_empty() or replay_progress<=float(frames.front().get("progress",0))+0.000001
	buttons.later.disabled = frames.is_empty() or replay_progress>=float(frames.back().get("progress",1))-0.000001
	route_readout.queue_redraw()


func set_small_screen_mode(enabled: bool) -> void:
	small_screen_mode = enabled
	_layout()


func set_reduce_motion(enabled: bool) -> void:
	if reduce_motion==enabled: return
	reduce_motion = enabled
	if report_model.is_empty(): return
	var timeline: Dictionary = report_model.get("timeline",{})
	map_canvas.set_run_report_replay(timeline.get("travel_keyframes",[]),enabled,timeline.get("replay_segments",[]))
	replay_playing = false
	_settle_intro()
	_seek(1.0)
	_controls()
	set_process(false)


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if issue<1:
		var before := issue
		issue = minf(1,issue+delta/1.24)
		timeline_canvas.reveal = smoothstep(0.09,0.88,issue)
		_seek(timeline_canvas.reveal)
		if before<0.74 and issue>=0.74 and sound: sound.tap(Foley.LID_STOP,-14)
		if issue>=1: _controls()
		queue_redraw()
	if replay_playing:
		_seek(replay_progress+delta/REPLAY_SECONDS)
		if replay_progress>=1:
			replay_playing = false
			_controls()
	set_process(replay_playing or issue<1)


func toggle_map_size() -> void:
	expanded_map = not expanded_map
	_layout()
	buttons.expand.grab_focus()


func _layout() -> void:
	if not is_node_ready() or size.x<2 or size.y<2: return
	var narrow := size.aspect()<1.17
	var compact_width := mini(roundi(size.x),get_window().size.x)<750 or small_screen_mode
	field = Vector2(700,970) if narrow else (Vector2(1060,620) if compact_width else Vector2(1180,666))
	var unit := minf(size.x/field.x,size.y/field.y)
	board = Transform2D(0,Vector2.ONE*unit,0,(size-field*unit)*0.5)
	stage.position = board.origin
	stage.scale = Vector2.ONE*unit
	stage.size = field
	var w := field.x
	var h := field.y
	var base := h - 107
	var monitor_w := w - 26 if narrow else floorf(w * 0.65)
	var right_x := 21 + monitor_w
	var head := 107.0 if narrow else 128.0
	var top := head + 20 if narrow else 12.0
	var monitor_h := 395.0 if narrow else base - top
	var graph_h := 137.0 if narrow else 151.0
	areas.header = Rect2(13, 12, w - 26, head) if narrow else Rect2(right_x, 12, w - 13 - right_x, head)
	var docket := Rect2(13, top + monitor_h + 7, w - 26, base - top - monitor_h - 7) if narrow else Rect2(right_x, head + 20, w - 13 - right_x, base - head - 20)
	if expanded_map:
		top = 12
		monitor_w = w - 26
		monitor_h = h - 24
		graph_h = maxf(145, floorf(monitor_h * 0.22))
	areas.route = Rect2(13, top, monitor_w, monitor_h - graph_h)
	areas.heat = Rect2(13, top + monitor_h - graph_h, monitor_w, graph_h)
	records_stage.visible = not expanded_map
	records_stage.size = field
	areas.docket = docket
	var payout_h := 90.0 if narrow else floorf(docket.size.y*0.25)
	var accounts_h := floorf((docket.size.y-payout_h)*0.58)
	var money_w := floorf(docket.size.x*0.55)
	areas.payout = Rect2(docket.position,Vector2(docket.size.x,payout_h))
	areas.money = Rect2(docket.position+Vector2(0,payout_h),Vector2(money_w,accounts_h))
	areas.debt = Rect2(docket.position+Vector2(money_w,payout_h),Vector2(docket.size.x-money_w,accounts_h))
	areas.items = Rect2(docket.position+Vector2(0,payout_h+accounts_h),Vector2(docket.size.x,docket.size.y-payout_h-accounts_h))
	areas.notes = Rect2(13,base+7,w-26,53)
	var footer_y := h-45
	var widths: Array = [133,133,133,154,106] if not narrow else [117,117,117,139,102]
	var x := 15.0
	for i in 5:
		var btn: Control = [new_run_button,home_button,main_menu_button,ticket_button,buttons.seed][i]
		if i==4: x = w-float(widths[i])-16
		_place(btn,Rect2(x,footer_y,float(widths[i]),33))
		x+=float(widths[i])+6
	var route: Rect2 = areas.route
	var graph: Rect2 = areas.heat
	var glass := Rect2(route.position+Vector2(9,34),route.size-Vector2(18,73))
	var strip_h := 39.0
	_place(map_canvas, Rect2(glass.position, glass.size - Vector2(0, strip_h + 2)))
	_place(itinerary, Rect2(glass.position.x, glass.end.y - strip_h, glass.size.x, strip_h))
	_place(timeline_canvas,Rect2(graph.position+Vector2(9,34),graph.size-Vector2(18,42)))
	_place(buttons.earlier,Rect2(route.end-Vector2(160,35),Vector2(32,32)))
	_place(buttons.play,Rect2(route.end-Vector2(126,35),Vector2(79,32)))
	_place(buttons.later,Rect2(route.end-Vector2(45,35),Vector2(32,32)))
	_place(buttons.expand,Rect2(route.end.x-167,route.position.y+4,94,26))
	_caption(buttons.expand,"Back to recap" if expanded_map else "Enlarge map")
	_place(buttons.fit,Rect2(route.end.x-67,route.position.y+4,56,26))
	_place(buttons.peak,Rect2(graph.end.x-100,graph.position.y+5,86,25))
	for key in ROW_COUNTS:
		var panel: Rect2 = areas[key]
		_place(page_buttons[key],Rect2(panel.end.x-63,panel.position.y+3,53,26))
	var payout: Rect2 = areas.payout
	_place(buttons.previous,Rect2(payout.position+Vector2(10,53),Vector2(35,39)))
	_place(buttons.next,Rect2(payout.end.x-45,payout.position.y+53,35,39))
	_place(buttons.claim,Rect2(payout.position+Vector2(48,50),Vector2(payout.size.x-96,59)))
	for key in hints: _place(hints[key],areas[key])
	var band: Rect2 = areas.notes
	var cw := (band.size.x-16)/5
	for i in NOTE_NAMES.size():
		_place(note_labels[NOTE_NAMES[i]],Rect2(band.position+Vector2(8+i*cw,4),Vector2(cw,band.size.y-8)))
	_controls()
	route_readout.queue_redraw()
	queue_redraw()


func _controls() -> void:
	if not is_node_ready(): return
	buttons.play.visible = not reduce_motion
	_caption(buttons.play,"Pause" if replay_playing else ("Replay" if replay_progress>=1 else "Play"))
	_caption(buttons.peak,"Peak  %d" % peak_heat)
	buttons.peak.disabled = timeline_canvas.heat_samples.is_empty()
	for key in ROW_COUNTS:
		var count := _page_count(key)
		page_buttons[key].visible = count>1
		_caption(page_buttons[key],"%d/%d ›" % [int(pages[key])+1,count])
		page_buttons[key].accessibility_name = "More "+str(key)+" entries"
	for id in ["claim","previous","next"]: buttons[id].visible = pending_choice
	if pending_choice: _caption(buttons.claim,"Keep "+str(claim_options[claim_index].name))


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _caption(button: Tab, label: String) -> void:
	if button.caption==label: return
	button.caption = label
	button.accessibility_name = label
	button.queue_redraw()
