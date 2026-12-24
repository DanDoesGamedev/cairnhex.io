# An item in its frame, or an empty slot. A button wherever something happens on a tap.
# Rarity shows in the frame's shape as well as its colour: rare has a double border and a star, and
# ancestral items smoulder and carry a flame.
class_name ItemIcon
extends BaseButton

var item := {}: # {} for an empty slot
	set(v):
		item = v
		queue_redraw()
var slot := "" # whose outline an empty slot shows
var picked := false:
	set(v):
		picked = v
		queue_redraw()


func _init(what: Dictionary, side := 56.0, empty_slot := "") -> void:
	item = what
	slot = empty_slot
	custom_minimum_size = Vector2(side, side)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var p: Dictionary = Data.art.palette
	var tables: Dictionary = Data.tables
	var box := StyleBoxFlat.new()
	box.corner_detail = 1
	box.set_corner_radius_all(6)
	box.set_border_width_all(1)
	box.bg_color = Color(p.ui_raised).lightened(0.05 if is_hovered() and not disabled else 0.0)
	box.border_color = Color(p.ui_gold_dim)
	var rarity := "" if item.is_empty() else Items.rarity(item, tables)
	if rarity != "":
		var color := Color(p[rarity])
		box.bg_color = color.darkened(0.78)
		box.border_color = color
		box.set_border_width_all(2)
		if item.ancestral:
			box.shadow_color = Color(Color(p.ancestral), 0.55)
			box.shadow_size = 7
	if picked:
		box.border_color = Color(p.select)
		box.set_border_width_all(3)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	if rarity == "rare":
		var inner := StyleBoxFlat.new()
		inner.draw_center = false
		inner.corner_detail = 1
		inner.set_corner_radius_all(4)
		inner.set_border_width_all(1)
		inner.border_color = Color(Color(p.rare), 0.7)
		draw_style_box(inner, Rect2(Vector2(4, 4), size - Vector2(8, 8)))
	var tall := size.y > size.x * 2.0
	var side := size.y * 0.5 if tall else minf(size.x, size.y) * 0.74
	var tilt := -PI / 4.0 if tall else 0.0
	if item.is_empty():
		for row: Dictionary in tables.items.values():
			if row.slot == slot:
				ItemPainter.paint(self, Data.art.rows[row.art], size / 2.0, side, tilt, 0.16)
				break
	else:
		ItemPainter.paint(self, Data.art.rows[tables.items[item.base].art], size / 2.0, side, tilt)
	var b := TriBatch.new()
	if rarity == "rare":
		Icon.paint(b, "star", Vector2(size.x - 9, 9), 13, Color(p.rare))
	if item.get("ancestral", false):
		Icon.paint(b, "flame", Vector2(10, size.y - 11), 14, Color(p.ancestral).lightened(0.25))
	b.draw(self)
	if has_focus():
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.set_border_width_all(2)
		ring.border_color = Color(p.ui_gold)
		draw_style_box(ring, Rect2(Vector2(-3, -3), size + Vector2(6, 6)))
