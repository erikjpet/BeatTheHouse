extends RefCounted

# Work in the orthographic camera plane. Include every street bend and allow
# fixed screen space for the departure marker, roof pin and destination card.
static func fit(points: PackedVector3Array, roof: Vector3, axes: Basis, viewport: Vector2,
		context_span: float, card_height: float, pin_height: float, rail_ends: PackedVector3Array,
		rail_padding: Vector2) -> Dictionary:
	var local := axes.inverse()
	var bounds := AABB(local * points[0], Vector3.ZERO)
	for point in points:
		bounds = bounds.expand(local * point)
	var margin := minf(44.0, minf(viewport.x, viewport.y) * 0.1)
	# Only the roof pin needs clearance for an attached card. Streets to
	# either side remain usable all the way to the viewport margin.
	var top := margin
	var roof_top := minf(maxf(margin, card_height + 16.0) + pin_height, viewport.y - 2.0 * margin)
	var roof_y := (local * roof).y
	var required := maxf(bounds.size.x / (viewport.x - 2.0 * margin),
			bounds.size.y / (viewport.y - top - margin))
	required = maxf(required, (roof_y - bounds.position.y) / (viewport.y - roof_top - margin))
	var minimum := maxf(60.0, required * viewport.y)
	for span: float in [maxf(context_span, minimum), minimum]:
		var scale := span / viewport.y
		var half := viewport * scale * 0.5
		# Interval of camera centers that contain the complete itinerary.
		var low := Vector2(bounds.end.x, bounds.end.y) - half + Vector2(margin, top) * scale
		low.y = maxf(low.y, roof_y - half.y + roof_top * scale)
		var high := Vector2(bounds.position.x, bounds.position.y) + half - Vector2.ONE * margin * scale
		high = high.max(low) # Protect exact fits against float roundoff.
		var middle := (low + high) * 0.5
		var xs := PackedFloat32Array([middle.x, low.x, high.x])
		var ys := PackedFloat32Array([middle.y, low.y, high.y])
		var blocked: Array[Rect2] = []
		for tip in rail_ends:
			var end := local * tip
			var extent := half + rail_padding + Vector2.ONE
			var exclusion := Rect2(Vector2(end.x, end.y) - extent, extent * 2.0)
			blocked.append(exclusion)
			for edge: float in [exclusion.position.x - 0.1, exclusion.end.x + 0.1]:
				xs.append(clampf(edge, low.x, high.x))
			for edge: float in [exclusion.position.y - 0.1, exclusion.end.y + 0.1]:
				ys.append(clampf(edge, low.y, high.y))
		var best := Vector2.INF
		for x in xs:
			for y in ys:
				var candidate := Vector2(x,y)
				if candidate.distance_squared_to(middle) >= best.distance_squared_to(middle):
					continue
				var clear := true
				for exclusion in blocked:
					if exclusion.has_point(candidate):
						clear = false
						break
				if clear:
					best = candidate
		if best.is_finite():
			return {"center": axes * Vector3(best.x, best.y, 0), "span": span}
	return {}
