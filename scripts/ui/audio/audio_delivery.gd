extends RefCounted

const WebAudioBridgeScript := preload("res://scripts/ui/audio/web_audio_bridge.gd")
const PCM_BYTES_PER_FRAME := 2
const PCM_FULL_SCALE := 32767.0
const LIMITER_THRESHOLD := 0.72
const WEB_DELIVERY_ROOT := "res://assets/audio/sfx_web"
const NATIVE_DELIVERY_ROOT := "res://assets/audio/sfx_native"

# The cues have distinct playback rules but share the same recorded samples.
const SHARED_MASTERS := {
	"button_pinball": "button",
	"reel_loop_pinball": "reel_loop",
	"bonus_start_pinball": "bonus_start",
	"nudge_pinball": "nudge",
	"reel_stop_pinball": "reel_stop",
	"coin_pusher_tell_rock": "coin_pusher_shake",
}


static func write_pcm_sample(data: PackedByteArray, byte_index: int, value: float, limiter_strength: float, frames: int = 1) -> void:
	var end := byte_index + frames * PCM_BYTES_PER_FRAME
	if byte_index < 0 or end > data.size():
		return
	var amount := absf(value)
	if amount > LIMITER_THRESHOLD:
		value /= 1.0 + (amount - LIMITER_THRESHOLD) * limiter_strength
	var sample := int(clampf(value, -1.0, 1.0) * PCM_FULL_SCALE)
	# The stem renderer holds a signed sample for four frames.
	if frames == 4:
		var pair := (sample & 0xffff) * 0x10001
		data.encode_s64(byte_index, pair | (pair << 32))
		return
	while byte_index < end:
		data.encode_s16(byte_index, sample)
		byte_index += PCM_BYTES_PER_FRAME


static func master_id(event_id: String) -> String:
	return SHARED_MASTERS.get(event_id, event_id)


# Feature stingers always play once, even when the source effect loops.
static func load_native(event_id: String, allow_loop := true) -> AudioStreamWAV:
	var path := "%s/%s.bthpcm" % [NATIVE_DELIVERY_ROOT, master_id(event_id)]
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 18 or bytes.slice(0, 4).get_string_from_ascii() != "BTHP" or int(bytes[4]) != 1 or int(bytes[5]) != 1:
		return null
	var sample_rate := bytes.decode_u32(8)
	var frames := bytes.decode_u32(12)
	var pcm := bytes.slice(16)
	if sample_rate <= 0 or frames <= 0 or pcm.size() != frames * PCM_BYTES_PER_FRAME:
		return null
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if allow_loop and (int(bytes[6]) & 1) != 0 else AudioStreamWAV.LOOP_DISABLED
	stream.loop_begin = 0
	stream.loop_end = frames
	return stream


static func load_web(event_id: String, allow_loop := true) -> AudioStreamWAV:
	var path := "%s/%s.bthsfx" % [WEB_DELIVERY_ROOT, master_id(event_id)]
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var header := file.get_line().split("|")
	var remaining_bytes := maxi(0, file.get_length() - file.get_position())
	var encoded := file.get_buffer(remaining_bytes).get_string_from_ascii().strip_edges()
	file.close()
	if header.size() != 3 or header[0] != "BTHA64" or header[1] != "1" or encoded.is_empty():
		return null
	var data := Marshalls.base64_to_raw(encoded)
	if data.size() < 19 or data.slice(0, 4).get_string_from_ascii() != "BTHA" or int(data[4]) != 1:
		return null
	var sample_rate := data.decode_u32(8)
	var frames := data.decode_u32(12)
	if sample_rate <= 0 or frames <= 0:
		return null
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_IMA_ADPCM
	stream.mix_rate = sample_rate
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if allow_loop and header[2] == "1" else AudioStreamWAV.LOOP_DISABLED
	stream.loop_begin = 0
	stream.loop_end = frames
	stream.set_meta(WebAudioBridgeScript.PCM_BASE64_META, encoded)
	return stream
