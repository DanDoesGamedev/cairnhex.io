# An icon with a short value beside it. Display only: hover, tap or hold it for its tip.
class_name Chip
extends HBoxContainer


# `tip` also needs "value"; "color" (a palette key) and "grey" are optional.
func _init(tip: Dictionary) -> void:
	var p: Dictionary = Data.art.palette
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(30, 26)
	add_theme_constant_override("separation", 4)
	add_child(Icon.new(tip.icon, Color(p[tip.get("color", "ui_gold")])))
	if tip.value != "":
		var label := Label.new()
		label.text = tip.value
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.size_flags_vertical = SIZE_SHRINK_CENTER
		add_child(label)
	if tip.get("grey", false):
		modulate = Color(0.75, 0.75, 0.75, 0.45)
	Tips.put(self, tip)
