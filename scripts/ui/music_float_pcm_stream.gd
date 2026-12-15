class_name MusicFloatPcmStream
extends AudioStreamGenerator

var pcm_frames := PackedVector2Array()
var frame_count := 0
var loop_enabled := true
var loop_begin_frame := 0
var loop_end_frame := 0


func configure(source_frames: PackedVector2Array, sample_rate: int, should_loop: bool, loop_begin: int, loop_end: int) -> void:
	pcm_frames = source_frames
	mix_rate = maxi(1, sample_rate)
	buffer_length = 0.25
	frame_count = pcm_frames.size()
	loop_enabled = should_loop
	loop_begin_frame = clampi(loop_begin, 0, maxi(0, frame_count - 1))
	loop_end_frame = clampi(loop_end if loop_end > 0 else frame_count, loop_begin_frame + 1, frame_count)
