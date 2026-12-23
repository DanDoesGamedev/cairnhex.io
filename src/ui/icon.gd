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
		"sword":
			b.line(t * Vector2(-0.14, 0.14), t * Vector2(0.4, -0.4), s * 0.13, tint)
			b.line(t * Vector2(-0.3, 0.0), t * Vector2(0.0, 0.3), s * 0.09, tint)
			b.line(t * Vector2(-0.38, 0.38), t * Vector2(-0.16, 0.16), s * 0.11, tint)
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
