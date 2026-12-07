extends RefCounted

# The crimp can wander along the player's stroke within this top band.
const WIDTH := 144
const RADIUS := 8.0
const SEAM_Y := 0.106
const LOW := 0.068
const HIGH := 0.148
const CORNER_GRIP := 0.15
const EDGE := 0.025
const GLOW := [Color("#93bbd3"),Color("#ffbd49"),Color("#cc8bff")]
var foil_count: int
var side := 0
var dimensions: Vector2i
var field := PackedByteArray()
var texture: ImageTexture
var dirty := true
var tip := Vector2(EDGE,SEAM_Y)
var direction := Vector2.RIGHT
var progress := 0.0
var has_cut := false

func _init(aspect: Vector2, foils: int) -> void:
	foil_count = foils
	dimensions = Vector2i(WIDTH,maxi(2,roundi(WIDTH*aspect.y/aspect.x)))
	field.resize(dimensions.x*dimensions.y)

func flush() -> ImageTexture:
	if dirty:
		var mask := Image.create_from_data(dimensions.x,dimensions.y,false,Image.FORMAT_L8,field)
		if texture: texture.update(mask)
		else: texture = ImageTexture.create_from_image(mask)
		dirty = false
	return texture

func in_band(uv: Vector2) -> bool:
	return uv.y>=-0.055 and uv.y<=0.205

func can_grip(uv: Vector2) -> bool:
	if not in_band(uv) or uv.x< -0.065 or uv.x>1.065: return false
	if has_cut: return absf(uv.x-tip.x)<=CORNER_GRIP
	return uv.x<=CORNER_GRIP or uv.x>=1.0-CORNER_GRIP

func begin(at: Vector2) -> void:
	if has_cut: return
	side = 1 if at.x<0.5 else -1
	tip = Vector2(EDGE if side==1 else 1.0-EDGE,clampf(at.y,LOW,HIGH))

func extend(to: Vector2) -> void:
	if side==0 or not in_band(to) or (to.x-tip.x)*side<=0: return
	var edge := Vector2(dimensions-Vector2i.ONE)
	var a := tip*edge
	var next_x := clampf(to.x,EDGE,1.0-EDGE)
	if (side==1 and next_x>=0.95) or (side==-1 and next_x<=0.05):
		next_x = 1.0-EDGE if side==1 else EDGE
	tip = Vector2(next_x,clampf(to.y,LOW,HIGH))
	var b := tip*edge
	var line := b-a
	var length_sq := line.length_squared()
	if length_sq<0.00001: return
	direction = line.normalized()
	# Row zero stores the cut height in each crossed column. The shader and
	# loose crimp sample the same contour; old portions keep their shape.
	var first_x := floori(minf(a.x,b.x))
	var last_x := ceili(maxf(a.x,b.x))
	if not has_cut:
		if side==1: first_x = 0
		else: last_x = dimensions.x-1
	if next_x==1.0-EDGE and side==1: last_x = dimensions.x-1
	if next_x==EDGE and side==-1: first_x = 0
	for col in range(first_x,last_x+1):
		var t := clampf((col-a.x)/line.x,0,1)
		field[col] = roundi(255*lerpf(a.y,b.y,t)/edge.y)
	has_cut = true
	var lo := Vector2i((a.min(b)-Vector2.ONE*RADIUS).floor()).max(Vector2i.ZERO)
	var hi := Vector2i((a.max(b)+Vector2.ONE*RADIUS).ceil()).min(dimensions-Vector2i.ONE)
	for y in range(lo.y,hi.y+1):
		var row := y*dimensions.x
		for x in range(lo.x,hi.x+1):
			var rel := Vector2(x,y)-a
			var nearest := rel-line*clampf(rel.dot(line)/length_sq,0,1)
			# A slit ends in a point. Its open banks are wider than its tip.
			var past_end := nearest.dot(direction)
			var d2 := nearest.length_squared()+8.0*past_end*past_end
			if d2>=RADIUS*RADIUS: continue
			var ink := roundi(255.0*(1.0-sqrt(d2)/RADIUS))
			field[row+x] = maxi(ink,field[row+x])
	dirty = true
	var traveled := tip.x-EDGE if side==1 else 1.0-EDGE-tip.x
	progress = clampf(traveled/(1.0-2.0*EDGE),0,1)
	if is_equal_approx(progress,0.5): progress = 0.5
	if traveled>=1.0-2.0*EDGE-0.0001: progress = 1.0

# Retrace the cut the player actually made as the crimp settles back down.
func retract(value: float) -> void:
	if value<=0.0:
		field.fill(0)
		progress = 0.0
		side = 0
		has_cut = false
		tip = Vector2(EDGE,SEAM_Y)
	else:
		var old_x := tip.x
		var travel := EDGE+value*(1.0-2.0*EDGE)
		var x := travel if side==1 else 1.0-travel
		tip = Vector2(x,height_at(x))
		var first := ceili(x*(WIDTH-1))+1 if side==1 else maxi(0,floori(old_x*(WIDTH-1)-RADIUS))
		var last := mini(WIDTH-1,ceili(old_x*(WIDTH-1)+RADIUS)) if side==1 else floori(x*(WIDTH-1))-1
		for y in dimensions.y:
			for col in range(first,last+1): field[y*WIDTH+col] = 0
		progress = value
	dirty = true

func height_at(x: float) -> float:
	var col := clampi(roundi(x*(dimensions.x-1)),0,dimensions.x-1)
	var height := field[col]/255.0
	return height if height>0 else tip.y
