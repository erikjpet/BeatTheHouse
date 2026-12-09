extends RefCounted

const Market := preload("res://scripts/core/scratch_ticket_market.gd")
const RISE := Color("#72c5a0")
const FALL := Color("#df9979")
const TREND := Color("#d8f4ec")
const REFERENCE := Color("#a4aab1")

var bars: Array[Dictionary]
var interval: int
var first: Vector2
var last: Vector2
var low: float
var high: float
var trend := PackedVector2Array()


func _init(samples: PackedVector2Array, window: int, capacity: int) -> void:
	first = samples[0]
	last = samples[-1]
	var quarters := maxi(1, ceili(float(window) / (capacity * Market.BAR_MINUTES)))
	for step: int in [1, 2, 4, 8, 12, 16, 24, 48, 96]:
		if quarters <= step:
			quarters = step
			break
	interval = quarters * Market.BAR_MINUTES
	bars = Market.candles(samples, {}, int(last.x), quarters)
	low = first.y
	high = first.y
	var average := first.y
	var knots := PackedVector2Array([first])
	for bar in bars:
		low = minf(low, bar.low)
		high = maxf(high, bar.high)
		average = lerpf(average, bar.close, 2.0 / 5.0) # Four-candle exponential moving average.
		var time := minf(bar.minute + interval, last.x)
		if time == knots[-1].x:
			knots[-1] = Vector2(time, average)
		else:
			knots.append(Vector2(time, average))
	trend = _smooth(knots)


# Round the EMA's corners inside the adjacent segments. This preserves the
# endpoints and cannot introduce a new high or low between quoted candles.
static func _smooth(knots: PackedVector2Array) -> PackedVector2Array:
	for pass_index in 2:
		if knots.size() < 3: break
		var rounded := PackedVector2Array([knots[0]])
		for i in range(knots.size()-1):
			rounded.append(knots[i].lerp(knots[i+1], 0.25))
			rounded.append(knots[i].lerp(knots[i+1], 0.75))
		rounded.append(knots[-1])
		knots = rounded
	return knots


static func time_x(time: float, plot: Rect2, start: int, end: int) -> float:
	return plot.position.x + (time-start) * plot.size.x / maxi(1, end-start)


static func price_y(value: float, plot: Rect2, bottom: float, top: float) -> float:
	if top == bottom: return plot.get_center().y
	return remap(value, bottom, top, plot.end.y, plot.position.y)


func paint(surface: Control, plot: Rect2, start: int, end: int, bottom: float, top: float, reference := false) -> void:
	for bar in bars:
		var left := time_x(maxf(first.x, bar.minute), plot, start, end)
		var right := time_x(minf(last.x, bar.minute + interval), plot, start, end)
		var x := (left + right) * 0.5
		var open_y := price_y(bar.open, plot, bottom, top)
		var close_y := price_y(bar.close, plot, bottom, top)
		var ink := FALL if bar.close < bar.open else RISE
		if reference: ink = REFERENCE.darkened(0.25)
		var width := clampf((right-left)*0.60, 1.0, 9.0)
		if bar.high > bar.low:
			surface.draw_line(Vector2(x, price_y(bar.high, plot, bottom, top)), Vector2(x, price_y(bar.low, plot, bottom, top)), ink, 1.0, true)
		if absf(open_y-close_y) < 1.0:
			surface.draw_line(Vector2(x-width*0.5,close_y), Vector2(x+width*0.5,close_y), ink, 1.0, true)
		else:
			surface.draw_line(Vector2(x,open_y), Vector2(x,close_y), ink, width, true)
	var line := PackedVector2Array()
	for point in trend:
		line.append(Vector2(time_x(point.x,plot,start,end), price_y(point.y,plot,bottom,top)))
	var color := REFERENCE if reference else TREND
	if line.size() > 1: surface.draw_polyline(line, color, 1.25, true)
	surface.draw_circle(Vector2(time_x(last.x,plot,start,end), price_y(last.y,plot,bottom,top)), 1.5, color, true, -1.0, true)
