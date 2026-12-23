# Draws the hero token from its art.json row. Origin is the hex centre; the feet sit just below it.
class_name TokenPainter
extends RefCounted


static func draw_ring(ci: CanvasItem, size: float, row: Dictionary) -> void:
	var b := TriBatch.new()
	var p: Dictionary = row.palette
	var c := Vector2(0, 0.34) * size
	var r := Vector2(0.66, 0.4) * size
	b.ellipse(c, r, Color(p.shadow), Color(p.shadow), 32)
	b.glow_ring(c, r, size * 0.24, Color(Color(p.glow), 0.75))
	b.glow_ring(c, r, maxf(size * 0.055, 1.6), Color(p.ring))
	b.draw(ci)


static func draw_hero(ci: CanvasItem, size: float, row: Dictionary) -> void:
	var p: Dictionary = row.palette
	var b := TriBatch.new()
	var t := Transform2D(0.0, Vector2(size, size), 0.0, Vector2.ZERO)
	var cloak := PackedVector2Array([
		Vector2(0.0, -0.82), Vector2(0.17, -0.66), Vector2(0.21, -0.42), Vector2(0.36, -0.22), Vector2(0.42, 0.3),
		Vector2(0.2, 0.42), Vector2(0.06, 0.34), Vector2(-0.1, 0.44), Vector2(-0.4, 0.32),
		Vector2(-0.35, -0.2), Vector2(-0.21, -0.42), Vector2(-0.17, -0.66)])
	b.polyline(t * cloak, size * 0.13, Color(p.outline), true)
	# Sword, behind the cloak's right edge.
	b.line(t * Vector2(0.2, 0.1), t * Vector2(0.72, -0.62), size * 0.16, Color(p.outline))
	b.line(t * Vector2(0.24, 0.05), t * Vector2(0.7, -0.59), size * 0.075, Color(p.blade).darkened(0.35))
	b.line(t * Vector2(0.25, 0.01), t * Vector2(0.69, -0.6), size * 0.03, Color(p.blade))
	b.shape(t * cloak, Color(p.cloak))
	# Lit left side, dark centre fold.
	b.shape(t * PackedVector2Array([Vector2(0.0, -0.82), Vector2(-0.03, -0.6), Vector2(-0.12, -0.36), Vector2(-0.2, 0.36),
		Vector2(-0.4, 0.32), Vector2(-0.35, -0.2), Vector2(-0.21, -0.42), Vector2(-0.17, -0.66)]), Color(p.cloak_light))
	b.poly(t * PackedVector2Array([Vector2(0.0, -0.3), Vector2(0.13, 0.37), Vector2(-0.07, 0.4)]), Color(p.outline))
	b.line(t * Vector2(-0.23, -0.24), t * Vector2(0.23, -0.24), size * 0.06, Color(p.trim))
	b.line(t * Vector2(0.17, 0.12), t * Vector2(0.37, 0.0), size * 0.06, Color(p.trim)) # crossguard
	# Hood opening with two eye glints.
	b.ellipse(t * Vector2(0.01, -0.5), Vector2(0.125, 0.165) * size, Color(p.face), Color(p.face), 14)
	for x: float in [-0.045, 0.065]:
		b.ellipse(t * Vector2(x, -0.5), Vector2(0.026, 0.02) * size, Color(p.eyes), Color(p.eyes), 6)
	b.draw(ci)
