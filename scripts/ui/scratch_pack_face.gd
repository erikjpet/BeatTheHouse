extends Control

const Tear := preload("res://scripts/ui/scratch_pack_tear.gd")
const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const CoverShader := preload("res://scripts/ui/scratch_pack_cover.gdshader")

var tear: Tear
var packet: Dictionary
var still := false
var cover := Control.new()
var foil := ShaderMaterial.new()
var flap := Control.new()
var retreat := 0.0
var strain := Vector2.ZERO
var target_strain := Vector2.ZERO
var last_tug_usec := 0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	cover.mouse_filter = MOUSE_FILTER_IGNORE
	foil.shader = CoverShader
	cover.material = foil
	add_child(cover)
	cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cover.draw.connect(_print_cover)
	flap.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(flap)
	flap.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	flap.draw.connect(_print_flap)

func display(frame: Rect2, item: Dictionary, cut: Tear, reduced: bool, away := 0.0) -> void:
	if tear!=cut or packet.is_empty() or size!=frame.size:
		packet = item.merged({"box":true},true)
		cover.queue_redraw()
	tear = cut
	still = reduced
	retreat = away
	size = frame.size
	pivot_offset = size*tear.tip
	position = frame.position
	_bend()
	modulate.a = 1.0
	foil.set_shader_parameter("face_size",size.max(Vector2.ONE))
	foil.set_shader_parameter("retreat",away)
	foil.set_shader_parameter("glow_color",Tear.GLOW[tear.foil_count])
	foil.set_shader_parameter("tier",float(tear.foil_count))
	foil.set_shader_parameter("moving_light",not still)
	refresh()
	show()

func refresh() -> void:
	if not tear: return
	foil.set_shader_parameter("opened",tear.progress)
	foil.set_shader_parameter("grip",tear.tip)
	foil.set_shader_parameter("pull",Vector2.ZERO if still else strain)
	flap.queue_redraw()
	queue_redraw()

func tug(delta: Vector2) -> void:
	if not still and delta.length_squared()>0.000001:
		var now := Time.get_ticks_usec()
		var seconds := clampf((now-last_tug_usec)*0.000001,0.008,0.065)
		target_strain = (delta/(seconds*2.2)).limit_length(1)
		last_tug_usec = now
	refresh()

func relax() -> void:
	target_strain = Vector2.ZERO

func _bend() -> void:
	# Pivot about the fingertip. The loose corners lift without moving the cut
	# away from the pointer. The spring also settles between motion events.
	var tension := Vector2.ZERO if still else strain
	rotation = tension.x*0.055 + tension.y*(tear.tip.x-0.5)*0.075
	scale = Vector2(1.0-absf(tension.x)*0.038,1.0-absf(tension.y)*0.04)

func _process(dt: float) -> void:
	if not tear or still or not is_visible_in_tree(): return
	if strain==Vector2.ZERO and target_strain==Vector2.ZERO: return
	if Time.get_ticks_usec()-last_tug_usec>75000: relax()
	strain = strain.lerp(target_strain,1.0-exp(-18.0*dt))
	if strain.length_squared()<0.0001 and target_strain==Vector2.ZERO: strain = Vector2.ZERO
	_bend()
	foil.set_shader_parameter("pull",strain)
	flap.queue_redraw()

func _print_cover() -> void:
	if packet.is_empty(): return
	Art.draw(cover,packet,Rect2(Vector2.ZERO,size),false,still,false)

func _print_flap() -> void:
	if retreat>0 and tear:
		var free := smoothstep(0.0,0.42,retreat)
		flap.pivot_offset = size*Vector2(0.5,tear.SEAM_Y)
		flap.position = size*Vector2(-tear.side*0.58*free,-0.15*free)
		flap.rotation = -tear.side*0.29*free
		flap.modulate.a = 1.0-free
	else:
		flap.position = Vector2.ZERO
		flap.rotation = 0.0
		flap.modulate.a = 1.0
	if not tear or not tear.has_cut or packet.is_empty(): return
	var profile := Art.Styles.resolve(packet.product,packet.get("series",""))
	var printed := Art.wrapper_texture(packet,profile)
	var edge := 0.0 if tear.side==1 else 1.0
	var end := tear.tip.x if tear.progress<1 else 1.0-edge
	var steps := maxi(1,ceili(absf(end-edge)*36))
	var tint := Art.STOCK.print_for(packet).ink
	var contour := PackedVector2Array()
	var lip := PackedVector2Array()
	var top := PackedVector2Array()
	var previous_uv := Vector2.ZERO
	var glow: Color = Tear.GLOW[tear.foil_count]
	for i in range(steps+1):
		var t := float(i)/steps
		var x := lerpf(edge,end,t)
		var uv := Vector2(x,tear.height_at(x))
		var free := (1.0-t)*tear.progress
		var lift := free*(0.058+0.008*absf(strain.y)+0.035*retreat)
		var curl := Vector2(tear.side*free*(0.008+0.075*retreat),-lift)
		contour.append(size*uv)
		lip.append(size*(uv+curl))
		top.append(size*(Vector2(x,0)+curl+Vector2(tear.side*lift,lift*0.35)))
		if i>0:
			# The lifted crimp uncovers the stacked paper edges inside the sachet.
			if retreat<=0.0:
				var a := contour[i-1]
				var b := contour[i]
				var gap := PackedVector2Array([a,b,lip[i],lip[i-1]])
				if i==steps: gap.remove_at(2)
				if absf((b-a).cross(lip[i-1]-a))>0.01:
					flap.draw_colored_polygon(gap,Color("#30242a"))
				for depth in [0.36,0.68]:
					flap.draw_line(a.lerp(lip[i-1],depth),b.lerp(lip[i],depth),Color("#e8d5a9"),maxf(0.5,size.x*0.007),true)
			var quad := PackedVector2Array([top[i-1],top[i],lip[i],lip[i-1]])
			var print_uv := PackedVector2Array([Vector2(previous_uv.x,0),Vector2(x,0),uv,previous_uv])
			flap.draw_colored_polygon(quad,tint,print_uv,printed)
			Art.Finish.wrapper_piece(flap, packet, profile, quad, print_uv, still, 1.0, printed)
		previous_uv = uv
	# The slit stays fine. Soft light reflects on both foil banks independently
	# of the gap width, even while the detached crimp lifts clear.
	flap.draw_polyline(contour,Color(glow,0.10),maxf(2.0,size.x*0.065),true)
	flap.draw_polyline(contour,Color(glow,0.20),maxf(1.5,size.x*0.034),true)
	flap.draw_polyline(lip,glow.lerp(Color("#fff2ce"),0.36),maxf(0.7,size.x*0.005),true)

func _draw() -> void:
	if packet.is_empty() or not tear: return
	foil.set_shader_parameter("tear_map",tear.flush())
