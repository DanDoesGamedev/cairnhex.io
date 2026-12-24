# Small code-drawn icons, tinted by `color`.
class_name Icon
extends Control

var kind: String
var color: Color


func _init(icon: String, tint: Color, side := 18.0) -> void:
	kind = icon
	color = tint
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var b := TriBatch.new()
	paint(b, kind, size / 2.0, minf(size.x, size.y), color)
	b.draw(self)


static func paint(b: TriBatch, icon: String, c: Vector2, s: float, tint: Color) -> void:
	var t := Transform2D(0.0, Vector2(s, s), 0.0, c)
	match icon:
		"lock":
			b.polyline(t * PackedVector2Array([Vector2(-0.2, 0), Vector2(-0.2, -0.26), Vector2(-0.1, -0.4), Vector2(0.1, -0.4), Vector2(0.2, -0.26), Vector2(0.2, 0)]), s * 0.09, tint)
			b.poly(t * PackedVector2Array([Vector2(-0.32, -0.04), Vector2(0.32, -0.04), Vector2(0.32, 0.4), Vector2(-0.32, 0.4)]), tint)
		"menu":
			for y: float in [-0.28, 0.0, 0.28]:
				b.line(t * Vector2(-0.38, y), t * Vector2(0.38, y), s * 0.09, tint)
		"heart":
			b.shape(t * PackedVector2Array([Vector2(0, 0.42), Vector2(-0.42, -0.02), Vector2(-0.4, -0.26), Vector2(-0.22, -0.38), Vector2(0, -0.2), Vector2(0.22, -0.38), Vector2(0.4, -0.26), Vector2(0.42, -0.02)]), tint)
		"gem":
			b.poly(t * PackedVector2Array([Vector2(0, -0.45), Vector2(0.28, 0), Vector2(0, 0.45), Vector2(-0.28, 0)]), tint, tint.lightened(0.4))
		"pad": # four arrowheads around a dot
			for i in 4:
				var turn := Transform2D(PI / 2.0 * i, Vector2(s, s), 0.0, c)
				b.poly(turn * PackedVector2Array([Vector2(0.46, 0), Vector2(0.2, 0.2), Vector2(0.2, -0.2)]), tint)
			b.ellipse(c, Vector2(s, s) * 0.09, tint, tint, 8)
		"arrow": # points right
			b.shape(t * PackedVector2Array([Vector2(-0.4, -0.13), Vector2(0.02, -0.13), Vector2(0.02, -0.36), Vector2(0.44, 0), Vector2(0.02, 0.36), Vector2(0.02, 0.13), Vector2(-0.4, 0.13)]), tint)
		"sword":
			b.poly(t * PackedVector2Array([Vector2(0.46, -0.46), Vector2(0.42, -0.24), Vector2(-0.08, 0.24), Vector2(-0.24, 0.08), Vector2(0.24, -0.42)]), tint)
			b.line(t * Vector2(-0.34, -0.02), t * Vector2(0.02, 0.34), s * 0.11, tint)
			b.line(t * Vector2(-0.2, 0.2), t * Vector2(-0.42, 0.42), s * 0.13, tint)
		"hammer":
			b.line(t * Vector2(-0.4, 0.42), t * Vector2(0.14, -0.12), s * 0.13, tint)
			b.poly(t * PackedVector2Array([Vector2(-0.12, -0.3), Vector2(0.12, -0.48), Vector2(0.48, -0.12), Vector2(0.3, 0.12)]), tint)
		"eye":
			b.polyline(t * PackedVector2Array([Vector2(-0.46, 0), Vector2(-0.22, -0.24), Vector2(0.22, -0.24), Vector2(0.46, 0), Vector2(0.22, 0.24), Vector2(-0.22, 0.24)]), s * 0.09, tint, true)
			b.ellipse(c, Vector2(s, s) * 0.13, tint, tint, 12)
		"star":
			var pts := PackedVector2Array()
			for i in 8:
				pts.append(t * (Vector2.from_angle(PI / 4.0 * i - PI / 2.0) * (0.48 if i % 2 == 0 else 0.16)))
			b.shape(pts, tint)
		"speed":
			for x: float in [-0.34, 0.0]:
				b.polyline(t * PackedVector2Array([Vector2(x, -0.34), Vector2(x + 0.32, 0), Vector2(x, 0.34)]), s * 0.13, tint)
		"shield":
			b.poly(t * PackedVector2Array([Vector2(0, -0.46), Vector2(0.38, -0.32), Vector2(0.34, 0.1), Vector2(0, 0.46), Vector2(-0.34, 0.1), Vector2(-0.38, -0.32)]), tint)
		"target":
			b.polyline(_circle(t, 0.36), s * 0.08, tint, true)
			b.ellipse(c, Vector2(s, s) * 0.11, tint, tint, 10)
			for i in 4:
				var out := Vector2.from_angle(PI / 2.0 * i)
				b.line(t * (out * 0.26), t * (out * 0.5), s * 0.08, tint)
		"dodge":
			for y: float in [-0.26, 0.0, 0.26]:
				b.line(t * Vector2(-0.46, y), t * Vector2(-0.1 - absf(y) * 0.6, y), s * 0.09, tint)
			b.poly(t * PackedVector2Array([Vector2(0, -0.4), Vector2(0.46, 0), Vector2(0, 0.4), Vector2(0.14, 0)]), tint)
		"plate":
			b.shape(t * PackedVector2Array([Vector2(-0.42, -0.36), Vector2(-0.16, -0.44), Vector2(0, -0.26), Vector2(0.16, -0.44), Vector2(0.42, -0.36), Vector2(0.32, 0.26), Vector2(0, 0.44), Vector2(-0.32, 0.26)]), tint)
		"plus":
			b.line(t * Vector2(-0.4, 0), t * Vector2(0.4, 0), s * 0.24, tint)
			b.line(t * Vector2(0, -0.4), t * Vector2(0, 0.4), s * 0.24, tint)
		"claw":
			for x: float in [-0.28, 0.0, 0.28]:
				b.poly(t * PackedVector2Array([Vector2(x + 0.14, -0.44), Vector2(x + 0.04, 0.12), Vector2(x - 0.14, 0.44), Vector2(x - 0.06, -0.06)]), tint)
		"bolt":
			b.line(t * Vector2(-0.42, 0.42), t * Vector2(0.2, -0.2), s * 0.1, tint)
			b.poly(t * PackedVector2Array([Vector2(0.46, -0.46), Vector2(0.32, 0.02), Vector2(-0.02, -0.32)]), tint)
			b.line(t * Vector2(-0.44, 0.2), t * Vector2(-0.2, 0.44), s * 0.09, tint)
		"leaf":
			b.poly(t * PackedVector2Array([Vector2(0.42, -0.42), Vector2(0.34, 0.12), Vector2(-0.04, 0.34), Vector2(-0.3, 0.26), Vector2(-0.34, -0.02), Vector2(-0.12, -0.34)]), tint)
			b.line(t * Vector2(-0.46, 0.46), t * Vector2(-0.2, 0.16), s * 0.09, tint)
		"web":
			for i in 3:
				var out := Vector2.from_angle(PI / 3.0 * i + PI / 6.0) * 0.48
				b.line(t * -out, t * out, s * 0.06, tint)
			for r: float in [0.22, 0.4]:
				b.polyline(t * Hex.corners(r, true), s * 0.06, tint, true)
		"skull", "poison":
			b.ellipse(t * Vector2(0, -0.1), Vector2(0.4, 0.36) * s, tint, tint, 18)
			b.poly(t * PackedVector2Array([Vector2(-0.2, 0.1), Vector2(0.2, 0.1), Vector2(0.18, 0.44), Vector2(-0.18, 0.44)]), tint)
			for x: float in [-0.16, 0.16]:
				b.ellipse(t * Vector2(x, -0.06), Vector2(0.1, 0.11) * s, Color(0, 0, 0, 0.85), Color(0, 0, 0, 0.85), 10)
		"flame", "fire":
			b.shape(t * PackedVector2Array([Vector2(0.02, -0.5), Vector2(0.2, -0.22), Vector2(0.27, -0.34), Vector2(0.4, 0.04), Vector2(0.34, 0.3), Vector2(0.14, 0.47), Vector2(-0.14, 0.47), Vector2(-0.34, 0.3), Vector2(-0.4, 0.04), Vector2(-0.26, -0.2), Vector2(-0.17, -0.08)]), tint)
			b.shape(t * PackedVector2Array([Vector2(0.02, -0.08), Vector2(0.18, 0.18), Vector2(0.12, 0.38), Vector2(-0.12, 0.38), Vector2(-0.18, 0.18)]), tint.lightened(0.6))
		"lightning":
			b.shape(t * PackedVector2Array([Vector2(0.12, -0.5), Vector2(-0.32, 0.08), Vector2(-0.04, 0.08), Vector2(-0.16, 0.5), Vector2(0.32, -0.12), Vector2(0.04, -0.12), Vector2(0.3, -0.5)]), tint)
		"stone":
			b.poly(t * PackedVector2Array([Vector2(-0.2, -0.4), Vector2(0.18, -0.42), Vector2(0.44, -0.08), Vector2(0.38, 0.34), Vector2(-0.34, 0.38), Vector2(-0.46, 0.0)]), tint, tint.lightened(0.25))
			for crack: PackedVector2Array in [PackedVector2Array([Vector2(0.06, -0.4), Vector2(-0.06, -0.14), Vector2(0.1, 0.06), Vector2(-0.04, 0.36)]),
					PackedVector2Array([Vector2(-0.06, -0.14), Vector2(-0.4, -0.02)]), PackedVector2Array([Vector2(0.1, 0.06), Vector2(0.4, 0.14)])]:
				b.polyline(t * crack, s * 0.07, Color(0, 0, 0, 0.85))
		"treasure":
			b.poly(t * PackedVector2Array([Vector2(-0.44, -0.04), Vector2(-0.4, -0.28), Vector2(-0.24, -0.38), Vector2(0.24, -0.38), Vector2(0.4, -0.28), Vector2(0.44, -0.04)]), tint)
			b.poly(t * PackedVector2Array([Vector2(-0.44, 0.04), Vector2(0.44, 0.04), Vector2(0.4, 0.38), Vector2(-0.4, 0.38)]), tint.darkened(0.15))
			b.poly(t * PackedVector2Array([Vector2(-0.1, -0.1), Vector2(0.1, -0.1), Vector2(0.1, 0.14), Vector2(-0.1, 0.14)]), Color(0, 0, 0, 0.85), tint.lightened(0.6))
		"bag":
			b.shape(t * PackedVector2Array([Vector2(-0.14, -0.2), Vector2(0.14, -0.2), Vector2(0.38, 0.1), Vector2(0.36, 0.36), Vector2(0.2, 0.46), Vector2(-0.2, 0.46), Vector2(-0.36, 0.36), Vector2(-0.38, 0.1)]), tint)
			b.poly(t * PackedVector2Array([Vector2(-0.22, -0.44), Vector2(0.22, -0.44), Vector2(0.12, -0.28), Vector2(-0.12, -0.28)]), tint)
			b.line(t * Vector2(-0.17, -0.24), t * Vector2(0.17, -0.24), s * 0.07, tint.darkened(0.5))
		"coin":
			b.ellipse(c, Vector2(0.42, 0.42) * s, tint.darkened(0.3), tint.darkened(0.3), 18)
			b.ellipse(c, Vector2(0.33, 0.33) * s, tint, tint.lightened(0.35), 18)
			b.line(t * Vector2(0, -0.17), t * Vector2(0, 0.17), s * 0.1, tint.darkened(0.45))
		"round":
			b.polyline(_circle(t, 0.4), s * 0.09, tint, true)
			b.polyline(t * PackedVector2Array([Vector2(0, -0.24), Vector2(0, 0), Vector2(0.18, 0.1)]), s * 0.09, tint)
		"info":
			b.ellipse(t * Vector2(0, -0.32), Vector2(0.1, 0.1) * s, tint, tint, 10)
			b.line(t * Vector2(0, -0.1), t * Vector2(0, 0.42), s * 0.17, tint)
		"close":
			b.line(t * Vector2(-0.3, -0.3), t * Vector2(0.3, 0.3), s * 0.13, tint)
			b.line(t * Vector2(-0.3, 0.3), t * Vector2(0.3, -0.3), s * 0.13, tint)


static func _circle(t: Transform2D, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 18:
		pts.append(t * (Vector2.from_angle(TAU * i / 18.0) * r))
	return pts
