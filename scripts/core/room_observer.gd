extends RefCounted

# The venue owns the observer. Games that share an observer ID share its attention.
static func bind_room(env: Dictionary, id: String, seed_value: int, legacy_attention: int = 0) -> Dictionary:
	var observers: Dictionary = env.get("room_observers", {})
	if not observers.has(id):
		observers[id] = {"id": id, "offset_msec": posmod(seed_value, 4200), "alert_plays": legacy_attention}
	env["room_observers"] = observers
	return observers[id]


# Resolve both the rendered pose and the witnessed Heat from the same simulation clock.
static func pose(observer: Dictionary, now: int) -> String:
	if int(observer.get("alert_plays", 0)) > 0:
		return "watching"
	var beat := posmod(now + int(observer.get("offset_msec", 0)), 13600)
	if beat < 6700: return "working"
	if beat < 8100: return "looking_up"
	if beat < 11700: return "watching"
	return "turning_away"


static func approach(observer: Dictionary, now: int) -> float:
	if int(observer.get("alert_plays", 0)) > 0: return 1.0
	var beat := posmod(now + int(observer.get("offset_msec", 0)), 13600)
	return smoothstep(6700, 8100, beat) * (1.0 - smoothstep(11700, 13600, beat))


static func witnessed(observer: Dictionary, now: int) -> bool:
	return pose(observer, now) == "watching"


static func alert(observer: Dictionary) -> void:
	observer["alert_plays"] = 2


static func clean_play(observer: Dictionary) -> void:
	observer["alert_plays"] = maxi(0, int(observer.get("alert_plays", 0)) - 1)
