# One petal of the perk flower: a neon hex with an icon and a name.
class_name PerkHex
extends BaseButton

var row: Dictionary
var picked := false:
	set(v):
		picked = v
		queue_redraw()
var _r: float


func _init(perk: Dictionary, radius: float) -> void:
	row = perk
	_r = radius
	size = Vector2(Hex.hex_width(radius, true), radius * 2.0)
	pivot_offset = size / 2.0
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


static func color_of(perk: Dictionary) -> Color:
	return Color(Data.art.palette["path_" + (perk.path if perk.path != "" else "none")])


func _draw() -> void:
	var neon := color_of(row)
	var at := Transform2D(0.0, size / 2.0)
	var lit := picked or has_focus() or is_hovered()
	var b := TriBatch.new()
	b.poly(at * Hex.corners(_r * 0.96, true), neon.darkened(0.85), neon.darkened(0.55 if picked else 0.75))
	for band: Array in [[9.0, 0.12], [5.0, 0.25]]: # the glow
		b.polyline(at * Hex.corners(_r * 0.88, true), band[0], Color(neon, band[1] * (1.8 if lit else 1.0)), true)
	b.polyline(at * Hex.corners(_r * 0.88, true), 3.0 if picked else 1.8, neon.lightened(0.6 if picked else 0.15), true)
	Icon.paint(b, row.icon, size / 2.0 + Vector2(0, -_r * 0.2), _r * 0.6, neon.lightened(0.35))
	b.draw(self)
	var font := get_theme_default_font()
	draw_string(font, Vector2(4, size.y / 2.0 + _r * 0.42), row.name, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 13, Color(Data.art.palette.ui_text))


func _has_point(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point - size / 2.0, Hex.corners(_r, true))
