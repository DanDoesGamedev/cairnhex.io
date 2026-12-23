# Builds the UI theme from art.json, so a palette tweak never touches a scene.
class_name ThemeBuilder
extends RefCounted


static func build(art: Dictionary) -> Theme:
	var p: Dictionary = art.palette
	var f: Dictionary = art.fonts
	var gold := Color(p.ui_gold)
	var dim := Color(p.ui_gold_dim)
	var t := Theme.new()
	t.default_font = load(f.body)
	t.default_font_size = int(f.body_size)

	var header := FontVariation.new()
	header.base_font = load(f.header)
	header.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): f.header_weight}

	var panel := _box(Color(p.ui_panel), dim, 8)
	panel.shadow_color = Color(p.bg, 0.6)
	panel.shadow_size = 6
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PanelContainer", panel)

	t.set_type_variation("Bar", "Panel") # full-width strips: no cut corners
	t.set_stylebox("panel", "Bar", _box(Color(p.ui_panel), dim, 0))

	var raised := Color(p.ui_raised)
	var pressed := _box(raised.darkened(0.4), gold, 6)
	pressed.content_margin_top += 1 # sinks when held
	pressed.content_margin_bottom -= 1
	t.set_stylebox("normal", "Button", _box(raised, dim, 6))
	t.set_stylebox("hover", "Button", _box(raised.lightened(0.07), gold, 6))
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("hover_pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", _box(Color(raised, 0.6), Color(gold, 0.4), 6))
	var focus := _box(Color.TRANSPARENT, gold, 6)
	focus.draw_center = false
	focus.set_border_width_all(2)
	t.set_stylebox("focus", "Button", focus)
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		t.set_color(state, "Button", Color(p.ui_text))
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", gold)
	t.set_color("font_disabled_color", "Button", Color(p.ui_muted))

	t.set_color("font_color", "Label", Color(p.ui_text))
	t.set_type_variation("Header", "Label")
	t.set_font("font", "Header", header)
	t.set_font_size("font_size", "Header", int(f.header_size))
	t.set_color("font_color", "Header", gold)
	t.set_type_variation("Muted", "Label")
	t.set_font_size("font_size", "Muted", int(f.small_size))
	t.set_color("font_color", "Muted", Color(p.ui_muted))
	t.set_type_variation("Number", "Label")
	t.set_font("font", "Number", header)
	t.set_font_size("font_size", "Number", 24)
	t.set_color("font_color", "Number", Color(p.threat))
	return t


# corner_detail 1 cuts the corner straight instead of rounding it, like the mockups' panels.
static func _box(bg: Color, border: Color, cut: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(cut)
	s.corner_detail = 1
	s.set_content_margin_all(10)
	return s
