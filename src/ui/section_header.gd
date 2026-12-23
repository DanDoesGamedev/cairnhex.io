# Gold heading with a thin rule either side.
class_name SectionHeader
extends HBoxContainer


func _init(text: String) -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = text
	label.theme_type_variation = "Header"
	add_child(_rule())
	add_child(label)
	add_child(_rule())


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(Data.art.palette.ui_gold_dim)
	r.custom_minimum_size = Vector2(8, 1)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
