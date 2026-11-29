extends RefCounted

# Bed cells and seconds. A damped, small-angle pendulum about a moving trolley.
# The raised suspension has an approximately one-second free period.
const OMEGA := 6.4
const DAMPING := 1.65
# Fraction of trolley velocity changes transmitted to the suspended head.
const SWING_RESPONSE := 0.84
const CONTACT_MS := 780
const LIFT_MS := CONTACT_MS + 900
# Keyframe where the fingers reach the bed on the authored animation curve.
const CONTACT := 0.38
const LOWER_STEPS := 48

static func phase_progress(m: Dictionary, now: int) -> float:
	var start := int(m.get("started",now))
	var end := int(m.due)
	if m.phase == "lift" and m.has("contact_time"):
		# Use the round's recorded contact so an in-flight save keeps its original descent.
		var contact := int(m.contact_time)
		if now < contact:
			return CONTACT * clampf(float(now-start)/maxi(1,contact-start),0,1)
		return lerpf(CONTACT,1.0,clampf(float(now-contact)/maxi(1,end-contact),0,1))
	return clampf(float(now-start)/maxi(1,end-start),0,1)

static func reset(m: Dictionary, now: int) -> void:
	m.motion_time = now
	m.swing_x = 0.0
	m.swing_y = 0.0
	m.speed_x = 0.0
	m.speed_y = 0.0
	m.drive_x = 0.0
	m.drive_y = 0.0
	m.erase("drop_path")

static func offset(m: Dictionary) -> Vector2:
	return Vector2(m.get("swing_x",0.0),m.get("swing_y",0.0))

static func coast(q: float, v: float, dt: float) -> Vector2:
	var w := sqrt(OMEGA*OMEGA - DAMPING*DAMPING)
	var sn := sin(w*dt) / w
	var cs := cos(w*dt)
	return exp(-DAMPING*dt) * Vector2(q*cs + (v+DAMPING*q)*sn, v*cs - (OMEGA*OMEGA*q+DAMPING*v)*sn)

# Changing trolley speed gives the suspended head the opposite relative impulse.
# Split at the hard stop so pushing into a wall cannot continuously pump the claw.
static func advance_axis(pos: float, q: float, v: float, old_drive: float, drive: float,
		dt: float, lo: float, hi: float) -> Vector4:
	var travel := dt
	if drive > 0: travel = clampf((hi-pos)/drive,0,dt)
	elif drive < 0: travel = clampf((lo-pos)/drive,0,dt)
	var swing := coast(q,v+(old_drive-drive)*SWING_RESPONSE,travel)
	pos = clampf(pos+drive*travel,lo,hi)
	if (drive > 0 and pos >= hi) or (drive < 0 and pos <= lo):
		swing = coast(swing.x,swing.y+drive*SWING_RESPONSE,dt-travel)
		drive = 0.0
	return Vector4(pos,swing.x,swing.y,drive)

static func advance(m: Dictionary, until: int, drive: Vector2, lo: Vector2, hi: Vector2) -> void:
	var dt := maxf(0,(until-int(m.get("motion_time",until)))*0.001)
	var x := advance_axis(m.x,m.get("swing_x",0),m.get("speed_x",0),m.get("drive_x",0),drive.x,dt,lo.x,hi.x)
	var y := advance_axis(m.y,m.get("swing_y",0),m.get("speed_y",0),m.get("drive_y",0),drive.y,dt,lo.y,hi.y)
	m.merge({"motion_time":maxi(until,int(m.get("motion_time",until))),"x":x.x,"y":y.x,"swing_x":x.y,"swing_y":y.y,
		"speed_x":x.z,"speed_y":y.z,"drive_x":x.w,"drive_y":y.w},true)

# Pay out the cable through descent. Angular momentum L²θ' gives
# (L²θ')' = -gLθ - 2bL²θ'. Length is in units of retracted cable length.
# Save numeric samples so the renderer, pickup check and a reloaded play use
# exactly the same path even when a frame misses the contact instant.
static func begin_drop(m: Dictionary) -> void:
	var theta := offset(m)
	var momentum := Vector2(m.get("speed_x",0),m.get("speed_y",0))
	var samples := [theta.x,theta.y]
	var dt := CONTACT_MS * 0.001 / LOWER_STEPS
	for i in LOWER_STEPS:
		var t := (i+0.5)/LOWER_STEPS
		var length := 1.0 + 3.0*smoothstep(0,1,t)
		momentum += (-OMEGA*OMEGA*length*theta - 2.0*DAMPING*momentum)*dt
		theta += momentum/(length*length)*dt
		var displacement := theta*(1.0 + 3.0*smoothstep(0,1,(i+1.0)/LOWER_STEPS))
		samples.append(displacement.x)
		samples.append(displacement.y)
	m.drop_path = samples

static func drop_offset(m: Dictionary, progress: float) -> Vector2:
	var path: Array = m.get("drop_path",[])
	if path.is_empty(): return Vector2.ZERO
	var sample := clampf(progress/CONTACT,0,1)*LOWER_STEPS
	var i := floori(sample)*2
	var a := Vector2(path[i],path[i+1])
	if i+3 < path.size():
		return a.lerp(Vector2(path[i+2],path[i+3]),fmod(sample,1.0))
	return a*(1.0-smoothstep(0.48,1.0,progress))
