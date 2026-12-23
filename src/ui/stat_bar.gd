# Icon, bar and "value / max" on one line.
class_name StatBar
extends Control

var icon: String
var fill: Color
var back: Color
var value := 1
var maximum := 1


func _init(icon_kind: String, fill_color: Color, back_color: Color) -> void:
	icon = icon_kind
	fill = fill_color
	back = back_color
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(v: int, m: int) -> void:
	value = v
	maximum = m
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var font_size := 15
	var text := "%d / %d" % [value, maximum]
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var mid := size.y / 2.0
	var b := TriBatch.new()
	Icon.paint(b, icon, Vector2(8, mid), 16, fill.lightened(0.15))
	var from := 22.0
	var to := size.x - text_w - 8.0
	b.line(Vector2(from, mid), Vector2(to, mid), 7, back)
	if value > 0:
		b.line(Vector2(from, mid), Vector2(lerpf(from, to, value / float(maximum)), mid), 5, fill)
	b.draw(self)
	draw_string(font, Vector2(size.x - text_w, mid + font_size * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, get_theme_color("font_color", "Label"))
