extends AudioStreamPlayer
## Original Light Fingers / House Specials recordings. The board owns the
## deadline, so the track can loop through a shuffle or an untimed deal.
const MARK := [
	preload("res://assets/audio/rush/mark_0.wav"),
	preload("res://assets/audio/rush/mark_1.wav"),
	preload("res://assets/audio/rush/mark_2.wav"),
	preload("res://assets/audio/rush/mark_3.wav"),
]
const COUNT := [
	preload("res://assets/audio/rush/count_1.wav"),
	preload("res://assets/audio/rush/count_2.wav"),
	preload("res://assets/audio/rush/count_3.wav"),
	preload("res://assets/audio/rush/count_4.wav"),
	preload("res://assets/audio/rush/count_5.wav"),
]
const CHIP := [
	preload("res://assets/audio/rush/chip_1.wav"),
	preload("res://assets/audio/rush/chip_2.wav"),
	preload("res://assets/audio/rush/chip_3.wav"),
	preload("res://assets/audio/rush/chip_4.wav"),
	preload("res://assets/audio/rush/chip_5.wav"),
]
const CLICK := preload("res://assets/audio/rush/click.wav")
const TOSS := preload("res://assets/audio/rush/toss.wav")
const CLEAR := preload("res://assets/audio/rush/clear.wav")
const BUSTED := preload("res://assets/audio/rush/busted.wav")
const RETRY := preload("res://assets/audio/rush/retry.wav")
const LOOK := preload("res://assets/audio/rush/look.wav")
const SWAP := preload("res://assets/audio/rush/swap.wav")
const NUDGE := preload("res://assets/audio/rush/nudge.wav")
const ROLL := preload("res://assets/audio/rush/roll.wav")
const NEXT_DIE := preload("res://assets/audio/rush/next_die.wav")
const CUT := preload("res://assets/audio/rush/cut.wav")
const ACE_READY := preload("res://assets/audio/rush/ace_ready.wav")
const ACE_PICK := preload("res://assets/audio/rush/ace_pick.wav")
const TABS_READY := preload("res://assets/audio/rush/tabs_ready.wav")
const PULL := preload("res://assets/audio/rush/pull.wav")
const LAND := preload("res://assets/audio/rush/land.wav")
const BET := preload("res://assets/audio/rush/bet.wav")
const DROP := preload("res://assets/audio/rush/drop.wav")
const SPILL := preload("res://assets/audio/rush/spill.wav")
const SCRATCH := preload("res://assets/audio/rush/scratch.wav")
const THROW := preload("res://assets/audio/rush/throw.wav")

# Prepare all speeds when the board opens, before its first timed deal.
var _tempos: Array[AudioStreamWAV] = [
	load("res://assets/audio/rush/rush_80.wav"),
	load("res://assets/audio/rush/rush_108.wav"),
	load("res://assets/audio/rush/rush_132.wav"),
	load("res://assets/audio/rush/rush_156.wav"),
]
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _paused := false


func _init() -> void:
	bus = &"Music"
	for track: AudioStreamWAV in _tempos:
		track.loop_end = roundi(track.get_length() * track.mix_rate)
		track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	# A move and its payoff may land on the same frame.
	for i in 5:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"SFX"
		add_child(voice)
		_voices.append(voice)


func deal(level: int, untimed: bool, calm: bool) -> void:
	# The recordings peak around -20 dB. Leave room for overlapping moves.
	volume_db = 3.0 if calm else 9.0
	for voice in _voices:
		voice.volume_db = 4.0 if calm else 9.0
	_paused = false
	stream = _tempos[0 if untimed or calm else level + 1]
	play()
	cue(CLICK)


func cue(clip: AudioStream) -> void:
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = clip
	voice.play()


func resolve(clip: AudioStream) -> void:
	stop()
	cue(clip)


func pause_all(paused: bool) -> void:
	if paused == _paused:
		return
	_paused = paused
	stream_paused = paused
	for voice in _voices:
		voice.stream_paused = paused


func silence() -> void:
	stop()
	for voice in _voices:
		voice.stop()
