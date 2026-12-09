extends Control
## One authored survey shared by the route sheet and journey playback.
const SIZE := Vector2(800, 388)
const ALLEY := Vector2(94, 276)
const CASINO := Vector2(727, 68)
const MATCHBOOK := 310
const MARQUEE := 122
const SIGNAL := 322
const DEPOT := 481
const PAPER := Color("#efe8c9")
const ASPHALT := Color("#263237")
const SIDEWALK := Color("#636766")
const CURB := Color("#9b9b86")
const ROOFS := [Color("#526a74"), Color("#926c69"), Color("#4c7167"), Color("#87765e")]

static func serves(origin: String, destination: String) -> bool:
	return origin == "back_alley" and destination == "gas_station_casino"

static func legs(mode: String) -> Array:
	var start := ALLEY
	var end := CASINO
	if mode == "walk":
		return [PackedVector2Array([start, Vector2(94,293), Vector2(307,293), Vector2(307,106), Vector2(666,106), Vector2(666,68), end])]
	if mode == "bus":
		return [
			PackedVector2Array([start, Vector2(94,291), Vector2(170,291), Vector2(170,305)]),
			PackedVector2Array([Vector2(170,305), Vector2(DEPOT,305), Vector2(DEPOT, MARQUEE+4), Vector2(598,MARQUEE+4),Vector2(609,134),Vector2(625,134)]),
			PackedVector2Array([Vector2(625,134), Vector2(625,144), Vector2(606,144), Vector2(606,100), Vector2(666,100), Vector2(666,68), end])]
	return [
		PackedVector2Array([start,Vector2(94,305)]),
		PackedVector2Array([Vector2(94,305),Vector2(SIGNAL,305),Vector2(SIGNAL,MARQUEE+4),Vector2(657,MARQUEE+4),Vector2(657,82),Vector2(708,82)]),
		PackedVector2Array([Vector2(708,82),Vector2(727,82),end])]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,SIZE), Color("#253534"))
	# Raised blocks cast a single short shadow to the southeast throughout the sheet.
	for block: Rect2 in [Rect2(-6,-6,309,104), Rect2(345,-8,110,108), Rect2(503,-5,104,103),
			Rect2(-4,147,305,141), Rect2(345,147,109,139), Rect2(505,147,287,142),
			Rect2(-4,332,302,65), Rect2(345,333,113,60)]:
		draw_rect(block, Color("#39423e"))
		draw_rect(block.grow(-3), Color("#434944"), false, 1)
	_road(Vector2(-20,MARQUEE),Vector2(820,MARQUEE),34)
	_road(Vector2(SIGNAL,-20),Vector2(SIGNAL,405),22)
	_road(Vector2(DEPOT,-20),Vector2(DEPOT,405),24)
	_road(Vector2(-20,MATCHBOOK),Vector2(820,MATCHBOOK),22)
	# Repave junction centers after the curb strokes.
	for x in [SIGNAL, DEPOT]:
		for y in [MARQUEE, MATCHBOOK]:
			draw_rect(Rect2(x-19,y-15,38,30), ASPHALT)
	for x in [52,253,363,410,525,566,728,770]:
		draw_line(Vector2(x,121),Vector2(x+14,121),Color("#ba995d"),1.4)
		draw_line(Vector2(x,124),Vector2(x+14,124),Color("#ba995d"),1)
	for x in [SIGNAL-25, SIGNAL+21, DEPOT-25, DEPOT+21,606]:
		for y in range(108,138,5):
			draw_rect(Rect2(x,y,5,2),Color("#a5aaa0"))
	for y in [164,193,227,258]:
		for x in [SIGNAL, DEPOT]:
			draw_line(Vector2(x,y),Vector2(x,y+12),Color("#888c78"),1)
	for x in range(14,300,36):
		draw_rect(Rect2(x,308,11,1),Color("#8a927f"))
	# West End row houses, pocket gardens and the service court.
	for i in 6:
		var x := 8 + i*48
		_roof(Rect2(x,16+(i%2)*8,36,49), i, true)
		_tree(Vector2(x+9,81+(i%2)*5), 5)
	for i in 6:
		var x := 8+i*48
		draw_rect(Rect2(x+13,68,11,10),Color("#837a67"))
		draw_line(Vector2(x+1,72),Vector2(x+1,91),Color("#928e78"),1)
	for i in 4:
		_roof(Rect2(8+i*64,156,54,42+(i%2)*9), i+1, true)
	_roof(Rect2(12,223,68,55),2,true)
	_roof(Rect2(109,222,75,52),1,true)
	_roof(Rect2(207,227,82,49),0,false)
	draw_rect(Rect2(84,212,17,78),Color("#3c4645"))
	for y in range(219,272,10):
		draw_rect(Rect2(87,y,2,4), Color("#788077"))
	# The old cinema has a stepped parapet and a lamp-lined marquee.
	_roof(Rect2(353,18,89,62),0,false)
	draw_rect(Rect2(365,70,64,13),Color("#493c47"))
	draw_rect(Rect2(370,75,55,10),Color("#b36970"))
	draw_rect(Rect2(375,78,45,9),Color("#d19a85"))
	for x in range(372,425,5):
		draw_circle(Vector2(x,83),1.2,Color("#ffe1a3"))
	draw_string(ThemeDB.fallback_font,Vector2(378,77),"RIALTO",HORIZONTAL_ALIGNMENT_LEFT,-1,10,PAPER)
	_roof(Rect2(513,22,82,62),1,false)
	_roof(Rect2(350,154,93,53),3,true)
	_roof(Rect2(354,225,87,54),0,false)
	# Fenced half courts beside the repair sheds.
	var court := Rect2(670,254,93,32)
	draw_rect(court.grow(2),Color("#758778"))
	draw_rect(court,Color("#476659"))
	draw_rect(court.grow(-3),Color("#bdbaa0"),false,1)
	draw_line(Vector2(716,257),Vector2(716,282),Color("#aeb39a"),1)
	draw_arc(Vector2(716,270),5,0,TAU,16,Color("#b1b69c"),1)
	for x in [673,762]:
		draw_arc(Vector2(x,270),10,-PI/2 if x==673 else PI/2,PI/2 if x==673 else 1.5*PI,16,Color("#c7ba97"),1)
	# Motor Row repair sheds and marked parking bays.
	_roof(Rect2(510,152,116,62),2,false)
	_roof(Rect2(644,153,135,51),1,false)
	for x in range(520,772,19):
		draw_line(Vector2(x,252),Vector2(x+6,233),Color("#858575"),1)
	for x in [532,568,643,720,759]:
		_parked(Vector2(x,242), x)
	for p in [Vector2(292,160),Vector2(291,212),Vector2(19,286),Vector2(438,275),Vector2(537,272),Vector2(573,275),Vector2(784,228)]:
		_tree(p,7)
	# Gas forecourt entrance, canopy, two pump islands, and lit shop frontage.
	draw_rect(Rect2(613,9,180,91),Color("#726a58"))
	draw_rect(Rect2(620,13,168,82),Color("#585b54"))
	draw_rect(Rect2(644,88,25,24),Color("#595c54"))
	_roof(Rect2(694,14,87,48),0,false)
	draw_rect(Rect2(693,58,89,7),Color("#c0745f"))
	for x in range(699,779,11):
		draw_rect(Rect2(x,59,7,3),Color("#f2c988"))
	draw_rect(Rect2(722,64,11,7),Color("#e3d6ab"))
	for x in [634,660]:
		draw_rect(Rect2(x,57,7,8),Color("#d18167"))
	draw_rect(Rect2(622,35,58,18),Color("#332e30"))
	draw_rect(Rect2(620,31,58,18),Color("#d1c69f"))
	draw_rect(Rect2(620,43,58,6),Color("#ae524c"))
	for x in range(624,674,7):
		draw_rect(Rect2(x,34,3,7), Color("#eee0b0"))
	_shelter(Vector2(170,291))
	_shelter(Vector2(625,146))
	# Freestanding price pylon at the entrance to the forecourt.
	draw_rect(Rect2(676,79,3,17),Color("#bbc2ae"))
	draw_rect(Rect2(671,73,17,13),Color("#304342"))
	draw_rect(Rect2(671,73,17,3),Color("#df876c"))
	draw_rect(Rect2(674,79,10,2),Color("#f9bd78"))
	for light in [Vector2(303,104),Vector2(342,139),Vector2(149,287),Vector2(588,141),Vector2(679,97)]:
		draw_circle(light,9,Color("#ffc478",0.08))
		draw_circle(light,5,Color("#ffd590",0.14))
		draw_rect(Rect2(light-Vector2(1,1),Vector2(3,2)),PAPER)
	for i in 4:
		_roof(Rect2(10+i*70,344,57,47),i,false)
	_roof(Rect2(350,345,87,37),2,false)
	# The southern rail cut gives this block a landmark visible from either end.
	for y in [350,371]:
		draw_line(Vector2(510,y),Vector2(806,y-15),Color("#202d30"),11)
		for x in range(512,802,9):
			var ty := float(y)-(x-510)*0.05
			draw_line(Vector2(x,ty-5),Vector2(x+1,ty+5),Color("#83675d"),2)
		for dy in [-3,3]:
			draw_line(Vector2(510,y+dy),Vector2(806,y-15+dy),Color("#ad9984"),1)
	_street_text(Vector2(84,119),"MARQUEE AVENUE")
	_street_text(Vector2(195,323),"MATCHBOOK LANE")
	draw_set_transform(Vector2(317,246),-PI/2,Vector2.ONE)
	_street_text(Vector2.ZERO,"SIGNAL ST")
	draw_set_transform(Vector2(478,246),-PI/2,Vector2.ONE)
	_street_text(Vector2.ZERO,"DEPOT ST")
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _road(a: Vector2, b: Vector2, width: float) -> void:
	draw_line(a,b,Color("#1b282b"),width+15)
	draw_line(a,b,SIDEWALK,width+11)
	draw_line(a,b,CURB,width+2)
	draw_line(a,b,ASPHALT,width)

func _roof(r: Rect2, variant: int, house: bool) -> void:
	var base: Color = ROOFS[variant % ROOFS.size()]
	draw_rect(Rect2(r.position+Vector2(4,6),r.size),Color("#25302f"))
	draw_rect(r,base.darkened(0.42))
	var inset := r.grow(-3)
	draw_rect(inset,base)
	draw_line(inset.position,Vector2(inset.end.x,inset.position.y),base.lightened(0.24),2)
	if house:
		draw_rect(Rect2(inset.position,Vector2(inset.size.x,inset.size.y*0.48)),base.lightened(0.12))
		var mid := r.get_center().y
		draw_line(Vector2(inset.position.x,mid),Vector2(inset.end.x,mid),base.darkened(0.35),2)
		for x in range(int(r.position.x)+7,int(r.end.x)-3,10):
			draw_line(Vector2(x,r.position.y+5),Vector2(x,mid-1),base.lightened(0.17),1)
		draw_rect(Rect2(r.position+Vector2(7,6),Vector2(5,7)),Color("#977568"))
	else:
		for x in range(int(r.position.x)+10,int(r.end.x)-4,12):
			draw_line(Vector2(x,inset.position.y+2),Vector2(x,inset.end.y-2),base.darkened(0.14),1)
		var unit := Rect2(r.position+Vector2(9,9),Vector2(17,11))
		draw_rect(unit,base.darkened(0.4))
		draw_rect(unit.grow(-1),base.lightened(0.18))
		for x in [5,11]:
			draw_circle(unit.position+Vector2(x,5.5),3,base.darkened(0.36))
	for x in range(int(r.position.x)+7,int(r.end.x)-4,14):
		draw_rect(Rect2(x,r.end.y-2,6,2),Color("#baab80") if x%3 else Color("#859d99"))

func _tree(p: Vector2, radius: float) -> void:
	draw_circle(p+Vector2(2,3),radius+1,Color("#26322e"))
	draw_circle(p,radius,Color("#495f50"))
	draw_circle(p-Vector2(1,2),radius*0.68,Color("#5d735b"))

func _parked(p: Vector2, tint: int) -> void:
	draw_rect(Rect2(p-Vector2(3,6),Vector2(7,13)), ROOFS[tint%4].lightened(0.36))
	draw_rect(Rect2(p-Vector2(2,3),Vector2(5,4)),Color("#283b40"))

func _shelter(p: Vector2) -> void:
	draw_rect(Rect2(p-Vector2(12,3),Vector2(19,5)),Color("#253437"))
	draw_rect(Rect2(p-Vector2(13,6),Vector2(19,5)),Color("#77b6ab"))
	draw_rect(Rect2(p+Vector2(9,-5),Vector2(3,6)),Color("#dbaa6b"))

func _street_text(p: Vector2, caption: String) -> void:
	draw_string(ThemeDB.fallback_font,p,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("#d3ceaf"))
