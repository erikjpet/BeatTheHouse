extends SceneTree

const Delivery := preload("res://scripts/ui/audio/audio_delivery.gd")

var browser_key := ""


func hasPcm(key: String) -> bool:
	return key == browser_key


func _initialize() -> void:
	# The browser can evict a finished cue before the next budget update.
	var clip := Delivery.load_web("button")
	if clip == null:
		push_error("Web button sound is missing.")
		quit(1)
		return
	WebAudioBridge._bridge_interface = self
	var first := WebAudioBridge._stream_payload(clip, "sfx:button", 0, 1, "", false)
	WebAudioBridge._mark_pcm_registered(first)
	browser_key = first.key
	var warm := WebAudioBridge._stream_payload(clip, "sfx:button", 0, 1, "", false)
	browser_key = ""
	var replay := WebAudioBridge._stream_payload(clip, "sfx:button", 0, 1, "", false)
	WebAudioBridge._bridge_interface = null
	if warm.has("data") or not replay.has("data") or replay.data != first.data:
		push_error("Web playback must resend an evicted sound and reuse a resident one.")
		quit(1)
		return
	quit()
