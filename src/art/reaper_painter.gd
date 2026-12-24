# The reaper and the blanket, in the tokens' style: heavy dark outlines, flat facets, light from the left.
# Colours come from the `reaper` row of art.json. The cloak sways in cloak.gdshader; only `life` is drawn
# every frame.
class_name ReaperPainter
extends RefCounted

const EYES := [Vector2(0.14, 0.25), Vector2(0.86, 0.26), Vector2(0.33, 0.8), Vector2(0.68, 0.79), Vector2(0.5, 0.22), Vector2(0.13, 0.76), Vector2(0.88, 0.75)]


# What stands still behind the cloak: a cold mist and the scythe. On `foot`, `s` tall.
static func behind(ci: CanvasItem, foot: Vector2, s: float, row: Dictionary) -> void:
	var b := TriBatch.new()
	var t := Transform2D(0.0, Vector2(s, s), 0.0, foot)
	b.ellipse(t * Vector2(0, -0.5), Vector2(0.46, 0.6) * s, Color(Color(row.palette.mist), 0.0), Color(row.palette.mist), 48)
	_scythe(b, t, s, row.palette)
	b.draw(ci)


# The cloak, with nothing in it.
static func figure(ci: CanvasItem, foot: Vector2, s: float, row: Dictionary) -> void:
	var p: Dictionary = row.palette
	var b := TriBatch.new()
	var t := Transform2D(0.0, Vector2(s, s), 0.0, foot)
	var dark := Color(p.outline)
	var cloak := Color(p.cloak)
	var lit := Color(p.cloak_light)
	# Rags trailing off to both sides.
	for rag: Array in [[-0.2, -0.36, -0.47, 0.05], [-0.16, -0.24, -0.38, 0.05], [0.2, -0.34, 0.44, 0.03], [0.17, -0.24, 0.34, 0.05]]:
		_rag(b, t, s, Vector2(rag[0], rag[1]), Vector2(rag[2], rag[3]), cloak.darkened(0.3), dark)
	var left: Array[Vector2] = [Vector2(-0.13, -0.6), Vector2(-0.17, -0.42), Vector2(-0.2, -0.3), Vector2(-0.235, -0.18), Vector2(-0.27, -0.07), Vector2(-0.3, 0.04)]
	var robe := PackedVector2Array(left)
	for i in range(left.size() - 1, -1, -1):
		robe.append(left[i] * Vector2(-1, 1))
	_outline(b, t * robe, s * 0.035, dark)
	b.shape(t * robe, cloak)
	b.shape(t * PackedVector2Array(left + ([Vector2(-0.16, 0.04), Vector2(-0.13, -0.12), Vector2(-0.09, -0.3), Vector2(-0.05, -0.5)] as Array[Vector2])), lit)
	for fold: Array in [[0.0, -0.5, 0.0, 0.045], [0.07, -0.42, 0.1, 0.02], [-0.07, -0.42, -0.11, 0.02], [0.12, -0.34, 0.19, 0.022], [-0.12, -0.34, -0.21, 0.018], [0.16, -0.2, 0.25, 0.013]]:
		_fold(b, t, Vector2(fold[0], fold[1]), Vector2(fold[2], 0.04), fold[3], dark)
	b.polyline(t * PackedVector2Array([Vector2(-0.18, -0.335), Vector2(-0.06, -0.315), Vector2(0.07, -0.318), Vector2(0.18, -0.34)]), s * 0.03, dark) # a rope belt
	b.polyline(t * PackedVector2Array([Vector2(-0.175, -0.335), Vector2(-0.06, -0.315), Vector2(0.07, -0.318), Vector2(0.175, -0.34)]), s * 0.013, Color(p.trim).darkened(0.2))
	_hourglass(b, t * Transform2D(0.12, Vector2(-0.1, -0.215)), s, p)
	for side: float in [-1.0, 1.0]:
		_sleeve(b, t * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), s, p, lit if side < 0 else cloak)
	_hood(b, t, s, p)
	b.draw(ci)


# A tattered strip from `from` to `to`, in enough pieces to ripple.
static func _rag(b: TriBatch, t: Transform2D, s: float, from: Vector2, to: Vector2, color: Color, dark: Color) -> void:
	var one: Array[Vector2] = []
	var other: Array[Vector2] = []
	for i in 7:
		var f := i / 6.0
		var at := from.lerp(to, f) + Vector2(0, 0.05 * sin(f * PI))
		var half := 0.055 * (1.0 - f) + (0.012 if i % 2 else 0.0)
		one.append(at + Vector2(half, -half * 0.5))
		other.push_front(at - Vector2(half, -half * 0.5))
	other.pop_front()
	var strip := t * PackedVector2Array(one + other)
	_outline(b, strip, s * 0.02, dark)
	b.shape(strip, color)


# A crease that widens downwards, in pieces so it bends with the cloth.
static func _fold(b: TriBatch, t: Transform2D, from: Vector2, to: Vector2, half: float, dark: Color) -> void:
	for i in 5:
		var f := i / 5.0
		var g := (i + 1) / 5.0
		var a := from.lerp(to, f)
		var z := from.lerp(to, g)
		b.poly(t * PackedVector2Array([a - Vector2(half * f + 0.001, 0), a + Vector2(half * f + 0.001, 0), z + Vector2(half * g, 0), z - Vector2(half * g, 0)]), Color(dark, 0.8))


static func _scythe(b: TriBatch, t: Transform2D, s: float, p: Dictionary) -> void:
	var dark := Color(p.outline)
	var foot := Vector2(0.385, 0.03)
	var top := Vector2(0.315, -0.98)
	b.line(t * foot, t * top, s * 0.052, dark)
	b.line(t * foot, t * top, s * 0.028, Color(p.wood))
	b.line(t * (foot - Vector2(0.007, 0)), t * (top - Vector2(0.007, 0)), s * 0.009, Color(p.wood).lightened(0.3))
	for f: float in [0.12, 0.17, 0.52, 0.57, 0.62]: # leather wraps
		var at := foot.lerp(top, f)
		b.line(t * (at + Vector2(-0.019, 0.007)), t * (at + Vector2(0.019, -0.007)), s * 0.016, Color(p.trim).darkened(0.35))
	var back: Array[Vector2] = [Vector2(0.36, -0.93), Vector2(0.2, -1.01), Vector2(0.02, -1.02), Vector2(-0.16, -0.95), Vector2(-0.29, -0.83), Vector2(-0.37, -0.68)]
	var edge: Array[Vector2] = [Vector2(-0.26, -0.76), Vector2(-0.12, -0.845), Vector2(-0.085, -0.82), Vector2(-0.06, -0.87), Vector2(0.08, -0.89), Vector2(0.22, -0.88), Vector2(0.35, -0.85)]
	var blade := PackedVector2Array(back + edge)
	_outline(b, t * blade, s * 0.036, dark)
	b.shape(t * blade, Color(p.blade).darkened(0.35))
	# The ground edge catches the light; the back stays dark.
	b.shape(t * PackedVector2Array([Vector2(-0.37, -0.68), Vector2(-0.27, -0.795), Vector2(-0.13, -0.885), Vector2(0.04, -0.93), Vector2(0.22, -0.92), Vector2(0.35, -0.89),
		Vector2(0.35, -0.85), Vector2(0.22, -0.88), Vector2(0.08, -0.89), Vector2(-0.06, -0.87), Vector2(-0.085, -0.82), Vector2(-0.12, -0.845), Vector2(-0.26, -0.76)]), Color(p.blade))
	b.polyline(t * PackedVector2Array([Vector2(0.2, -0.985), Vector2(0.02, -0.995), Vector2(-0.14, -0.93)]), s * 0.008, Color(p.blade).lightened(0.1))
	for x: float in [0.13, 0.21]: # rivets
		b.ellipse(t * Vector2(x, -0.955), Vector2(0.011, 0.011) * s, dark, dark, 10)
	var collar := t * PackedVector2Array([Vector2(0.285, -0.955), Vector2(0.316, -1.0), Vector2(0.352, -0.955), Vector2(0.356, -0.85), Vector2(0.327, -0.815), Vector2(0.292, -0.85)])
	_outline(b, collar, s * 0.03, dark)
	b.poly(collar, Color(p.trim).darkened(0.3), Color(p.trim))


static func _hourglass(b: TriBatch, t: Transform2D, s: float, p: Dictionary) -> void:
	var dark := Color(p.outline)
	b.line(t * Vector2(0, -0.1), t * Vector2(0, -0.06), s * 0.012, Color(p.trim))
	var glass := t * PackedVector2Array([Vector2(-0.032, -0.05), Vector2(0.032, -0.05), Vector2(0.007, 0.0), Vector2(0.032, 0.05), Vector2(-0.032, 0.05), Vector2(-0.007, 0.0)])
	_outline(b, glass, s * 0.026, dark)
	b.shape(glass, Color(p.blade).darkened(0.45))
	b.poly(t * PackedVector2Array([Vector2(0, 0.02), Vector2(0.028, 0.048), Vector2(-0.028, 0.048)]), Color(p.bone).darkened(0.25))
	for y: float in [-0.055, 0.055]:
		b.line(t * Vector2(-0.042, y), t * Vector2(0.042, y), s * 0.03, dark)
		b.line(t * Vector2(-0.038, y), t * Vector2(0.038, y), s * 0.015, Color(p.trim))


# Drawn for the right arm; the left is its mirror image.
static func _sleeve(b: TriBatch, t: Transform2D, s: float, p: Dictionary, color: Color) -> void:
	var dark := Color(p.outline)
	var sleeve := t * PackedVector2Array([Vector2(0.08, -0.62), Vector2(0.18, -0.58), Vector2(0.27, -0.48), Vector2(0.35, -0.36), Vector2(0.43, -0.24), Vector2(0.425, -0.17), Vector2(0.4, -0.08),
		Vector2(0.375, -0.13), Vector2(0.345, -0.02), Vector2(0.32, -0.11), Vector2(0.285, -0.05), Vector2(0.26, -0.14), Vector2(0.225, -0.11), Vector2(0.21, -0.22), Vector2(0.14, -0.38)])
	_outline(b, sleeve, s * 0.034, dark)
	b.shape(sleeve, color)
	b.shape(t * PackedVector2Array([Vector2(0.18, -0.58), Vector2(0.27, -0.48), Vector2(0.35, -0.36), Vector2(0.43, -0.24), Vector2(0.385, -0.245), Vector2(0.31, -0.35), Vector2(0.23, -0.46), Vector2(0.15, -0.54)]), color.lightened(0.07))
	_fold(b, t, Vector2(0.2, -0.44), Vector2(0.31, -0.14), 0.014, dark)
	_fold(b, t, Vector2(0.16, -0.44), Vector2(0.25, -0.16), 0.014, dark)
	b.shape(t * PackedVector2Array([Vector2(0.425, -0.235), Vector2(0.415, -0.16), Vector2(0.39, -0.11), Vector2(0.365, -0.15), Vector2(0.34, -0.12), Vector2(0.35, -0.2), Vector2(0.38, -0.235)]), dark) # into the cuff


# A deep cowl over nothing at all.
static func _hood(b: TriBatch, t: Transform2D, s: float, p: Dictionary) -> void:
	var dark := Color(p.outline)
	var cloak := Color(p.cloak)
	var lit := Color(p.cloak_light)
	# Shoulders of torn cloth.
	var hem: Array[Vector2] = [Vector2(0.25, -0.5), Vector2(0.215, -0.44), Vector2(0.185, -0.48), Vector2(0.15, -0.37), Vector2(0.115, -0.45), Vector2(0.075, -0.385), Vector2(0.04, -0.44), Vector2(0.0, -0.33),
		Vector2(-0.05, -0.43), Vector2(-0.085, -0.36), Vector2(-0.12, -0.45), Vector2(-0.165, -0.39), Vector2(-0.19, -0.47), Vector2(-0.225, -0.42), Vector2(-0.25, -0.5)]
	var neck: Array[Vector2] = [Vector2(-0.14, -0.67), Vector2(0.14, -0.67)]
	var mantle := t * PackedVector2Array(hem + neck)
	_outline(b, mantle, s * 0.03, dark)
	b.shape(mantle, cloak.lightened(0.03))
	b.shape(t * PackedVector2Array([Vector2(0.0, -0.33), Vector2(-0.05, -0.43), Vector2(-0.085, -0.36), Vector2(-0.12, -0.45), Vector2(-0.165, -0.39), Vector2(-0.19, -0.47), Vector2(-0.225, -0.42), Vector2(-0.25, -0.5), Vector2(-0.14, -0.67), Vector2(-0.04, -0.6)]), lit.lightened(0.03))
	for x: float in [-0.17, -0.08, 0.06, 0.13, 0.19]:
		_fold(b, t, Vector2(x * 0.75, -0.55), Vector2(x, -0.43), 0.008, dark)
	var hood := t * PackedVector2Array([Vector2(0.05, -0.975), Vector2(0.095, -0.9), Vector2(0.145, -0.81), Vector2(0.165, -0.71), Vector2(0.15, -0.6), Vector2(0.09, -0.52), Vector2(0.0, -0.485), Vector2(-0.09, -0.52), Vector2(-0.15, -0.6), Vector2(-0.165, -0.71), Vector2(-0.15, -0.81), Vector2(-0.1, -0.895), Vector2(-0.02, -0.945)])
	_outline(b, hood, s * 0.036, dark)
	b.shape(hood, cloak)
	b.shape(t * PackedVector2Array([Vector2(0.05, -0.975), Vector2(0.0, -0.89), Vector2(-0.075, -0.82), Vector2(-0.115, -0.71), Vector2(-0.1, -0.6), Vector2(0.0, -0.485), Vector2(-0.09, -0.52), Vector2(-0.15, -0.6), Vector2(-0.165, -0.71), Vector2(-0.15, -0.81), Vector2(-0.1, -0.895), Vector2(-0.02, -0.945)]), lit)
	b.polyline(t * PackedVector2Array([Vector2(0.03, -0.94), Vector2(0.06, -0.89), Vector2(0.1, -0.84)]), s * 0.009, dark)
	b.polyline(t * PackedVector2Array([Vector2(-0.02, -0.925), Vector2(-0.075, -0.875), Vector2(-0.12, -0.8)]), s * 0.007, dark)
	# The opening: narrow, under a cloth that hangs over it, and black all the way in.
	var open := t * PackedVector2Array([Vector2(0.025, -0.865), Vector2(0.06, -0.81), Vector2(0.09, -0.73), Vector2(0.092, -0.65), Vector2(0.068, -0.575), Vector2(0.03, -0.53), Vector2(0.0, -0.515), Vector2(-0.035, -0.535), Vector2(-0.07, -0.585), Vector2(-0.09, -0.66), Vector2(-0.082, -0.74), Vector2(-0.045, -0.81)])
	_outline(b, open, s * 0.022, Color.BLACK)
	b.shape(open, Color.BLACK)
	b.polyline(t * PackedVector2Array([Vector2(-0.052, -0.82), Vector2(-0.095, -0.74), Vector2(-0.103, -0.66), Vector2(-0.08, -0.575), Vector2(-0.04, -0.52)]), s * 0.008, lit.lightened(0.1))
	for side: float in [-1.0, 1.0]: # deep creases round it
		_fold(b, t, Vector2(side * 0.03, -0.92), Vector2(side * 0.125, -0.68), 0.006, dark)


# A closed outline with round corners: at this size, bare line ends leave notches.
static func _outline(b: TriBatch, pts: PackedVector2Array, width: float, color: Color) -> void:
	b.polyline(pts, width, color, true)
	for at in pts:
		b.ellipse(at, Vector2.ONE * width / 2.0, color, color, 12)


# Bone hands, over the blanket: one round the scythe, one held out.
static func hands(ci: CanvasItem, foot: Vector2, s: float, row: Dictionary) -> void:
	var b := TriBatch.new()
	var t := Transform2D(0.0, Vector2(s, s), 0.0, foot)
	var bones: Array[PackedVector2Array] = []
	for i in 4:
		bones.append(PackedVector2Array([Vector2(0.413 - i * 0.002, -0.215 + i * 0.022), Vector2(0.375, -0.222 + i * 0.022), Vector2(0.345 + i * 0.002, -0.206 + i * 0.022)]))
	bones.append(PackedVector2Array([Vector2(-0.4, -0.2), Vector2(-0.4, -0.15)])) # the wrist
	for i in 4:
		var x := -0.425 + i * 0.02
		var spread := (i - 1.5) * 0.013
		bones.append(PackedVector2Array([Vector2(-0.402 + i * 0.004, -0.15), Vector2(x + spread, -0.115), Vector2(x + spread * 1.7, -0.08), Vector2(x + spread * 1.7 + 0.005, -0.05 + absf(i - 1.5) * 0.007)]))
	bones.append(PackedVector2Array([Vector2(-0.39, -0.155), Vector2(-0.352, -0.135), Vector2(-0.34, -0.105)]))
	for pass_dark: bool in [true, false]:
		for bone in bones:
			b.polyline(t * bone, s * (0.026 if pass_dark else 0.0125), Color(row.palette.outline) if pass_dark else Color(row.palette.bone))
			if not pass_dark:
				for joint in bone:
					b.ellipse(t * joint, Vector2.ONE * s * 0.0085, Color(row.palette.bone), Color(row.palette.bone).lightened(0.12), 8)
	b.draw(ci)


# Rolled out from the reaper's feet towards the player.
static func rug_corners(rug: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(0.07, 0), Vector2(0.93, 0), Vector2(1, 1), Vector2(0, 1)]:
		out.append(_on(rug, corner))
	return out


# A place on the blanket, given as shares of its rectangle.
static func _on(rug: Rect2, at: Vector2) -> Vector2:
	return rug.position + at * rug.size


# The same, but following the sides as they lean in.
static func _in(rug: Rect2, at: Vector2) -> Vector2:
	var inset := 0.07 * (1.0 - at.y)
	return _on(rug, Vector2(lerpf(inset, 1.0 - inset, at.x), at.y))


static func blanket(ci: CanvasItem, rug: Rect2, row: Dictionary) -> void:
	var p: Dictionary = row.palette
	var dark := Color(p.outline)
	var cloth := Color(p.cloth)
	var trim := Color(p.trim)
	var b := TriBatch.new()
	var rim := rug_corners(rug)
	b.polyline(rim, 9, dark, true)
	var tassels := 17
	for i in tassels: # along the near edge
		var at := _on(rug, Vector2((i + 0.5) / tassels, 1.0))
		b.line(at, at + Vector2(0, 14), 6.5, dark)
		b.line(at, at + Vector2(0, 12), 3, trim if i % 2 else trim.darkened(0.3))
	b.poly(rim, cloth.darkened(0.35), cloth)
	for i in 6: # soft folds across it
		var x := 0.09 + i * 0.165
		b.poly(PackedVector2Array([_in(rug, Vector2(x, 0.04)), _in(rug, Vector2(x + 0.05, 0.04)), _in(rug, Vector2(x + 0.035, 1.0)), _in(rug, Vector2(x - 0.03, 1.0))]), Color(dark, 0.16) if i % 2 else Color(Color(p.cloth_light), 0.16))
	var cell := rug.size.y / 5.2
	for r in 3: # woven hexes
		for c in 9:
			var at := Vector2((c + 0.5 + (r % 2) * 0.5) / 9.5, 0.24 + r * 0.27)
			if at.x > 0.96:
				continue
			var knot := Transform2D(0.0, Vector2(1, 0.8), 0.0, _in(rug, at)) * Hex.corners(cell * 0.62, true)
			b.polyline(knot, 1.4, Color(Color(p.cloth_light), 0.22), true)
	var braid := PackedVector2Array([_in(rug, Vector2(0.03, 0.09)), _in(rug, Vector2(0.97, 0.09)), _in(rug, Vector2(0.975, 0.93)), _in(rug, Vector2(0.025, 0.93))])
	b.polyline(braid, 4.5, dark, true)
	b.polyline(braid, 1.6, trim.darkened(0.25), true)
	for corner in braid:
		b.poly(Transform2D(0.0, corner) * Hex.corners(6.5, true), dark)
		b.poly(Transform2D(0.0, corner) * Hex.corners(4.2, true), trim)
	# What is still rolled up, at the far edge.
	var from := rim[0] + Vector2(-5, 0)
	var to := rim[1] + Vector2(5, 0)
	b.line(from - Vector2(2, 0), to + Vector2(2, 0), 19, dark)
	b.line(from, to, 13, cloth.darkened(0.15))
	b.line(from - Vector2(0, 3), to - Vector2(0, 3), 3.5, Color(p.cloth_light))
	for end: Vector2 in [from, to]:
		b.ellipse(end, Vector2(7, 9.5), dark, dark, 16)
		b.ellipse(end, Vector2(4.5, 7), cloth, Color(p.cloth_light), 16)
		b.ellipse(end, Vector2(1.8, 3), dark, dark, 10)
	b.draw(ci)


# What moves: a smouldering edge, woven eyes that open and shut, and a little ash.
static func life(ci: CanvasItem, rug: Rect2, clock: float, row: Dictionary) -> void:
	var p: Dictionary = row.palette
	var b := TriBatch.new()
	var rim := rug_corners(rug)
	for i in range(1, 4): # not the rolled edge
		var from := rim[i]
		var to := rim[(i + 1) % 4]
		var steps := int(from.distance_to(to) / 12.0)
		for k in steps:
			var heat := pow(0.5 + 0.5 * sin(clock * 0.9 + k * 1.7 + i * 2.0), 3.0)
			b.line(from.lerp(to, k / float(steps)), from.lerp(to, (k + 1.0) / steps), 1.2 + heat * 1.2, Color(p.cloth).lerp(Color(p.ember), heat * 0.8))
	for i in 9:
		var age := fposmod(clock * (0.05 + i * 0.004) + i * 0.37, 1.0)
		var at := _on(rug, Vector2(fposmod(i * 0.381, 1.0), 0.3 - age * 1.8)) + Vector2(sin(clock * 0.6 + i) * 9.0, 0)
		b.ellipse(at, Vector2.ONE * 1.6, Color(Color(p.ember), 0.45 * sin(age * PI)), Color(Color(p.ember), 0.45 * sin(age * PI)), 6)
	for i in EYES.size():
		_eye(b, _in(rug, EYES[i]), i, clock, p)
	b.draw(ci)


# Part of the weave: thread-coloured and faint. Each opens slowly, looks about and shuts in its own time.
static func _eye(b: TriBatch, at: Vector2, i: int, clock: float, p: Dictionary) -> void:
	var span := 7.0 + i * 0.9
	var beat := fposmod(clock + 2.0 + i * 2.7, span) / span
	var open := smoothstep(0.0, 0.12, beat) * (1.0 - smoothstep(0.55, 0.68, beat))
	var thread := Color(p.cloth_light)
	var half := 6.0 * open
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for k in 7:
		var x := (k - 3) / 3.0
		var bow := (1.0 - x * x)
		upper.append(at + Vector2(x * 11.0, -half * bow + 1.5 * bow * (1.0 - open)))
		lower.append(at + Vector2(x * 11.0, half * bow + 1.5 * bow * (1.0 - open)))
	if open > 0.15:
		var ball := upper.duplicate()
		for k in range(5, 0, -1):
			ball.append(lower[k])
		b.poly(ball, Color(Color(p.outline), 0.35 * open))
		var look := at + Vector2(sin(clock * 0.45 + i * 2.0) * 2.6, 0)
		b.ellipse(look, Vector2(3.6, minf(3.6, half * 0.85)), Color(thread, 0.75 * open), Color(thread.darkened(0.3), 0.75 * open), 12)
		b.ellipse(look, Vector2(1.1, minf(3.0, half * 0.7)), Color(p.outline), Color(p.outline), 8)
	b.polyline(upper, 1.5, Color(thread, 0.5 + 0.25 * open))
	b.polyline(lower, 1.2, Color(thread, 0.6 * open))
