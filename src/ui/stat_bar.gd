# Icon, bar and "value / max" on one line. Armour is a steel band over the bar, on the same scale.
class_name StatBar
extends Control

var icon: String
var fill: Color
var back: Color
var value := 1
var maximum := 1
var armour := 0


func _init(icon_kind: String, fill_color: Color, back_color: Color) -> void:
	icon = icon_kind
	fill = fill_color
	back = back_color
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(v: int, m: int, plating := 0) -> void:
	value = v
	armour = plating
	maximum = m
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var font_size := 15
	var text := "%d / %d" % [value, maximum]
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var extra := " +%d" % armour if armour > 0 else ""
	var extra_w := font.get_string_size(extra, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var mid := size.y / 2.0
	var b := TriBatch.new()
	Icon.paint(b, icon, Vector2(8, mid), 16, fill.lightened(0.15))
	var from := 22.0
	var to := size.x - text_w - extra_w - 8.0
	b.line(Vector2(from, mid), Vector2(to, mid), 7, back)
	if value > 0:
		b.line(Vector2(from, mid), Vector2(lerpf(from, to, value / float(maximum)), mid), 5, fill)
	if armour > 0:
		TokenPainter.armour_band(b, from, to, mid - 4.5, 4, armour, maximum)
	b.draw(self)
	if armour > 0:
		draw_string(font, Vector2(size.x - extra_w, mid + font_size * 0.34), extra, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(Data.art.palette.armour))
	draw_string(font, Vector2(size.x - text_w - extra_w, mid + font_size * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, get_theme_color("font_color", "Label"))
