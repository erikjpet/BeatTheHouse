extends Node2D

const Keepsakes := preload("res://scripts/ui/home/room_props.gd")
var possessions := []
var sealed := 0
var bench_open := false
var bench_hold := 0.0
var fold := 0.0
## Luke's Apartment.gd, adapted for direct interaction in Beat the House.
## Positions use his 2320 x 720 apartment coordinates throughout.
const ROOM_DROP := 30.0
const pixel_size := 2.0

const Floor = preload("res://scripts/ui/apartment/apartment_floor.gd")
const Hall = preload("res://scripts/ui/apartment/apartment_hall.gd")
const Lighting = preload("res://scripts/ui/apartment/apartment_lighting.gd")
const Furniture = preload("res://scripts/ui/apartment/apartment_furniture.gd")
const DRESSER_HIT := Floor.DRESSER
const FRIDGE_HIT := Rect2(2060,185,90,245)
const RENT_HIT := Rect2(1753, 340, 100, 61)
const BIN_HIT := Rect2(1998,425,45,75)
const STASH_HIT := Rect2(1205,416,210,140)
const HIDDEN := Vector2(-1000,-1000)
var cursor := HIDDEN
var pan_x := 0.0
var clock := 0.0
var game_hour := 21.0
var tv_on := false
var tv_glow := 0.0
var show_envelope := false
var ticket_shelf := false
var cutaway := false
var reduced_motion := false
var table_lift := 0.0
var table_hold := 0.0
var storage_open := false
var fridge_open := 0.0
var bin_open := 0.0
var door := 0.0
var door_hint := ""
var door_icons: Array[Texture2D] = []
var hall: Texture2D
var letter_lift := 0.0
var bedroom_reveal := 0.0
var bath_reveal := 0.0
var bedroom_door := 0.0
var bath_door := 0.0
var bedroom_light := 1.0
var living_light := 1.0
var corner_lamp := true
var night_lamp := true
var active_space := "Living room"
var exiting := false
var routine := ""
var routine_time := 0.0
var coffee_time := 0.0
var sway := 0.0
var furniture_open: Dictionary = {}
var lamp_rock := 0.0
var lamp_velocity := 0.0
var bedside_rock := 0.0
var bedside_velocity := 0.0
var chain_angle := 0.0
var chain_velocity := 0.0
var previous_hover_cursor := HIDDEN
var tap_zone := HIDDEN
var tap_timer := 0.0

var lighting := Lighting.new()
var tv_beam: ArrayMesh
var beam_lift := -1.0
var beam_strip_vertices := 0
var beam_strip_indices := PackedInt32Array()
var drawer_zones: Array[Rect2] = []
var in_view := true
## Fixtures stay on the GPU. Each repaints when what moves it changes.
var ink := PaintLayers.new()


# Bake the floor and furniture once per visit. Light can then change
# between them without submitting the floor or rebuilding the furniture.
func _cache_art(layer: Node2D, transparent: bool, dimensions: Vector2i = Vector2i.ZERO) -> Texture2D:
	var target := SubViewport.new()
	target.size = dimensions if dimensions != Vector2i.ZERO else Vector2i(get_viewport_rect().size)
	target.disable_3d = true
	target.gui_disable_input = true
	target.transparent_bg = transparent
	target.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(target)
	target.add_child(layer)
	return target.get_texture()


func _ready() -> void:
	hall = _cache_art(Hall.new(), true, Vector2i(505, 360))
	lighting.ground = _cache_art(Floor.new(), false)
	lighting.furnishings = _cache_art(Furniture.new(), true)
	lighting.show_behind_parent = true
	add_child(lighting)
	lighting.set_light(_daylight(), bedroom_light, living_light, tv_glow)
	drawer_zones.append(DRESSER_HIT)
	for i in range(4):
		drawer_zones.append(Rect2(1725+i*81,157,75,95))
	for i in range(3):
		drawer_zones.append(Rect2(1022,341+i*24,48,21))
	for i in range(2):
		drawer_zones.append(Rect2(384.9,370+i*27,56.7,22))


func _process(dt: float) -> void:
	clock += dt
	coffee_time = maxf(0.0, coffee_time - dt)
	tap_timer = maxf(0.0,tap_timer-dt)
	if tap_timer <= 0.0:
		tap_zone = HIDDEN
	if routine != "":
		routine_time += dt
		if routine_time >= 2.8:
			routine = ""
	var bed := cutaway or active_space == "Bedroom"
	var bath := cutaway or active_space == "Bathroom"
	var transition := 1.0 if reduced_motion else dt
	var preview := 0.0 if reduced_motion else 0.32
	bedroom_door = move_toward(bedroom_door, 1.0 if bed else (preview if door_hint == "Bedroom" else 0.0), transition * 4.5)
	bath_door = move_toward(bath_door, 1.0 if bath else (preview if door_hint == "Bathroom" else 0.0), transition * 4.5)
	bedroom_reveal = move_toward(bedroom_reveal,1.0 if bed and bedroom_door>0.38 else 0.0,transition*3.4)
	bath_reveal = move_toward(bath_reveal,1.0 if bath and bath_door>0.38 else 0.0,transition*3.4)
	door = move_toward(door, 1.0 if exiting else 0.0, transition * 3.0)
	letter_lift = move_toward(letter_lift, float(RENT_HIT.has_point(cursor)), transition * 6.0)
	tv_glow = move_toward(tv_glow,1.0 if tv_on else 0.0,dt*2.5)
	bedroom_light = move_toward(bedroom_light,float(night_lamp),dt*4)
	living_light = move_toward(living_light,float(corner_lamp),dt*4)
	fridge_open = move_toward(fridge_open,1.0 if FRIDGE_HIT.has_point(cursor) or FRIDGE_HIT.has_point(tap_zone) else 0.0,dt*2.8)
	bin_open = move_toward(bin_open,1.0 if BIN_HIT.has_point(cursor) or BIN_HIT.has_point(tap_zone) else 0.0,dt*5.0)
	table_hold = 0.55 if storage_open or STASH_HIT.has_point(cursor) else maxf(0.0, table_hold-dt)
	table_lift = move_toward(table_lift,float(table_hold>0),transition*3.0)
	bench_hold = maxf(0.0, bench_hold - dt)
	fold = move_toward(fold, float(bench_open or bench_hold > 0), transition * 4.0)
	var push := clampf((cursor.x-1573)/40,-1.0,1.0) if Rect2(1519,342,115,115).has_point(cursor) else 0.0
	sway = lerpf(sway,push,minf(dt*7,1))
	if absf(sway-push) < 0.0005: sway = push
	_update_furniture(dt)
	lighting.set_light(_daylight(), bedroom_light, living_light, tv_glow)
	if in_view:
		queue_redraw()

func tap(at: Vector2) -> void:
	tap_zone = at
	tap_timer = 0.85

func start_routine(action: String) -> void:
	routine = action
	routine_time = 0.0

func rect(x: float,y: float,w: float,h: float,c: String) -> void:
	ink.draw_rect(Rect2(x,y,w,h),Color(c))
func poly(points: Array,c: String) -> void:
	ink.draw_colored_polygon(PackedVector2Array(points),Color(c))

func _draw() -> void:
	ink.begin(self, Rect2(Vector2.ZERO, get_viewport_rect().size))
	# The doors are opaque at rest. Keep the room clock and mechanisms running
	# throughout the fade, and paint the exposed layers in their original order.
	if bedroom_reveal > 0.0:
		_draw_bedroom_details()
	if bath_reveal > 0.0:
		_draw_bath_details()
	_draw_room_doors()
	_draw_living_window()
	_draw_kitchen_details()
	_draw_lounge()
	ink.finish()


func _drawers_open(zones: Array[Vector2]) -> Array:
	return zones.map(func(zone: Vector2) -> float: return furniture_open.get(zone, 0.0))


func _draw_bedroom_details() -> void:
	ink.still("nightstand", [_drawers_open([Vector2(384.9,370), Vector2(384.9,397)]), bedside_rock, bedroom_light], _draw_nightstand)
	ink.still("bedroom window", [pan_x, game_hour], _draw_bedroom_window)
	ink.still("dresser", furniture_open.get(DRESSER_HIT.position, 0.0), _draw_bedroom_dresser)
	ink.still("dresser display", possessions, _possessions.bind(true))
	_draw_bedroom_lighting()


func _draw_nightstand() -> void:
	ink.draw_set_transform(Vector2(375-310*0.90,ROOM_DROP-30)/pixel_size,0,Vector2(0.90,1)/pixel_size)
	# Nightstand and warm bedside lamp.
	rect(315,391,75,69,"60454a"); rect(310,386,85,8,"a67d69")
	for i in range(2):
		_draw_sliding_drawer(321,400+i*27,63,22,furniture_open.get(Vector2(384.9,370+i*27),0.0))
	for i in range(8): ink.draw_circle(Vector2(337,342),64-i*6,Color(1,0.65,0.3,0.018 * bedroom_light))
	var bedside_base := Vector2(337,386)
	var bedside_top := bedside_base+Vector2(0,-39).rotated(bedside_rock)
	ink.draw_line(bedside_base,bedside_top,Color("b68d72"),4)
	rect(325,382,24,4,"92705f")
	var shade := PackedVector2Array()
	for v in [Vector2(324,325),Vector2(350,325),Vector2(358,350),Vector2(316,350)]:
		shade.append(bedside_base+(v-bedside_base).rotated(bedside_rock))
	ink.draw_colored_polygon(shade,Color("77636d").lerp(Color("ffd093"),bedroom_light))
	rect(360,370,25,15,"292c37"); rect(364,374,17,5,"70c1b6")


func _draw_bath_details() -> void:
	ink.draw_set_transform(Vector2(1020,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	if routine == "brush":
		for i in range(5):
			var yy := fposmod(clock*70.0+i*4.0,18.0)
			ink.draw_line(Vector2(-194,298+yy*0.25),Vector2(-194+sin(i)*2,298+yy*0.25+3),Color(0.65,0.86,0.93,0.75),1.5)
		ink.draw_circle(Vector2(-194,304),3+sin(clock*15),Color(0.65,0.86,0.93,0.4))
	if routine == "flush":
		for i in range(3):
			ink.draw_arc(Vector2(-56,416),6+i*3,clock*6+i*2,clock*6+i*2+3,12,Color("cde9e5"),2)
	for i in range(10):
		var x := -400.0+i*14.0
		poly([Vector2(x,178),Vector2(x+14,178),Vector2(x+12+sin(clock*1.5+i)*1.5,470),Vector2(x-1,470)],["748b91","657b83","82979b"][i%3])
		rect(x+2,181,2,285,"8a9da0")
	ink.still("shower rail", null, func() -> void:
		rect(-405,170,150,5,"c5c7bc")
		for i in range(10):
			ink.draw_arc(Vector2(-397+i*14,176),3,0,PI,8,Color("d0d1c5"),1.5))
	if routine == "shower":
		for i in range(12):
			var t := fposmod(routine_time*0.5+i*0.13,1.0)
			ink.draw_circle(Vector2(-385+i*10+sin(clock+i)*8,190-t*70),12+t*15,Color(0.8,0.85,0.86,0.12*(1-t)))
	ink.draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)


func _draw_living_window() -> void:
	# Panoramic window and distant coastal towers.
	ink.draw_set_transform(Vector2(420+254+650*0.25,ROOM_DROP)/pixel_size,0,Vector2(0.78,0.95)/pixel_size)
	ink.still("skyline", [pan_x, game_hour], func() -> void:
		rect(460,124,385,226,"141e38")
		_draw_skyline(Rect2(468,132,369,210),780.0,0.78))
	for i in range(8):
		var x := 470+fposmod(clock*18+i*53,360)
		rect(x,310+i%3*7,12,1,"a4a0a2")
	ink.still("couch", null, _draw_couch)


func _draw_couch() -> void:
	rect(646,124,7,226,"536071"); rect(460,226,385,7,"536071")
	for side in [0,1]:
		for i in range(5): rect(448+side*370+i*8,124,8,239,"59405e" if i%2==0 else "47354f")
	# Window frame bevels and small city reflections.
	rect(460,124,385,5,"75808b"); rect(460,345,385,5,"252936")
	for i in range(14):
		var x := 478.0+i*25
		var h := 4.0+float(i%4)*3
		ink.draw_rect(Rect2(x,302,h,2),Color(0.95,0.62,0.43,0.38))
	ink.draw_set_transform(Vector2(740,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	poly([Vector2(455,310),Vector2(465,298),Vector2(745,298),Vector2(755,310),Vector2(755,420),Vector2(455,420)],"54394f")
	for i in range(3):
		var x := 474.0+i*88
		poly([Vector2(x,310),Vector2(x+7,305),Vector2(x+77,305),Vector2(x+84,312),Vector2(x+82,378),Vector2(x,378)],"80566d")
		rect(x+7,308,70,3,"a47789")
		poly([Vector2(x,380),Vector2(x+82,380),Vector2(x+88,404),Vector2(x-4,404)],"95677b")
		rect(x-4,404,92,15,"795267")
		rect(x+2,405,80,2,"b08391")
		for j in range(9): rect(x+8+j*7,388+(j%3)*3,4,1,"a57483")
	rect(455,419,300,21,"573b50")
	for x in [445,735]:
		poly([Vector2(x,360),Vector2(x+6,350),Vector2(x+24,350),Vector2(x+30,359),Vector2(x+30,432),Vector2(x+24,440),Vector2(x,440)],"80566e")
		rect(x+6,352,18,4,"ae8190")
	for x in [475,730]: rect(x,440,10,8,"211e29")
	poly([Vector2(480,337),Vector2(530,329),Vector2(541,373),Vector2(535,382),Vector2(487,386),Vector2(480,378)],"624653")
	poly([Vector2(480,335),Vector2(489,331),Vector2(526,327),Vector2(533,333),Vector2(538,371),Vector2(530,378),Vector2(491,381),Vector2(484,374)],"c4a18c")
	poly([Vector2(484,374),Vector2(491,377),Vector2(530,374),Vector2(538,367),Vector2(535,379),Vector2(491,383)],"a27b70")
	ink.draw_line(Vector2(489,337),Vector2(526,332),Color("dec0a4"),2)
	ink.draw_line(Vector2(486,341),Vector2(491,370),Color("d2af97"),2)
	poly([Vector2(680,337),Vector2(723,342),Vector2(725,378),Vector2(718,385),Vector2(674,379),Vector2(670,372)],"3a505a")
	poly([Vector2(682,334),Vector2(719,339),Vector2(725,346),Vector2(719,374),Vector2(712,379),Vector2(680,375),Vector2(674,369)],"52747a")
	poly([Vector2(674,369),Vector2(682,372),Vector2(712,376),Vector2(719,370),Vector2(717,381),Vector2(680,377)],"405c65")
	ink.draw_line(Vector2(684,339),Vector2(717,344),Color("77959a"),2)


func _draw_kitchen_details() -> void:
	ink.still("kitchen", [_drawers_open([Vector2(1725,157), Vector2(1806,157), Vector2(1887,157), Vector2(1968,157)]), \
		fridge_open, bin_open, door, show_envelope, letter_lift], _draw_kitchen)
	if coffee_time > 0.0:
		ink.draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
		for i in range(4):
			var phase := fposmod(clock * 0.82 + i * 0.25, 1.0)
			var steam := Vector2(1744 + sin(clock * 6 + i) * 4, 308 - phase * 32)
			ink.draw_arc(steam, 4.0 + phase * 2.0, 1.8, 4.8, 8, Color(1, 0.94, 0.84, 0.72 * (1.0 - phase)), 2)


func _draw_kitchen() -> void:
	ink.draw_set_transform(Vector2(420+20,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	for i in range(4):
		var x := 1285 + i * 81
		var amount: float = furniture_open.get(Vector2(x + 440, 157), 0.0)
		if amount > 0.015:
			_draw_cabinet_open(x, 157, 75, 95, amount, true)
	_draw_hinged_leaf(Vector2(1705,190),80.0,70.0,fridge_open,-1.0,1.0,Color("9197a0"),false)
	_draw_hinged_leaf(Vector2(1705,265),80.0,159.0,fridge_open,-1.0,1.0,Color("858b96"),false)
	_draw_bin()
	if door > 0.0:
		ink.draw_rect(Rect2(1743,191,115,227), Color(1.0,0.62,0.31,door*0.67))
		var beam := PackedVector2Array([Vector2(1745,419),Vector2(1860,419),Vector2(1788,591),Vector2(1570,591)])
		var amber := Color(1.0,0.58,0.24,0.26*door)
		var fade := Color(amber,0.0)
		ink.draw_polygon(beam, PackedColorArray([amber,amber,fade,fade]))
	_draw_hinged_leaf(Vector2(1744,192),115.0,226.0,door,1.0,-1.0,Color("543746"),true)
	rect(1735,418,132,5,"9b8073")
	# The folded letter stays on the countertop when the seal lifts.
	if show_envelope:
		var lift := smoothstep(0.0, 1.0, letter_lift) * 8.0
		ink.draw_set_transform(Vector2(1780, ROOM_DROP + 363) / pixel_size, 0, Vector2.ONE / pixel_size)
		ink.draw_rect(Rect2(0, 15, 65, 9), Color(0.08,0.05,0.1,0.48))
		rect(0, -3 - lift, 60, 24, "a16d4c")
		rect(0, -5 - lift, 60, 23, "f4d89f")
		poly([Vector2(0,-5-lift),Vector2(60,-5-lift),Vector2(30,11-lift)],"c5905d")
		poly([Vector2(0,-5-lift),Vector2(60,-5-lift),Vector2(30,7-lift)],"fff3c5")
		rect(25, 3 - lift, 11, 10, "a92f4a")
		rect(27, 4 - lift, 6, 4, "fd6a63")


func _draw_lounge() -> void:
	ink.draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	ink.still("drawers", _drawers_open([Vector2(1022,341), Vector2(1022,365), Vector2(1022,389)]), _draw_living_drawers)
	if not reduced_motion:
		var flash := maxf(0.0, sin(clock * 1.7) * 7.0 - 6.0)
		if flash > 0.0:
			ink.draw_rect(Rect2(1595,176,15,2),Color(0.8,1,1,flash))
			ink.draw_rect(Rect2(1601,170,2,15),Color(0.8,1,1,flash))
	# Warm lamp and reactive plant.
	ink.still("lamp glow", living_light, _mood_pool.bind(Vector2(1536,277),Vector2(133,153),Color(1.0,0.62,0.31),0.18*living_light))
	ink.still("lamp", [lamp_rock, living_light, chain_angle], _draw_floor_lamp)
	ink.still("plant", sway, _draw_plant)
	if not ticket_shelf:
		ink.still("shelf", null, _draw_treasure_shelves)
	ink.still("coffee table", table_lift, _draw_coffee_table)
	ink.still("tv", tv_on, _draw_tv_prop)
	ink.still("things", possessions, _possessions.bind(false))
	ink.still("worktop", fold, _bench)
	ink.still("sealed", [sealed, table_lift], _bags)
	_draw_tv_light()
	if living_light < 1.0:
		ink.still("lamp off", [living_light, _daylight()], _mood_pool.bind(Vector2(1470,320),Vector2(460,395),Color(0.04,0.05,0.15),0.6*(1.0-living_light)*(1.0-0.75*_daylight())))


func _draw_floor_lamp() -> void:
	ink.draw_set_transform(Vector2(776,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	var lamp_base := Vector2(760,438)
	ink.draw_line(lamp_base,lamp_base+Vector2(0,-178).rotated(lamp_rock),Color("b38a71"),5)
	rect(742,435,36,7,"655061")
	var lamp_shade := PackedVector2Array()
	for v in [Vector2(735,220),Vector2(785,220),Vector2(800,265),Vector2(720,265)]:
		lamp_shade.append(lamp_base+(v-lamp_base).rotated(lamp_rock))
	ink.draw_colored_polygon(lamp_shade,Color("736372").lerp(Color("ffc780"),living_light))
	var chain_top := lamp_base+(Vector2(780,264)-lamp_base).rotated(lamp_rock)
	var chain_end := chain_top+Vector2(0,29).rotated(chain_angle+lamp_rock)
	ink.draw_line(chain_top,chain_end,Color("aa8a69"),1.5)
	for i in range(1,7):
		ink.draw_circle(chain_top.lerp(chain_end,float(i)/6.0),1.5,Color("d9b68b"))
	ink.draw_circle(chain_end,2.5,Color("b58d67"))


func _draw_plant() -> void:
	ink.draw_set_transform(Vector2(776,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Layered philodendron foliage: curved stems and pointed leaf blades.
	var crown := Vector2(797,407)
	var leaf_angles: Array[float] = [-2.82,-2.34,-1.85,-1.40,-0.94,-0.45,-0.12]
	var leaf_lengths: Array[float] = [49.0,62.0,69.0,72.0,62.0,56.0,49.0]
	for i in range(7):
		var a: float = leaf_angles[i]
		var d := Vector2(cos(a),sin(a))
		var n := Vector2(-d.y,d.x)
		var bend := Vector2(sway*15.0,0.0)
		var tip := crown+d*leaf_lengths[i]+bend
		var base := crown.lerp(tip,0.36)
		var mid := base.lerp(tip,0.48)+n*3.0
		var w: float = 12.0+float(i%3)*2.0
		var stem_mid := crown.lerp(base,0.55)+Vector2(0,3)
		var stem := PackedVector2Array([crown,stem_mid,base])
		ink.draw_polyline(stem,Color("426d60"),4.0)
		var blade := PackedVector2Array([base,base.lerp(mid,0.55)+n*w*0.72,mid+n*w,tip.lerp(mid,0.28)+n*w*0.46,tip,tip.lerp(mid,0.28)-n*w*0.42,mid-n*w,base.lerp(mid,0.55)-n*w*0.66])
		ink.draw_colored_polygon(blade,Color(["477b69","568b73","649980"][i%3]))
		ink.draw_colored_polygon(PackedVector2Array([base,mid+n*w,tip,mid]),Color(["5b9279","6aa087","76aa8b"][i%3]))
		ink.draw_line(base,mid,Color("91b49a"),1.5)
		ink.draw_line(mid,tip.lerp(mid,0.18),Color("91b49a"),1.0)
	# Pot rim covers the stem roots; tapered ceramic body.
	poly([Vector2(780,405),Vector2(815,405),Vector2(811,444),Vector2(784,444)],"a36c63")
	poly([Vector2(803,407),Vector2(815,405),Vector2(811,444),Vector2(803,444)],"85545a")
	rect(778,401,39,7,"bd8673")
	rect(781,401,33,2,"684b49")


func _draw_treasure_shelves() -> void:
	# Wall-mounted treasure shelves, with small casino souvenirs.
	ink.draw_set_transform(Vector2(420+606-920*0.62,ROOM_DROP+48)/pixel_size,0,Vector2(0.62,0.85)/pixel_size)
	for y in [145,215]:
		rect(920,y,245,7,"a27b69"); rect(925,y+7,235,4,"4c3742")
		for x in [940,1140]: rect(x,y+10,5,15,"66505a")
	for i in range(5): rect(935+i*12,115-i%3*5,9,30+i%3*5,["80627b","527c83","b08a70"][i%3])
	rect(1020,133,28,12,"72514e"); rect(1031,111,6,22,"d7aa63")
	poly([Vector2(1019,96),Vector2(1049,96),Vector2(1043,113),Vector2(1025,113)],"d7aa63")
	for i in range(3):
		ink.draw_circle(Vector2(1090+i*18,136),8,Color("b96b75" if i%2==0 else "6d9a99"))
	rect(940,189,35,26,"b6a18c"); rect(944,193,27,18,"52677d")
	ink.draw_circle(Vector2(960,200),5,Color("e6ac79"))
	for i in range(4): rect(1000+i*3,211-i*4,29,4,"a35f6d" if i%2==0 else "d1b78f")
	rect(1085,194,35,21,"697f85"); rect(1090,189,25,5,"b4b4a5")


func _draw_room_doors() -> void:
	ink.draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Two full-width leaves take the place of the edge-on walking trigger.
	var bed_alpha := 1.0-smoothstep(0,1,bedroom_reveal)
	var bath_alpha := 1.0-smoothstep(0,1,bath_reveal)
	if bed_alpha > 0:
		ink.still("bedroom door", [bed_alpha, bedroom_door], func() -> void:
			_draw_hall_section(0, 596, bed_alpha)
			_draw_hall_door(420, bedroom_door, bed_alpha, 0))
	if bath_alpha > 0:
		ink.still("bathroom door", [bath_alpha, bath_door], func() -> void:
			_draw_hall_section(596, 1010, bath_alpha)
			_draw_hall_door(790, bath_door, bath_alpha, 1))
	ink.still("door posts", null, func() -> void:
		for x in [590,998]:
			rect(x,105,12,450,"62515f")
			rect(x,105,3,450,"88717a"))


func lid_height() -> float:
	return smoothstep(0.0, 1.0, table_lift) * 38.0


func _draw_coffee_table() -> void:
	ink.draw_set_transform(Vector2(740,ROOM_DROP-24)/pixel_size,0,Vector2.ONE/pixel_size)
	# Lift-top table, storage well and hinged metal supports.
	rect(475,540,8,40,"302532"); rect(655,540,8,40,"302532")
	rect(470,505,200,42,"60454a"); rect(478,510,184,30,"79534f")
	poly([Vector2(480,480),Vector2(660,480),Vector2(670,510),Vector2(470,510)],"362b36")
	rect(489,487,162,19,"24242e")
	rect(500,489,44,13,"ad8069"); rect(552,491,27,11,"597d83"); rect(604,487,25,15,"b8a48e")
	var lift := lid_height()
	for x in [488,642]:
		ink.draw_line(Vector2(x,507),Vector2(x+8,480-lift),Color("b0a29a"),4)
	poly([Vector2(480,475-lift),Vector2(660,475-lift),Vector2(670,510-lift),Vector2(470,510-lift)],"a47b6b")
	rect(470,510-lift,200,7,"694b4b")
	for i in range(8): rect(485+i*21,484-lift+(i%3)*7,15,2,"bb9180")
	rect(500,489-lift,50,16,"c4a68c"); rect(600,483-lift,17,20,"e0bca0")
	ink.draw_arc(Vector2(617,491-lift),6,-PI/2,PI/2,10,Color("e0bca0"),2)

	ink.draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)

func _draw_tv_prop() -> void:
	ink.draw_set_transform(Vector2(550,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Rear-facing CRT: horizontal edges and shallow rightward depth match the island.
	poly([Vector2(900,545),Vector2(1034,545),Vector2(1060,570),Vector2(926,570)],"a27b69")
	poly([Vector2(900,545),Vector2(926,570),Vector2(926,619),Vector2(900,594)],"493743")
	rect(926,570,134,49,"65474e")
	rect(926,570,134,3,"b18b78")
	poly([Vector2(912,438),Vector2(1018,438),Vector2(1042,462),Vector2(936,462)],"454550")
	poly([Vector2(912,438),Vector2(936,462),Vector2(936,570),Vector2(912,546)],"363946")
	rect(936,462,106,108,"292b38")
	rect(942,468,94,94,"30323e")
	# Only a narrow sliver of the screen is visible from behind.
	poly([Vector2(915,451),Vector2(922,458),Vector2(922,535),Vector2(915,528)],"657d88" if tv_on else "252d39")
	ink.live(func() -> void:
		if tv_glow > 0.01:
			ink.draw_colored_polygon(PackedVector2Array([Vector2(915,451),Vector2(922,458),Vector2(922,535),Vector2(915,528)]),Color(_tv_color(),tv_glow)))
	for i in range(6): ink.draw_line(Vector2(960,483+i*5),Vector2(1018,483+i*5),Color("171a25"),2)
	rect(980,537,30,12,"242630")
	rect(986,541,6,4,"df4555" if not tv_on else "56e4ce")
	rect(996,541,9,4,"111824")
	ink.draw_polyline(PackedVector2Array([Vector2(1002,544),Vector2(1002,572),Vector2(1018,579),Vector2(1054,579),Vector2(1062,569)]), Color("181623"), 3)
	ink.draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)

func _draw_bedroom_lighting() -> void:
	ink.draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Cool ambient darkness is confined to the bedroom cutaway footprint.
	var darkness := (1.0-bedroom_light)*0.62*(1.0-0.7*_daylight())
	if darkness > 0.001:
		ink.draw_rect(Rect2(0, 105, 595, Floor.CUTAWAY_EDGE - 105), Color(0.035, 0.065, 0.15, darkness))

func _draw_hall_section(left: float, right: float, opacity: float) -> void:
	var src := Rect2(left / pixel_size, 0, (right - left) / pixel_size, hall.get_height())
	ink.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	ink.draw_texture_rect_region(hall, src, src, Color(Color.WHITE, opacity))
	ink.draw_set_transform(Vector2(0, ROOM_DROP) / pixel_size, 0, Vector2.ONE / pixel_size)


func _draw_hall_door(x: float, opening: float, alpha: float, index: int) -> void:
	var top := 310.0
	var tint := Color("ffc584") if index == 0 else Color("71e7ee")
	if index < door_icons.size():
		ink.draw_texture_rect(door_icons[index], Rect2(x+42,258,36,28), false, Color(tint,alpha))
	if opening > 0.0:
		var glow := minf(opening * 3.0, 1.0) * alpha
		ink.draw_rect(Rect2(x+6,316,108,239), Color(tint,0.64*glow))
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x+104,555),Vector2(x+119,555),Vector2(x+176,615),Vector2(x+93,615)]),Color(tint,0.13*glow))
	# Inward leaf is behind the foreground jambs and lintel.
	_draw_hinged_leaf(Vector2(x+6,top+6),108.0,239.0,opening,1.0,-1.0,Color("594655"),true,alpha)
	for side in [x-12,x+120]:
		rect(side,top-12,12,257,"514550"+"%02x" % int(alpha*255))
		rect(side+2,top-12,3,257,"77616a"+"%02x" % int(alpha*255))
	rect(x-12,top-12,144,12,"514550"+"%02x" % int(alpha*255))
	rect(x,top,120,6,"98776f"+"%02x" % int(alpha*255))
	rect(x,top,6,245,"98776f"+"%02x" % int(alpha*255))
	rect(x+114,top,6,245,"98776f"+"%02x" % int(alpha*255))
	poly([Vector2(x,555),Vector2(x+120,555),Vector2(x+126,562),Vector2(x-6,562)],"8b746b"+"%02x" % int(alpha*255))

# Orthographic oblique projection: rotate in the floor plane, then project depth.
# Every panel detail shares the same local basis and fixed vertical hinge.
func _draw_hinged_leaf(h: Vector2,w: float,height: float,amount: float,side: float,swing: float,base: Color,wood: bool,alpha: float = 1.0) -> void:
	var angle: float = clampf(amount,0.0,1.0)*PI*0.5
	var axis := Vector2(side*(cos(angle)+0.10*sin(angle)),0.30*swing*sin(angle))
	var normal := Vector2(-side*sin(angle)+0.10*side*cos(angle),0.30*swing*cos(angle))
	var edge := axis*w
	var thickness := normal*5.0
	var down := Vector2(0,height)
	if absf(axis.x) > 0.005:
		ink.draw_colored_polygon(PackedVector2Array([h,h+edge,h+edge+down,h+down]),Color(base,alpha))
	ink.draw_colored_polygon(PackedVector2Array([h+edge,h+edge+thickness,h+edge+thickness+down,h+edge+down]),Color(base.darkened(0.30),alpha))
	ink.draw_colored_polygon(PackedVector2Array([h,h+thickness,h+edge+thickness,h+edge]),Color(base.lightened(0.24),alpha))
	if absf(axis.x) > 0.08:
		if wood:
			var inset := axis*9.0
			var top := Vector2(0,13)
			var bottom := Vector2(0,height-14)
			ink.draw_colored_polygon(PackedVector2Array([h+inset+top,h+edge-inset+top,h+edge-inset+bottom,h+inset+bottom]),Color(base.lightened(0.10),alpha))
			for section in [Vector2(22, 104), Vector2(133, height - 24)]:
				var a := h + axis * 17.0 + Vector2(0,section.x)
				var b := h + axis * (w-17) + Vector2(0,section.y)
				var across := axis * (w-34)
				ink.draw_colored_polygon(PackedVector2Array([a,a+across,b,b-across]), Color(base.darkened(0.18),alpha))
				ink.draw_line(b-across,b,Color(base.lightened(0.32),alpha),2)
			var knob := h+axis*(w-15.0)+Vector2(0,height*0.54)
			ink.draw_rect(Rect2(knob-Vector2(5,6),Vector2(10,19)), Color(Color("312533"),alpha))
			ink.draw_circle(knob,5,Color(Color("bd8158"),alpha))
			ink.draw_circle(knob-Vector2(1,1),3,Color(Color("ffe0a1"),alpha))
		else:
			var handle := h+axis*(w-9.0)
			ink.draw_line(handle+Vector2(0,15),handle+Vector2(0,height-15),Color(0.83,0.79,0.72,alpha),3.0)
			if height < 100.0:
				for i in range(3):
					var m := h+axis*(22.0+i*13.0)+Vector2(0,14+i%2*12)
					ink.draw_colored_polygon(PackedVector2Array([m,m+axis*8.0,m+axis*8.0+Vector2(0,9),m+Vector2(0,9)]),Color(0.77,0.63,0.49,alpha))

func _draw_bedroom_window() -> void:
	# The print is relocated to the left wall.
	ink.draw_set_transform(Vector2(265,ROOM_DROP+27)/pixel_size,0,Vector2(0.92,0.90)/pixel_size)
	# Drawn in bedroom-local coordinates, behind the bed and above its headboard.
	rect(112,112,196,156,"191f30")
	_draw_skyline(Rect2(119,119,182,142),374.0,0.92)
	rect(207,119,5,142,"65717e"); rect(119,190,182,5,"65717e")
	rect(108,264,204,6,"89777c")
	ink.live(_draw_bedroom_curtains)
	rect(99,103,219,4,"9b8a91")


# Adjacent strips share their horizontal edge. Only the positions change.
const CURTAIN_FOLDS := [Color("64536c"), Color("80677e"), Color("9b7e91"), Color("725c76"), Color("51435e")]
const CURTAIN_STEPS := 12
var _curtain_colors := PackedColorArray()
var _curtain_indices := PackedInt32Array()


func _draw_bedroom_curtains() -> void:
	if _curtain_colors.is_empty():
		for side in 2:
			for tint in CURTAIN_FOLDS:
				for j in CURTAIN_STEPS + 1:
					var i := _curtain_colors.size()
					_curtain_colors.append(tint)
					_curtain_colors.append(tint)
					if j > 0:
						_curtain_indices.append_array(PackedInt32Array([i-2, i-1, i+1, i-2, i+1, i]))
	var points := PackedVector2Array()
	points.resize(_curtain_colors.size())
	var index := 0
	for side in 2:
		var base := 104.0 if side == 0 else 279.0
		for fold in CURTAIN_FOLDS.size():
			var x := base + fold * 7.0
			for j in CURTAIN_STEPS + 1:
				var t := float(j) / CURTAIN_STEPS
				var wave := t*t*(sin(clock*1.65-t*4.0+fold*0.55+side)*3.5+sin(clock*0.83+t*2.0+side)*2.0)
				points[index] = Vector2(x + wave, 106.0 + t * 174.0)
				points[index + 1] = points[index] + Vector2(7.5, 0)
				index += 2
	ink.draw_triangles(points, _curtain_colors, _curtain_indices)


# Both windows pan past the buildings. The sky and stars only follow the hour.
func _draw_sky(area: Rect2, day: float, bedroom: bool) -> void:
	var dawn := maxf(0.0,1.0-absf(game_hour-6.0)/2.5)+maxf(0.0,1.0-absf(game_hour-18.0)/2.5)
	var top := Color("17284e").lerp(Color("74a9c9"),day)
	var bottom := Color("a45d72").lerp(Color("e5d4b2"),day).lerp(Color("e99b76"),dawn*0.7)
	for i in range(48):
		var t := float(i)/48.0
		ink.draw_rect(Rect2(area.position.x,area.position.y+area.size.y*t,area.size.x,area.size.y/48.0+0.5),top.lerp(bottom,t))
	for i in range(35):
		var star := area.position+Vector2(fposmod(i*37.0,area.size.x),fposmod(i*19.0,area.size.y*0.65))
		ink.draw_rect(Rect2(star,Vector2(1,1)),Color(0.9,0.9,1.0,(1.0-day)*0.65))
	# The bedroom moon follows the hour, independent of the pan.
	if bedroom:
		_draw_moon(area, area.position.x+area.size.x*fposmod(game_hour+6.0,12.0)/12.0)


func _draw_moon(area: Rect2, x: float) -> void:
	var moon := Vector2(x,area.position.y+area.size.y*(0.23+0.3*cos(game_hour*TAU/24.0)))
	if moon.x + 22.0 <= area.position.x or moon.x - 22.0 >= area.end.x:
		return
	for dy in range(-22,23):
		var half := sqrt(maxf(0.0,484.0-float(dy*dy)))
		var strip := Rect2(moon.x-half,moon.y+dy,half*2,1).intersection(area)
		if strip.has_area(): ink.draw_rect(strip,Color("ffd3a0"))


func _draw_skyline(area: Rect2, world_left: float, scale_x: float) -> void:
	var origin := world_left - pan_x * 0.12
	var day := _daylight()
	var bedroom := world_left < 400.0
	ink.still("sky", game_hour, _draw_sky.bind(area, day, bedroom))
	if not bedroom:
		_draw_moon(area, area.position.x+(1100.0-origin)/scale_x)
	var horizon := area.position.y+area.size.y*0.82
	ink.draw_rect(Rect2(area.position.x,horizon,area.size.x,area.end.y-horizon),Color("234b60"))
	for i in range(floori(origin/42.0)-1,ceili((origin+area.size.x*scale_x)/42.0)+1):
		var x := area.position.x+(float(i*42)-origin)/scale_x
		var h := float(25+posmod(i*37,76))*area.size.y/229.0
		var tower := Rect2(x,horizon-h,31.0/scale_x,h).intersection(area)
		if tower.has_area(): ink.draw_rect(tower,Color("28384f"))
		for j in range(3):
			for k in range(int(h/11)):
				if posmod(i+j+k,3)!=0:
					var pane := Rect2(x+4+j*8,horizon-h+4+k*11,3,4).intersection(area)
					if pane.has_area(): ink.draw_rect(pane,Color("d7a477").lerp(Color("657b8b"),day))

func _draw_bin() -> void:
	ink.draw_set_transform(Vector2(780,ROOM_DROP+57)/pixel_size,0,Vector2.ONE/pixel_size)
	rect(1218,378,45,65,"41434e")
	rect(1222,383,36,55,"777d83")
	rect(1225,385,4,49,"969ca0")
	rect(1233,437,16,6,"aaa6a0")
	rect(1218,375,45,7,"242630")
	var rise := bin_open*22.0
	poly([Vector2(1218,375),Vector2(1263,375),Vector2(1258,375-rise),Vector2(1222,375-rise)],"92999d")
	ink.draw_set_transform(Vector2(440,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)


func _tv_color() -> Color:
	return Color("79bde9").lerp(Color("d59bb9"),0.5+0.5*sin(clock*1.4+sin(clock*0.7)))

func _draw_tv_light() -> void:
	if tv_glow < 0.001: return
	ink.draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Screen aperture in world coordinates, matching the CRT drawing transform.
	var tint := _tv_color()
	var power := tv_glow*(0.93+0.07*sin(clock*3.1))
	if tv_beam == null or beam_lift != table_lift:
		_build_tv_beam()
	ink.draw_mesh(tv_beam, null, Transform2D.IDENTITY, Color(tint, power))


# The glow pulses each frame. Only the moving table changes the beam's shape.
func _build_tv_beam() -> void:
	beam_lift = table_lift
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	const SAMPLES := 8
	var source := Vector2(1468,494)
	var axis := Vector2(-0.48,-0.88).normalized()
	var reach := 390.0

	var blockers: Array[Rect2] = [Rect2(1210,451-lid_height(),200,67+lid_height()),Rect2(1185,298,310,142)]
	var origins: Array[Vector2] = []
	var rays: Array[Vector2] = []
	var lengths: Array[float] = []
	var count := 40
	for i in range(count+1):
		var u := float(i)/float(count)
		var origin := source+Vector2(0,lerpf(-29.0,29.0,u))
		# Rays must all face away from the vertical screen. A ray pointing
		# behind it folds the first quad over itself as the light fans out.
		var ray := axis.rotated(lerpf(0.37,-0.90,u))
		origins.append(origin)
		rays.append(ray)
		lengths.append(reach)
	for obstacle in blockers:
		_clip_tv_rays(origins, rays, reach, lengths, obstacle)
	for i in range(count):
		var limit := minf(lengths[i],lengths[i+1])
		if limit < 0.2: continue
		var u0 := float(i) / count
		var u1 := float(i + 1) / count
		for j in range(SAMPLES):
			var d := limit * float(j) / float(SAMPLES - 1)
			vertices.append(origins[i] + rays[i] * d)
			vertices.append(origins[i + 1] + rays[i + 1] * d)
			colors.append(_tv_beam_color(u0, d / reach))
			colors.append(_tv_beam_color(u1, d / reach))
	# The table changes the reach of each strip, not its triangle order.
	if vertices.size() != beam_strip_vertices:
		beam_strip_vertices = vertices.size()
		beam_strip_indices.clear()
		for base in range(0, beam_strip_vertices, SAMPLES * 2):
			for n in range(base + 2, base + SAMPLES * 2, 2):
				beam_strip_indices.append_array(PackedInt32Array([n - 2, n - 1, n + 1, n - 2, n + 1, n]))
	var indices := beam_strip_indices.duplicate()
	# Light the near-facing surface of each blocker, without filling its shadow.
	for i in range(1,count):
		var d := lengths[i]
		if d >= reach or d < 2.0: continue
		var hit := origins[i]+rays[i]*d
		var c := _tv_beam_color(float(i) / count, d / reach)
		c.a *= 0.65
		var offset := rays[i].orthogonal() * 1.5
		var tip := hit + rays[i] * 5.0
		var n := vertices.size()
		vertices.append_array(PackedVector2Array([hit - offset, hit + offset, tip + offset, tip - offset]))
		colors.append_array(PackedColorArray([c, c, c, c]))
		indices.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	tv_beam = ArrayMesh.new()
	tv_beam.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _tv_beam_color(u: float, t: float) -> Color:
	var edge := smoothstep(0.0,lerpf(0.06,0.30,t),minf(u,1.0-u))
	return Color(Color.WHITE,0.34*edge*(1.0-smoothstep(0.0,1.0,t)))

func _clip_tv_rays(origins: Array[Vector2], rays: Array[Vector2], reach: float, lengths: Array[float], obstacle: Rect2) -> void:
	var corners := PackedVector2Array([obstacle.position, Vector2(obstacle.end.x, obstacle.position.y),
		obstacle.end, Vector2(obstacle.position.x, obstacle.end.y)])
	for i in origins.size():
		var origin := origins[i]
		if obstacle.has_point(origin): continue
		var end := origin + rays[i] * reach
		for edge in 4:
			var hit: Variant = Geometry2D.segment_intersects_segment(origin, end, corners[edge], corners[(edge + 1) % 4])
			if hit != null:
				var point: Vector2 = hit
				lengths[i] = minf(lengths[i], origin.distance_to(point))


func _draw_living_drawers() -> void:
	# Narrow chest under the living room shelves.
	rect(1012,330,54,87,"49343e")
	poly([Vector2(1012,330),Vector2(1066,330),Vector2(1073,337),Vector2(1019,337)],"ad8770")
	rect(1019,337,54,79,"77545a")
	for i in range(3):
		var y := 341+i*24
		_draw_sliding_drawer(1022,y,48,21,furniture_open.get(Vector2(1022,y),0.0))
	rect(1021,416,5,5,"302631")
	rect(1064,416,5,5,"302631")

func _daylight() -> float:
	return smoothstep(5.0,8.0,game_hour)*(1.0-smoothstep(17.0,20.0,game_hour))

func _mood_pool(center: Vector2, radii: Vector2, tint: Color, strength: float) -> void:
	ink.draw_set_transform((center+Vector2(0,ROOM_DROP))/pixel_size,0,radii/pixel_size)
	for i in range(18):
		var t := float(i)/18.0
		ink.draw_circle(Vector2.ZERO,1.0-t*0.92,Color(tint,strength*(0.025+0.075*t)))
	ink.draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)


func _update_furniture(dt: float) -> void:
	for zone in drawer_zones:
		var active: bool = zone.has_point(cursor) or zone.has_point(tap_zone)
		if zone.position.x < 590 and bedroom_reveal < 0.85: active = false
		furniture_open[zone.position] = move_toward(float(furniture_open.get(zone.position,0.0)),1.0 if active else 0.0,dt*4.0)
	var dx: float = clampf(cursor.x-previous_hover_cursor.x,-35.0,35.0)
	if previous_hover_cursor.x < -900 or cursor.x < -900: dx = 0.0
	var lamp_zone := Rect2(1496,220,80,220)
	var bedside_zone := Rect2(380,295,42,61)
	var chain_zone := Rect2(1543,260,30,38)
	var step: float = minf(dt,0.033)
	if lamp_zone.has_point(cursor):
		lamp_velocity += dx*0.003
		if not lamp_zone.has_point(previous_hover_cursor): lamp_velocity += 0.45
	if bedroom_reveal > 0.85 and bedside_zone.has_point(cursor):
		bedside_velocity += dx*0.006
		if not bedside_zone.has_point(previous_hover_cursor): bedside_velocity += 0.7
	if chain_zone.has_point(cursor) or chain_zone.has_point(previous_hover_cursor): chain_velocity += dx*0.055
	lamp_velocity += (-lamp_rock*45.0-lamp_velocity*7.0)*step
	bedside_velocity += (-bedside_rock*52.0-bedside_velocity*7.0)*step
	chain_velocity += (-chain_angle*32.0-chain_velocity*4.0)*step
	lamp_rock = clampf(lamp_rock+lamp_velocity*step,-0.055,0.055)
	bedside_rock = clampf(bedside_rock+bedside_velocity*step,-0.13,0.13)
	chain_angle = clampf(chain_angle+chain_velocity*step,-0.8,0.8)
	previous_hover_cursor = cursor
	# A swing too small to see has stopped.
	if absf(lamp_rock)+absf(lamp_velocity) < 0.00002:
		lamp_rock = 0.0
		lamp_velocity = 0.0
	if absf(bedside_rock)+absf(bedside_velocity) < 0.00002:
		bedside_rock = 0.0
		bedside_velocity = 0.0
	if absf(chain_angle)+absf(chain_velocity) < 0.0002:
		chain_angle = 0.0
		chain_velocity = 0.0

func _draw_sliding_drawer(x: float,y: float,w: float,h: float,amount: float) -> void:
	var d: float = amount*13.0
	rect(x,y,w,h,"392b35")
	if d > 0.1:
		poly([Vector2(x,y),Vector2(x+w,y),Vector2(x+w+3,y+d),Vector2(x+3,y+d)],"ab8170")
		poly([Vector2(x+4,y+2),Vector2(x+w-4,y+2),Vector2(x+w-1,y+d),Vector2(x+7,y+d)],"4c3940")
	rect(x+3*amount,y+d,w,h,"91696a")
	rect(x+2+3*amount,y+d+2,w-4,1,"b18a7b")
	rect(x+w*0.5-6+3*amount,y+d+h*0.43,12,3,"d1ad84")

func _draw_cabinet_open(x: float,y: float,w: float,h: float,amount: float,upper: bool) -> void:
	rect(x,y,w,h,"49343e")
	rect(x+4,y+4,w-8,h-8,"302832")
	for i in range(2):
		var sy: float = y+float(i+1)*(h-8.0)/2.0
		for j in range(3):
			var cx: float = x+12.0+j*(w-22.0)/3.0
			rect(cx,sy-11,9,10,"c4b8a7" if upper else "88786e")
			rect(cx,sy-11,9,2,"e3d5bc")
		rect(x+4,sy,w-8,3,"987361")
	_draw_hinged_leaf(Vector2(x,y),w,h,amount*0.88,1.0,1.0,Color("805d67"),true)


func _draw_bedroom_dresser() -> void:
	ink.draw_set_transform((DRESSER_HIT.position + Vector2(0, ROOM_DROP)) / pixel_size, 0, Vector2.ONE / pixel_size)
	var width := DRESSER_HIT.size.x
	rect(7, 90, 9, 8, "403039")
	rect(width - 16, 90, 9, 8, "403039")
	rect(3, 6, width - 6, 87, "63464c")
	rect(0, 0, width, 8, "ad8570")
	rect(0, 6, width, 2, "76545a")
	# Draw the top drawer last so it slides out over the lower drawers.
	_draw_sliding_drawer(8, 65, width - 16, 23, 0.0)
	_draw_sliding_drawer(8, 39, width - 16, 23, 0.0)
	_draw_sliding_drawer(8, 13, width - 16, 23, furniture_open.get(DRESSER_HIT.position, 0.0))


func _reset_props() -> void:
	ink.draw_set_transform(Vector2(0, ROOM_DROP) / pixel_size, 0, Vector2.ONE / pixel_size)


func _possessions(bedroom: bool) -> void:
	_reset_props()
	for prop in possessions:
		var area: Rect2 = prop.area
		if (area.position.x < 600) != bedroom: continue
		var point := Vector2(area.get_center().x, area.end.y).snapped(Vector2(2, 2))
		if prop.bag: Keepsakes.luggage(ink, point, prop.item)
		else: Keepsakes.keepsake(ink, point, prop.item)


func _bench() -> void:
	if fold <= 0: return
	_reset_props()
	var width := roundf(54 * fold)
	rect(1016, 332, 56 + width, 8, "48313b")
	rect(1016, 328, 56 + width, 6, "c6997c")
	rect(1020, 329, 46 + width, 3, "875654")
	for i in 5: rect(1021 + i * (9 + width / 5), 326, 7, 4, "e6be89")
	ink.draw_line(Vector2(1069, 358), Vector2(1069 + width, 340), Color("70505a"), 4)


func _bags() -> void:
	_reset_props()
	for i in mini(sealed, 3):
		Keepsakes.bundle(ink, Vector2(1248 + 49 * i, 464 - lid_height()), i)
	if sealed > 3:
		Keepsakes.number(ink, Vector2(1366, 440 - lid_height()), sealed)
