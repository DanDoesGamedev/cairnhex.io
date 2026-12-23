# A hex-shaped button showing one icon, optionally rotated.
class_name HexButton
extends BaseButton

var icon: String
var icon_angle: float
var pointy: bool


func _init(icon_kind: String, angle := 0.0, pointy_top := true) -> void:
	icon = icon_kind
	icon_angle = angle
	pointy = pointy_top
	focus_mode = Control.FOCUS_NONE # arrow keys belong to the board


func _draw() -> void:
	var p: Dictionary = Data.art.palette
	var gold := Color(p.ui_gold)
	var down := get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
	var c := size / 2.0 + Vector2(0, 1 if down else 0)
	var r := minf(size.x / Hex.hex_width(1.0, pointy), size.y / Hex.hex_width(1.0, not pointy))
	var face := Color(p.ui_raised)
	if disabled:
		gold.a = 0.4
	elif down:
		face = face.darkened(0.4)
	elif is_hovered():
		face = face.lightened(0.1)
	var at := Transform2D(0.0, c)
	var b := TriBatch.new()
	b.poly(at * Hex.corners(r, pointy), Color(p.bg))
	b.poly(at * Hex.corners(r * 0.94, pointy), face)
	b.polyline(at * Hex.corners(r * 0.92, pointy), 1.4, gold if down or disabled else Color(p.ui_gold_dim), true)
	b.draw(self)
	var glyph := TriBatch.new()
	Icon.paint(glyph, icon, Vector2.ZERO, r * 0.85, gold)
	draw_set_transform(c, icon_angle)
	glyph.draw(self)


func _has_point(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point - size / 2.0, Hex.corners(minf(size.x, size.y) * 0.58, pointy))
