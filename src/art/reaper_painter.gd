# The reaper and the blanket, in the tokens' style: heavy dark outlines, flat facets, light from the left.
# Colours come from the `reaper` row of art.json. Only `life` is drawn every frame.
class_name ReaperPainter
extends RefCounted

const EYES := [Vector2(0.13, 0.27), Vector2(0.87, 0.24), Vector2(0.31, 0.84), Vector2(0.69, 0.86), Vector2(0.5, 0.17), Vector2(0.07, 0.72), Vector2(0.93, 0.7)]
const FACE := Vector2(0.0, -0.71)


# Standing on `foot`, `s` tall.
static func figure(ci: CanvasItem, foot: Vector2, s: float, row: Dictionary) -> void:
	var p: Dictionary = row.palette
	var b := TriBatch.new()
	var t := Transform2D(0.0, Vector2(s, s), 0.0, foot)
	var dark := Color(p.outline)
	var cloak := Color(p.cloak)
	var lit := Color(p.cloak_light)
	var trim := Color(p.trim)
	b.ellipse(t * Vector2(0, -0.52), Vector2(0.66, 0.6) * s, Color(Color(p.glow), 0.0), Color(Color(p.glow), 0.5), 40)
	_scythe(b, t, s, p)
	# The robe, with ragged folds.
	var robe := PackedVector2Array([Vector2(0.15, -0.6), Vector2(0.17, -0.34), Vector2(0.24, -0.12), Vector2(0.29, 0.03), Vector2(-0.29, 0.03), Vector2(-0.24, -0.12), Vector2(-0.17, -0.34), Vector2(-0.15, -0.6)])
	_outline(b, t * robe, s * 0.035, dark)
	b.shape(t * robe, cloak)
	b.shape(t * PackedVector2Array([Vector2(-0.15, -0.6), Vector2(-0.03, -0.5), Vector2(-0.06, -0.3), Vector2(-0.13, 0.03), Vector2(-0.29, 0.03), Vector2(-0.24, -0.12), Vector2(-0.17, -0.34)]), lit)
	b.poly(t * PackedVector2Array([Vector2(0.0, -0.46), Vector2(0.07, 0.03), Vector2(-0.05, 0.03)]), dark)
	for fold: Array in [[Vector2(0.09, -0.28), Vector2(0.16, 0.03)], [Vector2(-0.11, -0.28), Vector2(-0.19, 0.03)], [Vector2(0.14, -0.2), Vector2(0.23, 0.03)]]:
		b.poly(t * PackedVector2Array([fold[0], fold[1] + Vector2(0.016, 0), fold[1] - Vector2(0.016, 0)]), Color(dark, 0.75))
	# Rope belt, with the hourglass that has just run out.
	b.line(t * Vector2(-0.17, -0.33), t * Vector2(0.17, -0.31), s * 0.036, dark)
	b.line(t * Vector2(-0.165, -0.33), t * Vector2(0.165, -0.31), s * 0.018, trim)
	_hourglass(b, t * Transform2D(0.12, Vector2(-0.1, -0.215)), s, p)
	for side: float in [-1.0, 1.0]:
		_sleeve(b, t * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), s, p, lit if side < 0 else cloak)
	_hood(b, t, s, p)
	b.draw(ci)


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
	b.poly(t * PackedVector2Array([Vector2(0, 0.02), Vector2(0.028, 0.048), Vector2(-0.028, 0.048)]), Color(p.eyes))
	for y: float in [-0.055, 0.055]:
		b.line(t * Vector2(-0.042, y), t * Vector2(0.042, y), s * 0.03, dark)
		b.line(t * Vector2(-0.038, y), t * Vector2(0.038, y), s * 0.015, Color(p.trim))


# Drawn for the right arm; the left is its mirror image.
static func _sleeve(b: TriBatch, t: Transform2D, s: float, p: Dictionary, color: Color) -> void:
	var dark := Color(p.outline)
	var sleeve := t * PackedVector2Array([Vector2(0.1, -0.6), Vector2(0.2, -0.57), Vector2(0.32, -0.43), Vector2(0.43, -0.25), Vector2(0.42, -0.17), Vector2(0.385, -0.1),
		Vector2(0.36, -0.15), Vector2(0.325, -0.06), Vector2(0.295, -0.14), Vector2(0.255, -0.1), Vector2(0.23, -0.21), Vector2(0.15, -0.36)])
	_outline(b, sleeve, s * 0.034, dark)
	b.shape(sleeve, color)
	b.shape(t * PackedVector2Array([Vector2(0.2, -0.57), Vector2(0.32, -0.43), Vector2(0.43, -0.25), Vector2(0.38, -0.25), Vector2(0.27, -0.39), Vector2(0.17, -0.52)]), color.lightened(0.1))
	for fold: Array in [[Vector2(0.2, -0.42), Vector2(0.3, -0.17)], [Vector2(0.17, -0.42), Vector2(0.25, -0.18)]]:
		b.poly(t * PackedVector2Array([fold[0], fold[1] + Vector2(0.014, 0), fold[1] - Vector2(0.014, 0)]), Color(dark, 0.7))
	b.poly(t * PackedVector2Array([Vector2(0.42, -0.245), Vector2(0.41, -0.17), Vector2(0.375, -0.13), Vector2(0.345, -0.17), Vector2(0.36, -0.225)]), dark) # into the cuff
	b.polyline(t * PackedVector2Array([Vector2(0.43, -0.25), Vector2(0.355, -0.235), Vector2(0.325, -0.17)]), s * 0.014, Color(p.trim).darkened(0.15))


static func _hood(b: TriBatch, t: Transform2D, s: float, p: Dictionary) -> void:
	var dark := Color(p.outline)
	var bone := Color(p.bone)
	# A mantle with a torn, gold-stitched hem.
	var hem: Array[Vector2] = [Vector2(0.225, -0.53), Vector2(0.18, -0.46), Vector2(0.145, -0.5), Vector2(0.1, -0.4), Vector2(0.055, -0.46), Vector2(0.0, -0.36), Vector2(-0.055, -0.46), Vector2(-0.1, -0.4), Vector2(-0.145, -0.5), Vector2(-0.18, -0.46), Vector2(-0.225, -0.53)]
	var neck: Array[Vector2] = [Vector2(-0.13, -0.66), Vector2(0.13, -0.66)]
	var mantle := t * PackedVector2Array(hem + neck)
	_outline(b, mantle, s * 0.034, dark)
	b.shape(mantle, Color(p.cloak).lightened(0.05))
	b.shape(t * PackedVector2Array([Vector2(0.0, -0.36), Vector2(-0.055, -0.46), Vector2(-0.1, -0.4), Vector2(-0.145, -0.5), Vector2(-0.18, -0.46), Vector2(-0.225, -0.53), Vector2(-0.13, -0.66), Vector2(0.0, -0.66)]), Color(p.cloak_light).lightened(0.06))
	var stitch := PackedVector2Array()
	for v in hem:
		stitch.append(v + Vector2(0, -0.022))
	b.polyline(t * stitch, s * 0.011, Color(p.trim))
	# The hood, its tip fallen to one side.
	var hood := PackedVector2Array([Vector2(0.045, -0.945), Vector2(0.1, -0.87), Vector2(0.145, -0.76), Vector2(0.14, -0.64), Vector2(0.085, -0.555), Vector2(0.0, -0.525), Vector2(-0.085, -0.555), Vector2(-0.14, -0.64), Vector2(-0.145, -0.76), Vector2(-0.095, -0.87), Vector2(-0.02, -0.92)])
	_outline(b, t * hood, s * 0.036, dark)
	b.shape(t * hood, Color(p.cloak))
	b.shape(t * PackedVector2Array([Vector2(0.045, -0.945), Vector2(0.0, -0.84), Vector2(-0.07, -0.76), Vector2(-0.075, -0.64), Vector2(0.0, -0.525), Vector2(-0.085, -0.555), Vector2(-0.14, -0.64), Vector2(-0.145, -0.76), Vector2(-0.095, -0.87), Vector2(-0.02, -0.92)]), Color(p.cloak_light))
	b.line(t * Vector2(0.03, -0.92), t * Vector2(0.055, -0.85), s * 0.01, dark)
	b.ellipse(t * (FACE + Vector2(0, 0.012)), Vector2(0.104, 0.148) * s, Color(p.trim).darkened(0.25), Color(p.trim).darkened(0.25), 24)
	b.ellipse(t * (FACE + Vector2(0, 0.012)), Vector2(0.094, 0.138) * s, dark, dark, 24)
	# A skull, half lost in the hood's shadow.
	b.ellipse(t * (FACE + Vector2(0, -0.015)), Vector2(0.066, 0.076) * s, bone.darkened(0.3), bone.darkened(0.12), 20)
	b.poly(t * PackedVector2Array([Vector2(-0.056, -0.7), Vector2(0.056, -0.7), Vector2(0.05, -0.652), Vector2(0.036, -0.602), Vector2(-0.036, -0.602), Vector2(-0.05, -0.652)]), bone.darkened(0.15))
	b.shape(t * PackedVector2Array([Vector2(0.012, -0.8), Vector2(0.05, -0.77), Vector2(0.067, -0.72), Vector2(0.05, -0.652), Vector2(0.036, -0.602), Vector2(0.012, -0.602), Vector2(0.026, -0.68)]), bone.darkened(0.45))
	for x: float in [-0.028, 0.028]:
		b.ellipse(t * (FACE + Vector2(x, 0.0)), Vector2(0.021, 0.024) * s, dark, dark, 12)
	b.poly(t * PackedVector2Array([Vector2(0, -0.685), Vector2(0.01, -0.66), Vector2(-0.01, -0.66)]), dark)
	b.line(t * Vector2(-0.034, -0.633), t * Vector2(0.034, -0.633), s * 0.006, dark)
	for i in 5:
		var x := -0.024 + i * 0.012
		b.line(t * Vector2(x, -0.645), t * Vector2(x, -0.617), s * 0.004, dark)
	b.shape(t * PackedVector2Array([Vector2(-0.085, -0.77), Vector2(-0.05, -0.825), Vector2(0.0, -0.843), Vector2(0.05, -0.825), Vector2(0.085, -0.77), Vector2(0.04, -0.762), Vector2(0.0, -0.772), Vector2(-0.04, -0.762)]), Color(dark, 0.8)) # the brow, in shade
	var gem := t * PackedVector2Array([Vector2(0, -0.525), Vector2(0.026, -0.51), Vector2(0.026, -0.48), Vector2(0, -0.465), Vector2(-0.026, -0.48), Vector2(-0.026, -0.51)])
	_outline(b, gem, s * 0.022, dark)
	b.polyline(gem, s * 0.01, Color(p.trim), true)
	b.poly(gem, Color(p.eyes).darkened(0.5), Color(p.eyes))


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
					b.ellipse(t * joint, Vector2.ONE * s * 0.0085, Color(row.palette.bone), Color(row.palette.bone).lightened(0.3), 8)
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
			b.polyline(knot, 1.4, Color(Color(p.cloth_light), 0.45), true)
	var braid := PackedVector2Array([_in(rug, Vector2(0.03, 0.09)), _in(rug, Vector2(0.97, 0.09)), _in(rug, Vector2(0.975, 0.93)), _in(rug, Vector2(0.025, 0.93))])
	b.polyline(braid, 4.5, dark, true)
	b.polyline(braid, 2, trim, true)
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


# What moves: smouldering edges, blinking eyes, the reaper's gaze and drifting embers.
static func life(ci: CanvasItem, rug: Rect2, foot: Vector2, s: float, clock: float, row: Dictionary) -> void:
	var p: Dictionary = row.palette
	var b := TriBatch.new()
	var rim := rug_corners(rug)
	for i in range(1, 4): # not the rolled edge
		var from := rim[i]
		var to := rim[(i + 1) % 4]
		var steps := int(from.distance_to(to) / 10.0)
		for k in steps:
			var heat := 0.5 + 0.5 * sin(clock * 2.3 + k * 1.7 + i * 2.0)
			b.line(from.lerp(to, k / float(steps)), from.lerp(to, (k + 1.0) / steps), 1.5 + heat * 2.5, Color(p.cloth_light).lerp(Color(p.ember), heat * 0.85))
	for i in 14:
		var age := fposmod(clock * (0.13 + i * 0.008) + i * 0.37, 1.0)
		var at := _on(rug, Vector2(fposmod(i * 0.381, 1.0), 0.5 - age * 1.6)) + Vector2(sin(clock + i) * 8.0, 0)
		b.ellipse(at, Vector2.ONE * 2.2 * (1.0 - age), Color(Color(p.ember), (1.0 - age) * sin(age * PI)), Color(Color(p.eyes), 1.0 - age), 6)
	for i in EYES.size():
		_eye(b, _on(rug, EYES[i]), i, clock, p)
	var gaze := 0.75 + 0.25 * sin(clock * 1.6)
	for x: float in [-0.028, 0.028]:
		var at := foot + (FACE + Vector2(x, 0.002)) * s
		b.ellipse(at, Vector2(0.034, 0.034) * s, Color(Color(p.eyes), 0.0), Color(Color(p.eyes), 0.6 * gaze), 14)
		b.ellipse(at, Vector2(0.0095, 0.012) * s, Color(p.eyes), Color.WHITE, 10)
	b.draw(ci)


# Each eye blinks in its own time.
static func _eye(b: TriBatch, at: Vector2, i: int, clock: float, p: Dictionary) -> void:
	var beat := fposmod(clock + i * 1.37 + 0.6, 3.1 + i * 0.4)
	var open := 1.0 if beat > 0.5 else absf(beat - 0.25) * 4.0
	var half := maxf(0.7, 7.0 * open)
	var lids := PackedVector2Array([Vector2(-13, 0), Vector2(-6, -half * 0.85), Vector2(0, -half), Vector2(6, -half * 0.85), Vector2(13, 0), Vector2(6, half * 0.85), Vector2(0, half), Vector2(-6, half * 0.85)])
	lids = Transform2D(0.0, at) * lids
	b.polyline(lids, 5, Color(p.outline), true)
	b.poly(lids, Color(p.bone).darkened(0.3), Color(p.bone))
	if open > 0.35:
		var look := at + Vector2(sin(clock * 0.7 + i) * 3.0, 0)
		b.ellipse(look, Vector2(4.8, 5.6 * open), Color(p.cloth), Color(p.eyes), 14)
		b.ellipse(look, Vector2(1.6, 4.4 * open), Color(p.outline), Color(p.outline), 8)
		b.ellipse(look + Vector2(-1.8, -2.2 * open), Vector2(1.1, 1.1), Color.WHITE, Color.WHITE, 6)
