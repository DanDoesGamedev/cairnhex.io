# Draws item icons from their art.json rows: params.shape picks the figure; main, light and gem colour it.
class_name ItemPainter
extends RefCounted


# Centred on `c`, about `s` across. `tilt` turns it, so a blade can stand upright in a tall slot.
static func paint(ci: CanvasItem, row: Dictionary, c: Vector2, s: float, tilt := 0.0, alpha := 1.0) -> void:
	var b := TriBatch.new()
	add(b, Transform2D(tilt, Vector2(s, s), 0.0, c), s, row, alpha)
	b.draw(ci)


# A weapon held in a hand at `hand`, `s` times the size of the unit `t` scales to. Every weapon is gripped
# at the same spot of its art.
static func held(b: TriBatch, t: Transform2D, size: float, row: Dictionary, hand: Vector2, tilt: float, s := 1.0) -> void:
	add(b, t * Transform2D(tilt, Vector2(s, s), 0.0, hand) * Transform2D(0.0, Vector2(0.25, -0.25)), size * s, row)


static func add(b: TriBatch, t: Transform2D, s: float, row: Dictionary, alpha := 1.0) -> void:
	var dark := Color(Color(Data.art.palette.bg), alpha)
	var main := Color(Color(row.palette.main), alpha)
	var light := Color(Color(row.palette.light), alpha)
	var gem := Color(Color(row.palette.gem), alpha)
	match String(row.params.shape):
		"sword": _blade(b, t, s, 0.1, 0.52, [dark, main, light, gem])
		"dagger": _blade(b, t, s, 0.085, 0.2, [dark, main, light, gem])
		"axe":
			_haft(b, t, s, gem, dark)
			_solid(b, t, s, [Vector2(0.06, -0.3), Vector2(0.2, -0.46), Vector2(0.46, -0.36), Vector2(0.5, -0.02), Vector2(0.34, 0.14), Vector2(0.24, -0.06)], main, dark)
			b.polyline(t * PackedVector2Array([Vector2(0.44, -0.33), Vector2(0.47, -0.03), Vector2(0.35, 0.1)]), s * 0.05, light)
		"hammer":
			_haft(b, t, s, gem, dark)
			_solid(b, t, s, [Vector2(-0.08, -0.26), Vector2(0.14, -0.48), Vector2(0.5, -0.12), Vector2(0.28, 0.1)], main, dark)
			b.poly(t * PackedVector2Array([Vector2(-0.04, -0.26), Vector2(0.14, -0.44), Vector2(0.24, -0.34), Vector2(0.06, -0.16)]), light)
		"cap":
			_solid(b, t, s, [Vector2(-0.38, 0.2), Vector2(-0.36, -0.08), Vector2(-0.22, -0.32), Vector2(0, -0.4), Vector2(0.22, -0.32), Vector2(0.36, -0.08), Vector2(0.38, 0.2)], main, dark)
			b.shape(t * PackedVector2Array([Vector2(-0.34, 0.06), Vector2(-0.32, -0.08), Vector2(-0.2, -0.29), Vector2(-0.02, -0.37), Vector2(-0.06, 0.06)]), light)
			b.line(t * Vector2(-0.42, 0.2), t * Vector2(0.42, 0.2), s * 0.13, gem)
			b.line(t * Vector2(0, -0.38), t * Vector2(0, 0.12), s * 0.04, gem)
		"helm":
			_solid(b, t, s, [Vector2(-0.34, 0.42), Vector2(-0.38, -0.08), Vector2(-0.24, -0.34), Vector2(0, -0.44), Vector2(0.24, -0.34), Vector2(0.38, -0.08), Vector2(0.34, 0.42), Vector2(0.12, 0.34), Vector2(0.1, 0.04), Vector2(-0.1, 0.04), Vector2(-0.12, 0.34)], main, dark)
			b.shape(t * PackedVector2Array([Vector2(-0.3, 0.34), Vector2(-0.34, -0.06), Vector2(-0.2, -0.31), Vector2(-0.04, -0.4), Vector2(-0.07, -0.08), Vector2(-0.14, 0.0), Vector2(-0.16, 0.3)]), light)
			b.line(t * Vector2(-0.28, -0.03), t * Vector2(0.28, -0.03), s * 0.1, gem)
			b.line(t * Vector2(0, -0.42), t * Vector2(0, 0.2), s * 0.06, light)
		"boots":
			for x: float in [-0.2, 0.2]:
				var at := t * Transform2D(0.0, Vector2(x - 0.04, 0.0 if x < 0 else 0.04))
				_solid(b, at, s, [Vector2(-0.12, -0.4), Vector2(0.12, -0.4), Vector2(0.12, 0.08), Vector2(0.3, 0.2), Vector2(0.3, 0.34), Vector2(-0.14, 0.34)], main, dark)
				b.poly(at * PackedVector2Array([Vector2(-0.09, -0.36), Vector2(-0.01, -0.36), Vector2(-0.01, 0.28), Vector2(-0.11, 0.28)]), light)
				b.line(at * Vector2(-0.15, 0.34), at * Vector2(0.31, 0.34), s * 0.07, gem)
				b.line(at * Vector2(-0.13, -0.38), at * Vector2(0.13, -0.38), s * 0.08, gem)
		"ring":
			var hoop := PackedVector2Array()
			for i in 26:
				hoop.append(t * (Vector2(0, 0.1) + Vector2.from_angle(TAU * i / 26.0) * 0.29))
			b.polyline(hoop, s * 0.18, dark, true)
			b.polyline(hoop, s * 0.11, main, true)
			b.polyline(hoop.slice(11, 19), s * 0.05, light)
			_gem(b, t, s, Vector2(0, -0.27), 0.19, gem, dark)
		"amulet":
			b.polyline(t * PackedVector2Array([Vector2(-0.34, -0.46), Vector2(-0.3, -0.18), Vector2(0, 0.08), Vector2(0.3, -0.18), Vector2(0.34, -0.46)]), s * 0.1, dark)
			b.polyline(t * PackedVector2Array([Vector2(-0.34, -0.46), Vector2(-0.3, -0.18), Vector2(0, 0.08), Vector2(0.3, -0.18), Vector2(0.34, -0.46)]), s * 0.045, main)
			_solid(b, t, s, [Vector2(0, -0.04), Vector2(0.22, 0.16), Vector2(0.14, 0.38), Vector2(0, 0.48), Vector2(-0.14, 0.38), Vector2(-0.22, 0.16)], main, dark)
			b.poly(t * PackedVector2Array([Vector2(0, 0.0), Vector2(-0.18, 0.16), Vector2(-0.11, 0.34), Vector2(0, 0.24)]), light)
			_gem(b, t, s, Vector2(0, 0.22), 0.13, gem, dark)


static func _solid(b: TriBatch, t: Transform2D, s: float, pts: Array, color: Color, dark: Color) -> void:
	var shape := t * PackedVector2Array(pts)
	b.polyline(shape, s * 0.09, dark, true)
	b.shape(shape, color)


# Point at the top right: a broad blade that tapers to a point, with a dark fuller, a drooping
# crossguard, a wrapped grip and a pommel. `reach`: how far the tip gets from the middle.
static func _blade(b: TriBatch, t: Transform2D, s: float, half: float, reach: float, colors: Array) -> void:
	var along := Vector2(1, -1).normalized()
	var side := along.orthogonal()
	var tip := along * (reach + 0.16)
	var guard := along * -0.2
	var neck := tip - along * 0.2
	_solid(b, t, s * 0.8, [guard + side * half, neck + side * half * 0.72, tip, neck - side * half * 0.72, guard - side * half], colors[1], colors[0])
	b.poly(t * PackedVector2Array([guard, tip, neck - side * half * 0.72, guard - side * half]), colors[2])
	b.line(t * guard, t * (neck - along * 0.08), s * half * 0.42, colors[1].darkened(0.45))
	var bar: Array[Vector2] = []
	for x: float in [-0.23, -0.12, 0.12, 0.23]:
		bar.append(guard + side * x + along * (0.05 if absf(x) > 0.2 else 0.0))
	b.polyline(t * PackedVector2Array(bar), s * 0.14, colors[0])
	b.line(t * guard, t * (along * -0.5), s * 0.13, colors[0])
	b.line(t * guard, t * (along * -0.48), s * 0.075, colors[3].darkened(0.4))
	for f: float in [0.27, 0.34, 0.41]: # the wrap
		b.line(t * (along * -f + side * 0.035), t * (along * -(f + 0.03) - side * 0.035), s * 0.022, colors[3])
	b.polyline(t * PackedVector2Array(bar), s * 0.075, colors[3])
	b.ellipse(t * (along * -0.51), Vector2(0.085, 0.085) * s, colors[0], colors[0], 12)
	b.ellipse(t * (along * -0.51), Vector2(0.055, 0.055) * s, colors[3], colors[3].lightened(0.25), 10)


static func _haft(b: TriBatch, t: Transform2D, s: float, wood: Color, dark: Color) -> void:
	b.line(t * Vector2(-0.44, 0.46), t * Vector2(0.24, -0.22), s * 0.15, dark)
	b.line(t * Vector2(-0.42, 0.44), t * Vector2(0.24, -0.22), s * 0.08, wood)


static func _gem(b: TriBatch, t: Transform2D, s: float, at: Vector2, r: float, color: Color, dark: Color) -> void:
	var cut := PackedVector2Array()
	for i in 6:
		cut.append(at + Vector2.from_angle(TAU * i / 6.0) * r)
	b.polyline(t * cut, s * 0.07, dark, true)
	b.poly(t * cut, color, color.lightened(0.55))
