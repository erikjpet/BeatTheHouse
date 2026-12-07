extends Node

const TEAR := preload("res://assets/audio/roadside_foley/tear.wav")
const SCRATCH := preload("res://assets/audio/roadside_foley/scratch.wav")
const TOOTH := preload("res://assets/audio/roadside_foley/tooth.wav")
const RELEASE := preload("res://assets/audio/roadside_foley/release.wav")
const SLIP := preload("res://assets/audio/roadside_foley/slip.wav")
const LAND := preload("res://assets/audio/roadside_foley/landing.wav")
const FLECK := preload("res://assets/audio/roadside_foley/fleck.wav")
const SLEEVE := preload("res://assets/audio/roadside_foley/sleeve.wav")
const ADHESIVE := preload("res://assets/audio/roadside_foley/adhesive.wav")
const HINGE := preload("res://assets/audio/roadside_foley/hinge.wav")
const SLEEVE_FREE := preload("res://assets/audio/roadside_foley/sleeve_free.wav")
const TAB_FREE := preload("res://assets/audio/roadside_foley/tab_free.wav")
const LID_STOP := preload("res://assets/audio/roadside_foley/lid_stop.wav")
const FOIL_EDGE := preload("res://assets/audio/roadside_foley/foil_edge.wav")
const FOIL_PAIR_EDGE := preload("res://assets/audio/roadside_foley/foil_pair_edge.wav")
const FOIL_BAND := preload("res://assets/audio/roadside_foley/foil_band.wav")
const FOIL_PRINT := preload("res://assets/audio/roadside_foley/foil_print.wav")
const RETURN_AHEAD := preload("res://assets/audio/roadside_foley/return_ahead.wav")
const RETURN_EVEN := preload("res://assets/audio/roadside_foley/return_even.wav")
const RETURN_BEHIND := preload("res://assets/audio/roadside_foley/return_behind.wav")

var friction := AudioStreamPlayer.new()
var sheen := AudioStreamPlayer.new()
var return_voice := AudioStreamPlayer.new()
var return_delay := Timer.new()
var contacts: Array[AudioStreamPlayer] = []
var takes := {}
var remaining := {}
var last_take := {}
var rng := RandomNumberGenerator.new()
var muted := false
var target_gain := 0.0
var sheen_gain := 0.0
var target_pitch := 1.0
var grip_pitch := 1.0
var last_motion := 0
var last_fleck := 0

func _ready() -> void:
	rng.randomize()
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
		source.loop_mode = AudioStreamWAV.LOOP_FORWARD
		source.loop_end = roundi(source.get_length()*source.mix_rate)
	for bank: AudioStreamWAV in [TOOTH,RELEASE,SLIP,LAND,FLECK,SLEEVE_FREE,TAB_FREE,LID_STOP,FOIL_BAND,FOIL_PRINT]:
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

func stroke(source: AudioStreamWAV, speed: float, coverage := 1.0, peak_db := -8.0, foils := 0) -> void:
	if muted: return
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
	# The second print shares the first edge's body and adds a softer fifth.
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

func lift() -> void:
	target_gain = 0.0
	sheen_gain = 0.0

func _next_take(source: AudioStreamWAV) -> AudioStreamWAV:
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
	if muted: return
	if source == FLECK:
		var now := Time.get_ticks_msec()
		if now-last_fleck < 130: return
		last_fleck = now
	var player: AudioStreamPlayer = contacts.pop_front()
	contacts.append(player)
	player.stream = _next_take(source)
	player.volume_db = gain_db + rng.randf_range(-0.65,0.45)
	# Keep pitched finishes in the room's key. The material takes can flex.
	player.pitch_scale = 1.0 if source in [FOIL_PRINT,FOIL_BAND] else rng.randf_range(0.95,1.045)
	player.play()

func silence() -> void:
	lift()
	cancel_return()
	friction.stop()
	sheen.stop()
	for player in contacts: player.stop()

func cancel_return() -> void:
	return_delay.stop()
	return_voice.stop()

func play_return(delta_cash: int, delay: float) -> void:
	if muted: return
	cancel_return()
	return_voice.stream = RETURN_AHEAD if delta_cash>0 else (RETURN_BEHIND if delta_cash<0 else RETURN_EVEN)
	return_voice.volume_db = -8.0
	return_delay.start(delay)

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
