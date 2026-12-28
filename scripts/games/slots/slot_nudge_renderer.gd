extends RefCounted
## The bonus coin is the next face on the last drum. A press changes
## only that drum's remaining travel, starting on the frame the player saw.

const Token := preload("res://scripts/games/slots/slot_token.gd")
const Cabinet := preload("res://scripts/games/slots/slot_cabinet.gd")
const MINT := Color("#81ffca")


static func apply(sig: Dictionary, state: Dictionary, plan: Dictionary, ms: int) -> void:
	var spring: Dictionary = plan.get("spring", {})
	var hit: Dictionary = plan.get("nudge", {})
	if sig.result_reveal_ready or sig.reel_motion.is_empty() or (not spring.has("bell") and not hit.has("height")):
		return
	var pressed := not hit.is_empty()
	var frame := ms if pressed else int(state.get("slot_spin_elapsed_msec", ms))
	var sample := hit if pressed else Token.sample(spring, mini(frame,int(spring.end)))
	var release := frame if pressed else frame - int(spring.end)
	var win: bool = hit.skill_outcome == "perfect" if pressed else state.slot_win_kind == "feature"
	var last: Dictionary = sig.reel_motion.back()
	var rows := int(state.slot_row_count)
	var lift := float(rows - rows/2) if hit.get("again",false) else float(sample.height)
	var live := not pressed and Token.open_at(spring, frame)
	sig["peek"] = true
	sig["nudge_live"] = live
	sig["cue"] = live and frame >= int(spring.bell) and sample.skill_outcome == "perfect"
	sig["listen"] = not pressed and frame >= int(spring.start)-350 and release < 0
	if sig.listen:
		var bell := int(spring.bell)
		sig["wind"] = smoothstep(float(spring.start)-200.0, float(bell), float(frame))
		sig["flash"] = clampf(float(frame-bell)/float(int(spring.end)-Token.SLIP_MSEC-bell),0.0,1.0)
	sig["nudge_result"] = hit
	sig["strike_sec"] = release*0.001
	sig["hide_locks"] = release < roundi(Token.SNAP_SEC*1000)
	if release >= 0:
		var target := float(rows - rows/2) if win else 0.0
		var t := release * 0.001
		var p := clampf(t / Token.SNAP_SEC,0.0,1.0)
		var q := clampf((t-Token.SNAP_SEC)/Token.SETTLE_SEC,0.0,1.0)
		lift = lerpf(lift,target,1.0-pow(1.0-p,3))
		lift += sin(q*TAU)*(1.0-q)*0.085*(1.0 if win else -1.0)
		last["phase"] = "settled" if q >= 1.0 else "settle"
		last["scroll_cells"] = 0.0
		last["blur"] = 0.24*sin(p*PI)
	last["scroll_cells"] = float(last.scroll_cells)+lift
	if pressed and spring.get("again",false):
		# The cabinet is still rocking. One more shove, on the next bell.
		var open := Token.open_at(spring,frame)
		var bell := int(spring.bell)
		sig["encore"] = open
		sig["nudge_live"] = open
		sig["cue"] = open and frame >= bell and Token.sample(spring,frame).skill_outcome == "perfect"
		sig["wind"] = smoothstep(float(spring.start),float(bell),float(frame))
		sig["flash"] = clampf(float(frame-bell)/float(int(spring.end)-Token.SLIP_MSEC-bell),0.0,1.0)


# How far the reels jump when a shoulder hits the cabinet.
static func jolt(sig: Dictionary) -> Vector2:
	var hit: Dictionary = sig.get("nudge_result",{})
	if hit.is_empty():
		return Vector2.ZERO
	var t := maxf(0.0,float(sig.strike_sec))
	var tilt: bool = hit.get("again",false) and hit.skill_outcome != "perfect"
	var power := (17.0 if tilt else 10.0)*exp(-t*(5.0 if tilt else 9.0))
	return Vector2(sin(t*58.0),cos(t*43.0)*0.3)*power if power > 0.3 else Vector2.ZERO


# Shock rings off the side that took the shove, and the lens on the shoulder.
static func impact(s, sig: Dictionary, eyes: Array, now: int) -> void:
	var hit: Dictionary = sig.get("nudge_result",{})
	var t := float(sig.get("strike_sec",9.0))
	if not hit.is_empty() and t >= 0.0 and t < 0.42 and not s.reduce_motion:
		var light := MINT if hit.skill_outcome=="perfect" else Cabinet.RED
		for i in 3:
			var p := t/0.42-i*0.16
			if p > 0.0:
				s.draw_arc(Vector2(66,300),24+130*p,-1.1,1.1,28,Color(light,(1.0-p)*0.8),6.0*(1.0-p)+1.0)
	if sig.get("nudge_live",false) and Token.Sight.watching(eyes,now,Token.SHOVE):
		var pink: Color = Token.Sight.LASER
		s.draw_rect(Token.SHOVE.grow_individual(-2,-4,-2,-4),pink,false,2)
		var tag := Rect2(Token.SHOVE.position+Vector2(0,-22),Vector2(140,20))
		s.draw_rect(tag,Cabinet.DARK)
		s.surface_label_centered_plain("ON CAMERA  +%d"%Token.SEEN_HEAT,tag,12,pink.lightened(0.35))


# Clip the gold rim to the reel glass. The stamp uses the same full-size
# target as the final symbol so the coin never shrinks to fit the peek.
static func draw_coin(s, cab: Cabinet, face: Rect2, clip: Rect2, symbol: String, lit: bool) -> void:
	var stamp := cab.art.stamp_rect(face)
	var r := minf(stamp.size.x,stamp.size.y)*0.5
	var c := stamp.get_center()
	var edge := clampf((c.y-clip.end.y+2)/r,-1.0,1.0)
	var arc := acos(edge)
	if arc > 0.0:
		s.draw_arc(c,r-1,-PI*0.5-arc,-PI*0.5+arc,48,Cabinet.GOLD if lit else Color("#b77823"),4)
		s.draw_arc(c,r-3,-PI*0.5-arc,-PI*0.5+arc,48,Cabinet.WHITE if lit else Cabinet.GOLD,2)
	cab.art.draw(s,symbol,stamp,clip)


# A flash at the rim, then four lit corners that stay put while the last drum rolls.
static func landing(s, cab: Cabinet, face: Rect2, age: float, waiting: bool) -> void:
	var light := Cabinet.GOLD if cab.buffalo else Color("#54eaff")
	var center := face.get_center()
	var radius := minf(face.size.x, face.size.y) * 0.5
	var fade := 1.0 if waiting else 1.0 - smoothstep(0.26, 0.48, age)
	var pop := 0.0 if s.reduce_motion else 1.0 - smoothstep(0.0, 0.32, age)
	var length := radius * (0.34 + pop * 0.22)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := center + Vector2(x, y) * (face.size * 0.5 - Vector2(5, 5))
			var path := PackedVector2Array([corner - Vector2(x * length, 0), corner, corner - Vector2(0, y * length)])
			s.draw_polyline(path, Color(Cabinet.DARK, fade), 8)
			s.draw_polyline(path, Color(light.lerp(Cabinet.WHITE, pop), fade), 4)
	if pop <= 0.0:
		return
	s.draw_rect(face.grow(-3), Color(light, pop * 0.55), false, 6)
	# Kick sparks out along the diagonals, clear of the printed symbol.
	for i in 4:
		var ray := Vector2.from_angle(PI * (0.25 + 0.5 * i))
		var tip := center + ray * radius * (1.26 - 0.28 * pop)
		var tail := tip - ray * radius * 0.22 * pop
		s.draw_line(tail, tip, Color(light, pop), 7)
		s.draw_line(tail, tip, Color(Cabinet.WHITE, pop), 3)


# Use the visible tile for the cue, catch frame and sparks, including the bounce.
static func drum_lights(s, cab: Cabinet, sig: Dictionary, drum: Rect2, token_face: Rect2, last: int) -> void:
	if sig.get("listen",false) or sig.get("encore",false):
		if last != 0:
			s.draw_rect(drum,Color(Cabinet.DARK,0.27 if sig.cue else 0.12*sig.wind))
			return
		var gap := drum.size.x*0.5
		var center := token_face.get_center() if token_face.has_area() else Vector2(drum.get_center().x,drum.end.y)
		var bright: bool = sig.cue
		var color := Cabinet.WHITE if bright else Cabinet.GOLD
		var power := 1.0-float(sig.flash) if bright else 0.45*float(sig.wind)
		s.draw_rect(drum.grow(-2),Color(Cabinet.GOLD,power*0.4),false,10)
		s.draw_rect(drum,color,false,4)
		for side in [-1,1]:
			var x: float = center.x + side*(gap-4)
			# Chase lights meet at the coin, then flare out at the strike.
			var y := lerpf(drum.position.y+7,center.y,float(sig.wind))
			cab.lamp(s,Vector2(x,y),5.0+power*3.0,Cabinet.GOLD,0.8)
			if bright:
				var tip := center + Vector2(side*(gap-17-6*sin(PI*sig.flash)),0)
				_chevron(s,tip,side,14,Cabinet.GOLD)
				cab.lamp(s,Vector2(x,drum.end.y-7),7,Cabinet.GOLD,1.0)
		return
	var result: Dictionary = sig.get("nudge_result",{})
	if result.is_empty():
		return
	var caught: bool = result.skill_outcome=="perfect"
	if last > (2 if caught else 0):
		return
	var age := float(sig.strike_sec)-last*0.065
	if age < 0.0:
		return
	var light := MINT if caught else Cabinet.RED
	var fade := 1.0-smoothstep(0.36,0.86,age)
	var face := token_face if caught else drum
	if not face.has_area():
		return
	var center := face.get_center()
	s.draw_rect(face,Color(light,0.34*exp(-age*10.0)))
	s.draw_rect(face.grow(-3),Color(Cabinet.DARK,fade*0.8),false,7)
	s.draw_rect(face.grow(-3),Color(light,fade),false,4)
	for side in [-1,1]:
		for edge in [-1,1]:
			var corner := center + Vector2(side,edge)*(face.size*0.5-Vector2(6,6))
			cab.lamp(s,corner,6,light,fade)
	if caught:
		_sparks(s,face,age)
	else:
		var fall := minf(1.0,age/0.32)
		for side in [-1,1]:
			for i in 3:
				var q := Vector2(center.x+(face.size.x*0.5-9)*side,lerpf(center.y,face.end.y-10,fall)-i*13)
				s.draw_rect(Rect2(q-Vector2(3,4),Vector2(6,8)),Color(light,(1.0-fall)*(1.0-i*0.24)))


static func _sparks(s, face: Rect2, age: float) -> void:
	for i in 10:
		var p := clampf((age-0.055*(i%3))/0.51,0.0,1.0)
		if p <= 0 or p >= 1:
			continue
		var angle := i*TAU/10+0.21
		var pos := face.get_center()+Vector2.from_angle(angle)*face.size*(0.26+0.31*(1.0-pow(1-p,3)))
		var size := sin(p*PI)*(6 if i%2 else 10)
		s.draw_circle(pos,size*0.85,Color(Cabinet.GOLD,0.39))
		s.draw_line(pos-Vector2.UP*size,pos+Vector2.UP*size,Cabinet.WHITE,3)
		s.draw_line(pos-Vector2.RIGHT*size*0.62,pos+Vector2.RIGHT*size*0.62,Cabinet.WHITE,2)


static func _chevron(s, tip: Vector2, side: int, size: float, color: Color) -> void:
	var path := PackedVector2Array([tip+Vector2(side,-1)*size,tip,tip+Vector2(side,1)*size])
	s.draw_polyline(path,Cabinet.DARK,9)
	s.draw_polyline(path,color,5)


static func draw_key(s, cab: Cabinet, sig: Dictionary, key: Rect2) -> void:
	if sig.listen or sig.get("encore",false):
		var lit: bool = sig.cue
		var word := "SHOVE" if sig.get("encore",false) else "NUDGE"
		cab.key(s,key,word+(" NOW" if lit else " AGAIN" if word=="SHOVE" else ""),"" if lit else "A miss tilts it" if word=="SHOVE" else "Press on the bell","slot_nudge" if sig.nudge_live else "",0,
			Cabinet.GOLD if lit else Cabinet.STEEL.lightened(0.27),true,true)
		if lit:
			s.draw_rect(key.grow(2),Cabinet.WHITE,false,3)
			for side in [-1,1]:
				for i in 2:
					var dx: float = side*(key.size.x*0.5-34+15*i-7*sin(PI*sig.flash))
					_chevron(s,key.get_center()+Vector2(dx,-2),side,10,Cabinet.WHITE)
		return
	# Keep the result in the pressed key without registering a second action.
	var caught: bool = sig.nudge_result.skill_outcome=="perfect"
	var light := MINT if caught else Cabinet.RED
	var t := float(sig.strike_sec)
	var r := key.grow(-4)
	r.position.y += 3.0*exp(-t*16.0)
	s.draw_rect(key,Cabinet.DARK)
	cab.panel(s,r,light.darkened(0.75),Cabinet.DARK)
	s.draw_rect(r,light,false,3)
	var center := r.get_center()
	var mark := center - Vector2(105,0)
	var radius := 14.0+4.0*sin(minf(t*16.0,PI))
	s.draw_circle(mark,radius,light)
	if caught:
		s.draw_polyline(PackedVector2Array([mark+Vector2(-8,0),mark+Vector2(-2,6),mark+Vector2(8,-6)]),Cabinet.DARK,4)
	else:
		for side in [-1,1]:
			var d := Vector2(6,6*side)
			s.draw_line(mark-d,mark+d,Cabinet.DARK,4)
	var again: bool = sig.nudge_result.get("again",false)
	s.surface_label_centered_plain(str(sig.nudge_result.get("extra","")) if again and caught else "GOT IT!" if caught else "TILT" if again else "MISSED",r.grow_individual(-36,0,0,0),18 if again else 23,light)
