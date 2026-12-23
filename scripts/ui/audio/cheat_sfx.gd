extends RefCounted

# Table-cheat sounds, synthesized with the other surface cues. Each verdict opens
# with the slide of the object, so the answer lands as the hand comes away.
const SECONDS := {
	"cheat_lift": 0.14, "cheat_clean": 0.78, "cheat_noticed": 0.74, "cheat_caught": 0.86,
	"cheat_pin": 0.10, "cheat_nick": 0.20, "cheat_nick_deep": 0.26, "cheat_riffle": 1.36, "cheat_square": 0.24,
	"cheat_tick": 0.07, "cheat_glitch": 0.36, "cheat_crash": 0.90, "cheat_plug": 0.42, "cheat_charge": 0.62,
	"cheat_relay": 0.70, "cheat_breaker": 0.40, "coin_flood": 2.40, "coin_flood_big": 3.60, "cheat_pinhole": 0.22,
}


static func sample(event: String, t: float, frame: int, seconds: float) -> float:
	match event:
		"cheat_lift":
			return _hiss(frame, 11, 5) * 0.16 * _env(t, seconds, 0.02, 0.09)
		"cheat_clean":
			return _slide(t, frame) + _bell(t - 0.27, 880.0, 0.34) * 0.15 + _bell(t - 0.36, 1318.5, 0.40) * 0.15
		"cheat_noticed":
			return _slide(t, frame) + _knock(t - 0.27, 212.0) * 0.34 + _knock(t - 0.42, 178.0) * 0.26
		"cheat_caught":
			var horn := t - 0.24
			var brass := 0.0
			if horn > 0.0:
				for f: float in [116.5, 123.5, 174.6]:
					brass += (sin(TAU * f * horn) + 0.5 * sin(TAU * f * 2.0 * horn) + 0.3 * sin(TAU * f * 3.0 * horn))
				brass *= 0.10 * _env(horn, 0.60, 0.012, 0.34)
			return _slide(t, frame) + brass + _knock(t - 0.24, 88.0) * 0.40
		"cheat_pin":
			return _knock(t, 340.0) * 0.36 + _hiss(frame, 31, 1) * 0.10 * exp(-t * 90.0)
		"cheat_nick":
			return _hiss(frame, 41, 1) * 0.30 * exp(-absf(t - 0.035) * 95.0) + _bell(t - 0.05, 2350.0, 0.13) * 0.09
		"cheat_nick_deep":
			return _hiss(frame, 43, 2) * 0.34 * exp(-absf(t - 0.05) * 52.0) + _knock(t - 0.06, 260.0) * 0.18 + _bell(t - 0.08, 1760.0, 0.16) * 0.08
		"cheat_riffle":
			var rate := lerpf(30.0, 62.0, clampf(t / 0.95, 0.0, 1.0))
			var flutter := exp(-fposmod(t * rate, 1.0) * 7.0)
			var bridge := _hiss(frame, 53, 3) * 0.20 * _env(t - 1.02, 0.30, 0.05, 0.20) if t > 1.02 else 0.0
			return _hiss(frame, 51, 2) * 0.26 * flutter * _env(t, 1.0, 0.05, 0.14) + bridge
		"cheat_square":
			return (_knock(t, 420.0) + _knock(t - 0.09, 470.0)) * 0.22 + _hiss(frame, 59, 2) * 0.10 * exp(-t * 26.0)
		"cheat_tick":
			return _bell(t, 1980.0, 0.06) * 0.20 + _hiss(frame, 61, 1) * 0.10 * exp(-t * 160.0)
		"cheat_glitch":
			var step := floorf(t * 38.0)
			var pitch := 180.0 + 1500.0 * absf(sin(step * 12.9898))
			return (signf(sin(TAU * pitch * t)) * 0.11 + _hiss(frame, 67, 6) * 0.10) * _env(t, seconds, 0.002, 0.10)
		"cheat_crash":
			var fall := lerpf(520.0, 48.0, clampf(t / 0.62, 0.0, 1.0))
			return signf(sin(TAU * fall * t)) * 0.13 * _env(t, seconds, 0.002, 0.30) + _hiss(frame, 71, 2) * 0.24 * exp(-t * 7.0)
		"cheat_plug":
			return _knock(t, 300.0) * 0.30 + _knock(t - 0.13, 205.0) * 0.34 + sin(TAU * 120.0 * t) * 0.05 * _env(t - 0.16, 0.26, 0.05, 0.12)
		"cheat_charge":
			var whine := lerpf(210.0, 940.0, pow(clampf(t / seconds, 0.0, 1.0), 1.5))
			return (sin(TAU * whine * t) + 0.4 * sin(TAU * whine * 2.01 * t)) * 0.09 * _env(t, seconds, 0.08, 0.08)
		"cheat_relay":
			return (signf(sin(TAU * 60.0 * t)) * 0.06 + sin(TAU * 120.0 * t) * 0.07 + _hiss(frame, 73, 9) * 0.03) * _env(t, seconds, 0.02, 0.10) + _knock(t, 510.0) * 0.20
		"cheat_breaker":
			return _knock(t, 150.0) * 0.46 + _hiss(frame, 79, 1) * 0.34 * exp(-t * 28.0) + _knock(t - 0.10, 98.0) * 0.26
		"cheat_pinhole":
			return _hiss(frame, 83, 1) * 0.16 * (0.5 + 0.5 * sin(TAU * 44.0 * t)) * _env(t, seconds, 0.02, 0.08)
		"coin_flood", "coin_flood_big":
			return _flood(t, frame, seconds)
	return 0.0


# Coins tumble into a steel tray: a dense ringing spill that thins to a few
# late stragglers.
static func _flood(t: float, frame: int, seconds: float) -> float:
	var level := 0.0
	var spill := seconds * 0.72
	var density := 26.0
	var first := maxi(0, int((t - 0.24) * density))
	for i in range(first, int(t * density) + 1):
		var at := i / density + 0.028 * sin(i * 7.1)
		if at > spill and i % 3 != 0:
			continue
		if at > seconds - 0.2:
			continue
		var pitch := 1900.0 + 1300.0 * absf(sin(i * 3.77))
		level += _bell(t - at, pitch, 0.20) * (0.10 + 0.05 * sin(i * 1.9))
		level += _knock(t - at, 330.0 + 90.0 * sin(i * 2.3)) * 0.035
	return level + _hiss(frame, 89, 2) * 0.05 * _env(t, spill + 0.2, 0.05, 0.3)


static func _slide(t: float, frame: int) -> float:
	return _hiss(frame, 23, 4) * 0.15 * _env(t, 0.26, 0.05, 0.09)


static func _bell(t: float, pitch: float, length: float) -> float:
	if t < 0.0 or t > length:
		return 0.0
	return (sin(TAU * pitch * t) + 0.42 * sin(TAU * pitch * 2.71 * t)) * exp(-t * 11.0 / maxf(0.05, length)) * minf(1.0, t / 0.002)


static func _knock(t: float, pitch: float) -> float:
	if t < 0.0 or t > 0.2:
		return 0.0
	return sin(TAU * pitch * t * (1.0 - t * 0.9)) * exp(-t * 34.0) * minf(1.0, t / 0.0015)


static func _env(t: float, length: float, attack: float, release: float) -> float:
	if t < 0.0 or t > length:
		return 0.0
	return minf(1.0, t / maxf(0.001, attack)) * minf(1.0, (length - t) / maxf(0.001, release))


static func _hiss(frame: int, seed: int, hold: int) -> float:
	var n := int(((frame / maxi(1, hold)) * 1103515245 + seed * 12345) & 0x7fffffff)
	return float(n % 2000) / 1000.0 - 1.0
