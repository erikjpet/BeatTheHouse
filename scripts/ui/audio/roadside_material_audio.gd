extends Node

const TOOTH := preload("res://assets/audio/roadside_foley/tooth.wav")
const RELEASE := preload("res://assets/audio/roadside_foley/release.wav")
const SLIP := preload("res://assets/audio/roadside_foley/slip.wav")
const LAND := preload("res://assets/audio/roadside_foley/landing.wav")
const HINGE := preload("res://assets/audio/roadside_foley/hinge.wav")
const SLEEVE_FREE := preload("res://assets/audio/roadside_foley/sleeve_free.wav")
const TAB_FREE := preload("res://assets/audio/roadside_foley/tab_free.wav")
const LID_STOP := preload("res://assets/audio/roadside_foley/lid_stop.wav")
const FOIL_PRINT := preload("res://assets/audio/roadside_foley/foil_print.wav")

const TEAR_PATH := "res://assets/audio/roadside_foley/tear.wav"
const SLEEVE_PATH := "res://assets/audio/roadside_foley/sleeve.wav"
const ADHESIVE_PATH := "res://assets/audio/roadside_foley/adhesive.wav"
const FOIL_EDGE_PATH := "res://assets/audio/roadside_foley/foil_edge.wav"
const FOIL_PAIR_EDGE_PATH := "res://assets/audio/roadside_foley/foil_pair_edge.wav"
const FOIL_BAND_PATH := "res://assets/audio/roadside_foley/foil_band.wav"

var TEAR: AudioStreamWAV
var SCRATCH: AudioStreamWAV
var FLECK: AudioStreamWAV
var SLEEVE: AudioStreamWAV
var ADHESIVE: AudioStreamWAV
var FOIL_EDGE: AudioStreamWAV
var FOIL_PAIR_EDGE: AudioStreamWAV
var FOIL_BAND: AudioStreamWAV
var RETURN_AHEAD: AudioStreamWAV
var RETURN_EVEN: AudioStreamWAV
var RETURN_BEHIND: AudioStreamWAV

var friction := AudioStreamPlayer.new()
var sheen := AudioStreamPlayer.new()
var return_voice := AudioStreamPlayer.new()
var return_delay := Timer.new()
var contacts: Array[AudioStreamPlayer] = []
var takes := {}
var remaining := {}
var last_take := {}
var rng := RandomNumberGenerator.new()
var seal
var slip := Timer.new()
var first_tooth := true
var last_move_usec := 0
var target_gain := 0.0
var sheen_gain := 0.0
var target_pitch := 1.0
var grip_pitch := 1.0
var last_motion := 0
var last_fleck := 0
var tonal_tail_usec := 0


# The shutters, checkout and recap only use the shared clips above.
func _init(with_ticket_sounds := true) -> void:
	if not with_ticket_sounds:
		return
	SCRATCH = load("res://assets/audio/roadside_foley/scratch.wav") as AudioStreamWAV
	FLECK = load("res://assets/audio/roadside_foley/fleck.wav") as AudioStreamWAV
	RETURN_AHEAD = load("res://assets/audio/roadside_foley/return_ahead.wav") as AudioStreamWAV
	RETURN_EVEN = load("res://assets/audio/roadside_foley/return_even.wav") as AudioStreamWAV
	RETURN_BEHIND = load("res://assets/audio/roadside_foley/return_behind.wav") as AudioStreamWAV
	# Without a mat prewarm worker, keep the clips ready after purchase.
	if OS.has_feature("web") or OS.has_feature("nothreads"):
		TEAR = load(TEAR_PATH) as AudioStreamWAV
		SLEEVE = load(SLEEVE_PATH) as AudioStreamWAV
		ADHESIVE = load(ADHESIVE_PATH) as AudioStreamWAV
		FOIL_EDGE = load(FOIL_EDGE_PATH) as AudioStreamWAV
		FOIL_PAIR_EDGE = load(FOIL_PAIR_EDGE_PATH) as AudioStreamWAV
		FOIL_BAND = load(FOIL_BAND_PATH) as AudioStreamWAV


func _ready() -> void:
	rng.randomize()
	slip.one_shot = true
	slip.wait_time = 0.07
	add_child(slip)
	slip.timeout.connect(func(): tap(SLIP,-10.0))
	for player: AudioStreamPlayer in [friction,sheen,return_voice]:
		player.bus = &"SFX"
		add_child(player)
	return_delay.one_shot = true
	add_child(return_delay)
	return_delay.timeout.connect(func(): return_voice.play())
	for i in 5:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		contacts.append(player)
	for source: AudioStreamWAV in [TEAR,SCRATCH,SLEEVE,ADHESIVE,HINGE,FOIL_EDGE,FOIL_PAIR_EDGE]:
		if source == null: continue
		source.loop_mode = AudioStreamWAV.LOOP_FORWARD
		source.loop_end = roundi(source.get_length()*source.mix_rate)


func _prepare_takes(bank: AudioStreamWAV) -> void:
	var pcm := bank.data
	@warning_ignore("integer_division")
	var stride := pcm.size()/3
	var clips: Array[AudioStreamWAV] = []
	for i in 3:
		var clip := AudioStreamWAV.new()
		clip.format = bank.format
		clip.mix_rate = bank.mix_rate
		clip.data = pcm.slice(i*stride,(i+1)*stride)
		clips.append(clip)
	takes[bank] = clips
	remaining[bank] = []


func bind_wrapper(wrapper) -> void:
	seal = wrapper
	seal.foil_advanced.connect(_tear)
	seal.wrapper_advanced.connect(_wrapper_moved)
	seal.grip_released.connect(lift)


func begin_wrapper() -> void:
	first_tooth = true
	last_move_usec = 0
	silence()


func opened_wrapper() -> void:
	lift()
	if seal.quality > 0 and not seal.still: tap(FOIL_BAND,-15.0)
	match str(seal.bag.product):
		"pack":
			tap(RELEASE,-11.0)
			slip.start()
		"bundle": tap(SLEEVE_FREE,-10.5)
		"booster": tap(LID_STOP,-10.0)


func _speed(distance: float) -> float:
	var now := Time.get_ticks_usec()
	var delta := clampf((now-last_move_usec)*0.000001,0.006,0.07)
	last_move_usec = now
	return distance/delta/2.0


func _tear(distance: float) -> void:
	if first_tooth:
		tap(TOOTH,-8.0)
		first_tooth = false
	stroke(TEAR,_speed(distance),1.0,-8.5,seal.quality)


func _wrapper_moved(previous: float, current: float) -> void:
	var distance := absf(current-previous)
	var peel_end: float = seal.Wrapper.PEEL_END
	if seal.style.seam=="bundle":
		stroke(SLEEVE,_speed(distance),lerpf(1.0,0.25,current),-10.0,seal.quality)
	elif previous<peel_end:
		stroke(ADHESIVE,_speed(distance/peel_end),1.0,-9.5)
		if current>=peel_end:
			lift()
			tap(TAB_FREE,-10.5)
			last_move_usec = 0
	else:
		var lid_fraction := (current-peel_end)/(1.0-peel_end)
		stroke(HINGE,_speed(distance/(1.0-peel_end)),0.42+0.58*sin(PI*lid_fraction),-12.0,seal.quality)


func stroke(source: AudioStreamWAV, speed: float, coverage := 1.0, peak_db := -8.0, foils := 0) -> void:
	var strength := clampf(coverage,0,1)
	if strength < 0.025:
		lift()
		return
	var activity := smoothstep(0.0,1.0,speed)
	target_gain = db_to_linear(lerpf(peak_db-5.0,peak_db,activity)) * sqrt(strength)
	last_motion = Time.get_ticks_usec()
	if friction.stream != source or not friction.playing:
		grip_pitch = rng.randf_range(0.95,1.035)
		_start_loop(friction,source,grip_pitch)
	target_pitch = lerpf(0.88,1.08,activity)*grip_pitch
	sheen_gain = 0.0
	if foils>0:
		var edge := FOIL_EDGE if foils==1 else FOIL_PAIR_EDGE
		sheen_gain = target_gain * (0.63 if foils==1 else 0.70)
		if sheen.stream!=edge or not sheen.playing:
			_start_loop(sheen,edge,1.0)


func _start_loop(player: AudioStreamPlayer, source: AudioStreamWAV, pitch: float) -> void:
	player.stream = source
	player.pitch_scale = pitch
	player.volume_linear = 0.0001
	player.play(rng.randf()*source.get_length())


func scratch_command(command: Dictionary, ticket_return := true) -> bool:
	var handled := false
	if command.get("surface_audio_loop_start","") == "scratch_paper_foley_loop":
		var speed := _speed(float(command.get("scratch_stroke_distance",12.0))/310.0)
		stroke(SCRATCH,speed,float(command.get("scratch_fresh_coverage",1.0)))
		handled = true
	elif command.get("surface_audio_loop_stop","") == "scratch_paper_foley_loop":
		lift()
		handled = true
	match str(command.get("surface_audio_cue","")):
		"scratch_box_pop":
			tap(FLECK,-13.0)
			handled = true
		"ticket_win":
			tap(FOIL_PRINT,-7.5)
			handled = true
		"paper_peel":
			tap(SLIP,-12.0)
			handled = true
	if ticket_return and command.has("scratch_return"):
		play_return(int(command.scratch_return),0.55)
	return handled


func lift() -> void:
	target_gain = 0.0
	sheen_gain = 0.0


func _next_take(source: AudioStreamWAV) -> AudioStreamWAV:
	# Each surface only plays a few of the available sound banks.
	if not takes.has(source):
		_prepare_takes(source)
	var pool: Array = remaining[source]
	if pool.is_empty():
		pool.assign([0,1,2])
	var choices := pool.duplicate()
	if choices.size()>1: choices.erase(last_take.get(source,-1))
	var index: int = choices[rng.randi_range(0,choices.size()-1)]
	pool.erase(index)
	last_take[source] = index
	return takes[source][index]


func tap(source: AudioStreamWAV, gain_db: float) -> void:
	if source == FLECK:
		var now := Time.get_ticks_msec()
		if now-last_fleck < 130: return
		last_fleck = now
	var player: AudioStreamPlayer = contacts.pop_front()
	contacts.append(player)
	player.stream = _next_take(source)
	player.volume_db = gain_db + rng.randf_range(-0.65,0.45)
	var tonal := source in [FOIL_PRINT,FOIL_BAND]
	player.pitch_scale = 1.0 if tonal else rng.randf_range(0.95,1.045)
	player.play()
	if tonal:
		var tail := Time.get_ticks_usec() + roundi(player.stream.get_length()*1000000.0)
		tonal_tail_usec = maxi(tonal_tail_usec,tail)
		var gap := _return_gap()
		if not return_delay.is_stopped() and return_delay.time_left < gap:
			return_delay.start(gap)


func silence() -> void:
	slip.stop()
	tonal_tail_usec = 0
	lift()
	cancel_return()
	friction.stop()
	sheen.stop()
	for player in contacts: player.stop()


func cancel_return() -> void:
	return_delay.stop()
	return_voice.stop()


func play_return(delta_cash: int, delay: float) -> void:
	cancel_return()
	return_voice.stream = RETURN_AHEAD if delta_cash>0 else (RETURN_BEHIND if delta_cash<0 else RETURN_EVEN)
	return_voice.volume_db = -9.0
	return_delay.start(maxf(delay,_return_gap()))


func _return_gap() -> float:
	return maxf(0.0,(tonal_tail_usec-Time.get_ticks_usec())*0.000001+0.075)


func _follow(player: AudioStreamPlayer, gain: float, delta: float) -> void:
	if not player.playing: return
	var response := 0.023 if gain==0.0 else 0.035
	player.volume_linear = lerpf(player.volume_linear,gain,1.0-exp(-delta/response))
	if gain==0.0 and player.volume_linear<0.0015: player.stop()


func _process(delta: float) -> void:
	if not friction.playing and not sheen.playing: return
	if Time.get_ticks_usec()-last_motion > 86000: lift()
	_follow(friction,target_gain,delta)
	_follow(sheen,sheen_gain,delta)
	friction.pitch_scale = lerpf(friction.pitch_scale,target_pitch,1.0-exp(-delta/0.055))
