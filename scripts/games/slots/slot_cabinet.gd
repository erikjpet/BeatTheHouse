extends "res://scripts/games/machine_cabinet.gd"

const Art := preload("res://scripts/games/slots/slot_symbols.gd")
const SPIN_KEY := Rect2(613,456,268,60)
const PLUG_PORT := Rect2(407,456,83,60)
const MODELS := [
	["BUMPER DROP", "#ff6350","#ffdb78","#cc985f","#542125","BUMPER ALLEY"],
	["LANE MULTIBALL", "#ff962c","#57d9ff","#6299b3","#0a263e","LOCK BOTH LANES"],
	["FULL TABLE", "#38e6ff","#ff66ce","#9ca5d1","#211140","SUPER JACKPOT"],
	["BUFFALO HERITAGE", "#ffb744","#ff784a","#ce9842","#53251d","GOLD RUSH"],
	["BUFFALO WAYS", "#ff892f","#ffd777","#d19259","#511932","SUNSET WILDS"],
	["BUFFALO LINK ARENA", "#52f7ce","#ffca40","#bc8542","#103944","GOLD LINK"],
]
var art := Art.new()
var currency := "cash"
var model := -1
var edition := 0
var buffalo := false


func prepare(state: Dictionary, lit: bool) -> void:
	currency = str(state.get("wager_currency",currency))
	clock = float(state.get("slot_visual_time_msec",0)) * 0.001
	art.clock = clock
	winning = lit
	buffalo = state.get("slot_type_id","") == "buffalo"
	edition = maxi(0,["classic_3_reel","line_5x3","video_feature"].find(state.get("slot_format_id","")))
	var next := edition + (3 if buffalo else 0)
	if next == model:
		return
	model = next
	var style: Array = MODELS[model]
	theme = "deuces" if model in [1,3,5] else "neon"
	main = Color(style[1])
	second = Color(style[2])
	rim = Color(style[3])
	tint = Color(style[4])
	marquee = _sign(style[0])
	lamps = _build_lamps()


func shell(s, playing: bool) -> void:
	# The room is visible through the shoulders of each silhouette.
	var edge := 74 if edition==0 else 61
	var r := Rect2(edge,69,960-2*edge,476)
	s.draw_rect(r.grow(8),Color(DARK,0.52))
	panel(s,r.grow(4),rim,DARK)
	panel(s,r,tint.lightened(0.13),tint.darkened(0.5))
	match model:
		0,3:
			_wood(s,r)
		1:
			_arrows(s,r)
		2:
			_tubes(s,r)
		4:
			_canyon(s,r)
		5:
			_arena(s,r)
	_deck(s)
	_crown(s,playing)
	var screen := Rect2(94,85,772,351) if not playing else Rect2(94,72,772,364)
	inset(s,screen)
	key(s,Rect2(768,22,91,40),"LEAVE","","surface_back",-1,rim,true)


func _wood(s,r: Rect2) -> void:
	var oak := Color("#593126") if buffalo else Color("#713326")
	for i in 49:
		s.draw_rect(Rect2(r.position.x,78+8*i,r.size.x,2),Color(DARK,0.15))
	for d in [-1,1]:
		var x: float = 480+d*405
		var rail := Rect2(x-17,39,34,414)
		s.draw_rect(rail.grow(3),rim.darkened(0.48))
		panel(s,rail,oak.lightened(0.2),oak.darkened(0.41))
		s.draw_rect(rail.grow(-4),rim,false,2)
		for i in 12:
			var p := Vector2(x,75+i*31)
			if buffalo:
				s.draw_circle(p,10,DARK)
				s.draw_circle(p,8,rim)
				s.draw_circle(p,6,oak)
			else:
				s.draw_rect(Rect2(p-Vector2(8,10),Vector2(16,20)),DARK)
	s.live(func() -> void:
		var unlit := main.darkened(0.76)
		for x in [75.0,885.0]:
			for i in 12:
				var p := Vector2(x,75+i*31)
				if buffalo:
					lamp(s,p,4.1,GOLD,0.64+0.34*sin(i+clock*3))
				else:
					var lit := sin(i*1.3-clock*5)>0.0
					panel(s,Rect2(p-Vector2(6,8),Vector2(12,16)),WHITE if lit else main,second if lit else unlit))


func _arrows(s,r: Rect2) -> void:
	for d in [-1,1]:
		var x: float = 480+d*405
		var rail := Rect2(x-18,r.position.y,36,384)
		s.draw_rect(rail,DARK)
		s.draw_rect(rail,second,false,2)
	# Only the brightness changes while the arrows chase up the rails.
	var arrows: Array[Array] = []
	for j in 13:
		var bulbs: Array[Rect2] = []
		for x: float in [75.0,885.0]:
			for k in range(-2,3):
				bulbs.append(Rect2(x+k*5-2,85+28*j+absi(k)*5,4,6))
		arrows.append(bulbs)
	s.live(func() -> void:
		var ink: PaintLayers = s.ink
		for j in arrows.size():
			var c := Color(main if j%3 else second,0.2+0.8*pow((1+sin(j-clock*6))*0.5,2.0))
			ink.draw_rects(arrows[j],c))


func _tubes(s,r: Rect2) -> void:
	for d in [-1,1]:
		var x: float = 480+d*414
		for j in 3:
			var a := Vector2(x+d*(10-j*7),r.position.y+12*j)
			var points := PackedVector2Array([a,a+Vector2(0,102),a+Vector2(-d*15,117),a+Vector2(-d*15,290),a+Vector2(0,305),a+Vector2(0,365)])
			var c := main if j%2==0 else second
			s.draw_polyline(points,Color(c,0.18),9)
			s.draw_polyline(points,c,3)
			s.draw_polyline(points,WHITE,1)
			s.live(func() -> void:
				lamp(s,a+Vector2(-d*15,125+fposmod(clock*90+52*j,156)),4,c,1))


func _canyon(s,r: Rect2) -> void:
	for d in [-1,1]:
		var x: float = 480+d*405
		panel(s,Rect2(x-18,r.position.y,36,381),Color("#ef7228"),Color("#452148"))
		for i in 9:
			var p := Vector2(x,100+39*i)
			for k in 3:
				var size := 17-5*k
				var c: Color = [DARK,second,Color("#168684")][k]
				s.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*size,p+Vector2.RIGHT*size,p+Vector2.DOWN*size,p+Vector2.LEFT*size]),c)
	s.live(func() -> void:
		for x in [75.0,885.0]:
			for i in 9:
				lamp(s,Vector2(x,100+39*i),3.7,second,0.55+0.44*sin(clock*3-i)))


func _arena(s,r: Rect2) -> void:
	for d in [-1,1]:
		var x: float = 480+d*408
		s.draw_rect(Rect2(x-19,r.position.y,38,380),DARK)
		for j in [-1,1]:
			s.draw_rect(Rect2(x+j*18,77,3,364),rim)
	s.live(func() -> void:
		var shades := [main.darkened(0.6),second.darkened(0.6)]
		for i in 32:
			var c := main if i%4<2 else second
			var level := 0.5+0.5*sin(i*0.25-clock*4)
			var width := 9+roundi(19*level)
			for x in [72.0,888.0]:
				panel(s,Rect2(x-width/2,76+i*11,width,8),c.lightened(level*0.5),shades[0 if i%4<2 else 1]))


func inset(s, r: Rect2) -> void:
	s.draw_rect(r.grow(7),DARK)
	panel(s,r.grow(5),rim.darkened(0.5),rim.lightened(0.53))
	s.draw_rect(r.grow(3),DARK)
	s.draw_rect(r.grow(1),main)
	panel(s,r,tint.darkened(0.37),DARK)


func _deck(s) -> void:
	var foot := Rect2(57,448,846,76)
	s.draw_rect(foot.grow(6),DARK)
	panel(s,foot.grow(4),rim.lightened(0.54),rim.darkened(0.52))
	panel(s,foot,tint.lightened(0.22),tint.darkened(0.38))
	panel(s,Rect2(69,453,822,65),DARK,tint)
	s.draw_rect(Rect2(72,528,816,3),main)
	for x in [63,897]:
		for y in [455,516]:
			s.draw_circle(Vector2(x,y),4,DARK)
			s.draw_circle(Vector2(x,y-1),3,rim)
			s.draw_rect(Rect2(x-2,y-2,4,1),DARK)


func _crown(s, playing: bool) -> void:
	var r := Rect2(99,13,762,58)
	var box := Rect2(174,14,582,55)
	var center := box.get_center()
	match model:
		0:
			for i in 4:
				panel(s,Rect2(85+23*i,31-8*i,790-46*i,46+8*i),Color("#ffc368"),Color("#6e281b"))
			panel(s,box.grow(4),Color("#fffbce"),Color("#f9c473"))
			s.draw_rect(box,Color("#cc342c"),false,2)
			for d in [-1,1]:
				for i in 6:
					var p := center+Vector2(d*(199+i*14),0)
					s.draw_line(p+Vector2(-3,-18),p+Vector2(3,18),Color("#c63528"),6)
				var mark := center+Vector2(d*245,0)
				s.draw_circle(mark,27,Color("#ffe7ae"))
				art.draw(s,"BUMPER",Rect2(mark-Vector2.ONE*25,Vector2.ONE*50),box)
		1:
			r = r.grow(10)
			panel(s,r,rim,DARK)
			s.draw_rect(r.grow(-4),Color("#210c05"))
			s.draw_rect(r.grow(-6),main,false,1)
			var pairs: Array[Array] = []
			for i in 61:
				var x := 113+i*12
				var pair: Array[Rect2] = [Rect2(x,12,5,3), Rect2(x,67,5,3)]
				pairs.append(pair)
			s.live(func() -> void:
				var ink: PaintLayers = s.ink
				for i in pairs.size():
					var c := Color(main,0.6+0.4*sin(i+clock*5))
					ink.draw_rects(pairs[i],c))
		2:
			var cut := PackedVector2Array([Vector2(67,71),Vector2(121,12),Vector2(263,12),Vector2(296,4),Vector2(645,4),Vector2(667,12),Vector2(833,12),Vector2(887,71)])
			s.draw_colored_polygon(cut,DARK)
			s.draw_polyline(cut,main,3)
			s.live(func() -> void:
				for d in [-1,1]:
					for i in 7:
						var x: float = 465+d*(201+i*13)
						s.draw_line(Vector2(x,22),Vector2(x+d*20,61),Color(second,0.66+0.33*sin(i+clock*6)),5))
			for y in [12,63]:
				s.draw_rect(Rect2(279,y,370,2),Color(second,0.6))
		3:
			panel(s,r.grow(6),rim,Color("#532113"))
			panel(s,r,Color("#2b1914"),Color("#72472a"))
			for i in 2:
				s.draw_rect(Rect2(center.x-207,15+i*51,414,1),rim)
			for d in [-1,1]:
				var p := center+Vector2(d*247,0)
				s.draw_circle(p,30,DARK)
				s.draw_circle(p,28,rim)
				art.draw(s,"BUFFALO",Rect2(p-Vector2.ONE*29,Vector2.ONE*58),r.grow(3))
		4:
			r = r.grow(9)
			s.draw_rect(r,rim)
			_prairie(s,r.grow(-3))
			center.y -= 9
		5:
			r = Rect2(85,12,790,61)
			panel(s,r.grow(4),GOLD,Color("#81421a"))
			panel(s,r,Color("#062331"),DARK)
			s.live(func() -> void:
				for i in 32:
					lamp(s,Vector2(111+i*23,13),3,GOLD if i%2 else main,0.65+0.32*sin(clock*8+i))
				for d in [-1,1]:
					_prize_wheel(s,Vector2(465+d*264,41.5),27))
	var size := marquee.get_size()
	size.x=minf([382,518,344,406,472,456][model],size.x)
	var title := Rect2(center-size/2,size)
	s.draw_texture_rect(marquee,title,false)
	if model==1:
		for i in 12:
			s.draw_rect(Rect2(title.position.x,title.position.y+i*5,title.size.x,1),Color(DARK,0.6))
	if playing:
		s.live(func() -> void: lamp(s,Vector2(137,42),7,RED,0.62+0.35*sin(clock*9)))
	else:
		var stamp: String = ["EM","5 REELS","VIDEO","BRASS","WAYS","LINK"][model]
		s.draw_rect(Rect2(111,26,58,28),DARK)
		s.surface_label_centered_plain(stamp,Rect2(111,26,58,28),12,second)


func _prairie(s, r: Rect2) -> void:
	panel(s,r,Color("#71316a"),Color("#ff9b32"))
	var sun := r.position+Vector2(99,35)
	s.draw_circle(sun,26,Color("#ffde85"))
	for i in 3:
		s.draw_rect(Rect2(sun.x-27,sun.y+6*i,54,2),Color("#eb6d3a"))
	for i in 16:
		var x := r.position.x+i*47
		var h := 14+posmod(i*43,19)
		var y := r.end.y-h
		s.draw_colored_polygon(PackedVector2Array([Vector2(x,r.end.y),Vector2(x+13,y+5),Vector2(x+18,y),Vector2(x+40,y),Vector2(x+47,r.end.y)]),Color("#71313a"))
	s.draw_rect(Rect2(r.position.x,r.end.y-11,r.size.x,11),Color("#42192d"))
	s.live(func() -> void: _runners(s,r))


func _runners(s, r: Rect2) -> void:
	for i in 7:
		var x := r.position.x+23+fposmod(i*113+clock*41,r.size.x-46)
		var p := Vector2(x,r.end.y-10+sin(clock*14+i)*1.3)
		s.draw_rect(Rect2(p-Vector2(12,6),Vector2(20,10)),DARK)
		s.draw_circle(p+Vector2(5,-4),7,DARK)
		s.draw_circle(p+Vector2(13,-2),5,DARK)
		s.draw_line(p+Vector2(15,-3),p+Vector2(19,-8),DARK,2)
		for j in 4:
			var foot := p+Vector2(-10+j*5,2)
			s.draw_line(foot,foot+Vector2(4*sin(clock*14+i+j*3),6),DARK,2)


func _prize_wheel(s, p: Vector2, radius: float) -> void:
	s.draw_circle(p,radius+2,DARK)
	s.draw_circle(p,radius+1,GOLD)
	for i in 12:
		var a := i*PI/6+clock*0.38
		var c: Color = [main,Color("#cf3e24"),second,Color("#14444b")][i%4]
		s.draw_colored_polygon(PackedVector2Array([p,p+Vector2.from_angle(a)*radius,p+Vector2.from_angle(a+PI/6)*radius]),c)
	s.draw_circle(p,radius*0.52,DARK)
	s.draw_circle(p,radius*0.43,GOLD)
	lamp(s,p,4,main,0.99)


func _sign(title: String) -> Texture2D:
	if model==2:
		return _logo(title)
	var step := 5 if model!=1 else 6
	var img := Image.create(title.length()*step*6+12,58,false,Image.FORMAT_RGBA8)
	for layer in 3:
		for i in title.length():
			var glyph: Array = LETTERS.get(title[i],[])
			for y in glyph.size():
				for x in 5:
					var pos := Vector2i(7+(i*6+x)*step,7+y*6)
					if model==1:
						if layer==2:
							var lit: bool = (int(glyph[y])&(16>>x))!=0
							img.fill_rect(Rect2i(pos,Vector2i(5,5)),Color("#ffab37") if lit else Color("#431b0b"))
						continue
					if (int(glyph[y])&(16>>x))==0:
						continue
					if model==0:
						pos.x+=3-y
					var face := Color("#c62f24") if model==0 else Color("#ffefbc") if y<4 else Color("#ffbd51")
					if model==4:
						face = Color("#fff7dc")
						pos.y += 4
					var c: Color = [DARK,Color("#8c3c17") if model!=0 else WHITE,face][layer]
					var tile := Rect2i(pos+Vector2i(0,3 if layer==0 else 0),Vector2i(step,6))
					if model==3 and y in [0,6]:
						tile = tile.grow_individual(1,0,1,0)
					img.fill_rect(tile.grow(2-layer),c)
	return ImageTexture.create_from_image(img)


func handle(s, distance: float, ready: bool) -> void:
	const PULL := "slot_handle_pull_gesture"
	var hovered := ready and bool(s.surface_region_hovered(PULL,0))
	var travel := clampf(distance/48.0,0,1)
	var head := Vector2(930,199+travel*101)
	var post := Rect2(902,315,39,67)
	panel(s,post.grow(3),DARK,rim)
	panel(s,post,rim,DARK)
	s.draw_circle(Vector2(925,349),18,DARK)
	s.draw_circle(Vector2(925,349),14,rim)
	s.draw_line(Vector2(925,349),head,DARK,16)
	s.draw_line(Vector2(925,349),head,rim,11)
	s.draw_line(Vector2(923,349),head+Vector2.LEFT*2,WHITE,3)
	s.draw_circle(head,23,DARK)
	s.draw_circle(head,21,RED.darkened(0.48))
	s.draw_circle(head+Vector2.UP*3,18,RED if ready else RED.darkened(0.3))
	s.draw_circle(head+Vector2(-6,-10),6,WHITE if hovered else Color(WHITE,0.58))
	if ready:
		s.surface_add_drag_hit(Rect2(904,171,52,181),PULL,0)
		if travel<0.3:
			s.live(func() -> void:
				for i in 3:
					var p := Vector2(928,255+i*11)
					s.draw_polyline(PackedVector2Array([p-Vector2(8,6),p,p+Vector2(8,-6)]),Color(GOLD,0.65+0.33*sin(clock*5-i)),3))


func meter(s, rect: Rect2, label: String, value: String, color: Color) -> void:
	s.draw_rect(rect,DARK)
	s.draw_rect(rect,Color(rim,0.46),false,1)
	s.surface_label_centered_plain(label,Rect2(rect.position+Vector2(3,3),Vector2(rect.size.x-6,14)),11,rim.lightened(0.45))
	s.surface_label_centered_plain(value,Rect2(rect.position+Vector2(4,16),Vector2(rect.size.x-8,rect.size.y-17)),22,color)
