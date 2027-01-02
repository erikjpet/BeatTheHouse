class_name PaintLayers
extends RefCounted
## Retained drawing for canvases that animate every frame.
##
## A canvas passes one painter to its drawing code instead of itself. Painted
## order is always kept.
## - still(): art that stays on the GPU until its stamp changes.
## - live(): moving art inside a still. It repaints on every pass.
## Still art that reads the animation clock is repainted on every pass, so
## forgetting to mark motion costs speed but never freezes the picture.

const SHAPES := -1
const GRID := Vector2i(16, 9)
## Passes a still must survive before its shapes are merged.
const SETTLE_PASSES := 12
## A bigger group of rectangles is cheaper as one retained mesh.
const RECTS_TO_MERGE := 200
const NO_WIDTH := -1.0
## How far the engine fades the edge of a smooth line or circle.
const FEATHER := 1.25


class Layer extends RefCounted:
	var rid: RID
	var order := -1
	## Painted commands, reused in order. Each has its own transform.
	var leaves: Array[RID] = []
	var leaf_orders: Array[int] = []
	var leaf_spaces: Array[Transform2D] = []
	## Stills by key, live art by turn, and both in painted order.
	var named := {}
	var parts: Array[Layer] = []
	var children: Array[Layer] = []
	var paint: Callable
	## Transform under the parent layer, and under the canvas.
	var space := Transform2D.IDENTITY
	var placed := Transform2D.IDENTITY
	var stamp: Variant
	var epoch := -1
	## Live art, or a still that read the animation clock.
	var moving := false
	var clocked := false
	## Answers this art was painted from. See note_answer().
	var answers := {}
	var quick := false
	var merged := false
	var settled := 0
	var pass_id := -1
	## Whether the last pass painted this still again.
	var repainted := false
	## Data the canvas keeps with this art, such as its touch regions.
	var side: Array = []


## Where one repaint of a layer has got to.
class Cursor extends RefCounted:
	var layer: Layer
	var leaf := -1
	var next_order := 0
	var next_part := 0
	var named_count := 0


## Untextured shapes, or text and pictures that share a texture.
class Batch extends RefCounted:
	var kind: Variant
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var calls: Array = []
	var only_rects := true


var epoch := 0
var pen: RID
## Set by a canvas while it has nothing better to do than merge settled art.
var merge_budget := 1
## Whether anything in the last pass read an animation clock.
var clock_was_read := false
## The canvas's answer to a question that note_answer() named.
var ask: Callable
## Art that is painted once and rarely again merges on its first pass.
var merge_at_once := false
## Whether the last pass left still art that a few more passes would merge.
var settling := false

var _root := Layer.new()
var _cursor: Cursor
var _cursors: Array[Cursor] = []
var _depth := -1
var _quick: Layer
var _still: Layer
## The current transform under the layer being painted, and that layer's own.
var _space := Transform2D.IDENTITY
var _base := Transform2D.IDENTITY
var _pass := 0
var _recording := false
var _batches: Array[Batch] = []
var _tops := PackedInt32Array()
var _grid_origin := Vector2.ZERO
var _grid_step := Vector2.ONE
var _bounds := Rect2(0, 0, 1280, 720)
var _merges_left := 0
var _answers := {}
var _filter := RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_DEFAULT
var _font: Font
static var _disc: ArrayMesh


func _init() -> void:
	_root.rid = RenderingServer.canvas_item_create()
	_tops.resize(GRID.x * GRID.y)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_free_layer(_root)


## Starts a repaint. host is the canvas that owns the art; its own commands
## stay underneath.
func begin(host: CanvasItem, bounds: Rect2, order: int = -4096) -> void:
	if not host.tree_exiting.is_connected(release):
		host.tree_exiting.connect(release)
	_pass += 1
	clock_was_read = false
	settling = false
	_answers.clear()
	_bounds = bounds
	_merges_left = merge_budget
	RenderingServer.canvas_item_set_parent(_root.rid, host.get_canvas_item())
	if _root.order != order:
		_root.order = order
		RenderingServer.canvas_item_set_draw_index(_root.rid, order)
	_base = Transform2D.IDENTITY
	_space = Transform2D.IDENTITY
	_still = null
	_recording = false
	_open(_root)


func finish() -> void:
	_close()
	_stroke_path.clear()
	_stroke_joins.clear()


## Lets go of all kept art. Its paint calls often hold the painter, so nothing
## would be freed while the painter still held them.
func release() -> void:
	_clear_layer(_root)
	_cursors.clear()
	_answers.clear()


## Repaint every still on the next pass.
func invalidate() -> void:
	epoch += 1


## Called by the canvas whenever drawing code reads an animation clock.
func note_clock() -> void:
	clock_was_read = true
	if _still != null:
		_still.clocked = true


## Called by the canvas when drawing code asks whether something is going on,
## such as an animation. The art repaints when the answer changes, not while
## it goes on.
func note_answer(question: Variant, answer: Variant) -> void:
	if _still != null:
		_still.answers[question] = answer


func _is_outdated(layer: Layer) -> bool:
	if layer.clocked:
		return true
	for question in layer.answers:
		if not _answers.has(question):
			_answers[question] = ask.call(question)
		if _answers[question] != layer.answers[question]:
			return true
	return false


## Paints art that only changes with its stamp. The current transform may
## change freely; the art moves with it. Stills may hold other stills.
func still(key: Variant, stamp: Variant, paint: Callable) -> Layer:
	if _quick != null:
		_leave_quick_path()
	_flush_batches()
	var parent := _cursor.layer
	var layer: Layer = parent.named.get(key)
	if layer == null:
		layer = Layer.new()
		layer.rid = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(layer.rid, parent.rid)
		parent.named[key] = layer
	elif layer.pass_id == _pass:
		# Two pieces of art share this key, so only the first is kept.
		paint.call()
		return layer
	layer.pass_id = _pass
	_cursor.named_count += 1
	parent.children.append(layer)
	_place(layer)
	_move(layer, _space)
	if layer.epoch != epoch or layer.stamp != stamp or _is_outdated(layer):
		layer.epoch = epoch
		layer.stamp = stamp
		layer.merged = false
		layer.settled = 0
		layer.quick = false
		layer.paint = paint
		_repaint(layer, merge_at_once)
		layer.merged = merge_at_once
		layer.repainted = true
	else:
		layer.repainted = false
		_keep(layer)
	settling = settling or not layer.merged
	pen = RID()
	return layer


## Place retained art relative to the current drawing, including inside live layers.
func still_at(key: Variant, position: Vector2, stamp: Variant, paint: Callable) -> void:
	var previous := _base * _space
	draw_set_transform_matrix(previous.translated_local(position))
	still(key, stamp, paint)
	draw_set_transform_matrix(previous)


## Paints moving art. Inside a still it runs again on every pass.
func live(paint: Callable) -> void:
	if _still == null:
		paint.call()
		return
	if _quick != null:
		_leave_quick_path()
	_flush_batches()
	var parent := _cursor.layer
	var index := _cursor.next_part
	_cursor.next_part += 1
	var part: Layer
	if index < parent.parts.size():
		part = parent.parts[index]
	else:
		part = Layer.new()
		part.rid = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(part.rid, parent.rid)
		part.moving = true
		parent.parts.append(part)
	parent.children.append(part)
	_place(part)
	_move(part, _space)
	part.paint = paint
	part.quick = false
	_repaint(part, false)
	pen = RID()


## Runs the moving parts of art that is otherwise unchanged.
func _keep(layer: Layer) -> void:
	if not layer.merged:
		layer.settled += 1
		if layer.settled > SETTLE_PASSES and _merges_left > 0:
			_merges_left -= 1
			_repaint(layer, true)
			layer.merged = true
			return
	for child in layer.children:
		child.placed = layer.placed * child.space
		child.pass_id = _pass
		if child.quick:
			_repaint_quick(child)
		elif child.moving or _is_outdated(child):
			_repaint(child, false)
		else:
			_keep(child)


## Art that read the clock last time is moving, so it paints as live art.
func _repaint(layer: Layer, merge: bool) -> void:
	var was_still := _still
	var was_recording := _recording
	var was_batches := _batches
	var was_space := _space
	var was_base := _base
	var moves := layer.moving or layer.clocked
	layer.clocked = false
	layer.answers.clear()
	_still = null if layer.moving else layer
	_recording = merge
	_batches = []
	_base = layer.placed
	_space = Transform2D.IDENTITY
	_open(layer)
	layer.paint.call()
	_flush_batches()
	_close()
	layer.quick = moves and layer.children.is_empty() and layer.leaves.size() == 1 and layer.leaf_spaces[0] == Transform2D.IDENTITY
	if layer.quick and not layer.moving:
		layer.quick = layer.clocked
	_still = was_still
	_recording = was_recording
	_batches = was_batches
	_space = was_space
	_base = was_base


## Repaints a moving part made of a single run of commands.
func _repaint_quick(layer: Layer) -> void:
	var was_still := _still
	var was_space := _space
	var was_base := _base
	var was_recording := _recording
	_still = null if layer.moving else layer
	_recording = false
	_base = layer.placed
	_space = Transform2D.IDENTITY
	_quick = layer
	pen = layer.leaves[0]
	RenderingServer.canvas_item_clear(pen)
	layer.paint.call()
	if _quick == null:
		_close()
		layer.quick = false
	_quick = null
	_still = was_still
	_space = was_space
	_base = was_base
	_recording = was_recording


## The part turned out to need more than one run of commands after all.
func _leave_quick_path() -> void:
	var layer := _quick
	_quick = null
	_open(layer)
	_cursor.leaf = 0
	_cursor.next_order = 1


func _open(layer: Layer) -> void:
	_depth += 1
	if _depth == _cursors.size():
		_cursors.append(Cursor.new())
	_cursor = _cursors[_depth]
	_cursor.layer = layer
	_cursor.leaf = -1
	_cursor.next_order = 0
	_cursor.next_part = 0
	_cursor.named_count = 0
	layer.children.clear()
	pen = RID()


func _close() -> void:
	var layer := _cursor.layer
	var used := _cursor.leaf + 1
	if used < layer.leaves.size():
		for index in range(used, layer.leaves.size()):
			RenderingServer.free_rid(layer.leaves[index])
		layer.leaves.resize(used)
		layer.leaf_orders.resize(used)
		layer.leaf_spaces.resize(used)
	if _cursor.next_part < layer.parts.size():
		for index in range(_cursor.next_part, layer.parts.size()):
			_free_layer(layer.parts[index])
		layer.parts.resize(_cursor.next_part)
	if _cursor.named_count < layer.named.size():
		for key: Variant in layer.named.keys():
			var child: Layer = layer.named[key]
			if child.pass_id != _pass:
				_free_layer(child)
				layer.named.erase(key)
	_depth -= 1
	_cursor = _cursors[_depth] if _depth >= 0 else null
	pen = RID()


func _place(layer: Layer) -> void:
	var order := _cursor.next_order
	_cursor.next_order += 1
	if layer.order != order:
		layer.order = order
		RenderingServer.canvas_item_set_draw_index(layer.rid, order)


## Positions a whole layer. Its art is painted relative to this.
func _move(layer: Layer, space: Transform2D) -> void:
	layer.placed = _base * space
	if layer.space != space:
		layer.space = space
		RenderingServer.canvas_item_set_transform(layer.rid, space)


func _leaf() -> RID:
	if _quick != null:
		_leave_quick_path()
	var layer := _cursor.layer
	_cursor.leaf += 1
	var index := _cursor.leaf
	if index >= layer.leaves.size():
		var created := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(created, layer.rid)
		if _filter != RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_DEFAULT:
			RenderingServer.canvas_item_set_default_texture_filter(created, _filter)
		layer.leaves.append(created)
		layer.leaf_orders.append(-1)
		layer.leaf_spaces.append(Transform2D.IDENTITY)
	else:
		RenderingServer.canvas_item_clear(layer.leaves[index])
	pen = layer.leaves[index]
	if layer.leaf_orders[index] != _cursor.next_order:
		layer.leaf_orders[index] = _cursor.next_order
		RenderingServer.canvas_item_set_draw_index(pen, _cursor.next_order)
	_cursor.next_order += 1
	if layer.leaf_spaces[index] != _space:
		layer.leaf_spaces[index] = _space
		RenderingServer.canvas_item_set_transform(pen, _space)
	return pen


static func _free_layer(layer: Layer) -> void:
	_clear_layer(layer)
	RenderingServer.free_rid(layer.rid)


static func _clear_layer(layer: Layer) -> void:
	for child: Layer in layer.named.values():
		_free_layer(child)
	for part in layer.parts:
		_free_layer(part)
	for leaf in layer.leaves:
		RenderingServer.free_rid(leaf)
	layer.named.clear()
	layer.parts.clear()
	layer.children.clear()
	layer.leaves.clear()
	layer.leaf_orders.clear()
	layer.leaf_spaces.clear()
	layer.paint = Callable()


# --- Drawing calls, matching CanvasItem ------------------------------------


func draw_set_transform(position: Vector2, rotation: float = 0.0, scale: Vector2 = Vector2.ONE) -> void:
	draw_set_transform_matrix(Transform2D(rotation, scale, 0.0, position))


func draw_set_transform_matrix(transform: Transform2D) -> void:
	var space := transform
	if transform == _base:
		space = Transform2D.IDENTITY
	elif _base != Transform2D.IDENTITY:
		space = _base.affine_inverse() * transform
	if space == _space:
		return
	if _recording:
		_flush_batches()
	_space = space
	pen = RID()


func draw_rect(rect: Rect2, color: Color, filled: bool = true, width: float = NO_WIDTH, antialiased: bool = false) -> void:
	if antialiased or (not filled and width < 0.0):
		_outline(rect.abs(), color, filled, width, antialiased)
		return
	if filled:
		if _recording:
			_record_rect(rect.abs(), color)
		else:
			RenderingServer.canvas_item_add_rect(pen if pen.is_valid() else _leaf(), rect.abs(), color)
		return
	var area := rect.abs()
	var half := width * 0.5
	if width >= area.size.x or width >= area.size.y:
		draw_rect(area.grow(half), color)
		return
	# Four bars cover the same pixels as an outline and share the shape batch.
	var outer := area.grow(half)
	var top := Rect2(outer.position, Vector2(outer.size.x, width))
	var bottom := Rect2(Vector2(outer.position.x, area.end.y - half), Vector2(outer.size.x, width))
	var side := area.size.y - width
	var left := Rect2(Vector2(outer.position.x, area.position.y + half), Vector2(width, side))
	var right := Rect2(Vector2(area.end.x - half, area.position.y + half), Vector2(width, side))
	if _recording:
		_record_rect(top, color)
		_record_rect(left, color)
		_record_rect(right, color)
		_record_rect(bottom, color)
		return
	var item := pen if pen.is_valid() else _leaf()
	RenderingServer.canvas_item_add_rect(item, top, color)
	RenderingServer.canvas_item_add_rect(item, left, color)
	RenderingServer.canvas_item_add_rect(item, right, color)
	RenderingServer.canvas_item_add_rect(item, bottom, color)


## A run of solid rectangles sharing a color and transform.
func draw_rects(rects: Array[Rect2], color: Color) -> void:
	if _recording:
		for rect in rects:
			_record_rect(rect.abs(), color)
		return
	if rects.is_empty():
		return
	var item := pen if pen.is_valid() else _leaf()
	for rect in rects:
		RenderingServer.canvas_item_add_rect(item, rect.abs(), color)


func _outline(area: Rect2, color: Color, filled: bool, width: float, antialiased: bool) -> void:
	if not filled and (width >= area.size.x or width >= area.size.y):
		draw_rect(area.grow(width * 0.5), color, true, NO_WIDTH, antialiased)
		return
	if filled:
		if _recording:
			_record_call(&"_put_rect", null, area.grow(2.0), [area, color])
		else:
			RenderingServer.canvas_item_add_rect(pen if pen.is_valid() else _leaf(), area, color, true)
		return
	var corners := PackedVector2Array([
		area.position, area.position + Vector2(area.size.x, 0.0), area.end,
		area.position + Vector2(0.0, area.size.y), area.position,
	])
	draw_polyline(corners, color, width, antialiased)


func draw_line(from: Vector2, to: Vector2, color: Color, width: float = NO_WIDTH, antialiased: bool = false) -> void:
	if width > 0.0 and not antialiased:
		var half := width * 0.5
		# Level lines are rectangles, which share the shape batch.
		if from.y == to.y and from.x != to.x:
			draw_rect(Rect2(minf(from.x, to.x), from.y - half, absf(to.x - from.x), width), color)
			return
		if from.x == to.x and from.y != to.y:
			draw_rect(Rect2(from.x - half, minf(from.y, to.y), width, absf(to.y - from.y)), color)
			return
		if _recording:
			var across := (from - to).orthogonal().normalized() * half
			_record_shape(PackedVector2Array([from + across, from - across, to - across, to + across]), PackedColorArray([color]), _QUAD)
			return
	if _recording:
		if width > 0.0:
			_record_smooth_line(from, to, color, width)
		else:
			_record_call(&"_put_line", null, _span(from, to, 3.0), [from, to, color, width, antialiased])
		return
	RenderingServer.canvas_item_add_line(pen if pen.is_valid() else _leaf(), from, to, color, width, antialiased)


func draw_circle(position: Vector2, radius: float, color: Color, filled: bool = true, width: float = NO_WIDTH, antialiased: bool = false) -> void:
	if not filled or antialiased:
		if filled and _recording:
			_record_smooth_circle(position, radius, color)
		elif filled:
			RenderingServer.canvas_item_add_circle(pen if pen.is_valid() else _leaf(), position, radius, color, true)
		elif width >= 2.0 * radius:
			draw_circle(position, radius + 0.5 * width, color, true, NO_WIDTH, antialiased)
		else:
			var ring := Transform2D(0.0, Vector2(radius, radius), 0.0, position) * _disc_points()
			ring.append(ring[0])
			draw_polyline(ring, color, width, antialiased)
		return
	if _recording:
		_record_shape(Transform2D(0.0, Vector2(radius, radius), 0.0, position) * _disc_points(), PackedColorArray([color]), _disc_indices())
		return
	var target := pen if pen.is_valid() else _leaf()
	var pose := Transform2D(0.0, Vector2(radius, radius), 0.0, position)
	# The dummy rendering server can reject ArrayMesh allocation. Submit
	# the same triangles directly on that backend.
	if _direct_disc:
		RenderingServer.canvas_item_add_triangle_array(target, _disc_indices(), pose * _disc_points(), PackedColorArray([color]))
		return
	# One shared disc avoids building a new GPU buffer for every circle.
	RenderingServer.canvas_item_add_mesh(target, _disc_mesh().get_rid(), pose, color)


func draw_arc(center: Vector2, radius: float, start_angle: float, end_angle: float, point_count: int, color: Color, width: float = NO_WIDTH, antialiased: bool = false) -> void:
	var sweep := clampf(end_angle - start_angle, -TAU, TAU)
	var points: PackedVector2Array
	if start_angle == 0.0 and sweep == TAU and point_count >= 3 and point_count <= 128:
		# A ring includes the sample at TAU, unlike the disc's perimeter.
		if not _unit_rings.has(point_count):
			_unit_rings[point_count] = _arc_points(Vector2.ZERO, 1.0, 0.0, TAU, point_count)
		points = Transform2D(0.0, Vector2(radius, radius), 0.0, center) * _unit_rings[point_count]
	else:
		points = _arc_points(center, radius, start_angle, sweep, point_count)
	draw_polyline(points, color, width, antialiased)


static func _arc_points(center: Vector2, radius: float, start_angle: float, sweep: float, point_count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	points.resize(point_count)
	for index in point_count:
		var angle := (float(index) / (float(point_count) - 1.0)) * sweep + start_angle
		points[index] = center + Vector2(cos(angle), sin(angle)) * radius
	return points


func draw_polyline(points: PackedVector2Array, color: Color, width: float = NO_WIDTH, antialiased: bool = false) -> void:
	if points.size() < 2:
		return
	if _recording and width > 0.0:
		_record_polyline(points, color, width, antialiased)
		return
	if _recording:
		_record_call(&"_put_polyline", null, _around(points, 3.0), [points, color, width, antialiased])
		return
	RenderingServer.canvas_item_add_polyline(pen if pen.is_valid() else _leaf(), points, PackedColorArray([color]), width, antialiased)


func draw_multiline(points: PackedVector2Array, color: Color, width: float = NO_WIDTH, antialiased: bool = false) -> void:
	if points.is_empty():
		return
	if _recording:
		_record_call(&"_put_multiline", null, _around(points, maxf(2.0, width) + 1.0), [points, color, width, antialiased])
		return
	if not pen.is_valid():
		_leaf()
	_put_multiline(points, color, width, antialiased)


func draw_dashed_line(from: Vector2, to: Vector2, color: Color, width: float = NO_WIDTH, dash: float = 2.0, aligned: bool = true, antialiased: bool = false) -> void:
	var span := to - from
	var length := span.length()
	var step := dash * span.normalized()
	if length < dash or step == Vector2.ZERO:
		draw_line(from, to, color, width, antialiased)
		return
	var steps := ceili(length / dash) if aligned else floori(length / dash)
	if steps % 2 == 0:
		steps -= 1
	var offset := from
	if aligned:
		offset += span.normalized() * (length - float(steps) * dash) / 2.0
	var points := PackedVector2Array()
	for index in range(0, steps, 2):
		points.append(from if index == 0 else offset)
		points.append(to if aligned and index == steps - 1 else offset + step)
		offset += step * 2.0
	draw_multiline(points, color, width, antialiased)


func draw_triangles(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	if _recording:
		_record_shape(points, colors, indices)
	else:
		RenderingServer.canvas_item_add_triangle_array(pen if pen.is_valid() else _leaf(), indices, points, colors)


func draw_colored_polygon(points: PackedVector2Array, color: Color, uvs: PackedVector2Array = PackedVector2Array(), texture: Texture2D = null) -> void:
	draw_polygon(points, PackedColorArray([color]), uvs, texture)


func draw_polygon(points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array = PackedVector2Array(), texture: Texture2D = null) -> void:
	if texture == null and (colors.size() == 1 or colors.size() == points.size()):
		var simple := points.size() == 3 or _is_convex(points) and (colors.size() == 1 or points.size() == 4 and _blends_evenly(points, colors))
		if _recording:
			var triangles := Geometry2D.triangulate_polygon(points) if not simple or points.size() > 4 else _QUAD if points.size() == 4 else _TRIANGLE
			if not triangles.is_empty():
				_record_shape(points, colors, triangles)
				return
		elif simple:
			# Shapes this small draw without a GPU buffer of their own.
			if points.size() > 4:
				for index in range(1, points.size() - 1, 2):
					var piece := PackedVector2Array([points[0], points[index], points[index + 1]])
					if index + 2 < points.size():
						piece.append(points[index + 2])
					draw_polygon(piece, colors)
				return
			if colors.size() == 1:
				var color := colors[0]
				colors = PackedColorArray()
				colors.resize(points.size())
				colors.fill(color)
			RenderingServer.canvas_item_add_primitive(pen if pen.is_valid() else _leaf(), points, colors, _NO_UVS, RID())
			return
	if _recording:
		_record_call(&"_put_polygon", null, _around(points, 1.0), [points, colors, uvs, texture])
		return
	if not pen.is_valid():
		_leaf()
	_put_polygon(points, colors, uvs, texture)


func draw_primitive(points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array, texture: Texture2D = null) -> void:
	if not _recording:
		if not pen.is_valid():
			_leaf()
		_put_primitive(points, colors, uvs, texture)
	elif texture == null and points.size() > 2:
		_record_shape(points, colors, _QUAD if points.size() == 4 else _TRIANGLE)
	else:
		var kind: Variant = "primitive %d %d" % [texture.get_instance_id(), points.size()] if texture != null else null
		_record_call(&"_put_primitive", kind, _around(points, 1.0), [points, colors, uvs, texture])


func draw_texture(texture: Texture2D, position: Vector2, modulate: Color = Color.WHITE) -> void:
	if texture == null:
		return
	if _recording:
		_record_call(&"_put_texture", texture, Rect2(position, texture.get_size()), [texture, position, modulate])
		return
	texture.draw(pen if pen.is_valid() else _leaf(), position, modulate)


func draw_texture_rect(texture: Texture2D, rect: Rect2, tile: bool, modulate: Color = Color.WHITE, transpose: bool = false) -> void:
	if texture == null:
		return
	if _recording:
		_record_call(&"_put_texture_rect", texture, rect.abs(), [texture, rect, tile, modulate, transpose])
		return
	texture.draw_rect(pen if pen.is_valid() else _leaf(), rect, tile, modulate, transpose)


func draw_texture_rect_region(texture: Texture2D, rect: Rect2, source: Rect2, modulate: Color = Color.WHITE, transpose: bool = false, clip_uv: bool = true) -> void:
	if texture == null:
		return
	if _recording:
		_record_call(&"_put_texture_region", texture, rect.abs(), [texture, rect, source, modulate, transpose, clip_uv])
		return
	texture.draw_rect_region(pen if pen.is_valid() else _leaf(), rect, source, modulate, transpose, clip_uv)


func draw_string(font: Font, position: Vector2, text: String, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font_size: int = 16, modulate: Color = Color.WHITE, justification_flags: int = 3, direction: TextServer.Direction = TextServer.DIRECTION_AUTO, orientation: TextServer.Orientation = TextServer.ORIENTATION_HORIZONTAL, oversampling: float = 0.0) -> void:
	if _recording:
		var extent := Vector2(width if width > 0.0 else font.get_string_size(text, alignment, width, font_size).x, font.get_height(font_size))
		var bounds := Rect2(position - Vector2(1.0, font.get_ascent(font_size) + 1.0), extent + Vector2(3.0, 3.0))
		_record_call(&"_put_string", _font_kind(font, font_size), bounds, [font, position, text, alignment, width, font_size, modulate, justification_flags, direction, orientation, oversampling])
		return
	font.draw_string(pen if pen.is_valid() else _leaf(), position, text, alignment, width, font_size, modulate, justification_flags, direction, orientation, oversampling)


func draw_multiline_string(font: Font, position: Vector2, text: String, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font_size: int = 16, max_lines: int = -1, modulate: Color = Color.WHITE, break_flags: int = 3, justification_flags: int = 3, direction: TextServer.Direction = TextServer.DIRECTION_AUTO, orientation: TextServer.Orientation = TextServer.ORIENTATION_HORIZONTAL, oversampling: float = 0.0) -> void:
	if _recording:
		var extent := font.get_multiline_string_size(text, alignment, width, font_size, max_lines, break_flags, justification_flags, direction, orientation)
		var bounds := Rect2(position - Vector2(1.0, font.get_ascent(font_size) + 1.0), Vector2(maxf(extent.x, width), extent.y) + Vector2(3.0, 3.0))
		_record_call(&"_put_multiline_string", _font_kind(font, font_size), bounds, [font, position, text, alignment, width, font_size, max_lines, modulate, break_flags, justification_flags, direction, orientation, oversampling])
		return
	font.draw_multiline_string(pen if pen.is_valid() else _leaf(), position, text, alignment, width, font_size, max_lines, modulate, break_flags, justification_flags, direction, orientation, oversampling)


func draw_string_outline(font: Font, position: Vector2, text: String, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font_size: int = 16, size: int = 1, modulate: Color = Color.WHITE) -> void:
	if _recording:
		_flush_batches()
	font.draw_string_outline(pen if pen.is_valid() else _leaf(), position, text, alignment, width, font_size, size, modulate)


func draw_style_box(style_box: StyleBox, rect: Rect2) -> void:
	if _recording:
		_record_call(&"_put_style_box", null, style_box.get_draw_rect(rect).grow(1.0), [style_box, rect])
		return
	if not pen.is_valid():
		_leaf()
	_put_style_box(style_box, rect)


## Like draw_polygon() for a convex shape whose colors blend evenly across it.
func draw_convex(points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array, texture: Texture2D) -> void:
	for index in range(1, points.size() - 1, 2):
		var corners := PackedVector2Array([points[0], points[index], points[index + 1]])
		var shades := PackedColorArray([colors[0], colors[index], colors[index + 1]])
		var spots := PackedVector2Array([uvs[0], uvs[index], uvs[index + 1]])
		if index + 2 < points.size():
			corners.append(points[index + 2])
			shades.append(colors[index + 2])
			spots.append(uvs[index + 2])
		draw_primitive(corners, shades, spots, texture)


## Draws a line of text that was already shaped, with its top left at position.
func draw_text_line(line: TextLine, position: Vector2, modulate: Color = Color.WHITE) -> void:
	if _recording:
		var glyphs := TextServerManager.get_primary_interface().shaped_text_get_glyphs(line.get_rid())
		var kind: Variant = null if glyphs.is_empty() else "text %d %d" % [glyphs[0].font_rid.get_id(), glyphs[0].font_size]
		_record_call(&"_put_text_line", kind, Rect2(position, line.get_size()).grow(1.0), [line, position, modulate])
		return
	line.draw(pen if pen.is_valid() else _leaf(), position, modulate)


func draw_mesh(mesh: Mesh, texture: Texture2D, transform: Transform2D = Transform2D.IDENTITY, modulate: Color = Color.WHITE) -> void:
	if _recording:
		_flush_batches()
	RenderingServer.canvas_item_add_mesh(pen if pen.is_valid() else _leaf(), mesh.get_rid(), transform, modulate, texture.get_rid() if texture != null else RID())


func draw_multimesh(multimesh: MultiMesh, texture: Texture2D) -> void:
	if _recording:
		_flush_batches()
	RenderingServer.canvas_item_add_multimesh(pen if pen.is_valid() else _leaf(), multimesh.get_rid(), texture.get_rid() if texture != null else RID())


func get_theme_default_font() -> Font:
	return _font


func set_default_font(font: Font) -> void:
	if font == _font:
		return
	_font = font
	invalidate()


func set_texture_filter(filter: RenderingServer.CanvasItemTextureFilter) -> void:
	_filter = filter


# --- Merging ---------------------------------------------------------------
# Settled art is regrouped so shapes, and text of one size, draw together. A
# command never moves below one it overlaps, so the picture is unchanged.

static var _NO_UVS := PackedVector2Array()
static var _QUAD := PackedInt32Array([0, 1, 2, 0, 2, 3])
static var _TRIANGLE := PackedInt32Array([0, 1, 2])
static var _font_kinds := {}
static var _unit_disc := PackedVector2Array()
static var _smooth_discs := {}
static var _unit_rings: Dictionary[int, PackedVector2Array] = {}
static var _direct_disc := DisplayServer.get_name() == "headless"
static var _unit_disc_indices := PackedInt32Array()
static var _disc_fans: Dictionary[int, PackedInt32Array] = {}
static var _strip_indices := PackedInt32Array()


static func _disc_points() -> PackedVector2Array:
	if _unit_disc.is_empty():
		for index in 64:
			var angle := float(index) * (TAU / 64.0)
			_unit_disc.append(Vector2(cos(angle), sin(angle)))
			if index >= 2:
				_unit_disc_indices.append_array(PackedInt32Array([0, index - 1, index]))
	return _unit_disc


static func _disc_indices() -> PackedInt32Array:
	_disc_points()
	return _unit_disc_indices


static func _disc_mesh() -> ArrayMesh:
	if _disc == null:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _disc_points()
		arrays[Mesh.ARRAY_INDEX] = _disc_indices()
		_disc = ArrayMesh.new()
		_disc.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return _disc


static func _font_kind(font: Font, font_size: int) -> String:
	var fonts: Dictionary = _font_kinds.get_or_add(font_size, {})
	var id := font.get_instance_id()
	if not fonts.has(id):
		var rids := font.get_rids()
		fonts[id] = "text %d %d" % [rids[0].get_id() if not rids.is_empty() else id, font_size]
	return fonts[id]


## Only for small shapes. A bigger one is cheaper as a mesh.
static func _is_convex(points: PackedVector2Array) -> bool:
	var count := points.size()
	if count == 4:
		# Check the four turns directly. A convex outline turns the same
		# way at every corner and cannot reverse horizontally four times.
		var ab := points[1] - points[0]
		var bc := points[2] - points[1]
		var cd := points[3] - points[2]
		var da := points[0] - points[3]
		var first := da.cross(ab)
		if first * ab.cross(bc) <= 0.0 or first * bc.cross(cd) <= 0.0 or first * cd.cross(da) <= 0.0:
			return false
		return not (ab.x * bc.x < 0.0 and bc.x * cd.x < 0.0 and cd.x * da.x < 0.0)
	if count > 8:
		return false
	var turn := 0.0
	var flips := 0
	var a := points[count - 1]
	var b := points[0]
	for index in count:
		var c := points[(index + 1) % count]
		var side := (b - a).cross(c - b)
		if side == 0.0 or side * turn < 0.0:
			return false
		turn = side
		if (b.x - a.x) * (c.x - b.x) < 0.0:
			flips += 1
		a = b
		b = c
	return flips <= 2


## Whether four point colours look the same whichever way the shape is cut.
static func _blends_evenly(points: PackedVector2Array, colors: PackedColorArray) -> bool:
	var across := points[1] - points[0]
	var down := points[2] - points[0]
	var last := points[3] - points[0]
	var area := across.cross(down)
	return (colors[0] + (colors[1] - colors[0]) * (last.cross(down) / area) + (colors[2] - colors[0]) * (across.cross(last) / area)).is_equal_approx(colors[3])


func _around(points: PackedVector2Array, margin: float) -> Rect2:
	# Only the batch builder uses bounds to check for overlapping commands.
	if not _recording or points.is_empty():
		return Rect2()
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	return bounds.grow(margin)


static func _span(from: Vector2, to: Vector2, margin: float) -> Rect2:
	return Rect2(from, to - from).abs().grow(margin)


## Finds the lowest batch this command may join without going under anything
## it overlaps. A null kind never shares a batch.
func _batch_for(kind: Variant, bounds: Rect2) -> Batch:
	if _batches.is_empty():
		_tops.fill(-1)
		var area := (_base * _space).affine_inverse() * _bounds
		_grid_origin = area.position
		_grid_step = (area.size / Vector2(GRID)).max(Vector2(0.001, 0.001))
	var low := Vector2i(((bounds.position - _grid_origin) / _grid_step).floor()).clamp(Vector2i.ZERO, GRID - Vector2i.ONE)
	var high := Vector2i(((bounds.end - _grid_origin) / _grid_step).floor()).clamp(Vector2i.ZERO, GRID - Vector2i.ONE)
	var level := -1
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			level = maxi(level, _tops[y * GRID.x + x])
	if kind == null:
		level = _batches.size()
	else:
		level = maxi(level, 0)
		while level < _batches.size() and not is_same(_batches[level].kind, kind) and (typeof(kind) != typeof(_batches[level].kind) or _batches[level].kind != kind):
			level += 1
	if level == _batches.size():
		var added := Batch.new()
		added.kind = kind
		_batches.append(added)
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			_tops[y * GRID.x + x] = level
	return _batches[level]


func _record_rect(rect: Rect2, color: Color) -> void:
	# The rectangle already supplies the bounds. Write its corners straight
	# into the batch, including the opposite pair used for unmerged draws.
	var batch := _shape_batch(_NO_UVS, rect)
	var points := batch.points
	var first := points.size()
	points.resize(first + 4)
	points[first] = rect.position
	points[first + 1] = Vector2(rect.end.x, rect.position.y)
	points[first + 2] = rect.end
	points[first + 3] = Vector2(rect.position.x, rect.end.y)
	var colors := batch.colors
	colors.resize(first + 4)
	for index in 4:
		colors[first + index] = color
	_append_shape_indices(batch.indices, first, _QUAD)


func _shape_batch(points: PackedVector2Array, bounds: Rect2 = Rect2(0, 0, -1, -1)) -> Batch:
	# When all commands so far are shapes, bounds cannot affect their order.
	# Empty cells and cells covered by batch zero both search from zero.
	if _batches.size() == 1 and is_same(_batches[0].kind, SHAPES):
		return _batches[0]
	return _batch_for(SHAPES, _around(points, 0.0) if bounds.size.x < 0.0 else bounds)


## Takes one colour for the whole shape, or one for each point.
func _record_shape(points: PackedVector2Array, colors: PackedColorArray, triangles: PackedInt32Array) -> void:
	var batch := _shape_batch(points)
	var first := batch.points.size()
	batch.only_rects = false
	batch.points.append_array(points)
	if colors.size() == points.size():
		batch.colors.append_array(colors)
	else:
		for index in points.size():
			batch.colors.append(colors[0])
	if triangles.size() > 6 and is_same(triangles, _unit_disc_indices):
		# Repeated lamps often start at the same vertex each frame. The
		# first index identifies the offset, so collisions just refill
		# one slot. An odd slot count spreads evenly spaced shapes out.
		var slot := first % 67
		if not _disc_fans.has(slot) or _disc_fans[slot][0] != first:
			var fan := PackedInt32Array()
			_append_shape_indices(fan, first, triangles)
			_disc_fans[slot] = fan
		batch.indices.append_array(_disc_fans[slot])
	else:
		_append_shape_indices(batch.indices, first, triangles)


static func _append_shape_indices(indices: PackedInt32Array, first: int, triangles: PackedInt32Array) -> void:
	var offset := indices.size()
	indices.resize(offset + triangles.size())
	for index in triangles:
		indices[offset] = first + index
		offset += 1


## The next four split lines and circles into the triangles the engine would,
## so they can share the shape batch. See RendererCanvasCull in Godot 4.6.
func _record_smooth_line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var feather := FEATHER * minf(1.0, width)
	var side := (from - to).orthogonal().normalized()
	var ahead := (from - to).normalized() * feather
	var half := side * width * 0.5
	side *= feather
	var clear := Color(color, 0.0)
	var a := from + half
	var b := from - half
	var c := to - half
	var d := to + half
	_record_shape(PackedVector2Array([a, b, c, d]), PackedColorArray([color]), _QUAD)
	for edge: Array in [[a, d, side], [b, c, -side], [a, b, ahead], [d, c, -ahead]]:
		_record_shape(PackedVector2Array([edge[0], edge[0] + edge[2], edge[1] + edge[2], edge[1]]), PackedColorArray([color, clear, clear, color]), _QUAD)
	for corner: Array in [[a, side, ahead], [b, -side, ahead], [d, side, -ahead], [c, -side, -ahead]]:
		_record_shape(PackedVector2Array([corner[0], corner[0] + corner[2], corner[0] + corner[1] + corner[2], corner[0] + corner[1]]), PackedColorArray([color, clear, clear, clear]), _QUAD)


func _record_smooth_circle(center: Vector2, radius: float, color: Color) -> void:
	# Moving signs and lights repeat the same fill and feather at new centers.
	var key := [radius, color]
	var disc: Array = _smooth_discs.get(key, [])
	if disc.is_empty():
		disc = _smooth_disc(radius, color)
		if _smooth_discs.size() >= 16:
			_smooth_discs.erase(_smooth_discs.keys()[0])
		_smooth_discs[key] = disc
	_record_shape(Transform2D(0.0, Vector2(radius, radius), 0.0, center) * _disc_points(), disc[0], _disc_indices())
	_record_strip(Transform2D(0.0, center) * (disc[1] as PackedVector2Array), disc[2])


static func _smooth_disc(radius: float, color: Color) -> Array:
	var feather := FEATHER * (radius if radius < 0.5 else 1.0)
	var edge := _disc_points()
	var fill := PackedColorArray()
	fill.resize(edge.size())
	fill.fill(color)
	var ring := PackedVector2Array()
	var shades := PackedColorArray()
	var count := (edge.size() + 1) * 2
	ring.resize(count)
	shades.resize(count)
	var clear := Color(color, 0.0)
	var index := 0
	for spoke in edge:
		ring[index] = spoke * radius
		ring[index + 1] = spoke * (radius + feather)
		shades[index] = color
		shades[index + 1] = clear
		index += 2
	ring[index] = ring[0]
	ring[index + 1] = ring[1]
	shades[index] = color
	shades[index + 1] = clear
	return [fill, ring, shades]


func _record_strip(points: PackedVector2Array, colors: PackedColorArray) -> void:
	# A strip already has a color for each vertex. Build its consecutive
	# triangles directly in the batch, starting at the first new point.
	var batch := _shape_batch(points)
	var first := batch.points.size()
	batch.only_rects = false
	batch.points.append_array(points)
	batch.colors.append_array(colors)
	var end := first + points.size() - 2
	# Each strip uses the same sliding triples. Share up to 96 KiB of indices
	# across batches and write larger offsets directly into their own batch.
	if end > 8192:
		_append_strip_indices(batch.indices, first, end - first)
		return
	if _strip_indices.size() < end * 3:
		@warning_ignore("integer_division")
		var built := _strip_indices.size() / 3
		_append_strip_indices(_strip_indices, built, end - built)
	batch.indices.append_array(_strip_indices.slice(first * 3, end * 3))


static func _append_strip_indices(indices: PackedInt32Array, first: int, count: int) -> void:
	var offset := indices.size()
	indices.resize(offset + count * 3)
	for index in range(first, first + count):
		indices[offset] = index
		indices[offset + 1] = index + 1
		indices[offset + 2] = index + 2
		offset += 3


# Consecutive strokes of a table rail share its joins, even at different widths.
var _stroke_path := PackedVector2Array()
var _stroke_joins := PackedVector2Array()
var _start_tangent := Vector2.ZERO
var _end_tangent := Vector2.ZERO


func _prepare_stroke(points: PackedVector2Array, loop: bool) -> void:
	if _stroke_path == points:
		return
	# The caller can reuse and move the points between strokes.
	_stroke_path = points.duplicate()
	var count := points.size()
	_stroke_joins.resize(count)
	var first := Vector2.ZERO
	for index in range(1, count):
		first = (points[index] - points[index - 1]).normalized()
		if not first.is_zero_approx():
			break
	var last := Vector2.ZERO
	for index in range(count - 1, 0, -1):
		last = (points[index] - points[index - 1]).normalized()
		if not last.is_zero_approx():
			break
	var before := Vector2.ZERO
	for index in count:
		var along := before
		if index < count - 1:
			var next := (points[index + 1] - points[index]).normalized()
			if not next.is_zero_approx():
				along = next
		var open_start := index == 0 and not loop
		var open_end := index == count - 1 and not loop
		if index == 0 and loop:
			before = last
		elif index == count - 1 and loop:
			before = first
		if open_start:
			_start_tangent = along
		if open_end:
			_end_tangent = before
		_stroke_joins[index] = first.orthogonal() if open_start else last.orthogonal() if open_end else _joint(along, before)
		before = along


func _record_polyline(points: PackedVector2Array, color: Color, width: float, smooth: bool) -> void:
	var count := points.size()
	var loop := points[0].is_equal_approx(points[count - 1])
	_prepare_stroke(points, loop)
	var feather := FEATHER * minf(1.0, width)
	# The line itself, then the fade on either side of it.
	var line := PackedVector2Array()
	var left_edge := PackedVector2Array()
	var right_edge := PackedVector2Array()
	var line_colors := PackedColorArray()
	var edge_colors := PackedColorArray()
	var clear := Color(color, 0.0)
	var caps := smooth and not loop
	# Two vertices per point, plus a pair at each open end. The feather
	# finishes with one extra vertex on each side of the end cap.
	var vertex_count := 2 * count + (4 if caps else 0)
	line.resize(vertex_count)
	line_colors.resize(vertex_count)
	line_colors.fill(color)
	if smooth:
		var edge_count := vertex_count + (1 if caps else 0)
		left_edge.resize(edge_count)
		right_edge.resize(edge_count)
		edge_colors.resize(edge_count)
		edge_colors.fill(clear)
	var at := 2 if caps else 0
	for index in count:
		var across := _stroke_joins[index]
		var half := across * width * 0.5
		var left := points[index] + half
		var right := points[index] - half
		line[at] = left
		line[at + 1] = right
		if smooth:
			var fade := across * feather
			left_edge[at] = left
			left_edge[at + 1] = left + fade
			right_edge[at] = right
			right_edge[at + 1] = right - fade
			edge_colors[at] = color
			if caps and index == 0:
				var cap := -_start_tangent * feather
				line[0] = left + cap
				line[1] = right + cap
				line_colors[0] = clear
				line_colors[1] = clear
				left_edge[0] = left + cap
				left_edge[1] = left + cap + fade
				right_edge[0] = right + cap
				right_edge[1] = right + cap - fade
			if caps and index == count - 1:
				var cap := _end_tangent * feather
				line[-2] = left + cap
				line[-1] = right + cap
				line_colors[-2] = clear
				line_colors[-1] = clear
				left_edge[-3] = left
				left_edge[-2] = left + cap + fade
				left_edge[-1] = left + cap
				right_edge[-3] = right
				right_edge[-2] = right + cap - fade
				right_edge[-1] = right + cap
				edge_colors[-3] = color
		at += 2
	_record_strip(line, line_colors)
	if smooth:
		_record_strip(left_edge, edge_colors)
		_record_strip(right_edge, edge_colors)


## Which way, and how far, the corner between two parts of a line points.
static func _joint(along: Vector2, before: Vector2) -> Vector2:
	var middle := (before * along.length() - along * before.length()).normalized()
	var turn := sin(atan2(middle.cross(before), middle.dot(before)))
	var reach := 1.0
	if not is_zero_approx(turn) and not along.is_equal_approx(before):
		reach = clampf(1.0 / turn, -3.0, 3.0)
	else:
		middle = along.orthogonal()
	if middle.is_zero_approx():
		middle = along.orthogonal()
	return middle * reach


func _record_call(method: StringName, kind: Variant, bounds: Rect2, arguments: Array) -> void:
	# Drawing code often moves the same points along for its next line.
	for index in arguments.size():
		if typeof(arguments[index]) >= TYPE_PACKED_BYTE_ARRAY:
			arguments[index] = arguments[index].duplicate()
	_batch_for(kind, bounds).calls.append([method, arguments])


func _flush_batches() -> void:
	if not _recording or _batches.is_empty():
		return
	for batch in _batches:
		if not pen.is_valid():
			_leaf()
		if batch.only_rects and batch.colors.size() <= RECTS_TO_MERGE * 4:
			# The renderer draws neighbouring rectangles together by itself.
			for index in range(0, batch.colors.size(), 4):
				RenderingServer.canvas_item_add_rect(pen, Rect2(batch.points[index], batch.points[index + 2] - batch.points[index]), batch.colors[index])
		elif not batch.points.is_empty():
			RenderingServer.canvas_item_add_triangle_array(pen, batch.indices, batch.points, batch.colors)
		for call: Array in batch.calls:
			callv(call[0], call[1])
	_batches = []


func _put_rect(rect: Rect2, color: Color) -> void:
	RenderingServer.canvas_item_add_rect(pen, rect, color, true)


func _put_line(from: Vector2, to: Vector2, color: Color, width: float, antialiased: bool) -> void:
	RenderingServer.canvas_item_add_line(pen, from, to, color, width, antialiased)


func _put_polyline(points: PackedVector2Array, color: Color, width: float, antialiased: bool) -> void:
	RenderingServer.canvas_item_add_polyline(pen, points, PackedColorArray([color]), width, antialiased)


func _put_multiline(points: PackedVector2Array, color: Color, width: float, antialiased: bool) -> void:
	RenderingServer.canvas_item_add_multiline(pen, points, PackedColorArray([color]), width, antialiased)


func _put_polygon(points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array, texture: Texture2D) -> void:
	RenderingServer.canvas_item_add_polygon(pen, points, colors, uvs, texture.get_rid() if texture != null else RID())


func _put_text_line(line: TextLine, position: Vector2, modulate: Color) -> void:
	line.draw(pen, position, modulate)


func _put_primitive(points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array, texture: Texture2D) -> void:
	RenderingServer.canvas_item_add_primitive(pen, points, colors, uvs, texture.get_rid() if texture != null else RID())


func _put_texture(texture: Texture2D, position: Vector2, modulate: Color) -> void:
	texture.draw(pen, position, modulate)


func _put_texture_rect(texture: Texture2D, rect: Rect2, tile: bool, modulate: Color, transpose: bool) -> void:
	texture.draw_rect(pen, rect, tile, modulate, transpose)


func _put_texture_region(texture: Texture2D, rect: Rect2, source: Rect2, modulate: Color, transpose: bool, clip_uv: bool) -> void:
	texture.draw_rect_region(pen, rect, source, modulate, transpose, clip_uv)


func _put_string(font: Font, position: Vector2, text: String, alignment: HorizontalAlignment, width: float, font_size: int, modulate: Color, justification_flags: int, direction: TextServer.Direction, orientation: TextServer.Orientation, oversampling: float) -> void:
	font.draw_string(pen, position, text, alignment, width, font_size, modulate, justification_flags, direction, orientation, oversampling)


func _put_multiline_string(font: Font, position: Vector2, text: String, alignment: HorizontalAlignment, width: float, font_size: int, max_lines: int, modulate: Color, break_flags: int, justification_flags: int, direction: TextServer.Direction, orientation: TextServer.Orientation, oversampling: float) -> void:
	font.draw_multiline_string(pen, position, text, alignment, width, font_size, max_lines, modulate, break_flags, justification_flags, direction, orientation, oversampling)


func _put_style_box(style_box: StyleBox, rect: Rect2) -> void:
	style_box.draw(pen, rect)
